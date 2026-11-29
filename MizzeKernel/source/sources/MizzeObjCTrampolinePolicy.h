#pragma once
#include <cstring>
namespace MizzeObjCTrampolinePolicy {
// resolvedSystem must come from a fixed OS path, never from an image name.
inline bool FileEligible(const char *canonical,const char *resolvedSystem,
                         bool regular,bool rootOwned,bool writableByOthers){
 return canonical&&resolvedSystem&&canonical[0]&&resolvedSystem[0]&&regular&&
  rootOwned&&!writableByOthers&&!std::strcmp(canonical,resolvedSystem);
}
}
