#import "Menu+Checkbox.h"
#import "Menu+Internals.h"
#import "Icons.h"
#import "Fonts.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "Menu+Theme.h"
#import "Menu+Utils.h"
#import <string>
#import "MoniteLocalization.h"
extern std::string g_plan;
// Prototypes dos helpers premium, usados também em outros ficheiros
UIColor *MonitePremiumGoldColor(void);
void MoniteAddGoldShimmerBorder(UIView *view);
void MoniteApplyPremiumGlassToView(UIView *view);
extern UIFont *InterSemiBoldFont(CGFloat size);
// Helper para saber se o ambiente está em dark mode com base na cor real
static inline BOOL MoniteIsDarkEnvironment(UIView *view) {
    if (!view) return YES;
    UIView *ref = view;
    while (ref && !ref.backgroundColor) {
        ref = ref.superview;
    }
    UIColor *bg = ref.backgroundColor;
    if (!bg) return YES;
    CGFloat white = 0.0, alpha = 0.0;
    if ([bg getWhite:&white alpha:&alpha]) {
        return (white < 0.5);
    }
    CGFloat r = 0, g = 0, b = 0;
    if ([bg getRed:&r green:&g blue:&b alpha:&alpha]) {
        CGFloat luminance = 0.2126*r + 0.7152*g + 0.0722*b;
        return (luminance < 0.5);
    }
    return YES;
}
@interface ToggleRowControl : UIControl
@property (nonatomic, strong) UILabel *label;
@property (nonatomic, strong) UIView *square;
@property (nonatomic, strong) UIImageView *check;
@property (nonatomic, assign, getter=isOn) BOOL on;
@property (nonatomic, assign) NSInteger toggleKey;
@property (nonatomic, strong) UIColor *onColor;
@property (nonatomic, strong) UIColor *offColor;
@property (nonatomic, assign) BOOL animationsEnabled;
- (void)setOn:(BOOL)on animated:(BOOL)animated onColor:(UIColor *)onColor offColor:(UIColor *)offColor;
@end
@implementation ToggleRowControl
- (instancetype)initWithFrame:(CGRect)frame
                        title:(NSString *)title
                      onColor:(UIColor *)onColor
                     offColor:(UIColor *)offColor
                         font:(UIFont *)font
                    textColor:(UIColor *)textColor
                  borderColor:(CGColorRef)borderColor
{
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UIColor.clearColor;
        self.exclusiveTouch = NO;
        self.multipleTouchEnabled = NO;
        self.onColor = onColor;
        self.offColor = offColor;
        self.animationsEnabled = YES;
        UIView *bg = [[UIView alloc] initWithFrame:self.bounds];
        bg.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        bg.backgroundColor = UIColor.clearColor;
        bg.userInteractionEnabled = NO;
        [self addSubview:bg];
        CGFloat hair = 1.0 / UIScreen.mainScreen.scale;
        bg.layer.cornerRadius = frame.size.height * 0.5;
        bg.layer.masksToBounds = YES;
        if (@available(iOS 13.0, *)) bg.layer.cornerCurve = kCACornerCurveContinuous;
        CGFloat padX = 18.0;
        CGFloat sq = 24.0;
        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(padX,
                                                                 0,
                                                                 frame.size.width - padX - (sq + 18.0),
                                                                 frame.size.height)];
        lbl.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleRightMargin;
        lbl.text = title;
        lbl.font = font;
        lbl.textColor = textColor;
        lbl.userInteractionEnabled = NO;
        [bg addSubview:lbl];
        self.label = lbl;
        UIView *sqv = [[UIView alloc] initWithFrame:CGRectMake(frame.size.width - sq - 18.0,
                                                               (frame.size.height - sq)/2.0,
                                                               sq, sq)];
        sqv.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
        sqv.layer.cornerRadius = sq * 0.5;
        sqv.layer.masksToBounds = YES;
        if (@available(iOS 13.0, *)) sqv.layer.cornerCurve = kCACornerCurveContinuous;
        sqv.userInteractionEnabled = NO;
        if (borderColor) {
            sqv.layer.borderWidth = hair;
            sqv.layer.borderColor = borderColor;
        }
        [bg addSubview:sqv];
        self.square = sqv;
        UIImage *checkImg = IconCheckB64() ?: [UIImage systemImageNamed:@"checkmark"];
        UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectInset(sqv.bounds, 3.0, 3.0)];
        iv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        iv.image = [checkImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.tintColor = UIColor.whiteColor;
        [sqv addSubview:iv];
        self.check = iv;
        self.on = NO;
    }
    return self;
}
- (void)setOn:(BOOL)on
     animated:(BOOL)animated
      onColor:(UIColor *)onColor
     offColor:(UIColor *)offColor
{
    _on = on;
    UIColor *targetOnColor = onColor ?: self.onColor;
    UIColor *targetOffColor = offColor ?: self.offColor;
    UIColor *toColor = on ? targetOnColor : targetOffColor;
    CGFloat toAlpha = on ? 1.0 : 0.0;
    BOOL isPremiumToggle =
        (self.toggleKey == MiscToggleKeyAimKillEnable ||
         self.toggleKey == MiscToggleKeyTeleport ||
         self.toggleKey == MiscToggleKeyFastMedikit ||
         self.toggleKey == MiscToggleKeyFastRunWithWeapon ||
         self.toggleKey == MiscToggleKeyFastReload ||
         self.toggleKey == MiscToggleKeyFly ||
         self.toggleKey == MiscToggleKeyDash ||
         self.toggleKey == MiscToggleKeyGhost ||
         self.toggleKey == MiscToggleKeyFastParachute ||
         self.toggleKey == MiscToggleKeyBackJump || // já é PRO visualmente
         self.toggleKey == MiscToggleKeyEnemyVisibilityOverride || // NOVO: Reveal Hidden Enemies (PRO)
         self.toggleKey == VisualsToggleKeyESPSkeleton ||
         self.toggleKey == SettingsToggleKeyReportGuard);
    bool isProPlan = (g_plan == "pro");
    animated = animated && self.animationsEnabled;
    // Row “pai” para aplicar sombra / shimmer / scale
    UIView *bgView = self.superview;
    UIView *rowView = bgView.superview;
    // Gerir shimmer premium (igual ao combo Silent)
    if (rowView && isPremiumToggle) {
        for (CALayer *layer in [rowView.layer.sublayers copy]) {
            if ([layer.name isEqualToString:@"monite.gold.shimmer"]) {
                [layer removeFromSuperlayer];
            }
        }
        if (on && isProPlan) {
            MoniteAddGoldShimmerBorder(rowView);
        }
    }
    if (animated) {
        if (on) {
            self.check.alpha = 0.0;
            self.check.transform = CGAffineTransformMakeScale(0.1, 0.1);
        }
        NSTimeInterval baseDur = isPremiumToggle ? 0.28 : 0.22;
        [UIView animateWithDuration:baseDur
                              delay:0
             usingSpringWithDamping:(isPremiumToggle ? 0.80 : 0.95)
              initialSpringVelocity:(isPremiumToggle ? 0.9 : 0.2)
                            options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionCurveEaseInOut
                         animations:^{
            self.square.backgroundColor = toColor;
            self.check.alpha = toAlpha;
            self.check.transform = on
                ? CGAffineTransformIdentity
                : CGAffineTransformMakeScale(0.1, 0.1);
            if (isPremiumToggle && isProPlan && rowView) {
                BOOL isDark = MoniteIsDarkEnvironment(rowView);
                if (isDark) {
                    CGFloat scale = on ? 1.01 : 1.0;
                    rowView.transform = CGAffineTransformMakeScale(scale, scale);
                } else {
                    rowView.transform = CGAffineTransformIdentity;
                }
                rowView.layer.shadowOpacity = 0.0;
                rowView.layer.shadowRadius = 0.0;
                rowView.layer.shadowOffset = CGSizeZero;
            } else if (rowView && !isPremiumToggle) {
                rowView.transform = CGAffineTransformIdentity;
                rowView.layer.shadowOpacity = 0.0;
                rowView.layer.shadowRadius = 0.0;
                rowView.layer.shadowOffset = CGSizeZero;
            }
        } completion:^(BOOL finished) {
            if (isPremiumToggle && isProPlan && rowView) {
                [UIView animateWithDuration:0.10
                                 animations:^{
                    rowView.transform = CGAffineTransformIdentity;
                }];
            }
        }];
    } else {
        self.square.backgroundColor = toColor;
        self.check.alpha = toAlpha;
        self.check.transform = on
            ? CGAffineTransformIdentity
            : CGAffineTransformMakeScale(0.1, 0.1);
        if (isPremiumToggle && isProPlan && rowView) {
            rowView.transform = CGAffineTransformIdentity;
            rowView.layer.shadowOpacity = 0.0;
            rowView.layer.shadowRadius = 0.0;
            rowView.layer.shadowOffset = CGSizeZero;
        } else if (rowView && !isPremiumToggle) {
            rowView.transform = CGAffineTransformIdentity;
            rowView.layer.shadowOpacity = 0.0;
            rowView.layer.shadowRadius = 0.0;
            rowView.layer.shadowOffset = CGSizeZero;
        }
    }
}
- (void)setOn:(BOOL)on {
    [self setOn:on animated:NO onColor:self.onColor offColor:self.offColor];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event { return YES; }
- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    return [super continueTrackingWithTouch:touch withEvent:event];
}
- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    CGPoint p = [touch locationInView:self];
    if (CGRectContainsPoint(self.bounds, p)) {
        [self setOn:!self.on
           animated:self.animationsEnabled
            onColor:self.onColor
           offColor:self.offColor];
        [self sendActionsForControlEvents:UIControlEventValueChanged];
    }
    [super endTrackingWithTouch:touch withEvent:event];
}
@end
// ----------------- Efeitos Premium (Glass + Shimmer) -----------------
void MoniteAddGoldShimmerBorder(UIView *view) {
    if (!view) return;
    for (CALayer *l in [view.layer.sublayers copy]) {
        if ([l.name isEqualToString:@"monite.gold.shimmer"]) {
            [l removeFromSuperlayer];
        }
    }
    CGFloat lineWidth = 2.0;
    CGRect bounds = view.bounds;
    if (bounds.size.width <= 0.0 || bounds.size.height <= 0.0) return;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.name = @"monite.gold.shimmer";
    gradient.frame = CGRectInset(bounds, -4.0, -4.0);
    gradient.colors = @[
        (__bridge id)[UIColor colorWithRed:1.0 green:0.82 blue:0.36 alpha:0.0].CGColor,
        (__bridge id)[UIColor colorWithRed:1.0 green:0.86 blue:0.40 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.96 green:0.74 blue:0.25 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:1.0 green:0.86 blue:0.40 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:1.0 green:0.82 blue:0.36 alpha:0.0].CGColor,
    ];
    gradient.startPoint = CGPointMake(0.0, 0.5);
    gradient.endPoint = CGPointMake(1.0, 0.5);
    CAShapeLayer *shape = [CAShapeLayer layer];
    shape.frame = gradient.bounds;
    shape.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(gradient.bounds,
                                                                     lineWidth,
                                                                     lineWidth)
                                            cornerRadius:view.layer.cornerRadius > 0
                                                        ? view.layer.cornerRadius
                                                        : 10.0].CGPath;
    shape.lineWidth = lineWidth;
    shape.strokeColor = UIColor.whiteColor.CGColor;
    shape.fillColor = UIColor.clearColor.CGColor;
    gradient.mask = shape;
    // Shimmer suave, um pouco mais lento (feel premium)
    CABasicAnimation *anim = [CABasicAnimation animationWithKeyPath:@"locations"];
    anim.fromValue = @[@0.0, @0.15, @0.5, @0.85, @1.0];
    anim.toValue = @[@0.0, @0.0, @0.30, @0.9, @1.0];
    anim.duration = 2.4;
    anim.repeatCount = HUGE_VALF;
    anim.removedOnCompletion = NO;
    [gradient addAnimation:anim forKey:@"monite.gold.shimmer.anim"];
    // “Breathing” muito leve na opacidade do dourado
    CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"opacity"];
    pulse.fromValue = @(0.85);
    pulse.toValue = @(1.0);
    pulse.duration = 2.8;
    pulse.autoreverses = YES;
    pulse.repeatCount = HUGE_VALF;
    pulse.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    pulse.removedOnCompletion = NO;
    [gradient addAnimation:pulse forKey:@"monite.gold.shimmer.breathe"];
    [view.layer addSublayer:gradient];
}
// “Glass” neutro para superfícies premium (estilo iOS + shadcn)
void MoniteApplyPremiumGlassToView(UIView *view) {
    if (!view) return;
    for (CALayer *l in [view.layer.sublayers copy]) {
        if ([l.name isEqualToString:@"monite.premium.glass"] ||
            [l.name isEqualToString:@"monite.premium.specular"] ||
            [l.name isEqualToString:@"monite.premium.stroke"]) {
            [l removeFromSuperlayer];
        }
    }
    for (UIView *sub in [view.subviews copy]) {
        if ([sub isKindOfClass:UIVisualEffectView.class] && sub.tag == 0x50554C52) {
            [sub removeFromSuperview];
        }
    }
    CGRect bounds = view.bounds;
    if (bounds.size.width <= 0.0 || bounds.size.height <= 0.0) return;
    BOOL isDark = MoniteIsDarkEnvironment(view);
    UIBlurEffectStyle style;
    if (@available(iOS 15.0, *)) {
        style = UIBlurEffectStyleSystemUltraThinMaterial;
    } else if (@available(iOS 13.0, *)) {
        style = isDark ? UIBlurEffectStyleSystemMaterialDark : UIBlurEffectStyleSystemMaterialLight;
    } else {
        style = isDark ? UIBlurEffectStyleDark : UIBlurEffectStyleLight;
    }
    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:style]];
    blur.frame = bounds;
    blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    blur.userInteractionEnabled = NO;
    blur.tag = 0x50554C52;
    blur.layer.cornerRadius = view.layer.cornerRadius;
    blur.clipsToBounds = YES;
    [view insertSubview:blur atIndex:0];
    CAGradientLayer *glass = [CAGradientLayer layer];
    glass.name = @"monite.premium.glass";
    glass.frame = bounds;
    glass.colors = @[
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:(isDark ? 0.16 : 0.20)].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:(isDark ? 0.04 : 0.06)].CGColor
    ];
    glass.startPoint = CGPointMake(0.0, 0.0);
    glass.endPoint = CGPointMake(1.0, 1.0);
    glass.cornerRadius = view.layer.cornerRadius;
    glass.masksToBounds = YES;
    [view.layer insertSublayer:glass atIndex:0];
    CAGradientLayer *spec = [CAGradientLayer layer];
    spec.name = @"monite.premium.specular";
    spec.frame = bounds;
    spec.colors = @[
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:(isDark ? 0.12 : 0.15)].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];
    spec.startPoint = CGPointMake(0.0, 0.0);
    spec.endPoint   = CGPointMake(0.0, 1.0);
    spec.cornerRadius = view.layer.cornerRadius;
    spec.masksToBounds = YES;
    [view.layer insertSublayer:spec above:glass];
    CAShapeLayer *stroke = [CAShapeLayer layer];
    stroke.name = @"monite.premium.stroke";
    stroke.frame = bounds;
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(bounds, 0.75, 0.75)
                                                    cornerRadius:view.layer.cornerRadius];
    stroke.path = path.CGPath;
    stroke.lineWidth = (1.0 / UIScreen.mainScreen.scale);
    stroke.fillColor = UIColor.clearColor.CGColor;
    stroke.strokeColor = (isDark
                          ? [UIColor colorWithWhite:1.0 alpha:0.10].CGColor
                          : [UIColor colorWithWhite:0.0 alpha:0.08].CGColor);
    [view.layer insertSublayer:stroke above:spec];
}
// Cor global para tudo o que for “premium gold”
UIColor *MonitePremiumGoldColor(void) {
    return [UIColor colorWithRed:1.0 green:0.72 blue:0.10 alpha:1.0];
}
static void MoniteAddNewBadgeToRow(UIView *row, NSString *text) {
    if (!row) return;
    if (text.length == 0) text = ML("New");
    // Remove badges antigos
    for (UIView *sub in row.subviews) {
        if (sub.tag == 0x4E4557) { // id do badge NEW
            [sub removeFromSuperview];
        }
    }
    ToggleRowControl *ctrl = nil;
    for (UIView *sub in row.subviews) {
        if ([sub isKindOfClass:[ToggleRowControl class]]) {
            ctrl = (ToggleRowControl *)sub;
            break;
        }
        // Segundo nível: ex. bg -> ctrl
        for (UIView *sub2 in sub.subviews) {
            if ([sub2 isKindOfClass:[ToggleRowControl class]]) {
                ctrl = (ToggleRowControl *)sub2;
                break;
            }
        }
        if (ctrl) break;
    }
    if (!ctrl || !ctrl.label) {
        return;
    }
    UIView *container = ctrl.superview ?: ctrl;
    // Garante que bounds estão corretos
    [container layoutIfNeeded];
    BOOL isDarkEnv = MoniteIsDarkEnvironment(container);
    UIFont *font = InterSemiBoldFont(11.0);
    // Medir texto
    CGSize textSize = [text sizeWithAttributes:@{ NSFontAttributeName: font }];
    CGFloat padX = 8.0;
    CGFloat badgeH = 18.0;
    CGFloat badgeW = textSize.width + padX * 2.0;
    CGFloat spacing = 6.0; // espaço entre o título e o badge
    CGFloat marginToSquare = 4.0; // margem mínima ao square
    CGRect labelFrame = ctrl.label.frame;
    CGFloat maxX = CGRectGetMinX(ctrl.square.frame) - marginToSquare;
    // Remove flexible width from label
    ctrl.label.autoresizingMask = UIViewAutoresizingFlexibleRightMargin;
    // Compute natural width
    NSString *titleText = ctrl.label.text;
    UIFont *titleFont = ctrl.label.font;
    CGSize maxSize = CGSizeMake(CGFLOAT_MAX, labelFrame.size.height);
    NSDictionary *attrs = @{NSFontAttributeName: titleFont};
    CGSize naturalSize = [titleText boundingRectWithSize:maxSize
                                                 options:NSStringDrawingUsesLineFragmentOrigin
                                              attributes:attrs
                                                 context:nil].size;
    CGFloat naturalWidth = ceil(naturalSize.width);
    CGFloat maxLabelWidth = maxX - spacing - badgeW - labelFrame.origin.x;
    CGFloat newLabelWidth = MIN(naturalWidth, maxLabelWidth);
    labelFrame.size.width = newLabelWidth;
    ctrl.label.frame = labelFrame;
    // Recalcular a posição ideal do badge após ajuste
    CGFloat idealBadgeX = CGRectGetMaxX(ctrl.label.frame) + spacing;
    CGFloat x = idealBadgeX;
    // Garantir que não sai do container (mas com o calc acima, não deve)
    if (x + badgeW > maxX) {
        x = maxX - badgeW;
    }
    if (x < labelFrame.origin.x) {
        x = labelFrame.origin.x;
    }
    CGFloat y = (container.bounds.size.height - badgeH) / 2.0;
    UIView *badge = [[UIView alloc] initWithFrame:CGRectMake(x, y, badgeW, badgeH)];
    badge.tag = 0x4E4557;
    badge.autoresizingMask = UIViewAutoresizingFlexibleRightMargin |
                             UIViewAutoresizingFlexibleTopMargin |
                             UIViewAutoresizingFlexibleBottomMargin;
    badge.layer.cornerRadius = badgeH * 0.5;
    badge.layer.masksToBounds = NO;
    UIColor *gold = MonitePremiumGoldColor();
    UIColor *bgColor = [gold colorWithAlphaComponent:(isDarkEnv ? 0.26 : 0.18)];
    UIColor *borderColor = [gold colorWithAlphaComponent:(isDarkEnv ? 0.80 : 0.65)];
    badge.backgroundColor = bgColor;
    badge.layer.borderColor = borderColor.CGColor;
    badge.layer.borderWidth = (1.0 / UIScreen.mainScreen.scale);
    // Sombra leve
    badge.layer.shadowColor = [UIColor colorWithWhite:0.0 alpha:(isDarkEnv ? 0.5 : 0.35)].CGColor;
    badge.layer.shadowOpacity = 1.0;
    badge.layer.shadowRadius = 4.0;
    badge.layer.shadowOffset = CGSizeMake(0, 2.0);
    badge.layer.masksToBounds = NO;
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectInset(badge.bounds, padX, 0)];
    label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    label.font = font;
    label.text = text.uppercaseString;
    label.textAlignment = NSTextAlignmentCenter;
    label.adjustsFontSizeToFitWidth = YES;
    label.minimumScaleFactor = 0.8;
    label.textColor = isDarkEnv
        ? UIColor.whiteColor
        : [UIColor colorWithWhite:0.12 alpha:1.0];
    [badge addSubview:label];
    // Muito importante: adicionar no MESMO container do label, para ficar “ao lado”
    [container addSubview:badge];
}
@implementation Menu (Checkbox)
- (UIView *)makeCheckboxRowWithTitle:(NSString *)title
                           toggleKey:(NSInteger)toggleKey
                           initialOn:(BOOL)on
{
    CGFloat W = self.contentView.bounds.size.width;
    CGFloat inset = 14.0;
    CGFloat rowH = 42.0;
    CGFloat hair = 1.5 / UIScreen.mainScreen.scale;
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(inset, 0, W - 2*inset, rowH)];
    row.tag = kTagToggleRowBase + toggleKey;
    row.backgroundColor = UIColor.clearColor;
    row.layer.cornerRadius = rowH * 0.5;
    row.layer.masksToBounds = NO; // permite shimmer “vazar”
    if (@available(iOS 13.0, *)) {
        row.layer.cornerCurve = kCACornerCurveContinuous;
    }
    UIView *bg = [[UIView alloc] initWithFrame:row.bounds];
    bg.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    bg.backgroundColor = [self dropdownPanelColor];
    bg.layer.cornerRadius = rowH * 0.5;
    bg.layer.masksToBounds = YES;
    bg.layer.borderWidth = hair;
    bg.layer.borderColor = [self dropdownStrokeColor].CGColor;
    if (@available(iOS 13.0, *)) {
        bg.layer.cornerCurve = kCACornerCurveContinuous;
    }
    [row addSubview:bg];
    UIColor *defaultOn = [self accentColor];
    UIColor *defaultOff = [self checkboxTrackColor];
    ToggleRowControl *ctrl = [[ToggleRowControl alloc]
    initWithFrame:bg.bounds
    title:title
    onColor:defaultOn
    offColor:defaultOff
    font:InterRegularFont(16.0)
    textColor:[self primaryTextColor]
    borderColor:nil];
    ctrl.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    ctrl.toggleKey = toggleKey;
    ctrl.animationsEnabled = !self.noAnimations;
    // Permitir o label encolher quando necessário (especialmente com badge NEW)
    ctrl.label.adjustsFontSizeToFitWidth = YES;
    ctrl.label.minimumScaleFactor = 0.75;
    ctrl.label.lineBreakMode = NSLineBreakByTruncatingTail;
    [bg addSubview:ctrl];
    bool isPro = (g_plan == "pro");
    bool isPremiumToggle =
        (toggleKey == MiscToggleKeyAimKillEnable ||
         toggleKey == MiscToggleKeyTeleport ||
         toggleKey == MiscToggleKeyFastMedikit ||
         toggleKey == MiscToggleKeyFastRunWithWeapon ||
         toggleKey == MiscToggleKeyFastReload ||
         toggleKey == MiscToggleKeyFly ||
         toggleKey == MiscToggleKeyDash ||
         toggleKey == MiscToggleKeyGhost ||
         toggleKey == MiscToggleKeyFastParachute ||
         toggleKey == MiscToggleKeyBackJump || // manter Back Jump como PRO
         toggleKey == MiscToggleKeyEnemyVisibilityOverride || // NOVO: Reveal Hidden Enemies (PRO)
         toggleKey == VisualsToggleKeyESPSkeleton ||
         toggleKey == SettingsToggleKeyReportGuard);
    if (isPremiumToggle) {
        UIColor *goldOn = MonitePremiumGoldColor();
        ctrl.onColor = goldOn;
        ctrl.offColor = defaultOff;
        ctrl.square.layer.borderWidth = 0.0;
        ctrl.square.layer.borderColor = nil;
        ctrl.square.backgroundColor = on ? goldOn : defaultOff;
        ctrl.check.tintColor = UIColor.whiteColor;
        // Removido efeito “glass” nos checkboxes do plano Pro
    }
    // Alerta especial no AimKill
    if (toggleKey == MiscToggleKeyAimKillEnable && ctrl.label) {
        UIView *ctrlBG = ctrl.subviews.firstObject;
        if (!ctrlBG) ctrlBG = ctrl;
        CGFloat warningSize = 18.0;
        CGFloat paddingX = 18.0;
        CGFloat spacing = 6.0;
        UIImage *warningImg = [UIImage systemImageNamed:@"exclamationmark.triangle.fill"];
        UIImageView *warningIV = [[UIImageView alloc] initWithFrame:CGRectMake(paddingX,
                                                                               (rowH - warningSize) / 2.0,
                                                                               warningSize,
                                                                               warningSize)];
        warningIV.image = [warningImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        warningIV.contentMode = UIViewContentModeScaleAspectFit;
        warningIV.tintColor = [UIColor colorWithRed:1.0 green:0.55 blue:0.10 alpha:1.0];
        [ctrlBG addSubview:warningIV];
        CGRect lf = ctrl.label.frame;
        CGFloat shift = warningSize + spacing;
        lf.origin.x += shift;
        lf.size.width = MAX(0.0, lf.size.width - shift);
        ctrl.label.frame = lf;
    }
    [ctrl setOn:on
        animated:NO
        onColor:ctrl.onColor
        offColor:ctrl.offColor];
    [ctrl addTarget:self
             action:@selector(_checkboxValueChanged:)
   forControlEvents:UIControlEventValueChanged];
    if (toggleKey == MiscToggleKeyFastParachute) {
        MoniteAddNewBadgeToRow(row, ML("New"));
    }
    if (toggleKey == SettingsToggleKeyReportGuard) {
        MoniteAddNewBadgeToRow(row, ML("New"));
    }
    if (toggleKey == MiscToggleKeyBackJump) {
        MoniteAddNewBadgeToRow(row, ML("New"));
    }
    if (toggleKey == MiscToggleKeyEnemyVisibilityOverride) {
        MoniteAddNewBadgeToRow(row, ML("New"));
    }
    return row;
}
@end
