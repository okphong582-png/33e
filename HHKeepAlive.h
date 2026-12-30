#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Keeps the app running while it is in the background (same mechanism the
/// reference ESP app uses): an active AVAudioSession playing a silent WAV plus
/// a renewable background task. While the app stays alive the carrier socket
/// stays open, so the kernel session survives the swipe to Home.
@interface HHKeepAlive : NSObject
@property (nonatomic, readonly) BOOL running;
- (void)start;
- (void)stop;
@end

NS_ASSUME_NONNULL_END
