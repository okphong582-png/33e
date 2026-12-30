#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Runs the RemoteCall overlay demo against SpringBoard.
/// stage 0 = finding SpringBoard, 1 = session established (calls starting).
/// Returns 0 on success.
void rc_set_surface_id(uint32_t surface_id);
int rc_run(void (^ _Nullable progress)(NSInteger stage));
BOOL rc_session_unsafe(void);

NS_ASSUME_NONNULL_END
