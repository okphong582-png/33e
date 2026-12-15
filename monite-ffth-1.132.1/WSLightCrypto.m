// WSLightCrypto.m
#import "WSLightCrypto.h"

BOOL WSLightEncodeJSON(id _Nullable jsonObject,
                       NSString * _Nullable __autoreleasing * _Nullable outString) {
    if (!jsonObject || !outString) return NO;

    NSError *err = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:jsonObject
                                                   options:0
                                                     error:&err];
    if (!data || err) return NO;

    NSString *str = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!str) return NO;

    *outString = str;
    return YES;
}

NSDictionary * _Nullable WSLightDecodeJSON(NSString * _Nullable payload) {
    if (!payload.length) return nil;

    NSData *data = [payload dataUsingEncoding:NSUTF8StringEncoding];
    if (!data) return nil;

    id obj = [NSJSONSerialization JSONObjectWithData:data
                                             options:0
                                               error:nil];
    if (![obj isKindOfClass:NSDictionary.class]) {
        return nil;
    }
    return (NSDictionary *)obj;
}
