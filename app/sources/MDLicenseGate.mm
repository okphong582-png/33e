//
//  MDLicenseGate.mm — license gate for the MINHDUC app.
//

#import "MDLicenseGate.h"
#import "MDTheme.h"
#import "MDUI.h"

static BOOL gMDLicenseAuthorized = YES;

@interface MDLicenseLockViewController : UIViewController
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *retryButton;
@end

@implementation MDLicenseLockViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MDThemeBg();
    // Nothing behind this screen is reachable: swallow every touch.
    self.view.userInteractionEnabled = YES;

    UILabel *title = [[UILabel alloc] init];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.text = @"Mizze";
    title.font = MDThemeFont(28.0, UIFontWeightHeavy);
    title.textColor = MDThemeText();
    [self.view addSubview:title];

    UILabel *hint = [[UILabel alloc] init];
    hint.translatesAutoresizingMaskIntoConstraints = NO;
    hint.text = @"Canh bao quyen — vui long nhap key de mo ung dung.";
    hint.numberOfLines = 0;
    hint.textAlignment = NSTextAlignmentCenter;
    hint.font = MDThemeFont(15.0, UIFontWeightRegular);
    hint.textColor = MDThemeMuted();
    [self.view addSubview:hint];

    UILabel *status = [[UILabel alloc] init];
    status.translatesAutoresizingMaskIntoConstraints = NO;
    status.text = @"Dang kiem tra ban quyen...";
    status.numberOfLines = 0;
    status.textAlignment = NSTextAlignmentCenter;
    status.font = [UIFont monospacedDigitSystemFontOfSize:13.0 weight:UIFontWeightMedium];
    status.textColor = MDThemeMuted();
    [self.view addSubview:status];
    self.statusLabel = status;

    UIButton *retry = [UIButton buttonWithType:UIButtonTypeSystem];
    retry.translatesAutoresizingMaskIntoConstraints = NO;
    [retry setTitle:@"Kiem tra lai" forState:UIControlStateNormal];
    retry.titleLabel.font = MDThemeFont(16.0, UIFontWeightSemibold);
    retry.tintColor = MDThemeAccent();
    [self.view addSubview:retry];
    self.retryButton = retry;

    [NSLayoutConstraint activateConstraints:@[
        [title.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [title.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:120.0],

        [hint.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [hint.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:14.0],
        [hint.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.view.leadingAnchor constant:32.0],
        [hint.trailingAnchor constraintLessThanOrEqualToAnchor:self.view.trailingAnchor constant:-32.0],

        [status.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [status.topAnchor constraintEqualToAnchor:hint.bottomAnchor constant:28.0],
        [status.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:32.0],
        [status.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-32.0],

        [retry.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [retry.topAnchor constraintEqualToAnchor:status.bottomAnchor constant:26.0],
    ]];
}

@end

@implementation MDLicenseGate

+ (BOOL)authorized {
    return gMDLicenseAuthorized;
}

+ (void)setAuthorized:(BOOL)authorized {
    gMDLicenseAuthorized = authorized;
}

+ (UIViewController *)lockViewController {
    return [[MDLicenseLockViewController alloc] init];
}

+ (void)startWithAuthorized:(dispatch_block_t)onAuthorized
                   terminal:(void (^)(NSString *message))onTerminal {
    (void)onTerminal;
    self.authorized = YES;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (onAuthorized) onAuthorized();
    });
}

@end