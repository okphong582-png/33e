#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Thin wrapper around the Terminus ANE kernel read/write primitive
/// (sources/krw, sources/kaslr, libgrabkernel2, partial). One process-wide
/// session, all ANE work happens on a private serial queue.
@interface HHKernel : NSObject

@property (nonatomic, copy, nullable) void (^logger)(NSString *line);
@property (nonatomic, readonly) BOOL ready;
@property (nonatomic, readonly) BOOL busy;

- (BOOL)isSupportedOSVersion;

/// Runs krw_init on the worker queue. Completion is called on the main queue.
- (void)startWithCompletion:(void (^)(BOOL ok, NSString *message))completion;
/// Runs krw_deinit. Completion is called on the main queue.
- (void)stopWithCompletion:(void (^)(BOOL ok, NSString *message))completion;
/// Synchronous stop for applicationWillTerminate.
- (void)stopSynchronously;

@end

NS_ASSUME_NONNULL_END
