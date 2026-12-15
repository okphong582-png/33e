// Menu+ActionButton.h
#import "Menu.h"

@interface Menu (ActionButton)

- (UIView *)makeActionButtonRowWithTitle:(NSString *)title
                                  action:(SEL)selector;

@end
