#import "HHRemoteCall.h"
#import "HHCrash.h"
#import "remotecall/duo_milestone.h"
#import "remotecall/demo_target.h"
#import "remotecall/remotecall.h"
#import "remotecall/rc_compat.h"
#import "remotecall/bulk_session_lease.h"

@interface HHRemoteCall ()
@property (nonatomic, assign) BOOL running;
@end

@implementation HHRemoteCall

- (void)log:(NSString *)line {
    HHLogLine(@"rc: %@", line);
    if (self.logger) self.logger(line);
}

- (void)startWithCompletion:(void (^)(BOOL ok, NSString *message))completion {
    if (self.running) {
        if (completion) completion(YES, @"RemoteCall already running");
        return;
    }
    self.running = YES;
    __weak typeof(self) weakSelf = self;

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *message = @"RemoteCall OK";
        BOOL passed = NO;
        @try {
            passed = [weakSelf runOnce:&message];
        } @catch (NSException *e) {
            message = [NSString stringWithFormat:@"exception %@: %@", e.name, e.reason];
        }
        weakSelf.running = NO;
        [weakSelf log:message];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(passed, message);
        });
    });
}

// 39-bit kernel (A13 and earlier): legacy single-call RemoteCall path.
- (BOOL)runLegacy:(NSString **)message {
    NSString *error = nil;
    if (!RCBulkSessionAdmit(&error)) {
        *message = [NSString stringWithFormat:@"bulk session: %@", error ?: @"refused"];
        return NO;
    }
    if (!rc_compat_init()) {
        *message = @"legacy rc_compat_init failed";
        return NO;
    }
    if (!RCBulkSessionBegin(&error)) {
        *message = [NSString stringWithFormat:@"bulk session begin: %@", error ?: @"unknown"];
        return NO;
    }

    __weak typeof(self) weakSelf = self;
    rc_set_surface_id(self.surfaceID);
    NSDate *t0 = [NSDate date];
    int rc = rc_run(^(NSInteger stage) {
        NSTimeInterval dt = -[t0 timeIntervalSinceNow];
        [weakSelf log:[NSString stringWithFormat:@"legacy stage %ld (+%.0fs)",
                        (long)stage, dt]];
    });

    NSString *endError = nil;
    RCBulkSessionEnd(&endError);
    if (rc != 0) {
        *message = [NSString stringWithFormat:@"legacy RemoteCall failed rc=%d", rc];
        return NO;
    }
    *message = @"legacy RemoteCall overlay installed in SpringBoard";
    return YES;
}

- (BOOL)runOnce:(NSString **)message {
    NSString *resolveError = nil;
    BOOL resolved = NO;
    @try {
        resolved = RCDemoResolveTarget(&resolveError);
    } @catch (NSException *e) {
        resolveError = [NSString stringWithFormat:@"exception %@", e.reason];
    }
    RCDemoTarget target = RCDemoCurrentTarget();

    if (resolved && target == RCDemoTargetDuo) {
        if (!krw_duo_remotecall_milestone_is_supported()) {
            *message = [NSString stringWithFormat:
                @"duo layout resolve failed: %@", resolveError ?: @"unsupported"];
            return NO;
        }

        RCDuoWorkerIOPrepareLocalToken();
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            RCDuoWorkerIOServer();
        });

        RCDuoWorkerIO io = {.fd = -1};
        NSError *error = nil;
        BOOL connected = RCDuoWorkerIOConnect(&io, NULL, &error);
        if (!connected) {
            *message = [NSString stringWithFormat:@"worker io connect failed: %@",
                        error.localizedDescription ?: @"unknown"];
            return NO;
        }
        BOOL attached = krw_duo_attach_worker_io(&io, &error);
        if (!attached) {
            *message = [NSString stringWithFormat:@"worker io attach failed: %@",
                        error.localizedDescription ?: @"unknown"];
            if (io.fd >= 0 && !krw_duo_worker_io_quarantined()) {
                RCDuoWorkerIOQuiesce(&io, NULL);
                RCDuoWorkerIOClose(&io);
            }
            return NO;
        }

        __weak typeof(self) weakSelf = self;
        krw_duo_set_surface_id(self.surfaceID);
        BOOL passed = krw_duo_remote_call(^(NSInteger stage) {
            [weakSelf log:[NSString stringWithFormat:@"RemoteCall stage %ld", (long)stage]];
        }, ^(NSString *line) {
            [weakSelf log:line];
        }, &error);

        krw_duo_detach_worker_io();
        if (io.fd >= 0 && !krw_duo_worker_io_quarantined()) {
            RCDuoWorkerIOQuiesce(&io, NULL);
            RCDuoWorkerIOClose(&io);
        }

        if (!passed) {
            *message = [NSString stringWithFormat:@"RemoteCall failed: %@",
                        error.localizedDescription ?: @"unknown"];
        }
        return passed;
    }

    // Legacy (39-bit) layout, or Duo unavailable: use the classic path.
    return [self runLegacy:message];
}

- (void)stop {
    self.running = NO;
}

@end
