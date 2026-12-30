#import <Foundation/Foundation.h>
#import <IOSurface/IOSurfaceRef.h>

NS_ASSUME_NONNULL_BEGIN

/// App-side renderer for the floating overlay ("hoang ha").
///
/// Same split as the reference implementation: this process owns the pixels,
/// the window inside SpringBoard only composites the IOSurface. The app keeps
/// drawing on a background thread; SpringBoard never runs our drawing code, so
/// a mistake here cannot take SpringBoard down.
///
/// Read-only with respect to the game: the renderer reads the GameOffsets
/// result (pid / base) only to log and to place the marker.
@interface HHIOSurfaceOverlay : NSObject

@property (nonatomic, copy, nullable) NSString *text;
@property (nonatomic, assign) BOOL espEnabled;
@property (nonatomic, copy, nullable) void (^logger)(NSString *line);

/// Creates the surface, starts the 15 fps render thread and returns the
/// surface id (0 on failure). The id is what gets handed to SpringBoard.
- (uint32_t)startWithWidth:(size_t)width height:(size_t)height;

/// Stops the thread and releases the surface.
- (void)stop;

/// Latest measured timings (logged once per second).
@property (nonatomic, readonly) double renderMs;
@property (nonatomic, readonly) double fps;
@property (nonatomic, readonly) uint32_t surfaceID;

@end

NS_ASSUME_NONNULL_END
