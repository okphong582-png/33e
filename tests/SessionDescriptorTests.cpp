#include "../sources/MizzeSessionFD.h"
#include <cassert>
#include <cstdio>
int main(){
 assert(MizzeSessionDescriptor("3")==3);
 assert(MizzeSessionDescriptor("198")==198);
 assert(MizzeSessionDescriptor("1024")==1024);
 assert(MizzeSessionDescriptor("2147483647")==INT_MAX);
 for(const char*p:{"","0","1","2","-1","+3","3a"," 3","2147483648","999999999999999999999999"})assert(MizzeSessionDescriptor(p)==-1);
 assert(MizzeSessionDescriptor(nullptr)==-1);
 puts("PASS inherited descriptor parsing: low, legacy, high, overflow, malformed, stdio rejected");
}
