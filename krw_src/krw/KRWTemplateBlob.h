#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Returns the ANE HWX template embedded in the binary, or nil when the name
/// is unknown. Templates are embedded so the kernel read/write bring-up never
/// depends on bundle resource lookup succeeding on device.
NSData * _Nullable KRWTemplateBlobData(NSString *name);

NS_ASSUME_NONNULL_END
