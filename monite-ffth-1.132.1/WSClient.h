 #import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSUInteger, WSKeyStatus) {
  WSKeyActive,
  WSKeyExpired,
  WSKeyDisabled
};
typedef void (^WSOnHello)(NSInteger v);
typedef void (^WSOnAuthOK)(WSKeyStatus status, long long expiresAt, NSString * _Nullable udid, BOOL banned);
typedef void (^WSOnKeyState)(WSKeyStatus status, long long expiresAt);
typedef void (^WSOnDeviceState)(NSString *udid, BOOL banned);
typedef void (^WSOnErrorMsg)(NSString *code);
typedef void (^WSOnClosed)(NSInteger code, NSString * _Nullable reason);
typedef void (^WSOnConnected)(void);
typedef void (^WSOnIcons)(NSDictionary<NSString *, NSString *> *iconsMap);
@interface WSClient : NSObject <NSURLSessionDelegate, NSURLSessionTaskDelegate, NSURLSessionWebSocketDelegate>
@property (atomic, copy) NSString *keyID;
@property (atomic, copy) NSURL *url;
@property (nonatomic, copy, nullable) WSOnConnected onConnected;
@property (nonatomic, copy, nullable) WSOnHello onHello;
@property (nonatomic, copy, nullable) WSOnAuthOK onAuthOK;
@property (nonatomic, copy, nullable) WSOnKeyState onKeyState;
@property (nonatomic, copy, nullable) WSOnDeviceState onDeviceState;
@property (nonatomic, copy, nullable) WSOnErrorMsg onErrorMsg;
@property (nonatomic, copy, nullable) WSOnClosed onClosed;
@property (nonatomic, copy) void (^onMenuPermission)(BOOL granted, NSString *action, NSNumber *openValue);
@property (nonatomic, copy) void (^onShowKeysChange)(BOOL show);
@property (nonatomic, copy, nullable) WSOnIcons onIcons;
@property (nonatomic, copy) void (^onLanguagesMeta)(NSArray<NSDictionary *> *langs);
@property (nonatomic, copy) void (^onLanguageStrings)(NSString *langCode,
                                                  NSDictionary<NSString *, NSString *> *strings);

- (instancetype)initWithURL:(NSURL *)url keyID:(NSString *)keyID NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
- (void)connect;
- (void)disconnect;
- (void)updateKeyID:(NSString *)keyID;
- (BOOL)isSessionReady;
- (BOOL)requestMenuAction:(NSString *)action openValue:(NSNumber * _Nullable)openValue;
- (void)prepareBackground:(BOOL)begin;
- (BOOL)hasSocketTask;
- (void)reAuthenticate;
@end
NS_ASSUME_NONNULL_END
