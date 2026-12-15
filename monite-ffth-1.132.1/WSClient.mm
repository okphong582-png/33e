// WSClient.m

#import "WSClient.h"
#import <UIKit/UIKit.h>
#import "WSFatal.h"
#include "obfuscate.h"
#import "WSLightCrypto.h"
#import "MenuControl.h"
#import <CoreLocation/CoreLocation.h>
#include <string>

extern BOOL gAppInBackground;

// Alerts utilitários externos
extern void PresentErrorAlertWithTitle(NSString *title, NSString *message);
extern void PresentMoniteMessage(NSString *title,
                                 NSString *message,
                                 NSString *buttonTitle,
                                 dispatch_block_t handler);
extern void DismissMoniteMessage(void);

extern void MenuEnsureState(BOOL open);
extern void ShowPersistentKeyAlert(NSString *keyID);
extern void DismissPersistentKeyAlert(void);
extern void WSFatalHardExit(void);

extern std::string g_savedKey;
extern BOOL gWSExiting;
extern BOOL sDidRequestInitialOpen;

@interface WSClient () <
    NSURLSessionWebSocketDelegate,
    NSURLSessionTaskDelegate,
    CLLocationManagerDelegate
>

@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) NSURLSessionWebSocketTask *task;
@property (nonatomic, assign) BOOL manuallyClosed;
@property (nonatomic, assign) NSInteger retryAttempt;
@property (nonatomic, assign) NSInteger consecutiveFailures;
@property (nonatomic, assign) BOOL gateOpened;
@property (nonatomic, assign) NSTimeInterval retryWindowEnd;

// Background / keepalive
@property (nonatomic, assign) UIBackgroundTaskIdentifier bgTask;
@property (nonatomic, strong) dispatch_source_t pongWatchdog;
@property (nonatomic, assign) NSTimeInterval lastPingAt;
@property (nonatomic, strong) NSOperationQueue *delegateQueue;

// Localização contínua
@property (nonatomic, strong) CLLocationManager *locationManager;
@property (nonatomic, assign) BOOL locationActive;

@end

@implementation WSClient

static const NSTimeInterval kRetryWindowMin = 60.0;
static const NSTimeInterval kRetryWindowMax = 120.0;

static int64_t gMenuReqSeq = 0;
static inline NSNumber *NextSeq(void) { return @(++gMenuReqSeq); }

static BOOL sLastSrvOpen = NO;
static double sLastSrvAt = 0.0;
static BOOL sPresentedServerDownAlert = NO;
static NSInteger sServerDownUserTries = 0;

// Declarado noutros ficheiros
extern BOOL sDidRequestInitialOpen;

static CFAbsoluteTime sLastUserTryAgainAt = 0.0;
static BOOL sUserTryAgainPending = NO;

static inline NSTimeInterval short_backoff(NSInteger attempt) {
    // 1s, 2s, depois linear 4 + 2*(n-2), limitado a 10s + jitter
    double base = (attempt <= 2) ? pow(2.0, attempt) : (4.0 + 2.0 * (attempt - 2));
    double jitter = drand48();
    return fmin(10.0, base + jitter);
}

- (instancetype)initWithURL:(NSURL *)url keyID:(NSString *)keyID {
    if ((self = [super init])) {
        _url = url;
        _keyID = [keyID copy];

        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        cfg.timeoutIntervalForRequest = 30;
        cfg.timeoutIntervalForResource = 3600; // sessão longa; pings evitam inatividade

        _delegateQueue = [NSOperationQueue new];
        _delegateQueue.maxConcurrentOperationCount = 1;

        _session = [NSURLSession sessionWithConfiguration:cfg
                                                 delegate:self
                                            delegateQueue:_delegateQueue];

        _consecutiveFailures = 0;
        _retryWindowEnd = 0;
        _bgTask = UIBackgroundTaskInvalid;
        _lastPingAt = 0;
        _locationActive = NO;
    }
    return self;
}

#pragma mark - Public API

- (void)connect {
    self.manuallyClosed = NO;
    self.gateOpened = NO;
    [self openSocket];
}

- (void)disconnect {
    self.manuallyClosed = YES;
    self.gateOpened = NO;
    self.retryWindowEnd = 0;
    [self _armPongWatchdog:NO];
    [self _endBGKeepAlive];

    if (self.task) {
        [self.task cancelWithCloseCode:NSURLSessionWebSocketCloseCodeNormalClosure
                                reason:nil];
        self.task = nil;
    }
}

- (void)updateKeyID:(NSString *)keyID {
    self.keyID = [keyID copy];
    self.manuallyClosed = NO;
    [self _armPongWatchdog:NO];
    [self _endBGKeepAlive];

    if (self.task) {
        [self.task cancelWithCloseCode:NSURLSessionWebSocketCloseCodeNormalClosure
                                reason:nil];
        self.task = nil;
    }

    self.retryAttempt = 0;
    self.consecutiveFailures = 0;
    self.retryWindowEnd = 0;
    [self connect];
}

#pragma mark - Internals

- (void)resetRetryWindowIfConnectedSignal {
    self.retryAttempt = 0;
    self.consecutiveFailures = 0;
    self.retryWindowEnd = 0;
    sPresentedServerDownAlert = NO;
    sServerDownUserTries = 0;
    DismissMoniteMessage();
}

- (void)openSocket {
    if (self.task) return;

    NSURLSessionWebSocketTask *t = [self.session webSocketTaskWithURL:self.url];
    self.task = t;
    [t resume];

    [self listen];
    [self sendAuth];
    [self schedulePing];
}

- (void)prepareBackground:(BOOL)begin {
    if (begin) {
        [self _beginBGKeepAlive];
    } else {
        [self _endBGKeepAlive];
    }
}

- (BOOL)hasSocketTask {
    return (self.task != nil && self.task.state == NSURLSessionTaskStateRunning);
}

- (void)reAuthenticate {
    [self sendAuth];
}

- (void)sendAuth {
    if (!self.keyID.length || !self.task) return;

    NSDictionary *auth = @{
        OBFNS("type"): OBFNS("auth"),
        OBFNS("key") : self.keyID,
        // IMPORTANTE: o token tem de bater certo com o documento em Mongo
        OBFNS("version_token"): @"bt_RoP5WERGWOqxKYNRw4u2DP7CqNTLyY"
    };

    NSString *payload = nil;
    if (!WSLightEncodeJSON(auth, &payload)) {
        return;
    }

    __weak typeof(self) weakSelf = self;
    NSURLSessionWebSocketMessage *msg =
        [[NSURLSessionWebSocketMessage alloc] initWithString:payload];

    [self.task sendMessage:msg
         completionHandler:^(NSError * _Nullable error) {
        if (error) {
            [weakSelf _scheduleReconnectReason:OBFNS("SEND_AUTH_ERR")];
        }
    }];
}

- (void)listen {
    __weak typeof(self) weakSelf = self;
    [self.task receiveMessageWithCompletionHandler:^(
        NSURLSessionWebSocketMessage * _Nullable message,
        NSError * _Nullable error)
    {
        if (error) {
            [weakSelf _scheduleReconnectReason:OBFNS("RECV_ERR")];
            return;
        }

        if (!gAppInBackground) {
            [weakSelf resetRetryWindowIfConnectedSignal];
        }

        if (message.type == NSURLSessionWebSocketMessageTypeString) {
            NSString *payload = message.string;
            NSDictionary *obj = WSLightDecodeJSON(payload);
            if (obj) {
                [weakSelf handleMessage:obj];
            }
        }

        // volta a armar o receive para a próxima mensagem
        [weakSelf listen];
    }];
}

- (BOOL)isSessionReady {
    return (self.task != nil &&
            self.task.state == NSURLSessionTaskStateRunning &&
            self.gateOpened);
}

- (BOOL)requestMenuAction:(NSString *)action openValue:(NSNumber * _Nullable)openValue {
    if (![self isSessionReady]) return NO;
    if (!action.length) return NO;

    NSMutableDictionary *req = [@{
        OBFNS("type")  : OBFNS("menu_req"),
        OBFNS("action"): action,
        OBFNS("seq")   : NextSeq()
    } mutableCopy];

    if (openValue) {
        req[OBFNS("open")] = openValue;
    }

    NSString *payload = nil;
    if (!WSLightEncodeJSON(req, &payload)) {
        return NO;
    }

    __weak typeof(self) weakSelf = self;
    NSURLSessionWebSocketMessage *msg =
        [[NSURLSessionWebSocketMessage alloc] initWithString:payload];

    [self.task sendMessage:msg
         completionHandler:^(NSError * _Nullable error) {
        if (error) {
            [weakSelf _scheduleReconnectReason:OBFNS("SEND_MENU_REQ_ERR")];
        }
    }];

    return YES;
}

#pragma mark - Message handling

- (void)handleMessage:(NSDictionary *)msg {
    if (![msg isKindOfClass:NSDictionary.class]) return;

    NSString *type    = msg[OBFNS("type")];
    NSString *title   = msg[OBFNS("title")]   ?: @"";
    NSString *message = msg[OBFNS("message")] ?: @"";
    NSString *action  = msg[OBFNS("action")]  ?: @"show_alert";

    if ([type isEqualToString:OBFNS("hello")]) {

        if (!gAppInBackground) {
            [self resetRetryWindowIfConnectedSignal];
        }
        if (self.onHello) {
            self.onHello([msg[OBFNS("v")] integerValue]);
        }

    } else if ([type isEqualToString:OBFNS("auth_ok")]) {

        if (!gAppInBackground) {
            [self resetRetryWindowIfConnectedSignal];
        }

        NSString *statusStr = msg[OBFNS("status")] ?: @"";
        WSKeyStatus status = WSKeyActive;
        if ([statusStr isEqualToString:OBFNS("expired")]) {
            status = WSKeyExpired;
        } else if ([statusStr isEqualToString:OBFNS("disabled")]) {
            status = WSKeyDisabled;
        }

        long long expiresAt = [msg[OBFNS("expiresAt")] longLongValue];

        NSDictionary *device = msg[OBFNS("device")];
        NSString *udid       = device[OBFNS("udid")];
        BOOL banned          = [device[OBFNS("banned")] boolValue];

        self.gateOpened = (status == WSKeyActive && !banned);

        if (self.onAuthOK) {
            self.onAuthOK(status, expiresAt, udid, banned);
        }

        if (status != WSKeyActive || banned) {
            [self performServerAction:action withTitle:title message:message];
        }

    } else if ([type isEqualToString:OBFNS("key_state")]) {

        NSString *statusStr = msg[OBFNS("status")] ?: @"";
        WSKeyStatus status = WSKeyActive;
        if ([statusStr isEqualToString:OBFNS("expired")]) {
            status = WSKeyExpired;
        } else if ([statusStr isEqualToString:OBFNS("disabled")]) {
            status = WSKeyDisabled;
        }

        long long expiresAt = [msg[OBFNS("expiresAt")] longLongValue];

        if (status != WSKeyActive) {
            self.gateOpened = NO;
            [self.task cancelWithCloseCode:NSURLSessionWebSocketCloseCodeGoingAway
                                    reason:nil];
            self.task = nil;
            [self _scheduleReconnectReason:OBFNS("KEY_NOT_ACTIVE")];
            [self performServerAction:action withTitle:title message:message];
        }

        if (self.onKeyState) {
            self.onKeyState(status, expiresAt);
        }

    } else if ([type isEqualToString:OBFNS("device_state")]) {

        NSString *udid = msg[OBFNS("udid")] ?: @"";
        BOOL banned = [msg[OBFNS("banned")] boolValue];

        if (banned) {
            self.gateOpened = NO;
            [self.task cancelWithCloseCode:NSURLSessionWebSocketCloseCodeGoingAway
                                    reason:nil];
            self.task = nil;
            [self _scheduleReconnectReason:OBFNS("DEVICE_BANNED")];
            [self performServerAction:action withTitle:title message:message];
        }

        if (self.onDeviceState) {
            self.onDeviceState(udid, banned);
        }

    } else if ([type isEqualToString:OBFNS("error")]) {

        NSString *code = msg[OBFNS("code")] ?: OBFNS("UNKNOWN");

        if ([code isEqualToString:OBFNS("INVALID_KEY")]) {
            self.gateOpened = NO;
            [self.task cancelWithCloseCode:NSURLSessionWebSocketCloseCodePolicyViolation
                                    reason:nil];
            self.task = nil;
        } else {
            [self _scheduleReconnectReason:OBFNS("SERVER_ERR")];
        }

        if (self.onErrorMsg) {
            self.onErrorMsg(code);
        }

        [self performServerAction:action withTitle:title message:message];

    } else if ([type isEqualToString:OBFNS("flag")]) {

        NSString *flag = msg[OBFNS("flag")] ?: @"";
        id valueAny    = msg[OBFNS("value")];
        BOOL value = NO;

        if ([valueAny isKindOfClass:NSNumber.class]) {
            value = [(NSNumber *)valueAny boolValue];
        }

        if ([flag isEqualToString:OBFNS("show_keys")]) {
            if (self.onShowKeysChange) {
                self.onShowKeysChange(value);
            }
        }

    } else if ([type isEqualToString:OBFNS("icons")]) {

        id map = msg[OBFNS("icons")];
        if ([map isKindOfClass:NSDictionary.class]) {
            if (self.onIcons) {
                self.onIcons((NSDictionary *)map);
            }
        }

    } else if ([type isEqualToString:OBFNS("server_command")]) {

        // Comandos genéricos vindos do servidor: manutenção, force_logout, etc.
        [self performServerAction:action withTitle:title message:message];
    }
}

- (void)performServerAction:(NSString *)action
                  withTitle:(NSString *)title
                    message:(NSString *)message
{
    dispatch_async(dispatch_get_main_queue(), ^{
        BOOL hasText = (title.length > 0 && message.length > 0);

        if ([action isEqualToString:@"show_alert"]) {
            if (hasText) {
                PresentErrorAlertWithTitle(title, message);
            }

        } else if ([action isEqualToString:@"show_alert_and_close"]) {
            if (hasText) {
                PresentErrorAlertWithTitle(title, message);
            }
            MenuEnsureState(NO);
            sDidRequestInitialOpen = NO;
            [self disconnect];

        } else if ([action isEqualToString:@"close"]) {
            MenuEnsureState(NO);
            sDidRequestInitialOpen = NO;
            [self disconnect];

        } else if ([action isEqualToString:@"force_logout"]) {
            g_savedKey.clear();
            NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
            [ud removeObjectForKey:[NSString stringWithUTF8String:AY_OBFUSCATE("SavedLoginKey")]];
            [ud setBool:YES forKey:[NSString stringWithUTF8String:AY_OBFUSCATE("LastLoginFailed")]];
            [ud synchronize];

            MenuEnsureState(NO);
            sDidRequestInitialOpen = NO;
            [self disconnect];
        }
    });
}

- (void)requestLanguage:(NSString *)langCode {
    if (!langCode.length || !self.task) return;

    NSDictionary *req = @{
        OBFNS("type"): OBFNS("language_request"),
        OBFNS("code"): langCode
    };

    NSString *payload = nil;
    if (!WSLightEncodeJSON(req, &payload)) {
        return;
    }

    __weak typeof(self) weakSelf = self;
    NSURLSessionWebSocketMessage *msg =
        [[NSURLSessionWebSocketMessage alloc] initWithString:payload];

    [self.task sendMessage:msg
         completionHandler:^(NSError * _Nullable error) {
        if (error) {
            [weakSelf _scheduleReconnectReason:OBFNS("SEND_LANG_REQ_ERR")];
        }
    }];
}

#pragma mark - Ping / Pong

- (void)schedulePing {
    __weak typeof(self) weakSelf = self;
    NSTimeInterval interval = gAppInBackground ? 25.0 : 15.0;

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(interval * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (!weakSelf.task) return;

        weakSelf.lastPingAt = CFAbsoluteTimeGetCurrent();
        [weakSelf.task sendPingWithPongReceiveHandler:^(NSError * _Nullable error) {
            if (error) {
                [weakSelf _scheduleReconnectReason:OBFNS("PING_ERR")];
            } else {
                [weakSelf schedulePing];
            }
        }];
    });
}

- (void)_armPongWatchdog:(BOOL)enable {
    if (!enable) {
        if (self.pongWatchdog) {
            dispatch_source_cancel(self.pongWatchdog);
            self.pongWatchdog = nil;
        }
        return;
    }

    if (self.pongWatchdog) return;

    self.pongWatchdog = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER,
                                               0,
                                               0,
                                               dispatch_get_main_queue());
    dispatch_source_set_timer(self.pongWatchdog,
                              dispatch_time(DISPATCH_TIME_NOW, 0),
                              5 * NSEC_PER_SEC,
                              0);
    __weak typeof(self) w = self;
    dispatch_source_set_event_handler(self.pongWatchdog, ^{
        if (!w.task) return;

        NSTimeInterval now = CFAbsoluteTimeGetCurrent();
        NSTimeInterval ttl = gAppInBackground ? 40.0 : 20.0;

        if (w.lastPingAt > 0 && now - w.lastPingAt > ttl) {
            [w.task cancelWithCloseCode:NSURLSessionWebSocketCloseCodeGoingAway
                                  reason:nil];
            w.task = nil;
            [w _scheduleReconnectReason:OBFNS("PONG_TIMEOUT")];
        }
    });
    dispatch_resume(self.pongWatchdog);
}

#pragma mark - Background keepalive via localização contínua

- (void)_startLocationUpdatesInternal {
    if (self.locationActive) return;

    if (!self.locationManager) {
        self.locationManager = [[CLLocationManager alloc] init];
        self.locationManager.delegate = self;
        self.locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters;
        self.locationManager.distanceFilter = kCLDistanceFilterNone;

        CLAuthorizationStatus status = [CLLocationManager authorizationStatus];
        if (status == kCLAuthorizationStatusNotDetermined) {
            [self.locationManager requestAlwaysAuthorization];
        }
    }

    self.locationActive = YES;
    [self.locationManager startUpdatingLocation];
}

- (void)_stopLocationUpdatesInternal {
    if (self.locationManager) {
        [self.locationManager stopUpdatingLocation];
    }
    self.locationActive = NO;
}

- (void)_beginBGKeepAlive {
    if (self.bgTask != UIBackgroundTaskInvalid) {
        return;
    }

    UIApplication *app = UIApplication.sharedApplication;
    self.bgTask = [app beginBackgroundTaskWithName:@"ws-keepalive"
                                  expirationHandler:^{
        [self _stopLocationUpdatesInternal];
        if (self.task) {
            [self.task cancelWithCloseCode:NSURLSessionWebSocketCloseCodeGoingAway
                                    reason:nil];
            self.task = nil;
        }
        [self _armPongWatchdog:NO];
        [app endBackgroundTask:self.bgTask];
        self.bgTask = UIBackgroundTaskInvalid;
    }];

    [self _startLocationUpdatesInternal];
}

- (void)_endBGKeepAlive {
    if (self.bgTask != UIBackgroundTaskInvalid) {
        [UIApplication.sharedApplication endBackgroundTask:self.bgTask];
        self.bgTask = UIBackgroundTaskInvalid;
    }
    [self _stopLocationUpdatesInternal];
}

#pragma mark - CLLocationManagerDelegate

- (void)locationManager:(CLLocationManager *)manager
     didChangeAuthorizationStatus:(CLAuthorizationStatus)status
{
    if (status == kCLAuthorizationStatusDenied ||
        status == kCLAuthorizationStatusRestricted) {
        [self _stopLocationUpdatesInternal];
    }
}

- (void)locationManager:(CLLocationManager *)manager
       didFailWithError:(NSError *)error
{
    [self _stopLocationUpdatesInternal];
}

#pragma mark - User-driven reconnect

- (void)_userTryReconnectNow {
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (sUserTryAgainPending) return;
    if (sLastUserTryAgainAt > 0 && (now - sLastUserTryAgainAt) < 1.0) return;

    sLastUserTryAgainAt = now;
    sUserTryAgainPending = YES;

    double delay = 1.0 + drand48();
    __weak typeof(self) weakSelf = self;

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(delay * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) { sUserTryAgainPending = NO; return; }

        sServerDownUserTries++;
        if (sServerDownUserTries >= 5) {
            sUserTryAgainPending = NO;
            WSFatalHardExit();
            return;
        }

        sPresentedServerDownAlert = NO;
        self.retryAttempt = 0;
        self.consecutiveFailures = 0;
        self.retryWindowEnd = CFAbsoluteTimeGetCurrent();

        [self _armPongWatchdog:NO];
        if (self.task) {
            [self.task cancelWithCloseCode:NSURLSessionWebSocketCloseCodeGoingAway
                                    reason:nil];
            self.task = nil;
        }

        [self openSocket];
        sUserTryAgainPending = NO;
    });
}

#pragma mark - Retry window

- (void)_scheduleReconnectReason:(NSString *)reason {
    [self _armPongWatchdog:NO];
    [self scheduleReconnect:reason];
}

- (void)scheduleReconnect:(NSString *)reason {
    if (self.manuallyClosed) return;

    NSTimeInterval now = CFAbsoluteTimeGetCurrent();

    if (self.retryWindowEnd <= 0) {
        uint32_t span = 60u + arc4random_uniform(61u); // [60,120]
        self.retryWindowEnd = now + (NSTimeInterval)span;
        self.retryAttempt = 0;
        self.consecutiveFailures = 0;
    }

    if (now >= self.retryWindowEnd) {
        if (!sPresentedServerDownAlert && !gAppInBackground) {
            sPresentedServerDownAlert = YES;
            __weak typeof(self) weakSelf = self;
            PresentMoniteMessage(
                OBFNS("Server temporarily unavailable"),
                OBFNS("We couldn't connect to the server. This may be due to maintenance, a temporary outage, or an unstable internet connection. Please verify your internet connection and try again."),
                OBFNS("Try Again"),
                ^{
                    __strong typeof(weakSelf) self = weakSelf;
                    if (!self) return;
                    [self _userTryReconnectNow];
                }
            );
        }
        return;
    }

    self.consecutiveFailures++;
    NSTimeInterval backoff = short_backoff(self.retryAttempt);
    self.retryAttempt++;

    self.task = nil;

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(backoff * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (!self.manuallyClosed && !self.task) {
            [self openSocket];
        }
    });
}

#pragma mark - NSURLSessionWebSocketDelegate

- (void)URLSession:(NSURLSession *)session
      webSocketTask:(NSURLSessionWebSocketTask *)webSocketTask
 didOpenWithProtocol:(NSString *)protocol
{
    if (!gAppInBackground) {
        [self resetRetryWindowIfConnectedSignal];
    }

    [self _armPongWatchdog:YES];
    [self sendAuth];

    dispatch_async(dispatch_get_main_queue(), ^{
        sDidRequestInitialOpen = NO;
    });

    if (self.onConnected) {
        self.onConnected();
    }
}

#pragma mark - NSURLSessionTaskDelegate

- (void)URLSession:(NSURLSession *)session
              task:(NSURLSessionTask *)task
didCompleteWithError:(NSError *)error
{
    if (self.manuallyClosed) return;
    if (error) {
        [self _scheduleReconnectReason:OBFNS("TASK_ERR")];
    }
}

- (void)URLSession:(NSURLSession *)session
     webSocketTask:(NSURLSessionWebSocketTask *)webSocketTask
  didCloseWithCode:(NSURLSessionWebSocketCloseCode)closeCode
            reason:(NSData *)reason
{
    self.task = nil;
    if (self.manuallyClosed) return;

    NSString *reasonStr = [NSString stringWithFormat:OBFNS("WS_CLOSE:%ld"),
                           (long)closeCode];
    [self _scheduleReconnectReason:reasonStr];
}

@end
