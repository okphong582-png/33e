#include "mahoa.h"
#import "MizzeStreamer.h"
#import "ModMenuViewController.h"
#import "../esp/drawing_view/esp.h"
#import "../esp/drawing_view/ESPStyle.h"
#import <objc/runtime.h>
#import "UIView+SecureView.h"
#import "MizzeTheme.h"
#import "MizzeLogo.h"
#include "MizzeBrandGuard.h"
#include "MizzeMenuLayout.h"
#import "MizzeMenuPrefs.h"
#include <cmath>
#include "../esp/Core/PlayerModes.h"
#include "../esp/Core/Cosmetics.h"
#include <algorithm>

// Keep preference/event routing intact; render a compact silver switch.
@interface MizzeCheckBox : UIButton
@property(nonatomic,assign) BOOL on;
@property(nonatomic,strong) CAShapeLayer *trackLayer;
@property(nonatomic,strong) CAShapeLayer *thumbLayer;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end
@implementation MizzeCheckBox
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.trackLayer=[CAShapeLayer layer];self.thumbLayer=[CAShapeLayer layer];
        [self.layer addSublayer:self.trackLayer];[self.layer addSublayer:self.thumbLayer];
        self.accessibilityTraits=UIAccessibilityTraitButton;
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    const CGFloat x=(self.bounds.size.width-36)*.5,y=(self.bounds.size.height-20)*.5;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.trackLayer.path=[UIBezierPath bezierPathWithRoundedRect:CGRectMake(x,y,38,22) cornerRadius:11].CGPath;
    self.trackLayer.fillColor=(self.on ? [MizzeMint() colorWithAlphaComponent:.82] : [UIColor colorWithWhite:1 alpha:.15]).CGColor;
    self.trackLayer.strokeColor=(self.on ? [MizzeMint() colorWithAlphaComponent:.95] : [UIColor colorWithWhite:1 alpha:.24]).CGColor;
    self.trackLayer.lineWidth=.75;
    self.thumbLayer.path=[UIBezierPath bezierPathWithOvalInRect:CGRectMake(x+(self.on?19:3),y+3,16,16)].CGPath;
    self.thumbLayer.fillColor=(self.on ? [UIColor colorWithWhite:.99 alpha:1] : [UIColor colorWithWhite:.86 alpha:.92]).CGColor;
    self.thumbLayer.shadowColor=UIColor.blackColor.CGColor;self.thumbLayer.shadowOpacity=.28;self.thumbLayer.shadowRadius=2;self.thumbLayer.shadowOffset=CGSizeMake(0,1);
    [CATransaction commit];
}
- (void)setOn:(BOOL)on {
    _on=on;self.selected=on;[self setNeedsLayout];
    self.accessibilityValue=on ? NSSENCRYPT("Bật") : NSSENCRYPT("Tắt");
    self.accessibilityTraits=UIAccessibilityTraitButton | (on ? UIAccessibilityTraitSelected : 0);
}
- (void)setOn:(BOOL)on animated:(BOOL)animated {
    CGPathRef oldPath=self.thumbLayer.presentationLayer ? ((CAShapeLayer *)self.thumbLayer.presentationLayer).path : self.thumbLayer.path;
    id previous=oldPath ? (__bridge id)oldPath : nil;
    self.on=on;[self layoutIfNeeded];
    if (animated && previous && !UIAccessibilityIsReduceMotionEnabled()) {
        CABasicAnimation *move=[CABasicAnimation animationWithKeyPath:NSSENCRYPT("path")];
        move.fromValue=previous;move.toValue=(__bridge id)self.thumbLayer.path;move.duration=.16;
        [self.thumbLayer addAnimation:move forKey:NSSENCRYPT("switch")];
    }
}
- (void)setHighlighted:(BOOL)highlighted { [super setHighlighted:highlighted];self.alpha=highlighted?.65:1; }
@end

@interface _0xDEADBEEE () <UIGestureRecognizerDelegate>
@property(nonatomic,strong) UIView *panel,*header,*sidebar,*headerDivider;
@property(nonatomic,strong) UIVisualEffectView *glass;
@property(nonatomic,strong) CAGradientLayer *sheen,*rimGradient;
@property(nonatomic,strong) CAShapeLayer *rimMask;
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) NSArray<UIButton *> *navButtons;
@property(nonatomic,strong) NSMutableArray<UIControl *> *controls;
@property(nonatomic,strong) UIControl *activeControl;
@property(nonatomic,assign) NSInteger page,pointer;
@property(nonatomic,assign) BOOL placedPanel,dragging,scrolling;
@property(nonatomic,assign) CGFloat builtWidth,scrollOrigin;
@property(nonatomic,assign) CGPoint began,panelOrigin;
@property(nonatomic,assign) NSInteger skinCategory,skinPage,skinFilter;
@property(nonatomic,strong) NSTimer *skinTimer;
@end
@implementation _0xDEADBEEE
- (UILabel *)label:(NSString *)text frame:(CGRect)frame size:(CGFloat)size {
    UILabel *v=[[UILabel alloc] initWithFrame:frame];v.text=text;v.textColor=MizzeText();
    v.font=MizzeFont(size,UIFontWeightMedium);v.adjustsFontSizeToFitWidth=YES;v.minimumScaleFactor=.75;return v;
}
- (void)viewDidLoad {
    [super viewDidLoad];MizzePrepareMenuPrefs();MizzePrepareCompactPrefs();
    self.view.backgroundColor=UIColor.clearColor;self.controls=[NSMutableArray array];self.page=1;self.pointer=-1;
    self.panel=[UIView new];self.panel.backgroundColor=UIColor.clearColor;
    self.panel.layer.cornerRadius=26;self.panel.layer.cornerCurve=kCACornerCurveContinuous;
    self.panel.layer.borderWidth=.5;self.panel.layer.borderColor=[UIColor colorWithWhite:1 alpha:.18].CGColor;
    self.panel.layer.shadowColor=[UIColor colorWithRed:.02 green:.06 blue:.14 alpha:1].CGColor;
    self.panel.layer.shadowOpacity=.42;self.panel.layer.shadowRadius=28;self.panel.layer.shadowOffset=CGSizeMake(0,12);
    [self.view addSubview:self.panel];
    self.glass=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
    self.glass.userInteractionEnabled=NO;self.glass.layer.cornerRadius=26;self.glass.layer.cornerCurve=kCACornerCurveContinuous;self.glass.clipsToBounds=YES;
    self.glass.backgroundColor=UIAccessibilityIsReduceTransparencyEnabled()?[UIColor colorWithWhite:.06 alpha:.96]:MizzeBackground();
    [self.panel addSubview:self.glass];
    self.sheen=[CAGradientLayer layer];
    self.sheen.colors=@[(id)[UIColor colorWithWhite:1 alpha:.16].CGColor,(id)[UIColor colorWithWhite:1 alpha:.03].CGColor,(id)[UIColor colorWithRed:.48 green:.84 blue:1 alpha:.08].CGColor];
    self.sheen.locations=@[@0,@.48,@1];self.sheen.startPoint=CGPointMake(0,0);self.sheen.endPoint=CGPointMake(1,1);
    [self.glass.contentView.layer addSublayer:self.sheen];
    self.rimGradient=[CAGradientLayer layer];
    self.rimGradient.colors=@[(id)[UIColor colorWithWhite:1 alpha:.48].CGColor,(id)[UIColor colorWithWhite:1 alpha:.08].CGColor,(id)[UIColor colorWithRed:.48 green:.84 blue:1 alpha:.28].CGColor];
    self.rimGradient.locations=@[@0,@.5,@1];self.rimGradient.startPoint=CGPointMake(0,0);self.rimGradient.endPoint=CGPointMake(1,1);
    self.rimMask=[CAShapeLayer layer];self.rimMask.fillColor=nil;self.rimMask.strokeColor=UIColor.whiteColor.CGColor;self.rimMask.lineWidth=1.2;
    self.rimGradient.mask=self.rimMask;[self.glass.contentView.layer addSublayer:self.rimGradient];
    self.sidebar=[UIView new];self.sidebar.backgroundColor=[UIColor colorWithWhite:1 alpha:.075];
    self.sidebar.layer.cornerRadius=18;self.sidebar.layer.cornerCurve=kCACornerCurveContinuous;
    self.sidebar.layer.borderWidth=.5;self.sidebar.layer.borderColor=[UIColor colorWithWhite:1 alpha:.16].CGColor;[self.panel addSubview:self.sidebar];
    UIImageView *logo=[[UIImageView alloc] initWithImage:MizzeLogoImage()];logo.tag=13;
    logo.contentMode=UIViewContentModeScaleAspectFit;logo.layer.cornerRadius=16;logo.clipsToBounds=YES;
    logo.layer.borderWidth=.5;logo.layer.borderColor=[UIColor colorWithWhite:1 alpha:.24].CGColor;[self.sidebar addSubview:logo];
    self.header=[UIView new];[self.panel addSubview:self.header];
    UILabel *title=[self label:MIZZE_INLINE_NS("MIZZE MK29") frame:CGRectZero size:12];title.tag=10;title.font=MizzeFont(12,UIFontWeightBold);[self.header addSubview:title];
    UIButton *close=[UIButton buttonWithType:UIButtonTypeSystem];close.tag=12;close.tintColor=MizzeText();
    close.backgroundColor=[UIColor colorWithWhite:1 alpha:.10];close.layer.cornerRadius=15;close.layer.borderWidth=.5;close.layer.borderColor=[UIColor colorWithWhite:1 alpha:.20].CGColor;
    close.accessibilityLabel=NSSENCRYPT("Thu gọn menu");[close setImage:[UIImage systemImageNamed:NSSENCRYPT("minus")] forState:UIControlStateNormal];
    [close addTarget:self action:@selector(m5624c3957a) forControlEvents:UIControlEventTouchUpInside];[self.header addSubview:close];
    self.headerDivider=[UIView new];self.headerDivider.backgroundColor=[UIColor colorWithWhite:1 alpha:.12];self.headerDivider.userInteractionEnabled=NO;[self.header addSubview:self.headerDivider];
    UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(m8aeab0b344:)];pan.delegate=self;[self.header addGestureRecognizer:pan];
    NSMutableArray *nav=[NSMutableArray array];NSArray *names=@[MIZZE_INLINE_NS("ESP"),MIZZE_INLINE_NS("AIM"),MIZZE_INLINE_NS("LIVE"),MIZZE_INLINE_NS("SKIN")],*icons=@[NSSENCRYPT("person.crop.rectangle"),NSSENCRYPT("scope"),NSSENCRYPT("video.slash"),MIZZE_INLINE_NS("tshirt")];
    for(NSUInteger i=0;i<names.count;++i){
        UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.tag=i==0?201:i==1?200:200+i;b.accessibilityLabel=names[i];
        b.layer.cornerRadius=13;b.layer.cornerCurve=kCACornerCurveContinuous;
        UIImageView *icon=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:icons[i]]];icon.tag=21;icon.contentMode=UIViewContentModeScaleAspectFit;
        UILabel *name=[self label:names[i] frame:CGRectZero size:8];name.tag=22;name.textAlignment=NSTextAlignmentCenter;
        [b addSubview:icon];[b addSubview:name];[b addTarget:self action:@selector(m3bad1a8bd4:) forControlEvents:UIControlEventTouchUpInside];
        [self.sidebar addSubview:b];[nav addObject:b];
    }
    self.navButtons=nav;self.scroll=[UIScrollView new];self.scroll.bounces=NO;self.scroll.showsVerticalScrollIndicator=NO;[self.panel addSubview:self.scroll];
    __weak _0xDEADBEEE *weakSelf=self;
    self.skinTimer=[NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer){
        _0xDEADBEEE *owner=weakSelf;if(!owner){[timer invalidate];return;}
        (void)MizzeBrandGuard::VerifyHUDUI(((UILabel *)[owner.header viewWithTag:10]).text,((UIImageView *)[owner.sidebar viewWithTag:13]).image);
        if(owner.page==3&&owner.pointer==-1&&owner.view.window)[owner mda0fe92965];
    }];
}
- (void)willMoveToParentViewController:(UIViewController *)parent {
    [super willMoveToParentViewController:parent];
    if (!parent) { [self.skinTimer invalidate]; self.skinTimer = nil; }
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];CGRect area=UIEdgeInsetsInsetRect(self.view.bounds,self.view.safeAreaInsets);
    const auto m=MizzeMenuLayout::Measure(area.size.width,area.size.height);CGRect f=self.panel.frame;f.size=CGSizeMake(m.width,m.height);
    if(!self.placedPanel){f.origin=CGPointMake(CGRectGetMidX(area)-m.width*.5,CGRectGetMidY(area)-m.height*.5);self.placedPanel=YES;}
    f.origin.x=MAX(area.origin.x+8,MIN(f.origin.x,CGRectGetMaxX(area)-m.width-8));
    f.origin.y=MAX(area.origin.y+8,MIN(f.origin.y,CGRectGetMaxY(area)-m.height-8));self.panel.frame=f;
    self.panel.layer.shadowPath=[UIBezierPath bezierPathWithRoundedRect:self.panel.bounds cornerRadius:26].CGPath;
    self.glass.frame=self.panel.bounds;self.sheen.frame=self.glass.bounds;
    self.rimGradient.frame=self.glass.bounds;
    self.rimMask.path=[UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.glass.bounds,.6,.6) cornerRadius:25.4].CGPath;
    self.sidebar.frame=CGRectMake(6,6,m.sidebar-4,m.height-12);[self.sidebar viewWithTag:13].frame=CGRectMake(9,10,32,32);
    self.header.frame=CGRectMake(m.sidebar+12,0,m.contentWidth,m.header);
    [self.header viewWithTag:10].frame=CGRectMake(0,0,m.contentWidth-40,m.header);
    [self.header viewWithTag:12].frame=CGRectMake(m.contentWidth-32,8,30,30);
    self.headerDivider.frame=CGRectMake(0,m.header-1,m.contentWidth,.5);
    for(NSUInteger i=0;i<self.navButtons.count;++i){UIButton *b=self.navButtons[i];b.frame=CGRectMake(4,54+i*54,42,48);
        [b viewWithTag:21].frame=CGRectMake(12,7,18,18);[b viewWithTag:22].frame=CGRectMake(0,29,42,12);}
    self.scroll.frame=CGRectMake(m.sidebar+12,m.header+6,m.contentWidth,MAX(1,m.height-m.header-16));
    if(fabs(self.builtWidth-self.scroll.bounds.size.width)>.5)[self mda0fe92965];
}
- (void)m5624c3957a {if(self.onCloseBlock)self.onCloseBlock();}
- (void)m3bad1a8bd4:(UIButton *)sender {self.page=sender.tag-200;if(self.page==3)CosmeticsOpen();self.scroll.contentOffset=CGPointZero;[self mda0fe92965];}
- (void)skinAction:(UIButton *)button {
    NSArray *a=objc_getAssociatedObject(button,"skinAction");NSInteger action=[a[0] integerValue],value=[a[1] integerValue];
    if(action==0){self.skinCategory=value;self.skinPage=0;self.skinFilter=0;}
    if(action==1){CosmeticsSelect((unsigned)self.skinCategory,(unsigned)value);}
    if(action==2){self.skinPage=MAX(0,self.skinPage+value);}
    if(action==3){CosmeticsRestore((unsigned)self.skinCategory);}
    if(action==4){CosmeticsReload();self.skinPage=0;}
    if(action==5){self.skinFilter=value;self.skinPage=0;}
    [self mda0fe92965];
}
- (UIButton *)skinButton:(NSString *)title action:(NSInteger)action value:(NSInteger)value frame:(CGRect)frame active:(BOOL)active {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.frame=frame;b.layer.cornerRadius=11;b.layer.cornerCurve=kCACornerCurveContinuous;
    b.backgroundColor=active?[MizzeMint() colorWithAlphaComponent:.24]:MizzeRaised();
    b.layer.borderWidth=.5;b.layer.borderColor=(active?[MizzeMint() colorWithAlphaComponent:.50]:[UIColor colorWithWhite:1 alpha:.16]).CGColor;
    [b setTitle:title forState:UIControlStateNormal];[b setTitleColor:active?MizzeText():MizzeText() forState:UIControlStateNormal];
    b.titleLabel.font=MizzeFont(11,UIFontWeightMedium);b.titleLabel.adjustsFontSizeToFitWidth=YES;b.titleLabel.minimumScaleFactor=.7;
    objc_setAssociatedObject(b,"skinAction",@[@(action),@(value)],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [b addTarget:self action:@selector(skinAction:) forControlEvents:UIControlEventTouchUpInside];[self.controls addObject:b];[self.scroll addSubview:b];return b;
}
- (NSString *)skinSlot:(unsigned)slot {
    switch(slot){case 1:case 14:return @"Mũ";case 2:case 6:case 13:return @"Phụ kiện";case 3:return @"Áo";case 4:return @"Quần";case 5:return @"Giày";case 7:case 8:return @"Mặt nạ";case 11:return @"Tóc";case 12:return @"Bộ";default:return @"Đồ";}
}
- (CGFloat)skinPanel:(CGFloat)y {
    const auto snap=CosmeticsRead();CGFloat width=[self contentWidth],gap=5,cell=(width-gap*2)/3;
    NSArray *tabs=@[@"SÚNG",@"NẮM ĐẤM",@"TRANG PHỤC"];
    for(NSInteger i=0;i<3;i++)[self skinButton:tabs[i] action:0 value:i frame:CGRectMake(i*(cell+gap),y,cell,34) active:self.skinCategory==i];y+=40;
    UILabel *status=[self label:snap.detail.empty()?@"Mở game và chờ tải danh mục":[NSString stringWithUTF8String:snap.detail.c_str()] frame:CGRectMake(2,y,width-4,42) size:10];status.numberOfLines=2;[self.scroll addSubview:status];y+=45;
    [self skinButton:@"Khôi phục mục này" action:3 value:0 frame:CGRectMake(0,y,(width-gap)/2,32) active:NO];
    [self skinButton:@"Đọc lại danh mục" action:4 value:0 frame:CGRectMake((width+gap)/2,y,(width-gap)/2,32) active:NO];y+=38;
    std::vector<unsigned> filters;std::vector<CosRow> rows;
    for(const auto&r:snap.rows)if(r.category==self.skinCategory){unsigned f=self.skinCategory==0?r.weapon:self.skinCategory==2?r.slot:0;if(f&&std::find(filters.begin(),filters.end(),f)==filters.end())filters.push_back(f);}
    std::sort(filters.begin(),filters.end());
    if(!filters.empty()){
        auto at=std::find(filters.begin(),filters.end(),(unsigned)self.skinFilter);if(at==filters.end()){self.skinFilter=filters[0];at=filters.begin();}
        unsigned index=(unsigned)(at-filters.begin());NSString *name=self.skinCategory==0?[NSString stringWithFormat:@"Loại súng %ld",(long)self.skinFilter]:[self skinSlot:(unsigned)self.skinFilter];
        if(self.skinCategory==0)for(const auto&n:snap.names)if(n.weapon==self.skinFilter){NSUInteger size=0;while(size<48&&n.text[size])++size;if(size)name=[NSString stringWithCharacters:n.text length:size];break;}
        [self skinButton:@"‹" action:5 value:filters[(index+filters.size()-1)%filters.size()] frame:CGRectMake(0,y,36,30) active:NO];
        UILabel *filter=[self label:name frame:CGRectMake(40,y,width-80,30) size:11];filter.textAlignment=NSTextAlignmentCenter;[self.scroll addSubview:filter];
        [self skinButton:@"›" action:5 value:filters[(index+1)%filters.size()] frame:CGRectMake(width-36,y,36,30) active:NO];y+=36;
    }
    for(const auto&r:snap.rows)if(r.category==self.skinCategory&&(self.skinCategory==1||r.weapon==self.skinFilter||(self.skinCategory==2&&r.slot==self.skinFilter)))rows.push_back(r);
    std::sort(rows.begin(),rows.end(),[](const CosRow&a,const CosRow&b){return a.id<b.id;});
    NSInteger pages=MAX(1,(rows.size()+11)/12);self.skinPage=MIN(self.skinPage,pages-1);NSUInteger start=self.skinPage*12;
    std::vector<unsigned> visibleIds;for(NSUInteger i=start;i<MIN(start+12,rows.size());i++)visibleIds.push_back(rows[i].id);CosmeticsNames(visibleIds);
    for(NSUInteger i=start;i<MIN(start+12,rows.size());i++){const auto&r=rows[i];
        NSString *name=self.skinCategory==0?[NSString stringWithFormat:@"Skin %u · Lv.%u",r.id,r.level]:self.skinCategory==1?[NSString stringWithFormat:@"Nắm đấm %u",r.id]:[NSString stringWithFormat:@"%@ · %u",[self skinSlot:r.slot],r.id];
        for(const auto&item:snap.itemNames)if(item.id==r.id){NSUInteger size=0;while(size<96&&item.text[size])++size;if(size)name=[NSString stringWithCharacters:item.text length:size];break;}
        [self skinButton:name action:1 value:r.id frame:CGRectMake(0,y,width,34) active:snap.selected[self.skinCategory]==r.id];y+=39;
    }
    [self skinButton:@"‹ Trang trước" action:2 value:-1 frame:CGRectMake(0,y,(width-gap)/2,32) active:NO];
    [self skinButton:@"Trang sau ›" action:2 value:1 frame:CGRectMake((width+gap)/2,y,(width-gap)/2,32) active:NO];y+=36;
    UILabel *count=[self label:[NSString stringWithFormat:@"%lu món · trang %ld/%ld",(unsigned long)rows.size(),(long)self.skinPage+1,(long)pages] frame:CGRectMake(2,y,width-4,22) size:10];[self.scroll addSubview:count];return y+26;
}
- (CGFloat)contentWidth {return MAX(1,self.scroll.bounds.size.width);}
- (CGFloat)toggle:(NSString *)title key:(NSString *)key fallback:(BOOL)fallback y:(CGFloat)y {
    CGFloat width=[self contentWidth];UIView *row=[[UIView alloc] initWithFrame:CGRectMake(0,y,width,42)];
    row.backgroundColor=MizzeRaised();row.layer.cornerRadius=13;row.layer.cornerCurve=kCACornerCurveContinuous;
    row.layer.borderColor=[UIColor colorWithWhite:1 alpha:.16].CGColor;row.layer.borderWidth=.5;
    UILabel *label=[self label:title frame:CGRectMake(12,0,width-66,42) size:12];[row addSubview:label];
    MizzeCheckBox *box=[[MizzeCheckBox alloc] initWithFrame:CGRectMake(width-52,-1,48,44)];box.accessibilityLabel=title;
    box.on=[key isEqualToString:NSSENCRYPT("StreamerMode")]?MizzeStreamerEnabled():[key isEqualToString:NSSENCRYPT("AimEnabled")]?MizzeAimEnabled():ESPPrefsBool(key,fallback);
    objc_setAssociatedObject(box,"key",key,OBJC_ASSOCIATION_COPY_NONATOMIC);
    [box addTarget:self action:@selector(m8a9f548bfa:) forControlEvents:UIControlEventTouchUpInside];
    UITapGestureRecognizer *tap=[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(m9298e98a40:)];tap.delegate=self;
    objc_setAssociatedObject(tap,"switch",box,OBJC_ASSOCIATION_RETAIN_NONATOMIC);[row addGestureRecognizer:tap];
    [row addSubview:box];[self.controls addObject:box];[self.scroll addSubview:row];return y+48;
}
- (CGFloat)toggleGrid:(NSArray *)rows y:(CGFloat)y {
    const CGFloat width=[self contentWidth],gap=6;const NSUInteger cols=width>=230?2:1;const CGFloat cell=(width-gap*(cols-1))/cols;
    for(NSUInteger i=0;i<rows.count;++i){NSArray *r=rows[i];[self toggle:r[0] key:r[1] fallback:[r[2] boolValue] y:y];
        MizzeCheckBox *box=(MizzeCheckBox *)self.controls.lastObject;box.superview.frame=CGRectMake((i%cols)*(cell+gap),y+(i/cols)*48,cell,42);
        box.frame=CGRectMake(cell-48,-1,48,44);box.superview.subviews.firstObject.frame=CGRectMake(10,0,MAX(10,cell-56),42);
    }return y+((rows.count+cols-1)/cols)*48;
}
- (void)m9298e98a40:(UITapGestureRecognizer *)tap {[(UIControl *)objc_getAssociatedObject(tap,"switch") sendActionsForControlEvents:UIControlEventTouchUpInside];}
- (void)m8a9f548bfa:(MizzeCheckBox *)box {
    [box setOn:!box.on animated:YES];NSString *key=objc_getAssociatedObject(box,"key");
    if([key isEqualToString:NSSENCRYPT("StreamerMode")]){MizzeStreamerSetEnabled(box.on);return;}
    if([key isEqualToString:NSSENCRYPT("AimEnabled")])MizzeSetAimEnabled(box.on);else ESPPrefsSetBool(key,box.on);
    ESPClearAimLock();ESPSyncFromPrefs();
}
- (void)m5372d20195:(UISegmentedControl *)seg {
    const BOOL enabled=MizzeAimEnabled();ESPPrefsSetFloat(NSSENCRYPT("AimType"),seg.selectedSegmentIndex);MizzeSetAimEnabled(enabled);
    ESPClearAimLock();ESPSyncFromPrefs();[self mda0fe92965];
}
- (NSString *)formatSliderTitle:(NSString *)title unit:(NSString *)unit value:(float)value {
    if ([unit isEqualToString:@" HP"] && roundf(value) <= 0) return [NSString stringWithFormat:NSSENCRYPT("%@   Tắt"), title];
    return [NSString stringWithFormat:NSSENCRYPT("%@   %.0f%@"), title, value, unit ?: @""];
}
- (CGFloat)slider:(NSString *)title key:(NSString *)key min:(float)minimum max:(float)maximum fallback:(float)value unit:(NSString *)unit y:(CGFloat)y {
    CGFloat width=[self contentWidth];
    UIView *card=[[UIView alloc] initWithFrame:CGRectMake(0,y,width,62)];
    card.backgroundColor=MizzeRaised();card.layer.cornerRadius=13;card.layer.cornerCurve=kCACornerCurveContinuous;
    card.layer.borderColor=[UIColor colorWithWhite:1 alpha:.14].CGColor;card.layer.borderWidth=.5;
    UILabel *label=[self label:@"" frame:CGRectMake(12,7,width-24,18) size:11];
    UISlider *slider=[[UISlider alloc] initWithFrame:CGRectMake(10,25,width-20,34)];slider.minimumValue=minimum;slider.maximumValue=maximum;
    slider.value=ESPPrefsFloat(key,value);slider.minimumTrackTintColor=MizzeMint();slider.maximumTrackTintColor=[UIColor colorWithWhite:1 alpha:.22];
    slider.thumbTintColor=UIColor.whiteColor;
    objc_setAssociatedObject(slider,"key",key,OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(slider,"title",title,OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(slider,"unit",unit ?: @"%",OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(slider,"label",label,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    label.text=[self formatSliderTitle:title unit:unit ?: @"%" value:slider.value];
    [card addSubview:label];[card addSubview:slider];
    [slider addTarget:self action:@selector(m618c89574f:) forControlEvents:UIControlEventValueChanged];
    [self.controls addObject:slider];[self.scroll addSubview:card];return y+68;
}
- (void)m618c89574f:(UISlider *)slider {
    NSString *key=objc_getAssociatedObject(slider,"key");ESPPrefsSetFloat(key,slider.value);ESPSyncFromPrefs();
    NSString *title=objc_getAssociatedObject(slider,"title");NSString *unit=objc_getAssociatedObject(slider,"unit");
    ((UILabel *)objc_getAssociatedObject(slider,"label")).text=[self formatSliderTitle:title unit:unit value:slider.value];
}
- (void)mda0fe92965 {
    CGFloat offset=self.scroll.contentOffset.y;for(UIView *v in self.scroll.subviews)[v removeFromSuperview];[self.controls removeAllObjects];self.builtWidth=[self contentWidth];
    ((UILabel *)[self.header viewWithTag:10]).text=self.page==3?MIZZE_INLINE_NS("MIZZE MK29  /  SKIN"):self.page==2?MIZZE_INLINE_NS("MIZZE MK29  /  STREAMER MODE"):self.page==1?MIZZE_INLINE_NS("MIZZE MK29  /  ESP"):MIZZE_INLINE_NS("MIZZE MK29  /  AIM");
    (void)MizzeBrandGuard::VerifyHUDUI(((UILabel *)[self.header viewWithTag:10]).text,((UIImageView *)[self.sidebar viewWithTag:13]).image);
    for(UIButton *b in self.navButtons){BOOL active=b.tag-200==self.page;
        b.backgroundColor=active?[MizzeMint() colorWithAlphaComponent:.20]:UIColor.clearColor;
        b.layer.borderWidth=active?.75:0;b.layer.borderColor=active?[MizzeMint() colorWithAlphaComponent:.45].CGColor:nil;
        [b viewWithTag:21].tintColor=active?MizzeMint():MizzeMuted();((UILabel *)[b viewWithTag:22]).textColor=active?MizzeText():MizzeMuted();}
    CGFloat y=2;
    if(self.page==3){y=[self skinPanel:y];
    }else if(self.page==2){
        y=[self toggle:NSSENCRYPT("Ẩn khi chụp / quay") key:NSSENCRYPT("StreamerMode") fallback:NO y:y];
        UILabel *help=[self label:NSSENCRYPT("Menu, ESP và nút nổi vẫn hiện trên máy; yêu cầu hệ thống ẩn khỏi ảnh, bản quay và livestream. Tùy iOS, hãy kiểm tra bản quay trước khi live.") frame:CGRectMake(4,y,[self contentWidth]-8,104) size:12];help.numberOfLines=0;help.textColor=MizzeMuted();[self.scroll addSubview:help];y+=110;
    }else if(self.page==1){
        y=[self toggle:NSSENCRYPT("Bật ESP") key:NSSENCRYPT("ESPEnabled") fallback:YES y:y];
        y=[self toggleGrid:@[@[NSSENCRYPT("Khung"),NSSENCRYPT("Box"),@YES],@[NSSENCRYPT("Xương"),NSSENCRYPT("Skeleton"),@YES],@[NSSENCRYPT("Line"),NSSENCRYPT("Line"),@YES],@[NSSENCRYPT("Tên"),NSSENCRYPT("Name"),@YES],
            @[NSSENCRYPT("Khoảng cách"),NSSENCRYPT("Dis"),@YES],@[NSSENCRYPT("Máu"),NSSENCRYPT("Health"),@YES],@[NSSENCRYPT("Đếm địch"),NSSENCRYPT("EnemyCount"),@YES],@[NSSENCRYPT("FOV"),NSSENCRYPT("ShowFov"),@YES]] y:y];
    }else{
        UISegmentedControl *mode=[[UISegmentedControl alloc] initWithItems:@[NSSENCRYPT("Đầu"),NSSENCRYPT("Cổ"),NSSENCRYPT("Silent")]];
        mode.frame=CGRectMake(0,y,[self contentWidth],38);
        mode.selectedSegmentIndex=(NSInteger)AimModePolicy::ReadType(ESPPrefsFloat(NSSENCRYPT("AimType"),0));
        mode.backgroundColor=[UIColor colorWithWhite:1 alpha:.08];
        mode.selectedSegmentTintColor=[MizzeMint() colorWithAlphaComponent:.28];
        mode.layer.cornerRadius=12;mode.layer.borderWidth=.5;mode.layer.borderColor=[UIColor colorWithWhite:1 alpha:.16].CGColor;
        [mode setTitleTextAttributes:@{NSFontAttributeName:MizzeFont(12,UIFontWeightSemibold),NSForegroundColorAttributeName:MizzeMuted()} forState:UIControlStateNormal];
        [mode setTitleTextAttributes:@{NSFontAttributeName:MizzeFont(12,UIFontWeightBold),NSForegroundColorAttributeName:MizzeText()} forState:UIControlStateSelected];
        [mode addTarget:self action:@selector(m5372d20195:) forControlEvents:UIControlEventValueChanged];
        [self.scroll addSubview:mode];[self.controls addObject:mode];y+=46;
        const BOOL silent=AimModePolicy::ReadType(ESPPrefsFloat(NSSENCRYPT("AimType"),0))==AimModePolicy::Type::Silent;
        y=[self toggle:(silent?NSSENCRYPT("Silent Aim"):NSSENCRYPT("Bật AIM")) key:NSSENCRYPT("AimEnabled") fallback:NO y:y];
        if(silent){
            y=[self slider:NSSENCRYPT("FOV") key:NSSENCRYPT("SilentFovSize") min:5 max:48 fallback:18 unit:@"%" y:y];
            y=[self slider:NSSENCRYPT("Tỷ lệ đầu") key:NSSENCRYPT("SilentHeadPercent") min:0 max:100 fallback:75 unit:@"%" y:y];
            y=[self slider:@"Máu vàng ≤" key:@"SilentYellowHP" min:0 max:500 fallback:0 unit:@" HP" y:y];
            y=[self slider:@"Máu đỏ ≤" key:@"SilentRedHP" min:0 max:500 fallback:0 unit:@" HP" y:y];
        }else{
            y=[self slider:NSSENCRYPT("FOV") key:NSSENCRYPT("FovSize") min:5 max:48 fallback:40 unit:@"%" y:y];
            y=[self slider:NSSENCRYPT("Tốc độ Aim") key:NSSENCRYPT("AimSpeed") min:30 max:360 fallback:180 unit:@"°/s" y:y];
        }
        y=[self toggle:NSSENCRYPT("Vòng FOV") key:NSSENCRYPT("ShowFov") fallback:YES y:y];
    }
    self.scroll.contentSize=CGSizeMake([self contentWidth],y+2);self.scroll.contentOffset=CGPointMake(0,MAX(0,MIN(offset,y+2-self.scroll.bounds.size.height)));
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    for(UIView *v=touch.view;v&&v!=gesture.view;v=v.superview)if([v isKindOfClass:UIControl.class])return NO;return YES;
}
- (void)m8aeab0b344:(UIPanGestureRecognizer *)pan {
    if(pan.state==UIGestureRecognizerStateBegan)self.panelOrigin=self.panel.frame.origin;CGPoint d=[pan translationInView:self.view];
    CGRect f=self.panel.frame;f.origin=CGPointMake(self.panelOrigin.x+d.x,self.panelOrigin.y+d.y);self.panel.frame=f;[self viewDidLayoutSubviews];
}
- (void)setSlider:(UISlider *)slider point:(CGPoint)point {
    CGPoint p=[slider convertPoint:point fromView:self.view];CGFloat r=MAX(0,MIN(1,(p.x-14)/MAX(1,slider.bounds.size.width-28)));
    slider.value=slider.minimumValue+r*(slider.maximumValue-slider.minimumValue);[self m618c89574f:slider];
}
- (void)fovSliderTouchUp:(UISlider *)slider {}

- (BOOL)_0xF010:(CGPoint)point phase:(NSInteger)phase pointerId:(NSInteger)pointerId {
    if (phase == UITouchPhaseBegan) {
        if (!CGRectContainsPoint(self.panel.frame, point)) return NO;
        if (self.pointer != -1) return YES;
        self.pointer = pointerId; self.began = point; self.panelOrigin = self.panel.frame.origin;
        self.scrollOrigin = self.scroll.contentOffset.y; self.scrolling = NO; self.activeControl = nil;
        CGPoint local = [self.panel convertPoint:point fromView:self.view];
        CGPoint headerPoint=[self.header convertPoint:point fromView:self.view];
        self.dragging=CGRectContainsPoint(self.header.bounds,headerPoint) && headerPoint.x<self.header.bounds.size.width-84;
        if (self.dragging) return YES;
        NSMutableArray *fixed = [NSMutableArray array];
        [fixed addObjectsFromArray:self.navButtons];
        UIView *closeBtn = [self.header viewWithTag:12];
        if ([closeBtn isKindOfClass:[UIControl class]]) [fixed addObject:closeBtn];
        UIView *hideBtn=[self.header viewWithTag:14];
        if ([hideBtn isKindOfClass:UIControl.class]) [fixed addObject:hideBtn];
        for (UIControl *c in fixed) if (CGRectContainsPoint(c.bounds, [c convertPoint:point fromView:self.view])) self.activeControl = c;
        if (CGRectContainsPoint(self.scroll.bounds, [self.scroll convertPoint:point fromView:self.view])) {
            for (UIControl *c in self.controls) {
                if (!c.enabled) continue;
                CGRect hit = c.bounds;
                if ([c isKindOfClass:MizzeCheckBox.class]) hit = [c convertRect:c.superview.bounds fromView:c.superview];
                if (CGRectContainsPoint(hit, [c convertPoint:point fromView:self.view])) { self.activeControl = c; break; }
            }
        }
        if ([self.activeControl isKindOfClass:UIButton.class]) ((UIButton *)self.activeControl).highlighted=YES;
        if ([self.activeControl isKindOfClass:UISlider.class]) [self setSlider:(UISlider *)self.activeControl point:point];
        return YES;
    }
    if (self.pointer != pointerId) return NO;
    CGFloat dx = point.x - self.began.x, dy = point.y - self.began.y;
    if (phase == UITouchPhaseMoved) {
        if (self.dragging) {
            CGRect f = self.panel.frame; f.origin = CGPointMake(self.panelOrigin.x + dx, self.panelOrigin.y + dy); self.panel.frame = f;
            [self viewDidLayoutSubviews];
        } else if ([self.activeControl isKindOfClass:UISlider.class]) {
            [self setSlider:(UISlider *)self.activeControl point:point];
        } else if (fabs(dy) > 7 || self.scrolling) {
            self.scrolling = YES;
            if ([self.activeControl isKindOfClass:UIButton.class]) ((UIButton *)self.activeControl).highlighted=NO;
            CGFloat maxY = MAX(0, self.scroll.contentSize.height - self.scroll.bounds.size.height);
            self.scroll.contentOffset = CGPointMake(0, MAX(0, MIN(maxY, self.scrollOrigin - dy)));
        }
        return YES;
    }
    if (phase == UITouchPhaseEnded || phase == UITouchPhaseCancelled) {
        UIControl *control = self.activeControl;
        BOOL activate = phase == UITouchPhaseEnded && !self.dragging && !self.scrolling && fabs(dx) < 24 && fabs(dy) < 24;
        self.pointer = -1; self.activeControl = nil;
        if (activate && !control.enabled) activate = NO;
        if ([control isKindOfClass:UIButton.class]) ((UIButton *)control).highlighted=NO;
        if (activate && [control isKindOfClass:UISegmentedControl.class]) {
            UISegmentedControl *seg = (UISegmentedControl *)control;
            CGPoint p = [seg convertPoint:point fromView:self.view];
            seg.selectedSegmentIndex = MAX(0, MIN(seg.numberOfSegments - 1, (NSInteger)(p.x / (seg.bounds.size.width / seg.numberOfSegments))));
            [seg sendActionsForControlEvents:UIControlEventValueChanged];
        } else if (activate && [control isKindOfClass:UIButton.class]) {
            [control sendActionsForControlEvents:UIControlEventTouchUpInside];
        } else if (activate && [control isKindOfClass:UITextField.class]) {
            [control becomeFirstResponder];
        }
        if ([control isKindOfClass:UISlider.class]) [self fovSliderTouchUp:(UISlider *)control];
        return YES;
    }
    return YES;
}
@end
