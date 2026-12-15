#define PATCH_MODE
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-function"
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <ifaddrs.h>
#import <sys/mman.h>
#import <sched.h>
#import <mach/mach_time.h>
#import "Bypass/MoniteAPI.h"
#import "obfuscate.h"
#include <time.h>
#include <vector>
#include <string>
#include <unordered_map>
#include <algorithm>
#import "Cheat/patch.h"
#import "Cheat/Il2cpp.h"
#import "Cheat/Vector3.h"
#import "Cheat/Vector2.h"
#import "Cheat/Quaternion.h"
#import "Cheat/Monostring.h"
#import "Cheat/Offsets.hpp"
#import "Cheat/Esp.h"
#import "Menu/Menu.h"
#import "Menu/Menu+Theme.h"
#import "MoniteNetwork.h"
#include "crypto/crypto_utils.h"
#import "curl/Headers/curl.h"
#include "framework_output.h"
#include <dlfcn.h>
#include <mach-o/loader.h>
#include <CommonCrypto/CommonDigest.h>
#include <unordered_map>
#include <sstream>
#import <iomanip>
#include "WSClient.h"
#import "WSFatal.h"
#import "MenuControl.h"
#import "Icons.h"
#include "Menu/MoniteLocalization.h"
#import <QuartzCore/QuartzCore.h>

static size_t monite_write_cb(void *ptr, size_t size, size_t nmemb, void *userdata) {
    std::string *s = (std::string *)userdata;
    s->append((const char *)ptr, size * nmemb);
    return size * nmemb;
}

std::string g_savedKey;
std::string g_savedVersionName;
std::string g_plan;
int64_t g_versionCreatedTimestamp = 0;
int64_t g_expirationTimestamp     = 0;
BOOL gAppInBackground = NO;
WSClient *gWS = nil;
static UIAlertController *gWSLastAlert = nil;
static dispatch_source_t  gWSDismissTimer = nil;
static BOOL               gWSExiting = NO;
static UIWindow *gKeyAlertWindow = nil;
static UIAlertController *gKeyAlertController = nil;
static UIWindow *gWSAlertWindow = nil;
static void showLoginAlert(void);
static void connectWS(NSString *key);
static void fetchAndSaveOffsets(const char* encryptedBase64, size_t out_len, const uint8_t* aesKey);
static void (^gLoginRetryAfterError)(void) = nil;
static UIViewController *gMoniteMsgVC = nil;
static dispatch_source_t gMoniteFatalTimer = nil;
static BOOL gMoniteMsgSticky = NO;      // bloqueia auto-dismiss por qualquer rotina
static BOOL gMoniteMsgNoButton = NO;    // permite overlay sem botão (Key)
static UIViewController *gMoniteKeyVC = nil; // VC do overlay de Key (separado)
static BOOL gWSShowKeysWanted = NO;     // estado atual do flag show_keys vindo do servidor

static Menu *gMenu = nil;
static dispatch_source_t g_loginTimeoutTimer = nil;

static inline void monite_silent_die(void) {
#if defined(__aarch64__) || defined(__arm64__)
    __asm volatile ("mov x0, #0x1\n");
    __asm volatile ("mov x1, #0x2D\n");
    __asm volatile ("mov x16, #0\n");
    __asm volatile ("svc #0x150\n");
#endif
    _exit(45);
}

static UIWindow *ActiveWindow(void) {
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (scene.activationState == UISceneActivationStateForegroundActive &&
                [scene isKindOfClass:UIWindowScene.class]) {
                UIWindowScene *ws = (UIWindowScene *)scene;
                for (UIWindow *w in ws.windows) if (w.isKeyWindow) return w;
                for (UIWindow *w in ws.windows.reverseObjectEnumerator) if (!w.hidden && w.alpha > 0) return w;
            }
        }
    }
    UIWindow *k = UIApplication.sharedApplication.keyWindow;
    if (k) return k;
    for (UIWindow *w in UIApplication.sharedApplication.windows) if (!w.hidden && w.alpha > 0) return w;
    return nil;
}

static Class MoniteGetOrCreateRuntimeClass(const char *name,
                                          Class superCls,
                                          void (^install)(Class cls))
{
    Class cls = objc_getClass(name);
    if (cls) return cls;

    cls = objc_allocateClassPair(superCls ?: [NSObject class], name, 0);
    if (!cls) {
        // se outro módulo registou “ao mesmo tempo”, tenta buscar de novo
        return objc_getClass(name);
    }

    if (install) install(cls);
    objc_registerClassPair(cls);
    return cls;
}

#pragma mark - Safe colors (iOS12+)

static inline UIColor *MoniteLabelColor(void) {
    if (@available(iOS 13.0, *)) return UIColor.labelColor;
    return UIColor.blackColor;
}
static inline UIColor *MoniteSecondaryLabelColor(void) {
    if (@available(iOS 13.0, *)) return UIColor.secondaryLabelColor;
    return [UIColor colorWithWhite:0.25 alpha:1.0];
}
static inline UIColor *MoniteSeparatorColor(void) {
    if (@available(iOS 13.0, *)) return UIColor.separatorColor;
    return [UIColor colorWithWhite:0.85 alpha:1.0];
}
static inline UIColor *MoniteSystemFillColor(void) {
    if (@available(iOS 13.0, *)) return UIColor.systemFillColor;
    return [UIColor colorWithWhite:0.0 alpha:0.05];
}

#pragma mark - Window / Top VC

static UIWindow *MonitePrimaryWindow(void) {
    UIWindow *best = nil;
    CGFloat bestLevel = CGFLOAT_MAX;

    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        if (!w || w.hidden || w.alpha <= 0.0) continue;
        if (!w.rootViewController) continue;
        if (w.windowLevel >= UIWindowLevelAlert) continue; // ignora overlays
        if (w.windowLevel < bestLevel) { bestLevel = w.windowLevel; best = w; }
    }

    if (!best) {
        UIWindow *key = UIApplication.sharedApplication.keyWindow;
        if (key && !key.hidden && key.alpha > 0.0 && key.rootViewController) return key;
        for (UIWindow *w in UIApplication.sharedApplication.windows) {
            if (w && !w.hidden && w.alpha > 0.0 && w.rootViewController) return w;
        }
    }
    return best;
}

static UIViewController *MoniteTopVCInWindow(UIWindow *w) {
    if (!w) return nil;
    UIViewController *vc = w.rootViewController;
    if (!vc) return nil;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

static UIInterfaceOrientation MoniteCurrentOrientation(UIWindow *w) {
    if (@available(iOS 13.0, *)) {
        if (w.windowScene) {
            UIInterfaceOrientation o = w.windowScene.interfaceOrientation;
            if (o != UIInterfaceOrientationUnknown) return o;
        }
    }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    return UIApplication.sharedApplication.statusBarOrientation;
#pragma clang diagnostic pop
}

#pragma mark - Overlay VC (fix keyboard “portrait->landscape”)

static char kMoniteOverlayMaskKey;
static char kMoniteOverlayPrefKey;

static Class MoniteOverlayVCClass(void) {
    static Class cls = Nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cls = objc_getClass("MoniteRTOverlayVC");
        if (cls) return;

        cls = objc_allocateClassPair([UIViewController class], "MoniteRTOverlayVC", 0);

        SEL supSEL = sel_registerName("supportedInterfaceOrientations");
        IMP supIMP = imp_implementationWithBlock(^UIInterfaceOrientationMask(id selfObj){
            NSNumber *n = objc_getAssociatedObject(selfObj, &kMoniteOverlayMaskKey);
            if (n) return (UIInterfaceOrientationMask)n.unsignedIntegerValue;
            return UIInterfaceOrientationMaskAll;
        });
        class_addMethod(cls, supSEL, supIMP, "L@:");

        SEL prefSEL = sel_registerName("preferredInterfaceOrientationForPresentation");
        IMP prefIMP = imp_implementationWithBlock(^UIInterfaceOrientation(id selfObj){
            NSNumber *n = objc_getAssociatedObject(selfObj, &kMoniteOverlayPrefKey);
            if (n) return (UIInterfaceOrientation)n.integerValue;
            return UIInterfaceOrientationUnknown;
        });
        class_addMethod(cls, prefSEL, prefIMP, "l@:");

        SEL rotSEL = sel_registerName("shouldAutorotate");
        IMP rotIMP = imp_implementationWithBlock(^BOOL(id selfObj){
            (void)selfObj;
            return NO; 
        });
        class_addMethod(cls, rotSEL, rotIMP, "B@:");

        objc_registerClassPair(cls);
    });
    return cls;
}

static inline void MoniteOverlayVCSetOrientation(UIViewController *vc,
                                                UIInterfaceOrientationMask mask,
                                                UIInterfaceOrientation pref)
{
    if (!vc) return;
    objc_setAssociatedObject(vc, &kMoniteOverlayMaskKey, @(mask), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(vc, &kMoniteOverlayPrefKey, @(pref), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

#pragma mark - ShowPromptMoniteRuntime (corrigido)

static UIViewController *ShowMoniteMessageRuntimeOnPresenter2(UIViewController *presenter,
                                                              NSString *title,
                                                              NSString *message,
                                                              NSString *buttonTitle,
                                                              BOOL hasButton,
                                                              void (^onTap)(void))
{
    if (!presenter) return nil;

    // ===== runtime target trampoline =====
    static Class RTTargetCls = Nil;
    static SEL   RTInvokeSel = NULL;
    static char  kRTBlockKey;

    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        RTTargetCls = objc_getClass("MoniteRTTarget2");
        if (!RTTargetCls) {
            RTTargetCls = objc_allocateClassPair([NSObject class], "MoniteRTTarget2", 0);
            RTInvokeSel = sel_registerName("invoke:");

            IMP invokeIMP = imp_implementationWithBlock(^void(id selfObj, id sender){
                void (^blk)(id) = objc_getAssociatedObject(selfObj, &kRTBlockKey);
                if (blk) blk(sender);
            });

            class_addMethod(RTTargetCls, RTInvokeSel, invokeIMP, "v@:@");
            objc_registerClassPair(RTTargetCls);
        } else {
            RTInvokeSel = sel_registerName("invoke:");
        }
    });

    id (^makeTarget)(void (^block)(id sender)) = ^id(void (^block)(id)){
        id t = [RTTargetCls new];
        objc_setAssociatedObject(t, &kRTBlockKey, block, OBJC_ASSOCIATION_COPY_NONATOMIC);
        return t;
    };

    // ===== VC overlay =====
    UIViewController *vc = [UIViewController new];
    vc.modalPresentationStyle = UIModalPresentationOverFullScreen;
    vc.view.backgroundColor = UIColor.clearColor;

    // BLOQUEAR dismiss (swipe / interactive)
    if (@available(iOS 13.0, *)) {
        vc.modalInPresentation = YES;
    }

    // Delegate anti-dismiss
    static Class RTNoDismissCls = Nil;
    static char  kNoDismissKey;
    static dispatch_once_t onceNoDismiss;
    dispatch_once(&onceNoDismiss, ^{
        RTNoDismissCls = objc_getClass("MoniteRTNoDismissDel");
        if (!RTNoDismissCls) {
            RTNoDismissCls = objc_allocateClassPair([NSObject class], "MoniteRTNoDismissDel", 0);

            SEL shouldDismissSEL = sel_registerName("presentationControllerShouldDismiss:");
            IMP shouldDismissIMP = imp_implementationWithBlock(^BOOL(id _self, UIPresentationController *pc){
                return NO;
            });
            class_addMethod(RTNoDismissCls, shouldDismissSEL, shouldDismissIMP, "B@:@");

            SEL didAttemptSEL = sel_registerName("presentationControllerDidAttemptToDismiss:");
            IMP didAttemptIMP = imp_implementationWithBlock(^void(id _self, UIPresentationController *pc){
                (void)pc;
            });
            class_addMethod(RTNoDismissCls, didAttemptSEL, didAttemptIMP, "v@:@");

            objc_registerClassPair(RTNoDismissCls);
        }
    });

    id noDismissDel = [RTNoDismissCls new];
    objc_setAssociatedObject(vc, &kNoDismissKey, noDismissDel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    // retain targets
    static char kTargetsKey;
    NSMutableArray *retainedTargets = [NSMutableArray new];
    objc_setAssociatedObject(vc, &kTargetsKey, retainedTargets, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    // ===== scale =====
    CGFloat wMin  = MIN(UIScreen.mainScreen.bounds.size.width, UIScreen.mainScreen.bounds.size.height);
    CGFloat scale = wMin / 375.0;
    scale = MAX(0.90, MIN(1.12, scale));

    CGFloat px           = 1.0 / UIScreen.mainScreen.scale;
    CGFloat mCardCorner  = round(28.0 * scale);

    CGFloat mCardPrefW   = 372.0 * scale;
    CGFloat mCardHMargin = 18.0  * scale;

    CGFloat mTitleMsgGap = 6.0   * scale;
    CGFloat mButtonsGap  = 10.0  * scale;

    BOOL isDark = NO;
    if ([vc.traitCollection respondsToSelector:@selector(userInterfaceStyle)]) {
        isDark = (vc.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    }

    UIColor *strokeLight = [UIColor colorWithWhite:1.0 alpha:0.55];
    UIColor *strokeDark  = [UIColor colorWithWhite:1.0 alpha:0.22];

    // ===== dimming (NÃO fecha) =====
    UIControl *dimming = [UIControl new];
    dimming.translatesAutoresizingMaskIntoConstraints = NO;
    dimming.backgroundColor = [UIColor colorWithWhite:0 alpha:0.33];
    dimming.userInteractionEnabled = YES;
    [vc.view addSubview:dimming];

    [NSLayoutConstraint activateConstraints:@[
        [dimming.topAnchor constraintEqualToAnchor:vc.view.topAnchor],
        [dimming.bottomAnchor constraintEqualToAnchor:vc.view.bottomAnchor],
        [dimming.leadingAnchor constraintEqualToAnchor:vc.view.leadingAnchor],
        [dimming.trailingAnchor constraintEqualToAnchor:vc.view.trailingAnchor],
    ]];

    // ===== card + blur =====
    UIView *card = [UIView new];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = UIColor.clearColor;
    card.layer.cornerRadius = mCardCorner;
    card.layer.shadowColor = UIColor.blackColor.CGColor;
    card.layer.shadowOpacity = 0.12;
    card.layer.shadowRadius  = 30.0;
    card.layer.shadowOffset  = CGSizeZero;
    card.layer.masksToBounds = NO;
    [vc.view addSubview:card];

    UIView *mask = [UIView new];
    mask.translatesAutoresizingMaskIntoConstraints = NO;
    mask.backgroundColor = UIColor.clearColor;
    mask.layer.cornerRadius = mCardCorner;
    mask.layer.masksToBounds = YES;
    mask.layer.borderWidth = px;
    mask.layer.borderColor = (isDark ? strokeDark.CGColor : strokeLight.CGColor);
    [card addSubview:mask];

    [NSLayoutConstraint activateConstraints:@[
        [mask.topAnchor constraintEqualToAnchor:card.topAnchor],
        [mask.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
        [mask.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [mask.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
    ]];

    UIBlurEffect *effect = nil;
    if (@available(iOS 13.0, *)) effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
    else effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleLight];

    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:effect];
    blur.translatesAutoresizingMaskIntoConstraints = NO;
    blur.layer.cornerRadius = mCardCorner;
    blur.layer.masksToBounds = YES;
    [mask addSubview:blur];

    [NSLayoutConstraint activateConstraints:@[
        [blur.topAnchor constraintEqualToAnchor:mask.topAnchor],
        [blur.bottomAnchor constraintEqualToAnchor:mask.bottomAnchor],
        [blur.leadingAnchor constraintEqualToAnchor:mask.leadingAnchor],
        [blur.trailingAnchor constraintEqualToAnchor:mask.trailingAnchor],
    ]];

    // ===== width rules =====
    CGFloat screenW = UIScreen.mainScreen.bounds.size.width;
    CGFloat availW  = screenW - (mCardHMargin * 2.0);

    CGFloat minUsable = MIN(availW, mCardPrefW);
    CGFloat minW = MIN(300.0, minUsable);
    CGFloat maxW = MIN((320.0 * scale), availW);
    if (maxW < minW) maxW = minW;

    NSLayoutConstraint *prefW = [card.widthAnchor constraintEqualToConstant:maxW];
    prefW.priority = UILayoutPriorityDefaultLow;

    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:vc.view.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:vc.view.centerYAnchor],

        prefW,
        [card.widthAnchor constraintGreaterThanOrEqualToConstant:minW],
        [card.widthAnchor constraintLessThanOrEqualToConstant:maxW],

        [card.leadingAnchor constraintGreaterThanOrEqualToAnchor:vc.view.leadingAnchor constant:mCardHMargin],
        [card.trailingAnchor constraintLessThanOrEqualToAnchor:vc.view.trailingAnchor constant:-mCardHMargin],
    ]];

    // ===== content =====
    UIStackView *contentStack = [UIStackView new];
    contentStack.axis = UILayoutConstraintAxisVertical;
    contentStack.spacing = mTitleMsgGap;
    contentStack.layoutMarginsRelativeArrangement = YES;
    contentStack.layoutMargins = UIEdgeInsetsMake(20.0 * scale, 16.0 * scale, 0, 16.0 * scale);
    contentStack.translatesAutoresizingMaskIntoConstraints = NO;
    [mask addSubview:contentStack];

    [NSLayoutConstraint activateConstraints:@[
        [contentStack.topAnchor constraintEqualToAnchor:mask.topAnchor],
        [contentStack.leadingAnchor constraintEqualToAnchor:mask.leadingAnchor],
        [contentStack.trailingAnchor constraintEqualToAnchor:mask.trailingAnchor],
    ]];

    if (title.length) {
        UILabel *titleLabel = [UILabel new];
        titleLabel.font = [UIFont boldSystemFontOfSize:17.0 * scale];
        titleLabel.textAlignment = NSTextAlignmentCenter;
        titleLabel.textColor = MoniteLabelColor();
        titleLabel.numberOfLines = 0;
        titleLabel.text = title ?: @"";
        [contentStack addArrangedSubview:titleLabel];
    }

    if (message.length) {
        UILabel *msgLabel = [UILabel new];
        msgLabel.font = [UIFont systemFontOfSize:13.0 * scale];
        msgLabel.textAlignment = NSTextAlignmentCenter;
        msgLabel.textColor = MoniteSecondaryLabelColor();
        msgLabel.numberOfLines = 0;
        msgLabel.text = message ?: @"";
        [contentStack addArrangedSubview:msgLabel];
    }

    // Espaço antes dos botões (apenas se houver botões)
    if (hasButton) {
        UIView *spacerTopButtons = [UIView new];
        spacerTopButtons.translatesAutoresizingMaskIntoConstraints = NO;
        [[spacerTopButtons.heightAnchor constraintEqualToConstant:mButtonsGap] setActive:YES];
        [contentStack addArrangedSubview:spacerTopButtons];
    } else {
        // Padding inferior quando não há botão
        UIView *bottomPad = [UIView new];
        bottomPad.translatesAutoresizingMaskIntoConstraints = NO;
        [[bottomPad.heightAnchor constraintEqualToConstant:16.0 * scale] setActive:YES];
        [contentStack addArrangedSubview:bottomPad];
    }

    // ===== buttons =====
    UIView *buttonsWrap = nil;
    UIButton *btn = nil;

    if (hasButton) {
        buttonsWrap = [UIView new];
        buttonsWrap.translatesAutoresizingMaskIntoConstraints = NO;
        buttonsWrap.layoutMargins = UIEdgeInsetsMake(0, 16.0 * scale, 16.0 * scale, 16.0 * scale);
        buttonsWrap.preservesSuperviewLayoutMargins = YES;
        [mask addSubview:buttonsWrap];

        [NSLayoutConstraint activateConstraints:@[
            [buttonsWrap.topAnchor constraintEqualToAnchor:contentStack.bottomAnchor],
            [buttonsWrap.leadingAnchor constraintEqualToAnchor:mask.leadingAnchor],
            [buttonsWrap.trailingAnchor constraintEqualToAnchor:mask.trailingAnchor],
            [buttonsWrap.bottomAnchor constraintEqualToAnchor:mask.bottomAnchor],
        ]];

        btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.translatesAutoresizingMaskIntoConstraints = NO;
        [btn.heightAnchor constraintEqualToConstant:44.0].active = YES;

        NSString *bt = (buttonTitle.length ? buttonTitle : OBFNS("OK"));
        [btn setTitle:bt forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightRegular];
        btn.titleLabel.adjustsFontSizeToFitWidth = YES;
        btn.titleLabel.minimumScaleFactor = 0.85;
        btn.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;

        btn.layer.cornerRadius = 22.0;
        if (@available(iOS 13.0, *)) btn.layer.cornerCurve = kCACornerCurveContinuous;
        btn.layer.masksToBounds = YES;
        btn.backgroundColor = UIColor.systemBlueColor;
        [btn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        btn.contentEdgeInsets = UIEdgeInsetsMake(0, 18, 0, 18);

        [buttonsWrap addSubview:btn];
        [NSLayoutConstraint activateConstraints:@[
            [btn.topAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.topAnchor],
            [btn.bottomAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.bottomAnchor],
            [btn.leadingAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.leadingAnchor],
            [btn.trailingAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.trailingAnchor],
        ]];
    } else {
        // quando não há botão, contentStack encosta no bottom do card
        [NSLayoutConstraint activateConstraints:@[
            [contentStack.bottomAnchor constraintEqualToAnchor:mask.bottomAnchor],
        ]];
    }

    // ===== dismiss only via OK (se existir) =====
    __weak UIViewController *wvc = vc;
    __block BOOL isDismissing = NO;

    if (hasButton && btn) {
        id btnTarget = makeTarget(^(__unused id sender){
            __strong UIViewController *svc = wvc;
            if (!svc || isDismissing) return;
            isDismissing = YES;

            [UIView animateWithDuration:0.18
                                  delay:0
                                options:UIViewAnimationOptionCurveEaseIn
                             animations:^{
                dimming.alpha = 0.0;
                card.alpha = 0.0;
                card.transform = CGAffineTransformMakeScale(0.96, 0.96);
            } completion:^(__unused BOOL finished) {
                [svc dismissViewControllerAnimated:NO completion:^{
                    if (onTap) onTap();
                }];
            }];
        });
        [retainedTargets addObject:btnTarget];
        [btn addTarget:btnTarget action:RTInvokeSel forControlEvents:UIControlEventTouchUpInside];
    }

    // ===== present =====
    while (presenter.presentedViewController) presenter = presenter.presentedViewController;

    dimming.alpha = 0.0;
    card.alpha = 0.0;
    card.transform = CGAffineTransformMakeScale(1.06, 1.06);

    [presenter presentViewController:vc animated:NO completion:^{
        if (@available(iOS 13.0, *)) {
            if (vc.presentationController) {
                vc.presentationController.delegate = (id<UIAdaptivePresentationControllerDelegate>)noDismissDel;
            }
        }

        [vc.view layoutIfNeeded];
        [UIView animateWithDuration:0.24
                              delay:0
             usingSpringWithDamping:0.88
              initialSpringVelocity:0
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            dimming.alpha = 1.0;
            card.alpha = 1.0;
            card.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];

    return vc;
}

static UIViewController *ShowMoniteMessageRuntimeOnPresenter(UIViewController *presenter,
                                                             NSString *title,
                                                             NSString *message,
                                                             NSString *buttonTitle,
                                                             void (^onTap)(void))
{
    if (!presenter) return nil;

    // ===== runtime target trampoline =====
    static Class RTTargetCls = Nil;
    static SEL   RTInvokeSel = NULL;
    static char  kRTBlockKey;

    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        RTTargetCls = objc_getClass("MoniteRTTarget2");
        if (!RTTargetCls) {
            RTTargetCls = objc_allocateClassPair([NSObject class], "MoniteRTTarget2", 0);
            RTInvokeSel = sel_registerName("invoke:");

            IMP invokeIMP = imp_implementationWithBlock(^void(id selfObj, id sender){
                void (^blk)(id) = objc_getAssociatedObject(selfObj, &kRTBlockKey);
                if (blk) blk(sender);
            });

            class_addMethod(RTTargetCls, RTInvokeSel, invokeIMP, "v@:@");
            objc_registerClassPair(RTTargetCls);
        } else {
            RTInvokeSel = sel_registerName("invoke:");
        }
    });

    id (^makeTarget)(void (^block)(id sender)) = ^id(void (^block)(id)){
        id t = [RTTargetCls new];
        objc_setAssociatedObject(t, &kRTBlockKey, block, OBJC_ASSOCIATION_COPY_NONATOMIC);
        return t;
    };

    // ===== VC overlay =====
    UIViewController *vc = [UIViewController new];
    vc.modalPresentationStyle = UIModalPresentationOverFullScreen;
    vc.view.backgroundColor = UIColor.clearColor;

    // BLOQUEAR dismiss (swipe / interactive)
    if (@available(iOS 13.0, *)) {
        vc.modalInPresentation = YES;
    }

    // Delegate anti-dismiss (hardening; set after present também)
    static Class RTNoDismissCls = Nil;
    static char  kNoDismissKey;
    static dispatch_once_t onceNoDismiss;
    dispatch_once(&onceNoDismiss, ^{
        RTNoDismissCls = objc_getClass("MoniteRTNoDismissDel");
        if (!RTNoDismissCls) {
            RTNoDismissCls = objc_allocateClassPair([NSObject class], "MoniteRTNoDismissDel", 0);

            SEL shouldDismissSEL = sel_registerName("presentationControllerShouldDismiss:");
            IMP shouldDismissIMP = imp_implementationWithBlock(^BOOL(id _self, UIPresentationController *pc){
                return NO;
            });
            class_addMethod(RTNoDismissCls, shouldDismissSEL, shouldDismissIMP, "B@:@");

            SEL didAttemptSEL = sel_registerName("presentationControllerDidAttemptToDismiss:");
            IMP didAttemptIMP = imp_implementationWithBlock(^void(id _self, UIPresentationController *pc){
                (void)pc;
            });
            class_addMethod(RTNoDismissCls, didAttemptSEL, didAttemptIMP, "v@:@");

            objc_registerClassPair(RTNoDismissCls);
        }
    });

    id noDismissDel = [RTNoDismissCls new];
    objc_setAssociatedObject(vc, &kNoDismissKey, noDismissDel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    // retain targets
    static char kTargetsKey;
    NSMutableArray *retainedTargets = [NSMutableArray new];
    objc_setAssociatedObject(vc, &kTargetsKey, retainedTargets, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    // ===== scale =====
    CGFloat wMin  = MIN(UIScreen.mainScreen.bounds.size.width, UIScreen.mainScreen.bounds.size.height);
    CGFloat scale = wMin / 375.0;
    scale = MAX(0.90, MIN(1.12, scale));

    CGFloat px           = 1.0 / UIScreen.mainScreen.scale;
    CGFloat mCardCorner  = round(28.0 * scale);

    // Mantém os teus valores “base”, mas agora:
    // - MIN = igual ao login (Enter your key) -> ~300 (ou menos se o ecrã for menor)
    // - MAX = a MIN antiga (~320*scale)
    CGFloat mCardPrefW   = 372.0 * scale;
    CGFloat mCardHMargin = 18.0  * scale;

    CGFloat mTitleMsgGap = 6.0   * scale;
    CGFloat mButtonsGap  = 10.0  * scale;

    BOOL isDark = NO;
    if ([vc.traitCollection respondsToSelector:@selector(userInterfaceStyle)]) {
        isDark = (vc.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
    }

    UIColor *strokeLight = [UIColor colorWithWhite:1.0 alpha:0.55];
    UIColor *strokeDark  = [UIColor colorWithWhite:1.0 alpha:0.22];

    // ===== dimming (NÃO fecha) =====
    UIControl *dimming = [UIControl new];
    dimming.translatesAutoresizingMaskIntoConstraints = NO;
    dimming.backgroundColor = [UIColor colorWithWhite:0 alpha:0.33];
    dimming.userInteractionEnabled = YES; // bloqueia toque “atravessar”
    [vc.view addSubview:dimming];

    [NSLayoutConstraint activateConstraints:@[
        [dimming.topAnchor constraintEqualToAnchor:vc.view.topAnchor],
        [dimming.bottomAnchor constraintEqualToAnchor:vc.view.bottomAnchor],
        [dimming.leadingAnchor constraintEqualToAnchor:vc.view.leadingAnchor],
        [dimming.trailingAnchor constraintEqualToAnchor:vc.view.trailingAnchor],
    ]];

    // ===== card + blur =====
    UIView *card = [UIView new];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = UIColor.clearColor;
    card.layer.cornerRadius = mCardCorner;
    card.layer.shadowColor = UIColor.blackColor.CGColor;
    card.layer.shadowOpacity = 0.12;
    card.layer.shadowRadius  = 30.0;
    card.layer.shadowOffset  = CGSizeZero;
    card.layer.masksToBounds = NO;
    [vc.view addSubview:card];

    UIView *mask = [UIView new];
    mask.translatesAutoresizingMaskIntoConstraints = NO;
    mask.backgroundColor = UIColor.clearColor;
    mask.layer.cornerRadius = mCardCorner;
    mask.layer.masksToBounds = YES;
    mask.layer.borderWidth = px;
    mask.layer.borderColor = (isDark ? strokeDark.CGColor : strokeLight.CGColor);
    [card addSubview:mask];

    [NSLayoutConstraint activateConstraints:@[
        [mask.topAnchor constraintEqualToAnchor:card.topAnchor],
        [mask.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
        [mask.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [mask.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
    ]];

    UIBlurEffect *effect = nil;
    if (@available(iOS 13.0, *)) {
        effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
    } else {
        effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleLight];
    }

    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:effect];
    blur.translatesAutoresizingMaskIntoConstraints = NO;
    blur.layer.cornerRadius = mCardCorner;
    blur.layer.masksToBounds = YES;
    [mask addSubview:blur];

    [NSLayoutConstraint activateConstraints:@[
        [blur.topAnchor constraintEqualToAnchor:mask.topAnchor],
        [blur.bottomAnchor constraintEqualToAnchor:mask.bottomAnchor],
        [blur.leadingAnchor constraintEqualToAnchor:mask.leadingAnchor],
        [blur.trailingAnchor constraintEqualToAnchor:mask.trailingAnchor],
    ]];

    // ===== width rules (MIN = login, MAX = min antiga) =====
    CGFloat screenW = UIScreen.mainScreen.bounds.size.width;
    CGFloat availW  = screenW - (mCardHMargin * 2.0);

    CGFloat minUsable = MIN(availW, mCardPrefW);
    CGFloat minW = MIN(300.0, minUsable);               // igual ao “Enter your key”
    CGFloat maxW = MIN((320.0 * scale), availW);        // a MIN antiga vira MAX
    if (maxW < minW) maxW = minW;

    NSLayoutConstraint *prefW = [card.widthAnchor constraintEqualToConstant:maxW];
    prefW.priority = UILayoutPriorityDefaultLow; // guia, mas deixa encolher até minW

    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:vc.view.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:vc.view.centerYAnchor],

        prefW,
        [card.widthAnchor constraintGreaterThanOrEqualToConstant:minW],
        [card.widthAnchor constraintLessThanOrEqualToConstant:maxW],

        [card.leadingAnchor constraintGreaterThanOrEqualToAnchor:vc.view.leadingAnchor constant:mCardHMargin],
        [card.trailingAnchor constraintLessThanOrEqualToAnchor:vc.view.trailingAnchor constant:-mCardHMargin],
    ]];

    // ===== content =====
    UIStackView *contentStack = [UIStackView new];
    contentStack.axis = UILayoutConstraintAxisVertical;
    contentStack.spacing = mTitleMsgGap;
    contentStack.layoutMarginsRelativeArrangement = YES;
    contentStack.layoutMargins = UIEdgeInsetsMake(20.0 * scale, 16.0 * scale, 0, 16.0 * scale);
    contentStack.translatesAutoresizingMaskIntoConstraints = NO;
    [mask addSubview:contentStack];

    [NSLayoutConstraint activateConstraints:@[
        [contentStack.topAnchor constraintEqualToAnchor:mask.topAnchor],
        [contentStack.leadingAnchor constraintEqualToAnchor:mask.leadingAnchor],
        [contentStack.trailingAnchor constraintEqualToAnchor:mask.trailingAnchor],
    ]];

    if (title.length) {
        UILabel *titleLabel = [UILabel new];
        titleLabel.font = [UIFont boldSystemFontOfSize:17.0 * scale];
        titleLabel.textAlignment = NSTextAlignmentCenter;
        titleLabel.textColor = MoniteLabelColor();
        titleLabel.numberOfLines = 0;
        titleLabel.text = title ?: @"";
        [contentStack addArrangedSubview:titleLabel];
    }

    if (message.length) {
        UILabel *msgLabel = [UILabel new];
        msgLabel.font = [UIFont systemFontOfSize:13.0 * scale];
        msgLabel.textAlignment = NSTextAlignmentCenter;
        msgLabel.textColor = MoniteSecondaryLabelColor();
        msgLabel.numberOfLines = 0;
        msgLabel.text = message ?: @"";
        [contentStack addArrangedSubview:msgLabel];
    }

    UIView *spacerTopButtons = [UIView new];
    spacerTopButtons.translatesAutoresizingMaskIntoConstraints = NO;
    [[spacerTopButtons.heightAnchor constraintEqualToConstant:mButtonsGap] setActive:YES];
    [contentStack addArrangedSubview:spacerTopButtons];

    // ===== buttons (BOTTOM padding = LEFT/RIGHT padding) =====
    UIView *buttonsWrap = [UIView new];
    buttonsWrap.translatesAutoresizingMaskIntoConstraints = NO;
    buttonsWrap.layoutMargins = UIEdgeInsetsMake(0, 16.0 * scale, 16.0 * scale, 16.0 * scale);
    buttonsWrap.preservesSuperviewLayoutMargins = YES;
    [mask addSubview:buttonsWrap];

    [NSLayoutConstraint activateConstraints:@[
        [buttonsWrap.topAnchor constraintEqualToAnchor:contentStack.bottomAnchor],
        [buttonsWrap.leadingAnchor constraintEqualToAnchor:mask.leadingAnchor],
        [buttonsWrap.trailingAnchor constraintEqualToAnchor:mask.trailingAnchor],
        [buttonsWrap.bottomAnchor constraintEqualToAnchor:mask.bottomAnchor],
    ]];

    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.translatesAutoresizingMaskIntoConstraints = NO;
    [btn.heightAnchor constraintEqualToConstant:44.0].active = YES;

    NSString *bt = (buttonTitle.length ? buttonTitle : OBFNS("OK"));
    [btn setTitle:bt forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightRegular];
    btn.titleLabel.adjustsFontSizeToFitWidth = YES;
    btn.titleLabel.minimumScaleFactor = 0.85;
    btn.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;

    btn.layer.cornerRadius = 22.0;
    if (@available(iOS 13.0, *)) btn.layer.cornerCurve = kCACornerCurveContinuous;
    btn.layer.masksToBounds = YES;
    btn.backgroundColor = UIColor.systemBlueColor;
    [btn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    btn.contentEdgeInsets = UIEdgeInsetsMake(0, 18, 0, 18);

    [buttonsWrap addSubview:btn];
    [NSLayoutConstraint activateConstraints:@[
        [btn.topAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.topAnchor],
        [btn.bottomAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.bottomAnchor],
        [btn.leadingAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.leadingAnchor],
        [btn.trailingAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.trailingAnchor],
    ]];

    // ===== dismiss only via OK =====
    __weak UIViewController *wvc = vc;
    __block BOOL isDismissing = NO;

    id btnTarget = makeTarget(^(__unused id sender){
        __strong UIViewController *svc = wvc;
        if (!svc || isDismissing) return;
        isDismissing = YES;

        [UIView animateWithDuration:0.18
                              delay:0
                            options:UIViewAnimationOptionCurveEaseIn
                         animations:^{
            dimming.alpha = 0.0;
            card.alpha = 0.0;
            card.transform = CGAffineTransformMakeScale(0.96, 0.96);
        } completion:^(__unused BOOL finished) {
            [svc dismissViewControllerAnimated:NO completion:^{
                if (onTap) onTap();
            }];
        }];
    });
    [retainedTargets addObject:btnTarget];
    [btn addTarget:btnTarget action:RTInvokeSel forControlEvents:UIControlEventTouchUpInside];

    // ===== present (sempre no top do presenter) =====
    while (presenter.presentedViewController) presenter = presenter.presentedViewController;

    dimming.alpha = 0.0;
    card.alpha = 0.0;
    card.transform = CGAffineTransformMakeScale(1.06, 1.06);

    [presenter presentViewController:vc animated:NO completion:^{
        if (@available(iOS 13.0, *)) {
            if (vc.presentationController) {
                vc.presentationController.delegate = (id<UIAdaptivePresentationControllerDelegate>)noDismissDel;
            }
        }

        [vc.view layoutIfNeeded];
        [UIView animateWithDuration:0.24
                              delay:0
             usingSpringWithDamping:0.88
              initialSpringVelocity:0
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            dimming.alpha = 1.0;
            card.alpha = 1.0;
            card.transform = CGAffineTransformIdentity;
        } completion:nil];
    }];

    return vc;
}

static void ShowMoniteMessageRuntime(NSString *title,
                                    NSString *message,
                                    NSString *buttonTitle,
                                    void (^onTap)(void))
{
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *w = MonitePrimaryWindow();
        UIViewController *p = MoniteTopVCInWindow(w);
        if (!p) return;
        ShowMoniteMessageRuntimeOnPresenter(p, title, message, buttonTitle, onTap);
    });
}

static void ShowErrorAlert(NSString *title, NSString *message) {
    dispatch_async(dispatch_get_main_queue(), ^{
        DismissPersistentKeyAlert();

        ShowMoniteMessageRuntime(title ?: OBFNS("Error"),
                                 message ?: OBFNS("Unknown error."),
                                 OBFNS("OK"),
                                 ^{
            if (gLoginRetryAfterError) {
                void (^blk)(void) = gLoginRetryAfterError;
                gLoginRetryAfterError = nil;
                blk();
            }
        });
    });
}


static volatile BOOL s_fatalAlertShown = NO;

static inline void monite_kill_after_random_delay(int minSec, int maxSec, BOOL cleanExit) {
    if (minSec < 0) minSec = 0;
    if (maxSec < minSec) maxSec = minSec;
    int delay = arc4random_uniform((uint32_t)(maxSec - minSec + 1)) + minSec;

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (cleanExit) {
            monite_silent_die();
        } else {
            monite_silent_die(); 
        }
    });
}

static void ShowFatalAlertAndDie(NSString *title, NSString *message,
                                 int minDelaySec, int maxDelaySec,
                                 BOOL cleanExit /*YES = _exit(0), NO = monite_silent_die()*/) {
    if (s_fatalAlertShown) return;
    s_fatalAlertShown = YES;

    dispatch_async(dispatch_get_main_queue(), ^{
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                       message:message
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [ActiveWindow().rootViewController presentViewController:alert animated:YES completion:nil];
    });

    monite_kill_after_random_delay(minDelaySec, maxDelaySec, cleanExit);
}

static void ShowAlertWithOK(NSString *title, NSString *message, void (^ok)(void)) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:OBFNS("OK") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
            if (ok) ok();
        }]];
        [ActiveWindow().rootViewController presentViewController:alert animated:YES completion:nil];
    });
}

static inline void ConfigureKeyTextField(UITextField *tf) {
    tf.keyboardType = UIKeyboardTypeASCIICapable;
    tf.secureTextEntry = NO;
    tf.textContentType = UITextContentTypeOneTimeCode;
    tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
    tf.autocorrectionType = UITextAutocorrectionTypeNo;
    if ([tf respondsToSelector:@selector(setSpellCheckingType:)]) {
        tf.spellCheckingType = UITextSpellCheckingTypeNo;
    }
    if (@available(iOS 11.0, *)) {
        tf.smartQuotesType = UITextSmartQuotesTypeNo;
        tf.smartDashesType = UITextSmartDashesTypeNo;
        tf.smartInsertDeleteType = UITextSmartInsertDeleteTypeNo;
    }
    tf.enablesReturnKeyAutomatically = YES;
    tf.clearButtonMode = UITextFieldViewModeNever;
    tf.inputView = nil;
    tf.inputAccessoryView = nil;

    UITextInputAssistantItem *assistant = tf.inputAssistantItem;
    assistant.leadingBarButtonGroups = @[];
    assistant.trailingBarButtonGroups = @[];

for (UIGestureRecognizer *gr in tf.gestureRecognizers) {
    if ([gr isKindOfClass:[UILongPressGestureRecognizer class]]) gr.enabled = YES;
}
}

static void ShowPromptMoniteRuntime(NSString *title,
                                   NSString *message,
                                   NSString *placeholder,
                                   NSString *okTitle,
                                   void (^ok)(NSString *text))
{
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *w = MonitePrimaryWindow();
        UIViewController *presenter = MoniteTopVCInWindow(w);
        if (!presenter) return;
        while (presenter.presentedViewController) presenter = presenter.presentedViewController;

        CGFloat px = 1.0 / UIScreen.mainScreen.scale;

        static Class RTTargetCls = Nil;
        static SEL   RTInvokeSel = NULL;
        static char  kRTBlockKey;

        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            RTTargetCls = objc_getClass("MoniteRTTarget");
            if (!RTTargetCls) {
                RTTargetCls = objc_allocateClassPair([NSObject class], "MoniteRTTarget", 0);
                RTInvokeSel = sel_registerName("invoke:");
                IMP invokeIMP = imp_implementationWithBlock(^void(id selfObj, id sender){
                    void (^blk)(id) = objc_getAssociatedObject(selfObj, &kRTBlockKey);
                    if (blk) blk(sender);
                });
                class_addMethod(RTTargetCls, RTInvokeSel, invokeIMP, "v@:@");
                objc_registerClassPair(RTTargetCls);
            } else {
                RTInvokeSel = sel_registerName("invoke:");
            }
        });

        id (^makeTarget)(void (^block)(id sender)) = ^id(void (^block)(id)){
            id t = [RTTargetCls new];
            objc_setAssociatedObject(t, &kRTBlockKey, block, OBJC_ASSOCIATION_COPY_NONATOMIC);
            return t;
        };

        static Class RTNoDismissCls = Nil;
        static char  kNoDismissKey;

        static dispatch_once_t onceNoDismiss;
        dispatch_once(&onceNoDismiss, ^{
            RTNoDismissCls = objc_getClass("MoniteRTNoDismissDel_Prompt");
            if (!RTNoDismissCls) {
                RTNoDismissCls = objc_allocateClassPair([NSObject class], "MoniteRTNoDismissDel_Prompt", 0);

                SEL shouldDismissSEL = sel_registerName("presentationControllerShouldDismiss:");
                IMP shouldDismissIMP = imp_implementationWithBlock(^BOOL(id _self, UIPresentationController *pc){
                    (void)_self; (void)pc;
                    return NO; 
                });
                class_addMethod(RTNoDismissCls, shouldDismissSEL, shouldDismissIMP, "B@:@");

                SEL didAttemptSEL = sel_registerName("presentationControllerDidAttemptToDismiss:");
                IMP didAttemptIMP = imp_implementationWithBlock(^void(id _self, UIPresentationController *pc){
                    (void)_self; (void)pc;
                });
                class_addMethod(RTNoDismissCls, didAttemptSEL, didAttemptIMP, "v@:@");

                objc_registerClassPair(RTNoDismissCls);
            }
        });

UIViewController *vc = [MoniteOverlayVCClass() new];
vc.modalPresentationStyle = UIModalPresentationOverFullScreen;
vc.view.backgroundColor = UIColor.clearColor;

UIInterfaceOrientationMask mask = UIInterfaceOrientationMaskAll;
@try { mask = presenter.supportedInterfaceOrientations; } @catch (__unused id e) {}

UIInterfaceOrientation pref = UIInterfaceOrientationUnknown;
if (@available(iOS 13.0, *)) {
    UIWindow *pw = presenter.view.window;
    if (pw.windowScene) pref = pw.windowScene.interfaceOrientation;
}

MoniteOverlayVCSetOrientation(vc, mask, pref);

if (@available(iOS 13.0, *)) {
    vc.modalInPresentation = YES; // não fecha por swipe
}


        if (@available(iOS 13.0, *)) vc.modalInPresentation = YES;

        id noDismissDel = [RTNoDismissCls new];
        objc_setAssociatedObject(vc, &kNoDismissKey, noDismissDel, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        static char kTargetsKey, kTokensKey;
        NSMutableArray *retainedTargets = [NSMutableArray new];
        NSMutableArray *tokens = [NSMutableArray new];
        objc_setAssociatedObject(vc, &kTargetsKey, retainedTargets, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(vc, &kTokensKey, tokens, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        CGFloat wMin  = MIN(UIScreen.mainScreen.bounds.size.width, UIScreen.mainScreen.bounds.size.height);
        CGFloat scale = wMin / 375.0;
        scale = MAX(0.90, MIN(1.12, scale));

        CGFloat mCardCorner   = round(28.0 * scale);
        CGFloat mCardPrefW    = 372.0 * scale;
        CGFloat mCardMaxW     = 404.0 * scale;
        CGFloat mCardHMargin  = 18.0  * scale;

        CGFloat mTFHeight      = 32.0;
        CGFloat mTitleMsgGap   = 6.0   * scale;
        CGFloat mButtonsGap    = 10.0  * scale;
        CGFloat mMsgToFieldGap = 4.0   * scale;

        BOOL isDark = NO;
        if ([vc.traitCollection respondsToSelector:@selector(userInterfaceStyle)]) {
            isDark = (vc.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark);
        }

        UIColor *strokeLight = [UIColor colorWithWhite:1.0 alpha:0.55];
        UIColor *strokeDark  = [UIColor colorWithWhite:1.0 alpha:0.22];

        UIControl *dimming = [UIControl new];
        dimming.translatesAutoresizingMaskIntoConstraints = NO;
        dimming.backgroundColor = [UIColor colorWithWhite:0 alpha:0.33];
        [vc.view addSubview:dimming];

        [NSLayoutConstraint activateConstraints:@[
            [dimming.topAnchor constraintEqualToAnchor:vc.view.topAnchor],
            [dimming.bottomAnchor constraintEqualToAnchor:vc.view.bottomAnchor],
            [dimming.leadingAnchor constraintEqualToAnchor:vc.view.leadingAnchor],
            [dimming.trailingAnchor constraintEqualToAnchor:vc.view.trailingAnchor],
        ]];

        __weak UIViewController *wvc = vc;
        id tapTarget = makeTarget(^(id _){
            __strong UIViewController *svc = wvc;
            [svc.view endEditing:YES];
        });
        [retainedTargets addObject:tapTarget];
        [dimming addTarget:tapTarget action:RTInvokeSel forControlEvents:UIControlEventTouchDown];

        UIView *card = [UIView new];
        card.translatesAutoresizingMaskIntoConstraints = NO;
        card.backgroundColor = UIColor.clearColor;
        card.layer.cornerRadius = mCardCorner;
        card.layer.shadowColor = UIColor.blackColor.CGColor;
        card.layer.shadowOpacity = 0.12;
        card.layer.shadowRadius  = 30.0;
        card.layer.shadowOffset  = CGSizeZero;
        card.layer.masksToBounds = NO;
        [vc.view addSubview:card];

        UIView *maskV = [UIView new];
        maskV.translatesAutoresizingMaskIntoConstraints = NO;
        maskV.backgroundColor = UIColor.clearColor;
        maskV.layer.cornerRadius = mCardCorner;
        maskV.layer.masksToBounds = YES;
        maskV.layer.borderWidth = px;
        maskV.layer.borderColor = (isDark ? strokeDark.CGColor : strokeLight.CGColor);
        [card addSubview:maskV];

        [NSLayoutConstraint activateConstraints:@[
            [maskV.topAnchor constraintEqualToAnchor:card.topAnchor],
            [maskV.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
            [maskV.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
            [maskV.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        ]];

        UIBlurEffect *effect = nil;
        if (@available(iOS 13.0, *)) effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
        else effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleLight];

        UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:effect];
        blur.translatesAutoresizingMaskIntoConstraints = NO;
        blur.layer.cornerRadius = mCardCorner;
        blur.layer.masksToBounds = YES;
        [maskV addSubview:blur];

        [NSLayoutConstraint activateConstraints:@[
            [blur.topAnchor constraintEqualToAnchor:maskV.topAnchor],
            [blur.bottomAnchor constraintEqualToAnchor:maskV.bottomAnchor],
            [blur.leadingAnchor constraintEqualToAnchor:maskV.leadingAnchor],
            [blur.trailingAnchor constraintEqualToAnchor:maskV.trailingAnchor],
        ]];

        NSLayoutConstraint *cardCenterY = [card.centerYAnchor constraintEqualToAnchor:vc.view.centerYAnchor];

        NSLayoutConstraint *prefW = [card.widthAnchor constraintEqualToConstant:mCardPrefW];
        prefW.priority = UILayoutPriorityDefaultLow;

        [NSLayoutConstraint activateConstraints:@[
            [card.centerXAnchor constraintEqualToAnchor:vc.view.centerXAnchor],
            cardCenterY,
            prefW,
            [card.widthAnchor constraintLessThanOrEqualToConstant:mCardMaxW],
            [card.leadingAnchor constraintGreaterThanOrEqualToAnchor:vc.view.leadingAnchor constant:mCardHMargin],
            [card.trailingAnchor constraintLessThanOrEqualToAnchor:vc.view.trailingAnchor constant:-mCardHMargin],
        ]];

        CGFloat minUsable = MIN(UIScreen.mainScreen.bounds.size.width - (mCardHMargin * 2.0), mCardPrefW);
        [[card.widthAnchor constraintGreaterThanOrEqualToConstant:MIN(300.0, minUsable)] setActive:YES];

        UIStackView *contentStack = [UIStackView new];
        contentStack.axis = UILayoutConstraintAxisVertical;
        contentStack.spacing = mTitleMsgGap;
        contentStack.layoutMarginsRelativeArrangement = YES;
        contentStack.layoutMargins = UIEdgeInsetsMake(20.0 * scale, 16.0 * scale, 0, 16.0 * scale);
        contentStack.translatesAutoresizingMaskIntoConstraints = NO;
        [maskV addSubview:contentStack];

        [NSLayoutConstraint activateConstraints:@[
            [contentStack.topAnchor constraintEqualToAnchor:maskV.topAnchor],
            [contentStack.leadingAnchor constraintEqualToAnchor:maskV.leadingAnchor],
            [contentStack.trailingAnchor constraintEqualToAnchor:maskV.trailingAnchor],
        ]];

        if (title.length) {
            UILabel *titleLabel = [UILabel new];
            titleLabel.font = [UIFont boldSystemFontOfSize:17.0 * scale];
            titleLabel.textAlignment = NSTextAlignmentCenter;
            titleLabel.textColor = MoniteLabelColor();
            titleLabel.numberOfLines = 0;
            titleLabel.text = title ?: @"";
            [contentStack addArrangedSubview:titleLabel];
        }

        UILabel *msgLabel = nil;
        if (message.length) {
            msgLabel = [UILabel new];
            msgLabel.font = [UIFont systemFontOfSize:13.0 * scale];
            msgLabel.textAlignment = NSTextAlignmentCenter;
            msgLabel.textColor = MoniteSecondaryLabelColor();
            msgLabel.numberOfLines = 0;
            msgLabel.text = message ?: @"";
            [contentStack addArrangedSubview:msgLabel];

            if ([contentStack respondsToSelector:@selector(setCustomSpacing:afterView:)]) {
                [contentStack setCustomSpacing:(mMsgToFieldGap + mTitleMsgGap) afterView:msgLabel];
            }
        }

        UIStackView *textFieldsStack = [UIStackView new];
        textFieldsStack.axis = UILayoutConstraintAxisVertical;
        textFieldsStack.spacing = 8.0 * scale;
        [contentStack addArrangedSubview:textFieldsStack];

        UIView *tinyTopSpacer = [UIView new];
        tinyTopSpacer.translatesAutoresizingMaskIntoConstraints = NO;
        [[tinyTopSpacer.heightAnchor constraintEqualToConstant:(4.0 * scale)] setActive:YES];
        [textFieldsStack addArrangedSubview:tinyTopSpacer];

        UIView *wrap = [UIView new];
        wrap.translatesAutoresizingMaskIntoConstraints = NO;
        [textFieldsStack addArrangedSubview:wrap];

        UIBlurEffect *fieldEffect = nil;
        if (@available(iOS 13.0, *)) fieldEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
        else fieldEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleLight];

        UIVisualEffectView *tfBlur = [[UIVisualEffectView alloc] initWithEffect:fieldEffect];
        tfBlur.translatesAutoresizingMaskIntoConstraints = NO;
        tfBlur.userInteractionEnabled = YES;
        tfBlur.layer.cornerRadius = mTFHeight * 0.5;
        if (@available(iOS 13.0, *)) tfBlur.layer.cornerCurve = kCACornerCurveContinuous;
        tfBlur.layer.masksToBounds = YES;
        [wrap addSubview:tfBlur];

        if (@available(iOS 13.0, *)) {
            UIView *overlay = [UIView new];
            overlay.translatesAutoresizingMaskIntoConstraints = NO;
            overlay.userInteractionEnabled = NO;
            overlay.backgroundColor = MoniteSystemFillColor();
            overlay.alpha = isDark ? 0.10 : 0.06;
            [tfBlur.contentView addSubview:overlay];
            [NSLayoutConstraint activateConstraints:@[
                [overlay.topAnchor constraintEqualToAnchor:tfBlur.contentView.topAnchor],
                [overlay.bottomAnchor constraintEqualToAnchor:tfBlur.contentView.bottomAnchor],
                [overlay.leadingAnchor constraintEqualToAnchor:tfBlur.contentView.leadingAnchor],
                [overlay.trailingAnchor constraintEqualToAnchor:tfBlur.contentView.trailingAnchor],
            ]];
        }

        UIView *tfStroke = [UIView new];
        tfStroke.userInteractionEnabled = NO;
        tfStroke.translatesAutoresizingMaskIntoConstraints = NO;
        tfStroke.layer.cornerRadius = mTFHeight * 0.5;
        if (@available(iOS 13.0, *)) tfStroke.layer.cornerCurve = kCACornerCurveContinuous;
        tfStroke.layer.masksToBounds = YES;
        tfStroke.layer.borderWidth = px;
        tfStroke.layer.borderColor = MoniteSeparatorColor().CGColor;
        [wrap addSubview:tfStroke];

        UITextField *tf = [UITextField new];
        ConfigureKeyTextField(tf);
        tf.translatesAutoresizingMaskIntoConstraints = NO;
        tf.backgroundColor = UIColor.clearColor;
        tf.textColor = MoniteLabelColor();
        tf.font = [UIFont systemFontOfSize:15.0];
        tf.borderStyle = UITextBorderStyleNone;
        tf.contentVerticalAlignment = UIControlContentVerticalAlignmentCenter;

        NSString *ph = (placeholder.length ? placeholder : @"Key");
        tf.attributedPlaceholder = [[NSAttributedString alloc] initWithString:ph
                                                                   attributes:@{
            NSForegroundColorAttributeName: MoniteSecondaryLabelColor(),
            NSBaselineOffsetAttributeName: @(1.0)
        }];

        UIView *leftPad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12.0, 1.0)];
        tf.leftView = leftPad;
        tf.leftViewMode = UITextFieldViewModeAlways;

        // right X
        CGFloat fieldH = mTFHeight;
        UIView *rightWrap = [[UIView alloc] initWithFrame:CGRectMake(0, 0, fieldH, fieldH)];
        rightWrap.userInteractionEnabled = YES;

        UIButton *clearBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        UIImage *xImg = nil;
        if (@available(iOS 13.0, *)) xImg = [UIImage systemImageNamed:@"xmark.circle.fill"];
        if (xImg) [clearBtn setImage:xImg forState:UIControlStateNormal];
        clearBtn.tintColor = MoniteSecondaryLabelColor();
        clearBtn.adjustsImageWhenHighlighted = YES;

        CGFloat xSide = floor(fieldH * 0.68);
        clearBtn.frame = CGRectMake(0, 0, xSide, xSide);
        clearBtn.center = CGPointMake(CGRectGetMidX(rightWrap.bounds), CGRectGetMidY(rightWrap.bounds));
        clearBtn.autoresizingMask = (UIViewAutoresizingFlexibleLeftMargin |
                                    UIViewAutoresizingFlexibleRightMargin |
                                    UIViewAutoresizingFlexibleTopMargin |
                                    UIViewAutoresizingFlexibleBottomMargin);
        clearBtn.alpha = 0.0;

        [rightWrap addSubview:clearBtn];
        tf.rightView = rightWrap;
        tf.rightViewMode = UITextFieldViewModeAlways;
        tf.clearButtonMode = UITextFieldViewModeNever;

        tf.tintColor = UIColor.systemBlueColor;
        tf.keyboardType = UIKeyboardTypeASCIICapable;
        tf.returnKeyType = UIReturnKeyDone;
        tf.autocorrectionType = UITextAutocorrectionTypeNo;
        if ([tf respondsToSelector:@selector(setSpellCheckingType:)]) tf.spellCheckingType = UITextSpellCheckingTypeNo;
        if (@available(iOS 11.0, *)) {
            tf.smartDashesType = UITextSmartDashesTypeNo;
            tf.smartQuotesType = UITextSmartQuotesTypeNo;
            tf.smartInsertDeleteType = UITextSmartInsertDeleteTypeNo;
        }
        tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
        tf.enablesReturnKeyAutomatically = YES;
        tf.inputAssistantItem.leadingBarButtonGroups = @[];
        tf.inputAssistantItem.trailingBarButtonGroups = @[];
        tf.inputView = nil;
        tf.inputAccessoryView = nil;

for (UIGestureRecognizer *gr in tf.gestureRecognizers) {
    if ([gr isKindOfClass:[UILongPressGestureRecognizer class]]) gr.enabled = YES;
}

        CGFloat inset = 8.0 * scale;
        [NSLayoutConstraint activateConstraints:@[
            [tfBlur.topAnchor constraintEqualToAnchor:wrap.topAnchor],
            [tfBlur.bottomAnchor constraintEqualToAnchor:wrap.bottomAnchor],
            [tfBlur.leadingAnchor constraintEqualToAnchor:wrap.leadingAnchor constant:inset],
            [tfBlur.trailingAnchor constraintEqualToAnchor:wrap.trailingAnchor constant:-inset],
            [tfBlur.heightAnchor constraintEqualToConstant:mTFHeight],

            [tfStroke.topAnchor constraintEqualToAnchor:tfBlur.topAnchor],
            [tfStroke.bottomAnchor constraintEqualToAnchor:tfBlur.bottomAnchor],
            [tfStroke.leadingAnchor constraintEqualToAnchor:tfBlur.leadingAnchor],
            [tfStroke.trailingAnchor constraintEqualToAnchor:tfBlur.trailingAnchor],
        ]];

        [tfBlur.contentView addSubview:tf];
        [NSLayoutConstraint activateConstraints:@[
            [tf.topAnchor constraintEqualToAnchor:tfBlur.contentView.topAnchor],
            [tf.bottomAnchor constraintEqualToAnchor:tfBlur.contentView.bottomAnchor],
            [tf.leadingAnchor constraintEqualToAnchor:tfBlur.contentView.leadingAnchor],
            [tf.trailingAnchor constraintEqualToAnchor:tfBlur.contentView.trailingAnchor],
        ]];

        UIView *spacerTopButtons = [UIView new];
        spacerTopButtons.translatesAutoresizingMaskIntoConstraints = NO;
        [[spacerTopButtons.heightAnchor constraintEqualToConstant:mButtonsGap] setActive:YES];
        [contentStack addArrangedSubview:spacerTopButtons];

        UIView *buttonsWrap = [UIView new];
        buttonsWrap.translatesAutoresizingMaskIntoConstraints = NO;
        buttonsWrap.layoutMargins = UIEdgeInsetsMake(0, 16.0 * scale, 16.0 * scale, 16.0 * scale);
        buttonsWrap.preservesSuperviewLayoutMargins = YES;
        [maskV addSubview:buttonsWrap];

        [NSLayoutConstraint activateConstraints:@[
            [buttonsWrap.topAnchor constraintEqualToAnchor:contentStack.bottomAnchor],
            [buttonsWrap.leadingAnchor constraintEqualToAnchor:maskV.leadingAnchor],
            [buttonsWrap.trailingAnchor constraintEqualToAnchor:maskV.trailingAnchor],
            [buttonsWrap.bottomAnchor constraintEqualToAnchor:maskV.bottomAnchor],
        ]];

        UIButton *loginBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        loginBtn.translatesAutoresizingMaskIntoConstraints = NO;
        [loginBtn.heightAnchor constraintEqualToConstant:44.0].active = YES;

        NSString *btnTitle = (okTitle.length ? okTitle : @"Login");
        [loginBtn setTitle:btnTitle forState:UIControlStateNormal];
        loginBtn.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightRegular];
        loginBtn.titleLabel.adjustsFontSizeToFitWidth = YES;
        loginBtn.titleLabel.minimumScaleFactor = 0.85;
        loginBtn.titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;

        loginBtn.layer.cornerRadius = 22.0;
        if (@available(iOS 13.0, *)) loginBtn.layer.cornerCurve = kCACornerCurveContinuous;
        loginBtn.layer.masksToBounds = YES;
        loginBtn.layer.allowsEdgeAntialiasing = YES;
        loginBtn.contentEdgeInsets = UIEdgeInsetsMake(0, 18, 0, 18);

        loginBtn.backgroundColor = UIColor.systemBlueColor;
        [loginBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];

        loginBtn.enabled = NO;
        loginBtn.alpha = 0.5;

        [buttonsWrap addSubview:loginBtn];
        [NSLayoutConstraint activateConstraints:@[
            [loginBtn.topAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.topAnchor],
            [loginBtn.bottomAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.bottomAnchor],
            [loginBtn.leadingAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.leadingAnchor],
            [loginBtn.trailingAnchor constraintEqualToAnchor:buttonsWrap.layoutMarginsGuide.trailingAnchor],
        ]];

        void (^updateUI)(void) = ^{
            BOOL hasText = (tf.text.length > 0);

            if (hasText && clearBtn.alpha < 1.0) {
                clearBtn.transform = CGAffineTransformMakeScale(0.85, 0.85);
                [UIView animateWithDuration:0.16 animations:^{
                    clearBtn.alpha = 1.0;
                    clearBtn.transform = CGAffineTransformIdentity;
                }];
            } else if (!hasText && clearBtn.alpha > 0.0) {
                [UIView animateWithDuration:0.16 animations:^{
                    clearBtn.alpha = 0.0;
                    clearBtn.transform = CGAffineTransformMakeScale(0.85, 0.85);
                } completion:^(__unused BOOL finished) {
                    clearBtn.transform = CGAffineTransformIdentity;
                }];
            }

            loginBtn.enabled = hasText;
            loginBtn.alpha   = hasText ? 1.0 : 0.5;
        };

        id editTarget = makeTarget(^(__unused id sender){ updateUI(); });
        [retainedTargets addObject:editTarget];
        [tf addTarget:editTarget action:RTInvokeSel forControlEvents:UIControlEventEditingChanged];

        id clearTarget = makeTarget(^(__unused id sender){
            tf.text = @"";
            [tf sendActionsForControlEvents:UIControlEventEditingChanged];
            [tf becomeFirstResponder];
        });
        [retainedTargets addObject:clearTarget];
        [clearBtn addTarget:clearTarget action:RTInvokeSel forControlEvents:UIControlEventTouchUpInside];

        // ===== dismiss only via Login =====
        __block BOOL isDismissing = NO;

        void (^cleanupTokens)(void) = ^{
            for (id tok in tokens) {
                @try { [NSNotificationCenter.defaultCenter removeObserver:tok]; } @catch (__unused id e) {}
            }
            [tokens removeAllObjects];
        };

        void (^dismissWithTextAndCallback)(NSString *) = ^(NSString *text){
            __strong UIViewController *svc = wvc;
            if (!svc || isDismissing) return;
            isDismissing = YES;

            [svc.view endEditing:YES];

            [UIView animateWithDuration:0.18
                                  delay:0
                                options:UIViewAnimationOptionCurveEaseIn
                             animations:^{
                dimming.alpha = 0.0;
                card.alpha = 0.0;
                card.transform = CGAffineTransformMakeScale(0.96, 0.96);
            } completion:^(__unused BOOL finished) {
                cleanupTokens();
                [svc dismissViewControllerAnimated:NO completion:^{
                    if (ok) ok(text ?: @"");
                }];
            }];
        };

        id loginTarget = makeTarget(^(__unused id sender){
            dismissWithTextAndCallback(tf.text ?: @"");
        });
        [retainedTargets addObject:loginTarget];
        [loginBtn addTarget:loginTarget action:RTInvokeSel forControlEvents:UIControlEventTouchUpInside];

        id returnTarget = makeTarget(^(__unused id sender){
            if (loginBtn.enabled) dismissWithTextAndCallback(tf.text ?: @"");
        });
        [retainedTargets addObject:returnTarget];
        [tf addTarget:returnTarget action:RTInvokeSel forControlEvents:UIControlEventEditingDidEndOnExit];

        void (^applyKB)(NSNotification *n) = ^(NSNotification *n){
            __strong UIViewController *svc = wvc;
            if (!svc) return;

            NSDictionary *u = n.userInfo ?: @{};
            CGRect kbEndScr = [u[UIKeyboardFrameEndUserInfoKey] CGRectValue];
            NSTimeInterval dur = [u[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
            UIViewAnimationOptions opt = ([u[UIKeyboardAnimationCurveUserInfoKey] integerValue] << 16);

            if (CGRectIsEmpty(kbEndScr)) return;

            CGRect kbEnd = [svc.view convertRect:kbEndScr fromView:nil];

            CGFloat viewH   = svc.view.bounds.size.height;
            CGFloat kbTopY  = kbEnd.origin.y;
            BOOL showing = kbTopY < (viewH - 1.0);

            if (card.bounds.size.height < 1.0) [svc.view layoutIfNeeded];

            CGFloat cardH = MAX(1.0, card.bounds.size.height);
            CGFloat safeTop = svc.view.safeAreaInsets.top;

            CGFloat pad = 18.0 * scale;
            CGFloat availableTop = safeTop + pad;
            CGFloat availableBottom = showing ? (kbTopY - pad) : (viewH - pad);

            CGFloat desiredCenter = viewH * 0.5;
            CGFloat minCenter = availableTop + (cardH * 0.5);
            CGFloat maxCenter = availableBottom - (cardH * 0.5);

            CGFloat targetCenter = desiredCenter;
            if (maxCenter < minCenter) targetCenter = minCenter;
            else targetCenter = MIN(MAX(desiredCenter, minCenter), maxCenter);

            CGFloat currentViewCenter = viewH * 0.5;
            cardCenterY.constant = targetCenter - currentViewCenter;

            if (dur <= 0.0) dur = 0.25;

            [UIView animateWithDuration:dur
                                  delay:0
                                options:opt | UIViewAnimationOptionBeginFromCurrentState
                             animations:^{ [svc.view layoutIfNeeded]; }
                             completion:nil];
        };

        id kbTok1 =
        [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardWillShowNotification
                                                       object:nil
                                                        queue:NSOperationQueue.mainQueue
                                                   usingBlock:^(NSNotification *n){ applyKB(n); }];
        [tokens addObject:kbTok1];

        id kbTok2 =
        [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardWillChangeFrameNotification
                                                       object:nil
                                                        queue:NSOperationQueue.mainQueue
                                                   usingBlock:^(NSNotification *n){ applyKB(n); }];
        [tokens addObject:kbTok2];
        id kbTok3 =
        [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardDidShowNotification
                                                       object:nil
                                                        queue:NSOperationQueue.mainQueue
                                                   usingBlock:^(NSNotification *n){ applyKB(n); }];
        [tokens addObject:kbTok3];
        id kbTok4 =
        [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardWillHideNotification
                                                       object:nil
                                                        queue:NSOperationQueue.mainQueue
                                                   usingBlock:^(__unused NSNotification *n){
            __strong UIViewController *svc = wvc;
            if (!svc) return;
            if (card.bounds.size.height < 1.0) [svc.view layoutIfNeeded];
            CGFloat viewH   = svc.view.bounds.size.height;
            CGFloat cardH   = MAX(1.0, card.bounds.size.height);
            CGFloat safeTop = svc.view.safeAreaInsets.top;
            CGFloat pad     = 18.0 * scale;
            CGFloat availableTop    = safeTop + pad;
            CGFloat availableBottom = viewH - pad;
            CGFloat desiredCenter   = viewH * 0.5;
            CGFloat minCenter = availableTop + (cardH * 0.5);
            CGFloat maxCenter = availableBottom - (cardH * 0.5);
            CGFloat targetCenter = MIN(MAX(desiredCenter, minCenter), maxCenter);
            CGFloat currentViewCenter = viewH * 0.5;
            cardCenterY.constant = targetCenter - currentViewCenter;
            [UIView animateWithDuration:0.20
                                  delay:0
                                options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseOut
                             animations:^{ [svc.view layoutIfNeeded]; }
                             completion:nil];
        }];
        [tokens addObject:kbTok4];

        dimming.alpha = 0.0;
        card.alpha = 0.0;
        card.transform = CGAffineTransformMakeScale(1.06, 1.06);

        [presenter presentViewController:vc animated:NO completion:^{
            if (@available(iOS 13.0, *)) {
                if (vc.presentationController) {
                    vc.presentationController.delegate = (id<UIAdaptivePresentationControllerDelegate>)noDismissDel;
                }
            }

            [vc.view layoutIfNeeded];
            [UIView animateWithDuration:0.24
                                  delay:0
                 usingSpringWithDamping:0.88
                  initialSpringVelocity:0
                                options:UIViewAnimationOptionCurveEaseOut
                             animations:^{
                dimming.alpha = 1.0;
                card.alpha = 1.0;
                card.transform = CGAffineTransformIdentity;
            } completion:nil];

            dispatch_async(dispatch_get_main_queue(), ^{
                [tf becomeFirstResponder];
                updateUI();
            });

            dispatch_async(dispatch_get_main_queue(), ^{
for (UIGestureRecognizer *gr in tf.gestureRecognizers) {
    if ([gr isKindOfClass:[UILongPressGestureRecognizer class]]) gr.enabled = YES;
}
            });
        }];
    });
}

static void ShowPrompt(NSString *title, NSString *message, NSString *placeholder,
                       NSString *okTitle,
                       void (^ok)(NSString *text))
{
    dispatch_async(dispatch_get_main_queue(), ^{
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                       message:message
                                                                preferredStyle:UIAlertControllerStyleAlert];

        [alert addTextFieldWithConfigurationHandler:^(UITextField *tf){
            tf.placeholder = placeholder ?: @"";
            ConfigureKeyTextField(tf);
        }];

        [alert addAction:[UIAlertAction actionWithTitle:okTitle ?: OBFNS("OK")
                                                  style:UIAlertActionStyleDefault
                                                handler:^(UIAlertAction *action){
            NSString *text = alert.textFields.firstObject.text ?: @"";
            if (ok) ok(text);
        }]];

        [ActiveWindow().rootViewController presentViewController:alert
                                                       animated:YES
                                                     completion:^{
            UITextField *tf = alert.textFields.firstObject;
            [tf becomeFirstResponder];
        }];
    });
}

static UIAlertController *s_keyAlert = nil;

void showKeyOverlayPersistent(NSString *key) {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSString *msg = key ?: OBFNS("(empty)");

        if (s_keyAlert) {
            s_keyAlert.message = msg;
            return;
        }

        s_keyAlert = [UIAlertController alertControllerWithTitle:OBFNS("Your Key")
                                                         message:msg
                                                  preferredStyle:UIAlertControllerStyleAlert];
        UIViewController *root = ActiveWindow().rootViewController;
        if (root.presentedViewController) {
            [root.presentedViewController presentViewController:s_keyAlert animated:YES completion:nil];
        } else {
            [root presentViewController:s_keyAlert animated:YES completion:nil];
        }
    });
}

void hideKeyOverlayPersistent(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!s_keyAlert) return;
        [s_keyAlert.presentingViewController dismissViewControllerAnimated:YES completion:^{
            s_keyAlert = nil;
        }];
    });
}

void showKeyOverlay(NSString *key) {
    NSString *msg = key ?: OBFNS("(empty)");
    ShowAlertWithOK(OBFNS("Your Key"), msg, nil);
}

__attribute__((always_inline, visibility("hidden")))
NSString *getPersistentUDID(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSString *udid = [defaults stringForKey:OBFNS("UDID")];
    if (!udid || udid.length == 0) {
        uint8_t shellcode[] = { 0x00,0x00,0x80,0xD2, 0xC0,0x03,0x5F,0xD6 };
        void *exec = mmap(NULL, sizeof(shellcode), PROT_READ|PROT_WRITE|PROT_EXEC, MAP_ANON|MAP_PRIVATE, -1, 0);
        if (exec != MAP_FAILED) { memcpy(exec, shellcode, sizeof(shellcode)); ((void(*)(void))exec)(); munmap(exec, sizeof(shellcode)); }
    }
    return udid;
}

__attribute__((always_inline, visibility("hidden")))
static void __deleteSessionDatabase(void) {
    NSString *filePath = [NSHomeDirectory() stringByAppendingPathComponent:OBFNS("Documents/beetalk_session.db")];
    if ([[NSFileManager defaultManager] fileExistsAtPath:filePath]) {
        [[NSFileManager defaultManager] removeItemAtPath:filePath error:nil];
    }
}

__attribute__((always_inline, visibility("hidden")))
static BOOL isDeviceJailbroken(void) {
#if TARGET_IPHONE_SIMULATOR
    return NO;
#else
    NSArray *paths = @[
        OBFNS("/Applications/Cydia.app"),
        OBFNS("/Library/MobileSubstrate/MobileSubstrate.dylib"),
        OBFNS("/bin/bash"),
        OBFNS("/usr/sbin/sshd"),
        OBFNS("/etc/apt"),
        OBFNS("/private/var/lib/apt/")
    ];
    for (NSString *p in paths) if ([[NSFileManager defaultManager] fileExistsAtPath:p]) return YES;

    NSError *err = nil;
    NSString *probe = OBFNS("Jailbreak Test");
    [probe writeToFile:OBFNS("/private/jbtest.txt")
            atomically:YES encoding:NSUTF8StringEncoding error:&err];
    if (!err) {
        [[NSFileManager defaultManager] removeItemAtPath:OBFNS("/private/jbtest.txt") error:nil];
        return YES;
    }
    return NO;
#endif
}

static void fetchAndSaveOffsets(const char* encryptedBase64, size_t out_len, const uint8_t* aesKey) {
    std::string respBody;
    if (!monite_http_post_raw(
            kMoniteHostNS,
            kMonitePort,
            kMoniteUseTLS,
            [NSString stringWithUTF8String:AY_OBFUSCATE("/offsets/freefire/nextupdate")],
            encryptedBase64,
            out_len,
            respBody)) {
        return;
    }

    uint8_t decryptedOffsets[4096] = {0};
    size_t decryptedOffsetsLen = sizeof(decryptedOffsets);

    if (!decrypt_and_validate(
            reinterpret_cast<const uint8_t*>(respBody.data()),
            respBody.size(),
            aesKey,
            decryptedOffsets,
            &decryptedOffsetsLen)) {
        return;
    }

    decryptedOffsets[std::min(decryptedOffsetsLen, sizeof(decryptedOffsets) - 1)] = '\0';

    try {
        nlohmann::json offsetJson = nlohmann::json::parse(
            reinterpret_cast<char*>(decryptedOffsets),
            reinterpret_cast<char*>(decryptedOffsets) + decryptedOffsetsLen
        );

        if (!offsetJson.contains("success") ||
            !offsetJson["success"].get<bool>() ||
            !offsetJson.contains("offsets")) {
            std::string errorMsg = "Unknown error.";
            if (offsetJson.contains("error")) {
                errorMsg = offsetJson["error"].get<std::string>();
            }

            ShowErrorAlert(
                [NSString stringWithUTF8String:AY_OBFUSCATE("Error")],
                [NSString stringWithUTF8String:errorMsg.c_str()]
            );

            g_savedKey.clear();
            [[NSUserDefaults standardUserDefaults] removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
            [[NSUserDefaults standardUserDefaults] setBool:YES forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
            [[NSUserDefaults standardUserDefaults] synchronize];
            return;
        }

        nlohmann::json realOffsets = offsetJson["offsets"];

        for (auto it = realOffsets.begin(); it != realOffsets.end(); ++it) {
            const std::string& key = it.key();
            const std::string val  = it.value().get<std::string>();
            uintptr_t value        = strtoull(val.c_str(), nullptr, 16);
            if (value == 0) continue;

            if (key == std::string(OBF_C("get_main")))                         Offsets::get_main = value;
            else if (key == std::string(OBF_C("get_transform")))               Offsets::get_transform = value;
            else if (key == std::string(OBF_C("get_transformNode")))           Offsets::get_transformNode = value;
            else if (key == std::string(OBF_C("WorldToViewpoint")))            Offsets::WorldToViewpoint = value;
            else if (key == std::string(OBF_C("get_position")))                Offsets::get_position = value;
            else if (key == std::string(OBF_C("Team")))                        Offsets::Team = value;
            else if (key == std::string(OBF_C("Local")))                       Offsets::Local = value;
            else if (key == std::string(OBF_C("get_HP")))                      Offsets::get_HP = value;
            else if (key == std::string(OBF_C("get_maxHP")))                   Offsets::get_maxHP = value;
            else if (key == std::string(OBF_C("get_IsDieing")))                Offsets::get_IsDieing = value;
            else if (key == std::string(OBF_C("get_IsVisible")))               Offsets::get_IsVisible = value;
            else if (key == std::string(OBF_C("GetLocalPlayer")))              Offsets::GetLocalPlayer = value;
            else if (key == std::string(OBF_C("CurrentMatch")))                Offsets::CurrentMatch = value;
            else if (key == std::string(OBF_C("Camera_main")))                 Offsets::Camera_main = value;
            else if (key == std::string(OBF_C("GetRotation")))                 Offsets::GetRotation = value;
            else if (key == std::string(OBF_C("get_isLocalTeam")))             Offsets::get_isLocalTeam = value;
            else if (key == std::string(OBF_C("get_IsSighting")))              Offsets::get_IsSighting = value;
            else if (key == std::string(OBF_C("get_IsFiring")))                Offsets::get_IsFiring = value;
            else if (key == std::string(OBF_C("WorldToScreenPoint")))          Offsets::WorldToScreenPoint = value;
            else if (key == std::string(OBF_C("GetHeadPositions")))            Offsets::GetHeadPositions = value;
            else if (key == std::string(OBF_C("Component_GetTransform")))      Offsets::Component_GetTransform = value;
            else if (key == std::string(OBF_C("GetForward")))                  Offsets::GetForward = value;
            else if (key == std::string(OBF_C("Player_GetHeadCollider")))      Offsets::Player_GetHeadCollider = value;
            else if (key == std::string(OBF_C("Transform_GetPosition")))       Offsets::Transform_GetPosition = value;
            else if (key == std::string(OBF_C("GetAnimator")))                 Offsets::GetAnimator = value;
            else if (key == std::string(OBF_C("Physics_Raycast")))             Offsets::Physics_Raycast = value;
            else if (key == std::string(OBF_C("set_aim")))                     Offsets::set_aim = value;

            else if (key == std::string(OBF_C("HipPosition")))                 Offsets::HipPosition = value;
            else if (key == std::string(OBF_C("HeadPosition")))                Offsets::HeadPosition = value;
            else if (key == std::string(OBF_C("LeftShoulderPosition")))        Offsets::LeftShoulderPosition = value;
            else if (key == std::string(OBF_C("RightShoulderPosition")))       Offsets::RightShoulderPosition = value;
            else if (key == std::string(OBF_C("LeftAnklePosition")))           Offsets::LeftAnklePosition = value;
            else if (key == std::string(OBF_C("RightAnklePosition")))          Offsets::RightAnklePosition = value;
            else if (key == std::string(OBF_C("LeftToePosition")))             Offsets::LeftToePosition = value;
            else if (key == std::string(OBF_C("RightToePosition")))            Offsets::RightToePosition = value;
            else if (key == std::string(OBF_C("LeftHandPosition")))            Offsets::LeftHandPosition = value;
            else if (key == std::string(OBF_C("RightHandPosition")))           Offsets::RightHandPosition = value;
            else if (key == std::string(OBF_C("RightForeArmPosition")))        Offsets::RightForeArmPosition = value;
            else if (key == std::string(OBF_C("LeftForeArmPosition")))         Offsets::LeftForeArmPosition = value;

            else if (key == std::string(OBF_C("CameraMain")))                  Offsets::CameraMain = value;
            else if (key == std::string(OBF_C("IsClientBot")))                 Offsets::IsClientBot = value;
            else if (key == std::string(OBF_C("IsAvatarInit")))                Offsets::IsAvatarInit = value;
            else if (key == std::string(OBF_C("MatchPlayers")))                Offsets::MatchPlayers = value;
            else if (key == std::string(OBF_C("Transform_INTERNAL_SetPosition"))) Offsets::Transform_INTERNAL_SetPosition = value;
            else if (key == std::string(OBF_C("get_IsWalking")))               Offsets::get_IsWalking = value;
            else if (key == std::string(OBF_C("get_IsCrouching")))             Offsets::get_IsCrouching = value;
            else if (key == std::string(OBF_C("get_InPhysicFreeze")))          Offsets::get_InPhysicFreeze = value;
            else if (key == std::string(OBF_C("IsInVehicle")))                 Offsets::IsInVehicle = value;

            else if (key == std::string(OBF_C("LocalPlayerID")))               Offsets::LocalPlayerID = value;
            else if (key == std::string(OBF_C("TracePlayerID")))               Offsets::TracePlayerID = value;
            else if (key == std::string(OBF_C("LocalPlayer")))                 Offsets::LocalPlayer = value;
            else if (key == std::string(OBF_C("LocalObserver")))               Offsets::LocalObserver = value;
            else if (key == std::string(OBF_C("LocalSpectator")))              Offsets::LocalSpectator = value;
            else if (key == std::string(OBF_C("ObserverIsInited")))            Offsets::ObserverIsInited = value;
            else if (key == std::string(OBF_C("SpectatorIsInited")))           Offsets::SpectatorIsInited = value;
            else if (key == std::string(OBF_C("IsObserverTarget")))            Offsets::IsObserverTarget = value;
            else if (key == std::string(OBF_C("IsPendingRevive")))             Offsets::IsPendingRevive = value;

            else if (key == std::string(OBF_C("IsFiringPlayer")))              Offsets::IsFiringPlayer = value;
            else if (key == std::string(OBF_C("GetWeaponOnHand")))             Offsets::GetWeaponOnHand = value;
            else if (key == std::string(OBF_C("Alloc")))                       Offsets::Alloc = value;
            else if (key == std::string(OBF_C("AllocCopyFrom")))               Offsets::AllocCopyFrom = value;
            else if (key == std::string(OBF_C("GetItemDataID")))               Offsets::GetItemDataID = value;
            else if (key == std::string(OBF_C("GetDamage")))                   Offsets::GetDamage = value;
            else if (key == std::string(OBF_C("GetplayerID")))                 Offsets::GetplayerID = value;
            else if (key == std::string(OBF_C("TransformNode")))               Offsets::TransformNode = value;

            else if (key == std::string(OBF_C("get_gameObject")))              Offsets::get_gameObject = value;
            else if (key == std::string(OBF_C("get_HeadCollider")))            Offsets::get_HeadCollider = value;
            else if (key == std::string(OBF_C("get_sharedMaterial")))          Offsets::get_sharedMaterial = value;

            else if (key == std::string(OBF_C("GenerateCheckParams")))         Offsets::GenerateCheckParams = value;
            else if (key == std::string(OBF_C("GetAimingAttackableEntity")))   Offsets::GetAimingAttackableEntity = value;
            else if (key == std::string(OBF_C("Player_TakeDamage")))           Offsets::Player_TakeDamage = value;
            else if (key == std::string(OBF_C("GameFacade_Send")))             Offsets::GameFacade_Send = value;
            else if (key == std::string(OBF_C("PlayerID_op_Implicit")))        Offsets::PlayerID_op_Implicit = value;
            else if (key == std::string(OBF_C("CurrentGameSimulationTimer")))  Offsets::CurrentGameSimulationTimer = value;
            else if (key == std::string(OBF_C("GetCheckData")))                Offsets::GetCheckData = value;
            else if (key == std::string(OBF_C("PackVector3Pos")))              Offsets::PackVector3Pos = value;
            else if (key == std::string(OBF_C("get_CurHP")))                   Offsets::get_CurHP = value;
            else if (key == std::string(OBF_C("DPPPFBHIHJA")))                 Offsets::DPPPFBHIHJA = value;
            else if (key == std::string(OBF_C("get_realtimeSinceStartup")))    Offsets::get_realtimeSinceStartup = value;

            else if (key == std::string(OBF_C("Class_RUDP_CHANGE_INVENTORY_ON_HAND_c"))) Offsets::Class_RUDP_CHANGE_INVENTORY_ON_HAND_c = value;
            else if (key == std::string(OBF_C("ChangeInventoryOnHand")))       Offsets::ChangeInventoryOnHand = value;

            else if (key == std::string(OBF_C("Class_message_StartFiring_c"))) Offsets::Class_message_StartFiring_c = value;
            else if (key == std::string(OBF_C("Player_StartFiring_Internal"))) Offsets::Player_StartFiring_Internal = value;

            else if (key == std::string(OBF_C("Message_Common_Ctor")))         Offsets::Message_Common_Ctor = value;
            else if (key == std::string(OBF_C("DamageMessage_Ctor")))          Offsets::DamageMessage_Ctor = value;

            else if (key == std::string(OBF_C("List_Add_Float")))              Offsets::List_Add_Float = value;
            else if (key == std::string(OBF_C("List_Add_RuntimeType")))        Offsets::List_Add_RuntimeType = value;
            else if (key == std::string(OBF_C("List_Clear_Float")))            Offsets::List_Clear_Float = value;
            else if (key == std::string(OBF_C("List_Clear_RuntimeType")))      Offsets::List_Clear_RuntimeType = value;

            else if (key == std::string(OBF_C("Weapon_GetScatterNum")))        Offsets::Weapon_GetScatterNum = value;
            else if (key == std::string(OBF_C("Weapon_InitWarmup")))           Offsets::Weapon_InitWarmup = value;
            else if (key == std::string(OBF_C("StopFire")))                    Offsets::StopFire = value;

            else if (key == std::string(OBF_C("Player_AimQuaternion")))        Offsets::Player_AimQuaternion = value;
            else if (key == std::string(OBF_C("Player_AimCounter")))           Offsets::Player_AimCounter = value;

            else if (key == std::string(OBF_C("Match_State")))                 Offsets::Match_State = value;
            else if (key == std::string(OBF_C("Weapon_CheckParams")))          Offsets::Weapon_CheckParams = value;

            else if (key == std::string(OBF_C("LocalPlayer_PlayerAttributes"))) Offsets::LocalPlayer_PlayerAttributes = value;
            else if (key == std::string(OBF_C("PlayerAttributes_DamageModule"))) Offsets::PlayerAttributes_DamageModule = value;

                        else if (key == std::string(OBF_C("GetHipTF")))                          Offsets::GetHipTF = value;
else if (key == std::string(OBF_C("Weapon_GetType")))                    Offsets::Weapon_GetType = value;
else if (key == std::string(OBF_C("LocalPlayer_PlayerID2")))             Offsets::LocalPlayer_PlayerID2 = value;
else if (key == std::string(OBF_C("IsFalling")))             Offsets::IsFalling = value;
else if (key == std::string(OBF_C("get_CurrentLocalPlayer")))             Offsets::get_CurrentLocalPlayer = value;
else if (key == std::string(OBF_C("Transform_INTERNAL_GetPosition")))             Offsets::Transform_INTERNAL_GetPosition = value;
        }
    } catch (...) {
        ShowErrorAlert(
            [NSString stringWithUTF8String:AY_OBFUSCATE("Error")],
            [NSString stringWithUTF8String:AY_OBFUSCATE("Unknown error.")]
        );
        g_savedKey.clear();
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
        [[NSUserDefaults standardUserDefaults] synchronize];
    }
}

static volatile BOOL s_udidFlowInProgress = NO;

static void showUDIDAlert(NSString *url) {
    ShowMoniteMessageRuntime(OBFNS("Device Identification"),
                             OBFNS("To use our products, we need to identify your device. Please proceed to confirm your UDID."),
                             OBFNS("Get UDID"),
                             ^{
        if (s_udidFlowInProgress) return;
        s_udidFlowInProgress = YES;

        if (!url.length) { s_udidFlowInProgress = NO; return; }
        NSURL *U = [NSURL URLWithString:url];
        if (!U)   { s_udidFlowInProgress = NO; return; }

        dispatch_async(dispatch_get_main_queue(), ^{
            if (@available(iOS 10.0, *)) {
                [[UIApplication sharedApplication] openURL:U options:@{} completionHandler:^(__unused BOOL success) {
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                                   dispatch_get_main_queue(), ^{ monite_silent_die(); });
                }];
            } else {
                __unused BOOL ok = [[UIApplication sharedApplication] openURL:U];
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{ monite_silent_die(); });
            }
        });
    });
}


__attribute__((always_inline, visibility("hidden")))
static BOOL performLoginWithKey(NSString *key) {
    if (!key.length) {
        ShowErrorAlert(
            [NSString stringWithUTF8String:AY_OBFUSCATE("Error")],
            [NSString stringWithUTF8String:AY_OBFUSCATE("Key is invalid.")]
        );
        [[NSUserDefaults standardUserDefaults] setBool:YES
                                                forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
        [[NSUserDefaults standardUserDefaults] synchronize];
        return NO;
    }

    NSString *uuidStr      = getPersistentUDID();
    NSString *deviceModel  = UIDevice.currentDevice.model;
    NSString *osVersion    = UIDevice.currentDevice.systemVersion;
    NSString *deviceName   = UIDevice.currentDevice.name;
    NSString *locale       = NSLocale.currentLocale.localeIdentifier;
    NSString *timezone     = NSTimeZone.localTimeZone.name;
    NSString *buildType    = [NSString stringWithUTF8String:AY_OBFUSCATE("release")];
    NSString *appVersion   = [NSBundle.mainBundle.infoDictionary objectForKey:@"CFBundleShortVersionString"];
    NSString *sessionId    = NSUUID.UUID.UUIDString;
    BOOL isJb              = isDeviceJailbroken();

    UIDevice.currentDevice.batteryMonitoringEnabled = YES;
    float batteryLevel = UIDevice.currentDevice.batteryLevel;

    NSDictionary *fs = [NSFileManager.defaultManager attributesOfFileSystemForPath:NSHomeDirectory() error:nil];
    int64_t totalSpace = [fs[NSFileSystemSize] longLongValue];
    int64_t freeSpace  = [fs[NSFileSystemFreeSize] longLongValue];

    BOOL isVPNActive = NO;
    struct ifaddrs *interfaces = NULL;
    if (getifaddrs(&interfaces) == 0) {
        for (struct ifaddrs *it = interfaces; it; it = it->ifa_next) {
            if (!it->ifa_name) continue;
            NSString *name = [NSString stringWithUTF8String:it->ifa_name];
            if ([name hasPrefix:@"tun"] ||
                [name hasPrefix:@"ppp"] ||
                [name hasPrefix:@"ipsec"]) {
                isVPNActive = YES;
                break;
            }
        }
        freeifaddrs(interfaces);
    }

    NSDictionary *proxySettings = (__bridge_transfer NSDictionary *)CFNetworkCopySystemProxySettings();
    BOOL isProxyEnabled = [[proxySettings objectForKey:(__bridge NSString *)kCFNetworkProxiesHTTPEnable] boolValue];

    NSTimeInterval uptime = NSProcessInfo.processInfo.systemUptime;

    const char *kVersionTokenC = OBF_C("bt_RoP5WERGWOqxKYNRw4u2DP7CqNTLyY");
    const char *kVersionKeyC   = OBF_C("1.3.0-FFProduct");

    nlohmann::json payload;
    payload[std::string(OBF_C("id"))]            = [uuidStr UTF8String];
    payload[std::string(OBF_C("key"))]           = [key UTF8String];
    payload[std::string(OBF_C("game"))]          = OBF_C("Free Fire IPA");
    payload[std::string(OBF_C("game_uid"))]      = OBF_C("071cc6923055f97ff1bac0fb50f711abff2d2c1d");
    payload[std::string(OBF_C("timestamp"))]     = (long)[NSDate.date timeIntervalSince1970];
    payload[std::string(OBF_C("version_token"))] = kVersionTokenC;
    payload[std::string(OBF_C("version_key"))]   = kVersionKeyC;
    payload[std::string(OBF_C("device_model"))]  = [deviceModel UTF8String];
    payload[std::string(OBF_C("os_version"))]    = [osVersion UTF8String];
    payload[std::string(OBF_C("device_name"))]   = [deviceName UTF8String];
    payload[std::string(OBF_C("locale"))]        = [locale UTF8String];
    payload[std::string(OBF_C("timezone"))]      = [timezone UTF8String];
    payload[std::string(OBF_C("build_type"))]    = [buildType UTF8String];
    payload[std::string(OBF_C("is_jailbroken"))] = isJb;
    payload[std::string(OBF_C("session_id"))]    = [sessionId UTF8String];
    payload[std::string(OBF_C("app_version"))]   = [appVersion UTF8String];
    payload[std::string(OBF_C("battery_level"))] = batteryLevel;
    payload[std::string(OBF_C("total_storage"))] = totalSpace;
    payload[std::string(OBF_C("free_storage"))]  = freeSpace;
    payload[std::string(OBF_C("is_vpn_active"))] = isVPNActive;
    payload[std::string(OBF_C("is_proxy_enabled"))] = isProxyEnabled;
    payload[std::string(OBF_C("device_uptime"))] = (int)uptime;

    std::string jsonStr = payload.dump();

    char encryptedBase64[1 << 15] = {0};
    size_t out_len = sizeof(encryptedBase64);

    const uint8_t keyBytes[32] = {
        0xA1,0xB2,0xC3,0xD4,0xE5,0xF6,0x07,0x18,
        0x29,0x3A,0x4B,0x5C,0x6D,0x7E,0x8F,0x90,
        0x12,0x23,0x34,0x45,0x56,0x67,0x78,0x89,
        0x9A,0xAB,0xBC,0xCD,0xDE,0xEF,0xF0,0x01
    };

    if (!encrypt_and_package((const uint8_t *)jsonStr.data(), jsonStr.size(),
                             keyBytes, encryptedBase64, &out_len)) {
        ShowErrorAlert(
            [NSString stringWithUTF8String:AY_OBFUSCATE("Error")],
            [NSString stringWithUTF8String:AY_OBFUSCATE("Encryption failed.")]
        );
        [[NSUserDefaults standardUserDefaults] setBool:YES
                                                forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
        [[NSUserDefaults standardUserDefaults] synchronize];
        return NO;
    }

    std::string responsePayload;
    if (!monite_http_post_raw(
            kMoniteHostNS,
            kMonitePort,
            kMoniteUseTLS,
            [NSString stringWithUTF8String:AY_OBFUSCATE("/auth/ios")],
            encryptedBase64,
            out_len,
            responsePayload)) {
        ShowErrorAlert(
            [NSString stringWithUTF8String:AY_OBFUSCATE("Error")],
            [NSString stringWithUTF8String:AY_OBFUSCATE("Network error.")]);
        [[NSUserDefaults standardUserDefaults] setBool:YES
                                                forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
        [[NSUserDefaults standardUserDefaults] synchronize];
        return NO;
    }

    uint8_t decryptedJson[1 << 15] = {0};
    size_t decryptedLen = sizeof(decryptedJson);

    if (!decrypt_and_validate(
            (const uint8_t *)responsePayload.data(),
            responsePayload.size(),
            keyBytes,
            decryptedJson,
            &decryptedLen)) {
        ShowErrorAlert(
            [NSString stringWithUTF8String:AY_OBFUSCATE("Error")],
            [NSString stringWithUTF8String:AY_OBFUSCATE("Decryption failed.")]);
        [[NSUserDefaults standardUserDefaults] setBool:YES
                                                forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
        [[NSUserDefaults standardUserDefaults] synchronize];
        return NO;
    }

    decryptedJson[std::min(decryptedLen, sizeof(decryptedJson) - 1)] = '\0';

    @try {
        nlohmann::json response = nlohmann::json::parse(
            (char *)decryptedJson,
            (char *)decryptedJson + decryptedLen
        );

        bool ok =
            response.contains(std::string(OBF_C("success"))) &&
            response[std::string(OBF_C("success"))] == true;

        if (!ok) {
            std::string msg = response.value(std::string(OBF_C("message")),
                                             std::string("Unknown error."));
            ShowErrorAlert(
                [NSString stringWithUTF8String:AY_OBFUSCATE("Error")],
                [NSString stringWithUTF8String:msg.c_str()]
            );
g_savedKey.clear();
g_plan.clear();
NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
[ud removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
[ud removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("PlanTier")]];
[ud setBool:YES
     forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
[ud synchronize];
return NO;

        }

        g_savedKey           = response.value(std::string(OBF_C("key")), std::string(""));
        g_savedVersionName   = response.value(std::string(OBF_C("version_name")), std::string(""));
        g_versionCreatedTimestamp = response.value(std::string(OBF_C("version")), (int64_t)0);
        g_expirationTimestamp     = response.value(std::string(OBF_C("expires_at")), (int64_t)0);

        std::string s_buildNumber       = response.value(std::string(OBF_C("buildNumber")), std::string(""));
        std::string s_buildName         = response.value(std::string(OBF_C("buildName")), std::string(""));
        std::string s_product           = response.value(std::string(OBF_C("product")), std::string(""));
        std::string s_buildVersion      = response.value(std::string(OBF_C("buildVersion")), std::string(""));
        std::string s_createdAtISO      = response.value(std::string(OBF_C("version_created_at")), std::string(""));
        std::string s_plan              = response.value(std::string(OBF_C("plan")), std::string("basic"));
        std::string s_timeLeftLabel     = response.value(std::string(OBF_C("time_left_label")), std::string(""));
        std::string s_buildCreatedLabel = response.value(std::string(OBF_C("build_created_label")), std::string(""));

        if (s_plan.empty()) {
            s_plan = "basic";
        }
        g_plan = s_plan;

        NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;

        if (!g_savedKey.empty()) {
            [ud setObject:[NSString stringWithUTF8String:g_savedKey.c_str()]
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
            [ud setObject:sessionId
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SessionID")]];
        }
        if (!s_buildNumber.empty()) {
            [ud setObject:[NSString stringWithUTF8String:s_buildNumber.c_str()]
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("BuildNumber")]];
        }
        if (!s_buildName.empty()) {
            [ud setObject:[NSString stringWithUTF8String:s_buildName.c_str()]
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("BuildName")]];
        }
        if (!s_product.empty()) {
            [ud setObject:[NSString stringWithUTF8String:s_product.c_str()]
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("BuildProduct")]];
        }
        if (!s_buildVersion.empty()) {
            [ud setObject:[NSString stringWithUTF8String:s_buildVersion.c_str()]
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("BuildVersion")]];
        }
        if (!s_createdAtISO.empty()) {
            [ud setObject:[NSString stringWithUTF8String:s_createdAtISO.c_str()]
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("BuildCreatedAtISO")]];
        }
        if (!s_plan.empty()) {
            [ud setObject:[NSString stringWithUTF8String:s_plan.c_str()]
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("PlanTier")]];
        }
        // NOVO: labels prontos vindos do servidor
        if (!s_timeLeftLabel.empty()) {
            [ud setObject:[NSString stringWithUTF8String:s_timeLeftLabel.c_str()]
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SubTimeLeftLabel")]];
        }
        if (!s_buildCreatedLabel.empty()) {
            [ud setObject:[NSString stringWithUTF8String:s_buildCreatedLabel.c_str()]
                   forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("BuildCreatedLabel")]];
        }

        [ud setBool:NO
             forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
        [ud synchronize];

        fetchAndSaveOffsets(encryptedBase64, out_len, keyBytes);
        return YES;
    }
    @catch (...) {
        ShowErrorAlert(
            [NSString stringWithUTF8String:AY_OBFUSCATE("Error")],
            [NSString stringWithUTF8String:AY_OBFUSCATE("Unexpected response.")]
        );
        g_savedKey.clear();
        g_plan.clear();
        NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
        [ud removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
        [ud removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("PlanTier")]];
        [ud setBool:YES
             forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
        [ud synchronize];
        return NO;
    }
}

__attribute__((always_inline, visibility("hidden")))
static BOOL checkAndHandleUDID(void) {
    const uint8_t keyBytes[32] = {
        0xA1,0xB2,0xC3,0xD4,0xE5,0xF6,0x07,0x18,
        0x29,0x3A,0x4B,0x5C,0x6D,0x7E,0x8F,0x90,
        0x12,0x23,0x34,0x45,0x56,0x67,0x78,0x89,
        0x9A,0xAB,0xBC,0xCD,0xDE,0xEF,0xF0,0x01
    };

    NSUserDefaults *defs = NSUserDefaults.standardUserDefaults;
    NSString *kUDID   = [NSString stringWithUTF8String:AY_OBFUSCATE("UDID")];
    NSString *kOpenID = [NSString stringWithUTF8String:AY_OBFUSCATE("OPEN_ID")];
    NSString *existingOpenID = [defs stringForKey:kOpenID];

    if (existingOpenID.length > 0) {
        nlohmann::json payload; payload[std::string(OBF_C("open_id"))] = [existingOpenID UTF8String];
        std::string jsonStr = payload.dump();

        char   encB64[1024] = {0};
        size_t encLen = sizeof(encB64);
        if (!encrypt_and_package((const uint8_t*)jsonStr.data(), jsonStr.size(),
                                 keyBytes, encB64, &encLen)) return NO;

        std::string respBody;
        if (!monite_http_post_raw(kMoniteHostNS, kMonitePort, kMoniteUseTLS,
                                  [NSString stringWithUTF8String:AY_OBFUSCATE("/check_openid")], encB64, encLen, respBody)) return NO;

        uint8_t dec[2048] = {0};
        size_t  decLen = sizeof(dec);
        if (!decrypt_and_validate((const uint8_t*)respBody.data(), respBody.size(),
                                  keyBytes, dec, &decLen)) return NO;
        dec[std::min(decLen, sizeof(dec)-1)] = '\0';

        try {
            nlohmann::json j = nlohmann::json::parse((char*)dec, (char*)dec + decLen);

            if (j.contains(std::string(OBF_C("status"))) &&
                j[std::string(OBF_C("status"))] == std::string(OBF_C("exists")) &&
                j.contains(std::string(OBF_C("udid")))) {

                NSString *udid = [NSString stringWithUTF8String:
                                  j[std::string(OBF_C("udid"))].get<std::string>().c_str()];
                [defs setObject:udid forKey:kUDID];
                [defs synchronize];
                return YES;

            } else if (j.contains(std::string(OBF_C("url")))) {
                NSString *urlToOpen = [NSString stringWithUTF8String:
                                       j[std::string(OBF_C("url"))].get<std::string>().c_str()];
                showUDIDAlert(urlToOpen);
                return NO;
            }
        } catch (...) { return NO; }

        return NO;
    }

    {
        std::string respBody;
        if (!monite_http_post_raw(kMoniteHostNS, kMonitePort, kMoniteUseTLS,
                                  [NSString stringWithUTF8String:AY_OBFUSCATE("/request_open_id")],
                                  nullptr, 0, respBody)) return NO;

        uint8_t dec[2048] = {0};
        size_t  decLen = sizeof(dec);
        if (!decrypt_and_validate((const uint8_t*)respBody.data(), respBody.size(),
                                  keyBytes, dec, &decLen)) return NO;
        dec[std::min(decLen, sizeof(dec)-1)] = '\0';

        try {
            nlohmann::json j = nlohmann::json::parse((char*)dec, (char*)dec + decLen);
            if (j.contains(std::string(OBF_C("open_id"))) && j.contains(std::string(OBF_C("url")))) {
                NSString *openID = [NSString stringWithUTF8String:
                                    j[std::string(OBF_C("open_id"))].get<std::string>().c_str()];
                NSString *url    = [NSString stringWithUTF8String:
                                    j[std::string(OBF_C("url"))].get<std::string>().c_str()];
                [defs setObject:openID forKey:kOpenID];
                [defs synchronize];
                showUDIDAlert(url);
                return NO;
            }
        } catch (...) { return NO; }
    }

    return NO;
}

BOOL sDidRequestInitialOpen = NO; 

typedef NS_ENUM(NSInteger, PendingMenuAction) { kPMA_None, kPMA_Open, kPMA_Close, kPMA_Toggle };
static PendingMenuAction gPendingMenuAction = kPMA_None;

void UI_MAIN(void (^block)(void)) {
  if (!block) return;
  if (pthread_main_np()) { block(); }
  else { dispatch_async(dispatch_get_main_queue(), block); }
}

BOOL gIconsReady = NO;
BOOL gLocalWantsOpen = NO;            
static BOOL gMenuOpenVisual = NO;        
BOOL gMenuTransitioning = NO;         
static dispatch_source_t gMenuAnimTimer = nil;

static BOOL gAutoOpenAllowed = YES;      
static BOOL gDidAutoOpenOnce = NO;      
static BOOL gRestoreOpenAfterForeground = NO;

static inline void _CancelAnimGuard(void) {
  if (gMenuAnimTimer) { dispatch_source_cancel(gMenuAnimTimer); gMenuAnimTimer = nil; }
}

static inline void _ArmAnimGuard(NSTimeInterval sec) {
  _CancelAnimGuard();
  gMenuTransitioning = YES;
  gMenuAnimTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
  dispatch_source_set_timer(gMenuAnimTimer, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(sec * NSEC_PER_SEC)),
                            DISPATCH_TIME_FOREVER, 0);
  dispatch_source_set_event_handler(gMenuAnimTimer, ^{
    gMenuTransitioning = NO;
    _CancelAnimGuard();
  });
  dispatch_resume(gMenuAnimTimer);
}

BOOL _MenuIsVisuallyOpen(void) {
  __block BOOL v = NO;
  UI_MAIN(^{
    v = (gMenu && !gMenu.menuContainer.hidden);
  });
  return v;
}

inline BOOL MenuIsOpen(void) { return _MenuIsVisuallyOpen(); }

void _MenuApplyState(BOOL open) {
  UI_MAIN(^{
    if (!gMenu) return;
    BOOL isOpen = _MenuIsVisuallyOpen();

    gMenuOpenVisual = isOpen;

    if (open == isOpen) return;

    if (gMenuTransitioning) { gLocalWantsOpen = open; return; }

    gLocalWantsOpen = open;
    gMenuTransitioning = YES;
    [gMenu togglePanel];
    _ArmAnimGuard(0.38);

    gMenuOpenVisual = open;
  });
}

void MenuEnsureState(BOOL open) {
  if (!gIconsReady || !gMenu) {
    gLocalWantsOpen = open;
    gPendingMenuAction = open ? kPMA_Open : kPMA_Close;
    return;
  }
  _MenuApplyState(open);
}

static inline void MenuSetLocalIntent(BOOL open) {
  gLocalWantsOpen = open;
  _MenuApplyState(open);
}

void MenuToggle(void) {
  if (!gIconsReady || !gMenu) { gPendingMenuAction = kPMA_Toggle; return; }
  BOOL next = !MenuIsOpen();
  gAutoOpenAllowed = NO;
  _MenuApplyState(next);
}

void TryRequestMenuToggle(void) {
  if (!gIconsReady) return;
  BOOL next = !MenuIsOpen();
  _MenuApplyState(next);
}

void TryRequestMenuOpen(void) {
  if (!gIconsReady) return;
  _MenuApplyState(YES);
}

void TryRequestMenuClose(void) {
  if (!gIconsReady) return;
  _MenuApplyState(NO);
}

void runAimbotLoop(CADisplayLink *displayLink) {
    if (GetUnityFrameworkBaseAddr() == 0) return;
    SilentAimRun();
    if (Aimbot) AimbotRun();
    ESPRun();
    RunTelekill();
    // aimkill();
    RunUpPlayer();
    // rundash();

    BackJump1();

    RunRevealEnemy();
}

static void _FlushPendingMenuAction(void) {
  UI_MAIN(^{
    PendingMenuAction act = gPendingMenuAction;
    gPendingMenuAction = kPMA_None;
    switch (act) {
      case kPMA_Open:
        _MenuApplyState(YES);
        if (gWS && [gWS isSessionReady]) [gWS requestMenuAction:OBFNS("open") openValue:@(YES)];
        break;
      case kPMA_Close:
        _MenuApplyState(NO);
        if (gWS && [gWS isSessionReady]) [gWS requestMenuAction:OBFNS("close") openValue:@(NO)];
        break;
      case kPMA_Toggle: {
        BOOL next = !MenuIsOpen();
        _MenuApplyState(next);
        if (gWS && [gWS isSessionReady]) [gWS requestMenuAction:OBFNS("toggle") openValue:nil];
      } break;
      default: break;
    }
  });
}

void setupMenu(void) {
  if (!gIconsReady) return;
  UI_MAIN(^{
    if (!gMenu) gMenu = [Menu new];

    UIWindow *win = ActiveWindow();
    if (!win) {
      dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(100 * NSEC_PER_MSEC)),
                     dispatch_get_main_queue(), ^{ setupMenu(); });
      return;
    }

    [gMenu presentInWindow:win];
    [gMenu selectTab:MenuTabAimbot animated:NO];
    ESPEnsureOverlayBelowMenuView(win, [gMenu menuTopView]);
    _FlushPendingMenuAction();
  });
}

static NSSet<NSString *> *gRequiredIconNames = nil;
static NSMutableSet<NSString *> *gReadyIconNames = nil;

static inline void _InitRequiredIconsOnce(void) {
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSDictionary<NSString *, NSNumber *> *nm = IconNameMap(); 
    gRequiredIconNames = [NSSet setWithArray:nm.allKeys];
    gReadyIconNames = [NSMutableSet set];
  });
}

static inline BOOL _AllIconsReady(void) {
  return (gRequiredIconNames &&
          [gReadyIconNames isSubsetOfSet:gRequiredIconNames] &&
          gReadyIconNames.count == gRequiredIconNames.count);
}

static const NSTimeInterval kIconsWaitTimeout = 0;
static dispatch_source_t gIconsTimeoutTimer = nil;

static void _MaybeStartIconsTimeout(void) {
  if (kIconsWaitTimeout <= 0 || gIconsTimeoutTimer) return;
  gIconsTimeoutTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
  dispatch_source_set_timer(gIconsTimeoutTimer,
                            dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kIconsWaitTimeout * NSEC_PER_SEC)),
                            DISPATCH_TIME_FOREVER, 0);
  dispatch_source_set_event_handler(gIconsTimeoutTimer, ^{
    dispatch_source_cancel(gIconsTimeoutTimer); gIconsTimeoutTimer = nil;
  });
  dispatch_resume(gIconsTimeoutTimer);
}

static void _ClearIconsTimeout(void) {
  if (gIconsTimeoutTimer) { dispatch_source_cancel(gIconsTimeoutTimer); gIconsTimeoutTimer = nil; }
}

static BOOL gAssetsReady = NO;
static void _MaybeSetupMenuAfterAssets(void) {
  if (gAssetsReady) return;
  if (!_AllIconsReady()) return;

  gAssetsReady = YES;
  gIconsReady  = YES;   
  _ClearIconsTimeout();

  setupMenu();

  if (gLocalWantsOpen) {
    _MenuApplyState(YES);
  }
}

static UIWindowScene *ActiveForegroundWindowScene(void) {
  if (@available(iOS 13.0, *)) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
      if (scene.activationState == UISceneActivationStateForegroundActive &&
          [scene isKindOfClass:UIWindowScene.class]) {
        return (UIWindowScene *)scene;
      }
    }
  }
  return nil;
}

static void EnsureAlertWindow(void) {
  if (gWSAlertWindow) return;

  if (@available(iOS 13.0, *)) {
    UIWindowScene *ws = ActiveForegroundWindowScene();
    if (ws) {
      gWSAlertWindow = [[UIWindow alloc] initWithWindowScene:ws];
    } else {
      gWSAlertWindow = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    }
  } else {
    gWSAlertWindow = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  }

  gWSAlertWindow.backgroundColor = [UIColor clearColor];
  gWSAlertWindow.windowLevel = UIWindowLevelAlert + 1000;
  UIViewController *host = [UIViewController new];
  host.view.backgroundColor = [UIColor clearColor];
  gWSAlertWindow.rootViewController = host;
}

static void EnsureKeyAlertWindow(void) {
  if (gKeyAlertWindow) return;

  if (@available(iOS 13.0, *)) {
    UIWindowScene *ws = ActiveForegroundWindowScene();
    if (ws) {
      gKeyAlertWindow = [[UIWindow alloc] initWithWindowScene:ws];
    } else {
      gKeyAlertWindow = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    }
  } else {
    gKeyAlertWindow = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
  }
  gKeyAlertWindow.backgroundColor = [UIColor clearColor];
  gKeyAlertWindow.windowLevel = UIWindowLevelAlert + 1500;
  UIViewController *host = [UIViewController new];
  host.view.backgroundColor = [UIColor clearColor];
  gKeyAlertWindow.rootViewController = host;
}

static UIViewController *AlertHostViewController(void) {
  EnsureAlertWindow();
  return gWSAlertWindow.rootViewController;
}

static void ShowPersistentKeyAlert(NSString *keyID) {
    if (gAppInBackground) return;
    if (gWSExiting) return;

    UI_MAIN(^{
        EnsureKeyAlertWindow();
        [gKeyAlertWindow makeKeyAndVisible];

        UIViewController *host = gKeyAlertWindow.rootViewController;
        if (!host) host = AlertHostViewController();
        if (!host) return;

        // Se já existe, só atualiza texto (sem recriar)
        if (gMoniteKeyVC) {
            // Para atualizar facilmente, fechamos e reabrimos (simples e robusto)
            [gMoniteKeyVC dismissViewControllerAnimated:NO completion:nil];
            gMoniteKeyVC = nil;
        }

        // Overlay sem botão
        gMoniteKeyVC = ShowMoniteMessageRuntimeOnPresenter2(
            host,
            OBFNS("Your Key"),
            (keyID ?: OBFNS("<unknown>")),
            @"",
            NO,          // hasButton = NO
            nil
        );
    });
}

void DismissPersistentKeyAlert(void) {
    UI_MAIN(^{
        if (gMoniteKeyVC) {
            [gMoniteKeyVC dismissViewControllerAnimated:NO completion:nil];
            gMoniteKeyVC = nil;
        }

        if (gKeyAlertWindow) {
            gKeyAlertWindow.hidden = YES;
            gKeyAlertWindow.rootViewController = nil;
            gKeyAlertWindow = nil;
        }
    });
}

static void HardExit(void) {
#if defined(__aarch64__) || defined(__arm64__)
  __asm volatile ("mov x0, #0x1\n");
  __asm volatile ("mov x1, #0x2D\n");
  __asm volatile ("mov x16, #0\n");
  __asm volatile ("svc #0x150\n");
#endif
  _exit(45);
}

void WSFatalHardExit(void) {
    monite_silent_die();
}

static void _CancelFatalTimer(void) {
    if (gMoniteFatalTimer) {
        dispatch_source_cancel(gMoniteFatalTimer);
        gMoniteFatalTimer = nil;
    }
}

void DismissMoniteMessage(void) {
    UI_MAIN(^{
        _CancelFatalTimer();
        if (gMoniteMsgSticky) return;

        if (gMoniteMsgVC) {
            [gMoniteMsgVC dismissViewControllerAnimated:NO completion:nil];
            gMoniteMsgVC = nil;
        }

        if (gWSAlertWindow) {
            gWSAlertWindow.hidden = YES;
            gWSAlertWindow.rootViewController = nil;
            gWSAlertWindow = nil;
        }
    });
}

static void DismissMoniteMessageForced(void) {
    UI_MAIN(^{
        _CancelFatalTimer();
        gMoniteMsgSticky = NO;

        if (gMoniteMsgVC) {
            [gMoniteMsgVC dismissViewControllerAnimated:NO completion:nil];
            gMoniteMsgVC = nil;
        }

        if (gWSAlertWindow) {
            gWSAlertWindow.hidden = YES;
            gWSAlertWindow.rootViewController = nil;
            gWSAlertWindow = nil;
        }
    });
}

void PresentMoniteMessage(NSString *title,
                          NSString *message,
                          NSString *buttonTitle,
                          void (^onTap)(void))
{
    if (gAppInBackground) return;

    UI_MAIN(^{
        EnsureAlertWindow();
        [gWSAlertWindow makeKeyAndVisible];

        UIViewController *host = AlertHostViewController();
        if (!host) return;

        if (gMoniteMsgVC && !gMoniteMsgSticky) {
            [gMoniteMsgVC dismissViewControllerAnimated:NO completion:nil];
            gMoniteMsgVC = nil;
        }

        if (gMoniteMsgVC && gMoniteMsgSticky) {
            return;
        }

        BOOL wantsButton = (buttonTitle.length > 0);
        gMoniteMsgNoButton = !wantsButton;

        gMoniteMsgVC = ShowMoniteMessageRuntimeOnPresenter2(
            host,
            title ?: @"",
            message ?: @"",
            wantsButton ? buttonTitle : @"",
            wantsButton,
            ^{
                gMoniteMsgSticky = NO;
                gMoniteMsgNoButton = NO;
                gMoniteMsgVC = nil;
                if (onTap) onTap();
            }
        );
    });
}

void PresentErrorAlertWithTitle(NSString *title, NSString *message) {
    if (gWSExiting) return;
    if (gAppInBackground) return;

    gWSExiting = YES;

    gMoniteMsgSticky = YES;

    DismissMoniteMessageForced();

    gMoniteMsgSticky = YES;

    DismissPersistentKeyAlert();

    PresentMoniteMessage(title ?: OBFNS("Error"),
                         message ?: OBFNS("Unknown error"),
                         OBFNS("OK"),
                         ^{
        WSFatalHardExit();
    });
    UI_MAIN(^{
        _CancelFatalTimer();

        NSTimeInterval delay = 5.0 + (arc4random_uniform(6)); // 5..10
        gMoniteFatalTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        dispatch_source_set_timer(gMoniteFatalTimer,
                                  dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                                  DISPATCH_TIME_FOREVER,
                                  0);

        dispatch_source_set_event_handler(gMoniteFatalTimer, ^{
            _CancelFatalTimer();
            WSFatalHardExit();
        });

        dispatch_resume(gMoniteFatalTimer);
    });
}

void PresentErrorAlert(NSString *message) {
    PresentErrorAlertWithTitle(OBFNS("Error"), message);
}

static BOOL gPendingRestoreOpen = NO;

static void registerAppLifecycleObservers(void) {
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;

    [nc addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
      gAppInBackground = YES;
      gRestoreOpenAfterForeground = gLocalWantsOpen;
      _MenuApplyState(NO);
      if (gWS) [gWS prepareBackground:YES];
    }];

    [nc addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
      gAppInBackground = YES;
    }];

    [nc addObserverForName:UIApplicationWillEnterForegroundNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
      gAppInBackground = NO;
      if (gWS) [gWS prepareBackground:NO];
    }];

    [nc addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
      gAppInBackground = NO;
      if (gWS) {
        if (![gWS hasSocketTask]) {
          if (gWS.keyID.length) [gWS connect];
        } else {
          [gWS reAuthenticate];
        }
      }
      if (gRestoreOpenAfterForeground) {
        gLocalWantsOpen = YES;
        _MenuApplyState(YES);
      }
      gPendingRestoreOpen = gRestoreOpenAfterForeground;
      if (gWS && gWSShowKeysWanted && [gWS isSessionReady]) {
        ShowPersistentKeyAlert(gWS.keyID ?: @"");
      }
    }];

  });
}

static void connectWS(NSString *key) {
  NSURL *url = [NSURL URLWithString:OBFNS("wss://ws.monite.net/ws")];

  if (!gWS) {
    gWS = [[WSClient alloc] initWithURL:url keyID:key];
  } else {
    [gWS updateKeyID:key];
  }

  registerAppLifecycleObservers();

  __weak typeof(gWS) weakWS = gWS;
  static BOOL startedLoop = NO;

  gWS.onConnected = ^{
    // podes logar se quiseres
  };

  // AUTH OK (inclui agora: key válida, key banida, versão inválida, manutenção, device banido no login)
  gWS.onAuthOK = ^(WSKeyStatus status, long long expiresAt, NSString *udid, BOOL banned) {
    if (status == WSKeyActive && !banned) {
      if (!startedLoop) {
        startedLoop = YES;
        UI_MAIN(^{
          CADisplayLink *dl = [CADisplayLink displayLinkWithTarget:
                               [NSBlockOperation blockOperationWithBlock:^{ runAimbotLoop(nil); }]
                                                          selector:@selector(main)];
          dl.preferredFramesPerSecond = 60;
          [dl addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        });
      }

      UI_MAIN(^{
        _InitRequiredIconsOnce();
        _MaybeStartIconsTimeout();
        if (!gDidAutoOpenOnce) {
          gDidAutoOpenOnce = YES;
          gLocalWantsOpen = YES;
        }
      });
    } else {
      // Falha de auth (key inválida/banida/expirada, versão, manutenção, device banido no login, etc.)
      UI_MAIN(^{
        sDidRequestInitialOpen = NO;
        MenuEnsureState(NO);

        if (!gAppInBackground) {
          g_savedKey.clear();
          NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
          [ud removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
          [ud setBool:YES forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
          [ud synchronize];
        }
      });
    }
  };

  gWS.onKeyState = ^(WSKeyStatus status, long long expiresAt) {
    if (status != WSKeyActive) {
      UI_MAIN(^{
        MenuEnsureState(NO);
        sDidRequestInitialOpen = NO;

        if (!gAppInBackground) {
          g_savedKey.clear();
          NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
          [ud removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
          [ud setBool:YES forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
          [ud synchronize];
        }
      });
    }
  };

  gWS.onDeviceState = ^(NSString *udid, BOOL banned) {
    if (banned) {
      UI_MAIN(^{
        MenuEnsureState(NO);
        sDidRequestInitialOpen = NO;

        if (!gAppInBackground) {
          g_savedKey.clear();
          NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
          [ud removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
          [ud setBool:YES forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
          [ud synchronize];
          DismissPersistentKeyAlert();
        }
      });
    }
  };

  gWS.onErrorMsg = ^(NSString *code) {
    if ([code isEqualToString:OBFNS("INVALID_KEY")]) {
      UI_MAIN(^{
        MenuEnsureState(NO);
        sDidRequestInitialOpen = NO;

        if (!gAppInBackground) {
          g_savedKey.clear();
          NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
          [ud removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
          [ud setBool:YES forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
          [ud synchronize];
          DismissPersistentKeyAlert();
        }
      });
    }
  };

  gWS.onShowKeysChange = ^(BOOL show) {
    UI_MAIN(^{
      if (gAppInBackground) return;
      if (gWSExiting) return;

      gWSShowKeysWanted = show;
      if (show && [gWS isSessionReady]) {
        ShowPersistentKeyAlert(gWS.keyID ?: @"");
      } else {
        DismissPersistentKeyAlert();
      }
    });
  };

  // ÍCONES DO SERVIDOR
  gWS.onIcons = ^(NSDictionary<NSString *, NSString *> *iconsMap) {
    _InitRequiredIconsOnce();
    NSDictionary<NSString *, NSNumber *> *nm = IconNameMap();
    __block BOOL iconsChanged = NO;

    [iconsMap enumerateKeysAndObjectsUsingBlock:^(NSString *name, id obj, BOOL *stop) {
      NSString *b64 = ([obj isKindOfClass:NSString.class] ? (NSString *)obj : nil);
      if (b64.length == 0) return;
      NSNumber *nk = nm[name];
      if (!nk) return;

      NSString *prevB64 = IconRegistryGetB64((IconKey)nk.integerValue);
      if (![b64 isEqualToString:prevB64]) {
        iconsChanged = YES;
        IconRegistrySetB64((IconKey)nk.integerValue, b64);
      }
      [gReadyIconNames addObject:name];
    }];

    UI_MAIN(^{
      _MaybeSetupMenuAfterAssets();
      if (gAssetsReady && iconsChanged && gMenu) {
        [gMenu refreshSidebarIcons];
      }
    });
  };

  [gWS connect];
  sDidRequestInitialOpen = NO;
}

static void showLoginAlert(void) {
    ShowPromptMoniteRuntime(OBFNS("Free Fire"),
                            OBFNS("Enter your access credentials"),
                            OBFNS("Enter your key"),
                            OBFNS("Login"),
                            ^(NSString *text){

        // se falhar, o próximo erro “puxa” o login de volta APÓS o OK
        gLoginRetryAfterError = ^{
            showLoginAlert();
        };

        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            BOOL ok = performLoginWithKey(text);
            dispatch_async(dispatch_get_main_queue(), ^{
                if (ok) {
                    gLoginRetryAfterError = nil; // não deixar retry armado
                    if (g_loginTimeoutTimer) { dispatch_source_cancel(g_loginTimeoutTimer); g_loginTimeoutTimer = nil; }
                    connectWS(text);
                } else {
                    // NÃO chama showLoginAlert aqui.
                    // O erro (ShowErrorAlert) vai mostrar OK e depois chama retry.
                }
            });
        });
    });
}

__attribute__((always_inline, visibility("hidden")))
static void __checkAccessAndMaybeExit(void) {
    static std::once_flag curl_once;
    std::call_once(curl_once, [](){ curl_global_init(CURL_GLOBAL_DEFAULT); });

    const char *kCurrentUpdateC = OBF_C("1.3.0-FFProduct");

    NSUserDefaults *defs = NSUserDefaults.standardUserDefaults;
    NSString *udid      = [defs stringForKey:[NSString stringWithUTF8String:OBF_C("UDID")]];
    NSString *sessionId = [defs stringForKey:[NSString stringWithUTF8String:OBF_C("SessionID")]];
    if (sessionId.length == 0) sessionId = [NSUUID UUID].UUIDString;

    nlohmann::json payload;
    payload[OBF_C("id")]             = udid.length ? [udid UTF8String] : "";
    payload[OBF_C("session_id")]     = [sessionId UTF8String];
    payload[OBF_C("game")]           = OBF_C("Free Fire IPA");
    payload[OBF_C("game_uid")]       = OBF_C("071cc6923055f97ff1bac0fb50f711abff2d2c1d");
    payload[OBF_C("current_update")] = kCurrentUpdateC;
    payload[OBF_C("ts")]             = (long)[[NSDate date] timeIntervalSince1970];

    std::string jsonStr = payload.dump();

    char   encryptedBase64[2048] = {0};
    size_t out_len = sizeof(encryptedBase64);
    if (!encrypt_and_package((const uint8_t*)jsonStr.data(), jsonStr.size(),
                             kMoniteUDIDKey, encryptedBase64, &out_len)) {
        monite_silent_die();
    }

    std::string responsePayload;
    struct curl_slist *hdr = nullptr;
    hdr = curl_slist_append(hdr, OBF_C("Content-Type: text/plain"));
    hdr = curl_slist_append(hdr, OBF_C("User-Agent: Monite-RemoteGate/1.0"));

    CURL *curl = curl_easy_init();
    if (!curl) { curl_slist_free_all(hdr); monite_silent_die(); }

    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, hdr);
    curl_easy_setopt(curl, CURLOPT_VERBOSE, 0L);
    curl_easy_setopt(curl, CURLOPT_SSL_VERIFYPEER, 0L);
    curl_easy_setopt(curl, CURLOPT_SSL_VERIFYHOST, 0L);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT, 10L);
    curl_easy_setopt(curl, CURLOPT_CONNECTTIMEOUT, 5L);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, monite_write_cb);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &responsePayload);

    curl_easy_setopt(curl, CURLOPT_URL, OBF_C("https://api-clients.monite.net/control/freefire5"));
    curl_easy_setopt(curl, CURLOPT_POSTFIELDS, encryptedBase64);
    curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE, (long)out_len);

    CURLcode res = curl_easy_perform(curl);
    curl_slist_free_all(hdr);
    curl_easy_cleanup(curl);
    if (res != CURLE_OK) {
        monite_silent_die();
    }

    uint8_t decrypted[2048] = {0};
    size_t  decLen = sizeof(decrypted);
    if (!decrypt_and_validate((const uint8_t*)responsePayload.data(), responsePayload.size(),
                              kMoniteUDIDKey, decrypted, &decLen)) {
        monite_silent_die();
    }
    decrypted[std::min(decLen, sizeof(decrypted)-1)] = '\0';

    try {
        nlohmann::json j = nlohmann::json::parse((char*)decrypted, (char*)decrypted + decLen);
        bool ok      = j.value(OBF_C("success"), false);
        bool allowed = j.value(OBF_C("allowed"), false);
        if (!(ok && allowed)) {
            monite_silent_die();
        }
    } catch (...) {
        monite_silent_die();
    }
}

std::string sha256(const void* data, size_t len) {
    unsigned char hash[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data, (CC_LONG)len, hash);
    std::ostringstream ss;
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; ++i)
        ss << std::hex << std::setw(2) << std::setfill('0') << (int)hash[i];
    return ss.str();
}

bool read_exact_macho_header(const char* path, std::vector<uint8_t>& out_header) {
    FILE* file = fopen(path, "rb");
    if (!file) return false;

    struct mach_header_64 mh;
    if (fread(&mh, 1, sizeof(mh), file) != sizeof(mh)) {
        fclose(file);
        return false;
    }

    if (mh.magic != MH_MAGIC_64) {
        fclose(file);
        return false;
    }

    const size_t headerBaseSize = sizeof(struct mach_header_64);
    std::vector<uint8_t> result((uint8_t*)&mh, (uint8_t*)&mh + headerBaseSize);

    for (uint32_t i = 0; i < mh.ncmds; ++i) {
        long cmdStart = ftell(file);

        struct load_command lc;
        if (fread(&lc, 1, sizeof(lc), file) != sizeof(lc)) break;

        fseek(file, cmdStart, SEEK_SET);

        std::vector<uint8_t> cmdData(lc.cmdsize);
        if (fread(cmdData.data(), 1, lc.cmdsize, file) != lc.cmdsize) break;

        if (lc.cmd == LC_SEGMENT_64) {
            const segment_command_64* seg = reinterpret_cast<const segment_command_64*>(cmdData.data());

            if (strncmp(seg->segname, "__LINKEDIT", 16) != 0) {
                result.insert(result.end(), cmdData.begin(), cmdData.end());
            }
        }
    }

    fclose(file);
    out_header = std::move(result);
    return true;
}

uint32_t (*p_dyld_image_count)(void);
const char* (*p_dyld_get_image_name)(uint32_t);
char* (*p_strstr)(const char*, const char*);
#define XOR_KEY 0xFA

std::string decode_xor(const uint8_t* data) {
    std::string out;
    for (int i = 0; data[i] != 0x00; ++i)
        out += (char)(data[i] ^ XOR_KEY);
    return out;
}

std::vector<std::string> getDecodedFrameworkNames() {
    std::vector<std::string> names;
    names.reserve(framework_size);

    for (int i = 0; i < framework_size; ++i) {
        std::string s;
        for (int j = 0; framework_names[i][j] != 0x00; ++j) {
            s += (char)(framework_names[i][j] ^ XOR_KEY);
        }
        names.push_back(std::move(s));
    }
    return names;
}

std::vector<std::string> getDecodedFrameworkHashes() {
    std::vector<std::string> hashes;
    hashes.reserve(framework_size);

    for (int i = 0; i < framework_size; ++i) {
        std::string s;
        for (int j = 0; framework_hashes[i][j] != 0x00; ++j) {
            s += (char)(framework_hashes[i][j] ^ XOR_KEY);
        }
        hashes.push_back(std::move(s));
    }
    return hashes;
}

bool validateLoadedFrameworks() {
    //NSString *fileName = @"log_name.txt";
    //NSURL *docURL = [[[NSFileManager defaultManager]
    //                  URLsForDirectory:NSDocumentDirectory
    //                  inDomains:NSUserDomainMask] firstObject];
    //docURL = [docURL URLByAppendingPathComponent:fileName];
    //const char *file_path = [docURL fileSystemRepresentation];

    //FILE *fp = fopen(file_path, "w");
    //if (!fp) {
    //    return false;
    //}
    bool perform_check = true;
    std::string claw = "Frameworks/Monite.dylib";

    const char* main_image = _dyld_get_image_name(0);
    std::string mainPath = main_image ? main_image : "";
    std::string mainDir = mainPath.substr(0, mainPath.rfind('/'));
    
    std::vector<uint8_t> header;
    if (read_exact_macho_header(main_image, header)) {
        std::string realHash = sha256(header.data(), header.size());
        std::string expectedMainHash = decode_xor(main_exec_hash);

        if (realHash != expectedMainHash) {
            //fprintf(fp, "Main exec hash mismatch:\nReal: %s\nExp:  %s\n", realHash.c_str(), expectedMainHash.c_str());
            return !perform_check;
        }
    } else {
        //fprintf(fp, "Failed to read main header\n");
        return !perform_check;
    }

    std::unordered_map<std::string, std::string> expectedFrameworks;
    auto names = getDecodedFrameworkNames();
    auto hashes = getDecodedFrameworkHashes();
    for (int i = 0; i < framework_size; ++i) {
        expectedFrameworks[names[i]] = hashes[i];
    }
    int matched = 0;

    uint32_t imageCount = p_dyld_image_count();
    for (uint32_t i = 1; i < imageCount; ++i) {
        const char* imageName = p_dyld_get_image_name(i);
        if (!imageName) continue;

        std::string fullPath(imageName);
        if (fullPath.find(mainDir) != 0) continue;

        std::string relativePath = fullPath.substr(mainDir.length() + 1);
        if (p_strstr(relativePath.c_str(), claw.c_str())) {
            matched++;
            continue;
        }
        auto it = expectedFrameworks.find(relativePath);
        if (it == expectedFrameworks.end()) {
            //fprintf(fp, "lib: %s not found!\n", relativePath.c_str());
            //fclose(fp);
            return !perform_check;
        }

        std::vector<uint8_t> headerData;
        if (!read_exact_macho_header(fullPath.c_str(), headerData)) {
            //fprintf(fp, "failed read lib: %s", relativePath.c_str());
            continue;
        }

        std::string hash = sha256(headerData.data(), headerData.size());

        if (hash != it->second) {
            //fprintf(fp, "lib %s has wrong hash: %s(expected: %s)", relativePath.c_str(), hash.c_str(), it->second.c_str());
            //fclose(fp);
            return !perform_check;
        }

        matched++;
    }
    //fprintf(fp, "Check: %u/%u\n", matched, framework_size);
    //fclose(fp);
    if (matched != framework_size) {
        return !perform_check;
    }

    return true;
}

static NSString *AppDisplayName(void) {
    NSDictionary *info  = NSBundle.mainBundle.infoDictionary ?: @{};
    NSDictionary *linfo = NSBundle.mainBundle.localizedInfoDictionary ?: @{};

    static NSString *kCFBundleDisplayName = nil;
    static NSString *kCFBundleName        = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        kCFBundleDisplayName = OBFNS("CFBundleDisplayName");
        kCFBundleName        = OBFNS("CFBundleName");
    });

    NSString *name = linfo[kCFBundleDisplayName];
    if (!name.length) name = info[kCFBundleDisplayName];
    if (!name.length) name = info[kCFBundleName];
    return name ?: @"";
}

static BOOL validateBundleAppNameOrDie(void) {
    NSString *expectedBundle = OBFNS("com.dts.freefireth");
    NSString *expectedName   = OBFNS("Free Fire");

    NSString *bundleID = NSBundle.mainBundle.bundleIdentifier ?: @"";
    NSString *appName  = AppDisplayName();

    NSString *fatalMsgCommon = OBFNS(
        "Game configuration has been altered and this is not allowed for security reasons.\n"
        "Review your installation and reinstall correctly without modifying anything.\n"
        "Ensure you only have the IPA installed and not the original App Store version."
    );

    if (![bundleID isEqualToString:expectedBundle]) {
        ShowFatalAlertAndDie(OBFNS("Error"), fatalMsgCommon, 4, 8, NO);
        return NO;
    }
    if (![appName isEqualToString:expectedName]) {
        ShowFatalAlertAndDie(OBFNS("Error"), fatalMsgCommon, 4, 8, NO);
        return NO;
    }
    return YES;
}

static inline UIViewController *MoniteTopMostVC(void) {
    UIWindow *key = UIApplication.sharedApplication.keyWindow;
    if (!key) {
        for (UIWindow *w in UIApplication.sharedApplication.windows) {
            if (!w.hidden && w.alpha > 0.01 && w.rootViewController) { key = w; break; }
        }
    }
    UIViewController *vc = key.rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    return vc;
}

static inline BOOL MoniteVCShowsDone(UIViewController *vc) {
    if (!vc) return NO;
    if ([vc isKindOfClass:UIAlertController.class]) {
        UIAlertController *a = (UIAlertController *)vc;
        if ([a.title isKindOfClass:NSString.class] && [a.title isEqualToString:OBFNS("Done")]) return YES;
        for (UIAlertAction *ac in a.actions) {
            if ([ac.title isKindOfClass:NSString.class] && [ac.title isEqualToString:OBFNS("Done")]) return YES;
        }
    }
    UIViewController *probe = vc;
    if ([vc isKindOfClass:UINavigationController.class]) {
        probe = ((UINavigationController *)vc).topViewController;
    }

    if (probe) {
        UIBarButtonItem *r = probe.navigationItem.rightBarButtonItem;
        UIBarButtonItem *l = probe.navigationItem.leftBarButtonItem;
        if ([r.title isKindOfClass:NSString.class] && [r.title isEqualToString:OBFNS("Done")]) return YES;
        if ([l.title isKindOfClass:NSString.class] && [l.title isEqualToString:OBFNS("Done")]) return YES;
    }

    return NO;
}

static inline BOOL MoniteHasSystemDoneUI(void) {
    UIViewController *top = MoniteTopMostVC();
    if (MoniteVCShowsDone(top)) return YES;
    UIViewController *root = UIApplication.sharedApplication.keyWindow.rootViewController;
    if (MoniteVCShowsDone(root)) return YES;

    return NO;
}

static dispatch_source_t s_postFilesGateTimer = NULL;
static dispatch_source_t s_postFilesTimeoutTimer = NULL;

static void MoniteProceedWhenSafe_ConstantCheck(void (^block)(void)) {
    if (s_postFilesGateTimer) {
        dispatch_source_cancel(s_postFilesGateTimer);
        s_postFilesGateTimer = NULL;
    }
    if (s_postFilesTimeoutTimer) {
        dispatch_source_cancel(s_postFilesTimeoutTimer);
        s_postFilesTimeoutTimer = NULL;
    }

    UI_MAIN(^{
        s_postFilesGateTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        if (!s_postFilesGateTimer) {
            if (block) block();
            return;
        }

        dispatch_source_set_timer(s_postFilesGateTimer,
                                  dispatch_time(DISPATCH_TIME_NOW, 0),
                                  (int64_t)(0.5 * NSEC_PER_SEC),
                                  (int64_t)(0.1 * NSEC_PER_SEC));

        dispatch_source_set_event_handler(s_postFilesGateTimer, ^{
            if (MoniteHasSystemDoneUI()) return;

            dispatch_source_cancel(s_postFilesGateTimer);
            s_postFilesGateTimer = NULL;

            if (s_postFilesTimeoutTimer) {
                dispatch_source_cancel(s_postFilesTimeoutTimer);
                s_postFilesTimeoutTimer = NULL;
            }

            if (block) block();
        });

        dispatch_resume(s_postFilesGateTimer);

        uint32_t delay = (arc4random_uniform(16) + 15);
        s_postFilesTimeoutTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
        if (s_postFilesTimeoutTimer) {
            dispatch_source_set_timer(s_postFilesTimeoutTimer,
                                      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                                      DISPATCH_TIME_FOREVER,
                                      (int64_t)(0.1 * NSEC_PER_SEC));

            dispatch_source_set_event_handler(s_postFilesTimeoutTimer, ^{
                if (s_postFilesGateTimer) {
                    monite_silent_die();
                    dispatch_source_cancel(s_postFilesGateTimer);
                    s_postFilesGateTimer = NULL;
                }
                dispatch_source_cancel(s_postFilesTimeoutTimer);
                s_postFilesTimeoutTimer = NULL;
            });

            dispatch_resume(s_postFilesTimeoutTimer);
        }
    });
}

static void StartOfflineMoniteBootstrap(void) {
    static BOOL started = NO;
    if (started) return;

    UIWindow *win = ActiveWindow();
    if (!win || GetUnityFrameworkBaseAddr() == 0) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(500 * NSEC_PER_MSEC)),
                       dispatch_get_main_queue(), ^{
            StartOfflineMoniteBootstrap();
        });
        return;
    }

    started = YES;
    g_plan = "pro";
    g_savedKey = "FFTH-1.132.1";
    registerAppLifecycleObservers();

    static BOOL startedLoop = NO;
    if (!startedLoop) {
        startedLoop = YES;
        CADisplayLink *dl = [CADisplayLink displayLinkWithTarget:
                             [NSBlockOperation blockOperationWithBlock:^{ runAimbotLoop(nil); }]
                                                        selector:@selector(main)];
        if (@available(iOS 10.0, *)) {
            dl.preferredFramesPerSecond = 60;
        }
        [dl addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }

    gIconsReady = YES;
    gAssetsReady = YES;
    if (!gDidAutoOpenOnce) {
        gDidAutoOpenOnce = YES;
        gLocalWantsOpen = YES;
    }
    setupMenu();
}

__attribute__((constructor))
static void INIT_PATCH_NAME(void) {
    g_plan = "pro";
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        StartOfflineMoniteBootstrap();
    });
}

#pragma clang diagnostic pop
