#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// ds_attach() — read-only "attach" to the game process.
///
/// It does what the reference implementation does, only through HHProcMem:
///
///   1. find the game process (GarenaFreeFire / FreeFireVN / FreeFireMAX)
///   2. read its `task` pointer from struct proc
///   3. find dyld's all_image_infos by scanning the task struct for a
///      page-aligned user pointer whose target looks like the dyld info
///      block (version + infoArrayCount + infoArray)
///   4. walk the image array and report the load address of the image whose
///      path ends with UnityFramework
///
/// Every step only reads. A failure logs one line and returns nil, it never
/// writes into the target process.
@interface HHGameOffsets : NSObject

/// Result keys: pid, name, proc, task, dyldInfo, imageBase, imagePath.
+ (nullable NSDictionary *)attachToGame;
+ (nullable NSDictionary *)lastGameInfo;

/// Logs the whole chain to Documents/hoangha.log (used after the overlay is up).
+ (void)runDiagnostics;

@end

NS_ASSUME_NONNULL_END
