#pragma once
namespace MizzeSpawnPolicy {
inline bool NeedsPersonaFix(int major,int minor,unsigned uid){
 return uid!=0&&(major>17||(major==17&&minor>=6));
}
// A suspended child cannot run app code until the authorized jailbreak service
// finishes assigning credentials. Failure always discards that child.
template<class Fix,class Resume,class Abort>
inline int FinishSuspended(int pid,Fix fix,Resume resume,Abort abort){
 if(pid<=1)return 22;
 int result=fix(pid);
 if(result){abort(pid);return result;}
 result=resume(pid);
 if(result)abort(pid);
 return result;
}
}
