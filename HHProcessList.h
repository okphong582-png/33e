#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Enumerates the processes running on the device and writes the list to
/// Documents/procs.txt. Uses sysctl(KERN_PROC_ALL) first, then falls back to
/// proc_listallpids()+proc_name() if the sysctl is filtered by the sandbox.
/// Names are best-effort: a process owned by another user may come back with
/// an empty name on locked-down builds.
@interface HHProcessList : NSObject

/// Sorted by pid ascending. Each entry:
///   pid (NSNumber), ppid (NSNumber), uid (NSNumber), name (NSString), path (NSString, optional)
+ (NSArray<NSDictionary *> *)snapshot;

/// Text report, one process per line. Written to Documents/procs.txt.
+ (NSString *)report;

/// Formats + writes the given snapshot to Documents/procs.txt.
+ (void)writeReport:(NSArray<NSDictionary *> *)list;

@end

NS_ASSUME_NONNULL_END
