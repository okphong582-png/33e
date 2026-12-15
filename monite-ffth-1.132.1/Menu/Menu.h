// Menu.h — Mizze Liquid Glass UI (FFTH 1.132.1)
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, MenuTab) {
    MenuTabAimbot   = 0,
    MenuTabVisuals  = 1,
    MenuTabSettings = 2
};

@interface Menu : UIView <UITextFieldDelegate, UIGestureRecognizerDelegate>

@property (nonatomic, weak) UIScrollView *activeContentScroll;
@property (nonatomic, strong, nullable) CADisplayLink *fpsDisplayLink;
@property (nonatomic, assign) NSInteger fpsFrameCount;
@property (nonatomic, assign) CFTimeInterval fpsLastTimestamp;
@property (nonatomic, assign) NSInteger currentFPS;

- (instancetype)init;
- (void)presentInWindow:(UIWindow *)window;
- (void)selectTab:(MenuTab)tab animated:(BOOL)animated;
- (void)togglePanel;
- (void)reloadForLanguageChange;
- (CALayer *)menuTopLayer;
- (UIView *)menuTopView;

@end

NS_ASSUME_NONNULL_END
