#import "MizzeStreamer.h"
#import "MizzeLicense.h"
#import "MizzeLeaseAccess.h"
#import "UIView+SecureView.h"
#include "MizzeCapturePolicy.h"
#include "MizzeArmor.h"
#import <QuartzCore/QuartzCore.h>
#import <notify.h>
#include <atomic>
static std::atomic<bool> enabled{false},captureDirty{true},windowHosted{false};
static std::atomic<MizzeCaptureStatus> localStatus{MizzeCaptureStatus::Pending},remoteStatus{MizzeCaptureStatus::Pending};
static __weak UIWindow *overlay,*appWindow;
static int token=0,statusToken=0;
static void Subscribe(){static dispatch_once_t once;dispatch_once(&once,^{
 MIZZE_ARMOR_DECODE_CSTR(channel,"com.mizze.ffvn.streamer.privacy");
 MIZZE_ARMOR_DECODE_CSTR(statusChannel,"com.mizze.ffvn.streamer.capture-support.v2");
 if(notify_register_dispatch(channel,&token,dispatch_get_main_queue(),^(int t){uint64_t value=0;if(notify_get_state(t,&value)==NOTIFY_STATUS_OK){enabled.store(value==1);captureDirty.store(true);MizzeStreamerRefresh();}})!=NOTIFY_STATUS_OK)token=0;
 if(token){uint64_t value=0;if(notify_get_state(token,&value)==NOTIFY_STATUS_OK)enabled.store(value==1);}
 if(notify_register_dispatch(statusChannel,&statusToken,dispatch_get_main_queue(),^(int t){uint64_t value=0;if(notify_get_state(t,&value)==NOTIFY_STATUS_OK&&value<=3)remoteStatus.store((MizzeCaptureStatus)value);})!=NOTIFY_STATUS_OK)statusToken=0;
 MIZZE_ARMOR_WIPE_CSTR(channel);
 MIZZE_ARMOR_WIPE_CSTR(statusChannel);
 // Reapply compositor flags when capture changes. Do not hide local content.
 [NSNotificationCenter.defaultCenter addObserverForName:UIScreenCapturedDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n){captureDirty.store(true);MizzeStreamerRefresh();}];
});}
void MizzeStreamerInitializeLauncher(){Subscribe();NSString *k=MIZZE_ARMOR_NS("StreamerMode");MizzeStreamerSetEnabled([NSUserDefaults.standardUserDefaults objectForKey:k]?[NSUserDefaults.standardUserDefaults boolForKey:k]:YES);}
void MizzeStreamerSetEnabled(BOOL value){Subscribe();enabled.store(value);captureDirty.store(true);remoteStatus.store(MizzeCaptureStatus::Pending);NSString *k=MIZZE_ARMOR_NS("StreamerMode");[NSUserDefaults.standardUserDefaults setBool:value forKey:k];[NSUserDefaults.standardUserDefaults synchronize];if(token){MIZZE_ARMOR_DECODE_CSTR(channel,"com.mizze.ffvn.streamer.privacy");notify_set_state(token,value?1:0);notify_post(channel);MIZZE_ARMOR_WIPE_CSTR(channel);}MizzeStreamerRefresh();}
BOOL MizzeStreamerEnabled(){Subscribe();return enabled.load();}
BOOL MizzeStreamerAllowOverlay(){return YES;}
MizzeCaptureStatus MizzeStreamerCaptureStatus(){if(!enabled.load())return MizzeCaptureStatus::Off;auto local=localStatus.load(),remote=remoteStatus.load();if(local==MizzeCaptureStatus::Unavailable||remote==MizzeCaptureStatus::Unavailable)return MizzeCaptureStatus::Unavailable;return local==MizzeCaptureStatus::Requested||remote==MizzeCaptureStatus::Requested?MizzeCaptureStatus::Requested:MizzeCaptureStatus::Pending;}
static BOOL ApplyCapture(UIWindow *window,BOOL request){if(!window)return YES;BOOL applied=[window hideViewFromCapture:request];if(window.rootViewController.view)applied=[window.rootViewController.view hideViewFromCapture:request]&&applied;return applied;}
void MizzeStreamerRefresh(){
 if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{MizzeStreamerRefresh();});return;}
 UIWindow *window=overlay,*application=appWindow;
 if(captureDirty.exchange(false)){
  BOOL request=MizzeCapturePolicy::CaptureRequested(enabled.load());
  BOOL overlayApplied=ApplyCapture(window,request),appApplied=ApplyCapture(application,request);
  BOOL applied=overlayApplied&&appApplied;
  BOOL children=[UIView applyCaptureProtectionToRegisteredViews:request];if(window||application)applied=applied&&children;
  localStatus.store(!request?MizzeCaptureStatus::Off:applied?MizzeCaptureStatus::Requested:MizzeCaptureStatus::Unavailable);
  if(window&&statusToken){MIZZE_ARMOR_DECODE_CSTR(statusChannel,"com.mizze.ffvn.streamer.capture-support.v2");notify_set_state(statusToken,(uint64_t)localStatus.load());notify_post(statusChannel);MIZZE_ARMOR_WIPE_CSTR(statusChannel);}
  [CATransaction flush];
 }
 if(!window)return;
 MizzeLeaseAccess access{};MizzeLicenseCopyAccess(MizzeMenu,&access);
 BOOL licensed=MizzeAccessValid(access,MizzeMenu,MizzeLeaseNow());
 window.hidden=!(MizzeCapturePolicy::LocalVisible(licensed,enabled.load())&&windowHosted.load());
 window.userInteractionEnabled=!window.hidden;
 // The launcher window is never hidden because it lacks a license.
}
void MizzeStreamerAttachWindow(UIWindow *window){Subscribe();if(overlay!=window){overlay=window;windowHosted.store(false);captureDirty.store(true);}MizzeStreamerRefresh();}
void MizzeStreamerSetWindowHosted(BOOL value){if(windowHosted.exchange(value)!=value)MizzeStreamerRefresh();}
void MizzeStreamerAttachAppWindow(UIWindow *window){Subscribe();if(appWindow!=window){appWindow=window;captureDirty.store(true);}MizzeStreamerRefresh();}
