#pragma once
#include <string>
namespace MizzeRootHideRuntime {
// RootHide 3.0.13-30 injects these infrastructure images separately from
// libjailbreak's declared imports. This only identifies graph entry points;
// callers must still check owner, permissions, Mach-O imports and identity.
inline bool Entry(const std::string&path){
 if(path.empty()||path[0]!='/'||path.find(".app/")!=std::string::npos||path.find("/../")!=std::string::npos||path.find("/./")!=std::string::npos)return false;
 size_t slash=path.rfind('/');if(slash==std::string::npos)return false;
 const std::string dir=path.substr(0,slash+1),name=path.substr(slash+1);
 const auto ends=[&](const char*s){const std::string tail=s;return dir.size()>=tail.size()&&dir.compare(dir.size()-tail.size(),tail.size(),tail)==0;};
 if(!ends("/basebin/")&&!ends("/usr/lib/"))return false;
 for(const char*fixed:{"systemhook.dylib","roothideinit.dylib","roothidepatch.dylib","libroothide.dylib","libroothider.dylib","roothidehooks.dylib","rootlesshooks.dylib","forkfix.dylib"})if(name==fixed)return true;
 if(name.size()!=33||name.compare(0,11,"systemhook-")||name.compare(27,6,".dylib"))return false;
 for(size_t i=11;i<27;i++)if(!((name[i]>='0'&&name[i]<='9')||(name[i]>='A'&&name[i]<='F')||(name[i]>='a'&&name[i]<='f')))return false;
 return true;
}
}
