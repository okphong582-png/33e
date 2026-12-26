#import "Shared.h"
#import "MizzeLogo.h"
#import <QuartzCore/QuartzCore.h>
#include <math.h>

#define THEME_ACCENT        [UIColor colorWithRed:0.0/255.0   green:210.0/255.0 blue:255.0/255.0 alpha:1.0]
#define THEME_ACCENT2       [UIColor colorWithRed:110.0/255.0 green:90.0/255.0  blue:255.0/255.0 alpha:1.0]
#define THEME_BG            [UIColor colorWithRed:9.0/255.0   green:10.0/255.0  blue:16.0/255.0  alpha:0.96]
#define THEME_SIDEBAR       [UIColor colorWithRed:13.0/255.0  green:15.0/255.0  blue:24.0/255.0  alpha:1.0]
#define THEME_CARD          [UIColor colorWithRed:19.0/255.0  green:21.0/255.0  blue:33.0/255.0  alpha:1.0]
#define THEME_TEXT          [UIColor colorWithRed:242.0/255.0 green:245.0/255.0 blue:255.0/255.0 alpha:1.0]
#define THEME_MUTED         [UIColor colorWithRed:140.0/255.0 green:148.0/255.0 blue:175.0/255.0 alpha:1.0]
#define THEME_BORDER        [UIColor colorWithRed:38.0/255.0  green:43.0/255.0  blue:64.0/255.0  alpha:1.0]
#define THEME_FRAME         [UIColor colorWithRed:30.0/255.0  green:34.0/255.0  blue:50.0/255.0  alpha:1.0]
#define THEME_LOGO_BORDER   [UIColor colorWithWhite:0.48 alpha:0.85]

static NSDictionary *g_textAttrs7 = nil;
static NSDictionary *g_textAttrs20 = nil;

@implementation ESPLayer

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.userInteractionEnabled = NO;
        self.opaque = NO;
        self.layer.drawsAsynchronously = NO;
        if (!g_textAttrs7) {
            g_textAttrs7 = @{NSFontAttributeName:[UIFont boldSystemFontOfSize:7],
                             NSForegroundColorAttributeName:[UIColor whiteColor]};
        }
        if (!g_textAttrs20) {
            g_textAttrs20 = @{NSFontAttributeName:[UIFont boldSystemFontOfSize:18],
                              NSForegroundColorAttributeName:[UIColor whiteColor]};
        }
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    if (g_uScreenW <= 1.0f || g_uScreenH <= 1.0f) return;
    float sx = rect.size.width / g_uScreenW;
    float sy = rect.size.height / g_uScreenH;
    if (!isfinite(sx) || !isfinite(sy) || sx <= 0.0f || sy <= 0.0f) return;

    if (self.showAimFov && g_fov > 5.0f && g_fov < 1000.0f) {
        CGPoint c = CGPointMake(rect.size.width/2, rect.size.height/2);
        CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
        CGContextSetLineWidth(ctx, 0.75);
        CGContextStrokeEllipseInRect(ctx, CGRectMake(c.x - g_fov, c.y - g_fov, g_fov*2, g_fov*2));
    }

    NSDictionary *targets = self.targets;
    if (!targets || targets.count == 0) return;

    if (self.countText.length > 0) {
        CGSize sz = [self.countText sizeWithAttributes:g_textAttrs20];
        [self.countText drawAtPoint:CGPointMake((rect.size.width-sz.width)/2, 36) withAttributes:g_textAttrs20];
    }

    UIColor *col = [UIColor whiteColor];
    CGContextSetStrokeColorWithColor(ctx, col.CGColor);
    CGContextSetLineWidth(ctx, 0.9);

    for (NSNumber *key in targets) {
        ESPTarget *t = targets[key];
        if (!t || t.isGhost || !t.hasValidPos) continue;
        if (!isfinite(t.footScreen.x) || !isfinite(t.footScreen.y) ||
            !isfinite(t.headScreen.x) || !isfinite(t.headScreen.y)) continue;

        CGFloat nFX = t.renderFoot.x + (t.footScreen.x - t.renderFoot.x) * 0.85f;
        CGFloat nFY = t.renderFoot.y + (t.footScreen.y - t.renderFoot.y) * 0.85f;
        CGFloat nHX = t.renderHead.x + (t.headScreen.x - t.renderHead.x) * 0.85f;
        CGFloat nHY = t.renderHead.y + (t.headScreen.y - t.renderHead.y) * 0.85f;
        t.renderFoot = CGPointMake(nFX, nFY);
        t.renderHead = CGPointMake(nHX, nHY);

        float fx = nFX * sx;
        float fy = rect.size.height - (nFY * sy);
        float hy = rect.size.height - (nHY * sy);
        (void)nHX;

        if (!isfinite(fx) || !isfinite(fy) || !isfinite(hy)) continue;
        if (fx < -200 || fx > rect.size.width + 200) continue;
        if (fy < -200 || fy > rect.size.height + 200) continue;

        float fullH = fabsf(fy - hy);
        if (fullH < 3.0f || fullH > rect.size.height * 1.5f) continue;
        if (t.isKnocked) fullH *= 0.9f;

        float boxH = fullH * 0.85f;
        float boxW = boxH * 0.62f;
        float boxY = fy - boxH;
        CGRect box = CGRectMake(fx - boxW/2, boxY, boxW, boxH);

        if (self.showLine) {
            CGContextMoveToPoint(ctx, rect.size.width/2, 0);
            CGContextAddLineToPoint(ctx, fx, boxY);
            CGContextStrokePath(ctx);
        }
        if (self.showBox) {
            CGContextStrokeRect(ctx, box);
        }
        if (self.showName && t.name.length > 0) {
            CGSize sz = [t.name sizeWithAttributes:g_textAttrs7];
            [t.name drawAtPoint:CGPointMake(box.origin.x+(box.size.width-sz.width)/2, boxY-sz.height-2)
                 withAttributes:g_textAttrs7];
        }
        if (self.showDist) {
            NSString *s = [NSString stringWithFormat:@"[%dM]", (int)t.distance];
            CGSize sz = [s sizeWithAttributes:g_textAttrs7];
            float dY = boxY - sz.height - 2;
            if (self.showName && t.name.length > 0) dY -= sz.height;
            [s drawAtPoint:CGPointMake(box.origin.x+(box.size.width-sz.width)/2, dY)
            withAttributes:g_textAttrs7];
        }
        if (self.showHp) {
            float ratio = fmaxf(0.0f, fminf(1.0f, t.hpRatio));
            float barX = box.origin.x - 4, barW = 1.4f, barH = box.size.height;
            CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:0.15 alpha:0.8].CGColor);
            CGContextFillRect(ctx, CGRectMake(barX, boxY, barW, barH));
            UIColor *hpC = ratio > 0.5f ? [UIColor greenColor]
                          : ratio > 0.25f ? [UIColor yellowColor]
                          : [UIColor redColor];
            CGContextSetFillColorWithColor(ctx, hpC.CGColor);
            CGContextFillRect(ctx, CGRectMake(barX, boxY + barH*(1.0f-ratio), barW, barH*ratio));
        }
    }
}
@end

@interface ModMenuWindow ()
@property (nonatomic, strong) UILabel *espDistVal;
@property (nonatomic, strong) UILabel *fovVal;
@property (nonatomic, strong) UILabel *hsRateVal;
@property (nonatomic, strong) NSArray<UIButton *> *sideTabs;
@end

@implementation ModMenuWindow

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.windowLevel = UIWindowLevelAlert + 100;
        self.backgroundColor = [UIColor clearColor];
        self.rootViewController = [UIViewController new];
        self.rootViewController.view.backgroundColor = [UIColor clearColor];

        CGFloat sw = frame.size.width, sh = frame.size.height;
        CGFloat mw = MIN(436.0, sw - 20.0);
        CGFloat mh = MIN(300.0, sh - 28.0);

        self.espLayer = [[ESPLayer alloc] initWithFrame:CGRectMake(0, 0, sw, sh)];
        self.espLayer.hidden = YES;
        [self.rootViewController.view addSubview:self.espLayer];

        self.menuView = [[UIView alloc] initWithFrame:CGRectMake((sw-mw)/2, (sh-mh)/2, mw, mh)];
        self.menuView.backgroundColor = THEME_BG;
        self.menuView.layer.cornerRadius = 16;
        self.menuView.layer.borderWidth = 1.2;
        self.menuView.layer.borderColor = THEME_BORDER.CGColor;
        self.menuView.clipsToBounds = YES;
        self.menuView.layer.shadowColor = THEME_ACCENT.CGColor;
        self.menuView.layer.shadowOpacity = 0.22;
        self.menuView.layer.shadowRadius = 20;
        self.menuView.layer.shadowOffset = CGSizeZero;
        [self.rootViewController.view addSubview:self.menuView];

        CGFloat sideW = 108.0;
        UIView *sidebar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, sideW, mh)];
        sidebar.backgroundColor = THEME_SIDEBAR;
        [self.menuView addSubview:sidebar];
        [sidebar addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)]];

        CAGradientLayer *topBar = [CAGradientLayer layer];
        topBar.frame = CGRectMake(0, 0, mw, 2.5);
        topBar.colors = @[(__bridge id)THEME_ACCENT.CGColor, (__bridge id)THEME_ACCENT2.CGColor];
        topBar.startPoint = CGPointMake(0, 0.5);
        topBar.endPoint = CGPointMake(1, 0.5);
        [self.menuView.layer addSublayer:topBar];

        UIView *div = [[UIView alloc] initWithFrame:CGRectMake(sideW-1, 0, 1, mh)];
        div.backgroundColor = THEME_BORDER;
        [sidebar addSubview:div];

        UIImageView *hdrLogo = [[UIImageView alloc] initWithFrame:CGRectMake(12, 16, 30, 30)];
        hdrLogo.image = MizzeLogoImage();
        hdrLogo.contentMode = UIViewContentModeScaleAspectFill;
        hdrLogo.layer.cornerRadius = 15;
        hdrLogo.layer.borderWidth = 1.2;
        hdrLogo.layer.borderColor = THEME_LOGO_BORDER.CGColor;
        hdrLogo.clipsToBounds = YES;
        [sidebar addSubview:hdrLogo];

        UILabel *tl = [[UILabel alloc] initWithFrame:CGRectMake(47, 16, sideW-52, 30)];
        tl.text = @"MIZZE";
        tl.textColor = THEME_TEXT;
        tl.font = [UIFont boldSystemFontOfSize:13.5];
        [sidebar addSubview:tl];

        NSArray *tabNames = @[@"ESP", @"Aim", @"Vũ Khí"];
        NSMutableArray *tBtns = [NSMutableArray array];
        for (NSInteger i = 0; i < 3; i++) {
            UIButton *tb = [UIButton buttonWithType:UIButtonTypeCustom];
            tb.frame = CGRectMake(8, 60 + i * 42, sideW - 17, 35);
            tb.tag = i;
            tb.layer.cornerRadius = 9;
            [tb setTitle:tabNames[i] forState:UIControlStateNormal];
            tb.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
            [tb addTarget:self action:@selector(sideTabTapped:) forControlEvents:UIControlEventTouchUpInside];
            [sidebar addSubview:tb];
            [tBtns addObject:tb];
        }
        self.sideTabs = tBtns;

        UIButton *xb = [UIButton buttonWithType:UIButtonTypeCustom];
        xb.frame = CGRectMake(10, mh - 42, sideW - 21, 31);
        xb.backgroundColor = THEME_FRAME;
        xb.layer.cornerRadius = 9;
        xb.layer.borderWidth = 1.0;
        xb.layer.borderColor = THEME_BORDER.CGColor;
        [xb setTitle:@"Đóng" forState:UIControlStateNormal];
        xb.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
        [xb setTitleColor:THEME_MUTED forState:UIControlStateNormal];
        [xb addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
        [sidebar addSubview:xb];

        CGFloat cw = mw - sideW;
        CGFloat colW = (cw - 28) / 2.0;

        UIScrollView *espScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(sideW, 2, cw, mh-2)];
        espScroll.backgroundColor = [UIColor clearColor];
        espScroll.contentSize = CGSizeMake(cw, 265);
        espScroll.showsVerticalScrollIndicator = YES;
        self.espView = espScroll;
        [self.menuView addSubview:espScroll];

        UIScrollView *aimScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(sideW, 2, cw, mh-2)];
        aimScroll.backgroundColor = [UIColor clearColor];
        aimScroll.contentSize = CGSizeMake(cw, 400);
        aimScroll.showsVerticalScrollIndicator = YES;
        aimScroll.hidden = YES;
        self.aimView = aimScroll;
        [self.menuView addSubview:aimScroll];

        UIScrollView *miscScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(sideW, 2, cw, mh-2)];
        miscScroll.backgroundColor = [UIColor clearColor];
        miscScroll.contentSize = CGSizeMake(cw, 300);
        miscScroll.showsVerticalScrollIndicator = YES;
        miscScroll.hidden = YES;
        self.miscView = miscScroll;
        [self.menuView addSubview:miscScroll];

        self.checkESP    = [self chk:self.espView x:10 y:12  w:cw-20 t:@"Bật ESP"     a:@selector(onESPTapped)];
        self.espBoxBtn   = [self chk:self.espView x:10 y:52  w:colW  t:@"Khung"       a:@selector(onEspBoxTapped)];
        self.espLineBtn  = [self chk:self.espView x:10+colW+8 y:52 w:colW t:@"Đường Kẻ" a:@selector(onEspLineTapped)];
        self.espNameBtn  = [self chk:self.espView x:10 y:92  w:colW  t:@"Tên"         a:@selector(onEspNameTapped)];
        self.espDistBtn  = [self chk:self.espView x:10+colW+8 y:92 w:colW t:@"Khoảng Cách" a:@selector(onEspDistTapped)];
        self.espHpBtn    = [self chk:self.espView x:10 y:132 w:colW  t:@"Thanh Máu"   a:@selector(onEspHpTapped)];
        self.espCountBtn = [self chk:self.espView x:10+colW+8 y:132 w:colW t:@"Đếm Địch" a:@selector(onEspCountTapped)];
        self.espBotBtn   = [self chk:self.espView x:10 y:172 w:cw-20 t:@"Hiện Bot"    a:@selector(onEspBotTapped)];

        UILabel *dv = nil;
        self.espDistSlider = [self sliderCard:self.espView x:10 y:212 w:cw-20 title:@"Tầm Quét" min:50 max:500 val:g_maxDist fmt:@"%.0fm" valLabel:&dv a:@selector(espDistChanged:)];
        self.espDistVal = dv;

        UILabel *amL = [[UILabel alloc] initWithFrame:CGRectMake(12, 10, cw-24, 15)];
        amL.text = @"Kiểu Aim"; amL.textColor = THEME_MUTED;
        amL.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold];
        [self.aimView addSubview:amL];

        self.aimModeSegment = [[UISegmentedControl alloc] initWithItems:@[@"Tắt", @"Aim Vector", @"Silent Aim"]];
        self.aimModeSegment.frame = CGRectMake(10, 28, cw-20, 30);
        self.aimModeSegment.selectedSegmentIndex = 0;
        self.aimModeSegment.backgroundColor = THEME_CARD;
        self.aimModeSegment.selectedSegmentTintColor = THEME_ACCENT2;
        [self.aimModeSegment setTitleTextAttributes:@{NSForegroundColorAttributeName:THEME_MUTED, NSFontAttributeName:[UIFont boldSystemFontOfSize:11]} forState:UIControlStateNormal];
        [self.aimModeSegment setTitleTextAttributes:@{NSForegroundColorAttributeName:[UIColor whiteColor], NSFontAttributeName:[UIFont boldSystemFontOfSize:11]} forState:UIControlStateSelected];
        [self.aimModeSegment addTarget:self action:@selector(aimModeChanged:) forControlEvents:UIControlEventValueChanged];
        [self.aimView addSubview:self.aimModeSegment];

        UILabel *abL = [[UILabel alloc] initWithFrame:CGRectMake(12, 66, cw-24, 15)];
        abL.text = @"Chế Độ Ghim"; abL.textColor = THEME_MUTED;
        abL.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightBold];
        [self.aimView addSubview:abL];

        self.aimBoneSegment = [[UISegmentedControl alloc] initWithItems:@[@"Đầu", @"Cổ"]];
        self.aimBoneSegment.frame = CGRectMake(10, 84, cw-20, 28);
        self.aimBoneSegment.selectedSegmentIndex = 0;
        self.aimBoneSegment.backgroundColor = THEME_CARD;
        self.aimBoneSegment.selectedSegmentTintColor = THEME_ACCENT;
        [self.aimBoneSegment setTitleTextAttributes:@{NSForegroundColorAttributeName:THEME_MUTED, NSFontAttributeName:[UIFont boldSystemFontOfSize:11]} forState:UIControlStateNormal];
        [self.aimBoneSegment setTitleTextAttributes:@{NSForegroundColorAttributeName:[UIColor colorWithWhite:0.06 alpha:1.0], NSFontAttributeName:[UIFont boldSystemFontOfSize:11]} forState:UIControlStateSelected];
        [self.aimBoneSegment addTarget:self action:@selector(aimBoneChanged:) forControlEvents:UIControlEventValueChanged];
        [self.aimView addSubview:self.aimBoneSegment];

        self.straightBulletBtn = [self chk:self.aimView x:10 y:122 w:cw-20 t:@"Đạn Thẳng" a:@selector(onStraightBulletTapped)];
        self.skipKnockedBtn    = [self chk:self.aimView x:10 y:162 w:colW  t:@"Bỏ Qua Gục" a:@selector(onSkipKnockedTapped)];
        self.wallCheckBtn      = [self chk:self.aimView x:10+colW+8 y:162 w:colW t:@"Check Tường" a:@selector(onWallCheckTapped)];

        UILabel *fv = nil, *hv = nil;
        self.fovSlider    = [self sliderCard:self.aimView x:10 y:204 w:cw-20 title:@"Vòng FOV" min:30 max:500 val:g_fov fmt:@"%.0f" valLabel:&fv a:@selector(fovChanged:)];
        self.fovVal = fv;
        self.hsRateSlider = [self sliderCard:self.aimView x:10 y:274 w:cw-20 title:@"Tỉ Lệ Headshot" min:0 max:100 val:g_silentHSRate fmt:@"%.0f%%" valLabel:&hv a:@selector(hsRateChanged:)];
        self.hsRateVal = hv;

        self.resetGuestBtn = [self chk:self.aimView x:10 y:346 w:cw-20 t:@"Xóa Acc Khách" a:@selector(onResetGuestTapped)];

        self.speedfireBtn = [self chk:self.miscView x:10 y:12 w:cw-20 t:@"Tốc Độ Bắn" a:@selector(onSpeedfireTapped)];
        UILabel *sfv = nil;
        self.speedfireSlider = [self sliderCard:self.miscView x:10 y:52 w:cw-20 title:@"Mức Tốc Độ Bắn" min:1.0 max:1.6 val:g_speedfireLevel fmt:@"%.2fx" valLabel:&sfv a:@selector(speedfireChanged:)];
        self.speedfireLbl = sfv;

        self.speedBtn = [self chk:self.miscView x:10 y:124 w:cw-20 t:@"Chạy Nhanh" a:@selector(onSpeedTapped)];
        UILabel *spv = nil;
        self.speedSlider = [self sliderCard:self.miscView x:10 y:164 w:cw-20 title:@"Mức Tốc Độ Chạy" min:1.0 max:1.5 val:g_speedLevel fmt:@"%.2fx" valLabel:&spv a:@selector(speedChanged:)];
        self.speedLbl = spv;

        self.noReloadBtn = [self chk:self.miscView x:10 y:236 w:colW t:@"Nạp Đạn Nhanh" a:@selector(onNoReloadTapped)];
        self.noRecoilBtn = [self chk:self.miscView x:10+colW+8 y:236 w:colW t:@"Không Giật" a:@selector(onNoRecoilTapped)];

        [self selectSideTab:0];
        [self setCheck:self.checkESP on:NO];
        [self setCheck:self.espBoxBtn on:NO];
        [self setCheck:self.espLineBtn on:NO];
        [self setCheck:self.espNameBtn on:NO];
        [self setCheck:self.espDistBtn on:NO];
        [self setCheck:self.espHpBtn on:NO];
        [self setCheck:self.espCountBtn on:NO];
        [self setCheck:self.espBotBtn on:g_bot];
        [self setCheck:self.straightBulletBtn on:NO];
        [self setCheck:self.skipKnockedBtn on:g_skipKnocked];
        [self setCheck:self.wallCheckBtn on:g_wallCheck];
        [self setCheck:self.resetGuestBtn on:g_resetGuest];
        [self setCheck:self.speedfireBtn on:g_speedfire];
        [self setCheck:self.speedBtn on:g_speed];
        [self setCheck:self.noReloadBtn on:g_noReload];
        [self setCheck:self.noRecoilBtn on:g_noRecoil];

        self.menuView.hidden = YES;

        self.floatingBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        self.floatingBtn.frame = CGRectMake(sw-64, 100, 50, 50);
        self.floatingBtn.backgroundColor = [UIColor blackColor];
        self.floatingBtn.layer.cornerRadius = 25;
        self.floatingBtn.layer.borderWidth = 1.2;
        self.floatingBtn.layer.borderColor = THEME_LOGO_BORDER.CGColor;
        self.floatingBtn.clipsToBounds = YES;
        [self.floatingBtn setImage:MizzeLogoImage() forState:UIControlStateNormal];
        self.floatingBtn.imageView.contentMode = UIViewContentModeScaleAspectFill;
        [self.floatingBtn addTarget:self action:@selector(openMenu) forControlEvents:UIControlEventTouchUpInside];
        self.floatingBtn.hidden = NO;
        [self.rootViewController.view addSubview:self.floatingBtn];
        [self.floatingBtn addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleFloatPan:)]];
    }
    return self;
}

- (void)selectSideTab:(NSInteger)idx {
    self.espView.hidden  = (idx != 0);
    self.aimView.hidden  = (idx != 1);
    self.miscView.hidden = (idx != 2);
    for (UIButton *b in self.sideTabs) {
        BOOL sel = (b.tag == idx);
        b.backgroundColor = sel ? THEME_ACCENT2 : [UIColor clearColor];
        [b setTitleColor:(sel ? [UIColor whiteColor] : THEME_MUTED) forState:UIControlStateNormal];
    }
}

- (void)sideTabTapped:(UIButton *)b { [self selectSideTab:b.tag]; }

- (UIButton *)chk:(UIView *)p x:(CGFloat)x y:(CGFloat)y w:(CGFloat)w t:(NSString *)t a:(SEL)a {
    UIButton *row = [UIButton buttonWithType:UIButtonTypeCustom];
    row.frame = CGRectMake(x, y, w, 34);
    row.backgroundColor = THEME_CARD;
    row.layer.cornerRadius = 9;
    row.layer.borderWidth = 1.0;
    row.layer.borderColor = THEME_BORDER.CGColor;
    [row addTarget:self action:a forControlEvents:UIControlEventTouchUpInside];
    [p addSubview:row];

    UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(9, 0, w-46, 34)];
    l.text = t;
    l.textColor = THEME_TEXT;
    l.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    l.userInteractionEnabled = NO;
    l.adjustsFontSizeToFitWidth = YES;
    [row addSubview:l];

    UIView *pill = [[UIView alloc] initWithFrame:CGRectMake(w-35, 9, 27, 16)];
    pill.tag = 101;
    pill.backgroundColor = THEME_FRAME;
    pill.layer.cornerRadius = 8;
    pill.userInteractionEnabled = NO;
    [row addSubview:pill];

    UIView *knob = [[UIView alloc] initWithFrame:CGRectMake(2, 2, 12, 12)];
    knob.tag = 102;
    knob.backgroundColor = THEME_MUTED;
    knob.layer.cornerRadius = 6;
    knob.userInteractionEnabled = NO;
    [pill addSubview:knob];

    return row;
}

- (UISlider *)sliderCard:(UIView *)p x:(CGFloat)x y:(CGFloat)y w:(CGFloat)w title:(NSString *)title min:(float)mn max:(float)mx val:(float)v fmt:(NSString *)fmt valLabel:(UILabel **)outLbl a:(SEL)a {
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(x, y, w, 62)];
    card.backgroundColor = THEME_CARD;
    card.layer.cornerRadius = 10;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = THEME_BORDER.CGColor;
    [p addSubview:card];

    UILabel *tl = [[UILabel alloc] initWithFrame:CGRectMake(10, 5, w-76, 16)];
    tl.text = title;
    tl.textColor = THEME_TEXT;
    tl.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
    [card addSubview:tl];

    UILabel *vl = [[UILabel alloc] initWithFrame:CGRectMake(w-66, 5, 56, 16)];
    vl.text = [NSString stringWithFormat:fmt, v];
    vl.textColor = THEME_ACCENT;
    vl.font = [UIFont boldSystemFontOfSize:11];
    vl.textAlignment = NSTextAlignmentRight;
    [card addSubview:vl];
    if (outLbl) *outLbl = vl;

    UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(10, 25, w-20, 28)];
    s.minimumValue = mn;
    s.maximumValue = mx;
    s.value = v;
    s.minimumTrackTintColor = THEME_ACCENT;
    s.maximumTrackTintColor = THEME_FRAME;
    s.thumbTintColor = [UIColor whiteColor];
    [s addTarget:self action:a forControlEvents:UIControlEventValueChanged];
    [card addSubview:s];
    return s;
}

- (void)setCheck:(UIButton *)b on:(BOOL)o {
    b.layer.borderColor = (o ? THEME_ACCENT : THEME_BORDER).CGColor;
    UIView *pill = [b viewWithTag:101];
    UIView *knob = [pill viewWithTag:102];
    if (pill && knob) {
        pill.backgroundColor = o ? THEME_ACCENT2 : THEME_FRAME;
        knob.backgroundColor = o ? [UIColor whiteColor] : THEME_MUTED;
        knob.frame = o ? CGRectMake(13, 2, 12, 12) : CGRectMake(2, 2, 12, 12);
    }
}

- (void)aimModeChanged:(UISegmentedControl *)s {
    NSInteger idx = s.selectedSegmentIndex;
    g_silentAim = (idx == 2);
    if (idx == 1) {
        NSInteger bone = self.aimBoneSegment.selectedSegmentIndex;
        g_aimHead = (bone == 0);
        g_aimNeck = (bone == 1);
    } else {
        g_aimHead = NO;
        g_aimNeck = NO;
    }
    if (g_silentAim) StartSilentAimThread();
}

- (void)aimBoneChanged:(UISegmentedControl *)s {
    NSInteger bone = s.selectedSegmentIndex;
    g_aimBodyPart = (bone == 0) ? AimBodyPartHead : AimBodyPartNeck;
    if (self.aimModeSegment.selectedSegmentIndex == 1) {
        g_aimHead = (bone == 0);
        g_aimNeck = (bone == 1);
    }
}

- (void)fovChanged:(UISlider *)s       { g_fov = s.value; self.fovVal.text = [NSString stringWithFormat:@"%.0f", g_fov]; }
- (void)hsRateChanged:(UISlider *)s    { g_silentHSRate = s.value; self.hsRateVal.text = [NSString stringWithFormat:@"%.0f%%", g_silentHSRate]; }
- (void)espDistChanged:(UISlider *)s   { g_maxDist = s.value; self.espDistVal.text = [NSString stringWithFormat:@"%.0fm", g_maxDist]; }
- (void)speedfireChanged:(UISlider *)s { g_speedfireLevel = s.value; self.speedfireLbl.text = [NSString stringWithFormat:@"%.2fx", g_speedfireLevel]; }
- (void)speedChanged:(UISlider *)s     { g_speedLevel = s.value; self.speedLbl.text = [NSString stringWithFormat:@"%.2fx", g_speedLevel]; }

- (BOOL)pointInside:(CGPoint)pt withEvent:(UIEvent *)e {
    if (!self.menuView.hidden) {
        CGPoint p = [self convertPoint:pt toView:self.menuView];
        if ([self.menuView pointInside:p withEvent:e]) return YES;
    }
    if (!self.floatingBtn.hidden) {
        CGPoint p = [self convertPoint:pt toView:self.floatingBtn];
        if ([self.floatingBtn pointInside:p withEvent:e]) return YES;
    }
    return NO;
}

- (void)onESPTapped        { g_master = !g_master;              [self setCheck:self.checkESP on:g_master]; }
- (void)onEspBoxTapped     { g_box    = !g_box;                 [self setCheck:self.espBoxBtn on:g_box]; }
- (void)onEspLineTapped    { g_line   = !g_line;                [self setCheck:self.espLineBtn on:g_line]; }
- (void)onEspNameTapped    { g_name   = !g_name;                [self setCheck:self.espNameBtn on:g_name]; }
- (void)onEspDistTapped    { g_dist   = !g_dist;                [self setCheck:self.espDistBtn on:g_dist]; }
- (void)onEspHpTapped      { g_hp     = !g_hp;                  [self setCheck:self.espHpBtn on:g_hp]; }
- (void)onEspCountTapped   { g_count  = !g_count;               [self setCheck:self.espCountBtn on:g_count]; }
- (void)onEspBotTapped     { g_bot    = !g_bot;                 [self setCheck:self.espBotBtn on:g_bot]; }

- (void)onStraightBulletTapped {
    g_straightBullet = !g_straightBullet;
    [self setCheck:self.straightBulletBtn on:g_straightBullet];
    if (g_straightBullet) StartSilentAimThread();
}
- (void)onSkipKnockedTapped { g_skipKnocked = !g_skipKnocked;   [self setCheck:self.skipKnockedBtn on:g_skipKnocked]; }
- (void)onWallCheckTapped   { g_wallCheck = !g_wallCheck;       [self setCheck:self.wallCheckBtn on:g_wallCheck]; }

- (void)onResetGuestTapped {
    g_resetGuest = !g_resetGuest;
    [self setCheck:self.resetGuestBtn on:g_resetGuest];
    if (g_resetGuest) {
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            ResetGuestAccount();
        });
    }
}

- (void)onSpeedfireTapped { g_speedfire = !g_speedfire; [self setCheck:self.speedfireBtn on:g_speedfire]; }
- (void)onSpeedTapped     { g_speed = !g_speed;         [self setCheck:self.speedBtn on:g_speed]; }
- (void)onNoReloadTapped  { g_noReload = !g_noReload;   [self setCheck:self.noReloadBtn on:g_noReload]; }
- (void)onNoRecoilTapped  { g_noRecoil = !g_noRecoil;   [self setCheck:self.noRecoilBtn on:g_noRecoil]; }

- (void)closeMenu { self.menuView.hidden = YES; self.floatingBtn.hidden = NO; }
- (void)openMenu  { self.menuView.hidden = NO;  self.floatingBtn.hidden = YES; }

- (void)handlePan:(UIPanGestureRecognizer *)s {
    CGPoint t = [s translationInView:self.rootViewController.view];
    self.menuView.center = CGPointMake(self.menuView.center.x + t.x, self.menuView.center.y + t.y);
    [s setTranslation:CGPointZero inView:self.rootViewController.view];
}
- (void)handleFloatPan:(UIPanGestureRecognizer *)s {
    CGPoint t = [s translationInView:self.rootViewController.view];
    self.floatingBtn.center = CGPointMake(self.floatingBtn.center.x + t.x, self.floatingBtn.center.y + t.y);
    [s setTranslation:CGPointZero inView:self.rootViewController.view];
}

- (void)tickESP {
    BOOL showFov = (g_silentAim || g_aimHead || g_aimNeck);
    if (!g_inMatch || !g_localAlive || (!g_master && !showFov) || g_recoveryFrames > 0) {
        self.espLayer.hidden = YES;
        return;
    }
    self.espLayer.hidden = NO;
    os_unfair_lock_lock(&g_lock);
    NSDictionary *snap = g_master && g_targets ? [g_targets copy] : nil;
    os_unfair_lock_unlock(&g_lock);

    NSUInteger count = 0;
    for (ESPTarget *t in snap.allValues) {
        if (!t.isGhost && t.hasValidPos) count++;
    }
    self.espLayer.targets = snap;
    self.espLayer.countText = (g_master && g_count) ? [NSString stringWithFormat:@"Địch : %lu", (unsigned long)count] : @"";
    self.espLayer.showLine = g_master && g_line;
    self.espLayer.showBox = g_master && g_box;
    self.espLayer.showName = g_master && g_name;
    self.espLayer.showDist = g_master && g_dist;
    self.espLayer.showHp = g_master && g_hp;
    self.espLayer.showAimFov = showFov;
    [self.espLayer setNeedsDisplay];
}
@end
