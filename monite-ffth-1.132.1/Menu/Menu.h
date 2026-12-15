// Menu.h
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, MenuTab) {
    MenuTabAimbot = 0,
    MenuTabVisuals,
    MenuTabWeapon,
    MenuTabMatch,
    MenuTabMisc,
    MenuTabSettings,
    MenuTabAccount
};

@interface Menu : UIView <UITextFieldDelegate, UIGestureRecognizerDelegate>

@property (nonatomic, weak) UIScrollView *activeContentScroll;
@property (nonatomic, strong, nullable) CADisplayLink *fpsDisplayLink;
@property (nonatomic, assign) NSInteger fpsFrameCount;
@property (nonatomic, assign) CFTimeInterval fpsLastTimestamp;
@property (nonatomic, assign) NSInteger currentFPS;

/// Inicialização sem botão.
- (instancetype)init;

/// Apresenta (ou reapresenta) na janela-alvo.
- (void)presentInWindow:(UIWindow *)window;

/// Seleciona uma tab.
- (void)selectTab:(MenuTab)tab animated:(BOOL)animated;

/// Liga/Desliga o painel (exposto caso queiras chamar de fora).
- (void)togglePanel;

- (void)reloadForLanguageChange;

- (CALayer *)menuTopLayer;
- (UIView *)menuTopView;
@end

NS_ASSUME_NONNULL_END
