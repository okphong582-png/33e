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
#include <cerrno>
extern "C" const struct mach_header_64 _mh_execute_header;

// Reject foreign images, including runtime dlopen, rather than only checking
// LC_LOAD_DYLIB entries in the file. Callbacks contain no Objective-C/UI work.
static pthread_mutex_t imageGuardLock=PTHREAD_MUTEX_INITIALIZER;
struct KernelImageFile {std::string canonical;MizzeKernelDependencies::Identity identity;};
static std::vector<KernelImageFile> approvedKernelFiles;
static std::atomic<unsigned long> imageRevision{0};
static char rejectedImage[128]={};
static bool ReadKernelImage(const char *path,KernelImageFile &record,MizzeKernelDependencies::Commands &commands){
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
 record={canonical,{(uint64_t)st.st_dev,(uint64_t)st.st_ino,(uint64_t)st.st_size}};return true;
}
static std::string KernelRelativePath(const std::string &name,const std::string &directory){
 const std::string prefix="@loader_path";
 if(name==prefix)return directory;
 if(name.compare(0,prefix.size()+1,prefix+"/")==0)return directory+name.substr(prefix.size());
 if(!name.empty()&&name[0]=='/')return name;
 return {};
}
bool MizzeApproveKernelLibrary(const char *path){
 KernelImageFile root;MizzeKernelDependencies::Commands commands;
 if(!ReadKernelImage(path,root,commands))return false;
 const size_t slash=root.canonical.find_last_of('/');if(slash==std::string::npos)return false;
 const std::string name=root.canonical.substr(slash);
 if(name!="/libjailbreak.dylib"&&name!="/libjailbreak.roothide.dylib")return false;
 if(root.canonical.find("/usr/lib/")==std::string::npos&&root.canonical.find("/basebin/")==std::string::npos)return false;
 const std::string directory=root.canonical.substr(0,slash);
 std::vector<KernelImageFile> approved{root};
 for(const std::string &dependency:commands.imports){
  // Dopamine declares ChOma as an actual Mach-O dependency, normally through
  // @loader_path. Never admit a loaded dylib by its basename alone.
  if(dependency.size()<15||dependency.substr(dependency.size()-15)!="/libchoma.dylib")continue;
  std::vector<std::string> candidates;
  if(dependency=="@rpath/libchoma.dylib"){
   for(const std::string &rpath:commands.rpaths){auto base=KernelRelativePath(rpath,directory);if(!base.empty())candidates.push_back(base+"/libchoma.dylib");}
  }else{auto resolved=KernelRelativePath(dependency,directory);if(!resolved.empty())candidates.push_back(resolved);}
  bool found=false;for(const auto &candidate:candidates){
   KernelImageFile file;MizzeKernelDependencies::Commands ignored;
   if(ReadKernelImage(candidate.c_str(),file,ignored)){approved.push_back(file);found=true;break;}
  }
  if(!found)return false;
 }
 pthread_mutex_lock(&imageGuardLock);approvedKernelFiles=std::move(approved);pthread_mutex_unlock(&imageGuardLock);return true;
}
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
static bool PermittedImage(const struct mach_header *header,const char *path){
 if(header==(const struct mach_header *)&_mh_execute_header)return true;
 if(!header||!path)return false;
 if(SharedCacheImage(header))return true;
 if(SystemObjCTrampolineImage(header,path))return true;
 char canonical[PATH_MAX];if(!realpath(path,canonical))return false;
 if(strstr(canonical,".app/"))return false;
 struct stat st{};if(stat(canonical,&st)||!MizzeKernelDependencies::SecureFile(S_ISREG(st.st_mode),st.st_uid,st.st_mode))return false;
 // File identity permits legitimate rootless path aliases, never a same-name copy.
 pthread_mutex_lock(&imageGuardLock);bool allowed=false;
 for(const auto &file:approvedKernelFiles)if(file.identity.Matches(st.st_dev,st.st_ino,st.st_size)){allowed=true;break;}
 pthread_mutex_unlock(&imageGuardLock);return allowed;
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
static bool AuthenticEntryPoints(){
 return LoadedImagesPermitted()&&OwnImplementation("mfb23142867","viewDidLoad")
  &&OwnImplementation("mfb23142867","m9afdca4343:")
  &&OwnImplementation("mfb23142867","m6bdca1f7bd")
  &&OwnImplementation("MainApplicationDelegate","application:didFinishLaunchingWithOptions:")
  &&OwnImplementation("HUDMainApplicationDelegate","application:didFinishLaunchingWithOptions:");
}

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
unsigned long long signedBuildTag=0;
bool everTrusted=false,hudMode=false,watchersInstalled=false;
NSDictionary *descriptor;NSString *executable,*resource;
NSMutableArray *watches;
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
void ClearWitness(){std::lock_guard<std::mutex> lock(witnessGuard);witness={};}
bool Paths(){
 if(executable.length)return true;
 uint32_t size=0;_NSGetExecutablePath(NULL,&size);if(!size||size>16384)return Bad(ReadFailure);
 NSMutableData *buffer=[NSMutableData dataWithLength:size];if(_NSGetExecutablePath((char *)buffer.mutableBytes,&size))return Bad(ReadFailure);
 executable=[[NSString stringWithUTF8String:(const char *)buffer.bytes]stringByResolvingSymlinksInPath];
 if(!executable.length)return Bad(ReadFailure);resource=[[executable stringByDeletingLastPathComponent]stringByAppendingPathComponent:NSSENCRYPT("MizzeIntegrity.json")];return true;
}
bool LoadDescriptor(){
 if(!Paths())return false;
 NSData *data=[NSData dataWithContentsOfFile:resource];if(!data.length)return Bad(ManifestMissing);if(data.length>65536)return Bad(ManifestInvalid);
 id e=[NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
 if(![e isKindOfClass:NSDictionary.class]||![e[NSSENCRYPT("alg")]isEqual:NSSENCRYPT("RS256")]||![e[NSSENCRYPT("kid")]isEqual:MIZZE_INTEGRITY_KID]||!String(e[NSSENCRYPT("payload")])||!String(e[NSSENCRYPT("signature")]))return Bad(ManifestInvalid);
 NSData *raw=[[NSData alloc]initWithBase64EncodedString:e[NSSENCRYPT("payload")] options:0],*sig=[[NSData alloc]initWithBase64EncodedString:e[NSSENCRYPT("signature")] options:0],*der=[[NSData alloc]initWithBase64EncodedString:MIZZE_INTEGRITY_PUBLIC options:0];
 if(!raw.length||raw.length>32768||sig.length!=384)return Bad(ManifestInvalid);
 SecKeyRef key=SecKeyCreateWithData((__bridge CFDataRef)der,(__bridge CFDictionaryRef)@{(__bridge id)kSecAttrKeyType:(__bridge id)kSecAttrKeyTypeRSA,(__bridge id)kSecAttrKeyClass:(__bridge id)kSecAttrKeyClassPublic,(__bridge id)kSecAttrKeySizeInBits:@3072},NULL);
 bool ok=key&&SecKeyVerifySignature(key,kSecKeyAlgorithmRSASignatureMessagePKCS1v15SHA256,(__bridge CFDataRef)raw,(__bridge CFDataRef)sig,NULL);if(key)CFRelease(key);if(!ok)return Bad(SignatureInvalid);
 id d=[NSJSONSerialization JSONObjectWithData:raw options:0 error:nil];NSDictionary *info=[NSDictionary dictionaryWithContentsOfFile:[[executable stringByDeletingLastPathComponent]stringByAppendingPathComponent:NSSENCRYPT("Info.plist")]];
 if(![d isKindOfClass:NSDictionary.class]||![d[NSSENCRYPT("v")]isEqual:@4]||![d[NSSENCRYPT("aud")]isEqual:NSSENCRYPT("mizze.integrity.v4")]||![d[NSSENCRYPT("policy")]isEqual:NSSENCRYPT("signed-sections-and-loader-v4")]||![d[NSSENCRYPT("bundle")]isEqual:info[NSSENCRYPT("CFBundleIdentifier")]]||![d[NSSENCRYPT("build")]isEqual:info[NSSENCRYPT("CFBundleVersion")]])return Bad(BuildMismatch);
 if(![d[NSSENCRYPT("regions")]isKindOfClass:NSArray.class]||[d[NSSENCRYPT("regions")]count]<2||[d[NSSENCRYPT("regions")]count]>96||![d[NSSENCRYPT("dylibs")]isKindOfClass:NSArray.class]||!Numeric(d[NSSENCRYPT("commandSize")])||!String(d[NSSENCRYPT("commandSHA256")])||![d[NSSENCRYPT("loaderRegions")]isKindOfClass:NSArray.class]||[d[NSSENCRYPT("loaderRegions")]count]>32||!String(d[NSSENCRYPT("textSHA256")])||![d[NSSENCRYPT("normalizationRanges")]isKindOfClass:NSArray.class])return Bad(ManifestInvalid);
 descriptor=d;unsigned char identity[32];CC_SHA256(raw.bytes,(CC_LONG)raw.length,identity);signedBuildTag=0;for(int i=0;i<8;i++)signedBuildTag=(signedBuildTag<<8)|identity[i];return signedBuildTag!=0;
}
bool ReadSelf(uintptr_t address,void *output,size_t length){
 if(!output||!length||length>16*1024*1024)return false;
 vm_size_t got=0;
 return vm_read_overwrite(mach_task_self(),(vm_address_t)address,(vm_size_t)length,(vm_address_t)output,&got)==KERN_SUCCESS&&got==length;
}
bool ReadMemoryText(NSString **hash){
 mach_header_64 h{};uintptr_t base=(uintptr_t)&_mh_execute_header;
 if(!ReadSelf(base,&h,sizeof(h))||h.magic!=MH_MAGIC_64||h.cputype!=CPU_TYPE_ARM64||h.ncmds>512||h.sizeofcmds>1024*1024)return Bad(MemoryUnavailable);
 NSMutableData *commands=[NSMutableData dataWithLength:h.sizeofcmds];if(!ReadSelf(base+sizeof(h),commands.mutableBytes,commands.length))return Bad(MemoryUnavailable);
 size_t cursor=0;uint64_t textBase=0,textAddress=0,textLength=0;
 for(uint32_t i=0;i<h.ncmds;i++){
  if(cursor+sizeof(load_command)>commands.length)return Bad(MemoryUnavailable);const auto *c=(const load_command *)((const uint8_t *)commands.bytes+cursor);
  if(c->cmdsize<sizeof(*c)||c->cmdsize>commands.length-cursor)return Bad(MemoryUnavailable);
  if(c->cmd==LC_SEGMENT_64){if(c->cmdsize<sizeof(segment_command_64))return Bad(MemoryUnavailable);const auto *seg=(const segment_command_64 *)c;if(seg->nsects>(c->cmdsize-sizeof(*seg))/sizeof(section_64))return Bad(MemoryUnavailable);
   if(!strncmp(seg->segname,"__TEXT",16)){textBase=seg->vmaddr;const auto *s=(const section_64 *)(seg+1);for(uint32_t j=0;j<seg->nsects;j++)if(!strncmp(s[j].sectname,"__text",16)){textAddress=s[j].addr;textLength=s[j].size;}}
  }cursor+=c->cmdsize;
 }
 if(!textLength||textLength>16*1024*1024||textAddress<textBase)return Bad(MemoryUnavailable);
 NSMutableData *bytes=[NSMutableData dataWithLength:(NSUInteger)textLength];if(!ReadSelf(base+(uintptr_t)(textAddress-textBase),bytes.mutableBytes,bytes.length))return Bad(MemoryUnavailable);
 *hash=Digest(bytes.bytes,bytes.length);return true;
}
bool VerifyLoaderCommands(NSData *file,NSArray *ranges,uint64_t size){
 if(size>file.length-sizeof(mach_header_64)||size>1024*1024||![descriptor[NSSENCRYPT("commandSHA256")]length])return Bad(FileLayout);
 std::vector<unsigned char> commands((size_t)size);MizzeCanonicalRange actualRanges[128];size_t actualSize=0,actualCount=0;
 if(!MizzeCanonicalLoadCommands((const unsigned char *)file.bytes,file.length,commands.data(),commands.size(),actualSize,actualRanges,128,actualCount)||actualSize!=size||ranges.count!=actualCount)return Bad(FileLayout);
 for(size_t i=0;i<actualCount;i++){
  id item=ranges[i];if(![item isKindOfClass:NSArray.class]||[item count]!=2||!Numeric(item[0])||!Numeric(item[1])||[item[0]unsignedLongLongValue]!=actualRanges[i].offset||[item[1]unsignedLongLongValue]!=actualRanges[i].length)return Bad(ManifestInvalid);
 }
 if(!DigestMatches(commands.data(),commands.size(),descriptor[NSSENCRYPT("commandSHA256")])){
  phase.store(31);commandDifference.store(0);
  id encoded=descriptor[NSSENCRYPT("commandBytes")];NSData *expected=String(encoded)?[[NSData alloc]initWithBase64EncodedString:encoded options:0]:nil;
  if(expected.length==commands.size()&&DigestMatches(expected.bytes,expected.length,descriptor[NSSENCRYPT("commandSHA256")])){
   const uint8_t *a=commands.data(),*b=(const uint8_t *)expected.bytes;
   for(size_t i=0;i<commands.size();i++)if(a[i]!=b[i]){commandDifference.store(i+sizeof(mach_header_64));break;}
  }return Bad(SectionChanged);
 }
 for(id r in descriptor[NSSENCRYPT("loaderRegions")]){
  if(![r isKindOfClass:NSDictionary.class]||!Numeric(r[NSSENCRYPT("offset")])||!Numeric(r[NSSENCRYPT("size")])||!String(r[NSSENCRYPT("sha256")]))return Bad(ManifestInvalid);
  uint64_t offset=[r[NSSENCRYPT("offset")]unsignedLongLongValue],length=[r[NSSENCRYPT("size")]unsignedLongLongValue];
  if(!length||offset>file.length||length>file.length-offset)return Bad(FileLayout);
  if(!DigestMatches((const uint8_t *)file.bytes+offset,(size_t)length,r[NSSENCRYPT("sha256")])){phase.store(32);commandDifference.store(offset);return Bad(SectionChanged);}
 }return true;
}
bool Validate(){
 if(!AuthenticEntryPoints())return Bad(DependencyChanged);
 double now=CACurrentMediaTime();bool fullScan=!everTrusted||scanCover.exchange(false)||now>=nextCover.load();
 // Load anew so replacement of a manifest is checked, not silently cached.
 phase.store(1);if(!LoadDescriptor())return false;
 phase.store(2);NSData *file=[NSData dataWithContentsOfFile:executable options:NSDataReadingMappedIfSafe error:nil];if(file.length<sizeof(mach_header_64))return Bad(ReadFailure);
 const auto *h=(const mach_header_64 *)file.bytes;if(h->magic!=MH_MAGIC_64||h->cputype!=CPU_TYPE_ARM64||h->filetype!=MH_EXECUTE||h->ncmds>512||h->sizeofcmds>file.length-sizeof(*h))return Bad(FileLayout);
 NSMutableDictionary *sections=[NSMutableDictionary dictionary];NSMutableArray *dylibs=[NSMutableArray array];uint64_t codeEnd=0;size_t cursor=sizeof(*h),end=cursor+h->sizeofcmds;
 for(uint32_t i=0;i<h->ncmds;i++){
  if(cursor+sizeof(load_command)>end)return Bad(FileLayout);const auto *c=(const load_command *)((const uint8_t *)file.bytes+cursor);if(c->cmdsize<sizeof(*c)||c->cmdsize>end-cursor)return Bad(FileLayout);
  if(c->cmd==LC_SEGMENT_64){if(c->cmdsize<sizeof(segment_command_64))return Bad(FileLayout);const auto *seg=(const segment_command_64 *)c;if(seg->nsects>(c->cmdsize-sizeof(*seg))/sizeof(section_64))return Bad(FileLayout);const auto *s=(const section_64 *)(seg+1);
   for(uint32_t j=0;j<seg->nsects;j++){char segment[17]={},name[17]={};memcpy(segment,s[j].segname,16);memcpy(name,s[j].sectname,16);NSString *id=[NSString stringWithFormat:NSSENCRYPT("%s/%s"),segment,name];if(sections[id])return Bad(FileLayout);sections[id]=@{NSSENCRYPT("offset"):@(s[j].offset),NSSENCRYPT("size"):@(s[j].size),NSSENCRYPT("address"):@(s[j].addr)};}
  }else if(c->cmd==LC_UUID){if(c->cmdsize!=sizeof(uuid_command))return Bad(FileLayout);
  }else if(c->cmd==LC_CODE_SIGNATURE){if(c->cmdsize!=sizeof(linkedit_data_command))return Bad(FileLayout);codeEnd=((const linkedit_data_command *)c)->dataoff;
  }else if(c->cmd==LC_LOAD_DYLIB||c->cmd==LC_LOAD_WEAK_DYLIB||c->cmd==LC_REEXPORT_DYLIB||c->cmd==LC_LOAD_UPWARD_DYLIB){if(c->cmdsize<sizeof(dylib_command))return Bad(FileLayout);uint32_t offset=((const dylib_command *)c)->dylib.name.offset;if(offset>=c->cmdsize)return Bad(FileLayout);const char *bytes=(const char *)c+offset;size_t length=strnlen(bytes,c->cmdsize-offset);if(length==c->cmdsize-offset)return Bad(FileLayout);NSString *name=[[NSString alloc]initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];if(!name)return Bad(FileLayout);[dylibs addObject:name];}
  cursor+=c->cmdsize;
 }
 if(!codeEnd||codeEnd>file.length)return Bad(FileLayout);
 phase.store(3);if(h->sizeofcmds!=[descriptor[NSSENCRYPT("commandSize")]unsignedLongLongValue]||!VerifyLoaderCommands(file,descriptor[NSSENCRYPT("normalizationRanges")],h->sizeofcmds))return false;
 if(![dylibs isEqual:descriptor[NSSENCRYPT("dylibs")]])return Bad(DependencyChanged);
 phase.store(4);bool sawText=false;NSString *fileText=nil;
 for(id r in descriptor[NSSENCRYPT("regions")]){
  if(![r isKindOfClass:NSDictionary.class]||!String(r[NSSENCRYPT("name")])||!String(r[NSSENCRYPT("sha256")])||[r[NSSENCRYPT("sha256")]length]!=64||!Numeric(r[NSSENCRYPT("size")]))return Bad(ManifestInvalid);
  NSDictionary *actual=sections[r[NSSENCRYPT("name")]];if(!actual||![actual[NSSENCRYPT("size")]isEqual:r[NSSENCRYPT("size")]]||![actual[NSSENCRYPT("offset")]isEqual:r[NSSENCRYPT("offset")]]||![actual[NSSENCRYPT("address")]isEqual:r[NSSENCRYPT("address")]])return Bad(SectionChanged);
  uint64_t size=[actual[NSSENCRYPT("size")]unsignedLongLongValue],offset=[actual[NSSENCRYPT("offset")]unsignedLongLongValue];if(!size||offset>file.length||size>file.length-offset)return Bad(FileLayout);
  if([r[NSSENCRYPT("name")]isEqual:NSSENCRYPT("__TEXT/__text")]){sawText=true;fileText=Digest((const uint8_t *)file.bytes+offset,(size_t)size);}
  // Large cover data is verified initially and on a write event; not every frame.
  if(!fullScan&&[r[NSSENCRYPT("startupOnly")]isEqual:@YES])continue;
  if(!DigestMatches((const uint8_t *)file.bytes+offset,(size_t)size,r[NSSENCRYPT("sha256")]))return Bad(SectionChanged);
 }
 if(!sawText)return Bad(ManifestInvalid);
 phase.store(5);NSString *memory=nil;if(!ReadMemoryText(&memory))return false;
 // Match live executable code to the signed text digest (no text fixups in this build).
 if(![fileText isEqual:descriptor[NSSENCRYPT("textSHA256")]])return Bad(SectionChanged);
 if(![memory isEqual:descriptor[NSSENCRYPT("textSHA256")]])return Bad(MemoryChanged);
 phase.store(6);if(!DecodeHash(descriptor[NSSENCRYPT("textSHA256")],signedText)||!DecodeHash(fileText,measuredFile)||!DecodeHash(memory,measuredMemory))return Bad(ManifestInvalid);
 if(!signedBuildTag)return Bad(ManifestInvalid);if(fullScan)nextCover.store(now+10);
 reason.store(Valid);RecordStartup(Valid);return true;
}
void CheckAsync();
void InstallWatches(){
 if(watchersInstalled)return;watchersInstalled=true;watches=[NSMutableArray array];
 for(NSString *path in @[executable,resource]){int fd=open(path.fileSystemRepresentation,O_EVTONLY);if(fd<0)continue;
  dispatch_source_t watch=dispatch_source_create(DISPATCH_SOURCE_TYPE_VNODE,fd,DISPATCH_VNODE_WRITE|DISPATCH_VNODE_DELETE|DISPATCH_VNODE_RENAME|DISPATCH_VNODE_EXTEND|DISPATCH_VNODE_REVOKE,Queue());if(!watch){close(fd);continue;}
  [watches addObject:watch];dispatch_source_set_event_handler(watch,^{ClearWitness();trusted.store(false);scanCover.store(true);nextCheck.store(0);CheckAsync();});dispatch_source_set_cancel_handler(watch,^{close(fd);});dispatch_resume(watch);
 }
}
BOOL PerformCheck(){bool ok,notify=false;{
 std::lock_guard<std::mutex> lock(guard);bool old=trusted.load();int previous=reason.load();memset(measuredFile,0,32);memset(measuredMemory,0,32);memset(signedText,0,32);signedBuildTag=0;
 @try{ok=Validate();}@catch(NSException *error){ok=Bad(ReadFailure);}Reason r=(Reason)reason.load();notify=!ready.load()||old!=ok||previous!=(int)r;
 trusted.store(ok);ready.store(true);if(ok){MizzeIntegrityWitness value{};value.buildTag=signedBuildTag;value.checkedAt=CACurrentMediaTime();value.expiresAt=value.checkedAt+3;memcpy(value.expected,signedText,32);memcpy(value.file,measuredFile,32);memcpy(value.memory,measuredMemory,32);if(MizzeWitnessValid(value,value.checkedAt)){std::lock_guard<std::mutex> lock(witnessGuard);witness=value;everTrusted=true;InstallWatches();}else{ok=false;trusted.store(false);ClearWitness();}}else ClearWitness();
 nextCheck.store(CACurrentMediaTime()+1);
 }if(notify)dispatch_async(dispatch_get_main_queue(),^{[[NSNotificationCenter defaultCenter]postNotificationName:NSSENCRYPT("MizzeIntegrityStateChanged") object:nil];});return ok;}
void CheckAsync(){if(!initialScanAllowed.load())return;bool expected=false;if(!running.compare_exchange_strong(expected,true))return;dispatch_async(Queue(),^{@autoreleasepool{PerformCheck();}running.store(false);});}
}
BOOL MizzeIntegrityCheck(){return PerformCheck();}
BOOL MizzeIntegrityPreflight(BOOL hud){hudMode=hud;initialScanAllowed.store(true);preflighting.store(true);BOOL ok=PerformCheck();preflighting.store(false);return ContinueStartup(hud,ok,(Reason)reason.load());}
BOOL MizzeIntegrityReady(){return ready.load();}
BOOL MizzeIntegrityIsChecking(){const int r=reason.load();return running.load()&&(r==Pending||r==Valid);}
void MizzeIntegrityCopyWitness(MizzeIntegrityWitness *out){if(!out)return;*out={};double now=CACurrentMediaTime();if(now>=nextCheck.load())CheckAsync();std::lock_guard<std::mutex> lock(witnessGuard);if(MizzeWitnessValid(witness,now))*out=witness;}
BOOL MizzeIntegrityPermitted(){MizzeIntegrityWitness value{};MizzeIntegrityCopyWitness(&value);return MizzeWitnessValid(value,CACurrentMediaTime());}
static NSString *IntegrityMessageBody(){switch((Reason)reason.load()){
 case Pending:return NSSENCRYPT("Đang kiểm tra ứng dụng…");
 case ManifestMissing:return NSSENCRYPT("Thiếu tệp bảo vệ. Vui lòng cài lại bản đầy đủ.");
 case ManifestInvalid:case SignatureInvalid:return NSSENCRYPT("Tệp bảo vệ không hợp lệ. Vui lòng cài lại.");
 case BuildMismatch:return NSSENCRYPT("Tệp bảo vệ không khớp phiên bản ứng dụng.");
 case ReadFailure:case FileLayout:return NSSENCRYPT("Không đọc được tệp ứng dụng.");
 case DependencyChanged:return ImageAdmissionMessage();
 case SectionChanged:if(phase.load()==31)return [[NSSENCRYPT("Lệnh nạp không khớp (L31/") stringByAppendingString:@(commandDifference.load()).stringValue] stringByAppendingString:NSSENCRYPT(").")];if(phase.load()==32)return NSSENCRYPT("Dữ liệu liên kết không khớp (L32).");return phase.load()==3?NSSENCRYPT("Cấu trúc nạp ứng dụng không khớp (L03)."):NSSENCRYPT("Vùng dữ liệu ứng dụng không khớp (F04).");
 case MemoryChanged:return NSSENCRYPT("Vùng mã đang chạy không khớp (M05).");
 case MemoryUnavailable:return NSSENCRYPT("Không kiểm tra được vùng mã đang chạy.");
 default:return @"";
 }}
NSString *MizzeIntegrityBuildIdentity(){return @"MK217";}
NSString *MizzeIntegrityMessage(){NSString *text=IntegrityMessageBody();return text.length?[[text stringByAppendingString:@" · "]stringByAppendingString:MizzeIntegrityBuildIdentity()]:text;}
void MizzeIntegrityStart(BOOL hud){static dispatch_once_t once;dispatch_once(&once,^{hudMode=hud;
 // Start after the first UI turn, as in the working Black launcher.
 dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.2*NSEC_PER_SEC)),dispatch_get_main_queue(),^{initialScanAllowed.store(true);CheckAsync();});
 NSTimer *timer=[NSTimer timerWithTimeInterval:1 repeats:YES block:^(NSTimer *t){CheckAsync();}];[[NSRunLoop mainRunLoop]addTimer:timer forMode:NSRunLoopCommonModes];
 });}
