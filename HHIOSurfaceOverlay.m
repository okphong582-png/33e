#import "HHIOSurfaceOverlay.h"
#import <IOSurface/IOSurfaceRef.h>
#import "HHCrash.h"
#import "HHGameOffsets.h"
#import "HHIl2Cpp.h"

#import <CoreGraphics/CoreGraphics.h>
#import <CoreText/CoreText.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <pthread.h>

static IOSurfaceRef gSurface = NULL;
static uint32_t gSurfaceID = 0;
static pthread_t gThread;
static pthread_t gReaderThread;
static volatile int gRun = 0;
static volatile int gEspEnabled = 0;
static size_t gW = 0, gH = 0;
static uint8_t *gTextBitmap = NULL;   // premultiplied ARGB, gW*4*gH
static volatile double gRenderMs = 0, gFPS = 0;

#define HH_MAX_ESP_PLAYERS 64
static HHEspCameraState gSnapCam[2];
static HHEspPlayerState gSnapPlayers[2][HH_MAX_ESP_PLAYERS];
static HHEspRejectStats gSnapReject[2];
static int gSnapCount[2] = {0, 0};
static volatile int gSnapIdx = 0;

@implementation HHIOSurfaceOverlay

- (uint32_t)surfaceID { return gSurfaceID; }
- (double)renderMs { return gRenderMs; }
- (double)fps { return gFPS; }
- (BOOL)espEnabled { return gEspEnabled != 0; }
- (void)setEspEnabled:(BOOL)espEnabled { gEspEnabled = espEnabled ? 1 : 0; }

static void HHRasterizeText(NSString *text, size_t w, size_t h)
{
    if (gTextBitmap) { free(gTextBitmap); gTextBitmap = NULL; }
    gTextBitmap = calloc(1, w * h * 4);
    if (!gTextBitmap) return;
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(gTextBitmap, w, h, 8, w * 4, cs,
        kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
    CGColorSpaceRelease(cs);
    if (!ctx) return;
    CGContextSetAllowsAntialiasing(ctx, true);
    CGContextSetAllowsFontSmoothing(ctx, true);
    CGContextSetTextMatrix(ctx, CGAffineTransformIdentity);
    CGContextSetRGBFillColor(ctx, 1.0, 0.55, 0.0, 0.95);
    UIFont *font = [UIFont systemFontOfSize:h * 0.62 weight:UIFontWeightHeavy];
    NSAttributedString *as = [[NSAttributedString alloc] initWithString:text ?: @""
        attributes:@{NSFontAttributeName: font,
                     NSForegroundColorAttributeName: UIColor.whiteColor}];
    CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)as);
    if (line) {
        CGRect b = CTLineGetBoundsWithOptions(line, 0);
        CGContextSetTextPosition(ctx,
            (w - b.size.width) / 2 - b.origin.x,
            (h - b.size.height) / 2 - b.origin.y);
        CTLineDraw(line, ctx);
        CFRelease(line);
    }
    CGContextRelease(ctx);
}

static BOOL HHWorldToScreen(const float vp[16], float wx, float wy, float wz,
                            float surfW, float surfH, float *sx, float *sy)
{
    float cx = vp[0] * wx + vp[4] * wy + vp[8]  * wz + vp[12];
    float cy = vp[1] * wx + vp[5] * wy + vp[9]  * wz + vp[13];
    float cw = vp[3] * wx + vp[7] * wy + vp[11] * wz + vp[15];
    if (cw < 0.01f) return NO;
    float ndcX = cx / cw;
    float ndcY = cy / cw;
    *sx = (ndcX * 0.5f + 0.5f) * surfW;
    *sy = (1.0f - (ndcY * 0.5f + 0.5f)) * surfH;
    return YES;
}

static void HHOverlayRender(uint8_t *base, size_t stride, size_t w, size_t h, uint64_t frame)
{
    if (!base || stride == 0 || w == 0 || h == 0) return;
    // Clear transparent background (no "hoang ha" banner)
    memset(base, 0, stride * h);
    int rIdx = gSnapIdx;
    __sync_synchronize();
    int count = gSnapCount[rIdx];
    const HHEspCameraState *cam = &gSnapCam[rIdx];
    if (cam->valid && count > 0) {
        CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
        CGContextRef ctx = CGBitmapContextCreate(base, w, h, 8, stride, cs,
            kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
        CGColorSpaceRelease(cs);
        if (ctx) {
            // Flip CG coordinates to top-left origin
            CGContextTranslateCTM(ctx, 0, (CGFloat)h);
            CGContextScaleCTM(ctx, 1.0, -1.0);
            CGContextSetLineWidth(ctx, 1.5);
            int lim = MIN(count, HH_MAX_ESP_PLAYERS);
            for (int i = 0; i < lim; i++) {
                const HHEspPlayerState *pl = &gSnapPlayers[rIdx][i];
                float fx = 0, fy = 0, hx = 0, hy = 0;
                if (!HHWorldToScreen(cam->viewProj, pl->x, pl->y, pl->z, (float)w, (float)h, &fx, &fy)) continue;
                if (!HHWorldToScreen(cam->viewProj, pl->headX, pl->headY, pl->headZ, (float)w, (float)h, &hx, &hy)) continue;
                float bh = fabsf(fy - hy) * 1.15f;
                if (bh < 8.0f || bh > (float)h) continue;
                float bw = bh * 0.52f;
                float bx = hx - bw * 0.5f;
                float by = MIN(hy, fy);
                if (pl->isBot) CGContextSetRGBStrokeColor(ctx, 0.25, 0.92, 0.80, 0.95);
                else CGContextSetRGBStrokeColor(ctx, 1.0, 0.22, 0.28, 0.95);
                CGContextStrokeRect(ctx, CGRectMake(bx, by, bw, bh));
                // HP bar on left
                float ratio = (pl->maxHp > 0.0f) ? MAX(0.0f, MIN(1.0f, pl->hp / pl->maxHp)) : 1.0f;
                CGContextSetRGBFillColor(ctx, 0.15, 0.95, 0.35, 0.95);
                CGContextFillRect(ctx, CGRectMake(bx - 5.0f, by + bh * (1.0f - ratio), 3.0f, bh * ratio));
            }
            CGContextRelease(ctx);
        }
    }
    (void)frame;
    // Small "HH" corner tag: proves the surface is alive without covering the
    // battlefield (the old full-width banner hid the whole screen).
    CGColorSpaceRef cs2 = CGColorSpaceCreateDeviceRGB();
    CGContextRef tctx = CGBitmapContextCreate(base, w, h, 8, stride, cs2,
        kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Little);
    CGColorSpaceRelease(cs2);
    if (tctx) {
        CGContextSetAllowsAntialiasing(tctx, true);
        CGContextSetTextMatrix(tctx, CGAffineTransformIdentity);
        CGFloat pt = MAX(9.0, MIN(16.0, w * 0.028));
        UIFont *tf = [UIFont systemFontOfSize:pt weight:UIFontWeightHeavy];
        NSAttributedString *tas = [[NSAttributedString alloc] initWithString:@"HH"
            attributes:@{NSFontAttributeName: tf,
                         NSForegroundColorAttributeName:
                             [UIColor colorWithRed:0.30 green:1.0 blue:0.45 alpha:0.80]}];
        CTLineRef tl = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)tas);
        if (tl) {
            CGContextSetTextPosition(tctx, 8.0, (CGFloat)h - tf.lineHeight - 6.0);
            CTLineDraw(tl, tctx);
            CFRelease(tl);
        }
        CGContextRelease(tctx);
    }
}

static void HHBlitFrame(uint64_t frame)
{
    if (!gSurface) return;
    IOSurfaceLock(gSurface, 0, NULL);
    uint8_t *base = (uint8_t *)IOSurfaceGetBaseAddress(gSurface);
    size_t stride = IOSurfaceGetBytesPerRow(gSurface);
    size_t h = IOSurfaceGetHeight(gSurface);
    size_t w = IOSurfaceGetWidth(gSurface);
    HHOverlayRender(base, stride, w, h, frame);
    IOSurfaceUnlock(gSurface, 0, NULL);
}

static void *HHReaderLoop(void *arg)
{
    (void)arg;
    int failCount = 0;
    const int kMaxConsecutiveFails = 10;
    CFAbsoluteTime nextAttachAt = 0;
    while (gRun) {
        @autoreleasepool {
            @try {
                if (gEspEnabled) {
                    NSDictionary *info = [HHGameOffsets lastGameInfo];
                    if (!info) {
                        CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
                        if (now >= nextAttachAt) {
                            nextAttachAt = now + 1.5;
                            info = [HHGameOffsets attachToGame];
                        }
                    }
                    if (info) {
                        int writeIdx = 1 - gSnapIdx;
                        int cnt = 0;
                        [HHIl2Cpp readEspCamera:&gSnapCam[writeIdx]
                                        players:gSnapPlayers[writeIdx]
                                     maxPlayers:HH_MAX_ESP_PLAYERS
                                       outCount:&cnt
                                        rejects:&gSnapReject[writeIdx]
                                       gameInfo:info
                                      failCount:&failCount];
                        gSnapCount[writeIdx] = cnt;
                        __sync_synchronize();
                        gSnapIdx = writeIdx;
                        if (failCount >= kMaxConsecutiveFails) {
                            HHLogLine(@"[ESP] reader stopped after %d consecutive read failures", failCount);
                            gEspEnabled = 0;
                        }
                    }
                }
            } @catch (NSException *e) {
                HHLogLine(@"[ESP] reader exception %@ %@", e.name, e.reason);
                gEspEnabled = 0;
            }
            usleep(gEspEnabled ? 50000 : 200000); // 20 Hz when ESP ON, 5 Hz idle
        }
    }
    return NULL;
}

static void *HHRenderLoop(void *arg)
{
    (void)arg;
    uint64_t frame = 0;
    CFAbsoluteTime fpsMark = CFAbsoluteTimeGetCurrent();
    uint32_t fpsFrames = 0;
    while (gRun) {
        @autoreleasepool {
            CFAbsoluteTime t0 = CFAbsoluteTimeGetCurrent();
            @try {
                HHBlitFrame(frame++);
            } @catch (NSException *e) {
                HHLogLine(@"[SURF] render exception %@ %@", e.name, e.reason);
            }
            double ms = (CFAbsoluteTimeGetCurrent() - t0) * 1000.0;
            gRenderMs = ms;
            fpsFrames++;
            CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
            if (now - fpsMark >= 1.0) {
                gFPS = fpsFrames / (now - fpsMark);
                if (gEspEnabled) {
                    HHLogLine(@"[SURF] hz=%.1f render=%.2fms id=%u", gFPS, ms, gSurfaceID);
                }
                fpsMark = now;
                fpsFrames = 0;
            }
            int targetUs = gEspEnabled ? 16666 : 100000; // 60 fps when ESP ON, 10 fps idle
            int sleepUs = targetUs - (int)(ms * 1000.0);
            if (sleepUs < 2000) sleepUs = 2000;
            usleep((useconds_t)sleepUs);
        }
    }
    return NULL;
}

- (uint32_t)startWithWidth:(size_t)width height:(size_t)height
{
    if (gRun) return gSurfaceID;
    gW = width; gH = height;
    NSDictionary *props = @{
        (__bridge NSString *)kIOSurfaceWidth: @(width),
        (__bridge NSString *)kIOSurfaceHeight: @(height),
        (__bridge NSString *)kIOSurfaceBytesPerElement: @4,
        (__bridge NSString *)kIOSurfaceBytesPerRow: @(width * 4),
        (__bridge NSString *)kIOSurfacePixelFormat: @0x42475241,  // 'BGRA'
        @"IOSurfaceIsGlobal": @YES,
    };
    gSurface = IOSurfaceCreate((__bridge CFDictionaryRef)props);
    if (!gSurface) {
        HHLogLine(@"[SURF] IOSurfaceCreate failed (%zux%zu)", width, height);
        return 0;
    }
    gSurfaceID = IOSurfaceGetID(gSurface);
    if (self.text.length) {
        HHRasterizeText(self.text, width, height);
    } else {
        if (gTextBitmap) { free(gTextBitmap); gTextBitmap = NULL; }
    }
    gRun = 1;
    if (pthread_create(&gThread, NULL, HHRenderLoop, NULL) != 0) {
        gRun = 0;
        HHLogLine(@"[SURF] render thread failed");
        return 0;
    }
    pthread_create(&gReaderThread, NULL, HHReaderLoop, NULL);
    HHLogLine(@"[SURF] session LIVE id=%u %zux%zu tx=%u (60fps app-side render)", gSurfaceID,
              width, height, gSurfaceID);
    return gSurfaceID;
}

- (void)stop
{
    if (!gRun && !gSurface) return;
    gRun = 0;
    if (gSurface) {
        pthread_join(gThread, NULL);
        pthread_join(gReaderThread, NULL);
        CFRelease(gSurface);
        gSurface = NULL;
    }
    if (gTextBitmap) { free(gTextBitmap); gTextBitmap = NULL; }
    gSurfaceID = 0;
    HHLogLine(@"[SURF] session stopped");
}

@end
