#include "../sources/MizzeSpawnPolicy.h"
#include <cassert>
#include <cstdio>
using namespace MizzeSpawnPolicy;
int main(){
 assert(!NeedsPersonaFix(15,8,501));assert(!NeedsPersonaFix(17,5,501));
 assert(NeedsPersonaFix(17,6,501));assert(NeedsPersonaFix(18,6,501));assert(NeedsPersonaFix(26,0,501));
 assert(!NeedsPersonaFix(18,6,0));
 int events[4]={},n=0;
 auto fix=[&](int p){assert(p==123);events[n++]=1;return 0;};
 auto resume=[&](int p){assert(p==123);events[n++]=2;return 0;};
 auto abort=[&](int p){assert(p==123);events[n++]=3;};
 assert(FinishSuspended(123,fix,resume,abort)==0);assert(n==2&&events[0]==1&&events[1]==2);
 n=0;assert(FinishSuspended(123,[&](int){events[n++]=1;return 77;},resume,abort)==77);
 assert(n==2&&events[0]==1&&events[1]==3);
 n=0;assert(FinishSuspended(123,fix,[&](int){events[n++]=2;return 1;},abort)==1);
 assert(n==3&&events[2]==3);
 n=0;assert(FinishSuspended(0,fix,resume,abort)==22&&n==0);
 puts("PASS iOS version/root boundary; suspended child fix-before-resume; cleanup on both failures; invalid PID rejected");
}
