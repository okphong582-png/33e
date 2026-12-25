#include "../esp/Core/SilentAimNativePolicy.h"
#include <cassert>
#include <cstdint>
#include <cstring>
#include <cstdio>
int main(){
 // FFVN weapon+0x80 is declared as DGHJEPHMGPO. A sibling of the
 // MDPBNKPCGNG firearm class still belongs to that declared hierarchy.
 const uint64_t base=0x1000, firearm=0x2000, sibling=0x3000, other=0x4000;
 auto read=[&](uint64_t a,uint64_t&v){
   if(a==firearm+0x58||a==sibling+0x58){v=base;return true;}
   if(a==base+0x58||a==other+0x58){v=0;return true;}
   return false;
 };
 auto text=[&](uint64_t a,const char*s){
   const char *actual=a==base+0x10?"DGHJEPHMGPO":
     a==firearm+0x10?"MDPBNKPCGNG":a==sibling+0x10?"NIPIBLMPCNN":
     a==other+0x10?"Unrelated":
     (a==base+0x18||a==firearm+0x18||a==sibling+0x18)?"COW.GamePlay":"";
   return std::strcmp(actual,s)==0;
 };
 assert(SilentAimNative::Derives(firearm,"DGHJEPHMGPO",read,text));
 assert(SilentAimNative::Derives(sibling,"DGHJEPHMGPO",read,text));
 assert(!SilentAimNative::Derives(sibling,"MDPBNKPCGNG",read,text));
 assert(!SilentAimNative::Derives(other,"DGHJEPHMGPO",read,text));
 auto cycle=[&](uint64_t a,uint64_t&v){v=sibling;return true;};
 auto noText=[](uint64_t,const char*){return false;};
 assert(!SilentAimNative::Derives(sibling,"DGHJEPHMGPO",cycle,noText));
 puts("PASS: FFVN declared handler hierarchy accepts sibling classes; rejects unrelated classes and cycles");
}
