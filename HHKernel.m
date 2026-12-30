#import "HHKernel.h"
#import "krw.h"

// Called from atexit / fatal-signal / uncaught-exception paths (see HHCrash.m).
// Purpose: restore the kernel socket receive queue exactly once, so that the
// app image (and its fds) can die without a sbflush kernel panic.
void HHOnFatalTeardown(void) {
    static volatile int running = 0;
    if (running) return;
    running = 1;
    @try {
        if (krw_is_ready()) krw_deinit();
    } @catch (__unused NSException *e) {
    }
    running = 0;
}

@interface HHKernel ()
@property (nonatomic, strong) dispatch_queue_t worker;
@property (nonatomic, assign, readwrite) BOOL ready;
@property (nonatomic, assign, readwrite) BOOL busy;
@end

@implementation HHKernel

- (instancetype)init {
    self = [super init];
    if (self) {
        _worker = dispatch_queue_create("hoangha.krw", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (void)log:(NSString *)line {
    if (line.length && self.logger) self.logger(line);
}

- (BOOL)isSupportedOSVersion {
    NSOperatingSystemVersion v = NSProcessInfo.processInfo.operatingSystemVersion;
    // Terminus ANE primitive covers iOS 27.0 .. 27.2.1 (fixed in 27.3 beta 1).
    if (v.majorVersion == 27 && v.minorVersion <= 2) return YES;
    return NO;
}

- (void)startWithCompletion:(void (^)(BOOL, NSString *))completion {
    if (self.busy) {
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(NO, @"kernel init already in progress");
            });
        }
        return;
    }
    if (self.ready && krw_is_ready()) {
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(YES, @"kernel read/write already active");
            });
        }
        return;
    }

    self.busy = YES;
    NSOperatingSystemVersion v = NSProcessInfo.processInfo.operatingSystemVersion;
    NSString *ver = [NSString stringWithFormat:@"%ld.%ld.%ld",
                     (long)v.majorVersion, (long)v.minorVersion, (long)v.patchVersion];
    [self log:[NSString stringWithFormat:@"kernel: iOS %@ (supported 27.0-27.2.1)", ver]];
    if (![self isSupportedOSVersion]) {
        [self log:@"kernel: WARNING unsupported iOS version, attempting anyway"];
    }
    [self log:@"kernel: resolving KASLR + preparing ANE primitive (may take a while)"];
    [self log:@"kernel: keep the app in foreground during init"];

    __weak typeof(self) weakSelf = self;
    dispatch_async(self.worker, ^{
        krw_log_block_t logger = ^(NSString *line) {
            [weakSelf log:line];
        };
        [weakSelf log:@"[BOOT] phase 1-3 krw_init..."];
        int status = krw_init(logger);
        if (status != KRWStatusOK || !krw_is_ready()) {
            NSString *message = krw_last_error();
            if (!message.length) message = @"KRW initialization failed";
            dispatch_async(dispatch_get_main_queue(), ^{
                weakSelf.busy = NO;
                weakSelf.ready = NO;
                if (completion) completion(NO, message);
            });
            return;
        }
        KRWInfo info = krw_info();
        uint32_t kmagic = 0;
        int rrc = (info.kernelBase != 0) ? krw_kreadbuf(info.kernelBase, &kmagic, sizeof(kmagic)) : -1;
        [weakSelf log:[NSString stringWithFormat:@"[BOOT] 6/6 verified: kbase=0x%llx slide=0x%llx magic=0x%08x rc=%d pid=%d",
                       info.kernelBase, info.kernelSlide, kmagic, rrc, (int)getpid()]];
        NSString *message = [NSString stringWithFormat:
            @"kernel base %#llx  slide %#llx", info.kernelBase, info.kernelSlide];
        dispatch_async(dispatch_get_main_queue(), ^{
            weakSelf.busy = NO;
            weakSelf.ready = YES;
            if (completion) completion(YES, message);
        });
    });
}

- (void)stopWithCompletion:(void (^)(BOOL, NSString *))completion {
    if (self.busy) {
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(NO, @"kernel busy");
            });
        }
        return;
    }
    self.busy = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_async(self.worker, ^{
        int status = krw_deinit();
        NSString *message = status == KRWStatusOK ? @"kernel stopped" : krw_last_error();
        dispatch_async(dispatch_get_main_queue(), ^{
            weakSelf.busy = NO;
            weakSelf.ready = (status == KRWStatusOK) ? NO : weakSelf.ready;
            if (completion) completion(status == KRWStatusOK, message ?: @"");
        });
    });
}

- (void)stopSynchronously {
    if (!self.ready && !krw_is_ready()) return;
    dispatch_sync(self.worker, ^{
        krw_deinit();
    });
    self.ready = NO;
    self.busy = NO;
}

@end
