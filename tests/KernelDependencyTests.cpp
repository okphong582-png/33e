#include "../sources/MizzeKernelDependencies.h"
#include <cassert>
#include <cstdio>
#include <vector>
#include <cstring>
using namespace MizzeKernelDependencies;
using Bytes=std::vector<unsigned char>;
void le(Bytes &b,size_t o,uint32_t n){for(int i=0;i<4;i++)b[o+i]=(n>>(8*i))&255;}
void be(Bytes &b,size_t o,uint32_t n){for(int i=0;i<4;i++)b[o+i]=(n>>(8*(3-i)))&255;}
Bytes command(uint32_t type,const char *name){size_t head=type==0x8000001c?12:24;size_t n=(head+std::strlen(name)+1+7)&~size_t(7);Bytes b(n);le(b,0,type);le(b,4,n);le(b,8,head);std::memcpy(b.data()+head,name,std::strlen(name));return b;}
Bytes thin(const std::vector<Bytes> &commands){Bytes b(32);le(b,0,0xfeedfacf);le(b,4,0x0100000c);le(b,12,6);le(b,16,commands.size());for(auto &c:commands)b.insert(b.end(),c.begin(),c.end());le(b,20,b.size()-32);return b;}
int main(){
 Commands c;auto valid=thin({command(0xc,"@loader_path/libchoma.dylib"),command(0x8000001c,"@loader_path")});
 assert(Parse(valid.data(),valid.size(),c));assert(c.imports.size()==1&&c.imports[0]=="@loader_path/libchoma.dylib");assert(c.rpaths.size()==1&&c.rpaths[0]=="@loader_path");
 auto weak=thin({command(0x80000018,"@rpath/libellekit.dylib")});assert(Parse(weak.data(),weak.size(),c)&&c.weakImports.size()==1&&c.imports.size()==1);
 auto idOnly=thin({command(0xd,"@loader_path/libchoma.dylib")});assert(Parse(idOnly.data(),idOnly.size(),c)&&c.imports.empty());
 auto rpath=thin({command(0x8000001f,"@rpath/libchoma.dylib"),command(0x8000001c,"@loader_path")});assert(Parse(rpath.data(),rpath.size(),c)&&c.imports.size()==1);
 auto bad=valid;le(bad,16,513);assert(!Parse(bad.data(),bad.size(),c));bad=valid;le(bad,36,0xffffffff);assert(!Parse(bad.data(),bad.size(),c));
 bad=valid;le(bad,40,8);assert(!Parse(bad.data(),bad.size(),c));bad=thin({command(0xc,"@loader_path/libchoma.dylib")});for(size_t i=56;i<bad.size();i++)bad[i]='X';assert(!Parse(bad.data(),bad.size(),c));
 assert(!Parse(valid.data(),valid.size()-1,c));bad=valid;le(bad,12,2);assert(!Parse(bad.data(),bad.size(),c));
 Bytes fat(28+valid.size());be(fat,0,0xcafebabe);be(fat,4,1);be(fat,8,0x0100000c);be(fat,16,28);be(fat,20,valid.size());std::memcpy(fat.data()+28,valid.data(),valid.size());assert(Parse(fat.data(),fat.size(),c)&&c.imports.size()==1);
 bad=fat;be(bad,16,0xfffffff0);assert(!Parse(bad.data(),bad.size(),c));bad=fat;be(bad,8,0x01000007);assert(!Parse(bad.data(),bad.size(),c));bad=fat;be(bad,4,17);assert(!Parse(bad.data(),bad.size(),c));
 Bytes fat64(40+valid.size());be(fat64,0,0xcafebabf);be(fat64,4,1);be(fat64,8,0x0100000c);be(fat64,20,40);be(fat64,28,valid.size());std::memcpy(fat64.data()+40,valid.data(),valid.size());assert(Parse(fat64.data(),fat64.size(),c));
 assert(SecureFile(true,0,0644));assert(!SecureFile(false,0,0644));assert(!SecureFile(true,501,0644));assert(!SecureFile(true,0,0664));assert(!SecureFile(true,0,0646));
 Identity chosen{5,100,4096};assert(chosen.Matches(5,100,4096));assert(!chosen.Matches(5,101,4096));assert(!chosen.Matches(6,100,4096));assert(!chosen.Matches(5,100,4097));assert(!Identity{}.Matches(0,0,0));
 puts("PASS: real dependency imports, thin/FAT32/FAT64 arm64 images, malformed offsets and strings, owner/mode checks, exact file identity and alias handling.");
}
