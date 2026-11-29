#include "../sources/MizzeDirectLeasePolicy.h"
#include "../sources/MizzeStartPolicy.h"
#include "../sources/MizzeLeaseAccess.h"
#include <cassert>
#include <cstdio>
#include <limits>
using MizzeDirectLeasePolicy::Remaining;
int main(){
 const double base=1000000,expiry=base+60000;
 // Eight seconds of record/binding work precede a fresh session read taking .5s.
 // They affect key expiry, not the age of the freshly issued session.
 assert(Remaining(base+8000,base+8000,expiry,base,8.5,.5)==11.5);
 assert(Remaining(base+8000,base+8000,base+9000,base,8.5,.5)==.5);
 assert(Remaining(base+8000,base+8000,base+8500,base,8.5,.5)==0);
 assert(Remaining(base+12000,base,expiry,base,11,.1)==0);
 assert(Remaining(base,base+2001,expiry,base,0,0)==0);
 assert(Remaining(base,base,expiry,base,12,0)==0);
 assert(Remaining(base,base,expiry,base,0,12)==0);
 const double bad[]={-1,std::numeric_limits<double>::infinity(),std::numeric_limits<double>::quiet_NaN()};
 for(double value:bad){assert(Remaining(base,base,expiry,base,value,0)==0);assert(Remaining(base,base,expiry,base,0,value)==0);}
 // A one-frame ready signal cannot open the game; readiness must stay stable.
 MizzeStartPolicy::ReadyGate gate;assert(!gate.Sample(false,0));assert(!gate.Sample(true,.1));
 assert(!gate.Sample(false,.2));assert(!gate.Sample(true,.3));assert(!gate.Sample(true,1.2));assert(gate.Sample(true,1.31));
 assert(!gate.Sample(false,1.4));assert(!gate.Sample(true,1.5));assert(!gate.Sample(true,.5));
 // Waiting for renewal never supplies an expired capability or new privilege.
 assert(MizzeStartPolicy::RetryWithoutAccess(true,false,true,false));
 assert(MizzeStartPolicy::RetryWithoutAccess(false,true,true,false));
 assert(!MizzeStartPolicy::RetryWithoutAccess(false,false,true,false));
 assert(!MizzeStartPolicy::RetryWithoutAccess(true,true,false,true));
 MizzeLeaseAccess access{};access.epoch=1;access.sessionTag=2;access.integrityBuildTag=3;access.features=MizzeMenu;access.deadline=112;access.unityUUID[0]=1;
 assert(MizzeAccessValid(access,MizzeMenu,100));assert(!MizzeAccessValid(access,MizzeMenu,112));assert(!MizzeAccessValid(access,MizzeKernel,100));
 puts("PASS: delayed renewal, exact expiry, malformed times, stable readiness and fail-closed recovery.");
}
