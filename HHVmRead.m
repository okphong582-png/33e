#import "HHVmRead.h"
#import "HHCrash.h"
#import "HHProcMem.h"

#import <mach/mach.h>
#import <mach/mach_error.h>
#import <mach/vm_map.h>
#import <pthread.h>
#import <string.h>

extern kern_return_t mach_vm_region_recurse(
    vm_map_t target_task,
    mach_vm_address_t *address,
    mach_vm_size_t *size,
    natural_t *nesting_depth,
    vm_region_recurse_info_t info,
    mach_msg_type_number_t *infoCnt);

extern kern_return_t mach_vm_map(
    vm_map_t target_task,
    mach_vm_address_t *address,
    mach_vm_size_t size,
    mach_vm_offset_t mask,
    int flags,
    mem_entry_name_port_t object,
    memory_object_offset_t offset,
    boolean_t copy,
    vm_prot_t cur_protection,
    vm_prot_t max_protection,
    vm_inherit_t inheritance);

extern kern_return_t mach_vm_deallocate(
    vm_map_t target,
    mach_vm_address_t address,
    mach_vm_size_t size);

#define HHVM_MAX_ENTRIES   8192

/* Fallback tags in case the SDK header omits them */
#ifndef VM_MEMORY_OSFMK
#define VM_MEMORY_OSFMK 0
#endif
#ifndef VM_MEMORY_IOKIT
#define VM_MEMORY_IOKIT 1
#endif
#ifndef VM_MEMORY_MACH_MSG
#define VM_MEMORY_MACH_MSG 6
#endif
#define HHVM_MAX_CACHED    512
#define HHVM_MAX_REG_SIZE  (256ULL * 1024ULL * 1024ULL)

typedef struct {
    uint64_t remoteStart;
    uint64_t remoteSize;
    uint64_t localAddr;
    vm_prot_t prot;
} HHVmCachedRegion;

static pthread_mutex_t gVmLock = PTHREAD_MUTEX_INITIALIZER;
static NSDictionary *gProcInfo = nil;
static int gPid = 0;
static uint64_t gTaskAddr = 0;
static uint64_t gVmMapAddr = 0;
static uint64_t gImageBase = 0;
static mach_port_t gTargetTask = MACH_PORT_NULL;
static BOOL gForceAneFallback = NO;

static HHVmCachedRegion gCache[HHVM_MAX_CACHED];
static int gCacheCount = 0;

static inline uint64_t HHPackAddr(uint64_t addr)
{
    return addr & 0x0000FFFFFFFFFFFFULL;
}

static inline uint64_t HHUnpackAddr(uint64_t packed)
{
    return packed & 0x0000FFFFFFFFFFFFULL;
}

static BOOL HHVerifyPackRoundTrip(uint64_t addr)
{
    uint64_t packed = HHPackAddr(addr);
    uint64_t unpacked = HHUnpackAddr(packed);
    return unpacked == addr;
}

static void HHVmDetachLocked(void)
{
    for (int i = 0; i < gCacheCount; i++) {
        if (gCache[i].localAddr && gCache[i].remoteSize) {
            mach_vm_deallocate(mach_task_self(),
                               (mach_vm_address_t)gCache[i].localAddr,
                               (mach_vm_size_t)gCache[i].remoteSize);
        }
    }
    memset(gCache, 0, sizeof(gCache));
    gCacheCount = 0;
    if (gTargetTask != MACH_PORT_NULL) {
        mach_port_deallocate(mach_task_self(), gTargetTask);
        gTargetTask = MACH_PORT_NULL;
    }
    gProcInfo = nil;
    gPid = 0;
    gTaskAddr = 0;
    gVmMapAddr = 0;
    gImageBase = 0;
    gForceAneFallback = NO;
}

static int HHVmFindRegionLocked(uint64_t va)
{
    for (int i = 0; i < gCacheCount; i++) {
        uint64_t s = gCache[i].remoteStart;
        uint64_t e = s + gCache[i].remoteSize;
        if (va >= s && va < e) return i;
    }
    return -1;
}

static BOOL HHVmMapRegionLocked(uint64_t regionStart, uint64_t regionSize,
                                vm_prot_t prot, BOOL isSubmap, BOOL isKernelObj)
{
    if (isSubmap || isKernelObj) {
        HHLogLine(@"[DS] REJECT submap/kernel-object: addr=0x%llx submap=%d ko=%d",
                  regionStart, isSubmap ? 1 : 0, isKernelObj ? 1 : 0);
        return NO;
    }
    if (!HHVerifyPackRoundTrip(regionStart)) {
        HHLogLine(@"[DS] REFUSE hijack: pack round-trip failed addr=0x%llx", regionStart);
        gForceAneFallback = YES;
        return NO;
    }
    if (!(prot & VM_PROT_READ) || regionSize == 0 || regionSize > HHVM_MAX_REG_SIZE) {
        return NO;
    }

    // Check if already cached with same size, or unmap stale size
    for (int i = 0; i < gCacheCount; i++) {
        if (gCache[i].remoteStart == regionStart) {
            if (gCache[i].remoteSize == regionSize) return YES;
            if (gCache[i].localAddr && gCache[i].remoteSize) {
                mach_vm_deallocate(mach_task_self(),
                                   (mach_vm_address_t)gCache[i].localAddr,
                                   (mach_vm_size_t)gCache[i].remoteSize);
            }
            gCache[i] = gCache[gCacheCount - 1];
            gCacheCount--;
            break;
        }
    }
    if (gCacheCount >= HHVM_MAX_CACHED) return NO;

    memory_object_size_t entrySize = (memory_object_size_t)regionSize;
    mach_port_t memObj = MACH_PORT_NULL;
    kern_return_t kr = mach_make_memory_entry_64(
        gTargetTask,
        &entrySize,
        (memory_object_offset_t)regionStart,
        VM_PROT_READ,
        &memObj,
        MACH_PORT_NULL);
    if (kr != KERN_SUCCESS || memObj == MACH_PORT_NULL) {
        HHLogLine(@"[DS] remap FAIL region start=0x%llx size=0x%llx err=%s",
                  regionStart, regionSize, mach_error_string(kr));
        return NO;
    }

    mach_vm_address_t localAddr = 0;
    kr = mach_vm_map(
        mach_task_self(),
        &localAddr,
        entrySize,
        0,
        VM_FLAGS_ANYWHERE | VM_FLAGS_RANDOM_ADDR,
        memObj,
        0,
        FALSE,
        VM_PROT_READ,
        VM_PROT_READ,
        VM_INHERIT_NONE);
    mach_port_deallocate(mach_task_self(), memObj);

    if (kr != KERN_SUCCESS || localAddr == 0) {
        HHLogLine(@"[DS] remap FAIL region start=0x%llx size=0x%llx err=%s",
                  regionStart, (uint64_t)entrySize, mach_error_string(kr));
        return NO;
    }

    gCache[gCacheCount++] = (HHVmCachedRegion){
        .remoteStart = regionStart,
        .remoteSize  = (uint64_t)entrySize,
        .localAddr   = (uint64_t)localAddr,
        .prot        = prot,
    };
    HHLogLine(@"[HHVM] mapped region start=0x%llx size=0x%llx prot=0x%x",
              regionStart, (uint64_t)entrySize, (unsigned)prot);
    return YES;
}

static BOOL HHVmMapOnDemandLocked(uint64_t va)
{
    if (gTargetTask == MACH_PORT_NULL || gForceAneFallback) return NO;
    mach_vm_address_t addr = (mach_vm_address_t)(va & ~0x3FFFULL);
    mach_vm_size_t size = 0;
    natural_t depth = 0;
    vm_region_submap_info_data_64_t info64;
    mach_msg_type_number_t cnt = VM_REGION_SUBMAP_INFO_COUNT_64;
    kern_return_t kr = mach_vm_region_recurse(
        gTargetTask, &addr, &size, &depth,
        (vm_region_recurse_info_t)&info64, &cnt);
    if (kr != KERN_SUCCESS) {
        HHLogLine(@"[HHVM] mach_vm_region_recurse(0x%llx) err=%s",
                  va, mach_error_string(kr));
        return NO;
    }
    if (va < addr || va >= addr + size) return NO;
    BOOL ko = (info64.user_tag == VM_MEMORY_IOKIT ||
               info64.user_tag == VM_MEMORY_MACH_MSG ||
               info64.user_tag == VM_MEMORY_OSFMK);
    return HHVmMapRegionLocked(addr, size, info64.protection, info64.is_submap != 0, ko);
}

static uint64_t HHDiscoverVmMapFromTask(uint64_t taskAddr)
{
    if (!taskAddr) return 0;
    NSData *taskData = [HHProcMem kreadKernelBytes:0x1000 at:taskAddr];
    if (taskData.length < 0x100) return 0;
    const uint8_t *b = (const uint8_t *)taskData.bytes;
    for (size_t off = 0x18; off + 8 <= 0x100; off += 8) {
        uint64_t cand = 0;
        memcpy(&cand, b + off, 8);
        if ((cand >> 40) != 0xFFFFFF) continue;
        NSData *hdr = [HHProcMem kreadKernelBytes:0x40 at:cand];
        if (hdr.length < 0x40) continue;
        uint64_t minOff = 0, maxOff = 0;
        memcpy(&minOff, (const uint8_t *)hdr.bytes + 0x20, 8);
        memcpy(&maxOff, (const uint8_t *)hdr.bytes + 0x28, 8);
        if (maxOff > minOff && maxOff <= 0x0000800000000000ULL) {
            return cand;
        }
    }
    return 0;
}

@implementation HHVmRead

+ (BOOL)attachToProcess:(HHGameProcInfo *)info
{
    if (!info) return NO;
    pthread_mutex_lock(&gVmLock);
    HHVmDetachLocked();

    gProcInfo = [info copy];
    gPid = [info[@"pid"] intValue];
    gTaskAddr = [info[@"task"] unsignedLongLongValue];
    gImageBase = [info[@"imageBase"] unsignedLongLongValue];
    gVmMapAddr = HHDiscoverVmMapFromTask(gTaskAddr);
    HHLogLine(@"[HHVM] attach pid=%d task=0x%llx vm_map=0x%llx base=0x%llx",
              gPid, gTaskAddr, gVmMapAddr, gImageBase);

    kern_return_t kr = task_for_pid(mach_task_self(), gPid, &gTargetTask);
    if (kr != KERN_SUCCESS || gTargetTask == MACH_PORT_NULL) {
        HHLogLine(@"[HHVM] task_for_pid(%d) failed: %s (using ANE fallback)",
                  gPid, mach_error_string(kr));
        gTargetTask = MACH_PORT_NULL;
    } else {
        mach_vm_address_t addr = 0;
        mach_vm_size_t size = 0;
        natural_t depth = 0;
        uint32_t entryCount = 0;
        int mapped = 0, failed = 0;
        uint64_t bestBase = 0, bestSize = 0;

        while (true) {
            vm_region_submap_info_data_64_t info64;
            mach_msg_type_number_t cnt = VM_REGION_SUBMAP_INFO_COUNT_64;
            kr = mach_vm_region_recurse(gTargetTask, &addr, &size, &depth,
                                        (vm_region_recurse_info_t)&info64, &cnt);
            if (kr != KERN_SUCCESS) break;
            entryCount++;
            if (entryCount > HHVM_MAX_ENTRIES) {
                HHLogLine(@"[ESP] !vmo cannot run: vm_map has %u entries, this build holds %d",
                          entryCount, HHVM_MAX_ENTRIES);
                break;
            }
            BOOL ko = (info64.user_tag == VM_MEMORY_IOKIT ||
                       info64.user_tag == VM_MEMORY_MACH_MSG ||
                       info64.user_tag == VM_MEMORY_OSFMK);
            BOOL wantMap = (gImageBase && addr <= gImageBase && gImageBase < addr + size) ||
                           ((info64.protection & VM_PROT_READ) && size >= 0x4000 && size <= HHVM_MAX_REG_SIZE &&
                            (info64.protection & VM_PROT_WRITE) != 0);
            if (wantMap && !gForceAneFallback) {
                if (HHVmMapRegionLocked(addr, size, info64.protection, info64.is_submap != 0, ko)) {
                    mapped++;
                    if (size > bestSize) {
                        bestBase = addr;
                        bestSize = size;
                    }
                } else {
                    failed++;
                }
            }
            addr += size;
        }
        if (gImageBase && HHVmFindRegionLocked(gImageBase) < 0 && !gForceAneFallback) {
            HHVmMapOnDemandLocked(gImageBase);
        }
        HHLogLine(@"[DS] base walk: mapped=%d fail=%d best=0x%llx size=0x%llx",
                  mapped, failed, bestBase, bestSize);
    }
    pthread_mutex_unlock(&gVmLock);

    if (gImageBase) {
        NSData *hdr = [self readAt:gImageBase length:64];
        if (hdr.length >= 64) {
            uint32_t magic = 0;
            memcpy(&magic, hdr.bytes, 4);
            NSMutableString *hex = [NSMutableString stringWithCapacity:128];
            const uint8_t *b = (const uint8_t *)hdr.bytes;
            for (NSUInteger i = 0; i < 64; i++) [hex appendFormat:@"%02x", b[i]];
            HHLogLine(@"[HHVM] UnityFramework @ 0x%llx magic=0x%08x hex=%@",
                      gImageBase, magic, hex);
        }
    }
    return YES;
}

+ (nullable NSData *)readAt:(uint64_t)va length:(NSUInteger)len
{
    if (va < 0x1000 || va >= 0x0000800000000000ULL || len == 0) return nil;

    pthread_mutex_lock(&gVmLock);
    NSDictionary *proc = gProcInfo;
    if (gTargetTask != MACH_PORT_NULL && !gForceAneFallback) {
        int idx = HHVmFindRegionLocked(va);
        if (idx < 0) {
            if (HHVmMapOnDemandLocked(va)) {
                idx = HHVmFindRegionLocked(va);
            }
        }
        if (idx >= 0) {
            HHVmCachedRegion reg = gCache[idx];
            if (va + len <= reg.remoteStart + reg.remoteSize) {
                const uint8_t *src = (const uint8_t *)(reg.localAddr + (va - reg.remoteStart));
                NSData *out = [NSData dataWithBytes:src length:len];
                pthread_mutex_unlock(&gVmLock);
                return out;
            }
        }
    }
    pthread_mutex_unlock(&gVmLock);

    if (!proc) return nil;
    return [HHProcMem readBytes:len atVA:va inProcess:proc];
}

+ (nullable NSData *)readKernelAt:(uint64_t)va length:(NSUInteger)len
{
    return [HHProcMem kreadKernelBytes:len at:va];
}

+ (void)detach
{
    pthread_mutex_lock(&gVmLock);
    HHVmDetachLocked();
    pthread_mutex_unlock(&gVmLock);
    HHLogLine(@"[HHVM] detached and unmapped all regions");
}

@end
