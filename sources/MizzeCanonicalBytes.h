#pragma once
#include <cstddef>
#include <cstdint>
#include <cstring>
struct MizzeCanonicalRange { uint64_t offset,length; };
// The ranges must already match the RSA-signed layout. Validate all bounds
// before changing any bytes; this routine never chooses additional exclusions.
inline bool MizzeCanonicalize(unsigned char *bytes,size_t size,const MizzeCanonicalRange *ranges,size_t count){
 if(!bytes||!ranges||!count||count>128)return false;
 uint64_t cursor=0;
 for(size_t i=0;i<count;i++){
  const auto &r=ranges[i];
  if(r.offset<cursor||!r.length||r.length>32||r.offset>size||r.length>size-r.offset)return false;
  cursor=r.offset+r.length;
 }
 for(size_t i=0;i<count;i++)std::memset(bytes+(size_t)ranges[i].offset,0,(size_t)ranges[i].length);
 return true;
}
