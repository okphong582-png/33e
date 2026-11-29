#pragma once
#include <cstring>
struct MizzeIntegrityWitness {
 unsigned long long buildTag=0;
 double checkedAt=0,expiresAt=0;
 unsigned char expected[32]={},file[32]={},memory[32]={};
};
inline bool MizzeWitnessValid(const MizzeIntegrityWitness &w,double now){
 // Experimental source-level flattening; this state is not an authorization flag.
 volatile unsigned state=0x74b73199u;
 for(unsigned step=0;step<4;++step){switch(state){
 case 0x74b73199u:{
  if(!w.buildTag)return false;
  state=0x1007babfu;break;
 }
 case 0x1007babfu:{
  if(!(now>=w.checkedAt&&now<w.expiresAt&&w.expiresAt-w.checkedAt<=3.5))return false;
  state=0x313b2c1u;break;
 }
 case 0x313b2c1u:{
  unsigned value=0;for(auto b:w.expected)value|=b;if(!value)return false;
  state=0x1e91a982u;break;
 }
 case 0x1e91a982u:{
  return std::memcmp(w.expected,w.file,32)==0&&std::memcmp(w.expected,w.memory,32)==0;
 }
 default:return false;
 }}return false;
}
void MizzeIntegrityCopyWitness(MizzeIntegrityWitness *out);
