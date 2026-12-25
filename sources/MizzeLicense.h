#pragma once
#import <Foundation/Foundation.h>
BOOL MizzeLicenseAuthorized(void);
BOOL MizzeLicenseConnectionReady(void);
BOOL MizzeLicenseRecovering(void);
NSString *MizzeLicenseMessage(void);
NSString *MizzeLicenseSavedKey(void);
void MizzeLicenseCheck(NSString *key, void (^completion)(BOOL, NSString *));
void MizzeLicenseBegin(void);
void MizzeLicenseForget(void);

NSData *MizzeLicenseExportSession(void);
BOOL MizzeLicenseImportSession(int fd);
uint64_t MizzeLicenseRuntimeDelta(void);

#ifdef __cplusplus
void MizzeLicenseSelectGame(bool global);
#endif
