#import "MizzeMenuPrefs.h"
#include "MizzeHUDModeHandoff.h"
#import "MizzeIntegrity.h"
#import "MizzeLicense.h"
#include "MizzeSessionFD.h"
#include "../esp/Core/MizzeGameProfile.h"
// ============================================================
// _0xHAPP827.mm
// main() entry point
// BẢN ĐÃ XÓA AUTH SERVER (UUID check, performRuntimeCheck)
// GIỮ LẠI: FishHook restore, AntiHook, ProxyCheck, HUD spawn
// ============================================================

#import <notify.h>
#import "rootless.h"
#import <mach-o/dyld.h>
#import <sys/utsname.h>
#import <objc/runtime.h>
#import <mach-o/loader.h>
#import <mach-o/arch.h>
#include <uuid/uuid.h>
#include <string.h>
#include "KabraxHide.h"

#import "HUDHelper.h"
#import "HUDMainApplicationDelegate.h"
#import "TSEventFetcher.h"
#import "BackboardServices.h"
#import "AXEventRepresentation.h"
#import "UIApplication+Private.h"
#import "mahoa.h"
#import "MizzeArmor.h"
#import "MizzeAntiDebug.h"
#import <dlfcn.h>

// ============================================================
// MACRO JUNK CODE (giữ nguyên để tránh bị reverse)
// ============================================================
#define _JUNK1() do { for (int _i=0; _i<10; _i++) { _i = _i; } } while(0)
#define _JUNK2(x) do { if ((x) == 0) { (void)(x); } } while(0)
#define _JUNK3() do { @try { } @catch(id e) { } } while(0)
#define _JUNK4() do { usleep(0); } while(0)
#define _JUNK5(x) do { volatile long _tmp = (long)(x); _tmp = _tmp + 1; } while(0)

// ============================================================
// EXTERN: Touch callback từ HUD
// ============================================================
extern BOOL HUDFloatButtonHandleTouch(CGPoint screenPoint, UITouchPhase phase, NSInteger pointerId);

// ============================================================
// LẤY MODEL THIẾT BỊ
// ============================================================
NSString *mDeviceModel(void) {
    struct utsname systemInfo;
    uname(&systemInfo);
    return [NSString stringWithCString:systemInfo.machine encoding:NSUTF8StringEncoding];
}

// ============================================================
// [REMOVED] _0x7C3A - Lấy UUID từ Mach-O
// [REMOVED] _0xB1F4 - Lấy UUID app
// [REMOVED] performRuntimeCheck - Check UUID với server
// [REMOVED] _0x2873DAH - Timer check server
// ============================================================

// ============================================================
// HUD EVENT CALLBACK - Xử lý touch từ hệ thống
// ============================================================
void _HUDEventCallback(void *target, void *refcon, IOHIDServiceRef service, IOHIDEventRef event)
{
    @autoreleasepool {
    static UIApplication *app = [UIApplication sharedApplication];

    if (@available(iOS 15.1, *)) {}
    else {
        [app _enqueueHIDEvent:event];
    }

    BOOL shouldUseAXEvent = YES;

    BOOL isExactly15 = NO;
    static NSOperatingSystemVersion version = [[NSProcessInfo processInfo] operatingSystemVersion];
    if (version.majorVersion == 15 && version.minorVersion == 0 && version.patchVersion == 0) {
        NSString *deviceModel = mDeviceModel();
        if (![deviceModel hasPrefix:@"iPhone13,"] && ![deviceModel hasPrefix:@"iPhone14,"]) {
            isExactly15 = YES;
        }
    }

    if (@available(iOS 15.0, *)) {
        shouldUseAXEvent = !isExactly15;
    } else {
        shouldUseAXEvent = NO;
    }

    if (shouldUseAXEvent)
    {
        static Class AXEventRepresentationCls = nil;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            [[NSBundle bundleWithPath:@"/System/Library/PrivateFrameworks/AccessibilityUtilities.framework"] load];
            AXEventRepresentationCls = objc_getClass("AXEventRepresentation");
        });

        AXEventRepresentation *rep = [AXEventRepresentationCls
            representationWithHIDEvent:event
            hidStreamIdentifier:@"UIApplicationEvents"];
        if (!rep || ![[[rep handInfo] paths] count]) return;

        {
            void (^handleTouch)(void) = ^(void) {
                @autoreleasepool {
                // The HUD window is created after online verification completes.
                // Native _UIRootWindow is attached to an unassociated scene and
                // need not appear in UIApplication.windows. The delegate owns
                // the actual window and checks readiness/license itself.

                UITouchPhase phase;
                if ([rep isTouchDown])
                    phase = UITouchPhaseBegan;
                else if ([rep isMove])
                    phase = UITouchPhaseMoved;
                else if ([rep isCancel])
                    phase = UITouchPhaseCancelled;
                else if ([rep isLift] || [rep isInRange] || [rep isInRangeLift])
                    phase = UITouchPhaseEnded;
                else return;

                NSInteger pointerId = [[[[rep handInfo] paths] firstObject] pathIdentity];
                CGPoint loc = [rep location];

                // The menu handles its own controls. Unconsumed events belong
                // to the foreground app, which already receives the original
                // HID event. Synthesizing them in the HUD instead generated
                // private UIKit touches for every game movement/fire gesture.
                HUDFloatButtonHandleTouch(loc, phase, pointerId);
                }
            };

            if ([NSThread isMainThread]) {
                handleTouch();
            } else {
                dispatch_async(dispatch_get_main_queue(), handleTouch);
            }
        }
    }
    }
}

// ============================================================
// MAIN
// ============================================================
int main(int argc, char *argv[])
{
    @autoreleasepool
    {
        if (argc <= 1) {
            // Chạy app chính (không phải HUD)
            return UIApplicationMain(argc, argv, @"MainApplication", @"MainApplicationDelegate");
        }

        if (strcmp(argv[1], "-hud") == 0)
        {
            // ================================================
            // CHẠY HUD PROCESS
            // ================================================
            const int sessionFD=(argc==3||argc==4||argc==5)?MizzeSessionDescriptor(argv[2]):-1;
            MizzeHUDModeHandoff::Mode aimMode = MizzeHUDModeHandoff::Mode::Off;
            if(argc==5&&!MizzeHUDModeHandoff::ParseMode(argv[4],aimMode))return 77;
            if(argc>=4){
                if(!strcmp(argv[3],"th-1.132.1"))MizzeGameProfile::Select(true);
                else if(!strcmp(argv[3],"vn-1.134.1"))MizzeGameProfile::Select(false);
                else return 77;
            }
            if(sessionFD<3)return 77;
            if(getuid()!=0||getgid()!=0){RequestExitHUDWithMessage(@"Runtime jailbreak chưa cấp quyền root cho menu.");return 77;}
            HUDMarkStarting();
            MizzeAntiDebug::EngageDenyAttachOnce();
            if(!MizzeLicenseImportSession(sessionFD)){RequestExitHUDWithMessage(@"Không nhận được phiên mở menu. Vui lòng xác minh lại key.");return 77;}
            HUDMarkStage(@"Đang kiểm tra ứng dụng mở nút nổi…");
            // Consume the bounded pipe handoff before the full integrity scan.
            // Imported data grants no access; preflight and online renewal follow.
            if(!MizzeIntegrityPreflight(YES)){RequestExitHUDWithMessage(MizzeIntegrityMessage());return 77;}

            if(argc==5){
                MizzeHUDModeHandoff::ApplyMode(aimMode,
                    []{MizzePrepareMenuPrefs();MizzePrepareCompactPrefs();},
                    [](MizzeHUDModeHandoff::Mode mode){
                        if(mode==MizzeHUDModeHandoff::Mode::Head){
                            ESPPrefsSetFloat(@"AimType",0);ESPPrefsSetFloat(@"AimActivation",1);ESPPrefsSetBool(@"SilentAim",NO);
                        }else if(mode==MizzeHUDModeHandoff::Mode::Neck){
                            ESPPrefsSetFloat(@"AimType",1);ESPPrefsSetFloat(@"AimActivation",1);ESPPrefsSetBool(@"SilentAim",NO);
                        }else if(mode==MizzeHUDModeHandoff::Mode::Silent){
                            ESPPrefsSetFloat(@"AimType",2);ESPPrefsSetFloat(@"AimActivation",0);ESPPrefsSetBool(@"SilentAim",YES);
                        }else{
                            ESPPrefsSetFloat(@"AimType",2);ESPPrefsSetFloat(@"AimActivation",0);ESPPrefsSetBool(@"SilentAim",NO);
                        }
                        ESPPrefsSync();
                    });
            }

            [UIScreen initialize];
            CFRunLoopGetCurrent();

            GSInitialize();
            BKSDisplayServicesStart();
            UIApplicationInitialize();

            UIApplicationInstantiateSingleton(objc_getClass("HUDMainApplication"));
            static id<UIApplicationDelegate> appDelegate = [[objc_getClass("HUDMainApplicationDelegate") alloc] init];
            [UIApplication.sharedApplication setDelegate:appDelegate];
            [UIApplication.sharedApplication _accessibilityInit];

            [NSRunLoop currentRunLoop];
            BKSHIDEventRegisterEventCallback(_HUDEventCallback);

            if (@available(iOS 15.0, *)) {
                GSEventInitialize(0);
                GSEventPushRunLoopMode(kCFRunLoopDefaultMode);
            }

            [UIApplication.sharedApplication __completeAndRunAsPlugin];

            static int _springboardBootToken;
            notify_register_dispatch("SBSpringBoardDidLaunchNotification",
                                     &_springboardBootToken,
                                     dispatch_get_main_queue(),
                                     ^(int token) {
                (void)token;
                [(HUDMainApplicationDelegate *)appDelegate restoreWindowHosting];
            });

            CFRunLoopRun();
            return EXIT_SUCCESS;
        }
    }
}
