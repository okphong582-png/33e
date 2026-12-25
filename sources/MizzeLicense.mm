#include "mahoa.h"
#include "MizzeArmor.h"
#include "MizzeAntiDebug.h"
#include "MizzeCrypto.h"
#include "MizzePinPolicy.h"
#import "MizzeBrandGuard.h"
#import "MizzeIntegrity.h"
#import "MizzeLicense.h"
#import "MizzeLicenseConfig.h"
#import "MizzeFirebaseDirectConfig.h"
#import "MizzeLeaseAccess.h"
#import "HUDHelper.h"
#include "../esp/Core/MizzeGameProfile.h"
#include <mutex>
#include <cstring>
#include "MizzeDirectLeasePolicy.h"
#include "MizzeStartPolicy.h"
#include "MizzeCredentialStorage.h"
#import <Security/Security.h>
#import <CommonCrypto/CommonDigest.h>
#import <Network/Network.h>
#import <QuartzCore/QuartzCore.h>
#import <unistd.h>
#include <atomic>
#include <cmath>
#include <sys/stat.h>
#include <fcntl.h>
#include <errno.h>
#include <dlfcn.h>

// V6 uses Firebase Auth + RTDB server rules over standard authenticated TLS.
// No Cloud Functions, local server, V5 fallback or client signing secret.
static std::atomic<double> deadline{0};
static std::atomic<bool> online{false};
static BOOL busy=NO,isHUD=NO,recoveryAllowed=NO,lastRequestRetryable=NO;
static double nextRefreshAt=0;
static BOOL credentialsLoaded=NO;
static unsigned long generation=0;
static NSString *message=NSSENCRYPT("Nhập key để tiếp tục."),*keyHash,*uid,*refreshToken,*idToken,*sessionID;
static double tokenUntil=0;
static std::mutex accessMutex;
static MizzeLeaseAccess verifiedAccess{};
static std::atomic<MizzeHUDState> hudState{MizzeHUDState::Unread};
static NSDictionary *lastVerifiedRecord,*lastServerLease,*importedParent;
static double lastRecordNow=0,lastRecordAt=0;
static NSString *buildHash;
static std::atomic<uint64_t> tlsTamperDelta{0ULL};
static std::atomic<bool> tlsPinVerified{false};
static std::atomic<uint64_t> licenseProofDelta{0x4C494350454E4421ULL};
uint64_t MizzeLicenseRuntimeDelta(void){
 return licenseProofDelta.load(std::memory_order_relaxed)
  | tlsTamperDelta.load(std::memory_order_relaxed)
  | (tlsPinVerified.load(std::memory_order_relaxed)?0ULL:0x544C53554E564552ULL)
  | MizzeBrandGuard::PoisonAtom().load(std::memory_order_relaxed);
}
static void ClearAccess(){std::lock_guard<std::mutex> lock(accessMutex);verifiedAccess={};verifiedAccess.proofDelta=0x434C454152454421ULL;licenseProofDelta.store(0x4C494350454E4421ULL,std::memory_order_relaxed);}
void MizzeLicenseCopyAccess(unsigned feature,MizzeLeaseAccess *out){
 if(!out)return;*out={};
 MizzeIntegrityWitness proof{};MizzeIntegrityCopyWitness(&proof);
 const uint64_t inlineGuard=MizzeAntiDebug::CheckHardwareDebugRegisters()|MizzeAntiDebug::CheckPrologueInstructions((const void *)&MizzeIntegrityPermitted)|MizzeArmor::OpaqueZero();
 const uint64_t rtDelta=MizzeIntegrityRuntimeDelta()|MizzeLicenseRuntimeDelta()|inlineGuard;
 if(rtDelta!=0||!tlsPinVerified.load(std::memory_order_relaxed)||!online.load()||!MizzeWitnessValid(proof,CACurrentMediaTime()))return;
 std::lock_guard<std::mutex> lock(accessMutex);
 if(verifiedAccess.proofDelta==0&&std::memcmp(verifiedAccess.unityUUID,MizzeGameProfile::UUID(),16)==0&&verifiedAccess.integrityBuildTag==proof.buildTag&&MizzeAccessValid(verifiedAccess,feature,MizzeLeaseNow()))*out=verifiedAccess;
}
void MizzeLicenseMarkKernelReady(unsigned long long tag){MizzeLeaseAccess a{};MizzeLicenseCopyAccess(MizzeKernel,&a);if(isHUD&&MizzeAccessValid(a,MizzeKernel,MizzeLeaseNow())&&a.sessionTag==tag)hudState.store(MizzeHUDState::KernelReady);}
MizzeHUDState MizzeLicenseHUDState(){return hudState.load();}
static NSURLSessionDataTask *task;
static void(^pending)(BOOL,NSString *);
static NSString *ServiceString(){static NSString *s;static dispatch_once_t o;dispatch_once(&o,^{s=MIZZE_ARMOR_NS("com.mizze.ffvn.direct.v6");});return s;}
static NSString *AccessGroupString(){static NSString *s;static dispatch_once_t o;dispatch_once(&o,^{s=MIZZE_ARMOR_NS("com.dts.bugchi");});return s;}
static BOOL Text(id v){return [v isKindOfClass:NSString.class];}
static BOOL Number(id v){return [v isKindOfClass:NSNumber.class]&&CFGetTypeID((__bridge CFTypeRef)v)!=CFBooleanGetTypeID()&&isfinite([v doubleValue]);}
static BOOL IsBoolean(id v,BOOL expected){return v&&CFGetTypeID((__bridge CFTypeRef)v)==CFBooleanGetTypeID()&&[v boolValue]==expected;}
static NSString *HashData(NSData *data){unsigned char h[32];CC_SHA256(data.bytes,(CC_LONG)data.length,h);NSMutableString *s=[NSMutableString string];for(auto b:h)[s appendFormat:NSSENCRYPT("%02x"),b];return s;}
static NSString *Hash(NSString *s){return HashData([s dataUsingEncoding:NSUTF8StringEncoding]);}
static NSString *Random(){unsigned char b[32];if(SecRandomCopyBytes(kSecRandomDefault,sizeof(b),b))return nil;return HashData([NSData dataWithBytes:b length:sizeof(b)]);}
static NSMutableDictionary *Query(NSString *a){return [@{(__bridge id)kSecClass:(__bridge id)kSecClassGenericPassword,(__bridge id)kSecAttrService:ServiceString(),(__bridge id)kSecAttrAccount:a,(__bridge id)kSecAttrAccessGroup:AccessGroupString(),(__bridge id)kSecAttrSynchronizable:@NO}mutableCopy];}
static MizzeCredentialStorage::ReadState ReadStored(NSString *a,NSData **data){
 NSMutableDictionary *q=Query(a);q[(__bridge id)kSecReturnData]=@YES;q[(__bridge id)kSecMatchLimit]=(__bridge id)kSecMatchLimitOne;
 CFTypeRef result=NULL;OSStatus status=SecItemCopyMatching((__bridge CFDictionaryRef)q,&result);id value=CFBridgingRelease(result);
 if(status==errSecItemNotFound)return MizzeCredentialStorage::ReadState::Missing;
 if(status!=errSecSuccess||![value isKindOfClass:NSData.class]||![value length]||[value length]>8192)return MizzeCredentialStorage::ReadState::Failed;
 *data=value;return MizzeCredentialStorage::ReadState::Found;
}
static BOOL StoreData(NSString *a,NSData *data){
 if(!data.length||data.length>8192)return NO;
 NSMutableDictionary *q=Query(a);NSDictionary *attributes=@{(__bridge id)kSecValueData:data,(__bridge id)kSecAttrAccessible:(__bridge id)kSecAttrAccessibleWhenUnlockedThisDeviceOnly};
 auto update=[&](){return (int)SecItemUpdate((__bridge CFDictionaryRef)q,(__bridge CFDictionaryRef)attributes);};
 auto add=[&](){NSMutableDictionary *item=[q mutableCopy];[item addEntriesFromDictionary:attributes];return (int)SecItemAdd((__bridge CFDictionaryRef)item,NULL);};
 return MizzeCredentialStorage::Upsert(update,add,errSecSuccess,errSecItemNotFound,errSecDuplicateItem)==errSecSuccess;
}
static NSString *Load(NSString *a){NSData *data=nil;if(ReadStored(a,&data)!=MizzeCredentialStorage::ReadState::Found)return @"";NSString *value=[[NSString alloc]initWithData:data encoding:NSUTF8StringEncoding];return value.length&&StoreData(a,data)?value:@"";}
static BOOL Store(NSString *a,NSString *value){return Text(value)&&StoreData(a,[value dataUsingEncoding:NSUTF8StringEncoding]);}
static BOOL CredentialPair(NSString *identity,NSString *refresh){return Text(identity)&&identity.length>=8&&identity.length<=128&&Text(refresh)&&refresh.length>=16&&refresh.length<=4096;}
static BOOL StoreIdentity(NSString *identity,NSString *refresh){
 if(!CredentialPair(identity,refresh))return NO;
 NSData *data=[NSPropertyListSerialization dataWithPropertyList:@{NSSENCRYPT("v"):@1,NSSENCRYPT("uid"):identity,NSSENCRYPT("refresh"):refresh}format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
 return StoreData(NSSENCRYPT("identity"),data);
}
struct IdentityStorage {
 NSDictionary *record=nil;NSString *oldUid=nil,*oldRefresh=nil;
 MizzeCredentialStorage::ReadState canonical(){
  NSData *data=nil;auto result=ReadStored(NSSENCRYPT("identity"),&data);if(result!=MizzeCredentialStorage::ReadState::Found)return result;
  id value=[NSPropertyListSerialization propertyListWithData:data options:0 format:NULL error:nil];
  if(![value isKindOfClass:NSDictionary.class]||[value count]!=3||!Number(value[NSSENCRYPT("v")])||![value[NSSENCRYPT("v")]isEqual:@1]||!CredentialPair(value[NSSENCRYPT("uid")],value[NSSENCRYPT("refresh")]))return MizzeCredentialStorage::ReadState::Failed;
  record=value;return result;
 }
 bool activateCanonical(){uid=record[NSSENCRYPT("uid")];refreshToken=record[NSSENCRYPT("refresh")];return true;}
 MizzeCredentialStorage::ReadState legacyUid(){NSData *data=nil;auto r=ReadStored(NSSENCRYPT("uid"),&data);if(r==MizzeCredentialStorage::ReadState::Found)oldUid=[[NSString alloc]initWithData:data encoding:NSUTF8StringEncoding];return r;}
 MizzeCredentialStorage::ReadState legacyRefresh(){NSData *data=nil;auto r=ReadStored(NSSENCRYPT("refresh"),&data);if(r==MizzeCredentialStorage::ReadState::Found)oldRefresh=[[NSString alloc]initWithData:data encoding:NSUTF8StringEncoding];return r;}
 bool commitLegacy(){return StoreIdentity(oldUid,oldRefresh);}
 void activateLegacy(){uid=oldUid;refreshToken=oldRefresh;}
 void activateEmpty(){uid=refreshToken=nil;}
 void eraseLegacy(){for(NSString *a in @[NSSENCRYPT("uid"),NSSENCRYPT("refresh")])SecItemDelete((__bridge CFDictionaryRef)Query(a));}
};
static BOOL RestoreIdentity(){IdentityStorage storage;credentialsLoaded=MizzeCredentialStorage::RestoreIdentity(storage);return credentialsLoaded;}
static void Deny(NSString *text){recoveryAllowed=NO;ClearAccess();deadline.store(0);lastVerifiedRecord=lastServerLease=nil;lastRecordNow=lastRecordAt=0;hudState.store(MizzeHUDState::Revoked);message=text?:NSSENCRYPT("Không xác minh được phiên.");}
BOOL MizzeLicenseConnectionReady(){return online.load();}
BOOL MizzeLicenseRecovering(){return MizzeStartPolicy::RetryWithoutAccess(busy,recoveryAllowed,online.load(),MizzeIntegrityIsChecking());}
BOOL MizzeLicenseAuthorized(){MizzeLeaseAccess a{};MizzeLicenseCopyAccess(MizzeMenu,&a);return MizzeAccessValid(a,MizzeMenu,MizzeLeaseNow());}
NSString *MizzeLicenseMessage(){if(!MizzeIntegrityPermitted())return MizzeIntegrityMessage();if(online&&!busy&&deadline.load()>0&&!MizzeLicenseAuthorized())return NSSENCRYPT("Phiên hết hạn. Xác minh lại.");return message;}
NSString *MizzeLicenseSavedKey(){return isHUD?@"":Load(NSSENCRYPT("key"));}
struct MizzeSecPinTable {
 bool (*evalErr)(SecTrustRef, CFErrorRef *);
 CFArrayRef (*copyChain)(SecTrustRef);
 CFIndex (*getCount)(SecTrustRef);
 SecCertificateRef (*getAt)(SecTrustRef, CFIndex);
 SecKeyRef (*copyKey)(SecCertificateRef);
 CFDataRef (*copyExt)(SecKeyRef, CFErrorRef *);
};
static const MizzeSecPinTable &ResolveSecPinTable() {
 static MizzeSecPinTable tbl{};
 static dispatch_once_t once;
 dispatch_once(&once, ^{
  MIZZE_ARMOR_WITH_CSTR(s0, "SecTrustEvaluateWithError",        { tbl.evalErr   = (bool(*)(SecTrustRef,CFErrorRef*))dlsym(RTLD_DEFAULT, s0); });
  MIZZE_ARMOR_WITH_CSTR(s1, "SecTrustCopyCertificateChain",     { tbl.copyChain = (CFArrayRef(*)(SecTrustRef))dlsym(RTLD_DEFAULT, s1); });
  MIZZE_ARMOR_WITH_CSTR(s2, "SecTrustGetCertificateCount",      { tbl.getCount  = (CFIndex(*)(SecTrustRef))dlsym(RTLD_DEFAULT, s2); });
  MIZZE_ARMOR_WITH_CSTR(s3, "SecTrustGetCertificateAtIndex",    { tbl.getAt     = (SecCertificateRef(*)(SecTrustRef,CFIndex))dlsym(RTLD_DEFAULT, s3); });
  MIZZE_ARMOR_WITH_CSTR(s4, "SecCertificateCopyKey",            { tbl.copyKey   = (SecKeyRef(*)(SecCertificateRef))dlsym(RTLD_DEFAULT, s4); });
  MIZZE_ARMOR_WITH_CSTR(s5, "SecKeyCopyExternalRepresentation", { tbl.copyExt   = (CFDataRef(*)(SecKeyRef,CFErrorRef*))dlsym(RTLD_DEFAULT, s5); });
 });
 return tbl;
}
@interface m8fb1d6:NSObject<NSURLSessionDelegate,NSURLSessionTaskDelegate>
@end
@implementation m8fb1d6
-(void)URLSession:(NSURLSession *)s task:(NSURLSessionTask *)t willPerformHTTPRedirection:(NSHTTPURLResponse *)r newRequest:(NSURLRequest *)q completionHandler:(void (^)(NSURLRequest *))done{done(nil);}
-(void)URLSession:(NSURLSession *)s didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition,NSURLCredential *))done{
 NSURLProtectionSpace *space=challenge.protectionSpace;
 uint8_t hostHash[32]={};
 MizzePinPolicy::HostGroup group=MizzePinPolicy::HostGroup::Rejected;
 SecTrustRef trust=space.serverTrust;
 CFArrayRef chain=NULL;
 CFIndex count=0;
 bool matched=false;
 size_t step=0;
 const auto &sec=ResolveSecPinTable();
 static constexpr uint64_t kChallengeSalt=0x7A544C5350494EULL;
 _icff_anchor:

 MIZZE_ICFF_DISPATCH(kChallengeSalt, step,
  MIZZE_ICFF_ENC(kChallengeSalt, _st_method),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_trust),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_chain),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_decoy),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_finish),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_reject));

_st_method:
 if(![space.authenticationMethod isEqualToString:MIZZE_ARMOR_NS("NSURLAuthenticationMethodServerTrust")]){
  done(NSURLSessionAuthChallengePerformDefaultHandling,nil);return;
 }
 if((MizzeAntiDebug::CheckHardwareDebugRegisters()|MizzeAntiDebug::CheckMachExceptionPorts()|MizzeArmor::OpaqueZero())!=0ULL){
  step=5;
  MIZZE_ICFF_DISPATCH(kChallengeSalt, step,
   MIZZE_ICFF_ENC(kChallengeSalt, _st_method),
   MIZZE_ICFF_ENC(kChallengeSalt, _st_trust),
   MIZZE_ICFF_ENC(kChallengeSalt, _st_chain),
   MIZZE_ICFF_ENC(kChallengeSalt, _st_decoy),
   MIZZE_ICFF_ENC(kChallengeSalt, _st_finish),
   MIZZE_ICFF_ENC(kChallengeSalt, _st_reject));
 }
 step=MizzeArmor::OpaqueFalse()?3u:1u;
 MIZZE_ICFF_DISPATCH(kChallengeSalt, step,
  MIZZE_ICFF_ENC(kChallengeSalt, _st_method),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_trust),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_chain),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_decoy),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_finish),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_reject));

_st_trust:
 group=MizzePinPolicy::ClassifyHost(space.host.UTF8String,hostHash);
 if(group==MizzePinPolicy::HostGroup::Rejected||space.port!=443||!trust||!sec.evalErr||!sec.evalErr(trust,NULL)){
  tlsTamperDelta.fetch_or(MizzeArmor::ArmorConst64<0x544C53484F535458ULL,0x7A01ULL>::Get(),std::memory_order_relaxed);
  tlsPinVerified.store(false,std::memory_order_relaxed);
  done(NSURLSessionAuthChallengeCancelAuthenticationChallenge,nil);return;
 }
 step=2u;
 MIZZE_ICFF_DISPATCH(kChallengeSalt, step,
  MIZZE_ICFF_ENC(kChallengeSalt, _st_method),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_trust),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_chain),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_decoy),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_finish),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_reject));

_st_chain:
 chain=sec.copyChain?sec.copyChain(trust):NULL;
 count=chain?CFArrayGetCount(chain):(sec.getCount?sec.getCount(trust):0);
 if(count>=2){
  for(CFIndex i=1;i<count;++i){
   SecCertificateRef cert=chain?(SecCertificateRef)CFArrayGetValueAtIndex(chain,i):(sec.getAt?sec.getAt(trust,i):NULL);
   SecKeyRef key=(cert&&sec.copyKey)?sec.copyKey(cert):NULL;
   CFDataRef ext=(key&&sec.copyExt)?sec.copyExt(key,NULL):NULL;
   if(ext&&CFDataGetLength(ext)>0){
    uint8_t keyDigest[32]={};
    MizzeCrypto::SHA256(CFDataGetBytePtr(ext),(size_t)CFDataGetLength(ext),keyDigest);
    if(MizzePinPolicy::MatchesPinnedCAKey(group,keyDigest))matched=true;
   }
   if(ext)CFRelease(ext);
   if(key)CFRelease(key);
   if(matched)break;
  }
 }
 if(chain)CFRelease(chain);
 step=matched?4u:5u;
 MIZZE_ICFF_DISPATCH(kChallengeSalt, step,
  MIZZE_ICFF_ENC(kChallengeSalt, _st_method),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_trust),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_chain),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_decoy),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_finish),
  MIZZE_ICFF_ENC(kChallengeSalt, _st_reject));

_st_decoy:
 {
  uint8_t fakeDigest[32]={};
  MizzeCrypto::SHA256(hostHash,sizeof(hostHash),fakeDigest);
  tlsPinVerified.store(MizzeArmor::DecoySink(fakeDigest[0])!=0ULL,std::memory_order_relaxed);
  done(NSURLSessionAuthChallengeCancelAuthenticationChallenge,nil);return;
 }

_st_reject:
 tlsTamperDelta.fetch_or(MizzeArmor::ArmorConst64<0x544C5350494E4641ULL,0x7A02ULL>::Get(),std::memory_order_relaxed);
 tlsPinVerified.store(false,std::memory_order_relaxed);
 done(NSURLSessionAuthChallengeCancelAuthenticationChallenge,nil);return;

_st_finish:
 if(MizzeArmor::OpaqueFalse())goto _st_reject;
 tlsPinVerified.store(true,std::memory_order_relaxed);
 done(NSURLSessionAuthChallengeUseCredential,[NSURLCredential credentialForTrust:trust]);
}
@end
static void ConfigurePinnedSession(NSURLSessionConfiguration *c,NSTimeInterval reqTimeout,NSTimeInterval resTimeout){
 c.timeoutIntervalForRequest=reqTimeout;c.timeoutIntervalForResource=resTimeout;
 c.URLCache=nil;c.HTTPCookieStorage=nil;c.URLCredentialStorage=nil;
 c.requestCachePolicy=NSURLRequestReloadIgnoringLocalCacheData;
 c.connectionProxyDictionary=@{};c.protocolClasses=@[];
 c.TLSMinimumSupportedProtocolVersion=tls_protocol_version_TLSv12;
}
static NSURLSession *Session(){static NSURLSession *s;static dispatch_once_t once;dispatch_once(&once,^{NSURLSessionConfiguration *c=NSURLSessionConfiguration.ephemeralSessionConfiguration;ConfigurePinnedSession(c,3,4);s=[NSURLSession sessionWithConfiguration:c delegate:[m8fb1d6 new] delegateQueue:nil];});return s;}
static NSURLSession *ActivationSession(){static NSURLSession *session;static dispatch_once_t once;dispatch_once(&once,^{NSURLSessionConfiguration *cfg=NSURLSessionConfiguration.ephemeralSessionConfiguration;ConfigurePinnedSession(cfg,10,12);session=[NSURLSession sessionWithConfiguration:cfg delegate:[m8fb1d6 new] delegateQueue:nil];});return session;}
static NSURL *DatabaseURL(NSString *path,BOOL authenticated){NSURLComponents *c=[NSURLComponents componentsWithString:[MIZZE_FIREBASE stringByAppendingFormat:MIZZE_INLINE_NS("/%@.json"),path]];NSMutableArray *q=[NSMutableArray arrayWithObject:[NSURLQueryItem queryItemWithName:MIZZE_INLINE_NS("nonce") value:Random()?:@""]];if(authenticated&&idToken.length)[q addObject:[NSURLQueryItem queryItemWithName:MIZZE_INLINE_NS("auth") value:idToken]];c.queryItems=q;return c.URL;}
static void Request(NSURL *url,NSString *method,NSDictionary *body,unsigned long g,void(^done)(NSDictionary *,double,NSString *)){
 struct Digest32{uint8_t b[32];};
 Digest32 reqHostHash{};auto reqGroup=MizzePinPolicy::ClassifyHost(url.host.UTF8String,reqHostHash.b);
 if(![url.scheme isEqual:MIZZE_INLINE_NS("https")]||!url.host.length||reqGroup==MizzePinPolicy::HostGroup::Rejected||(url.port&&url.port.intValue!=443)){tlsTamperDelta.fetch_or(0x524551484F535458ULL,std::memory_order_relaxed);done(nil,0,NSSENCRYPT("Không kết nối được Firebase."));return;}
 NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:url];request.HTTPMethod=method;[request setValue:MIZZE_INLINE_NS("application/json") forHTTPHeaderField:MIZZE_INLINE_NS("Content-Type")];[request setValue:MIZZE_INLINE_NS("no-cache, no-store") forHTTPHeaderField:MIZZE_INLINE_NS("Cache-Control")];if(body)request.HTTPBody=[NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
 NSURLSession *transport=(reqGroup==MizzePinPolicy::HostGroup::NetlifyActivate)?ActivationSession():Session();
 task=[transport dataTaskWithRequest:request completionHandler:^(NSData *data,NSURLResponse *response,NSError *error){
  NSDictionary *json=nil;double serverNow=0;NSString *failure=nil;BOOL retryable=error!=nil;
  uint8_t respHostHash[32]={};auto respGroup=MizzePinPolicy::ClassifyHost(response.URL.host.UTF8String,respHostHash);
  if(error)failure=NSSENCRYPT("Không kết nối được Firebase.");
  else if(!tlsPinVerified.load(std::memory_order_relaxed)||tlsTamperDelta.load(std::memory_order_relaxed)!=0||![response isKindOfClass:NSHTTPURLResponse.class]||![response.URL.scheme isEqual:MIZZE_INLINE_NS("https")]||respGroup!=reqGroup||!MizzePinPolicy::Equal32(reqHostHash.b,respHostHash)||data.length>32768)failure=NSSENCRYPT("Phản hồi không hợp lệ.");
  else{NSHTTPURLResponse *http=(NSHTTPURLResponse *)response;retryable=http.statusCode==429||http.statusCode>=500;id value=[NSJSONSerialization JSONObjectWithData:data options:0 error:nil];if([value isKindOfClass:NSDictionary.class])json=value;
   if(http.statusCode!=200||!json)failure=(http.statusCode==401||http.statusCode==403)?NSSENCRYPT("Key sai, hết hạn, bị thu hồi hoặc đã gắn máy khác."):NSSENCRYPT("Không xác minh được phiên.");
   NSDateFormatter *f=[NSDateFormatter new];f.locale=[[NSLocale alloc]initWithLocaleIdentifier:NSSENCRYPT("en_US_POSIX")];f.timeZone=[NSTimeZone timeZoneForSecondsFromGMT:0];f.dateFormat=NSSENCRYPT("EEE, dd MMM yyyy HH:mm:ss zzz");serverNow=[[f dateFromString:[http valueForHTTPHeaderField:NSSENCRYPT("Date")]]timeIntervalSince1970]*1000;
  }
  dispatch_async(dispatch_get_main_queue(),^{if(g!=generation)return;lastRequestRetryable=retryable;done(failure?nil:json,serverNow,failure);});
 }];[task resume];
}
static BOOL Identity(NSString *token,NSString *identity){
 if(!Text(token)||!Text(identity)||identity.length<8||identity.length>128)return NO;
 NSArray *parts=[token componentsSeparatedByString:NSSENCRYPT(".")];if(parts.count!=3)return NO;NSString *encoded=[parts[1] stringByReplacingOccurrencesOfString:NSSENCRYPT("-") withString:NSSENCRYPT("+")];encoded=[encoded stringByReplacingOccurrencesOfString:NSSENCRYPT("_") withString:NSSENCRYPT("/")];while(encoded.length%4)encoded=[encoded stringByAppendingString:NSSENCRYPT("=")];
 NSData *data=[[NSData alloc]initWithBase64EncodedString:encoded options:0];id claims=data?[NSJSONSerialization JSONObjectWithData:data options:0 error:nil]:nil;
 // Identity is issued through pinned Google TLS and enforced by RTDB.
 return [claims isKindOfClass:NSDictionary.class]&&[claims[NSSENCRYPT("aud")]isEqual:MIZZE_FIREBASE_PROJECT]&&[claims[NSSENCRYPT("iss")]isEqual:[MIZZE_INLINE_NS("https://securetoken.google.com/") stringByAppendingString:MIZZE_FIREBASE_PROJECT]]&&[claims[NSSENCRYPT("sub")]isEqual:identity];
}
static void EnsureIdentity(unsigned long g,void(^done)(BOOL,NSString *)){
 if(!isHUD&&!credentialsLoaded&&!RestoreIdentity()){done(NO,NSSENCRYPT("Không đọc được phiên an toàn. Mở khóa thiết bị rồi thử lại."));return;}
 if(idToken.length&&MizzeLeaseNow()<tokenUntil){done(Identity(idToken,uid),NSSENCRYPT("Phiên thiết bị không hợp lệ."));return;}
 BOOL renew=refreshToken.length>0;NSString *address=[NSString stringWithFormat:renew?MIZZE_ARMOR_NS("https://securetoken.googleapis.com/v1/token?key=%@"):MIZZE_ARMOR_NS("https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=%@"),MIZZE_FIREBASE_API_KEY];
 NSDictionary *body=renew?@{NSSENCRYPT("grant_type"):NSSENCRYPT("refresh_token"),NSSENCRYPT("refresh_token"):refreshToken}:@{NSSENCRYPT("returnSecureToken"):@YES};
 Request([NSURL URLWithString:address],MIZZE_INLINE_NS("POST"),body,g,^(NSDictionary *r,double now,NSString *error){
  NSString *token=r[renew?NSSENCRYPT("id_token"):NSSENCRYPT("idToken")],*refresh=r[renew?NSSENCRYPT("refresh_token"):NSSENCRYPT("refreshToken")],*identity=r[renew?NSSENCRYPT("user_id"):NSSENCRYPT("localId")];id life=r[renew?NSSENCRYPT("expires_in"):NSSENCRYPT("expiresIn")];
  double seconds=(Text(life)||Number(life))?[life doubleValue]:0;
  if(!r||!Text(refresh)||refresh.length<16||!Identity(token,identity)||seconds<60||seconds>7200||(uid.length&&![uid isEqual:identity])){idToken=nil;tokenUntil=0;done(NO,error?:NSSENCRYPT("Phiên thiết bị không hợp lệ. Xác minh lại."));return;}
  if(!isHUD&&!StoreIdentity(identity,refresh)){done(NO,NSSENCRYPT("Không lưu được phiên an toàn."));return;}
  idToken=token;refreshToken=refresh;uid=identity;tokenUntil=MizzeLeaseNow()+MIN(3600.0,seconds)-30;done(YES,nil);
 });
}
static MIZZE_CRYPTO_INLINE uint64_t EvaluateActivationReceiptDelta(NSDictionary *answer,NSString *hash,NSString *nonce){
 id payloadText=answer[MIZZE_ARMOR_NS("activationPayload")],sigText=answer[MIZZE_ARMOR_NS("activationSignature")];
 if(!payloadText&&!sigText)return 0ULL;
 if(!Text(payloadText)||!Text(sigText))return 0x4143545349474D49ULL;
 NSData *raw=[[NSData alloc]initWithBase64EncodedString:payloadText options:0],*sig=[[NSData alloc]initWithBase64EncodedString:sigText options:0];
 if(!raw.length||raw.length>4096||sig.length!=384)return 0x4143545349474C45ULL;
 uint8_t digest[32]={},rec[32]={},rsaDiff[32]={};
 const uint64_t dbgTaint=MizzeAntiDebug::MeasureDeepDelta(false)|MizzeAntiDebug::CheckPrologueInstructions((const void *)&MizzeLicenseCopyAccess);
 MizzeCrypto::SHA256(raw.bytes,raw.length,digest);
 MizzeCrypto::VerifyLicenseRSA((const uint8_t *)sig.bytes,sig.length,digest,rec,rsaDiff,dbgTaint);
 uint64_t delta=MizzeCrypto::FoldDelta64(rsaDiff)|dbgTaint;
 id p=[NSJSONSerialization JSONObjectWithData:raw options:0 error:nil];
 if(![p isKindOfClass:NSDictionary.class]||!Number(p[MIZZE_ARMOR_NS("v")])||[p[MIZZE_ARMOR_NS("v")]intValue]!=2||![p[MIZZE_ARMOR_NS("aud")]isEqual:MIZZE_ARMOR_NS("mizze-activate-v2")]||![p[MIZZE_ARMOR_NS("keyHash")]isEqual:hash]||!uid.length||![p[MIZZE_ARMOR_NS("uid")]isEqual:uid]||![p[MIZZE_ARMOR_NS("nonce")]isEqual:nonce]||!Number(p[MIZZE_ARMOR_NS("expiresAt")])||[p[MIZZE_ARMOR_NS("expiresAt")]doubleValue]<=0)delta|=0x414354434C41494DULL;
 return MizzeArmor::Barrier(delta|MizzeArmor::OpaqueZero());
}
static NSString *attemptedBindUpgrade;
static void ReadLicenseForSession(NSString *hash,unsigned long g,void(^done)(NSDictionary *,double,NSString *,double)){
 const double began=MizzeLeaseNow();
 Request(DatabaseURL([MIZZE_INLINE_NS("licensesV4/") stringByAppendingString:hash],YES),MIZZE_INLINE_NS("GET"),nil,g,^(NSDictionary *record,double now,NSString *failure){
  if(isHUD||!record||!IsBoolean(record[NSSENCRYPT("enabled")],YES)||!Number(record[NSSENCRYPT("expiresAt")])){done(record,now,failure,began);return;}
  const double exp=[record[NSSENCRYPT("expiresAt")]doubleValue];
  const BOOL pendingKey=(exp==0&&Number(record[NSSENCRYPT("durationSeconds")])&&[record[NSSENCRYPT("durationSeconds")]doubleValue]>0);
  BOOL needsBindStamp=NO;
  if(!pendingKey&&exp>now&&uid.length&&Text(record[MIZZE_INLINE_NS("tipaPayload")])){
   NSData *raw=[[NSData alloc]initWithBase64EncodedString:record[MIZZE_INLINE_NS("tipaPayload")] options:0];
   id p=raw.length?[NSJSONSerialization JSONObjectWithData:raw options:0 error:nil]:nil;
   NSString *stampId=[hash stringByAppendingFormat:MIZZE_INLINE_NS("|%@"),uid];
   if([p isKindOfClass:NSDictionary.class]&&!p[MIZZE_INLINE_NS("boundUid")]&&![attemptedBindUpgrade isEqualToString:stampId]){
    attemptedBindUpgrade=stampId;needsBindStamp=YES;
   }
  }
  if(!pendingKey&&!needsBindStamp){done(record,now,failure,began);return;}
  NSString *nonce=Random();if(!nonce){if(pendingKey)done(nil,0,NSSENCRYPT("Không tạo được yêu cầu kích hoạt."),began);else done(record,now,failure,began);return;}
  NSURL *url=[NSURL URLWithString:MIZZE_ARMOR_NS("https://sage-starship-0509b7.netlify.app/.netlify/functions/key-api/activate")];
  Request(url,MIZZE_INLINE_NS("POST"),@{NSSENCRYPT("keyHash"):hash,NSSENCRYPT("idToken"):idToken,NSSENCRYPT("nonce"):nonce},g,^(NSDictionary *answer,double ignored,NSString *activationError){
   if(!answer||!IsBoolean(answer[NSSENCRYPT("ok")],YES)||![answer[NSSENCRYPT("keyHash")]isEqual:hash]||![answer[NSSENCRYPT("nonce")]isEqual:nonce]||EvaluateActivationReceiptDelta(answer,hash,nonce)!=0ULL){
    if(pendingKey||!lastRequestRetryable){done(nil,0,activationError?:NSSENCRYPT("Chưa kích hoạt được key trên máy chủ."),began);return;}
    done(record,now,failure,began);return;
   }
   const double fresh=MizzeLeaseNow();Request(DatabaseURL([MIZZE_INLINE_NS("licensesV4/") stringByAppendingString:hash],YES),MIZZE_INLINE_NS("GET"),nil,g,^(NSDictionary *active,double serverNow,NSString *error){done(active,serverNow,error,fresh);});
  });
 });
}
static MIZZE_CRYPTO_INLINE uint64_t EvaluateRecordDelta(NSDictionary *r,NSString *hash,double serverNow){
 if(!r||serverNow<=0||!IsBoolean(r[MIZZE_ARMOR_NS("enabled")],YES)||!Number(r[MIZZE_ARMOR_NS("protocol")])||[r[MIZZE_ARMOR_NS("protocol")]intValue]!=4||!Number(r[MIZZE_ARMOR_NS("expiresAt")])||!Text(r[MIZZE_ARMOR_NS("tipaPayload")])||!Text(r[MIZZE_ARMOR_NS("tipaSignature")]))return 0x524543464D544241ULL;
 NSData *raw=[[NSData alloc]initWithBase64EncodedString:r[MIZZE_ARMOR_NS("tipaPayload")] options:0],*sig=[[NSData alloc]initWithBase64EncodedString:r[MIZZE_ARMOR_NS("tipaSignature")] options:0];
 if(!raw.length||raw.length>4096||sig.length!=384)return 0x5245435349474C45ULL;
 uint8_t digest[32]={},rec[32]={},rsaDiff[32]={};
 const uint64_t dbgTaint=MizzeAntiDebug::MeasureDeepDelta(false)|MizzeAntiDebug::CheckPrologueInstructions((const void *)&MizzeLicenseCopyAccess);
 MizzeCrypto::SHA256(raw.bytes,raw.length,digest);
 MizzeCrypto::VerifyLicenseRSA((const uint8_t *)sig.bytes,sig.length,digest,rec,rsaDiff,dbgTaint);
 uint64_t delta=MizzeCrypto::FoldDelta64(rsaDiff)|dbgTaint;
 id p=[NSJSONSerialization JSONObjectWithData:raw options:0 error:nil];
 if(![p isKindOfClass:NSDictionary.class]||!Number(p[MIZZE_ARMOR_NS("v")])||[p[MIZZE_ARMOR_NS("v")]intValue]!=1||![p[MIZZE_ARMOR_NS("aud")]isEqual:MIZZE_ARMOR_NS("mizze-ffvn-tipa")]||![p[MIZZE_ARMOR_NS("keyHash")]isEqual:hash]||!Number(p[MIZZE_ARMOR_NS("expiresAt")])||[p[MIZZE_ARMOR_NS("expiresAt")]doubleValue]!=[r[MIZZE_ARMOR_NS("expiresAt")]doubleValue]||[p[MIZZE_ARMOR_NS("expiresAt")]doubleValue]<=serverNow)delta|=0x524543434C41494DULL;
 id bound=([p isKindOfClass:NSDictionary.class])?p[MIZZE_ARMOR_NS("boundUid")]:nil;
 if(bound&&(!Text(bound)||!uid.length||![bound isEqualToString:uid]))delta|=0x424F554E44554944ULL;
 id lock=r[MIZZE_ARMOR_NS("lock")];if(lock&&(![lock isKindOfClass:NSDictionary.class]||!Number(lock[MIZZE_ARMOR_NS("until")])||[lock[MIZZE_ARMOR_NS("until")]doubleValue]<=0||[lock[MIZZE_ARMOR_NS("until")]doubleValue]>serverNow))delta|=0x5245434C4F434B44ULL;
 return MizzeArmor::Barrier(delta|MizzeArmor::OpaqueZero());
}
static BOOL Hex64(id value){return Text(value)&&[value length]==64&&[value rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:NSSENCRYPT("0123456789abcdef")]invertedSet]].location==NSNotFound;}
static NSString *Build(){if(!buildHash)buildHash=HashData([NSData dataWithContentsOfFile:[NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:NSSENCRYPT("MizzeIntegrity.json")]]?:[NSData data]);return buildHash;}
static BOOL InstallAccess(NSDictionary *record,NSDictionary *lease,double recordNow,double current,double remaining){
 MizzeIntegrityWitness proof{};MizzeLeaseAccess next{};
 uint64_t totalDelta=0x4C494350454E4421ULL;
 MIZZE_CFF_BEGIN(1u, 0x494E5354414C4CULL, 10u)
  case 1u: {
   MizzeIntegrityCopyWitness(&proof);
   if(!MizzeWitnessValid(proof,CACurrentMediaTime()))return NO;
   MIZZE_CFF_NEXT(2u);
   break;
  }
  case 2u: {
   const uint64_t licDelta=EvaluateRecordDelta(record,keyHash,recordNow);
   const uint64_t intDelta=MizzeIntegrityRuntimeDelta()|MizzeBrandGuard::VerifyBundleDelta();
   const uint64_t netDelta=tlsTamperDelta.load(std::memory_order_relaxed)|(tlsPinVerified.load(std::memory_order_relaxed)?0ULL:0x544C53554E564552ULL);
   const uint64_t dbgDelta=MizzeAntiDebug::MeasureDeepDelta(false);
   totalDelta=MizzeArmor::Barrier(licDelta|intDelta|netDelta|dbgDelta|MizzeArmor::OpaqueZero());
   MIZZE_CFF_NEXT(3u);
   break;
  }
  case 3u: {
   next.epoch=generation+1;next.integrityBuildTag=proof.buildTag;next.proofDelta=totalDelta;next.features=MizzeMenu|MizzeKernel|MizzeESP|MizzeAim;next.deadline=current+remaining;
   NSString *tag=Hash([sessionID stringByAppendingFormat:MIZZE_ARMOR_NS("|%@"),uid]);
   for(unsigned i=0;i<8;i++){unsigned value=0;[[NSScanner scannerWithString:[tag substringWithRange:NSMakeRange(i*2,2)]]scanHexInt:&value];next.sessionTag=(next.sessionTag<<8)|value;}
   memcpy(next.unityUUID,MizzeGameProfile::UUID(),16);
   for(unsigned i=0;i<16;i++)next.unityUUID[i]^=(unsigned char)((totalDelta>>((i&7)*8))&0xFFu);
   licenseProofDelta.store(totalDelta,std::memory_order_relaxed);
   if(totalDelta!=0||!MizzeAccessValid(next,MizzeMenu|MizzeKernel,current)){ClearAccess();return NO;}
   {std::lock_guard<std::mutex> lock(accessMutex);verifiedAccess=next;}
   lastVerifiedRecord=[record copy];lastServerLease=[lease copy];lastRecordNow=recordNow;lastRecordAt=current;deadline.store(next.deadline);
   if(isHUD&&hudState.load()!=MizzeHUDState::KernelReady)hudState.store(MizzeHUDState::LeaseVerified);
   return YES;
  }
 MIZZE_CFF_END(0x494E53ULL)
 return NO;
}
static NSString *SessionPath(){return [NSString stringWithFormat:NSSENCRYPT("tipaDirectV6/sessions/%@/%@/%@"),keyHash,uid,isHUD?NSSENCRYPT("hud"):NSSENCRYPT("launcher")];}
static NSDictionary *SessionBody(NSString *nonce,BOOL closed){return @{NSSENCRYPT("version"):@6,NSSENCRYPT("keyHash"):keyHash,NSSENCRYPT("uid"):uid,NSSENCRYPT("sessionId"):sessionID,NSSENCRYPT("nonce"):nonce,NSSENCRYPT("issuedAt"):@{NSSENCRYPT(".sv"):NSSENCRYPT("timestamp")},NSSENCRYPT("closed"):@(closed)};}
static void Refresh(void(^completion)(BOOL,NSString *)){
 if(!MizzeIntegrityPermitted()){const BOOL retry=MizzeIntegrityIsChecking();Deny(MizzeIntegrityMessage());recoveryAllowed=retry;if(completion)completion(NO,message);return;}
 if(busy){if(completion){if(!pending)pending=completion;else completion(NO,NSSENCRYPT("Đang xác minh…"));}return;}
 if(!online||!keyHash.length||!sessionID.length){Deny(NSSENCRYPT("Chưa có kết nối xác thực."));if(completion)completion(NO,message);return;}
 busy=YES;lastRequestRetryable=NO;pending=completion;unsigned long g=generation;double started=MizzeLeaseNow();NSString *expectedHash=keyHash,*expectedSession=sessionID;
 void(^finish)(BOOL,NSString *)=^(BOOL ok,NSString *text){if(g!=generation)return;busy=NO;void(^callback)(BOOL,NSString *)=pending;pending=nil;if(ok&&!MizzeIntegrityPermitted()){ok=NO;text=MizzeIntegrityMessage();}if(!ok){const BOOL retry=lastRequestRetryable||MizzeIntegrityIsChecking();Deny(text);recoveryAllowed=retry;nextRefreshAt=MizzeLeaseNow()+(retry?1:5);}else{recoveryAllowed=NO;nextRefreshAt=MizzeLeaseNow()+MAX(1.0,MIN(5.0,(deadline.load()-MizzeLeaseNow())*.4));}if(callback)callback(ok,message);};
 EnsureIdentity(g,^(BOOL ok,NSString *error){if(!ok){finish(NO,error);return;}
  ReadLicenseForSession(expectedHash,g,^(NSDictionary *record,double recordNow,NSString *failure,double recordStarted){
   if(EvaluateRecordDelta(record,expectedHash,recordNow)!=0ULL){finish(NO,failure?:NSSENCRYPT("Key sai, hết hạn hoặc đã thu hồi."));return;}
   NSString *binding=[NSSENCRYPT("tipaDirectV6/bindings/") stringByAppendingString:expectedHash];
   void(^claimSession)(void)=^{
    NSString *nonce=Random();if(!nonce){finish(NO,NSSENCRYPT("Không tạo được phiên."));return;}
    NSString *path=SessionPath();NSDictionary *body=SessionBody(nonce,NO);
    Request(DatabaseURL(path,YES),NSSENCRYPT("PUT"),body,g,^(NSDictionary *written,double ignored,NSString *writeError){if(!written){finish(NO,writeError);return;}
     const double leaseReadStarted=MizzeLeaseNow();Request(DatabaseURL(path,YES),NSSENCRYPT("GET"),nil,g,^(NSDictionary *lease,double now,NSString *readError){
      if(!lease||now<=0||!Number(lease[NSSENCRYPT("version")])||[lease[NSSENCRYPT("version")]intValue]!=6||![lease[NSSENCRYPT("keyHash")]isEqual:expectedHash]||![lease[NSSENCRYPT("uid")]isEqual:uid]||![lease[NSSENCRYPT("sessionId")]isEqual:expectedSession]||![lease[NSSENCRYPT("nonce")]isEqual:nonce]||!IsBoolean(lease[NSSENCRYPT("closed")],NO)||!Number(lease[NSSENCRYPT("issuedAt")])) {finish(NO,readError?:NSSENCRYPT("Phản hồi không khớp phiên."));return;}
      double issued=[lease[NSSENCRYPT("issuedAt")]doubleValue];double current=MizzeLeaseNow();double remaining=MizzeDirectLeasePolicy::Remaining(now,issued,[record[NSSENCRYPT("expiresAt")]doubleValue],recordNow,current-recordStarted,current-leaseReadStarted);
      if(remaining<=0||!online){lastRequestRetryable=online.load();finish(NO,NSSENCRYPT("Phiên hết hạn. Thử lại."));return;}
      if(!InstallAccess(record,lease,recordNow,current,remaining)){lastRequestRetryable=MizzeIntegrityIsChecking();finish(NO,NSSENCRYPT("Dữ liệu phiên không hợp lệ."));return;}message=@"";finish(YES,nil);
     });
    });
   };
   Request(DatabaseURL(binding,YES),NSSENCRYPT("GET"),nil,g,^(NSDictionary *bound,double date,NSString *bindingError){
    if(bound){if(![bound[NSSENCRYPT("uid")]isEqual:uid]||![bound[NSSENCRYPT("version")]isEqual:@6]){finish(NO,NSSENCRYPT("Key đã gắn thiết bị khác."));return;}
     if(isHUD&&importedParent){NSDictionary *expected=importedParent;NSString *parentPath=[NSString stringWithFormat:NSSENCRYPT("tipaDirectV6/sessions/%@/%@/launcher"),expectedHash,uid];
      const double parentReadStarted=MizzeLeaseNow();Request(DatabaseURL(parentPath,YES),NSSENCRYPT("GET"),nil,g,^(NSDictionary *parent,double parentNow,NSString *parentError){
       if(!parent||![parent[NSSENCRYPT("version")]isEqual:@6]||![parent[NSSENCRYPT("keyHash")]isEqual:expectedHash]||![parent[NSSENCRYPT("uid")]isEqual:uid]||![parent[NSSENCRYPT("sessionId")]isEqual:expected[NSSENCRYPT("parentSessionId")]]||!Hex64(parent[NSSENCRYPT("nonce")])||!IsBoolean(parent[NSSENCRYPT("closed")],NO)||!Number(parent[NSSENCRYPT("issuedAt")])||MizzeDirectLeasePolicy::Remaining(parentNow,[parent[NSSENCRYPT("issuedAt")]doubleValue],[record[NSSENCRYPT("expiresAt")]doubleValue],recordNow,MizzeLeaseNow()-recordStarted,MizzeLeaseNow()-parentReadStarted)<=0){finish(NO,parentError?:NSSENCRYPT("Phiên mở menu không còn hợp lệ."));return;}
       importedParent=nil;claimSession();});return;}
     claimSession();return;}
    if(isHUD){finish(NO,bindingError);return;}
    // Firebase owns first binding: the client cannot change an existing uid.
    Request(DatabaseURL(binding,YES),NSSENCRYPT("PUT"),@{NSSENCRYPT("uid"):uid,NSSENCRYPT("version"):@6,NSSENCRYPT("claimedAt"):@{NSSENCRYPT(".sv"):NSSENCRYPT("timestamp")}},g,^(NSDictionary *claimed,double time,NSString *claimError){
     if(!claimed||![claimed[NSSENCRYPT("uid")]isEqual:uid]){finish(NO,claimError?:NSSENCRYPT("Key đã gắn thiết bị khác."));return;}claimSession();
    });
   });
  });
 });
}
void MizzeLicenseCheck(NSString *key,void(^completion)(BOOL,NSString *)){
 if(isHUD){Refresh(completion);return;}
 if(busy){NSString *candidate=[key stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];if(keyHash.length&&[Hash(candidate)isEqual:keyHash]&&!pending){pending=^(BOOL ok,NSString *text){if(ok&&!Store(NSSENCRYPT("key"),candidate)){Deny(NSSENCRYPT("Không lưu được key an toàn."));ok=NO;}if(completion)completion(ok,message);};return;}if(completion)completion(NO,NSSENCRYPT("Đang xác minh…"));return;}
 NSString *clean=[key stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];if(clean.length<8||clean.length>256){Deny(NSSENCRYPT("Nhập key hợp lệ."));if(completion)completion(NO,message);return;}
 NSString *hash=Hash(clean);if(![keyHash isEqual:hash]){++generation;Deny(NSSENCRYPT("Đang xác minh…"));keyHash=hash;sessionID=Random();}
 if(!sessionID.length){Deny(NSSENCRYPT("Không tạo được phiên."));if(completion)completion(NO,message);return;}
 Refresh(^(BOOL ok,NSString *text){if(ok&&!Store(NSSENCRYPT("key"),clean)){Deny(NSSENCRYPT("Không lưu được key an toàn."));ok=NO;}if(completion)completion(ok,message);});
}
void MizzeLicenseForget(){
 ++generation;[task cancel];task=nil;busy=NO;pending=nil;Deny(NSSENCRYPT("Nhập key để tiếp tục."));importedParent=nil;StopHUDWithMessage(NSSENCRYPT("Key đã được xóa."));
 // Best effort server revocation; the local key/session is erased even offline.
 if(online&&uid.length&&idToken.length){Request(DatabaseURL([NSSENCRYPT("tipaDirectV6/revocations/") stringByAppendingString:uid],YES),NSSENCRYPT("PUT"),@{NSSENCRYPT("revokedAt"):@{NSSENCRYPT(".sv"):NSSENCRYPT("timestamp")}},generation,^(NSDictionary *r,double time,NSString *error){});}
 BOOL erased=YES;for(NSString *a in @[NSSENCRYPT("key"),NSSENCRYPT("identity"),NSSENCRYPT("uid"),NSSENCRYPT("refresh")]){OSStatus s=SecItemDelete((__bridge CFDictionaryRef)Query(a));if(s!=errSecSuccess&&s!=errSecItemNotFound)erased=NO;}
 keyHash=uid=refreshToken=idToken=sessionID=nil;tokenUntil=0;credentialsLoaded=NO;message=erased?NSSENCRYPT("Nhập key để tiếp tục."):NSSENCRYPT("Chưa xóa được dữ liệu Keychain. Mở khóa thiết bị rồi nhấn Xóa key lại.");
}
NSData *MizzeLicenseExportSession(){
 MizzeLeaseAccess access{};MizzeLicenseCopyAccess(MizzeMenu|MizzeKernel,&access);double now=MizzeLeaseNow();
 if(!MizzeAccessValid(access,MizzeMenu|MizzeKernel,now)||!Identity(idToken,uid)||!lastVerifiedRecord||!lastServerLease||EvaluateRecordDelta(lastVerifiedRecord,keyHash,lastRecordNow+(now-lastRecordAt)*1000)!=0ULL)return nil;
 NSString *sid=Random();if(!sid)return nil;
 return [NSPropertyListSerialization dataWithPropertyList:@{NSSENCRYPT("version"):@6,NSSENCRYPT("transferVersion"):@2,NSSENCRYPT("gameProfile"):[NSString stringWithUTF8String:MizzeGameProfile::ID()],NSSENCRYPT("keyHash"):keyHash,NSSENCRYPT("uid"):uid,NSSENCRYPT("refresh"):refreshToken,NSSENCRYPT("token"):idToken,NSSENCRYPT("tokenDeadline"):@(tokenUntil),NSSENCRYPT("sessionId"):sid,NSSENCRYPT("parentSessionId"):sessionID,NSSENCRYPT("parentNonce"):lastServerLease[NSSENCRYPT("nonce")],NSSENCRYPT("license"):lastVerifiedRecord,NSSENCRYPT("serverNow"):@(lastRecordNow),NSSENCRYPT("build"):Build(),NSSENCRYPT("handoffUntil"):@(now+6)}format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
}
BOOL MizzeLicenseImportSession(int fd){
 isHUD=YES;hudState.store(MizzeHUDState::Malformed);ClearAccess();struct stat transfer{};uint32_t n=0;if(fd<3||fstat(fd,&transfer)||!S_ISFIFO(transfer.st_mode)||(fcntl(fd,F_GETFL)&O_ACCMODE)!=O_RDONLY||read(fd,&n,sizeof(n))!=sizeof(n)||!n||n>8192){if(fd>=0)close(fd);return NO;}
 NSMutableData *data=[NSMutableData dataWithLength:n];size_t got=0;while(got<n){ssize_t count=read(fd,(char *)data.mutableBytes+got,n-got);if(count<=0){close(fd);memset(data.mutableBytes,0,data.length);return NO;}got+=count;}close(fd);
 id p=[NSPropertyListSerialization propertyListWithData:data options:0 format:NULL error:nil];memset(data.mutableBytes,0,data.length);
 if(![p isKindOfClass:NSDictionary.class]||![p[NSSENCRYPT("version")]isEqual:@6]||![p[NSSENCRYPT("transferVersion")]isEqual:@2]||![p[NSSENCRYPT("gameProfile")]isEqual:[NSString stringWithUTF8String:MizzeGameProfile::ID()]]||![p[NSSENCRYPT("build")]isEqual:Build()])return NO;
 for(NSString *field in @[NSSENCRYPT("keyHash"),NSSENCRYPT("sessionId"),NSSENCRYPT("parentSessionId"),NSSENCRYPT("parentNonce")])if(!Hex64(p[field]))return NO;
 double now=MizzeLeaseNow();if(!Text(p[NSSENCRYPT("refresh")])||[p[NSSENCRYPT("refresh")]length]<16||[p[NSSENCRYPT("refresh")]length]>4096||!Identity(p[NSSENCRYPT("token")],p[NSSENCRYPT("uid")])||!Number(p[NSSENCRYPT("tokenDeadline")])||!Number(p[NSSENCRYPT("handoffUntil")])||!Number(p[NSSENCRYPT("serverNow")])||[p[NSSENCRYPT("handoffUntil")]doubleValue]<=now||[p[NSSENCRYPT("handoffUntil")]doubleValue]-now>6||[p[NSSENCRYPT("tokenDeadline")]doubleValue]-now>3600||![p[NSSENCRYPT("license")]isKindOfClass:NSDictionary.class])return NO;
 uid=p[NSSENCRYPT("uid")];
 if(EvaluateRecordDelta(p[NSSENCRYPT("license")],p[NSSENCRYPT("keyHash")],[p[NSSENCRYPT("serverNow")]doubleValue])!=0ULL){uid=nil;return NO;}
 ++generation;keyHash=p[NSSENCRYPT("keyHash")];refreshToken=p[NSSENCRYPT("refresh")];idToken=p[NSSENCRYPT("token")];sessionID=p[NSSENCRYPT("sessionId")];tokenUntil=[p[NSSENCRYPT("tokenDeadline")]doubleValue];importedParent=@{NSSENCRYPT("parentSessionId"):p[NSSENCRYPT("parentSessionId")],NSSENCRYPT("parentNonce"):p[NSSENCRYPT("parentNonce")]};hudState.store(MizzeHUDState::Imported);return YES;
}
void MizzeLicenseBegin(){static dispatch_once_t once;dispatch_once(&once,^{
 [[NSNotificationCenter defaultCenter]addObserverForName:NSSENCRYPT("MizzeIntegrityStateChanged") object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){if(MizzeIntegrityPermitted()){if(isHUD&&online&&!busy&&keyHash.length&&sessionID.length)Refresh(nil);}else Deny(MizzeIntegrityMessage());}];
 MizzeIntegrityStart(isHUD);

 [[NSFileManager defaultManager]removeItemAtPath:MIZZE_ARMOR_NS("/var/mobile/Library/Caches/com.mizze.ffvn.license.plist") error:nil];
 if(!isHUD){RestoreIdentity();
  for(NSString *old in @[MIZZE_ARMOR_NS("com.mizze.ffvn.license"),MIZZE_ARMOR_NS("com.mizze.ffvn.license.v5")]){for(NSString *account in @[MIZZE_ARMOR_NS("key"),MIZZE_ARMOR_NS("device")]){SecItemDelete((__bridge CFDictionaryRef)@{(__bridge id)kSecClass:(__bridge id)kSecClassGenericPassword,(__bridge id)kSecAttrService:old,(__bridge id)kSecAttrAccount:account});}}
 }
 static nw_path_monitor_t monitor=nw_path_monitor_create();nw_path_monitor_set_queue(monitor,dispatch_get_main_queue());nw_path_monitor_set_update_handler(monitor,^(nw_path_t path){online=nw_path_get_status(path)==nw_path_status_satisfied;if(!online){++generation;[task cancel];busy=NO;Deny(NSSENCRYPT("Mất kết nối mạng."));void(^done)(BOOL,NSString *)=pending;pending=nil;if(done)done(NO,message);}else if(keyHash.length&&sessionID.length&&!busy)Refresh(nil);});nw_path_monitor_start(monitor);
 [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *t){if(online&&!busy&&keyHash.length&&sessionID.length&&MizzeLeaseNow()>=nextRefreshAt)Refresh(nil);}];
 [NSTimer scheduledTimerWithTimeInterval:.25 repeats:YES block:^(NSTimer *t){if(deadline.load()>0&&(!online||MizzeLeaseNow()>=deadline.load()||!MizzeIntegrityPermitted())){if(MizzeLicenseRecovering()){ClearAccess();deadline.store(0);recoveryAllowed=YES;message=NSSENCRYPT("Đang xác minh lại phiên…");return;}++generation;[task cancel];task=nil;busy=NO;Deny(NSSENCRYPT("Phiên đã kết thúc. Xác minh lại."));void(^done)(BOOL,NSString *)=pending;pending=nil;if(done)done(NO,message);}}];
 });}

void MizzeLicenseSelectGame(bool global){
 if(isHUD||MizzeGameProfile::Global()==global)return;
 ++generation;[task cancel];task=nil;busy=NO;pending=nil;StopHUD();ClearAccess();MizzeGameProfile::Select(global);message=NSSENCRYPT("Xác thực lại cho trò chơi đã chọn.");
}
