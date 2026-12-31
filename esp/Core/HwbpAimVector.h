#pragma once
#include <cstdint>
#include "Vector3.h"

void HwbpAimVectorSetEnabled(bool enabled);
void HwbpAimVectorClearTarget(void);
int HwbpAimVectorUpdate(uint64_t moduleBase, uint64_t match, uint64_t local,
                        uint64_t target, const Vector3 &myLoc,
                        const Vector3 &head, const Vector3 &body,
                        uint32_t headPercent);
uint64_t HwbpAimVectorHitCount(void);
bool HwbpAimVectorIsArmed(void);
