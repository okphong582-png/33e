#pragma once
#include <limits.h>
inline int MizzeSessionDescriptor(const char *text){
 if(!text||!*text)return -1;
 unsigned value=0;
 for(unsigned n=0;text[n];n++){
  if(n>=10||text[n]<'0'||text[n]>'9')return -1;
  unsigned digit=(unsigned)(text[n]-'0');
  if(value>((unsigned)INT_MAX-digit)/10)return -1;
  value=value*10+digit;
 }
 return value>=3?(int)value:-1;
}
