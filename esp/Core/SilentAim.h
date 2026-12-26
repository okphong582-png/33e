#pragma once
#include <cstdint>
#include "Vector3.h"

// Returns a diagnostic state, not confirmation that a bullet hit its target.
void SilentAimSetEnabled(bool enabled);
void SilentAimSetWallbang(bool enabled);
void SilentAimClearTarget(void);
int SilentAimUpdate(uint64_t moduleBase, uint64_t match, uint64_t local,
                    uint64_t target, const Vector3 &head, const Vector3 &body,
                    uint32_t headPercent, bool scoped);
uint64_t SilentAimRedirectCount(void);
// True when the game's spread/sway direction modifier (vtable slot 11) is
// hooked, so a scoped shot keeps the redirected direction instead of a cone.
bool SilentAimModifierInstalled(void);
// Number of shots where the modifier re-stamped the redirected direction.
uint64_t SilentAimModifierFixes(void);
// Address in the game task of a scoped, weapon-specific automatic-shot marker.
// AutoFire writes it only around a native shot call, then clears it.
uint64_t SilentAimAutoFireGate(void);
struct SilentAimFailure {
    const char *operation = "";
    int code = 0;
};
SilentAimFailure SilentAimLastFailure(void);
