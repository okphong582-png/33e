#pragma once
#import <UIKit/UIKit.h>
void MizzeStreamerInitializeLauncher(void);
void MizzeStreamerAttachWindow(UIWindow *window);
void MizzeStreamerSetWindowHosted(BOOL hosted);
void MizzeStreamerAttachAppWindow(UIWindow *window);
void MizzeStreamerSetEnabled(BOOL enabled);
BOOL MizzeStreamerEnabled(void);
BOOL MizzeStreamerAllowOverlay(void);
void MizzeStreamerRefresh(void);
enum class MizzeCaptureStatus {Off=0,Pending=1,Requested=2,Unavailable=3};
MizzeCaptureStatus MizzeStreamerCaptureStatus(void);
