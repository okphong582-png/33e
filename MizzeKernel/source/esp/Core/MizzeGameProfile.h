#pragma once
#include <atomic>
#include <cstdlib>
#include <cstring>
#include "VnProfile.h"
namespace MizzeGameProfile {
inline std::atomic<bool> &Choice() {
    static std::atomic<bool> value{[](){const char *p=std::getenv("MIZZE_GAME_PROFILE");return p&&std::strcmp(p,"th-1.132.1")==0;}()};
    return value;
}
inline bool Global(){return Choice().load(std::memory_order_relaxed);}
inline void Select(bool global){Choice().store(global,std::memory_order_relaxed);}
inline const char *ID(){return Global()?"th-1.132.1":"vn-1.134.1";}
inline const char *Process(){return Global()?"FreeFire":"FreeFireVN";}
inline const char *Bundle(){return Global()?"com.dts.freefireth":"com.garena.ffvn";}
inline const unsigned char *UUID(){
    static const unsigned char th[16]={0xc8,0xde,0x73,0x71,0xcb,0xa7,0x3e,0x7a,0x9e,0x09,0x30,0xb8,0xe1,0xb8,0x90,0x73};
    return Global()?th:VnProfile::UnityUUID;
}
}
