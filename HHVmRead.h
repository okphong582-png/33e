#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NSDictionary HHGameProcInfo;

/// High-frequency target process memory reader.
/// Maps readable target VM regions into our own address space via
/// mach_make_memory_entry_64 + mach_vm_map so reads are direct CPU memcpy,
/// with automatic fallback to HHProcMem (ANE) when mapping is unavailable.
@interface HHVmRead : NSObject

+ (BOOL)attachToProcess:(HHGameProcInfo *)info;
+ (nullable NSData *)readAt:(uint64_t)va length:(NSUInteger)len;
+ (nullable NSData *)readKernelAt:(uint64_t)va length:(NSUInteger)len;
+ (void)detach;

@end

NS_ASSUME_NONNULL_END
