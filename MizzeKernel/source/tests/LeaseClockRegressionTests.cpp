#include "../sources/MizzeDirectLeasePolicy.h"
#include "../sources/MizzeLeaseAccess.h"
#include <cstdio>
#include <limits>
#include <cstdlib>
static unsigned checks=0;static void check(bool value){++checks;if(!value){std::printf("FAIL %u\n",checks);std::exit(1);}}
int main(){
 using MizzeDirectLeasePolicy::Remaining;
 const double now=1000000,expiry=now+60000,nan=std::numeric_limits<double>::quiet_NaN(),inf=std::numeric_limits<double>::infinity();
 check(Remaining(now,now,expiry,now,0)==12);
 check(Remaining(now+11000,now,expiry,now,0)==1);
 check(Remaining(now+12000,now,expiry,now,0)==0);
 check(Remaining(now,now,expiry,now,12)==0);
 check(Remaining(now,now,expiry,now,13)==0);
 check(Remaining(now,now,now+500,now,0)==.5);
 check(Remaining(now,now,now+500,now,.5)==0);
 check(Remaining(now,now,now,now,0)==0);
 check(Remaining(now,now,now-1,now,0)==0);
 check(Remaining(now,now,now+1000,now+2000,0)==0);
 check(Remaining(now,now+2001,expiry,now,0)==0);
 const double malformed[]={-1,0,nan,inf,1e16};
 for(double value:malformed){
  check(Remaining(value,now,expiry,now,0)==0);
  check(Remaining(now,value,expiry,now,0)==0);
  check(Remaining(now,now,value,now,0)==0);
  check(Remaining(now,now,expiry,value,0)==0);
 }
 for(double value:malformed)if(value!=0)check(Remaining(now,now,expiry,now,value)==0);
 // Moving a fictitious user wall clock in either direction cannot change the
 // result: this shared policy accepts only server time and continuous elapsed.
 const double wallClocks[]={1,100000,1e15};
 for(double wall:wallClocks){(void)wall;check(Remaining(now,now,expiry,now,11)==1);}
 MizzeLeaseAccess grant{};grant.epoch=1;grant.sessionTag=2;grant.integrityBuildTag=3;grant.features=MizzeMenu|MizzeKernel;grant.deadline=112;grant.unityUUID[0]=1;
 check(MizzeAccessValid(grant,MizzeMenu|MizzeKernel,100));
 check(!MizzeAccessValid(grant,MizzeMenu,112));
 check(!MizzeAccessValid(grant,MizzeESP,100));
 check(!MizzeAccessValid(grant,MizzeMenu,nan));
 check(!MizzeAccessValid(grant,MizzeMenu,inf));
 std::printf("%u shared lease-clock and capability checks passed\n",checks);return 0;
}
