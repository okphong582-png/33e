#pragma once
#include "Vector3.h"
#include <cmath>
#include <algorithm>

namespace AimPoint {
inline bool Valid(const Vector3 &v) {
    return std::isfinite(v.x) && std::isfinite(v.y) && std::isfinite(v.z) &&
           (v.x != 0 || v.y != 0 || v.z != 0);
}
inline Vector3 Head(const Vector3 &head, const Vector3 &hip) {
    if (!Valid(head)) return Vector3();
    if (Valid(hip)) {
        const Vector3 upperBody = head - hip;
        const float length = Vector3::Magnitude(upperBody);
        if (std::isfinite(length) && length >= 0.2f && length <= 1.6f) {
            return head + upperBody * (0.055f / length);
        }
    }
    return Vector3(head.x, head.y + 0.055f, head.z);
}
inline Vector3 Neck(const Vector3 &head, const Vector3 &hip) {
    if (!Valid(head)) return Vector3();
    if (!Valid(hip)) return Vector3(head.x, head.y - 0.08f, head.z);
    const Vector3 upperBody = head - hip;
    const float length = Vector3::Magnitude(upperBody);
    if (!std::isfinite(length) || length < 0.2f || length > 1.5f) {
        return Vector3(head.x * 0.77f + hip.x * 0.23f,
                       head.y * 0.77f + hip.y * 0.23f,
                       head.z * 0.77f + hip.z * 0.23f);
    }
    const float step = std::min(0.10f, std::max(0.04f, length * 0.12f));
    return head - upperBody * (step / length);
}
inline Vector3 Neck(const Vector3 &head, const Vector3 &lShoulder,
                    const Vector3 &rShoulder, const Vector3 &hip) {
    const bool hasHead = Valid(head);
    const bool hasHip = Valid(hip);
    bool hasCollar = false;
    Vector3 collar{};
    if (Valid(lShoulder) && Valid(rShoulder)) {
        const float span = Vector3::Magnitude(lShoulder - rShoulder);
        if (std::isfinite(span) && span >= 0.15f && span <= 0.75f) {
            collar = Vector3((lShoulder.x + rShoulder.x) * 0.5f,
                             (lShoulder.y + rShoulder.y) * 0.5f,
                             (lShoulder.z + rShoulder.z) * 0.5f);
            hasCollar = Valid(collar);
        }
    }
    if (hasHead && hasCollar) {
        const Vector3 neckVec = head - collar;
        const float neckLen = Vector3::Magnitude(neckVec);
        if (std::isfinite(neckLen) && neckLen >= 0.08f && neckLen <= 0.65f) {
            const float step = std::min(0.095f, std::max(0.055f, neckLen * 0.42f));
            return collar + neckVec * (step / neckLen);
        }
    }
    if (!hasHead && hasCollar && hasHip) {
        const Vector3 torso = collar - hip;
        const float tLen = Vector3::Magnitude(torso);
        if (std::isfinite(tLen) && tLen >= 0.15f && tLen <= 1.35f) {
            return collar + torso * (0.06f / tLen);
        }
        return collar;
    }
    return Neck(head, hip);
}
inline float AdaptiveGain(float aimSpeedDegPerSec, float distanceMeters, float angleDeg, bool isNeck) {
    const float clampedSpeed = std::max(10.0f, std::min(2000.0f, aimSpeedDegPerSec));
    const float clampedDist = std::max(1.0f, std::min(350.0f, distanceMeters));
    const float clampedAng = std::max(0.15f, std::min(90.0f, angleDeg));
    const float baseGain = isNeck ? (0.085f * clampedSpeed) : (0.105f * clampedSpeed);
    const float distFactor = std::max(0.85f, std::min(1.45f, 1.40f - clampedDist * 0.008f));
    const float angFactor = (clampedAng < 3.0f) ? 1.35f : std::max(0.55f, std::min(1.25f, 18.0f / (clampedAng + 12.0f)));
    return std::max(4.0f, std::min(180.0f, baseGain * distFactor * angFactor));
}
inline float AdaptiveSlerpT(float aimSpeedDegPerSec, float distanceMeters, float angleDeg, float dt, bool isNeck) {
    if (!std::isfinite(dt) || dt <= 0.0f) return 0.0f;
    if (!std::isfinite(angleDeg) || angleDeg <= 0.02f) return 1.0f;
    const float gain = AdaptiveGain(aimSpeedDegPerSec, distanceMeters, angleDeg, isNeck);
    const float t = 1.0f - std::exp(-gain * std::min(dt, 0.05f));
    return std::max(0.0f, std::min(1.0f, t));
}
}
