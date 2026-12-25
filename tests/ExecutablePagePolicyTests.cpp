#include "../esp/Core/ExecutablePagePolicy.h"
#include <cassert>
#include <cstdio>
int main(){using namespace ExecutablePagePolicy;
 constexpr int r=1,w=2,x=4;
 assert(CurrentReadExecute(r|x,r|x,r,w,x));
 assert(CurrentReadExecute(r|x,r|w|x,r,w,x)); // iOS may refuse lowering maximum.
 assert(!CurrentReadExecute(r|w|x,r|w|x,r,w,x));
 assert(!CurrentReadExecute(r,r|x,r,w,x));
 assert(!CurrentReadExecute(r|x,r|w,r,w,x));
 puts("PASS: RX current accepted regardless of broader maximum; writable/non-executable pages rejected");}
