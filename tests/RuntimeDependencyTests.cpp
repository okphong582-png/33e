#include "../sources/MizzeKernelDependencies.h"
#include <cassert>
#include <cstdio>
#include <map>
using namespace MizzeKernelDependencies;
int main(){
 Image root{"/jb/basebin/libjailbreak.dylib",{1,1,4096},{{"@loader_path/libroothider.dylib"},{},{}}};
 Image roothider{"/jb/basebin/libroothider.dylib",{1,2,4096},{{"@rpath/CydiaSubstrate.framework/CydiaSubstrate","@loader_path/libjailbreak.dylib"},{"@loader_path/present","@loader_path/fallback"},{}}};
 const auto candidates=Candidates(roothider,root,"@rpath/CydiaSubstrate.framework/CydiaSubstrate");
 assert(candidates.size()==2&&candidates[0]=="/jb/basebin/present/CydiaSubstrate.framework/CydiaSubstrate"&&candidates[1]=="/jb/basebin/fallback/CydiaSubstrate.framework/CydiaSubstrate");
 assert(Candidates(root,root,"@loader_path/libchoma.dylib")[0]=="/jb/basebin/libchoma.dylib");
 assert(Candidates(root,root,"/usr/lib/libSystem.B.dylib")[0]=="/usr/lib/libSystem.B.dylib");
 assert(Candidates(root,root,"bad-relative-path").empty());
 std::map<std::string,Image> files;
 files[root.canonical]=root;files[roothider.canonical]=roothider;
 Image ellekit{"/jb/usr/lib/libhooker.dylib",{1,3,8192},{{"/usr/lib/libSystem.B.dylib"},{},{}}};
 files[candidates[0]]=ellekit;files["/jb/usr/lib/libhooker.dylib"]=ellekit;
 unsigned aliases=0;
 auto resolve=[&](const Image &parent,const std::string &dep,Image &out){
  if(dep=="/usr/lib/libSystem.B.dylib")return Load::SystemCache;
  for(const auto &path:Candidates(parent,root,dep)){
   auto found=files.find(path);if(found==files.end())continue;
   if(!WithinRuntime(found->second.canonical,"/jb"))return Load::Invalid;
   out=found->second;++aliases;return Load::Loaded;
  }return Load::Missing;
 };
 std::vector<Image> result;assert(Closure(root,resolve,result)&&result.size()==3);
 assert(result[2].identity.Matches(1,3,8192));
 root.commands.imports.push_back("/jb/usr/lib/libhooker.dylib");assert(Closure(root,resolve,result)&&result.size()==3);
 // Framework aliases are matched to the original file; same name under an
 // application, sibling root, temporary directory or tweak directory fails.
 assert(WithinRuntime("/jb/basebin/fallback/CydiaSubstrate.framework/CydiaSubstrate","/jb"));
 assert(WithinRuntime("/jb/usr/lib/libhooker.dylib","/jb"));
 for(const char *path:{"/jb-other/usr/lib/libhooker.dylib","/tmp/libhooker.dylib","/jb/usr/lib/TweakInject/foreign.dylib","/jb/basebin/Test.app/Frameworks/libhooker.dylib","/jb/basebin/../foreign.dylib"})assert(!WithinRuntime(path,"/jb"));
 files[candidates[0]].canonical="/tmp/libhooker.dylib";result.clear();assert(!Closure(root,resolve,result)&&result.empty());
 puts("PASS: RootHide framework rpaths resolve to libhooker, alias identity deduplication, cached OS imports and rejection of foreign/app/tweak paths.");
}
