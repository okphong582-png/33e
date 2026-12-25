#pragma once
#include <cstddef>
// Mach-O segment/section names are fixed-width C names. Preserve every byte
// through the first NUL, and ignore only the unused tail after that terminator.
// A full 16-byte name without a NUL has no ignored tail.
inline bool MizzeMachONamePadding(const char *name,size_t &offset,size_t &length){
 offset=length=0;if(!name)return false;
 for(size_t i=0;i<16;i++)if(name[i]=='\0'){
  offset=i+1;length=16-offset;return length!=0;
 }
 return false;
}
