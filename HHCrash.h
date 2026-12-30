#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Writes to Documents/hoangha.log (visible in Files app, since
/// UIFileSharingEnabled is on) and mirrors every line to NSLog.
/// Also installs uncaught-exception and fatal-signal handlers that append
/// a trace to the same file, so a launch crash leaves evidence behind.
void HHLogInstallCrashHandlers(void);
NSString *HHLogPath(void);
void HHLogLine(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
/// Force-flush queued log lines synchronously (used before exit / teardown).
void HHLogFlushNow(void);

NS_ASSUME_NONNULL_END
