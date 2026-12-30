#import "ModMenuViewController.h"
#import "esp.h"
#import "ESPPrefs.h"
#import "menu.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static const void *kKeyKey = &kKeyKey;
static const void *kRowTitleKey = &kRowTitleKey;
static const void *kValueLabelKey = &kValueLabelKey;
static const void *kMinValKey = &kMinValKey;
static const void *kMaxValKey = &kMaxValKey;
static const void *kIsIntKey = &kIsIntKey;
static const void *kSegTitlesKey = &kSegTitlesKey;
static const void *kSegKey = &kSegKey;

static const NSInteger kSegmentTrackTag = 9101;

// Mizze Dark / Red Theme (matching main-preview.html)
static inline UIColor *MZBgShell(void)   { return [UIColor colorWithRed:0.039f green:0.039f blue:0.039f alpha:0.98f]; } // #0a0a0a
static inline UIColor *MZMainPanel(void) { return [UIColor colorWithRed:0.067f green:0.067f blue:0.071f alpha:1.0f]; }  // #111112
static inline UIColor *MZCard(void)      { return [UIColor colorWithRed:0.098f green:0.098f blue:0.110f alpha:1.0f]; }  // #19191c
static inline UIColor *MZBorder(void)    { return [UIColor colorWithWhite:1.0f alpha:0.06f]; }
static inline UIColor *MZText(void)      { return [UIColor colorWithRed:0.949f green:0.949f blue:0.961f alpha:1.0f]; }  // #f2f2f5
static inline UIColor *MZMuted(void)     { return [UIColor colorWithRed:0.486f green:0.486f blue:0.522f alpha:1.0f]; }  // #7c7c85
static inline UIColor *MZRed(void)       { return [UIColor colorWithRed:0.902f green:0.224f blue:0.275f alpha:1.0f]; }  // #e63946
static inline UIColor *MZRedSoft(void)   { return [UIColor colorWithRed:0.902f green:0.224f blue:0.275f alpha:0.18f]; }

static UIFont *MZFont(CGFloat size, UIFontWeight weight) {
    return [UIFont systemFontOfSize:size weight:weight];
}

@interface ModMenuViewController ()
@property (nonatomic, strong) UIView *floatingPanel;
@property (nonatomic, strong) UIView *sidebarView;
@property (nonatomic, strong) UIView *mainPanelView;
@property (nonatomic, strong) UIView *topbarView;
@property (nonatomic, strong) UILabel *pageTitleLabel;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) UIScrollView *contentScrollView;
@property (nonatomic, strong) UIView *contentContainer;
@property (nonatomic, strong) NSMutableArray<UIButton *> *tabButtons;
@property (nonatomic, assign) NSInteger currentTab;

// Layout metrics (adaptive portrait vs landscape)
@property (nonatomic, assign) BOOL isPortraitLayout;
@property (nonatomic, assign) CGFloat panelW;
@property (nonatomic, assign) CGFloat panelH;
@property (nonatomic, assign) CGFloat topbarH;
@property (nonatomic, assign) CGFloat sidebarW;
@property (nonatomic, assign) CGRect closeBtnFrameInPanel;
@property (nonatomic, assign) CGRect dragRegionInPanel;

// Touch routing state for SpringBoard forwarding
@property (nonatomic, assign) NSInteger trackingPointerId;
@property (nonatomic, assign) CGPoint touchStartPoint;
@property (nonatomic, assign) CGFloat startScrollOffsetY;
@property (nonatomic, assign) BOOL isContentDragging;
@property (nonatomic, assign) BOOL menuDragging;
@property (nonatomic, assign) BOOL touchOnClose;
@property (nonatomic, assign) CGPoint menuDragStartCenter;
@property (nonatomic, assign) CGPoint menuDragStartPoint;
@property (nonatomic, strong) UISwitch *pendingSwitch;
@property (nonatomic, strong) UIView *pendingSegment;
@property (nonatomic, strong) UISlider *activeSlider;
@property (nonatomic, assign) NSInteger pendingTabIdx;
@end

@implementation ModMenuViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.tabButtons = [NSMutableArray array];
    self.trackingPointerId = -1;
    self.pendingTabIdx = -1;
    self.currentTab = 0;

    [self buildPanel];
    [self selectTab:0];
}

- (void)computeMetrics {
    CGSize scr = self.view.bounds.size;
    if (scr.width < 100.0f) scr = UIScreen.mainScreen.bounds.size;
    self.isPortraitLayout = (scr.width < scr.height || scr.width < 520.0f);
    if (self.isPortraitLayout) {
        self.panelW = MIN(356.0f, scr.width - 20.0f);
        self.panelH = MIN(480.0f, scr.height - 80.0f);
        self.topbarH = 92.0f; // brand row (48) + horizontal tab strip (44)
        self.sidebarW = 0.0f;
    } else {
        self.panelW = MIN(560.0f, scr.width - 32.0f);
        self.panelH = MIN(370.0f, scr.height - 40.0f);
        self.topbarH = 48.0f;
        self.sidebarW = 158.0f;
    }
}

- (void)buildPanel {
    [self computeMetrics];

    CGSize scr = self.view.bounds.size;
    if (scr.width < 100.0f) scr = UIScreen.mainScreen.bounds.size;
    CGFloat px = (scr.width - self.panelW) * 0.5f;
    CGFloat py = (scr.height - self.panelH) * 0.5f;

    _floatingPanel = [[UIView alloc] initWithFrame:CGRectMake(px, py, self.panelW, self.panelH)];
    _floatingPanel.backgroundColor = MZBgShell();
    _floatingPanel.layer.cornerRadius = 18.0f;
    _floatingPanel.layer.borderWidth = 1.0f;
    _floatingPanel.layer.borderColor = MZBorder().CGColor;
    _floatingPanel.clipsToBounds = YES;
    [self.view addSubview:_floatingPanel];

    NSArray<NSString *> *titles = @[@"ESP", @"Silent Aim", @"Settings"];

    if (self.isPortraitLayout) {
        // Vertical / Portrait-first layout
        _topbarView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.panelW, self.topbarH)];
        _topbarView.backgroundColor = MZBgShell();
        [_floatingPanel addSubview:_topbarView];

        UIView *badge = [[UIView alloc] initWithFrame:CGRectMake(14, 12, 26, 26)];
        badge.backgroundColor = MZRed();
        badge.layer.cornerRadius = 8.0f;
        UILabel *badgeTxt = [[UILabel alloc] initWithFrame:badge.bounds];
        badgeTxt.text = @"M";
        badgeTxt.textColor = [UIColor whiteColor];
        badgeTxt.font = MZFont(14.0f, UIFontWeightBold);
        badgeTxt.textAlignment = NSTextAlignmentCenter;
        [badge addSubview:badgeTxt];
        [_topbarView addSubview:badge];

        UILabel *brand = [[UILabel alloc] initWithFrame:CGRectMake(48, 10, 160, 18)];
        brand.text = @"Mizze";
        brand.textColor = MZText();
        brand.font = MZFont(15.0f, UIFontWeightBold);
        [_topbarView addSubview:brand];

        UILabel *ver = [[UILabel alloc] initWithFrame:CGRectMake(48, 28, 160, 14)];
        ver.text = @"FFVN 1.135.1";
        ver.textColor = MZMuted();
        ver.font = MZFont(11.0f, UIFontWeightMedium);
        [_topbarView addSubview:ver];

        self.closeBtnFrameInPanel = CGRectMake(self.panelW - 44, 10, 32, 32);
        _closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
        _closeButton.frame = self.closeBtnFrameInPanel;
        [_closeButton setTitle:@"✕" forState:UIControlStateNormal];
        [_closeButton setTitleColor:MZMuted() forState:UIControlStateNormal];
        _closeButton.titleLabel.font = MZFont(16.0f, UIFontWeightBold);
        [_closeButton addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
        [_topbarView addSubview:_closeButton];

        self.dragRegionInPanel = CGRectMake(0, 0, self.panelW - 48, 48);

        // Horizontal tab strip inside topbar
        CGFloat stripX = 10.0f;
        CGFloat stripW = self.panelW - 20.0f;
        CGFloat btnW = (stripW - 12.0f) / 3.0f;
        for (NSInteger i = 0; i < (NSInteger)titles.count; i++) {
            UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
            btn.frame = CGRectMake(stripX + i * (btnW + 6.0f), 50.0f, btnW, 34.0f);
            btn.tag = i;
            btn.layer.cornerRadius = 9.0f;
            btn.titleLabel.font = MZFont(13.0f, UIFontWeightSemibold);
            [btn setTitle:titles[i] forState:UIControlStateNormal];
            [btn addTarget:self action:@selector(tabButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
            [_topbarView addSubview:btn];
            [self.tabButtons addObject:btn];
        }

        _mainPanelView = [[UIView alloc] initWithFrame:CGRectMake(8, self.topbarH, self.panelW - 16, self.panelH - self.topbarH - 8)];
        _mainPanelView.backgroundColor = MZMainPanel();
        _mainPanelView.layer.cornerRadius = 14.0f;
        _mainPanelView.clipsToBounds = YES;
        [_floatingPanel addSubview:_mainPanelView];

        _contentScrollView = [[UIScrollView alloc] initWithFrame:_mainPanelView.bounds];
        _contentScrollView.showsVerticalScrollIndicator = NO;
        [_mainPanelView addSubview:_contentScrollView];
    } else {
        // Landscape layout (matching main-preview.html sidebar + main-panel)
        _sidebarView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.sidebarW, self.panelH)];
        _sidebarView.backgroundColor = MZBgShell();
        [_floatingPanel addSubview:_sidebarView];

        UIView *badge = [[UIView alloc] initWithFrame:CGRectMake(14, 16, 28, 28)];
        badge.backgroundColor = MZRed();
        badge.layer.cornerRadius = 8.0f;
        UILabel *badgeTxt = [[UILabel alloc] initWithFrame:badge.bounds];
        badgeTxt.text = @"M";
        badgeTxt.textColor = [UIColor whiteColor];
        badgeTxt.font = MZFont(15.0f, UIFontWeightBold);
        badgeTxt.textAlignment = NSTextAlignmentCenter;
        [badge addSubview:badgeTxt];
        [_sidebarView addSubview:badge];

        UILabel *brand = [[UILabel alloc] initWithFrame:CGRectMake(50, 14, 96, 18)];
        brand.text = @"Mizze";
        brand.textColor = MZText();
        brand.font = MZFont(14.0f, UIFontWeightBold);
        [_sidebarView addSubview:brand];

        UILabel *ver = [[UILabel alloc] initWithFrame:CGRectMake(50, 32, 96, 14)];
        ver.text = @"FFVN 1.135.1";
        ver.textColor = MZMuted();
        ver.font = MZFont(11.0f, UIFontWeightMedium);
        [_sidebarView addSubview:ver];

        for (NSInteger i = 0; i < (NSInteger)titles.count; i++) {
            UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
            btn.frame = CGRectMake(10, 66 + i * 42, self.sidebarW - 20, 36);
            btn.tag = i;
            btn.layer.cornerRadius = 9.0f;
            btn.titleLabel.font = MZFont(13.0f, UIFontWeightSemibold);
            btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
            btn.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 12);
            [btn setTitle:titles[i] forState:UIControlStateNormal];
            [btn addTarget:self action:@selector(tabButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
            [_sidebarView addSubview:btn];
            [self.tabButtons addObject:btn];
        }

        _mainPanelView = [[UIView alloc] initWithFrame:CGRectMake(self.sidebarW, 8, self.panelW - self.sidebarW - 8, self.panelH - 16)];
        _mainPanelView.backgroundColor = MZMainPanel();
        _mainPanelView.layer.cornerRadius = 14.0f;
        _mainPanelView.clipsToBounds = YES;
        [_floatingPanel addSubview:_mainPanelView];

        _topbarView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, _mainPanelView.bounds.size.width, self.topbarH)];
        [_mainPanelView addSubview:_topbarView];

        _pageTitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 12, 200, 24)];
        _pageTitleLabel.text = @"ESP";
        _pageTitleLabel.textColor = MZText();
        _pageTitleLabel.font = MZFont(18.0f, UIFontWeightBold);
        [_topbarView addSubview:_pageTitleLabel];

        self.closeBtnFrameInPanel = CGRectMake(self.panelW - 48, 14, 32, 32);
        _closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
        _closeButton.frame = CGRectMake(_topbarView.bounds.size.width - 42, 8, 32, 32);
        [_closeButton setTitle:@"✕" forState:UIControlStateNormal];
        [_closeButton setTitleColor:MZMuted() forState:UIControlStateNormal];
        _closeButton.titleLabel.font = MZFont(16.0f, UIFontWeightBold);
        [_closeButton addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
        [_topbarView addSubview:_closeButton];

        self.dragRegionInPanel = CGRectMake(0, 0, self.panelW - 52, 56);

        _contentScrollView = [[UIScrollView alloc] initWithFrame:CGRectMake(0, self.topbarH, _mainPanelView.bounds.size.width, _mainPanelView.bounds.size.height - self.topbarH)];
        _contentScrollView.showsVerticalScrollIndicator = NO;
        [_mainPanelView addSubview:_contentScrollView];
    }

    _contentContainer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, _contentScrollView.bounds.size.width, 100)];
    [_contentScrollView addSubview:_contentContainer];
}

- (void)closeTapped {
    if (self.onCloseBlock) self.onCloseBlock();
}

- (void)tabButtonTapped:(UIButton *)sender {
    [self selectTab:sender.tag];
}

- (void)selectTab:(NSInteger)tabIdx {
    self.currentTab = tabIdx;
    NSArray<NSString *> *titles = @[@"ESP", @"Silent Aim", @"Settings"];
    if (_pageTitleLabel && tabIdx < (NSInteger)titles.count) {
        _pageTitleLabel.text = titles[tabIdx];
    }
    for (UIButton *btn in self.tabButtons) {
        BOOL sel = (btn.tag == tabIdx);
        btn.backgroundColor = sel ? MZRed() : [UIColor clearColor];
        [btn setTitleColor:(sel ? [UIColor whiteColor] : MZMuted()) forState:UIControlStateNormal];
    }
    [self rebuildTabContent];
}

- (void)rebuildTabContent {
    for (UIView *v in _contentContainer.subviews) [v removeFromSuperview];
    CGFloat w = _contentScrollView.bounds.size.width;
    CGFloat pad = 10.0f;
    CGFloat rowW = w - pad * 2.0f;
    __block CGFloat y = 10.0f;

    UIView *(^addToggle)(NSString *, NSString *, NSString *, BOOL) = ^(NSString *title, NSString *sub, NSString *key, BOOL def) {
        UIView *card = [[UIView alloc] initWithFrame:CGRectMake(pad, y, rowW, 54.0f)];
        card.backgroundColor = MZCard();
        card.layer.cornerRadius = 11.0f;
        card.layer.borderWidth = 1.0f;
        card.layer.borderColor = MZBorder().CGColor;

        UILabel *tl = [[UILabel alloc] initWithFrame:CGRectMake(14, 9, rowW - 76, 18)];
        tl.text = title;
        tl.textColor = MZText();
        tl.font = MZFont(14.0f, UIFontWeightSemibold);
        [card addSubview:tl];

        UILabel *sl = [[UILabel alloc] initWithFrame:CGRectMake(14, 29, rowW - 76, 15)];
        sl.text = sub;
        sl.textColor = MZMuted();
        sl.font = MZFont(11.0f, UIFontWeightRegular);
        [card addSubview:sl];

        UISwitch *sw = [[UISwitch alloc] init];
        sw.onTintColor = MZRed();
        sw.on = ESPPrefsBool(key, def);
        objc_setAssociatedObject(sw, kKeyKey, key, OBJC_ASSOCIATION_COPY_NONATOMIC);
        [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        CGSize ssz = sw.intrinsicContentSize;
        sw.frame = CGRectMake(rowW - ssz.width - 12, (54.0f - ssz.height) * 0.5f, ssz.width, ssz.height);
        [card addSubview:sw];

        [_contentContainer addSubview:card];
        y += 62.0f;
        return card;
    };

    void (^addSlider)(NSString *, NSString *, float, float, float, BOOL) = ^(NSString *title, NSString *key, float mn, float mx, float def, BOOL isInt) {
        UIView *card = [[UIView alloc] initWithFrame:CGRectMake(pad, y, rowW, 64.0f)];
        card.backgroundColor = MZCard();
        card.layer.cornerRadius = 11.0f;
        card.layer.borderWidth = 1.0f;
        card.layer.borderColor = MZBorder().CGColor;

        float val = ESPPrefsFloat(key, def);
        if (val < mn) val = mn;
        if (val > mx) val = mx;

        UILabel *tl = [[UILabel alloc] initWithFrame:CGRectMake(14, 8, rowW - 90, 18)];
        tl.text = title;
        tl.textColor = MZText();
        tl.font = MZFont(13.5f, UIFontWeightSemibold);
        [card addSubview:tl];

        UILabel *vl = [[UILabel alloc] initWithFrame:CGRectMake(rowW - 74, 8, 60, 18)];
        vl.text = isInt ? [NSString stringWithFormat:@"%d", (int)roundf(val)] : [NSString stringWithFormat:@"%.0f", val];
        vl.textColor = MZRed();
        vl.font = MZFont(13.0f, UIFontWeightBold);
        vl.textAlignment = NSTextAlignmentRight;
        [card addSubview:vl];

        UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(14, 30, rowW - 28, 28)];
        slider.minimumValue = mn;
        slider.maximumValue = mx;
        slider.value = val;
        slider.minimumTrackTintColor = MZRed();
        slider.maximumTrackTintColor = [UIColor colorWithWhite:1.0f alpha:0.12f];
        objc_setAssociatedObject(slider, kKeyKey, key, OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(slider, kValueLabelKey, vl, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(slider, kIsIntKey, @(isInt), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
        [card addSubview:slider];

        [_contentContainer addSubview:card];
        y += 72.0f;
    };

    void (^addSegment)(NSString *, NSString *, NSArray<NSString *> *) = ^(NSString *title, NSString *key, NSArray<NSString *> *opts) {
        UIView *card = [[UIView alloc] initWithFrame:CGRectMake(pad, y, rowW, 70.0f)];
        card.backgroundColor = MZCard();
        card.layer.cornerRadius = 11.0f;
        card.layer.borderWidth = 1.0f;
        card.layer.borderColor = MZBorder().CGColor;

        UILabel *tl = [[UILabel alloc] initWithFrame:CGRectMake(14, 8, rowW - 28, 16)];
        tl.text = title;
        tl.textColor = MZText();
        tl.font = MZFont(13.0f, UIFontWeightSemibold);
        [card addSubview:tl];

        UIView *track = [[UIView alloc] initWithFrame:CGRectMake(12, 30, rowW - 24, 30)];
        track.tag = kSegmentTrackTag;
        track.backgroundColor = [UIColor colorWithWhite:1.0f alpha:0.05f];
        track.layer.cornerRadius = 8.0f;
        [card addSubview:track];

        NSInteger sel = (NSInteger)ESPPrefsFloat(key, 0.0f);
        if (sel < 0 || sel >= (NSInteger)opts.count) sel = 0;
        CGFloat segW = track.bounds.size.width / (CGFloat)opts.count;
        for (NSInteger i = 0; i < (NSInteger)opts.count; i++) {
            UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(i * segW + 2, 2, segW - 4, 26)];
            lbl.text = opts[i];
            lbl.textAlignment = NSTextAlignmentCenter;
            lbl.font = MZFont(12.0f, UIFontWeightSemibold);
            lbl.layer.cornerRadius = 6.0f;
            lbl.clipsToBounds = YES;
            lbl.backgroundColor = (i == sel) ? MZRed() : [UIColor clearColor];
            lbl.textColor = (i == sel) ? [UIColor whiteColor] : MZMuted();
            lbl.tag = 500 + i;
            [track addSubview:lbl];
        }

        objc_setAssociatedObject(card, kSegKey, key, OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(card, kSegTitlesKey, opts, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [_contentContainer addSubview:card];
        y += 78.0f;
    };

    if (self.currentTab == 0) {
        addToggle(@"Enable ESP", @"Master enemy overlay for FFVN", @"EnableESP", YES);
        addToggle(@"Box", @"2D bounding box around enemies", @"Box", YES);
        addToggle(@"Skeleton", @"Enemy bone structure", @"Bone", YES);
        addToggle(@"Health Bar", @"Show enemy HP status", @"Health", YES);
        addToggle(@"Nickname", @"Display player name", @"Name", YES);
        addToggle(@"Distance", @"Show distance in meters", @"Distance", YES);
        addToggle(@"Snapline", @"Draw line to enemy", @"Line", YES);
        addToggle(@"Enemy Count", @"Live enemy counter at top", @"Count", YES);
        addToggle(@"Show Bots", @"Include AI bots on ESP", @"EspBot", YES);
        addSlider(@"ESP Refresh (Hz)", @"EspTickHz", 30.0f, 60.0f, 45.0f, YES);
    } else if (self.currentTab == 1) {
        addToggle(@"Silent Aim", @"Redirect shots to target (Silent only)", @"AimSilent", NO);
        addToggle(@"Wall Through", @"Allow Silent Aim through cover", @"AimBehindWall", NO);
        addToggle(@"FOV Circle", @"Show Silent Aim FOV ring", @"ShowFovCircle", YES);
        addSlider(@"FOV Radius", @"FovSize", 10.0f, 190.0f, 120.0f, YES);
        addSlider(@"Aim Distance (m)", @"AimDistance", 20.0f, 300.0f, 150.0f, YES);
        addSegment(@"Target Bone", @"AimPos", @[@"Head", @"Neck", @"Chest"]);
        addToggle(@"Target Bots", @"Lock Silent Aim onto bots", @"AimOnBot", YES);
    } else {
        addToggle(@"Streamer Mode", @"Hide ESP & menu from recording", @"StreamerMode", NO);
        addToggle(@"Float Silent Button", @"Quick SILENT toggle on screen", @"FloatAimBtn", YES);
        addToggle(@"Float Bone Button", @"Quick HEAD/NECK/BODY button", @"FloatAimPosBtn", YES);
        addToggle(@"Hide Menu Icon", @"Hide floating Mizze icon", @"HideMenu1", NO);
    }

    _contentContainer.frame = CGRectMake(0, 0, w, MAX(y + 10.0f, _contentScrollView.bounds.size.height));
    _contentScrollView.contentSize = _contentContainer.frame.size;
    _contentScrollView.contentOffset = CGPointZero;
}

- (void)switchChanged:(UISwitch *)sender {
    NSString *key = objc_getAssociatedObject(sender, kKeyKey);
    if (!key) return;
    ESPPrefsSetBool(key, sender.isOn);
    ESPPrefsSync();
    ESPSyncFromPrefs();
    [[NSNotificationCenter defaultCenter] postNotificationName:@"AimPosChangedNotification" object:nil];
}

- (void)sliderChanged:(UISlider *)sender {
    NSString *key = objc_getAssociatedObject(sender, kKeyKey);
    UILabel *vl = objc_getAssociatedObject(sender, kValueLabelKey);
    BOOL isInt = [objc_getAssociatedObject(sender, kIsIntKey) boolValue];
    if (vl) {
        vl.text = isInt ? [NSString stringWithFormat:@"%d", (int)roundf(sender.value)] : [NSString stringWithFormat:@"%.0f", sender.value];
    }
    if (key) {
        ESPPrefsSetFloatLive(key, sender.value);
    }
}

- (void)handleSegmentTapForRow:(UIView *)row atPoint:(CGPoint)inContent {
    UIView *track = [row viewWithTag:kSegmentTrackTag];
    NSString *key = objc_getAssociatedObject(row, kSegKey);
    NSArray<NSString *> *opts = objc_getAssociatedObject(row, kSegTitlesKey);
    if (!track || !key || !opts.count) return;
    CGPoint inTrack = CGPointMake(inContent.x - row.frame.origin.x - track.frame.origin.x,
                                  inContent.y - row.frame.origin.y - track.frame.origin.y);
    NSInteger idx = (NSInteger)(inTrack.x / (track.bounds.size.width / (CGFloat)opts.count));
    if (idx < 0) idx = 0;
    if (idx >= (NSInteger)opts.count) idx = (NSInteger)opts.count - 1;
    ESPPrefsSetFloat(key, (float)idx);
    ESPPrefsSync();
    ESPSyncFromPrefs();
    for (UILabel *lbl in track.subviews) {
        if (![lbl isKindOfClass:[UILabel class]]) continue;
        BOOL sel = ((lbl.tag - 500) == idx);
        lbl.backgroundColor = sel ? MZRed() : [UIColor clearColor];
        lbl.textColor = sel ? [UIColor whiteColor] : MZMuted();
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:@"AimPosChangedNotification" object:nil];
}

- (BOOL)handleTouchAtViewPoint:(CGPoint)point phase:(NSInteger)phase pointerId:(NSInteger)pointerId {
    BOOL insidePanel = CGRectContainsPoint(_floatingPanel.frame, point);
    UITouchPhase ph = (UITouchPhase)phase;

    if (ph == UITouchPhaseBegan) {
        if (!insidePanel) return NO;
        _trackingPointerId = pointerId;
        _touchStartPoint = point;
        _startScrollOffsetY = _contentScrollView.contentOffset.y;
        _isContentDragging = NO;
        _menuDragging = NO;
        _touchOnClose = NO;
        _pendingSwitch = nil;
        _pendingSegment = nil;
        _activeSlider = nil;
        _pendingTabIdx = -1;

        CGPoint inPanel = CGPointMake(point.x - _floatingPanel.frame.origin.x,
                                      point.y - _floatingPanel.frame.origin.y);

        if (CGRectContainsPoint(CGRectInset(self.closeBtnFrameInPanel, -10, -10), inPanel)) {
            _touchOnClose = YES;
            return YES;
        }

        // Check tab buttons (landscape sidebar or portrait horizontal strip)
        for (UIButton *btn in self.tabButtons) {
            CGRect btnInPanel = [btn.superview convertRect:btn.frame toView:_floatingPanel];
            if (CGRectContainsPoint(btnInPanel, inPanel)) {
                _pendingTabIdx = btn.tag;
                return YES;
            }
        }

        if (CGRectContainsPoint(self.dragRegionInPanel, inPanel)) {
            _menuDragging = YES;
            _menuDragStartCenter = _floatingPanel.center;
            _menuDragStartPoint = point;
            return YES;
        }

        // Content area hit test
        CGPoint inContent = [_floatingPanel convertPoint:inPanel toView:_contentContainer];
        if (CGRectContainsPoint(_contentScrollView.bounds, [_floatingPanel convertPoint:inPanel toView:_contentScrollView])) {
            for (UIView *card in _contentContainer.subviews) {
                if (!CGRectContainsPoint(card.frame, inContent)) continue;
                if ([card viewWithTag:kSegmentTrackTag]) {
                    _pendingSegment = card;
                    break;
                }
                for (UIView *sub in card.subviews) {
                    if ([sub isKindOfClass:[UISwitch class]]) {
                        _pendingSwitch = (UISwitch *)sub;
                        break;
                    }
                    if ([sub isKindOfClass:[UISlider class]]) {
                        _activeSlider = (UISlider *)sub;
                        break;
                    }
                }
                break;
            }
        }
        return YES;
    }

    if (ph == UITouchPhaseMoved && pointerId == _trackingPointerId) {
        if (_menuDragging) {
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            CGPoint c = CGPointMake(_menuDragStartCenter.x + (point.x - _menuDragStartPoint.x),
                                    _menuDragStartCenter.y + (point.y - _menuDragStartPoint.y));
            _floatingPanel.center = c;
            [CATransaction commit];
            return YES;
        }
        if (_activeSlider) {
            CGPoint inPanel = CGPointMake(point.x - _floatingPanel.frame.origin.x,
                                          point.y - _floatingPanel.frame.origin.y);
            CGPoint inContent = [_floatingPanel convertPoint:inPanel toView:_contentContainer];
            CGRect sf = [_activeSlider.superview convertRect:_activeSlider.frame toView:_contentContainer];
            CGFloat ratio = (inContent.x - sf.origin.x) / MAX(1.0f, sf.size.width);
            if (ratio < 0.0f) ratio = 0.0f;
            if (ratio > 1.0f) ratio = 1.0f;
            _activeSlider.value = _activeSlider.minimumValue + (float)ratio * (_activeSlider.maximumValue - _activeSlider.minimumValue);
            [self sliderChanged:_activeSlider];
            return YES;
        }
        CGFloat dy = point.y - _touchStartPoint.y;
        if (!_isContentDragging && fabs(dy) > 5.0f) {
            _isContentDragging = YES;
            _pendingSwitch = nil;
            _pendingSegment = nil;
            _pendingTabIdx = -1;
        }
        if (_isContentDragging) {
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            CGFloat maxOff = MAX(0.0f, _contentScrollView.contentSize.height - _contentScrollView.bounds.size.height);
            CGFloat ny = MAX(0.0f, MIN(maxOff, _startScrollOffsetY - dy));
            _contentScrollView.contentOffset = CGPointMake(0, ny);
            [CATransaction commit];
        }
        return YES;
    }

    if ((ph == UITouchPhaseEnded || ph == UITouchPhaseCancelled) && pointerId == _trackingPointerId) {
        if (!_isContentDragging && !_menuDragging && !_activeSlider) {
            if (_touchOnClose) {
                [self closeTapped];
            } else if (_pendingTabIdx >= 0 && _pendingTabIdx != self.currentTab) {
                [self selectTab:_pendingTabIdx];
            } else if (_pendingSwitch) {
                _pendingSwitch.on = !_pendingSwitch.on;
                [self switchChanged:_pendingSwitch];
            } else if (_pendingSegment) {
                CGPoint inPanel = CGPointMake(point.x - _floatingPanel.frame.origin.x,
                                              point.y - _floatingPanel.frame.origin.y);
                CGPoint inContent = [_floatingPanel convertPoint:inPanel toView:_contentContainer];
                [self handleSegmentTapForRow:_pendingSegment atPoint:inContent];
            }
        }
        if (_activeSlider) {
            NSString *key = objc_getAssociatedObject(_activeSlider, kKeyKey);
            if (key) {
                ESPPrefsSetFloat(key, _activeSlider.value);
                ESPPrefsSync();
                ESPSyncFromPrefs();
            }
        }
        _trackingPointerId = -1;
        _touchOnClose = NO;
        _menuDragging = NO;
        _isContentDragging = NO;
        _pendingSwitch = nil;
        _pendingSegment = nil;
        _activeSlider = nil;
        _pendingTabIdx = -1;
        return YES;
    }

    return insidePanel && pointerId == _trackingPointerId;
}

@end
