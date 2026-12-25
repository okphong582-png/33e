#pragma once
#import <Foundation/Foundation.h>
#include "MizzeIntegrityWitness.h"
BOOL MizzeIntegrityPreflight(BOOL hud);
BOOL MizzeIntegrityCheck(void);
BOOL MizzeIntegrityPermitted(void);
BOOL MizzeIntegrityIsChecking(void);
NSString *MizzeIntegrityMessage(void);

void MizzeIntegrityStart(BOOL hud);

BOOL MizzeIntegrityReady(void);

NSString *MizzeIntegrityBuildIdentity(void);
uint64_t MizzeIntegrityRuntimeDelta(void);
