#pragma once

#include <cstdint>
#include <cstddef>
#include <cstdlib>
#include <utility>

#if defined(_MSC_VER)
  #define OBF_INLINE __forceinline
#else
  #define OBF_INLINE __attribute__((always_inline)) inline
#endif

namespace vx_obf {

constexpr uint32_t fnv1a_32_ct(const char *s, size_t i = 0, uint32_t h = 0x811C9DC5u) {
    return (s[i] == '\0')
        ? h
        : fnv1a_32_ct(s, i + 1, (h ^ static_cast<uint8_t>(s[i])) * 0x01000193u);
}

constexpr int d2i(char c) { return (c >= '0' && c <= '9') ? (c - '0') : 0; }

inline constexpr uint32_t kTimeSeed =
    static_cast<uint32_t>(
        d2i(__TIME__[7]) +
        d2i(__TIME__[6]) * 10 +
        d2i(__TIME__[4]) * 60 +
        d2i(__TIME__[3]) * 600 +
        d2i(__TIME__[1]) * 3600 +
        d2i(__TIME__[0]) * 36000
    );

inline constexpr uint32_t kBuildSeed =
    (kTimeSeed ^ fnv1a_32_ct(__DATE__) ^ 0x9E3779B9u);

constexpr uint32_t prng(uint32_t id) {
    uint32_t x = kBuildSeed + (id * 0x85EBCA6Bu);
    x ^= x >> 13;
    x *= 0xC2B2AE35u;
    x ^= x >> 16;
    return x;
}

constexpr uint8_t rotl8(uint8_t v, uint8_t r) {
    r &= 7u;
    return (r == 0u) ? v : static_cast<uint8_t>((v << r) | (v >> (8u - r)));
}

constexpr uint8_t rotr8(uint8_t v, uint8_t r) {
    r &= 7u;
    return (r == 0u) ? v : static_cast<uint8_t>((v >> r) | (v << (8u - r)));
}

constexpr uint8_t rev8(uint8_t b) {
    b = static_cast<uint8_t>(((b >> 1) & 0x55u) | ((b & 0x55u) << 1));
    b = static_cast<uint8_t>(((b >> 2) & 0x33u) | ((b & 0x33u) << 2));
    b = static_cast<uint8_t>(((b >> 4) & 0x0Fu) | ((b & 0x0Fu) << 4));
    return b;
}

// Xáo trộn thứ tự chỉ số byte (0 .. N-2) bằng hoán vị chẵn/lẻ dạng LCG nguyên tố cùng nhau với N-1
constexpr size_t perm_step(size_t len, uint32_t seed) {
    if (len <= 1) return 1;
    size_t s = static_cast<size_t>(seed % len);
    if (s == 0) s = 1;
    while (s > 1) {
        size_t a = len, b = s;
        while (b != 0) {
            size_t t = a % b;
            a = b;
            b = t;
        }
        if (a == 1) break;
        s = (s + 1) % len;
        if (s == 0) s = 1;
    }
    return s;
}

constexpr size_t perm_offset(size_t len, uint32_t seed) {
    return (len > 0) ? static_cast<size_t>(seed % len) : 0;
}

// Vị trí lưu byte thứ `logical_idx` trong mảng mã hóa
constexpr size_t perm_index(size_t logical_idx, size_t len, uint32_t seed) {
    if (len <= 1) return logical_idx;
    const size_t step = perm_step(len, seed);
    const size_t off  = perm_offset(len, seed >> 7);
    return (off + logical_idx * step) % len;
}

template <uint32_t Id, size_t N>
struct KeySchedule {
    static constexpr size_t   kBodyLen = (N > 1) ? (N - 1) : 0;
    static constexpr uint32_t kPermSeed = prng(Id + 99);
    static constexpr uint8_t  kXor1 = static_cast<uint8_t>(prng(Id + 1));
    static constexpr uint8_t  kAdd1 = static_cast<uint8_t>(prng(Id + 2));
    static constexpr uint8_t  kRot1 = static_cast<uint8_t>((prng(Id + 3) % 7u) + 1u);
    static constexpr uint8_t  kXor2 = static_cast<uint8_t>(prng(Id + 4));
    static constexpr uint8_t  kXor3 = static_cast<uint8_t>(prng(Id + 6));
    static constexpr uint8_t  kStep = static_cast<uint8_t>((prng(Id + 5) | 1u));
};

template <typename KS>
constexpr uint8_t encode_byte(char ch, size_t logical_idx) {
    uint8_t v = static_cast<uint8_t>(ch);
    v ^= static_cast<uint8_t>(KS::kXor1 + logical_idx * KS::kStep);
    v = static_cast<uint8_t>(v + KS::kAdd1);
    v = rotl8(v, KS::kRot1);
    v ^= static_cast<uint8_t>(KS::kXor2 ^ (logical_idx * 0x3Du));
    v = rev8(v);
    v ^= static_cast<uint8_t>(KS::kXor3 ^ static_cast<uint8_t>(logical_idx * 0x19u));
    return v;
}

template <typename KS>
OBF_INLINE uint8_t decode_byte(uint8_t enc, size_t logical_idx) {
    uint8_t v = enc;
    v ^= static_cast<uint8_t>(KS::kXor3 ^ static_cast<uint8_t>(logical_idx * 0x19u));
    v = rev8(v);
    v ^= static_cast<uint8_t>(KS::kXor2 ^ (logical_idx * 0x3Du));
    v = rotr8(v, KS::kRot1);
    v = static_cast<uint8_t>(v - KS::kAdd1);
    v ^= static_cast<uint8_t>(KS::kXor1 + logical_idx * KS::kStep);
    return v;
}

template <size_t N>
class DecryptedString {
public:
    char buf[N]{};

    ~DecryptedString() {
        volatile char *p = buf;
        for (size_t i = 0; i < N; ++i) {
            p[i] = 0;
        }
    }

    const char *c_str() const { return buf; }
};

template <uint32_t Id, size_t N>
class EncryptedString {
    using KS = KeySchedule<Id, N>;
    uint8_t data_[N]{};

    static constexpr uint8_t pick_slot(const char (&str)[N], size_t slot) {
        if (N <= 1) return 0;
        if (slot == N - 1) return static_cast<uint8_t>(prng(Id + 77));
        // Tìm logical_idx sao cho perm_index(logical_idx, N - 1, KS::kPermSeed) == slot
        for (size_t li = 0; li < N - 1; ++li) {
            if (perm_index(li, N - 1, KS::kPermSeed) == slot) {
                return encode_byte<KS>(str[li], li);
            }
        }
        return 0;
    }

public:
    template <size_t... Is>
    constexpr EncryptedString(const char (&str)[N], std::index_sequence<Is...>)
        : data_{ pick_slot(str, Is)... } {}

    OBF_INLINE DecryptedString<N> decrypt() const {
        DecryptedString<N> out;
        if constexpr (N > 1) {
            for (size_t li = 0; li < N - 1; ++li) {
                const size_t slot = perm_index(li, N - 1, KS::kPermSeed);
                out.buf[li] = static_cast<char>(decode_byte<KS>(data_[slot], li));
            }
        }
        out.buf[N - 1] = '\0';
        return out;
    }
};

template <uint32_t Id, size_t N>
constexpr auto make_encrypted(const char (&str)[N]) {
    return EncryptedString<Id, N>(str, std::make_index_sequence<N>{});
}

// --- MÃ HÓA HẰNG SỐ 32-BIT & 64-BIT ---
constexpr uint32_t rotl32(uint32_t x, int r) {
    r &= 31;
    return (r == 0) ? x : ((x << r) | (x >> (32 - r)));
}

constexpr uint32_t rotr32(uint32_t x, int r) {
    r &= 31;
    return (r == 0) ? x : ((x >> r) | (x << (32 - r)));
}

constexpr uint32_t mix32(uint32_t x) {
    x += 0x9E3779B9u;
    x = (x ^ (x >> 16)) * 0x85EBCA6Bu;
    x = (x ^ (x >> 13)) * 0xC2B2AE35u;
    return x ^ (x >> 16);
}

constexpr uint64_t rotl64(uint64_t x, int r) {
    r &= 63;
    return (r == 0) ? x : ((x << r) | (x >> (64 - r)));
}

constexpr uint64_t rotr64(uint64_t x, int r) {
    r &= 63;
    return (r == 0) ? x : ((x >> r) | (x << (64 - r)));
}

constexpr uint64_t mix64(uint64_t x) {
    x += 0x9E3779B97F4A7C15ULL;
    x = (x ^ (x >> 30)) * 0xBF58476D1CE4E5B9ULL;
    x = (x ^ (x >> 27)) * 0x94D049BB133111EBULL;
    return x ^ (x >> 31);
}

template <uint32_t Val, uint32_t Id>
struct EncU32 {
    static constexpr uint32_t K1 = mix32(prng(Id + 7) ^ 0xA5A55A5Au);
    static constexpr uint32_t K2 = mix32(prng(Id + 17) ^ 0x5A5AA5A5u);
    static constexpr int R = static_cast<int>((K1 & 15u) + 5u);
    static constexpr uint32_t Encoded = rotl32((Val ^ K1) + K2, R);

    OBF_INLINE static uint32_t decode() {
        volatile uint32_t v = Encoded;
        uint32_t x = rotr32(v, R);
        x -= K2;
        x ^= K1;
        return x;
    }
};

template <uint64_t Val, uint32_t Id>
struct EncU64 {
    static constexpr uint64_t K1 = mix64(static_cast<uint64_t>(prng(Id + 10)) ^ 0xA5A5A5A5A5A5A5A5ULL);
    static constexpr uint64_t K2 = mix64(static_cast<uint64_t>(prng(Id + 20)) ^ 0x5A5A5A5A5A5A5A5AULL);
    static constexpr int R = static_cast<int>((K1 & 31u) + 7u);
    static constexpr uint64_t Encoded = rotl64((Val ^ K1) + K2, R);

    OBF_INLINE static uint64_t decode() {
        volatile uint64_t v = Encoded;
        uint64_t x = rotr64(v, R);
        x -= K2;
        x ^= K1;
        return x;
    }
};

// Dữ liệu mồi emoji để khi mở bằng trình xem chuỗi / hex dễ thấy dày đặc icon
#define VX_EMOJI_PACK \
    "\xF0\x9F\x94\xAE\xF0\x9F\x98\x82\xF0\x9F\xA4\xA4\xE2\x9D\xA4\xEF\xB8\x8F" \
    "\xF0\x9F\x98\x83\xE2\x9D\xA4\xEF\xB8\x8F\xF0\x9F\x98\x85\xF0\x9F\x98\x85\xF0\x9F\xA4\xA3"

#if defined(__APPLE__)
__attribute__((used, section("__TEXT,__const")))
static const char kEmojiDecoyText[] =
    VX_EMOJI_PACK " " VX_EMOJI_PACK " " VX_EMOJI_PACK " " VX_EMOJI_PACK;

__attribute__((used, section("__DATA,__const")))
static const char kEmojiDecoyData[] =
    VX_EMOJI_PACK " " VX_EMOJI_PACK " " VX_EMOJI_PACK " " VX_EMOJI_PACK;
#else
static const char kEmojiDecoyText[] =
    VX_EMOJI_PACK " " VX_EMOJI_PACK " " VX_EMOJI_PACK " " VX_EMOJI_PACK;
#endif

} // namespace vx_obf

// Trả về const char* sống hết câu lệnh hiện tại, tự xóa sau đó
#define ENCRYPT(Str) (vx_obf::make_encrypted<__COUNTER__ + 1>(Str).decrypt().c_str())

#ifdef __APPLE__
  #define NSSENCRYPT(Str) ([NSString stringWithUTF8String:ENCRYPT(Str)])
#endif

#define ENCR_U32(Val) (vx_obf::EncU32<static_cast<uint32_t>(Val), __COUNTER__ + 1>::decode())
#define ENCR_U64(Val) (vx_obf::EncU64<static_cast<uint64_t>(Val), __COUNTER__ + 1>::decode())
#define ENCRYPTOFFSET(Str) strtoull(ENCRYPT(Str), nullptr, 0)
