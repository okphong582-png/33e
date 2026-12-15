// Menu+Combo.h
#import "Menu.h"

@interface Menu (Combo) <UIGestureRecognizerDelegate>

- (UIView *)makeComboRowWithTitle:(NSString *)titleText
                          options:(NSArray<NSString *> *)options
                    initialIndex:(NSInteger)initialIdx
                        comboKey:(NSInteger)comboKey;

- (void)closeComboOverlayAnimated:(BOOL)animated;

@end
