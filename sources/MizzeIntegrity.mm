#import "MizzeIntegrity.h"
#import "MizzeIntegrityConfig.h"
#import "HUDHelper.h"
#import <Security/Security.h>
#import <CommonCrypto/CommonDigest.h>
#import <QuartzCore/QuartzCore.h>
#include <mach-o/dyld.h>
#include <mach-o/loader.h>
#include <mach/mach.h>
#include <atomic>
#include <mutex>
#include <cstring>
#include <fcntl.h>
#include <unistd.h>
#include "MizzeIntegrityPolicy.h"
#include "MizzeCanonicalBytes.h"
#include "MizzeDigestBytes.h"
#include "MizzeMachOName.h"
#include "MizzeLoadCommands.h"
#include <vector>
#include <dlfcn.h>
#include <pthread.h>
#include <sys/stat.h>
#include <limits.h>
#include <cstdlib>
#import <objc/runtime.h>
#include "MizzeImageGuard.h"
#include "MizzeObjCTrampolinePolicy.h"
#include "MizzeKernelDependencies.h"
#include "MizzeRootHideRuntime.h"
#include "MizzeTweakPolicy.h"
#include "MizzeCrypto.h"
#include "MizzeBrandGuard.h"
#include "MizzeArmor.h"
#include "MizzeAntiDebug.h"
#include "../obfuscation/AntiREProtection.h"
#include <sys/sysctl.h>
#include <cerrno>

// Reject foreign images, including runtime dlopen, rather than only checking
// LC_LOAD_DYLIB entries in the file. Callbacks contain no Objective-C/UI work.
static pthread_mutex_t imageGuardLock=PTHREAD_MUTEX_INITIALIZER;
struct KernelImageFile {std::string canonical;MizzeKernelDependencies::Identity identity;};
static std::vector<KernelImageFile> approvedKernelFiles;
static std::atomic<unsigned long> imageRevision{0};
static char rejectedImage[128]={};
static bool ReadKernelImage(const char *path,KernelImageFile &record,MizzeKernelDependencies::Commands &commands,std::vector<unsigned char> *outBytes=nullptr){
 char canonical[PATH_MAX];if(!path||!realpath(path,canonical)||strstr(canonical,".app/"))return false;
 int fd=open(canonical,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);if(fd<0)return false;
 struct stat st{};bool valid=fstat(fd,&st)==0&&MizzeKernelDependencies::SecureFile(S_ISREG(st.st_mode),st.st_uid,st.st_mode)&&st.st_size>0&&st.st_size<=64*1024*1024;
 std::vector<unsigned char> bytes;if(valid)bytes.resize((size_t)st.st_size);
 size_t got=0;while(valid&&got<bytes.size()){
  ssize_t n=read(fd,bytes.data()+got,bytes.size()-got);if(n<0&&errno==EINTR)continue;
  if(n<=0){valid=false;break;}got+=(size_t)n;
 }
 struct stat after{};if(valid)valid=fstat(fd,&after)==0&&after.st_dev==st.st_dev&&after.st_ino==st.st_ino&&after.st_size==st.st_size;
 close(fd);if(!valid||!MizzeKernelDependencies::Parse(bytes.data(),bytes.size(),commands))return false;
 if(outBytes)*outBytes=std::move(bytes);
 record={canonical,{(uint64_t)st.st_dev,(uint64_t)st.st_ino,(uint64_t)st.st_size}};return true;
}
static bool SharedCacheImage(const struct mach_header *header);
static bool ApproveRuntimeGraph(const char *path,bool provider){
 KernelImageFile root;MizzeKernelDependencies::Commands commands;
 if(!ReadKernelImage(path,root,commands))return false;
 const size_t slash=root.canonical.find_last_of('/');if(slash==std::string::npos)return false;
 const std::string name=root.canonical.substr(slash);
 if(provider){if(name!="/libjailbreak.dylib"&&name!="/libjailbreak.roothide.dylib")return false;}
 else if(!MizzeRootHideRuntime::Entry(root.canonical))return false;
 if(root.canonical.find("/usr/lib/")==std::string::npos&&root.canonical.find("/basebin/")==std::string::npos)return false;
 const auto basebin=root.canonical.rfind("/basebin/"),usrlib=root.canonical.rfind("/usr/lib/");
 const size_t marker=basebin!=std::string::npos?basebin:usrlib;
 if(marker==std::string::npos)return false;const std::string runtimeRoot=root.canonical.substr(0,marker);
 MizzeKernelDependencies::Image entry{root.canonical,root.identity,commands};
 std::vector<MizzeKernelDependencies::Image> graph;
 auto resolve=[&](const MizzeKernelDependencies::Image &parent,const std::string &dependency,MizzeKernelDependencies::Image &child){
  using MizzeKernelDependencies::Load;
  // Apple cache imports are validated by mapped address during the loaded-
  // image scan. This does not exempt a filesystem dylib from admission.
  for(uint32_t i=0;i<_dyld_image_count();i++){
   const char *loaded=_dyld_get_image_name(i);
   if(loaded&&dependency==loaded&&SharedCacheImage(_dyld_get_image_header(i)))return Load::SystemCache;
  }
  const auto candidates=MizzeKernelDependencies::Candidates(parent,entry,dependency);
  if(candidates.empty())return Load::Missing;
  for(const auto &candidate:candidates){
   struct stat st{};if(lstat(candidate.c_str(),&st)){if(errno==ENOENT||errno==ENOTDIR)continue;return Load::Invalid;}
   KernelImageFile file;MizzeKernelDependencies::Commands childCommands;
   if(!ReadKernelImage(candidate.c_str(),file,childCommands))return Load::Invalid;
   if(!MizzeKernelDependencies::WithinRuntime(file.canonical,runtimeRoot))return Load::Invalid;
   child={file.canonical,file.identity,std::move(childCommands)};return Load::Loaded;
  }
  // Shared-cache images need not exist as separate files. They are still
  // required to pass SharedCacheImage once dyld loads the requested image.
  if(dependency.compare(0,16,"/System/Library/")==0||dependency.compare(0,9,"/usr/lib/")==0)return Load::SystemCache;
  return Load::Missing;
 };
 // Follow every declared non-cache import, including framework install names
 // and rootless aliases. No basename list can omit libhooker/ElleKit here.
 if(!MizzeKernelDependencies::Closure(entry,resolve,graph))return false;
 std::vector<KernelImageFile> approved;for(const auto &image:graph)approved.push_back({image.canonical,image.identity});
 pthread_mutex_lock(&imageGuardLock);
 for(const auto &file:approved){bool exists=false;for(const auto &old:approvedKernelFiles)if(old.identity.Matches(file.identity.device,file.identity.inode,file.identity.size)){exists=true;break;}if(!exists)approvedKernelFiles.push_back(file);}
 pthread_mutex_unlock(&imageGuardLock);return true;
}

bool MizzeApproveKernelLibrary(const char *path){return ApproveRuntimeGraph(path,true);}

static bool SharedCacheImage(const struct mach_header *header){
 // Check mapped address provenance, not the install-name alias. dyld can
 // expose canonical/Cryptex aliases for the same trusted cached image.
 using RangeFn=const void *(*)(size_t *);
 static auto range=(RangeFn)dlsym(RTLD_DEFAULT,"_dyld_get_shared_cache_range");
 size_t size=0;const void *start=range?range(&size):nullptr;
 uintptr_t value=(uintptr_t)header,base=(uintptr_t)start;
 return base&&size&&value>=base&&value-base<size;
}
// Apple's block IMP support library intentionally lives outside shared cache.
// Resolve only fixed OS paths, then require the already-loaded runtime symbol
// to belong to this exact Mach-O header. A matching basename grants nothing.
static bool SystemObjCTrampolineImage(const struct mach_header *header,const char *path){
 static const char *const paths[]={"/usr/lib/libobjc-trampolines.dylib",
  "/System/Cryptexes/OS/usr/lib/libobjc-trampolines.dylib",
  "/private/preboot/Cryptexes/OS/usr/lib/libobjc-trampolines.dylib"};
 if(!header||!path)return false;
 char canonical[PATH_MAX];const bool resolved=realpath(path,canonical)!=nullptr;
 bool exactAlias=false;for(const char *system:paths)if(!strcmp(path,system))exactAlias=true;
 if(!resolved&&!exactAlias)return false;
 for(const char *system:paths){
  char expected[PATH_MAX];struct stat st{};
  if(!realpath(system,expected)||stat(expected,&st))continue;
  if(!MizzeObjCTrampolinePolicy::FileEligible(resolved?canonical:expected,expected,
      S_ISREG(st.st_mode),st.st_uid==0,(st.st_mode&0022)!=0))continue;
  void *handle=dlopen(system,RTLD_NOW|RTLD_LOCAL|RTLD_NOLOAD);
  if(!handle)continue;
  const void *entry=dlsym(handle,"_objc_blockTrampolineImpl");Dl_info info{};
  const bool sameImage=entry&&dladdr(entry,&info)&&info.dli_fbase==(const void *)header;
  dlclose(handle);if(sameImage)return true;
 }
 return false;
}
// Guided Access loads this Apple accessibility bundle outside some shared
// caches. Accept only its exact system file with secure on-disk provenance.
static bool SystemGAXClientImage(const struct mach_header *header,const char *path){
 static constexpr const char *expected="/System/Library/AccessibilityBundles/GAXClient.bundle/GAXClient";
 if(!header||!path||strcmp(path,expected))return false;
 char actual[PATH_MAX],system[PATH_MAX];struct stat st{};
 if(!realpath(path,actual)||!realpath(expected,system)||strcmp(actual,system)||
    lstat(system,&st)||!MizzeKernelDependencies::SecureFile(S_ISREG(st.st_mode),st.st_uid,st.st_mode))return false;
 for(uint32_t i=0;i<_dyld_image_count();i++){
  if(_dyld_get_image_header(i)!=header)continue;
  const char *loaded=_dyld_get_image_name(i);char resolved[PATH_MAX];
  return loaded&&realpath(loaded,resolved)&&!strcmp(resolved,system);
 }
 return false;
}
static bool DopamineSystemHookImage(const struct mach_header *header,const char *path){
 if(!header||!path)return false;
 char canonical[PATH_MAX];if(!realpath(path,canonical)||strstr(canonical,".app/")||strstr(canonical,"/TweakInject/")||strstr(canonical,"/DynamicLibraries/"))return false;
 const char *base=strrchr(canonical,'/');if(!base||strlen(base+1)!=33||strncmp(base+1,"systemhook-",11))return false;
 const char *hex=base+12;for(unsigned i=0;i<16;i++)if(!((hex[i]>='0'&&hex[i]<='9')||(hex[i]>='A'&&hex[i]<='F')||(hex[i]>='a'&&hex[i]<='f')))return false;
 if(strcmp(hex+16,".dylib")||(!strstr(canonical,"/basebin/")&&!strstr(canonical,"/usr/lib/")))return false;
 struct stat file{};if(lstat(canonical,&file)||!MizzeKernelDependencies::SecureFile(S_ISREG(file.st_mode),file.st_uid,file.st_mode))return false;
 for(uint32_t i=0;i<_dyld_image_count();i++)if(_dyld_get_image_header(i)==header){
  const char *loaded=_dyld_get_image_name(i);char actual[PATH_MAX];struct stat live{};
  return loaded&&realpath(loaded,actual)&&!strcmp(actual,canonical)&&!stat(actual,&live)&&
   file.st_dev==live.st_dev&&file.st_ino==live.st_ino&&file.st_size==live.st_size;
 }return false;
}
static bool BytesContainASCII(const std::vector<unsigned char> &haystack,const char *needle){
 const size_t n=needle?strlen(needle):0;
 if(!n||haystack.size()<n)return false;
 const unsigned char *data=haystack.data();const size_t limit=haystack.size()-n+1;
 for(size_t i=0;i<limit;i++){
  if(data[i]==(unsigned char)needle[0]&&memcmp(data+i,needle,n)==0)return true;
 }
 return false;
}
static bool HasMizzeTargets(const char *canonical,const std::vector<unsigned char> &dylibBytes){
 bool hit=false;
 if(MizzeArmor::OpaqueFalse()){
  MIZZE_ARMOR_WITH_CSTR(decoy,"com.decoy.ghost.probe",{if(BytesContainASCII(dylibBytes,decoy))return true;});
 }
 MIZZE_ARMOR_WITH_CSTR(m0,"mfb23142867",{if(BytesContainASCII(dylibBytes,m0))hit=true;});
 if(!hit)MIZZE_ARMOR_WITH_CSTR(m1,"MizzeIntegrity",{if(BytesContainASCII(dylibBytes,m1))hit=true;});
 if(!hit)MIZZE_ARMOR_WITH_CSTR(m2,"MizzeLicense",{if(BytesContainASCII(dylibBytes,m2))hit=true;});
 if(!hit)MIZZE_ARMOR_WITH_CSTR(m3,"MizzeAccessValid",{if(BytesContainASCII(dylibBytes,m3))hit=true;});
 if(!hit)MIZZE_ARMOR_WITH_CSTR(m4,"_0xDEADBEEE",{if(BytesContainASCII(dylibBytes,m4))hit=true;});
 if(!hit)MIZZE_ARMOR_WITH_CSTR(m5,"_0xB1872A2",{if(BytesContainASCII(dylibBytes,m5))hit=true;});
 if(!hit)MIZZE_ARMOR_WITH_CSTR(m6,"com.mizze.ffvn.kernel",{if(BytesContainASCII(dylibBytes,m6))hit=true;});
 if(hit)return true;
 const std::string path=canonical?canonical:"";
 bool matchDir=false,matchExt=false;
 MIZZE_ARMOR_WITH_CSTR(d1,"/DynamicLibraries/",{if(path.find(d1)!=std::string::npos)matchDir=true;});
 if(!matchDir)MIZZE_ARMOR_WITH_CSTR(d2,"/TweakInject/",{if(path.find(d2)!=std::string::npos)matchDir=true;});
 MIZZE_ARMOR_WITH_CSTR(e1,".dylib",{if(path.size()>6&&path.compare(path.size()-6,6,e1)==0)matchExt=true;});
 if(matchDir&&matchExt){
  std::string plist=path.substr(0,path.size()-6);
  MIZZE_ARMOR_WITH_CSTR(pe,".plist",{plist+=pe;});
  char resolvedPlist[PATH_MAX];
  if(realpath(plist.c_str(),resolvedPlist)){
   int fd=open(resolvedPlist,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);
   if(fd>=0){
    struct stat st{};
    if(fstat(fd,&st)==0&&S_ISREG(st.st_mode)&&st.st_size>0&&st.st_size<=262144){
     std::vector<unsigned char> pbytes((size_t)st.st_size);size_t got=0;
     while(got<pbytes.size()){ssize_t n=read(fd,pbytes.data()+got,pbytes.size()-got);if(n<0&&errno==EINTR)continue;if(n<=0)break;got+=(size_t)n;}
     bool phit=false;
     if(got==pbytes.size()){
      MIZZE_ARMOR_WITH_CSTR(p1,"com.mizze.ffvn.kernel",{if(BytesContainASCII(pbytes,p1))phit=true;});
      if(!phit)MIZZE_ARMOR_WITH_CSTR(p2,"MizzeFFVN",{if(BytesContainASCII(pbytes,p2))phit=true;});
     }
     if(phit){close(fd);return true;}
    }
    close(fd);
   }
  }
 }
 return false;
}
static bool SupportedTweakImage(const char *canonical,const struct stat &loadedFile){
 if(!canonical||!MizzeTweakPolicy::Entry(canonical))return false;
 KernelImageFile disk;MizzeKernelDependencies::Commands commands;std::vector<unsigned char> bytes;
 // This accepts canonical root-owned jailbreak tweaks/libraries only after
 // realpath, root ownership, non-writable permissions, Mach-O parse,
 // file identity, and anti-crack target inspection agree.
 return ReadKernelImage(canonical,disk,commands,&bytes)&&
  disk.identity.Matches(loadedFile.st_dev,loadedFile.st_ino,loadedFile.st_size)&&
  !HasMizzeTargets(canonical,bytes);
}
static bool PermittedImage(const struct mach_header *header,const char *path){
 if(header==(const struct mach_header *)&_mh_execute_header)return true;
 if(!header||!path)return false;
 if(SharedCacheImage(header))return true;
 if(SystemObjCTrampolineImage(header,path))return true;
 if(SystemGAXClientImage(header,path))return true;
 if(DopamineSystemHookImage(header,path))return true;
 
 char canonical[PATH_MAX];if(!realpath(path,canonical))return false;
 if(strstr(canonical,".app/"))return false;
 struct stat st{};if(stat(canonical,&st)||!MizzeKernelDependencies::SecureFile(S_ISREG(st.st_mode),st.st_uid,st.st_mode))return false;
 if(SupportedTweakImage(canonical,st))return true;
 // File identity permits legitimate rootless path aliases, never a same-name copy.
 pthread_mutex_lock(&imageGuardLock);bool allowed=false;
 for(const auto &file:approvedKernelFiles)if(file.identity.Matches(st.st_dev,st.st_ino,st.st_size)){allowed=true;break;}
 pthread_mutex_unlock(&imageGuardLock);
 if(!allowed&&MizzeRootHideRuntime::Entry(canonical)){
  // Runtime images are admitted through the same bounded dependency graph
  // as the kernel provider, including ChOma/RootHide framework dependencies.
  if(!ApproveRuntimeGraph(canonical,false))return false;
  pthread_mutex_lock(&imageGuardLock);
  for(const auto &file:approvedKernelFiles)if(file.identity.Matches(st.st_dev,st.st_ino,st.st_size)){allowed=true;break;}
  pthread_mutex_unlock(&imageGuardLock);
 }
 return allowed;
}
static void ImageAdded(const struct mach_header *header,intptr_t slide){
 // Loader-lock callback: no dladdr, filesystem, Objective-C, locks or exit.
 imageRevision.fetch_add(1,std::memory_order_relaxed);
}
__attribute__((constructor)) static void InstallImageGuard(){
 _dyld_register_func_for_add_image(ImageAdded);
 _dyld_register_func_for_remove_image(ImageAdded);
}
static bool LoadedImagesPermitted(){
 const auto before=imageRevision.load(std::memory_order_relaxed);
 const uint32_t count=_dyld_image_count();if(!count||count>4096)return false;
 for(uint32_t i=0;i<count;i++){
  const struct mach_header *header=_dyld_get_image_header(i);const char *path=_dyld_get_image_name(i);
  if(!PermittedImage(header,path)){
   const char *name=path?strrchr(path,'/'):nullptr;name=name?name+1:path?path:"unknown";
   pthread_mutex_lock(&imageGuardLock);strlcpy(rejectedImage,name,sizeof(rejectedImage));pthread_mutex_unlock(&imageGuardLock);return false;
  }
 }
 if(before!=imageRevision.load(std::memory_order_relaxed))return false;
 pthread_mutex_lock(&imageGuardLock);rejectedImage[0]=0;pthread_mutex_unlock(&imageGuardLock);return true;
}
static NSString *ImageAdmissionMessage(){
 char name[128];pthread_mutex_lock(&imageGuardLock);strlcpy(name,rejectedImage,sizeof(name));pthread_mutex_unlock(&imageGuardLock);
 return name[0]?[NSString stringWithFormat:NSSENCRYPT("Thư viện không được hỗ trợ: %s. Cài lại bản gốc hoặc tắt thư viện can thiệp cho app Mizze."),name]:NSSENCRYPT("Không xác minh được thư viện của ứng dụng. Vui lòng mở lại app.");
}
static bool OwnImplementation(const char *className,const char *selector){
 Class cls=objc_getClass(className);Method method=cls?class_getInstanceMethod(cls,sel_registerName(selector)):nullptr;
 if(!method)return false;Dl_info image{};
 return dladdr((const void *)method_getImplementation(method),&image)&&image.dli_fbase==(const void *)&_mh_execute_header;
}
static bool OwnFunction(const void *fn){
 Dl_info image{};
 if(!fn||!dladdr(fn,&image)||image.dli_fbase!=(const void *)&_mh_execute_header)return false;
 return MizzeAntiDebug::CheckPrologueInstructions(fn)==0ULL;
}
#define MIZZE_OWN_IMPL(clsLit, selLit) ([&]() -> bool { \
 char _c[sizeof(clsLit)]; \
 char _s[sizeof(selLit)]; \
 static constexpr MizzeArmor::ArmorStrBox<MizzeArmor::Mix64((uint64_t)__COUNTER__ + 0x33445566ULL), sizeof(clsLit)> _ac(clsLit); \
 static constexpr MizzeArmor::ArmorStrBox<MizzeArmor::Mix64((uint64_t)__COUNTER__ + 0x778899AAULL), sizeof(selLit)> _as(selLit); \
 _ac.Decode(_c); _as.Decode(_s); \
 const bool _ok = OwnImplementation(_c, _s); \
 MizzeArmor::WipeBuffer(_c); MizzeArmor::WipeBuffer(_s); \
 return _ok; \
}())
static bool AuthenticEntryPoints(){
 if(MizzeArmor::OpaqueFalse()){
  MizzeArmor::DecoySink(0xDEAD1001ULL);
  return MIZZE_OWN_IMPL("NSApplication","runLoop:");
 }
 bool ok=true;
 MIZZE_CFF_BEGIN(1u,0x454E5452595054ULL,12u)
  case 1u:{
   if(!LoadedImagesPermitted()
      ||!OwnFunction((const void *)&MizzeIntegrityPermitted)
      ||!OwnFunction((const void *)&MizzeIntegrityCheck)
      ||!OwnFunction((const void *)&MizzeIntegrityPreflight)){ok=false;return false;}
   MIZZE_CFF_NEXT(2u);break;
  }
  case 2u:{
   if(!MIZZE_OWN_IMPL("mfb23142867","viewDidLoad")
      ||!MIZZE_OWN_IMPL("mfb23142867","m9afdca4343:")
      ||!MIZZE_OWN_IMPL("mfb23142867","m6bdca1f7bd")
      ||!MIZZE_OWN_IMPL("mfb23142867","mda19e31d6b")
      ||!MIZZE_OWN_IMPL("mfb23142867","mc2c9d8d420")
      ||!MIZZE_OWN_IMPL("mfb23142867","ma07114aabf")){ok=false;return false;}
   MIZZE_CFF_NEXT(3u);break;
  }
  case 3u:{
   if(!MIZZE_OWN_IMPL("MainApplicationDelegate","application:didFinishLaunchingWithOptions:")
      ||!MIZZE_OWN_IMPL("HUDMainApplicationDelegate","application:didFinishLaunchingWithOptions:")
      ||!MIZZE_OWN_IMPL("_0xDEADBEEE","viewDidLoad")
      ||!MIZZE_OWN_IMPL("_0xDEADBEEE","mda0fe92965")
      ||!MIZZE_OWN_IMPL("_0xDEADBEEE","m8a9f548bfa:")
      ||!MIZZE_OWN_IMPL("_0xDEADBEEE","_0xF010:phase:pointerId:")){ok=false;return false;}
   MIZZE_CFF_NEXT(4u);break;
  }
  case 4u:{
   if(!MIZZE_OWN_IMPL("_0xB1872A2","initWithFrame:")
      ||!MIZZE_OWN_IMPL("_0xB1872A2","presentModMenu")
      ||!MIZZE_OWN_IMPL("_0xB1872A2","handleTouchAtWindowPoint:phase:pointerId:")
      ||!MIZZE_OWN_IMPL("m8fb1d6","URLSession:didReceiveChallenge:completionHandler:")
      ||!MIZZE_OWN_IMPL("m8fb1d6","URLSession:task:willPerformHTTPRedirection:newRequest:completionHandler:")){ok=false;return false;}
   return ok;
  }
 MIZZE_CFF_END(0x4550u)
 return false;
}
#undef MIZZE_OWN_IMPL

namespace {
using namespace MizzeIntegrityPolicy;
std::atomic<bool> trusted{false},ready{false},running{false};
std::atomic<int> reason{Pending};
// Phase is diagnostic only and never grants authority.
std::atomic<int> phase{0};
std::atomic<unsigned long long> commandDifference{0};
std::atomic<double> nextCheck{0};
std::atomic<bool> scanCover{true};
std::atomic<double> nextCover{0};
std::atomic<bool> preflighting{false};
std::atomic<bool> initialScanAllowed{false};
std::mutex guard;
std::mutex witnessGuard;
MizzeIntegrityWitness witness{};
unsigned char measuredFile[32]={},measuredMemory[32]={},signedText[32]={};
unsigned char rsaRecoveredDigest[32]={},rsaDelta[32]={};
uint64_t envelopeSeal=0,computedSealDelta=0x494E545345414C21ULL;
unsigned long long signedBuildTag=0;
std::atomic<uint64_t> cachedDebugDelta{0ULL};
std::atomic<uint64_t> fastRuntimeDelta{0x494E5450454E4421ULL};
std::atomic<uint64_t> integrityHeartbeat{0ULL};
bool everTrusted=false,hudMode=false,watchersInstalled=false;
NSDictionary *descriptor;NSString *executable,*resource;
NSMutableArray *watches;
static constexpr uint64_t kVmK1 = MizzeArmor::Mix64(OBFUSCATION_BUILD_SEED ^ 0x564D4B31ULL);
static constexpr uint64_t kVmK2 = MizzeArmor::Mix64(OBFUSCATION_BUILD_SEED ^ 0x564D4B32ULL);
static constexpr uint64_t kVmK3 = MizzeArmor::Mix64(OBFUSCATION_BUILD_SEED ^ 0x564D4B33ULL) | 1ULL;
static constexpr uint64_t kVmExpectedSealOut =
    (MizzeArmor::Rol64(0x5A91C4E72D8B30F6ULL ^ kVmK1, 13u) + kVmK2) * kVmK3;
CVIRT_PROTECT_VALUE(kVmSealVerify, {
    _cv_::CVIRT_XOR, 0, 1,
    _cv_::CVIRT_ROT, 0, 13,
    _cv_::CVIRT_ADD, 0, 2,
    _cv_::CVIRT_MUL, 0, 3,
    _cv_::CVIRT_HALT
});
uint64_t MeasureDebuggerDelta(){
 uint64_t d = MizzeAntiDebug::MeasureDeepDelta(true);
 d |= MizzeAntiDebug::CheckPrologueInstructions((const void *)&MizzeIntegrityPermitted);
 d |= MizzeAntiDebug::CheckPrologueInstructions((const void *)&MizzeIntegrityCheck);
 d |= MizzeAntiDebug::CheckPrologueInstructions((const void *)&MizzeIntegrityPreflight);
 if (!ANTI_RE_CHECK()) d |= MizzeArmor::ArmorConst64<0x4D4F4E4954454641ULL, 0x7711223344556601ULL>::Get();
 cachedDebugDelta.store(d,std::memory_order_relaxed);
 return d;
}
dispatch_queue_t Queue(){static dispatch_queue_t q=dispatch_queue_create(ENCRYPT("com.mizze.integrity"),DISPATCH_QUEUE_SERIAL);return q;}
void RecordStartup(Reason r){
 // Local diagnostic only: no license, token, device identifier or payload.
 static int last=-1,lastPhase=-1;int currentPhase=phase.load();if(last==(int)r&&lastPhase==currentPhase)return;last=(int)r;lastPhase=currentPhase;
 NSString *cache=NSSearchPathForDirectoriesInDomains(NSCachesDirectory,NSUserDomainMask,YES).firstObject;
 if(!cache.length)return;
 [NSFileManager.defaultManager createDirectoryAtPath:cache withIntermediateDirectories:YES attributes:@{NSFileProtectionKey:NSFileProtectionCompleteUntilFirstUserAuthentication} error:nil];
 NSString *path=[cache stringByAppendingPathComponent:NSSENCRYPT("MizzeStartup.plist")];
 [@{NSSENCRYPT("version"):@1,NSSENCRYPT("reason"):@((int)r),NSSENCRYPT("phase"):@(phase.load()),NSSENCRYPT("commandDifference"):@(commandDifference.load()),NSSENCRYPT("preflight"):@(preflighting.load()),NSSENCRYPT("hud"):@(hudMode)} writeToFile:path atomically:YES];
 [NSFileManager.defaultManager setAttributes:@{NSFilePosixPermissions:@0600,NSFileProtectionKey:NSFileProtectionCompleteUntilFirstUserAuthentication} ofItemAtPath:path error:nil];
}
bool Bad(Reason r){reason.store(r);RecordStartup(r);return false;}
bool BadAt(Reason r,int p){phase.store(p);return Bad(r);}
bool String(id v){return [v isKindOfClass:NSString.class];}
bool Numeric(id v){return [v isKindOfClass:NSNumber.class]&&CFGetTypeID((__bridge CFTypeRef)v)!=CFBooleanGetTypeID();}
NSString *Digest(const void *bytes,size_t size){
 if(size>UINT32_MAX)return nil;unsigned char hash[32];CC_SHA256(bytes,(CC_LONG)size,hash);char text[64];MizzeEncodeDigest(hash,text);
 return [[NSString alloc]initWithBytes:text length:64 encoding:NSASCIIStringEncoding];
}
bool DecodeHash(NSString *s,unsigned char *out){
 if(!String(s)||s.length!=64)return false;NSData *ascii=[s dataUsingEncoding:NSASCIIStringEncoding];return ascii.length==64&&MizzeDecodeDigest((const char *)ascii.bytes,ascii.length,out);
}
bool DigestMatches(const void *bytes,size_t size,NSString *expected){
 if(size>UINT32_MAX)return false;unsigned char actual[32],signedHash[32];if(!DecodeHash(expected,signedHash))return false;
 CC_SHA256(bytes,(CC_LONG)size,actual);return MizzeDigestEqual(actual,signedHash);
}
void ClearWitness(){fastRuntimeDelta.store(0x494E54474641494CULL,std::memory_order_relaxed);std::lock_guard<std::mutex> lock(witnessGuard);witness={};}
bool Paths(){
 if(executable.length)return true;
 uint32_t size=0;_NSGetExecutablePath(NULL,&size);if(!size||size>16384)return Bad(ReadFailure);
 NSMutableData *buffer=[NSMutableData dataWithLength:size];if(_NSGetExecutablePath((char *)buffer.mutableBytes,&size))return Bad(ReadFailure);
 executable=[[NSString stringWithUTF8String:(const char *)buffer.bytes]stringByResolvingSymlinksInPath];
 if(!executable.length)return Bad(ReadFailure);resource=[[executable stringByDeletingLastPathComponent]stringByAppendingPathComponent:NSSENCRYPT("MizzeIntegrity.json")];return true;
}
bool ParseHex64(NSString *s,uint64_t &out){
 if(!String(s)||s.length!=16)return false;
 const char *p=s.UTF8String;if(!p)return false;
 uint64_t val=0;
 for(int i=0;i<16;i++){
  char ch=p[i];uint64_t nib=0;
  if(ch>='0'&&ch<='9')nib=(uint64_t)(ch-'0');
  else if(ch>='a'&&ch<='f')nib=(uint64_t)(ch-'a'+10);
  else return false;
  val=(val<<4)|nib;
 }
 out=val;return true;
}
bool LoadDescriptor(){
 if(!Paths())return false;
 NSData *data=[NSData dataWithContentsOfFile:resource];if(!data.length)return Bad(ManifestMissing);if(data.length>65536)return Bad(ManifestInvalid);
 id e=[NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
 bool headerValid=false;
 uint64_t earlyDbg=0;
 NSData *raw=nil,*sig=nil;
 id d=nil;
 NSDictionary *info=nil;
 MIZZE_CFF_BEGIN(1u, 0x4C4F414444455343ULL, 16u)
  case 1u: {
   earlyDbg = MeasureDebuggerDelta();
   headerValid = [e isKindOfClass:NSDictionary.class]
    && [e[MIZZE_ARMOR_NS("alg")] isEqual:MIZZE_ARMOR_NS("RS256")]
    && [e[MIZZE_ARMOR_NS("kid")] isEqual:MIZZE_INTEGRITY_KID]
    && String(e[MIZZE_ARMOR_NS("payload")])
    && String(e[MIZZE_ARMOR_NS("signature")])
    && ParseHex64(e[MIZZE_ARMOR_NS("seal")], envelopeSeal);
   if (!headerValid) return Bad(ManifestInvalid);
   MIZZE_CFF_NEXT(2u);
   break;
  }
  case 2u: {
   raw=[[NSData alloc]initWithBase64EncodedString:e[MIZZE_ARMOR_NS("payload")] options:0];
   sig=[[NSData alloc]initWithBase64EncodedString:e[MIZZE_ARMOR_NS("signature")] options:0];
   if(!raw.length||raw.length>49152||sig.length!=384)return Bad(ManifestInvalid);
   MIZZE_CFF_NEXT(3u);
   break;
  }
  case 3u: {
   uint8_t actualRaw[32]={};
   MizzeCrypto::SHA256(raw.bytes,raw.length,actualRaw);
   MizzeCrypto::VerifyIntegrityRSA((const uint8_t *)sig.bytes,sig.length,actualRaw,rsaRecoveredDigest,rsaDelta,earlyDbg);
   if(MizzeCrypto::FoldDelta64(rsaDelta)!=0)return Bad(SignatureInvalid);
   MIZZE_CFF_NEXT(4u);
   break;
  }
  case 4u: {
   d=[NSJSONSerialization JSONObjectWithData:raw options:0 error:nil];
   info=[NSDictionary dictionaryWithContentsOfFile:[[executable stringByDeletingLastPathComponent]stringByAppendingPathComponent:MIZZE_ARMOR_NS("Info.plist")]];
   if(![d isKindOfClass:NSDictionary.class]||![d[MIZZE_ARMOR_NS("v")]isEqual:@5]||![d[MIZZE_ARMOR_NS("aud")]isEqual:MIZZE_ARMOR_NS("mizze.integrity.v5")]||![d[MIZZE_ARMOR_NS("policy")]isEqual:MIZZE_ARMOR_NS("signed-sections-assets-and-loader-v5")]||![d[MIZZE_ARMOR_NS("bundle")]isEqual:info[MIZZE_ARMOR_NS("CFBundleIdentifier")]]||![d[MIZZE_ARMOR_NS("build")]isEqual:info[MIZZE_ARMOR_NS("CFBundleVersion")]])return Bad(BuildMismatch);
   if(![d[MIZZE_ARMOR_NS("regions")]isKindOfClass:NSArray.class]||[d[MIZZE_ARMOR_NS("regions")]count]<2||[d[MIZZE_ARMOR_NS("regions")]count]>96||![d[MIZZE_ARMOR_NS("dylibs")]isKindOfClass:NSArray.class]||!Numeric(d[MIZZE_ARMOR_NS("commandSize")])||!String(d[MIZZE_ARMOR_NS("commandSHA256")])||![d[MIZZE_ARMOR_NS("loaderRegions")]isKindOfClass:NSArray.class]||[d[MIZZE_ARMOR_NS("loaderRegions")]count]>32||!String(d[MIZZE_ARMOR_NS("textSHA256")])||![d[MIZZE_ARMOR_NS("normalizationRanges")]isKindOfClass:NSArray.class]||![d[MIZZE_ARMOR_NS("textGaps")]isKindOfClass:NSArray.class]||!String(d[MIZZE_ARMOR_NS("gapsSHA256")])||!String(d[MIZZE_ARMOR_NS("infoSHA256")])||!String(d[MIZZE_ARMOR_NS("iconSHA256")])||!String(d[MIZZE_ARMOR_NS("fontSHA256")])||![d[MIZZE_ARMOR_NS("bundleFiles")]isKindOfClass:NSArray.class])return Bad(ManifestInvalid);
   descriptor=d;signedBuildTag=0;for(int i=0;i<8;i++)signedBuildTag=(signedBuildTag<<8)|rsaRecoveredDigest[i];return signedBuildTag!=0;
  }
 MIZZE_CFF_END(0x4C44ULL)
 return false;
}
uint32_t ReadBE32(const uint8_t *p){return (uint32_t(p[0])<<24)|(uint32_t(p[1])<<16)|(uint32_t(p[2])<<8)|uint32_t(p[3]);}
bool VerifyCodeDirectory(NSData *file,uint64_t sigOff,uint64_t sigSize){
 if(!sigOff||sigSize<48||sigOff>file.length||sigSize>file.length-sigOff)return false;
 const uint8_t *base=(const uint8_t *)file.bytes+sigOff;
 if(ReadBE32(base)!=0xfade0cc0u)return false;
 uint32_t total=ReadBE32(base+4),count=ReadBE32(base+8);
 if(total<12||total>sigSize||count==0||count>32||12+count*8>total)return false;
 // TrollStore CoreTrust bypass embeds an extra Apple template CodeDirectory alongside
 // the app's own CodeDirectory, and may use 4KB (shift 12) or 16KB (shift 14) pages.
 for(uint32_t i=0;i<count;i++){
  uint32_t off=ReadBE32(base+12+i*8+4);
  if(off+44>total)continue;
  const uint8_t *cd=base+off;
  if(ReadBE32(cd)!=0xfade0c02u)continue;
  uint32_t cdSize=ReadBE32(cd+4);
  if(cdSize<44||off+cdSize>total)continue;
  uint32_t hashOff=ReadBE32(cd+16),nSpecial=ReadBE32(cd+24),nCode=ReadBE32(cd+28),codeLimit=ReadBE32(cd+32);
  uint8_t hashSize=cd[36],hashType=cd[37],pageShift=cd[39];
  if(!((hashType==2&&hashSize==32)||(hashType==1&&hashSize==20)))continue;
  if(!(pageShift==12||pageShift==14)||nCode==0)continue;
  if(codeLimit>sigOff||(sigOff-codeLimit)>=16)continue;
  if(hashOff<uint64_t(nSpecial)*hashSize||hashOff+uint64_t(nCode)*hashSize>cdSize)continue;
  const size_t pageSize=size_t(1)<<pageShift;
  bool pagesMatch=true;
  const uint32_t stride=nCode>32?(nCode/16u):1u;
  for(uint32_t pg=0;pg<nCode;){
   size_t pStart=size_t(pg)*pageSize;if(pStart>=codeLimit)break;
   size_t pLen=(codeLimit-pStart)<pageSize?size_t(codeLimit-pStart):pageSize;
   uint8_t ph[32]={};
   if(hashType==2)MizzeCrypto::SHA256((const uint8_t *)file.bytes+pStart,pLen,ph);
   else CC_SHA1((const uint8_t *)file.bytes+pStart,(CC_LONG)pLen,ph);
   if(memcmp(cd+hashOff+size_t(pg)*hashSize,ph,hashSize)!=0){pagesMatch=false;break;}
   if(pg<15u)pg++;
   else if(pg+4u<nCode){
    uint32_t next=pg+stride;
    if(next>=nCode-4u)next=nCode-4u;
    pg=next>pg?next:pg+1u;
   } else pg++;
  }
  if(pagesMatch)return true;
 }
 return false;
}
bool CanonicalInfoDigest(NSDictionary *info,uint8_t out[32]){
 if(![info isKindOfClass:NSDictionary.class])return false;
 NSString *disp=String(info[MIZZE_ARMOR_NS("CFBundleDisplayName")])?info[MIZZE_ARMOR_NS("CFBundleDisplayName")]:@"";
 NSString *name=String(info[MIZZE_ARMOR_NS("CFBundleName")])?info[MIZZE_ARMOR_NS("CFBundleName")]:@"";
 NSString *bid=String(info[MIZZE_ARMOR_NS("CFBundleIdentifier")])?info[MIZZE_ARMOR_NS("CFBundleIdentifier")]:@"";
 NSString *exec=String(info[MIZZE_ARMOR_NS("CFBundleExecutable")])?info[MIZZE_ARMOR_NS("CFBundleExecutable")]:@"";
 NSString *ver=String(info[MIZZE_ARMOR_NS("CFBundleVersion")])?info[MIZZE_ARMOR_NS("CFBundleVersion")]:@"";
 NSString *prin=String(info[MIZZE_ARMOR_NS("NSPrincipalClass")])?info[MIZZE_ARMOR_NS("NSPrincipalClass")]:@"";
 int hasATS=(info[MIZZE_ARMOR_NS("NSAppTransportSecurity")]!=nil)?1:0;
 int hasEnv=(info[MIZZE_ARMOR_NS("LSEnvironment")]!=nil)?1:0;
 NSString *canon=[NSString stringWithFormat:MIZZE_ARMOR_NS("mizze.info.v5|%@|%@|%@|%@|%@|%@|%d|%d"),disp,name,bid,exec,ver,prin,hasATS,hasEnv];
 NSData *utf8=[canon dataUsingEncoding:NSUTF8StringEncoding];
 if(!utf8.length)return false;
 MizzeCrypto::SHA256(utf8.bytes,utf8.length,out);
 return true;
}
bool VerifyBundleAssets(uint8_t infoDigest[32],uint8_t iconDigest[32],uint8_t fontDigest[32],int &subPhase){
 NSString *bundleDir=[executable stringByDeletingLastPathComponent];
 NSArray<NSString *> *entries=[NSFileManager.defaultManager contentsOfDirectoryAtPath:bundleDir error:nil];
 if(!entries.count){subPhase=41;return false;}
 for(NSString *entry in entries){
  if([entry hasPrefix:@"."])continue;
  NSString *lower=entry.lowercaseString;
  // Block injected dylibs/frameworks/debs inside .app while allowing TrollStore & iOS installer metadata
  if([lower hasSuffix:MIZZE_ARMOR_NS(".dylib")]||[lower hasSuffix:MIZZE_ARMOR_NS(".deb")]||[lower hasSuffix:MIZZE_ARMOR_NS(".so")]||[lower hasSuffix:MIZZE_ARMOR_NS(".framework")]||[lower isEqualToString:MIZZE_ARMOR_NS("frameworks")]||[lower isEqualToString:MIZZE_ARMOR_NS("plugins")]||[lower isEqualToString:MIZZE_ARMOR_NS("dylibs")]||[lower isEqualToString:MIZZE_ARMOR_NS("tweaks")]){
   subPhase=41;return false;
  }
 }
 NSDictionary *info=[NSDictionary dictionaryWithContentsOfFile:[bundleDir stringByAppendingPathComponent:MIZZE_ARMOR_NS("Info.plist")]];
 NSData *iconBytes=[NSData dataWithContentsOfFile:[bundleDir stringByAppendingPathComponent:MIZZE_ARMOR_NS("icon.png")]];
 NSData *fontBytes=[NSData dataWithContentsOfFile:[bundleDir stringByAppendingPathComponent:MIZZE_ARMOR_NS("Tektur.ttf")]];
 if(!CanonicalInfoDigest(info,infoDigest)||!iconBytes.length||!fontBytes.length){subPhase=42;return false;}
 MizzeCrypto::SHA256(iconBytes.bytes,iconBytes.length,iconDigest);
 MizzeCrypto::SHA256(fontBytes.bytes,fontBytes.length,fontDigest);
 uint8_t expInfo[32],expIcon[32],expFont[32];
 if(!DecodeHash(descriptor[MIZZE_ARMOR_NS("infoSHA256")],expInfo)||!DecodeHash(descriptor[MIZZE_ARMOR_NS("iconSHA256")],expIcon)||!DecodeHash(descriptor[MIZZE_ARMOR_NS("fontSHA256")],expFont)){subPhase=42;return false;}
 if(memcmp(infoDigest,expInfo,32)!=0||memcmp(iconDigest,expIcon,32)!=0||memcmp(fontDigest,expFont,32)!=0){subPhase=42;return false;}
 return true;
}
bool ReadSelf(uintptr_t address,void *output,size_t length){
 if(!output||!length||length>16*1024*1024)return false;
 vm_size_t got=0;
 return vm_read_overwrite(mach_task_self(),(vm_address_t)address,(vm_size_t)length,(vm_address_t)output,&got)==KERN_SUCCESS&&got==length;
}
bool ReadMemoryTextAndCstring(NSString **hash,uint8_t memTextDigest[32],uint8_t memCstringDigest[32]){
 mach_header_64 h{};uintptr_t base=(uintptr_t)&_mh_execute_header;
 if(!ReadSelf(base,&h,sizeof(h))||h.magic!=MH_MAGIC_64||h.cputype!=CPU_TYPE_ARM64||h.ncmds>512||h.sizeofcmds>1024*1024)return Bad(MemoryUnavailable);
 NSMutableData *commands=[NSMutableData dataWithLength:h.sizeofcmds];if(!ReadSelf(base+sizeof(h),commands.mutableBytes,commands.length))return Bad(MemoryUnavailable);
 size_t cursor=0;uint64_t textBase=0,textAddress=0,textLength=0,cstrAddress=0,cstrLength=0;
 for(uint32_t i=0;i<h.ncmds;i++){
  if(cursor+sizeof(load_command)>commands.length)return Bad(MemoryUnavailable);const auto *c=(const load_command *)((const uint8_t *)commands.bytes+cursor);
  if(c->cmdsize<sizeof(*c)||c->cmdsize>commands.length-cursor)return Bad(MemoryUnavailable);
  if(c->cmd==LC_SEGMENT_64){if(c->cmdsize<sizeof(segment_command_64))return Bad(MemoryUnavailable);const auto *seg=(const segment_command_64 *)c;if(seg->nsects>(c->cmdsize-sizeof(*seg))/sizeof(section_64))return Bad(MemoryUnavailable);
   if(!strncmp(seg->segname,"__TEXT",16)){textBase=seg->vmaddr;const auto *s=(const section_64 *)(seg+1);
    for(uint32_t j=0;j<seg->nsects;j++){
     if(!strncmp(s[j].sectname,"__text",16)){textAddress=s[j].addr;textLength=s[j].size;}
     else if(!strncmp(s[j].sectname,"__cstring",16)){cstrAddress=s[j].addr;cstrLength=s[j].size;}
    }
   }
  }cursor+=c->cmdsize;
 }
 if(!textLength||textLength>16*1024*1024||textAddress<textBase||!cstrLength||cstrLength>16*1024*1024||cstrAddress<textBase)return Bad(MemoryUnavailable);
 NSMutableData *bytes=[NSMutableData dataWithLength:(NSUInteger)textLength];if(!ReadSelf(base+(uintptr_t)(textAddress-textBase),bytes.mutableBytes,bytes.length))return Bad(MemoryUnavailable);
 MizzeCrypto::SHA256(bytes.bytes,bytes.length,memTextDigest);
 *hash=Digest(bytes.bytes,bytes.length);
 NSMutableData *cbytes=[NSMutableData dataWithLength:(NSUInteger)cstrLength];if(!ReadSelf(base+(uintptr_t)(cstrAddress-textBase),cbytes.mutableBytes,cbytes.length))return Bad(MemoryUnavailable);
 MizzeCrypto::SHA256(cbytes.bytes,cbytes.length,memCstringDigest);
 return true;
}
bool VerifyLoaderCommands(NSData *file,NSArray *ranges,uint64_t size){
 if(size>file.length-sizeof(mach_header_64)||size>1024*1024||![descriptor[NSSENCRYPT("commandSHA256")]length])return BadAt(FileLayout,3);
 std::vector<unsigned char> commands((size_t)size);MizzeCanonicalRange actualRanges[128];size_t actualSize=0,actualCount=0;
 if(!MizzeCanonicalLoadCommands((const unsigned char *)file.bytes,file.length,commands.data(),commands.size(),actualSize,actualRanges,128,actualCount)||actualSize!=size||ranges.count!=actualCount)return BadAt(FileLayout,3);
 for(size_t i=0;i<actualCount;i++){
  id item=ranges[i];if(![item isKindOfClass:NSArray.class]||[item count]!=2||!Numeric(item[0])||!Numeric(item[1])||[item[0]unsignedLongLongValue]!=actualRanges[i].offset||[item[1]unsignedLongLongValue]!=actualRanges[i].length)return BadAt(ManifestInvalid,3);
 }
 if(!DigestMatches(commands.data(),commands.size(),descriptor[NSSENCRYPT("commandSHA256")])){
  commandDifference.store(0);
  id encoded=descriptor[NSSENCRYPT("commandBytes")];NSData *expected=String(encoded)?[[NSData alloc]initWithBase64EncodedString:encoded options:0]:nil;
  if(expected.length==commands.size()&&DigestMatches(expected.bytes,expected.length,descriptor[NSSENCRYPT("commandSHA256")])){
   const uint8_t *a=commands.data(),*b=(const uint8_t *)expected.bytes;
   for(size_t i=0;i<commands.size();i++)if(a[i]!=b[i]){commandDifference.store(i+sizeof(mach_header_64));break;}
  }return BadAt(SectionChanged,31);
 }
 for(id r in descriptor[NSSENCRYPT("loaderRegions")]){
  if(![r isKindOfClass:NSDictionary.class]||!Numeric(r[NSSENCRYPT("offset")])||!Numeric(r[NSSENCRYPT("size")])||!String(r[NSSENCRYPT("sha256")]))return BadAt(ManifestInvalid,3);
  uint64_t offset=[r[NSSENCRYPT("offset")]unsignedLongLongValue],length=[r[NSSENCRYPT("size")]unsignedLongLongValue];
  if(!length||offset>file.length||length>file.length-offset)return BadAt(FileLayout,3);
  if(!DigestMatches((const uint8_t *)file.bytes+offset,(size_t)length,r[NSSENCRYPT("sha256")])){commandDifference.store(offset);return BadAt(SectionChanged,32);}
 }return true;
}
bool Validate(){
 double now=CACurrentMediaTime();
 bool fullScan=false;
 NSData *file=nil;
 NSMutableDictionary *sections=nil;
 NSMutableArray *dylibs=nil;
 uint64_t codeEnd=0,codeSigSize=0;
 uint8_t infoDigest[32]={},iconDigest[32]={},fontDigest[32]={};
 bool sawText=false,sawCstr=false,sawCfstr=false;
 NSString *fileText=nil,*expectedCstrHex=nil;
 uint8_t fileCfstrDigest[32]={};
 uint8_t memGapsDigest[32]={},expGapsDigest[32]={};
 NSString *memory=nil;
 uint8_t memTextDigest[32]={},memCstrDigest[32]={},expCstrDigest[32]={};
 int livePhase=0;

 MIZZE_CFF_BEGIN(1u, 0x56414C49444154ULL, 16u)
  case 1u: {
   if(!AuthenticEntryPoints())return BadAt(DependencyChanged,0);
   fullScan=!everTrusted||scanCover.exchange(false)||now>=nextCover.load();
   livePhase=1;if(!LoadDescriptor()){phase.store(livePhase);return false;}
   livePhase=2;file=[NSData dataWithContentsOfFile:executable options:NSDataReadingMappedIfSafe error:nil];
   if(file.length<sizeof(mach_header_64))return BadAt(ReadFailure,livePhase);
   MIZZE_CFF_NEXT(2u);
   break;
  }
  case 2u: {
   const auto *h=(const mach_header_64 *)file.bytes;
   if(h->magic!=MH_MAGIC_64||h->cputype!=CPU_TYPE_ARM64||h->filetype!=MH_EXECUTE||h->ncmds>512||h->sizeofcmds>file.length-sizeof(*h))return BadAt(FileLayout,livePhase);
   sections=[NSMutableDictionary dictionary];dylibs=[NSMutableArray array];
   size_t cursor=sizeof(*h),end=cursor+h->sizeofcmds;
   for(uint32_t i=0;i<h->ncmds;i++){
    if(cursor+sizeof(load_command)>end)return BadAt(FileLayout,livePhase);const auto *c=(const load_command *)((const uint8_t *)file.bytes+cursor);if(c->cmdsize<sizeof(*c)||c->cmdsize>end-cursor)return BadAt(FileLayout,livePhase);
    if(c->cmd==LC_SEGMENT_64){if(c->cmdsize<sizeof(segment_command_64))return BadAt(FileLayout,livePhase);const auto *seg=(const segment_command_64 *)c;if(seg->nsects>(c->cmdsize-sizeof(*seg))/sizeof(section_64))return BadAt(FileLayout,livePhase);const auto *s=(const section_64 *)(seg+1);
     for(uint32_t j=0;j<seg->nsects;j++){char segment[17]={},name[17]={};memcpy(segment,s[j].segname,16);memcpy(name,s[j].sectname,16);NSString *id=[NSString stringWithFormat:NSSENCRYPT("%s/%s"),segment,name];if(sections[id])return BadAt(FileLayout,livePhase);sections[id]=@{MIZZE_ARMOR_NS("offset"):@(s[j].offset),MIZZE_ARMOR_NS("size"):@(s[j].size),MIZZE_ARMOR_NS("address"):@(s[j].addr)};}
    }else if(c->cmd==LC_UUID){if(c->cmdsize!=sizeof(uuid_command))return BadAt(FileLayout,livePhase);
    }else if(c->cmd==LC_CODE_SIGNATURE){if(c->cmdsize!=sizeof(linkedit_data_command))return BadAt(FileLayout,livePhase);codeEnd=((const linkedit_data_command *)c)->dataoff;codeSigSize=((const linkedit_data_command *)c)->datasize;
    }else if(c->cmd==LC_LOAD_DYLIB||c->cmd==LC_LOAD_WEAK_DYLIB||c->cmd==LC_REEXPORT_DYLIB||c->cmd==LC_LOAD_UPWARD_DYLIB){if(c->cmdsize<sizeof(dylib_command))return BadAt(FileLayout,livePhase);uint32_t offset=((const dylib_command *)c)->dylib.name.offset;if(offset>=c->cmdsize)return BadAt(FileLayout,livePhase);const char *bytes=(const char *)c+offset;size_t length=strnlen(bytes,c->cmdsize-offset);if(length==c->cmdsize-offset)return BadAt(FileLayout,livePhase);NSString *name=[[NSString alloc]initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];if(!name)return BadAt(FileLayout,livePhase);[dylibs addObject:name];}
    cursor+=c->cmdsize;
   }
   if(!codeEnd||codeEnd>file.length)return BadAt(FileLayout,livePhase);
   int assetPhase=41;
   if(!VerifyBundleAssets(infoDigest,iconDigest,fontDigest,assetPhase))return BadAt(SectionChanged,assetPhase);
   if(!VerifyCodeDirectory(file,codeEnd,codeSigSize))return BadAt(SignatureInvalid,livePhase);
   livePhase=3;if(h->sizeofcmds!=[descriptor[MIZZE_ARMOR_NS("commandSize")]unsignedLongLongValue]||!VerifyLoaderCommands(file,descriptor[MIZZE_ARMOR_NS("normalizationRanges")],h->sizeofcmds))return false;
   if(![dylibs isEqual:descriptor[MIZZE_ARMOR_NS("dylibs")]])return BadAt(DependencyChanged,livePhase);
   MIZZE_CFF_NEXT(3u);
   break;
  }
  case 3u: {
   livePhase=43;
   for(id r in descriptor[MIZZE_ARMOR_NS("regions")]){
    if(![r isKindOfClass:NSDictionary.class]||!String(r[MIZZE_ARMOR_NS("name")])||!String(r[MIZZE_ARMOR_NS("sha256")])||[r[MIZZE_ARMOR_NS("sha256")]length]!=64||!Numeric(r[MIZZE_ARMOR_NS("size")]))return BadAt(ManifestInvalid,livePhase);
    NSDictionary *actual=sections[r[MIZZE_ARMOR_NS("name")]];if(!actual||![actual[MIZZE_ARMOR_NS("size")]isEqual:r[MIZZE_ARMOR_NS("size")]]||![actual[MIZZE_ARMOR_NS("offset")]isEqual:r[MIZZE_ARMOR_NS("offset")]]||![actual[MIZZE_ARMOR_NS("address")]isEqual:r[MIZZE_ARMOR_NS("address")]])return BadAt(SectionChanged,livePhase);
    uint64_t size=[actual[MIZZE_ARMOR_NS("size")]unsignedLongLongValue],offset=[actual[MIZZE_ARMOR_NS("offset")]unsignedLongLongValue];if(!size||offset>file.length||size>file.length-offset)return BadAt(FileLayout,livePhase);
    if([r[MIZZE_ARMOR_NS("name")]isEqual:MIZZE_ARMOR_NS("__TEXT/__text")]){sawText=true;fileText=Digest((const uint8_t *)file.bytes+offset,(size_t)size);}
    if([r[MIZZE_ARMOR_NS("name")]isEqual:MIZZE_ARMOR_NS("__TEXT/__cstring")]){sawCstr=true;expectedCstrHex=r[MIZZE_ARMOR_NS("sha256")];}
    if([r[MIZZE_ARMOR_NS("name")]isEqual:MIZZE_ARMOR_NS("__DATA_CONST/__cfstring")]){sawCfstr=true;MizzeCrypto::SHA256((const uint8_t *)file.bytes+offset,(size_t)size,fileCfstrDigest);}
    if(!fullScan&&[r[MIZZE_ARMOR_NS("startupOnly")]isEqual:@YES]&&![r[MIZZE_ARMOR_NS("name")]isEqual:MIZZE_ARMOR_NS("__DATA_CONST/__cfstring")])continue;
    if(!DigestMatches((const uint8_t *)file.bytes+offset,(size_t)size,r[MIZZE_ARMOR_NS("sha256")]))return BadAt(SectionChanged,livePhase);
   }
   if(!sawText||!sawCstr||!sawCfstr)return BadAt(ManifestInvalid,livePhase);
   MIZZE_CFF_NEXT(4u);
   break;
  }
  case 4u: {
   livePhase=44;
   uintptr_t liveBase=(uintptr_t)&_mh_execute_header;
   MizzeCrypto::SHA256Ctx gapsCtx;MizzeCrypto::SHA256Init(gapsCtx);
   for(id g in descriptor[MIZZE_ARMOR_NS("textGaps")]){
    if(![g isKindOfClass:NSDictionary.class]||!Numeric(g[MIZZE_ARMOR_NS("offset")])||!Numeric(g[MIZZE_ARMOR_NS("size")])||!Numeric(g[MIZZE_ARMOR_NS("rva")])||!String(g[MIZZE_ARMOR_NS("sha256")]))return BadAt(ManifestInvalid,livePhase);
    uint64_t goff=[g[MIZZE_ARMOR_NS("offset")]unsignedLongLongValue],glen=[g[MIZZE_ARMOR_NS("size")]unsignedLongLongValue],grva=[g[MIZZE_ARMOR_NS("rva")]unsignedLongLongValue];
    if(!glen||glen>4*1024*1024||goff>file.length||glen>file.length-goff)return BadAt(FileLayout,livePhase);
    if(!DigestMatches((const uint8_t *)file.bytes+goff,(size_t)glen,g[MIZZE_ARMOR_NS("sha256")]))return BadAt(SectionChanged,livePhase);
    std::vector<uint8_t> liveGap((size_t)glen);
    if(!ReadSelf(liveBase+(uintptr_t)grva,liveGap.data(),liveGap.size()))return BadAt(MemoryUnavailable,livePhase);
    if(!DigestMatches(liveGap.data(),liveGap.size(),g[MIZZE_ARMOR_NS("sha256")]))return BadAt(MemoryChanged,livePhase);
    MizzeCrypto::SHA256Update(gapsCtx,liveGap.data(),liveGap.size());
   }
   MizzeCrypto::SHA256Final(gapsCtx,memGapsDigest);
   if(!DecodeHash(descriptor[MIZZE_ARMOR_NS("gapsSHA256")],expGapsDigest)||memcmp(memGapsDigest,expGapsDigest,32)!=0)return BadAt(MemoryChanged,livePhase);
   MIZZE_CFF_NEXT(5u);
   break;
  }
  case 5u: {
   livePhase=5;
   if(!ReadMemoryTextAndCstring(&memory,memTextDigest,memCstrDigest)){phase.store(livePhase);return false;}
   if(!DecodeHash(expectedCstrHex,expCstrDigest)||memcmp(memCstrDigest,expCstrDigest,32)!=0)return BadAt(MemoryChanged,livePhase);
   if(![fileText isEqual:descriptor[MIZZE_ARMOR_NS("textSHA256")]])return BadAt(SectionChanged,livePhase);
   if(![memory isEqual:descriptor[MIZZE_ARMOR_NS("textSHA256")]])return BadAt(MemoryChanged,livePhase);
   livePhase=6;if(!DecodeHash(descriptor[MIZZE_ARMOR_NS("textSHA256")],signedText)||!DecodeHash(fileText,measuredFile)||!DecodeHash(memory,measuredMemory))return BadAt(ManifestInvalid,livePhase);
   if(!signedBuildTag)return BadAt(ManifestInvalid,livePhase);
   MIZZE_CFF_NEXT(6u);
   break;
  }
  case 6u: {
   MIZZE_ARMOR_DECODE_CSTR(sealPrefix, "mizze.seal.v5|");
   uint8_t sealInput[270];
   memcpy(sealInput, sealPrefix, 14);
   memset(sealPrefix, 0, sizeof(sealPrefix));
   memcpy(sealInput+14,rsaRecoveredDigest,32);
   memcpy(sealInput+46,memTextDigest,32);
   memcpy(sealInput+78,memGapsDigest,32);
   memcpy(sealInput+110,memCstrDigest,32);
   memcpy(sealInput+142,fileCfstrDigest,32);
   memcpy(sealInput+174,infoDigest,32);
   memcpy(sealInput+206,iconDigest,32);
   memcpy(sealInput+238,fontDigest,32);
   uint8_t sealKey[32]={};MizzeCrypto::SHA256(sealInput,sizeof(sealInput),sealKey);
   const uint64_t brandDelta=MizzeBrandGuard::VerifyBundleDelta()|MizzeBrandGuard::CurrentDelta();
   const uint64_t dbgDelta=MeasureDebuggerDelta();
   if(brandDelta!=0)return BadAt(SectionChanged,46);
   if(dbgDelta!=0)return BadAt(SectionChanged,47);
   const uint64_t unsealedCandidate=envelopeSeal^MizzeCrypto::ReadLE64(sealKey)^MizzeCrypto::FoldDelta64(rsaDelta)^brandDelta^dbgDelta;
   const uint64_t mbaDelta=MizzeArmor::VerifySealedMagicNoLiteral(unsealedCandidate);
   const uint64_t vmOut=kVmSealVerify.run(
       unsealedCandidate,
       MizzeArmor::ArmorConst64<kVmK1, 0x564D4B314141ULL>::Get(),
       MizzeArmor::ArmorConst64<kVmK2, 0x564D4B324242ULL>::Get(),
       MizzeArmor::ArmorConst64<kVmK3, 0x564D4B334343ULL>::Get());
   const uint64_t vmDelta=vmOut^MizzeArmor::ArmorConst64<kVmExpectedSealOut, 0x564D45585031ULL>::Get();
   computedSealDelta=MizzeArmor::Barrier(mbaDelta|vmDelta|MizzeArmor::OpaqueZero());
   if(computedSealDelta!=0ULL)return BadAt(SignatureInvalid,livePhase);
   if(fullScan)nextCover.store(now+10);
   phase.store(0);reason.store(Valid);RecordStartup(Valid);return true;
  }
 MIZZE_CFF_END(0x56414CULL)
 return false;
}
void CheckAsync();
void InstallWatches(){
 if(watchersInstalled)return;watchersInstalled=true;watches=[NSMutableArray array];
 NSString *bundleDir=[executable stringByDeletingLastPathComponent];
 NSArray *watchPaths=@[executable,resource,[bundleDir stringByAppendingPathComponent:NSSENCRYPT("Info.plist")],[bundleDir stringByAppendingPathComponent:MIZZE_INLINE_NS("icon.png")]];
 for(NSString *path in watchPaths){int fd=open(path.fileSystemRepresentation,O_EVTONLY);if(fd<0)continue;
  dispatch_source_t watch=dispatch_source_create(DISPATCH_SOURCE_TYPE_VNODE,fd,DISPATCH_VNODE_WRITE|DISPATCH_VNODE_DELETE|DISPATCH_VNODE_RENAME|DISPATCH_VNODE_EXTEND|DISPATCH_VNODE_REVOKE,Queue());if(!watch){close(fd);continue;}
  [watches addObject:watch];dispatch_source_set_event_handler(watch,^{ClearWitness();trusted.store(false);scanCover.store(true);nextCheck.store(0);CheckAsync();});dispatch_source_set_cancel_handler(watch,^{close(fd);});dispatch_resume(watch);
 }
}
BOOL PerformCheck(){bool ok=false,notify=false;{
 std::lock_guard<std::mutex> lock(guard);bool old=trusted.load();int previous=reason.load();
 memset(measuredFile,0,32);memset(measuredMemory,0,32);memset(signedText,0,32);
 memset(rsaRecoveredDigest,0,32);memset(rsaDelta,0,32);
 envelopeSeal=0;computedSealDelta=0x494E545345414C21ULL;signedBuildTag=0;
 if(!ANTI_RE_INIT())ok=Bad(MemoryChanged);
 else{@try{ok=Validate();}@catch(NSException *error){ok=Bad(ReadFailure);}}
 Reason r=(Reason)reason.load();notify=!ready.load()||old!=ok||previous!=(int)r;
 trusted.store(ok);ready.store(true);
 integrityHeartbeat.fetch_add(1ULL,std::memory_order_relaxed);
 if(ok){
  MizzeIntegrityWitness value{};
  value.buildTag=signedBuildTag;
  value.checkedAt=CACurrentMediaTime();
  value.expiresAt=value.checkedAt+3;
  const uint64_t secDelta=computedSealDelta|MizzeBrandGuard::PoisonAtom().load(std::memory_order_relaxed)|cachedDebugDelta.load(std::memory_order_relaxed);
  value.runtimeMagic=MizzeWitnessDomainAnchor(value.buildTag,value.checkedAt)^secDelta;
  memcpy(value.expected,signedText,32);memcpy(value.file,measuredFile,32);memcpy(value.memory,measuredMemory,32);
  if(secDelta==0ULL&&MizzeWitnessValid(value,value.checkedAt)){
   std::lock_guard<std::mutex> lock(witnessGuard);witness=value;
   fastRuntimeDelta.store(secDelta,std::memory_order_relaxed);
   everTrusted=true;InstallWatches();
  }else{ok=false;trusted.store(false);ClearWitness();}
 }else ClearWitness();
 nextCheck.store(CACurrentMediaTime()+1);
 }if(notify)dispatch_async(dispatch_get_main_queue(),^{[[NSNotificationCenter defaultCenter]postNotificationName:NSSENCRYPT("MizzeIntegrityStateChanged") object:nil];});return ok;}
void CheckAsync(){if(!initialScanAllowed.load())return;bool expected=false;if(!running.compare_exchange_strong(expected,true))return;dispatch_async(Queue(),^{@autoreleasepool{PerformCheck();}running.store(false);});}
}
BOOL MizzeIntegrityCheck(){return PerformCheck();}
BOOL MizzeIntegrityPreflight(BOOL hud){hudMode=hud;initialScanAllowed.store(true);preflighting.store(true);BOOL ok=PerformCheck();preflighting.store(false);return ContinueStartup(hud,ok,(Reason)reason.load());}
BOOL MizzeIntegrityReady(){return ready.load();}
BOOL MizzeIntegrityIsChecking(){const int r=reason.load();return running.load()&&(r==Pending||r==Valid);}
void MizzeIntegrityCopyWitness(MizzeIntegrityWitness *out){if(!out)return;*out={};double now=CACurrentMediaTime();if(now>=nextCheck.load(std::memory_order_relaxed))CheckAsync();const uint64_t inlineGuard=MizzeAntiDebug::CheckHardwareDebugRegisters()|MizzeAntiDebug::CheckPrologueInstructions((const void *)&MizzeIntegrityPermitted);if(MizzeBrandGuard::PoisonAtom().load(std::memory_order_relaxed)!=0||cachedDebugDelta.load(std::memory_order_relaxed)!=0||inlineGuard!=0ULL)return;std::lock_guard<std::mutex> lock(witnessGuard);if(MizzeWitnessValid(witness,now))*out=witness;else fastRuntimeDelta.store(0x494E54474641494CULL,std::memory_order_relaxed);}
uint64_t MizzeIntegrityRuntimeDelta(){return fastRuntimeDelta.load(std::memory_order_relaxed)|MizzeBrandGuard::PoisonAtom().load(std::memory_order_relaxed)|cachedDebugDelta.load(std::memory_order_relaxed);}
BOOL MizzeIntegrityPermitted(){MizzeIntegrityWitness value{};MizzeIntegrityCopyWitness(&value);const uint64_t inlineGuard=MizzeAntiDebug::CheckHardwareDebugRegisters()|(ANTI_RE_CHECK()?0ULL:0x4D4F4E4954454641ULL);if(inlineGuard!=0ULL)cachedDebugDelta.fetch_or(inlineGuard,std::memory_order_relaxed);return inlineGuard==0ULL&&MizzeWitnessValid(value,CACurrentMediaTime())&&MizzeBrandGuard::PoisonAtom().load(std::memory_order_relaxed)==0&&cachedDebugDelta.load(std::memory_order_relaxed)==0;}
static NSString *IntegrityMessageBody(){switch((Reason)reason.load()){
 case Pending:return NSSENCRYPT("Đang kiểm tra ứng dụng…");
 case ManifestMissing:return NSSENCRYPT("Thiếu tệp bảo vệ. Vui lòng cài lại bản đầy đủ.");
 case ManifestInvalid:case SignatureInvalid:return NSSENCRYPT("Tệp bảo vệ không hợp lệ. Vui lòng cài lại.");
 case BuildMismatch:return NSSENCRYPT("Tệp bảo vệ không khớp phiên bản ứng dụng.");
 case ReadFailure:case FileLayout:return NSSENCRYPT("Không đọc được tệp ứng dụng.");
 case DependencyChanged:return ImageAdmissionMessage();
 case SectionChanged:if(phase.load()==31)return [[NSSENCRYPT("Lệnh nạp không khớp (L31/") stringByAppendingString:@(commandDifference.load()).stringValue] stringByAppendingString:NSSENCRYPT(").")];if(phase.load()==32)return NSSENCRYPT("Dữ liệu liên kết không khớp (L32).");if(phase.load()>=41&&phase.load()<=49)return [[NSSENCRYPT("Vùng dữ liệu ứng dụng không khớp (F04/") stringByAppendingString:@(phase.load()).stringValue] stringByAppendingString:NSSENCRYPT(").")];return phase.load()==3?NSSENCRYPT("Cấu trúc nạp ứng dụng không khớp (L03)."):NSSENCRYPT("Vùng dữ liệu ứng dụng không khớp (F04).");
 case MemoryChanged:return NSSENCRYPT("Vùng mã đang chạy không khớp (M05).");
 case MemoryUnavailable:return NSSENCRYPT("Không kiểm tra được vùng mã đang chạy.");
 default:return @"";
 }}
NSString *MizzeIntegrityBuildIdentity(){return @"MK29";}
NSString *MizzeIntegrityMessage(){NSString *text=IntegrityMessageBody();return text.length?[[text stringByAppendingString:@" · "]stringByAppendingString:MizzeIntegrityBuildIdentity()]:text;}
void MizzeIntegrityStart(BOOL hud){static dispatch_once_t once;dispatch_once(&once,^{hudMode=hud;
 // Start after the first UI turn, as in the working Black launcher.
 dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.2*NSEC_PER_SEC)),dispatch_get_main_queue(),^{initialScanAllowed.store(true);CheckAsync();});
 NSTimer *timer=[NSTimer timerWithTimeInterval:1 repeats:YES block:^(NSTimer *t){CheckAsync();}];[[NSRunLoop mainRunLoop]addTimer:timer forMode:NSRunLoopCommonModes];
 });}
