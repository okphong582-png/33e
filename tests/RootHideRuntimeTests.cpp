#include "../sources/MizzeRootHideRuntime.h"
#include "../sources/MizzeKernelDependencies.h"
#include <cassert>
#include <cstdio>
using namespace MizzeKernelDependencies;
int main(){
 const std::string root="/private/var/containers/Bundle/Application/.jbroot-123456";
 for(const char*name:{"roothideinit.dylib","roothidepatch.dylib","libroothide.dylib","systemhook-768390C1C1A778BA.dylib","libroothider.dylib"})assert(MizzeRootHideRuntime::Entry(root+"/usr/lib/"+name));
 assert(MizzeRootHideRuntime::Entry(root+"/basebin/systemhook.dylib"));
 for(const char*bad:{"/tmp/roothideinit.dylib","/tmp/Foo.app/usr/lib/roothideinit.dylib","/usr/lib/systemhook-x.dylib","/usr/lib/systemhook-768390C1C1A778BZ.dylib","/usr/lib/unrelated.dylib","/usr/lib/TweakInject/roothideinit.dylib","/usr/lib/../lib/roothideinit.dylib"})assert(!MizzeRootHideRuntime::Entry(bad));
 assert(SecureFile(true,0,0755));assert(!SecureFile(true,501,0755));assert(!SecureFile(true,0,0777));
 Image entry{root+"/basebin/roothidehooks.dylib",{1,10,100},{}};
 entry.commands.imports={"@loader_path/libroothider.dylib","/usr/lib/libSystem.B.dylib"};
 std::vector<Image> graph;
 auto resolve=[&](const Image&,const std::string &name,Image &out){
  if(name=="/usr/lib/libSystem.B.dylib")return Load::SystemCache;
  if(name=="@loader_path/libroothider.dylib"){out={root+"/basebin/libroothider.dylib",{1,11,100},{}};out.commands.imports={"@loader_path/libjailbreak.dylib"};return Load::Loaded;}
  if(name=="@loader_path/libjailbreak.dylib"){out={root+"/basebin/libjailbreak.dylib",{1,12,100},{}};return Load::Loaded;}
  return Load::Missing;
 };
 assert(Closure(entry,resolve,graph));assert(graph.size()==3);
 assert(WithinRuntime(root+"/basebin/libroothider.dylib",root));
 assert(!WithinRuntime(root+"/usr/lib/TweakInject/foreign.dylib",root));
 puts("PASS RootHide real runtime names, malformed/foreign names refused, secure owner/mode, declared dependency closure");
}
