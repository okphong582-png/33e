// Icons.h
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

#ifdef __cplusplus
extern "C" {
#endif

typedef NS_ENUM(NSInteger, IconKey) {
    IconKeyAimbot = 0,
    IconKeyEye,
    IconKeyMisc,
    IconKeySettings,
    IconKeyAccount,
    IconKeyCheck,
    IconKeyDark,
    IconKeyLight,
    IconKeyArrowDown,
    IconKeyWeapon,
    IconKeyBuild,
    IconKeyMatch,
    IconKeySearch,   // NOVO
    IconKey__COUNT
};

NSDictionary<NSString *, NSNumber *> * _Nonnull IconNameMap(void);

void      IconRegistrySetB64(IconKey key, NSString * _Nullable pngB64OrDataURI);
NSString *IconRegistryGetB64(IconKey key);

UIImage * _Nullable IconGet(IconKey key);

UIImage * _Nullable IconAimbotB64(void);
UIImage * _Nullable IconEyeB64(void);
UIImage * _Nullable IconMiscB64(void);
UIImage * _Nullable IconSettingsB64(void);
UIImage * _Nullable IconAccountB64(void);
UIImage * _Nullable IconCheckB64(void);
UIImage * _Nullable IconDarkB64(void);
UIImage * _Nullable IconLightB64(void);
UIImage * _Nullable IconArrowDownB64(void);
UIImage * _Nullable IconWeaponB64(void);
UIImage * _Nullable IconBuildB64(void);
UIImage * _Nullable IconMatchB64(void);
UIImage * _Nullable IconSearchB64(void);   // NOVO

#ifdef __cplusplus
}
#endif

NS_ASSUME_NONNULL_END
