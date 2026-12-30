#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Runs the Terminus Duo RemoteCall against SpringBoard and creates the real
/// overlay window *inside SpringBoard* (not a PiP layer owned by this app).
/// Requires an active KRW session. Blocking, run it off the main thread.
@interface HHRemoteCall : NSObject

@property (nonatomic, copy, nullable) void (^logger)(NSString *line);
@property (nonatomic, assign) uint32_t surfaceID;
@property (nonatomic, readonly) BOOL running;

/// worker io attach + krw_duo_remote_call. Completion is delivered on the main
/// queue.
- (void)startWithCompletion:(void (^)(BOOL ok, NSString *message))completion;
- (void)stop;

@end

NS_ASSUME_NONNULL_END
