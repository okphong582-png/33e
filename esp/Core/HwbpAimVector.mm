#include "HwbpAimVector.h"
#include "GameOffsets.h"
#include "GameLogic.h"
#include "Quaternion.h"
#include "../drawing_view/offset.h"
#include <QuartzCore/QuartzCore.h>
#include <atomic>
#include <cmath>
#include <mutex>

#ifdef MIZZE_KERNEL_BACKEND
#include "KernelMemory.h"
#endif

#if defined(__aarch64__) || defined(__arm64__)
namespace {

constexpr double kMinDtSec = 0.004;
constexpr double kMaxDtSec = 0.050;
constexpr float  kMaxRadPerSec = 3.2f;   // ~183 deg/s smooth human-like cap
constexpr float  kMaxStepRad   = 0.12f;  // never snap more than ~6.8 deg in one frame

std::mutex gAimMtx;
std::atomic<bool> gEnabled{false};
std::atomic<bool> gArmed{false};
std::atomic<uint64_t> gHits{0};

uint64_t gLastTarget = 0;
double   gLastUpdateSec = 0.0;
Quaternion gSmoothedRot{};
bool gSmoothedValid = false;

bool ReadMem(uint64_t addr, void *buf, size_t sz) {
    if (!isVaildPtr(addr) || !buf || !sz) return false;
#ifdef MIZZE_KERNEL_BACKEND
    if (_read(static_cast<long>(addr), buf, static_cast<int>(sz))) return true;
#endif
    return false;
}

bool WriteMem(uint64_t addr, const void *buf, size_t sz) {
    if (!isVaildPtr(addr) || !buf || !sz) return false;
#ifdef MIZZE_KERNEL_BACKEND
    if (_write(static_cast<long>(addr), buf, static_cast<int>(sz))) return true;
#endif
    return false;
}

inline bool FiniteVec(const Vector3 &v) {
    return std::isfinite(v.x) && std::isfinite(v.y) && std::isfinite(v.z);
}

inline bool FiniteQuat(const Quaternion &q) {
    return std::isfinite(q.x) && std::isfinite(q.y) &&
           std::isfinite(q.z) && std::isfinite(q.w);
}

} // namespace

void HwbpAimVectorSetEnabled(bool enabled) {
    const bool prev = gEnabled.exchange(enabled);
    if (!enabled && prev) {
        std::lock_guard<std::mutex> lock(gAimMtx);
        gArmed.store(false);
        gLastTarget = 0;
        gLastUpdateSec = 0.0;
        gSmoothedValid = false;
    }
}

void HwbpAimVectorClearTarget(void) {
    std::lock_guard<std::mutex> lock(gAimMtx);
    gLastTarget = 0;
    gLastUpdateSec = 0.0;
    gSmoothedValid = false;
}

int HwbpAimVectorUpdate(uint64_t moduleBase, uint64_t match, uint64_t local,
                        uint64_t target, const Vector3 &myLoc,
                        const Vector3 &head, const Vector3 &body,
                        uint32_t headPercent) {
    if (!moduleBase || !match || !local) return 1;
    gEnabled.store(true);

#ifdef MIZZE_KERNEL_BACKEND
    if (!KernelProcessIdentity() || !KernelAimWriteReady()) {
        gArmed.store(false);
        return 2;
    }
#endif

    if (!target || !FiniteVec(myLoc) || !FiniteVec(head)) {
        HwbpAimVectorClearTarget();
        return 5;
    }

    const double now = CACurrentMediaTime();
    const uint32_t pct = headPercent > 100 ? 100 : headPercent;
    bool useHead = true;
    if (pct == 0) {
        useHead = false;
    } else if (pct < 100) {
        const uint64_t bucket = (target ^ static_cast<uint64_t>(now * 2.0)) % 100ULL;
        useHead = (bucket < pct);
    }
    const Vector3 aimPt = (useHead || !FiniteVec(body)) ? head : body;
    const Vector3 dir = aimPt - myLoc;
    if (Vector3::SqrMagnitude(dir) <= 0.0001f) {
        return 5;
    }

    const Quaternion targetRot = Quaternion::Normalized(
        Quaternion::LookRotation(dir, Vector3::Up()));
    if (!FiniteQuat(targetRot)) {
        return 5;
    }

    std::lock_guard<std::mutex> lock(gAimMtx);
    double dt = (gLastUpdateSec > 0.0) ? (now - gLastUpdateSec) : (1.0 / 60.0);
    if (dt < kMinDtSec) dt = kMinDtSec;
    if (dt > kMaxDtSec) dt = kMaxDtSec;
    gLastUpdateSec = now;

    if (!gSmoothedValid || gLastTarget != target) {
        Quaternion curRot{};
        if (ReadMem(local + kAimRotation, &curRot, sizeof(curRot))) {
            const float n = Quaternion::Norm(curRot);
            if (FiniteQuat(curRot) && std::isfinite(n) && n > 0.0001f && n < 10000.0f) {
                gSmoothedRot = Quaternion::Normalized(curRot);
            } else {
                gSmoothedRot = targetRot;
            }
        } else {
            gSmoothedRot = targetRot;
        }
        gLastTarget = target;
        gSmoothedValid = true;
    }

    float maxRad = static_cast<float>(kMaxRadPerSec * dt);
    if (maxRad > kMaxStepRad) maxRad = kMaxStepRad;
    gSmoothedRot = Quaternion::RotateTowards(gSmoothedRot, targetRot, maxRad);

    const bool okPrimary = WriteMem(local + kAimRotation, &gSmoothedRot, sizeof(gSmoothedRot));
    const bool okAux     = okPrimary && WriteMem(local + kAimRotationAux, &gSmoothedRot, sizeof(gSmoothedRot));
    gArmed.store(okPrimary);
    if (okPrimary) {
        gHits.fetch_add(1);
    }
    return okAux ? 8 : (okPrimary ? 6 : 2);
}

uint64_t HwbpAimVectorHitCount(void) { return gHits.load(); }
bool HwbpAimVectorIsArmed(void) { return gArmed.load(); }

#else
void HwbpAimVectorSetEnabled(bool) {}
void HwbpAimVectorClearTarget(void) {}
int HwbpAimVectorUpdate(uint64_t, uint64_t, uint64_t, uint64_t, const Vector3 &, const Vector3 &, const Vector3 &, uint32_t) { return 0; }
uint64_t HwbpAimVectorHitCount(void) { return 0; }
bool HwbpAimVectorIsArmed(void) { return false; }
#endif
