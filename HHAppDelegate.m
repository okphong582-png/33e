#import "HHAppDelegate.h"
#import "HHViewController.h"
#import "HHCrash.h"
#import "HHSceneDelegate.h"
#import "HHProcessList.h"
#import "HHProcMem.h"
#import "HHGameOffsets.h"
#import "HHIOSurfaceOverlay.h"
#import "HHVmRead.h"
#import "krw.h"

@interface HHViewController ()
@property (nonatomic, assign) BOOL kernelWasActive;
@property (nonatomic, strong) NSMutableArray *pendingUI;
@property (nonatomic, assign) BOOL uiFlushScheduled;
- (void)enqueueLine:(NSString *)line;
- (void)flushUILines;
@end

@implementation HHViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.lines = [NSMutableArray array];
    self.view.backgroundColor = [UIColor colorWithRed:0.04 green:0.05 blue:0.06 alpha:1.0];
    HHLogLine(@"HHViewController viewDidLoad");

    @try {
        [self buildUI];
    } @catch (NSException *e) {
        HHLogLine(@"viewDidLoad exception: %@ %@", e.name, e.reason);
    }
}

- (void)buildUI {
    UILabel *title = [[UILabel alloc] init];
    title.text = @"HOANG HA";
    title.textColor = [UIColor colorWithRed:0.35 green:1.0 blue:0.55 alpha:1.0];
    title.font = [UIFont monospacedSystemFontOfSize:30 weight:UIFontWeightBold];
    title.textAlignment = NSTextAlignmentCenter;
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:title];

    UILabel *sub = [[UILabel alloc] init];
    sub.text = @"Terminus RemoteCall / overlay"; 
    sub.textColor = [UIColor colorWithWhite:0.55 alpha:1.0];
    sub.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightRegular];
    sub.textAlignment = NSTextAlignmentCenter;
    sub.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:sub];

    self.stageLabel = [[UILabel alloc] init];
    self.stageLabel.text = @"san sang";
    self.stageLabel.textColor = [UIColor colorWithRed:1.0 green:0.82 blue:0.35 alpha:1.0];
    self.stageLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightSemibold];
    self.stageLabel.textAlignment = NSTextAlignmentCenter;
    self.stageLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.stageLabel];

    self.startButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.startButton setTitle:@"START" forState:UIControlStateNormal];
    self.startButton.titleLabel.font = [UIFont monospacedSystemFontOfSize:20 weight:UIFontWeightBold];
    [self.startButton setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    self.startButton.backgroundColor = [UIColor colorWithRed:0.35 green:1.0 blue:0.55 alpha:1.0];
    self.startButton.layer.cornerRadius = 10;
    self.startButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.startButton addTarget:self action:@selector(onStart) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.startButton];

    self.stopButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.stopButton setTitle:@"STOP" forState:UIControlStateNormal];
    self.stopButton.titleLabel.font = [UIFont monospacedSystemFontOfSize:16 weight:UIFontWeightSemibold];
    [self.stopButton setTitleColor:[UIColor colorWithRed:1.0 green:0.45 blue:0.45 alpha:1.0]
                          forState:UIControlStateNormal];
    self.stopButton.backgroundColor = [UIColor colorWithWhite:0.13 alpha:1.0];
    self.stopButton.layer.cornerRadius = 10;
    self.stopButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.stopButton addTarget:self action:@selector(onStop) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.stopButton];

    self.logView = [[UITextView alloc] init];
    self.logView.backgroundColor = [UIColor colorWithWhite:0.08 alpha:1.0];
    self.logView.textColor = [UIColor colorWithRed:0.75 green:0.95 blue:0.8 alpha:1.0];
    self.logView.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    self.logView.editable = NO;
    self.logView.layer.cornerRadius = 10;
    self.logView.textContainerInset = UIEdgeInsetsMake(10, 10, 10, 10);
    self.logView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.logView];

    self.espButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.espButton setTitle:@"ESP: OFF (Cham de bat)" forState:UIControlStateNormal];
    self.espButton.titleLabel.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightBold];
    [self.espButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.espButton.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1.0];
    self.espButton.layer.cornerRadius = 10;
    self.espButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.espButton addTarget:self action:@selector(onTapMainESP) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.espButton];

    UILayoutGuide *g = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [title.topAnchor constraintEqualToAnchor:g.topAnchor constant:16],
        [title.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [sub.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:4],
        [sub.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.stageLabel.topAnchor constraintEqualToAnchor:sub.bottomAnchor constant:6],
        [self.stageLabel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.startButton.topAnchor constraintEqualToAnchor:self.stageLabel.bottomAnchor constant:14],
        [self.startButton.leadingAnchor constraintEqualToAnchor:g.leadingAnchor constant:16],
        [self.startButton.heightAnchor constraintEqualToConstant:50],
        [self.stopButton.topAnchor constraintEqualToAnchor:self.startButton.topAnchor],
        [self.stopButton.leadingAnchor constraintEqualToAnchor:self.startButton.trailingAnchor constant:10],
        [self.stopButton.trailingAnchor constraintEqualToAnchor:g.trailingAnchor constant:-16],
        [self.stopButton.widthAnchor constraintEqualToConstant:96],
        [self.stopButton.heightAnchor constraintEqualToConstant:50],
        [self.espButton.topAnchor constraintEqualToAnchor:self.startButton.bottomAnchor constant:10],
        [self.espButton.leadingAnchor constraintEqualToAnchor:g.leadingAnchor constant:16],
        [self.espButton.trailingAnchor constraintEqualToAnchor:g.trailingAnchor constant:-16],
        [self.espButton.heightAnchor constraintEqualToConstant:44],
        [self.logView.topAnchor constraintEqualToAnchor:self.espButton.bottomAnchor constant:10],
        [self.logView.leadingAnchor constraintEqualToAnchor:g.leadingAnchor constant:16],
        [self.logView.trailingAnchor constraintEqualToAnchor:g.trailingAnchor constant:-16],
        [self.logView.bottomAnchor constraintEqualToAnchor:g.bottomAnchor constant:-12],
    ]];

    __weak typeof(self) weakSelf = self;
    self.kernel = [[HHKernel alloc] init];
    self.kernel.logger = ^(NSString *line) {
        [weakSelf appendLine:line];
    };
    self.overlay = [[HHOverlay alloc] initWithHostView:self.view];
    self.overlay.logger = ^(NSString *line) {
        [weakSelf appendLine:line];
    };
    self.overlay.onToggleESP = ^(BOOL enabled) {
        [weakSelf applyESPToggle:enabled];
    };
    self.remoteCall = [[HHRemoteCall alloc] init];
    self.remoteCall.logger = ^(NSString *line) {
        if ([line rangeOfString:@"stage"].location == NSNotFound) {
            [weakSelf appendLine:line];
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf appendLine:line];
            weakSelf.installStage++;
            NSTimeInterval dt = weakSelf.installStart ? -[weakSelf.installStart timeIntervalSinceNow] : 0;
            [weakSelf setStage:[NSString stringWithFormat:@"dang chen overlay... %.0fs (%@)",
                               dt, line]];
        });
    };
    self.keepAlive = [[HHKeepAlive alloc] init];
    self.surface = [[HHIOSurfaceOverlay alloc] init];
    self.surface.text = @"";
    self.surface.logger = ^(NSString *line) { HHLogLine(@"%@", line); };

    [self appendLine:@"ready. press START"];
    [self appendLine:[NSString stringWithFormat:@"log: %@", HHLogPath()]];
}

- (void)onTapMainESP {
    BOOL next = !self.surface.espEnabled;
    [self applyESPToggle:next];
}

- (void)applyESPToggle:(BOOL)enabled {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.espButton setTitle:(enabled ? @"ESP: ON (FFVN)" : @"ESP: OFF (Cham de bat)") forState:UIControlStateNormal];
        self.espButton.backgroundColor = enabled
            ? [UIColor colorWithRed:0.90 green:0.17 blue:0.23 alpha:1.0]
            : [UIColor colorWithWhite:0.16 alpha:1.0];
    });
    if (enabled) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            @try {
                [weakSelf appendLine:@"[ESP] attaching to FreeFire VN..."];
                [HHProcMem runDiagnostics];
                [HHGameOffsets runDiagnostics];
                weakSelf.surface.espEnabled = YES;
                [weakSelf appendLine:@"[ESP] ON (read-only)"];
            } @catch (NSException *e) {
                weakSelf.surface.espEnabled = NO;
                [weakSelf appendLine:[NSString stringWithFormat:@"[ESP] error: %@ %@", e.name, e.reason]];
            }
        });
    } else {
        self.surface.espEnabled = NO;
        [self appendLine:@"[ESP] OFF"];
    }
}

- (void)appendLine:(NSString *)line {
    if (line.length == 0) return;
    // Fast path: only queue. Rendering of the log view happens in ONE batch
    // every 0.2s, so hundreds of kernel log lines no longer rebuild a 400-line
    // string + scroll on the main thread each time (that is what froze the UI).
    if (NSThread.isMainThread) {
        [self enqueueLine:line];
        return;
    }
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf enqueueLine:line]; });
}

- (void)enqueueLine:(NSString *)line {
    if (!self.pendingUI) self.pendingUI = [NSMutableArray array];
    [self.pendingUI addObject:line];
    if (self.uiFlushScheduled) return;
    self.uiFlushScheduled = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{ [weakSelf flushUILines]; });
}

- (void)flushUILines {
    self.uiFlushScheduled = NO;
    NSArray *batch = self.pendingUI;
    self.pendingUI = nil;
    if (batch.count == 0) return;

    for (NSString *line in batch) HHLogLine(@"UI: %@", line);

    static NSDateFormatter *f = nil;
    if (!f) {
        f = [[NSDateFormatter alloc] init];
        f.dateFormat = @"HH:mm:ss";
    }
    NSString *stamp = [f stringFromDate:[NSDate date]];
    for (NSString *line in batch) {
        [self.lines addObject:[NSString stringWithFormat:@"[%@] %@", stamp, line]];
        NSString *shortLine = line.length > 160 ? [line substringToIndex:160] : line;
        [self.overlay appendLogLine:shortLine];
    }
    while (self.lines.count > 400) [self.lines removeObjectAtIndex:0];

    NSString *text = [self.lines componentsJoinedByString:@"\n"];
    self.logView.text = text;
    [self.logView scrollRangeToVisible:NSMakeRange(text.length, 0)];
}

- (void)onStart {
    [self appendLine:@"--- START tapped ---"];
    if (self.kernel.busy) {
        [self appendLine:@"busy: kernel init running"];
        return;
    }
    self.startButton.enabled = NO;
    __weak typeof(self) weakSelf = self;

    // Keep the process alive for the whole install: the RemoteCall walk takes
    // minutes on A13 and takes tens of seconds per stage, so the app must not
    // be suspended when the user swipes home to look for the overlay.
    [self.keepAlive start];
    self.installStart = [NSDate date];
    self.installStage = 0;
    [self.beat invalidate];
    self.beat = [NSTimer scheduledTimerWithTimeInterval:5.0 repeats:YES
                                                  block:^(NSTimer *t) {
        (void)t;
        [weakSelf onBeat];
    }];
    [self appendLine:@"dang cai overlay - co the mat 1-3 phut, DUNG thoat app"];

    [self.kernel startWithCompletion:^(BOOL ok, NSString *message) {
        if (ok) {
            [weakSelf appendLine:message];
            [weakSelf appendLine:@"kernel read/write ONLINE"];
            // App-side pixel producer: lightweight 1x point-size IOSurface (idle 10fps, 60fps when ESP ON)
            CGRect bounds = UIScreen.mainScreen.bounds;
            size_t surfW = (size_t)MAX(320.0, MIN(640.0, bounds.size.width));
            size_t surfH = (size_t)MAX(240.0, MIN(1280.0, bounds.size.height));
            uint32_t sid = [weakSelf.surface startWithWidth:surfW height:surfH];
            weakSelf.remoteCall.surfaceID = sid;
            [weakSelf appendLine:[NSString stringWithFormat:@"surface id=%u (%zux%zu)", sid, surfW, surfH]];
            [weakSelf appendLine:@"running RemoteCall into SpringBoard..."];
            [weakSelf.remoteCall startWithCompletion:^(BOOL rcOk, NSString *rcMsg) {
                weakSelf.startButton.enabled = YES;
                [weakSelf.beat invalidate];
                [weakSelf appendLine:rcMsg];
                if (rcOk) {
                    [weakSelf setStage:@"Da cai xong - bam ESP: ON roi ra Home"];
                    [weakSelf appendLine:@"overlay live in SpringBoard"];
                } else {
                    [weakSelf setStage:@"RemoteCall that bai - dung cua so trong app"];
                    [weakSelf appendLine:@"RemoteCall FAILED - falling back to in-app window"];
                    [weakSelf.overlay startWithPayload:@"HH"];
                }
                [weakSelf dumpProcesses];
            }];
        } else {
            weakSelf.startButton.enabled = YES;
            [weakSelf.beat invalidate];
            [weakSelf setStage:@"Kernel that bai"];
            [weakSelf appendLine:[NSString stringWithFormat:@"kernel FAIL: %@", message]];
            [weakSelf appendLine:@"continuing with overlay only"];
            @try {
                [weakSelf.overlay startWithPayload:@"hoang ha"];
            } @catch (NSException *e) {
                [weakSelf appendLine:[NSString stringWithFormat:@"overlay exception: %@ %@", e.name, e.reason]];
            }
            [weakSelf dumpProcesses];
        }
    }];
}

- (void)setStage:(NSString *)text {
    self.stageLabel.text = text;
}

- (void)onBeat {
    if (!self.installStart) return;
    NSTimeInterval dt = -[self.installStart timeIntervalSinceNow];
    self.stageLabel.text = [NSString stringWithFormat:@"dang chay... %.0fs (stage %ld)",
                            dt, (long)self.installStage];
}

- (void)dumpProcesses {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray<NSDictionary *> *list = [HHProcessList snapshot];
        [HHProcessList writeReport:list];
        NSMutableArray<NSString *> *out = [NSMutableArray array];
        [out addObject:[NSString stringWithFormat:@"--- process list: %lu ---", (unsigned long)list.count]];
        NSUInteger limit = MIN(list.count, (NSUInteger)100);
        for (NSUInteger i = 0; i < limit; i++) {
            NSDictionary *p = list[i];
            [out addObject:[NSString stringWithFormat:@"pid %5d  %@", [p[@"pid"] intValue], p[@"name"]]];
        }
        if (list.count > limit) {
            [out addObject:[NSString stringWithFormat:@"... %lu more in Documents/procs.txt",
                            (unsigned long)(list.count - limit)]];
        }
        // Keep kernel primitive idle on START (read only when ESP is toggled ON)
        // to avoid flooding ANE/socket and prevent sbflush/lag.
        dispatch_async(dispatch_get_main_queue(), ^{
            for (NSString *line in out) [self appendLine:line];
        });
    });
}

- (void)onStop {
    [self appendLine:@"--- STOP tapped ---"];
    [self.beat invalidate];
    self.installStart = nil;
    [self setStage:@"da dung"];
    [self.keepAlive stop];
    [self.surface stop];
    [self.overlay stop];
    [HHVmRead detach];
    self.kernelWasActive = NO;
    [self.kernel stopSynchronously];
    [self appendLine:@"stop: krw_deinit completed synchronously"];
}

#pragma mark - MINDO-style lifecycle (keep session alive in background)

- (void)handleDidEnterBackground {
    [self appendLine:@"--- entering background ---"];
    BOOL live = self.kernel.ready || krw_is_ready();
    if (!live) return;
    self.kernelWasActive = YES;
    [self appendLine:@"keeping kernel session alive (swipe-safe)"];
    [self.keepAlive start];
    if (self.installStart && !self.beat) {
        [self appendLine:@"install van dang chay trong nen"];
    }
    [self appendLine:@"keepalive on - overlay stays over SpringBoard"];
}

- (void)handleWillEnterForeground {
    if (!self.kernelWasActive) return;
    self.kernelWasActive = NO;
    [self appendLine:@"foreground again - session still live"];
    [self.keepAlive stop];
    if (!(self.kernel.ready || krw_is_ready())) {
        [self appendLine:@"session lost while backgrounded - restarting"];
        [self onStart];
    }
}

@end

@implementation HHAppDelegate

- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    (void)application;
    (void)launchOptions;
    HHLogLine(@"didFinishLaunching");
    [NSNotificationCenter.defaultCenter addObserver:self
        selector:@selector(appDidEnterBackground:)
        name:UIApplicationDidEnterBackgroundNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self
        selector:@selector(appWillEnterForeground:)
        name:UIApplicationWillEnterForegroundNotification object:nil];
    return YES;
}

- (HHViewController *)activeViewController {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:UIWindowScene.class]) {
            UIViewController *vc = ((UIWindowScene *)s).windows.firstObject.rootViewController;
            if ([vc isKindOfClass:HHViewController.class]) return (HHViewController *)vc;
        }
    }
    return nil;
}

- (void)appDidEnterBackground:(NSNotification *)note {
    (void)note;
    HHLogLine(@"appDidEnterBackground");
    [[self activeViewController] handleDidEnterBackground];
}

- (void)appWillEnterForeground:(NSNotification *)note {
    (void)note;
    HHLogLine(@"appWillEnterForeground");
    [[self activeViewController] handleWillEnterForeground];
}

- (UISceneConfiguration *)application:(UIApplication *)application
    configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession
                                   options:(UISceneConnectionOptions *)options {
    (void)application;
    (void)connectingSceneSession;
    (void)options;
    UISceneConfiguration *cfg = [[UISceneConfiguration alloc] initWithName:@"Default"
                                                              sessionRole:connectingSceneSession.role];
    cfg.delegateClass = HHSceneDelegate.class;
    return cfg;
}

- (void)applicationWillTerminate:(UIApplication *)application {
    (void)application;
    HHLogLine(@"applicationWillTerminate");
    UIWindow *w = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:UIWindowScene.class]) {
            w = ((UIWindowScene *)s).windows.firstObject;
            break;
        }
    }
    UIViewController *vc = w.rootViewController;
    if ([vc isKindOfClass:HHViewController.class]) {
        HHViewController *hvc = (HHViewController *)vc;
        [hvc.surface stop];
        [hvc.overlay stop];
        // Restore the kernel socket queue before the process is torn down.
        [hvc.kernel stopSynchronously];
    }
    HHLogFlushNow();
}

@end
