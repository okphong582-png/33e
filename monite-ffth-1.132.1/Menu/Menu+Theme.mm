// Menu+Theme.mm
#import "Menu+Theme.h"
#import "Menu+Internals.h"  
#import "Menu+Utils.h"
#import "MoniteLocalization.h"
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>

@interface Menu (Theme_Introspection)
@property (nonatomic, strong, readonly) UIView *menuContainer;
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
    return __gMoniteAccentColor ?: UIColorFromHex(0xff4900);
}
void MoniteSetAccentColor(UIColor *c) {
    __gMoniteAccentColor = c ?: UIColorFromHex(0xff4900);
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
static inline CGFloat Hairline(void) { return 1.5 / UIScreen.mainScreen.scale; }

@implementation Menu (Theme)

#pragma mark - Paleta

- (UIColor *)accentColor {
    if (self.accentColors.count > 0 &&
        self.accentColorIndex >= 0 &&
        self.accentColorIndex < (NSInteger)self.accentColors.count) {
        return self.accentColors[self.accentColorIndex];
    }
    return MoniteAccentColor();
}
- (UIColor *)primaryBackgroundColor {
    return (self.themeMode == MenuThemeDark) ? UIColorFromHex(0x0b0f15) : UIColorFromHex(0xffffff);
}
- (UIColor *)panelBorderColor {
    return (self.themeMode == MenuThemeDark) ? [UIColor colorWithWhite:1.0 alpha:0.10] : UIColorFromHex(0xCBD5E1);
}
- (UIColor *)dividerColor {
    return (self.themeMode == MenuThemeDark) ? [UIColor colorWithWhite:1.0 alpha:0.08] : UIColorFromHex(0xE2E8F0);
}
- (UIColor *)idleTintColor {
    return (self.themeMode == MenuThemeDark) ? [UIColor colorWithWhite:0.78 alpha:0.90] : UIColorFromHex(0x64748B);
}
- (UIColor *)primaryTextColor {
    return (self.themeMode == MenuThemeDark) ? [UIColor colorWithWhite:0.92 alpha:0.95] : UIColorFromHex(0x0F172A);
}
- (UIColor *)sidebarPillSelectedColor {
    return (self.themeMode == MenuThemeDark) ? UIColorFromHex(0x050a0d) : UIColorFromHex(0xF1F5F9);
}
- (UIColor *)checkboxTrackColor {
    return (self.themeMode == MenuThemeDark) ? UIColorFromHex(0x1a2028) : UIColorFromHex(0xE2E8F0);
}

- (UIColor *)dropdownPanelColor {
    return (self.themeMode == MenuThemeDark) ? UIColorFromHex(0x121822) : UIColorFromHex(0xF5F7FB);
}
- (UIColor *)dropdownStrokeColor {
    return (self.themeMode == MenuThemeDark) ? [UIColor colorWithWhite:1.0 alpha:0.10] : UIColorFromHex(0xE2E8F0);
}
- (UIColor *)dropdownHoverFill {
    return (self.themeMode == MenuThemeDark) ? UIColorFromHex(0x1A2230) : UIColorFromHex(0xEDEFF5);
}
- (UIColor *)dropdownDimColor {
    return [[UIColor blackColor] colorWithAlphaComponent:0.06];
}

#pragma mark - Cromas (mantém seletor antigo para Menu.mm)

- (void)_applyThemeNow {
    WithoutImplicitAnimations(^{
        if (self.menuContainer) {
            self.panelBackgroundView.backgroundColor = [self primaryBackgroundColor];
            self.menuContainer.layer.borderColor     = [self panelBorderColor].CGColor;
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

#pragma mark - Forma (cantos/bordas) sem animações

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
            self.menuContainer.layer.masksToBounds = YES;
            if (@available(iOS 13.0, *)) self.menuContainer.layer.cornerCurve = kCACornerCurveContinuous;
            self.menuContainer.layer.cornerRadius = 16.0;
            self.menuContainer.layer.borderWidth  = Hairline();
            self.menuContainer.layer.borderColor  = [self panelBorderColor].CGColor;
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

#pragma mark - Passos públicos auxiliares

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
