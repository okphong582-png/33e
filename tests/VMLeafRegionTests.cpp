#include "../esp/Core/VMLeafRegion.h"
#include <cassert>
#include <cstdio>
using namespace VMLeafRegion;
int main(){
 Region leaf{};unsigned calls=0;
 assert(Find(0x2400,8,leaf,[&](uint64_t a,unsigned d,Region &r){++calls;assert(a==0x2400);r={0x2000,0x2000,d,d<2,5,5};return true;}));assert(calls==3&&leaf.depth==2);
 assert(Find(0x2000,0x4000,leaf,[](auto,unsigned d,Region&r){r={0x2000,0x4000,d,false,5,5};return true;}));
 assert(!Find(0x2400,8,leaf,[](auto,unsigned d,Region&r){r={0x2500,0x1000,d,false,5,5};return true;}));
 assert(!Find(0x2400,0x2000,leaf,[](auto,unsigned d,Region&r){r={0x2000,0x1000,d,false,5,5};return true;}));
 calls=0;assert(!Find(0x2400,8,leaf,[&](auto,unsigned d,Region&r){++calls;r={0x2000,0x4000,d,true,5,5};return true;}));assert(calls==32);
 assert(!Find(UINT64_MAX,2,leaf,[](auto,auto,auto&){assert(false);return true;}));
 assert(!Find(0x2400,8,leaf,[](auto,auto,auto&){return false;}));
 puts("PASS: nested and direct regions, permissions, gaps, range bounds, depth limit, query failure and overflow");
}
