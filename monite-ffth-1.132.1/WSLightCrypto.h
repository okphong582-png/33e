// WSLightCrypto.h
#import <Foundation/Foundation.h>

FOUNDATION_EXPORT BOOL WSLightEncodeJSON(
    id _Nullable jsonObject,
    NSString * _Nullable __autoreleasing * _Nullable outString
);

FOUNDATION_EXPORT NSDictionary * _Nullable WSLightDecodeJSON(
    NSString * _Nullable payload
);
