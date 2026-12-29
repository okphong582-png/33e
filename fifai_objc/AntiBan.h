#pragma once
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// Early bootstrap (safe on jailed fakesign IPAs: __DATA GOT stealth + ObjC sinkhole)
void AbInitAntiBan(void);

// Raw un-filtered dyld helpers for internal dylib use only
uint32_t AbRawDyldCount(void);
const char *AbRawDyldName(uint32_t index);
const void *AbRawDyldHeader(uint32_t index);

// Runtime IL2CPP anti-cheat neutralization (1.135.1 Global verified RVAs + heap scrub)
void AbInstallIl2CppAntiBan(uintptr_t unityBase);
void AbTickAntiBan(void);

// Optional UI capture cloak on menu window
void AbProtectWindowCapture(UIWindow *window);

#ifdef __cplusplus
}
#endif
