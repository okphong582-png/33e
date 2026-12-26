#import "ModMenuViewController.h"
#import "../esp/drawing_view/esp.h"
#import "../esp/drawing_view/ESPStyle.h"
#import <objc/runtime.h>
#import "UIView+SecureView.h"
#import "MizzeTheme.h"
#import "MizzeLogo.h"
#include "MizzeMenuLayout.h"
#import "MizzeMenuPrefs.h"
#include <cmath>
#include "../esp/Core/PlayerModes.h"

// --- BẢNG MÀU (FOXES LIGHT / TEAL ACCENT) ---
static inline UIColor *FTeal() { return [UIColor colorWithRed:0.10 green:0.68 blue:0.65 alpha:1.0]; }
static inline UIColor *FText() { return [UIColor colorWithRed:0.14 green:0.16 blue:0.19 alpha:1.0]; }
static inline UIColor *FMuted() { return [UIColor colorWithRed:0.52 green:0.55 blue:0.60 alpha:1.0]; }
static inline UIColor *FSep() { return [UIColor colorWithRed:0.89 green:0.91 blue:0.94 alpha:1.0]; }
static inline UIColor *FMenuBg() { return [UIColor colorWithRed:0.985 green:0.99 blue:0.996 alpha:0.96]; }
static inline UIColor *FHeaderBg() { return [UIColor colorWithRed:0.96 green:0.97 blue:0.985 alpha:0.98]; }

// --- NÚT GẠT KIỂU PILL / IOS SWITCH TINH TẾ ---
@interface MizzeCheckBox : UIButton
@property(nonatomic,assign) BOOL on;
@property(nonatomic,strong) CAShapeLayer *trackLayer;
@property(nonatomic,strong) CAShapeLayer *thumbLayer;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@implementation MizzeCheckBox
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.trackLayer = [CAShapeLayer layer];
        self.thumbLayer = [CAShapeLayer layer];
        [self.layer addSublayer:self.trackLayer];
        [self.layer addSublayer:self.thumbLayer];

        self.thumbLayer.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.18].CGColor;
        self.thumbLayer.shadowOpacity = 1.0;
        self.thumbLayer.shadowOffset = CGSizeMake(0, 1.0);
        self.thumbLayer.shadowRadius = 1.5;
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    const CGFloat trackW = 44.0, trackH = 24.0;
    const CGFloat x = (self.bounds.size.width - trackW) * 0.5;
    const CGFloat y = (self.bounds.size.height - trackH) * 0.5;
    const CGFloat thumbD = 20.0;
    const CGFloat thumbX = self.on ? (x + trackW - thumbD - 2.0) : (x + 2.0);
    const CGFloat thumbY = y + (trackH - thumbD) * 0.5;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    self.trackLayer.path = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(x, y, trackW, trackH) cornerRadius:trackH * 0.5].CGPath;
    if (self.on) {
        self.trackLayer.fillColor = [FTeal() colorWithAlphaComponent:0.92].CGColor;
        self.trackLayer.strokeColor = FTeal().CGColor;
        self.trackLayer.lineWidth = 1.0;
    } else {
        self.trackLayer.fillColor = [UIColor colorWithRed:0.88 green:0.89 blue:0.91 alpha:1.0].CGColor;
        self.trackLayer.strokeColor = [UIColor colorWithRed:0.82 green:0.84 blue:0.87 alpha:1.0].CGColor;
        self.trackLayer.lineWidth = 1.0;
    }

    self.thumbLayer.path = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(thumbX, thumbY, thumbD, thumbD)].CGPath;
    self.thumbLayer.fillColor = [UIColor whiteColor].CGColor;

    [CATransaction commit];
}

- (void)setOn:(BOOL)on {
    _on = on;
    self.selected = on;
    [self setNeedsLayout];
    self.accessibilityValue = on ? @"Bật" : @"Tắt";
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    CGPathRef oldPath = self.thumbLayer.presentationLayer ? ((CAShapeLayer *)self.thumbLayer.presentationLayer).path : self.thumbLayer.path;
    id previous = oldPath ? (__bridge id)oldPath : nil;
    self.on = on;
    [self layoutIfNeeded];
    if (animated && previous && !UIAccessibilityIsReduceMotionEnabled()) {
        CABasicAnimation *move = [CABasicAnimation animationWithKeyPath:@"path"];
        move.fromValue = previous;
        move.toValue = (__bridge id)self.thumbLayer.path;
        move.duration = 0.15;
        [self.thumbLayer addAnimation:move forKey:@"switch"];
    }
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.78 : 1.0;
}
@end

@interface _0xDEADBEEE () <UIGestureRecognizerDelegate>
@property(nonatomic,strong) UIView *panel,*header,*titleBox,*headerDivider;
@property(nonatomic,strong) UIButton *closeBtn;
@property(nonatomic,strong) UIVisualEffectView *glass;
@property(nonatomic,strong) CAGradientLayer *menuGradient;
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) NSMutableArray<UIControl *> *controls;
@property(nonatomic,strong) UIControl *activeControl;
@property(nonatomic,assign) NSInteger pointer;
@property(nonatomic,assign) BOOL placedPanel,dragging,scrolling,isTappingTitle,isTappingClose;
@property(nonatomic,assign) CGFloat builtWidth,scrollOrigin;
@property(nonatomic,assign) CGPoint began,panelOrigin;
@end

@implementation _0xDEADBEEE
- (UILabel *)label:(NSString *)text frame:(CGRect)frame size:(CGFloat)size weight:(UIFontWeight)weight {
    UILabel *v = [[UILabel alloc] initWithFrame:frame];
    v.text = text;
    v.textColor = FText();
    v.font = [UIFont systemFontOfSize:size weight:weight];
    v.adjustsFontSizeToFitWidth = YES;
    v.minimumScaleFactor = 0.78;
    return v;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    MizzePrepareMenuPrefs();
    MizzePrepareCompactPrefs();
    self.view.backgroundColor = UIColor.clearColor;
    self.controls = [NSMutableArray array];
    self.pointer = -1;

    const CGFloat cornerRadius = 16.0;

    // KHUNG MENU NHỎ GỌN, BO TRÒN MỀM MẠI
    self.panel = [UIView new];
    self.panel.backgroundColor = FMenuBg();
    self.panel.layer.cornerRadius = cornerRadius;
    self.panel.layer.borderWidth = 0.8;
    self.panel.layer.borderColor = [UIColor colorWithRed:0.85 green:0.87 blue:0.90 alpha:0.95].CGColor;
    self.panel.layer.shadowColor = [UIColor colorWithWhite:0.0 alpha:0.20].CGColor;
    self.panel.layer.shadowOpacity = 1.0;
    self.panel.layer.shadowRadius = 16.0;
    self.panel.layer.shadowOffset = CGSizeMake(0, 6);
    [self.view addSubview:self.panel];

    // HIỆU ỨNG KÍNH MỜ SÁNG BO TRÒN KHỚP PANEL
    self.glass = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleLight]];
    self.glass.userInteractionEnabled = NO;
    self.glass.layer.cornerRadius = cornerRadius;
    self.glass.clipsToBounds = YES;
    self.glass.backgroundColor = FMenuBg();
    [self.panel addSubview:self.glass];

    // HEADER GỌN GÀNG
    self.header = [UIView new];
    self.header.backgroundColor = FHeaderBg();
    self.header.layer.cornerRadius = cornerRadius;
    self.header.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
    self.header.clipsToBounds = YES;
    [self.panel addSubview:self.header];

    UIImageView *gearIcon = [[UIImageView alloc] initWithFrame:CGRectZero];
    gearIcon.tag = 99;
    gearIcon.contentMode = UIViewContentModeScaleAspectFit;
    gearIcon.tintColor = FTeal();
    gearIcon.image = [UIImage systemImageNamed:@"gearshape.fill" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightSemibold]];
    [self.header addSubview:gearIcon];

    self.titleBox = [[UIView alloc] initWithFrame:CGRectZero];
    self.titleBox.backgroundColor = UIColor.clearColor;
    self.titleBox.tag = 20;

    UILabel *title = [self label:@"LEMONADE" frame:CGRectZero size:15 weight:UIFontWeightBold];
    title.tag = 10;
    title.textAlignment = NSTextAlignmentLeft;
    title.textColor = FTeal();
    title.userInteractionEnabled = NO;
    [self.titleBox addSubview:title];
    [self.header addSubview:self.titleBox];

    self.closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.closeBtn.tag = 101;
    self.closeBtn.tintColor = [UIColor colorWithRed:0.25 green:0.27 blue:0.31 alpha:1.0];
    [self.closeBtn setImage:[UIImage systemImageNamed:@"xmark" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightMedium]] forState:UIControlStateNormal];
    [self.closeBtn addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
    [self.header addSubview:self.closeBtn];

    self.headerDivider = [UIView new];
    self.headerDivider.backgroundColor = FSep();
    [self.header addSubview:self.headerDivider];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragHeader:)];
    pan.delegate = self;
    [self.header addGestureRecognizer:pan];

    self.scroll = [UIScrollView new];
    self.scroll.bounces = NO;
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.backgroundColor = UIColor.clearColor;
    self.scroll.layer.cornerRadius = cornerRadius;
    self.scroll.layer.maskedCorners = kCALayerMinXMaxYCorner | kCALayerMaxXMaxYCorner;
    self.scroll.clipsToBounds = YES;
    [self.panel addSubview:self.scroll];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect area = UIEdgeInsetsInsetRect(self.view.bounds, self.view.safeAreaInsets);
    CGFloat width = MIN(292.0, MAX(256.0, area.size.width * 0.68));
    CGFloat height = MIN(360.0, MAX(270.0, area.size.height * 0.52));

    CGRect f = self.panel.frame;
    f.size = CGSizeMake(width, height);
    if (!self.placedPanel) {
        f.origin = CGPointMake(CGRectGetMidX(area) - width * 0.5, CGRectGetMidY(area) - height * 0.5);
        self.placedPanel = YES;
    }
    self.panel.frame = f;

    self.glass.frame = self.panel.bounds;
    const CGFloat headerH = 44.0;
    self.header.frame = CGRectMake(0, 0, width, headerH);

    [self.header viewWithTag:99].frame = CGRectMake(14, (headerH - 18) * 0.5, 18, 18);
    self.titleBox.frame = CGRectMake(38, (headerH - 22) * 0.5, width - 78, 22);
    [self.header viewWithTag:10].frame = CGRectMake(0, 0, width - 78, 22);
    self.closeBtn.frame = CGRectMake(width - 40, (headerH - 32) * 0.5, 32, 32);
    self.headerDivider.frame = CGRectMake(0, headerH - 0.5, width, 0.5);

    self.scroll.frame = CGRectMake(0, headerH, width, height - headerH);
    if (fabs(self.builtWidth - self.scroll.bounds.size.width) > 0.5) {
        [self buildPage];
    }
}

- (void)closeMenu {
    if (self.onCloseBlock) self.onCloseBlock();
    [self.view removeFromSuperview];
}

- (CGFloat)contentWidth {
    return MAX(1.0, self.scroll.bounds.size.width);
}

// --- SLIDER LIỀN MẠCH ---
- (CGFloat)slider:(NSString *)title key:(NSString *)key min:(float)minimum max:(float)maximum fallback:(float)value y:(CGFloat)y isLastInGroup:(BOOL)isLastInGroup {
    UIView *rowBox = [[UIView alloc] initWithFrame:CGRectMake(0, y, [self contentWidth], 50)];
    rowBox.backgroundColor = UIColor.clearColor;

    UILabel *label = [self label:@"" frame:CGRectMake(14, 4, [self contentWidth] - 28, 18) size:11.5 weight:UIFontWeightMedium];
    label.textColor = FMuted();

    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(12, 22, [self contentWidth] - 24, 22)];
    slider.minimumValue = minimum;
    slider.maximumValue = maximum;
    slider.value = ESPPrefsFloat(key, value);
    slider.minimumTrackTintColor = FTeal();
    slider.maximumTrackTintColor = FSep();

    UIImage *thumbImage = [UIImage systemImageNamed:@"circle.fill" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightRegular]];
    UIImage *tintedThumb = [thumbImage imageWithTintColor:FTeal() renderingMode:UIImageRenderingModeAlwaysOriginal];
    [slider setThumbImage:tintedThumb forState:UIControlStateNormal];

    objc_setAssociatedObject(slider, "key", key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(slider, "title", title, OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(slider, "label", label, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    label.text = [NSString stringWithFormat:@"%@   %.0f%%", title, slider.value];
    [slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];

    [rowBox addSubview:label];
    [rowBox addSubview:slider];

    if (!isLastInGroup) {
        UIView *sep = [[UIView alloc] initWithFrame:CGRectMake(14, 49.5, [self contentWidth] - 14, 0.5)];
        sep.backgroundColor = FSep();
        [rowBox addSubview:sep];
    }

    [self.scroll addSubview:rowBox];
    [self.controls addObject:slider];
    return y + 50;
}

- (void)sliderChanged:(UISlider *)slider {
    NSString *key = objc_getAssociatedObject(slider, "key");
    ESPPrefsSetFloat(key, slider.value);
    ESPSyncFromPrefs();
    ((UILabel *)objc_getAssociatedObject(slider, "label")).text = [NSString stringWithFormat:@"%@   %.0f%%", objc_getAssociatedObject(slider, "title"), slider.value];
}

// --- HÀNG TOGGLE GẮN KẾT (DÙNG CHUNG CHO CẢ AIM, FOV VÀ ESP) ---
- (CGFloat)addToggleRowInView:(UIView *)container title:(NSString *)title key:(NSString *)key fallback:(BOOL)fallback y:(CGFloat)y width:(CGFloat)w rowH:(CGFloat)rowH isSilent:(BOOL)isSilent isLast:(BOOL)isLast {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, rowH)];
    row.backgroundColor = UIColor.clearColor;

    UILabel *lbl = [self label:title frame:CGRectMake(14, 0, w - 74, rowH) size:13.5 weight:UIFontWeightRegular];
    lbl.textColor = FText();
    [row addSubview:lbl];

    MizzeCheckBox *box = [[MizzeCheckBox alloc] initWithFrame:CGRectMake(w - 58, (rowH - 32) * 0.5, 48, 32)];
    NSString *aimMode = objc_getAssociatedObject(box, "aimMode");
    if ([aimMode isEqualToString:@"silent"]) {
        box.on = MizzeSilentAimOn();
    } else if ([aimMode isEqualToString:@"vector"]) {
        box.on = MizzeVectorAimOn();
    } else {
        box.on = isSilent ? MizzeAimEnabled() : ESPPrefsBool(key, fallback);
    }

    objc_setAssociatedObject(box, "key", key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(box, "isSilent", @(isSilent), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [box addTarget:self action:@selector(toggleControlPressed:) forControlEvents:UIControlEventTouchUpInside];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggleRow:)];
    tap.delegate = self;
    objc_setAssociatedObject(tap, "switch", box, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [row addGestureRecognizer:tap];

    [row addSubview:box];

    if (!isLast) {
        UIView *sep = [[UIView alloc] initWithFrame:CGRectMake(14, rowH - 0.5, w - 14, 0.5)];
        sep.backgroundColor = FSep();
        [row addSubview:sep];
    }

    [container addSubview:row];
    [self.controls addObject:box];
    return y + rowH;
}

- (void)buildPage {
    CGFloat offset = self.scroll.contentOffset.y;
    for (UIView *v in self.scroll.subviews) [v removeFromSuperview];
    [self.controls removeAllObjects];
    self.builtWidth = [self contentWidth];

    CGFloat w = [self contentWidth];
    CGFloat y = 10;
    const CGFloat rowH = 42.0;

    // KHỐI NEURAL AIM LIỀN MẠCH (SILENT AIM + VÒNG FOV + SLIDERS)
    UILabel *lbl1 = [self label:@"NEURAL AIM" frame:CGRectMake(14, y, w - 28, 16) size:10.5 weight:UIFontWeightSemibold];
    lbl1.textColor = FMuted();
    [self.scroll addSubview:lbl1];
    y += 20;

    const BOOL vectorOn = MizzeVectorAimOn();
    const CGFloat aimRows = vectorOn ? 5.0 : 4.0;
    UIView *aimContainer = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, rowH * aimRows + 50 * 2)];
    aimContainer.backgroundColor = UIColor.clearColor;
    [self.scroll addSubview:aimContainer];

    CGFloat ay = 0;
    ay = [self addToggleRowInView:aimContainer title:@"Bật Silent Aim" key:@"AimSilentMode" fallback:NO y:ay width:w rowH:rowH isSilent:YES isLast:NO];
    if (UIControl *c = self.controls.lastObject) objc_setAssociatedObject(c, "aimMode", @"silent", OBJC_ASSOCIATION_COPY_NONATOMIC);
    if ([self.controls.lastObject isKindOfClass:MizzeCheckBox.class]) ((MizzeCheckBox *)self.controls.lastObject).on = MizzeSilentAimOn();

    ay = [self addToggleRowInView:aimContainer title:@"Bật Aim Vector" key:@"AimVectorMode" fallback:NO y:ay width:w rowH:rowH isSilent:YES isLast:NO];
    if (UIControl *c = self.controls.lastObject) objc_setAssociatedObject(c, "aimMode", @"vector", OBJC_ASSOCIATION_COPY_NONATOMIC);
    if ([self.controls.lastObject isKindOfClass:MizzeCheckBox.class]) ((MizzeCheckBox *)self.controls.lastObject).on = vectorOn;

    if (vectorOn) {
        UIView *boneRow = [[UIView alloc] initWithFrame:CGRectMake(0, ay, w, rowH)];
        boneRow.backgroundColor = UIColor.clearColor;
        UILabel *boneLbl = [self label:@"Vị trí Aim" frame:CGRectMake(14, 0, w - 134, rowH) size:13.5 weight:UIFontWeightRegular];
        boneLbl.textColor = FText();
        [boneRow addSubview:boneLbl];

        UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"Đầu", @"Cổ"]];
        seg.frame = CGRectMake(w - 118, (rowH - 28) * 0.5, 104, 28);
        seg.selectedSegmentIndex = ESPPrefsBool(@"AimVectorNeck", NO) ? 1 : 0;
        seg.selectedSegmentTintColor = FTeal();
        [seg setTitleTextAttributes:@{NSForegroundColorAttributeName: FText(), NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightMedium]} forState:UIControlStateNormal];
        [seg setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor, NSFontAttributeName: [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold]} forState:UIControlStateSelected];
        [seg addTarget:self action:@selector(vectorBoneChanged:) forControlEvents:UIControlEventValueChanged];
        [boneRow addSubview:seg];

        UIView *bsep = [[UIView alloc] initWithFrame:CGRectMake(14, rowH - 0.5, w - 14, 0.5)];
        bsep.backgroundColor = FSep();
        [boneRow addSubview:bsep];
        [aimContainer addSubview:boneRow];
        [self.controls addObject:seg];
        ay += rowH;
    }

    ay = [self addToggleRowInView:aimContainer title:@"Bật AimMagic" key:@"AimMagic" fallback:NO y:ay width:w rowH:rowH isSilent:NO isLast:NO];
    ay = [self addToggleRowInView:aimContainer title:@"Vòng FOV" key:@"ShowFov" fallback:YES y:ay width:w rowH:rowH isSilent:NO isLast:NO];

    // Đặt slider vào aimContainer để gắn kết chặt chẽ với cụm Silent Aim & Vòng FOV
    UIView *fovSliderBox = [[UIView alloc] initWithFrame:CGRectMake(0, ay, w, 50)];
    UILabel *fovLbl = [self label:@"" frame:CGRectMake(14, 4, w - 28, 18) size:11.5 weight:UIFontWeightMedium];
    fovLbl.textColor = FMuted();
    UISlider *fovSlider = [[UISlider alloc] initWithFrame:CGRectMake(12, 22, w - 24, 22)];
    fovSlider.minimumValue = 5; fovSlider.maximumValue = 48;
    fovSlider.value = ESPPrefsFloat(@"SilentFovSize", 18);
    fovSlider.minimumTrackTintColor = FTeal(); fovSlider.maximumTrackTintColor = FSep();
    UIImage *thumb1 = [[UIImage systemImageNamed:@"circle.fill" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightRegular]] imageWithTintColor:FTeal() renderingMode:UIImageRenderingModeAlwaysOriginal];
    [fovSlider setThumbImage:thumb1 forState:UIControlStateNormal];
    objc_setAssociatedObject(fovSlider, "key", @"SilentFovSize", OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(fovSlider, "title", @"Tâm FOV", OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(fovSlider, "label", fovLbl, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    fovLbl.text = [NSString stringWithFormat:@"Tâm FOV   %.0f%%", fovSlider.value];
    [fovSlider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    UIView *sep1 = [[UIView alloc] initWithFrame:CGRectMake(14, 49.5, w - 14, 0.5)];
    sep1.backgroundColor = FSep();
    [fovSliderBox addSubview:fovLbl]; [fovSliderBox addSubview:fovSlider]; [fovSliderBox addSubview:sep1];
    [aimContainer addSubview:fovSliderBox];
    [self.controls addObject:fovSlider];
    ay += 50;

    UIView *headSliderBox = [[UIView alloc] initWithFrame:CGRectMake(0, ay, w, 50)];
    UILabel *headLbl = [self label:@"" frame:CGRectMake(14, 4, w - 28, 18) size:11.5 weight:UIFontWeightMedium];
    headLbl.textColor = FMuted();
    UISlider *headSlider = [[UISlider alloc] initWithFrame:CGRectMake(12, 22, w - 24, 22)];
    headSlider.minimumValue = 0; headSlider.maximumValue = 100;
    headSlider.value = ESPPrefsFloat(@"SilentHeadPercent", 75);
    headSlider.minimumTrackTintColor = FTeal(); headSlider.maximumTrackTintColor = FSep();
    UIImage *thumb2 = [[UIImage systemImageNamed:@"circle.fill" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightRegular]] imageWithTintColor:FTeal() renderingMode:UIImageRenderingModeAlwaysOriginal];
    [headSlider setThumbImage:thumb2 forState:UIControlStateNormal];
    objc_setAssociatedObject(headSlider, "key", @"SilentHeadPercent", OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(headSlider, "title", @"Tỷ lệ Đầu", OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(headSlider, "label", headLbl, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    headLbl.text = [NSString stringWithFormat:@"Tỷ lệ Đầu   %.0f%%", headSlider.value];
    [headSlider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [headSliderBox addSubview:headLbl]; [headSliderBox addSubview:headSlider];
    [aimContainer addSubview:headSliderBox];
    [self.controls addObject:headSlider];

    y += aimContainer.frame.size.height + 12;

    // KHỐI HOLOGRAM ESP LIỀN MẠCH
    UILabel *lbl2 = [self label:@"HOLOGRAM ESP" frame:CGRectMake(14, y, w - 28, 16) size:10.5 weight:UIFontWeightSemibold];
    lbl2.textColor = FMuted();
    [self.scroll addSubview:lbl2];
    y += 20;

    UIView *espContainer = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, rowH * 7)];
    espContainer.backgroundColor = UIColor.clearColor;
    [self.scroll addSubview:espContainer];

    CGFloat ey = 0;
    ey = [self addToggleRowInView:espContainer title:@"Bật ESP" key:@"ESPEnabled" fallback:YES y:ey width:w rowH:rowH isSilent:NO isLast:NO];
    ey = [self addToggleRowInView:espContainer title:@"Khung" key:@"Box" fallback:YES y:ey width:w rowH:rowH isSilent:NO isLast:NO];
    ey = [self addToggleRowInView:espContainer title:@"Line" key:@"Line" fallback:YES y:ey width:w rowH:rowH isSilent:NO isLast:NO];
    ey = [self addToggleRowInView:espContainer title:@"Tên" key:@"Name" fallback:YES y:ey width:w rowH:rowH isSilent:NO isLast:NO];
    ey = [self addToggleRowInView:espContainer title:@"Khoảng Cách" key:@"Dis" fallback:YES y:ey width:w rowH:rowH isSilent:NO isLast:NO];
    ey = [self addToggleRowInView:espContainer title:@"Máu" key:@"Health" fallback:YES y:ey width:w rowH:rowH isSilent:NO isLast:NO];
    ey = [self addToggleRowInView:espContainer title:@"Đếm địch" key:@"EnemyCount" fallback:YES y:ey width:w rowH:rowH isSilent:NO isLast:YES];

    y += rowH * 7 + 14;

    self.scroll.contentSize = CGSizeMake(w, y);
    self.scroll.contentOffset = CGPointMake(0, MAX(0, MIN(offset, y - self.scroll.bounds.size.height)));
}

- (void)vectorBoneChanged:(UISegmentedControl *)seg {
    MizzeSetVectorBoneNeck(seg.selectedSegmentIndex == 1);
    ESPClearAimLock();
    ESPSyncFromPrefs();
}

- (void)toggleControlPressed:(MizzeCheckBox *)box {
    [box setOn:!box.on animated:YES];
    NSString *key = objc_getAssociatedObject(box, "key");
    NSString *aimMode = objc_getAssociatedObject(box, "aimMode");
    BOOL isSilent = [objc_getAssociatedObject(box, "isSilent") boolValue];
    if ([aimMode isEqualToString:@"silent"]) {
        MizzeSetSilentAim(box.on);
        ESPClearAimLock();
        ESPSyncFromPrefs();
        dispatch_async(dispatch_get_main_queue(), ^{ [self buildPage]; });
        return;
    }
    if ([aimMode isEqualToString:@"vector"]) {
        MizzeSetVectorAim(box.on);
        ESPClearAimLock();
        ESPSyncFromPrefs();
        dispatch_async(dispatch_get_main_queue(), ^{ [self buildPage]; });
        return;
    }
    if (isSilent) {
        MizzeSetAimEnabled(box.on);
    } else {
        ESPPrefsSetBool(key, box.on);
    }
    ESPClearAimLock();
    ESPSyncFromPrefs();
}

- (void)toggleRow:(UITapGestureRecognizer *)tap {
    [(UIControl *)objc_getAssociatedObject(tap, "switch") sendActionsForControlEvents:UIControlEventTouchUpInside];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    for (UIView *v = touch.view; v && v != gesture.view; v = v.superview) {
        if ([v isKindOfClass:UIControl.class]) return NO;
    }
    return YES;
}

- (void)dragHeader:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) self.panelOrigin = self.panel.frame.origin;
    CGPoint d = [pan translationInView:self.view];
    CGRect f = self.panel.frame;
    f.origin = CGPointMake(self.panelOrigin.x + d.x, self.panelOrigin.y + d.y);
    self.panel.frame = f;
    [self viewDidLayoutSubviews];
}

- (void)setSlider:(UISlider *)slider point:(CGPoint)point {
    CGPoint p = [slider convertPoint:point fromView:self.view];
    CGFloat r = MAX(0, MIN(1, (p.x - 14) / MAX(1, slider.bounds.size.width - 28)));
    slider.value = slider.minimumValue + r * (slider.maximumValue - slider.minimumValue);
    [self sliderChanged:slider];
}

- (void)fovSliderTouchUp:(UISlider *)slider {}

- (BOOL)_0xF010:(CGPoint)point phase:(NSInteger)phase pointerId:(NSInteger)pointerId {
    if (phase == UITouchPhaseBegan) {
        if (!CGRectContainsPoint(self.panel.frame, point)) return NO;
        if (self.pointer != -1) return YES;
        self.pointer = pointerId;
        self.began = point;
        self.panelOrigin = self.panel.frame.origin;
        self.scrollOrigin = self.scroll.contentOffset.y;
        self.scrolling = NO;
        self.activeControl = nil;
        self.isTappingTitle = NO;
        self.isTappingClose = NO;

        // Ưu tiên kiểm tra chạm vào nút đóng X trước
        CGPoint closePoint = [self.closeBtn convertPoint:point fromView:self.view];
        CGRect closeHit = CGRectInset(self.closeBtn.bounds, -6, -6);
        if (CGRectContainsPoint(closeHit, closePoint)) {
            self.isTappingClose = YES;
            self.closeBtn.highlighted = YES;
            return YES;
        }

        CGPoint titlePoint = [self.titleBox convertPoint:point fromView:self.view];
        if (CGRectContainsPoint(self.titleBox.bounds, titlePoint)) {
            self.dragging = YES;
            self.isTappingTitle = YES;
            return YES;
        }

        CGPoint headerPoint = [self.header convertPoint:point fromView:self.view];
        if (CGRectContainsPoint(self.header.bounds, headerPoint)) {
            self.dragging = YES;
            return YES;
        }

        if (CGRectContainsPoint(self.scroll.bounds, [self.scroll convertPoint:point fromView:self.view])) {
            for (UIControl *c in self.controls) {
                if (!c.enabled) continue;
                CGRect hit = c.bounds;
                if ([c isKindOfClass:MizzeCheckBox.class]) hit = [c convertRect:c.superview.bounds fromView:c.superview];
                if (CGRectContainsPoint(hit, [c convertPoint:point fromView:self.view])) {
                    self.activeControl = c;
                    break;
                }
            }
        }
        if ([self.activeControl isKindOfClass:UIButton.class]) ((UIButton *)self.activeControl).highlighted = YES;
        if ([self.activeControl isKindOfClass:UISlider.class]) [self setSlider:(UISlider *)self.activeControl point:point];
        return YES;
    }
    if (self.pointer != pointerId) return NO;
    CGFloat dx = point.x - self.began.x, dy = point.y - self.began.y;

    if (phase == UITouchPhaseMoved) {
        if (fabs(dx) > 10 || fabs(dy) > 10) {
            self.isTappingTitle = NO;
            self.isTappingClose = NO;
            self.closeBtn.highlighted = NO;
        }
        if (self.dragging) {
            CGRect f = self.panel.frame;
            f.origin = CGPointMake(self.panelOrigin.x + dx, self.panelOrigin.y + dy);
            self.panel.frame = f;
            [self viewDidLayoutSubviews];
        } else if ([self.activeControl isKindOfClass:UISlider.class]) {
            [self setSlider:(UISlider *)self.activeControl point:point];
        } else if (fabs(dy) > 7 || self.scrolling) {
            self.scrolling = YES;
            if ([self.activeControl isKindOfClass:UIButton.class]) ((UIButton *)self.activeControl).highlighted = NO;
            CGFloat maxY = MAX(0, self.scroll.contentSize.height - self.scroll.bounds.size.height);
            self.scroll.contentOffset = CGPointMake(0, MAX(0, MIN(maxY, self.scrollOrigin - dy)));
        }
        return YES;
    }

    if (phase == UITouchPhaseEnded || phase == UITouchPhaseCancelled) {
        self.closeBtn.highlighted = NO;
        if (self.isTappingClose && phase == UITouchPhaseEnded && fabs(dx) < 20 && fabs(dy) < 20) {
            self.pointer = -1;
            self.activeControl = nil;
            self.dragging = NO;
            self.scrolling = NO;
            self.isTappingTitle = NO;
            self.isTappingClose = NO;
            [self closeMenu];
            return YES;
        }

        if (self.isTappingTitle && self.dragging && fabs(dx) < 10 && fabs(dy) < 10) {
            self.pointer = -1;
            self.activeControl = nil;
            self.dragging = NO;
            self.scrolling = NO;
            self.isTappingTitle = NO;
            self.isTappingClose = NO;
            [self closeMenu];
            return YES;
        } else {
            UIControl *control = self.activeControl;
            BOOL activate = phase == UITouchPhaseEnded && !self.dragging && !self.scrolling && fabs(dx) < 24 && fabs(dy) < 24;
            if (activate && !control.enabled) activate = NO;
            if ([control isKindOfClass:UIButton.class]) ((UIButton *)control).highlighted = NO;

            if (activate && control) {
                if ([control isKindOfClass:UIButton.class]) {
                    [control sendActionsForControlEvents:UIControlEventTouchUpInside];
                } else if ([control isKindOfClass:UITextField.class]) {
                    [control becomeFirstResponder];
                }
            }
            if ([control isKindOfClass:UISlider.class]) [self fovSliderTouchUp:(UISlider *)control];
        }

        self.pointer = -1;
        self.activeControl = nil;
        self.dragging = NO;
        self.scrolling = NO;
        self.isTappingTitle = NO;
        self.isTappingClose = NO;
        return YES;
    }
    return YES;
}
@end

