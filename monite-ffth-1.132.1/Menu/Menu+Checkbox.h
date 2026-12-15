// Menu+Checkbox.h
#import "Menu.h"

@interface Menu (Checkbox)

- (UIView *)makeCheckboxRowWithTitle:(NSString *)title
                           toggleKey:(NSInteger)toggleKey
                           initialOn:(BOOL)on;

void MoniteAddGoldShimmerBorder(UIView *view);

@end
