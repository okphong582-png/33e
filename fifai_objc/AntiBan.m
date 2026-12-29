#import "AntiBan.h"
#import "Shared.h"
#import "Offsets.h"
#import <UIKit/UIKit.h>
#import <mach-o/dyld.h>
#import <mach-o/loader.h>
#import <mach-o/nlist.h>
#import <mach/mach.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <sys/sysctl.h>
#import <sys/stat.h>
#import <os/lock.h>
#include <string.h>
#include <stdio.h>
#include <unistd.h>
#include <errno.h>

// -----------------------------------------------------------------------------
// AntiBan Module for tanhdz1.dylib (FF Global 1.135.1 - Jailed Fakesign Safe)
// 1. Mach-O writable-RAM __DATA GOT stealth (_dyld_*, dladdr, stat/access/fopen,
//    sysctl/ptrace) - never writes to __TEXT code pages (zero EXC_BAD_ACCESS).
// 2. ObjC NSURLSession sinkhole blocking ffanti/telemetry/crash endpoints while
//    preserving loginbp/clientbp/version/CDN game traffic.
// 3. Verified IL2CPP MethodInfo->methodPointer & writable static/instance heap
//    scrubbing against dump global.cs (1.135.1).
// -----------------------------------------------------------------------------

typedef uint32_t (*FnDyldCount)(void);
typedef const char *(*FnDyldName)(uint32_t);
typedef const struct mach_header *(*FnDyldHeader)(uint32_t);
typedef int (*FnDladdr)(const void *, Dl_info *);
typedef int (*FnAccess)(const char *, int);
typedef int (*FnStat)(const char *, struct stat *);
typedef FILE *(*FnFopen)(const char *, const char *);
typedef int (*FnSysctl)(int *, u_int, void *, size_t *, void *, size_t);
typedef int (*FnPtrace)(int, pid_t, caddr_t, int);

static FnDyldCount  g_origDyldCount  = NULL;
static FnDyldName   g_origDyldName   = NULL;
static FnDyldHeader g_origDyldHeader = NULL;
static FnDladdr     g_origDladdr     = NULL;
static FnAccess     g_origAccess     = NULL;
static FnStat       g_origStat       = NULL;
static FnStat       g_origLstat      = NULL;
static FnFopen      g_origFopen      = NULL;
static FnSysctl     g_origSysctl     = NULL;
static FnPtrace     g_origPtrace     = NULL;

static uintptr_t    g_selfBase       = 0;
static uintptr_t    g_unityBaseAB    = 0;
static BOOL         g_abInited       = NO;
static BOOL         g_il2cppHooked   = NO;
static NSTimeInterval g_lastScrub    = 0;
static os_unfair_lock g_abLock       = OS_UNFAIR_LOCK_INIT;

static inline BOOL AbSafeRead(uintptr_t addr, void *out, size_t sz) {
    if (!IsValidPtr(addr)) return NO;
    vm_size_t got = 0;
    return (vm_read_overwrite(mach_task_self(), (vm_address_t)addr, (vm_size_t)sz, (vm_address_t)out, &got) == KERN_SUCCESS && got == sz);
}

static BOOL AbAddrWritable(uintptr_t addr) {
    if (!addr) return NO;
    vm_address_t region = (vm_address_t)addr;
    vm_size_t size = 0;
    vm_region_basic_info_data_64_t info;
    mach_msg_type_number_t count = VM_REGION_BASIC_INFO_COUNT_64;
    mach_port_t obj = MACH_PORT_NULL;
    kern_return_t kr = vm_region_64(mach_task_self(), &region, &size, VM_REGION_BASIC_INFO_64,
                                    (vm_region_info_t)&info, &count, &obj);
    if (obj != MACH_PORT_NULL) mach_port_deallocate(mach_task_self(), obj);
    if (kr != KERN_SUCCESS) return NO;
    return ((info.protection & (VM_PROT_READ | VM_PROT_WRITE)) == (VM_PROT_READ | VM_PROT_WRITE)) &&
           ((info.protection & VM_PROT_EXECUTE) == 0);
}

static BOOL AbIsHiddenImageName(const char *nm) {
    if (!nm) return NO;
    return (strcasestr(nm, "tanhdz1") != NULL ||
            strcasestr(nm, "ffhide") != NULL ||
            strcasestr(nm, "freefireth.dylib") != NULL ||
            strcasestr(nm, "libUnityPluginHelper") != NULL ||
            strcasestr(nm, "Substrate") != NULL ||
            strcasestr(nm, "Substitute") != NULL ||
            strcasestr(nm, "ElleKit") != NULL ||
            strcasestr(nm, "TweakInject") != NULL ||
            strcasestr(nm, "libhooker") != NULL ||
            strcasestr(nm, "frida") != NULL ||
            strcasestr(nm, "Cydia") != NULL ||
            strcasestr(nm, "Sileo") != NULL ||
            strcasestr(nm, "roothide") != NULL);
}

static BOOL AbIsBlockedPath(const char *path) {
    if (!path) return NO;
    if (AbIsHiddenImageName(path)) return YES;
    return (strstr(path, "SignedByEsign") != NULL ||
            strstr(path, "/Applications/Cydia.app") != NULL ||
            strstr(path, "/Library/MobileSubstrate") != NULL ||
            strstr(path, "/usr/libexec/cydia") != NULL ||
            strstr(path, "/private/var/lib/apt") != NULL ||
            strstr(path, "/private/var/jb") != NULL ||
            strstr(path, "/var/jb") != NULL ||
            strstr(path, "/usr/sbin/sshd") != NULL ||
            strstr(path, "/bin/bash") != NULL);
}

// Raw dyld forwarders so esp.m always finds UnityFramework cleanly
uint32_t AbRawDyldCount(void) {
    return g_origDyldCount ? g_origDyldCount() : _dyld_image_count();
}
const char *AbRawDyldName(uint32_t index) {
    return g_origDyldName ? g_origDyldName(index) : _dyld_get_image_name(index);
}
const void *AbRawDyldHeader(uint32_t index) {
    return g_origDyldHeader ? (const void *)g_origDyldHeader(index) : (const void *)_dyld_get_image_header(index);
}

static uint32_t AbResolveVisibleIndex(uint32_t visibleIdx) {
    uint32_t total = AbRawDyldCount();
    uint32_t seen = 0;
    for (uint32_t i = 0; i < total; i++) {
        const char *nm = AbRawDyldName(i);
        if (AbIsHiddenImageName(nm)) continue;
        if (seen == visibleIdx) return i;
        seen++;
    }
    return UINT32_MAX;
}

static uint32_t hook_dyld_image_count(void) {
    uint32_t total = AbRawDyldCount();
    uint32_t vis = 0;
    for (uint32_t i = 0; i < total; i++) {
        if (!AbIsHiddenImageName(AbRawDyldName(i))) vis++;
    }
    return vis;
}

static const char *hook_dyld_get_image_name(uint32_t idx) {
    uint32_t realIdx = AbResolveVisibleIndex(idx);
    if (realIdx == UINT32_MAX) return NULL;
    return AbRawDyldName(realIdx);
}

static const struct mach_header *hook_dyld_get_image_header(uint32_t idx) {
    uint32_t realIdx = AbResolveVisibleIndex(idx);
    if (realIdx == UINT32_MAX) return NULL;
    return (const struct mach_header *)AbRawDyldHeader(realIdx);
}

static int hook_dladdr(const void *addr, Dl_info *info) {
    if (!g_origDladdr) return 0;
    int r = g_origDladdr(addr, info);
    if (r != 0 && info && info->dli_fname && AbIsHiddenImageName(info->dli_fname)) {
        memset(info, 0, sizeof(*info));
        return 0;
    }
    return r;
}

static int hook_access(const char *path, int mode) {
    if (AbIsBlockedPath(path)) { errno = ENOENT; return -1; }
    return g_origAccess ? g_origAccess(path, mode) : -1;
}

static int hook_stat(const char *path, struct stat *st) {
    if (AbIsBlockedPath(path)) { errno = ENOENT; return -1; }
    return g_origStat ? g_origStat(path, st) : -1;
}

static int hook_lstat(const char *path, struct stat *st) {
    if (AbIsBlockedPath(path)) { errno = ENOENT; return -1; }
    return g_origLstat ? g_origLstat(path, st) : -1;
}

static FILE *hook_fopen(const char *path, const char *mode) {
    if (AbIsBlockedPath(path)) { errno = ENOENT; return NULL; }
    return g_origFopen ? g_origFopen(path, mode) : NULL;
}

static int hook_sysctl(int *name, u_int namelen, void *oldp, size_t *oldlenp, void *newp, size_t newlen) {
    if (!g_origSysctl) return -1;
    int ret = g_origSysctl(name, namelen, oldp, oldlenp, newp, newlen);
    if (ret == 0 && name && namelen >= 3 && name[0] == CTL_KERN && name[1] == KERN_PROC && name[2] == KERN_PROC_PID && oldp && oldlenp && *oldlenp >= sizeof(struct kinfo_proc)) {
        struct kinfo_proc *kp = (struct kinfo_proc *)oldp;
        kp->kp_proc.p_flag &= ~0x00000800; // mask P_TRACED
    }
    return ret;
}

static int hook_ptrace(int request, pid_t pid, caddr_t addr, int data) {
    if (request == 31) return 0; // PT_DENY_ATTACH -> safe no-op
    return g_origPtrace ? g_origPtrace(request, pid, addr, data) : 0;
}

typedef struct {
    const char *name;
    void *replacement;
} AbRebindEntry;

static void AbRebindImage(const struct mach_header *hdr, intptr_t slide, const AbRebindEntry *entries, size_t entryCount) {
    if (!hdr || hdr->magic != MH_MAGIC_64) return;
    if ((uintptr_t)hdr == g_selfBase) return;

    const struct mach_header_64 *mh = (const struct mach_header_64 *)hdr;
    const struct load_command *lc = (const struct load_command *)(mh + 1);
    const struct segment_command_64 *linkedit = NULL;
    const struct symtab_command *symtab = NULL;
    const struct dysymtab_command *dysymtab = NULL;
    uintptr_t textStart = 0;
    BOOL foundText = NO;

    const uint8_t *cursor = (const uint8_t *)lc;
    for (uint32_t i = 0; i < mh->ncmds; i++) {
        const struct load_command *cur = (const struct load_command *)cursor;
        if (cur->cmd == LC_SEGMENT_64) {
            const struct segment_command_64 *seg = (const struct segment_command_64 *)cur;
            if (strcmp(seg->segname, "__LINKEDIT") == 0) linkedit = seg;
            else if (strcmp(seg->segname, "__TEXT") == 0) { textStart = seg->vmaddr; foundText = YES; }
        } else if (cur->cmd == LC_SYMTAB) {
            symtab = (const struct symtab_command *)cur;
        } else if (cur->cmd == LC_DYSYMTAB) {
            dysymtab = (const struct dysymtab_command *)cur;
        }
        cursor += cur->cmdsize;
    }
    if (!linkedit || !symtab || !dysymtab || !foundText || dysymtab->nindirectsyms == 0) return;

    uintptr_t linkeditBase = (uintptr_t)slide + linkedit->vmaddr - linkedit->fileoff;
    const struct nlist_64 *syms = (const struct nlist_64 *)(linkeditBase + symtab->symoff);
    const char *strtab = (const char *)(linkeditBase + symtab->stroff);
    const uint32_t *indirectSyms = (const uint32_t *)(linkeditBase + dysymtab->indirectsymoff);
    (void)textStart;

    cursor = (const uint8_t *)(mh + 1);
    for (uint32_t i = 0; i < mh->ncmds; i++) {
        const struct load_command *cur = (const struct load_command *)cursor;
        if (cur->cmd == LC_SEGMENT_64) {
            const struct segment_command_64 *seg = (const struct segment_command_64 *)cur;
            // ONLY touch writable __DATA (never __DATA_CONST or __TEXT)
            if (strcmp(seg->segname, "__DATA") == 0) {
                const struct section_64 *sects = (const struct section_64 *)(seg + 1);
                for (uint32_t s = 0; s < seg->nsects; s++) {
                    uint32_t stype = sects[s].flags & SECTION_TYPE;
                    if (stype != S_LAZY_SYMBOL_POINTERS && stype != S_NON_LAZY_SYMBOL_POINTERS) continue;
                    if (sects[s].size == 0 || sects[s].reserved1 >= dysymtab->nindirectsyms) continue;
                    void **ptrs = (void **)((uintptr_t)slide + sects[s].addr);
                    uint32_t nptrs = (uint32_t)(sects[s].size / sizeof(void *));
                    if (sects[s].reserved1 + nptrs > dysymtab->nindirectsyms) continue;
                    for (uint32_t k = 0; k < nptrs; k++) {
                        uint32_t symIdx = indirectSyms[sects[s].reserved1 + k];
                        if ((symIdx & (INDIRECT_SYMBOL_ABS | INDIRECT_SYMBOL_LOCAL)) != 0) continue;
                        if (symIdx >= symtab->nsyms) continue;
                        uint32_t strOff = syms[symIdx].n_un.n_strx;
                        if (strOff == 0 || strOff >= symtab->strsize) continue;
                        const char *symName = strtab + strOff;
                        if (!symName || symName[0] != '_') continue;
                        for (size_t r = 0; r < entryCount; r++) {
                            if (strcmp(symName + 1, entries[r].name) == 0) {
                                if (AbAddrWritable((uintptr_t)&ptrs[k])) {
                                    ptrs[k] = entries[r].replacement;
                                }
                                break;
                            }
                        }
                    }
                }
            }
        }
        cursor += cur->cmdsize;
    }
}

static void AbInstallGotStealth(void) {
    AbRebindEntry entries[] = {
        { "_dyld_image_count",      (void *)hook_dyld_image_count },
        { "_dyld_get_image_name",   (void *)hook_dyld_get_image_name },
        { "_dyld_get_image_header", (void *)hook_dyld_get_image_header },
        { "dladdr",                 (void *)hook_dladdr },
        { "access",                 (void *)hook_access },
        { "stat",                   (void *)hook_stat },
        { "lstat",                  (void *)hook_lstat },
        { "fopen",                  (void *)hook_fopen },
        { "sysctl",                 (void *)hook_sysctl },
        { "ptrace",                 (void *)hook_ptrace },
    };
    uint32_t count = AbRawDyldCount();
    for (uint32_t i = 0; i < count; i++) {
        const char *nm = AbRawDyldName(i);
        const struct mach_header *hdr = (const struct mach_header *)AbRawDyldHeader(i);
        if (!nm || !hdr) continue;
        if (strstr(nm, "FreeFire") || strstr(nm, "UnityFramework") || strstr(nm, "DataDome")) {
            intptr_t slide = _dyld_get_image_vmaddr_slide(i);
            AbRebindImage(hdr, slide, entries, sizeof(entries) / sizeof(entries[0]));
        }
    }
}

// -----------------------------------------------------------------------------
// Layer 2: NSURLSession telemetry / anti-cheat endpoint sinkhole
// -----------------------------------------------------------------------------

static BOOL AbShouldBlockURL(NSURL *url) {
    if (!url) return NO;
    NSString *host = url.host.lowercaseString;
    if (host.length == 0) return NO;
    // Allow auth/login/CDN/game hosts untouched
    if ([host containsString:@"loginbp"] ||
        [host containsString:@"clientbp"] ||
        [host containsString:@"version."]) {
        return NO;
    }
    NSArray<NSString *> *blocked = @[
        @"ffanti.",
        @"antibancheat.",
        @"csoversea.stronghold",
        @"stronghold.",
        @"app-measurement.com",
        @"firebaselogging",
        @"crashlytics",
        @"appsflyer",
        @"bugly.",
        @"gigateway.",
        @"selftest.",
        @"traceroute.",
        @"gin.garena",
        @"gin.ggpolarbear",
        @"vodka."
    ];
    for (NSString *pat in blocked) {
        if ([host containsString:pat]) return YES;
    }
    return NO;
}

typedef NSURLSessionDataTask *(*ImpDataTaskReq)(id, SEL, NSURLRequest *);
typedef NSURLSessionDataTask *(*ImpDataTaskReqComp)(id, SEL, NSURLRequest *, void (^)(NSData *, NSURLResponse *, NSError *));
typedef NSURLSessionUploadTask *(*ImpUploadTaskReqData)(id, SEL, NSURLRequest *, NSData *);
typedef NSURLSessionUploadTask *(*ImpUploadTaskReqDataComp)(id, SEL, NSURLRequest *, NSData *, void (^)(NSData *, NSURLResponse *, NSError *));

static ImpDataTaskReq           g_origDataReq          = NULL;
static ImpDataTaskReqComp       g_origDataReqComp      = NULL;
static ImpUploadTaskReqData     g_origUploadData       = NULL;
static ImpUploadTaskReqDataComp g_origUploadDataComp   = NULL;

static NSURLRequest *AbSinkholeRequest(NSURLRequest *req) {
    NSMutableURLRequest *dummy = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"data:,"]];
    dummy.HTTPMethod = @"GET";
    return dummy;
}

static NSURLSessionDataTask *hook_dataTaskWithRequest(id self, SEL _cmd, NSURLRequest *req) {
    if (AbShouldBlockURL(req.URL) && g_origDataReq) {
        return g_origDataReq(self, _cmd, AbSinkholeRequest(req));
    }
    return g_origDataReq(self, _cmd, req);
}

static NSURLSessionDataTask *hook_dataTaskWithRequestComp(id self, SEL _cmd, NSURLRequest *req,
                                                          void (^comp)(NSData *, NSURLResponse *, NSError *)) {
    if (AbShouldBlockURL(req.URL) && g_origDataReqComp) {
        NSURL *origURL = req.URL;
        void (^wrapped)(NSData *, NSURLResponse *, NSError *) = comp ? ^(NSData *d, NSURLResponse *r, NSError *e) {
            (void)d; (void)r; (void)e;
            NSHTTPURLResponse *resp = [[NSHTTPURLResponse alloc] initWithURL:origURL
                                                                  statusCode:204
                                                                 HTTPVersion:@"HTTP/1.1"
                                                                headerFields:@{@"Content-Length": @"0"}];
            comp([NSData data], resp, nil);
        } : nil;
        return g_origDataReqComp(self, _cmd, AbSinkholeRequest(req), wrapped);
    }
    return g_origDataReqComp(self, _cmd, req, comp);
}

static NSURLSessionUploadTask *hook_uploadTaskWithRequestData(id self, SEL _cmd, NSURLRequest *req, NSData *body) {
    if (AbShouldBlockURL(req.URL) && g_origUploadData) {
        return g_origUploadData(self, _cmd, AbSinkholeRequest(req), [NSData data]);
    }
    return g_origUploadData(self, _cmd, req, body);
}

static NSURLSessionUploadTask *hook_uploadTaskWithRequestDataComp(id self, SEL _cmd, NSURLRequest *req, NSData *body,
                                                                  void (^comp)(NSData *, NSURLResponse *, NSError *)) {
    if (AbShouldBlockURL(req.URL) && g_origUploadDataComp) {
        NSURL *origURL = req.URL;
        void (^wrapped)(NSData *, NSURLResponse *, NSError *) = comp ? ^(NSData *d, NSURLResponse *r, NSError *e) {
            (void)d; (void)r; (void)e;
            NSHTTPURLResponse *resp = [[NSHTTPURLResponse alloc] initWithURL:origURL
                                                                  statusCode:204
                                                                 HTTPVersion:@"HTTP/1.1"
                                                                headerFields:@{@"Content-Length": @"0"}];
            comp([NSData data], resp, nil);
        } : nil;
        return g_origUploadDataComp(self, _cmd, AbSinkholeRequest(req), [NSData data], wrapped);
    }
    return g_origUploadDataComp(self, _cmd, req, body, comp);
}

static void AbInstallObjCHooks(void) {
    Class cls = [NSURLSession class];
    Method m1 = class_getInstanceMethod(cls, @selector(dataTaskWithRequest:));
    if (m1) g_origDataReq = (ImpDataTaskReq)method_setImplementation(m1, (IMP)hook_dataTaskWithRequest);

    Method m2 = class_getInstanceMethod(cls, @selector(dataTaskWithRequest:completionHandler:));
    if (m2) g_origDataReqComp = (ImpDataTaskReqComp)method_setImplementation(m2, (IMP)hook_dataTaskWithRequestComp);

    Method m3 = class_getInstanceMethod(cls, @selector(uploadTaskWithRequest:fromData:));
    if (m3) g_origUploadData = (ImpUploadTaskReqData)method_setImplementation(m3, (IMP)hook_uploadTaskWithRequestData);

    Method m4 = class_getInstanceMethod(cls, @selector(uploadTaskWithRequest:fromData:completionHandler:));
    if (m4) g_origUploadDataComp = (ImpUploadTaskReqDataComp)method_setImplementation(m4, (IMP)hook_uploadTaskWithRequestDataComp);
}

// -----------------------------------------------------------------------------
// Layer 3: IL2CPP Runtime AntiBan (writable MethodInfo + static/instance fields)
// -----------------------------------------------------------------------------

typedef void* (*AbIl2cppDomainGet)(void);
typedef void** (*AbIl2cppGetAssemblies)(void *, size_t *);
typedef void* (*AbIl2cppAsmImage)(void *);
typedef const char *(*AbIl2cppImgName)(void *);
typedef void* (*AbIl2cppClsFromName)(void *, const char *, const char *);
typedef void* (*AbIl2cppClsMethod)(void *, const char *, int);
typedef void* (*AbIl2cppClsField)(void *, const char *);
typedef void  (*AbIl2cppFieldStaticSet)(void *, void *);
typedef void  (*AbIl2cppFieldStaticGet)(void *, void *);
typedef void* (*AbIl2cppObjClass)(void *);
typedef const char *(*AbIl2cppClsName)(void *);

static AbIl2cppDomainGet      ab_domain_get     = NULL;
static AbIl2cppGetAssemblies  ab_get_asms       = NULL;
static AbIl2cppAsmImage       ab_asm_img        = NULL;
static AbIl2cppImgName        ab_img_name       = NULL;
static AbIl2cppClsFromName    ab_cls_from_name  = NULL;
static AbIl2cppClsMethod      ab_cls_method     = NULL;
static AbIl2cppClsField       ab_cls_field      = NULL;
static AbIl2cppFieldStaticSet ab_static_set     = NULL;
static AbIl2cppFieldStaticGet ab_static_get     = NULL;
static AbIl2cppObjClass       ab_obj_cls        = NULL;
static AbIl2cppClsName        ab_cls_name       = NULL;

static void* g_gameImage = NULL;
static void* g_clsLogin = NULL;
static void* g_clsSkinMod = NULL;
static void* g_clsGameConfig = NULL;
static void* g_clsFFAntiCLF = NULL;
static void* g_clsFFAntiDAP = NULL;
static void* g_clsSingletonCtx = NULL;
static void* g_fldSingletonModules = NULL;

static void AbNoopStub(void) {}
static uint8_t AbFalseStub(void) { return 0; }
static uint8_t AbTrueStub(void) { return 1; }

static void AbPatchMethodInfo(void *klass, const char *name, int argc, uintptr_t expectedRva, void *fn) {
    if (!klass || !ab_cls_method || !g_unityBaseAB || !fn) return;
    void *m = ab_cls_method(klass, name, argc);
    if (!IsValidPtr((uintptr_t)m) || !AbAddrWritable((uintptr_t)m)) return;
    uintptr_t curPtr = 0;
    if (!AbSafeRead((uintptr_t)m, &curPtr, sizeof(curPtr))) return;
    if (curPtr == (g_unityBaseAB + expectedRva)) {
        *(uintptr_t *)m = (uintptr_t)fn;
    }
}

static void AbSetStaticBool(void *klass, const char *fieldName, uint8_t val) {
    if (!klass || !ab_cls_field || !ab_static_set) return;
    void *f = ab_cls_field(klass, fieldName);
    if (f) ab_static_set(f, &val);
}

static void AbSetStaticNull(void *klass, const char *fieldName) {
    if (!klass || !ab_cls_field || !ab_static_set) return;
    void *f = ab_cls_field(klass, fieldName);
    void *zero = NULL;
    if (f) ab_static_set(f, &zero);
}

static void AbScrubStaticFlags(void) {
    if (g_clsGameConfig) {
        AbSetStaticBool(g_clsGameConfig, "DebugHack", 0);
        AbSetStaticBool(g_clsGameConfig, "TestModeEnabled", 0);
        AbSetStaticBool(g_clsGameConfig, "EnableRemoteConsole", 0);
    }
    if (g_clsFFAntiCLF) {
        AbSetStaticBool(g_clsFFAntiCLF, "BONNDIFOMCB", 0);
        AbSetStaticBool(g_clsFFAntiCLF, "NOGNIMPLKIB", 0);
        AbSetStaticBool(g_clsFFAntiCLF, "BJOBMNEFINN", 0);
        AbSetStaticBool(g_clsFFAntiCLF, "OIEBKANEPMK", 0);
        AbSetStaticBool(g_clsFFAntiCLF, "DNHAGKCKLLA", 0);
        AbSetStaticBool(g_clsFFAntiCLF, "IHGECGPFNDE", 0);
        AbSetStaticBool(g_clsFFAntiCLF, "HACDLMDFFGD", 0);
        AbSetStaticBool(g_clsFFAntiCLF, "HGLMIGPIAHA", 0);
        AbSetStaticNull(g_clsFFAntiCLF, "ONFCNHLAFGI");
        AbSetStaticNull(g_clsFFAntiCLF, "MEFCBOMLFNG");
    }
    if (g_clsFFAntiDAP) {
        AbSetStaticBool(g_clsFFAntiDAP, "BFAIGKBPLFG", 0);
        AbSetStaticBool(g_clsFFAntiDAP, "ELMMAFDECIG", 0);
        AbSetStaticBool(g_clsFFAntiDAP, "LBMINEECMJL", 0);
    }
}

static void AbScrubSingletons(void) {
    if (!g_clsSingletonCtx || !g_fldSingletonModules || !ab_static_get || !ab_obj_cls || !ab_cls_name) return;
    uintptr_t listObj = 0;
    ab_static_get(g_fldSingletonModules, &listObj);
    if (!IsValidPtr(listObj)) return;
    uintptr_t items = 0;
    int32_t size = 0;
    if (!AbSafeRead(listObj + 0x10, &items, sizeof(items)) || !IsValidPtr(items)) return;
    if (!AbSafeRead(listObj + 0x18, &size, sizeof(size)) || size <= 0 || size > 512) return;
    uintptr_t arrLen = 0;
    if (!AbSafeRead(items + 0x18, &arrLen, sizeof(arrLen)) || (uintptr_t)size > arrLen) return;

    for (int32_t i = 0; i < size; i++) {
        uintptr_t mod = 0;
        if (!AbSafeRead(items + 0x20 + (uintptr_t)i * sizeof(void *), &mod, sizeof(mod)) || !IsValidPtr(mod)) continue;
        void *k = ab_obj_cls((void *)mod);
        if (!IsValidPtr((uintptr_t)k)) continue;
        const char *cname = ab_cls_name(k);
        if (!cname) continue;
        if (strcmp(cname, "UIModelManager") == 0) {
            // Walk m_ModelLists (Offset 0x20 in GCommon.UIModelManager)
            uintptr_t mList = 0;
            if (!AbSafeRead(mod + 0x20, &mList, sizeof(mList)) || !IsValidPtr(mList)) continue;
            uintptr_t mItems = 0;
            int32_t mSize = 0;
            if (!AbSafeRead(mList + 0x10, &mItems, sizeof(mItems)) || !IsValidPtr(mItems)) continue;
            if (!AbSafeRead(mList + 0x18, &mSize, sizeof(mSize)) || mSize <= 0 || mSize > 512) continue;
            uintptr_t mArrLen = 0;
            if (!AbSafeRead(mItems + 0x18, &mArrLen, sizeof(mArrLen)) || (uintptr_t)mSize > mArrLen) continue;
            for (int32_t j = 0; j < mSize; j++) {
                uintptr_t model = 0;
                if (!AbSafeRead(mItems + 0x20 + (uintptr_t)j * sizeof(void *), &model, sizeof(model)) || !IsValidPtr(model)) continue;
                void *mk = ab_obj_cls((void *)model);
                if (!IsValidPtr((uintptr_t)mk)) continue;
                const char *mname = ab_cls_name(mk);
                if (!mname) continue;
                if (strcmp(mname, "UIModelLogin") == 0) {
                    if (AbAddrWritable(model + OFFSET_UIModelLogin_ffantihackEnabled)) {
                        *(uint8_t *)(model + OFFSET_UIModelLogin_ffantihackGPPProcessed) = 1;
                        *(uint8_t *)(model + OFFSET_UIModelLogin_EnableDebugUpload)      = 0;
                        *(uint8_t *)(model + OFFSET_UIModelLogin_AutoUploadLastLog)      = 0;
                        *(uint8_t *)(model + OFFSET_UIModelLogin_ffantihackEnabled)      = 0;
                        *(uint8_t *)(model + OFFSET_UIModelLogin_ffantihackHPEEnabled)   = 0;
                    }
                } else if (strcmp(mname, "UIModelSkinModCheck") == 0) {
                    if (AbAddrWritable(model + OFFSET_UIModelSkinModCheck_isHacker)) {
                        *(uint8_t *)(model + OFFSET_UIModelSkinModCheck_isHacker) = 0;
                    }
                }
            }
            break;
        }
    }
}

void AbInstallIl2CppAntiBan(uintptr_t unityBase) {
    os_unfair_lock_lock(&g_abLock);
    if (g_il2cppHooked) { os_unfair_lock_unlock(&g_abLock); return; }
    g_unityBaseAB = unityBase;

    ab_domain_get    = (AbIl2cppDomainGet)dlsym(RTLD_DEFAULT, "il2cpp_domain_get");
    ab_get_asms      = (AbIl2cppGetAssemblies)dlsym(RTLD_DEFAULT, "il2cpp_domain_get_assemblies");
    ab_asm_img       = (AbIl2cppAsmImage)dlsym(RTLD_DEFAULT, "il2cpp_assembly_get_image");
    ab_img_name      = (AbIl2cppImgName)dlsym(RTLD_DEFAULT, "il2cpp_image_get_name");
    ab_cls_from_name = (AbIl2cppClsFromName)dlsym(RTLD_DEFAULT, "il2cpp_class_from_name");
    ab_cls_method    = (AbIl2cppClsMethod)dlsym(RTLD_DEFAULT, "il2cpp_class_get_method_from_name");
    ab_cls_field     = (AbIl2cppClsField)dlsym(RTLD_DEFAULT, "il2cpp_class_get_field_from_name");
    ab_static_set    = (AbIl2cppFieldStaticSet)dlsym(RTLD_DEFAULT, "il2cpp_field_static_set_value");
    ab_static_get    = (AbIl2cppFieldStaticGet)dlsym(RTLD_DEFAULT, "il2cpp_field_static_get_value");
    ab_obj_cls       = (AbIl2cppObjClass)dlsym(RTLD_DEFAULT, "il2cpp_object_get_class");
    ab_cls_name      = (AbIl2cppClsName)dlsym(RTLD_DEFAULT, "il2cpp_class_get_name");

    if (!ab_domain_get || !ab_get_asms || !ab_cls_from_name || !ab_cls_method) {
        os_unfair_lock_unlock(&g_abLock);
        return;
    }

    void *domain = ab_domain_get();
    if (!IsValidPtr((uintptr_t)domain)) { os_unfair_lock_unlock(&g_abLock); return; }
    size_t count = 0;
    void **asms = ab_get_asms(domain, &count);
    if (!asms || count == 0 || count > 2048) { os_unfair_lock_unlock(&g_abLock); return; }

    for (size_t i = 0; i < count; i++) {
        void *img = ab_asm_img ? ab_asm_img(asms[i]) : NULL;
        if (!IsValidPtr((uintptr_t)img)) continue;
        const char *nm = ab_img_name ? ab_img_name(img) : NULL;
        if (nm && strstr(nm, "Assembly-CSharp")) {
            g_gameImage = img;
            break;
        }
    }
    if (!g_gameImage) { os_unfair_lock_unlock(&g_abLock); return; }

    g_clsLogin        = ab_cls_from_name(g_gameImage, "COW", "UIModelLogin");
    g_clsSkinMod      = ab_cls_from_name(g_gameImage, "COW", "UIModelSkinModCheck");
    g_clsGameConfig   = ab_cls_from_name(g_gameImage, "COW", "GameConfig");
    g_clsFFAntiCLF    = ab_cls_from_name(g_gameImage, "ffantihack", "CLFIIKMGKHI");
    g_clsFFAntiDAP    = ab_cls_from_name(g_gameImage, "ffantihack", "DAPAGLLINEL");
    g_clsSingletonCtx = ab_cls_from_name(g_gameImage, "GCommon", "SingletonModuleAppContext");
    if (g_clsSingletonCtx && ab_cls_field) {
        g_fldSingletonModules = ab_cls_field(g_clsSingletonCtx, "Modules");
    }

    void *clsFacade   = ab_cls_from_name(g_gameImage, "COW", "GameFacade");
    void *clsStartup  = ab_cls_from_name(g_gameImage, "COW", "GameStartup");
    void *clsBug      = ab_cls_from_name(g_gameImage, "COW", "BugReport");
    void *clsResUpd   = ab_cls_from_name(g_gameImage, "GCommon", "ResHotUpdater");

    // 1. UIModelLogin anti-hack & lib/mem scan methods
    AbPatchMethodInfo(g_clsLogin, "GetffantihackEnabled",          0, RVA_UIModelLogin_GetffantihackEnabled,      (void *)AbFalseStub);
    AbPatchMethodInfo(g_clsLogin, "GetEffectiveffantihackEnabled", 0, RVA_UIModelLogin_GetEffectiveffantiEnabled, (void *)AbFalseStub);
    AbPatchMethodInfo(g_clsLogin, "GetffantihackEnabledTempValue", 1, RVA_UIModelLogin_GetffantiTempValue,        (void *)AbFalseStub);
    AbPatchMethodInfo(g_clsLogin, "ProcessffantihackOpen",         1, RVA_UIModelLogin_ProcessffantihackOpen,     (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsLogin, "ProcessffantihackGGP",          1, RVA_UIModelLogin_ProcessffantihackGGP,      (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsLogin, "ProcessAH",                     1, RVA_UIModelLogin_ProcessAH,                 (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsLogin, "ProcessBugReport",              1, RVA_UIModelLogin_ProcessBugReport,          (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsLogin, "GenerateLibMapAndMem",          1, RVA_UIModelLogin_GenerateLibMapAndMem,      (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsLogin, "GenerateLibMapAndMemThread",    1, RVA_UIModelLogin_GenerateLibMapAndMemThread,(void *)AbNoopStub);

    // 2. UIModelSkinModCheck
    AbPatchMethodInfo(g_clsSkinMod, "TimeCheck",                     0, RVA_UIModelSkinModCheck_TimeCheck,   (void *)AbFalseStub);
    AbPatchMethodInfo(g_clsSkinMod, "MD5Check",                      0, RVA_UIModelSkinModCheck_MD5Check,    (void *)AbTrueStub);
    AbPatchMethodInfo(g_clsSkinMod, "PopUpCheck",                    0, RVA_UIModelSkinModCheck_PopUpCheck,  (void *)AbFalseStub);
    AbPatchMethodInfo(g_clsSkinMod, "RequestHackerWarningInfo",      3, RVA_UIModelSkinModCheck_RequestWarn, (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsSkinMod, "SendFixLog",                    1, RVA_UIModelSkinModCheck_SendFixLog,  (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsSkinMod, "CheckPlayerRepairClientSuccess",0, RVA_UIModelSkinModCheck_CheckRepair, (void *)AbNoopStub);

    // 3. GameConfig / GameFacade / GameStartup / BugReport
    AbPatchMethodInfo(g_clsGameConfig, "get_CheckHacker",              0, RVA_GameConfig_get_CheckHacker,            (void *)AbFalseStub);
    AbPatchMethodInfo(clsFacade,       "IsEmulator",                   0, RVA_GameFacade_IsEmulator,                 (void *)AbFalseStub);
    AbPatchMethodInfo(clsFacade,       "NeedffantihackEmulatorCheck",  0, RVA_GameFacade_NeedffantiEmulatorCheck,    (void *)AbFalseStub);
    AbPatchMethodInfo(clsStartup,      "CheckEnableBugReportEarly",    0, RVA_GameStartup_CheckEnableBugReportEarly, (void *)AbFalseStub);
    AbPatchMethodInfo(clsBug,          "get_Enabled",                  0, RVA_BugReport_get_Enabled,                 (void *)AbFalseStub);
    AbPatchMethodInfo(clsBug,          "Init",                         0, RVA_BugReport_Init,                        (void *)AbNoopStub);
    AbPatchMethodInfo(clsBug,          "Report",                       3, RVA_BugReport_Report3,                     (void *)AbNoopStub);
    AbPatchMethodInfo(clsBug,          "Report",                       1, RVA_BugReport_ReportEx,                    (void *)AbNoopStub);

    // 4. ResHotUpdater hash verification
    AbPatchMethodInfo(clsResUpd, "FinalHash",                         0, RVA_ResHotUpdater_FinalHash,            (void *)AbNoopStub);
    AbPatchMethodInfo(clsResUpd, "NotifyFileHashedForHashCheck",      4, RVA_ResHotUpdater_NotifyFileHashedCheck,(void *)AbNoopStub);
    AbPatchMethodInfo(clsResUpd, "CheckFileNeedHashCheckForNewDownload",2,RVA_ResHotUpdater_CheckNeedHashDownload,(void *)AbFalseStub);

    // 5. ffantihack classes
    AbPatchMethodInfo(g_clsFFAntiCLF, "BGFDKDLDEFB", 2, RVA_ffantihack_CLF_BGFDKDLDEFB, (void *)AbFalseStub);
    AbPatchMethodInfo(g_clsFFAntiCLF, "AEGKNCNMDKD", 2, RVA_ffantihack_CLF_AEGKNCNMDKD, (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsFFAntiCLF, "DLJMPKCONFC", 1, RVA_ffantihack_CLF_DLJMPKCONFC, (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsFFAntiCLF, "HFNKPKPCCHL", 3, RVA_ffantihack_CLF_HFNKPKPCCHL, (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsFFAntiCLF, "KDNBCADJIGH", 1, RVA_ffantihack_CLF_KDNBCADJIGH, (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsFFAntiCLF, "GPCNDKMBNMC", 0, RVA_ffantihack_CLF_GPCNDKMBNMC, (void *)AbFalseStub);

    AbPatchMethodInfo(g_clsFFAntiDAP, "FILJLLNLBLD", 1, RVA_ffantihack_DAP_FILJLLNLBLD, (void *)AbNoopStub);
    AbPatchMethodInfo(g_clsFFAntiDAP, "GPCNDKMBNMC", 0, RVA_ffantihack_DAP_GPCNDKMBNMC, (void *)AbFalseStub);
    AbPatchMethodInfo(g_clsFFAntiDAP, "DDHFBBAPMOD", 1, RVA_ffantihack_DAP_DDHFBBAPMOD, (void *)AbNoopStub);

    AbScrubStaticFlags();
    AbScrubSingletons();
    g_il2cppHooked = YES;
    os_unfair_lock_unlock(&g_abLock);
}

void AbTickAntiBan(void) {
    if (!g_il2cppHooked) return;
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    if (now - g_lastScrub < 0.5) return;
    g_lastScrub = now;
    AbScrubStaticFlags();
    AbScrubSingletons();
}

void AbProtectWindowCapture(UIWindow *window) {
    if (!window || !NSThread.isMainThread) return;
    SEL setSel = NSSelectorFromString(@"setDisableUpdateMask:");
    SEL getSel = NSSelectorFromString(@"disableUpdateMask");
    if (![window.layer respondsToSelector:setSel] || ![window.layer respondsToSelector:getSel]) return;
    @try {
        NSNumber *orig = [window.layer valueForKey:@"disableUpdateMask"];
        if ([orig isKindOfClass:[NSNumber class]]) {
            NSInteger mask = orig.integerValue | (1 << 1) | (1 << 4);
            [window.layer setValue:@(mask) forKey:@"disableUpdateMask"];
        }
    } @catch (NSException *e) {
    }
}

void AbInitAntiBan(void) {
    os_unfair_lock_lock(&g_abLock);
    if (g_abInited) { os_unfair_lock_unlock(&g_abLock); return; }
    g_abInited = YES;

    Dl_info selfInfo;
    if (dladdr((const void *)&AbInitAntiBan, &selfInfo) && selfInfo.dli_fbase) {
        g_selfBase = (uintptr_t)selfInfo.dli_fbase;
    }

    g_origDyldCount  = (FnDyldCount)dlsym(RTLD_NEXT, "_dyld_image_count");
    g_origDyldName   = (FnDyldName)dlsym(RTLD_NEXT, "_dyld_get_image_name");
    g_origDyldHeader = (FnDyldHeader)dlsym(RTLD_NEXT, "_dyld_get_image_header");
    g_origDladdr     = (FnDladdr)dlsym(RTLD_NEXT, "dladdr");
    g_origAccess     = (FnAccess)dlsym(RTLD_NEXT, "access");
    g_origStat       = (FnStat)dlsym(RTLD_NEXT, "stat");
    g_origLstat      = (FnStat)dlsym(RTLD_NEXT, "lstat");
    g_origFopen      = (FnFopen)dlsym(RTLD_NEXT, "fopen");
    g_origSysctl     = (FnSysctl)dlsym(RTLD_NEXT, "sysctl");
    g_origPtrace     = (FnPtrace)dlsym(RTLD_NEXT, "ptrace");
    os_unfair_lock_unlock(&g_abLock);

    AbInstallGotStealth();
    AbInstallObjCHooks();
}
