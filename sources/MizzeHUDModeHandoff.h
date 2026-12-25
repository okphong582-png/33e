#pragma once
#include <cstring>
namespace MizzeHUDModeHandoff {
enum class Mode { Off, Head, Neck, Silent };
inline const char *Token(bool enabled){return enabled?"silent-on":"silent-off";}
inline const char *ModeToken(Mode mode){
 switch(mode){
  case Mode::Head:return "head-on";
  case Mode::Neck:return "neck-on";
  case Mode::Silent:return "silent-on";
  default:return "silent-off";
 }
}
inline bool Parse(const char *token,bool &enabled){
 if(!token)return false;
 if(!std::strcmp(token,"silent-on")){enabled=true;return true;}
 if(!std::strcmp(token,"silent-off")){enabled=false;return true;}
 return false;
}
inline bool ParseMode(const char *token,Mode &mode){
 if(!token)return false;
 if(!std::strcmp(token,"head-on")){mode=Mode::Head;return true;}
 if(!std::strcmp(token,"neck-on")){mode=Mode::Neck;return true;}
 if(!std::strcmp(token,"silent-on")){mode=Mode::Silent;return true;}
 if(!std::strcmp(token,"silent-off")){mode=Mode::Off;return true;}
 return false;
}
// Complete migrations first: they used to reset a fresh mode choice.
template<class Prepare,class Set> void Apply(bool enabled,Prepare prepare,Set set){prepare();set(enabled);}
template<class Prepare,class SetMode> void ApplyMode(Mode mode,Prepare prepare,SetMode set){prepare();set(mode);}
}
