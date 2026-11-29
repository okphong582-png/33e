#include "../sources/MizzeHUDWindowPolicy.h"
#include <cassert>
#include <cstdio>
using MizzeHUDWindowPolicy::Host;
int main(){
 Host host;unsigned registrations=0;bool reachedReady=false;
 // Polling for thirty seconds must leave one stable context registered once.
 for(unsigned tick=0;tick<200;++tick){double t=tick*.15;host.Observe(11,t);
  if(host.NeedsRegistration()){++registrations;host.DidRegister();}
  const bool authorized=tick>=5;const bool ready=host.Ready(authorized,true,t);
  if(!authorized)assert(!ready);if(tick>=5){assert(ready);reachedReady=true;}
 }
 assert(reachedReady&&registrations==1);
 // A compositor context change must re-register, then stabilize before display.
 host.Observe(12,31);assert(host.NeedsRegistration());assert(!host.Ready(true,true,31));
 host.DidRegister();assert(!host.Ready(true,true,31.1));assert(host.Ready(true,true,31.5));
 assert(!host.Ready(false,true,31.5));assert(!host.Ready(true,false,31.5));
 host.Observe(0,32);assert(!host.NeedsRegistration());assert(!host.Ready(true,true,33));
 host.Reset();host.Observe(12,34);assert(host.NeedsRegistration());host.DidRegister();assert(!host.Ready(true,true,34.1));assert(host.Ready(true,true,34.5));
 puts("PASS: 200 stable polls register once; new/zero contexts, explicit restart, missing content and failed authorization cannot flash a ready window.");
}
