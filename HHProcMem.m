#import "HHProcMem.h"
#import "HHCrash.h"
#import "HHKernelOffsets.h"
#import "HHProcessList.h"
#import "krw.h"

#import <compression.h>
#import <mach-o/loader.h>
#import <mach-o/nlist.h>
#import <mach-o/fat.h>
#import <sys/mman.h>
#import <string.h>

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

static unsigned char *gKCMap = NULL;      // mmap of the decompressed kernel
static size_t gKCMapLen = 0;
static NSMutableDictionary<NSString *, NSNumber *> *gSymbols = nil;
static uint64_t gAllproc = 0;
static BOOL gAllprocResolved = NO;

static const size_t kKCMaxSize = 512u << 20;   // 512 MiB anon mapping
static const uint32_t kMaxSymbols = 400000;    // safety cap for the symbol dict

// ---------------------------------------------------------------------------
// Small helpers
// ---------------------------------------------------------------------------

static BOOL kread(uint64_t addr, void *buf, size_t len)
{
    if (addr == 0 || len == 0) return NO;
    int rc = krw_kreadbuf(addr, buf, len);
    if (rc != 0) {
        HHLogLine(@"pmem: kread 0x%llx (%zu) failed rc=%d %@",
                  addr, len, rc, krw_last_error() ?: @"");
        return NO;
    }
    return YES;
}

static uint64_t kread64(uint64_t addr)
{
    uint64_t v = 0;
    if (!kread(addr, &v, sizeof v)) return 0;
    return v;
}

static BOOL isKernelPointer(uint64_t v)
{
    return (v >> 40) == 0xFFFFFF;   // 0xffffff........
}

// ---------------------------------------------------------------------------
// kernelcache parsing
// ---------------------------------------------------------------------------

static void storeSymbol(const char *raw, uint64_t value)
{
    if (!raw || !*raw || value == 0) return;
    if (gSymbols.count >= kMaxSymbols) return;
    NSString *name = [NSString stringWithUTF8String:raw];
    if (!name.length) return;
    gSymbols[name] = @(value);
    // Also store the name without the leading underscore so callers can use
    // either spelling (`_allproc` or `allproc`).
    if ([name hasPrefix:@"_"]) {
        NSString *bare = [name substringFromIndex:1];
        if (!gSymbols[bare]) gSymbols[bare] = @(value);
    }
}

// Parses one Mach-O image. `anchor` is the start of the whole mapping; some
// fileset kernels keep LC_SYMTAB offsets relative to the file start instead of
// the sub-image, so we retry with `anchor` when the first bounds check fails.
static NSUInteger parseMachO(const unsigned char *img, size_t avail,
                             const unsigned char *anchor, size_t anchorLen,
                             int depth)
{
    if (avail < sizeof(struct mach_header_64)) return 0;
    const struct mach_header_64 *mh = (const void *)img;
    if (mh->magic != MH_MAGIC_64) return 0;
    if (mh->sizeofcmds > avail - sizeof(*mh)) return 0;

    NSUInteger added = 0;
    const unsigned char *p = img + sizeof(*mh);
    const unsigned char *end = p + mh->sizeofcmds;

    for (uint32_t i = 0; i < mh->ncmds; i++) {
        if ((size_t)(end - p) < sizeof(struct load_command)) break;
        const struct load_command *lc = (const void *)p;
        if (lc->cmdsize < sizeof(*lc) || lc->cmdsize > (size_t)(end - p)) break;

        if (lc->cmd == LC_SYMTAB && lc->cmdsize >= sizeof(struct symtab_command)) {
            const struct symtab_command *st = (const void *)p;
            // Attempt 1: offsets relative to this image.
            const unsigned char *symBase = img + st->symoff;
            const unsigned char *strBase = img + st->stroff;
            size_t symBytes = (size_t)st->nsyms * sizeof(struct nlist_64);
            BOOL ok = (st->symoff <= avail && symBytes <= avail - st->symoff &&
                       st->stroff <= avail && st->strsize <= avail - st->stroff);
            if (!ok) {
                // Attempt 2: offsets relative to the whole file.
                symBase = anchor + st->symoff;
                strBase = anchor + st->stroff;
                symBytes = (size_t)st->nsyms * sizeof(struct nlist_64);
                ok = (st->symoff <= anchorLen &&
                      symBytes <= anchorLen - st->symoff &&
                      st->stroff <= anchorLen &&
                      st->strsize <= anchorLen - st->stroff);
            }
            if (ok && st->nsyms > 0 && st->nsyms < kMaxSymbols) {
                for (uint32_t s = 0; s < st->nsyms; s++) {
                    const struct nlist_64 *nl =
                        (const void *)(symBase + (size_t)s * sizeof(*nl));
                    if (nl->n_un.n_strx == 0 || nl->n_un.n_strx >= st->strsize) continue;
                    storeSymbol((const char *)(strBase + nl->n_un.n_strx), nl->n_value);
                    added++;
                }
            }
        } else if (lc->cmd == LC_FILESET_ENTRY &&
                   lc->cmdsize >= sizeof(struct fileset_entry_command) && depth < 2) {
            const struct fileset_entry_command *fe = (const void *)p;
            if (fe->fileoff < avail) {
                added += parseMachO(img + fe->fileoff, avail - fe->fileoff,
                                    anchor, anchorLen, depth + 1);
            }
        }
        p += lc->cmdsize;
    }
    return added;
}

static NSArray<NSString *> *candidateKernelcachePaths(void)
{
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    NSArray *caches = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES);
    NSString *kcDir = [caches.firstObject stringByAppendingPathComponent:@"Kernelcaches"];
    NSArray<NSString *> *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:kcDir error:nil];
    for (NSString *f in files) {
        if ([f hasSuffix:@".im4p"] || [f hasSuffix:@".bin"]) {
            [paths addObject:[kcDir stringByAppendingPathComponent:f]];
        }
    }
    return paths;
}

// ---------------------------------------------------------------------------
// Implementation
// ---------------------------------------------------------------------------

@implementation HHProcMem

+ (BOOL)loadSymbols
{
    if (gSymbols.count > 0) return YES;
    if (!krw_is_ready()) {
        HHLogLine(@"pmem: kernel session not ready, no symbols");
        return NO;
    }

    NSArray<NSString *> *paths = candidateKernelcachePaths();
    if (paths.count == 0) {
        HHLogLine(@"pmem: no cached kernelcache under Library/Caches/Kernelcaches");
        return NO;
    }

    for (NSString *path in paths) {
        NSData *raw = [NSData dataWithContentsOfFile:path options:NSDataReadingMappedIfSafe error:nil];
        if (raw.length < sizeof(struct mach_header_64)) continue;
        const unsigned char *bytes = raw.bytes;
        size_t len = raw.length;

        unsigned char *map = NULL;
        size_t mapLen = 0;
        const unsigned char *image = bytes;
        size_t imageLen = len;

        uint32_t magic = 0;
        memcpy(&magic, bytes, 4);
        if (magic != MH_MAGIC_64) {
            // IMG4 wrapper around an LZFSE payload: locate the "bvx" magic.
            size_t off = 0;
            size_t scan = MIN(len, (size_t)4096);
            for (size_t i = 0; i + 4 < scan; i++) {
                if (!memcmp(bytes + i, "bvx", 3)) { off = i; break; }
            }
            if (off == 0) {
                HHLogLine(@"pmem: %@ is neither Mach-O nor IMG4/LZFSE", path.lastPathComponent);
                continue;
            }
            unsigned char *dst = mmap(NULL, kKCMaxSize, PROT_READ | PROT_WRITE,
                                      MAP_PRIVATE | MAP_ANON, -1, 0);
            if (dst == MAP_FAILED) {
                HHLogLine(@"pmem: mmap %zu failed", kKCMaxSize);
                continue;
            }
            size_t n = compression_decode_buffer(dst, kKCMaxSize, bytes + off, len - off,
                                                NULL, COMPRESSION_LZFSE);
            if (n == 0) {
                munmap(dst, kKCMaxSize);
                HHLogLine(@"pmem: LZFSE decode failed for %@", path.lastPathComponent);
                continue;
            }
            map = dst; mapLen = n;
            image = dst; imageLen = n;
        }
        // raw case: the NSData bytes stay alive for the duration of the parse;
        // the parsed symbol values are copied into gSymbols, so nothing else
        // needs to be retained.

        gSymbols = [NSMutableDictionary dictionary];
        NSUInteger n = parseMachO(image, imageLen, image, imageLen, 0);
        HHLogLine(@"pmem: %@ -> %zu symbols parsed (%s)", path.lastPathComponent,
                  (size_t)n, map ? "lzfse" : "raw");
        if (n == 0) {
            gSymbols = nil;
            if (map) munmap(map, mapLen);
            continue;
        }
        gKCMap = map; gKCMapLen = mapLen;
        break;
    }

    if (gSymbols.count == 0) {
        HHLogLine(@"pmem: symbol table empty");
        return NO;
    }
    HHLogLine(@"pmem: symbols ready, _allproc=%@", gSymbols[@"_allproc"] ?: @"(missing)");
    return YES;
}

+ (BOOL)isReady
{
    if (!krw_is_ready()) return NO;
    if (gAllprocResolved) return YES;
    if (![self loadSymbols]) return NO;
    NSArray<NSString *> *names = @[@"_allproc", @"allproc", @"_kernproc", @"kernproc"];
    for (NSString *name in names) {
        uint64_t unslid = [gSymbols[name] unsignedLongLongValue];
        if (unslid != 0) {
            gAllproc = unslid + krw_info().kernelSlide;
            gAllprocResolved = YES;
            HHLogLine(@"pmem: %@ unslid=0x%llx runtime=0x%llx", name, unslid, gAllproc);
            return YES;
        }
    }
    HHLogLine(@"pmem: none of _allproc/kernproc found in symbols");
    return NO;
}

+ (uint64_t)addressOfSymbol:(NSString *)name
{
    if (![self isReady]) return 0;
    uint64_t unslid = [gSymbols[name] unsignedLongLongValue];
    if (unslid == 0) return 0;
    return unslid + krw_info().kernelSlide;
}

// Scans one proc struct for a known process name and the matching pid.
static void probeNameAndPID(const unsigned char *buf, size_t len,
                            NSDictionary<NSString *, NSNumber *> *nameToPid,
                            NSString **outName, NSNumber **outPid,
                            NSInteger *outNameOff, NSInteger *outPidOff)
{
    *outName = nil; *outPid = nil; *outNameOff = -1; *outPidOff = -1;
    NSArray<NSString *> *directNames = @[@"FreeFireVN", @"GarenaFreeFire", @"FreeFireMAX", @"FreeFireMax", @"FreeFire", @"freefireth", @"SpringBoard"];
    for (NSString *name in directNames) {
        NSData *needle = [name dataUsingEncoding:NSUTF8StringEncoding];
        const unsigned char *hit = memmem(buf, len, needle.bytes, needle.length);
        if (!hit) continue;
        *outName = name;
        *outNameOff = (NSInteger)(hit - buf);
        return;
    }
    for (NSString *name in nameToPid) {
        NSData *needle = [name dataUsingEncoding:NSUTF8StringEncoding];
        if (needle.length < 4 || needle.length > len) continue;
        const unsigned char *hit = memmem(buf, len, needle.bytes, needle.length);
        if (!hit) continue;
        *outName = name;
        *outNameOff = (NSInteger)(hit - buf);
        int32_t pid = [nameToPid[name] intValue];
        for (size_t o = 0; o + sizeof(int32_t) <= len; o += 4) {
            int32_t v = 0;
            memcpy(&v, buf + o, sizeof v);
            if (v == pid && (NSInteger)o != *outNameOff) {
                *outPid = @(pid);
                *outPidOff = (NSInteger)o;
                break;
            }
        }
        return;
    }
}

+ (NSArray<NSDictionary *> *)walkProcesses
{
    if (![self isReady]) return @[];
    NSDictionary<NSString *, NSNumber *> *nameToPid = @{};
    NSMutableDictionary<NSString *, NSNumber *> *lookup = [NSMutableDictionary dictionary];
    for (NSDictionary *p in [HHProcessList snapshot]) {
        NSString *n = p[@"name"];
        if (n.length >= 4 && !lookup[n]) lookup[n] = p[@"pid"];
    }
    nameToPid = lookup;

    NSMutableArray<NSDictionary *> *out = [NSMutableArray array];
    uint64_t node = kread64(gAllproc);
    NSUInteger seenNameOff = NSUIntegerMax, seenPidOff = NSUIntegerMax;

    for (NSUInteger i = 0; i < 64 && isKernelPointer(node); i++) {
        unsigned char buf[0x200];
        memset(buf, 0, sizeof buf);
        if (!kread(node, buf, sizeof buf)) break;

        NSString *name = nil; NSNumber *pid = nil;
        NSInteger nameOff = -1, pidOff = -1;
        probeNameAndPID(buf, sizeof buf, nameToPid, &name, &pid, &nameOff, &pidOff);

        // Candidate task pointers inside the struct (first 4 kernel pointers).
        NSMutableArray<NSString *> *ptrs = [NSMutableArray array];
        for (size_t o = 0; o + 8 <= sizeof buf && ptrs.count < 4; o += 8) {
            uint64_t v = 0;
            memcpy(&v, buf + o, sizeof v);
            if (isKernelPointer(v)) [ptrs addObject:[NSString stringWithFormat:@"0x%zx=0x%llx", o, v]];
        }

        NSDictionary *entry = @{
            @"proc": @(node),
            @"name": name ?: @"?",
            @"pid": pid ?: @(0),
            @"nameOffset": @(nameOff),
            @"pidOffset": @(pidOff),
            @"task": @(kread64(node + kOffProcTask)),
        };
        [out addObject:entry];
        if (nameOff >= 0) {
            if ((NSUInteger)nameOff != seenNameOff || (NSUInteger)pidOff != seenPidOff) {
                seenNameOff = (NSUInteger)nameOff; seenPidOff = (NSUInteger)pidOff;
                HHLogLine(@"pmem: proc struct layout -> name@0x%lx pid@0x%lx (node=0x%llx %@ pid=%d)",
                          (long)nameOff, (long)pidOff, node, name, pid.intValue);
            }
            HHLogLine(@"pmem: proc 0x%llx %@ pid=%d task=0x%llx ptrs[%@]",
                      node, name, pid.intValue, kread64(node + kOffProcTask),
                      [ptrs componentsJoinedByString:@" "]);
        }
        uint64_t next = kread64(node + kOffProcListNext);
        if (next == node) break;
        node = next;
    }
    HHLogLine(@"pmem: allproc walk -> %lu entries", (unsigned long)out.count);
    return out;
}

+ (NSDictionary *)findProcessNamedAny:(NSArray<NSString *> *)names
{
    for (NSDictionary *entry in [self walkProcesses]) {
        for (NSString *wanted in names) {
            if ([entry[@"name"] isEqualToString:wanted]) return entry;
        }
    }
    return nil;
}

// ---------------------------------------------------------------------------
// Translation table walk (39-bit VA, 16 KiB granule — iPhone 11 class devices)
// ---------------------------------------------------------------------------

+ (uint64_t)physToVirt:(uint64_t)pa
{
    static uint64_t physBase = 0, virtBase = 0;
    if (physBase == 0) {
        uint64_t pbAddr = [self addressOfSymbol:@"_gPhysBase"];
        uint64_t vbAddr = [self addressOfSymbol:@"_gVirtBase"];
        if (pbAddr) kread(pbAddr, &physBase, sizeof physBase);
        if (vbAddr) kread(vbAddr, &virtBase, sizeof virtBase);
        HHLogLine(@"pmem: gPhysBase=0x%llx gVirtBase=0x%llx", physBase, virtBase);
    }
    if (physBase == 0 || virtBase == 0) return 0;
    return pa - physBase + virtBase;
}

+ (uint64_t)pmapForTask:(uint64_t)task
{
    static uint64_t cachedTask = 0, cachedPmap = 0;
    if (task != 0 && task == cachedTask && isKernelPointer(cachedPmap)) {
        return cachedPmap;
    }
    uint64_t pmap = kread64(task + kOffTaskPmap);
    if (!isKernelPointer(pmap)) {
        // Fallback: task->map (vm_map_t) -> map->pmap
        uint64_t map = kread64(task + kOffTaskMap);
        if (!isKernelPointer(map)) return 0;
        pmap = kread64(map + kOffPmapMap);
    }
    if (isKernelPointer(pmap)) {
        cachedTask = task;
        cachedPmap = pmap;
        return pmap;
    }
    return 0;
}

+ (uint64_t)translate:(uint64_t)va pmap:(uint64_t)pmap
{
    uint64_t ttep = kread64(pmap + kOffPmapTtep);
    if (!isKernelPointer(ttep)) {
        HHLogLine(@"pmem: pmap 0x%llx ttep invalid (0x%llx)", pmap, ttep);
        return 0;
    }
    uint64_t table = ttep;
    const unsigned shift[3] = {36, 25, 14};      // 39-bit VA, 16 KiB granule
    for (int level = 0; level < 3; level++) {
        uint64_t index = (va >> shift[level]) & 0x7FF;
        uint64_t entry = kread64(table + index * 8);
        if (entry == 0) return 0;
        uint64_t addr = entry & kMaskTableEntryAddr;
        if (level == 2) {
            // Leaf: physical address of the 16 KiB page.
            return [self physToVirt:addr] | (va & 0x3FFF);
        }
        uint64_t type = (entry & kMaskDescriptorType) >> 59;
        if (type != 3 && type != 1) {
            HHLogLine(@"pmem: level %d entry 0x%llx type=%llu unexpected",
                      level, entry, type);
        }
        table = addr;
    }
    return 0;
}

+ (NSData *)readBytes:(size_t)length atVA:(uint64_t)va inProcess:(NSDictionary *)proc
{
    if (![self isReady] || length == 0 || length > (1u << 20)) return nil;
    uint64_t task = [proc[@"task"] unsignedLongLongValue];
    if (!isKernelPointer(task)) {
        uint64_t procAddr = [proc[@"proc"] unsignedLongLongValue];
        task = kread64(procAddr + kOffProcTask);
    }
    if (!isKernelPointer(task)) {
        HHLogLine(@"pmem: no task pointer for %@", proc[@"name"] ?: @"?");
        return nil;
    }
    uint64_t pmap = [self pmapForTask:task];
    if (!isKernelPointer(pmap)) {
        HHLogLine(@"pmem: task 0x%llx pmap invalid", task);
        return nil;
    }

    NSMutableData *out = [NSMutableData dataWithLength:length];
    unsigned char *dst = out.mutableBytes;
    size_t done = 0;
    while (done < length) {
        uint64_t cur = va + done;
        size_t pageLeft = 0x4000 - (size_t)(cur & 0x3FFF);
        size_t chunk = MIN(length - done, MIN(pageLeft, (size_t)0x4000));
        uint64_t kaddr = [self translate:cur pmap:pmap];
        if (kaddr == 0) {
            HHLogLine(@"pmem: translate 0x%llx failed (pmap=0x%llx)", cur, pmap);
            return nil;
        }
        if (!kread(kaddr, dst + done, chunk)) return nil;
        done += chunk;
    }
    return out;
}

+ (NSArray<NSNumber *> *)scanBytes:(uint64_t)va length:(uint64_t)length
                            pattern:(NSData *)pattern inProcess:(NSDictionary *)proc
                            maxHits:(NSUInteger)maxHits
{
    NSMutableArray<NSNumber *> *hits = [NSMutableArray array];
    if (pattern.length == 0 || pattern.length > 0x1000) return hits;
    const size_t chunk = 0x1000;
    for (uint64_t off = 0; off + pattern.length <= length && hits.count < maxHits; off += chunk) {
        size_t n = (size_t)MIN((uint64_t)chunk + pattern.length, length - off);
        NSData *d = [self readBytes:n atVA:va + off inProcess:proc];
        if (!d) break;
        const unsigned char *b = d.bytes;
        size_t limit = d.length >= pattern.length ? d.length - pattern.length + 1 : 0;
        for (size_t i = 0; i < limit && hits.count < maxHits; i++) {
            if (!memcmp(b + i, pattern.bytes, pattern.length)) {
                [hits addObject:@(va + off + i)];
            }
        }
    }
    return hits;
}

+ (NSData *)kreadKernelBytes:(size_t)length at:(uint64_t)va
{
    if (!length || !isKernelPointer(va)) return nil;
    NSMutableData *d = [NSMutableData dataWithLength:length];
    if (!kread(va, d.mutableBytes, length)) return nil;
    return d;
}

+ (uint64_t)kreadKernelU64:(uint64_t)va
{
    if (!isKernelPointer(va)) return 0;
    return kread64(va);
}

+ (void)runDiagnostics
{
    @try {
        if (!krw_is_ready()) {
            HHLogLine(@"pmem: skipped (kernel session not ready)");
            return;
        }
        if (![self isReady]) {
            HHLogLine(@"pmem: symbol layer not ready");
            return;
        }
        NSArray<NSDictionary *> *procs = [self walkProcesses];
        NSArray<NSString *> *targets = @[@"GarenaFreeFire", @"FreeFireVN",
                                        @"FreeFireMAX", @"FreeFire"];
        NSDictionary *ff = nil;
        for (NSDictionary *e in procs) {
            for (NSString *t in targets) {
                if ([e[@"name"] isEqualToString:t]) { ff = e; break; }
            }
            if (ff) break;
        }
        if (!ff) {
            HHLogLine(@"pmem: target process not seen in the first 64 allproc entries");
            return;
        }
        uint64_t task = [ff[@"task"] unsignedLongLongValue];
        HHLogLine(@"pmem: target %@ pid=%d proc=0x%llx task=0x%llx",
                  ff[@"name"], [ff[@"pid"] intValue],
                  [ff[@"proc"] unsignedLongLongValue], task);
        uint64_t pmap = [self pmapForTask:task];
        HHLogLine(@"pmem: target pmap=0x%llx", pmap);
        if (isKernelPointer(pmap)) {
            uint64_t ttep = kread64(pmap + kOffPmapTtep);
            HHLogLine(@"pmem: target ttep=0x%llx", ttep);
        }
    } @catch (NSException *e) {
        HHLogLine(@"pmem: exception %@ %@", e.name, e.reason);
    }
}

@end
