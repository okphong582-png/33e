#pragma once
#include "MizzeCanonicalBytes.h"
#include "MizzeMachOName.h"
inline uint32_t MizzeReadLE32(const unsigned char *p){return (uint32_t)p[0]|((uint32_t)p[1]<<8)|((uint32_t)p[2]<<16)|((uint32_t)p[3]<<24);}
inline bool MizzePushRange(MizzeCanonicalRange *r,size_t capacity,size_t &count,uint64_t offset,uint64_t length){
 if(count>=capacity)return false;r[count++]={offset,length};return true;
}
inline bool MizzePushNameRange(const unsigned char *file,size_t field,MizzeCanonicalRange *r,size_t capacity,size_t &count){
 size_t offset=0,length=0;if(!MizzeMachONamePadding((const char *)file+field,offset,length))return true;
 return MizzePushRange(r,capacity,count,field+offset,length);
}
// Shared by the iOS verifier and the executable host test. No Foundation
// objects, no hash implementation, and no changes to the signed mask policy.
inline bool MizzeCanonicalLoadCommands(const unsigned char *file,size_t fileSize,
 unsigned char *output,size_t outputCapacity,size_t &outputSize,
 MizzeCanonicalRange *ranges,size_t rangeCapacity,size_t &rangeCount){
 outputSize=rangeCount=0;
 if(!file||!output||!ranges||fileSize<32||rangeCapacity>128||MizzeReadLE32(file)!=0xfeedfacfu)return false;
 uint32_t count=MizzeReadLE32(file+16),size=MizzeReadLE32(file+20);
 if(count>512||size>1024*1024||size>fileSize-32||size>outputCapacity)return false;
 size_t cursor=32,end=32+size;
 if(!MizzePushRange(ranges,rangeCapacity,rangeCount,24,4))return false;
 for(uint32_t i=0;i<count;i++){
  if(cursor>end||end-cursor<8)return false;
  uint32_t command=MizzeReadLE32(file+cursor),length=MizzeReadLE32(file+cursor+4);
  if(length<8||length>end-cursor)return false;
  if(command==0x19){
   if(length<72)return false;uint32_t sections=MizzeReadLE32(file+cursor+64);
   if(sections>(length-72)/80)return false;
   if(!MizzePushNameRange(file,cursor+8,ranges,rangeCapacity,rangeCount))return false;
   if(std::memcmp(file+cursor+8,"__LINKEDIT",10)==0&&file[cursor+18]==0){
    if(!MizzePushRange(ranges,rangeCapacity,rangeCount,cursor+32,8)||!MizzePushRange(ranges,rangeCapacity,rangeCount,cursor+48,8))return false;
   }
   for(uint32_t j=0;j<sections;j++){
    size_t field=cursor+72+(size_t)j*80;
    if(!MizzePushNameRange(file,field,ranges,rangeCapacity,rangeCount)||!MizzePushNameRange(file,field+16,ranges,rangeCapacity,rangeCount))return false;
   }
  }else if(command==0x1b){
   if(length!=24||!MizzePushRange(ranges,rangeCapacity,rangeCount,cursor+8,16))return false;
  }else if(command==0x1d){
   if(length!=16||!MizzePushRange(ranges,rangeCapacity,rangeCount,cursor+8,8))return false;
  }
  cursor+=length;
 }
 for(size_t i=1;i<rangeCount;i++){
  auto value=ranges[i];size_t j=i;
  while(j&&ranges[j-1].offset>value.offset){ranges[j]=ranges[j-1];--j;}ranges[j]=value;
 }
 MizzeCanonicalRange relative[128];size_t n=0;
 for(size_t i=0;i<rangeCount;i++)if(ranges[i].offset>=32)relative[n++]={ranges[i].offset-32,ranges[i].length};
 std::memcpy(output,file+32,size);
 if(!MizzeCanonicalize(output,size,relative,n))return false;
 for(size_t i=0;i<n;i++)for(size_t j=0;j<relative[i].length;j++)if(output[relative[i].offset+j]!=0)return false;
 outputSize=size;return true;
}
