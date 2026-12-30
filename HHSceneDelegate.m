#import "HHSceneDelegate.h"
#import "HHViewController.h"
#import "HHCrash.h"

@implementation HHSceneDelegate

- (void)scene:(UIScene *)scene
    willConnectToSession:(UISceneSession *)session
                 options:(UISceneConnectionOptions *)connectionOptions {
    (void)session;
    (void)connectionOptions;
    HHLogLine(@"scene willConnectToSession");
    if (![scene isKindOfClass:UIWindowScene.class]) return;

    UIWindowScene *windowScene = (UIWindowScene *)scene;
    UIWindow *window = [[UIWindow alloc] initWithWindowScene:windowScene];
    window.rootViewController = [[HHViewController alloc] init];
    self.window = window;
    [window makeKeyAndVisible];
    HHLogLine(@"window created from scene");
}

- (void)sceneDidDisconnect:(UIScene *)scene { (void)scene; HHLogLine(@"sceneDidDisconnect"); }
- (void)sceneDidBecomeActive:(UIScene *)scene { (void)scene; HHLogLine(@"sceneDidBecomeActive"); }
- (void)sceneWillResignActive:(UIScene *)scene { (void)scene; HHLogLine(@"sceneWillResignActive"); }

- (void)sceneWillEnterForeground:(UIScene *)scene {
    (void)scene;
    HHLogLine(@"sceneWillEnterForeground");
}

- (void)sceneDidEnterBackground:(UIScene *)scene {
    (void)scene;
    HHLogLine(@"sceneDidEnterBackground");
}

@end
