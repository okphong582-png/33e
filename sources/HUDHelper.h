
#include "KabraxHide.h"
#import <Foundation/Foundation.h>

BOOL IsHUDEnabled(void);
BOOL HUDStartFailed(void);
BOOL StartHUD(NSError **error);
void StopHUD(void);
void StopHUDWithMessage(NSString *message);
NSString *HUDLastStatusMessage(void);
void HUDMarkStarting(void);
void HUDMarkStage(NSString *message);
void HUDMarkReady(void);
void HUDMarkRecovering(void);
void HUDUpdateKernelStatus(NSString *message);
void HUDRecordAimStatus(NSString *message, BOOL activated);
void HUDRecordFrame(double milliseconds, int players, NSString *aimState);
void RequestExitHUDWithMessage(NSString *message);
void _0xFFFADK2(BOOL isEnabled);

void RequestExitHUD(void);

NSString *HUDAimStatusMessage(void);
