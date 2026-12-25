#import "UnityMath.h"
#import "../drawing_view/offset.h"
#include "KabraxHide.h"
#include "TransformTraversal.h"
#include <cmath>

#pragma mark - Function Unity

Vector3 WorldToScreen(Vector3 obj, float *matrix, float screenX, float screenY) {
    Vector3 screen{};
    if (!matrix) return screen;

    float w = matrix[3] * obj.x + matrix[7] * obj.y + matrix[11] * obj.z + matrix[15];
    screen.z = w;
    if (w < 0.001f) {
        screen.x = -1;
        screen.y = -1;
        return screen;
    }

    screen.x = (screenX / 2) + (matrix[0] * obj.x + matrix[4] * obj.y + matrix[8]  * obj.z + matrix[12]) / w * (screenX / 2);
    screen.y = (screenY / 2) - (matrix[1] * obj.x + matrix[5] * obj.y + matrix[9]  * obj.z + matrix[13]) / w * (screenY / 2);

    return screen;
}

Vector3 WorldToScreenLayer(Vector3 obj, float *matrix, float vpW, float vpH, float layerW, float layerH) {
    if (vpW < 1.0f) {
        vpW = layerW;
    }
    if (vpH < 1.0f) {
        vpH = layerH;
    }
    Vector3 v = WorldToScreen(obj, matrix, vpW, vpH);
    if (vpW > 0.5f) {
        v.x *= layerW / vpW;
    }
    if (vpH > 0.5f) {
        v.y *= layerH / vpH;
    }
    return v;
}

static bool FinitePosition(const Vector3 &v) {
    return std::isfinite(v.x) && std::isfinite(v.y) && std::isfinite(v.z);
}

struct FrameMatrixPtr { uint64_t key = 0, frame = 0, list = 0, indices = 0; };
struct FrameParentEntry { uint64_t key = 0, frame = 0; int32_t idx = -1, parent = -1; };
struct FrameTMatrixEntry { uint64_t key = 0, frame = 0; int32_t idx = -1; TMatrix mat{}; };
static thread_local FrameMatrixPtr gMatrixPtrCache[128];
static thread_local FrameParentEntry gParentCache[2048];
static thread_local FrameTMatrixEntry gTMatrixCache[2048];
static thread_local uint64_t positionFrame = 0;

static Vector3 ReadPosition(uint64_t transObj2) {
    Vector3 result{};
    if (!isVaildPtr((uintptr_t)transObj2)) return result;

    uint64_t transObj = ReadAddr<uint64_t>(transObj2 + kTransformInner);
    if (!isVaildPtr((uintptr_t)transObj)) return result;

    struct __attribute__((packed)) {
        uint64_t matrix;
        int32_t index;
    } transHdr{};
    if (!_read((long)(transObj + kTransformMatrix), &transHdr, sizeof(transHdr))) return result;
    const uint64_t matrix = transHdr.matrix;
    const int32_t index = transHdr.index;
    if (!isVaildPtr((uintptr_t)matrix) || index < 0 || index > TransformTraversal::MaxIndex) return result;

    uint64_t matrix_list = 0, matrix_indices = 0;
    auto &mp = gMatrixPtrCache[(matrix >> 4) & 127u];
    if (positionFrame && mp.frame == positionFrame && mp.key == matrix) {
        matrix_list = mp.list;
        matrix_indices = mp.indices;
    } else {
        struct { uint64_t list; uint64_t indices; } matHdr{};
        if (!_read((long)(matrix + kMatrixList), &matHdr, sizeof(matHdr))) return result;
        matrix_list = matHdr.list;
        matrix_indices = matHdr.indices;
        if (!isVaildPtr((uintptr_t)matrix_list) || !isVaildPtr((uintptr_t)matrix_indices)) return result;
        if (positionFrame) {
            mp = {matrix, positionFrame, matrix_list, matrix_indices};
            // Page-safe batch prefetch of parent indices [0..index] in 1 read when contiguous within one 4KB page.
            if (index > 0 && index <= 255) {
                const size_t pageRem = 4096u - (size_t(matrix_indices) & 4095u);
                const size_t count = static_cast<size_t>(index) + 1u;
                if (count * sizeof(int32_t) <= pageRem) {
                    int32_t batchIdx[256];
                    if (_read((long)matrix_indices, batchIdx, static_cast<int>(count * sizeof(int32_t)))) {
                        for (size_t k = 0; k < count; ++k) {
                            const size_t slot = ((matrix_indices >> 4) ^ (k * 0x9E3779B9u)) & 2047u;
                            gParentCache[slot] = {matrix_indices, positionFrame, static_cast<int32_t>(k), batchIdx[k]};
                        }
                    }
                }
            }
        }
    }
    if (!isVaildPtr((uintptr_t)matrix_list) || !isVaildPtr((uintptr_t)matrix_indices)) return result;

    auto readCachedTMatrix = [&](int32_t idx, TMatrix &out) -> bool {
        if (positionFrame) {
            const size_t slot = ((matrix_list >> 4) ^ (static_cast<uint64_t>(idx) * 0x9E3779B97F4A7C15ULL)) & 2047u;
            auto &entry = gTMatrixCache[slot];
            if (entry.frame == positionFrame && entry.key == matrix_list && entry.idx == idx) {
                out = entry.mat;
                return true;
            }
            if (!_read((long)(matrix_list + sizeof(TMatrix) * (size_t)idx), &out, sizeof(out))) return false;
            entry = {matrix_list, positionFrame, idx, out};
            return true;
        }
        return _read((long)(matrix_list + sizeof(TMatrix) * (size_t)idx), &out, sizeof(out));
    };

    TMatrix baseMat{};
    if (!readCachedTMatrix(index, baseMat)) return Vector3();
    result = {baseMat.position.x, baseMat.position.y, baseMat.position.z};
    if (!FinitePosition(result)) return Vector3();

    auto readParent = [&](int child, int &parent) {
        if (positionFrame) {
            const size_t slot = ((matrix_indices >> 4) ^ (static_cast<uint64_t>(child) * 0x9E3779B9u)) & 2047u;
            auto &entry = gParentCache[slot];
            if (entry.frame == positionFrame && entry.key == matrix_indices && entry.idx == child) {
                parent = entry.parent;
                return true;
            }
            if (!_read((long)(matrix_indices + sizeof(int) * (size_t)child), &parent, sizeof(parent))) return false;
            entry = {matrix_indices, positionFrame, child, parent};
            return true;
        }
        return _read((long)(matrix_indices + sizeof(int) * (size_t)child), &parent, sizeof(parent));
    };
    auto applyParent = [&](int transformIndex) {
        TMatrix tMatrix{};
        if (!readCachedTMatrix(transformIndex, tMatrix)) return false;

        float rotX = tMatrix.rotation.x;
        float rotY = tMatrix.rotation.y;
        float rotZ = tMatrix.rotation.z;
        float rotW = tMatrix.rotation.w;

        float scaleX = result.x * tMatrix.scale.x;
        float scaleY = result.y * tMatrix.scale.y;
        float scaleZ = result.z * tMatrix.scale.z;

        result.x = tMatrix.position.x + scaleX +
                    (scaleX * ((rotY * rotY * -2.0) - (rotZ * rotZ * 2.0))) +
                    (scaleY * ((rotW * rotZ * -2.0) - (rotY * rotX * -2.0))) +
                    (scaleZ * ((rotZ * rotX * 2.0) - (rotW * rotY * -2.0)));
        result.y = tMatrix.position.y + scaleY +
                    (scaleX * ((rotX * rotY * 2.0) - (rotW * rotZ * -2.0))) +
                    (scaleY * ((rotZ * rotZ * -2.0) - (rotX * rotX * 2.0))) +
                    (scaleZ * ((rotW * rotX * -2.0) - (rotZ * rotY * -2.0)));
        result.z = tMatrix.position.z + scaleZ +
                    (scaleX * ((rotW * rotY * -2.0) - (rotX * rotZ * -2.0))) +
                    (scaleY * ((rotY * rotZ * 2.0) - (rotW * rotX * -2.0))) +
                    (scaleZ * ((rotX * rotX * -2.0) - (rotY * rotY * 2.0)));

        return FinitePosition(result);
    };
    return TransformTraversal::Walk(index, readParent, applyParent) ? result : Vector3();
}

struct TransformCacheEntry { uint64_t key = 0, frame = 0; Vector3 position; };
static TransformCacheEntry positionCache[1024];
void BeginTransformFrame(void) { ++positionFrame; }
Vector3 getPositionExt(uint64_t transform) {
    if (!positionFrame) return ReadPosition(transform);
    auto &entry = positionCache[(transform >> 4) % 1024];
    if (entry.frame == positionFrame && entry.key == transform) return entry.position;
    Vector3 value = ReadPosition(transform);
    entry.key = transform; entry.frame = positionFrame; entry.position = value;
    return value;
}

static BOOL NickClusterIsIconOrEmoji(NSString *cluster) {
    if (cluster.length == 0) return YES;
    unichar h0 = [cluster characterAtIndex:0];
    if (h0 >= 0xD800 && h0 <= 0xDBFF)
        return YES;
    uint32_t u = (uint32_t)h0;
    if (u >= 0xE000 && u <= 0xF8FF)
        return YES;
    if (u >= 0x2300 && u <= 0x23FF)
        return YES;
    if (u >= 0x2600 && u <= 0x27BF)
        return YES;
    if (u == 0xFE0F || u == 0xFE0E)
        return YES;
    return NO;
}

static NSString *NickStringByStrippingIcons(NSString *s) {
    if (s.length == 0) return s;
    @try {
        NSMutableString *out = [NSMutableString stringWithCapacity:s.length];
        [s enumerateSubstringsInRange:NSMakeRange(0, s.length)
                              options:NSStringEnumerationByComposedCharacterSequences
                           usingBlock:^(NSString *substring, NSRange substringRange, NSRange enclosingRange, BOOL *stop) {
            if (substring && !NickClusterIsIconOrEmoji(substring))
                [out appendString:substring];
        }];
        NSString *t = [out stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        return t.length ? t : @"";
    } @catch (id exception) {
        return @"Player";
    }
}

#import <QuartzCore/QuartzCore.h>
#include <unordered_map>

struct CachedPlayerNick {
    NSString *nick;
    CFTimeInterval expiresAt;
};
static std::unordered_map<uint64_t, CachedPlayerNick> gNickCache;
void ClearNickCache(void) { gNickCache.clear(); }

NSString *GetNickName(uint64_t PawnObject) {
    if (!isVaildPtr(PawnObject)) return @"";
    CFTimeInterval now = CACurrentMediaTime();
    auto it = gNickCache.find(PawnObject);
    if (it != gNickCache.end() && now < it->second.expiresAt && it->second.nick) {
        return it->second.nick;
    }

    @try {
        uint64_t name = ReadAddr<uint64_t>(PawnObject + (uint64_t)kNickname);
        if (!isVaildPtr(name)) return @"";

        const size_t kMaxChars = 32;
        UTF16 buf16[kMaxChars];
        memset(buf16, 0, sizeof(buf16));
        if (!_read((long)(name + (uint64_t)kStringFirstChar), buf16, (int)(kMaxChars * sizeof(UTF16))))
            return @"";

        size_t len = 0;
        while (len < kMaxChars && buf16[len] != 0) len++;
        if (len == 0) return @"";
        NSString *s = [NSString stringWithCharacters:(const unichar *)buf16 length:len];
        if (!s) return @"";
        NSString *result = NickStringByStrippingIcons(s);
        gNickCache[PawnObject] = {result, now + 3.0};
        return result;
    } @catch (id exception) {
        return @"Player";
    }
}
