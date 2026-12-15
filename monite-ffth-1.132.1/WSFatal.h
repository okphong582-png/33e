// WSFatal.h
#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

FOUNDATION_EXPORT void PresentErrorAlertWithTitle(NSString *title, NSString *message);
FOUNDATION_EXPORT void PresentErrorAlert(NSString *message);

FOUNDATION_EXPORT void PresentMoniteMessage(NSString *title,
                                           NSString *message,
                                           NSString *buttonTitle,
                                           void (^onTap)(void));

FOUNDATION_EXPORT void DismissMoniteMessage(void);

FOUNDATION_EXPORT void WSFatalHardExit(void);

FOUNDATION_EXPORT void DismissPersistentKeyAlert(void);
FOUNDATION_EXPORT void _MenuApplyState(BOOL open);
FOUNDATION_EXPORT void UI_MAIN(void (^block)(void));

FOUNDATION_EXPORT BOOL gAppInBackground;
FOUNDATION_EXPORT BOOL sDidRequestInitialOpen;
FOUNDATION_EXPORT BOOL gLocalWantsOpen;
FOUNDATION_EXPORT BOOL gMenuTransitioning;

#ifdef __cplusplus
}
#endif
