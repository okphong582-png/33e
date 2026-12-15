// Menu+Theme.h
#pragma once
#import <UIKit/UIKit.h>
#import "Menu+Internals.h"  

#ifdef __cplusplus
extern "C" {
#endif
UIColor *MoniteAccentColor(void);
void MoniteSetAccentColor(UIColor *c);
#ifdef __cplusplus
} // extern "C"
#endif

@interface Menu (Theme)

- (UIColor *)accentColor;
- (UIColor *)primaryBackgroundColor;
- (UIColor *)panelBorderColor;
- (UIColor *)dividerColor;
- (UIColor *)idleTintColor;
- (UIColor *)primaryTextColor;
- (UIColor *)sidebarPillSelectedColor;
- (UIColor *)checkboxTrackColor;

- (UIColor *)dropdownPanelColor;
- (UIColor *)dropdownStrokeColor;
- (UIColor *)dropdownHoverFill;
- (UIColor *)dropdownDimColor;

- (void)_applyThemeNow;
- (void)_applyThemeRecursively:(UIView *)root;

- (void)applyCornerStylingPass;
- (void)applyThemeChromingPass;

@property (nonatomic, strong, readonly) UIView *menuContainer;

- (NSArray<NSString *> *)localizedAccentColorNames;

@end
