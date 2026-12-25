#pragma once
#include <cstdint>
namespace VMLeafRegion {
struct Region { uint64_t start=0,size=0;unsigned depth=0;bool submap=false;int current=0,maximum=0; };
// Query the same address at increasing nesting depths, never the next region.
template<class Query> bool Find(uint64_t address,uint64_t bytes,Region &leaf,Query query) {
 if(!bytes||bytes-1>UINT64_MAX-address)return false;
 unsigned depth=0;
 for(unsigned attempt=0;attempt<32;++attempt){
  Region r{};r.depth=depth;
  if(!query(address,depth,r)||r.start>address||address-r.start>=r.size||bytes>r.size-(address-r.start))return false;
  if(!r.submap){leaf=r;return true;}
  if(r.depth<depth||r.depth>=31)return false;
  depth=r.depth+1;
 }
 return false;
}
}
