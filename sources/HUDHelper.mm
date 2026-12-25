#import "HUDHelper.h"
#import "MizzeMenuPrefs.h"
#include "MizzeHUDModeHandoff.h"
#import "MizzeLicense.h"
#import "MizzeLeaseAccess.h"
#import <QuartzCore/QuartzCore.h>

#import "rootless.h"
#import "../esp/Core/libproc.h"
#import <spawn.h>
#import <notify.h>
#import <sys/wait.h>
#import <signal.h>
#import <errno.h>
#import <limits.h>
#import <unistd.h>
#import <stdlib.h>
#import <string.h>
#import <fcntl.h>
#import <mach/mach.h>
#include "../esp/Core/MizzeGameProfile.h"
#include <atomic>
#include <vector>
#include <string>
#include <dlfcn.h>
#import <Security/Security.h>
#import <UIKit/UIKit.h>
#include "MizzeSpawnPolicy.h"
#include "MizzeImageGuard.h"

extern "C" char **environ;
extern "C" int posix_spawnattr_set_persona_np(const posix_spawnattr_t *, uid_t, uint32_t);
extern "C" int posix_spawnattr_set_persona_uid_np(const posix_spawnattr_t *, uid_t);
extern "C" int posix_spawnattr_set_persona_gid_np(const posix_spawnattr_t *, uid_t);

static pid_t spawnedHUD = 0;
static std::atomic<bool> windowReady{false};
static void WriteStatus(NSString *state, NSString *message, pid_t pid);
static NSString *StatusPath(void) { return [ROOT_PATH_NS(PID_PATH) stringByAppendingString:@".state.plist"]; }
static NSString *HealthPath(void) { return [ROOT_PATH_NS(PID_PATH) stringByAppendingString:@".health.plist"]; }
static NSDictionary *ReadStatus(void) { return [NSDictionary dictionaryWithContentsOfFile:StatusPath()] ?: @{}; }
static pid_t ReadPID(void) {
    NSString *text = [NSString stringWithContentsOfFile:ROOT_PATH_NS(PID_PATH) encoding:NSUTF8StringEncoding error:nil];
    long long value = 0;
    NSScanner *scanner = [NSScanner scannerWithString:text ?: @""];
    if (![scanner scanLongLong:&value] || !scanner.isAtEnd || value <= 1 || value > INT_MAX) return 0;
    return (pid_t)value;
}
static BOOL ProcessAlive(pid_t pid) {
    if (pid <= 1) return NO;
    if (pid == spawnedHUD) {
        int status = 0;
        if (waitpid(pid, &status, WNOHANG) == pid) {
            spawnedHUD = 0;
            NSDictionary *saved = ReadStatus();
            if ([saved[@"state"] isEqual:@"ready"] || [saved[@"state"] isEqual:@"starting"]) {
                NSString *message;
                if (WIFSIGNALED(status)) {
                    message = [NSString stringWithFormat:@"Tiến trình menu bị dừng bởi signal %d. Gửi mã này để kiểm tra lỗi.", WTERMSIG(status)];
                } else {
                    message = [NSString stringWithFormat:@"Tiến trình menu kết thúc (exit %d).", WIFEXITED(status) ? WEXITSTATUS(status) : -1];
                }
                WriteStatus(@"failed", message, 0);
            }
            return NO;
        }
    }
    return kill(pid, 0) == 0 || errno == EPERM;
}
static BOOL IsOurHUD(pid_t pid) {
    if (pid <= 1 || pid == getpid() || !ProcessAlive(pid)) return NO;
    char path[PATH_MAX] = {0};
    if (proc_pidpath(pid, path, sizeof(path)) <= 0) return pid == spawnedHUD;
    NSString *candidate = [[NSString stringWithUTF8String:path] stringByResolvingSymlinksInPath];
    return [candidate isEqualToString:[NSBundle.mainBundle.executablePath stringByResolvingSymlinksInPath]];
}
static void WriteStatus(NSString *state, NSString *message, pid_t pid) {
    NSDictionary *value = @{@"state":state, @"message":message ?: @"", @"pid":@(pid)};
    [value writeToFile:StatusPath() atomically:YES];
}
BOOL HUDStartFailed(void){if(spawnedHUD>1)ProcessAlive(spawnedHUD);NSString *state=ReadStatus()[@"state"];return [state isEqual:@"failed"]||[state isEqual:@"stopped"];}
BOOL IsHUDEnabled(void) {
    if(spawnedHUD>1)ProcessAlive(spawnedHUD);
    NSDictionary *status = ReadStatus();
    pid_t pid = ReadPID();
    return [status[@"state"] isEqual:@"ready"] && [status[@"pid"] intValue] == pid && IsOurHUD(pid);
}
NSString *HUDLastStatusMessage(void) {
    if(spawnedHUD>1)ProcessAlive(spawnedHUD);
    BOOL running = IsOurHUD(ReadPID());
    NSDictionary *status = ReadStatus();
    if (([status[@"state"] isEqual:@"ready"] || [status[@"state"] isEqual:@"starting"]) &&
        !running) {
        NSDictionary *health = [NSDictionary dictionaryWithContentsOfFile:HealthPath()];
        if ([health[@"pid"] intValue] == [status[@"pid"] intValue]) {
            return [NSString stringWithFormat:@"Menu dừng ngoài dự kiến. Lần cuối: %.0f MB, %.1f ms/khung, %@.",
                    [health[@"memoryMB"] doubleValue], [health[@"frameMS"] doubleValue], health[@"aim"] ?: @"chờ dữ liệu"];
        }
        return @"Tiến trình menu dừng ngoài dự kiến; chưa có mã lỗi từ iOS. Bấm Start để mở lại.";
    }
    NSString *current = [status[@"message"] isKindOfClass:NSString.class] ? status[@"message"] : @"Menu chưa khởi động.";
    NSDictionary *lastAim = [NSDictionary dictionaryWithContentsOfFile:[StatusPath() stringByAppendingString:@".attempt.plist"]];
    BOOL haveAttempt = [lastAim[@"pid"] intValue] == ReadPID();
    if (!haveAttempt) lastAim = [NSDictionary dictionaryWithContentsOfFile:[StatusPath() stringByAppendingString:@".aim.plist"]];
    if (running && [lastAim[@"pid"] intValue] == ReadPID() && [lastAim[@"message"] isKindOfClass:NSString.class]) {
        NSTimeInterval age = MAX(0, NSDate.date.timeIntervalSince1970 - [lastAim[@"time"] doubleValue]);
        return [NSString stringWithFormat:@"%@\n\n%@, %.0f giây trước\n%@", current,
                haveAttempt ? @"Lần aim kích hoạt gần nhất" : @"Trong trận", age, lastAim[@"message"]];
    }
    return current;
}
// Query the running process, not merely the entitlement XML shipped in the IPA.
static int RuntimePersonaPermission(){
 using Create=CFTypeRef(*)(CFAllocatorRef);using Copy=CFTypeRef(*)(CFTypeRef,CFStringRef,CFErrorRef*);
 auto create=(Create)dlsym(RTLD_DEFAULT,"SecTaskCreateFromSelf");auto copy=(Copy)dlsym(RTLD_DEFAULT,"SecTaskCopyValueForEntitlement");
 if(!create||!copy)return -2;CFTypeRef task=create(kCFAllocatorDefault);if(!task)return -2;
 CFErrorRef error=nullptr;CFTypeRef value=copy(task,CFSTR("com.apple.private.persona-mgmt"),&error);int result=error?-2:-1;
 if(error)CFRelease(error);
 if(value){if(CFGetTypeID(value)==CFBooleanGetTypeID())result=CFBooleanGetValue((CFBooleanRef)value)?1:0;CFRelease(value);}CFRelease(task);return result;
}
using DopamineTrust=int(*)(const char*);
using DopaminePersonaFix=int(*)(int,uid_t,gid_t);
struct SpawnRuntime {DopamineTrust trust=nullptr;DopaminePersonaFix personaFix=nullptr;};
static SpawnRuntime LoadSpawnRuntime(){
 SpawnRuntime api{(DopamineTrust)dlsym(RTLD_DEFAULT,"jbclient_trust_file_by_path"),(DopaminePersonaFix)dlsym(RTLD_DEFAULT,"jbclient_persona_fix")};
 if(api.trust&&api.personaFix)return api;
 static void *retained=nullptr;
 if(retained){api.trust=(DopamineTrust)dlsym(retained,"jbclient_trust_file_by_path");api.personaFix=(DopaminePersonaFix)dlsym(retained,"jbclient_persona_fix");return api;}
 NSMutableOrderedSet<NSString*> *paths=[NSMutableOrderedSet orderedSet];
 auto root=[&](NSString *base){for(NSString *tail in @[@"basebin/libjailbreak.dylib",@"usr/lib/libjailbreak.dylib",@"usr/lib/libjailbreak.roothide.dylib"])[paths addObject:[base stringByAppendingPathComponent:tail]];};
 root([NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@".jbroot"]);root(@"/var/jb");root(@"/.jbroot");root(@"/");
 for(NSString *container in @[@"/var/containers/Bundle/Application",@"/var/mobile/Containers/Shared/AppGroup"])
  for(NSString *entry in [NSFileManager.defaultManager contentsOfDirectoryAtPath:container error:nil])if([entry hasPrefix:@".jbroot-"])root([container stringByAppendingPathComponent:entry]);
 for(NSString *path in paths){
  if(![NSFileManager.defaultManager fileExistsAtPath:path]||!MizzeApproveKernelLibrary(path.fileSystemRepresentation))continue;
  void *handle=dlopen(path.fileSystemRepresentation,RTLD_NOW|RTLD_LOCAL);if(!handle)continue;
  auto trust=(DopamineTrust)dlsym(handle,"jbclient_trust_file_by_path");auto fix=(DopaminePersonaFix)dlsym(handle,"jbclient_persona_fix");
  if(trust||fix){retained=handle;if(trust)api.trust=trust;if(fix)api.personaFix=fix;return api;}dlclose(handle);
 }
 return api;
}
static bool RootHideHidesMizze(){
 NSMutableArray<NSString*>* roots=[NSMutableArray arrayWithObjects:[NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:@".jbroot"],@"/var/jb",@"/.jbroot",nil];
 for(NSString *container in @[@"/var/containers/Bundle/Application",@"/var/mobile/Containers/Shared/AppGroup"])
  for(NSString *entry in [NSFileManager.defaultManager contentsOfDirectoryAtPath:container error:nil])if([entry hasPrefix:@".jbroot-"])[roots addObject:[container stringByAppendingPathComponent:entry]];
 for(NSString *root in roots){
  NSDictionary *config=[NSDictionary dictionaryWithContentsOfFile:[root stringByAppendingPathComponent:@"var/mobile/Library/RootHide/RootHideConfig.plist"]];
  id apps=config[@"appconfig"];id hidden=[apps isKindOfClass:NSDictionary.class]?apps[NSBundle.mainBundle.bundleIdentifier]:nil;
  if([hidden isKindOfClass:NSNumber.class]&&[hidden boolValue])return true;
 }return false;
}
static BOOL StartError(NSError **error, int code, NSString *message) {
    WriteStatus(@"failed", message, 0);
    if (error) *error = [NSError errorWithDomain:@"HoanghaHUD" code:code userInfo:@{NSLocalizedDescriptionKey:message}];
    return NO;
}
BOOL StartHUD(NSError **error) {
    MizzeLeaseAccess access{};
    MizzeLicenseCopyAccess(MizzeMenu|MizzeKernel,&access);
    if (!MizzeAccessValid(access,MizzeMenu|MizzeKernel,MizzeLeaseNow())) return StartError(error,401,@"Cần xác minh key trước khi mở menu.");
    if (IsOurHUD(ReadPID()) || IsOurHUD(spawnedHUD)) return YES;
    if(RootHideHidesMizze())return StartError(error,403,@"RootHide đang ẩn jailbreak cho Mizze. Tắt ẩn cho Mizze Kernel trong Blacklist của RootHide, đóng hẳn Mizze rồi mở lại. Bản này hỗ trợ runtime RootHide khi tắt ẩn.");
    NSString *executable = NSBundle.mainBundle.executablePath;
    if (!executable.length) return StartError(error, 3, @"Không tìm thấy file chạy của ứng dụng.");

    int destroyToken = 0;
    if (notify_register_check(NOTIFY_DESTROY_HUD, &destroyToken) == NOTIFY_STATUS_OK) {
        notify_set_state(destroyToken, 0);
        notify_cancel(destroyToken);
    }

    NSData *session=MizzeLicenseExportSession();
    if(!session.length || session.length>8192) return StartError(error,401,@"Phiên không hợp lệ.");
    int channel[2]; if(pipe(channel)) return StartError(error,errno,@"Không tạo được phiên menu.");
    fcntl(channel[0],F_SETFD,FD_CLOEXEC);fcntl(channel[1],F_SETFD,FD_CLOEXEC);
    uint32_t count=(uint32_t)session.length;
    BOOL sent=write(channel[1],&count,sizeof(count))==sizeof(count)&&write(channel[1],session.bytes,count)==count;
    close(channel[1]);if(!sent){close(channel[0]);return StartError(error,1,@"Không chuyển được phiên menu.");}
    posix_spawnattr_t attr;
    int result = posix_spawnattr_init(&attr);
    if (result != 0) {close(channel[0]);return StartError(error,result,@"Không tạo được tiến trình menu.");}
    const int personaPermission=RuntimePersonaPermission();
    const SpawnRuntime runtime=LoadSpawnRuntime();
    const int trustResult=runtime.trust?runtime.trust(executable.fileSystemRepresentation):-999;
    const auto os=NSProcessInfo.processInfo.operatingSystemVersion;
    const bool modern=MizzeSpawnPolicy::NeedsPersonaFix((int)os.majorVersion,(int)os.minorVersion,getuid());
    const bool bridge=modern&&runtime.personaFix;
    int fixResult=-999;
    const char *stage="persona";
    result = posix_spawnattr_set_persona_np(&attr, 99, 1);
    if (!result) {stage="persona-uid";result = posix_spawnattr_set_persona_uid_np(&attr, bridge?getuid():0);}
    if (!result) {stage="persona-gid";result = posix_spawnattr_set_persona_gid_np(&attr, bridge?getgid():0);}
    if (!result) {stage="pgroup";result = posix_spawnattr_setpgroup(&attr, 0);}
    if (!result) {stage="flags";result = posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP|(bridge?POSIX_SPAWN_START_SUSPENDED:0));}
    if (!result) {
        unlink([ROOT_PATH_NS(PID_PATH) fileSystemRepresentation]);
        WriteStatus(@"starting", @"Đang mở menu và kiểm tra phiên…", 0);
        char descriptor[24];snprintf(descriptor,sizeof(descriptor),"%d",channel[0]);
        const auto aimType = AimModePolicy::ReadType(ESPPrefsFloat(@"AimType", 2));
        const auto handoffMode = !MizzeAimEnabled() ? MizzeHUDModeHandoff::Mode::Off :
            (aimType == AimModePolicy::Type::Head ? MizzeHUDModeHandoff::Mode::Head :
            (aimType == AimModePolicy::Type::Neck ? MizzeHUDModeHandoff::Mode::Neck :
                                                     MizzeHUDModeHandoff::Mode::Silent));
        const char *args[] = {executable.fileSystemRepresentation, "-hud", descriptor, MizzeGameProfile::ID(), MizzeHUDModeHandoff::ModeToken(handoffMode), NULL};
        // Preserve the reference launcher: no spawn file actions. The private
        // pipe itself is inherited only during this spawn; no credential in argv/env.
        stage="session-fd";
        const int flags=fcntl(channel[0],F_GETFD);
        if(flags<0||fcntl(channel[0],F_SETFD,flags&~FD_CLOEXEC))result=errno;
        else {
            stage="posix_spawn";
            result = posix_spawn(&spawnedHUD, executable.fileSystemRepresentation, NULL, &attr, (char **)args, environ);
            fcntl(channel[0],F_SETFD,flags);
            if(!result&&bridge){
                stage="dopamine-persona-fix";
                result=MizzeSpawnPolicy::FinishSuspended(spawnedHUD,
                    [&](int pid){fixResult=runtime.personaFix(pid,0,0);return fixResult?EPERM:0;},
                    [&](int pid){stage="resume-root-menu";return kill(pid,SIGCONT)==0?0:errno;},
                    [&](int pid){kill(pid,SIGKILL);int status=0;waitpid(pid,&status,WNOHANG);spawnedHUD=0;});
            }
        }
    }
    posix_spawnattr_destroy(&attr);
    close(channel[0]);
    if (result != 0) {
        spawnedHUD = 0;
        NSString *detail=[NSString stringWithFormat:@"Không mở được menu (%s/%d: %s).",stage,result,strerror(result)];
        if(result==EPERM||result==EACCES)detail=[detail stringByAppendingFormat:@" [P=%d uid=%u trust=%d fix=%d API=%d iOS=%@]. %@",personaPermission,(unsigned)geteuid(),trustResult,fixResult,runtime.personaFix?1:0,UIDevice.currentDevice.systemVersion,modern&&!runtime.personaFix?@"Runtime jailbreak chưa cung cấp jbclient_persona_fix cho iOS 17.6+. Cần bản Dopamine có API này hoặc bật nạp runtime jailbreak cho Mizze.":@"Chưa cấp được quyền root cho tiến trình menu. Gửi dòng mã này để kiểm tra."];
        return StartError(error,result,detail);
    }
    return YES;
}
void StopHUDWithMessage(NSString *message) {
    pid_t pid = ReadPID();
    int destroyToken = 0;
    if (notify_register_check(NOTIFY_DESTROY_HUD, &destroyToken) == NOTIFY_STATUS_OK) {
        notify_set_state(destroyToken, 1);
        notify_post(NOTIFY_DESTROY_HUD);
        notify_cancel(destroyToken);
    } else {
        notify_post(NOTIFY_DESTROY_HUD);
    }
    if (IsOurHUD(pid)) kill(pid, SIGTERM);
    if (spawnedHUD != pid && IsOurHUD(spawnedHUD)) kill(spawnedHUD, SIGTERM);
    if (spawnedHUD > 1) { int status; waitpid(spawnedHUD, &status, WNOHANG); }
    spawnedHUD = 0;
    unlink([ROOT_PATH_NS(PID_PATH) fileSystemRepresentation]);
    WriteStatus(@"stopped", message ?: @"Menu đã dừng.", 0);
}
void StopHUD(void) { StopHUDWithMessage(@"Menu đã dừng."); }
static void HUDUncaughtException(NSException *exception) {
    WriteStatus(@"failed", [NSString stringWithFormat:@"Menu gặp lỗi %@. Gửi tên lỗi này để kiểm tra.", exception.name], 0);
}
void HUDMarkStarting(void) {
    windowReady.store(false);
    NSSetUncaughtExceptionHandler(HUDUncaughtException);
    [[NSString stringWithFormat:@"%d", getpid()] writeToFile:ROOT_PATH_NS(PID_PATH) atomically:YES encoding:NSUTF8StringEncoding error:nil];
    WriteStatus(@"starting", @"Đang khởi động menu kernel…", getpid());
}
void HUDMarkStage(NSString *message){static NSString *previous=nil;if(windowReady.load()||[previous isEqual:message])return;previous=[message copy];WriteStatus(@"starting",message,getpid());}
void HUDMarkReady(void) { windowReady.store(true);WriteStatus(@"ready", @"Nút Mizze đang chạy. Chạm để mở menu.", getpid()); }
void HUDMarkRecovering(void) {windowReady.store(false);WriteStatus(@"starting",@"Đang xác minh lại và khôi phục cửa sổ menu…",getpid());}
static dispatch_queue_t HUDFileIOQueue(void) {
    static dispatch_queue_t q = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dispatch_queue_attr_t attr = dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0);
        q = dispatch_queue_create("com.mizze.hud.io", attr);
    });
    return q;
}
void HUDUpdateKernelStatus(NSString *message) {
    if(!windowReady.load())return;
    static NSString *previous = nil;
    static CFAbsoluteTime lastWrite = 0;
    @synchronized(NSFileManager.defaultManager) {
        CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
        if ([previous isEqualToString:message] || now - lastWrite < 1) return;
        previous = [message copy];
        lastWrite = now;
        NSString *state = windowReady.load()?@"ready":@"starting";
        NSString *msg = [message copy];
        pid_t pid = getpid();
        dispatch_async(HUDFileIOQueue(), ^{ WriteStatus(state, msg, pid); });
    }
}
NSString *HUDAimStatusMessage(void) {
    NSDictionary *record=[NSDictionary dictionaryWithContentsOfFile:[StatusPath() stringByAppendingString:@".aim.plist"]];
    NSString *message=record[@"message"];pid_t pid=ReadPID();
    if(![message isKindOfClass:NSString.class]||!message.length)return @"Chưa có log aim. Mở game, bật Silent và thử bắn.";
    if(pid<=1||[record[@"pid"] intValue]!=pid)return @"Chưa có log của lần chạy này. Nhấn Bắt đầu rồi thử bắn trong game.";
    double age=MAX(0,NSDate.date.timeIntervalSince1970-[record[@"time"] doubleValue]);
    return [NSString stringWithFormat:@"Bản ghi gần nhất: %.0f giây trước\n%@",age,message];
}
void HUDRecordAimStatus(NSString *message, BOOL activated) {
    static CFAbsoluteTime lastWrite = 0;
    static CFAbsoluteTime lastAttempt = 0;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    const BOOL writeAttempt = activated && (now - lastAttempt >= 1);
    const BOOL writeAim = (now - lastWrite >= 1);
    if (!writeAttempt && !writeAim) return;
    if (writeAttempt) lastAttempt = now;
    if (writeAim) lastWrite = now;
    NSString *msgCopy = [message copy];
    NSNumber *pidNum = @(getpid());
    NSNumber *tsNum = @(NSDate.date.timeIntervalSince1970);
    dispatch_async(HUDFileIOQueue(), ^{
        NSDictionary *rec = @{@"pid":pidNum, @"time":tsNum, @"message":msgCopy ?: @""};
        if (writeAttempt) [rec writeToFile:[StatusPath() stringByAppendingString:@".attempt.plist"] atomically:YES];
        if (writeAim) [rec writeToFile:[StatusPath() stringByAppendingString:@".aim.plist"] atomically:YES];
    });
}
void HUDRecordFrame(double milliseconds, int players, NSString *aimState) {
    static NSTimeInterval nextSample = 0;
    const NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (now < nextSample) return;
    nextSample = now + 5;
    mach_task_basic_info_data_t info = {};
    mach_msg_type_number_t count = MACH_TASK_BASIC_INFO_COUNT;
    const BOOL haveMemory = task_info(mach_task_self(), MACH_TASK_BASIC_INFO, (task_info_t)&info, &count) == KERN_SUCCESS;
    NSDictionary *sample = @{@"pid":@(getpid()), @"frameMS":@(milliseconds),
        @"memoryMB":@(haveMemory ? info.resident_size / (1024.0 * 1024.0) : 0),
        @"players":@(players), @"aim":aimState ?: @"chờ dữ liệu"};
    dispatch_async(HUDFileIOQueue(), ^{
        [sample writeToFile:HealthPath() atomically:YES];
    });
}
void RequestExitHUDWithMessage(NSString *message) {
    if (ReadPID() == getpid()) {
        WriteStatus(@"stopped", message ?: @"Menu đã dừng.", 0);
        unlink([ROOT_PATH_NS(PID_PATH) fileSystemRepresentation]);
    }
    exit(0);
}
void RequestExitHUD(void) { RequestExitHUDWithMessage(@"Menu đã dừng."); }
void _0xFFFADK2(BOOL enabled) { if (enabled) StartHUD(NULL); else StopHUD(); }
