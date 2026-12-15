// Menu+SliderRow.h
#import <UIKit/UIKit.h>
#import "Menu.h"              

NS_ASSUME_NONNULL_BEGIN

@class SliderRowControl;

@interface Menu (SliderRow)

- (UIView *)makeSliderRowWithTitle:(NSString *)titleText
                          minValue:(CGFloat)min
                          maxValue:(CGFloat)max
                             step:(CGFloat)step
                           initial:(CGFloat)initial
                         sliderKey:(NSInteger)sliderKey
                            action:(SEL _Nullable)selector
                            format:(NSString* _Nullable (^ _Nullable)(CGFloat v))format;

- (UIView *)makeFOVRowWithTitle:(NSString *)titleText
                       minValue:(CGFloat)min
                       maxValue:(CGFloat)max
                          step:(CGFloat)step
                        initial:(CGFloat)initial
                      sliderKey:(NSInteger)sliderKey
                         action:(SEL _Nullable)selector;

@end

NS_ASSUME_NONNULL_END
