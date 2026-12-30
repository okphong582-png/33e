#import "HHProcessList.h"
#import "HHCrash.h"

#import <sys/sysctl.h>
#import <sys/types.h>
#import <sys/param.h>
#import <string.h>

#ifndef MAXCOMLEN
#define MAXCOMLEN 16
#endif

// libproc.h is not shipped in the iOS SDK; declare the two queries we need.
extern int proc_listallpids(void *buffer, int buffersize);
extern int proc_name(int pid, void *buffer, uint32_t buffersize);
extern int proc_pidpath(int pid, void *buffer, uint32_t buffersize);

@implementation HHProcessList

+ (NSArray<NSDictionary *> *)fromSysctl {
    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0};
    size_t len = 0;
    if (sysctl(mib, 4, NULL, &len, NULL, 0) != 0 || len == 0) return @[];
    NSMutableData *data = [NSMutableData dataWithLength:len];
    if (sysctl(mib, 4, data.mutableBytes, &len, NULL, 0) != 0) return @[];

    NSUInteger count = len / sizeof(struct kinfo_proc);
    struct kinfo_proc *procs = (struct kinfo_proc *)data.bytes;
    NSMutableArray<NSDictionary *> *out = [NSMutableArray arrayWithCapacity:count];

    for (NSUInteger i = 0; i < count; i++) {
        struct kinfo_proc *p = &procs[i];
        pid_t pid = p->kp_proc.p_pid;
        if (pid <= 0) continue;
        char comm[MAXCOMLEN + 1] = {0};
        memcpy(comm, p->kp_proc.p_comm, MAXCOMLEN);
        if (comm[0] == 0) {
            char tmp[2 * MAXPATHLEN] = {0};
            if (proc_name(pid, tmp, sizeof(tmp)) > 0) {
                strncpy(comm, tmp, MAXCOMLEN);
            }
        }
        NSString *name = comm[0] ? [NSString stringWithUTF8String:comm] : @"?";
        char pathbuf[2 * MAXPATHLEN] = {0};
        NSString *path = nil;
        if (proc_pidpath(pid, pathbuf, sizeof(pathbuf)) > 0) {
            path = [NSString stringWithUTF8String:pathbuf];
        }
        [out addObject:@{
            @"pid": @(pid),
            @"ppid": @(p->kp_eproc.e_ppid),
            @"uid": @(p->kp_eproc.e_ucred.cr_uid),
            @"name": name,
            @"path": path ?: @"",
        }];
    }
    return out;
}

+ (NSArray<NSDictionary *> *)fromPidList {
    int cap = 4096;
    pid_t *pids = malloc(sizeof(pid_t) * cap);
    if (pids == NULL) return @[];
    int n = proc_listallpids(pids, (int)(sizeof(pid_t) * cap));
    if (n <= 0) {
        free(pids);
        return @[];
    }
    NSMutableArray<NSDictionary *> *out = [NSMutableArray array];
    for (int i = 0; i < n; i++) {
        pid_t pid = pids[i];
        if (pid <= 0) continue;
        char comm[2 * MAXPATHLEN] = {0};
        NSString *name = proc_name(pid, comm, sizeof(comm)) > 0
            ? [NSString stringWithUTF8String:comm] : @"?";
        char pathbuf[2 * MAXPATHLEN] = {0};
        NSString *path = proc_pidpath(pid, pathbuf, sizeof(pathbuf)) > 0
            ? [NSString stringWithUTF8String:pathbuf] : @"";
        [out addObject:@{
            @"pid": @(pid),
            @"ppid": @(0),
            @"uid": @(-1),
            @"name": name ?: @"?",
            @"path": path ?: @"",
        }];
    }
    free(pids);
    return out;
}

+ (NSArray<NSDictionary *> *)snapshot {
    NSArray *list = [self fromSysctl];
    if (list.count == 0) list = [self fromPidList];
    NSArray *sorted = [list sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"pid"] compare:b[@"pid"]];
    }];
    HHLogLine(@"proc: enumerated %lu entries (sysctl=%s)", (unsigned long)sorted.count,
              list.count ? "yes" : "no");
    return sorted;
}

+ (NSString *)format:(NSArray<NSDictionary *> *)list {
    NSMutableString *out = [NSMutableString string];
    [out appendFormat:@"# %lu processes  (iOS %@)\n", (unsigned long)list.count,
     NSProcessInfo.processInfo.operatingSystemVersionString];
    for (NSDictionary *p in list) {
        [out appendFormat:@"%5d  ppid=%5d  uid=%5d  %@  %@\n",
         [p[@"pid"] intValue], [p[@"ppid"] intValue], [p[@"uid"] intValue],
         p[@"name"], p[@"path"] ?: @""];
    }
    return out;
}

+ (void)writeReport:(NSArray<NSDictionary *> *)list {
    NSString *file = [[HHLogPath() stringByDeletingLastPathComponent]
                      stringByAppendingPathComponent:@"procs.txt"];
    NSError *err = nil;
    [[self format:list] writeToFile:file atomically:YES
                           encoding:NSUTF8StringEncoding error:&err];
    if (err) HHLogLine(@"proc: write %@ failed: %@", file, err.localizedDescription);
}

+ (NSString *)report {
    NSArray<NSDictionary *> *list = [self snapshot];
    [self writeReport:list];
    return [self format:list];
}

@end
