#pragma once
#include <cstdint>
#include <cstddef>
#include <cstring>
#include <string>
#include <vector>
#include <utility>
namespace MizzeKernelDependencies {
struct Commands {std::vector<std::string> imports,rpaths;};
inline uint32_t LE32(const unsigned char *p){return uint32_t(p[0])|(uint32_t(p[1])<<8)|(uint32_t(p[2])<<16)|(uint32_t(p[3])<<24);}
inline uint32_t BE32(const unsigned char *p){return uint32_t(p[3])|(uint32_t(p[2])<<8)|(uint32_t(p[1])<<16)|(uint32_t(p[0])<<24);}
inline uint64_t BE64(const unsigned char *p){return (uint64_t(BE32(p))<<32)|BE32(p+4);}
inline bool Thin(const unsigned char *p,size_t n,Commands &out){
 if(!p||n<32||LE32(p)!=0xfeedfacf||LE32(p+4)!=0x0100000c||LE32(p+12)!=6)return false;
 const uint32_t count=LE32(p+16),bytes=LE32(p+20);
 if(!count||count>512||bytes>1024*1024||bytes>n-32)return false;
 size_t at=32,end=32+bytes;Commands result;
 for(uint32_t i=0;i<count;i++){
  if(at>end||end-at<8)return false;
  const uint32_t cmd=LE32(p+at),length=LE32(p+at+4);
  if(length<8||length>end-at)return false;
  const bool imported=cmd==0xc||cmd==0x80000018||cmd==0x8000001f||cmd==0x80000023;
  if(imported||cmd==0x8000001c){
   const uint32_t minimum=imported?24:12;if(length<minimum)return false;
   const uint32_t name=LE32(p+at+8);if(name<minimum||name>=length)return false;
   const char *start=(const char *)p+at+name;
   const char *zero=(const char *)std::memchr(start,0,length-name);
   if(!zero||zero==start)return false;
   (imported?result.imports:result.rpaths).emplace_back(start,size_t(zero-start));
  }
  at+=length;
 }
 if(at!=end)return false;out=std::move(result);return true;
}
// Universal files use big-endian FAT headers; offsets are checked before use.
inline bool Parse(const unsigned char *p,size_t n,Commands &out){
 out={};if(!p||n<8)return false;
 const uint32_t magic=BE32(p);
 if(magic!=0xcafebabe&&magic!=0xcafebabf)return Thin(p,n,out);
 const uint32_t count=BE32(p+4);const size_t stride=magic==0xcafebabf?32:20;
 if(!count||count>16||count>(n-8)/stride)return false;
 for(uint32_t i=0;i<count;i++){
  const unsigned char *a=p+8+i*stride;
  const uint64_t offset=magic==0xcafebabf?BE64(a+8):BE32(a+8);
  const uint64_t size=magic==0xcafebabf?BE64(a+16):BE32(a+12);
  if(offset<8+count*stride||offset>n||size>n-offset)return false;
  if(BE32(a)==0x0100000c)return Thin(p+size_t(offset),size_t(size),out);
 }
 return false;
}
inline bool SecureFile(bool regular,uint64_t owner,unsigned permissions){return regular&&owner==0&&!(permissions&0022);}
struct Identity {
 uint64_t device=0,inode=0,size=0;
 bool Matches(uint64_t d,uint64_t i,uint64_t s)const{return inode&&device==d&&inode==i&&size==s;}
};
}
