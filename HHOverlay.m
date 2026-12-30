#import "HHOverlay.h"
#import "HHCrash.h"

// A real floating window over SpringBoard (level above alerts), NOT a PiP
// layer. The window is see-through everywhere except the "hoang ha" badge so
// touches still reach Free Fire below it.
@interface HHOverlayWindow : UIWindow
@property (nonatomic, weak, nullable) UIView *interactiveView;
@end

@implementation HHOverlayWindow

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *v = self.interactiveView;
    if (v == nil) return nil;
    CGPoint p = [v convertPoint:point fromView:self];
    if ([v pointInside:p withEvent:event]) return v;
    return nil;
}

@end

@interface HHOverlay ()
@property (nonatomic, strong, nullable) HHOverlayWindow *window;
@property (nonatomic, strong, nullable) UIButton *floatBtn;
@property (nonatomic, strong, nullable) UIView *menuPanel;
@property (nonatomic, strong, nullable) UISwitch *espSwitch;
@property (nonatomic, strong, nullable) UITextView *miniLog;
@property (nonatomic, strong) NSMutableArray<NSString *> *logLines;
@property (nonatomic, assign) BOOL menuOpen;
@end

@implementation HHOverlay

@synthesize running = _running;

- (instancetype)initWithHostView:(UIView *)hostView {
    self = [super init];
    if (self) {
        _hostView = hostView;
        _logLines = [NSMutableArray array];
    }
    return self;
}

- (BOOL)running { return _running; }

- (void)log:(NSString *)line {
    HHLogLine(@"overlay: %@", line);
    if (self.logger) self.logger(line);
}

- (void)appendLogLine:(NSString *)line {
    if (!line.length) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.logLines addObject:line];
        if (self.logLines.count > 40) [self.logLines removeObjectAtIndex:0];
        if (self.miniLog) {
            self.miniLog.text = [self.logLines componentsJoinedByString:@"\n"];
            if (self.miniLog.text.length > 0) {
                [self.miniLog scrollRangeToVisible:NSMakeRange(self.miniLog.text.length - 1, 1)];
            }
        }
    });
}

- (void)startWithPayload:(NSString *)payload {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self beginOnMain:payload.length ? payload : @"HH"];
    });
}

- (void)beginOnMain:(NSString *)text {
    if (_running || self.window != nil) {
        [self log:@"already running"];
        return;
    }
    UIWindowScene *scene = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if ([s isKindOfClass:UIWindowScene.class]) { scene = (UIWindowScene *)s; break; }
    }
    if (scene == nil) {
        [self log:@"ERROR: no UIWindowScene (cannot build floating window)"];
        return;
    }
    @try {
        HHOverlayWindow *w = [[HHOverlayWindow alloc] initWithWindowScene:scene];
        w.frame = scene.coordinateSpace.bounds;
        w.windowLevel = UIWindowLevelAlert + 10;
        w.backgroundColor = [UIColor clearColor];
        w.opaque = NO;
        w.rootViewController = [[UIViewController alloc] init];
        w.rootViewController.view.backgroundColor = [UIColor clearColor];

        // 1. Draggable floating button ("HH")
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(20, 120, 54, 54);
        [btn setTitle:@"HH" forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont monospacedSystemFontOfSize:17 weight:UIFontWeightBold];
        [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        btn.backgroundColor = [UIColor colorWithRed:0.90 green:0.17 blue:0.23 alpha:0.94];
        btn.layer.cornerRadius = 27;
        btn.layer.borderWidth = 1.5;
        btn.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.35].CGColor;
        UIPanGestureRecognizer *panBtn = [[UIPanGestureRecognizer alloc]
            initWithTarget:self action:@selector(onPan:)];
        panBtn.cancelsTouchesInView = NO;
        UITapGestureRecognizer *tapBtn = [[UITapGestureRecognizer alloc]
            initWithTarget:self action:@selector(onToggleMenu)];
        [tapBtn requireGestureRecognizerToFail:panBtn];
        [btn addGestureRecognizer:panBtn];
        [btn addGestureRecognizer:tapBtn];
        [w.rootViewController.view addSubview:btn];

        // 2. Floating menu panel (hidden initially until user taps button)
        UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(20, 184, 300, 320)];
        panel.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.10 alpha:0.94];
        panel.layer.cornerRadius = 14;
        panel.layer.borderWidth = 1.0;
        panel.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
        panel.hidden = YES;
        UIPanGestureRecognizer *panPanel = [[UIPanGestureRecognizer alloc]
            initWithTarget:self action:@selector(onPan:)];
        [panel addGestureRecognizer:panPanel];

        UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, 190, 26)];
        hdr.text = @"HOANG HA · FFVN";
        hdr.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightBold];
        hdr.textColor = [UIColor whiteColor];
        [panel addSubview:hdr];

        UIButton *hideBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        hideBtn.frame = CGRectMake(224, 8, 64, 28);
        [hideBtn setTitle:@"Thu gọn" forState:UIControlStateNormal];
        hideBtn.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        [hideBtn setTitleColor:[UIColor colorWithWhite:0.8 alpha:1.0] forState:UIControlStateNormal];
        hideBtn.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1.0];
        hideBtn.layer.cornerRadius = 8;
        [hideBtn addTarget:self action:@selector(onToggleMenu) forControlEvents:UIControlEventTouchUpInside];
        [panel addSubview:hideBtn];

        UILabel *espLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 48, 190, 30)];
        espLbl.text = @"Bật ESP (Đọc FFVN)";
        espLbl.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
        espLbl.textColor = [UIColor colorWithWhite:0.92 alpha:1.0];
        [panel addSubview:espLbl];

        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(236, 48, 51, 31)];
        sw.onTintColor = [UIColor colorWithRed:0.10 green:0.42 blue:1.0 alpha:1.0];
        [sw addTarget:self action:@selector(onEspChanged:) forControlEvents:UIControlEventValueChanged];
        [panel addSubview:sw];

        UITextView *tv = [[UITextView alloc] initWithFrame:CGRectMake(12, 90, 276, 218)];
        tv.backgroundColor = [UIColor colorWithWhite:0.04 alpha:1.0];
        tv.textColor = [UIColor colorWithRed:0.70 green:0.95 blue:0.78 alpha:1.0];
        tv.font = [UIFont monospacedSystemFontOfSize:10 weight:UIFontWeightRegular];
        tv.editable = NO;
        tv.layer.cornerRadius = 10;
        tv.text = [self.logLines componentsJoinedByString:@"\n"];
        [panel addSubview:tv];

        [w.rootViewController.view addSubview:panel];

        w.interactiveView = btn;
        w.hidden = NO;
        [w makeKeyAndVisible];

        self.window = w;
        self.floatBtn = btn;
        self.menuPanel = panel;
        self.espSwitch = sw;
        self.miniLog = tv;
        self.menuOpen = NO;
        _running = YES;
        [self log:[NSString stringWithFormat:@"floating button up (%@)", text]];
    } @catch (NSException *e) {
        [self log:[NSString stringWithFormat:@"EXCEPTION: %@ %@", e.name, e.reason]];
        [self teardown];
    }
}

- (void)onToggleMenu {
    self.menuOpen = !self.menuOpen;
    self.menuPanel.hidden = !self.menuOpen;
    self.window.interactiveView = self.menuOpen ? self.menuPanel : self.floatBtn;
}

- (void)onEspChanged:(UISwitch *)sender {
    BOOL on = sender.isOn;
    [self log:[NSString stringWithFormat:@"ESP switch -> %@", on ? @"ON" : @"OFF"]];
    if (self.onToggleESP) self.onToggleESP(on);
}

- (void)onPan:(UIPanGestureRecognizer *)pan {
    UIView *v = pan.view;
    if (v == nil) return;
    CGPoint t = [pan translationInView:v.superview];
    v.center = CGPointMake(v.center.x + t.x, v.center.y + t.y);
    [pan setTranslation:CGPointZero inView:v.superview];
}

- (void)stop {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self teardown]; });
        return;
    }
    [self teardown];
}

- (void)teardown {
    _running = NO;
    if (self.floatBtn) { [self.floatBtn removeFromSuperview]; self.floatBtn = nil; }
    if (self.menuPanel) { [self.menuPanel removeFromSuperview]; self.menuPanel = nil; }
    self.espSwitch = nil;
    self.miniLog = nil;
    if (self.window != nil) {
        self.window.hidden = YES;
        self.window.interactiveView = nil;
        self.window = nil;
    }
}

@end
