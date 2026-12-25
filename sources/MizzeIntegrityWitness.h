#pragma once
#include <cstdint>
#include <cstring>
#include "MizzeArmor.h"
#if defined(__APPLE__)
#include <mach-o/ldsyms.h>
#endif

#if defined(_MSC_VER)
#define MIZZE_WITNESS_INLINE __forceinline
#else
#define MIZZE_WITNESS_INLINE __attribute__((always_inline)) inline
#endif

// Per-process ASLR-anchored + MBA-Feistel dynamic witness tag: never stores a
// static magic literal in binary or live witness structs.
MIZZE_ARMOR_INLINE uint64_t MizzeWitnessDomainAnchor(unsigned long long buildTag, double checkedAt) {
 uint64_t tBits = 0;
 std::memcpy(&tBits, &checkedAt, sizeof(tBits));
#if defined(__APPLE__)
 const uint64_t codeAddr = reinterpret_cast<uint64_t>(&_mh_execute_header);
#else
 const uint64_t codeAddr = 0x100000000ULL;
#endif
 const uint64_t salt = MizzeArmor::ArmorConst64<0x6D7A5F7769745F35ULL, 0x5749544E45535331ULL>::Get();
 const uint64_t seed = MizzeArmor::XorMBA(
     MizzeArmor::AddMBA(static_cast<uint64_t>(buildTag), codeAddr),
     MizzeArmor::Rol64(tBits, 17));
 return MizzeArmor::RuntimeTransform(seed, salt ^ static_cast<uint64_t>(buildTag));
}

struct MizzeIntegrityWitness {
 unsigned long long buildTag=0;
 uint64_t runtimeMagic=0;
 double checkedAt=0,expiresAt=0;
 unsigned char expected[32]={},file[32]={},memory[32]={};
};

MIZZE_WITNESS_INLINE bool MizzeWitnessValid(const MizzeIntegrityWitness &w,double now){
 if(!w.buildTag)return false;
 if(!(now>=w.checkedAt&&now<w.expiresAt&&w.expiresAt-w.checkedAt<=3.5))return false;
 const uint64_t expectedTag = MizzeWitnessDomainAnchor(w.buildTag, w.checkedAt);
 if((w.runtimeMagic ^ expectedTag) != 0ULL)return false;
 unsigned value=0;for(auto b:w.expected)value|=b;if(!value)return false;
 return std::memcmp(w.expected,w.file,32)==0&&std::memcmp(w.expected,w.memory,32)==0;
}

MIZZE_WITNESS_INLINE uint64_t MizzeWitnessDelta(const MizzeIntegrityWitness &w,double now){
 const uint64_t expectedTag = w.buildTag ? MizzeWitnessDomainAnchor(w.buildTag, w.checkedAt) : 0ULL;
 if(!MizzeWitnessValid(w,now))return (w.runtimeMagic^expectedTag)|0x494E54474641494CULL;
 return w.runtimeMagic^expectedTag;
}

void MizzeIntegrityCopyWitness(MizzeIntegrityWitness *out);
uint64_t MizzeIntegrityRuntimeDelta(void);
