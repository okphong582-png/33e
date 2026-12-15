// Menu+Internals.h
#import "Menu.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface SettingsScrollView : UIScrollView
@end

@interface Menu (Internals)

@property (nonatomic, strong) UIView *menuContainer;
@property (nonatomic, strong) UIView *glassClipView;
@property (nonatomic, strong) UIVisualEffectView *glassEffectView;
@property (nonatomic, strong) CAGradientLayer *glassSheenLayer;
@property (nonatomic, strong) CAGradientLayer *glassRimLayer;
@property (nonatomic, strong) CAShapeLayer *glassRimMask;
@property (nonatomic, strong) UIView *contentView;
@property (nonatomic, strong) UIView *panelBackgroundView;
@property (nonatomic, strong) UIView *divider;
@property (nonatomic, assign) CGFloat sidebarEdgePad;
@property (nonatomic, strong) UIView *dragHandle;
@property (nonatomic, assign) CGFloat dragHandleTrackInset;

@property (nonatomic, assign) BOOL noAnimations;
@property (nonatomic, strong) UIImpactFeedbackGenerator *haptics;

@property (nonatomic, assign) NSInteger themeMode;

- (void)_applyPerformanceModeToToggles;
- (void)_checkboxValueChanged:(id)sender;

@property (nonatomic, assign) BOOL comboOpen;
@property (nonatomic, strong) UIView *comboOverlay;
@property (nonatomic, assign) NSInteger currentComboKey;

@property (nonatomic, weak)   UILabel *aimbotComboValueLabel;
@property (nonatomic, weak)   UIImageView *aimbotComboArrow;
@property (nonatomic, strong) NSArray<NSString*> *aimbotComboOptions;
@property (nonatomic, assign) NSInteger aimbotComboSelected;

@property (nonatomic, strong) NSArray<UIColor *> *accentColors;
@property (nonatomic, assign) NSInteger accentColorIndex;
@property (nonatomic, strong) UIColor *currentAccentColor;
@property (nonatomic, strong) NSArray<NSString *> *accentColorNames;

- (NSArray<NSString*> *)_optionsForKey:(NSInteger)key;
- (int *)_bindingPtrForKey:(NSInteger)key;
- (void)_registerComboKey:(NSInteger)key options:(NSArray<NSString*> *)options binding:(int *)binding;
- (void)_registerToggleKey:(NSInteger)key binding:(bool *)binding;

- (void)closeComboOverlayAnimated:(BOOL)animated;

@property (nonatomic, assign) MenuTab currentTab;
- (void)buildSidebar;
- (void)_loadTabIntoContent:(MenuTab)tab animated:(BOOL)animated;
- (void)_buildTab:(MenuTab)tab into:(UIView *)container;

- (void)_registerSliderKey:(NSInteger)key binding:(float *)binding;
- (void)_onSliderValueChangedForKey:(NSInteger)key newValue:(CGFloat)v;
- (float *)_sliderBindingPtrForKey:(NSInteger)key;

- (void)_sliderValueChanged:(id)sender;
@property (nonatomic, strong) UIWindow *alertWindow;

- (void)_setAimKillSectionExpanded:(BOOL)expanded animated:(BOOL)animated;
- (void)_reflowMiscScrollFromY:(CGFloat)startY delta:(CGFloat)delta;
- (void)refreshSidebarIcons;
- (UIView *)_makeHorizontalDividerInWidth:(CGFloat)width;
- (void)_refreshDragHandleForScroll;

@property (nonatomic, strong) NSMutableDictionary<NSNumber *, NSValue *> *_sliderBindings;
@property (nonatomic, strong) NSMutableDictionary<NSNumber*, NSArray<NSString*>*> *comboOptionsByKey;
@property (nonatomic, strong) NSMutableDictionary<NSNumber*, NSValue*> *comboBindingByKey;
@property (nonatomic, strong) NSMutableDictionary<NSNumber*, NSValue*> *toggleBindingByKey;

// Apresentação / janela
- (UIViewController *)_topMostViewController;
- (void)_presentInfoAlertWithTitle:(NSString *)title message:(NSString *)message;
- (UIWindow *)_activeWindow;
@end

@class UILabel;

extern __weak UILabel *gHeaderFPSLabel;
extern bool showFpsDynamicIsland;
extern bool StreamMode;
extern int _performanceMode;
extern int _accentIndexBinding;
extern int _languageIndexBinding;

typedef NS_ENUM(NSInteger, SettingsComboKey) {
    SettingsComboKeyPerformanceMode = 300,
    SettingsComboKeyAccentColor     = 301,
    SettingsComboKeyLanguage        = 302
};

const NSInteger kTagToggleRowBase = 10000;

typedef NS_ENUM(NSInteger, AimbotSliderKey) {
    AimbotSliderKeyFOV   = 50,
    AimbotSliderKeySpeed = 51
};

enum { kHeaderTag = 4242 };

// Métricas partilhadas entre categorias
extern const CGFloat kCheckboxInsetX;
extern const CGFloat kHeaderHeight;
extern const CGFloat kHeaderBottomGap;

// Stream capture helpers
BOOL __fn_hideCaptureForView(UIView *v, BOOL hidden);
void _ApplyStreamMaskIfNeeded(void);

extern float AimbotFOV;
extern float AimSpeed;
extern int AimMode;
extern int AimTarget;
extern int AimWhen;
extern bool Aimbot;
extern bool Fov;
extern bool IgnoreBots;
extern bool IgnoreKnocked;
extern bool OnlyVisibleEnemies;
extern bool ESPEnable;
extern bool ESPLine;
extern bool ESPBox;
extern bool ESPHealth;
extern bool ESPName;
extern bool ESPEnemies;
extern bool norenderespandaimbot;
extern bool  aimkillenable;
extern bool autochangeweapon;

extern bool _ignorefreezeenemies;
extern bool _ignoreenemiesinvehicle;

typedef NS_ENUM(NSInteger, MiscToggleKey) {
    MiscToggleKeyHighFPS = 600,
    MiscToggleKeyResetGuest,
    MiscToggleKeyNoRecoil,
    MiscToggleKeySwapWeapon,
    MiscToggleKeyFastReload,
    MiscToggleKeyEnableBlood,
    MiscToggleKeyNoWater,
    MiscToggleKeyFastMedikit,
    MiscToggleKeyInfiniteAmmo,
    MiscToggleKeyFastRunWithWeapon,
    MiscToggleKeyTeleport,
    MiscToggleKeyAimKillEnable      = 620,
    MiscToggleKeyAutoChangeWeapon   = 621,
    MiscToggleKeyBigHead            = 622,
    MiscToggleKeyFly                = 623,
    MiscToggleKeySilentAim1         = 624,
    MiscToggleKeySilentAim2         = 625,
    MiscToggleKeyFreeMove           = 626,
    MiscToggleKeyFreeSwim           = 627,
    MiscToggleKeyForceFog           = 628,
    MiscToggleKeyForceHitGroup      = 629,
    MiscToggleKeyDash               = 630,
    MiscToggleKeyGhost              = 631,
    MiscToggleKeyFastParachute      = 632,
    MiscToggleKeyBackJump           = 633,
    MiscToggleKeyEnemyVisibilityOverride = 634   // NOVO: RevealEnemy
};

extern bool forceHighFPS;
extern bool resetguest;
extern bool norecoil;
extern bool swapweapon;
extern bool aimsilent;
extern bool aimkillenable;
extern bool fastReload;
extern bool enableBlood;
extern bool noWater;
extern bool fastMedikit;
extern bool infiniteAmmo;
extern bool fastRunWithWeapon;
extern float fastRunSpeed;
extern float medikitRate;
extern bool istelekill;
extern bool isBigHead;
extern bool isfly;
extern bool SilentAim;
extern bool aimsilent2;
extern bool freemove;
extern bool freeswim;
extern bool forcefog;
extern bool forceHitGroup;
extern bool ESPSkeleton;
extern int  AimbotStyleBinding;
extern bool dash;          // NOVO
extern bool ghost;
extern bool fastparachute; // NOVO
extern bool kick;
extern bool aimsilentnew;
extern int g_AimSilentTargetMode;   // 0 - NearestToMe, 1 - NearestToCrosshair
extern int hitaimsilent;            // 1 - Head, 2 - Chest
extern bool SilentAimTargetHead;
extern bool isbackjump;
extern bool enemyVisibilityOverride; // NOVO

typedef NS_ENUM(NSInteger, VisualsToggleKey) {
    VisualsToggleKeyESPEnable = 100,
    VisualsToggleKeyESPLine   = 101,
    VisualsToggleKeyESPBox    = 102,
    VisualsToggleKeyESPHealth = 103,
    VisualsToggleKeyESPName   = 104,
    VisualsToggleKeyESPEnemies= 105,
    VisualsToggleKeyCircleFOV = 106, 
    VisualsToggleKeyESPSkeleton = 107,
};

// Updated Menu+Internals.h (add to enums)
typedef NS_ENUM(NSInteger, AimbotComboKey) {
    AimbotComboKeyMode = 0,
    AimbotComboKeyBone = 1,
    AimbotComboKeyWhen = 2,
    AimbotComboKeyAimbotStyle = 3, // Off / Vectored / Silent
    AimbotComboKeySilentTargetMode = 4, // NOVO: Silent NearestToMe / NearestToCrosshair
    AimbotComboKeySilentBone = 5 // NEW: Head / Chest
};

typedef NS_ENUM(NSInteger, AimbotToggleKey) {
    AimbotToggleKeyMain          = 0,
    AimbotToggleKeyShowFov       = 1,
    AimbotToggleKeyIgnoreBots    = 2,
    AimbotToggleKeyIgnoreKnocked = 3,
    AimbotToggleKeyOnlyVisible   = 4,
    AimbotToggleKeyIgnoreFreezeEnemies     = 5,
    AimbotToggleKeyIgnoreEnemiesInVehicle  = 6,
    AimbotToggleKeySilentAim     = 7,   // já existia
    AimbotToggleKeySilentTargetBone = 8  // NOVO: controla hitaimsilent (Head/Chest)
};

typedef NS_ENUM(NSInteger, SettingsToggleKey) {
    SettingsToggleKeyStreamMode = 200,
    SettingsToggleKeyDisableEspInSpectator = 201,
    SettingsToggleKeyShowFpsDynamicIsland = 202,
    SettingsToggleKeyReportGuard = 203,   // NOVO
};

typedef NS_ENUM(NSInteger, SettingsTags) {
    kTagSettingsRowBase   = 9400,
    kTagCheckSquare       = 9001,
    kTagCheckGlyph        = 9002
};

static const CGFloat kComboTitleHeight   = 18.0;
static const CGFloat kComboRowHeight     = 36.0;
static const CGFloat kComboGapY          = 8.0;

@interface Menu (ScrollHelpers)
- (UIScrollView *)_makeSettingsScrollBelowY:(CGFloat)startY inContainer:(UIView *)container;
- (UIScrollView *)_makeContentScrollBelowY:(CGFloat)startY inContainer:(UIView *)container;
@end
static const CGFloat kComboCornerRadius  = 10.0;
static const CGFloat kComboArrowSize     = 16.0;
static const CGFloat kComboListRowH      = 34.0;
static const CGFloat kComboListMaxVis    = 6;

typedef NS_ENUM(NSInteger, ComboTags) {
    kTagComboRowBase    = 9300,
    kTagComboValueLabel = 9201,
    kTagComboArrowImage = 9202
};

typedef NS_ENUM(NSInteger, ComboOverlayTags) {
    kTagComboOverlay = 9250,
    kTagComboListBox = 9251
};

typedef NS_ENUM(NSInteger, CheckboxTags) {
    kTagCheckboxSquare = 9001,
    kTagCheckboxCheck  = 9002
};

typedef NS_ENUM(NSInteger, MenuTheme) {
    MenuThemeDark = 0,
    MenuThemeLight = 1
};

const NSInteger kTagAccentLabel = 9701;

typedef NS_ENUM(NSInteger, MiscSliderKey) {
    MiscSliderKeyMedikitRate     = 150,
    MiscSliderKeyFastRunSpeed    = 151
};

static const NSInteger kTagMiscScroll = 88101;

static const CGFloat kGapRow            = 8.0;
static const CGFloat kGapSectionEnd     = 12.0;
static const CGFloat kInsetXDiv         = 14.0;
static const CGFloat kGapBeforeDivider  = 8.0;
static const CGFloat kGapAfterDivider   = 8.0;

typedef NS_ENUM(NSInteger, MiscSectionTags) {
    kTagAimKillContainer = 88120,
    kTagAimKillDivider   = 88121,
    kTagAimKillAutoRow   = 88122,
};
