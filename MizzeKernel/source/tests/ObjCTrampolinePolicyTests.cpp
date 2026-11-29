#include "../sources/MizzeObjCTrampolinePolicy.h"
#include <cassert>
#include <cstdio>
#include <initializer_list>
using MizzeObjCTrampolinePolicy::FileEligible;
int main(){
 const char *system="/usr/lib/libobjc-trampolines.dylib";
 const char *cryptex="/private/preboot/Cryptexes/OS/usr/lib/libobjc-trampolines.dylib";
 assert(FileEligible(system,system,true,true,false));
 assert(FileEligible(cryptex,cryptex,true,true,false));
 for(const char *foreign:{"/tmp/libobjc-trampolines.dylib","/var/mobile/Test.app/Frameworks/libobjc-trampolines.dylib","/usr/lib/libobjc-trampolines.dylib.evil","/usr/lib/libforeign.dylib","libobjc-trampolines.dylib",""})
  assert(!FileEligible(foreign,system,true,true,false));
 assert(!FileEligible(nullptr,system,true,true,false));
 assert(!FileEligible(system,nullptr,true,true,false));
 assert(!FileEligible(system,system,false,true,false));
 assert(!FileEligible(system,system,true,false,false));
 assert(!FileEligible(system,system,true,true,true));
 puts("PASS: exact system and Cryptex file identity; foreign copies, suffix tricks, non-files, wrong owner and writable files rejected.");
}
