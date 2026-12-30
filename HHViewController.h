#import <UIKit/UIKit.h>
#import "HHOverlay.h"
#import "HHKernel.h"
#import "HHRemoteCall.h"
#import "HHKeepAlive.h"
#import "HHIOSurfaceOverlay.h"

NS_ASSUME_NONNULL_BEGIN

@interface HHViewController : UIViewController
@property (nonatomic, strong) HHOverlay *overlay;
@property (nonatomic, strong) HHKernel *kernel;
@property (nonatomic, strong) HHRemoteCall *remoteCall;
@property (nonatomic, strong) HHKeepAlive *keepAlive;
@property (nonatomic, strong) HHIOSurfaceOverlay *surface;
@property (nonatomic, strong) UITextView *logView;
@property (nonatomic, strong) UIButton *startButton;
@property (nonatomic, strong) UIButton *stopButton;
@property (nonatomic, strong) UIButton *espButton;
@property (nonatomic, strong) NSMutableArray<NSString *> *lines;
@property (nonatomic, strong, nullable) NSDate *installStart;
@property (nonatomic, assign) NSInteger installStage;
@property (nonatomic, strong, nullable) NSTimer *beat;
@property (nonatomic, strong, nullable) UILabel *stageLabel;
@end

NS_ASSUME_NONNULL_END
