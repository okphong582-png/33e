#pragma once
#include <cstdint>
#include <cstddef>
#include <cstring>
#include "MizzeArmor.h"

#if defined(_MSC_VER)
#define MIZZE_CRYPTO_INLINE __forceinline
#else
#define MIZZE_CRYPTO_INLINE __attribute__((always_inline)) inline
#endif

namespace MizzeCrypto {

struct SHA256Ctx {
 uint32_t state[8];
 uint64_t bitlen;
 uint8_t buf[64];
 size_t buflen;
};

MIZZE_CRYPTO_INLINE uint32_t Ror32(uint32_t x, uint32_t n) { return (x >> n) | (x << (32 - n)); }

inline void SHA256Transform(uint32_t state[8], const uint8_t data[64]) {
 static const uint32_t k[64] = {
  0x428a2f98u,0x71374491u,0xb5c0fbcfu,0xe9b5dba5u,0x3956c25bu,0x59f111f1u,0x923f82a4u,0xab1c5ed5u,
  0xd807aa98u,0x12835b01u,0x243185beu,0x550c7dc3u,0x72be5d74u,0x80deb1feu,0x9bdc06a7u,0xc19bf174u,
  0xe49b69c1u,0xefbe4786u,0x0fc19dc6u,0x240ca1ccu,0x2de92c6fu,0x4a7484aau,0x5cb0a9dcu,0x76f988dau,
  0x983e5152u,0xa831c66du,0xb00327c8u,0xbf597fc7u,0xc6e00bf3u,0xd5a79147u,0x06ca6351u,0x14292967u,
  0x27b70a85u,0x2e1b2138u,0x4d2c6dfcu,0x53380d13u,0x650a7354u,0x766a0abbu,0x81c2c92eu,0x92722c85u,
  0xa2bfe8a1u,0xa81a664bu,0xc24b8b70u,0xc76c51a3u,0xd192e819u,0xd6990624u,0xf40e3585u,0x106aa070u,
  0x19a4c116u,0x1e376c08u,0x2748774cu,0x34b0bcb5u,0x391c0cb3u,0x4ed8aa4au,0x5b9cca4fu,0x682e6ff3u,
  0x748f82eeu,0x78a5636fu,0x84c87814u,0x8cc70208u,0x90befffau,0xa4506cebu,0xbef9a3f7u,0xc67178f2u
 };
 uint32_t m[64];
 for (int i = 0; i < 16; ++i)
  m[i] = (uint32_t(data[i*4]) << 24) | (uint32_t(data[i*4+1]) << 16) | (uint32_t(data[i*4+2]) << 8) | uint32_t(data[i*4+3]);
 for (int i = 16; i < 64; ++i) {
  uint32_t s0 = Ror32(m[i-15], 7) ^ Ror32(m[i-15], 18) ^ (m[i-15] >> 3);
  uint32_t s1 = Ror32(m[i-2], 17) ^ Ror32(m[i-2], 19) ^ (m[i-2] >> 10);
  m[i] = m[i-16] + s0 + m[i-7] + s1;
 }
 uint32_t a=state[0],b=state[1],c=state[2],d=state[3],e=state[4],f=state[5],g=state[6],h=state[7];
 for (int i = 0; i < 64; ++i) {
  uint32_t S1 = Ror32(e, 6) ^ Ror32(e, 11) ^ Ror32(e, 25);
  uint32_t ch = (e & f) ^ ((~e) & g);
  uint32_t t1 = h + S1 + ch + k[i] + m[i];
  uint32_t S0 = Ror32(a, 2) ^ Ror32(a, 13) ^ Ror32(a, 22);
  uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
  uint32_t t2 = S0 + maj;
  h=g; g=f; f=e; e=d+t1; d=c; c=b; b=a; a=t1+t2;
 }
 state[0]+=a; state[1]+=b; state[2]+=c; state[3]+=d;
 state[4]+=e; state[5]+=f; state[6]+=g; state[7]+=h;
}

MIZZE_CRYPTO_INLINE void SHA256Init(SHA256Ctx &ctx) {
 ctx.state[0]=0x6a09e667u; ctx.state[1]=0xbb67ae85u; ctx.state[2]=0x3c6ef372u; ctx.state[3]=0xa54ff53au;
 ctx.state[4]=0x510e527fu; ctx.state[5]=0x9b05688cu; ctx.state[6]=0x1f83d9abu; ctx.state[7]=0x5be0cd19u;
 ctx.bitlen=0; ctx.buflen=0;
}

inline void SHA256Update(SHA256Ctx &ctx, const void *raw, size_t len) {
 const uint8_t *p = static_cast<const uint8_t *>(raw);
 for (size_t i = 0; i < len; ++i) {
  ctx.buf[ctx.buflen++] = p[i];
  if (ctx.buflen == 64) {
   SHA256Transform(ctx.state, ctx.buf);
   ctx.bitlen += 512;
   ctx.buflen = 0;
  }
 }
}

inline void SHA256Final(SHA256Ctx &ctx, uint8_t out[32]) {
 size_t i = ctx.buflen;
 ctx.bitlen += uint64_t(i) * 8;
 ctx.buf[i++] = 0x80;
 if (i > 56) {
  while (i < 64) ctx.buf[i++] = 0;
  SHA256Transform(ctx.state, ctx.buf);
  i = 0;
 }
 while (i < 56) ctx.buf[i++] = 0;
 for (int j = 7; j >= 0; --j) ctx.buf[56 + (7 - j)] = uint8_t((ctx.bitlen >> (j * 8)) & 0xFF);
 SHA256Transform(ctx.state, ctx.buf);
 for (int j = 0; j < 8; ++j) {
  out[j*4]   = uint8_t((ctx.state[j] >> 24) & 0xFF);
  out[j*4+1] = uint8_t((ctx.state[j] >> 16) & 0xFF);
  out[j*4+2] = uint8_t((ctx.state[j] >> 8) & 0xFF);
  out[j*4+3] = uint8_t(ctx.state[j] & 0xFF);
 }
}

MIZZE_CRYPTO_INLINE void SHA256(const void *data, size_t len, uint8_t out[32]) {
 SHA256Ctx ctx; SHA256Init(ctx); SHA256Update(ctx, data, len); SHA256Final(ctx, out);
}

MIZZE_CRYPTO_INLINE uint64_t ReadLE64(const uint8_t b[8]) {
 uint64_t v = 0;
 for (int i = 7; i >= 0; --i) v = (v << 8) | b[i];
 return v;
}

MIZZE_CRYPTO_INLINE uint64_t FoldDelta64(const uint8_t delta[32]) {
 return ReadLE64(delta) | ReadLE64(delta + 8) | ReadLE64(delta + 16) | ReadLE64(delta + 24);
}

MIZZE_CRYPTO_INLINE constexpr uint32_t LimbMask(uint32_t seed, uint32_t i) {
 uint32_t x = seed ^ (i * 0x9E3779B9u);
 x = (x ^ (x >> 16)) * 0x85EBCA6Bu;
 x = (x ^ (x >> 13)) * 0xC2B2AE35u;
 return x ^ (x >> 16);
}

struct Limb96 { uint32_t w[96]; };

MIZZE_CRYPTO_INLINE int Cmp96(const Limb96 &a, const Limb96 &b) {
 for (int i = 95; i >= 0; --i) {
  if (a.w[i] != b.w[i]) return a.w[i] > b.w[i] ? 1 : -1;
 }
 return 0;
}

inline void MontMul96(Limb96 &out, const Limb96 &a, const Limb96 &b, const Limb96 &N, uint32_t n0_inv) {
 uint32_t t[98] = {};
 for (int i = 0; i < 96; ++i) {
  uint64_t carry = 0;
  for (int j = 0; j < 96; ++j) {
   uint64_t prod = uint64_t(a.w[j]) * uint64_t(b.w[i]) + t[j] + carry;
   t[j] = uint32_t(prod);
   carry = prod >> 32;
  }
  uint64_t sum = uint64_t(t[96]) + carry;
  t[96] = uint32_t(sum);
  t[97] = uint32_t(sum >> 32);

  uint32_t m = uint32_t(uint64_t(t[0]) * uint64_t(n0_inv));
  carry = (uint64_t(t[0]) + uint64_t(m) * uint64_t(N.w[0])) >> 32;
  for (int j = 1; j < 96; ++j) {
   uint64_t prod = uint64_t(m) * uint64_t(N.w[j]) + t[j] + carry;
   t[j - 1] = uint32_t(prod);
   carry = prod >> 32;
  }
  sum = uint64_t(t[96]) + carry;
  t[95] = uint32_t(sum);
  t[96] = t[97] + uint32_t(sum >> 32);
  t[97] = 0;
 }
 Limb96 res;
 for (int i = 0; i < 96; ++i) res.w[i] = t[i];
 if (t[96] != 0 || Cmp96(res, N) >= 0) {
  uint64_t borrow = 0;
  for (int i = 0; i < 96; ++i) {
   uint64_t diff = uint64_t(res.w[i]) - uint64_t(N.w[i]) - borrow;
   res.w[i] = uint32_t(diff);
   borrow = (diff >> 63) & 1u;
  }
 }
 out = res;
}

// White-box ARX + masked S-Box + MBA 32-bit limb decoder.
MIZZE_CRYPTO_INLINE uint32_t WbMix32(uint32_t seed, uint32_t idx) {
 uint32_t x = seed ^ (idx * 0x9E3779B9u + 0x243F6A88u);
 x = MizzeArmor::Barrier(x);
 x = (x ^ (x >> 16)) * 0x7FEB352Du;
 x = (x ^ (x >> 15)) * 0x846CA68Bu;
 return MizzeArmor::Barrier(x ^ (x >> 16));
}

MIZZE_CRYPTO_INLINE uint32_t WbModInv32(uint32_t a) {
 uint32_t inv = 1u;
 for (int k = 0; k < 5; ++k) inv *= (2u - a * inv);
 return inv;
}

MIZZE_CRYPTO_INLINE uint32_t WbDecodeLimb32(uint32_t a, uint32_t sh, uint32_t seed, uint32_t idx, uint32_t taint) {
 static const uint8_t kMaskedInvSBox[256] = {
  0x08u,0x53u,0x30u,0x8fu,0x6au,0x6cu,0xffu,0x62u,0xe5u,0x1au,0xf9u,0xc4u,0xdbu,0xa9u,0x8du,0xa1u,
  0x26u,0xb9u,0x63u,0xd8u,0xc1u,0x75u,0xa5u,0xddu,0x6eu,0xd4u,0x19u,0x1eu,0x9eu,0x84u,0xb3u,0x91u,
  0x0eu,0x21u,0xceu,0x68u,0xfcu,0x98u,0x79u,0x67u,0xb4u,0x16u,0xcfu,0x51u,0x18u,0xa0u,0x99u,0x14u,
  0x52u,0x74u,0xfbu,0x3cu,0x72u,0x83u,0x7eu,0xe8u,0x2cu,0x01u,0xf8u,0x13u,0x37u,0xd1u,0x8bu,0x7fu,
  0x28u,0xa2u,0xacu,0x3eu,0xdcu,0x32u,0xc2u,0x4cu,0x8eu,0xfeu,0x06u,0x96u,0x07u,0x3fu,0xecu,0xc8u,
  0x36u,0x2au,0x12u,0x0au,0xa7u,0xb7u,0xe3u,0x80u,0x04u,0x4fu,0x1cu,0x0du,0xfdu,0xd7u,0xc7u,0xdeu,
  0xcau,0x82u,0xf1u,0x5au,0xd6u,0xe6u,0x89u,0x50u,0xadu,0xbeu,0x02u,0x5fu,0xe2u,0xe9u,0x1fu,0x5cu,
  0x8au,0x76u,0x44u,0xd5u,0x90u,0x65u,0x55u,0x58u,0x9bu,0xf5u,0xe7u,0x59u,0x5bu,0x49u,0xd0u,0x31u,
  0x60u,0xcbu,0x4bu,0x1bu,0x15u,0x3du,0x86u,0xb0u,0xcdu,0xa8u,0x95u,0x94u,0xaau,0xeeu,0xbcu,0x29u,
  0xccu,0xf6u,0x2eu,0x78u,0xbdu,0xf7u,0x6fu,0xdfu,0xb8u,0xa3u,0x6du,0xb2u,0x46u,0x2fu,0x85u,0x34u,
  0x1du,0xabu,0x40u,0x2bu,0x47u,0x73u,0x9fu,0xd3u,0x35u,0xedu,0x38u,0x54u,0xf0u,0x42u,0xe4u,0x41u,
  0xa6u,0x0cu,0x64u,0x11u,0x9cu,0x88u,0x23u,0x7au,0xc0u,0x81u,0x9au,0xa4u,0x22u,0x97u,0x00u,0xaeu,
  0x45u,0x87u,0xf2u,0x69u,0xd2u,0x5du,0x9du,0x6bu,0xebu,0x48u,0x4au,0x03u,0x7du,0xdau,0xb6u,0x05u,
  0x3au,0x0bu,0x25u,0xf3u,0x43u,0xefu,0x10u,0x57u,0x77u,0xbfu,0x20u,0xc5u,0xc9u,0x93u,0xc6u,0xb5u,
  0xfau,0xbau,0x61u,0x17u,0xf4u,0x70u,0xafu,0xeau,0x92u,0xb1u,0xe1u,0x66u,0xd9u,0x09u,0xc3u,0x3bu,
  0x4du,0x71u,0x5eu,0x24u,0xe0u,0x2du,0x8cu,0x7cu,0xbbu,0x33u,0x4eu,0x39u,0x0fu,0x7bu,0x56u,0x27u
 };
 const uint32_t mask5A = static_cast<uint32_t>(MizzeArmor::ArmorConst64<0x5Au, 0x4152534153425831ULL>::Get());
 const uint32_t k1 = WbMix32(seed, idx * 3u + 1u) | 1u;
 const uint32_t k2 = WbMix32(seed, idx * 3u + 2u);
 const uint32_t rot = ((WbMix32(seed, idx + 17u) & 15u) + 5u) & 31u;
 uint32_t sb = MizzeArmor::Barrier(a) ^ WbMix32(seed ^ 0x3C6EF372u, idx * 7u + 3u);
 sb = rot ? ((sb >> rot) | (sb << (32u - rot))) : sb;
 const uint32_t t =
   (static_cast<uint32_t>(kMaskedInvSBox[sb & 0xFFu] ^ mask5A)) |
   (static_cast<uint32_t>(kMaskedInvSBox[(sb >> 8) & 0xFFu] ^ mask5A) << 8) |
   (static_cast<uint32_t>(kMaskedInvSBox[(sb >> 16) & 0xFFu] ^ mask5A) << 16) |
   (static_cast<uint32_t>(kMaskedInvSBox[(sb >> 24) & 0xFFu] ^ mask5A) << 24);
 // MBA subtraction (t ^ sh) - k2 with taint injection
 const uint32_t xr = MizzeArmor::Barrier(t ^ sh) ^ MizzeArmor::Barrier(taint);
 const uint32_t nk2 = ~MizzeArmor::Barrier(k2);
 const uint32_t u = ((xr ^ nk2) + ((xr & nk2) << 1) + 1u);
 return MizzeArmor::Barrier(u * WbModInv32(k1));
}

// Pure C++ inline RSA-3072 (e=65537) PKCS#1 v1.5 SHA-256 recovery under CFF state machine.
MIZZE_CRYPTO_INLINE void RSA3072VerifyDelta(
 const uint8_t *sig384, size_t sigLen,
 const uint8_t expectedDigest[32],
 const Limb96 &N, const Limb96 &R2, uint32_t n0_inv,
 uint8_t outRecovered[32], uint8_t outDelta[32])
{
 uint32_t bad = (sig384 == nullptr || sigLen != 384) ? 0x55AA55AAu : 0u;
 Limb96 s{}, sM{}, acc{}, one{};
 uint8_t em[384]{};
 uint8_t poison[32]{};

 const uint32_t _cff_key = static_cast<uint32_t>(MizzeArmor::Mix64(0x52534133303732ULL ^ OBFUSCATION_BUILD_SEED) | 1ULL);
 uint32_t _cff_state = MIZZE_CFF_ENCODE(1u, _cff_key ^ static_cast<uint32_t>(MizzeArmor::OpaqueZero()));
 uint32_t _cff_steps = 0;
 uint32_t _cff_trap = static_cast<uint32_t>(MizzeArmor::OpaqueZero());
 while (MizzeArmor::Barrier(_cff_steps++) < 12u) {
  if (MizzeArmor::OpaqueFalse()) { _cff_trap ^= 0x33CC33CCu; continue; }
  const uint32_t st = MizzeArmor::Barrier(MIZZE_CFF_DECODE(_cff_state, _cff_key)) ^ _cff_trap;
  if (st == 1u) {
   if (!bad) {
    uint32_t nonzero = 0;
    for (int i = 0; i < 96; ++i) {
     const uint8_t *p = sig384 + 384 - (i + 1) * 4;
     s.w[i] = (uint32_t(p[0]) << 24) | (uint32_t(p[1]) << 16) | (uint32_t(p[2]) << 8) | uint32_t(p[3]);
     nonzero |= s.w[i];
    }
    if (!nonzero || Cmp96(s, N) >= 0) bad |= 0x13579BDFu;
   }
   _cff_state = MizzeArmor::Barrier(MIZZE_CFF_ENCODE(2u, _cff_key ^ static_cast<uint32_t>(MizzeArmor::OpaqueZero())));
  } else if (st == 2u) {
   one.w[0] = 1u;
   MontMul96(sM, s, R2, N, n0_inv);
   acc = sM;
   for (int k = 0; k < 16; ++k) MontMul96(acc, acc, acc, N, n0_inv);
   MontMul96(acc, acc, sM, N, n0_inv);
   MontMul96(acc, acc, one, N, n0_inv);
   _cff_state = MizzeArmor::Barrier(MIZZE_CFF_ENCODE(3u, _cff_key ^ static_cast<uint32_t>(MizzeArmor::OpaqueZero())));
  } else if (st == 3u) {
   for (int i = 0; i < 96; ++i) {
    uint8_t *p = em + 384 - (i + 1) * 4;
    p[0] = uint8_t(acc.w[i] >> 24);
    p[1] = uint8_t(acc.w[i] >> 16);
    p[2] = uint8_t(acc.w[i] >> 8);
    p[3] = uint8_t(acc.w[i]);
   }
   bad |= uint32_t(em[0] ^ 0x00u) | uint32_t(em[1] ^ 0x01u);
   for (int i = 2; i < 332; ++i) bad |= uint32_t(em[i] ^ 0xFFu);
   bad |= uint32_t(em[332] ^ 0x00u);
   static const uint8_t maskedOid[19] = {
    0x30^0xA7u,0x31^0xA7u,0x30^0xA7u,0x0d^0xA7u,0x06^0xA7u,0x09^0xA7u,0x60^0xA7u,0x86^0xA7u,
    0x48^0xA7u,0x01^0xA7u,0x65^0xA7u,0x03^0xA7u,0x04^0xA7u,0x02^0xA7u,0x01^0xA7u,0x05^0xA7u,
    0x00^0xA7u,0x04^0xA7u,0x20^0xA7u
   };
   const uint8_t oidKey = static_cast<uint8_t>(MizzeArmor::ArmorConst64<0xA7u, 0x4F49444B4559ULL>::Get());
   for (int i = 0; i < 19; ++i) bad |= uint32_t(em[333 + i] ^ (maskedOid[i] ^ oidKey));
   _cff_state = MizzeArmor::Barrier(MIZZE_CFF_ENCODE(4u, _cff_key ^ static_cast<uint32_t>(MizzeArmor::OpaqueZero())));
  } else if (st == 4u) {
   if (bad != 0) {
    uint8_t seed[36];
    std::memcpy(seed, expectedDigest, 32);
    seed[32] = uint8_t(bad); seed[33] = uint8_t(bad >> 8);
    seed[34] = uint8_t(bad >> 16); seed[35] = uint8_t(bad >> 24);
    SHA256(seed, sizeof(seed), poison);
    poison[0] |= 1u;
   }
   for (int i = 0; i < 32; ++i) {
    outRecovered[i] = em[352 + i];
    outDelta[i] = uint8_t((em[352 + i] ^ expectedDigest[i]) ^ poison[i]);
   }
   break;
  } else {
   for (int i = 0; i < 32; ++i) outDelta[i] = 0x5Au;
   break;
  }
 }
}

MIZZE_CRYPTO_INLINE void VerifyIntegrityRSA(
 const uint8_t *sig384, size_t sigLen, const uint8_t expectedDigest[32],
 uint8_t outRecovered[32], uint8_t outDelta[32], uint64_t armorTaint = 0ULL)
{
 static const uint32_t wbNa[96] = {
  0x8170dbc8u,0x4f772793u,0xc8ffade1u,0x7373924eu,0x3addb6b1u,0x3a1edca9u,
  0xbc2aec53u,0xcb296a03u,0xf497eaf0u,0x4dba0463u,0x27e4ce13u,0x86c6dd10u,
  0xd30719e4u,0x6322deedu,0xc3f7840au,0x0d188f8du,0x0dc857fau,0x09c71396u,
  0x6ace9826u,0xe2f337d5u,0xf4875902u,0x24760c97u,0xe2f171d9u,0xc46dab20u,
  0xd193075du,0x3b867b97u,0xa4cc169bu,0xce6e5876u,0xee97d659u,0xd7c772a1u,
  0x51752d4fu,0x086439f9u,0x705c2b77u,0xa2b6f607u,0x5cdccb58u,0x3fa058c3u,
  0x5ffbf8f2u,0xf65a4b94u,0x18fb1ed9u,0x4ebabdc2u,0xdf71c0d5u,0x8b975617u,
  0x4655212eu,0x2312cb69u,0xae7f52bfu,0xcaed998cu,0xed25903fu,0x4f7d84acu,
  0x18d4fc33u,0xb3072087u,0x8f41cf81u,0x8112497eu,0x55c5a435u,0x2880f194u,
  0x5957b414u,0xbcd02b65u,0x36e1bc44u,0x6aace535u,0xeeabbd75u,0xe4eefcacu,
  0xf72bf63eu,0x7242987eu,0x9197ac9cu,0x216f52edu,0xa55afa2au,0x74cc8913u,
  0x75955191u,0x77cf195bu,0x017488bcu,0x1eda8fecu,0x335877c6u,0x993249c1u,
  0xa80e1c2fu,0x74ebc1b8u,0x90f5591fu,0x9b56aac9u,0xb05b8f53u,0x1badfd89u,
  0x87c37433u,0xfa6b6d0fu,0x8439b9d0u,0x9427e884u,0x1b984fbeu,0x5843939du,
  0x372a9408u,0xcb92b6e8u,0x8db712cbu,0x850be368u,0x8887cb93u,0x7b3ea21fu,
  0x9625f81du,0x264dff3au,0xcfde130fu,0x510715edu,0x087b7f81u,0x4e59b755u
 };
 static const uint32_t wbNb[96] = {
  0x64af195du,0x7084186bu,0x01701ecdu,0x96b4377fu,0xedefefbbu,0x27e1ee7cu,
  0x4b98f952u,0x646eb2f4u,0x0d3bfb94u,0xeedde839u,0x47fc0170u,0x638253a4u,
  0x8002bb43u,0xeb282fd9u,0xab99e304u,0x8d996799u,0xaf925429u,0x1227facau,
  0x99ed80f4u,0xc23d83c9u,0x8f84dda0u,0xa802f0c0u,0x231c9fb8u,0xea46445fu,
  0xcd058f98u,0xcb2d8406u,0x7f730e79u,0x95e5ab97u,0x4f09f78eu,0x82991ee9u,
  0xf1ecb3e4u,0x81ef074du,0x3b319f70u,0x5d0d8fcfu,0x9192a3d0u,0x6724cf55u,
  0x9b644573u,0x460a1202u,0xd6637d32u,0xc4272866u,0xb155165cu,0x3766fdb3u,
  0xe175b3a9u,0x4e17a0e0u,0x1691b69eu,0x85beac2eu,0x6e7f8873u,0x5cc5243eu,
  0x043fe928u,0xe8e1052au,0xeaeb4945u,0x981a06b4u,0x61f905a1u,0xe000a486u,
  0xde78404au,0x6a97a217u,0x364ac7c6u,0x30eeeb81u,0xa25b4031u,0xb1c41806u,
  0xbc279f55u,0xc521f70bu,0xe81f820eu,0x7378dd8bu,0x8b453331u,0x02dbe038u,
  0xbf7c760eu,0x2e820bb5u,0xa594f3dbu,0x669d0d56u,0x1c6dce52u,0x43a03992u,
  0x48805d64u,0xdcfdf1adu,0xa3f589e6u,0x1e1a968eu,0x09a52254u,0x9320f80eu,
  0xf7fb8c50u,0x9ca5a033u,0x4694b94cu,0x93c8d5c6u,0x029146ddu,0xa72d5a02u,
  0x0f930720u,0x7deec135u,0x06ba3b0fu,0x8707dfcfu,0x6925a295u,0x21bc893eu,
  0xef5e711cu,0xbe448b32u,0x54991515u,0x64e18317u,0xbfd49eabu,0x2356e894u
 };
 static const uint32_t wbRa[96] = {
  0xeaae6fc1u,0x1c0d8e42u,0xa67852cdu,0x30bfffcdu,0x51b15ee0u,0x7b612673u,
  0x508770f1u,0x3f689658u,0xddcab19cu,0x1ae7c7f8u,0x9e370d7au,0x1b8f6c9cu,
  0xd04a31e5u,0x60e8b065u,0xb23b4c84u,0xe87eb052u,0xa92406c9u,0xb367cedeu,
  0xad71e63fu,0x72efa338u,0xb3a072b3u,0x839a2e98u,0x779d26b6u,0x4efd2c3eu,
  0x7bf11c2cu,0x5ed25b25u,0x840e69f4u,0x032d94c0u,0xef2282feu,0xfceaa2fau,
  0x331a9834u,0x6e63d532u,0x76182281u,0x4432d716u,0xaf7f612bu,0x5e6d2ce4u,
  0xa8d0504bu,0x8293de94u,0xdd89c35bu,0x9c628742u,0xa091a527u,0x280ff3b6u,
  0xa98a4c1bu,0x8203b3f5u,0xd1a7ec3fu,0x7179e9a6u,0x9db5bd6cu,0x55940178u,
  0xfb41e75eu,0x1073fd50u,0x3e72d6b7u,0xc5d12868u,0x25ef996bu,0x3c79ec5cu,
  0xd5148449u,0x8ea69442u,0x5681abcdu,0xad68dd26u,0xb118cdf3u,0x0de809e6u,
  0xb0595f66u,0xe77abe9bu,0xfa55a246u,0x56b69978u,0x40cc14e4u,0xd7b18cd0u,
  0xe9c4b17bu,0x22ce2c9eu,0x345de4a7u,0xf9b8dbdcu,0x7ba7f243u,0xdc14a34eu,
  0x16af424cu,0x1a3f8607u,0xdaa0466au,0xabae9334u,0x62e81dcdu,0x369b5593u,
  0x4316f646u,0x958a07f1u,0x974fa296u,0xfd237731u,0x56e9792au,0xd44902cfu,
  0x5b54366fu,0x9e556891u,0x32178454u,0x3a4de74fu,0x03c02e48u,0xcc26dff9u,
  0x141fece5u,0x0ce0db77u,0x96078159u,0x51a3dbf1u,0x56300bffu,0xe8ea3939u
 };
 static const uint32_t wbRb[96] = {
  0x98f98612u,0xfa9c1097u,0x5d8dadffu,0xdbabf303u,0x22cb09aeu,0x2a01e3efu,
  0x990e15cbu,0x40ec4f21u,0x413e49fau,0x47354b80u,0x034a1402u,0xef3ea7b3u,
  0xa79a5f8cu,0x34a68c1eu,0xeec0bbc8u,0xd6c0f31au,0xca5ba0ccu,0xa6efab02u,
  0x71f505c1u,0x4833f13du,0xe08fbfd0u,0x8f26cc04u,0xd9ba9748u,0xb485732bu,
  0x4b31db44u,0x4116efdau,0x1473e8b9u,0x06173014u,0x065d7a11u,0xdad867c7u,
  0x3dcf59b5u,0x0ff925a6u,0xc079049fu,0xc3b94204u,0x9ff7f1eau,0x1207c5d0u,
  0x341d7e04u,0x8073cbd6u,0x7e1203fbu,0x08160040u,0x913ac1d4u,0x7c29e825u,
  0xd8c14048u,0xf9098b8au,0x9df62caau,0xb2408d41u,0x22af7b59u,0xb73dc0a0u,
  0xf4f397f5u,0x7aeb8157u,0x2948a179u,0x7b63e364u,0xdec3ce2au,0x3ea6bc13u,
  0xf1fae1a7u,0xd0354e9au,0xc4641f1cu,0x807d12ecu,0x541b31fau,0xc6d68929u,
  0xc3d272e9u,0xd1fcd0ffu,0x8d8d629du,0x4ae28d35u,0xcbea3363u,0x22f5ee4fu,
  0xc0a63421u,0x69d0f28cu,0x92a4b630u,0x96a29ac2u,0xf0060a25u,0x97df920cu,
  0x6d00e01eu,0x585126d8u,0x35179fb0u,0x51f93839u,0x07eb9cd3u,0x7df64c6eu,
  0xf4808795u,0x9faac392u,0xc742486du,0x683e30c3u,0x85a31d96u,0x9bf1b107u,
  0x0c185edeu,0x489d3d8fu,0x682be137u,0x620f517bu,0xd5dc1f3fu,0xc097b968u,
  0x0db650a4u,0x47e5134au,0xd2fe5663u,0x92d94594u,0xa09f2d2fu,0xa1726c33u
 };
 const uint32_t sN = static_cast<uint32_t>(MizzeArmor::ArmorConst64<0x6f2a91d3ULL, 0x494E544E31ULL>::Get());
 const uint32_t sR = static_cast<uint32_t>(MizzeArmor::ArmorConst64<0x91c4e73bULL, 0x494E545232ULL>::Get());
 const uint32_t taint32 = static_cast<uint32_t>(armorTaint ^ (armorTaint >> 32) ^ MizzeArmor::OpaqueZero());
 Limb96 N, R2;
 for (uint32_t i = 0; i < 96; ++i) {
  N.w[i]  = WbDecodeLimb32(wbNa[i], wbNb[i], sN, i, taint32);
  R2.w[i] = WbDecodeLimb32(wbRa[i], wbRb[i], sR, i, taint32);
 }
 const uint32_t n0_inv = static_cast<uint32_t>(MizzeArmor::ArmorConst64<0x6d00a08bULL, 0x494E544E30ULL>::Get()) ^ taint32;
 RSA3072VerifyDelta(sig384, sigLen, expectedDigest, N, R2, n0_inv, outRecovered, outDelta);
}

MIZZE_CRYPTO_INLINE void VerifyLicenseRSA(
 const uint8_t *sig384, size_t sigLen, const uint8_t expectedDigest[32],
 uint8_t outRecovered[32], uint8_t outDelta[32], uint64_t armorTaint = 0ULL)
{
 static const uint32_t wbNa[96] = {
  0x05a94638u,0xb185185cu,0x6450590du,0x98b2e07bu,0x329709ebu,0xb8e7a563u,
  0x5612d7b8u,0xd083db92u,0x9cc7f9c5u,0x8b4811ffu,0x4a0f7033u,0xd4457addu,
  0xce69d09eu,0x70bf56cdu,0xedd34201u,0x454da41du,0x6fe0ec88u,0x4af41747u,
  0x9a0a5e77u,0xabec8d6cu,0xe924ff7bu,0xb930afacu,0x45eeb6e9u,0xbf3518b9u,
  0xb9bf6b2cu,0x03b7d3c0u,0xfed4dd27u,0x997597beu,0xc3a859f0u,0xd9a50f97u,
  0x204cf4bfu,0xe9f96ea5u,0xbbdf430fu,0x5f2a0ed4u,0xfe7c3dc5u,0x0930f384u,
  0xc3ad9bc9u,0x715a925cu,0xcf84f937u,0x765bfbbdu,0xffa90909u,0x4720fe89u,
  0xd5fdd07fu,0xa6fa03f7u,0xc9a60be6u,0x3be079e6u,0x79015a9au,0xfefd1f87u,
  0xedaa44f2u,0xdf04269cu,0x9c504098u,0xf8c3e2d2u,0x93ef5228u,0x59457882u,
  0x5965cbf9u,0xae50e0f3u,0x632727e0u,0x5caa51e6u,0xcc5b18c5u,0x151c0080u,
  0xebaee126u,0xc3bdc300u,0x7c0d8830u,0xab04dc3cu,0x62291803u,0xb3839888u,
  0x3aad6928u,0x06c31642u,0x12686409u,0x450e3d28u,0x5466e261u,0x14f3246eu,
  0xb0a95a61u,0x4069a4dbu,0xbef88288u,0x86c4bc3eu,0x9ae998deu,0x26dd4b6bu,
  0xc26b024du,0x83b91fafu,0x8d2d807du,0x6a9b8189u,0x3b7e4e1au,0x7961652du,
  0x9fb38ccfu,0x14958a1fu,0xb5f9e4d3u,0x9bede069u,0x586cd73du,0x4603b608u,
  0x2453f3dbu,0x1725f195u,0xe4eedaa7u,0x46bd4970u,0x85fb6132u,0xec3472e2u
 };
 static const uint32_t wbNb[96] = {
  0x95b8b084u,0x571f5397u,0xb65bff98u,0x35b30f77u,0x65d288c9u,0x16e0c139u,
  0x745478edu,0xf94e2f8cu,0xb2797fbfu,0xa743dd9du,0x323ea540u,0x434dc97bu,
  0xad09e670u,0x31cf594au,0x6bbd0072u,0x6c28817au,0xc8cfecfau,0xf610100cu,
  0x6c8f0d22u,0x114decd9u,0x68061a51u,0x5ef2b38bu,0x1d5ff1e0u,0x92610301u,
  0x64bcd002u,0xdd78e994u,0x5e149306u,0xe3003622u,0x249e69dau,0x7aa71364u,
  0xac0f640eu,0x992d75c2u,0xf43979abu,0x7cc698b9u,0x6da68b20u,0xdf7d6194u,
  0x01f33c5bu,0xc1115aacu,0x3487ea4au,0x2d71ac27u,0x4b7e9eaeu,0xef471d6eu,
  0x81ea12b3u,0xf21f4c99u,0x2f07bc0fu,0x77fc2acfu,0xa542fb3fu,0x267b8023u,
  0xca59e159u,0x2585edefu,0x7e32f0f2u,0x36e63b2cu,0xa55e23a6u,0x43094a2fu,
  0xed0178dbu,0x683eba8bu,0x86d1a091u,0x2d015abfu,0xfbba02b0u,0x057cac91u,
  0xeef0cc29u,0x6ba0fce5u,0x63d701e6u,0xccf7c8c1u,0x0f7ed0c4u,0x403fe777u,
  0xdf693450u,0x61fee963u,0xbf16953cu,0xf63bf411u,0xc591c0ffu,0x2f772ee6u,
  0xcc63b2cau,0x1f9988e7u,0xd6355681u,0xd2bf18dau,0x54aeaf6au,0x1b855ed4u,
  0x43869dcbu,0x6c8dd549u,0xe4c5c2dcu,0x2123cb10u,0x21873b29u,0x8f704845u,
  0xa77bdf9bu,0x0b01d492u,0x57029392u,0xdd7e27b0u,0xd91c93feu,0x27fb4d69u,
  0x5418c8b6u,0x1b25f583u,0xfed3c8a9u,0xeacba28eu,0xd3736324u,0xb66e280cu
 };
 static const uint32_t wbRa[96] = {
  0xde8d8dc3u,0x7b9c5908u,0xe7dbc50cu,0xd67829fcu,0xe2743af0u,0x5cb3b64cu,
  0x198e1bf2u,0x2abc1a86u,0x8c199b13u,0xb75007b0u,0x46561ea4u,0xc21bdc83u,
  0xb2cbc7a6u,0x3a4ad28bu,0x776aaecdu,0x3592afd6u,0x5847b9c1u,0x4ba9487bu,
  0xf6bb6372u,0x36d2f832u,0x451262a3u,0xee7bb58eu,0xffd451ddu,0x32e5e423u,
  0xe2f7db67u,0xf916e5d1u,0x8f8d45b4u,0x5995b57cu,0xf614b79eu,0x892a76cau,
  0xfe0f1166u,0xf7bb18dfu,0xd5fd7572u,0x7957539du,0x56894dbeu,0x7dcbe20du,
  0x16faddbdu,0x49d8c918u,0x65da8281u,0x863fca4fu,0x935bfb75u,0x3bd6db56u,
  0xfd74c970u,0xfb6e1a25u,0x39673c19u,0x87cea968u,0x813a0beeu,0xa1630383u,
  0x90ef0c44u,0x52175ef5u,0x5f980febu,0x583ea921u,0xef0e83b4u,0xb673fb6cu,
  0xec269a3du,0x0e214453u,0x0f91c9c7u,0x42aa0a83u,0x8ee85680u,0x9edf2ab9u,
  0x9ec89fa7u,0xd0a621b7u,0x337f3924u,0xdb4f16c6u,0xdc260babu,0xbc0551d1u,
  0x7af44599u,0xf77ab85fu,0x5a4d6139u,0x37f33e5eu,0x2fc3d2f6u,0xc9733dabu,
  0x29e4b8ceu,0x0df57852u,0xa7bbe2bdu,0x8b3df0c9u,0xad01122fu,0x5e788f9eu,
  0x611fb09du,0xeef79dc1u,0x52afb184u,0x4a42e064u,0x2834711fu,0xfd08ee10u,
  0xfea6aaeeu,0x581dce4eu,0x8ce54ab5u,0x133193d3u,0x52751f8cu,0x3d432723u,
  0x57a6ceb8u,0x0f1299f3u,0x05acf34fu,0x8e1e0869u,0x01e640b3u,0x2eafb413u
 };
 static const uint32_t wbRb[96] = {
  0x4f4ec2d5u,0x139bb1b5u,0x306e5e6au,0x8720118cu,0xb7d21c27u,0x99eb9cadu,
  0x4ab859e5u,0x0838fff9u,0x5f92e072u,0x0ded78d4u,0xa44ee957u,0x3595ff8eu,
  0x59f90ef9u,0xebf25fa1u,0x8dacc75bu,0x77a78977u,0x097253c1u,0x5b20cd2du,
  0xbe215319u,0x16e93ba8u,0xce6e6d3du,0xc0bea4adu,0x3e3efc75u,0x686bee79u,
  0x5fed4658u,0xa5e251eau,0xa2227c95u,0xa02c9121u,0xa7858662u,0x60ac2fa8u,
  0x8b9ae85eu,0x382cbfe0u,0xa95e1cb7u,0xae15bc89u,0x0bae0a67u,0x6d78ddc2u,
  0xfce842b7u,0x204b18e9u,0x051af414u,0x555b6f0du,0x9d9c43eeu,0xd9666067u,
  0x1cdfa305u,0xf4b23d44u,0xd2e7dc71u,0xf548fffbu,0x8458d7dfu,0x9d1faff9u,
  0x6abc27cfu,0x5a540ff0u,0x605691dcu,0xc1eed2f5u,0x1e7e2d4fu,0xa9ba1a3eu,
  0xf8b2e116u,0xa22ed47cu,0x62db3fefu,0x9d53d830u,0x68fcbd22u,0x3796280au,
  0xf49b1042u,0x2ff86fc2u,0x6fa73502u,0xf8cd5f5au,0x46c604f2u,0x629ab2dbu,
  0xae916373u,0xa4f0b4bcu,0xea2f2cabu,0x6cbfbf3bu,0xc1f396cbu,0x48ef82bcu,
  0x0987f72bu,0x00d1a2a8u,0xef8477a6u,0xec81a919u,0xd30d4c29u,0xd4cf4172u,
  0x2e2df237u,0x51698cf0u,0x286878ddu,0x6470f06au,0x0e175b54u,0xee9c6d4bu,
  0x14bf9c12u,0x725f1ea5u,0x789ac387u,0x0e7d6e7au,0x73a5d6d0u,0x20806b8du,
  0x23d4b107u,0xaae2c518u,0x3d877db5u,0x2355193cu,0xa07fd52cu,0x3638e037u
 };
 const uint32_t sN = static_cast<uint32_t>(MizzeArmor::ArmorConst64<0xb84e2197ULL, 0x4C49434E31ULL>::Get());
 const uint32_t sR = static_cast<uint32_t>(MizzeArmor::ArmorConst64<0x3d7a5c8fULL, 0x4C49435232ULL>::Get());
 const uint32_t taint32 = static_cast<uint32_t>(armorTaint ^ (armorTaint >> 32) ^ MizzeArmor::OpaqueZero());
 Limb96 N, R2;
 for (uint32_t i = 0; i < 96; ++i) {
  N.w[i]  = WbDecodeLimb32(wbNa[i], wbNb[i], sN, i, taint32);
  R2.w[i] = WbDecodeLimb32(wbRa[i], wbRb[i], sR, i, taint32);
 }
 const uint32_t n0_inv = static_cast<uint32_t>(MizzeArmor::ArmorConst64<0x8df5e8c7ULL, 0x4C49434E30ULL>::Get()) ^ taint32;
 RSA3072VerifyDelta(sig384, sigLen, expectedDigest, N, R2, n0_inv, outRecovered, outDelta);
}

} // namespace MizzeCrypto
