// Icons.m
#import "Icons.h"

static NSMutableDictionary<NSNumber *, UIImage *> *gIconCache;
static NSMutableDictionary<NSNumber *, NSString *> *gB64Store;
static NSDictionary<NSString *, NSNumber *> *gNameMap;

__attribute__((constructor))
static void _IconsInit(void) {
    gIconCache = [NSMutableDictionary new];
    gB64Store  = [NSMutableDictionary new];
    gNameMap   = @{
        @"aimbot":    @(IconKeyAimbot),
        @"eye":       @(IconKeyEye),
        @"misc":      @(IconKeyMisc),
        @"settings":  @(IconKeySettings),
        @"account":   @(IconKeyAccount),
        @"check":     @(IconKeyCheck),
        @"dark":      @(IconKeyDark),
        @"light":     @(IconKeyLight),
        @"arrow_down":@(IconKeyArrowDown),
        @"weapon":    @(IconKeyWeapon),
        @"build":     @(IconKeyBuild),
        @"match":     @(IconKeyMatch),
        @"search":    @(IconKeySearch),   // NOVO
    };
}

NSDictionary<NSString *, NSNumber *> * IconNameMap(void) {
    return gNameMap;
}

static UIImage * _DecodeB64PNG(NSString * _Nullable b64OrDataURI) {
    if (b64OrDataURI.length == 0) return nil;
    NSString *b64 = b64OrDataURI;
    NSRange r = [b64 rangeOfString:@"base64,"];
    if (r.location != NSNotFound) {
        b64 = [b64 substringFromIndex:(r.location + r.length)];
    }
    NSData *data = [[NSData alloc] initWithBase64EncodedString:b64
                                                      options:NSDataBase64DecodingIgnoreUnknownCharacters];
    if (data.length == 0) return nil;
    return [UIImage imageWithData:data scale:[UIScreen mainScreen].scale];
}

void IconRegistrySetB64(IconKey key, NSString * _Nullable pngB64OrDataURI) {
    gB64Store[@(key)] = pngB64OrDataURI ? [pngB64OrDataURI copy] : nil;

    UIImage *img = _DecodeB64PNG(pngB64OrDataURI);
    if (img) {
        gIconCache[@(key)] = img;
    } else {
        [gIconCache removeObjectForKey:@(key)];
    }
}

NSString *IconRegistryGetB64(IconKey key) {
    return gB64Store[@(key)];
}

UIImage * IconGet(IconKey key) {
    return gIconCache[@(key)];
}

// Shims
UIImage * IconAimbotB64(void)    { return IconGet(IconKeyAimbot); }
UIImage * IconEyeB64(void)       { return IconGet(IconKeyEye); }
UIImage * IconMiscB64(void)      { return IconGet(IconKeyMisc); }
UIImage * IconSettingsB64(void)  { return IconGet(IconKeySettings); }
UIImage * IconAccountB64(void)   { return IconGet(IconKeyAccount); }
UIImage * IconCheckB64(void)     { return IconGet(IconKeyCheck); }
UIImage * IconDarkB64(void)      { return IconGet(IconKeyDark); }
UIImage * IconLightB64(void)     { return IconGet(IconKeyLight); }
UIImage * IconArrowDownB64(void) { return IconGet(IconKeyArrowDown); }
UIImage * IconWeaponB64(void)    { return IconGet(IconKeyWeapon); }
UIImage * IconBuildB64(void)     { return IconGet(IconKeyBuild); }
UIImage * IconMatchB64(void)     { return IconGet(IconKeyMatch); }
UIImage * IconSearchB64(void)    { return IconGet(IconKeySearch); } // NOVO
