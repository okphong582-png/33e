#import "Menu.h"
#import <UIKit/UIKit.h>

@interface SettingsScrollView : UIScrollView
@end

@implementation SettingsScrollView
- (BOOL)touchesShouldCancelInContentView:(UIView *)view {
    if ([view isKindOfClass:UIButton.class]) return NO;
    return [super touchesShouldCancelInContentView:view];
}
- (BOOL)delaysContentTouches { return YES; }
@end

@implementation Menu (ScrollHelpers)

- (UIScrollView *)_makeSettingsScrollBelowY:(CGFloat)startY inContainer:(UIView *)container {
    CGFloat W = container.bounds.size.width;
    CGFloat H = container.bounds.size.height - startY;

    SettingsScrollView *scroll = [[SettingsScrollView alloc] initWithFrame:CGRectMake(0, floor(startY), floor(W), floor(H))];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.bounces = YES;
    scroll.canCancelContentTouches = YES;
    if (@available(iOS 11.0, *)) {
        scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    }
    scroll.directionalLockEnabled = YES;
    scroll.decelerationRate = UIScrollViewDecelerationRateNormal;
    [container addSubview:scroll];
    self.activeContentScroll = scroll;
    return scroll;
}

- (UIScrollView *)_makeContentScrollBelowY:(CGFloat)startY inContainer:(UIView *)container {
    CGFloat W = container.bounds.size.width;
    CGFloat H = container.bounds.size.height - startY;
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, floor(startY), floor(W), floor(H))];
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    scroll.showsVerticalScrollIndicator = NO;
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.alwaysBounceVertical = NO;
    scroll.bounces = NO;
    scroll.scrollEnabled = NO;
    scroll.canCancelContentTouches = NO;
    if (@available(iOS 11.0, *)) {
        scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    }
    scroll.directionalLockEnabled = YES;
    scroll.decelerationRate = UIScrollViewDecelerationRateNormal;
    [container addSubview:scroll];
    self.activeContentScroll = scroll;
    return scroll;
}

@end
