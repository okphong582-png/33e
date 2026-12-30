#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// iOS 13+ scene lifecycle. iOS 27 refuses to launch UIKit apps that still use
/// the legacy UIWindow-in-app-delegate path, so the window is created here.
@interface HHSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (nullable, nonatomic, strong) UIWindow *window;
@end

NS_ASSUME_NONNULL_END
