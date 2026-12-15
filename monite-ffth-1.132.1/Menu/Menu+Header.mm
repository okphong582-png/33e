// Menu+Header.mm
#import "Menu+Header.h"
#import "Menu+Internals.h"
#import "Icons.h"
#import "Fonts.h"
#import <QuartzCore/QuartzCore.h>
#import "obfuscate.h"
#import "MenuControl.h"
#import "Menu+Theme.h"
#import "MoniteLocalization.h"
#import <objc/runtime.h>

// Estado global apenas para o header do menu
static __weak UIView      *gHeaderLeftPill        = nil;
static __weak UIView      *gHeaderSearchPill      = nil;
static __weak UITextField *gHeaderSearchField     = nil;
static __weak UIView      *gHeaderSearchButtonCtl = nil;
static BOOL                gHeaderSearchActive    = NO;
static CGFloat             gHeaderSearchBaseWidth = 0.0;

// Tags internos
static const NSInteger kHeaderTagSearchButtonContainer = 0xA11;
static const NSInteger kHeaderTagThemeButtonContainer  = 0xA12;
static const NSInteger kHeaderTagCloseButtonContainer  = 0xA13;

@implementation Menu (Header)

static inline CGFloat UI_RowH(void)        { return 42.0; }
static inline CGFloat UI_InsetX(void)      { return 14.0; } // mantém 14
static inline CGFloat UI_InsetY(void)      { return 0.0; }
static inline CGFloat UI_Hairline(void)    { return 1.5 / UIScreen.mainScreen.scale; }
static inline CGFloat PixelAlign(CGFloat v) {
    CGFloat s = UIScreen.mainScreen.scale; return round(v * s) / s;
}

#pragma mark - Auxiliares

static inline UIImage *_ObfuscatedSystemImage(NSString *name) {
    if (@available(iOS 13.0, *)) return [UIImage systemImageNamed:name];
    return nil;
}

- (void)_requestCloseFromServer { TryRequestMenuClose(); }

- (UIImage *)_tabIcon:(MenuTab)tab {
    static NSString *kScope = nil, *kEye = nil, *kShipping = nil, *kGear = nil, *kPerson = nil, *kFlame = nil, *kCourt = nil, *kHammer = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        kScope    = OBFNS("scope");
        kEye      = OBFNS("eye");
        kShipping = OBFNS("shippingbox");
        kGear     = OBFNS("gearshape");
        kPerson   = OBFNS("person");
        kFlame    = OBFNS("flame");
        kCourt    = OBFNS("sportscourt");
    });
    switch (tab) {
        case MenuTabAimbot:   return IconAimbotB64()   ?: _ObfuscatedSystemImage(kScope);
        case MenuTabVisuals:  return IconEyeB64()      ?: _ObfuscatedSystemImage(kEye);
        case MenuTabWeapon:   return IconWeaponB64()   ?: _ObfuscatedSystemImage(kFlame);
        case MenuTabMatch:    return IconMatchB64()    ?: _ObfuscatedSystemImage(kCourt);
        case MenuTabMisc:     return IconMiscB64()     ?: _ObfuscatedSystemImage(kShipping);
        case MenuTabSettings: return IconSettingsB64() ?: _ObfuscatedSystemImage(kGear);
        case MenuTabAccount:  return IconAccountB64()  ?: _ObfuscatedSystemImage(kPerson);
    }
    return nil;
}

- (NSString *)_tabTitle:(MenuTab)tab {
    static NSString *kAimbotKey   = nil;
    static NSString *kVisualsKey  = nil;
    static NSString *kWeaponKey   = nil;
    static NSString *kMatchKey    = nil;
    static NSString *kMiscKey     = nil;
    static NSString *kSettingsKey = nil;
    static NSString *kAccountKey  = nil;
    static NSString *kEmptyKey    = nil;

    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        kAimbotKey   = OBFNS("AIMBOT");
        kVisualsKey  = OBFNS("VISUALS");
        kWeaponKey   = OBFNS("WEAPON");
        kMatchKey    = OBFNS("MATCH");
        kMiscKey     = OBFNS("MISC");
        kSettingsKey = OBFNS("SETTINGS");
        kAccountKey  = OBFNS("ACCOUNT");
        kEmptyKey    = OBFNS("");
    });

    switch (tab) {
        case MenuTabAimbot:   return MoniteLocalized(kAimbotKey);
        case MenuTabVisuals:  return MoniteLocalized(kVisualsKey);
        case MenuTabWeapon:   return MoniteLocalized(kWeaponKey);
        case MenuTabMatch:    return MoniteLocalized(kMatchKey);
        case MenuTabMisc:     return MoniteLocalized(kMiscKey);
        case MenuTabSettings: return MoniteLocalized(kSettingsKey);
        case MenuTabAccount:  return MoniteLocalized(kAccountKey);
    }
    return MoniteLocalized(kEmptyKey);
}

#pragma mark - Tema (animação)

- (void)_toggleTheme:(UIButton *)sender {
    if (!self.noAnimations && sender) {
        [UIView animateWithDuration:0.18
                              delay:0
             usingSpringWithDamping:0.65
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionAllowUserInteraction |
                                    UIViewAnimationOptionBeginFromCurrentState
                         animations:^{
            sender.transform = CGAffineTransformMakeScale(0.9, 0.9);
            sender.alpha = 0.9;
        } completion:^(BOOL finished) {
            [UIView animateWithDuration:0.18
                                   delay:0
                                 options:UIViewAnimationOptionAllowUserInteraction |
                                         UIViewAnimationOptionBeginFromCurrentState
                              animations:^{
                sender.transform = CGAffineTransformIdentity;
                sender.alpha = 1.0;
            } completion:nil];
        }];
    }

    self.themeMode = (self.themeMode == 0 /* Dark */) ? 1 /* Light */ : 0;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    [self applyThemeChromingPass];
    [self applyCornerStylingPass];
    [self.menuContainer setNeedsLayout];
    [self.menuContainer layoutIfNeeded];

    [CATransaction commit];

    if (self.noAnimations) {
        [self buildSidebar];
        [self _loadTabIntoContent:self.currentTab animated:NO];
        return;
    }

    [UIView transitionWithView:self.menuContainer
                      duration:0.16
                       options:UIViewAnimationOptionTransitionCrossDissolve |
                               UIViewAnimationOptionAllowUserInteraction |
                               UIViewAnimationOptionBeginFromCurrentState
                    animations:^{
        [self buildSidebar];
        [self _loadTabIntoContent:self.currentTab animated:NO];
    } completion:nil];
}

#pragma mark - Drag do header

- (void)_handleHeaderPan:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateChanged) {
        CGPoint trans = [pan translationInView:self.menuContainer.superview];
        CGPoint c = self.menuContainer.center;
        self.menuContainer.center = CGPointMake(c.x + trans.x, c.y + trans.y);
        [pan setTranslation:CGPointZero inView:self.menuContainer.superview];
    }
}

static char kMoniteOrigYKey;
static char kMoniteMarqueeTextKey;
static char kMoniteMarqueeViewportKey;

static void MoniteStoreOriginalYIfNeeded(UIView *v) {
    if (!v) return;
    NSNumber *stored = objc_getAssociatedObject(v, &kMoniteOrigYKey);
    if (!stored) {
        objc_setAssociatedObject(v, &kMoniteOrigYKey,
                                 @(v.frame.origin.y),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

static CGFloat MoniteOriginalY(UIView *v) {
    NSNumber *stored = objc_getAssociatedObject(v, &kMoniteOrigYKey);
    if (stored) {
        return (CGFloat)stored.doubleValue;
    }
    return v.frame.origin.y;
}

#pragma mark - Search infra

// helper C recursivo para encontrar UIScrollView válido
static void _FindScrollViewsInView(UIView *v,
                                   __unsafe_unretained Menu *menu,
                                   __strong UIScrollView **directOnContent,
                                   __strong UIScrollView **anyScroll)
{
    if (!v) return;

    if ([v isKindOfClass:[UIScrollView class]]) {
        UIScrollView *sv = (UIScrollView *)v;

        if (!sv.hidden && sv.alpha > 0.01) {
            if (sv.superview == menu.contentView && !*directOnContent) {
                *directOnContent = sv;
            }
            if (!*anyScroll) {
                *anyScroll = sv;
            }
        }
    }

    for (UIView *s in v.subviews) {
        _FindScrollViewsInView(s, menu, directOnContent, anyScroll);
    }
}

- (UIScrollView *)_currentTabScrollView {
    if (self.activeContentScroll &&
        !self.activeContentScroll.hidden &&
        self.activeContentScroll.alpha > 0.01) {
        return self.activeContentScroll;
    }

    UIScrollView *directOnContent = nil;
    UIScrollView *anyScroll = nil;

    if (self.contentView) {
        _FindScrollViewsInView(self.contentView, self, &directOnContent, &anyScroll);
    }

    return directOnContent ?: anyScroll;
}


- (UILabel *)_rowTitleLabelInView:(UIView *)view {
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:[UILabel class]]) {
            UILabel *lbl = (UILabel *)sub;
            if (lbl.text.length > 0) {
                return lbl;
            }
        }
        UILabel *child = [self _rowTitleLabelInView:sub];
        if (child) return child;
    }
    return nil;
}

- (void)_removeNoResultsLabelInScroll:(UIScrollView *)scroll {
    if (!scroll) return;
    UIView *lbl = [scroll viewWithTag:0xDEAD123];
    if (lbl) [lbl removeFromSuperview];
}

- (void)_showNoResultsLabelInScroll:(UIScrollView *)scroll {
    if (!scroll) return;

    UILabel *label = (UILabel *)[scroll viewWithTag:0xDEAD123];
    if (!label) {
        label = [[UILabel alloc] initWithFrame:CGRectZero];
        label.tag = 0xDEAD123;
        label.font = InterRegularFont(13.0);
        label.numberOfLines = 0;
        label.textColor = [[self primaryTextColor] colorWithAlphaComponent:0.75];
        [scroll addSubview:label];
    }

    NSString *tabTitle = [self _tabTitle:self.currentTab] ?: @"";
    NSString *msg = [NSString stringWithFormat:ML("No options found in \"%@\"."), tabTitle];
    label.text = msg;

    label.textAlignment = NSTextAlignmentLeft;

    CGFloat w = scroll.bounds.size.width - 28.0;
    CGSize size = [label sizeThatFits:CGSizeMake(w, CGFLOAT_MAX)];
    CGFloat x = PixelAlign(14.0);
    CGFloat y = PixelAlign(0.0);

    label.frame = CGRectMake(x, y, w, size.height);
    label.hidden = NO;
}

- (void)_applySearchFilterText:(NSString *)text {
    UIScrollView *scroll = [self _currentTabScrollView];
    if (!scroll) return;

    NSString *q = text ?: @"";
    q = [q stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    BOOL hasQuery = (q.length > 0);
    q = q.lowercaseString;

    [self _removeNoResultsLabelInScroll:scroll];

    NSArray<UIView *> *subviews = [scroll.subviews sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        if (a.frame.origin.y < b.frame.origin.y) return NSOrderedAscending;
        if (a.frame.origin.y > b.frame.origin.y) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    CGFloat curY = 0.0;
    NSInteger matchCount = 0;
    CGFloat maxY = 0.0;

    for (UIView *v in subviews) {
        // ignora label de "no results"
        if (v.tag == 0xDEAD123) {
            v.hidden = YES;
            continue;
        }

        // guarda Y original uma única vez
        MoniteStoreOriginalYIfNeeded(v);

        // vistas "linha" decorativas muito finas não contam na pesquisa
        if (hasQuery && v.frame.size.height <= 2.0) {
            v.hidden = YES;
            continue;
        }

        if (!hasQuery) {
            // Sem query: restaurar layout original
            v.hidden = NO;
            CGRect f = v.frame;
            f.origin.y = PixelAlign(MoniteOriginalY(v));
            v.frame = f;
            maxY = MAX(maxY, CGRectGetMaxY(f));
            continue;
        }

        // Com query: filtrar por texto
        BOOL matches = YES;

        UILabel *lbl = [self _rowTitleLabelInView:v];
        if (lbl && lbl.text.length > 0) {
            NSString *t = lbl.text.lowercaseString;
            if ([t rangeOfString:q].location == NSNotFound) {
                matches = NO;
            }
        } else {
            matches = NO;
        }

        v.hidden = !matches;

        if (!v.hidden) {
            CGRect f = v.frame;
            f.origin.y = PixelAlign(curY);
            v.frame = f;
            curY = CGRectGetMaxY(f) + 10.0; // gap vertical durante a pesquisa
            matchCount++;
            maxY = MAX(maxY, CGRectGetMaxY(f));
        }
    }

    if (!hasQuery) {
        // restauro completo do contentSize e scroll
        CGFloat contentH = MAX(scroll.bounds.size.height + 1.0, maxY + 8.0);
        scroll.contentSize = CGSizeMake(scroll.bounds.size.width, PixelAlign(contentH));
        [scroll setContentOffset:CGPointZero animated:!self.noAnimations];
        return;
    }

    // Com query: gerir "no results" + contentSize
    if (matchCount == 0) {
        [self _showNoResultsLabelInScroll:scroll];
        scroll.contentSize = scroll.bounds.size;
    } else {
        CGFloat contentH = MAX(scroll.bounds.size.height + 1.0, curY + 8.0);
        scroll.contentSize = CGSizeMake(scroll.bounds.size.width, PixelAlign(contentH));
        [scroll setContentOffset:CGPointZero animated:!self.noAnimations];
    }
}

- (void)_searchFieldDidChange:(UITextField *)tf {
    [self _applySearchFilterText:tf.text];
}

#pragma mark - Search: abrir/fechar

- (void)_enterSearchMode {
    if (!gHeaderLeftPill || !gHeaderSearchPill || !gHeaderSearchField)
        return;
    if (gHeaderSearchActive) return;

    gHeaderSearchActive = YES;

    UIView *header = gHeaderSearchPill.superview;
    UIView *btnSearchContainer = gHeaderSearchButtonCtl;
    UIView *btnThemeContainer  = [header viewWithTag:kHeaderTagThemeButtonContainer];

    const CGFloat innerGap = 8.0;

    CGRect searchFrame = gHeaderSearchPill.frame;
    CGFloat targetWidth = searchFrame.size.width;
    if (btnThemeContainer) {
        CGFloat leftX = searchFrame.origin.x;
        CGFloat targetRight = CGRectGetMinX(btnThemeContainer.frame) - innerGap;
        targetWidth = MAX(0.0, targetRight - leftX);
    }

    gHeaderLeftPill.hidden = NO;
    gHeaderLeftPill.alpha = 1.0;
    gHeaderLeftPill.transform = CGAffineTransformIdentity;

    gHeaderSearchPill.hidden = NO;
    gHeaderSearchPill.alpha = 0.0;
    gHeaderSearchPill.transform = CGAffineTransformMakeScale(0.95, 0.95);

    if (self.noAnimations) {
        if (btnSearchContainer) {
            btnSearchContainer.hidden = YES;
            btnSearchContainer.alpha = 0.0;
            btnSearchContainer.transform = CGAffineTransformIdentity;
        }

        gHeaderLeftPill.hidden = YES;
        gHeaderSearchPill.alpha = 1.0;
        gHeaderSearchPill.transform = CGAffineTransformIdentity;

        CGRect f = gHeaderSearchPill.frame;
        f.size.width = PixelAlign(targetWidth);
        gHeaderSearchPill.frame = f;
    } else {
        [UIView animateWithDuration:0.22
                              delay:0
                            options:UIViewAnimationOptionCurveEaseInOut |
                                    UIViewAnimationOptionAllowUserInteraction |
                                    UIViewAnimationOptionBeginFromCurrentState
                         animations:^{
            gHeaderLeftPill.alpha = 0.0;
            gHeaderLeftPill.transform = CGAffineTransformMakeScale(0.9, 0.9);

            gHeaderSearchPill.alpha = 1.0;
            gHeaderSearchPill.transform = CGAffineTransformIdentity;

            if (btnSearchContainer) {
                btnSearchContainer.alpha = 0.0;
                btnSearchContainer.transform = CGAffineTransformMakeScale(0.8, 0.8);
            }

            CGRect f = gHeaderSearchPill.frame;
            f.size.width = PixelAlign(targetWidth);
            gHeaderSearchPill.frame = f;
        } completion:^(BOOL finished) {
            gHeaderLeftPill.hidden = YES;
            gHeaderLeftPill.transform = CGAffineTransformIdentity;

            if (btnSearchContainer) {
                btnSearchContainer.hidden = YES;
                btnSearchContainer.transform = CGAffineTransformIdentity;
            }
        }];
    }

    [gHeaderSearchField becomeFirstResponder];
}

- (void)_exitSearchMode {
    if (!gHeaderLeftPill || !gHeaderSearchPill || !gHeaderSearchField)
        return;
    if (!gHeaderSearchActive) return;

    gHeaderSearchActive = NO;

    gHeaderSearchField.text = @"";
    [gHeaderSearchField resignFirstResponder];

    [self _applySearchFilterText:nil];

    UIView *btnSearchContainer = gHeaderSearchButtonCtl;

    if (self.noAnimations) {
        gHeaderSearchPill.hidden = YES;
        gHeaderSearchPill.alpha = 0.0;

        CGRect f = gHeaderSearchPill.frame;
        f.size.width = PixelAlign(gHeaderSearchBaseWidth);
        gHeaderSearchPill.frame = f;

        if (btnSearchContainer) {
            btnSearchContainer.hidden = NO;
            btnSearchContainer.alpha = 1.0;
            btnSearchContainer.transform = CGAffineTransformIdentity;
        }

        gHeaderLeftPill.hidden = NO;
        gHeaderLeftPill.alpha = 1.0;
        gHeaderLeftPill.transform = CGAffineTransformIdentity;
    } else {
        gHeaderLeftPill.hidden = NO;
        gHeaderLeftPill.alpha = 0.0;
        gHeaderLeftPill.transform = CGAffineTransformMakeScale(0.9, 0.9);

        if (btnSearchContainer) {
            btnSearchContainer.hidden = NO;
            btnSearchContainer.alpha = 0.0;
            btnSearchContainer.transform = CGAffineTransformMakeScale(0.8, 0.8);
        }

        [UIView animateWithDuration:0.22
                              delay:0
                            options:UIViewAnimationOptionCurveEaseInOut |
                                    UIViewAnimationOptionAllowUserInteraction |
                                    UIViewAnimationOptionBeginFromCurrentState
                         animations:^{
            gHeaderSearchPill.alpha = 0.0;
            gHeaderSearchPill.transform = CGAffineTransformMakeScale(0.95, 0.95);

            CGRect f = gHeaderSearchPill.frame;
            f.size.width = PixelAlign(gHeaderSearchBaseWidth);
            gHeaderSearchPill.frame = f;

            gHeaderLeftPill.alpha = 1.0;
            gHeaderLeftPill.transform = CGAffineTransformIdentity;

            if (btnSearchContainer) {
                btnSearchContainer.alpha = 1.0;
                btnSearchContainer.transform = CGAffineTransformIdentity;
            }
        } completion:^(BOOL finished) {
            gHeaderSearchPill.hidden = YES;
            gHeaderSearchPill.transform = CGAffineTransformIdentity;
        }];
    }
}

- (void)_searchButtonTapped:(UIButton *)sender {
    if (gHeaderSearchActive) {
        [self _exitSearchMode];
    } else {
        [self _enterSearchMode];
    }
}

- (void)_searchCancelTapped:(UIButton *)sender {
    [self _exitSearchMode];
}

#pragma mark - UITextFieldDelegate

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [self _applySearchFilterText:textField.text];
    [textField resignFirstResponder];
    return YES;
}

#pragma mark - Marquee título

- (void)_applyMarqueeIfNeededToLabel:(UILabel *)label {
    if (!label || label.text.length == 0) return;

    CGSize textSize =
        [label.text boundingRectWithSize:CGSizeMake(CGFLOAT_MAX, label.bounds.size.height)
                                 options:NSStringDrawingUsesLineFragmentOrigin |
                                         NSStringDrawingUsesFontLeading
                              attributes:@{ NSFontAttributeName: label.font }
                                 context:nil].size;

    CGFloat fullWidth     = ceil(textSize.width);
    CGFloat viewportWidth = label.superview
        ? label.superview.bounds.size.width
        : label.bounds.size.width;

    if (fullWidth <= viewportWidth + 1.0 || self.noAnimations) {
        [label.layer removeAnimationForKey:@"monite.marquee"];
        label.transform = CGAffineTransformIdentity;
        return;
    }

    NSString *prevText = objc_getAssociatedObject(label, &kMoniteMarqueeTextKey);
    NSNumber *prevViewportNum = objc_getAssociatedObject(label, &kMoniteMarqueeViewportKey);

    BOOL sameText = (!prevText && !label.text) || [prevText isEqualToString:label.text];
    BOOL sameViewport = (prevViewportNum != nil &&
                         fabs(prevViewportNum.doubleValue - viewportWidth) < 0.5);

    if (sameText && sameViewport && [label.layer animationForKey:@"monite.marquee"]) {
        return;
    }

    objc_setAssociatedObject(label, &kMoniteMarqueeTextKey,
                             label.text,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(label, &kMoniteMarqueeViewportKey,
                             @(viewportWidth),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    [label.layer removeAnimationForKey:@"monite.marquee"];
    label.transform = CGAffineTransformIdentity;

    CGRect f = label.frame;
    f.origin.x = 0.0;
    f.size.width = fullWidth;
    label.frame = f;

    CGFloat delta = fullWidth - viewportWidth;
    if (delta < 2.0) return;

    [UIView animateWithDuration:6.0
                          delay:0.6
                        options:UIViewAnimationOptionCurveEaseInOut |
                                UIViewAnimationOptionRepeat |
                                UIViewAnimationOptionAutoreverse |
                                UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        label.transform = CGAffineTransformMakeTranslation(-delta, 0);
    } completion:nil];

    dispatch_async(dispatch_get_main_queue(), ^{
        CAAnimation *anim = [label.layer animationForKey:@"position"];
        if (anim) {
            [label.layer removeAnimationForKey:@"position"];
            [label.layer addAnimation:anim forKey:@"monite.marquee"];
        }
    });
}

#pragma mark - Construção do Header

- (UIView *)_makeHeaderForTab:(MenuTab)tab inBounds:(CGRect)bounds {
    const CGFloat H = UI_RowH();
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, bounds.size.width, H)];
    header.tag = kHeaderTag;
    header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    header.backgroundColor = UIColor.clearColor;
    header.opaque = NO;
    header.layer.zPosition = 999;

    gHeaderSearchActive     = NO;
    gHeaderSearchPill       = nil;
    gHeaderSearchField      = nil;
    gHeaderSearchButtonCtl  = nil;
    gHeaderSearchBaseWidth  = 0.0;

    BOOL supportsSearch = !(tab == MenuTabAccount);

const CGFloat W      = bounds.size.width;

// queremos 14 à esquerda e 8 à direita
const CGFloat insetLeft  = UI_InsetX(); // 14
const CGFloat insetRight = 0.0;

const CGFloat insetY = UI_InsetY();
const CGFloat blockH = PixelAlign(H - 2.0 * insetY);
const CGFloat blockY = PixelAlign(insetY);
const CGFloat sqW    = PixelAlign(blockH);
const CGFloat innerGap = 8.0;

const CGFloat leftX  = PixelAlign(insetLeft);
const CGFloat hair   = UI_Hairline();

UIColor   *pillFill = [self dropdownPanelColor];
CGColorRef pillLine = [self dropdownStrokeColor].CGColor;

    // Right cluster alinhado com mesmo insetX do lado direito
    CGFloat rightX = PixelAlign(W - insetRight - sqW);

    // Close
    CGRect closeFrame = CGRectMake(rightX, blockY, sqW, blockH);
    rightX -= (sqW + innerGap);

    // Theme
    CGRect themeFrame = CGRectMake(rightX, blockY, sqW, blockH);

    // Search button (ícone apenas)
    CGRect searchFrame = CGRectZero;
    if (supportsSearch) {
        rightX -= (sqW + innerGap);
        searchFrame = CGRectMake(rightX, blockY, sqW, blockH);
    }

    // Limite direito da pill esquerda = antes do search/theme cluster
    CGFloat leftRightLimit = supportsSearch
        ? (searchFrame.origin.x - innerGap)
        : (themeFrame.origin.x  - innerGap);

    const CGFloat leftW = PixelAlign(leftRightLimit - leftX);

    // Pill da esquerda (ícone + título)
    UIView *left = [[UIView alloc] initWithFrame:CGRectMake(leftX, blockY, leftW, blockH)];
    left.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    left.backgroundColor = pillFill;
    left.layer.cornerRadius = blockH * 0.5;
    left.layer.masksToBounds = YES;
    if (@available(iOS 13.0, *)) {
        left.layer.cornerCurve = kCACornerCurveContinuous;
    }
    left.layer.borderWidth = hair;
    left.layer.borderColor = pillLine;
    [header addSubview:left];

    gHeaderLeftPill = left;

    // Botão de fechar
    UIView *btnClose = [[UIView alloc] initWithFrame:closeFrame];
    btnClose.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    btnClose.backgroundColor = pillFill;
    btnClose.layer.cornerRadius = blockH * 0.5;
    btnClose.layer.masksToBounds = YES;
    if (@available(iOS 13.0, *)) {
        btnClose.layer.cornerCurve = kCACornerCurveContinuous;
    }
    btnClose.layer.borderWidth = hair;
    btnClose.layer.borderColor = pillLine;
    btnClose.tag = kHeaderTagCloseButtonContainer;
    [header addSubview:btnClose];

    // Botão de tema
    UIView *btnTheme = [[UIView alloc] initWithFrame:themeFrame];
    btnTheme.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    btnTheme.backgroundColor = pillFill;
    btnTheme.layer.cornerRadius = blockH * 0.5;
    btnTheme.layer.masksToBounds = YES;
    if (@available(iOS 13.0, *)) {
        btnTheme.layer.cornerCurve = kCACornerCurveContinuous;
    }
    btnTheme.layer.borderWidth = hair;
    btnTheme.layer.borderColor = pillLine;
    btnTheme.tag = kHeaderTagThemeButtonContainer;
    [header addSubview:btnTheme];

    // Container do botão de pesquisa (ícone)
    UIView *btnSearch = nil;
    if (supportsSearch) {
        btnSearch = [[UIView alloc] initWithFrame:searchFrame];
        btnSearch.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
        btnSearch.backgroundColor = pillFill;
        btnSearch.layer.cornerRadius = blockH * 0.5;
        btnSearch.layer.masksToBounds = YES;
        if (@available(iOS 13.0, *)) {
            btnSearch.layer.cornerCurve = kCACornerCurveContinuous;
        }
        btnSearch.layer.borderWidth = hair;
        btnSearch.layer.borderColor = pillLine;
        btnSearch.tag = kHeaderTagSearchButtonContainer;
        [header addSubview:btnSearch];
        gHeaderSearchButtonCtl = btnSearch;
    }

    // Conteúdo da pill da esquerda (ícone + texto com marquee)
    const CGFloat padX  = 18.0;
    const CGFloat iconS = 17.0;
    UIImage *icon = [[self _tabIcon:tab] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(PixelAlign(padX),
                                                                    PixelAlign((blockH - iconS)/2.0),
                                                                    PixelAlign(iconS),
                                                                    PixelAlign(iconS))];
    iv.image = icon;
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.tintColor = [self accentColor];
    [left addSubview:iv];

    CGFloat titleContainerX = CGRectGetMaxX(iv.frame) + 8.0;
    CGFloat titleContainerW = PixelAlign(leftW - titleContainerX - padX);

    UIView *titleContainer = [[UIView alloc] initWithFrame:CGRectMake(PixelAlign(titleContainerX),
                                                                      0,
                                                                      titleContainerW,
                                                                      blockH)];
    titleContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    titleContainer.clipsToBounds = YES;
    [left addSubview:titleContainer];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0,
                                                               0,
                                                               titleContainerW,
                                                               blockH)];
    title.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    title.text = [self _tabTitle:tab];
    title.textAlignment = NSTextAlignmentLeft;
    title.textColor = [self accentColor];
    title.font = InterSemiBoldFont(16.0);
    title.lineBreakMode = NSLineBreakByClipping;
    title.adjustsFontSizeToFitWidth = NO;
    [titleContainer addSubview:title];

    [self _applyMarqueeIfNeededToLabel:title];

    // Search pill (campo de texto) – aparece só em modo de pesquisa
    if (supportsSearch) {
        CGFloat searchW = PixelAlign(CGRectGetMinX(searchFrame) - innerGap - leftX);
        gHeaderSearchBaseWidth = searchW;

        UIView *searchPill = [[UIView alloc] initWithFrame:CGRectMake(leftX, blockY, searchW, blockH)];
        searchPill.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        searchPill.backgroundColor = pillFill;
        searchPill.layer.cornerRadius = blockH * 0.5;
        searchPill.layer.masksToBounds = YES;
        if (@available(iOS 13.0, *)) {
            searchPill.layer.cornerCurve = kCACornerCurveContinuous;
        }
        searchPill.layer.borderWidth = hair;
        searchPill.layer.borderColor = pillLine;
        searchPill.hidden = YES;
        searchPill.alpha  = 0.0;

        // Ícone da lupa dentro do campo de pesquisa
        UIImageView *searchIconIV = [[UIImageView alloc] initWithFrame:CGRectMake(PixelAlign(12.0),
                                                                                  PixelAlign((blockH - 16.0)/2.0),
                                                                                  PixelAlign(16.0),
                                                                                  PixelAlign(16.0))];

        UIImage *searchImgB64 = IconSearchB64();
        if (searchImgB64) {
            searchIconIV.image = [searchImgB64 imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        } else {
            UIImageSymbolConfiguration *sCfg =
                [UIImageSymbolConfiguration configurationWithPointSize:15.0
                                                                weight:UIImageSymbolWeightRegular];
            UIImage *fallback = [UIImage systemImageNamed:@"magnifyingglass" withConfiguration:sCfg];
            searchIconIV.image = [fallback imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        }

        searchIconIV.tintColor   = [self accentColor];
        searchIconIV.contentMode = UIViewContentModeScaleAspectFit;
        [searchPill addSubview:searchIconIV];

        // Botão de cancelar (x)
        CGFloat cancelSize = 18.0;
        UIButton *cancelBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        cancelBtn.tintColor = [self accentColor];
        UIImageSymbolConfiguration *cCfg =
            [UIImageSymbolConfiguration configurationWithPointSize:13.0
                                                            weight:UIImageSymbolWeightSemibold];
        UIImage *cImg = [UIImage systemImageNamed:@"xmark.circle.fill" withConfiguration:cCfg];
        [cancelBtn setImage:[cImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate]
                   forState:UIControlStateNormal];

        CGFloat cancelPadding = 10.0;
        cancelBtn.frame = CGRectMake(PixelAlign(searchPill.bounds.size.width - cancelSize - cancelPadding),
                                     PixelAlign((blockH - cancelSize)/2.0),
                                     PixelAlign(cancelSize),
                                     PixelAlign(cancelSize));
        cancelBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
                                     UIViewAutoresizingFlexibleTopMargin  |
                                     UIViewAutoresizingFlexibleBottomMargin;
        [cancelBtn addTarget:self
                      action:@selector(_searchCancelTapped:)
            forControlEvents:UIControlEventTouchUpInside];
        [searchPill addSubview:cancelBtn];

        CGFloat tfX     = CGRectGetMaxX(searchIconIV.frame) + 6.0;
        CGFloat tfRight = CGRectGetMinX(cancelBtn.frame) - 6.0;
        UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(PixelAlign(tfX),
                                                                        0,
                                                                        PixelAlign(tfRight - tfX),
                                                                        blockH)];

        UIFont *tfFont = InterRegularFont(14.0);
        tf.font = tfFont;
        tf.textColor = [self primaryTextColor];
        tf.tintColor = [self accentColor];
        tf.borderStyle = UITextBorderStyleNone;
        tf.clearButtonMode = UITextFieldViewModeNever;
        tf.returnKeyType = UIReturnKeyDone;
        tf.delegate = self;

        tf.autoresizingMask = UIViewAutoresizingFlexibleWidth |
                              UIViewAutoresizingFlexibleHeight;

        NSString *phText = ML("Search...");
        CGFloat alpha = (self.themeMode == MenuThemeDark) ? 0.55 : 0.45;
        UIColor *phColor = [[self primaryTextColor] colorWithAlphaComponent:alpha];
        tf.attributedPlaceholder = [[NSAttributedString alloc] initWithString:phText
                                                                   attributes:@{
            NSForegroundColorAttributeName: phColor,
            NSFontAttributeName: tfFont
        }];

        [tf addTarget:self
               action:@selector(_searchFieldDidChange:)
     forControlEvents:UIControlEventEditingChanged];

        [searchPill addSubview:tf];
        [header addSubview:searchPill];

        gHeaderSearchPill  = searchPill;
        gHeaderSearchField = tf;

        // Botão de pesquisa (ícone tipo tema, 21x21 centrado)
        UIButton *searchBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        searchBtn.frame = btnSearch.bounds;
        searchBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        searchBtn.backgroundColor = UIColor.clearColor;
        searchBtn.tintColor = [self accentColor];

        UIImage *searchBaseImg = IconSearchB64();
        if (!searchBaseImg) {
            UIImageSymbolConfiguration *searchCfg =
                [UIImageSymbolConfiguration configurationWithPointSize:16.0
                                                                weight:UIImageSymbolWeightRegular];
            searchBaseImg = [UIImage systemImageNamed:@"magnifyingglass" withConfiguration:searchCfg];
        }
        UIImage *searchImg = [searchBaseImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];

        CGFloat iconBox = 21.0;
        CGRect iconFrame = CGRectMake(
            (btnSearch.bounds.size.width  - iconBox) / 2.0,
            (btnSearch.bounds.size.height - iconBox) / 2.0,
            iconBox,
            iconBox
        );
        UIImageView *searchIV = [[UIImageView alloc] initWithFrame:CGRectIntegral(iconFrame)];
        searchIV.autoresizingMask =
            UIViewAutoresizingFlexibleLeftMargin   |
            UIViewAutoresizingFlexibleRightMargin  |
            UIViewAutoresizingFlexibleTopMargin    |
            UIViewAutoresizingFlexibleBottomMargin;
        searchIV.contentMode = UIViewContentModeScaleAspectFit;
        searchIV.image = searchImg;
        searchIV.tintColor = [self accentColor];

        [btnSearch addSubview:searchIV];
        [btnSearch addSubview:searchBtn];

        [searchBtn addTarget:self
                      action:@selector(_searchButtonTapped:)
            forControlEvents:UIControlEventTouchUpInside];
    }

    // Botão de tema (ícone + botão por cima)
    UIButton *themeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    themeBtn.frame = btnTheme.bounds;
    themeBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    themeBtn.tintColor = [self accentColor];
    [themeBtn addTarget:self
                 action:@selector(_toggleTheme:)
       forControlEvents:UIControlEventTouchUpInside];

    UIImage *darkImg  = IconDarkB64()  ?: [UIImage systemImageNamed:@"moon.fill"];
    UIImage *lightImg = IconLightB64() ?: [UIImage systemImageNamed:@"sun.max.fill"];
    UIImage *current  = (self.themeMode == 0 /* Dark */) ? darkImg : lightImg;

    UIImageView *themeIV = [[UIImageView alloc] initWithFrame:CGRectInset(btnTheme.bounds,
                                                                          (btnTheme.bounds.size.width  - 21.0)/2.0,
                                                                          (btnTheme.bounds.size.height - 21.0)/2.0)];
    themeIV.contentMode = UIViewContentModeScaleAspectFit;
    themeIV.tintColor = [self accentColor];
    themeIV.image = [current imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    themeIV.autoresizingMask =
        UIViewAutoresizingFlexibleLeftMargin   |
        UIViewAutoresizingFlexibleRightMargin  |
        UIViewAutoresizingFlexibleTopMargin    |
        UIViewAutoresizingFlexibleBottomMargin;
    [btnTheme addSubview:themeIV];
    [btnTheme addSubview:themeBtn];

    // Botão de fechar (x)
    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = btnClose.bounds;
    closeBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    UIImageSymbolConfiguration *cfg =
        [UIImageSymbolConfiguration configurationWithPointSize:16.0
                                                        weight:UIImageSymbolWeightSemibold];
    UIImage *ximg = [UIImage systemImageNamed:@"xmark" withConfiguration:cfg];
    [closeBtn setImage:ximg forState:UIControlStateNormal];
    closeBtn.tintColor = [self accentColor];
    [closeBtn addTarget:self
                 action:@selector(_requestCloseFromServer)
       forControlEvents:UIControlEventTouchUpInside];
    [btnClose addSubview:closeBtn];

    // Drag do header
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                          action:@selector(_handleHeaderPan:)];
    pan.delegate = self;
    [left addGestureRecognizer:pan];

    return header;
}

@end
