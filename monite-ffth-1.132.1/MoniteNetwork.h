#ifndef MoniteNetwork_h
#define MoniteNetwork_h

#import <Foundation/Foundation.h>
#include <string>
#include "nlohmann/json.hpp"
#import <UIKit/UIKit.h>
#import <CoreText/CoreText.h>
#import "obfuscate.h"

/// Constantes públicas (definidas em MoniteNetwork.mm)
extern NSString * const kMoniteHostNS;
extern const int        kMonitePort;
extern const BOOL       kMoniteUseTLS;
extern const uint8_t    kMoniteUDIDKey[32];
#define NS_ENC(lit)   ([NSString stringWithUTF8String:AY_OBFUSCATE(lit)])
#define C_ENC(lit)    (OBF_C(lit))
#define S_ENC(lit)    std::string(C_ENC(lit))

typedef NS_ENUM(NSInteger, MoniteAssetKind) {
    MoniteAssetKindIcon,
    MoniteAssetKindFont
};

BOOL monite_http_post_raw(NSString *hostNS, int port, BOOL useTLS,
                          NSString *pathNS,
                          const char *body, size_t body_len,
                          std::string &out_body_only);

BOOL MoniteCheckSHA256(NSData *data, NSString *expectHex);

BOOL MonitePostJSONEncrypted(NSString *path,
                             const nlohmann::json &payload,
                             nlohmann::json &outJSON);

NSData *MoniteFetchAssetRemoteInMemory(MoniteAssetKind kind,
                                       NSString *name,
                                       NSString *fmt,
                                       NSInteger *outVer);

UIFont *MoniteFontFromRemoteOnly(NSString *postName,
                                 NSString *displayName,
                                 NSString *fmt,
                                 CGFloat size,
                                 NSInteger *verOut);

UIImage *MoniteIconFromRemoteOnly(NSString *name, NSInteger *verOut);

#endif /* MoniteNetwork_h */