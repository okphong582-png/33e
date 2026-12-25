#import "Shared.h"
#import <QuartzCore/QuartzCore.h>
#include <math.h>

#define THEME_ACCENT        [UIColor colorWithRed:220.0/255.0 green:45.0/255.0  blue:65.0/255.0  alpha:1.0]
#define THEME_ACCENT_HI     [UIColor colorWithRed:255.0/255.0 green:75.0/255.0  blue:95.0/255.0  alpha:1.0]
#define THEME_BG            [UIColor colorWithRed:12.0/255.0  green:12.0/255.0  blue:15.0/255.0  alpha:0.96]
#define THEME_PANEL         [UIColor colorWithRed:20.0/255.0  green:20.0/255.0  blue:25.0/255.0  alpha:1.0]
#define THEME_TEXT          [UIColor colorWithRed:238.0/255.0 green:238.0/255.0 blue:244.0/255.0 alpha:1.0]
#define THEME_BORDER        [UIColor colorWithRed:58.0/255.0  green:58.0/255.0  blue:70.0/255.0  alpha:1.0]
#define THEME_FRAME         [UIColor colorWithRed:30.0/255.0  green:30.0/255.0  blue:38.0/255.0  alpha:1.0]

static NSDictionary *g_textAttrs7 = nil;
static NSDictionary *g_textAttrs20 = nil;

@implementation ESPLayer

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.userInteractionEnabled = NO;
        self.opaque = NO;
        self.layer.drawsAsynchronously = NO;
        if (!g_textAttrs7) {
            g_textAttrs7 = @{NSFontAttributeName:[UIFont boldSystemFontOfSize:7],
                             NSForegroundColorAttributeName:[UIColor whiteColor]};
        }
        if (!g_textAttrs20) {
            g_textAttrs20 = @{NSFontAttributeName:[UIFont boldSystemFontOfSize:20],
                              NSForegroundColorAttributeName:THEME_ACCENT};
        }
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    if (g_uScreenW <= 1.0f || g_uScreenH <= 1.0f) return;
    float sx = rect.size.width / g_uScreenW;
    float sy = rect.size.height / g_uScreenH;
    if (!isfinite(sx) || !isfinite(sy) || sx <= 0.0f || sy <= 0.0f) return;

    NSDictionary *targets = self.targets;
    if (!targets || targets.count == 0) return;

    if (self.showAimFov && g_fov > 5.0f && g_fov < 1000.0f) {
        CGPoint c = CGPointMake(rect.size.width/2, rect.size.height/2);
        CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
        CGContextSetLineWidth(ctx, 0.6);
        CGContextStrokeEllipseInRect(ctx, CGRectMake(c.x - g_fov, c.y - g_fov, g_fov*2, g_fov*2));
    }
    if (self.countText.length > 0) {
        CGSize sz = [self.countText sizeWithAttributes:g_textAttrs20];
        [self.countText drawAtPoint:CGPointMake((rect.size.width-sz.width)/2, 40) withAttributes:g_textAttrs20];
    }

    UIColor *col = [UIColor whiteColor];
    CGContextSetStrokeColorWithColor(ctx, col.CGColor);
    CGContextSetLineWidth(ctx, 0.8);

    for (NSNumber *key in targets) {
        ESPTarget *t = targets[key];
        if (!t || t.isGhost || !t.hasValidPos) continue;
        if (!isfinite(t.footScreen.x) || !isfinite(t.footScreen.y) ||
            !isfinite(t.headScreen.x) || !isfinite(t.headScreen.y)) continue;

        CGFloat nFX = t.renderFoot.x + (t.footScreen.x - t.renderFoot.x) * 0.85f;
        CGFloat nFY = t.renderFoot.y + (t.footScreen.y - t.renderFoot.y) * 0.85f;
        CGFloat nHX = t.renderHead.x + (t.headScreen.x - t.renderHead.x) * 0.85f;
        CGFloat nHY = t.renderHead.y + (t.headScreen.y - t.renderHead.y) * 0.85f;
        t.renderFoot = CGPointMake(nFX, nFY);
        t.renderHead = CGPointMake(nHX, nHY);

        float fx = nFX * sx;
        float fy = rect.size.height - (nFY * sy);
        float hy = rect.size.height - (nHY * sy);
        (void)nHX;

        if (!isfinite(fx) || !isfinite(fy) || !isfinite(hy)) continue;
        if (fx < -200 || fx > rect.size.width + 200) continue;
        if (fy < -200 || fy > rect.size.height + 200) continue;

        float fullH = fabsf(fy - hy);
        if (fullH < 3.0f || fullH > rect.size.height * 1.5f) continue;
        if (t.isKnocked) fullH *= 0.9f;

        float boxH = fullH * 0.85f;
        float boxW = boxH * 0.62f;
        float boxY = fy - boxH;
        CGRect box = CGRectMake(fx - boxW/2, boxY, boxW, boxH);

        if (self.showLine) {
            CGContextMoveToPoint(ctx, rect.size.width/2, 0);
            CGContextAddLineToPoint(ctx, fx, boxY);
            CGContextStrokePath(ctx);
        }
        if (self.showBox) {
            CGContextStrokeRect(ctx, box);
        }
        if (self.showName && t.name.length > 0) {
            CGSize sz = [t.name sizeWithAttributes:g_textAttrs7];
            [t.name drawAtPoint:CGPointMake(box.origin.x+(box.size.width-sz.width)/2, boxY-sz.height-2)
                 withAttributes:g_textAttrs7];
        }
        if (self.showDist) {
            NSString *s = [NSString stringWithFormat:@"[%dM]", (int)t.distance];
            CGSize sz = [s sizeWithAttributes:g_textAttrs7];
            float dY = boxY - sz.height - 2;
            if (self.showName && t.name.length > 0) dY -= sz.height;
            [s drawAtPoint:CGPointMake(box.origin.x+(box.size.width-sz.width)/2, dY)
            withAttributes:g_textAttrs7];
        }
        if (self.showHp) {
            float ratio = fmaxf(0.0f, fminf(1.0f, t.hpRatio));
            float barX = box.origin.x - 4, barW = 1.2f, barH = box.size.height;
            CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:0.15 alpha:0.8].CGColor);
            CGContextFillRect(ctx, CGRectMake(barX, boxY, barW, barH));
            UIColor *hpC = ratio > 0.5f ? [UIColor greenColor]
                          : ratio > 0.25f ? [UIColor yellowColor]
                          : [UIColor redColor];
            CGContextSetFillColorWithColor(ctx, hpC.CGColor);
            CGContextFillRect(ctx, CGRectMake(barX, boxY + barH*(1.0f-ratio), barW, barH*ratio));
        }
    }
}
@end


@implementation ModMenuWindow

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.windowLevel = UIWindowLevelAlert + 100;
        self.backgroundColor = [UIColor clearColor];
        self.rootViewController = [UIViewController new];
        self.rootViewController.view.backgroundColor = [UIColor clearColor];

        CGFloat sw = frame.size.width, sh = frame.size.height;
        CGFloat mw = MIN(400.0, sw - 24.0);
        CGFloat mh = MIN(sh * 0.72, 460.0);

        self.espLayer = [[ESPLayer alloc] initWithFrame:CGRectMake(0, 0, sw, sh)];
        self.espLayer.hidden = YES;
        [self.rootViewController.view addSubview:self.espLayer];

        self.menuView = [[UIView alloc] initWithFrame:CGRectMake((sw-mw)/2, (sh-mh)/2, mw, mh)];
        self.menuView.backgroundColor = THEME_BG;
        self.menuView.layer.cornerRadius = 8;
        self.menuView.layer.borderWidth = 1.0;
        self.menuView.layer.borderColor = THEME_BORDER.CGColor;
        self.menuView.clipsToBounds = YES;
        self.menuView.layer.shadowColor = THEME_ACCENT.CGColor;
        self.menuView.layer.shadowOpacity = 0.25;
        self.menuView.layer.shadowRadius = 12;
        self.menuView.layer.shadowOffset = CGSizeZero;
        [self.rootViewController.view addSubview:self.menuView];

        UIView *tb = [[UIView alloc] initWithFrame:CGRectMake(0, 0, mw, 34)];
        tb.backgroundColor = THEME_PANEL;
        [self.menuView addSubview:tb];

        UIView *accLine = [[UIView alloc] initWithFrame:CGRectMake(0, 32, mw, 2)];
        accLine.backgroundColor = THEME_ACCENT;
        [tb addSubview:accLine];

        UILabel *tl = [[UILabel alloc] initWithFrame:CGRectMake(12, 0, mw-44, 32)];
        tl.text = @"MIZZE";
        tl.textColor = THEME_TEXT;
        tl.font = [UIFont boldSystemFontOfSize:13];
        [tb addSubview:tl];

        UIButton *cb = [UIButton buttonWithType:UIButtonTypeSystem];
        cb.frame = CGRectMake(mw-38, 0, 34, 32);
        [cb setTitle:@"✕" forState:UIControlStateNormal];
        [cb setTitleColor:THEME_TEXT forState:UIControlStateNormal];
        cb.titleLabel.font = [UIFont boldSystemFontOfSize:16];
        [cb addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
        [tb addSubview:cb];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [tb addGestureRecognizer:pan];

        self.tabControl = [[UISegmentedControl alloc] initWithItems:@[@"ESP", @"Silent", @"Weapon"]];
        self.tabControl.frame = CGRectMake(10, 46, mw-20, 32);
        self.tabControl.selectedSegmentIndex = 0;
        self.tabControl.backgroundColor = THEME_FRAME;
        self.tabControl.selectedSegmentTintColor = THEME_ACCENT;
        [self.tabControl setTitleTextAttributes:@{NSForegroundColorAttributeName:THEME_TEXT, NSFontAttributeName:[UIFont boldSystemFontOfSize:12]} forState:UIControlStateNormal];
        [self.tabControl setTitleTextAttributes:@{NSForegroundColorAttributeName:[UIColor whiteColor], NSFontAttributeName:[UIFont boldSystemFontOfSize:12]} forState:UIControlStateSelected];
        [self.tabControl addTarget:self action:@selector(tabChanged:) forControlEvents:UIControlEventValueChanged];
        [self.menuView addSubview:self.tabControl];

        CGFloat scrollY = 88;
        CGFloat scrollH = mh - scrollY - 4;

        UIScrollView *espScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, scrollY, mw, scrollH)];
        espScroll.backgroundColor = [UIColor clearColor];
        espScroll.contentSize = CGSizeMake(mw, 260);
        espScroll.showsVerticalScrollIndicator = YES;
        espScroll.alwaysBounceVertical = YES;
        self.espView = espScroll;
        [self.menuView addSubview:espScroll];

        UIScrollView *aimScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, scrollY, mw, scrollH)];
        aimScroll.backgroundColor = [UIColor clearColor];
        aimScroll.contentSize = CGSizeMake(mw, 380);
        aimScroll.showsVerticalScrollIndicator = YES;
        aimScroll.alwaysBounceVertical = YES;
        aimScroll.hidden = YES;
        self.aimView = aimScroll;
        [self.menuView addSubview:aimScroll];

        UIScrollView *miscScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, scrollY, mw, scrollH)];
        miscScroll.backgroundColor = [UIColor clearColor];
        miscScroll.contentSize = CGSizeMake(mw, 340);
        miscScroll.showsVerticalScrollIndicator = YES;
        miscScroll.alwaysBounceVertical = YES;
        miscScroll.hidden = YES;
        self.miscView = miscScroll;
        [self.menuView addSubview:miscScroll];

        CGFloat colW = (mw-30)/2.0;

        self.checkESP    = [self chk:self.espView x:12 y:8   w:mw-24 t:@"Enable ESP"   a:@selector(onESPTapped)];
        self.espBoxBtn   = [self chk:self.espView x:12 y:44  w:colW  t:@"Box"          a:@selector(onEspBoxTapped)];
        self.espLineBtn  = [self chk:self.espView x:12+colW+6 y:44 w:colW t:@"Line"    a:@selector(onEspLineTapped)];
        self.espNameBtn  = [self chk:self.espView x:12 y:80  w:colW  t:@"Name"         a:@selector(onEspNameTapped)];
        self.espDistBtn  = [self chk:self.espView x:12+colW+6 y:80 w:colW t:@"Distance" a:@selector(onEspDistTapped)];
        self.espHpBtn    = [self chk:self.espView x:12 y:116 w:colW  t:@"Health Bar"   a:@selector(onEspHpTapped)];
        self.espCountBtn = [self chk:self.espView x:12+colW+6 y:116 w:colW t:@"Count"  a:@selector(onEspCountTapped)];
        self.espBotBtn   = [self chk:self.espView x:12 y:152 w:mw-24 t:@"Show Bots"    a:@selector(onEspBotTapped)];

        UILabel *edL = [[UILabel alloc] initWithFrame:CGRectMake(12, 188, mw-24, 16)];
        edL.text = @"Max Distance (M):"; edL.textColor = THEME_TEXT;
        edL.font = [UIFont boldSystemFontOfSize:11];
        [self.espView addSubview:edL];

        self.espDistSlider = [[UISlider alloc] initWithFrame:CGRectMake(12, 206, mw-24, 30)];
        self.espDistSlider.minimumValue = 50.0; self.espDistSlider.maximumValue = 500.0;
        self.espDistSlider.value = g_maxDist;
        self.espDistSlider.minimumTrackTintColor = THEME_ACCENT;
        self.espDistSlider.maximumTrackTintColor = THEME_FRAME;
        self.espDistSlider.thumbTintColor = THEME_ACCENT;
        [self.espDistSlider addTarget:self action:@selector(espDistChanged:) forControlEvents:UIControlEventValueChanged];
        [self.espView addSubview:self.espDistSlider];

        self.silentAimBtn   = [self chk:self.aimView x:12 y:8  w:mw-24 t:@"Silent Aim"    a:@selector(onSilentAimTapped)];
        self.skipKnockedBtn = [self chk:self.aimView x:12 y:44 w:mw-24 t:@"Skip Knocked"  a:@selector(onSkipKnockedTapped)];
        self.wallCheckBtn   = [self chk:self.aimView x:12 y:80 w:mw-24 t:@"Wall Check"    a:@selector(onWallCheckTapped)];

        UILabel *bpL = [[UILabel alloc] initWithFrame:CGRectMake(12, 118, mw-24, 16)];
        bpL.text = @"Aim Body Part:"; bpL.textColor = THEME_TEXT;
        bpL.font = [UIFont boldSystemFontOfSize:11];
        [self.aimView addSubview:bpL];

        self.bodyPartSegment = [[UISegmentedControl alloc] initWithItems:@[@"Head",@"Neck",@"Body"]];
        self.bodyPartSegment.frame = CGRectMake(12, 136, mw-24, 30);
        self.bodyPartSegment.selectedSegmentIndex = AimBodyPartHead;
        self.bodyPartSegment.backgroundColor = THEME_FRAME;
        self.bodyPartSegment.selectedSegmentTintColor = THEME_ACCENT;
        [self.bodyPartSegment setTitleTextAttributes:@{NSForegroundColorAttributeName:THEME_TEXT, NSFontAttributeName:[UIFont boldSystemFontOfSize:11]} forState:UIControlStateNormal];
        [self.bodyPartSegment setTitleTextAttributes:@{NSForegroundColorAttributeName:[UIColor whiteColor], NSFontAttributeName:[UIFont boldSystemFontOfSize:11]} forState:UIControlStateSelected];
        [self.bodyPartSegment addTarget:self action:@selector(bodyPartChanged:) forControlEvents:UIControlEventValueChanged];
        [self.aimView addSubview:self.bodyPartSegment];

        UILabel *fL = [[UILabel alloc] initWithFrame:CGRectMake(12, 180, mw-24, 16)];
        fL.text = @"FOV Size:"; fL.textColor = THEME_TEXT;
        fL.font = [UIFont boldSystemFontOfSize:11];
        [self.aimView addSubview:fL];

        self.fovSlider = [[UISlider alloc] initWithFrame:CGRectMake(12, 198, mw-24, 30)];
        self.fovSlider.minimumValue = 30.0; self.fovSlider.maximumValue = 500.0;
        self.fovSlider.value = g_fov;
        self.fovSlider.minimumTrackTintColor = THEME_ACCENT;
        self.fovSlider.maximumTrackTintColor = THEME_FRAME;
        self.fovSlider.thumbTintColor = THEME_ACCENT;
        [self.fovSlider addTarget:self action:@selector(fovChanged:) forControlEvents:UIControlEventValueChanged];
        [self.aimView addSubview:self.fovSlider];

        UILabel *hL = [[UILabel alloc] initWithFrame:CGRectMake(12, 240, mw-24, 16)];
        hL.text = @"Silent HS Rate (%):"; hL.textColor = THEME_TEXT;
        hL.font = [UIFont boldSystemFontOfSize:11];
        [self.aimView addSubview:hL];

        self.hsRateSlider = [[UISlider alloc] initWithFrame:CGRectMake(12, 258, mw-24, 30)];
        self.hsRateSlider.minimumValue = 0.0; self.hsRateSlider.maximumValue = 100.0;
        self.hsRateSlider.value = g_silentHSRate;
        self.hsRateSlider.minimumTrackTintColor = THEME_ACCENT;
        self.hsRateSlider.maximumTrackTintColor = THEME_FRAME;
        self.hsRateSlider.thumbTintColor = THEME_ACCENT;
        [self.hsRateSlider addTarget:self action:@selector(hsRateChanged:) forControlEvents:UIControlEventValueChanged];
        [self.aimView addSubview:self.hsRateSlider];

        self.resetGuestBtn = [self chk:self.aimView x:12 y:300 w:mw-24 t:@"Reset acc khách" a:@selector(onResetGuestTapped)];

        self.speedfireBtn = [self chk:self.miscView x:12 y:12 w:mw-24 t:@"Speedfire (No Hook)" a:@selector(onSpeedfireTapped)];
        self.speedfireLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 42, mw-24, 16)];
        self.speedfireLbl.text = [NSString stringWithFormat:@"Speedfire Level: %.1fx", g_speedfireLevel];
        self.speedfireLbl.textColor = THEME_TEXT;
        self.speedfireLbl.font = [UIFont boldSystemFontOfSize:11];
        [self.miscView addSubview:self.speedfireLbl];
        self.speedfireSlider = [[UISlider alloc] initWithFrame:CGRectMake(12, 60, mw-24, 28)];
        self.speedfireSlider.minimumValue = 1.0; self.speedfireSlider.maximumValue = 5.0;
        self.speedfireSlider.value = g_speedfireLevel;
        self.speedfireSlider.minimumTrackTintColor = THEME_ACCENT;
        self.speedfireSlider.maximumTrackTintColor = THEME_FRAME;
        self.speedfireSlider.thumbTintColor = THEME_ACCENT;
        [self.speedfireSlider addTarget:self action:@selector(speedfireChanged:) forControlEvents:UIControlEventValueChanged];
        [self.miscView addSubview:self.speedfireSlider];

        self.speedBtn = [self chk:self.miscView x:12 y:98 w:mw-24 t:@"Speed (No Hook)" a:@selector(onSpeedTapped)];
        self.speedLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 128, mw-24, 16)];
        self.speedLbl.text = [NSString stringWithFormat:@"Speed Level: %.1fx", g_speedLevel];
        self.speedLbl.textColor = THEME_TEXT;
        self.speedLbl.font = [UIFont boldSystemFontOfSize:11];
        [self.miscView addSubview:self.speedLbl];
        self.speedSlider = [[UISlider alloc] initWithFrame:CGRectMake(12, 146, mw-24, 28)];
        self.speedSlider.minimumValue = 1.0; self.speedSlider.maximumValue = 3.0;
        self.speedSlider.value = g_speedLevel;
        self.speedSlider.minimumTrackTintColor = THEME_ACCENT;
        self.speedSlider.maximumTrackTintColor = THEME_FRAME;
        self.speedSlider.thumbTintColor = THEME_ACCENT;
        [self.speedSlider addTarget:self action:@selector(speedChanged:) forControlEvents:UIControlEventValueChanged];
        [self.miscView addSubview:self.speedSlider];

        self.noReloadBtn = [self chk:self.miscView x:12 y:186 w:mw-24 t:@"No Reload (No Hook)" a:@selector(onNoReloadTapped)];
        self.noRecoilBtn = [self chk:self.miscView x:12 y:218 w:mw-24 t:@"No Recoil (No Hook)" a:@selector(onNoRecoilTapped)];

        [self setCheck:self.checkESP on:NO];
        [self setCheck:self.espBoxBtn on:NO];
        [self setCheck:self.espLineBtn on:NO];
        [self setCheck:self.espNameBtn on:NO];
        [self setCheck:self.espDistBtn on:NO];
        [self setCheck:self.espHpBtn on:NO];
        [self setCheck:self.espCountBtn on:NO];
        [self setCheck:self.espBotBtn on:NO];
        [self setCheck:self.silentAimBtn on:NO];
        [self setCheck:self.skipKnockedBtn on:g_skipKnocked];
        [self setCheck:self.wallCheckBtn on:g_wallCheck];
        [self setCheck:self.resetGuestBtn on:g_resetGuest];
        [self setCheck:self.speedfireBtn on:g_speedfire];
        [self setCheck:self.speedBtn on:g_speed];
        [self setCheck:self.noReloadBtn on:g_noReload];
        [self setCheck:self.noRecoilBtn on:g_noRecoil];

        self.menuView.hidden = YES;

        self.floatingBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        self.floatingBtn.frame = CGRectMake(sw-64, 100, 50, 50);
        self.floatingBtn.backgroundColor = [UIColor colorWithRed:10.0/255.0 green:10.0/255.0 blue:13.0/255.0 alpha:0.96];
        self.floatingBtn.layer.cornerRadius = 25;
        self.floatingBtn.layer.borderWidth = 1.8;
        self.floatingBtn.layer.borderColor = THEME_ACCENT.CGColor;
        self.floatingBtn.layer.shadowColor = [UIColor blackColor].CGColor;
        self.floatingBtn.layer.shadowOpacity = 0.75;
        self.floatingBtn.layer.shadowRadius = 7;
        self.floatingBtn.layer.shadowOffset = CGSizeZero;

        UIBezierPath *eyeOutline = [UIBezierPath bezierPath];
        [eyeOutline moveToPoint:CGPointMake(9, 25)];
        [eyeOutline addQuadCurveToPoint:CGPointMake(41, 25) controlPoint:CGPointMake(25, 11)];
        [eyeOutline addQuadCurveToPoint:CGPointMake(9, 25) controlPoint:CGPointMake(25, 39)];
        [eyeOutline closePath];
        CAShapeLayer *eyeLayer = [CAShapeLayer layer];
        eyeLayer.path = eyeOutline.CGPath;
        eyeLayer.fillColor = [UIColor colorWithWhite:0.08 alpha:1.0].CGColor;
        eyeLayer.strokeColor = [UIColor colorWithWhite:0.92 alpha:1.0].CGColor;
        eyeLayer.lineWidth = 1.8;
        [self.floatingBtn.layer addSublayer:eyeLayer];

        CAShapeLayer *irisLayer = [CAShapeLayer layer];
        irisLayer.path = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(18.5, 18.5, 13, 13)].CGPath;
        irisLayer.fillColor = THEME_ACCENT.CGColor;
        [self.floatingBtn.layer addSublayer:irisLayer];

        CAShapeLayer *pupilLayer = [CAShapeLayer layer];
        pupilLayer.path = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(22, 22, 6, 6)].CGPath;
        pupilLayer.fillColor = [UIColor blackColor].CGColor;
        [self.floatingBtn.layer addSublayer:pupilLayer];

        CAShapeLayer *glintLayer = [CAShapeLayer layer];
        glintLayer.path = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(26.5, 20.5, 2.2, 2.2)].CGPath;
        glintLayer.fillColor = [UIColor whiteColor].CGColor;
        [self.floatingBtn.layer addSublayer:glintLayer];

        [self.floatingBtn addTarget:self action:@selector(openMenu) forControlEvents:UIControlEventTouchUpInside];
        self.floatingBtn.hidden = NO;
        [self.rootViewController.view addSubview:self.floatingBtn];
        [self.floatingBtn addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleFloatPan:)]];
    }
    return self;
}

- (void)tabChanged:(UISegmentedControl *)s {
    NSInteger idx = s.selectedSegmentIndex;
    self.espView.hidden  = (idx != 0);
    self.aimView.hidden  = (idx != 1);
    self.miscView.hidden = (idx != 2);
}

- (void)fovChanged:(UISlider *)s       { g_fov = s.value; }
- (void)hsRateChanged:(UISlider *)s    { g_silentHSRate = s.value; }
- (void)espDistChanged:(UISlider *)s   { g_maxDist = s.value; }
- (void)speedfireChanged:(UISlider *)s {
    g_speedfireLevel = s.value;
    self.speedfireLbl.text = [NSString stringWithFormat:@"Speedfire Level: %.1fx", g_speedfireLevel];
}
- (void)speedChanged:(UISlider *)s {
    g_speedLevel = s.value;
    self.speedLbl.text = [NSString stringWithFormat:@"Speed Level: %.1fx", g_speedLevel];
}
- (void)bodyPartChanged:(UISegmentedControl *)s { g_aimBodyPart = (AimBodyPart)s.selectedSegmentIndex; }

- (UIButton *)chk:(UIView *)p x:(CGFloat)x y:(CGFloat)y w:(CGFloat)w t:(NSString *)t a:(SEL)a {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.frame = CGRectMake(x, y, 20, 20);
    b.backgroundColor = THEME_FRAME;
    b.layer.cornerRadius = 4;
    b.layer.borderWidth = 1.0;
    b.layer.borderColor = THEME_BORDER.CGColor;
    [b addTarget:self action:a forControlEvents:UIControlEventTouchUpInside];
    [p addSubview:b];
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(x+26, y, w-26, 20)];
    l.text = t; l.textColor = THEME_TEXT;
    l.font = [UIFont boldSystemFontOfSize:11];
    l.userInteractionEnabled = NO;
    l.adjustsFontSizeToFitWidth = YES;
    [p addSubview:l];
    return b;
}

- (void)setCheck:(UIButton *)b on:(BOOL)o {
    b.backgroundColor = o ? THEME_ACCENT : THEME_FRAME;
    b.layer.borderColor = (o ? THEME_ACCENT_HI : THEME_BORDER).CGColor;
}

- (BOOL)pointInside:(CGPoint)pt withEvent:(UIEvent *)e {
    if (!self.menuView.hidden) {
        CGPoint p = [self convertPoint:pt toView:self.menuView];
        if ([self.menuView pointInside:p withEvent:e]) return YES;
    }
    if (!self.floatingBtn.hidden) {
        CGPoint p = [self convertPoint:pt toView:self.floatingBtn];
        if ([self.floatingBtn pointInside:p withEvent:e]) return YES;
    }
    return NO;
}

- (void)onESPTapped        { g_master = !g_master;              [self setCheck:self.checkESP on:g_master]; }
- (void)onEspBoxTapped     { g_box    = !g_box;                 [self setCheck:self.espBoxBtn on:g_box]; }
- (void)onEspLineTapped    { g_line   = !g_line;                [self setCheck:self.espLineBtn on:g_line]; }
- (void)onEspNameTapped    { g_name   = !g_name;                [self setCheck:self.espNameBtn on:g_name]; }
- (void)onEspDistTapped    { g_dist   = !g_dist;                [self setCheck:self.espDistBtn on:g_dist]; }
- (void)onEspHpTapped      { g_hp     = !g_hp;                  [self setCheck:self.espHpBtn on:g_hp]; }
- (void)onEspCountTapped   { g_count  = !g_count;               [self setCheck:self.espCountBtn on:g_count]; }
- (void)onEspBotTapped     { g_bot    = !g_bot;                 [self setCheck:self.espBotBtn on:g_bot]; }

- (void)onSilentAimTapped {
    g_silentAim = !g_silentAim;
    [self setCheck:self.silentAimBtn on:g_silentAim];
    if (g_silentAim) StartSilentAimThread();
}
- (void)onSkipKnockedTapped { g_skipKnocked = !g_skipKnocked;   [self setCheck:self.skipKnockedBtn on:g_skipKnocked]; }
- (void)onWallCheckTapped   { g_wallCheck = !g_wallCheck;       [self setCheck:self.wallCheckBtn on:g_wallCheck]; }

- (void)onResetGuestTapped {
    g_resetGuest = !g_resetGuest;
    [self setCheck:self.resetGuestBtn on:g_resetGuest];
    if (g_resetGuest) {
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            ResetGuestAccount();
        });
    }
}

- (void)onSpeedfireTapped { g_speedfire = !g_speedfire; [self setCheck:self.speedfireBtn on:g_speedfire]; }
- (void)onSpeedTapped     { g_speed = !g_speed;         [self setCheck:self.speedBtn on:g_speed]; }
- (void)onNoReloadTapped  { g_noReload = !g_noReload;   [self setCheck:self.noReloadBtn on:g_noReload]; }
- (void)onNoRecoilTapped  { g_noRecoil = !g_noRecoil;   [self setCheck:self.noRecoilBtn on:g_noRecoil]; }

- (void)closeMenu { self.menuView.hidden = YES; self.floatingBtn.hidden = NO; }
- (void)openMenu  { self.menuView.hidden = NO;  self.floatingBtn.hidden = YES; }

- (void)handlePan:(UIPanGestureRecognizer *)s {
    CGPoint t = [s translationInView:self.rootViewController.view];
    self.menuView.center = CGPointMake(self.menuView.center.x + t.x, self.menuView.center.y + t.y);
    [s setTranslation:CGPointZero inView:self.rootViewController.view];
}
- (void)handleFloatPan:(UIPanGestureRecognizer *)s {
    CGPoint t = [s translationInView:self.rootViewController.view];
    self.floatingBtn.center = CGPointMake(self.floatingBtn.center.x + t.x, self.floatingBtn.center.y + t.y);
    [s setTranslation:CGPointZero inView:self.rootViewController.view];
}

- (void)tickESP {
    if (!g_inMatch || !g_localAlive || !g_master || g_recoveryFrames > 0) {
        self.espLayer.hidden = YES;
        return;
    }
    self.espLayer.hidden = NO;
    os_unfair_lock_lock(&g_lock);
    NSDictionary *snap = g_targets ? [g_targets copy] : nil;
    os_unfair_lock_unlock(&g_lock);

    NSUInteger count = 0;
    for (ESPTarget *t in snap.allValues) {
        if (!t.isGhost && t.hasValidPos) count++;
    }
    self.espLayer.targets = snap;
    self.espLayer.countText = g_count ? [NSString stringWithFormat:@"Người chơi : %lu", (unsigned long)count] : @"";
    self.espLayer.showLine = g_line;
    self.espLayer.showBox = g_box;
    self.espLayer.showName = g_name;
    self.espLayer.showDist = g_dist;
    self.espLayer.showHp = g_hp;
    self.espLayer.showAimFov = g_silentAim;
    [self.espLayer setNeedsDisplay];
}
@end