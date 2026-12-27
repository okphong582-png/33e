#include "../Core/AimSelection.h"
#ifdef MIZZE_KERNEL_BACKEND
#include "../Core/KernelMemory.h"
#endif
#include "../../sources/MizzeMenuPrefs.h"
#include "../Core/SilentAimSelection.h"
#include "../Core/AutoFire.h"
#include "../Core/GhostMode.h"
#include "../Core/PlayerModes.h"
#include "../Core/PlayerModesControlPolicy.h"
#include "../Core/GamePRI.h"
#include "../Core/AimPoint.h"
#include "../Core/SilentAim.h"
#include "../Core/SilentAimDirection.h"
#include "../Core/SilentAimPolicy.h"

#import "esp.h"
#import "ESPPrefs.h"
#import "ESPStyle.h"
#ifndef MIZZE_INJECTED
#import "HUDHelper.h"
#endif
#import "../drawing_view/offset.h"
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#import <notify.h>
#include <stdlib.h>
#include <sys/mman.h>
#include <string>
#include <vector>
#include <cmath>
#include <algorithm>
#include <array>
#include <cstring>
#include "KabraxHide.h"
#include <float.h>
#include <unordered_map>
#include <thread>
#include <mutex>
#include <condition_variable>
#include <map>

uint64_t Moudule_Base = -1;
static BOOL gMatchReady = NO;
NSNotificationName const ESPMatchReadyChangedNotification = @"ESPMatchReadyChanged";
BOOL ESPMatchReady(void) { return gMatchReady; }
static void SetMatchReady(BOOL ready) {
    if (gMatchReady == ready) return;
    gMatchReady = ready;
    [NSNotificationCenter.defaultCenter postNotificationName:ESPMatchReadyChangedNotification object:nil];
}
float percent = 0.0f;

// ============================================================
// ✅ BIẾN ESP (GIỮ LẠI)
// ============================================================
bool isBox        = YES;
bool isCount      = NO;
bool isHealth     = YES;
bool isName       = YES;
bool isDis        = YES;
bool isLine       = NO;
bool isHeadRedDot = NO;
bool isBox3D = NO;
bool isCleanESP = YES;
static bool showFov    = YES;
static float fovPercent = 40.0f;
static float silentFovPercent = 18.0f;
static float silentMaxDistance = 100.0f;
static bool silentAutoConfig = true;
static uint32_t silentHeadPercent = 75;
static float activeSilentFov = 18;
static AimModePolicy::Type gAimType = AimModePolicy::Type::Head;
static AimModePolicy::Activation gAimActivation = AimModePolicy::Activation::Off;
static bool isAimNeck    = NO;
static bool isSilentAim  = NO;
static bool isAimMagic   = NO;
static bool gAutoFire = false;
static bool gAutoSwap = false, gTargetLine = true, gRunSpeed = false;
static float gRunSpeedValue = 6;
static bool gGhostMode = false;
static int gGhostInstall = 1;
static int gPlayerModesInstall = 1;
static GhostModeSnapshot gGhostSnapshot;
static CFTimeInterval gNextGhostRead = 0;
static uint64_t gAimLockTarget  = 0;
static uint64_t gAimLocalPlayer = 0;
static Vector3  gAimLockedHead  = {};
static Quaternion gAimSmoothed      = {0,0,0,1};
static bool       gAimSmoothedValid = false;
static float      gAimSpeed         = 180.0f;
static float      gESPMaxDistance   = 150.0f;

static bool gESPPrefsLoadedOnce = false;
static NSUInteger gRenderPrefsRevision = 0;
static bool gBalancedRender = false;
static bool gNoReload = false;
static bool gFastFire = false;

struct SmoothedBoxEntry {
    CGRect rect = CGRectZero;
    bool valid = false;
    uint64_t lastSeenFrame = 0;
};

struct TopHealthBarItem {
    CGFloat centerX = 0.0;
    CGFloat topY = 0.0;
    CGFloat refWidth = 36.0;
    float ratio = 0.0f;
};

static std::unordered_map<uint64_t, SmoothedBoxEntry> gSmoothedBoxes;
static std::vector<TopHealthBarItem> gTopHealthBars;
static uint64_t gFrameCounter = 0;

static inline UIColor *ESVCyanSampleColor(void) {
    return [UIColor colorWithRed:0.04 green:0.93 blue:1.0 alpha:1.0];
}

static inline UIColor *ESPWhiteHealthFillColor(void) {
    return [UIColor colorWithWhite:1.0 alpha:0.96];
}

static inline UIColor *ESPWhiteHealthFrameColor(void) {
    return [UIColor colorWithWhite:1.0 alpha:0.35];
}

// ============================================================
// ✅ SYNC PREFS - ESP & AIMBOT
// ============================================================
void ESPSyncFromPrefs(void) {
#ifdef MIZZE_GAME_VN
    constexpr bool legacyModesAvailable = false;
#else
    constexpr bool legacyModesAvailable = true;
#endif
    MizzePrepareMenuPrefs();
    MizzePrepareCompactPrefs();
    const bool espEnabled = ESPPrefsBool(@"ESPEnabled", YES);
    isBox        = espEnabled && ESPPrefsBool(KH_NS("Box"),        YES);
    isHealth     = espEnabled && ESPPrefsBool(KH_NS("Health"),     YES);
    isName       = espEnabled && ESPPrefsBool(KH_NS("Name"),       YES);
    isDis        = espEnabled && ESPPrefsBool(KH_NS("Dis"),        YES);
    isLine       = espEnabled && ESPPrefsBool(KH_NS("Line"), YES);
    isHeadRedDot = espEnabled && ESPPrefsBool(KH_NS("HeadRedDot"), NO);
    isBox3D = false;
    isCleanESP = !isBox3D && ESPPrefsBool(@"CleanESP", YES);
    const auto type = AimModePolicy::ReadType(ESPPrefsFloat(@"AimType", 0));
    const auto activation = AimModePolicy::ReadActivation(ESPPrefsFloat(@"AimActivation", 0));
    if (type != gAimType || activation != gAimActivation) ESPClearAimLock();
    gAimType = type;
    gAimActivation = activation;
    const bool autoFire = legacyModesAvailable && ESPPrefsBool(@"AutoFire", NO);
    if (gAutoFire && !autoFire) AutoFireClear();
    gAutoFire = autoFire;
    isAimNeck = !gAutoFire && type == AimModePolicy::Type::Neck;
    const bool silentEnabled = gAutoFire || (type == AimModePolicy::Type::Silent && ESPPrefsBool(@"SilentAim", NO));
    if (silentEnabled != isSilentAim) {
        gAimLockTarget = 0;
        gAimSmoothedValid = false;
    }
    isSilentAim = silentEnabled;
    isAimMagic = ESPPrefsBool(@"AimMagic", NO);
    SilentAimSetWallbang(isAimMagic);
    gAutoSwap = false;
    gTargetLine = ESPPrefsBool(@"AimTargetLine", YES);
    gRunSpeed = legacyModesAvailable && ESPPrefsBool(@"RunSpeed", NO);
    gRunSpeedValue = ESPPrefsFloat(@"RunSpeedValue", 6);
    if(!gRunSpeed) UpdateRunSpeed(Moudule_Base,false,gRunSpeedValue);
    gGhostMode = legacyModesAvailable && ESPPrefsBool(@"GhostMode", NO);
    GhostModeSetEnabled(gGhostMode);
    if (!ESPPrefsBool(@"FlyHeightRaisedV1", NO)) {
        ESPPrefsSetFloat(@"FlyHeight", PlayerModesControl::Height(ESPPrefsFloat(@"FlyHeight", 3.0f) + 1.0f));
        ESPPrefsSetBool(@"FlyHeightRaisedV1", YES);
    }
    PlayerModesSetEnabled(legacyModesAvailable && ESPPrefsBool(@"Fly", NO),
        legacyModesAvailable && ESPPrefsBool(@"AimLag", NO),
        legacyModesAvailable && ESPPrefsBool(@"FakeLag", NO), ESPPrefsFloat(@"FlyHeight", PlayerModesControl::DefaultHeight));
    PlayerModesSetSpin(legacyModesAvailable && ESPPrefsBool(@"VisualSpin", NO), ESPPrefsFloat(@"VisualSpinSpeed",0.5f));
    showFov       = ESPPrefsBool(@"ShowFov", YES);
    fovPercent    = ESPPrefsFloat(@"SilentFovSize", 18);
    gBalancedRender = ESPPrefsBool(@"BalancedRender", NO);
    silentFovPercent = ESPPrefsFloat(@"SilentFovSize", 18);
    silentAutoConfig = ESPPrefsBool(@"SilentAutoConfig", YES);
    silentHeadPercent = SilentAimPolicy::HeadPercent(ESPPrefsFloat(@"SilentHeadPercent", 75));
    activeSilentFov = SilentAimPolicy::Resolve(false, silentAutoConfig, silentFovPercent, silentMaxDistance).fov;
    silentMaxDistance = ESPPrefsFloat(@"SilentMaxDistance", 100);
    if (!std::isfinite(silentMaxDistance)) silentMaxDistance = 100;
    silentMaxDistance = std::max(10.0f, std::min(150.0f, silentMaxDistance));
    gNoReload = legacyModesAvailable && (gAutoFire || ESPPrefsBool(@"ShootNoReload", NO));
    gFastFire = legacyModesAvailable && !gAutoFire && ESPPrefsBool(@"FastFire", NO);
    SyncWeaponFeatureSwitches(Moudule_Base, gNoReload, gFastFire, gAutoFire);
    gAimSpeed       = ESPPrefsFloat(@"AimSpeed", 260.0f);
    gESPMaxDistance = ESPPrefsFloat(@"ESPMaxDistance", 150.0f);
    if (!std::isfinite(gESPMaxDistance)) gESPMaxDistance = 150;
    if (gESPMaxDistance < 30.0f)  gESPMaxDistance = 30.0f;
    if (gESPMaxDistance > 500.0f) gESPMaxDistance = 500.0f;
    gESPPrefsLoadedOnce = true;
    ++gRenderPrefsRevision;

    isCount = espEnabled && ESPPrefsBool(@"EnemyCount",YES);
}

void ESPClearAimLock(void) {
    gAimLockTarget    = 0;
    gAimSmoothedValid = false;
}

static const NSUInteger kMaxTextLayerPoolSize = 128;

// ============================================================
// STRUCT COW (GIỮ NGUYÊN)
// ============================================================
struct COW_GamePlay_IHAAMHPPLMG_o {
    uint32_t NBPDJAAAFBH;
    uint32_t JEDDPHIHGKL;
    uint8_t  IOICFFEKAIL;
    uint8_t  PHAFNFOFFDB;
    uint64_t BNFAIDHEHOM;
};

COW_GamePlay_IHAAMHPPLMG_o originalPlayerID;
BOOL hasSavedOriginalID = false;

static uint64_t cachedMatchGame  = 0;
static uint64_t cachedCamera     = 0;
static uint64_t cachedMatch      = 0;

typedef struct {
    int playerCount;
    int botCount;
    bool inMatch;
    bool firing;
    int  firingRaw;
    bool scoping;
    int aimState;
    int autoFireState;
} ESPFrameStats;

static NSString *AimStateDescription(int state) {
    switch (state) {
        case 1: return @"chờ bắn/ngắm";
        case 2: return @"chưa có mục tiêu trong FOV";
        case 3: return @"không ghi được góc";
        case 4: return @"đã ghi góc";
        case 5: return @"mục tiêu/trạng thái đã đổi";
        case 6: return @"chỉ ghi được góc chính";
        case 7: return @"silent: chờ địch hiện";
        case 8: return @"silent: đã chọn mục tiêu";
        case 9: return @"silent: bản game/vũ khí chưa hỗ trợ";
        case 10: {
            const auto failure = SilentAimLastFailure();
            if (failure.operation && failure.operation[0])
                return [NSString stringWithFormat:@"silent: %s (Mach %d)", failure.operation, failure.code];
            return @"silent: iOS không cho cài xử lý phát bắn";
        }
        default: return @"chờ dữ liệu trận";
    }
}

static inline float Clamp01f(float v) {
    if (!std::isfinite(v)) return 0.0f;
    return v < 0.0f ? 0.0f : (v > 1.0f ? 1.0f : v);
}

static inline void ESPReleasePath(CGMutablePathRef p) { if (p) CGPathRelease(p); }

static inline ESPGeometryBuffers ESPGeometryBuffersCreate(void) {
    ESPGeometryBuffers b{};
    if (isBox) {
        b.boxBotPath = CGPathCreateMutable();
        b.boxPlayerPath = CGPathCreateMutable();
    }
    if (isBox || isHeadRedDot) b.boxKnockPath = CGPathCreateMutable();
    if (isLine) b.snaplinePath = CGPathCreateMutable();

    b.boxBotDirty = b.axisYDirty = NO;
    b.hpBackgroundDirty = b.hpFillDirty = b.hpCriticalDirty = NO;
    b.aimAssistDirty = b.alertDirty = NO;
    return b;
}

static inline void ESPGeometryBuffersRelease(ESPGeometryBuffers *b) {
    if (!b) return;
    ESPReleasePath(b->boxBotPath);
    ESPReleasePath(b->axisYPath);
    ESPReleasePath(b->boxPlayerPath);
    ESPReleasePath(b->axisXPath);
    ESPReleasePath(b->boxKnockPath);
    ESPReleasePath(b->axisZPath);

    ESPReleasePath(b->snaplinePath);
    ESPReleasePath(b->hpBackgroundPath);
    ESPReleasePath(b->hpFillPath);
    ESPReleasePath(b->hpWarningPath);
    ESPReleasePath(b->hpCriticalPath);
    ESPReleasePath(b->hpHighlightPath);
    ESPReleasePath(b->aimAssistPath);
    ESPReleasePath(b->alertPath);
}

static inline void ApplyPath(CAShapeLayer *layer, CGMutablePathRef path, bool dirty) {
    if (!layer) return;
    layer.path = (dirty && path) ? path : nil;
}

static inline void ESPAddSnapline(CGMutablePathRef path, CGPoint start, CGPoint end) {
    if (!path) return;
    if (!std::isfinite(start.x) || !std::isfinite(start.y) ||
        !std::isfinite(end.x) || !std::isfinite(end.y)) return;
    CGPathMoveToPoint(path, NULL, start.x, start.y);
    CGPathAddLineToPoint(path, NULL, end.x, end.y);
}

static inline CGFloat SmoothDeltaCGFloat(CGFloat current, CGFloat target, CGFloat alpha, CGFloat deadzone) {
    const CGFloat diff = target - current;
    if (std::fabs(diff) < deadzone) return current;
    return current + diff * alpha;
}

static inline bool ComputeStabilizedBoxRect(uint64_t pawnKey, uint64_t frameId,
                                        const Vector3 &headPos, const Vector3 &hipPos,
                                        float *matrix, CGFloat vw, CGFloat vh,
                                        CGFloat vpW, CGFloat vpH, CGRect *outRect) {
    if (!outRect || !matrix || vw <= (CGFloat)1.0 || vh <= (CGFloat)1.0) return false;
    if (!std::isfinite(headPos.x) || !std::isfinite(headPos.y) || !std::isfinite(headPos.z) ||
        !std::isfinite(hipPos.x) || !std::isfinite(hipPos.y) || !std::isfinite(hipPos.z)) return false;

    const Vector3 scTop = WorldToScreenLayer({headPos.x, headPos.y + 0.16f, headPos.z}, matrix, vpW, vpH, vw, vh);
    const Vector3 scBot = WorldToScreenLayer({hipPos.x, hipPos.y - 0.72f, hipPos.z}, matrix, vpW, vpH, vw, vh);
    if (scTop.z <= 0.001f || scBot.z <= 0.001f) return false;
    if (!std::isfinite(scTop.x) || !std::isfinite(scTop.y) ||
        !std::isfinite(scBot.x) || !std::isfinite(scBot.y)) return false;

    const CGFloat rawH = static_cast<CGFloat>(scBot.y - scTop.y);
    if (rawH <= (CGFloat)4.0 || rawH > vh * (CGFloat)1.5) return false;

    const CGFloat h = std::min<CGFloat>(vh * (CGFloat)0.88, rawH);
    const CGFloat w = std::max<CGFloat>((CGFloat)6.0, h * (CGFloat)0.48);
    const CGFloat x = static_cast<CGFloat>(scTop.x) - w * (CGFloat)0.5;
    const CGFloat y = static_cast<CGFloat>(scTop.y);
    const CGRect rawRect = CGRectMake(x, y, w, h);

    SmoothedBoxEntry &entry = gSmoothedBoxes[pawnKey];
    if (!entry.valid || (frameId > entry.lastSeenFrame && frameId - entry.lastSeenFrame > 6)) {
        entry.rect = rawRect;
        entry.valid = true;
        entry.lastSeenFrame = frameId;
        *outRect = rawRect;
        return true;
    }

    const CGFloat heightRatioChange = std::fabs(rawRect.size.height - entry.rect.size.height) /
                                    std::max<CGFloat>((CGFloat)1.0, entry.rect.size.height);
    const CGFloat alpha = (heightRatioChange > (CGFloat)0.25) ? (CGFloat)0.12 : (CGFloat)0.22;
    const CGFloat deadzone = (CGFloat)1.2;

    entry.rect = CGRectMake(
        SmoothDeltaCGFloat(entry.rect.origin.x, rawRect.origin.x, alpha, deadzone),
        SmoothDeltaCGFloat(entry.rect.origin.y, rawRect.origin.y, alpha, deadzone),
        SmoothDeltaCGFloat(entry.rect.size.width, rawRect.size.width, alpha, deadzone),
        SmoothDeltaCGFloat(entry.rect.size.height, rawRect.size.height, alpha, deadzone)
    );
    entry.lastSeenFrame = frameId;
    *outRect = entry.rect;
    return true;
}

static inline void CleanupStaleSmoothedBoxes(uint64_t frameId) {
    for (auto it = gSmoothedBoxes.begin(); it != gSmoothedBoxes.end(); ) {
        if (frameId > it->second.lastSeenFrame && frameId - it->second.lastSeenFrame > 15) {
            it = gSmoothedBoxes.erase(it);
        } else {
            ++it;
        }
    }
}

static inline void BuildTopHorizontalHealthPaths(const std::vector<TopHealthBarItem> &items,
                                                 CGMutablePathRef *outFramePath,
                                                 CGMutablePathRef *outFillPath) {
    if (!outFramePath || !outFillPath) return;
    *outFramePath = NULL;
    *outFillPath = NULL;
    if (!isHealth || items.empty()) return;

    CGMutablePathRef framePath = CGPathCreateMutable();
    CGMutablePathRef fillPath = CGPathCreateMutable();
    bool hasAny = false;

    for (const auto &item : items) {
        if (!std::isfinite(item.centerX) || !std::isfinite(item.topY)) continue;
        const float ratio = Clamp01f(item.ratio);
        if (ratio <= 0.0f) continue;

        const CGFloat baseW = (std::isfinite(item.refWidth) && item.refWidth > (CGFloat)0.0) ? item.refWidth : (CGFloat)36.0;
        const CGFloat barW = std::min<CGFloat>((CGFloat)52.0, std::max<CGFloat>((CGFloat)30.0, baseW * (CGFloat)0.95));
        const CGFloat barH = (CGFloat)2.4;
        const CGFloat gapAboveTop = (CGFloat)4.5;

        const CGFloat barX = item.centerX - barW * (CGFloat)0.5;
        const CGFloat barY = item.topY - gapAboveTop - barH;
        CGPathAddRect(framePath, NULL, CGRectMake(barX, barY, barW, barH));

        const CGFloat fillW = std::max<CGFloat>((CGFloat)1.2, std::min<CGFloat>(barW, barW * static_cast<CGFloat>(ratio)));
        CGPathAddRect(fillPath, NULL, CGRectMake(barX, barY, fillW, barH));
        hasAny = true;
    }

    if (hasAny) {
        *outFramePath = framePath;
        *outFillPath = fillPath;
    } else {
        CGPathRelease(framePath);
        CGPathRelease(fillPath);
    }
}

static inline BOOL RenderFOVCirclePath(CGMutablePathRef path,
                                        CGFloat vw, CGFloat vh,
                                        BOOL aiming, float fov) {
    if (!aiming || fov <= 0) return NO;
    CGPathAddArc(path, NULL, vw / 2.0f, vh / 2.0f, fov, 0, M_PI * 2, YES);
    return YES;
}

// ─────────────────────────────────────────────
// MARK: - ESP_View Interface
// ─────────────────────────────────────────────
@interface _0xDAB2826 ()
@property (nonatomic, strong) CADisplayLink          *displayLink;
@property (nonatomic, strong) UILabel *enemyCountLabel;
@property (nonatomic, strong) CAShapeLayer           *boxLayer;
@property (nonatomic, strong) CAShapeLayer           *snaplineLayer;
@property (nonatomic, strong) CAShapeLayer           *hpBackgroundLayer;
@property (nonatomic, strong) CAShapeLayer           *hpFillLayer;
@property (nonatomic, strong) CAShapeLayer *hpWarningLayer;
@property (nonatomic, strong) CAShapeLayer *hpCriticalLayer;
@property (nonatomic, strong) CAShapeLayer *hpHighlightLayer;
@property (nonatomic, strong) CAShapeLayer           *aimAssistLayer;
@property (nonatomic, strong) CAShapeLayer           *alertLayer;
@property (nonatomic, strong) CAShapeLayer           *fovLayer;
@property (nonatomic, strong) CAShapeLayer *ghostLayer;
@property (nonatomic, strong) NSMutableArray<CATextLayer *> *textLayerPool;
@property (nonatomic, assign) NSUInteger              activeTextLayerCount;

@property (nonatomic, strong) CAShapeLayer *boxBotLayer;
@property (nonatomic, strong) CAShapeLayer *boxPlayerLayer;
@property (nonatomic, strong) CAShapeLayer *axisYLayer;
@property (nonatomic, strong) CAShapeLayer *axisXLayer;
@property (nonatomic, strong) CAShapeLayer *boxKnockLayer;
@property (nonatomic, strong) CAShapeLayer *axisZLayer;
@property (nonatomic, assign) CFTimeInterval nextProcessCheck;
@property (nonatomic, assign) CFTimeInterval nextRenderTime;
@property (nonatomic, assign) NSUInteger appliedRenderRevision;
@property (nonatomic, assign) CGSize lastFovSize;
@property (nonatomic, assign) float lastFovRadius;
@end

// ─────────────────────────────────────────────
// MARK: - ESP_View Implementation
// ─────────────────────────────────────────────
@implementation _0xDAB2826

- (void)showMenu              { }
- (void)hideMenu              { }
- (void)centerMenu            { }
- (void)handlePan:(UIPanGestureRecognizer *)g { }

static void ESPTextCallback(void *ctx, NSString *str, CGRect frame,
                                UIColor *color, CGFloat fontSize, BOOL leftAligned) {
    (void)color;
    if (!ctx || !str) return;
    _0xDAB2826 *view = (__bridge _0xDAB2826 *)ctx;

    CGRect f = CGRectMake(frame.origin.x,
                          frame.origin.y,
                          frame.size.width,
                          frame.size.height);

    CGFloat baseSize = (fontSize > (CGFloat)0.0) ? fontSize : (CGFloat)8.0;
    CGFloat thinSize = std::min<CGFloat>(baseSize, (CGFloat)8.0);
    [view addText:str frame:f
            color:ESVCyanSampleColor()
         fontSize:thinSize leftAligned:leftAligned];
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    self.userInteractionEnabled = NO;
    self.backgroundColor        = UIColor.clearColor;
    self.clipsToBounds = YES;
    self.textLayerPool          = [NSMutableArray array];

    [self configureRenderingLayers];

    self.enemyCountLabel = [UILabel new];
    self.enemyCountLabel.textAlignment = NSTextAlignmentCenter;
    self.enemyCountLabel.font = [UIFont monospacedDigitSystemFontOfSize:14.0f weight:UIFontWeightLight];
    self.enemyCountLabel.textColor = ESVCyanSampleColor();
    self.enemyCountLabel.backgroundColor = UIColor.clearColor;
    self.enemyCountLabel.layer.shadowOpacity = 0.0f;
    self.enemyCountLabel.hidden = YES;
    [self addSubview:self.enemyCountLabel];
#ifdef MIZZE_INJECTED
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(applicationWillResignActive:)
                                              name:UIApplicationWillResignActiveNotification object:nil];
#endif
    return self;
}

- (void)applicationWillResignActive:(NSNotification *)notification {
    GhostModeCancel(); PlayerModesCancel();
    AutoFireClear(); SilentAimClearTarget();
    [self clearAllContent];
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (!self.window) {
        GhostModeCancel(); PlayerModesCancel();
        AutoFireClear(); SilentAimClearTarget();
        [self.displayLink invalidate];
        self.displayLink = nil;
        [self clearAllContent];
        return;
    }
    if (!self.displayLink) {
        self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:KH_SEL("updateFrame")];
        self.appliedRenderRevision = 0;
        self.nextProcessCheck = 0;
        self.nextRenderTime = 0;
        [self.displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.superview) self.frame = self.superview.bounds;
}

- (void)setupModuleBase {
    Moudule_Base = (uint64_t)GetGameModule_Base((char *)KH_STR(MIZZE_GAME_PROCESS_NAME));
}

- (CAShapeLayer *)makeShapeLayer:(UIColor *)stroke fill:(UIColor *)fill
                        lineWidth:(CGFloat)lw zPos:(CGFloat)z {
    CAShapeLayer *l   = [CAShapeLayer layer];
    l.strokeColor     = stroke ? stroke.CGColor : nil;
    l.fillColor       = fill   ? fill.CGColor   : UIColor.clearColor.CGColor;
    l.lineWidth       = lw;
    l.lineJoin        = kCALineJoinMiter;
    l.lineCap         = kCALineCapButt;
    l.contentsScale   = UIScreen.mainScreen.scale;
    l.zPosition       = z;
    l.allowsEdgeAntialiasing = NO;
    l.shadowOpacity = 0;
    l.actions = @{ KH_NS("path"): NSNull.null };
    return l;
}

- (void)configureRenderingLayers {
    UIColor *white       = ESPWhiteHealthFillColor();
    UIColor *hpFrameCol  = ESPWhiteHealthFrameColor();
    UIColor *hpGreen     = [UIColor colorWithRed:0.20 green:0.86 blue:0.35 alpha:0.96];
    UIColor *knockRed    = [UIColor colorWithRed:0.96 green:0.20 blue:0.24 alpha:0.96];

    self.axisZLayer      = [self makeShapeLayer:knockRed fill:nil lineWidth:0.65f zPos:1];
    self.boxKnockLayer   = [self makeShapeLayer:white fill:nil lineWidth:0.80f zPos:3];

    self.axisYLayer      = [self makeShapeLayer:white fill:nil lineWidth:0.70f zPos:1];
    self.axisXLayer      = [self makeShapeLayer:white fill:nil lineWidth:0.70f zPos:1];

    self.boxBotLayer     = [self makeShapeLayer:white fill:nil lineWidth:0.80f zPos:3];
    self.boxPlayerLayer  = [self makeShapeLayer:white fill:nil lineWidth:0.80f zPos:3];

    self.fovLayer        = [self makeShapeLayer:[UIColor colorWithWhite:1.0 alpha:0.65] fill:nil lineWidth:0.80f zPos:7];
    self.ghostLayer      = [self makeShapeLayer:hpGreen fill:nil lineWidth:1.2f zPos:7];

    self.snaplineLayer   = [self makeShapeLayer:white fill:nil lineWidth:0.60f zPos:1];
    self.hpWarningLayer  = [self makeShapeLayer:knockRed fill:nil lineWidth:0.68f zPos:1.5];

    self.boxLayer        = [self makeShapeLayer:white fill:nil lineWidth:0.80f zPos:3];

    self.hpBackgroundLayer = [self makeShapeLayer:hpFrameCol fill:hpFrameCol lineWidth:0.50f zPos:4.5];
    self.hpFillLayer       = [self makeShapeLayer:nil fill:white lineWidth:0 zPos:5];
    self.hpCriticalLayer = [self makeShapeLayer:nil fill:UIColor.clearColor lineWidth:0 zPos:5.5];
    self.hpCriticalLayer.hidden = YES;
    self.hpHighlightLayer= nil;

    self.aimAssistLayer  = [self makeShapeLayer:white fill:nil lineWidth:0.75f zPos:7];

    for (CAShapeLayer *l in @[self.aimAssistLayer, self.ghostLayer, self.hpWarningLayer, self.hpBackgroundLayer, self.hpCriticalLayer, self.fovLayer, self.snaplineLayer, self.boxLayer,
                               self.hpFillLayer, self.boxBotLayer, self.boxPlayerLayer, self.axisYLayer, self.axisXLayer, self.axisZLayer, self.boxKnockLayer]) {
        [self.layer addSublayer:l];
    }
}

- (void)resetTextLayers {
    for (CATextLayer *l in self.textLayerPool) l.hidden = YES;
    self.activeTextLayerCount = 0;
}

- (CATextLayer *)dequeueTextLayer {
    CATextLayer *layer;
    if (self.activeTextLayerCount < self.textLayerPool.count) {
        layer = self.textLayerPool[self.activeTextLayerCount];
    } else if (self.textLayerPool.count < kMaxTextLayerPoolSize) {
        layer = [CATextLayer layer];
        layer.contentsScale = UIScreen.mainScreen.scale;
        layer.alignmentMode = kCAAlignmentCenter;
        layer.shadowOpacity = 0.0f;
        layer.actions = @{ @"position":NSNull.null, @"bounds":NSNull.null, @"string":NSNull.null, @"hidden":NSNull.null };
        [self.textLayerPool addObject:layer];
        [self.layer addSublayer:layer];
    } else {
        return nil;
    }
    layer.hidden = NO;
    self.activeTextLayerCount++;
    return layer;
}

- (void)addText:(NSString *)text frame:(CGRect)frame color:(UIColor *)color
       fontSize:(CGFloat)fontSize leftAligned:(BOOL)leftAligned {
    if (!text.length) return;
    CGFloat fs        = (fontSize > 0) ? fontSize : 8.0f;
    CATextLayer *l    = [self dequeueTextLayer];
    if (!l) return;
    if (![l.string isEqual:text]) l.string = text;
    l.frame           = frame;
    l.foregroundColor = color ? color.CGColor : ESVCyanSampleColor().CGColor;
    if (l.fontSize != fs || !l.font) {
        l.fontSize = fs;
        l.font = (__bridge CFTypeRef)[UIFont systemFontOfSize:fs weight:UIFontWeightLight];
    }
    l.alignmentMode   = leftAligned ? kCAAlignmentLeft : kCAAlignmentCenter;
}

- (void)applyRenderPreferences {
    if (self.appliedRenderRevision == gRenderPrefsRevision) return;
    self.appliedRenderRevision = gRenderPrefsRevision;

    UIColor *espWhite   = ESPWhiteHealthFillColor();
    UIColor *hpFrameCol = ESPWhiteHealthFrameColor();
    UIColor *knockRed   = [UIColor colorWithRed:0.96 green:0.20 blue:0.24 alpha:0.96];

    self.boxBotLayer.strokeColor = self.boxPlayerLayer.strokeColor = self.boxKnockLayer.strokeColor = self.boxLayer.strokeColor = espWhite.CGColor;
    self.axisXLayer.strokeColor = espWhite.CGColor;
    self.axisYLayer.strokeColor = espWhite.CGColor;
    self.axisZLayer.strokeColor = knockRed.CGColor;

    self.snaplineLayer.strokeColor = espWhite.CGColor;
    self.snaplineLayer.lineWidth = 0.60f;
    self.hpWarningLayer.strokeColor = knockRed.CGColor;
    self.hpWarningLayer.lineWidth = 0.68f;
    self.hpBackgroundLayer.strokeColor = hpFrameCol.CGColor;
    self.hpBackgroundLayer.fillColor = hpFrameCol.CGColor;
    self.hpFillLayer.fillColor = espWhite.CGColor;
    self.hpCriticalLayer.hidden = YES;

    self.fovLayer.strokeColor = [UIColor colorWithWhite:1.0 alpha:0.65].CGColor;
    self.fovLayer.lineWidth = 0.80f;
    self.fovLayer.opacity = 0.85f;

    for (CAShapeLayer *layer in @[self.boxBotLayer, self.boxPlayerLayer, self.boxKnockLayer, self.boxLayer]) {
        layer.lineWidth = 0.80f;
        layer.opacity = 0.95f;
    }
    for (CAShapeLayer *layer in @[self.axisYLayer, self.axisXLayer, self.axisZLayer]) {
        layer.lineWidth = 0.70f;
        layer.opacity = 0.90f;
    }

    const float fps = gBalancedRender ? 30.0f : 60.0f;
    if (@available(iOS 15.0, *)) self.displayLink.preferredFrameRateRange = CAFrameRateRangeMake(fps, fps, fps);
    else self.displayLink.preferredFramesPerSecond = (NSInteger)fps;
}

- (void)updateFovCircle {
    const CGFloat vw = self.bounds.size.width, vh = self.bounds.size.height;
    if (!showFov || vw <= 0 || vh <= 0) { self.fovLayer.path = nil; return; }
    const float radius = gAimType == AimModePolicy::Type::Silent ? SilentAimSelection::Radius(vw, vh, activeSilentFov) :
        AimSelection::Radius(vw, vh, fovPercent);
    if (self.fovLayer.path && CGSizeEqualToSize(self.lastFovSize, self.bounds.size) && self.lastFovRadius == radius) return;
    CGMutablePathRef path = CGPathCreateMutable();
    RenderFOVCirclePath(path, vw, vh, YES, radius);
    self.fovLayer.path = path;
    CGPathRelease(path);
    self.lastFovSize = self.bounds.size;
    self.lastFovRadius = radius;
}

- (void)updateFrame {
    if (!self.window) return;
#ifdef MIZZE_INJECTED
    if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
        GhostModeCancel(); PlayerModesCancel();
        [self clearAllContent]; return;
    }
#endif

    @autoreleasepool {
        ++gFrameCounter;
        gTopHealthBars.clear();
        const CFTimeInterval now = CACurrentMediaTime();
        BeginTransformFrame();
        if (now >= self.nextProcessCheck) {
            self.nextProcessCheck = now + 1.0;
            [self setupModuleBase];
        }

        if (!gESPPrefsLoadedOnce) {
            ESPSyncFromPrefs();
        }
        gGhostInstall = GhostModeUpdate(Moudule_Base);
        gPlayerModesInstall = PlayerModesUpdate(Moudule_Base);
        if (now >= gNextGhostRead) {
            gNextGhostRead = now + 0.1;
            gGhostSnapshot = GhostModeRead();
        }
        self.ghostLayer.path = nil;
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        [self applyRenderPreferences];
        if (!isVaildPtr(Moudule_Base)) {
            [self clearAllContent];
            [self updateFovCircle];
            [CATransaction commit];
            return;
        }
        self.activeTextLayerCount = 0;

        CGFloat vw    = self.bounds.size.width;
        CGFloat vh    = self.bounds.size.height;
        CGFloat scale = self.contentScaleFactor > 0.01f ? self.contentScaleFactor : 1.0f;
        CGFloat vpW   = vw * scale;
        CGFloat vpH   = vh * scale;

        ESPGeometryBuffers buffers = ESPGeometryBuffersCreate();
        ESPFrameStats stats = [self renderESPWithBuffers:&buffers
                                               viewWidth:vw viewHeight:vh
                                           matrixVpWidth:vpW matrixVpHeight:vpH];

        CGMutablePathRef topHpBgPath = NULL;
        CGMutablePathRef topHpFillPath = NULL;
        BuildTopHorizontalHealthPaths(gTopHealthBars, &topHpBgPath, &topHpFillPath);

        self.snaplineLayer.path = nil;
        self.hpBackgroundLayer.path = topHpBgPath;
        self.hpFillLayer.path = topHpFillPath;
        self.hpCriticalLayer.path = nil;
        self.boxKnockLayer.path = nil;
        self.axisZLayer.path = nil;
        self.boxBotLayer.path = nil;
        self.boxPlayerLayer.path = nil;
        self.axisYLayer.path = nil;
        self.axisXLayer.path = nil;
        self.boxLayer.path = nil;
        self.hpWarningLayer.path = nil;
        self.aimAssistLayer.path = nil;

        ApplyPath(self.snaplineLayer,     buffers.snaplinePath,     buffers.snaplineDirty);

        ApplyPath(self.boxKnockLayer,     buffers.boxKnockPath,     buffers.boxKnockDirty);
        ApplyPath(self.axisZLayer,        buffers.axisZPath,        buffers.axisZDirty);
        ApplyPath(self.boxBotLayer,       buffers.boxBotPath,       buffers.boxBotDirty);
        ApplyPath(self.boxPlayerLayer,    buffers.boxPlayerPath,    buffers.boxPlayerDirty);
        ApplyPath(self.axisYLayer,        buffers.axisYPath,        buffers.axisYDirty);
        ApplyPath(self.axisXLayer,        buffers.axisXPath,        buffers.axisXDirty);

        ApplyPath(self.hpWarningLayer,  buffers.aimAssistPath,    buffers.aimAssistDirty);
        ESPGeometryBuffersRelease(&buffers);
        ESPReleasePath(topHpBgPath);
        ESPReleasePath(topHpFillPath);
        CleanupStaleSmoothedBoxes(gFrameCounter);

        for (NSUInteger i = self.activeTextLayerCount; i < self.textLayerPool.count; ++i)
            self.textLayerPool[i].hidden = YES;

        if (!stats.inMatch) {
            [self clearAllContent];
        }

        const int totalEnemies = stats.playerCount + stats.botCount;
        self.enemyCountLabel.frame = CGRectMake(vw * 0.5f - 54.0f, self.safeAreaInsets.top + 22.0f, 108.0f, 18.0f);
        self.enemyCountLabel.hidden = !stats.inMatch || !isCount;
        self.enemyCountLabel.text = totalEnemies > 0 ? [NSString stringWithFormat:@"%d", totalEnemies] : @"@lemonade";

        [self updateFovCircle];
        [CATransaction commit];
        const CFTimeInterval finished = CACurrentMediaTime();
#ifndef MIZZE_INJECTED
        HUDRecordFrame((finished - now) * 1000, totalEnemies,
                       AimStateDescription(stats.aimState));
#endif
    }
}

- (void)drawGhostAnchor:(Vector3)anchor matrix:(float *)matrix width:(CGFloat)vw height:(CGFloat)vh
               vpWidth:(CGFloat)vpW vpHeight:(CGFloat)vpH {
    Vector3 corners[8], projected[8];
    for (int i = 0; i < 8; ++i) {
        corners[i] = {anchor.x + ((i & 1) ? 0.18f : -0.18f),
            anchor.y + ((i & 2) ? 0.36f : 0), anchor.z + ((i & 4) ? 0.18f : -0.18f)};
        projected[i] = WorldToScreenLayer(corners[i], matrix, vpW, vpH, vw, vh);
    }
    CGMutablePathRef path = CGPathCreateMutable();
    for (int i = 0; i < 8; ++i) for (int bit : {1,2,4}) {
        if (i & bit) continue;
        const auto a = projected[i], b = projected[i | bit];
        if (a.z <= 0.001f || b.z <= 0.001f || !std::isfinite(a.x) || !std::isfinite(a.y) ||
            !std::isfinite(b.x) || !std::isfinite(b.y)) continue;
        CGPathMoveToPoint(path, NULL, a.x, a.y);
        CGPathAddLineToPoint(path, NULL, b.x, b.y);
    }
    self.ghostLayer.path = path;
    CGPathRelease(path);
}

- (void)clearAllContent {
    gSmoothedBoxes.clear();
    gTopHealthBars.clear();
    self.enemyCountLabel.hidden = YES;
    self.ghostLayer.path = nil;
    AutoFireClear();
    SilentAimSetEnabled(false);
    ResetWeaponFeatures();
    SetMatchReady(NO);
    gAimLockTarget      = 0;
    gAimLockedHead      = {};
    gAimSmoothedValid   = false;
    self.boxKnockLayer.path = self.axisZLayer.path = self.fovLayer.path = nil;
    self.hpWarningLayer.path = self.hpCriticalLayer.path = nil;
    self.boxLayer.path = self.snaplineLayer.path = self.axisYLayer.path = self.axisXLayer.path = self.boxBotLayer.path = self.boxPlayerLayer.path = nil;
    self.hpBackgroundLayer.path = nil;
    self.hpFillLayer.path = nil;
    self.aimAssistLayer.path = self.alertLayer.path = nil;
    [self resetTextLayers];
}

- (void)dealloc {
    GhostModeCancel(); PlayerModesCancel();
    AutoFireClear();
    SilentAimSetEnabled(false);
    ResetWeaponFeatures();
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_displayLink invalidate];
    _displayLink = nil;
}

static inline bool IsZeroVec(const Vector3 &v) {
    return v.x == 0.0f && v.y == 0.0f && v.z == 0.0f;
}

bool get_IsBot(uint64_t player) {
    if (!isVaildPtr(player)) return false;
    return ReadAddr<uint8_t>(player + (uint64_t)kIsClientBot) != 0;
}

bool get_IsKnockedDown(uint64_t player) {
    if (!isVaildPtr(player)) return false;
    if (get_CurHP(player) <= 0) return false;
    uint64_t phx = ReadAddr<uint64_t>(player + kMyPhysXData);
    if (isVaildPtr(phx)) {
        uint64_t ghg = ReadAddr<uint64_t>(phx + (uint64_t)kPhxNpeononogeo);
        if (isVaildPtr(ghg) && ReadAddr<uint32_t>(ghg + (uint64_t)kGhgState) == 8)
            return true;
    }
    return ReadAddr<uint8_t>(player + kKnocked) != 0;
}

bool get_IsScoping(uint64_t p) { return isVaildPtr(p) && AimSelection::ScopeState(GetDataUInt16(p, 12)); }

#ifdef MIZZE_KERNEL_BACKEND
extern void HUDUpdateKernelStatus(NSString *message);
static void RecordKernelAimFrame(const ESPFrameStats &stats, bool selected) {
    NSString *reason = @"Đang kiểm tra mục tiêu";
    if (gAimType == AimModePolicy::Type::Silent) {
        SilentAimFailure failure = SilentAimLastFailure();
        NSString *spread = SilentAimModifierInstalled()
            ? [NSString stringWithFormat:@" Khoá spread: BẬT (%llu viên đã giữ hướng).",
                static_cast<unsigned long long>(SilentAimModifierFixes())]
            : @" Khoá spread: TẮT (slot 11 chưa khớp).";
        if (stats.aimState == 8)
            reason = [NSString stringWithFormat:@"Silent đã cài callback, đã đổi hướng đạn %llu lần.%@",
                static_cast<unsigned long long>(SilentAimRedirectCount()), spread];
        else if (stats.aimState == 7)
            reason = [NSString stringWithFormat:@"Silent đã cài callback, đang chờ mục tiêu trong FOV.%@", spread];
        else if (failure.operation && failure.operation[0])
            reason = [NSString stringWithFormat:@"Silent: %s — lỗi %d (%s).", failure.operation,
                failure.code, mach_error_string(failure.code)];
        else reason = @"Silent chưa khớp chữ ký mã hoặc slot xử lý của game.";
    }
    else if (gAimActivation == AimModePolicy::Activation::Off) reason = @"AIM đang tắt";
    else if (stats.aimState == 1) reason = @"Chưa đủ điều kiện kích hoạt";
    else if (!selected) reason = @"Chưa chọn được mục tiêu trong FOV";
    else if (!KernelAimWriteReady()) reason = @"Chưa xác minh bảng trang để ghi aim";
    else if (stats.aimState == 4) reason = @"Đã ghi cả hai góc aim";
    else if (stats.aimState == 6) reason = @"Ghi được góc chính, góc phụ thất bại";
    else if (stats.aimState == 3) reason = @"Lệnh ghi góc aim chưa thành công";
    else if (stats.aimState == 5) reason = @"Mục tiêu không vượt qua kiểm tra HP/hiển thị";
    NSString *message = [NSString stringWithFormat:@"%@\nLoại=%d, kích hoạt=%d, bắn=%d, ngắm=%d, mục tiêu=%d, quyền ghi=%d, mã=%d.",
        reason, static_cast<int>(gAimType), static_cast<int>(gAimActivation), stats.firing, stats.scoping,
        selected, KernelAimWriteReady(), stats.aimState];
    HUDRecordAimStatus(message, stats.aimState >= 2);
}
#endif

- (ESPFrameStats)renderESPWithBuffers:(ESPGeometryBuffers *)buffers
                            viewWidth:(CGFloat)vw viewHeight:(CGFloat)vh
                        matrixVpWidth:(CGFloat)vpW matrixVpHeight:(CGFloat)vpH {
    ESPFrameStats stats = {};
    struct SilentFrame {
        bool published = false;
        ~SilentFrame() {
            if (isSilentAim && !published) SilentAimClearTarget();
            if (gAutoFire && !published) AutoFireClear();
        }
    } silentFrame;
    if (!buffers || !isVaildPtr(Moudule_Base)) {
        cachedMatchGame = cachedMatch = cachedCamera = 0;
        return stats;
    }
    const uint64_t matchGame = getMatchGame(Moudule_Base);
    if (!isVaildPtr(matchGame)) {
#ifdef MIZZE_KERNEL_BACKEND
        HUDUpdateKernelStatus(@"Đã đọc Unity, đang chờ dữ liệu GameFacade FFVN.");
#endif
        cachedMatchGame = cachedMatch = cachedCamera = 0;
        return stats;
    }
    const uint64_t match = getMatch(matchGame);
    const bool sameMatch = match == cachedMatch;
    cachedMatchGame = matchGame;
    cachedMatch = match;
    cachedCamera = CameraMain(matchGame);
    if (!isVaildPtr(cachedCamera) || !isVaildPtr(match)) {
#ifdef MIZZE_KERNEL_BACKEND
        HUDUpdateKernelStatus(@"Đã đọc GameFacade, đang chờ trận và camera.");
#endif
        return stats;
    }

    const uint64_t local = getLocalPlayer(match);
    if (!isVaildPtr(local) || get_CurHP(local) <= 0) {
#ifdef MIZZE_KERNEL_BACKEND
        HUDUpdateKernelStatus(@"Đã đọc trận, đang chờ người chơi và HP.");
#endif
        return stats;
    }
    const uint64_t camTransform = ReadAddr<uint64_t>(local + kMainCameraTransform);
    if (!isVaildPtr(camTransform)) return stats;
    const Vector3 myLoc = getPositionExt(camTransform);
    if (IsZeroVec(myLoc) || !std::isfinite(myLoc.x) || !std::isfinite(myLoc.y) || !std::isfinite(myLoc.z)) return stats;

    const uint64_t dict = ReadAddr<uint64_t>(match + kMatchPlayerDict);
    if (!isVaildPtr(dict)) return stats;
    const int count = ReadAddr<int>(dict + kDictCount);
    const uint64_t entries = ReadAddr<uint64_t>(dict + kDictEntries);
    if (!isVaildPtr(entries)) return stats;
    const int capacity = ReadAddr<int>(entries + kIl2CppArrayMaxLength);
    if (capacity <= 0 || capacity > 256 || count < 0 || count > capacity) return stats;
    std::array<uint8_t, 256 * kDictEntryStrideBytePlayer> snapshot{};
    if (count && !_read((long)(entries + kIl2CppArrayItems), snapshot.data(),
                       count * kDictEntryStrideBytePlayer)) return stats;

    cachedCamera = CameraMain(matchGame);
    float *matrix = GetViewMatrix(cachedCamera);
    if (!matrix) return stats;
    stats.inMatch = true;
    SetMatchReady(YES);
    if (gGhostMode && gGhostSnapshot.active && gGhostSnapshot.match == match && gGhostSnapshot.local == local)
        [self drawGhostAnchor:gGhostSnapshot.anchor matrix:matrix width:vw height:vh vpWidth:vpW vpHeight:vpH];
    UpdateWeaponFeatures(Moudule_Base, gNoReload, gFastFire, gAutoFire);
    UpdateRunSpeed(Moudule_Base,gRunSpeed,gRunSpeedValue);
    self.aimAssistLayer.path = nil;

    stats.firingRaw = get_FiringPRIState(local);
    stats.firing    = GamePRI::Firing(stats.firingRaw);
    stats.scoping   = get_IsScoping(local);
    const auto silentConfig = SilentAimPolicy::Resolve(stats.scoping, silentAutoConfig, silentFovPercent, silentMaxDistance);
    activeSilentFov = silentConfig.fov;
    const float activeSilentDistance = silentConfig.distance;
    const bool triggerActive = gAimType != AimModePolicy::Type::Silent && !get_IsKnockedDown(local) &&
        AimModePolicy::Triggered(gAimActivation, stats.firing, stats.scoping);
    stats.aimState = triggerActive ? 2 : 1;

    const bool sameLocal = sameMatch && (local == gAimLocalPlayer);
    gAimLocalPlayer = local;
    const uint64_t previousTarget = sameLocal ? gAimLockTarget : 0;
    if (!sameLocal) gAimSmoothedValid = false;
    gAimLockTarget = 0;
    gAimLockedHead = {};

    AimSelection::Selection selection;
    selection.previous = triggerActive ? previousTarget : 0;
    SilentAimSelection::Selection silentSelection;
    silentSelection.previous = previousTarget;
    Vector3 targetHead;
    Vector3 targetBody;

    const CGPoint topOrigin = CGPointMake(vw * 0.5f, self.safeAreaInsets.top + 42.0f);
    CGMutablePathRef knockLinePath = (isLine && buffers->aimAssistPath == NULL) ? CGPathCreateMutable() : NULL;
    if (knockLinePath) {
        buffers->aimAssistPath = knockLinePath;
        buffers->aimAssistDirty = YES;
    }

    const float radius = isSilentAim ? SilentAimSelection::Radius(vw, vh, activeSilentFov) :
        AimSelection::Radius(vw, vh, fovPercent);
    for (int i = 0; i < count; ++i) {
        const uint8_t *entry = snapshot.data() + kDictEntryStrideBytePlayer * i;
        int hash = -1;
        uint64_t pawn = 0;
        std::memcpy(&hash, entry, sizeof(hash));
        if (hash < 0) continue;
        std::memcpy(&pawn, entry + kDictEntryValueOffByte, sizeof(pawn));
        if (!isVaildPtr(pawn) || pawn == local || isLocalTeamMate(local, pawn)) continue;
        const int hp = get_CurHP(pawn);
        if (hp <= 0) continue;
        const Vector3 hip = getPositionExt(getHip(pawn));
        if (IsZeroVec(hip)) continue;
        const float distance = Vector3::Distance(myLoc, hip);
        if (!std::isfinite(distance) || distance > std::max(gESPMaxDistance,
            isSilentAim ? activeSilentDistance : gESPMaxDistance)) continue;
        const bool knocked = get_IsKnockedDown(pawn);
        const bool visible = getIsVisible(pawn);

        if ((isSilentAim || isAimMagic || (triggerActive && visible)) && !knocked) {
            Vector3 head = getPositionExt(getHead(pawn));
            if (isAimNeck && !isSilentAim) head = AimPoint::Neck(head, hip);
            else if (!isSilentAim && AimPoint::Valid(head)) head.y += 0.02f;
            if (!IsZeroVec(head) && std::isfinite(head.x) &&
                std::isfinite(head.y) && std::isfinite(head.z)) {
                const Vector3 screen = WorldToScreenLayer(head, matrix, vpW, vpH, vw, vh);
                if (isSilentAim) {
                    silentSelection.consider(pawn, screen.x, screen.y, screen.z, vw, vh,
                        radius, distance, activeSilentDistance, true);
                    if (silentSelection.target == pawn) {
                        targetHead = head;
                        const auto chest = SilentAimPolicy::Chest({head.x,head.y,head.z},{hip.x,hip.y,hip.z});
                        targetBody = {chest.x,chest.y,chest.z};
                    }
                } else {
                    selection.consider(pawn, screen.x, screen.y, screen.z, vw, vh, radius, true);
                    if (selection.target == pawn) {
                        targetHead = head;
                        const auto chest = SilentAimPolicy::Chest({head.x,head.y,head.z},{hip.x,hip.y,hip.z});
                        targetBody = {chest.x,chest.y,chest.z};
                    }
                }
            }
        }

        if (distance <= gESPMaxDistance) {
            const bool bot = get_IsBot(pawn);
            if (bot) ++stats.botCount;
            else ++stats.playerCount;

            _0x35572DA(buffers, ESPTextCallback, (__bridge void *)self,
                       pawn, hp, distance, hip, knocked, bot, matrix, vw, vh, vpW, vpH);

            const Vector3 headPos = getPositionExt(getHead(pawn));
            const int maxHp = knocked ? 100 : (hp > 200 ? 500 : 200);
            const float ratio = Clamp01f((float)hp / (float)maxHp);

            CGRect boxRect = CGRectZero;
            const bool hasBoxRect = ComputeStabilizedBoxRect(pawn, gFrameCounter, headPos, hip, matrix, vw, vh, vpW, vpH, &boxRect);

            // Chiếu trực tiếp đỉnh đầu của frame hiện tại để thanh máu bám khớp khi xoay màn hình, không trễ theo alpha
            if (isHealth && !IsZeroVec(headPos) && std::isfinite(headPos.x) && std::isfinite(headPos.y) && std::isfinite(headPos.z)) {
                const Vector3 scTop = WorldToScreenLayer({headPos.x, headPos.y + 0.16f, headPos.z}, matrix, vpW, vpH, vw, vh);
                if (scTop.z > 0.001f && std::isfinite(scTop.x) && std::isfinite(scTop.y)) {
                    const CGFloat refW = hasBoxRect
                        ? boxRect.size.width
                        : std::max<CGFloat>((CGFloat)24.0, (CGFloat)1800.0 / std::max<CGFloat>((CGFloat)4.0, distance));
                    gTopHealthBars.push_back({
                        static_cast<CGFloat>(scTop.x),
                        static_cast<CGFloat>(scTop.y),
                        refW,
                        ratio
                    });
                }
            }

            if (hasBoxRect) {
                if (isLine) {
                    const Vector3 scHead = WorldToScreenLayer(headPos, matrix, vpW, vpH, vw, vh);
                    if (scHead.z > 0.001f && std::isfinite(scHead.x) && std::isfinite(scHead.y)) {
                        if (knocked && knockLinePath) {
                            ESPAddSnapline(knockLinePath, topOrigin, CGPointMake(scHead.x, scHead.y));
                            buffers->aimAssistDirty = YES;
                        } else if (buffers->snaplinePath) {
                            ESPAddSnapline(buffers->snaplinePath, topOrigin, CGPointMake(scHead.x, scHead.y));
                            buffers->snaplineDirty = YES;
                        }
                    }
                }
            }
        }
    }

    if(gTargetLine && (isSilentAim ? silentSelection.target : selection.target)) {
        const Vector3 point=WorldToScreenLayer(targetHead,matrix,vpW,vpH,vw,vh);
        if(std::isfinite(point.x)&&std::isfinite(point.y)&&point.z>0&&point.x>=0&&point.x<=vw&&point.y>=0&&point.y<=vh) {
            UIBezierPath *line=[UIBezierPath bezierPath];
            [line moveToPoint:CGPointMake(vw*0.5,vh*0.5)];
            [line addLineToPoint:CGPointMake(point.x,point.y)];
            self.aimAssistLayer.path=line.CGPath;
        }
    }
    const uint64_t magicTarget = isSilentAim ? silentSelection.target : selection.target;
    if (isAimMagic && magicTarget && !get_IsKnockedDown(local)) {
        const uint8_t zeroByte = 0;
        const uint64_t headCol = ReadAddr<uint64_t>(magicTarget + kHeadCollider);
        const uint64_t hitOffsets[] = {
            kPlayerViewHitInfo,
            kPlayerTouchHitInfo,
        };
        for (uint64_t hoff : hitOffsets) {
            const uint64_t infoPtr = ReadAddr<uint64_t>(local + hoff);
            if (!isVaildPtr(infoPtr)) continue;
            WriteAddr<uint8_t>(infoPtr + kHitObjectInfo_ViewBlocked, zeroByte);
            if (isVaildPtr(headCol)) {
                WriteAddr<uint64_t>(infoPtr + kHitObjectInfo_HitCollider, headCol);
            }
        }
        WriteAddr<uint64_t>(local + kLastAimingTargetFromWeapon, magicTarget);
    }

    if (isSilentAim) {
        SilentAimSetEnabled(true);
        stats.aimState = SilentAimUpdate(Moudule_Base, match, local,
            get_IsKnockedDown(local) ? 0 : silentSelection.target, targetHead, targetBody,
            silentHeadPercent, stats.scoping);
        if (gAutoFire)
            stats.autoFireState = AutoFireUpdate(Moudule_Base, match, local,
                stats.aimState == 8 ? silentSelection.target : 0,
                myLoc, targetHead, targetBody, silentHeadPercent, gAutoSwap);
        else AutoFireClear();
        silentFrame.published = true;
        gAimLockTarget = silentSelection.target;
        gAimSmoothedValid = false;
#ifdef MIZZE_KERNEL_BACKEND
        RecordKernelAimFrame(stats, silentSelection.target != 0);
#endif
        return stats;
    }

    if (isAimMagic && !isSilentAim) {
        SilentAimSetEnabled(true);
        const uint64_t activeTarget = (stats.firing && !get_IsKnockedDown(local)) ? selection.target : 0;
        stats.aimState = SilentAimUpdate(Moudule_Base, match, local,
            activeTarget, targetHead, targetBody, silentHeadPercent, stats.scoping);
        AutoFireClear();
        silentFrame.published = true;
    } else {
        SilentAimSetEnabled(false);
    }

    if (triggerActive && selection.target) {
        const uint64_t finalTarget = selection.target;
        const Vector3  finalHead   = targetHead;
        stats.aimState = 5;
        if ((isAimMagic || getAimVisibility(finalTarget)) &&
            get_CurHP(finalTarget) > 0 && !get_IsKnockedDown(finalTarget) &&
            get_CurHP(local) > 0 && !get_IsKnockedDown(local)) {
            const Vector3 direction = finalHead - myLoc;
            if (Vector3::SqrMagnitude(direction) > 0.0001f) {
                const Quaternion targetRot = Quaternion::Normalized(
                    Quaternion::LookRotation(direction, Vector3::Up()));
                if (std::isfinite(targetRot.x) && std::isfinite(targetRot.y) &&
                    std::isfinite(targetRot.z) && std::isfinite(targetRot.w)) {
                    stats.aimState = 3;
                    if (!gAimSmoothedValid || previousTarget != finalTarget) {
                        const bool readRotation = _read(static_cast<long>(local + kAimRotation), &gAimSmoothed, sizeof(gAimSmoothed));
                        const float norm = Quaternion::Norm(gAimSmoothed);
                        if (!readRotation || !std::isfinite(norm) || norm < 0.0001f || norm > 10000.0f)
                            gAimSmoothed = targetRot;
                        else gAimSmoothed = Quaternion::Normalized(gAimSmoothed);
                        gAimSmoothedValid = true;
                    }
                    const float dt     = gBalancedRender ? (1.0f/30.0f) : (1.0f/60.0f);
                    const float maxRad = gAimSpeed * Deg2Rad * dt;
                    gAimSmoothed = Quaternion::RotateTowards(gAimSmoothed, targetRot, maxRad);
                    if (std::isfinite(gAimSmoothed.x) && std::isfinite(gAimSmoothed.y) &&
                        std::isfinite(gAimSmoothed.z) && std::isfinite(gAimSmoothed.w) &&
                        WriteAddr<Quaternion>(local + kAimRotation, gAimSmoothed)) {
                        stats.aimState = 4;
                        gAimLockTarget = finalTarget;
                        gAimLockedHead = finalHead;
                    }
                }
            }
        }
    } else {
        gAimSmoothedValid = false;
    }

#ifdef MIZZE_KERNEL_BACKEND
    RecordKernelAimFrame(stats, selection.target != 0);
#endif
    return stats;
}

@end

// ============================================================
// ✅ _0x953DA13 - VIEW CONTAINER (GIỮ NGUYÊN)
// ============================================================
@implementation _0x953DA13 {
    _0xDAB2826 *_0x2862AD;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;

    for (UIView *v in self.subviews) [v removeFromSuperview];
    self.backgroundColor        = UIColor.clearColor;
    self.userInteractionEnabled = NO;

    _0x2862AD = [[_0xDAB2826 alloc] initWithFrame:self.bounds];
    _0x2862AD.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:_0x2862AD];
    return self;
}

@end

