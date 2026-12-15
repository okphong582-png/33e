#pragma once
// Cheat/SilentAimFFTH.h — In-process Silent Aim (Head & Neck) for FFTH 1.132.1
#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include <math.h>
#include <cmath>
#include <cfloat>
#include <array>
#include <atomic>
#include <mutex>
#include <vector>
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#include "patch.h"

extern bool aimsilent;
extern bool aimsilent2;
extern bool aimsilentnew;
extern bool SilentAim;
extern int g_AimSilentTargetMode; // 0 = Closest to Player, 1 = Closest to Crosshair
extern int hitaimsilent;          // 1 = Head, 2 = Neck
extern float AimbotFOV;
extern bool OnlyVisibleEnemies;

namespace SilentAimFFTH {

static constexpr uint64_t kWeaponGetterRVA  = 0x5616118; // Player$$GetWeaponOnHand
static constexpr uint64_t kHandlerMethodRVA = 0x5C59B94; // MDPBNKPCGNG$$IONEHPNFAJD (slot 17)
static constexpr uint64_t kAimStartPosRVA   = 0x56A5F94; // Player$$get_AimStartPostion
static constexpr uint64_t kModifierMethodRVA = 0x5C5D36C; // MBJCPLOAJJA$$ALAONMJJMJC (slot 11)
static constexpr uint64_t kModifierFnvRVA   = 0x5C5D370;

static constexpr uint64_t kWeaponOwnerOff    = 0x60;
static constexpr uint64_t kWeaponHandlerOff  = 0x80;
static constexpr uint64_t kHandlerWeaponOff  = 0x10;
static constexpr uint64_t kHandlerInfoOff    = 0x28;
static constexpr uint64_t kInfoDirectionOff  = 0x40; // CGKJLKPMGDJ::HLDECMJFKJK
static constexpr uint64_t kInfoOriginOff     = 0x4C; // CGKJLKPMGDJ::EKPLMDDKOGB

static constexpr uint64_t kHandlerSlotOff    = 0x138 + 17 * 16;
static constexpr uint64_t kModifierSlotOff   = 0x138 + 11 * 16;

struct Point {
    float x = 0.0f, y = 0.0f, z = 0.0f;
    bool operator==(const Point& o) const { return x == o.x && y == o.y && z == o.z; }
};
static_assert(sizeof(Point) == 12, "Point size mismatch");

static inline bool Finite(const Point& p) {
    return std::isfinite(p.x) && std::isfinite(p.y) && std::isfinite(p.z);
}

static inline bool Toward(const Point& origin, const Point& target, Point& outDir) {
    if (!Finite(origin) || !Finite(target)) return false;
    const double dx = double(target.x) - origin.x;
    const double dy = double(target.y) - origin.y;
    const double dz = double(target.z) - origin.z;
    const double len = std::sqrt(dx * dx + dy * dy + dz * dz);
    if (!std::isfinite(len) || len <= 0.01) return false;
    outDir = { float(dx / len), float(dy / len), float(dz / len) };
    return Finite(outDir);
}

static inline bool ClassNameIs(uint64_t obj, const char* expected) {
    if (!obj || !expected) return false;
    uint64_t klass = *(uint64_t*)obj;
    if (!klass) return false;
    const char* name = *(const char**)(klass + 0x10);
    return name && strcmp(name, expected) == 0;
}

static inline bool ClassDerivesFrom(uint64_t obj, const char* name) {
    if (!obj || !name) return false;
    uint64_t klass = *(uint64_t*)obj;
    while (klass) {
        const char* kname = *(const char**)(klass + 0x10);
        if (kname && strcmp(kname, name) == 0) return true;
        klass = *(uint64_t*)(klass + 0x58); // parent Il2CppClass*
    }
    return false;
}

template <size_t N>
static inline bool VerifyFNV1a(uint64_t addr, uint32_t expected) {
    if (!addr) return false;
    const uint8_t* p = (const uint8_t*)addr;
    uint32_t h = 0x811C9DC5u;
    for (size_t i = 0; i < N; ++i) {
        h = (h ^ p[i]) * 0x01000193u;
    }
    return h == expected;
}

struct Snapshot {
    uint64_t base = 0;
    void* match = nullptr;
    void* local = nullptr;
    void* target = nullptr;
    Point aimPoint{};
    double updated = 0.0;
};

struct VTableHookRecord {
    uint64_t slotAddr = 0;
    uint64_t original = 0;
    uint64_t replacement = 0;
};

static std::mutex g_snapMutex;
static std::recursive_mutex g_hookMutex;
static Snapshot g_snap{};
static std::atomic<bool> g_enabled{false};
static uint64_t g_verifiedBase = 0;
static std::vector<VTableHookRecord> g_records;

using NativeHandler  = void (*)(uint64_t handler, const void* method);
using NativeModifier = void (*)(uint64_t handler, Point* dir, float spread, float range, const void* method);
using NativeWeaponGetter = void* (*)(void* player, const void* method);
using NativeOriginGetter = Point (*)(void* player, const void* method);

static uint64_t LookupOriginal(uint64_t klass, uint64_t slotOffset) {
    if (!klass) return 0;
    uint64_t slot = klass + slotOffset;
    for (const auto& r : g_records) {
        if (r.slotAddr == slot) return r.original;
    }
    return 0;
}

static bool InstallVTableSlot(uint64_t slotAddr, uint64_t expectedOrig, uint64_t replacement) {
    for (const auto& r : g_records) {
        if (r.slotAddr == slotAddr) {
            uint64_t cur = *(uint64_t*)slotAddr;
            if (cur == replacement) return true;
            if (cur == expectedOrig) {
                return __atomic_compare_exchange_n((uint64_t*)slotAddr, &expectedOrig, replacement,
                                                   false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
            }
            return false;
        }
    }
    uint64_t expected = expectedOrig;
    if (__atomic_compare_exchange_n((uint64_t*)slotAddr, &expected, replacement,
                                      false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST)) {
        g_records.push_back({ slotAddr, expectedOrig, replacement });
        return true;
    }
    return false;
}

static void UninstallAll() {
    std::lock_guard<std::recursive_mutex> lock(g_hookMutex);
    for (const auto& r : g_records) {
        uint64_t cur = r.replacement;
        __atomic_compare_exchange_n((uint64_t*)r.slotAddr, &cur, r.original,
                                      false, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
    }
}

static bool IsCurrentShotValid(const Snapshot& s, uint64_t weapon) {
    if (!g_enabled.load() || !s.base || !s.match || !s.local || !s.target) return false;
    double now = CACurrentMediaTime();
    if (!(now >= s.updated && (now - s.updated) <= 0.25)) return false;
    if (Curent_Match() != s.match || GetLocalPlayer(s.match) != s.local) return false;
    if (get_HP(s.local) <= 0 || get_HP(s.target) <= 0) return false;
    if (get_IsDieing(s.local)) return false;
    if (ShouldIgnoreEnemy(s.target) || IsTeammate(s.target)) return false;
    auto getter = (NativeWeaponGetter)(s.base + kWeaponGetterRVA);
    return getter(s.local, nullptr) == (void*)weapon;
}

static void RedirectModifier(uint64_t handler, Point* direction, float spread, float range, const void* method) {
    std::lock_guard<std::recursive_mutex> lock(g_hookMutex);
    uint64_t klass = handler ? *(uint64_t*)handler : 0;
    auto orig = (NativeModifier)LookupOriginal(klass, kModifierSlotOff);
    if (!orig) return;
    orig(handler, direction, spread, range, method);

    Snapshot s;
    { std::lock_guard<std::mutex> sl(g_snapMutex); s = g_snap; }
    if (!direction || !handler || !s.target) return;

    uint64_t weapon = *(uint64_t*)(handler + kHandlerWeaponOff);
    if (!weapon) return;
    uint64_t owner = *(uint64_t*)(weapon + kWeaponOwnerOff);
    uint64_t wHandler = *(uint64_t*)(weapon + kWeaponHandlerOff);
    if (owner != (uint64_t)s.local || wHandler != handler || !IsCurrentShotValid(s, weapon)) return;

    Point origin{};
    uint64_t info = *(uint64_t*)(handler + kHandlerInfoOff);
    if (!info || !ClassNameIs(info, "CGKJLKPMGDJ")) {
        origin = ((NativeOriginGetter)(s.base + kAimStartPosRVA))(s.local, nullptr);
    } else {
        origin = *(Point*)(info + kInfoOriginOff);
        if (!Finite(origin)) {
            origin = ((NativeOriginGetter)(s.base + kAimStartPosRVA))(s.local, nullptr);
        }
    }

    Point desired{};
    if (Finite(*direction) && Toward(origin, s.aimPoint, desired)) {
        *direction = desired;
    }
}

static void RedirectHandler(uint64_t handler, const void* method) {
    std::lock_guard<std::recursive_mutex> lock(g_hookMutex);
    uint64_t klass = handler ? *(uint64_t*)handler : 0;
    auto orig = (NativeHandler)LookupOriginal(klass, kHandlerSlotOff);
    if (!orig) return;

    Snapshot s;
    { std::lock_guard<std::mutex> sl(g_snapMutex); s = g_snap; }

    uint64_t weapon = handler ? *(uint64_t*)(handler + kHandlerWeaponOff) : 0;
    uint64_t owner = weapon ? *(uint64_t*)(weapon + kWeaponOwnerOff) : 0;
    uint64_t wHandler = weapon ? *(uint64_t*)(weapon + kWeaponHandlerOff) : 0;
    uint64_t info = handler ? *(uint64_t*)(handler + kHandlerInfoOff) : 0;

    if (!s.target || !weapon || owner != (uint64_t)s.local || wHandler != handler ||
        !info || !ClassNameIs(info, "CGKJLKPMGDJ") || !IsCurrentShotValid(s, weapon)) {
        orig(handler, method);
        return;
    }

    Point origin = *(Point*)(info + kInfoOriginOff);
    Point desired{};
    if (!Toward(origin, s.aimPoint, desired)) {
        orig(handler, method);
        return;
    }

    Point* dirPtr = (Point*)(info + kInfoDirectionOff);
    Point origDir = *dirPtr;
    bool changed = Finite(origDir) && !(origDir == desired);
    if (changed) *dirPtr = desired;

    orig(handler, method);

    if (changed && *(uint64_t*)(handler + kHandlerInfoOff) == info &&
        *(uint64_t*)(handler + kHandlerWeaponOff) == weapon) {
        if (*dirPtr == desired) {
            *dirPtr = origDir;
        }
    }
}

} // namespace SilentAimFFTH

static inline void SilentAimFFTH_SetEnabled(bool value) {
    bool prev = SilentAimFFTH::g_enabled.exchange(value);
    if (!value) {
        {
            std::lock_guard<std::mutex> sl(SilentAimFFTH::g_snapMutex);
            SilentAimFFTH::g_snap = {};
        }
        if (prev) {
            SilentAimFFTH::UninstallAll();
        }
    }
}

static inline void SilentAimFFTH_Tick(void* match, void* localPlayer) {
    using namespace SilentAimFFTH;
    const bool want = (aimsilentnew || SilentAim || aimsilent || aimsilent2);
    if (!want) {
        SilentAimFFTH_SetEnabled(false);
        return;
    }

    g_enabled.store(true);

    uint64_t base = (uint64_t)GetUnityFrameworkBaseAddr();
    if (!base || !match || !localPlayer || !Camera_main() || !IsMatchRunning(match) ||
        get_HP(localPlayer) <= 0 || get_IsDieing(localPlayer)) {
        std::lock_guard<std::mutex> sl(g_snapMutex);
        g_snap = {};
        return;
    }

    if (g_verifiedBase != base) {
        std::lock_guard<std::recursive_mutex> lock(g_hookMutex);
        if (!VerifyFNV1a<0xCC>(base + kWeaponGetterRVA, 0xC5E012EEu) ||
            !VerifyFNV1a<0x16C>(base + kHandlerMethodRVA, 0xDFE8FAC6u) ||
            !VerifyFNV1a<0x100>(base + kAimStartPosRVA, 0xA1643E14u) ||
            !VerifyFNV1a<0x100>(base + kModifierFnvRVA, 0x10B69D75u)) {
            return;
        }
        g_verifiedBase = base;
    }

    // Install vtable hooks onto the equipped weapon handler class
    auto weaponGetter = (NativeWeaponGetter)(base + kWeaponGetterRVA);
    void* weapon = weaponGetter(localPlayer, nullptr);
    if (weapon) {
        uint64_t owner = *(uint64_t*)((uintptr_t)weapon + kWeaponOwnerOff);
        uint64_t handler = *(uint64_t*)((uintptr_t)weapon + kWeaponHandlerOff);
        if (owner == (uint64_t)localPlayer && handler && ClassDerivesFrom(handler, "MDPBNKPCGNG")) {
            uint64_t klass = *(uint64_t*)handler;
            if (klass) {
                std::lock_guard<std::recursive_mutex> lock(g_hookMutex);
                InstallVTableSlot(klass + kHandlerSlotOff,  base + kHandlerMethodRVA,  (uint64_t)&RedirectHandler);
                InstallVTableSlot(klass + kModifierSlotOff, base + kModifierMethodRVA, (uint64_t)&RedirectModifier);
            }
        }
    }

    // Select best target for Head (hitaimsilent == 1) or Neck (hitaimsilent == 2)
    std::vector<void*> players;
    CollectMatchPlayers(match, players);

    CGFloat sw = UIScreen.mainScreen.bounds.size.width;
    CGFloat sh = UIScreen.mainScreen.bounds.size.height;
    Vector2 center((float)(sw * 0.5f), (float)(sh * 0.5f));
    Vector3 camPos = CameraMain(localPlayer);

    void* bestTarget = nullptr;
    Vector3 bestPoint = Vector3::Zero();
    float bestMetric = FLT_MAX;

    void* cam = Camera_main();
    Vector3 forward = cam ? GetForward(Component_GetTransform(cam)) : Vector3::Zero();

    for (void* enemy : players) {
        if (!enemy || enemy == localPlayer) continue;
        if (IsTeammate(enemy) || ShouldIgnoreEnemy(enemy)) continue;
        if (!IsAvatar(enemy)) continue;
        if (OnlyVisibleEnemies && !IsVisible(enemy)) continue;

        Vector3 aimPt = (hitaimsilent == 2) ? GetNeckPosition(enemy) : GetHeadPosition(enemy);
        if (!std::isfinite(aimPt.x) || !std::isfinite(aimPt.y) || !std::isfinite(aimPt.z) ||
            (aimPt.x == 0.0f && aimPt.y == 0.0f && aimPt.z == 0.0f)) {
            continue;
        }

        float dist3D = Vector3::Distance(aimPt, camPos);
        if (!std::isfinite(dist3D) || dist3D > 300.0f) continue;

        float metric = dist3D;
        if (g_AimSilentTargetMode == 1) {
            bool onScreen = false;
            Vector2 sp = world2screen_c(aimPt, onScreen);
            if (!onScreen) continue;
            float dist2D = Vector2::Distance(center, sp);
            if (dist2D > AimbotFOV) continue;
            metric = dist2D;
        } else {
            // Closest to Player: mild preference for targets within FOV if any? Keep pure closest-to-player in 3D.
            (void)forward;
        }

        if (metric < bestMetric) {
            bestMetric = metric;
            bestTarget = enemy;
            bestPoint = aimPt;
        }
    }

    std::lock_guard<std::mutex> sl(g_snapMutex);
    if (bestTarget) {
        g_snap = { base, match, localPlayer, bestTarget, { bestPoint.x, bestPoint.y, bestPoint.z }, CACurrentMediaTime() };
    } else {
        g_snap = {};
    }
}
