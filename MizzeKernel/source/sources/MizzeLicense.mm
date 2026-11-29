#include "mahoa.h"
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
static void ClearAccess(){std::lock_guard<std::mutex> lock(accessMutex);verifiedAccess={};}
void MizzeLicenseCopyAccess(unsigned feature,MizzeLeaseAccess *out){if(!out)return;*out={};MizzeIntegrityWitness proof{};MizzeIntegrityCopyWitness(&proof);if(!online.load()||!MizzeWitnessValid(proof,CACurrentMediaTime()))return;std::lock_guard<std::mutex> lock(accessMutex);if(std::memcmp(verifiedAccess.unityUUID,MizzeGameProfile::UUID(),16)==0&&verifiedAccess.integrityBuildTag==proof.buildTag&&MizzeAccessValid(verifiedAccess,feature,MizzeLeaseNow()))*out=verifiedAccess;}
void MizzeLicenseMarkKernelReady(unsigned long long tag){MizzeLeaseAccess a{};MizzeLicenseCopyAccess(MizzeKernel,&a);if(isHUD&&MizzeAccessValid(a,MizzeKernel,MizzeLeaseNow())&&a.sessionTag==tag)hudState.store(MizzeHUDState::KernelReady);}
MizzeHUDState MizzeLicenseHUDState(){return hudState.load();}
static NSURLSessionDataTask *task;
static void(^pending)(BOOL,NSString *);
static NSString *const service=NSSENCRYPT("com.mizze.ffvn.direct.v6");
static BOOL Text(id v){return [v isKindOfClass:NSString.class];}
static BOOL Number(id v){return [v isKindOfClass:NSNumber.class]&&CFGetTypeID((__bridge CFTypeRef)v)!=CFBooleanGetTypeID()&&isfinite([v doubleValue]);}
static BOOL IsBoolean(id v,BOOL expected){return v&&CFGetTypeID((__bridge CFTypeRef)v)==CFBooleanGetTypeID()&&[v boolValue]==expected;}
static NSString *HashData(NSData *data){unsigned char h[32];CC_SHA256(data.bytes,(CC_LONG)data.length,h);NSMutableString *s=[NSMutableString string];for(auto b:h)[s appendFormat:NSSENCRYPT("%02x"),b];return s;}
static NSString *Hash(NSString *s){return HashData([s dataUsingEncoding:NSUTF8StringEncoding]);}
static NSString *Random(){unsigned char b[32];if(SecRandomCopyBytes(kSecRandomDefault,sizeof(b),b))return nil;return HashData([NSData dataWithBytes:b length:sizeof(b)]);}
static NSMutableDictionary *Query(NSString *a){return [@{(__bridge id)kSecClass:(__bridge id)kSecClassGenericPassword,(__bridge id)kSecAttrService:service,(__bridge id)kSecAttrAccount:a,(__bridge id)kSecAttrAccessGroup:NSSENCRYPT("com.dts.bugchi"),(__bridge id)kSecAttrSynchronizable:@NO}mutableCopy];}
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
@interface m8fb1d6:NSObject<NSURLSessionTaskDelegate>
@end
@implementation m8fb1d6
-(void)URLSession:(NSURLSession *)s task:(NSURLSessionTask *)t willPerformHTTPRedirection:(NSHTTPURLResponse *)r newRequest:(NSURLRequest *)q completionHandler:(void (^)(NSURLRequest *))done{done(nil);}
@end
static NSURLSession *Session(){static NSURLSession *s;static dispatch_once_t once;dispatch_once(&once,^{NSURLSessionConfiguration *c=NSURLSessionConfiguration.ephemeralSessionConfiguration;c.timeoutIntervalForRequest=3;c.timeoutIntervalForResource=4;c.URLCache=nil;c.HTTPCookieStorage=nil;c.requestCachePolicy=NSURLRequestReloadIgnoringLocalCacheData;s=[NSURLSession sessionWithConfiguration:c delegate:[m8fb1d6 new] delegateQueue:nil];});return s;}
static NSURLSession *ActivationSession(){static NSURLSession *session;static dispatch_once_t once;dispatch_once(&once,^{NSURLSessionConfiguration *cfg=NSURLSessionConfiguration.ephemeralSessionConfiguration;cfg.timeoutIntervalForRequest=10;cfg.timeoutIntervalForResource=12;cfg.URLCache=nil;cfg.HTTPCookieStorage=nil;cfg.requestCachePolicy=NSURLRequestReloadIgnoringLocalCacheData;session=[NSURLSession sessionWithConfiguration:cfg delegate:[m8fb1d6 new] delegateQueue:nil];});return session;}
static NSURL *DatabaseURL(NSString *path,BOOL authenticated){NSURLComponents *c=[NSURLComponents componentsWithString:[MIZZE_FIREBASE stringByAppendingFormat:NSSENCRYPT("/%@.json"),path]];NSMutableArray *q=[NSMutableArray arrayWithObject:[NSURLQueryItem queryItemWithName:NSSENCRYPT("nonce") value:Random()?:@""]];if(authenticated&&idToken.length)[q addObject:[NSURLQueryItem queryItemWithName:NSSENCRYPT("auth") value:idToken]];c.queryItems=q;return c.URL;}
static void Request(NSURL *url,NSString *method,NSDictionary *body,unsigned long g,void(^done)(NSDictionary *,double,NSString *)){
 if(![url.scheme isEqual:NSSENCRYPT("https")]||!url.host.length){done(nil,0,NSSENCRYPT("Không kết nối được Firebase."));return;}
 NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:url];request.HTTPMethod=method;[request setValue:NSSENCRYPT("application/json") forHTTPHeaderField:NSSENCRYPT("Content-Type")];[request setValue:NSSENCRYPT("no-cache, no-store") forHTTPHeaderField:NSSENCRYPT("Cache-Control")];if(body)request.HTTPBody=[NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
 NSURLSession *transport=[url.host isEqual:NSSENCRYPT("sage-starship-0509b7.netlify.app")]?ActivationSession():Session();
 task=[transport dataTaskWithRequest:request completionHandler:^(NSData *data,NSURLResponse *response,NSError *error){
  NSDictionary *json=nil;double serverNow=0;NSString *failure=nil;BOOL retryable=error!=nil;
  if(error)failure=NSSENCRYPT("Không kết nối được Firebase.");
  else if(![response isKindOfClass:NSHTTPURLResponse.class]||![response.URL.scheme isEqual:NSSENCRYPT("https")]||![response.URL.host isEqual:url.host]||data.length>32768)failure=NSSENCRYPT("Phản hồi không hợp lệ.");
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
 // Identity is issued through trusted Firebase TLS and enforced by RTDB. This
 // parsing is a configuration/subject check, not local JWT signature validation.
 return [claims isKindOfClass:NSDictionary.class]&&[claims[NSSENCRYPT("aud")]isEqual:MIZZE_FIREBASE_PROJECT]&&[claims[NSSENCRYPT("iss")]isEqual:[NSSENCRYPT("https://securetoken.google.com/") stringByAppendingString:MIZZE_FIREBASE_PROJECT]]&&[claims[NSSENCRYPT("sub")]isEqual:identity];
}
static void EnsureIdentity(unsigned long g,void(^done)(BOOL,NSString *)){
 if(!isHUD&&!credentialsLoaded&&!RestoreIdentity()){done(NO,NSSENCRYPT("Không đọc được phiên an toàn. Mở khóa thiết bị rồi thử lại."));return;}
 if(idToken.length&&MizzeLeaseNow()<tokenUntil){done(Identity(idToken,uid),NSSENCRYPT("Phiên thiết bị không hợp lệ."));return;}
 BOOL renew=refreshToken.length>0;NSString *address=[NSString stringWithFormat:renew?NSSENCRYPT("https://securetoken.googleapis.com/v1/token?key=%@"):NSSENCRYPT("https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=%@"),MIZZE_FIREBASE_API_KEY];
 NSDictionary *body=renew?@{NSSENCRYPT("grant_type"):NSSENCRYPT("refresh_token"),NSSENCRYPT("refresh_token"):refreshToken}:@{NSSENCRYPT("returnSecureToken"):@YES};
 Request([NSURL URLWithString:address],NSSENCRYPT("POST"),body,g,^(NSDictionary *r,double now,NSString *error){
  NSString *token=r[renew?NSSENCRYPT("id_token"):NSSENCRYPT("idToken")],*refresh=r[renew?NSSENCRYPT("refresh_token"):NSSENCRYPT("refreshToken")],*identity=r[renew?NSSENCRYPT("user_id"):NSSENCRYPT("localId")];id life=r[renew?NSSENCRYPT("expires_in"):NSSENCRYPT("expiresIn")];
  double seconds=(Text(life)||Number(life))?[life doubleValue]:0;
  if(!r||!Text(refresh)||refresh.length<16||!Identity(token,identity)||seconds<60||seconds>7200||(uid.length&&![uid isEqual:identity])){idToken=nil;tokenUntil=0;done(NO,error?:NSSENCRYPT("Phiên thiết bị không hợp lệ. Xác minh lại."));return;}
  if(!isHUD&&!StoreIdentity(identity,refresh)){done(NO,NSSENCRYPT("Không lưu được phiên an toàn."));return;}
  idToken=token;refreshToken=refresh;uid=identity;tokenUntil=MizzeLeaseNow()+MIN(3600.0,seconds)-30;done(YES,nil);
 });
}
static void ReadLicenseForSession(NSString *hash,unsigned long g,void(^done)(NSDictionary *,double,NSString *,double)){
 const double began=MizzeLeaseNow();
 Request(DatabaseURL([NSSENCRYPT("licensesV4/") stringByAppendingString:hash],NO),NSSENCRYPT("GET"),nil,g,^(NSDictionary *record,double now,NSString *failure){
  if(isHUD||!record||!IsBoolean(record[NSSENCRYPT("enabled")],YES)||!Number(record[NSSENCRYPT("expiresAt")])||[record[NSSENCRYPT("expiresAt")]doubleValue]!=0||!Number(record[NSSENCRYPT("durationSeconds")])||[record[NSSENCRYPT("durationSeconds")]doubleValue]<=0){done(record,now,failure,began);return;}
  NSString *nonce=Random();if(!nonce){done(nil,0,NSSENCRYPT("Không tạo được yêu cầu kích hoạt."),began);return;}
  NSURL *url=[NSURL URLWithString:NSSENCRYPT("https://sage-starship-0509b7.netlify.app/.netlify/functions/key-api/activate")];
  Request(url,NSSENCRYPT("POST"),@{NSSENCRYPT("keyHash"):hash,NSSENCRYPT("idToken"):idToken,NSSENCRYPT("nonce"):nonce},g,^(NSDictionary *answer,double ignored,NSString *activationError){
   if(!answer||!IsBoolean(answer[NSSENCRYPT("ok")],YES)||![answer[NSSENCRYPT("keyHash")]isEqual:hash]||![answer[NSSENCRYPT("nonce")]isEqual:nonce]){done(nil,0,activationError?:NSSENCRYPT("Chưa kích hoạt được key trên máy chủ."),began);return;}
   const double fresh=MizzeLeaseNow();Request(DatabaseURL([NSSENCRYPT("licensesV4/") stringByAppendingString:hash],NO),NSSENCRYPT("GET"),nil,g,^(NSDictionary *active,double serverNow,NSString *error){done(active,serverNow,error,fresh);});
  });
 });
}
static BOOL VerifyRecord(NSDictionary *r,NSString *hash,double serverNow){
 if(!r||serverNow<=0||!IsBoolean(r[NSSENCRYPT("enabled")],YES)||!Number(r[NSSENCRYPT("protocol")])||[r[NSSENCRYPT("protocol")]intValue]!=4||!Number(r[NSSENCRYPT("expiresAt")])||!Text(r[NSSENCRYPT("tipaPayload")])||!Text(r[NSSENCRYPT("tipaSignature")]))return NO;
 NSData *raw=[[NSData alloc]initWithBase64EncodedString:r[NSSENCRYPT("tipaPayload")] options:0],*sig=[[NSData alloc]initWithBase64EncodedString:r[NSSENCRYPT("tipaSignature")] options:0];if(!raw.length||raw.length>4096||sig.length!=384)return NO;
 NSData *der=[[NSData alloc]initWithBase64EncodedString:MIZZE_LICENSE_PUBLIC options:0];SecKeyRef pub=SecKeyCreateWithData((__bridge CFDataRef)der,(__bridge CFDictionaryRef)@{(__bridge id)kSecAttrKeyType:(__bridge id)kSecAttrKeyTypeRSA,(__bridge id)kSecAttrKeyClass:(__bridge id)kSecAttrKeyClassPublic,(__bridge id)kSecAttrKeySizeInBits:@3072},NULL);
 BOOL valid=pub&&SecKeyVerifySignature(pub,kSecKeyAlgorithmRSASignatureMessagePKCS1v15SHA256,(__bridge CFDataRef)raw,(__bridge CFDataRef)sig,NULL);if(pub)CFRelease(pub);if(!valid)return NO;
 id p=[NSJSONSerialization JSONObjectWithData:raw options:0 error:nil];if(![p isKindOfClass:NSDictionary.class]||!Number(p[NSSENCRYPT("v")])||[p[NSSENCRYPT("v")]intValue]!=1||![p[NSSENCRYPT("aud")]isEqual:NSSENCRYPT("mizze-ffvn-tipa")]||![p[NSSENCRYPT("keyHash")]isEqual:hash]||!Number(p[NSSENCRYPT("expiresAt")])||[p[NSSENCRYPT("expiresAt")]doubleValue]!=[r[NSSENCRYPT("expiresAt")]doubleValue]||[p[NSSENCRYPT("expiresAt")]doubleValue]<=serverNow)return NO;
 id lock=r[NSSENCRYPT("lock")];if(lock&&(![lock isKindOfClass:NSDictionary.class]||!Number(lock[NSSENCRYPT("until")])||[lock[NSSENCRYPT("until")]doubleValue]<=0||[lock[NSSENCRYPT("until")]doubleValue]>serverNow))return NO;
 return YES;
}
static BOOL Hex64(id value){return Text(value)&&[value length]==64&&[value rangeOfCharacterFromSet:[[NSCharacterSet characterSetWithCharactersInString:NSSENCRYPT("0123456789abcdef")]invertedSet]].location==NSNotFound;}
static NSString *Build(){if(!buildHash)buildHash=HashData([NSData dataWithContentsOfFile:[NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:NSSENCRYPT("MizzeIntegrity.json")]]?:[NSData data]);return buildHash;}
static BOOL InstallAccess(NSDictionary *record,NSDictionary *lease,double recordNow,double current,double remaining){
 MizzeIntegrityWitness proof{};MizzeIntegrityCopyWitness(&proof);if(!MizzeWitnessValid(proof,CACurrentMediaTime()))return NO;
 MizzeLeaseAccess next{};next.epoch=generation+1;next.integrityBuildTag=proof.buildTag;next.features=MizzeMenu|MizzeKernel|MizzeESP|MizzeAim;next.deadline=current+remaining;
 NSString *tag=Hash([sessionID stringByAppendingFormat:NSSENCRYPT("|%@"),uid]);for(unsigned i=0;i<8;i++){unsigned value=0;[[NSScanner scannerWithString:[tag substringWithRange:NSMakeRange(i*2,2)]]scanHexInt:&value];next.sessionTag=(next.sessionTag<<8)|value;}
 memcpy(next.unityUUID,MizzeGameProfile::UUID(),16);if(!MizzeAccessValid(next,MizzeMenu|MizzeKernel,current))return NO;
 {std::lock_guard<std::mutex> lock(accessMutex);verifiedAccess=next;}
 lastVerifiedRecord=[record copy];lastServerLease=[lease copy];lastRecordNow=recordNow;lastRecordAt=current;deadline.store(next.deadline);
 if(isHUD&&hudState.load()!=MizzeHUDState::KernelReady)hudState.store(MizzeHUDState::LeaseVerified);return YES;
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
   if(!VerifyRecord(record,expectedHash,recordNow)){finish(NO,failure?:NSSENCRYPT("Key sai, hết hạn hoặc đã thu hồi."));return;}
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
 if(!MizzeAccessValid(access,MizzeMenu|MizzeKernel,now)||!Identity(idToken,uid)||!lastVerifiedRecord||!lastServerLease||!VerifyRecord(lastVerifiedRecord,keyHash,lastRecordNow+(now-lastRecordAt)*1000))return nil;
 NSString *sid=Random();if(!sid)return nil;
 return [NSPropertyListSerialization dataWithPropertyList:@{NSSENCRYPT("version"):@6,NSSENCRYPT("transferVersion"):@2,NSSENCRYPT("gameProfile"):[NSString stringWithUTF8String:MizzeGameProfile::ID()],NSSENCRYPT("keyHash"):keyHash,NSSENCRYPT("uid"):uid,NSSENCRYPT("refresh"):refreshToken,NSSENCRYPT("token"):idToken,NSSENCRYPT("tokenDeadline"):@(tokenUntil),NSSENCRYPT("sessionId"):sid,NSSENCRYPT("parentSessionId"):sessionID,NSSENCRYPT("parentNonce"):lastServerLease[NSSENCRYPT("nonce")],NSSENCRYPT("license"):lastVerifiedRecord,NSSENCRYPT("serverNow"):@(lastRecordNow),NSSENCRYPT("build"):Build(),NSSENCRYPT("handoffUntil"):@(now+6)}format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
}
BOOL MizzeLicenseImportSession(int fd){
 isHUD=YES;hudState.store(MizzeHUDState::Malformed);ClearAccess();uint32_t n=0;if(fd!=198||read(fd,&n,sizeof(n))!=sizeof(n)||!n||n>8192){if(fd>=0)close(fd);return NO;}
 NSMutableData *data=[NSMutableData dataWithLength:n];size_t got=0;while(got<n){ssize_t count=read(fd,(char *)data.mutableBytes+got,n-got);if(count<=0){close(fd);memset(data.mutableBytes,0,data.length);return NO;}got+=count;}close(fd);
 id p=[NSPropertyListSerialization propertyListWithData:data options:0 format:NULL error:nil];memset(data.mutableBytes,0,data.length);
 if(![p isKindOfClass:NSDictionary.class]||![p[NSSENCRYPT("version")]isEqual:@6]||![p[NSSENCRYPT("transferVersion")]isEqual:@2]||![p[NSSENCRYPT("gameProfile")]isEqual:[NSString stringWithUTF8String:MizzeGameProfile::ID()]]||![p[NSSENCRYPT("build")]isEqual:Build()])return NO;
 for(NSString *field in @[NSSENCRYPT("keyHash"),NSSENCRYPT("sessionId"),NSSENCRYPT("parentSessionId"),NSSENCRYPT("parentNonce")])if(!Hex64(p[field]))return NO;
 double now=MizzeLeaseNow();if(!Text(p[NSSENCRYPT("refresh")])||[p[NSSENCRYPT("refresh")]length]<16||[p[NSSENCRYPT("refresh")]length]>4096||!Identity(p[NSSENCRYPT("token")],p[NSSENCRYPT("uid")])||!Number(p[NSSENCRYPT("tokenDeadline")])||!Number(p[NSSENCRYPT("handoffUntil")])||!Number(p[NSSENCRYPT("serverNow")])||[p[NSSENCRYPT("handoffUntil")]doubleValue]<=now||[p[NSSENCRYPT("handoffUntil")]doubleValue]-now>6||[p[NSSENCRYPT("tokenDeadline")]doubleValue]-now>3600||![p[NSSENCRYPT("license")]isKindOfClass:NSDictionary.class]||!VerifyRecord(p[NSSENCRYPT("license")],p[NSSENCRYPT("keyHash")],[p[NSSENCRYPT("serverNow")]doubleValue]))return NO;
 ++generation;keyHash=p[NSSENCRYPT("keyHash")];uid=p[NSSENCRYPT("uid")];refreshToken=p[NSSENCRYPT("refresh")];idToken=p[NSSENCRYPT("token")];sessionID=p[NSSENCRYPT("sessionId")];tokenUntil=[p[NSSENCRYPT("tokenDeadline")]doubleValue];importedParent=@{NSSENCRYPT("parentSessionId"):p[NSSENCRYPT("parentSessionId")],NSSENCRYPT("parentNonce"):p[NSSENCRYPT("parentNonce")]};hudState.store(MizzeHUDState::Imported);return YES;
}
void MizzeLicenseBegin(){static dispatch_once_t once;dispatch_once(&once,^{
 [[NSNotificationCenter defaultCenter]addObserverForName:NSSENCRYPT("MizzeIntegrityStateChanged") object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){if(MizzeIntegrityPermitted()){if(isHUD&&online&&!busy&&keyHash.length&&sessionID.length)Refresh(nil);}else Deny(MizzeIntegrityMessage());}];
 MizzeIntegrityStart(isHUD);

 [[NSFileManager defaultManager]removeItemAtPath:NSSENCRYPT("/var/mobile/Library/Caches/com.mizze.ffvn.license.plist") error:nil];
 if(!isHUD){RestoreIdentity();
  for(NSString *old in @[NSSENCRYPT("com.mizze.ffvn.license"),NSSENCRYPT("com.mizze.ffvn.license.v5")]){for(NSString *account in @[NSSENCRYPT("key"),NSSENCRYPT("device")]){SecItemDelete((__bridge CFDictionaryRef)@{(__bridge id)kSecClass:(__bridge id)kSecClassGenericPassword,(__bridge id)kSecAttrService:old,(__bridge id)kSecAttrAccount:account});}}
 }
 static nw_path_monitor_t monitor=nw_path_monitor_create();nw_path_monitor_set_queue(monitor,dispatch_get_main_queue());nw_path_monitor_set_update_handler(monitor,^(nw_path_t path){online=nw_path_get_status(path)==nw_path_status_satisfied;if(!online){++generation;[task cancel];busy=NO;Deny(NSSENCRYPT("Mất kết nối mạng."));void(^done)(BOOL,NSString *)=pending;pending=nil;if(done)done(NO,message);}else if(keyHash.length&&sessionID.length&&!busy)Refresh(nil);});nw_path_monitor_start(monitor);
 [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *t){if(online&&!busy&&keyHash.length&&sessionID.length&&MizzeLeaseNow()>=nextRefreshAt)Refresh(nil);}];
 [NSTimer scheduledTimerWithTimeInterval:.25 repeats:YES block:^(NSTimer *t){if(deadline.load()>0&&(!online||MizzeLeaseNow()>=deadline.load()||!MizzeIntegrityPermitted())){if(MizzeLicenseRecovering()){ClearAccess();deadline.store(0);recoveryAllowed=YES;message=NSSENCRYPT("Đang xác minh lại phiên…");return;}++generation;[task cancel];task=nil;busy=NO;Deny(NSSENCRYPT("Phiên đã kết thúc. Xác minh lại."));void(^done)(BOOL,NSString *)=pending;pending=nil;if(done)done(NO,message);}}];
 });}

void MizzeLicenseSelectGame(bool global){
 if(isHUD||MizzeGameProfile::Global()==global)return;
 ++generation;[task cancel];task=nil;busy=NO;pending=nil;StopHUD();ClearAccess();MizzeGameProfile::Select(global);message=NSSENCRYPT("Xác thực lại cho trò chơi đã chọn.");
}
