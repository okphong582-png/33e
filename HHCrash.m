#import "HHCrash.h"
#import <UIKit/UIKit.h>

#include <execinfo.h>
#include <signal.h>
#include <stdio.h>
#include <stdarg.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/stat.h>

static int gFd = -1;
static char gPath[1024] = {0};
static id gExceptionHandler = nil;

// Log writer: every line used to be write()+fsync() on the calling thread.
// During krw_init / RemoteCall that is hundreds of fsyncs, which froze the UI.
// Now lines are queued and flushed by one serial queue, fsync at most 4x/s.
static NSMutableArray *gPending = nil;
static NSLock *gLock = nil;
static dispatch_queue_t gWriter = NULL;
static BOOL gFlushScheduled = NO;
static BOOL gTeardownRan = NO;

// Implemented in HHKernel.m. Restores the kernel socket queue through
// krw_deinit before the process dies, so no sbflush panic can follow.
extern void HHOnFatalTeardown(void);

static void raw_write(const char *s, size_t n) {
    if (gFd >= 0) write(gFd, s, n);
}

static void raw_line(const char *s) {
    if (gFd < 0) return;
    write(gFd, s, strlen(s));
    write(gFd, "\n", 1);
}

static void open_log(void) {
    if (gFd >= 0) return;
    @autoreleasepool {
        NSString *dir = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
        if (dir.length == 0) dir = NSTemporaryDirectory();
        NSString *p = [dir stringByAppendingPathComponent:@"hoangha.log"];

        struct stat st;
        if (stat(p.fileSystemRepresentation, &st) == 0 && st.st_size > 1024 * 1024) {
            NSString *old = [dir stringByAppendingPathComponent:@"hoangha.prev.log"];
            rename(p.fileSystemRepresentation, old.fileSystemRepresentation);
        }

        strncpy(gPath, p.fileSystemRepresentation, sizeof(gPath) - 1);
        gFd = open(gPath, O_WRONLY | O_CREAT | O_APPEND, 0644);
    }
}

NSString *HHLogPath(void) {
    open_log();
    return gPath[0] ? [NSString stringWithUTF8String:gPath] : @"(no log path)";
}

static void flush_pending(void) {
    if (!gLock) return;
    NSArray *batch = nil;
    [gLock lock];
    if (gPending.count) {
        batch = [gPending copy];
        [gPending removeAllObjects];
    }
    gFlushScheduled = NO;
    [gLock unlock];
    if (!batch.count) return;
    @autoreleasepool {
        NSString *joined = [batch componentsJoinedByString:@""];
        const char *utf8 = joined.UTF8String;
        if (utf8) raw_write(utf8, strlen(utf8));
        if (gFd >= 0) fsync(gFd);
    }
}

void HHLogFlushNow(void) {
    if (!gWriter) { flush_pending(); return; }
    dispatch_sync(gWriter, ^{ flush_pending(); });
}

void HHLogLine(NSString *fmt, ...) {
    open_log();
    va_list ap;
    va_start(ap, fmt);
    NSString *body = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);

    static NSDateFormatter *f = nil;
    static time_t lastSecond = 0;
    static char stamp[16] = {0};
    time_t now = time(NULL);
    if (now != lastSecond) {
        lastSecond = now;
        if (!f) {
            f = [[NSDateFormatter alloc] init];
            f.dateFormat = @"HH:mm:ss";
        }
        strncpy(stamp, [f stringFromDate:[NSDate date]].UTF8String ?: "??:??:??", sizeof(stamp) - 1);
    }
    NSString *line = [NSString stringWithFormat:@"[%s] %@\n", stamp, body];

    if (!gLock) gLock = [[NSLock alloc] init];
    if (!gPending) gPending = [[NSMutableArray alloc] init];
    if (!gWriter) gWriter = dispatch_queue_create("hoangha.log", DISPATCH_QUEUE_SERIAL);

    BOOL schedule = NO;
    [gLock lock];
    if (gPending.count > 2000) [gPending removeObjectAtIndex:0];
    [gPending addObject:line];
    if (!gFlushScheduled) { gFlushScheduled = YES; schedule = YES; }
    [gLock unlock];

    if (schedule) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), gWriter, ^{
            flush_pending();
        });
    }
}

static void dump_symbols(void) {
    void *frames[64];
    int n = backtrace(frames, 64);
    char **syms = backtrace_symbols(frames, n);
    if (!syms) return;
    for (int i = 0; i < n && i < 40; i++) raw_line(syms[i]);
    free(syms);
}

static void signal_handler(int sig) {
    char buf[256];
    int n = snprintf(buf, sizeof(buf), "\n=== FATAL SIGNAL %d (%s) ===\n", sig,
                     sig == SIGSEGV ? "SIGSEGV" :
                     sig == SIGABRT ? "SIGABRT" :
                     sig == SIGBUS  ? "SIGBUS"  :
                     sig == SIGILL  ? "SIGILL"  :
                     sig == SIGTRAP ? "SIGTRAP" :
                     sig == SIGFPE  ? "SIGFPE"  : "signal");
    if (n > 0) raw_write(buf, (size_t)n);
    dump_symbols();
    raw_line("=== END TRACE ===");
    if (gFd >= 0) fsync(gFd);

    // Restore the kernel socket queue before the process image goes away.
    // Without this, the closing socket gets flushed with 6 injected words in
    // its receive queue -> "sbflush" kernel panic -> phone reboots.
    if (!gTeardownRan) {
        gTeardownRan = YES;
        raw_line("teardown: restoring kernel queue before die");
        HHOnFatalTeardown();
        if (gFd >= 0) fsync(gFd);
    }

    signal(sig, SIG_DFL);
    raise(sig);
}

static void exception_handler(NSException *e) {
    if (!gTeardownRan) {
        gTeardownRan = YES;
        HHOnFatalTeardown();
    }
    @try {
        NSString *msg = [NSString stringWithFormat:@"\n=== UNCAUGHT EXCEPTION: %@: %@ ===\n%@\n=== END ===\n",
                         e.name, e.reason,
                         [[e callStackSymbols] componentsJoinedByString:@"\n"]];
        const char *utf8 = msg.UTF8String;
        if (utf8) raw_write(utf8, strlen(utf8));
        if (gFd >= 0) fsync(gFd);
    } @catch (__unused NSException *ignored) {
    }
}

static void atexit_handler_c(void) {
    if (gTeardownRan) return;
    gTeardownRan = YES;
    HHOnFatalTeardown();
    flush_pending();
}

void HHLogInstallCrashHandlers(void) {
    open_log();
    raw_line("\n================ APP LAUNCH ================");

    static int installed = 0;
    if (installed) return;
    installed = 1;

    NSSetUncaughtExceptionHandler(&exception_handler);
    gExceptionHandler = [NSNull null];

    int sigs[] = {SIGSEGV, SIGABRT, SIGBUS, SIGILL, SIGTRAP, SIGFPE};
    for (unsigned i = 0; i < sizeof(sigs) / sizeof(sigs[0]); i++) {
        signal(sigs[i], signal_handler);
    }

    // Normal exit path (app quits, or iOS tears down a suspended app).
    atexit(atexit_handler_c);
}
