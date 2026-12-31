#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <limits.h>
#import <stdlib.h>
#import "MainApplication.h"
#import "MainApplicationDelegate.h"
#import "HUDHelper.h"
#import "../esp/Core/libproc.h"

#ifndef PROC_ALL_PIDS
#define PROC_ALL_PIDS 1
#endif

extern "C" {
    int proc_listpids(uint32_t type, uint32_t typeinfo, void *buffer, int buffersize);
    int proc_pidpath(int pid, void *buffer, uint32_t buffersize);
}

@interface LSApplicationWorkspace : NSObject
+ (instancetype)defaultWorkspace;
- (BOOL)openApplicationWithBundleID:(NSString *)identifier;
@end

@interface KernelLauncher : UIViewController
@property(nonatomic, strong) CAGradientLayer *ambientGlow;
@property(nonatomic, strong) CAGradientLayer *btnGradient;
@property(nonatomic, strong) UIView *gamePill;
@property(nonatomic, strong) UIView *gameDot;
@property(nonatomic, strong) UILabel *gameValueLabel;
@property(nonatomic, strong) UIView *overlayPill;
@property(nonatomic, strong) UIView *overlayDot;
@property(nonatomic, strong) UILabel *overlayValueLabel;
@property(nonatomic, strong) UIButton *actionButton;
@property(nonatomic, strong) UILabel *statusText;
@property(nonatomic, strong) NSTimer *timer;
@end

@implementation MainApplication
@end

@implementation KernelLauncher

static BOOL IsTargetGameRunning(void) {
    NSString *targetName =
#ifdef LEMONADE_GAME_PROCESS_NAME
        @LEMONADE_GAME_PROCESS_NAME;
#else
        @"FreeFireVN";
#endif
    int maxPids = proc_listpids(PROC_ALL_PIDS, 0, NULL, 0);
    if (maxPids <= 0) return NO;
    int count = maxPids / (int)sizeof(pid_t) + 16;
    pid_t *pids = (pid_t *)calloc((size_t)count, sizeof(pid_t));
    if (!pids) return NO;
    int bytes = proc_listpids(PROC_ALL_PIDS, 0, pids, count * (int)sizeof(pid_t));
    BOOL found = NO;
    if (bytes > 0) {
        int total = bytes / (int)sizeof(pid_t);
        for (int i = 0; i < total; i++) {
            if (pids[i] <= 1) continue;
            char path[PATH_MAX] = {0};
            if (proc_pidpath(pids[i], path, sizeof(path)) > 0) {
                NSString *name = [[NSString stringWithUTF8String:path] lastPathComponent];
                if ([name isEqualToString:targetName]) {
                    found = YES;
                    break;
                }
            }
        }
    }
    free(pids);
    return found;
}

- (UIView *)makeMetricPillTitle:(NSString *)titleText
                       valueOut:(UILabel * __strong *)valueOut
                         dotOut:(UIView * __strong *)dotOut {
    UIView *pill = [[UIView alloc] init];
    pill.translatesAutoresizingMaskIntoConstraints = NO;
    pill.backgroundColor = [UIColor colorWithRed:0.095 green:0.095 blue:0.085 alpha:0.95];
    pill.layer.cornerRadius = 16.0;
    pill.layer.borderWidth = 1.0;
    pill.layer.borderColor = [UIColor colorWithRed:0.95 green:0.78 blue:0.28 alpha:0.16].CGColor;

    UILabel *cap = [[UILabel alloc] init];
    cap.translatesAutoresizingMaskIntoConstraints = NO;
    cap.text = titleText;
    cap.textColor = [UIColor colorWithWhite:0.52 alpha:1.0];
    cap.font = [UIFont systemFontOfSize:11 weight:UIFontWeightBold];

    UIView *dot = [[UIView alloc] init];
    dot.translatesAutoresizingMaskIntoConstraints = NO;
    dot.layer.cornerRadius = 4.5;
    dot.backgroundColor = [UIColor colorWithWhite:0.45 alpha:1.0];

    UILabel *val = [[UILabel alloc] init];
    val.translatesAutoresizingMaskIntoConstraints = NO;
    val.text = @"—";
    val.textColor = [UIColor colorWithWhite:0.96 alpha:1.0];
    val.font = [UIFont systemFontOfSize:15 weight:UIFontWeightBold];

    [pill addSubview:cap];
    [pill addSubview:dot];
    [pill addSubview:val];

    [NSLayoutConstraint activateConstraints:@[
        [cap.topAnchor constraintEqualToAnchor:pill.topAnchor constant:14],
        [cap.leadingAnchor constraintEqualToAnchor:pill.leadingAnchor constant:16],
        [cap.trailingAnchor constraintEqualToAnchor:pill.trailingAnchor constant:-16],

        [dot.leadingAnchor constraintEqualToAnchor:pill.leadingAnchor constant:16],
        [dot.centerYAnchor constraintEqualToAnchor:val.centerYAnchor],
        [dot.widthAnchor constraintEqualToConstant:9.0],
        [dot.heightAnchor constraintEqualToConstant:9.0],

        [val.topAnchor constraintEqualToAnchor:cap.bottomAnchor constant:8],
        [val.leadingAnchor constraintEqualToAnchor:dot.trailingAnchor constant:8],
        [val.trailingAnchor constraintEqualToAnchor:pill.trailingAnchor constant:-14],
        [val.bottomAnchor constraintEqualToAnchor:pill.bottomAnchor constant:-14]
    ]];

    *valueOut = val;
    *dotOut = dot;
    return pill;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.045 green:0.045 blue:0.042 alpha:1.0];

    UIColor *lemonGold = [UIColor colorWithRed:0.96 green:0.78 blue:0.26 alpha:1.0];

    // Vầng sáng vàng chanh lệch góc trên bên phải
    self.ambientGlow = [CAGradientLayer layer];
    self.ambientGlow.colors = @[
        (id)[UIColor colorWithRed:0.42 green:0.31 blue:0.05 alpha:0.36].CGColor,
        (id)[UIColor colorWithRed:0.045 green:0.045 blue:0.042 alpha:0.0].CGColor
    ];
    self.ambientGlow.startPoint = CGPointMake(0.95, 0.0);
    self.ambientGlow.endPoint = CGPointMake(0.20, 0.55);
    [self.view.layer insertSublayer:self.ambientGlow atIndex:0];

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:scroll];

    UIView *content = [[UIView alloc] init];
    content.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:content];

    // Khối tiêu đề căn trái + huy hiệu riêng
    UIView *topHeader = [[UIView alloc] init];
    topHeader.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:topHeader];

    UIView *iconBox = [[UIView alloc] init];
    iconBox.translatesAutoresizingMaskIntoConstraints = NO;
    iconBox.backgroundColor = [UIColor colorWithRed:0.16 green:0.13 blue:0.04 alpha:0.95];
    iconBox.layer.cornerRadius = 15.0;
    iconBox.layer.borderWidth = 1.0;
    iconBox.layer.borderColor = [lemonGold colorWithAlphaComponent:0.45].CGColor;

    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightSemibold];
    UIImageView *bolt = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"bolt.shield" withConfiguration:cfg]];
    bolt.translatesAutoresizingMaskIntoConstraints = NO;
    bolt.tintColor = lemonGold;
    [iconBox addSubview:bolt];
    [topHeader addSubview:iconBox];

    UILabel *brandTitle = [[UILabel alloc] init];
    brandTitle.translatesAutoresizingMaskIntoConstraints = NO;
    brandTitle.text = @"LEMONADE";
    brandTitle.textColor = [UIColor colorWithWhite:0.98 alpha:1.0];
    brandTitle.font = [UIFont systemFontOfSize:24 weight:UIFontWeightBlack];
    [topHeader addSubview:brandTitle];

    UILabel *kernelBadge = [[UILabel alloc] init];
    kernelBadge.translatesAutoresizingMaskIntoConstraints = NO;
    kernelBadge.text = @"DOPAMINE";
    kernelBadge.textColor = lemonGold;
    kernelBadge.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    kernelBadge.backgroundColor = [UIColor colorWithRed:0.96 green:0.78 blue:0.26 alpha:0.14];
    kernelBadge.textAlignment = NSTextAlignmentCenter;
    kernelBadge.layer.cornerRadius = 6.0;
    kernelBadge.layer.masksToBounds = YES;
    [topHeader addSubview:kernelBadge];

    UILabel *subInfo = [[UILabel alloc] init];
    subInfo.translatesAutoresizingMaskIntoConstraints = NO;
    subInfo.text = @"Free Fire VN · Build 1.135.1";
    subInfo.textColor = [UIColor colorWithWhite:0.56 alpha:1.0];
    subInfo.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [topHeader addSubview:subInfo];

    // 2 pill trạng thái nằm ngang
    UILabel *gVal = nil, *oVal = nil;
    UIView *gDot = nil, *oDot = nil;
    self.gamePill = [self makeMetricPillTitle:@"GAME PROCESS" valueOut:&gVal dotOut:&gDot];
    self.overlayPill = [self makeMetricPillTitle:@"HUD OVERLAY" valueOut:&oVal dotOut:&oDot];
    self.gameValueLabel = gVal;
    self.gameDot = gDot;
    self.overlayValueLabel = oVal;
    self.overlayDot = oDot;
    [content addSubview:self.gamePill];
    [content addSubview:self.overlayPill];

    // Nút Start / Stop duy nhất
    self.actionButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.actionButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.actionButton.layer.cornerRadius = 18.0;
    self.actionButton.layer.borderWidth = 1.2;
    self.actionButton.clipsToBounds = YES;
    self.actionButton.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightHeavy];
    [self.actionButton addTarget:self action:@selector(toggleHUD) forControlEvents:UIControlEventTouchUpInside];

    self.btnGradient = [CAGradientLayer layer];
    self.btnGradient.startPoint = CGPointMake(0.0, 0.0);
    self.btnGradient.endPoint = CGPointMake(1.0, 1.0);
    [self.actionButton.layer insertSublayer:self.btnGradient atIndex:0];
    [content addSubview:self.actionButton];

    // Khung trạng thái & thao tác gọn gàng bên dưới
    UIView *consoleCard = [[UIView alloc] init];
    consoleCard.translatesAutoresizingMaskIntoConstraints = NO;
    consoleCard.backgroundColor = [UIColor colorWithRed:0.082 green:0.082 blue:0.075 alpha:0.96];
    consoleCard.layer.cornerRadius = 18.0;
    consoleCard.layer.borderWidth = 1.0;
    consoleCard.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.07].CGColor;
    [content addSubview:consoleCard];

    UILabel *consoleHead = [[UILabel alloc] init];
    consoleHead.translatesAutoresizingMaskIntoConstraints = NO;
    consoleHead.text = @"SESSION STATUS";
    consoleHead.textColor = lemonGold;
    consoleHead.font = [UIFont systemFontOfSize:11 weight:UIFontWeightBold];

    self.statusText = [[UILabel alloc] init];
    self.statusText.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusText.textColor = [UIColor colorWithWhite:0.86 alpha:1.0];
    self.statusText.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    self.statusText.numberOfLines = 0;

    UILabel *hintText = [[UILabel alloc] init];
    hintText.translatesAutoresizingMaskIntoConstraints = NO;
    hintText.text = @"• Chạm nút chính để bật HUD và mở Free Fire VN\n• Chạm lại lần nữa để dừng tiến trình overlay";
    hintText.textColor = [UIColor colorWithWhite:0.50 alpha:1.0];
    hintText.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    hintText.numberOfLines = 0;

    [consoleCard addSubview:consoleHead];
    [consoleCard addSubview:self.statusText];
    [consoleCard addSubview:hintText];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [content.topAnchor constraintEqualToAnchor:scroll.topAnchor],
        [content.leadingAnchor constraintEqualToAnchor:scroll.leadingAnchor],
        [content.trailingAnchor constraintEqualToAnchor:scroll.trailingAnchor],
        [content.bottomAnchor constraintEqualToAnchor:scroll.bottomAnchor],
        [content.widthAnchor constraintEqualToAnchor:scroll.widthAnchor],

        [topHeader.topAnchor constraintEqualToAnchor:content.topAnchor constant:28],
        [topHeader.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [topHeader.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [topHeader.bottomAnchor constraintEqualToAnchor:iconBox.bottomAnchor],

        [iconBox.topAnchor constraintEqualToAnchor:topHeader.topAnchor],
        [iconBox.leadingAnchor constraintEqualToAnchor:topHeader.leadingAnchor],
        [iconBox.widthAnchor constraintEqualToConstant:52.0],
        [iconBox.heightAnchor constraintEqualToConstant:52.0],

        [bolt.centerXAnchor constraintEqualToAnchor:iconBox.centerXAnchor],
        [bolt.centerYAnchor constraintEqualToAnchor:iconBox.centerYAnchor],

        [brandTitle.topAnchor constraintEqualToAnchor:iconBox.topAnchor constant:2],
        [brandTitle.leadingAnchor constraintEqualToAnchor:iconBox.trailingAnchor constant:14],

        [kernelBadge.centerYAnchor constraintEqualToAnchor:brandTitle.centerYAnchor],
        [kernelBadge.leadingAnchor constraintEqualToAnchor:brandTitle.trailingAnchor constant:8],
        [kernelBadge.widthAnchor constraintEqualToConstant:72.0],
        [kernelBadge.heightAnchor constraintEqualToConstant:20.0],

        [subInfo.topAnchor constraintEqualToAnchor:brandTitle.bottomAnchor constant:4],
        [subInfo.leadingAnchor constraintEqualToAnchor:iconBox.trailingAnchor constant:14],
        [subInfo.trailingAnchor constraintEqualToAnchor:topHeader.trailingAnchor],

        [self.gamePill.topAnchor constraintEqualToAnchor:topHeader.bottomAnchor constant:24],
        [self.gamePill.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [self.gamePill.trailingAnchor constraintEqualToAnchor:content.centerXAnchor constant:-7],

        [self.overlayPill.topAnchor constraintEqualToAnchor:topHeader.bottomAnchor constant:24],
        [self.overlayPill.leadingAnchor constraintEqualToAnchor:content.centerXAnchor constant:7],
        [self.overlayPill.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],

        [self.actionButton.topAnchor constraintEqualToAnchor:self.gamePill.bottomAnchor constant:20],
        [self.actionButton.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [self.actionButton.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [self.actionButton.heightAnchor constraintEqualToConstant:56.0],

        [consoleCard.topAnchor constraintEqualToAnchor:self.actionButton.bottomAnchor constant:20],
        [consoleCard.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:20],
        [consoleCard.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-20],
        [consoleCard.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-28],

        [consoleHead.topAnchor constraintEqualToAnchor:consoleCard.topAnchor constant:18],
        [consoleHead.leadingAnchor constraintEqualToAnchor:consoleCard.leadingAnchor constant:18],
        [consoleHead.trailingAnchor constraintEqualToAnchor:consoleCard.trailingAnchor constant:-18],

        [self.statusText.topAnchor constraintEqualToAnchor:consoleHead.bottomAnchor constant:10],
        [self.statusText.leadingAnchor constraintEqualToAnchor:consoleCard.leadingAnchor constant:18],
        [self.statusText.trailingAnchor constraintEqualToAnchor:consoleCard.trailingAnchor constant:-18],

        [hintText.topAnchor constraintEqualToAnchor:self.statusText.bottomAnchor constant:14],
        [hintText.leadingAnchor constraintEqualToAnchor:consoleCard.leadingAnchor constant:18],
        [hintText.trailingAnchor constraintEqualToAnchor:consoleCard.trailingAnchor constant:-18],
        [hintText.bottomAnchor constraintEqualToAnchor:consoleCard.bottomAnchor constant:-18]
    ]];

    self.timer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(refreshStatus) userInfo:nil repeats:YES];
    [self refreshStatus];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.ambientGlow.frame = self.view.bounds;
    self.btnGradient.frame = self.actionButton.bounds;
}

- (void)toggleHUD {
    [UIView animateWithDuration:0.08 animations:^{
        self.actionButton.transform = CGAffineTransformMakeScale(0.98, 0.98);
    } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.12 animations:^{
            self.actionButton.transform = CGAffineTransformIdentity;
        }];
    }];

    if (IsHUDEnabled()) {
        StopHUD();
        [self refreshStatus];
        return;
    }

    NSError *error = nil;
    if (!StartHUD(&error)) {
        self.statusText.text = error.localizedDescription ?: @"Không thể khởi động menu.";
        [self refreshStatus];
        return;
    }

    [self refreshStatus];
    Class workspaceClass = NSClassFromString(@"LSApplicationWorkspace");
    if ([workspaceClass respondsToSelector:@selector(defaultWorkspace)]) {
        id workspace = [workspaceClass defaultWorkspace];
        if ([workspace respondsToSelector:@selector(openApplicationWithBundleID:)]) {
            [workspace openApplicationWithBundleID:@"com.garena.ffvn"];
        }
    }
}

- (void)refreshStatus {
    BOOL overlayOn = IsHUDEnabled();
    BOOL gameOn = IsTargetGameRunning();

    UIColor *lemonGold = [UIColor colorWithRed:0.96 green:0.78 blue:0.26 alpha:1.0];
    UIColor *amberDeep = [UIColor colorWithRed:0.78 green:0.52 blue:0.10 alpha:1.0];
    UIColor *mintLive  = [UIColor colorWithRed:0.22 green:0.86 blue:0.58 alpha:1.0];
    UIColor *dimDot    = [UIColor colorWithWhite:0.45 alpha:1.0];
    UIColor *redAlert  = [UIColor colorWithRed:0.96 green:0.38 blue:0.42 alpha:1.0];

    self.gameValueLabel.text = gameOn ? @"Running" : @"Stopped";
    self.gameDot.backgroundColor = gameOn ? mintLive : dimDot;

    self.overlayValueLabel.text = overlayOn ? @"Active" : @"Standby";
    self.overlayDot.backgroundColor = overlayOn ? mintLive : dimDot;

    if (overlayOn) {
        [self.actionButton setTitle:@"STOP LEMONADE" forState:UIControlStateNormal];
        [self.actionButton setTitleColor:[UIColor colorWithWhite:0.98 alpha:1.0] forState:UIControlStateNormal];
        self.actionButton.layer.borderColor = [redAlert colorWithAlphaComponent:0.7].CGColor;
        self.btnGradient.colors = @[
            (id)[UIColor colorWithRed:0.52 green:0.12 blue:0.16 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.28 green:0.06 blue:0.09 alpha:1.0].CGColor
        ];
    } else {
        [self.actionButton setTitle:@"START LEMONADE" forState:UIControlStateNormal];
        [self.actionButton setTitleColor:[UIColor colorWithRed:0.06 green:0.05 blue:0.02 alpha:1.0] forState:UIControlStateNormal];
        self.actionButton.layer.borderColor = [lemonGold colorWithAlphaComponent:0.85].CGColor;
        self.btnGradient.colors = @[
            (id)lemonGold.CGColor,
            (id)amberDeep.CGColor
        ];
    }

    self.statusText.text = HUDLastStatusMessage() ?: @"Menu chưa khởi động.";
}

- (void)dealloc {
    [self.timer invalidate];
}

@end

@implementation MainApplicationDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController = [KernelLauncher new];
    [self.window makeKeyAndVisible];
    return YES;
}

@end

