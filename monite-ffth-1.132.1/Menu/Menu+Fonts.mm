#import "Fonts.h"
#import <CoreText/CoreText.h>
#import <UIKit/UIKit.h>

static NSString *_InterRegularPSName = nil;
static NSString *_InterSemiBoldPSName = nil;
static BOOL _InterFontsRegistered = NO;
static NSString *_SpaceMonoRegularPSName = nil;
static NSString *_SpaceMonoBoldPSName    = nil;
static BOOL _SpaceMonoFontsRegistered    = NO;

static NSString *_RegisterFontFromBase64Once(const char *b64) {
    if (!b64) return nil;
    NSString *b64Str = [NSString stringWithUTF8String:b64];
    if (!b64Str.length) return nil;
    NSData *data = [[NSData alloc] initWithBase64EncodedString:b64Str
                                                       options:NSDataBase64DecodingIgnoreUnknownCharacters];
    if (!data) return nil;
    CGDataProviderRef provider = CGDataProviderCreateWithCFData((__bridge CFDataRef)data);
    if (!provider) return nil;
    CGFontRef cgFont = CGFontCreateWithDataProvider(provider);
    CFRelease(provider);
    if (!cgFont) return nil;
    CTFontManagerRegisterGraphicsFont(cgFont, NULL);
    CFStringRef cfName = CGFontCopyPostScriptName(cgFont);
    NSString *psName = (__bridge_transfer NSString *)cfName;
    CGFontRelease(cgFont);
    return psName;
}

static void _EnsureSpaceMonoFontsRegistered(void) {
    if (_SpaceMonoFontsRegistered) return;
    _SpaceMonoFontsRegistered = YES;
    if (SpaceMonoRegular_base64 && SpaceMonoRegular_base64[0] != '\0') {
        _SpaceMonoRegularPSName = _RegisterFontFromBase64Once(SpaceMonoRegular_base64);
    }
    if (SpaceMonoBold_base64 && SpaceMonoBold_base64[0] != '\0') {
        _SpaceMonoBoldPSName = _RegisterFontFromBase64Once(SpaceMonoBold_base64);
    }
}

static void _EnsureInterFontsRegistered(void) {
    if (_InterFontsRegistered) return;
    _InterRegularPSName   = _RegisterFontFromBase64Once(InterRegular_base64);
    _InterSemiBoldPSName  = _RegisterFontFromBase64Once(InterSemiBold_base64);
    _InterFontsRegistered = YES;
}

UIFont *SpaceMonoRegularFont(CGFloat size) {
    _EnsureSpaceMonoFontsRegistered();
    if (_SpaceMonoRegularPSName) {
        UIFont *f = [UIFont fontWithName:_SpaceMonoRegularPSName size:size];
        if (f) return f;
    }
    if (@available(iOS 13.0, *)) {
        return [UIFont monospacedSystemFontOfSize:size weight:UIFontWeightRegular];
    }
    return [UIFont systemFontOfSize:size];
}

UIFont *SpaceMonoBoldFont(CGFloat size) {
    _EnsureSpaceMonoFontsRegistered();
    if (_SpaceMonoBoldPSName) {
        UIFont *f = [UIFont fontWithName:_SpaceMonoBoldPSName size:size];
        if (f) return f;
    }
    if (@available(iOS 13.0, *)) {
        return [UIFont monospacedSystemFontOfSize:size weight:UIFontWeightBold];
    }
    return [UIFont boldSystemFontOfSize:size];
}

UIFont *InterRegularFont(CGFloat size) {
    _EnsureInterFontsRegistered();
    if (_InterRegularPSName) {
        UIFont *f = [UIFont fontWithName:_InterRegularPSName size:size];
        if (f) return f;
    }
    return [UIFont systemFontOfSize:size];
}

UIFont *InterSemiBoldFont(CGFloat size) {
    _EnsureInterFontsRegistered();
    if (_InterSemiBoldPSName) {
        UIFont *f = [UIFont fontWithName:_InterSemiBoldPSName size:size];
        if (f) return f;
    }
    return [UIFont systemFontOfSize:size weight:UIFontWeightSemibold];
}

