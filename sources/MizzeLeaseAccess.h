#pragma once
#if defined(__APPLE__)
#include <mach/mach_time.h>
// Unlike a wall clock, this cannot be moved by the user's date setting.
// Unlike mach_absolute_time, it also includes time spent asleep.
inline double MizzeLeaseNow(){
 static const double scale=[](){mach_timebase_info_data_t t{};mach_timebase_info(&t);return (double)t.numer/(double)t.denom/1000000000.0;}();
 return (double)mach_continuous_time()*scale;
}
#endif
#include <cstdint>
#if defined(_MSC_VER)
#define MIZZE_LEASE_INLINE __forceinline
#else
#define MIZZE_LEASE_INLINE __attribute__((always_inline)) inline
#endif

// Plain value capability. Callers zero-initialize it and validate the contents;
// changing a function's return register to true cannot populate this object.
enum MizzeFeature : unsigned { MizzeMenu=1, MizzeKernel=2, MizzeESP=4, MizzeAim=8 };
struct MizzeLeaseAccess {
 unsigned long long epoch=0,sessionTag=0,integrityBuildTag=0;
 uint64_t proofDelta=0;
 unsigned features=0;
 double deadline=0;
 unsigned char unityUUID[16]={};
};
MIZZE_LEASE_INLINE bool MizzeAccessValid(const MizzeLeaseAccess &a,unsigned feature,double now){
 if(!a.epoch||!a.sessionTag||!a.integrityBuildTag||a.proofDelta!=0)return false;
 if((a.features&feature)!=feature)return false;
 if(!(now>=0&&a.deadline>now&&a.deadline-now<=12))return false;
 unsigned value=0;for(auto byte:a.unityUUID)value|=byte;return value!=0;
}
void MizzeLicenseCopyAccess(unsigned feature,MizzeLeaseAccess *out);
uint64_t MizzeLicenseRuntimeDelta(void);
void MizzeLicenseMarkKernelReady(unsigned long long sessionTag);
enum class MizzeHUDState {Unread,Malformed,Imported,LeaseVerified,KernelReady,Revoked};
MizzeHUDState MizzeLicenseHUDState();
