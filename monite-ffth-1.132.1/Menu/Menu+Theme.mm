// Menu+Theme.mm — Mizze Liquid Glass Theme Engine
#import "Menu+Theme.h"
#import "Menu+Internals.h"
#import "Menu+Utils.h"
#import "MoniteLocalization.h"
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>

@interface Menu (Theme_Introspection)
@property (nonatomic, strong, readonly) UIView *menuContainer;
@property (nonatomic, strong, readonly) UIView *glassClipView;
@property (nonatomic, strong, readonly) UIVisualEffectView *glassEffectView;
@property (nonatomic, strong, readonly) CAGradientLayer *glassSheenLayer;
@property (nonatomic, strong, readonly) CAGradientLayer *glassRimLayer;
@property (nonatomic, strong, readonly) CAShapeLayer *glassRimMask;
@property (nonatomic, strong, readonly) UIView *contentView;
@property (nonatomic, strong, readonly) UIView *panelBackgroundView;
@property (nonatomic, strong, readonly) UIView *divider;
@property (nonatomic, strong, readonly) UIView *sidebarView;
@property (nonatomic, assign, readonly) NSInteger sidebarIconsCount;
@property (nonatomic, assign) NSInteger themeMode;
@property (nonatomic, assign) BOOL noAnimations;
@property (nonatomic, strong, readonly) NSArray<UIColor *> *accentColors;
@property (nonatomic, assign, readonly) NSInteger accentColorIndex;
@property (nonatomic, strong, readonly) NSArray<NSString *> *accentColorNames;
@end

extern UIColor *panelAccentColor;
extern void ESPUpdateAccentColor(void);

static UIColor *__gMoniteAccentColor = nil;

#ifdef __cplusplus
extern "C" {
#endif
UIColor *MoniteAccentColor(void) {
    // Mizze Sky Blue Liquid Glass default
    return __gMoniteAccentColor ?: UIColorFromHex(0x38BDF8);
}
void MoniteSetAccentColor(UIColor *c) {
    __gMoniteAccentColor = c ?: UIColorFromHex(0x38BDF8);
    panelAccentColor = __gMoniteAccentColor;
    dispatch_async(dispatch_get_main_queue(), ^{ ESPUpdateAccentColor(); });
}
#ifdef __cplusplus
} // extern "C"
#endif

static inline void WithoutImplicitAnimations(void (^block)(void)) {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    if (block) block();
    [CATransaction commit];
}
static inline CGFloat Hairline(void) { return 1.25 / UIScreen.mainScreen.scale; }

@implementation Menu (Theme)

#pragma mark - Mizze Liquid Glass Palette

- (UIColor *)accentColor {
    if (self.accentColors.count > 0 &&
        self.accentColorIndex >= 0 &&
        self.accentColorIndex < (NSInteger)self.accentColors.count) {
        return self.accentColors[self.accentColorIndex];
    }
    return MoniteAccentColor();
}

- (UIColor *)primaryBackgroundColor {
    if (UIAccessibilityIsReduceTransparencyEnabled()) {
        return (self.themeMode == MenuThemeDark)
            ? [UIColor colorWithRed:0.05 green:0.08 blue:0.14 alpha:0.96]
            : [UIColor colorWithRed:0.94 green:0.97 blue:1.00 alpha:0.96];
    }
    return (self.themeMode == MenuThemeDark)
        ? [UIColor colorWithRed:0.04 green:0.07 blue:0.13 alpha:0.44]
        : [UIColor colorWithRed:0.94 green:0.97 blue:1.00 alpha:0.56];
}

- (UIColor *)panelBorderColor {
    return (self.themeMode == MenuThemeDark)
        ? [UIColor colorWithWhite:1.0 alpha:0.20]
        : [UIColor colorWithWhite:1.0 alpha:0.65];
}

- (UIColor *)dividerColor {
    return (self.themeMode == MenuThemeDark)
        ? [UIColor colorWithWhite:1.0 alpha:0.12]
        : [UIColor colorWithRed:0.15 green:0.22 blue:0.35 alpha:0.12];
}

- (UIColor *)idleTintColor {
    return (self.themeMode == MenuThemeDark)
        ? [UIColor colorWithWhite:0.86 alpha:0.78]
        : [UIColor colorWithRed:0.22 green:0.30 blue:0.42 alpha:0.88];
}

- (UIColor *)primaryTextColor {
    return (self.themeMode == MenuThemeDark)
        ? [UIColor colorWithWhite:0.97 alpha:0.97]
        : [UIColor colorWithRed:0.06 green:0.10 blue:0.18 alpha:0.95];
}

- (UIColor *)sidebarPillSelectedColor {
    return [[self accentColor] colorWithAlphaComponent:(self.themeMode == MenuThemeDark ? 0.22 : 0.18)];
}

- (UIColor *)checkboxTrackColor {
    return (self.themeMode == MenuThemeDark)
        ? [UIColor colorWithWhite:1.0 alpha:0.14]
        : [UIColor colorWithRed:0.12 green:0.18 blue:0.28 alpha:0.12];
}

- (UIColor *)dropdownPanelColor {
    return (self.themeMode == MenuThemeDark)
        ? [UIColor colorWithWhite:1.0 alpha:0.075]
        : [UIColor colorWithWhite:1.0 alpha:0.48];
}

- (UIColor *)dropdownStrokeColor {
    return (self.themeMode == MenuThemeDark)
        ? [UIColor colorWithWhite:1.0 alpha:0.16]
        : [UIColor colorWithWhite:1.0 alpha:0.72];
}

- (UIColor *)dropdownHoverFill {
    return [[self accentColor] colorWithAlphaComponent:(self.themeMode == MenuThemeDark ? 0.18 : 0.14)];
}

- (UIColor *)dropdownDimColor {
    return [[UIColor blackColor] colorWithAlphaComponent:(self.themeMode == MenuThemeDark ? 0.24 : 0.10)];
}

#pragma mark - Chroming

- (void)_applyThemeNow {
    WithoutImplicitAnimations(^{
        BOOL isDark = (self.themeMode == MenuThemeDark);
        if (self.glassEffectView) {
            UIBlurEffectStyle style = isDark
                ? UIBlurEffectStyleSystemUltraThinMaterialDark
                : UIBlurEffectStyleSystemUltraThinMaterialLight;
            self.glassEffectView.effect = [UIBlurEffect effectWithStyle:style];
        }
        if (self.panelBackgroundView) {
            self.panelBackgroundView.backgroundColor = [self primaryBackgroundColor];
        }
        if (self.glassSheenLayer) {
            self.glassSheenLayer.colors = isDark
                ? @[
                    (id)[UIColor colorWithWhite:1.0 alpha:0.14].CGColor,
                    (id)[UIColor colorWithWhite:1.0 alpha:0.02].CGColor,
                    (id)[[self accentColor] colorWithAlphaComponent:0.09].CGColor
                  ]
                : @[
                    (id)[UIColor colorWithWhite:1.0 alpha:0.42].CGColor,
                    (id)[UIColor colorWithWhite:1.0 alpha:0.08].CGColor,
                    (id)[[self accentColor] colorWithAlphaComponent:0.10].CGColor
                  ];
        }
        if (self.glassRimLayer) {
            self.glassRimLayer.colors = isDark
                ? @[
                    (id)[UIColor colorWithWhite:1.0 alpha:0.45].CGColor,
                    (id)[UIColor colorWithWhite:1.0 alpha:0.08].CGColor,
                    (id)[[self accentColor] colorWithAlphaComponent:0.32].CGColor
                  ]
                : @[
                    (id)[UIColor colorWithWhite:1.0 alpha:0.85].CGColor,
                    (id)[UIColor colorWithWhite:1.0 alpha:0.30].CGColor,
                    (id)[[self accentColor] colorWithAlphaComponent:0.35].CGColor
                  ];
        }
        if (self.menuContainer) {
            self.menuContainer.layer.borderColor = [self panelBorderColor].CGColor;
            self.menuContainer.layer.shadowColor = isDark
                ? [UIColor colorWithRed:0.02 green:0.06 blue:0.14 alpha:1.0].CGColor
                : [UIColor colorWithRed:0.12 green:0.20 blue:0.35 alpha:1.0].CGColor;
        }
        if (self.divider) {
            self.divider.backgroundColor = [self dividerColor];
        }
        if (self.dragHandle) {
            self.dragHandle.backgroundColor = [self dropdownPanelColor];
            self.dragHandle.layer.borderColor = [self dropdownStrokeColor].CGColor;
        }
    });
    [self refreshSidebarIcons];
}

- (void)_applyThemeRecursively:(UIView *)root {
    if (!root) return;
    if (root.tag == kHeaderTag) return;
    if (!root.backgroundColor) root.backgroundColor = UIColor.clearColor;

    for (UIView *v in root.subviews) {
        if ([v isKindOfClass:UILabel.class]) {
            UILabel *lbl = (UILabel *)v;
            if (!lbl.attributedText || lbl.attributedText.length == 0) {
                lbl.textColor = (lbl.tag == kTagAccentLabel) ? [self accentColor] : [self primaryTextColor];
            }
        }
        if (v.tag == kHeaderTag) continue;
        [self _applyThemeRecursively:v];
    }
}

#pragma mark - Corner & Rim Styling

- (void)_stylePillView:(UIView *)v {
    if (!v) return;
    WithoutImplicitAnimations(^{
        v.layer.masksToBounds = YES;
        if (@available(iOS 13.0, *)) v.layer.cornerCurve = kCACornerCurveContinuous;
        CGFloat h = v.bounds.size.height;
        if (h > 1.0) v.layer.cornerRadius = h * 0.5;
        v.layer.borderWidth = Hairline();
        v.layer.borderColor = [self dropdownStrokeColor].CGColor;
    });
}

- (void)_applyCornerStylingRecursively:(UIView *)root {
    if (!root) return;
    WithoutImplicitAnimations(^{
        if (self.menuContainer) {
            if (@available(iOS 13.0, *)) self.menuContainer.layer.cornerCurve = kCACornerCurveContinuous;
            self.menuContainer.layer.cornerRadius = 24.0;
            self.menuContainer.layer.borderWidth  = Hairline();
            self.menuContainer.layer.borderColor  = [self panelBorderColor].CGColor;
        }
        if (self.glassClipView) {
            self.glassClipView.frame = self.menuContainer.bounds;
            self.glassClipView.layer.cornerRadius = 24.0;
            self.glassClipView.layer.masksToBounds = YES;
            if (@available(iOS 13.0, *)) self.glassClipView.layer.cornerCurve = kCACornerCurveContinuous;
        }
        if (self.glassEffectView) {
            self.glassEffectView.frame = self.glassClipView ? self.glassClipView.bounds : self.menuContainer.bounds;
        }
        if (self.glassSheenLayer && self.glassClipView) {
            self.glassSheenLayer.frame = self.glassClipView.bounds;
        }
        if (self.glassRimLayer && self.glassRimMask && self.glassClipView) {
            self.glassRimLayer.frame = self.glassClipView.bounds;
            self.glassRimMask.frame = self.glassClipView.bounds;
            self.glassRimMask.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.glassClipView.bounds, 0.6, 0.6)
                                                               cornerRadius:23.4].CGPath;
        }
    });

    UIView *header = [self.contentView viewWithTag:kHeaderTag];
    for (UIView *s in header.subviews) {
        [self _stylePillView:s];
    }

    for (NSInteger i = 0; i < self.sidebarIconsCount; i++) {
        UIView *tab = [self.sidebarView viewWithTag:1000 + i];
        UIView *bg  = [tab viewWithTag:2000];
        [self _stylePillView:bg];
    }

    for (UIView *sub in self.contentView.subviews) {
        CGFloat h = sub.bounds.size.height;
        if (h > 24.0 && h < 72.0) {
            [self _stylePillView:sub];
        }
    }
}

#pragma mark - Public Helpers

- (void)applyThemeChromingPass {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [self _applyThemeNow];
    [CATransaction commit];
}

- (void)applyCornerStylingPass {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [self _applyCornerStylingRecursively:self.menuContainer];
    [CATransaction commit];
}

- (NSArray<NSString *> *)localizedAccentColorNames {
    NSMutableArray<NSString *> *out = [NSMutableArray arrayWithCapacity:self.accentColorNames.count];
    for (NSString *name in self.accentColorNames) {
        [out addObject:MoniteLocalized(name)];
    }
    return out;
}

@end
