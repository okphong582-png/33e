// Menu+Combo.mm
#import "Menu+Combo.h"
#import "Menu+Internals.h"
#import "Icons.h"
#import "Fonts.h"
#import <UIKit/UIKit.h>
#import "Menu+Theme.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import "MoniteLocalization.h"
#import <string>
// Bools globais do aimbot
extern bool Aimbot;
extern bool aimsilent;
// Plano Pro + efeitos premium
extern std::string g_plan;
extern void MoniteAddGoldShimmerBorder(UIView *view);
extern void MoniteApplyPremiumGlassToView(UIView *view);
extern UIColor *MonitePremiumGoldColor(void);
extern UIFont *InterSemiBoldFont(CGFloat size);
// Helper para saber se é dark mode com base na cor real do fundo
static inline BOOL MoniteIsDarkEnvironmentCombo(UIView *view) {
    if (!view) return YES;
    // Sobe a hierarquia até encontrar uma backgroundColor válida
    UIView *ref = view;
    while (ref && !ref.backgroundColor) {
        ref = ref.superview;
    }
    UIColor *bg = ref.backgroundColor;
    if (!bg) return YES;
    CGFloat white = 0.0, alpha = 0.0;
    if ([bg getWhite:&white alpha:&alpha]) {
        // Branco < 0.5 → consideramos dark
        return (white < 0.5);
    }
    CGFloat r = 0, g = 0, b = 0;
    if ([bg getRed:&r green:&g blue:&b alpha:&alpha]) {
        // Luminância aproximada
        CGFloat luminance = 0.2126*r + 0.7152*g + 0.0722*b;
        return (luminance < 0.5);
    }
    return YES;
}
#pragma mark - Tags / Util
typedef NS_ENUM(NSInteger, ComboTagsLocal) {
    kTagComboRowBase_local = 9300,
    kTagComboValueLabel_local = 9201,
    kTagComboArrowImage_local = 9202
};
typedef NS_ENUM(NSInteger, ComboOverlayTagsLocal) {
    kTagComboOverlay_local = 9250,
    kTagComboListBox_local = 9251
};
static inline NSInteger ClampIndex_local(NSInteger idx, NSInteger max) {
    if (max <= 0) return 0;
    if (idx < 0) return 0;
    if (idx >= max) return max - 1;
    return idx;
}
static __attribute__((unused)) UIView *DirectSubviewWithTag_local(UIView *host, NSInteger tag) {
    for (UIView *s in host.subviews) if (s.tag == tag) return s;
    return nil;
}
static inline UIImage *SF(NSString *name) {
    UIImage *img = [UIImage systemImageNamed:name];
    return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}
#pragma mark - Métricas
static const CGFloat kCMCorner = 24.0;
static const CGFloat kCMRowH = 52.0;
static const CGFloat kCMIconSize = 20.0;
static const CGFloat kCMPadL = 18.0;
static const CGFloat kCMGapIconText = 10.0;
static const CGFloat kCMCheckSize = 18.0;
static const CGFloat kCMPadR = 18.0;
#pragma mark - Tap guard (evita scroll acidental)
@interface ComboTapGuardButton : UIControl
@property (nonatomic, assign) CGPoint startPoint;
@property (nonatomic, weak) UIScrollView *hostScroll;
@end
@implementation ComboTapGuardButton
static const CGFloat kTapMoveTolerance_local = 8.0;
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    self.startPoint = [touch locationInView:self];
    if (!self.hostScroll) {
        UIView *v = self.superview;
        while (v && ![v isKindOfClass:UIScrollView.class]) v = v.superview;
        self.hostScroll = (UIScrollView *)v;
    }
    return YES;
}
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    CGPoint p = [touch locationInView:self];
    if (fabs(p.x - self.startPoint.x) > kTapMoveTolerance_local ||
        fabs(p.y - self.startPoint.y) > kTapMoveTolerance_local) {
        [self cancelTrackingWithEvent:event];
        return NO;
    }
    return YES;
}
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    BOOL scrolling = self.hostScroll.isDragging || self.hostScroll.isDecelerating;
    if (!scrolling) [self sendActionsForControlEvents:UIControlEventPrimaryActionTriggered];
    [super endTrackingWithTouch:touch withEvent:event];
}
@end
#pragma mark - Helper: “hover pill” neutra
static inline void Monite_DrawHoverPill(UIScrollView *scroll,
                                        NSInteger idx,
                                        CGFloat rowH,
                                        UIColor *hoverFillBase,
                                        __unused UIColor *borderBase)
{
    if (!scroll || rowH <= 1.0) return;
    CGFloat width = scroll.bounds.size.width;
    CGFloat y = idx * rowH;
    UIView *hv = [[UIView alloc] initWithFrame:CGRectMake(8, y + 6, width - 16, rowH - 12)];
    hv.layer.cornerRadius = (rowH - 12) * 0.5;
    hv.layer.masksToBounds = YES;
    hv.backgroundColor = [hoverFillBase colorWithAlphaComponent:1.0];
    hv.layer.borderWidth = 0.0;
    hv.layer.borderColor = nil;
    [scroll insertSubview:hv atIndex:0];
}
#pragma mark - Menu (Combo)
@implementation Menu (Combo)
- (NSArray<NSString *> *)comboSymbols { return nil; }
- (NSArray<NSNumber *> *)comboBadges { return nil; }
- (UIView *)makeComboRowWithTitle:(NSString *)titleText
                          options:(NSArray<NSString *> *)options
                     initialIndex:(NSInteger)initialIdx
                         comboKey:(NSInteger)comboKey
{
    CGFloat W = self.contentView.bounds.size.width;
    CGFloat rowW = W - (2.0 * 14.0);
    CGFloat totalH = kComboTitleHeight + kComboGapY + kComboRowHeight;
    UIView *group = [[UIView alloc] initWithFrame:CGRectMake(14.0, 0, rowW, totalH)];
    group.backgroundColor = UIColor.clearColor;
    group.userInteractionEnabled = YES;
    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, rowW, kComboTitleHeight)];
    title.text = titleText;
    title.textColor = [self primaryTextColor];
    title.font = InterRegularFont(15.0);
    title.userInteractionEnabled = NO;
    [group addSubview:title];
    CGFloat yRow = CGRectGetMaxY(title.frame) + kComboGapY;
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, yRow, rowW, 42.0)];
    row.tag = kTagComboRowBase_local + (NSInteger)comboKey;
    row.backgroundColor = [self dropdownPanelColor];
    row.layer.cornerRadius = 42.0 * 0.5;
    row.layer.masksToBounds = NO; // shimmer + sombra
    if (@available(iOS 13.0, *)) row.layer.cornerCurve = kCACornerCurveContinuous;
    CGFloat hair = 1.5 / UIScreen.mainScreen.scale;
    row.layer.borderWidth = hair;
    row.layer.borderColor = [self dropdownStrokeColor].CGColor;
    row.userInteractionEnabled = YES;
    [group addSubview:row];
    CGFloat padX = 18.0;
    UILabel *value = [[UILabel alloc] initWithFrame:CGRectMake(padX,
                                                               0,
                                                               rowW - padX - (kComboArrowSize + 18.0),
                                                               42.0)];
    value.tag = kTagComboValueLabel_local;
    value.textColor = [self primaryTextColor];
    value.font = InterRegularFont(16.0);
    value.textAlignment = NSTextAlignmentLeft;
    value.text = (initialIdx >= 0 && initialIdx < (NSInteger)options.count)
        ? options[initialIdx]
        : (options.firstObject ?: @"");
    [row addSubview:value];
    UIImage *arrowImg = IconArrowDownB64() ?: [UIImage systemImageNamed:@"chevron.down"];
    UIImageView *arrowIV = [[UIImageView alloc] initWithFrame:CGRectMake(rowW - kComboArrowSize - 18.0,
                                                                         (42.0 - kComboArrowSize)/2.0,
                                                                         kComboArrowSize,
                                                                         kComboArrowSize)];
    arrowIV.tag = kTagComboArrowImage_local;
    arrowIV.contentMode = UIViewContentModeScaleAspectFit;
    arrowIV.image = [arrowImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    arrowIV.tintColor = [self accentColor];
    [row addSubview:arrowIV];
    ComboTapGuardButton *tap = [[ComboTapGuardButton alloc] initWithFrame:row.bounds];
    tap.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [tap addTarget:self
            action:@selector(_toggleCombo:)
  forControlEvents:UIControlEventPrimaryActionTriggered];
    [row addSubview:tap];
    // ======== ESTILO ESPECÍFICO DO COMBO DE AIMBOT ========
    bool isPro = (g_plan == "pro");
    BOOL isAimbotStyleCombo = (comboKey == AimbotComboKeyAimbotStyle);
    BOOL isSilentInitiallySel = (initialIdx == 2); // 0=Off, 1=Vectored, 2=Silent
    if (isAimbotStyleCombo) {
        // Estilo neutro para todos os planos; sem “glass” no PRO
        row.backgroundColor = [self dropdownPanelColor];
        row.layer.borderColor = [self dropdownStrokeColor].CGColor;
        value.textColor = [self primaryTextColor];
        arrowIV.tintColor = [self accentColor];
        // PRO + Silent selecionado → modo dourado/shimmer
        if (isPro && isSilentInitiallySel) {
            UIColor *goldColor = MonitePremiumGoldColor();
            row.layer.borderColor = goldColor.CGColor;
            value.textColor = goldColor;
            arrowIV.tintColor = goldColor;
            MoniteAddGoldShimmerBorder(row);
            BOOL isDark = MoniteIsDarkEnvironmentCombo(row);
            if (isDark) {
                row.layer.shadowColor = [UIColor colorWithWhite:0.0 alpha:1.0].CGColor;
                row.layer.shadowRadius = 18.0;
                row.layer.shadowOpacity = 0.30;
                row.layer.shadowOffset = CGSizeMake(0, 12.0);
            } else {
                row.layer.shadowOpacity = 0.0;
            }
        }
    }
    return group;
}
- (void)closeComboOverlayAnimated:(BOOL)animated {
    [self _closeComboOverlayAnimated:animated];
}
#pragma mark - Overlay / Ações
- (void)_toggleCombo:(UIButton *)sender {
    if (self.comboOpen) {
        [self _closeComboOverlayAnimated:!self.noAnimations];
        return;
    }
    UIView *row = sender.superview;
    if (!row) return;
    UILabel *valueLabel = (UILabel *)DirectSubviewWithTag_local(row, kTagComboValueLabel_local);
    if (![valueLabel isKindOfClass:UILabel.class]) valueLabel = nil;
    UIImageView *arrowIV = (UIImageView *)DirectSubviewWithTag_local(row, kTagComboArrowImage_local);
    if (![arrowIV isKindOfClass:UIImageView.class]) arrowIV = nil;
    NSInteger comboKey = row.tag - kTagComboRowBase_local;
    self.currentComboKey = comboKey;
    NSArray<NSString*> *opts = [self _optionsForKey:comboKey];
    int *binding = [self _bindingPtrForKey:comboKey];
    NSInteger selected = ClampIndex_local(binding ? (NSInteger)(*binding) : 0, (NSInteger)opts.count);
    self.aimbotComboValueLabel = valueLabel;
    self.aimbotComboArrow = arrowIV;
    self.aimbotComboOptions = opts;
    self.aimbotComboSelected = selected;
    UIWindow *win = self.window ?: UIApplication.sharedApplication.keyWindow;
    if (!win) win = UIApplication.sharedApplication.windows.firstObject;
    if (!win) return;
    UIView *overlay = [[UIView alloc] initWithFrame:win.bounds];
    overlay.backgroundColor = [UIColor clearColor];
    overlay.opaque = NO;
    overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.tag = kTagComboOverlay_local;
    overlay.userInteractionEnabled = YES;
    UIView *dim = [[UIView alloc] initWithFrame:overlay.bounds];
    dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    dim.backgroundColor = [self dropdownDimColor];
    dim.userInteractionEnabled = NO;
    [overlay addSubview:dim];
    UITapGestureRecognizer *bgTap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                             action:@selector(_handleOverlayBackgroundTap:)];
    [overlay addGestureRecognizer:bgTap];
    CGRect anchorInSelf = [row convertRect:row.bounds toView:self];
    CGRect anchor = [self convertRect:anchorInSelf toView:win];
    NSInteger count = (NSInteger)self.aimbotComboOptions.count;
    if (count <= 0) return;
    UIEdgeInsets winInsets;
    if (@available(iOS 11.0, *)) {
        winInsets = win.safeAreaInsets;
    } else {
        winInsets = UIEdgeInsetsZero;
    }
    CGFloat minW = 220.f;
    CGFloat listW = MAX(anchor.size.width, minW);
    CGFloat leftInset = winInsets.left;
    CGFloat rightInset = winInsets.right;
    CGFloat x = MAX(anchor.origin.x, leftInset + 8.0);
    CGFloat maxRight = win.bounds.size.width - rightInset - 8.0;
    if (x + listW > maxRight) {
        x = MAX(leftInset + 8.0, maxRight - listW);
    }
    NSInteger maxDesiredVis = 4;
    NSInteger vis = MIN(count, maxDesiredVis);
    if (comboKey == SettingsComboKeyAccentColor) {
        vis = MIN(4, vis);
    }
    CGFloat listH = vis * kCMRowH;
    CGFloat anchorMidYInSelf = CGRectGetMidY(anchorInSelf);
    CGFloat menuMidYInSelf = CGRectGetMidY(self.bounds);
    BOOL openAbove = (anchorMidYInSelf > menuMidYInSelf);
    CGFloat listY;
    if (openAbove) {
        listY = CGRectGetMinY(anchor) - 6.0 - listH;
    } else {
        listY = CGRectGetMaxY(anchor) + 6.0;
    }
    UIView *listBox = [[UIView alloc] initWithFrame:CGRectMake(x, listY, listW, listH)];
    listBox.tag = kTagComboListBox_local;
    listBox.backgroundColor = UIColor.clearColor;
    listBox.opaque = NO;
    UIView *panel = [[UIView alloc] initWithFrame:listBox.bounds];
    panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    panel.layer.cornerRadius = kCMCorner;
    if (@available(iOS 13.0, *)) panel.layer.cornerCurve = kCACornerCurveContinuous;
    panel.layer.masksToBounds = YES;
    panel.backgroundColor = [self primaryBackgroundColor];
    UIBlurEffectStyle blurStyle = (self.themeMode == MenuThemeDark)
        ? UIBlurEffectStyleSystemUltraThinMaterialDark
        : UIBlurEffectStyleSystemUltraThinMaterialLight;
    UIVisualEffectView *blurBg = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:blurStyle]];
    blurBg.frame = panel.bounds;
    blurBg.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    blurBg.userInteractionEnabled = NO;
    [panel addSubview:blurBg];
    CALayer *inside = [CALayer layer];
    inside.frame = panel.bounds;
    inside.cornerRadius = kCMCorner;
    if (@available(iOS 13.0, *)) inside.cornerCurve = kCACornerCurveContinuous;
    inside.masksToBounds = YES;
    inside.borderWidth = 1.25 / UIScreen.mainScreen.scale;
    inside.borderColor = [self panelBorderColor].CGColor;
    [panel.layer addSublayer:inside];
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:panel.bounds];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    scroll.backgroundColor = UIColor.clearColor;
    scroll.showsVerticalScrollIndicator = (vis < count);
    [panel addSubview:scroll];
    NSArray<NSString *> *symbols = [self respondsToSelector:@selector(comboSymbols)] ? self.comboSymbols : nil;
    NSArray<NSNumber *> *badges = [self respondsToSelector:@selector(comboBadges)] ? self.comboBadges : nil;
    bool isPro = (g_plan == "pro");
    for (NSInteger i = 0; i < count; i++) {
        CGFloat y = i * kCMRowH;
        UIView *cell = [[UIView alloc] initWithFrame:CGRectMake(0, y, listW, kCMRowH)];
        cell.backgroundColor = UIColor.clearColor;
        BOOL isSel = (i == self.aimbotComboSelected);
        NSString *symbol = (symbols && i < (NSInteger)symbols.count) ? symbols[i] : nil;
        UIImageView *icon = nil;
        CGFloat iconX = kCMPadL;
        if (symbol.length) {
            icon = [[UIImageView alloc] initWithFrame:CGRectMake(iconX,
                                                                 (kCMRowH - kCMIconSize)/2.0,
                                                                 kCMIconSize,
                                                                 kCMIconSize)];
            icon.contentMode = UIViewContentModeScaleAspectFit;
            icon.tintColor = [[self primaryTextColor] colorWithAlphaComponent:0.6];
            icon.image = SF(symbol);
            [cell addSubview:icon];
        }
        CGFloat textX = symbol.length ? (iconX + kCMIconSize + kCMGapIconText) : kCMPadL;
        CGFloat checkX = listW - kCMPadR - kCMCheckSize;
        CGFloat textW = checkX - textX - 8.0;
        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(textX, 0, textW, kCMRowH)];
        lbl.text = self.aimbotComboOptions[i];
        lbl.font = isSel ? InterSemiBoldFont(16.0) : InterRegularFont(16.0);
        lbl.textColor = isSel ? [self accentColor]
                              : [[self primaryTextColor] colorWithAlphaComponent:0.92];
        [cell addSubview:lbl];
        if (badges && i < (NSInteger)badges.count) {
            NSInteger val = badges[i].integerValue;
            if (val > 0) {
                NSString *txt = [NSString stringWithFormat:@"%ld", (long)val];
                UILabel *badge = [[UILabel alloc] init];
                badge.text = txt;
                badge.font = InterSemiBoldFont(12.0);
                badge.textColor = [UIColor whiteColor];
                badge.backgroundColor = [[self primaryTextColor] colorWithAlphaComponent:0.25];
                badge.textAlignment = NSTextAlignmentCenter;
                badge.layer.cornerRadius = 10.0;
                badge.layer.masksToBounds = YES;
                CGSize s = [txt sizeWithAttributes:@{NSFontAttributeName: badge.font}];
                CGFloat bw = MAX(20.0, s.width + 10.0);
                badge.frame = CGRectMake(checkX - bw - 8.0, (kCMRowH-20)/2.0, bw, 20.0);
                badge.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
                [cell addSubview:badge];
            }
        }
        UIImageView *check = [[UIImageView alloc] initWithFrame:CGRectMake(checkX,
                                                                           (kCMRowH - kCMCheckSize)/2.0,
                                                                           kCMCheckSize,
                                                                           kCMCheckSize)];
        check.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
        check.contentMode = UIViewContentModeScaleAspectFit;
        check.tintColor = [self accentColor];
        check.image = isSel ? SF(@"checkmark") : nil;
        [cell addSubview:check];
        BOOL isSilentPremiumCell =
            (self.currentComboKey == AimbotComboKeyAimbotStyle &&
             isPro &&
             i == 2);
        if (isSilentPremiumCell) {
            UIColor *gold = MonitePremiumGoldColor();
            lbl.textColor = gold;
            check.tintColor = gold;
        }
        UIButton *pick = [UIButton buttonWithType:UIButtonTypeCustom];
        pick.frame = cell.bounds;
        pick.tag = i;
        [pick addTarget:self
                 action:@selector(_pickComboOption:)
       forControlEvents:UIControlEventTouchUpInside];
        [cell addSubview:pick];
        cell.isAccessibilityElement = YES;
        cell.accessibilityTraits = UIAccessibilityTraitButton;
        cell.accessibilityLabel = [NSString stringWithFormat:@"%@%@",
                                   lbl.text ?: @"",
                                   (isSel ? @", selecionado" : @"")];
        [scroll addSubview:cell];
    }
    scroll.contentSize = CGSizeMake(listW, count * kCMRowH);
    Monite_DrawHoverPill(scroll, selected, kCMRowH, [self dropdownHoverFill], nil);
    if (!self.noAnimations && arrowIV) {
        [UIView animateWithDuration:0.14
                              delay:0
                            options:UIViewAnimationOptionCurveEaseInOut
                         animations:^{
            arrowIV.transform = CGAffineTransformMakeRotation((CGFloat)M_PI);
        } completion:nil];
    } else if (arrowIV) {
        arrowIV.transform = CGAffineTransformMakeRotation((CGFloat)M_PI);
    }
    [win addSubview:overlay];
    [listBox addSubview:panel];
    [overlay addSubview:listBox];
    [win bringSubviewToFront:overlay];
    self.comboOverlay = overlay;
    if (StreamMode) {
        __fn_hideCaptureForView(self.comboOverlay, YES);
    }
    self.comboOpen = YES;
    if (!self.noAnimations) {
        listBox.alpha = 0.0;
        listBox.transform = CGAffineTransformConcat(CGAffineTransformMakeScale(0.96, 0.92),
                                                    CGAffineTransformMakeTranslation(0, openAbove ? -4.0 : 4.0));
        [UIView animateWithDuration:0.15
                              delay:0
             usingSpringWithDamping:0.9
              initialSpringVelocity:0.5
                            options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction
                         animations:^{
            listBox.alpha = 1.0;
            listBox.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}
- (void)_closeComboOverlayAnimated:(BOOL)animated {
    if (!self.comboOpen) return;
    UIView *listBox = [self.comboOverlay viewWithTag:kTagComboListBox_local];
    UIImageView *arrowIV = self.aimbotComboArrow;
    CGRect anchor = [self.aimbotComboValueLabel.superview
                     convertRect:self.aimbotComboValueLabel.superview.bounds
                     toView:self];
    BOOL isAbove = (CGRectGetMinY(listBox.frame) < CGRectGetMinY(anchor));
    void (^finish)(BOOL) = ^(BOOL finished){
        [self.comboOverlay removeFromSuperview];
        self.comboOverlay = nil;
        self.comboOpen = NO;
        self.currentComboKey = -1;
        self.aimbotComboArrow = nil;
        self.aimbotComboValueLabel = nil;
        self.aimbotComboOptions = nil;
    };
    BOOL doAnim = animated && !self.noAnimations;
    if (!doAnim) {
        if (arrowIV) arrowIV.transform = CGAffineTransformIdentity;
        finish(YES);
        return;
    }
    [UIView animateWithDuration:0.14
                          delay:0
                        options:UIViewAnimationOptionCurveEaseIn | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        if (arrowIV) arrowIV.transform = CGAffineTransformIdentity;
    } completion:nil];
    CGAffineTransform closeT = CGAffineTransformConcat(CGAffineTransformMakeScale(0.98, 0.98),
                                                       CGAffineTransformMakeTranslation(0, isAbove ? 3.0 : -3.0));
    [UIView animateWithDuration:0.13
                          delay:0
                        options:UIViewAnimationOptionCurveEaseIn | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        listBox.alpha = 0.0;
        listBox.transform = closeT;
        self.comboOverlay.alpha = 0.0;
    } completion:finish];
}
- (void)_pickComboOption:(UIButton *)sender {
    NSInteger idx = sender.tag;
    if (idx < 0 || idx >= (NSInteger)self.aimbotComboOptions.count) return;
    self.aimbotComboSelected = idx;
    if ([self.aimbotComboValueLabel isKindOfClass:UILabel.class]) {
        ((UILabel *)self.aimbotComboValueLabel).text = self.aimbotComboOptions[idx];
    }
    int *binding = [self _bindingPtrForKey:self.currentComboKey];
    if (binding) *binding = (int)idx;
if (self.currentComboKey == AimbotComboKeyAimbotStyle) {
    switch (idx) {
        case 1: // Vectored
            Aimbot       = true;
            aimsilentnew = false;
            break;

        case 2: // Silent
            Aimbot       = false;
            aimsilentnew = true;
            break;

        default: // Off
            Aimbot       = false;
            aimsilentnew = false;
            break;
    }
        bool isPro = (g_plan == "pro");
        UIView *aimRow = [self.contentView viewWithTag:kTagComboRowBase_local + AimbotComboKeyAimbotStyle];
        if (aimRow) {
            // limpar shimmer antigo
            for (CALayer *layer in [aimRow.layer.sublayers copy]) {
                if ([layer.name isEqualToString:@"monite.gold.shimmer"]) {
                    [layer removeFromSuperlayer];
                }
            }
            UIColor *strokeDefault = [self dropdownStrokeColor];
            aimRow.layer.borderColor = strokeDefault.CGColor;
            UILabel *valueLabel = (UILabel *)DirectSubviewWithTag_local(aimRow, kTagComboValueLabel_local);
            UIImageView *arrowIV = (UIImageView *)DirectSubviewWithTag_local(aimRow, kTagComboArrowImage_local);
            if (valueLabel) valueLabel.textColor = [self primaryTextColor];
            if (arrowIV) arrowIV.tintColor = [self accentColor];
            [UIView animateWithDuration:0.20
                             animations:^{
                aimRow.transform = CGAffineTransformIdentity;
                aimRow.layer.shadowOpacity = 0.0;
            }];
            if (isPro && idx == 2) {
                UIColor *goldColor = MonitePremiumGoldColor();
                aimRow.layer.borderColor = goldColor.CGColor;
                if (valueLabel) valueLabel.textColor = goldColor;
                if (arrowIV) arrowIV.tintColor = goldColor;
                MoniteAddGoldShimmerBorder(aimRow);
                BOOL isDark = MoniteIsDarkEnvironmentCombo(aimRow);
                if (isDark) {
                    [UIView animateWithDuration:0.32
                                          delay:0
                         usingSpringWithDamping:0.80
                          initialSpringVelocity:0.6
                                        options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionCurveEaseInOut
                                     animations:^{
                        aimRow.transform = CGAffineTransformMakeScale(1.01, 1.01);
                        aimRow.layer.shadowColor = [UIColor colorWithWhite:0.0 alpha:1.0].CGColor;
                        aimRow.layer.shadowRadius = 20.0;
                        aimRow.layer.shadowOpacity = 0.32;
                        aimRow.layer.shadowOffset = CGSizeMake(0, 14.0);
                    } completion:^(BOOL finished) {
                        [UIView animateWithDuration:0.10
                                         animations:^{
                            aimRow.transform = CGAffineTransformIdentity;
                        }];
                    }];
                } else {
                    aimRow.layer.shadowOpacity = 0.0;
                }
            }
        }
        // Rebuild the tab to update UI based on new style
        if (self.currentTab == MenuTabAimbot) {
            [self _loadTabIntoContent:MenuTabAimbot animated:NO];
        }
    } else if (self.currentComboKey == AimbotComboKeySilentBone) {
        hitaimsilent = (idx == 0) ? 1 : 2;
        SilentAimTargetHead = (idx == 0);
    }
    if (self.currentComboKey == SettingsComboKeyLanguage) {
        MoniteSelectLanguageAtIndex(idx);
        [self reloadForLanguageChange];
    }
    if (self.currentComboKey == SettingsComboKeyPerformanceMode) {
        self.noAnimations = (idx == 1);
        [self _applyPerformanceModeToToggles];
    }
    if (self.currentComboKey == SettingsComboKeyAccentColor) {
        extern void MoniteSetAccentColor(UIColor *c);
        extern int _accentIndexBinding;
        _accentIndexBinding = (int)idx;
        self.accentColorIndex = idx;
        self.currentAccentColor = self.accentColors[idx];
        MoniteSetAccentColor(self.currentAccentColor);
        [UIView transitionWithView:self.menuContainer
                          duration:(self.noAnimations ? 0.0 : 0.18)
                           options:UIViewAnimationOptionTransitionCrossDissolve |
                                   UIViewAnimationOptionAllowUserInteraction
                        animations:^{
            [self buildSidebar];
            [self _loadTabIntoContent:self.currentTab animated:NO];
        } completion:nil];
    }
    UIView *cell = sender.superview;
    [UIView animateWithDuration:0.08 animations:^{
        cell.alpha = 0.55;
    } completion:^(__unused BOOL f){
        [UIView animateWithDuration:0.10 animations:^{
            cell.alpha = 1.0;
        }];
    }];
    if (@available(iOS 10.0, *)) {
        static UISelectionFeedbackGenerator *selHaptics;
        if (!selHaptics) selHaptics = [UISelectionFeedbackGenerator new];
        [selHaptics selectionChanged];
    }
    [self _closeComboOverlayAnimated:YES];
}
- (void)_handleOverlayBackgroundTap:(UITapGestureRecognizer *)gr {
    CGPoint p = [gr locationInView:self.comboOverlay];
    UIView *listBox = [self.comboOverlay viewWithTag:kTagComboListBox_local];
    if (!CGRectContainsPoint(listBox.frame, p)) {
        [self _closeComboOverlayAnimated:YES];
    }
}
@end
