#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Shared.h"
#import "AntiBan.h"

static ModMenuWindow *g_menuWindow = nil;

__attribute__((constructor))
static void init() {
    AbInitAntiBan();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIWindow *tw = nil;
        if (@available(iOS 13.0, *)) {
            for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
                if ([scene isKindOfClass:[UIWindowScene class]] &&
                    scene.activationState == UISceneActivationStateForegroundActive) {
                    tw = ((UIWindowScene *)scene).windows.firstObject;
                    break;
                }
            }
        }
        if (!tw) tw = [UIApplication sharedApplication].windows.firstObject;
        if (!tw) return;

        g_menuWindow = [[ModMenuWindow alloc] initWithFrame:tw.bounds];
        if (@available(iOS 13.0, *)) {
            for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
                if ([scene isKindOfClass:[UIWindowScene class]]) {
                    g_menuWindow.windowScene = (UIWindowScene *)scene;
                    break;
                }
            }
        }
        g_menuWindow.hidden = NO;
        [g_menuWindow makeKeyAndVisible];
        AbProtectWindowCapture(g_menuWindow);
        objc_setAssociatedObject([UIApplication sharedApplication], "ModMenuWindow",
                                 g_menuWindow, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        tryFindUnity();

        CADisplayLink *link = [CADisplayLink displayLinkWithTarget:g_menuWindow selector:@selector(tickESP)];
        [link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            startPolling();
        });
    });
}