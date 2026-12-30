#import "HHGameOffsets.h"
#import "HHCrash.h"
#import "HHIl2Cpp.h"
#import "HHProcMem.h"
#import "HHVmRead.h"

#include <string.h>

static NSDictionary *gLastGameInfo = nil;

// Candidates tried in order. The first one present in allproc wins.
static NSArray<NSString *> *HHGameNames(void)
{
    return @[@"GarenaFreeFire", @"FreeFireVN", @"FreeFireMAX", @"FreeFire",
             @"FreeFireMax", @"freefireth"];
}

// dyld_all_image_infos (64-bit):
//   0x00 uint32_t version
//   0x04 uint32_t infoArrayCount
//   0x08 const dyld_image_info *infoArray
// dyld_image_info:
//   0x00 const mach_header *imageLoadAddress
//   0x08 const char *imageFilePath
//   0x10 uintptr_t imageFileModDate
static BOOL HHLooksLikeDyldInfo(NSDictionary *proc, uint64_t cand,
                                uint32_t *outCount)
{
    NSData *head = [HHProcMem readBytes:0x18 atVA:cand inProcess:proc];
    if (head.length < 0x18) return NO;
    const uint32_t *w = (const uint32_t *)head.bytes;
    uint32_t version = w[0];
    uint32_t count = w[1];
    uint64_t array = 0;
    memcpy(&array, (const uint8_t *)head.bytes + 8, 8);
    if (version < 1 || version > 128) return NO;
    if (count < 1 || count > 4096) return NO;
    if (array < 0x1000 || array >= 0x0000800000000000ULL) return NO;
    // The first image entry must point at a readable path string.
    NSData *entry = [HHProcMem readBytes:0x18 atVA:array inProcess:proc];
    if (entry.length < 0x18) return NO;
    uint64_t pathPtr = 0;
    memcpy(&pathPtr, (const uint8_t *)entry.bytes + 8, 8);
    if (pathPtr < 0x1000 || pathPtr >= 0x0000800000000000ULL) return NO;
    NSData *path = [HHProcMem readBytes:2 atVA:pathPtr inProcess:proc];
    if (path.length < 2) return NO;
    const char *p = path.bytes;
    if (p[0] != '/' && p[0] != '@') return NO;
    if (outCount) *outCount = count;
    return YES;
}

@implementation HHGameOffsets

+ (nullable NSDictionary *)attachToGame
{
    if (![HHProcMem isReady]) {
        HHLogLine(@"[GameOffsets] kernel read layer not ready yet");
        return nil;
    }
    NSDictionary *proc = [HHProcMem findProcessNamedAny:HHGameNames()];
    if (!proc) {
        HHLogLine(@"[GameOffsets] game process not found in allproc");
        return nil;
    }
    NSString *name = proc[@"name"];
    uint64_t task = [proc[@"task"] unsignedLongLongValue];
    uint64_t procAddr = [proc[@"proc"] unsignedLongLongValue];
    HHLogLine(@"[GameOffsets] GameTargetModuleBase: Attaching to '%s' via ds_attach()...",
              name.UTF8String);
    if (task == 0) {
        HHLogLine(@"[GameOffsets] ds_attach() failed: code -2 (task is null)");
        return nil;
    }

    // Scan the first 0x1000 bytes of struct task for a page-aligned user
    // pointer whose target validates as dyld_all_image_infos.
    NSData *taskMem = [HHProcMem kreadKernelBytes:0x1000 at:task];
    if (taskMem.length < 0x100) {
        HHLogLine(@"[GameOffsets] ds_attach() failed: code -3 (task unreadable)");
        return nil;
    }
    const uint8_t *b = taskMem.bytes;
    uint64_t dyldInfo = 0;
    uint32_t count = 0;
    NSUInteger tried = 0;
    for (size_t off = 0; off + 8 <= taskMem.length; off += 8) {
        uint64_t v = 0;
        memcpy(&v, b + off, 8);
        if (v < 0x1000 || v >= 0x0000800000000000ULL) continue;
        if ((v & 0xFFF) != 0) continue;
        tried++;
        uint32_t c = 0;
        if (HHLooksLikeDyldInfo(proc, v, &c)) {
            dyldInfo = v;
            count = c;
            HHLogLine(@"[DS] dyld_all_image_infos @ task+0x%zx -> 0x%llx (count=%u)",
                      off, v, c);
            break;
        }
    }
    if (!dyldInfo) {
        HHLogLine(@"[GameOffsets] ds_attach() failed: code -4 (dyld info not found, %lu candidates)",
                  (unsigned long)tried);
        return nil;
    }

    // Walk the image array: look for UnityFramework.
    NSData *head = [HHProcMem readBytes:0x18 atVA:dyldInfo inProcess:proc];
    uint64_t array = 0;
    memcpy(&array, (const uint8_t *)head.bytes + 8, 8);
    uint64_t imageBase = 0;
    NSString *imagePath = nil;
    uint32_t limit = MIN(count, 1024u);
    for (uint32_t i = 0; i < limit; i++) {
        NSData *e = [HHProcMem readBytes:0x18
                                     atVA:array + (uint64_t)i * 0x18
                                inProcess:proc];
        if (e.length < 0x18) break;
        uint64_t loadAddr = 0, pathPtr = 0;
        memcpy(&loadAddr, e.bytes, 8);
        memcpy(&pathPtr, (const uint8_t *)e.bytes + 8, 8);
        if (pathPtr < 0x1000 || pathPtr >= 0x0000800000000000ULL) continue;
        NSData *s = [HHProcMem readBytes:256 atVA:pathPtr inProcess:proc];
        if (s.length < 4) continue;
        const char *p = s.bytes;
        size_t n = strnlen(p, s.length);
        if (n < 4 || n >= 256) continue;
        NSString *path = [[NSString alloc] initWithBytes:p
                                                  length:n
                                                encoding:NSUTF8StringEncoding];
        if (!path) continue;
        if ([path containsString:@"UnityFramework"]) {
            imageBase = loadAddr;
            imagePath = path;
            break;
        }
    }
    HHLogLine(@"[DS] attached '%@' pid=%d proc=0x%llx task=0x%llx base=0x%llx",
              name, [proc[@"pid"] intValue], procAddr, task, imageBase);
    if (!imageBase) {
        HHLogLine(@"[GameOffsets] ds_attach() failed: code -5 (UnityFramework not in image list)");
        return nil;
    }
    HHLogLine(@"[GameOffsets] ds_attach() SUCCESS: PID=%d, base=0x%llx (%@)",
              [proc[@"pid"] intValue], imageBase, imagePath.lastPathComponent);
    return @{
        @"name": name,
        @"pid": proc[@"pid"] ?: @(0),
        @"proc": @(procAddr),
        @"task": @(task),
        @"dyldInfo": @(dyldInfo),
        @"imageBase": @(imageBase),
        @"imagePath": imagePath ?: @"",
    };
}

+ (nullable NSDictionary *)lastGameInfo
{
    return gLastGameInfo;
}

+ (void)writeGameProbe:(NSDictionary *)info
{
    uint64_t base = [info[@"imageBase"] unsignedLongLongValue];
    if (!base) return;
    NSData *hdr = [HHVmRead readAt:base length:64] ?: [HHProcMem readBytes:64 atVA:base inProcess:info];
    NSMutableString *hex = [NSMutableString string];
    uint32_t magic = 0, filetype = 0;
    if (hdr.length >= 64) {
        const uint8_t *bytes = (const uint8_t *)hdr.bytes;
        memcpy(&magic, bytes, 4);
        memcpy(&filetype, bytes + 12, 4);
        for (NSUInteger i = 0; i < hdr.length; i++) {
            [hex appendFormat:@"%02x", bytes[i]];
        }
    }
    NSString *ftName = (filetype == 0x2) ? @"MH_EXECUTE" :
                       (filetype == 0x6) ? @"MH_DYLIB" : @"OTHER";
    HHLogLine(@"[PROBE] imageBase=0x%llx magic=0x%08x filetype=0x%x (%@) hex=%@",
              base, magic, filetype, ftName, hex.length ? hex : @"(read failed)");

    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    if (!docs.length) return;
    NSString *probePath = [docs stringByAppendingPathComponent:@"game_probe.txt"];
    NSString *body = [NSString stringWithFormat:
        @"name=%@\npid=%d\nproc=0x%llx\ntask=0x%llx\ndyldInfo=0x%llx\nimageBase=0x%llx\nimagePath=%@\nmagic=0x%08x\nfiletype=0x%x (%@)\nbytes64=%@\n",
        info[@"name"] ?: @"",
        [info[@"pid"] intValue],
        [info[@"proc"] unsignedLongLongValue],
        [info[@"task"] unsignedLongLongValue],
        [info[@"dyldInfo"] unsignedLongLongValue],
        base,
        info[@"imagePath"] ?: @"",
        magic, filetype, ftName,
        hex.length ? hex : @"(read failed)"];
    [body writeToFile:probePath atomically:YES encoding:NSUTF8StringEncoding error:nil];
    HHLogLine(@"[PROBE] wrote %@", probePath);
}

+ (void)runDiagnostics
{
    @try {
        NSDictionary *info = [self attachToGame];
        gLastGameInfo = info;
        if (!info) return;
        [HHVmRead attachToProcess:info];
        [self writeGameProbe:info];
        [HHIl2Cpp runDiagnostics:info];
    } @catch (NSException *e) {
        HHLogLine(@"[GameOffsets] exception %@ %@", e.name, e.reason);
    }
}

@end
