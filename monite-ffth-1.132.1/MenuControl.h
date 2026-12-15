// MenuControl.h
#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

void TryRequestMenuToggle(void);
void TryRequestMenuOpen(void);
void TryRequestMenuClose(void);

BOOL MenuIsOpen(void);
void MenuEnsureState(BOOL open);
void MenuToggle(void);
void setupMenu(void);

#ifdef __cplusplus
}
#endif
