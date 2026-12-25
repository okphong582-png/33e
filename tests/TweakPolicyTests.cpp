#include "../sources/MizzeTweakPolicy.h"
#include <cassert>
#include <cstdio>
int main(){
 using MizzeTweakPolicy::Entry;
 assert(Entry("/Library/MobileSubstrate/DynamicLibraries/Crane.dylib"));
 assert(Entry("/private/preboot/ABC/procursus/Library/MobileSubstrate/DynamicLibraries/Crane.dylib"));
 assert(Entry("/private/var/containers/Bundle/Application/.jbroot-123456/usr/lib/TweakInject/Crane.dylib"));
 assert(Entry("/usr/lib/libhooker.dylib"));
 assert(Entry("/private/preboot/ABC/procursus/usr/lib/libhooker.dylib"));
 assert(Entry("/private/var/containers/Bundle/Application/.jbroot-123456/usr/lib/libhooker.dylib"));
 assert(Entry("/var/jb/Library/MobileSubstrate/DynamicLibraries/SnowBoard.dylib"));
 assert(Entry("/var/jb/Library/MobileSubstrate/DynamicLibraries/Choicy.dylib"));
 assert(Entry("/var/jb/usr/lib/libellekit.dylib"));
 assert(Entry("/var/jb/Library/Frameworks/Cephei.framework/Cephei"));
 assert(Entry("/var/jb/Library/Frameworks/CydiaSubstrate.framework/CydiaSubstrate"));
 assert(!Entry("/tmp/Crane.dylib"));
 assert(!Entry("/tmp/libhooker.dylib"));
 assert(!Entry("/var/jb/tmp/usr/lib/libhooker.dylib"));
 assert(!Entry("/var/jb/Library/MobileSubstrate/DynamicLibraries/Crane.dylib/../Crane.dylib"));
 assert(!Entry("/var/jb/Test.app/Frameworks/Crane.dylib"));
 assert(!Entry("/var/jb/Library/MobileSubstrate/DynamicLibraries/FridaGadget.dylib"));
 assert(!Entry("/var/jb/Library/MobileSubstrate/DynamicLibraries/SSLKillSwitch2.dylib"));
 assert(!Entry("/var/jb/Library/MobileSubstrate/DynamicLibraries/Flex3.dylib"));
 assert(!Entry("/var/jb/Library/MobileSubstrate/DynamicLibraries/MizzeCrack.dylib"));
 puts("PASS: canonical system jailbreak tweaks/frameworks admitted; unsafe paths & crack tools rejected");
}
