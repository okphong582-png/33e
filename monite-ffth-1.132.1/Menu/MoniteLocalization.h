// Menu/MoniteLocalization.h

#import <Foundation/Foundation.h>
#import "obfuscate.h"

#ifdef __cplusplus
extern "C" {
#endif

extern NSMutableDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *gLangServerStrings;
extern NSArray<NSDictionary<NSString *, NSString *> *> *gLangAvailable;
extern NSString *gLangCurrentCode;
void MoniteLocalizationInitOnce(void);
NSString *MoniteCurrentLanguageCode(void);
NSString *MoniteLocalized(NSString *english);
NSArray<NSString *> *MoniteAvailableLanguageTitles(void);
NSInteger MoniteLanguageIndex(void);
void MoniteMergeServerLanguages(NSArray<NSDictionary *> *langsMeta);
void MoniteSetServerStrings(NSString *langCode,
                            NSDictionary<NSString *, NSString *> *strings);
void MoniteSelectLanguageAtIndex(NSInteger idx);
BOOL MoniteHasServerStringsForCode(NSString *code);
BOOL MoniteIsLanguageReady(void);
#define ML(cstr_literal) MoniteLocalized(OBFNS(cstr_literal))

#ifdef __cplusplus
}
#endif
