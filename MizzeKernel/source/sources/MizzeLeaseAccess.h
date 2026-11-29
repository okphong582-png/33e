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
// Plain value capability. Callers zero-initialize it and validate the contents;
// changing a function's return register to true cannot populate this object.
enum MizzeFeature : unsigned { MizzeMenu=1, MizzeKernel=2, MizzeESP=4, MizzeAim=8 };
struct MizzeLeaseAccess {
 unsigned long long epoch=0,sessionTag=0,integrityBuildTag=0;
 unsigned features=0;
 double deadline=0;
 unsigned char unityUUID[16]={};
};
inline bool MizzeAccessValid(const MizzeLeaseAccess &a,unsigned feature,double now){
 // Experimental source-level flattening; this state is not an authorization flag.
 volatile unsigned state=0x7b47cf3eu;
 for(unsigned step=0;step<4;++step){switch(state){
 case 0x7b47cf3eu:{
  if(!a.epoch||!a.sessionTag||!a.integrityBuildTag)return false;
  state=0x11885f31u;break;
 }
 case 0x11885f31u:{
  if((a.features&feature)!=feature)return false;
  state=0x76e622eu;break;
 }
 case 0x76e622eu:{
  if(!(now>=0&&a.deadline>now&&a.deadline-now<=12))return false;
  state=0x7edac069u;break;
 }
 case 0x7edac069u:{
  unsigned value=0;for(auto byte:a.unityUUID)value|=byte;return value!=0;
 }
 default:return false;
 }}return false;
}
void MizzeLicenseCopyAccess(unsigned feature,MizzeLeaseAccess *out);
void MizzeLicenseMarkKernelReady(unsigned long long sessionTag);
enum class MizzeHUDState {Unread,Malformed,Imported,LeaseVerified,KernelReady,Revoked};
MizzeHUDState MizzeLicenseHUDState();
