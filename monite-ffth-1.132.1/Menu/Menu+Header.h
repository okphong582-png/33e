// Menu+Header.h
#import "Menu.h"

@interface Menu (Header) <UITextFieldDelegate, UIGestureRecognizerDelegate>
- (UIView *)_makeHeaderForTab:(MenuTab)tab inBounds:(CGRect)bounds;
@end
