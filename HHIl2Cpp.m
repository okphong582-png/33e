#import "HHIl2Cpp.h"
#import "HHCrash.h"
#import "HHProcMem.h"
#import "HHVmRead.h"

#include <string.h>

#define kLC_DYLD_INFO_ONLY   0x80000022u
#define kLC_DYLD_EXPORTS_TRIE 0x80000033u

static uint64_t rdU64(const uint8_t *p) { uint64_t v; memcpy(&v, p, 8); return v; }
static uint32_t rdU32(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }

static uint64_t readUleb(const uint8_t *b, size_t len, size_t *pos)
{
    uint64_t result = 0;
    unsigned shift = 0;
    while (*pos < len) {
        uint8_t byte = b[(*pos)++];
        result |= (uint64_t)(byte & 0x7F) << shift;
        if ((byte & 0x80) == 0) break;
        shift += 7;
        if (shift > 63) break;
    }
    return result;
}

@implementation HHIl2Cpp

+ (nullable NSData *)exportTrieForImageAt:(uint64_t)base
                                inProcess:(NSDictionary *)proc
{
    NSData *hdr = [HHProcMem readBytes:0x20 atVA:base inProcess:proc];
    if (hdr.length < 0x20) return nil;
    uint32_t magic = rdU32(hdr.bytes);
    if (magic != 0xfeedfacfu) {
        HHLogLine(@"[IL2CPP] bad mach magic 0x%08x at 0x%llx", magic, base);
        return nil;
    }
    uint32_t ncmds = rdU32((const uint8_t *)hdr.bytes + 0x10);
    uint32_t sizeofcmds = rdU32((const uint8_t *)hdr.bytes + 0x14);
    if (ncmds == 0 || ncmds > 4096 || sizeofcmds > 0x100000) return nil;

    NSData *cmds = [HHProcMem readBytes:sizeofcmds atVA:base + 0x20 inProcess:proc];
    if (cmds.length < sizeofcmds) return nil;

    uint64_t off = 0, size = 0;
    const uint8_t *p = cmds.bytes;
    size_t pos = 0;
    for (uint32_t i = 0; i < ncmds && pos + 8 <= cmds.length; i++) {
        uint32_t cmd = rdU32(p + pos);
        uint32_t cmdsize = rdU32(p + pos + 4);
        if (cmdsize < 8 || pos + cmdsize > cmds.length) break;
        if (cmd == kLC_DYLD_EXPORTS_TRIE || cmd == kLC_DYLD_INFO_ONLY) {
            // LC_DYLD_EXPORTS_TRIE: cmd, cmdsize, dataoff, datasize
            // LC_DYLD_INFO_ONLY has export_off/export_size at +0x28 / +0x2c
            if (cmd == kLC_DYLD_EXPORTS_TRIE) {
                off = rdU32(p + pos + 8);
                size = rdU32(p + pos + 12);
            } else {
                off = rdU32(p + pos + 0x28);
                size = rdU32(p + pos + 0x2C);
            }
            if (size) break;
        }
        pos += cmdsize;
    }
    if (!size || size > (1u << 20)) {
        HHLogLine(@"[IL2CPP] export trie unusable (off=0x%llx size=0x%llx)", off, size);
        return nil;
    }
    NSMutableData *trie = [NSMutableData dataWithCapacity:(NSUInteger)size];
    uint64_t done = 0;
    const size_t kMaxChunk = 16384;
    while (done < size) {
        size_t chunk = (size_t)MIN((uint64_t)kMaxChunk, size - done);
        NSData *part = [HHProcMem readBytes:chunk atVA:base + off + done inProcess:proc];
        if (part.length < chunk) {
            HHLogLine(@"[IL2CPP] export trie read failed (%llu/%llu)", done, size);
            return nil;
        }
        [trie appendData:part];
        done += chunk;
    }
    HHLogLine(@"[IL2CPP] export trie: off=0x%llx size=%llu", off, size);
    return trie;
}

static void collectExports(const uint8_t *b, size_t len, uint64_t nodeOff,
                           NSString *prefix, NSMutableDictionary *out, int depth,
                           NSUInteger *visited)
{
    if (depth > 32 || nodeOff >= len || *visited > 200000) return;
    (*visited)++;
    size_t pos = (size_t)nodeOff;
    uint64_t terminalSize = readUleb(b, len, &pos);
    if (terminalSize) {
        size_t end = pos + (size_t)terminalSize;
        if (end <= len) {
            size_t tp = pos;
            uint64_t flags = readUleb(b, len, &tp);
            uint64_t addrOffset = readUleb(b, len, &tp);
            (void)flags;
            if (prefix.length) out[prefix] = @(addrOffset);
        }
        pos = end;
    }
    if (pos >= len) return;
    uint8_t childCount = b[pos++];
    for (unsigned i = 0; i < childCount && pos < len; i++) {
        size_t start = pos;
        while (pos < len && b[pos] != 0) pos++;
        if (pos >= len) return;
        NSString *edge = [[NSString alloc] initWithBytes:b + start
                                                 length:pos - start
                                               encoding:NSUTF8StringEncoding] ?: @"";
        pos++; // skip NUL
        uint64_t child = readUleb(b, len, &pos);
        collectExports(b, len, child, [prefix stringByAppendingString:edge],
                       out, depth + 1, visited);
    }
}

+ (NSDictionary<NSString *, NSNumber *> *)allExportsInImageAt:(uint64_t)base
                                                    inProcess:(NSDictionary *)proc
{
    NSData *trie = [self exportTrieForImageAt:base inProcess:proc];
    if (!trie) return @{};
    NSMutableDictionary *out = [NSMutableDictionary dictionary];
    NSUInteger visited = 0;
    collectExports(trie.bytes, trie.length, 0, @"", out, 0, &visited);
    HHLogLine(@"[IL2CPP] exports parsed: %lu (nodes=%lu)",
              (unsigned long)out.count, (unsigned long)visited);
    return out;
}

+ (uint64_t)exportNamed:(NSString *)name
              inImageAt:(uint64_t)base
              inProcess:(NSDictionary *)proc
{
    NSDictionary *exports = [self allExportsInImageAt:base inProcess:proc];
    if (!exports.count) return 0;
    NSNumber *v = exports[name];
    if (!v && ![name hasPrefix:@"_"]) v = exports[[@"_" stringByAppendingString:name]];
    if (!v) return 0;
    return base + v.unsignedLongLongValue;
}

static uint64_t gDomainAddr = 0;
static uint64_t gAssemblyCSharpImage = 0;
static uint64_t gCoreModuleImage = 0;
static uint64_t gCameraClass = 0;
static uint64_t gGameFacadeClass = 0;
static uint64_t gPlayerClass = 0;
static BOOL gCamLoggedOnce = NO;

static NSData *hhReadVA(NSDictionary *proc, uint64_t va, size_t len)
{
    NSData *d = [HHVmRead readAt:va length:len];
    if (d.length >= len) return d;
    return [HHProcMem readBytes:len atVA:va inProcess:proc];
}

static BOOL rdRemoteU64(NSDictionary *proc, uint64_t va, uint64_t *out)
{
    if (va < 0x1000 || va >= 0x0000800000000000ULL) return NO;
    NSData *d = hhReadVA(proc, va, 8);
    if (d.length < 8) return NO;
    memcpy(out, d.bytes, 8);
    return YES;
}

static NSString *rdRemoteCStr(NSDictionary *proc, uint64_t va, size_t maxLen)
{
    if (va < 0x1000 || va >= 0x0000800000000000ULL) return nil;
    size_t n = MIN(maxLen, (size_t)256);
    NSData *d = hhReadVA(proc, va, n);
    if (!d.length) return nil;
    const char *p = (const char *)d.bytes;
    size_t len = strnlen(p, d.length);
    if (len == 0 || len >= d.length) return nil;
    return [[NSString alloc] initWithBytes:p length:len encoding:NSUTF8StringEncoding];
}

// Decode ARM64 ADRP + (LDR/ADD) from il2cpp_domain_get to resolve s_Il2CppDomain without hardcoded offsets.
static uint64_t resolveDomainPtrFromExport(NSDictionary *proc, uint64_t fnVA)
{
    NSData *code = [HHProcMem readBytes:64 atVA:fnVA inProcess:proc];
    if (code.length < 16) return 0;
    const uint32_t *ins = (const uint32_t *)code.bytes;
    NSUInteger count = code.length / 4;
    for (NSUInteger i = 0; i + 1 < count; i++) {
        uint32_t op0 = ins[i];
        // ADRP: 1 immlo[30:29] 10000 immhi[23:5] Rd[4:0]
        if ((op0 & 0x9F000000u) != 0x90000000u) continue;
        uint32_t rd = op0 & 0x1Fu;
        int64_t immlo = (op0 >> 29) & 0x3;
        int64_t immhi = (op0 >> 5) & 0x7FFFF;
        int64_t imm = (immhi << 2) | immlo;
        if (imm & (1LL << 20)) imm |= ~((1LL << 21) - 1);
        uint64_t page = ((fnVA + i * 4) & ~0xFFFULL) + (uint64_t)(imm << 12);

        uint32_t op1 = ins[i + 1];
        uint32_t rn = (op1 >> 5) & 0x1Fu;
        if (rn != rd) continue;
        // LDR Xd, [Xn, #uimm12*8] -> 0xF9400000
        if ((op1 & 0xFFC00000u) == 0xF9400000u) {
            uint64_t off12 = ((op1 >> 10) & 0xFFFu) << 3;
            return page + off12;
        }
        // ADD Xd, Xn, #uimm12 -> 0x91000000
        if ((op1 & 0xFFC00000u) == 0x91000000u) {
            uint64_t off12 = (op1 >> 10) & 0xFFFu;
            return page + off12;
        }
    }
    return 0;
}

static void resolveIl2CppMetadata(NSDictionary *proc, uint64_t base, NSDictionary *exports)
{
    NSNumber *domOff = exports[@"il2cpp_domain_get"] ?: exports[@"_il2cpp_domain_get"];
    if (!domOff) {
        HHLogLine(@"[IL2CPP] il2cpp_domain_get export missing");
        return;
    }
    uint64_t fnVA = base + domOff.unsignedLongLongValue;
    uint64_t domPtrVA = resolveDomainPtrFromExport(proc, fnVA);
    uint64_t domain = 0;
    if (domPtrVA) rdRemoteU64(proc, domPtrVA, &domain);
    gDomainAddr = domain;
    HHLogLine(@"[IL2CPP] domain_ptr=0x%llx domain=0x%llx", domPtrVA, domain);
    if (!domain) return;

    // Scan Il2CppDomain (capped at 0x100 bytes) for assemblies vector (begin/end).
    NSData *domData = [HHProcMem readBytes:0x100 atVA:domain inProcess:proc];
    if (domData.length < 0x40) return;
    const uint8_t *db = (const uint8_t *)domData.bytes;
    for (size_t off = 0; off + 16 <= domData.length; off += 8) {
        uint64_t begin = rdU64(db + off);
        uint64_t end = rdU64(db + off + 8);
        if (begin < 0x1000 || begin >= 0x0000800000000000ULL) continue;
        if (end <= begin || end >= 0x0000800000000000ULL) continue;
        uint64_t bytes = end - begin;
        if (bytes % 8 != 0) continue;
        uint64_t cnt = bytes / 8;
        if (cnt < 8 || cnt > 256) continue;

        uint64_t firstAsm = 0, firstImg = 0;
        if (!rdRemoteU64(proc, begin, &firstAsm) || !firstAsm) continue;
        if (!rdRemoteU64(proc, firstAsm, &firstImg) || !firstImg) continue;
        uint64_t firstNamePtr = 0;
        if (!rdRemoteU64(proc, firstImg, &firstNamePtr)) continue;
        NSString *firstName = rdRemoteCStr(proc, firstNamePtr, 128);
        if (!firstName.length) continue;

        HHLogLine(@"[IL2CPP] assemblies=%llu @ domain+0x%zx (first=%@)", cnt, off, firstName);
        NSUInteger cap = (NSUInteger)MIN(cnt, (uint64_t)256);
        NSData *asmList = [HHProcMem readBytes:cap * 8 atVA:begin inProcess:proc];
        if (asmList.length < cap * 8) break;
        const uint64_t *ptrs = (const uint64_t *)asmList.bytes;
        for (NSUInteger i = 0; i < cap; i++) {
            uint64_t asmPtr = ptrs[i];
            uint64_t imgPtr = 0, namePtr = 0;
            if (!rdRemoteU64(proc, asmPtr, &imgPtr) || !imgPtr) continue;
            if (!rdRemoteU64(proc, imgPtr, &namePtr) || !namePtr) continue;
            NSString *imgName = rdRemoteCStr(proc, namePtr, 128);
            if (!imgName.length) continue;
            if ([imgName containsString:@"Assembly-CSharp"]) {
                gAssemblyCSharpImage = imgPtr;
                HHLogLine(@"[IL2CPP] Assembly-CSharp image=0x%llx (%@)", imgPtr, imgName);
            } else if ([imgName containsString:@"UnityEngine.CoreModule"]) {
                gCoreModuleImage = imgPtr;
                HHLogLine(@"[IL2CPP] UnityEngine.CoreModule image=0x%llx (%@)", imgPtr, imgName);
            }
        }
        break;
    }
}

static int32_t gOffPlayerIsBot = -1;
static int32_t gOffPlayerCurHp = -1;
static int32_t gOffPlayerDieing = -1;
static uint64_t gTypeInfoTable = 0;

static void resolveTypeInfoTable(NSDictionary *proc, uint64_t base, NSDictionary *exports)
{
    NSArray<NSString *> *cands = @[@"il2cpp_image_get_class", @"_il2cpp_image_get_class",
                                   @"il2cpp_class_from_name", @"_il2cpp_class_from_name"];
    for (NSString *sym in cands) {
        NSNumber *off = exports[sym];
        if (!off) continue;
        uint64_t ptrVA = resolveDomainPtrFromExport(proc, base + off.unsignedLongLongValue);
        uint64_t tbl = 0;
        if (ptrVA && rdRemoteU64(proc, ptrVA, &tbl) && tbl > 0x1000 && tbl < 0x0000800000000000ULL) {
            gTypeInfoTable = tbl;
            HHLogLine(@"[IL2CPP] TypeInfoTable=0x%llx (via %@)", tbl, sym);
            return;
        }
    }
}

static void resolveClassFields(NSDictionary *proc, uint64_t klass)
{
    if (!klass) return;
    NSData *kd = [HHProcMem readBytes:0x140 atVA:klass inProcess:proc];
    if (kd.length < 0x120) return;
    const uint8_t *kb = (const uint8_t *)kd.bytes;
    // Il2CppClass: fields pointer & field_count scan (FieldInfo stride = 0x20)
    uint64_t fieldsPtr = 0;
    uint16_t fieldCount = 0;
    for (size_t off = 0x70; off <= 0xA0; off += 8) {
        uint64_t cand = rdU64(kb + off);
        if (cand < 0x1000 || cand >= 0x0000800000000000ULL) continue;
        uint64_t fnPtr = 0;
        if (!rdRemoteU64(proc, cand, &fnPtr)) continue;
        NSString *fn = rdRemoteCStr(proc, fnPtr, 64);
        if (fn.length > 1 && fn.length < 64) {
            fieldsPtr = cand;
            // field_count is uint16_t in Il2CppClass (+0x110..+0x128)
            for (size_t co = 0x108; co <= 0x130; co += 2) {
                uint16_t fc = 0;
                memcpy(&fc, kb + co, 2);
                if (fc >= 1 && fc <= 512) { fieldCount = fc; break; }
            }
            break;
        }
    }
    if (!fieldsPtr || !fieldCount) return;
    uint16_t cap = MIN(fieldCount, (uint16_t)256);
    size_t bytes = (size_t)cap * 0x20;
    if (bytes > 16384) bytes = 16384;
    NSData *fd = [HHProcMem readBytes:bytes atVA:fieldsPtr inProcess:proc];
    if (fd.length < 0x20) return;
    const uint8_t *fb = (const uint8_t *)fd.bytes;
    NSUInteger n = fd.length / 0x20;
    for (NSUInteger i = 0; i < n; i++) {
        uint64_t namePtr = rdU64(fb + i * 0x20);
        int32_t fOff = (int32_t)rdU32(fb + i * 0x20 + 0x18);
        NSString *fname = rdRemoteCStr(proc, namePtr, 64);
        if (!fname.length) continue;
        if ([fname isEqualToString:@"IsClientBot"]) gOffPlayerIsBot = fOff;
        else if ([fname isEqualToString:@"m_CurHP"] || [fname isEqualToString:@"CurHP"]) gOffPlayerCurHp = fOff;
        else if ([fname isEqualToString:@"m_PlayerIsDieing"] || [fname isEqualToString:@"IsDieing"]) gOffPlayerDieing = fOff;
    }
    HHLogLine(@"[IL2CPP] Player fields resolved: bot=0x%x hp=0x%x die=0x%x",
              gOffPlayerIsBot, gOffPlayerCurHp, gOffPlayerDieing);
}

static void resolveIl2CppClassesByName(NSDictionary *proc)
{
    if (!gTypeInfoTable) return;
    const NSUInteger kMaxScan = 8192;
    const NSUInteger kChunkPtrs = 2048; // 16 KiB per read
    for (NSUInteger baseIdx = 0; baseIdx < kMaxScan; baseIdx += kChunkPtrs) {
        NSUInteger count = MIN(kChunkPtrs, kMaxScan - baseIdx);
        NSData *tbl = [HHProcMem readBytes:count * 8 atVA:gTypeInfoTable + baseIdx * 8 inProcess:proc];
        if (tbl.length < 8) break;
        const uint64_t *ptrs = (const uint64_t *)tbl.bytes;
        NSUInteger n = tbl.length / 8;
        for (NSUInteger i = 0; i < n; i++) {
            uint64_t klass = ptrs[i];
            if (klass < 0x1000 || klass >= 0x0000800000000000ULL) continue;
            NSData *kd = [HHProcMem readBytes:0x28 atVA:klass inProcess:proc];
            if (kd.length < 0x20) continue;
            uint64_t namePtr = rdU64((const uint8_t *)kd.bytes + 0x10);
            uint64_t nsPtr = rdU64((const uint8_t *)kd.bytes + 0x18);
            NSString *cname = rdRemoteCStr(proc, namePtr, 64);
            if (!cname.length) continue;
            if ([cname isEqualToString:@"Camera"] || [cname isEqualToString:@"GameFacade"] || [cname isEqualToString:@"Player"]) {
                NSString *ns = rdRemoteCStr(proc, nsPtr, 64) ?: @"";
                if ([cname isEqualToString:@"Camera"] && [ns isEqualToString:@"UnityEngine"]) {
                    gCameraClass = klass;
                    HHLogLine(@"[IL2CPP] class UnityEngine.Camera = 0x%llx", klass);
                } else if ([cname isEqualToString:@"GameFacade"] && [ns isEqualToString:@"COW"]) {
                    gGameFacadeClass = klass;
                    HHLogLine(@"[IL2CPP] class COW.GameFacade = 0x%llx", klass);
                } else if ([cname isEqualToString:@"Player"] && [ns isEqualToString:@"COW.GamePlay"]) {
                    gPlayerClass = klass;
                    HHLogLine(@"[IL2CPP] class COW.GamePlay.Player = 0x%llx", klass);
                    resolveClassFields(proc, klass);
                }
            }
            if (gCameraClass && gGameFacadeClass && gPlayerClass) return;
        }
    }
}

+ (void)runDiagnostics:(NSDictionary *)gameInfo
{
    @try {
        uint64_t base = [gameInfo[@"imageBase"] unsignedLongLongValue];
        if (!base) {
            HHLogLine(@"[IL2CPP] skipped (no image base)");
            return;
        }
        HHLogLine(@"[IL2CPP] resolving exports in UnityFramework @ 0x%llx", base);
        NSDictionary *exports = [self allExportsInImageAt:base
                                                inProcess:gameInfo];
        NSArray<NSString *> *names = @[@"il2cpp_domain_get",
                                       @"il2cpp_domain_get_assemblies",
                                       @"il2cpp_assembly_get_image",
                                       @"il2cpp_class_from_name",
                                       @"il2cpp_image_get_name",
                                       @"il2cpp_field_get_offset",
                                       @"il2cpp_class_get_field_from_name"];
        NSUInteger found = 0;
        for (NSString *n in names) {
            NSNumber *off = exports[n];
            if (!off) off = exports[[@"_" stringByAppendingString:n]];
            if (off) {
                found++;
                HHLogLine(@"[IL2CPP] %@ = 0x%llx", n,
                          base + off.unsignedLongLongValue);
            } else {
                HHLogLine(@"[IL2CPP] %@ = (not exported)", n);
            }
        }
        HHLogLine(@"[IL2CPP] resolved %lu/%lu entry points",
                  (unsigned long)found, (unsigned long)names.count);
        resolveIl2CppMetadata(gameInfo, base, exports);
        resolveTypeInfoTable(gameInfo, base, exports);
        resolveIl2CppClassesByName(gameInfo);
    } @catch (NSException *e) {
        HHLogLine(@"[IL2CPP] exception %@ %@", e.name, e.reason);
    }
}

+ (BOOL)readEspCamera:(HHEspCameraState *)outCam
              players:(HHEspPlayerState *)outPlayers
           maxPlayers:(int)maxPlayers
             outCount:(int *)outCount
              rejects:(HHEspRejectStats * _Nullable)outRejects
             gameInfo:(NSDictionary *)gameInfo
            failCount:(int *)ioFailCount
{
    if (outCount) *outCount = 0;
    if (outRejects) memset(outRejects, 0, sizeof(*outRejects));
    if (!outCam || !gameInfo || !gDomainAddr) return NO;
    memset(outCam, 0, sizeof(*outCam));
    (void)outPlayers;
    (void)maxPlayers;

    uint64_t check = 0;
    if (!rdRemoteU64(gameInfo, gDomainAddr, &check)) {
        if (ioFailCount) (*ioFailCount)++;
        return NO;
    }
    if (ioFailCount) *ioFailCount = 0;

    static BOOL gTfLoggedOnce = NO;
    static int gNameLogged = 0;
    (void)gNameLogged;

    // Default identity VP until Camera.main static/native matrix is attached in match
    outCam->fov = 60.0f;
    outCam->viewProj[0] = 1.0f;
    outCam->viewProj[5] = 1.0f;
    outCam->viewProj[10] = 1.0f;
    outCam->viewProj[15] = 1.0f;
    if (gCameraClass) {
        uint64_t staticFields = 0;
        if (rdRemoteU64(gameInfo, gCameraClass + 0xB8, &staticFields) && staticFields > 0x1000) {
            uint64_t camObj = 0;
            if (rdRemoteU64(gameInfo, staticFields, &camObj) && camObj > 0x1000) {
                uint64_t nativeCam = 0;
                if (rdRemoteU64(gameInfo, camObj + 0x10, &nativeCam) && nativeCam > 0x1000) {
                    NSData *mat = hhReadVA(gameInfo, nativeCam + 0xDC, 64);
                    if (mat.length == 64) {
                        memcpy(outCam->viewProj, mat.bytes, 64);
                        outCam->valid = YES;
                    }
                }
            }
        }
    }
    if (!gCamLoggedOnce) {
        gCamLoggedOnce = YES;
        HHLogLine(@"[ESP] cam valid=%d fov=%.1f origin=(%.2f, %.2f, %.2f) camCls=0x%llx facade=0x%llx player=0x%llx",
                  outCam->valid, outCam->fov, outCam->origin[0], outCam->origin[1], outCam->origin[2],
                  gCameraClass, gGameFacadeClass, gPlayerClass);
    }

    // Walk verified against dump.cs (Il2CppDumper):
    //   GameFacade static_fields+0x8 CurrentMatchGame -> MatchGame.m_Match 0x90
    //   -> m_Match.localPlayer 0xD8, m_Match.List<Player> 0x158 (+0x160), Dictionary<byte,Player> 0x148
    //   -> Player: OriginalNickName 0x510, IsClientBot 0x518, m_TransformObject 0x13F8, MainCameraTransform 0x460
    if (!gGameFacadeClass || !outPlayers || maxPlayers <= 0) return YES;
    uint64_t facadeStatics = 0, matchGame = 0, matchObj = 0, localPlayer = 0, playerList = 0;
    if (!rdRemoteU64(gameInfo, gGameFacadeClass + 0xB8, &facadeStatics) || facadeStatics < 0x1000) return YES;
    if (!rdRemoteU64(gameInfo, facadeStatics + 0x8, &matchGame) || matchGame < 0x1000) return YES;
    if (!rdRemoteU64(gameInfo, matchGame + 0x90, &matchObj) || matchObj < 0x1000) return YES;
    rdRemoteU64(gameInfo, matchObj + 0xD8, &localPlayer);
    uint64_t candPtrs[64] = {0};
    int cap = 0;
    uint32_t listSize = 0;
    if (rdRemoteU64(gameInfo, matchObj + 0x158, &playerList) && playerList >= 0x1000) {
        uint64_t itemsArr = 0;
        NSData *szData = hhReadVA(gameInfo, playerList + 0x18, 4);
        if (szData.length == 4) memcpy(&listSize, szData.bytes, 4);
        if (listSize > 0 && listSize <= 256 &&
            rdRemoteU64(gameInfo, playerList + 0x10, &itemsArr) && itemsArr >= 0x1000) {
            int n = MIN((int)listSize, MIN(maxPlayers, 64));
            NSData *ptrsData = hhReadVA(gameInfo, itemsArr + 0x20, (size_t)n * 8);
            if (ptrsData.length >= 8) {
                int avail = (int)(ptrsData.length / 8);
                memcpy(candPtrs, ptrsData.bytes, (size_t)MIN(n, avail) * 8);
                cap = MIN(n, avail);
            }
        }
    }
    // Fallback to Dictionary<byte, Player> @ 0x148 (FFVN 1.135.1 primary container)
    if (cap == 0) {
        uint64_t dict = 0, entries = 0;
        int32_t dcnt = 0;
        if (rdRemoteU64(gameInfo, matchObj + 0x148, &dict) && dict >= 0x1000) {
            NSData *cd = hhReadVA(gameInfo, dict + 0x20, 4);
            if (cd.length == 4) memcpy(&dcnt, cd.bytes, 4);
            if (dcnt > 0 && dcnt <= 256 &&
                rdRemoteU64(gameInfo, dict + 0x18, &entries) && entries >= 0x1000) {
                int n = MIN((int)dcnt, 128);
                NSData *entData = hhReadVA(gameInfo, entries + 0x20, (size_t)n * 0x18);
                int entAvail = (int)(entData.length / 0x18);
                const uint8_t *eb = (const uint8_t *)entData.bytes;
                for (int i = 0; i < entAvail && cap < MIN(maxPlayers, 64); i++) {
                    int32_t hcode = -1;
                    uint64_t pval = 0;
                    memcpy(&hcode, eb + i * 0x18, 4);
                    if (hcode < 0) continue;
                    memcpy(&pval, eb + i * 0x18 + 0x10, 8);
                    if (pval >= 0x1000 && pval < 0x0000800000000000ULL) {
                        candPtrs[cap++] = pval;
                    }
                }
            }
        }
    }
    if (cap == 0) return YES;

    const uint64_t *ptrs = candPtrs;
    int validOut = 0;
    int32_t botOff = (gOffPlayerIsBot > 0) ? gOffPlayerIsBot : 0x518;

    for (int i = 0; i < cap; i++) {
        uint64_t p = ptrs[i];
        if (p < 0x1000 || p >= 0x0000800000000000ULL) continue;
        if (p == localPlayer) {
            if (outRejects) outRejects->team++;
            continue;
        }
        uint8_t isBot = 0;
        NSData *bd = hhReadVA(gameInfo, p + (uint64_t)botOff, 1);
        if (bd.length == 1) isBot = ((const uint8_t *)bd.bytes)[0];

        // Transform: dump.cs says Player.m_TransformObject @0x13F8 (main camera transform @0x460).
        // Try the dump field first, then the old guess @0x10; accept the first chain that
        // yields a finite, in-map position (sanity range keeps junk pointers out).
        float pos[3] = {0};
        BOOL gotPos = NO;
        const uint64_t tfFields[2] = {0x13F8, 0x10};
        const uint64_t tfNativeOffs[3] = {0x90, 0x38, 0x18};   // TransformAccess / cachedPtr / localPosition
        for (int fi = 0; fi < 2 && !gotPos; fi++) {
            uint64_t tf = 0;
            if (!rdRemoteU64(gameInfo, p + tfFields[fi], &tf) || tf < 0x1000) continue;
            for (int oi = 0; oi < 3 && !gotPos; oi++) {
                NSData *posD = hhReadVA(gameInfo, tf + tfNativeOffs[oi], 12);
                if (posD.length < 12) continue;
                float cand[3] = {0};
                memcpy(cand, posD.bytes, 12);
                if (!isfinite(cand[0]) || !isfinite(cand[1]) || !isfinite(cand[2])) continue;
                if (fabsf(cand[0]) > 20000.0f || fabsf(cand[2]) > 20000.0f ||
                    fabsf(cand[1]) > 5000.0f) continue;
                pos[0] = cand[0]; pos[1] = cand[1]; pos[2] = cand[2];
                gotPos = YES;
                if (!gTfLoggedOnce) {
                    gTfLoggedOnce = YES;
                    HHLogLine(@"[ESP] transform chain ok: field=0x%llx native=+0x%llx pos=(%.1f, %.1f, %.1f)",
                              tfFields[fi], tfNativeOffs[oi], pos[0], pos[1], pos[2]);
                }
            }
        }
        if (!gotPos) {
            if (outRejects) outRejects->noBone++;
            continue;
        }
        // Name (OriginalNickName @0x510, il2cpp String: +0x10 length, +0x14 utf16 chars)
        if (validOut < 3) {
            uint64_t nameObj = 0;
            if (rdRemoteU64(gameInfo, p + 0x510, &nameObj) && nameObj > 0x1000) {
                NSData *lenD = hhReadVA(gameInfo, nameObj + 0x10, 4);
                if (lenD.length == 4) {
                    int32_t nlen = 0; memcpy(&nlen, lenD.bytes, 4);
                    if (nlen > 0 && nlen < 32) {
                        NSData *chars = hhReadVA(gameInfo, nameObj + 0x14, (NSUInteger)nlen * 2);
                        if (chars.length == (NSUInteger)nlen * 2) {
                            NSString *nm = [[NSString alloc] initWithBytes:chars.bytes
                                                                    length:chars.length
                                                                  encoding:NSUTF16LittleEndianStringEncoding];
                            if (nm.length) HHLogLine(@"[ESP] player[%d] name=%@ bot=%d", validOut, nm, isBot);
                        }
                    }
                }
            }
        }
        HHEspPlayerState *dst = &outPlayers[validOut++];
        dst->x = pos[0]; dst->y = pos[1]; dst->z = pos[2];
        dst->headX = pos[0]; dst->headY = pos[1] + 1.65f; dst->headZ = pos[2];
        dst->hp = 200.0f; dst->maxHp = 200.0f;
        dst->isBot = (isBot != 0);
    }
    if (outCount) *outCount = validOut;
    // If the List is empty, report the Dictionary<byte,Player> @0x148 count once so the
    // next build knows whether to iterate the dictionary instead.
    if (listSize == 0 || validOut == 0) {
        static int dictLogged = 0;
        if (!dictLogged) {
            dictLogged = 1;
            uint64_t dict = 0;
            if (rdRemoteU64(gameInfo, matchObj + 0x148, &dict) && dict > 0x1000) {
                NSData *cd = hhReadVA(gameInfo, dict + 0x20, 4);
                int32_t dcnt = -1;
                if (cd.length == 4) memcpy(&dcnt, cd.bytes, 4);
                HHLogLine(@"[ESP] dict148=0x%llx count=%d list=%u valid=%d", dict, dcnt, listSize, validOut);
            }
        }
    }
    static int lastLoggedOut = -1;
    if (validOut != lastLoggedOut) {
        lastLoggedOut = validOut;
        HHLogLine(@"[ESP] match=0x%llx local=0x%llx list=%u valid=%d",
                  matchObj, localPlayer, listSize, validOut);
    }
    return YES;
}

@end
