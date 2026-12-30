#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Read-only memory access to another process through the kernel primitive.
///
/// Nothing here writes to the target: HHProcMem only uses krw_kreadbuf().
/// It works in three layers, each of which logs what it learned:
///
///   1. symbols  - parse the cached kernelcache (Library/Caches/Kernelcaches)
///                 and resolve unslid addresses such as `_allproc`,
///                 `_gPhysBase`, `_gVirtBase`, then add the boot slide.
///   2. process  - walk the allproc list and re-discover the offsets of
///                 `p_name` / `p_pid` inside struct proc by scanning each
///                 entry (so a new xnu layout needs no hardcoded guess).
///   3. memory   - walk the target task's translation tables (39-bit or
///                 42-bit VA) and read bytes through the physical map.
///
/// Every helper is defensive: a failed lookup logs one line and returns nil,
/// it never crashes the app.
@interface HHProcMem : NSObject

/// Parses the cached kernelcache and caches the symbol table in memory.
+ (BOOL)loadSymbols;

/// YES when loadSymbols succeeded and the allproc head pointer is usable.
+ (BOOL)isReady;

/// Looks up an unslid kernel symbol and returns its runtime address
/// (unslid + this boot's slide). Returns 0 when unknown.
+ (uint64_t)addressOfSymbol:(NSString *)name;

/// Walks the allproc list. Each entry describes one process:
///   proc (NSNumber, kernel address), name (NSString), pid (NSNumber)
+ (NSArray<NSDictionary *> *)walkProcesses;

/// Finds the process whose name matches one of `names` (first match wins)
/// and returns its entry, or nil.
+ (nullable NSDictionary *)findProcessNamedAny:(NSArray<NSString *> *)names;

/// Reads `length` bytes at `va` inside the process described by `proc`
/// using its task translation tables. Returns nil on failure (the reason is
/// logged). Never writes to the target.
+ (nullable NSData *)readBytes:(size_t)length
                         atVA:(uint64_t)va
                     inProcess:(NSDictionary *)proc;

/// Scans `length` bytes starting at `va` in `proc` for `pattern` and returns
/// up to `maxHits` match addresses. Chunked read, so it stays usable at the
/// exploit's 8-byte-per-command speed.
+ (NSArray<NSNumber *> *)scanBytes:(uint64_t)va
                             length:(uint64_t)length
                            pattern:(NSData *)pattern
                           inProcess:(NSDictionary *)proc
                              maxHits:(NSUInteger)maxHits;

/// Reads `length` bytes at a *kernel* VA (e.g. inside struct task).
/// Used to discover the dyld image list of a process. Read-only.
+ (nullable NSData *)kreadKernelBytes:(size_t)length at:(uint64_t)va;
+ (uint64_t)kreadKernelU64:(uint64_t)va;

/// Runs the whole chain once and writes everything to Documents/hoangha.log.
/// Safe to call when the kernel session is not ready (it just logs that).
+ (void)runDiagnostics;

@end

NS_ASSUME_NONNULL_END
