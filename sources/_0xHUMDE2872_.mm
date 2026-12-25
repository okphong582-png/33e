#import "MizzeLeaseAccess.h"
#import "MizzeStreamer.h"
#import <QuartzCore/QuartzCore.h>
// HUDMainApplicationDelegate.mm - FULL CODE HOÀN CHỈNH

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

#import "HUDMainApplicationDelegate.h"
#import "HUDMainWindow.h"

#import "SBSAccessibilityWindowHostingController.h"
#import "UIWindow+Private.h"

#import "../esp/drawing_view/esp.h"
#import "../esp/drawing_view/menu.h"
#import "../esp/drawing_view/ESPPrefs.h"

#import "../esp/Core/pid.h"
#import "HUDHelper.h"
#import "MizzeLicense.h"
#include "MizzeStartPolicy.h"
#include "MizzeHUDWindowPolicy.h"


#import "UIView+SecureView.h"

// FBSOrientationObserver
@interface FBSOrientationObserver : NSObject
- (long long)activeInterfaceOrientation;
- (void)activeInterfaceOrientationWithCompletion:(id)arg1;
- (void)invalidate;
- (void)setHandler:(id)arg1;
- (id)handler;
@end

@interface FBSOrientationUpdate : NSObject
- (unsigned long long)sequenceNumber;
- (long long)rotationDirection;
- (long long)orientation;
- (double)duration;
@end

// Container View Controller với autorotate
@interface HUDAutorotatingContainerViewController : UIViewController
@end

@implementation HUDAutorotatingContainerViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.view.userInteractionEnabled = YES;
    self.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskAll;
}

- (BOOL)shouldAutorotate {
    return YES;
}

- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation {
    return [UIApplication sharedApplication].statusBarOrientation;
}

- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        for (UIView *subview in self.view.subviews) {
            subview.frame = self.view.bounds;
        }
        [self.view setNeedsLayout];
        [self.view layoutIfNeeded];
    } completion:nil];
}


@end

static __weak HUDMainApplicationDelegate *_sharedHUDDelegate = nil;

BOOL HUDFloatButtonHandleTouch(CGPoint screenPoint, UITouchPhase phase, NSInteger pointerId) {
    if(!MizzeStreamerAllowOverlay())return NO;
    MizzeLeaseAccess access{};MizzeLicenseCopyAccess(MizzeMenu,&access);if(!MizzeAccessValid(access,MizzeMenu,MizzeLeaseNow()))return NO;
    HUDMainApplicationDelegate *d = _sharedHUDDelegate;
    if (!d) return NO;
    return [d handleTouchAtScreenPoint:screenPoint phase:phase pointerId:pointerId];
}

@interface HUDMainApplicationDelegate () {
    SBSAccessibilityWindowHostingController *_windowHostingController;
    _0xB1872A2 *_menuView;
    FBSOrientationObserver *_orientationObserver;
    UIInterfaceOrientation _currentOrientation;
    NSTimer *_hostingTimer,*_licenseWatch;
    unsigned int _registeredContext;
    BOOL _hudReady;
    MizzeHUDWindowPolicy::Host _host;
}

@property (nonatomic, assign) UIInterfaceOrientation currentOrientation;

@end

@implementation HUDMainApplicationDelegate

- (instancetype)init {
    if (self = [super init]) {}
    return self;
}

- (CGPoint)windowLocalPointFromScreen:(CGPoint)sp {
    return [self.window convertPoint:sp fromCoordinateSpace:[UIScreen mainScreen].coordinateSpace];
}

- (BOOL)handleTouchAtScreenPoint:(CGPoint)screenPoint phase:(UITouchPhase)phase pointerId:(NSInteger)pointerId {
    if (!_menuView || !self.window) return NO;
    CGPoint inWindow = [self.window convertPoint:screenPoint fromCoordinateSpace:[UIScreen mainScreen].coordinateSpace];
    BOOL consumed = [_menuView handleTouchAtWindowPoint:inWindow phase:phase pointerId:pointerId];
    return consumed;
}

- (UIInterfaceOrientation)currentInterfaceOrientation {
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *ws = (UIWindowScene *)scene;
                if (ws.activationState == UISceneActivationStateForegroundActive ||
                    ws.activationState == UISceneActivationStateForegroundInactive) {
                    return ws.interfaceOrientation;
                }
            }
        }
    }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    UIInterfaceOrientation sb = [UIApplication sharedApplication].statusBarOrientation;
#pragma clang diagnostic pop
    if (sb != UIInterfaceOrientationUnknown) {
        return sb;
    }
    UIDeviceOrientation dev = [UIDevice currentDevice].orientation;
    if (UIDeviceOrientationIsLandscape(dev)) {
        return (dev == UIDeviceOrientationLandscapeLeft) ? UIInterfaceOrientationLandscapeRight : UIInterfaceOrientationLandscapeLeft;
    }
    return UIInterfaceOrientationLandscapeRight;
}

- (void)updateWindowForOrientation:(UIInterfaceOrientation)orientation { 
if (!self.window)

return;
CGRect screenBounds = [UIScreen mainScreen].bounds;
CGRect targetFrame = screenBounds; 
if (UIInterfaceOrientationIsLandscape(orientation)) { 
targetFrame = CGRectMake(0, 0, screenBounds.size.height, screenBounds.size.width); 

} 
[UIView animateWithDuration:0.3 animations:^{ 
self.window.frame = targetFrame;
self.window.bounds = targetFrame;
[self.window.rootViewController.view setNeedsLayout]; 

[self.window.rootViewController.view layoutIfNeeded]; 
}]; 

}


// HUDMainApplicationDelegate.mm - CÁCH FORCE ROTATE BẰNG CÁCH SET WINDOW FRAME TRỰC TIẾP

- (void)forceRotateToOrientation:(UIInterfaceOrientation)orientation
{
    if (!self.window)
        return;

    UIScreen *screen = UIScreen.mainScreen;
    CGRect screenBounds = screen.bounds;

    CGFloat portraitW = MIN(screenBounds.size.width,
                            screenBounds.size.height);

    CGFloat portraitH = MAX(screenBounds.size.width,
                            screenBounds.size.height);

    CGRect targetBounds;

    if (UIInterfaceOrientationIsLandscape(orientation))
    {
        targetBounds =
            CGRectMake(0,0,
                       portraitH,
                       portraitW);
    }
    else
    {
        targetBounds =
            CGRectMake(0,0,
                       portraitW,
                       portraitH);
    }

    CGAffineTransform transform =
        CGAffineTransformIdentity;

    switch (orientation)
    {
        case UIInterfaceOrientationLandscapeLeft:
            transform = CGAffineTransformMakeRotation(-M_PI_2);
            break;

        case UIInterfaceOrientationLandscapeRight:
            transform = CGAffineTransformMakeRotation(M_PI_2);
            break;

        case UIInterfaceOrientationPortraitUpsideDown:
            transform = CGAffineTransformMakeRotation(M_PI);
            break;

        default:
            break;
    }

    // reset trước
    self.window.transform = CGAffineTransformIdentity;

    // set bounds mới
    self.window.bounds = targetBounds;

    // luôn center theo màn hình thật
    self.window.center =
        CGPointMake(CGRectGetMidX(screenBounds),
                    CGRectGetMidY(screenBounds));

    // mới rotate
    self.window.transform = transform;

    UIView *root = self.window.rootViewController.view;
    root.frame = self.window.bounds;
    root.bounds = self.window.bounds;

    [root setNeedsLayout];
    [root layoutIfNeeded];

    _currentOrientation = orientation;
}
// Ngoài ra thêm vào HUDMainWindow:
- (BOOL)shouldAutorotate {
    return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskAll;
}

// TRONG application:didFinishLaunchingWithOptions: THÊM DÒNG NÀY


// HUDMainApplicationDelegate.mm - CODE HOÀN CHỈNH (ĐÃ XÓA DÒNG GÂY CRASH)

// HUDMainApplicationDelegate.mm - THÊM FORCE ROTATE BẰNG UIDevice

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary <UIApplicationLaunchOptionsKey, id> *)launchOptions {
    [self buildHUDWindow];
    return YES;
}

- (void)buildHUDWindow {
    if (self.window) return;
    // KHÔNG dùng setValue:forKey:
    
    // BẮT BUỘC: Cho phép UIDevice gửi notification xoay
   // [[UIDevice currentDevice] beginGeneratingDeviceOrientationNotifications];
    
    // Subscribe notification
    //[[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(deviceOrientationDidChange:) name:UIDeviceOrientationDidChangeNotification object:nil];
   // [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(statusBarOrientationChanged:) name:UIApplicationDidChangeStatusBarOrientationNotification object:nil];
    
    // FBSOrientationObserver
    _orientationObserver = [[objc_getClass("FBSOrientationObserver") alloc] init];
    __weak __typeof__(self) weakSelf = self;
    [_orientationObserver setHandler:^(FBSOrientationUpdate *update) {
        __strong __typeof__(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            UIInterfaceOrientation newOrientation = (UIInterfaceOrientation)update.orientation;
            [strongSelf forceRotateToOrientation:newOrientation];
        });
    }];
    
    // Container
    HUDAutorotatingContainerViewController *container = [[HUDAutorotatingContainerViewController alloc] init];
    
    // ESP View
    _0xDAB2826 *espView = [[_0xDAB2826 alloc] initWithFrame:CGRectZero];
    espView.translatesAutoresizingMaskIntoConstraints = NO;
    espView.backgroundColor = [UIColor clearColor];
    espView.userInteractionEnabled = NO;
    [espView hideViewFromCapture:MizzeStreamerEnabled()];
    
    UIView *containerView = container.view;
    [containerView addSubview:espView];
    
    // Menu View
    _0xB1872A2 *menuView = [[_0xB1872A2 alloc] initWithFrame:CGRectZero];
    [menuView hideViewFromCapture:MizzeStreamerEnabled()];
    menuView.translatesAutoresizingMaskIntoConstraints = NO;
    menuView.userInteractionEnabled = YES;
    menuView.onExitHUDRequested = ^{
        RequestExitHUD();
    };
    [containerView addSubview:menuView];
    _menuView = menuView;
    _sharedHUDDelegate = self;
    
    [NSLayoutConstraint activateConstraints:@[
        [espView.leadingAnchor constraintEqualToAnchor:containerView.leadingAnchor],
        [espView.trailingAnchor constraintEqualToAnchor:containerView.trailingAnchor],
        [espView.topAnchor constraintEqualToAnchor:containerView.topAnchor],
        [espView.bottomAnchor constraintEqualToAnchor:containerView.bottomAnchor],
        [menuView.leadingAnchor constraintEqualToAnchor:containerView.leadingAnchor],
        [menuView.trailingAnchor constraintEqualToAnchor:containerView.trailingAnchor],
        [menuView.topAnchor constraintEqualToAnchor:containerView.topAnchor],
        [menuView.bottomAnchor constraintEqualToAnchor:containerView.bottomAnchor]
    ]];
    
    // Tạo Window
    self.window = MizzeCreateHUDWindow();
    if(!self.window){RequestExitHUDWithMessage(@"Không tạo được cửa sổ hệ thống cho menu trên iOS này (window-backend).");return;}



    [self.window setRootViewController:container];
    self.window.backgroundColor = [UIColor clearColor];
    self.window.windowLevel = 10000010.0;
    self.window.hidden = YES;
    self.window.alpha = 0;
    [self.window makeKeyAndVisible];
    MizzeStreamerAttachWindow(self.window);
    menuView.hidden = NO;
    menuView.alpha = 1.0;
    menuView.userInteractionEnabled = YES;
    [containerView bringSubviewToFront:menuView];
    [containerView setNeedsLayout];
    [containerView layoutIfNeeded];
    [menuView setNeedsLayout];
    [menuView layoutIfNeeded];
    
    // FORCE ROTATE LẦN ĐẦU
    UIInterfaceOrientation initialOrientation = [self currentInterfaceOrientation];
    [self forceRotateToOrientation:initialOrientation];
    
    [containerView setNeedsLayout];
    [containerView layoutIfNeeded];
    
    espView.frame = containerView.bounds;
    menuView.frame = containerView.bounds;
    [self restoreWindowHosting];
}

- (void)restoreWindowHosting {
 if(!self.window||_hostingTimer)return;
 _hudReady=NO;_host.Reset();_registeredContext=0;
 MizzeStreamerSetWindowHosted(NO);self.window.alpha=0;
 MizzeLicenseBegin();
 const BOOL nativeBinding=MizzeHUDUsesNativeBinding(self.window);
 if(!nativeBinding&&!_windowHostingController)_windowHostingController=[[objc_getClass("SBSAccessibilityWindowHostingController") alloc]init];
 SEL registration=NSSelectorFromString(@"registerWindowWithContextID:atLevel:");
 if(!nativeBinding&&![_windowHostingController respondsToSelector:registration]){RequestExitHUDWithMessage(@"iOS này không hỗ trợ hiển thị cửa sổ menu.");return;}
 const double until=NSProcessInfo.processInfo.systemUptime+MizzeStartPolicy::HostingTimeout;
 __weak __typeof__(self) weakSelf=self;
 _hostingTimer=[NSTimer timerWithTimeInterval:.15 repeats:YES block:^(NSTimer *timer){
  __strong __typeof__(weakSelf) owner=weakSelf;if(!owner){[timer invalidate];return;}
  if(NSProcessInfo.processInfo.systemUptime>=until){[timer invalidate];owner->_hostingTimer=nil;RequestExitHUDWithMessage(nativeBinding?@"UIKit chưa gắn được cửa sổ menu (native-root-bind).":@"Chưa mở được nút nổi. Kiểm tra kết nối và xác minh lại key.");return;}
  UIWindow *window=owner.window;window.alpha=0;window.userInteractionEnabled=NO;
  if(window.hidden)[window makeKeyAndVisible];
  [window.rootViewController.view setNeedsLayout];[window.rootViewController.view layoutIfNeeded];[window layoutIfNeeded];[CATransaction flush];
  unsigned int context=[window _contextId];
  const double now=NSProcessInfo.processInfo.systemUptime;owner->_host.Observe(context,now);
  if(!context||CGRectIsEmpty(window.bounds)||CGRectIsEmpty(window.rootViewController.view.bounds)){HUDMarkStage(@"Đang tạo cửa sổ nút nổi…");return;}
  if(nativeBinding&&!MizzeHUDNativeBindingReady(window)){HUDMarkStage(@"Đang gắn cửa sổ hệ thống…");return;}
  if(owner->_host.NeedsRegistration()){
   if(nativeBinding){owner->_host.DidRegister();owner->_registeredContext=context;}
   else {
   double level=window.windowLevel;NSMethodSignature *signature=[owner->_windowHostingController methodSignatureForSelector:registration];
   if(!signature||signature.numberOfArguments!=4){RequestExitHUDWithMessage(@"Không xác định được cách hiển thị nút nổi trên iOS này.");return;}
   NSInvocation *call=[NSInvocation invocationWithMethodSignature:signature];[call setTarget:owner->_windowHostingController];[call setSelector:registration];
   const char *contextType=[signature getArgumentTypeAtIndex:2],*levelType=[signature getArgumentTypeAtIndex:3];
   unsigned long long wideContext=context;float floatLevel=(float)level;
   if(contextType[0]=='I'||contextType[0]=='i')[call setArgument:&context atIndex:2];
   else if(contextType[0]=='Q'||contextType[0]=='q')[call setArgument:&wideContext atIndex:2];
   else{RequestExitHUDWithMessage(@"iOS này chưa hỗ trợ kiểu cửa sổ nút nổi.");return;}
   if(levelType[0]=='d')[call setArgument:&level atIndex:3];
   else if(levelType[0]=='f')[call setArgument:&floatLevel atIndex:3];
   else{RequestExitHUDWithMessage(@"iOS này chưa hỗ trợ mức hiển thị nút nổi.");return;}
   @try{[call invoke];owner->_host.DidRegister();owner->_registeredContext=context;}@catch(NSException *exception){HUDMarkStage(@"Chưa gắn được cửa sổ nút nổi…");return;}
  }
   }
  MizzeLeaseAccess access{};MizzeLicenseCopyAccess(MizzeMenu,&access);
  const BOOL licensed=MizzeAccessValid(access,MizzeMenu,MizzeLeaseNow());
  if(!licensed){if(MizzeLicenseHUDState()==MizzeHUDState::Revoked&&!MizzeLicenseRecovering()){RequestExitHUDWithMessage(MizzeLicenseMessage());return;}HUDMarkStage(MizzeLicenseRecovering()?@"Đang xác minh phiên cho nút nổi…":MizzeLicenseMessage());return;}
  const BOOL content=owner->_menuView&&owner->_menuView.superview!=nil;
  if(!owner->_host.Ready(licensed,content,now)){HUDMarkStage(@"Đang ổn định cửa sổ nút nổi…");return;}
  // Capture flags were applied on attach/mode change, before registration.
  // Do not attach or rewrite layer masks on this polling path.
  MizzeStreamerSetWindowHosted(YES);window.alpha=1;MizzeStreamerRefresh();
  [CATransaction flush];
  if([window _contextId]!=owner->_registeredContext){MizzeStreamerSetWindowHosted(NO);window.alpha=0;owner->_host.Observe([window _contextId],now);return;}
  if(window.hidden||window.alpha<=0)return;
  [window.rootViewController.view bringSubviewToFront:owner->_menuView];[owner->_menuView setNeedsLayout];[owner->_menuView layoutIfNeeded];
  owner->_hudReady=YES;HUDMarkReady();[timer invalidate];owner->_hostingTimer=nil;
  if(!owner->_licenseWatch){
   owner->_licenseWatch=[NSTimer timerWithTimeInterval:.25 repeats:YES block:^(NSTimer *watch){
    __strong __typeof__(weakSelf) currentOwner=weakSelf;if(!currentOwner){[watch invalidate];return;}
    MizzeLeaseAccess current{};MizzeLicenseCopyAccess(MizzeMenu,&current);
    if(!MizzeAccessValid(current,MizzeMenu,MizzeLeaseNow())){
     MizzeStreamerSetWindowHosted(NO);currentOwner.window.alpha=0;currentOwner->_hudReady=NO;
     [watch invalidate];currentOwner->_licenseWatch=nil;
     if(MizzeLicenseRecovering()){HUDMarkRecovering();[currentOwner restoreWindowHosting];return;}
     RequestExitHUDWithMessage(MizzeLicenseMessage());return;
    }
    if([currentOwner.window _contextId]!=currentOwner->_registeredContext||(MizzeHUDUsesNativeBinding(currentOwner.window)&&!MizzeHUDNativeBindingReady(currentOwner.window))){currentOwner->_hudReady=NO;HUDMarkRecovering();[currentOwner restoreWindowHosting];return;}
    currentOwner.window.alpha=1;MizzeStreamerRefresh();
   }];[[NSRunLoop mainRunLoop]addTimer:owner->_licenseWatch forMode:NSRunLoopCommonModes];
  }
 }];[[NSRunLoop mainRunLoop]addTimer:_hostingTimer forMode:NSRunLoopCommonModes];
}

- (void)dealloc {
    [_hostingTimer invalidate];[_licenseWatch invalidate];
    [_orientationObserver invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

// HÀM FORCE ROTATE - GỌI KHI CẦN XOAY


@end
