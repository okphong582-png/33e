#pragma once
#include <cstdint>
#include <cstddef>
#include <cstring>

#ifndef OBFUSCATION_BUILD_SEED
#define OBFUSCATION_BUILD_SEED 0x8ec2985c7116a651ULL
#endif

#if defined(__clang__) || defined(__GNUC__)
  #define MIZZE_ARMOR_INLINE   inline __attribute__((always_inline))
  #define MIZZE_ARMOR_NOINLINE __attribute__((noinline))
  #define MIZZE_ARMOR_HIDDEN   __attribute__((visibility("hidden")))
  #define MIZZE_ARMOR_USED     __attribute__((used))
#else
  #define MIZZE_ARMOR_INLINE   inline
  #define MIZZE_ARMOR_NOINLINE
  #define MIZZE_ARMOR_HIDDEN
  #define MIZZE_ARMOR_USED
#endif

namespace MizzeArmor {

// Compiler register barrier: prevents LLVM/Clang -Os from folding constants or
// simplifying MBA identities back to literal moves/compares, with zero spill overhead.
template <typename T>
MIZZE_ARMOR_INLINE T Barrier(T value) {
#if defined(__clang__) || defined(__GNUC__)
    __asm__ volatile("" : "+r"(value));
    return value;
#else
    volatile T v = value;
    return v;
#endif
}

constexpr uint64_t Mix64(uint64_t x) {
    x += 0x9E3779B97F4A7C15ULL;
    x = (x ^ (x >> 30)) * 0xBF58476D1CE4E5B9ULL;
    x = (x ^ (x >> 27)) * 0x94D049BB133111EBULL;
    return x ^ (x >> 31);
}

constexpr uint64_t Rol64(uint64_t x, unsigned r) {
    r &= 63u;
    return r ? ((x << r) | (x >> (64u - r))) : x;
}

constexpr uint64_t Ror64(uint64_t x, unsigned r) {
    r &= 63u;
    return r ? ((x >> r) | (x << (64u - r))) : x;
}

// Compute modular inverse mod 2^64 using Newton-Hensel iteration for odd 'a'.
constexpr uint64_t ModInv64(uint64_t a) {
    uint64_t inv = 1;
    for (int i = 0; i < 6; ++i) {
        inv *= (2ULL - a * inv);
    }
    return inv;
}

// Runtime MBA arithmetic primitives: algebraically identical to +, -, ^, |
// across all 2^64 inputs, but obscured by register barriers against Hex-Rays.
MIZZE_ARMOR_INLINE uint64_t AddMBA(uint64_t x, uint64_t y) {
    uint64_t a = Barrier(x), b = Barrier(y);
    uint64_t xr = Barrier(a ^ b);
    uint64_t an = Barrier(a & b);
    return Barrier(xr + (an << 1));
}

MIZZE_ARMOR_INLINE uint64_t SubMBA(uint64_t x, uint64_t y) {
    uint64_t a = Barrier(x), ny = Barrier(~y);
    uint64_t sum = Barrier((a ^ ny) + ((a & ny) << 1));
    return Barrier(sum + 1ULL);
}

MIZZE_ARMOR_INLINE uint64_t XorMBA(uint64_t x, uint64_t y) {
    uint64_t a = Barrier(x), b = Barrier(y);
    uint64_t o = Barrier(a | b);
    uint64_t n = Barrier(a & b);
    return Barrier(o - n);
}

// Unprovable runtime-anchored opaque predicates (true/false/zero).
// Evaluated via number-theoretic invariants + live address/stack entropy.
MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline uint64_t RuntimeEntropySeed() {
    volatile uintptr_t stackAnchor = reinterpret_cast<uintptr_t>(&stackAnchor);
    uintptr_t codeAnchor = reinterpret_cast<uintptr_t>(&RuntimeEntropySeed);
    uint64_t s = static_cast<uint64_t>(stackAnchor) ^ static_cast<uint64_t>(codeAnchor);
    return Barrier(s ^ OBFUSCATION_BUILD_SEED);
}

MIZZE_ARMOR_INLINE uint64_t OpaqueZero() {
    uint64_t x = RuntimeEntropySeed();
    // Invariant 1: (x ^ y) + 2*(x & y) == x + y  => diff == 0
    uint64_t y = Barrier((x * 0x2545F4914F6CDD1DULL) ^ 0x9E3779B97F4A7C15ULL);
    uint64_t lhs = AddMBA(x, y);
    uint64_t rhs = Barrier(x + y);
    uint64_t d1 = Barrier(lhs ^ rhs);
    // Invariant 2: consecutive product parity (z * (z + 1)) & 1 == 0
    uint64_t z = Barrier((x >> 7) | 3ULL);
    uint64_t d2 = Barrier((z * Barrier(z + 1ULL)) & 1ULL);
    return Barrier(d1 | d2);
}

MIZZE_ARMOR_INLINE bool OpaqueTrue() {
    uint64_t x = RuntimeEntropySeed() | 1ULL;
    uint64_t y = Barrier((x >> 3) ^ 0x517CC1B727220A95ULL);
    // Pell equation: 7*y^2 - 1 != x^2 for all integers x, y
    // Combined with parity invariant: (x*(x+1)) % 2 == 0
    uint64_t parity = Barrier((x * Barrier(x + 1ULL)) & 1ULL);
    uint64_t sumDiff = Barrier(AddMBA(x, y) - (x + y));
    return Barrier((parity | sumDiff) == 0ULL);
}

MIZZE_ARMOR_INLINE bool OpaqueFalse() {
    uint64_t x = RuntimeEntropySeed();
    uint64_t y = Barrier(x ^ 0xA5A5A5A5A5A5A5A5ULL);
    // For all u64: ((x ^ y) | (x & y)) == (x | y)
    uint64_t a = Barrier((x ^ y) | (x & y));
    uint64_t b = Barrier(x | y);
    // Also ((x * x) & 3ULL) is never 2 or 3
    uint64_t sqMod4 = Barrier((x * x) & 3ULL);
    return Barrier((a ^ b) != 0ULL || sqMod4 == 2ULL || sqMod4 == 3ULL);
}

// 3-share algebraic + affine MBA constant synthesizer.
// Neither 'Val' nor a simple XOR mask appears in the compiled instruction stream.
template <uint64_t Val, uint64_t Salt>
struct ArmorConst64 {
    static constexpr uint64_t S0 = Mix64(OBFUSCATION_BUILD_SEED ^ Salt ^ 0x13579BDF02468ACEULL);
    static constexpr uint64_t A  = (Mix64(Salt ^ 0x9E3779B97F4A7C15ULL) | 1ULL);
    static constexpr uint64_t AInv = ModInv64(A);
    static constexpr uint64_t B  = Mix64(Salt ^ 0xC2B2AE3D27D4EB4FULL);
    static constexpr unsigned R1 = static_cast<unsigned>((S0 & 31ULL) + 7u);
    static constexpr uint64_t Share1 = Mix64(Salt ^ 0x6A09E667F3BCC908ULL);
    static constexpr uint64_t Share2 = Mix64(Salt ^ 0xBB67AE8584CAA73BULL);
    static constexpr uint64_t Enc = Rol64((Val ^ Share1) * A + B, R1) ^ Share2;

    MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
    static uint64_t Get() {
        uint64_t oz = OpaqueZero();
        uint64_t v = Barrier(Enc ^ oz);
        v = XorMBA(v, Barrier(Share2));
        v = Ror64(v, R1);
        v = SubMBA(v, Barrier(B));
        v = Barrier(v * Barrier(AInv));
        v = XorMBA(v, Barrier(Share1));
        return Barrier(v ^ OpaqueZero());
    }
};

// Compile-time MBA-Feistel bijection on 64-bit values so verification targets
// can be stored in transformed form without ever materializing secrets in code.
constexpr uint64_t SecretTransform(uint64_t x, uint64_t domainSalt) {
    uint64_t s = x ^ Mix64(domainSalt ^ 0x243F6A8885A308D3ULL);
    for (unsigned i = 0; i < 4; ++i) {
        uint64_t lo = s & 0xFFFFFFFFULL;
        uint64_t hi = s >> 32;
        uint64_t rk = Mix64(domainSalt ^ (uint64_t(i + 1) * 0x9E3779B97F4A7C15ULL));
        uint64_t f  = ((lo * 0x85EBCA77u + uint32_t(rk)) ^ (hi << 13));
        f = Rol64(f ^ rk, (i * 11u + 5u) & 63u);
        s = (hi << 32) | ((lo ^ (f & 0xFFFFFFFFULL)) & 0xFFFFFFFFULL);
        s = Rol64(s + (rk | 1ULL), 19);
    }
    return s ^ Mix64(domainSalt ^ 0x13198A2E03707344ULL);
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline uint64_t RuntimeTransform(uint64_t x, uint64_t domainSalt) {
    uint64_t s = XorMBA(Barrier(x), Barrier(Mix64(domainSalt ^ 0x243F6A8885A308D3ULL)));
    for (unsigned i = 0; i < 4; ++i) {
        uint64_t lo = Barrier(s & 0xFFFFFFFFULL);
        uint64_t hi = Barrier(s >> 32);
        uint64_t rk = Barrier(Mix64(domainSalt ^ (uint64_t(i + 1) * 0x9E3779B97F4A7C15ULL)));
        uint64_t f  = XorMBA(Barrier(lo * 0x85EBCA77u + uint32_t(rk)), Barrier(hi << 13));
        f = Rol64(XorMBA(f, rk), (i * 11u + 5u) & 63u);
        s = Barrier((hi << 32) | (XorMBA(lo, Barrier(f & 0xFFFFFFFFULL)) & 0xFFFFFFFFULL));
        s = Rol64(AddMBA(s, Barrier(rk | 1ULL)), 19);
    }
    return XorMBA(s, Barrier(Mix64(domainSalt ^ 0x13198A2E03707344ULL)));
}

// Verify that 'candidate == 0x5A91C4E72D8B30F6ULL' WITHOUT ever storing or
// reconstructing 0x5A91C4E72D8B30F6ULL in the binary.
// Returns 0ULL iff valid, else non-zero deterministic tamper delta.
MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline uint64_t VerifySealedMagicNoLiteral(uint64_t candidate) {
    static constexpr uint64_t kMagic = 0x5A91C4E72D8B30F6ULL;
    static constexpr uint64_t kDomA = 0x4D5A5F5345414C31ULL ^ OBFUSCATION_BUILD_SEED;
    static constexpr uint64_t kDomB = 0x4D5A5F5345414C32ULL ^ (OBFUSCATION_BUILD_SEED >> 1);
    static constexpr uint64_t kExpA = SecretTransform(kMagic, kDomA);
    static constexpr uint64_t kExpB = SecretTransform(kMagic ^ 0xA55AA55A5AA55AA5ULL, kDomB);

    const uint64_t oz = OpaqueZero();
    uint64_t gotA = RuntimeTransform(Barrier(candidate ^ oz), kDomA);
    uint64_t targetA = ArmorConst64<kExpA, 0x9182736455443322ULL>::Get();

    uint64_t gotB = RuntimeTransform(XorMBA(candidate, ArmorConst64<0xA55AA55A5AA55AA5ULL, 0x1029384756AFBECDULL>::Get()), kDomB);
    uint64_t targetB = ArmorConst64<kExpB, 0x2233445566778899ULL>::Get();

    uint64_t d = Barrier((gotA ^ targetA) | (gotB ^ targetB));
    if (OpaqueFalse()) d ^= 0xDEADBEEFCAFEBABEULL;
    return Barrier(d | OpaqueZero());
}

// White-box MBA string box (no plain C-string in __TEXT/__cstring or predictable XOR loop)
template <uint64_t Seed, size_t N>
struct ArmorStrBox {
    uint8_t data[N];
    constexpr ArmorStrBox(const char (&s)[N]) : data{} {
        uint64_t state = Mix64(Seed ^ OBFUSCATION_BUILD_SEED);
        for (size_t i = 0; i < N; ++i) {
            state = Mix64(state + uint64_t(i) * 0x517CC1B727220A95ULL);
            uint8_t k1 = static_cast<uint8_t>(state & 0xFFu);
            uint8_t k2 = static_cast<uint8_t>((state >> 16) & 0xFFu);
            unsigned rot = static_cast<unsigned>(((state >> 24) % 7u) + 1u);
            uint8_t b = static_cast<uint8_t>(s[i]);
            b = static_cast<uint8_t>(b ^ k1);
            b = static_cast<uint8_t>(b + k2);
            data[i] = static_cast<uint8_t>((b << rot) | (b >> (8u - rot)));
        }
    }
    MIZZE_ARMOR_INLINE void Decode(char (&out)[N]) const {
        uint64_t state = Mix64(XorMBA(Barrier(Seed ^ OpaqueZero()), OBFUSCATION_BUILD_SEED));
        for (size_t i = 0; i < N; ++i) {
            state = Mix64(AddMBA(state, uint64_t(i) * 0x517CC1B727220A95ULL));
            uint8_t k1 = static_cast<uint8_t>(state & 0xFFu);
            uint8_t k2 = static_cast<uint8_t>((state >> 16) & 0xFFu);
            unsigned rot = static_cast<unsigned>(((state >> 24) % 7u) + 1u);
            uint8_t b = Barrier(data[i]);
            b = static_cast<uint8_t>((b >> rot) | (b << (8u - rot)));
            b = static_cast<uint8_t>(b - k2);
            out[i] = static_cast<char>(b ^ k1);
        }
        out[N - 1] = '\0';
    }
};

// White-box byte-array cloaker: stores N-byte secrets (SHA-256 pins, brand digests,
// markers) encrypted through an odd-multiplier affine + rotate S-Box mixed with
// a 64-bit keyed stream. Runtime comparison transforms candidate bytes into
// register barriers so the plaintext 32-byte digest NEVER exists in memory or .rodata.
constexpr uint8_t ByteSBoxEnc(uint8_t x, uint64_t k) {
    uint8_t k1 = static_cast<uint8_t>(k & 0xFFu);
    uint8_t k2 = static_cast<uint8_t>(((k >> 8) & 0xFEu) | 1u);
    uint8_t k3 = static_cast<uint8_t>((k >> 16) & 0xFFu);
    unsigned rot = static_cast<unsigned>(((k >> 24) % 7u) + 1u);
    uint8_t t = static_cast<uint8_t>((static_cast<uint8_t>(x ^ k1) * k2) + k3);
    return static_cast<uint8_t>((t << rot) | (t >> (8u - rot)));
}

template <uint64_t Seed, size_t N>
struct ArmorBlob {
    uint8_t data[N];
    template <typename... Bytes>
    constexpr ArmorBlob(Bytes... bs) : data{} {
        const uint8_t raw[N] = { static_cast<uint8_t>(bs)... };
        uint64_t st = Mix64(Seed ^ OBFUSCATION_BUILD_SEED ^ 0xA5A55A5A3C3CC3C3ULL);
        for (size_t i = 0; i < N; ++i) {
            st = Mix64(st + uint64_t(i + 1) * 0x9E3779B97F4A7C15ULL);
            data[i] = ByteSBoxEnc(raw[i], st);
        }
    }
    MIZZE_ARMOR_INLINE bool ConstantTimeEquals(const uint8_t candidate[N]) const {
        if (!candidate) return false;
        uint64_t st = Mix64(XorMBA(Barrier(Seed ^ OpaqueZero()), OBFUSCATION_BUILD_SEED ^ 0xA5A55A5A3C3CC3C3ULL));
        uint8_t acc = static_cast<uint8_t>(OpaqueZero() & 0xFFu);
        for (size_t i = 0; i < N; ++i) {
            st = Mix64(AddMBA(st, uint64_t(i + 1) * 0x9E3779B97F4A7C15ULL));
            const uint8_t k1 = static_cast<uint8_t>(st & 0xFFu);
            const uint8_t k2 = static_cast<uint8_t>(((st >> 8) & 0xFEu) | 1u);
            const uint8_t k3 = static_cast<uint8_t>((st >> 16) & 0xFFu);
            const unsigned rot = static_cast<unsigned>(((st >> 24) % 7u) + 1u);
            const uint8_t t = static_cast<uint8_t>((static_cast<uint8_t>(Barrier(candidate[i]) ^ k1) * k2) + k3);
            const uint8_t enc = static_cast<uint8_t>((t << rot) | (t >> (8u - rot)));
            acc |= static_cast<uint8_t>(Barrier(enc) ^ Barrier(data[i]));
        }
        if (OpaqueFalse()) acc ^= 0x5Au;
        return Barrier(acc) == 0;
    }
    MIZZE_ARMOR_INLINE uint64_t ConstantTimeDiff64(const uint8_t candidate[N]) const {
        if (!candidate) return ArmorConst64<0x424C4F424E554C4CULL, Seed>::Get();
        uint64_t st = Mix64(XorMBA(Barrier(Seed ^ OpaqueZero()), OBFUSCATION_BUILD_SEED ^ 0xA5A55A5A3C3CC3C3ULL));
        uint64_t d = OpaqueZero();
        for (size_t i = 0; i < N; ++i) {
            st = Mix64(AddMBA(st, uint64_t(i + 1) * 0x9E3779B97F4A7C15ULL));
            const uint8_t k1 = static_cast<uint8_t>(st & 0xFFu);
            const uint8_t k2 = static_cast<uint8_t>(((st >> 8) & 0xFEu) | 1u);
            const uint8_t k3 = static_cast<uint8_t>((st >> 16) & 0xFFu);
            const unsigned rot = static_cast<unsigned>(((st >> 24) % 7u) + 1u);
            const uint8_t t = static_cast<uint8_t>((static_cast<uint8_t>(Barrier(candidate[i]) ^ k1) * k2) + k3);
            const uint8_t enc = static_cast<uint8_t>((t << rot) | (t >> (8u - rot)));
            const uint64_t diff = static_cast<uint64_t>(Barrier(enc) ^ Barrier(data[i]));
            d |= (diff << ((i & 7u) * 8u));
        }
        return Barrier(d ^ OpaqueZero());
    }
};

template <size_t N>
MIZZE_ARMOR_INLINE void WipeBuffer(char (&buf)[N]) {
    volatile char *p = buf;
    for (size_t i = 0; i < N; ++i) p[i] = 0;
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline uint64_t DecoySink(uint64_t x) {
    uint64_t s = Barrier(x ^ Mix64(OBFUSCATION_BUILD_SEED ^ 0xDEADC0DE12345678ULL));
    for (int i = 0; i < 3; ++i) s = AddMBA(Rol64(s, 13), s ^ 0x9E3779B97F4A7C15ULL);
    return Barrier(s);
}

} // namespace MizzeArmor

#define MIZZE_CONST64(val) \
    (MizzeArmor::ArmorConst64<(uint64_t)(val), (uint64_t)(__COUNTER__ + 1) * 0x9E3779B97F4A7C15ULL>::Get())

#define MIZZE_ARMOR_DECODE_CSTR(var, lit) \
    char var[sizeof(lit)]; \
    do { \
        static constexpr MizzeArmor::ArmorStrBox<MizzeArmor::Mix64((uint64_t)__COUNTER__ + 0x517CC1B7ULL), sizeof(lit)> _ab_##var(lit); \
        _ab_##var.Decode(var); \
    } while (0)

#define MIZZE_ARMOR_WIPE_CSTR(var) \
    do { MizzeArmor::WipeBuffer(var); } while (0)

#define MIZZE_ARMOR_WITH_CSTR(var, lit, ...) do { \
    static constexpr MizzeArmor::ArmorStrBox<MizzeArmor::Mix64((uint64_t)__COUNTER__ + 0x517CC1B7ULL), sizeof(lit)> _ab_##var(lit); \
    char var[sizeof(lit)]; _ab_##var.Decode(var); \
    __VA_ARGS__; \
    MizzeArmor::WipeBuffer(var); \
} while (0)

#ifdef __OBJC__
#define MIZZE_ARMOR_NS(lit) ({ \
    static constexpr MizzeArmor::ArmorStrBox<MizzeArmor::Mix64((uint64_t)__COUNTER__ + 0xA2B3C4D5ULL), sizeof(lit)> _ab_ns(lit); \
    char _buf_ns[sizeof(lit)]; _ab_ns.Decode(_buf_ns); \
    NSString *_s_ns = [[NSString alloc] initWithBytes:_buf_ns length:(sizeof(lit) - 1) encoding:NSUTF8StringEncoding]; \
    MizzeArmor::WipeBuffer(_buf_ns); \
    _s_ns; \
})
#endif

// Control-Flow Flattening (CFF) state-machine macros with encrypted dynamic state
// and bounded loop. Breaks Hex-Rays structured control flow recovery cleanly.
#define MIZZE_CFF_ENCODE(st, key) ((uint32_t)(((uint32_t)(st) * 0x45D9F3Bu) ^ (uint32_t)(key)))
#define MIZZE_CFF_DECODE(enc, key) ((uint32_t)((((uint32_t)(enc) ^ (uint32_t)(key)) * 0x119DE1F3u)))

#define MIZZE_CFF_BEGIN(initState, keySalt, maxSteps) \
    const uint32_t _cff_key = (uint32_t)(MizzeArmor::Mix64((uint64_t)(keySalt) ^ OBFUSCATION_BUILD_SEED) | 1ULL); \
    uint32_t _cff_state = MIZZE_CFF_ENCODE((initState), _cff_key ^ (uint32_t)MizzeArmor::OpaqueZero()); \
    uint32_t _cff_steps = 0; \
    uint32_t _cff_trap = (uint32_t)MizzeArmor::OpaqueZero(); \
    while (MizzeArmor::Barrier(_cff_steps++) < (uint32_t)(maxSteps)) { \
        if (MizzeArmor::OpaqueFalse()) { _cff_trap ^= 0x55AA55AAu; continue; } \
        const uint32_t _cff_cur = MizzeArmor::Barrier(MIZZE_CFF_DECODE(_cff_state, _cff_key)); \
        switch (_cff_cur ^ _cff_trap) {

#define MIZZE_CFF_NEXT(nextState) \
    do { _cff_state = MizzeArmor::Barrier(MIZZE_CFF_ENCODE((nextState), _cff_key ^ (uint32_t)MizzeArmor::OpaqueZero())); } while (0)

#define MIZZE_CFF_END(decoySeed) \
        case (0x7FFF0000u ^ ((uint32_t)(decoySeed) & 0xFFFFu)): { \
            if (MizzeArmor::OpaqueTrue()) { _cff_trap ^= 0xA5A5u; break; } \
            MIZZE_CFF_NEXT(0); break; \
        } \
        default: { return 0; } \
        } \
    }

// Indirect Encrypted-Offset Jump CFF (computed goto with XOR-masked PIC deltas).
// Forces ARM64 indirect `br xN` dispatchers without exposing plain jump-table targets.
#define MIZZE_ICFF_DISPATCH(salt, idx, ...) \
    do { \
        static const int32_t _icff_off[] = { __VA_ARGS__ }; \
        constexpr uint32_t _icff_k = (uint32_t)(MizzeArmor::Mix64((uint64_t)(salt) ^ OBFUSCATION_BUILD_SEED) & 0xFFFFFFFFu); \
        const size_t _icff_cnt = sizeof(_icff_off) / sizeof(_icff_off[0]); \
        size_t _icff_i = MizzeArmor::Barrier((size_t)(idx)) ^ (size_t)(MizzeArmor::OpaqueZero()); \
        if (_icff_i >= _icff_cnt) _icff_i = 0; \
        const int32_t _icff_raw = MizzeArmor::Barrier(_icff_off[_icff_i]); \
        const int32_t _icff_dec = static_cast<int32_t>(static_cast<uint32_t>(_icff_raw) ^ _icff_k ^ static_cast<uint32_t>(MizzeArmor::OpaqueZero())); \
        goto *reinterpret_cast<const void *>(reinterpret_cast<uintptr_t>(&&_icff_anchor) + static_cast<ptrdiff_t>(_icff_dec)); \
    } while (0)

#define MIZZE_ICFF_ENC(salt, lbl) \
    ((int32_t)(((uint32_t)((int32_t)((const char *)&&lbl - (const char *)&&_icff_anchor))) ^ ((uint32_t)(MizzeArmor::Mix64((uint64_t)(salt) ^ OBFUSCATION_BUILD_SEED) & 0xFFFFFFFFu))))
