#include "../sources/MizzeKernelDependencies.h"
#include <cassert>
#include <cstdio>
#include <map>
using namespace MizzeKernelDependencies;
std::string SupportName(const std::string &path){auto at=path.find_last_of('/');return at==std::string::npos?std::string{}:path.substr(at+1);}
Image image(const char *name,uint64_t inode,std::vector<std::string> imports={},std::vector<std::string> weak={}){
 Image v;v.canonical=std::string("/root/basebin/")+name;v.identity={1,inode,4096};v.commands.imports=imports;v.commands.weakImports=weak;return v;
}
int main(){
 auto root=image("libjailbreak.dylib",1,{"@loader_path/libchoma.dylib","@loader_path/libroothider.dylib","/usr/lib/libSystem.B.dylib"});
 std::map<std::string,Image> files;
 files["libjailbreak.dylib"]=root;
 files["libchoma.dylib"]=image("libchoma.dylib",2);
 files["libroothider.dylib"]=image("libroothider.dylib",3,{"@loader_path/libchoma.dylib","@loader_path/libxpf.dylib","@loader_path/libjailbreak.dylib","@rpath/libellekit.dylib"},{"@rpath/libellekit.dylib"});
 files["libxpf.dylib"]=image("libxpf.dylib",4,{"@loader_path/libchoma.dylib"});
 unsigned reads=0;bool invalid=false;
 auto resolve=[&](const Image &,const std::string &dep,Image &child){if(dep=="/usr/lib/libSystem.B.dylib")return Load::SystemCache;++reads;if(invalid&&SupportName(dep)=="libroothider.dylib")return Load::Invalid;auto it=files.find(SupportName(dep));if(it==files.end())return Load::Missing;child=it->second;return Load::Loaded;};
 std::vector<Image> result;assert(Closure(root,resolve,result));assert(result.size()==4);assert(reads==7);
 // A present optional dependency is checked and retained. An invalid one
 // cannot be treated as an absent optional dependency.
 files["libellekit.dylib"]=image("libellekit.dylib",5);assert(Closure(root,resolve,result)&&result.size()==5);
 invalid=true;result.clear();assert(!Closure(root,resolve,result)&&result.empty());invalid=false;
 files.erase("libxpf.dylib");assert(!Closure(root,resolve,result));files["libxpf.dylib"]=image("libxpf.dylib",4);
 // A missing undeclared/unresolved filesystem import is now rejected rather
 // than silently skipped by the former basename filter.
 root.commands.imports.push_back("/tmp/foreign.dylib");result.clear();assert(!Closure(root,resolve,result)&&result.empty());root.commands.imports.pop_back();
 // Hostile graphs cannot exceed the 16-file admission budget.
 auto many=[&](const Image &,const std::string &,Image &child){static unsigned id=50;child=image("libroothider.dylib",++id,{"@loader_path/libroothider.dylib"});return Load::Loaded;};
 result.clear();assert(!Closure(root,many,result)&&result.empty());
 puts("PASS: RootHide reexport cycle, shared ChOma/XPF dependency, absent/present weak imports, invalid required file, unknown imports and image budget.");
}
