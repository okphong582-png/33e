#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// In-app fallback floating window used only when RemoteCall into SpringBoard
/// is not available.
@interface HHOverlay : NSObject

@property (nonatomic, copy, nullable) void (^logger)(NSString *line);
@property (nonatomic, copy, nullable) void (^onToggleESP)(BOOL enabled);
@property (nonatomic, readonly) BOOL running;
@property (nonatomic, weak, nullable) UIView *hostView;

- (instancetype)initWithHostView:(UIView *)hostView;
- (void)startWithPayload:(NSString *)payload;
- (void)appendLogLine:(NSString *)line;
- (void)stop;

@end

NS_ASSUME_NONNULL_END
