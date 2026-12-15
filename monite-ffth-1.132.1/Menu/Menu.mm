// Menu.mm
#import "Menu.h"
#import "Icons.h"
#import "Fonts.h"
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "obfuscate.h"
#import <float.h>
#import <math.h>
#import <objc/message.h>
#import "Menu+Internals.h"
#import "Menu+Checkbox.h"
#import "Menu+Combo.h"
#import "Menu+Header.h"
#import "Menu+ActionButton.h"
#import "Menu+Theme.h"
#import "Menu+Utils.h"
#import "MenuControl.h"
#import "SliderRowControl.h"
#import "Menu+SliderRow.h"
#import "MoniteLocalization.h"

extern UIView *ESP_Host;

#import <float.h>
#import <math.h>

#import <QuartzCore/QuartzCore.h>
#import <string>

#define kUD_ESPEnable OBFNS("esp_enable")
#define kUD_ESPLine OBFNS("esp_line")
#define kUD_ESPBox OBFNS("esp_box")
#define kUD_ESPHealth OBFNS("esp_health")
#define kUD_ESPName OBFNS("esp_name")
#define kUD_ESPEnemies OBFNS("esp_enemies")

#define kUD_Aimbot OBFNS("aimbot")
#define kUD_FovCircle OBFNS("fov_circle")
#define kUD_IgnoreBots OBFNS("ignore_bots")
#define kUD_IgnoreKnocked OBFNS("ignore_knocked")
#define kUD_OnlyVisible OBFNS("only_visible")
#define kUD_IgnoreFrozen OBFNS("ignore_frozen")
#define kUD_IgnoreInVehicle OBFNS("ignore_vehicle")

#define kUD_AimMode OBFNS("aim_mode")
#define kUD_AimTarget OBFNS("aim_target")
#define kUD_AimWhen OBFNS("aim_when")

#define kUD_AimbotFOV OBFNS("aimbot_fov")
#define kUD_AimSpeed OBFNS("aim_speed")

#define kUD_PerformanceMode OBFNS("perf_mode")
#define kUD_StreamMode OBFNS("stream_mode")
#define kUD_ThemeMode OBFNS("theme_mode")
#define kUD_AccentColorIndex OBFNS("accent_color_index")

#define kUD_ForceHighFPS OBFNS("force_high_fps")
#define kUD_ResetGuest OBFNS("reset_guest")
#define kUD_NoRecoil OBFNS("no_recoil")
#define kUD_SwapWeapon OBFNS("swap_weapon")
#define kUD_FastReload OBFNS("fast_reload")
#define kUD_EnableBlood OBFNS("enable_blood")
#define kUD_NoWater OBFNS("no_water")
#define kUD_FastMedikit OBFNS("fast_medikit")
#define kUD_InfiniteAmmo OBFNS("infinite_ammo")
#define kUD_FastRunWithWeapon OBFNS("fast_run_with_weapon")
#define kUD_MedikitRate    OBFNS("medikit_rate")
#define kUD_FastRunSpeed   OBFNS("fast_run_speed")
#define kUD_Teleport OBFNS("teleport_8m")
#define kUD_AimbotStyle OBFNS("aimbot_style")
#define kUD_ShowFpsDynamicIsland OBFNS("show_fps_dynamic_island")

#define kUD_ESPSkeleton        OBFNS("esp_skeleton")
#define kUD_HideOnSpectate     OBFNS("hide_on_spectate")
#define kUD_AimKillEnable      OBFNS("aim_kill_enable")
#define kUD_FlyPlayers         OBFNS("fly_players")
#define kUD_FreeMove           OBFNS("free_move")

#define kUD_AutoChangeWeapon        OBFNS("auto_change_weapon")
#define kUD_Dash                    OBFNS("dash")
#define kUD_Ghost                   OBFNS("ghost")
#define kUD_FastParachute           OBFNS("fast_parachute")
#define kUD_BackJump                OBFNS("back_jump")
#define kUD_EnemyVisibilityOverride OBFNS("enemy_visibility_override")
#define kUD_ReportGuard             OBFNS("report_guard")

// Silent-specific
#define kUD_SilentTargetMode        OBFNS("silent_target_mode")   // 0=Closest to Player, 1=Closest to Crosshair
#define kUD_SilentTargetHead        OBFNS("silent_target_head")   // BOOL: YES=head, NO=chest

bool SilentAimTargetHead = false;

static inline UIImage *MoniteTemplate(UIImage *img) {
    return img ? [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] : nil;
}


extern "C" bool ___isOSVersionAtLeast1(int major, int minor, int patch);


extern int64_t g_expirationTimestamp;
extern int64_t g_versionCreatedTimestamp;
extern std::string g_savedVersionName;
extern std::string g_plan;
const CGFloat kCheckboxInsetX = 14.0;
int AimbotStyleBinding = 0;
bool showFPSDynamicIsland = false;

 

 
 @interface Menu (HeaderPrivate)
- (UIScrollView *)_currentTabScrollView;
@end

@interface Menu () <UIGestureRecognizerDelegate, UIScrollViewDelegate>

@property (nonatomic, weak)   UIWindow *hostWindow;

@property (nonatomic, strong) UIView *menuContainer;
@property (nonatomic, strong) UIView *glassClipView;
@property (nonatomic, strong) UIVisualEffectView *glassEffectView;
@property (nonatomic, strong) CAGradientLayer *glassSheenLayer;
@property (nonatomic, strong) CAGradientLayer *glassRimLayer;
@property (nonatomic, strong) CAShapeLayer *glassRimMask;
@property (nonatomic, strong) UIView *panelBackgroundView;

@property (nonatomic, strong) UIScrollView *sidebarScroll;
@property (nonatomic, strong) UIView *sidebarView;
@property (nonatomic, strong) UIView *contentView;
@property (nonatomic, strong) UIView *divider;

@property (nonatomic, assign) CGFloat sidebarEdgePad;
@property (nonatomic, assign) NSInteger sidebarIconsCount;
@property (nonatomic, assign) CGFloat sidebarItemH;

@property (nonatomic, assign) MenuTab currentTab;
@property (nonatomic, strong) UIImpactFeedbackGenerator *haptics;
@property (nonatomic, assign) BOOL noAnimations;

@property (nonatomic, strong) UILongPressGestureRecognizer *sidebarScrubGR;
@property (nonatomic, assign) NSInteger sidebarScrubStartIndex;
@property (nonatomic, assign) CGFloat sidebarScrubStartY;

@property (nonatomic, strong) UITapGestureRecognizer *globalToggleGR;

@property (nonatomic, assign) CGRect lastContentBounds;

@property (nonatomic, assign) CGSize lastScreenSize;

@property (nonatomic, assign) BOOL checkboxOn;

@property (nonatomic, assign) MenuTheme themeMode;

@property (nonatomic, strong) NSArray<NSString *> *aimbotComboOptions;
@property (nonatomic, assign) NSInteger aimbotComboSelected;
@property (nonatomic, weak)   UILabel *aimbotComboValueLabel;
@property (nonatomic, weak)   UIImageView *aimbotComboArrow;

@property (nonatomic, assign) BOOL comboOpen;
@property (nonatomic, strong) UIView *comboOverlay; 
@property (nonatomic, assign) NSInteger currentComboKey;

@property (nonatomic, strong) NSMutableDictionary<NSNumber*, NSArray<NSString*>*> *comboOptionsByKey;
@property (nonatomic, strong) NSMutableDictionary<NSNumber*, NSValue*> *comboBindingByKey;
@property (nonatomic, strong) NSMutableDictionary<NSNumber*, NSValue*> *toggleBindingByKey; 
@property (nonatomic, strong) NSMutableDictionary<NSNumber*, NSValue*> *sliderBindingByKey; 

@property (nonatomic, strong) NSArray<UIColor *> *accentColors;
@property (nonatomic, strong) NSArray<NSString *> *accentColorNames;
@property (nonatomic, assign) NSInteger accentColorIndex;
@property (nonatomic, strong) UIColor *currentAccentColor;

@property (nonatomic, strong) UIPanGestureRecognizer *panelPanGR;
@property (nonatomic, strong) UIView *dragHandle;
@property (nonatomic, assign) CGFloat dragHandleTrackInset;

@end

static void AY_WalkSubviewsSetAnimations(UIView *root, BOOL enabled) {
    if (!root) return;
    if ([root respondsToSelector:@selector(setAnimationsEnabled:)]) {
        [(id)root setAnimationsEnabled:enabled];
    }
    for (UIView *s in root.subviews) {
        AY_WalkSubviewsSetAnimations(s, enabled);
    }
}

@implementation Menu


int _performanceMode; 
bool StreamMode = false;
int _accentIndexBinding;
int _languageIndexBinding;

#pragma mark - Pass-through (toques)

#define kUD_ThemeMode OBFNS("theme_mode")

- (NSDictionary *)_factoryDefaultSettings {
    return @{
        kUD_ESPEnable       : @(NO),
        kUD_ESPLine         : @(NO),
        kUD_ESPBox          : @(NO),
        kUD_ESPHealth       : @(NO),
        kUD_ESPName         : @(NO),
        kUD_ESPEnemies      : @(NO),

        kUD_Aimbot          : @(NO),
        kUD_FovCircle       : @(NO),
        kUD_IgnoreBots      : @(NO),
        kUD_IgnoreKnocked   : @(NO),
        kUD_OnlyVisible     : @(NO),
        kUD_IgnoreFrozen    : @(NO),
        kUD_IgnoreInVehicle : @(NO),

        kUD_AimbotStyle     : @(0),
        kUD_AimMode         : @(1),   // Closest to Player
        kUD_AimTarget       : @(0),   // Head
        kUD_AimWhen         : @(1),   // Only When Shooting

        kUD_AimbotFOV       : @(90.0f),
        kUD_AimSpeed        : @(1.0f),

        kUD_PerformanceMode : @(0),   // Normal
        kUD_StreamMode      : @(NO),

        kUD_ThemeMode       : @(MenuThemeDark),
        kUD_AccentColorIndex: @(0),

        kUD_ForceHighFPS      : @(NO),
        kUD_ResetGuest        : @(NO),
        kUD_NoRecoil          : @(NO),
        kUD_SwapWeapon        : @(NO),
        kUD_FastReload        : @(NO),
        kUD_EnableBlood       : @(NO),
        kUD_NoWater           : @(NO),
        kUD_FastMedikit       : @(NO),
        kUD_InfiniteAmmo      : @(NO),
        kUD_FastRunWithWeapon : @(NO),
        kUD_Teleport          : @(NO),

        // NOVOS já existentes
        kUD_ESPSkeleton       : @(NO),
        kUD_HideOnSpectate    : @(NO),
        kUD_AimKillEnable     : @(NO),
        kUD_FlyPlayers        : @(NO),
        kUD_FreeMove          : @(NO),

        // Rates
        kUD_MedikitRate       : @(0.8f),
        kUD_FastRunSpeed      : @(10.0f),

        // NOVOS – Weapon / Misc / Match
        kUD_AutoChangeWeapon        : @(NO),
        kUD_Dash                    : @(NO),
        kUD_Ghost                   : @(NO),
        kUD_FastParachute           : @(NO),
        kUD_BackJump                : @(NO),
        kUD_EnemyVisibilityOverride : @(NO),
        kUD_ReportGuard             : @(NO),

        // Silent
        kUD_SilentTargetMode        : @(0),   // Closest to Player
        kUD_SilentTargetHead        : @(YES), // Head

        // Settings extra
        kUD_ShowFpsDynamicIsland    : @(NO),
    };
}

- (NSDictionary *)_currentSettingsSnapshot {

    int style = 0;
    if (aimsilentnew || SilentAim) {
        style = 2; // Silent
    } else if (Aimbot) {
        style = 1; // Vectored
    } else {
        style = 0; // Off
    }
    AimbotStyleBinding = style;

    return @{
        kUD_ESPEnable       : @(ESPEnable),
        kUD_ESPLine         : @(ESPLine),
        kUD_ESPBox          : @(ESPBox),
        kUD_ESPHealth       : @(ESPHealth),
        kUD_ESPName         : @(ESPName),
        kUD_ESPEnemies      : @(ESPEnemies),

        kUD_Aimbot          : @(Aimbot),
        kUD_AimbotStyle     : @(style),
        kUD_FovCircle       : @(Fov),
        kUD_IgnoreBots      : @(IgnoreBots),
        kUD_IgnoreKnocked   : @(IgnoreKnocked),
        kUD_OnlyVisible     : @(OnlyVisibleEnemies),
        kUD_IgnoreFrozen    : @(_ignorefreezeenemies),
        kUD_IgnoreInVehicle : @(_ignoreenemiesinvehicle),

        kUD_AimMode         : @(AimMode),
        kUD_AimTarget       : @(AimTarget),
        kUD_AimWhen         : @(AimWhen),

        kUD_AimbotFOV       : @(AimbotFOV),
        kUD_AimSpeed        : @(AimSpeed),

        kUD_PerformanceMode : @(_performanceMode),
        kUD_StreamMode      : @(StreamMode),

        kUD_ThemeMode       : @(self.themeMode),
        kUD_AccentColorIndex: @(self.accentColorIndex),

        kUD_ForceHighFPS      : @(forceHighFPS),
        kUD_ResetGuest        : @(resetguest),
        kUD_NoRecoil          : @(norecoil),
        kUD_SwapWeapon        : @(swapweapon),
        kUD_FastReload        : @(fastReload),
        kUD_EnableBlood       : @(enableBlood),
        kUD_NoWater           : @(noWater),
        kUD_FastMedikit       : @(fastMedikit),
        kUD_InfiniteAmmo      : @(infiniteAmmo),
        kUD_FastRunWithWeapon : @(fastRunWithWeapon),
        kUD_Teleport          : @(istelekill),

        // NOVOS
        kUD_ESPSkeleton       : @(ESPSkeleton),
        kUD_HideOnSpectate    : @(norenderespandaimbot),
        kUD_AimKillEnable     : @(aimkillenable),
        kUD_FlyPlayers        : @(isfly),
        kUD_FreeMove          : @(freemove),

        kUD_MedikitRate       : @(medikitRate),
        kUD_FastRunSpeed      : @(fastRunSpeed),

        // PRO / Misc extra
        kUD_AutoChangeWeapon        : @(autochangeweapon),
        kUD_Dash                    : @(dash),
        kUD_Ghost                   : @(ghost),
        kUD_FastParachute           : @(fastparachute),
        kUD_BackJump                : @(isbackjump),
        kUD_EnemyVisibilityOverride : @(enemyVisibilityOverride),
        kUD_ReportGuard             : @(kick),

        // Silent extras
        kUD_SilentTargetMode        : @(g_AimSilentTargetMode),
        kUD_SilentTargetHead        : @(SilentAimTargetHead),
    };
}

- (void)_applySettingsFromDictionary:(NSDictionary *)d {
    ESPEnable         = [d[kUD_ESPEnable] boolValue];
    ESPLine           = [d[kUD_ESPLine] boolValue];
    ESPBox            = [d[kUD_ESPBox] boolValue];
    ESPHealth         = [d[kUD_ESPHealth] boolValue];
    ESPName           = [d[kUD_ESPName] boolValue];
    ESPEnemies        = [d[kUD_ESPEnemies] boolValue];

    Aimbot            = [d[kUD_Aimbot] boolValue];
    Fov               = [d[kUD_FovCircle] boolValue];
    IgnoreBots        = [d[kUD_IgnoreBots] boolValue];
    IgnoreKnocked     = [d[kUD_IgnoreKnocked] boolValue];
    OnlyVisibleEnemies= [d[kUD_OnlyVisible] boolValue];
    _ignorefreezeenemies   = [d[kUD_IgnoreFrozen] boolValue];
    _ignoreenemiesinvehicle= [d[kUD_IgnoreInVehicle] boolValue];

    ESPSkeleton       = [d[kUD_ESPSkeleton] boolValue];

    NSInteger style = 0;
    NSNumber *styleNum = d[kUD_AimbotStyle];
    if (styleNum) {
        style = styleNum.integerValue;
    } else {
        if (Aimbot && aimsilent) {
            style = 2;
        } else if (Aimbot) {
            style = 1;
        } else {
            style = 0;
        }
    }
    if (style < 0) style = 0;
    if (style > 2) style = 2;
    AimbotStyleBinding = (int)style;

    switch (style) {
        case 1: // Vectored
            Aimbot    = true;
            aimsilentnew = false;
            break;
        case 2: // Silent
            Aimbot    = false;
            aimsilentnew = true;
            break;
        default: // Off
            Aimbot    = false;
            aimsilentnew = false;
            break;
    }

    AimMode           = (int)[d[kUD_AimMode] integerValue];
    AimTarget         = (int)[d[kUD_AimTarget] integerValue];
    AimWhen           = (int)[d[kUD_AimWhen] integerValue];
    AimbotFOV         = [d[kUD_AimbotFOV] floatValue];
    AimSpeed          = [d[kUD_AimSpeed] floatValue];
    _performanceMode  = (int)[d[kUD_PerformanceMode] integerValue];

    StreamMode        = [d[kUD_StreamMode] boolValue];
    self.themeMode    = (MenuTheme)[d[kUD_ThemeMode] integerValue];

    self.accentColorIndex = [d[kUD_AccentColorIndex] integerValue];
    if (self.accentColorIndex < 0 || self.accentColorIndex >= (NSInteger)self.accentColors.count) {
        self.accentColorIndex = 0;
    }
    _accentIndexBinding   = (int)self.accentColorIndex;
    self.currentAccentColor = self.accentColors[self.accentColorIndex];
    MoniteSetAccentColor(self.currentAccentColor);

    forceHighFPS      = [d[kUD_ForceHighFPS] boolValue];
    resetguest        = [d[kUD_ResetGuest] boolValue];
    norecoil          = [d[kUD_NoRecoil] boolValue];
    swapweapon        = [d[kUD_SwapWeapon] boolValue];
    fastReload        = [d[kUD_FastReload] boolValue];
    enableBlood       = [d[kUD_EnableBlood] boolValue];
    noWater           = [d[kUD_NoWater] boolValue];
    fastMedikit       = [d[kUD_FastMedikit] boolValue];
    infiniteAmmo      = [d[kUD_InfiniteAmmo] boolValue];
    fastRunWithWeapon = [d[kUD_FastRunWithWeapon] boolValue];
    istelekill        = [d[kUD_Teleport] boolValue];

    // NOVOS (Misc / Match)
    norenderespandaimbot = [d[kUD_HideOnSpectate] boolValue];
    aimkillenable        = [d[kUD_AimKillEnable] boolValue];
    isfly                = [d[kUD_FlyPlayers] boolValue];
    freemove             = [d[kUD_FreeMove] boolValue];

    // PRO / Misc extra
    autochangeweapon     = [d[kUD_AutoChangeWeapon] boolValue];
    dash                 = [d[kUD_Dash] boolValue];
    ghost                = [d[kUD_Ghost] boolValue];
    fastparachute        = [d[kUD_FastParachute] boolValue];
    isbackjump           = [d[kUD_BackJump] boolValue];
    enemyVisibilityOverride = [d[kUD_EnemyVisibilityOverride] boolValue];
    kick                 = [d[kUD_ReportGuard] boolValue];

    medikitRate       = [d[kUD_MedikitRate] floatValue];
    fastRunSpeed      = [d[kUD_FastRunSpeed] floatValue];

    if (!(medikitRate >= 0.5f && medikitRate <= 1.0f))    medikitRate = 0.8f;
    if (!(fastRunSpeed >= 1.0f && fastRunSpeed <= 15.0f)) fastRunSpeed = 15.0f;

    // Silent extras
    g_AimSilentTargetMode = (int)[d[kUD_SilentTargetMode] integerValue];
    if (g_AimSilentTargetMode < 0 || g_AimSilentTargetMode > 1) {
        g_AimSilentTargetMode = 0;
    }

    SilentAimTargetHead = [d[kUD_SilentTargetHead] boolValue];
    hitaimsilent = SilentAimTargetHead ? 1 : 2;

    self.noAnimations = (_performanceMode == 1);
    [self _applyPerformanceModeToToggles];

    __fn_hideCaptureForView(self.menuContainer, StreamMode);
    __fn_hideCaptureForView(ESP_Host,         StreamMode);

    [self _applyThemeNow];
}

- (void)_writeSettingsToDefaults:(NSDictionary *)d {
    NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
    [d enumerateKeysAndObjectsUsingBlock:^(id key, id obj, BOOL *stop) {
        [ud setObject:obj forKey:key];
    }];
    [ud synchronize];
}

- (void)_loadSettingsFromDefaultsIfAny {
    NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;

    if ([ud objectForKey:kUD_Aimbot] == nil &&
        [ud objectForKey:kUD_ESPEnable] == nil &&
        [ud objectForKey:kUD_PerformanceMode] == nil) {
        self.currentAccentColor = self.accentColors[self.accentColorIndex];
        _accentIndexBinding = (int)self.accentColorIndex;
        MoniteSetAccentColor(self.currentAccentColor);

        [self _applyThemeNow];
        return;
    }

    NSMutableDictionary *snap = [[self _factoryDefaultSettings] mutableCopy];
    for (NSString *k in snap.allKeys) {
        id v = [ud objectForKey:k];
        if (v != nil) snap[k] = v;
    }
    [self _applySettingsFromDictionary:snap];

    if (self.accentColorIndex < 0 || self.accentColorIndex >= (NSInteger)self.accentColors.count) {
        self.accentColorIndex = 0;
    }
    self.currentAccentColor = self.accentColors[self.accentColorIndex];
    _accentIndexBinding = (int)self.accentColorIndex;
    MoniteSetAccentColor(self.currentAccentColor);

    [self _applyThemeNow];
}

 

void UI_MAIN1(void (^block)(void)) {
  if (!block) return;
  if (pthread_main_np()) { block(); }
  else { dispatch_async(dispatch_get_main_queue(), block); }
}

- (void)_actionSaveSettings {
    NSDictionary *snap = [self _currentSettingsSnapshot];
    [self _writeSettingsToDefaults:snap];

    NSArray<NSString *> *langOptions = MoniteAvailableLanguageTitles();
    NSInteger idx = _languageIndexBinding;
    if (idx < 0 || idx >= (NSInteger)langOptions.count) {
        idx = 0;
    }

    MoniteSelectLanguageAtIndex(idx);

    UI_MAIN1(^{
        if (self) {
            [self reloadForLanguageChange];
        }
    });

    if (@available(iOS 10.0, *)) {
        if (!self.haptics) {
            self.haptics = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        }
        [self.haptics impactOccurred];
    }

    [self _presentInfoAlertWithTitle:ML("Saved")
                             message:ML("All settings were saved successfully")];
}

- (void)_actionRestoreDefaults {
    NSDictionary *defs = [self _factoryDefaultSettings];
    [self _applySettingsFromDictionary:defs];
    [self _writeSettingsToDefaults:defs];

    BOOL prev = self.noAnimations;
    self.noAnimations = YES;
    [self _loadTabIntoContent:self.currentTab animated:NO];
    self.noAnimations = prev;

    if (@available(iOS 10.0, *)) {
        if (!self.haptics) {
            self.haptics = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        }
        [self.haptics impactOccurred];
    }

    [self _presentInfoAlertWithTitle:ML("Restored")
                             message:ML("Defaults restored successfully")];
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.menuContainer.hidden || self.menuContainer.alpha < 0.01 || self.hidden || self.alpha < 0.01) {
        return nil;
    }
    CGPoint pInMenu = [self.menuContainer convertPoint:point fromView:self];
    if (CGRectContainsPoint(self.menuContainer.bounds, pInMenu)) {
        return [super hitTest:point withEvent:event];
    }
    return nil;
}

 

#pragma mark - Init / Present

- (void)dealloc {
    if (self.globalToggleGR && self.hostWindow) {
        [self.hostWindow removeGestureRecognizer:self.globalToggleGR];
    }
}

- (void)presentInWindow:(UIWindow *)window {
    if (!window) return;
    self.hostWindow = window;

    if (self.superview != window) {
        [self removeFromSuperview];
        self.frame = window.bounds;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [window addSubview:self];
    }

    if (!self.menuContainer.superview) [self addSubview:self.menuContainer];

    [self installGlobalToggleGestureOnWindow:window];
    [self _relayoutAndRescaleForBounds:window.bounds.size safeInsets:window.safeAreaInsets];

    BOOL prev = self.noAnimations;
    self.noAnimations = YES;
    [self _loadTabIntoContent:self.currentTab animated:NO];
    self.noAnimations = prev;
}

- (CALayer *)menuTopLayer {
    return self.menuContainer.layer;
}

- (UIView *)menuTopView { return self.menuContainer; }


#pragma mark - Theme Tokens


#pragma mark - Gesture (3 dedos, 2 toques)

- (void)_requestToggleFromServer {
    TryRequestMenuToggle();
}

- (void)installGlobalToggleGestureOnWindow:(UIWindow *)window {
    if (self.globalToggleGR && self.globalToggleGR.view) {
        [self.globalToggleGR.view removeGestureRecognizer:self.globalToggleGR];
    }
    self.globalToggleGR = nil;

    UIWindow *target = window;
    if (!target || target.hidden || target.alpha <= 0.0) {
        target = [self _activeWindow];
    }
    if (!target) return;

    target.multipleTouchEnabled = YES;

    UITapGestureRecognizer *tripleDouble =
        [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(_requestToggleFromServer)];
    tripleDouble.numberOfTouchesRequired = 3;
    tripleDouble.numberOfTapsRequired    = 2;
    tripleDouble.cancelsTouchesInView    = NO;
    tripleDouble.delaysTouchesBegan      = NO;
    if ([tripleDouble respondsToSelector:@selector(setRequiresExclusiveTouchType:)]) {
        tripleDouble.requiresExclusiveTouchType = NO;
    }

    tripleDouble.delegate = self;
    [target addGestureRecognizer:tripleDouble];
    self.globalToggleGR = tripleDouble;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr
shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    BOOL isScrollA = [gr.view isKindOfClass:UIScrollView.class];
    BOOL isScrollB = [other.view isKindOfClass:UIScrollView.class];

    if (isScrollA || isScrollB) {
        return (isScrollA && isScrollB && gr.view == other.view);
    }

    if (gr == self.globalToggleGR || other == self.globalToggleGR) {
        return YES;
    }

    if (gr == self.sidebarScrubGR || other == self.sidebarScrubGR) {
        return NO;
    }

    if (gr == self.panelPanGR || other == self.panelPanGR) {
        return NO;
    }

    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gr shouldReceiveTouch:(UITouch *)touch {

    if (gr == self.panelPanGR) {
        UIView *v = touch.view;
        while (v && v != self.menuContainer) {
            if ([v isKindOfClass:UIScrollView.class]) {
                UIScrollView *sv = (UIScrollView *)v;
                if (sv.scrollEnabled) return NO;
            }
            v = v.superview;
        }
        return YES;
    }

    if (gr == self.globalToggleGR && !self.menuContainer.hidden && self.menuContainer.alpha > 0.01) {
        CGPoint p = [touch locationInView:self];
        CGPoint pInPanel = [self.menuContainer convertPoint:p fromView:self];
        if (CGRectContainsPoint(self.menuContainer.bounds, pInPanel)) return NO;
    }
    return YES;
}

#pragma mark - Toggle show/hide

- (void)togglePanel { [self _togglePanel]; }

- (void)_togglePanel {
    if (self.comboOverlay) {
        [self _forceRemoveComboOverlay];
    }

    [self.menuContainer.layer removeAllAnimations];

    BOOL willShow = self.menuContainer.hidden;
    [self bringSubviewToFront:self.menuContainer];

    NSTimeInterval durIn  = self.noAnimations ? 0.0 : 0.18;
    NSTimeInterval durOut = self.noAnimations ? 0.0 : 0.16;

    if (willShow) {
        // VAMOS ABRIR

        // Deixa o painel totalmente invisível, sem transforms “estranhos”
        self.menuContainer.hidden    = NO;
        self.menuContainer.alpha     = 0.0;
        self.menuContainer.transform = CGAffineTransformIdentity;

        // Garante layout pronto, mas ainda invisível (não há flicker)
        [self layoutIfNeeded];

        // Garante que temos referência ao scroll actual
        UIScrollView *scroll = self.activeContentScroll;
        if (!scroll) {
            scroll = [self _currentTabScrollView];
            self.activeContentScroll = scroll;
        }

        // Aplica o offset guardado PARA ESTE TAB enquanto ainda está escondido
        [self _restoreScrollOffsetForTab:self.currentTab scroll:scroll];
        [self _refreshDragHandleForScroll];

        // Animação simples: só fade-in
        [UIView animateWithDuration:durIn
                              delay:0
                            options:UIViewAnimationOptionCurveEaseOut |
                                    UIViewAnimationOptionAllowUserInteraction |
                                    UIViewAnimationOptionBeginFromCurrentState
                         animations:^{
            self.menuContainer.alpha = 1.0;
            if (self.dragHandle) {
                self.dragHandle.alpha = 1.0;
            }
        } completion:^(__unused BOOL finished) {
            [self _refreshDragHandleForScroll];
        }];

    } else {
        // VAMOS FECHAR

        // Antes de sumir, guarda o offset actual do tab, sem lhe mexer
        UIScrollView *scroll = self.activeContentScroll;
        if (!scroll) {
            scroll = [self _currentTabScrollView];
            self.activeContentScroll = scroll;
        }
        if (scroll) {
            [self _saveScrollOffsetForTab:self.currentTab scroll:scroll];
        }

        [UIView animateWithDuration:durOut
                              delay:0
                            options:UIViewAnimationOptionCurveEaseIn |
                                    UIViewAnimationOptionAllowUserInteraction |
                                    UIViewAnimationOptionBeginFromCurrentState
                         animations:^{
            // Só fade-out, sem scale / translate
            self.menuContainer.alpha = 0.0;
            if (self.dragHandle) {
                self.dragHandle.alpha = 0.0;
            }
        } completion:^(BOOL finished) {
            self.menuContainer.hidden    = YES;
            self.menuContainer.alpha     = 0.0;
            self.menuContainer.transform = CGAffineTransformIdentity;
            [self _forceRemoveComboOverlay];
        }];
    }
}

#pragma mark - Layout

static const CGSize kBaseMenuSize = (CGSize){ 452.0, 344.0 };

- (void)_relayoutAndRescaleForBounds:(CGSize)screen safeInsets:(UIEdgeInsets)insets {
    self.frame = CGRectMake(0, 0, screen.width, screen.height);
    self.menuContainer.bounds = (CGRect){ .origin = CGPointZero, .size = kBaseMenuSize };

    CGFloat centerX, centerY;
    if (CGSizeEqualToSize(self.lastScreenSize, CGSizeZero) || !CGSizeEqualToSize(self.lastScreenSize, screen)) {
        centerX = floor((screen.width - insets.left - insets.right) * 0.5 + insets.left);
        centerY = floor((screen.height - insets.top - insets.bottom) * 0.5 + insets.top);
    } else {
        centerX = self.menuContainer.center.x;
        centerY = self.menuContainer.center.y;
    }
    self.menuContainer.center = CGPointMake(centerX, centerY);
    self.menuContainer.transform = CGAffineTransformIdentity;

    [self _layoutPanelSubviewsForBaseBounds:kBaseMenuSize];

    self.lastScreenSize = screen;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize targetSize;
    UIEdgeInsets insets;
    if (self.hostWindow) {
        targetSize = self.hostWindow.bounds.size;
        insets = self.hostWindow.safeAreaInsets;
    } else {
        targetSize = self.bounds.size;
        insets = self.safeAreaInsets;
    }

    [self _relayoutAndRescaleForBounds:targetSize safeInsets:insets];

    if (!CGRectEqualToRect(self.contentView.bounds, self.lastContentBounds)) {
        BOOL prev = self.noAnimations;
        self.noAnimations = YES;
        [self _loadTabIntoContent:self.currentTab animated:NO];
        self.noAnimations = prev;
    }
}

#pragma mark - Painel / Sidebar / Conteúdo

- (NSArray<UIImage *> *)_sidebarIcons {
    UIImage *aim    = IconAimbotB64() ?: [UIImage systemImageNamed:@"scope"];
    UIImage *eye    = IconEyeB64()    ?: [UIImage systemImageNamed:@"eye.fill"];
    UIImage *stream = [UIImage systemImageNamed:@"video.slash.fill"] ?: IconSettingsB64();

    return @[
        MoniteTemplate(aim),
        MoniteTemplate(eye),
        MoniteTemplate(stream),
    ];
}

- (void)buildPanelInto:(UIView *)hostView {
    if (!hostView) hostView = self;
    UIView *panelView = [[UIView alloc] initWithFrame:(CGRect){ .origin = CGPointZero, .size = kBaseMenuSize }];
    panelView.center = CGPointMake(self.bounds.size.width/2.0, self.bounds.size.height/2.0);
    panelView.backgroundColor = UIColor.clearColor;
    panelView.hidden = YES;
    panelView.alpha = 0.0;
    panelView.userInteractionEnabled = YES;
    [hostView addSubview:panelView];

    CGFloat hair = 1.25 / UIScreen.mainScreen.scale;
    panelView.layer.cornerRadius = 24.0;
    panelView.layer.masksToBounds = NO;
    if (@available(iOS 13.0, *)) panelView.layer.cornerCurve = kCACornerCurveContinuous;
    panelView.layer.borderColor = [self panelBorderColor].CGColor;
    panelView.layer.borderWidth = hair;
    panelView.layer.shadowColor = [UIColor colorWithRed:0.02 green:0.06 blue:0.14 alpha:1.0].CGColor;
    panelView.layer.shadowOpacity = 0.44;
    panelView.layer.shadowRadius = 28.0;
    panelView.layer.shadowOffset = CGSizeMake(0.0, 12.0);

    UIView *clipView = [[UIView alloc] initWithFrame:panelView.bounds];
    clipView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    clipView.backgroundColor = UIColor.clearColor;
    clipView.layer.cornerRadius = 24.0;
    clipView.layer.masksToBounds = YES;
    if (@available(iOS 13.0, *)) clipView.layer.cornerCurve = kCACornerCurveContinuous;
    [panelView addSubview:clipView];

    UIBlurEffectStyle blurStyle = (self.themeMode == MenuThemeDark)
        ? UIBlurEffectStyleSystemUltraThinMaterialDark
        : UIBlurEffectStyleSystemUltraThinMaterialLight;
    UIVisualEffectView *glassView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:blurStyle]];
    glassView.frame = clipView.bounds;
    glassView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    glassView.userInteractionEnabled = NO;
    [clipView addSubview:glassView];

    UIView *panelBackground = [[UIView alloc] initWithFrame:clipView.bounds];
    panelBackground.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    panelBackground.backgroundColor = [self primaryBackgroundColor];
    panelBackground.userInteractionEnabled = NO;
    [clipView addSubview:panelBackground];

    CAGradientLayer *sheen = [CAGradientLayer layer];
    sheen.frame = clipView.bounds;
    sheen.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.14].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.02].CGColor,
        (id)[[self accentColor] colorWithAlphaComponent:0.09].CGColor
    ];
    sheen.locations = @[@0.0, @0.48, @1.0];
    sheen.startPoint = CGPointMake(0.0, 0.0);
    sheen.endPoint   = CGPointMake(1.0, 1.0);
    [clipView.layer addSublayer:sheen];

    CAGradientLayer *rim = [CAGradientLayer layer];
    rim.frame = clipView.bounds;
    rim.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.45].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.08].CGColor,
        (id)[[self accentColor] colorWithAlphaComponent:0.32].CGColor
    ];
    rim.locations = @[@0.0, @0.5, @1.0];
    rim.startPoint = CGPointMake(0.0, 0.0);
    rim.endPoint   = CGPointMake(1.0, 1.0);
    CAShapeLayer *rimMask = [CAShapeLayer layer];
    rimMask.frame = clipView.bounds;
    rimMask.fillColor = nil;
    rimMask.strokeColor = UIColor.whiteColor.CGColor;
    rimMask.lineWidth = 1.2;
    rimMask.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(clipView.bounds, 0.6, 0.6)
                                               cornerRadius:23.4].CGPath;
    rim.mask = rimMask;
    [clipView.layer addSublayer:rim];

    SettingsScrollView *sidebarScroll = [[SettingsScrollView alloc] initWithFrame:CGRectZero];
    sidebarScroll.autoresizingMask = UIViewAutoresizingFlexibleHeight;
    sidebarScroll.backgroundColor = (self.themeMode == MenuThemeDark)
        ? [UIColor colorWithWhite:1.0 alpha:0.035]
        : [UIColor colorWithWhite:1.0 alpha:0.18];
    sidebarScroll.scrollEnabled = YES;
    sidebarScroll.bounces = YES;
    sidebarScroll.userInteractionEnabled = YES;
    sidebarScroll.showsVerticalScrollIndicator = NO;
    [clipView addSubview:sidebarScroll];

    UIView *localSidebarView = [[UIView alloc] initWithFrame:CGRectZero];
    [sidebarScroll addSubview:localSidebarView];

    UIView *localContentView = [[UIView alloc] initWithFrame:CGRectZero];
    localContentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    localContentView.backgroundColor = UIColor.clearColor;
    localContentView.userInteractionEnabled = YES;
    [clipView addSubview:localContentView];

    UIView *divider = [[UIView alloc] initWithFrame:CGRectZero];
    divider.autoresizingMask = UIViewAutoresizingFlexibleHeight;
    divider.backgroundColor = [self dividerColor];
    [clipView addSubview:divider];

    self.menuContainer       = panelView;
    self.glassClipView       = clipView;
    self.glassEffectView     = glassView;
    self.glassSheenLayer     = sheen;
    self.glassRimLayer       = rim;
    self.glassRimMask        = rimMask;
    self.panelBackgroundView = panelBackground;
    self.contentView         = localContentView;
    self.sidebarScroll       = sidebarScroll;
    self.sidebarView         = localSidebarView;
    self.divider             = divider;
    [self _layoutPanelSubviewsForBaseBounds:kBaseMenuSize];

    UIPanGestureRecognizer *panelPan =
        [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                action:@selector(_handleHeaderPan:)];
    panelPan.delegate = self;
    [panelView addGestureRecognizer:panelPan];
    self.panelPanGR = panelPan;
}

- (void)_layoutPanelSubviewsForBaseBounds:(CGSize)base {
    CGFloat hair = 1.0 / UIScreen.mainScreen.scale;

    CGFloat sidebarWidth = floor(MAX(64.0, MIN(86.0, base.width * 0.16)));
    self.sidebarScroll.frame = CGRectMake(0, 0, sidebarWidth, base.height);
    CGFloat handleReserve = 10.0 + 8.0;
    self.contentView.frame   = CGRectMake(sidebarWidth, 0, base.width - sidebarWidth - handleReserve, base.height);

    self.sidebarEdgePad = 14.0;
    CGFloat dividerX = sidebarWidth - (hair * 0.5);
    self.divider.frame = CGRectMake(dividerX, self.sidebarEdgePad, hair, base.height - 2.0*self.sidebarEdgePad);

    [self buildSidebar];

    CGFloat handleW = 10.0;
    CGFloat trackInset = 10.0;
    self.dragHandleTrackInset = trackInset;
    CGFloat handleH = MAX(42.0, floor(self.contentView.bounds.size.height * 0.28));
    CGFloat handleX = CGRectGetMaxX(self.contentView.frame) + 2.0;
    CGFloat handleY = CGRectGetMinY(self.contentView.frame) + kHeaderHeight + kHeaderBottomGap + trackInset;
    if (!self.dragHandle) {
        UIView *h = [[UIView alloc] initWithFrame:CGRectMake(handleX, handleY, handleW, handleH)];
        h.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
        h.userInteractionEnabled = YES;
        h.layer.cornerRadius = handleW * 0.5;
        h.layer.masksToBounds = YES;
        if (@available(iOS 13.0, *)) h.layer.cornerCurve = kCACornerCurveContinuous;
        UIColor *fill = [self dropdownPanelColor];
        UIColor *line = [self dropdownStrokeColor];
        h.backgroundColor = fill;
        h.layer.borderColor = line.CGColor;
        h.layer.borderWidth = (1.0 / UIScreen.mainScreen.scale);
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(_handleContentScrollPan:)];
        pan.delegate = self;
        [h addGestureRecognizer:pan];
        [self.glassClipView addSubview:h];
        self.dragHandle = h;
        if (!self.noAnimations) {
            h.alpha = 0.0;
            h.transform = CGAffineTransformMakeScale(0.92, 0.92);
            [UIView animateWithDuration:0.18
                                  delay:0
                                options:UIViewAnimationOptionCurveEaseInOut | UIViewAnimationOptionAllowUserInteraction
                             animations:^{
                h.alpha = 1.0;
                h.transform = CGAffineTransformIdentity;
            } completion:nil];
        }
    } else {
        self.dragHandle.frame = CGRectMake(handleX, handleY, handleW, handleH);
        UIColor *fill = [self dropdownPanelColor];
        UIColor *line = [self dropdownStrokeColor];
        self.dragHandle.backgroundColor = fill;
        self.dragHandle.layer.borderColor = line.CGColor;
        self.dragHandle.layer.cornerRadius = handleW * 0.5;
        if (@available(iOS 13.0, *)) self.dragHandle.layer.cornerCurve = kCACornerCurveContinuous;
    }
}

- (void)buildSidebar {
    NSArray<UIImage *> *icons = [self _sidebarIcons];

    // limpa tudo
    for (UIView *v in self.sidebarView.subviews) {
        [v removeFromSuperview];
    }

    self.sidebarScroll.scrollEnabled = YES;
    self.sidebarScroll.bounces = YES;
    self.sidebarScroll.showsVerticalScrollIndicator = NO;

    CGFloat W = self.sidebarScroll.bounds.size.width;
    const CGFloat EDGE_PAD = self.sidebarEdgePad;
    const CGFloat padX = 12.0;
    const CGFloat padY = 14.0;

    // largura da “bola”
    const CGFloat pillW = W - 2.0 * padX;
    // altura = largura → círculo perfeito (ou pill perfeita se W mudar)
    const CGFloat pillH = pillW;

    const CGFloat pill_gap = 12.0;
    const CGFloat itemH = pillH + 2.0 * padY;
    const CGFloat iconSz = floor(pillW * 0.54);

    NSInteger n = (NSInteger)icons.count;
    self.sidebarIconsCount = n;
    self.sidebarItemH = itemH;

    if (n <= 0) return;
    if ((NSInteger)self.currentTab < 0 || (NSInteger)self.currentTab >= n) {
        self.currentTab = MenuTabAimbot;
    }

    UIColor   *pillFill = [self dropdownPanelColor];
    CGColorRef pillLine = [self dropdownStrokeColor].CGColor;
    UIColor   *idleTint = [self idleTintColor];

    CGFloat hair = 1.25 / UIScreen.mainScreen.scale;
    CGFloat yCursor = EDGE_PAD;

    // Top Mizze glass monogram pill in sidebar
    UIView *brandOrb = [[UIView alloc] initWithFrame:CGRectMake(PixelAlign((W - pillW) * 0.5),
                                                                PixelAlign(yCursor),
                                                                PixelAlign(pillW),
                                                                PixelAlign(pillH))];
    brandOrb.backgroundColor = [[self accentColor] colorWithAlphaComponent:0.18];
    brandOrb.layer.cornerRadius = pillH * 0.5;
    if (@available(iOS 13.0, *)) brandOrb.layer.cornerCurve = kCACornerCurveContinuous;
    brandOrb.layer.borderWidth = hair;
    brandOrb.layer.borderColor = [[self accentColor] colorWithAlphaComponent:0.48].CGColor;
    UILabel *brandM = [[UILabel alloc] initWithFrame:brandOrb.bounds];
    brandM.text = OBFNS("M");
    brandM.textAlignment = NSTextAlignmentCenter;
    brandM.font = InterSemiBoldFont(18.0);
    brandM.textColor = [self accentColor];
    [brandOrb addSubview:brandM];
    [self.sidebarView addSubview:brandOrb];
    yCursor += pillH + 18.0;

    for (NSInteger i = 0; i < n; i++) {
        if (i > 0) yCursor += pill_gap;

        CGRect tabFrame = CGRectMake(0,
                                     PixelAlign(yCursor - padY),
                                     PixelAlign(W),
                                     PixelAlign(itemH));

        UIView *tab = [[UIView alloc] initWithFrame:tabFrame];
        tab.tag = 1000 + i;
        tab.backgroundColor = UIColor.clearColor;
        tab.userInteractionEnabled = YES;

        CGFloat bgX = PixelAlign((W - pillW) * 0.5);
        CGFloat bgY = PixelAlign((itemH - pillH) * 0.5);

        UIView *bg = [[UIView alloc] initWithFrame:CGRectMake(bgX,
                                                              bgY,
                                                              PixelAlign(pillW),
                                                              PixelAlign(pillH))];
        bg.tag = 2000;
        bg.backgroundColor = pillFill;
        bg.layer.cornerRadius = pillH * 0.5;
        bg.layer.masksToBounds = YES;
        if (@available(iOS 13.0, *)) {
            bg.layer.cornerCurve = kCACornerCurveContinuous;
        }
        bg.layer.borderWidth  = hair;
        bg.layer.borderColor  = pillLine;

        // ÍCONE CENTRADO EXACTAMENTE NO BG
        CGFloat iconW = PixelAlign(iconSz);
        CGFloat iconH = PixelAlign(iconSz);
        CGFloat iconX = PixelAlign((bg.bounds.size.width  - iconW) * 0.5);
        CGFloat iconY = PixelAlign((bg.bounds.size.height - iconH) * 0.5);

        UIImageView *iconView = [[UIImageView alloc] initWithFrame:CGRectMake(iconX,
                                                                              iconY,
                                                                              iconW,
                                                                              iconH)];
        iconView.tag = 3000;
        iconView.contentMode = UIViewContentModeScaleAspectFit;
        iconView.image = MoniteTemplate(icons[i]);
        iconView.tintColor = idleTint;
        iconView.alpha = 0.92;
        [bg addSubview:iconView];

        [tab addSubview:bg];

        // layer de toque
        UIButton *tap = [[UIButton alloc] initWithFrame:tab.bounds];
        tap.tag = i;
        tap.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [tap addTarget:self action:@selector(didTapTab:)
      forControlEvents:UIControlEventTouchUpInside];
        [tab addSubview:tap];

        [self.sidebarView addSubview:tab];

        [self _applyTabStateAtIndex:i selected:(i == (NSInteger)self.currentTab)];

        yCursor += pillH;
    }

    CGFloat totalH = yCursor + EDGE_PAD;
    self.sidebarView.frame = CGRectMake(0, 0, W, totalH);
    self.sidebarScroll.contentSize = CGSizeMake(W, totalH);
}

- (void)_applyTabStateAtIndex:(NSInteger)idx selected:(BOOL)isSelected {
    if (idx < 0 || idx >= self.sidebarIconsCount) return;

    UIView *tabItem = [self.sidebarView viewWithTag:1000 + idx];
    if (!tabItem) return;

    UIView *bg = [tabItem viewWithTag:2000];
    UIImageView *icon = (UIImageView *)[bg viewWithTag:3000];
    if (!bg || ![bg isKindOfClass:UIView.class] || !icon || ![icon isKindOfClass:UIImageView.class]) return;

    UIColor   *pillFill = [self dropdownPanelColor];
    CGColorRef pillLine = [self dropdownStrokeColor].CGColor;
    UIColor   *idleTint = [self idleTintColor];
    UIColor   *accent   = [self accentColor];
    CGFloat    hair     = 1.25 / UIScreen.mainScreen.scale;

    if (isSelected) {
        bg.backgroundColor = [self sidebarPillSelectedColor];
        bg.layer.borderWidth = hair;
        bg.layer.borderColor = [accent colorWithAlphaComponent:0.58].CGColor;
        icon.tintColor = accent;
        icon.alpha = 1.0;
        [UIView animateWithDuration:0.18
                              delay:0
             usingSpringWithDamping:0.78
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionAllowUserInteraction
                         animations:^{
                             icon.transform = CGAffineTransformMakeScale(1.08, 1.08);
                         } completion:^(__unused BOOL finished) {
                             [UIView animateWithDuration:0.12 animations:^{
                                 icon.transform = CGAffineTransformIdentity;
                             }];
                         }];
    } else {
        bg.backgroundColor = pillFill;
        bg.layer.borderWidth = hair;
        bg.layer.borderColor = pillLine;
        icon.tintColor = idleTint;
        icon.alpha = 0.88;
        icon.transform = CGAffineTransformIdentity;
    }
}

- (void)didTapTab:(UIButton *)sender {
    [self selectTab:(MenuTab)sender.tag animated:!self.noAnimations];
}

- (void)_handleSidebarScrub:(UILongPressGestureRecognizer *)gr {
    CGPoint p = [gr locationInView:self.sidebarView];

    switch (gr.state) {
        case UIGestureRecognizerStateBegan: {
            NSInteger startIdx = -1;
            for (NSInteger i = 0; i < self.sidebarIconsCount; i++) {
                UIView *tab = [self.sidebarView viewWithTag:1000 + i];
                if (CGRectContainsPoint(tab.frame, p)) { startIdx = i; break; }
            }
            if (startIdx < 0) return;
            self.sidebarScrubStartIndex = startIdx;
            self.sidebarScrubStartY     = p.y;
        } break;

        case UIGestureRecognizerStateChanged: {
            if (self.sidebarScrubStartIndex < 0) return;
            CGFloat dy = p.y - self.sidebarScrubStartY;
            NSInteger deltaSlots = (NSInteger)llround(dy / self.sidebarItemH);
            NSInteger target = self.sidebarScrubStartIndex + deltaSlots;
            if      (target < 0) target = 0;
            else if (target >= self.sidebarIconsCount) target = self.sidebarIconsCount - 1;
            if (target != self.currentTab) {
                [self selectTab:(MenuTab)target animated:!self.noAnimations];
            }
        } break;

        default: {
            self.sidebarScrubStartIndex = -1;
        } break;
    }
}

- (void)refreshSidebarIcons {
    [self buildSidebar];
    for (NSInteger i = 0; i < self.sidebarIconsCount; i++) {
        [self _applyTabStateAtIndex:i selected:(i == (NSInteger)self.currentTab)];
    }
}

const CGFloat   kHeaderHeight     = 42.0;
const CGFloat kHeaderBottomGap = 14.0;

- (void)_applyPerformanceModeToToggles {
    BOOL enabled = !self.noAnimations;
    AY_WalkSubviewsSetAnimations(self.menuContainer ?: self, enabled);
}

void _ApplyStreamMaskIfNeeded(void) {
    if (StreamMode && ESP_Host) {
        __fn_hideCaptureForView(ESP_Host, YES);
    }
}

- (void)_checkboxValueChanged:(id)sender {
    BOOL senderOn = NO;
    if ([sender respondsToSelector:@selector(isOn)]) {
        senderOn = ((BOOL (*)(id, SEL))objc_msgSend)(sender, @selector(isOn));
    }

    UIView *row = (UIView *)sender;
    while (row && row.tag < kTagToggleRowBase) { row = row.superview; }
    if (!row) return;

    NSInteger key = row.tag - kTagToggleRowBase;

    bool *binding = [self _toggleBindingPtrForKey:key];
    if (binding) *binding = senderOn;
    self.checkboxOn = senderOn;

    if (key == SettingsToggleKeyStreamMode) {
        __fn_hideCaptureForView(self.menuContainer, senderOn);
        __fn_hideCaptureForView(ESP_Host,         senderOn);
    }

haptics:
    if (@available(iOS 10.0, *)) {
        if (!self.haptics) self.haptics = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [self.haptics impactOccurred];
        [self.haptics prepare];
    }
}

static void setHideCaptureRecursive(CALayer *layer, NSInteger value, NSString *maskKey) {
    [layer setValue:@(value) forKey:maskKey];
    for (CALayer *sub in layer.sublayers) {
        setHideCaptureRecursive(sub, value, maskKey);
    }
}

BOOL __fn_hideCaptureForView(UIView *v, BOOL hidden) {
    static dispatch_once_t __once;
    static NSString *__maskKey = nil;

    dispatch_once(&__once, ^{
        const char *b64 = AY_OBFUSCATE("ZGlzYWJsZVVwZGF0ZU1hc2s=");
        NSData *data = [[NSData alloc] initWithBase64EncodedString:[NSString stringWithUTF8String:b64]
                                                           options:NSDataBase64DecodingIgnoreUnknownCharacters];
        if (data) {
            __maskKey = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        }
    });

    if (!v) return NO;
    if (!__maskKey || ![v.layer respondsToSelector:NSSelectorFromString(__maskKey)]) return NO;

    NSInteger value = hidden ? ((1 << 1) | (1 << 4)) : 0;
    setHideCaptureRecursive(v.layer, value, __maskKey);
    return YES;
}

- (void)_registerComboKey:(NSInteger)key
                  options:(NSArray<NSString*> *)options
                  binding:(int *)binding
{
    if (!options) options = @[];
    self.comboOptionsByKey[@(key)] = options;
    self.comboBindingByKey[@(key)] = [NSValue valueWithPointer:(void *)binding];
}

- (NSArray<NSString*> *)_optionsForKey:(NSInteger)key {
    NSArray<NSString*> *base = self.comboOptionsByKey[@(key)] ?: @[];

    if (key == AimbotComboKeyAimbotStyle) {
        return base;
    }

    return base;
}

- (int *)_bindingPtrForKey:(NSInteger)key {
    NSValue *v = self.comboBindingByKey[@(key)];
    return (int *)v.pointerValue;
}

- (void)_registerToggleKey:(NSInteger)key binding:(bool *)binding {
    if (!binding) return;
    self.toggleBindingByKey[@(key)] = [NSValue valueWithPointer:(void *)binding];
}
- (bool *)_toggleBindingPtrForKey:(NSInteger)key {
    NSValue *v = self.toggleBindingByKey[@(key)];
    return (bool *)v.pointerValue;
}

- (void)_toggleSettingsCheckbox:(UIButton *)sender {
    UIView *row = (UIView *)sender;
    while (row && row.tag < kTagToggleRowBase) { row = row.superview; }
    if (!row) return;

    NSInteger key = row.tag - kTagToggleRowBase;

    UIView *square = DirectSubviewWithTag(row, kTagCheckboxSquare);
    UIImageView *check = (UIImageView *)DirectSubviewWithTag(row, kTagCheckboxCheck);
    if (!square || ![check isKindOfClass:UIImageView.class]) return;

    BOOL isOn = CGColorEqualToColor(square.backgroundColor.CGColor, [self accentColor].CGColor);
    BOOL turnOn = !isOn;

    UIColor *toColor = turnOn ? [self accentColor] : [self checkboxTrackColor];
    CGFloat toAlpha  = turnOn ? 1.0 : 0.0;

    if (turnOn) { check.alpha = 0.0; check.transform = CGAffineTransformMakeScale(0.1, 0.1); }
    else        { check.transform = CGAffineTransformIdentity; }

    [UIView animateWithDuration:(self.noAnimations ? 0.0 : 0.20)
                          delay:0
         usingSpringWithDamping:0.86
          initialSpringVelocity:0.6
                        options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionCurveEaseInOut
                     animations:^{
        square.backgroundColor = toColor;
        check.alpha = toAlpha;
        check.transform = turnOn ? CGAffineTransformIdentity : CGAffineTransformMakeScale(0.1, 0.1);
        square.transform = CGAffineTransformMakeScale(0.96, 0.96);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.08 animations:^{ square.transform = CGAffineTransformIdentity; }];
    }];

    if (@available(iOS 10.0, *)) {
        if (!self.haptics) self.haptics = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [self.haptics impactOccurred];
        [self.haptics prepare];
    }
}

- (UIView *)_makeSettingsCheckboxRowWithTitle:(NSString *)title key:(NSInteger)key initialOn:(BOOL)on {
    CGFloat W = self.contentView.bounds.size.width;
    CGFloat inset = 14.0;
    CGFloat rowH = 36.0;
    CGFloat sq  = 22.0;

    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(inset, 0, W - 2*inset, rowH)];
    row.tag = kTagToggleRowBase + key;
    row.backgroundColor = [self sidebarPillSelectedColor];
    row.layer.cornerRadius = 10.0;
    row.layer.masksToBounds = YES;
    if (@available(iOS 13.0, *)) row.layer.cornerCurve = kCACornerCurveContinuous;
    CGFloat hair = 1.0 / UIScreen.mainScreen.scale;
    row.layer.borderWidth = hair;
    row.layer.borderColor = [self dividerColor].CGColor;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(14.0, 0, row.bounds.size.width - 14.0 - (sq + 12.0), rowH)];
    lbl.text = title;
    lbl.textColor = [self primaryTextColor];
    lbl.font = InterRegularFont(14.0);
    lbl.userInteractionEnabled = NO;
    [row addSubview:lbl];

    UIView *square = [[UIView alloc] initWithFrame:CGRectMake(row.bounds.size.width - sq - 10.0, (rowH - sq)/2.0, sq, sq)];
    square.tag = kTagCheckboxSquare;
    square.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    square.layer.cornerRadius = 6.0;
    square.layer.masksToBounds = YES;
    if (@available(iOS 13.0, *)) square.layer.cornerCurve = kCACornerCurveContinuous;
    square.backgroundColor = on ? [self accentColor] : [self checkboxTrackColor];
    [row addSubview:square];

    UIImageView *check = [[UIImageView alloc] initWithFrame:CGRectInset(square.bounds, 4.0, 4.0)];
    check.tag = kTagCheckboxCheck;
    check.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    UIImage *checkImg = IconCheckB64() ?: [UIImage systemImageNamed:@"checkmark"];
    check.image = [checkImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    check.tintColor = UIColor.whiteColor;
    check.contentMode = UIViewContentModeScaleAspectFit;
    check.alpha = on ? 1.0 : 0.0;
    [square addSubview:check];

    UIButton *tap = [UIButton buttonWithType:UIButtonTypeCustom];
    tap.frame = row.bounds;
    tap.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tap.exclusiveTouch = NO;
    [tap addTarget:self action:@selector(_toggleSettingsCheckbox:) forControlEvents:UIControlEventTouchUpInside];
    [row addSubview:tap];

    return row;
}

 

- (void)_forceRemoveComboOverlay {
    if (self.comboOverlay && self.comboOverlay.superview) {
        [self.comboOverlay removeFromSuperview];
    }
    self.comboOverlay = nil;
    self.comboOpen = NO;
    self.currentComboKey = -1;
    self.aimbotComboArrow = nil;
    self.aimbotComboValueLabel = nil;
    self.aimbotComboOptions = nil;
}

#pragma mark - Conteúdo por tab (animações estilo shadcn/ui)

- (void)_loadTabIntoContent:(MenuTab)tab animated:(BOOL)animated {
    if (self.comboOverlay) { [self _forceRemoveComboOverlay]; }

    CGRect contentFrame = self.contentView.bounds;

    UIView *staging = [[UIView alloc] initWithFrame:contentFrame];
    staging.backgroundColor = UIColor.clearColor;
    staging.userInteractionEnabled = YES;

    [self _buildTab:tab into:staging];
    [self _applyThemeRecursively:staging];
    [self _applyPerformanceModeToToggles];

    for (UIView *v in self.contentView.subviews) {
        [v removeFromSuperview];
    }

    staging.alpha = 0.0;
    staging.transform = CGAffineTransformMakeTranslation(0, 6.0);
    [self.contentView addSubview:staging];

    self.lastContentBounds = self.contentView.bounds;

    NSTimeInterval dur = (animated && !self.noAnimations) ? 0.22 : 0.0;
    if (dur > 0.0) {
        [UIView animateWithDuration:dur
                              delay:0
             usingSpringWithDamping:0.92
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionCurveEaseOut |
                                    UIViewAnimationOptionAllowUserInteraction
                         animations:^{
            staging.alpha = 1.0;
            staging.transform = CGAffineTransformIdentity;
        } completion:nil];
    } else {
        staging.alpha = 1.0;
        staging.transform = CGAffineTransformIdentity;
    }

    UIView *hdr = [staging viewWithTag:kHeaderTag];
    if (hdr) {
        hdr.layer.zPosition = 999;
        [staging bringSubviewToFront:hdr];
    }

    // Depois de construir o tab, restaurar o offset guardado para este tab
    if (self.activeContentScroll) {
        [self _restoreScrollOffsetForTab:tab scroll:self.activeContentScroll];
    }

    [self _refreshDragHandleForScroll];
}

- (void)selectTab:(MenuTab)tab animated:(BOOL)animated {
    if (self.sidebarIconsCount <= 0) {
        [self buildSidebar];
    }
    if (self.sidebarIconsCount <= 0) return;

    NSInteger target = (NSInteger)tab;
    if (target < 0) target = 0;
    if (target >= self.sidebarIconsCount) target = self.sidebarIconsCount - 1;

    if (target == (NSInteger)self.currentTab) return;

    BOOL allowAnim = animated && !self.noAnimations;

    // Antes de mudar de tab, guardar offset do tab atual (se houver scroll)
    if (self.activeContentScroll) {
        [self _saveScrollOffsetForTab:self.currentTab
                               scroll:self.activeContentScroll];
    }

    if ((NSInteger)self.currentTab >= 0 && (NSInteger)self.currentTab < self.sidebarIconsCount) {
        [self _applyTabStateAtIndex:(NSInteger)self.currentTab selected:NO];
    }

    [self _applyTabStateAtIndex:target selected:YES];

    if (@available(iOS 10.0, *)) {
        if (allowAnim) {
            if (!self.haptics) {
                self.haptics = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
            }
            [self.haptics impactOccurred];
            [self.haptics prepare];
        }
    }

    self.currentTab = (MenuTab)target;

    if (self.comboOpen) {
        [self closeComboOverlayAnimated:NO];
    }

    [self _loadTabIntoContent:self.currentTab animated:allowAnim];
}

- (UIView *)_makeSolidPill:(CGRect)frame {
    UIView *pill = [[UIView alloc] initWithFrame:frame];
    pill.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    pill.backgroundColor = [self sidebarPillSelectedColor];
    pill.layer.cornerRadius = 10.0;
    pill.layer.masksToBounds = YES;
    if (@available(iOS 13.0, *)) pill.layer.cornerCurve = kCACornerCurveContinuous;

    CGFloat hair = 1.0 / UIScreen.mainScreen.scale;
    pill.layer.borderWidth = hair;
    pill.layer.borderColor = [self dividerColor].CGColor;

    return pill;
}

- (UIView *)_makeHorizontalDividerInWidth:(CGFloat)width {
    CGFloat hair = 1.0 / UIScreen.mainScreen.scale;
    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(0, 0, PixelAlign(width), PixelAlign(hair))];
    line.backgroundColor = [self dividerColor];
    return line;
}

static inline CGFloat _Clamp(CGFloat v, CGFloat lo, CGFloat hi) {
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
}

- (void)_refreshDragHandleForScroll {
    if (!self.dragHandle || !self.activeContentScroll) return;
    UIScrollView *scroll = self.activeContentScroll;
    CGFloat viewportH = scroll.bounds.size.height;
    CGFloat contentH  = scroll.contentSize.height;
    CGFloat trackTop  = CGRectGetMinY(self.contentView.frame) + self.dragHandleTrackInset;
    UIView *hdr = [self.contentView viewWithTag:kHeaderTag];
    if (hdr) {
        CGRect hdrRect = [hdr convertRect:hdr.bounds toView:self.menuContainer];
        trackTop = CGRectGetMaxY(hdrRect) + self.dragHandleTrackInset;
    }
    CGFloat trackBottom = CGRectGetMaxY(self.contentView.frame) - self.dragHandleTrackInset;
    CGFloat trackH = MAX(0.0, trackBottom - trackTop);
    CGFloat minThumbH = 36.0;
    CGFloat thumbH;
    if (contentH <= 0.0 || viewportH <= 0.0 || contentH <= viewportH) {
        thumbH = trackH;
    } else {
        CGFloat ratio = viewportH / contentH;
        thumbH = _Clamp(trackH * ratio, minThumbH, trackH);
    }
    CGFloat maxOffset = MAX(0.0, contentH - viewportH);
    CGFloat yRatio = (maxOffset > 0.0) ? (scroll.contentOffset.y / maxOffset) : 0.0;
    CGFloat thumbTravel = MAX(0.0, trackH - thumbH);
    CGFloat thumbY = trackTop + yRatio * thumbTravel;
    CGRect f = self.dragHandle.frame;
    f.size.height = floor(thumbH);
    f.origin.y = floor(thumbY);
    self.dragHandle.frame = f;
}

- (NSString *)_scrollOffsetKeyForTab:(MenuTab)tab {
    return [NSString stringWithFormat:@"monite.menu.scrollOffset.tab.%ld", (long)tab];
}

- (void)_saveScrollOffsetForTab:(MenuTab)tab scroll:(UIScrollView *)scroll {
    if (!scroll) return;
    NSString *tabKey = [self _scrollOffsetKeyForTab:tab];
    NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
    [ud setFloat:scroll.contentOffset.y forKey:tabKey];
    [ud synchronize];
}

- (void)_restoreScrollOffsetForTab:(MenuTab)tab scroll:(UIScrollView *)scroll {
    if (!scroll) return;

    NSString *tabKey = [self _scrollOffsetKeyForTab:tab];
    NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
    CGFloat savedOffset = [ud floatForKey:tabKey];

    CGFloat maxOffset = MAX(0.0, scroll.contentSize.height - scroll.bounds.size.height);
    CGFloat clamped   = MIN(MAX(0.0, savedOffset), maxOffset);

    CGPoint target = CGPointMake(0.0, clamped);
    if (!CGPointEqualToPoint(scroll.contentOffset, target)) {
        [scroll setContentOffset:target];
    }
}

- (void)_handleContentScrollPan:(UIPanGestureRecognizer *)pan {
    if (!self.activeContentScroll || !self.dragHandle) return;
    UIScrollView *scroll = self.activeContentScroll;
    CGPoint trans = [pan translationInView:self.menuContainer];
    [pan setTranslation:CGPointZero inView:self.menuContainer];
    CGFloat viewportH = scroll.bounds.size.height;
    CGFloat contentH  = scroll.contentSize.height;
    CGFloat trackTop  = CGRectGetMinY(self.contentView.frame) + self.dragHandleTrackInset;
    UIView *hdr = [self.contentView viewWithTag:kHeaderTag];
    if (hdr) {
        CGRect hdrRect = [hdr convertRect:hdr.bounds toView:self.menuContainer];
        trackTop = CGRectGetMaxY(hdrRect) + self.dragHandleTrackInset;
    }
    CGFloat trackBottom = CGRectGetMaxY(self.contentView.frame) - self.dragHandleTrackInset;
    CGFloat trackH = MAX(0.0, trackBottom - trackTop);
    CGFloat thumbH = self.dragHandle.bounds.size.height;
    CGFloat thumbTravel = MAX(0.0, trackH - thumbH);
    CGFloat maxOffset = MAX(0.0, contentH - viewportH);
    if (thumbTravel <= 0.0 || maxOffset <= 0.0) return;
    CGFloat ratio = maxOffset / thumbTravel;
    CGFloat newOffsetY = scroll.contentOffset.y + trans.y * ratio;
    if (newOffsetY < 0.0) newOffsetY = 0.0;
    if (newOffsetY > maxOffset) newOffsetY = maxOffset;
    [scroll setContentOffset:CGPointMake(0.0, newOffsetY)];
    [self _refreshDragHandleForScroll];
}

- (void)_registerSliderKey:(NSInteger)key binding:(float *)binding {
    if (!binding) return;
    if (!self.sliderBindingByKey) self.sliderBindingByKey = [NSMutableDictionary dictionary];
    self.sliderBindingByKey[@(key)] = [NSValue valueWithPointer:(void *)binding];
}
- (float *)_sliderBindingPtrForKey:(NSInteger)key {
    NSValue *v = self.sliderBindingByKey[@(key)];
    return (float *)v.pointerValue;
}

static const CGFloat kSliderTitleH = 18.0;
static const CGFloat kSliderGapY   = 8.0;
static const CGFloat kSliderRowH   = 36.0;


- (void)_sliderValueChanged:(SliderRowControl *)sender {
    UIView *row = sender.superview;
    while (row && row.tag < kTagToggleRowBase) { row = row.superview; }
    if (!row) return;

    NSInteger key = row.tag - kTagToggleRowBase;

    float *binding = [self _sliderBindingPtrForKey:key];
    if (binding) *binding = (float)sender.value;

    NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
    switch (key) {
        case AimbotSliderKeyFOV: {
            float v = (float)sender.value;
            if (v < 1.0f) v = 1.0f;
            if (v > 360.0f) v = 360.0f;
            AimbotFOV = v;
            [ud setFloat:AimbotFOV forKey:kUD_AimbotFOV];
            [ud synchronize];
        } break;

        case AimbotSliderKeySpeed: {
            float v = (float)sender.value;
            if (v < 0.05f) v = 0.05f;
            if (v > 1.0f) v = 1.0f;
            AimSpeed = v;
            [ud setFloat:AimSpeed forKey:kUD_AimSpeed];
            [ud synchronize];
        } break;

        default: break;
    }

    if (@available(iOS 10.0, *)) {
        if (!self.haptics) self.haptics = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [self.haptics impactOccurred];
        [self.haptics prepare];
    }
}

 

- (NSArray<NSString *> *)localizedAccentColorNames {
    NSMutableArray<NSString *> *out = [NSMutableArray arrayWithCapacity:self.accentColorNames.count];
    for (NSString *name in self.accentColorNames) {
        [out addObject:MoniteLocalized(name)];
    }
    return out;
}

static NSArray<NSString *> *ObfuscatedAccentNames(void) {
    static NSArray<NSString *> *names = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        names = @[
            OBFNS("Mizze Blue"),
            OBFNS("Cyan"),
            OBFNS("Indigo"),
            OBFNS("Mint"),
            OBFNS("Purple"),
            OBFNS("Pink"),
            OBFNS("Yellow"),
            OBFNS("Orange"),
            OBFNS("Gray")
        ];
    });
    return names;
}

- (instancetype)init {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.backgroundColor = UIColor.clearColor;
    self.userInteractionEnabled = YES;
    self.noAnimations = NO;
    self.currentTab = MenuTabAimbot;
    self.sidebarScrubStartIndex = -1;
    self.lastContentBounds = CGRectZero;
    self.lastScreenSize = CGSizeZero;
    self.checkboxOn = NO;
    self.comboOpen           = NO;
    self.comboOverlay        = nil;
    self.comboOptionsByKey = [NSMutableDictionary dictionary];
    self.comboBindingByKey = [NSMutableDictionary dictionary];
    self.toggleBindingByKey = [NSMutableDictionary dictionary];
    self.currentComboKey   = -1;

    NSMutableArray<UIColor *> *colors = [NSMutableArray array];
    [colors addObject:UIColorFromHex(0x38BDF8)]; // Mizze Sky Blue
    [colors addObject:UIColorFromHex(0x22D3EE)]; // Cyan
    [colors addObject:UIColorFromHex(0x818CF8)]; // Indigo
    [colors addObject:UIColorFromHex(0x34D399)]; // Mint / Emerald
    [colors addObject:UIColorFromHex(0xA78BFA)]; // Purple
    [colors addObject:UIColorFromHex(0xFB7185)]; // Pink
    [colors addObject:UIColorFromHex(0xFBBF24)]; // Yellow / Gold
    [colors addObject:UIColorFromHex(0xFB923C)]; // Orange
    [colors addObject:UIColorFromHex(0x94A3B8)]; // Gray / Silver
    self.accentColors = colors;

self.accentColorNames = ObfuscatedAccentNames();
    self.accentColorIndex = 0;  
    medikitRate = 0.8f;

    UIWindow *win = UIApplication.sharedApplication.keyWindow ?: UIApplication.sharedApplication.windows.firstObject;
    self.hostWindow = win;

    if (win) {
        self.frame = win.bounds;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [win addSubview:self];
    } else {
        self.frame = UIScreen.mainScreen.bounds;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }

    [self buildPanelInto:self];
    self.menuContainer.hidden = YES;
    self.menuContainer.alpha  = 0.0;

    [self buildSidebar];

    if (self.hostWindow) {
        [self _relayoutAndRescaleForBounds:self.hostWindow.bounds.size safeInsets:self.hostWindow.safeAreaInsets];
    } else {
        [self _relayoutAndRescaleForBounds:self.bounds.size safeInsets:self.safeAreaInsets];
    }

    [self _loadSettingsFromDefaultsIfAny];

    [self _loadTabIntoContent:self.currentTab animated:NO];

    [self installGlobalToggleGestureOnWindow:self.hostWindow];

    return self;
}

- (void)reloadForLanguageChange {
    BOOL prev = self.noAnimations;
    self.noAnimations = YES;
    [self _loadTabIntoContent:self.currentTab animated:NO];
    self.noAnimations = prev;
}

@end
