#import "MoniteNetwork.h"
#include <sys/socket.h>
#include <netdb.h>
#include <arpa/inet.h>
#include <unistd.h>
#import <netinet/tcp.h>
#include <sys/time.h>
#include <openssl/ssl.h>
#include <openssl/err.h>
#import <CommonCrypto/CommonDigest.h>
#import <dispatch/dispatch.h>
#include <mutex>
#include <vector>
#include <string>
#include "crypto/crypto_utils.h"

// ===== Constantes públicas (definidas aqui, declaradas no .h) =====
NSString * const kMoniteHostNS = [NSString stringWithUTF8String:AY_OBFUSCATE("api-clients.monite.net")];
const int        kMonitePort   = 443;
const BOOL       kMoniteUseTLS = YES;

const uint8_t kMoniteUDIDKey[32] = {
    0xA1,0xB2,0xC3,0xD4,0xE5,0xF6,0x07,0x18, 0x29,0x3A,0x4B,0x5C,0x6D,0x7E,0x8F,0x90,
    0x12,0x23,0x34,0x45,0x56,0x67,0x78,0x89, 0x9A,0xAB,0xBC,0xCD,0xDE,0xEF,0xF0,0x01
};

// ===== Cache em memória para assets =====
static dispatch_queue_t monite_cache_q() {
    static dispatch_queue_t q;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        q = dispatch_queue_create(OBF_C("com.monite.assetcache"), DISPATCH_QUEUE_CONCURRENT);
    });
    return q;
}

static NSMutableDictionary<NSString*, NSData*> *monite_memory_cache() {
    static NSMutableDictionary *dict = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ dict = [NSMutableDictionary new]; });
    return dict;
}

static void MoniteMemoryCacheSet(NSString *key, NSData *data) {
    if (!key || !data) return;
    dispatch_barrier_async(monite_cache_q(), ^{ monite_memory_cache()[key] = data; });
}

static NSData *MoniteMemoryCacheGet(NSString *key) {
    if (!key) return nil;
    __block NSData *d = nil;
    dispatch_sync(monite_cache_q(), ^{ d = monite_memory_cache()[key]; });
    return d;
}

// ===== HTTP bruto (opcionalmente TLS) =====
BOOL monite_http_post_raw(NSString *hostNS, int port, BOOL useTLS,
                          NSString *pathNS,
                          const char *body, size_t body_len,
                          std::string &out_body_only)
{
    NSString *cleanHostNS = hostNS;
    NSRange colon = [hostNS rangeOfString:[NSString stringWithUTF8String:AY_OBFUSCATE(":")]];
    if (colon.location != NSNotFound) cleanHostNS = [hostNS substringToIndex:colon.location];
    const char *host = cleanHostNS.UTF8String;
    const char *path = pathNS.UTF8String;

    struct addrinfo hints{}, *res = nullptr;
    hints.ai_family = AF_INET;
    hints.ai_socktype = SOCK_STREAM;
    std::string portStr = std::to_string(port);
    int ga = getaddrinfo(host, portStr.c_str(), &hints, &res);
    if (ga != 0 || !res) return NO;

    int sockfd = socket(res->ai_family, res->ai_socktype, res->ai_protocol);
    if (sockfd < 0) { freeaddrinfo(res); return NO; }

    struct timeval tv{3,0};
    setsockopt(sockfd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    setsockopt(sockfd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));
    int one = 1; setsockopt(sockfd, IPPROTO_TCP, TCP_NODELAY, &one, sizeof(one));

    if (connect(sockfd, res->ai_addr, res->ai_addrlen) != 0) { close(sockfd); freeaddrinfo(res); return NO; }
    freeaddrinfo(res);

    SSL_CTX *ctx = nullptr;
    SSL *ssl = nullptr;
    if (useTLS) {
        static std::once_flag ssl_once;
        std::call_once(ssl_once, [](){ SSL_load_error_strings(); SSL_library_init(); });
        ctx = SSL_CTX_new(TLS_client_method());
        if (!ctx) { close(sockfd); return NO; }
        SSL_CTX_set_min_proto_version(ctx, TLS1_2_VERSION);
        SSL_CTX_set_verify(ctx, SSL_VERIFY_NONE, NULL);
        ssl = SSL_new(ctx);
        if (!ssl) { SSL_CTX_free(ctx); close(sockfd); return NO; }
        SSL_set_fd(ssl, sockfd);
        if (cleanHostNS.length > 0) SSL_set_tlsext_host_name(ssl, host);
        if (SSL_connect(ssl) != 1) { SSL_free(ssl); SSL_CTX_free(ctx); close(sockfd); return NO; }
    }

    bool nonDefault = (!useTLS && port != 80) || (useTLS && port != 443);
    std::string hostHeader = cleanHostNS.UTF8String;
    if (nonDefault) { hostHeader += ":"; hostHeader += portStr; }

    std::string req;
    req.reserve(256 + body_len);
    req += std::string(OBF_C("POST "));
    req += path;
    req += std::string(OBF_C(" HTTP/1.1\r\nHost: "));
    req += hostHeader;
    req += std::string(OBF_C("\r\nContent-Type: text/plain\r\nConnection: close\r\nContent-Length: "));
    req += std::to_string(body_len);
    req += std::string(OBF_C("\r\n\r\n"));
    if (body_len) req.append(body, body_len);

    auto send_all = [&](const char* d, size_t n)->bool{
        if (useTLS) return SSL_write(ssl, d, (int)n) > 0;
        size_t sent = 0;
        while (sent < n) {
            ssize_t w = ::send(sockfd, d + sent, (int)(n - sent), 0);
            if (w <= 0) return false;
            sent += (size_t)w;
        }
        return true;
    };
    if (!send_all(req.c_str(), req.size())) { if (ssl) SSL_free(ssl); if (ctx) SSL_CTX_free(ctx); close(sockfd); return NO; }

    std::string resp;
    char buf[4096];
    if (useTLS) { int n; while ((n = SSL_read(ssl, buf, sizeof(buf))) > 0) resp.append(buf, n); }
    else { ssize_t n; while ((n = recv(sockfd, buf, sizeof(buf), 0)) > 0) resp.append(buf, n); }

    if (ssl) SSL_free(ssl);
    if (ctx) SSL_CTX_free(ctx);
    close(sockfd);

    size_t p = resp.find(std::string(OBF_C("\r\n\r\n")));
    if (p == std::string::npos) return NO;
    out_body_only.assign(resp.data() + p + 4, resp.size() - (p + 4));
    return YES;
}

// ===== Util =====
BOOL MoniteCheckSHA256(NSData *data, NSString *expectHex) {
    if (!expectHex.length) return YES;
    uint8_t hash[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, hash);
    char out[CC_SHA256_DIGEST_LENGTH*2 + 1];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; ++i) sprintf(out + i*2, "%02x", hash[i]);
    NSString *hexStr = [NSString stringWithUTF8String:out];
    return [hexStr caseInsensitiveCompare:expectHex] == NSOrderedSame;
}

// ===== Porta de entrada criptografada =====
BOOL MonitePostJSONEncrypted(NSString *path,
                             const nlohmann::json &payload,
                             nlohmann::json &outJSON)
{
    std::string body = payload.dump();
    char encB64[1<<15] = {0};
    size_t encLen = sizeof(encB64);

    if (!encrypt_and_package((const uint8_t*)body.data(), body.size(), kMoniteUDIDKey, encB64, &encLen))
        return NO;

    std::string respBody;
    if (!monite_http_post_raw(kMoniteHostNS, kMonitePort, kMoniteUseTLS, path, encB64, encLen, respBody))
        return NO;

    size_t respLen = respBody.size();
    size_t doubled = (respLen > (SIZE_MAX/2)) ? (SIZE_MAX/2) : (respLen * 2);
    const size_t MIN_CAP = (size_t)(1 << 20);
    size_t cap = (doubled > MIN_CAP) ? doubled : MIN_CAP;

    std::vector<uint8_t> dec(cap);
    size_t decLen = cap;

    BOOL ok = decrypt_and_validate((const uint8_t*)respBody.data(), respBody.size(), kMoniteUDIDKey, dec.data(), &decLen);
    if (!ok) return NO;

    try {
        outJSON = nlohmann::json::parse((char*)dec.data(), (char*)dec.data() + decLen);
        return YES;
    } catch (...) {
        return NO;
    }
}

// ===== Assets (ícones/fontes) =====
NSData *MoniteFetchAssetRemoteInMemory(MoniteAssetKind kind,
                                       NSString *name,
                                       NSString *fmt,
                                       NSInteger *outVer)
{
    // Monta JSON com chaves ofuscadas (std::string)
    nlohmann::json j;
    j[std::string(OBF_C("kind"))] = (kind == MoniteAssetKindIcon) ? std::string(OBF_C("icon")) : std::string(OBF_C("font"));
    j[std::string(OBF_C("name"))] = [name UTF8String];
    j[std::string(OBF_C("fmt"))]  = [fmt  UTF8String];

    nlohmann::json resp;
    if (!MonitePostJSONEncrypted([NSString stringWithUTF8String:AY_OBFUSCATE("/assets/get")], j, resp)) return nil;

    if (!resp.contains(std::string(OBF_C("status"))) || resp[std::string(OBF_C("status"))] != std::string(OBF_C("ok"))) return nil;

    NSInteger v = resp.contains(std::string(OBF_C("v"))) ? (NSInteger)resp[std::string(OBF_C("v"))].get<int64_t>() : 1;
    if (outVer) *outVer = v;

    std::string b64 = resp.contains(std::string(OBF_C("content_b64"))) ? resp[std::string(OBF_C("content_b64"))].get<std::string>() : std::string();
    NSString *shaHex = resp.contains(std::string(OBF_C("sha256")))
        ? [NSString stringWithUTF8String:resp[std::string(OBF_C("sha256"))].get<std::string>().c_str()]
        : [NSString stringWithUTF8String:AY_OBFUSCATE("")];

    if (b64.empty()) return nil;

    // Cache rápida em memória (opcional)
    NSString *cacheKey = [NSString stringWithFormat:[NSString stringWithUTF8String:AY_OBFUSCATE("%@_%@_v%ld")],
                          (kind == MoniteAssetKindIcon ? [NSString stringWithUTF8String:AY_OBFUSCATE("icon")] : [NSString stringWithUTF8String:AY_OBFUSCATE("font")]),
                          name, (long)v];
    if (NSData *cached = MoniteMemoryCacheGet(cacheKey)) {
        return cached;
    }

    NSData *data = [[NSData alloc] initWithBase64EncodedString:[NSString stringWithUTF8String:b64.c_str()] options:0];
    if (!data) return nil;
    if (!MoniteCheckSHA256(data, shaHex)) return nil;

    MoniteMemoryCacheSet(cacheKey, data);
    return data;
}

UIImage *MoniteIconFromRemoteOnly(NSString *name, NSInteger *verOut) {
    NSInteger v = 0;
    NSData *remote = MoniteFetchAssetRemoteInMemory(MoniteAssetKindIcon, name, [NSString stringWithUTF8String:AY_OBFUSCATE("png")], &v);
    if (!remote) { if (verOut) *verOut = 0; return nil; }
    if (verOut) *verOut = v;
    return [UIImage imageWithData:remote];
}

UIFont *MoniteFontFromRemoteOnly(NSString *postName,
                                 NSString *displayName,
                                 NSString *fmt,
                                 CGFloat size,
                                 NSInteger *verOut)
{
    NSInteger v = 0;
    NSData *remote = MoniteFetchAssetRemoteInMemory(MoniteAssetKindFont, postName, fmt, &v);
    if (!remote) { if (verOut) *verOut = 0; return nil; }

    CGDataProviderRef prov = CGDataProviderCreateWithCFData((__bridge CFDataRef)remote);
    CGFontRef cg = prov ? CGFontCreateWithDataProvider(prov) : NULL;
    UIFont *f = nil;
    if (cg) {
        CTFontManagerRegisterGraphicsFont(cg, NULL);
        f = [UIFont fontWithName:displayName size:size];
        CGFontRelease(cg);
    }
    if (prov) CGDataProviderRelease(prov);
    if (verOut) *verOut = v;
    return f;
}