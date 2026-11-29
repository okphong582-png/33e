#pragma once
#include <cstddef>
inline void MizzeEncodeDigest(const unsigned char input[32],char output[64]){
 const char alphabet[]="0123456789abcdef";
 for(size_t i=0;i<32;i++){output[2*i]=alphabet[input[i]>>4];output[2*i+1]=alphabet[input[i]&15];}
}
inline int MizzeHexDigit(unsigned char c){
 if(c>='0'&&c<='9')return c-'0';
 if(c>='a'&&c<='f')return c-'a'+10;
 if(c>='A'&&c<='F')return c-'A'+10;
 return -1;
}
inline bool MizzeDecodeDigest(const char *input,size_t length,unsigned char output[32]){
 if(!input||length!=64||!output)return false;
 unsigned char decoded[32];
 for(size_t i=0;i<32;i++){int a=MizzeHexDigit((unsigned char)input[2*i]),b=MizzeHexDigit((unsigned char)input[2*i+1]);if(a<0||b<0)return false;decoded[i]=(unsigned char)((a<<4)|b);}
 for(size_t i=0;i<32;i++)output[i]=decoded[i];return true;
}
inline bool MizzeDigestEqual(const unsigned char a[32],const unsigned char b[32]){
 unsigned difference=0;for(size_t i=0;i<32;i++)difference|=a[i]^b[i];return difference==0;
}
