#include "../sources/MizzeHUDModeHandoff.h"
#include <cassert>
#include <cstdio>
#include <initializer_list>
int main(){
 using namespace MizzeHUDModeHandoff;
 for(bool parent:{false,true})for(bool rootPrevious:{false,true}){
  bool child=rootPrevious,requested=!parent;assert(Parse(Token(parent),requested));
  bool migrated=false;
  Apply(requested,[&]{child=false;migrated=true;},[&](bool value){assert(migrated);child=value;});
  assert(child==parent);
 }
 for(Mode m:{Mode::Off,Mode::Head,Mode::Neck,Mode::Silent}){
  Mode parsed=Mode::Off;assert(ParseMode(ModeToken(m),parsed));assert(parsed==m);
  Mode out=Mode::Off;bool migrated=false;
  ApplyMode(parsed,[&]{migrated=true;},[&](Mode value){assert(migrated);out=value;});
  assert(out==m);
 }
 bool unchanged=true;for(const char *bad:{"", "1", "Silent", "silent-on-more"}){assert(!Parse(bad,unchanged));assert(unchanged);}
 assert(!Parse(nullptr,unchanged));assert(unchanged);
 Mode badMode=Mode::Head;assert(!ParseMode("head-off",badMode));assert(badMode==Mode::Head);
 puts("PASS: parent on/off/head/neck overrides separate child defaults after migrations; malformed flags rejected");
}
