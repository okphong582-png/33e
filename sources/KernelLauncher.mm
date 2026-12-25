#import "MizzeMenuPrefs.h"
#include "mahoa.h"
#import "MizzeStreamer.h"
#import "MizzeIntegrity.h"
#import <UIKit/UIKit.h>
#import "MainApplication.h"
#import "MainApplicationDelegate.h"
#import "HUDHelper.h"
#import "MizzeLicense.h"
#include "MizzeLeaseAccess.h"
#include "MizzeStartPolicy.h"
#import "MizzeLogo.h"
#include "MizzeBrandGuard.h"
#import "../esp/drawing_view/ESPPrefs.h"
#include "../esp/Core/MizzeGameProfile.h"
static UIColor *StudioColor(CGFloat white){return [UIColor colorWithWhite:white alpha:1];}
static UIColor *MizzeWebBlue(){return [UIColor colorWithRed:.36 green:.72 blue:1 alpha:1];}
static UIFont *MizzeWebFont(CGFloat size,UIFontWeight weight){UIFont *font=[UIFont fontWithName:@"Tektur-Regular" size:size];return font?:[UIFont systemFontOfSize:size weight:weight];}
@interface MizzeWebCard:UIView
@property(nonatomic,assign) CGFloat glassRadius;
@property(nonatomic,strong) UIVisualEffectView *blurView;
@property(nonatomic,strong) CAGradientLayer *sheenLayer,*rimLayer;
@property(nonatomic,strong) CAShapeLayer *rimMask;
-(instancetype)initWithRadius:(CGFloat)radius;
@end
@implementation MizzeWebCard
-(instancetype)initWithRadius:(CGFloat)radius{
 if((self=[super initWithFrame:CGRectZero])){
  _glassRadius=radius;
  self.backgroundColor=UIColor.clearColor;
  self.layer.cornerRadius=radius;self.layer.cornerCurve=kCACornerCurveContinuous;
  self.layer.shadowColor=[UIColor colorWithRed:.02 green:.06 blue:.16 alpha:1].CGColor;
  self.layer.shadowOpacity=.40;self.layer.shadowRadius=24;self.layer.shadowOffset=CGSizeMake(0,12);
  _blurView=[[UIVisualEffectView alloc]initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
  _blurView.translatesAutoresizingMaskIntoConstraints=NO;_blurView.userInteractionEnabled=NO;
  _blurView.layer.cornerRadius=radius;_blurView.layer.cornerCurve=kCACornerCurveContinuous;_blurView.clipsToBounds=YES;
  _blurView.backgroundColor=UIAccessibilityIsReduceTransparencyEnabled()?[UIColor colorWithWhite:.07 alpha:.96]:[UIColor colorWithRed:.06 green:.09 blue:.16 alpha:.32];
  [self addSubview:_blurView];
  [NSLayoutConstraint activateConstraints:@[[_blurView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],[_blurView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],[_blurView.topAnchor constraintEqualToAnchor:self.topAnchor],[_blurView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]]];
  _sheenLayer=[CAGradientLayer layer];
  _sheenLayer.colors=@[(id)[UIColor colorWithWhite:1 alpha:.15].CGColor,(id)[UIColor colorWithWhite:1 alpha:.025].CGColor,(id)[UIColor colorWithRed:.38 green:.74 blue:1 alpha:.07].CGColor];
  _sheenLayer.locations=@[@0,@.48,@1];_sheenLayer.startPoint=CGPointMake(0,0);_sheenLayer.endPoint=CGPointMake(1,1);
  [_blurView.contentView.layer addSublayer:_sheenLayer];
  _rimLayer=[CAGradientLayer layer];
  _rimLayer.colors=@[(id)[UIColor colorWithWhite:1 alpha:.42].CGColor,(id)[UIColor colorWithWhite:1 alpha:.08].CGColor,(id)[UIColor colorWithRed:.38 green:.74 blue:1 alpha:.26].CGColor];
  _rimLayer.locations=@[@0,@.5,@1];_rimLayer.startPoint=CGPointMake(0,0);_rimLayer.endPoint=CGPointMake(1,1);
  _rimMask=[CAShapeLayer layer];_rimMask.fillColor=nil;_rimMask.strokeColor=UIColor.whiteColor.CGColor;_rimMask.lineWidth=1.1;
  _rimLayer.mask=_rimMask;[_blurView.contentView.layer addSublayer:_rimLayer];
 }
 return self;
}
-(instancetype)initWithFrame:(CGRect)frame{return [self initWithRadius:24];}
-(void)layoutSubviews{
 [super layoutSubviews];
 _sheenLayer.frame=_blurView.bounds;_rimLayer.frame=_blurView.bounds;
 _rimMask.path=[UIBezierPath bezierPathWithRoundedRect:CGRectInset(_blurView.bounds,.55,.55) cornerRadius:MAX(0,_glassRadius-.55)].CGPath;
}
@end

@interface me73325a944:UILabel @end
@implementation me73325a944
-(void)setText:(NSString *)text{[super setText:text];self.hidden=!text.length;}
@end
@interface LSApplicationWorkspace:NSObject
+(instancetype)defaultWorkspace;
-(BOOL)openApplicationWithBundleID:(NSString *)identifier;
@end
@interface mfb23142867:UIViewController<UITextFieldDelegate>
@property(nonatomic,strong) me73325a944 *status;
@property(nonatomic,strong) UITextField *key;
@property(nonatomic,strong) UIButton *start;
@property(nonatomic,strong) UIStackView *content;
@property(nonatomic,strong) UIScrollView *scroll;
@property(nonatomic,strong) UILabel *hero,*subtitle,*privacyDetail,*wordmarkLabel;
@property(nonatomic,strong) UIImageView *logoView;
@property(nonatomic,strong) UISwitch *privacySwitch;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic,strong) CAGradientLayer *gradient,*orbTop,*orbBottom;
@property(nonatomic,strong) UISegmentedControl *gamePicker;
@property(nonatomic,strong) UILabel *gameDetail;
@property(nonatomic,strong) UILabel *aimLog;
@property(nonatomic,strong) UISegmentedControl *aimPicker;
@property(nonatomic) BOOL displayedDashboard,checking,integrityNotice,launching;
@property(nonatomic,strong) NSTimer *launchTimer;
@property(nonatomic) unsigned long launchGeneration;
@end
@implementation MainApplication @end
@implementation mfb23142867
-(UIStatusBarStyle)preferredStatusBarStyle{return UIStatusBarStyleLightContent;}
-(UILabel *)label:(NSString *)text size:(CGFloat)size weight:(UIFontWeight)weight{
 UILabel *l=[UILabel new];l.text=text;l.font=MizzeWebFont(size,weight);l.textColor=StudioColor(.94);l.numberOfLines=0;return l;
}
-(UIButton *)button:(NSString *)title action:(SEL)action primary:(BOOL)primary{
 UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];[b setTitle:title forState:UIControlStateNormal];b.titleLabel.font=MizzeWebFont(15,UIFontWeightBold);
 [b setTitleColor:primary?[UIColor colorWithRed:.05 green:.08 blue:.14 alpha:1]:StudioColor(.92) forState:UIControlStateNormal];
 b.backgroundColor=primary?[UIColor colorWithRed:.88 green:.94 blue:1 alpha:.94]:[UIColor colorWithWhite:1 alpha:.08];
 b.layer.cornerRadius=15;b.layer.cornerCurve=kCACornerCurveContinuous;
 b.layer.borderWidth=primary?0:.75;b.layer.borderColor=primary?nil:[UIColor colorWithWhite:1 alpha:.22].CGColor;
 if(primary){b.layer.shadowColor=MizzeWebBlue().CGColor;b.layer.shadowOpacity=.28;b.layer.shadowRadius=14;b.layer.shadowOffset=CGSizeMake(0,6);}
 [b.heightAnchor constraintEqualToConstant:52].active=YES;[b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];return b;
}
-(void)viewDidLoad{
 [super viewDidLoad];MizzePrepareMenuPrefs();MizzePrepareCompactPrefs();self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;self.view.backgroundColor=[UIColor colorWithRed:.024 green:.034 blue:.062 alpha:1];
 self.gradient=[CAGradientLayer layer];self.gradient.colors=@[(id)[UIColor colorWithRed:.045 green:.075 blue:.14 alpha:1].CGColor,(id)[UIColor colorWithRed:.022 green:.030 blue:.055 alpha:1].CGColor,(id)[UIColor colorWithRed:.018 green:.024 blue:.042 alpha:1].CGColor];self.gradient.locations=@[@0,@.48,@1];self.gradient.startPoint=CGPointMake(0,0);self.gradient.endPoint=CGPointMake(1,.9);[self.view.layer insertSublayer:self.gradient atIndex:0];
 self.orbTop=[CAGradientLayer layer];self.orbTop.type=kCAGradientLayerRadial;
 self.orbTop.colors=@[(id)[UIColor colorWithRed:.20 green:.50 blue:.96 alpha:.30].CGColor,(id)[UIColor colorWithRed:.20 green:.50 blue:.96 alpha:0].CGColor];
 self.orbTop.startPoint=CGPointMake(.5,.5);self.orbTop.endPoint=CGPointMake(1,1);[self.view.layer insertSublayer:self.orbTop above:self.gradient];
 self.orbBottom=[CAGradientLayer layer];self.orbBottom.type=kCAGradientLayerRadial;
 self.orbBottom.colors=@[(id)[UIColor colorWithRed:.18 green:.72 blue:.92 alpha:.22].CGColor,(id)[UIColor colorWithRed:.18 green:.72 blue:.92 alpha:0].CGColor];
 self.orbBottom.startPoint=CGPointMake(.5,.5);self.orbBottom.endPoint=CGPointMake(1,1);[self.view.layer insertSublayer:self.orbBottom above:self.orbTop];
 self.scroll=[UIScrollView new];self.scroll.translatesAutoresizingMaskIntoConstraints=NO;self.scroll.alwaysBounceVertical=NO;self.scroll.keyboardDismissMode=UIScrollViewKeyboardDismissModeInteractive;self.scroll.showsVerticalScrollIndicator=NO;[self.view addSubview:self.scroll];
 UIStackView *outer=[UIStackView new];outer.axis=UILayoutConstraintAxisVertical;outer.spacing=18;outer.translatesAutoresizingMaskIntoConstraints=NO;[self.scroll addSubview:outer];
 UIStackView *header=[UIStackView new];header.spacing=12;header.alignment=UIStackViewAlignmentCenter;
 UIImageView *logo=[[UIImageView alloc]initWithImage:MizzeLogoImage()];self.logoView=logo;logo.contentMode=UIViewContentModeScaleAspectFit;logo.layer.cornerRadius=24;logo.clipsToBounds=YES;logo.layer.borderWidth=.75;logo.layer.borderColor=[UIColor colorWithWhite:1 alpha:.24].CGColor;[logo.widthAnchor constraintEqualToConstant:48].active=YES;[logo.heightAnchor constraintEqualToConstant:48].active=YES;[header addArrangedSubview:logo];
 NSString *wmText=MIZZE_INLINE_NS("MIZZE MK29");
 UILabel *wordmark=[self label:wmText size:17 weight:UIFontWeightHeavy];self.wordmarkLabel=wordmark;NSMutableAttributedString *brand=[[NSMutableAttributedString alloc]initWithString:wmText attributes:@{NSKernAttributeName:@.8,NSForegroundColorAttributeName:StudioColor(.96),NSFontAttributeName:MizzeWebFont(17,UIFontWeightHeavy)}];if(wmText.length>=10)[brand addAttribute:NSForegroundColorAttributeName value:MizzeWebBlue() range:NSMakeRange(6,4)];wordmark.attributedText=brand;[header addArrangedSubview:wordmark];UIView *spacer=[UIView new];[header addArrangedSubview:spacer];[wordmark setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
 [outer addArrangedSubview:header];[outer setCustomSpacing:20 afterView:header];
 UIStackView *intro=[UIStackView new];intro.axis=UILayoutConstraintAxisVertical;intro.spacing=8;self.hero=[self label:MIZZE_INLINE_NS("NHẬP KEY · MK29") size:27 weight:UIFontWeightHeavy];self.hero.adjustsFontSizeToFitWidth=YES;self.hero.minimumScaleFactor=.75;self.subtitle=[self label:NSSENCRYPT("Nhập key để tiếp tục.") size:14 weight:UIFontWeightRegular];self.subtitle.textColor=StudioColor(.55);[intro addArrangedSubview:self.hero];self.subtitle.hidden=YES;[outer addArrangedSubview:intro];
 UIStackView *games=[UIStackView new];games.axis=UILayoutConstraintAxisVertical;games.spacing=10;
 UILabel *gameTitle=[self label:NSSENCRYPT("CHỌN TRÒ CHƠI") size:10 weight:UIFontWeightSemibold];gameTitle.textColor=StudioColor(.62);[games addArrangedSubview:gameTitle];
 self.gamePicker=[[UISegmentedControl alloc]initWithItems:@[NSSENCRYPT("Free Fire VN"),NSSENCRYPT("Global · FFTH")]];
 self.gamePicker.selectedSegmentIndex=MizzeGameProfile::Global()?1:0;self.gamePicker.backgroundColor=[UIColor colorWithWhite:1 alpha:.07];self.gamePicker.selectedSegmentTintColor=[MizzeWebBlue() colorWithAlphaComponent:.34];
 self.gamePicker.layer.cornerRadius=12;self.gamePicker.layer.borderWidth=.5;self.gamePicker.layer.borderColor=[UIColor colorWithWhite:1 alpha:.16].CGColor;
 [self.gamePicker setTitleTextAttributes:@{NSForegroundColorAttributeName:StudioColor(.74)} forState:UIControlStateNormal];
 [self.gamePicker setTitleTextAttributes:@{NSForegroundColorAttributeName:StudioColor(.98)} forState:UIControlStateSelected];
 [self.gamePicker.heightAnchor constraintEqualToConstant:46].active=YES;[self.gamePicker addTarget:self action:@selector(mizzeGameChanged) forControlEvents:UIControlEventValueChanged];[games addArrangedSubview:self.gamePicker];
 self.gameDetail=[self label:NSSENCRYPT("FFVN 1.134.1 · Kernel") size:11 weight:UIFontWeightRegular];self.gameDetail.textColor=StudioColor(.5);self.gameDetail.hidden=YES;[outer addArrangedSubview:games];
 UIView *card=[[MizzeWebCard alloc]initWithRadius:24];[outer addArrangedSubview:card];
 self.content=[UIStackView new];self.content.axis=UILayoutConstraintAxisVertical;self.content.spacing=14;self.content.translatesAutoresizingMaskIntoConstraints=NO;[card addSubview:self.content];
 UIView *privacy=[[MizzeWebCard alloc]initWithRadius:18];[outer addArrangedSubview:privacy];
 UILabel *privacyTitle=[self label:NSSENCRYPT("Ẩn khi chụp / quay") size:13 weight:UIFontWeightMedium];self.privacyDetail=[self label:NSSENCRYPT("Menu vẫn hiện trên máy.") size:11 weight:UIFontWeightRegular];self.privacyDetail.textColor=StudioColor(.58);
 UIStackView *privacyText=[[UIStackView alloc]initWithArrangedSubviews:@[privacyTitle,self.privacyDetail]];privacyText.axis=UILayoutConstraintAxisVertical;privacyText.spacing=4;privacyText.translatesAutoresizingMaskIntoConstraints=NO;[privacy addSubview:privacyText];
 self.privacySwitch=[UISwitch new];self.privacySwitch.translatesAutoresizingMaskIntoConstraints=NO;self.privacySwitch.onTintColor=MizzeWebBlue();self.privacySwitch.thumbTintColor=UIColor.whiteColor;self.privacySwitch.accessibilityLabel=NSSENCRYPT("Streamer Mode — giữ menu hiện trên máy");[self.privacySwitch addTarget:self action:@selector(med30282435) forControlEvents:UIControlEventValueChanged];[privacy addSubview:self.privacySwitch];
 NSLayoutConstraint *preferredWidth=[outer.widthAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.widthAnchor constant:-40];preferredWidth.priority=999;
 [NSLayoutConstraint activateConstraints:@[[self.scroll.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],[self.scroll.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],[self.scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],[self.scroll.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor],[outer.centerXAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.centerXAnchor],[outer.topAnchor constraintEqualToAnchor:self.scroll.contentLayoutGuide.topAnchor constant:24],[outer.bottomAnchor constraintEqualToAnchor:self.scroll.contentLayoutGuide.bottomAnchor constant:-24],preferredWidth,[outer.widthAnchor constraintLessThanOrEqualToConstant:440],[self.content.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],[self.content.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20],[self.content.topAnchor constraintEqualToAnchor:card.topAnchor constant:18],[self.content.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-20],[privacyText.leadingAnchor constraintEqualToAnchor:privacy.leadingAnchor constant:18],[privacyText.topAnchor constraintEqualToAnchor:privacy.topAnchor constant:16],[privacyText.bottomAnchor constraintEqualToAnchor:privacy.bottomAnchor constant:-16],[privacyText.trailingAnchor constraintEqualToAnchor:self.privacySwitch.leadingAnchor constant:-14],[self.privacySwitch.centerYAnchor constraintEqualToAnchor:privacy.centerYAnchor],[self.privacySwitch.trailingAnchor constraintEqualToAnchor:privacy.trailingAnchor constant:-18]]];
 MizzeStreamerInitializeLauncher();MizzeLicenseBegin();[self m6bdca1f7bd];self.timer=[NSTimer scheduledTimerWithTimeInterval:.5 target:self selector:@selector(ma07114aabf) userInfo:nil repeats:YES];
}
-(void)viewDidLayoutSubviews{
 [super viewDidLayoutSubviews];self.gradient.frame=self.view.bounds;
 CGFloat w=self.view.bounds.size.width,h=self.view.bounds.size.height;
 self.orbTop.frame=CGRectMake(-w*.22,-h*.06,w*.95,w*.95);
 self.orbBottom.frame=CGRectMake(w*.28,h*.52,w*.9,w*.9);
}
-(void)viewDidAppear:(BOOL)animated{
 [super viewDidAppear:animated];
 if(UIAccessibilityIsReduceMotionEnabled())return;
 self.scroll.alpha=0;self.scroll.transform=CGAffineTransformMakeTranslation(0,12);
 [UIView animateWithDuration:.45 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{self.scroll.alpha=1;self.scroll.transform=CGAffineTransformIdentity;} completion:nil];
 CABasicAnimation *drift=[CABasicAnimation animationWithKeyPath:@"startPoint"];drift.fromValue=[NSValue valueWithCGPoint:CGPointMake(0,0)];drift.toValue=[NSValue valueWithCGPoint:CGPointMake(.7,.25)];drift.duration=9;drift.autoreverses=YES;drift.repeatCount=HUGE_VALF;[self.gradient addAnimation:drift forKey:@"studioDrift"];
}
-(void)viewDidDisappear:(BOOL)animated{[super viewDidDisappear:animated];[self.gradient removeAnimationForKey:@"studioDrift"];}
-(void)setLaunchControlsEnabled:(BOOL)enabled{self.start.enabled=enabled;self.gamePicker.enabled=enabled;self.aimPicker.enabled=enabled;}
-(void)mizzeGameChanged{
 if(self.checking||self.launching){self.gamePicker.selectedSegmentIndex=MizzeGameProfile::Global()?1:0;return;}
 [self cancelPendingLaunch];self.checking=NO;
 MizzeLicenseSelectGame(self.gamePicker.selectedSegmentIndex==1);
 [self m6bdca1f7bd];
 self.gameDetail.text=self.gamePicker.selectedSegmentIndex==0?NSSENCRYPT("FFVN 1.134.1 · Kernel"):NSSENCRYPT("Global 1.132.1 · Kernel");
 if(!UIAccessibilityIsReduceMotionEnabled()){
  self.gameDetail.alpha=0;[UIView animateWithDuration:.22 animations:^{self.gameDetail.alpha=1;}];
 }
 self.status.text=@"";
}
-(void)mizzeAimChanged{
 NSInteger current=(NSInteger)ESPPrefsFloat(NSSENCRYPT("AimType"),2);BOOL active=ESPPrefsFloat(NSSENCRYPT("AimActivation"),0)!=0;
 NSInteger previous=current==2?(ESPPrefsBool(NSSENCRYPT("SilentAim"),NO)?3:0):(active?(current==1?2:1):0);
 if(self.checking||self.launching){self.aimPicker.selectedSegmentIndex=previous;return;}
 [self cancelPendingLaunch];self.checking=NO;
 // Stop the old worker before changing the mode; start requires the normal
 // license check and kernel authorization again.
 StopHUD();
 NSInteger mode=self.aimPicker.selectedSegmentIndex;
 ESPPrefsSetFloat(NSSENCRYPT("AimType"),mode==2?1:mode==3?2:0);
 ESPPrefsSetFloat(NSSENCRYPT("AimActivation"),(mode==1||mode==2)?1:0);
 ESPPrefsSetBool(NSSENCRYPT("SilentAim"),mode==3);
 self.status.text=NSSENCRYPT("Đã đổi chế độ. Nhấn Bắt đầu menu để áp dụng.");
}
-(void)m6bdca1f7bd{
 MizzeLeaseAccess access{};MizzeLicenseCopyAccess(MizzeMenu,&access);BOOL dashboard=MizzeAccessValid(access,MizzeMenu,MizzeLeaseNow());self.displayedDashboard=dashboard;
 for(UIView *v in self.content.arrangedSubviews.copy){[self.content removeArrangedSubview:v];[v removeFromSuperview];}self.start=nil;self.key=nil;
 self.hero.text=dashboard?MIZZE_INLINE_NS("MIZZE MENU · MK29"):MIZZE_INLINE_NS("NHẬP KEY · MK29");self.subtitle.hidden=YES;
 (void)MizzeBrandGuard::VerifyLauncherUI(self.wordmarkLabel.attributedText.string?:self.wordmarkLabel.text,self.hero.text,self.logoView.image);
 self.status=[me73325a944 new];self.status.font=[UIFont systemFontOfSize:12 weight:UIFontWeightRegular];self.status.textColor=StudioColor(.7);self.status.numberOfLines=0;self.status.text=@"";
 UIStackView *row=[UIStackView new];row.alignment=UIStackViewAlignmentCenter;UILabel *caption=[self label:dashboard?NSSENCRYPT("ĐIỀU KHIỂN"):NSSENCRYPT("KEY TRUY CẬP") size:10 weight:UIFontWeightSemibold];caption.textColor=StudioColor(.62);[row addArrangedSubview:caption];[row addArrangedSubview:[UIView new]];
 UIButton *erase=[UIButton buttonWithType:UIButtonTypeSystem];[erase setTitle:NSSENCRYPT("Xóa key") forState:UIControlStateNormal];[erase setTitleColor:StudioColor(.58) forState:UIControlStateNormal];erase.titleLabel.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium];erase.accessibilityLabel=NSSENCRYPT("Xóa key đã lưu và dừng menu");[erase.heightAnchor constraintEqualToConstant:36].active=YES;[erase.widthAnchor constraintEqualToConstant:60].active=YES;[erase addTarget:self action:@selector(m2d92b747e7) forControlEvents:UIControlEventTouchUpInside];[row addArrangedSubview:erase];[self.content addArrangedSubview:row];[self.content setCustomSpacing:4 afterView:row];
 if(!dashboard){self.key=[UITextField new];self.key.delegate=self;self.key.placeholder=NSSENCRYPT("Nhập key của bạn");self.key.attributedPlaceholder=[[NSAttributedString alloc]initWithString:NSSENCRYPT("Nhập key của bạn") attributes:@{NSForegroundColorAttributeName:StudioColor(.42)}];self.key.font=[UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightRegular];self.key.backgroundColor=[UIColor colorWithWhite:1 alpha:.06];self.key.text=MizzeLicenseSavedKey();self.key.secureTextEntry=YES;self.key.autocapitalizationType=UITextAutocapitalizationTypeNone;self.key.autocorrectionType=UITextAutocorrectionTypeNo;self.key.spellCheckingType=UITextSpellCheckingTypeNo;self.key.textColor=StudioColor(.95);self.key.tintColor=MizzeWebBlue();self.key.layer.cornerRadius=14;self.key.layer.cornerCurve=kCACornerCurveContinuous;self.key.layer.borderWidth=.75;self.key.layer.borderColor=[UIColor colorWithWhite:1 alpha:.18].CGColor;self.key.returnKeyType=UIReturnKeyGo;self.key.enablesReturnKeyAutomatically=YES;self.key.accessibilityLabel=NSSENCRYPT("Key truy cập");
 UIView *left=[[UIView alloc]initWithFrame:CGRectMake(0,0,40,56)];UIImageView *icon=[[UIImageView alloc]initWithImage:[UIImage systemImageNamed:NSSENCRYPT("key.horizontal")]];icon.frame=CGRectMake(14,19,16,16);icon.contentMode=UIViewContentModeScaleAspectFit;icon.tintColor=StudioColor(.52);[left addSubview:icon];self.key.leftView=left;self.key.leftViewMode=UITextFieldViewModeAlways;
 UIButton *eye=[UIButton buttonWithType:UIButtonTypeSystem];eye.frame=CGRectMake(0,0,44,56);eye.tintColor=StudioColor(.54);[eye setImage:[UIImage systemImageNamed:NSSENCRYPT("eye")] forState:UIControlStateNormal];eye.accessibilityLabel=NSSENCRYPT("Hiện key");[eye addTarget:self action:@selector(m03df5158b8:) forControlEvents:UIControlEventTouchUpInside];self.key.rightView=eye;self.key.rightViewMode=UITextFieldViewModeAlways;[self.key.heightAnchor constraintEqualToConstant:56].active=YES;[self.content addArrangedSubview:self.key];
 self.start=[self button:NSSENCRYPT("ĐĂNG NHẬP") action:@selector(mda19e31d6b) primary:YES];[self.content addArrangedSubview:self.start];
 }else{self.start=[self button:NSSENCRYPT("BẮT ĐẦU") action:@selector(mc2c9d8d420) primary:YES];[self.content addArrangedSubview:self.start];[self.content addArrangedSubview:[self button:NSSENCRYPT("DỪNG MENU") action:@selector(m891dd21a6d) primary:NO]];UIButton *clean=[UIButton buttonWithType:UIButtonTypeSystem];[clean setTitle:NSSENCRYPT("Dọn dữ liệu tạm") forState:UIControlStateNormal];[clean setTitleColor:StudioColor(.58) forState:UIControlStateNormal];clean.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightRegular];[clean.heightAnchor constraintEqualToConstant:32].active=YES;[clean addTarget:self action:@selector(meb9121683e) forControlEvents:UIControlEventTouchUpInside];[self.content addArrangedSubview:clean];}
 if(dashboard){
  UILabel *aimTitle=[self label:NSSENCRYPT("CHẾ ĐỘ AIM") size:10 weight:UIFontWeightSemibold];aimTitle.textColor=StudioColor(.62);[self.content addArrangedSubview:aimTitle];
  self.aimPicker=[[UISegmentedControl alloc]initWithItems:@[NSSENCRYPT("Tắt"),NSSENCRYPT("Đầu"),NSSENCRYPT("Cổ"),NSSENCRYPT("Silent")]];
  NSInteger type=(NSInteger)ESPPrefsFloat(NSSENCRYPT("AimType"),2);BOOL active=ESPPrefsFloat(NSSENCRYPT("AimActivation"),0)!=0;
  self.aimPicker.selectedSegmentIndex=type==2?(ESPPrefsBool(NSSENCRYPT("SilentAim"),NO)?3:0):(active?(type==1?2:1):0);
  self.aimPicker.backgroundColor=[UIColor colorWithWhite:1 alpha:.07];self.aimPicker.selectedSegmentTintColor=[MizzeWebBlue() colorWithAlphaComponent:.34];
  self.aimPicker.layer.cornerRadius=12;self.aimPicker.layer.borderWidth=.5;self.aimPicker.layer.borderColor=[UIColor colorWithWhite:1 alpha:.16].CGColor;
  [self.aimPicker setTitleTextAttributes:@{NSForegroundColorAttributeName:StudioColor(.74)} forState:UIControlStateNormal];
  [self.aimPicker setTitleTextAttributes:@{NSForegroundColorAttributeName:StudioColor(.98)} forState:UIControlStateSelected];
  [self.aimPicker.heightAnchor constraintEqualToConstant:42].active=YES;
  [self.aimPicker addTarget:self action:@selector(mizzeAimChanged) forControlEvents:UIControlEventValueChanged];[self.content addArrangedSubview:self.aimPicker];
  [self.content addArrangedSubview:[self label:@"TRẠNG THÁI AIM" size:11 weight:UIFontWeightSemibold]];
  self.aimLog=[self label:HUDAimStatusMessage() size:11 weight:UIFontWeightRegular];self.aimLog.textColor=StudioColor(.75);[self.content addArrangedSubview:self.aimLog];
  [self.content addArrangedSubview:[self button:@"SAO CHÉP LOG AIM" action:@selector(mizzeCopyAimLog) primary:NO]];
 }
 [self.content addArrangedSubview:self.status];self.privacySwitch.on=MizzeStreamerEnabled();[self setLaunchControlsEnabled:!self.checking&&!self.launching];
}
-(void)m03df5158b8:(UIButton *)eye{BOOL secure=self.key.secureTextEntry;self.key.secureTextEntry=!secure;NSString *text=self.key.text;self.key.text=@"";self.key.text=text;[eye setImage:[UIImage systemImageNamed:secure?NSSENCRYPT("eye.slash"):NSSENCRYPT("eye")] forState:UIControlStateNormal];eye.accessibilityLabel=secure?NSSENCRYPT("Ẩn key"):NSSENCRYPT("Hiện key");}
-(BOOL)textFieldShouldReturn:(UITextField *)field{if(!self.checking)[self mda19e31d6b];return YES;}
-(void)textFieldDidBeginEditing:(UITextField *)field{dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.3*NSEC_PER_SEC)),dispatch_get_main_queue(),^{CGRect rect=[field convertRect:field.bounds toView:self.scroll];[self.scroll scrollRectToVisible:CGRectInset(rect,0,-20) animated:YES];});}
-(void)cancelPendingLaunch {
 ++self.launchGeneration;[self.launchTimer invalidate];self.launchTimer=nil;self.launching=NO;[self setLaunchControlsEnabled:YES];
}
-(void)waitForHUD {
 self.launching=YES;[self setLaunchControlsEnabled:NO];self.status.text=NSSENCRYPT("Đang chuẩn bị cửa sổ menu…");
 const unsigned long ticket=++self.launchGeneration;
 const double until=NSProcessInfo.processInfo.systemUptime+MizzeStartPolicy::LaunchTimeout;
 __weak __typeof__(self) weakSelf=self;
 __block MizzeStartPolicy::ReadyGate readyGate;
 self.launchTimer=[NSTimer timerWithTimeInterval:.15 repeats:YES block:^(NSTimer *timer){
  __strong __typeof__(weakSelf) owner=weakSelf;if(!owner||ticket!=owner.launchGeneration){[timer invalidate];return;}
  if(!MizzeIntegrityPermitted()&&!MizzeIntegrityIsChecking()){[owner cancelPendingLaunch];owner.status.text=MizzeIntegrityMessage();StopHUD();return;}
  if(HUDStartFailed()){NSString *why=HUDLastStatusMessage();[owner cancelPendingLaunch];owner.status.text=[why containsString:@"MK29"]?why:[why stringByAppendingString:@" · MK29"];return;}
  NSString *stage=HUDLastStatusMessage();if(stage.length)owner.status.text=stage;
  if(readyGate.Sample(IsHUDEnabled(),NSProcessInfo.processInfo.systemUptime)){
   [owner cancelPendingLaunch];owner.start.enabled=YES;
   Class c=NSClassFromString(NSSENCRYPT("LSApplicationWorkspace"));BOOL opened=NO;
   if([c respondsToSelector:@selector(defaultWorkspace)]){id workspace=[c defaultWorkspace];if([workspace respondsToSelector:@selector(openApplicationWithBundleID:)])opened=[workspace openApplicationWithBundleID:[NSString stringWithUTF8String:MizzeGameProfile::Bundle()]];}
   owner.status.text=opened?NSSENCRYPT("Menu đã sẵn sàng."):NSSENCRYPT("Menu đã sẵn sàng. Hãy mở game trên màn hình chính.");return;
  }
  if(NSProcessInfo.processInfo.systemUptime>=until){NSString *reason=HUDLastStatusMessage();[owner cancelPendingLaunch];StopHUD();owner.start.enabled=YES;owner.status.text=reason.length?reason:NSSENCRYPT("Chưa mở được cửa sổ menu. Vui lòng thử lại.");}
 }];
 [[NSRunLoop mainRunLoop]addTimer:self.launchTimer forMode:NSRunLoopCommonModes];
}
-(void)m9afdca4343:(BOOL)launch {
 if(self.checking||self.launching)return;
 [self.view endEditing:YES];self.checking=YES;[self setLaunchControlsEnabled:NO];
 self.status.text=NSSENCRYPT("Đang xác minh…");
 NSString *candidate=[(self.key?self.key.text:MizzeLicenseSavedKey()) copy];
 const unsigned long ticket=++self.launchGeneration;
 const double until=NSProcessInfo.processInfo.systemUptime+MizzeStartPolicy::LaunchTimeout;
 __weak __typeof__(self) weakSelf=self;
 __block BOOL verifying=NO;__block double retryAt=0;
 self.launchTimer=[NSTimer timerWithTimeInterval:.15 repeats:YES block:^(NSTimer *timer){
  __strong __typeof__(weakSelf) owner=weakSelf;
  if(!owner||ticket!=owner.launchGeneration){[timer invalidate];return;}
  if(NSProcessInfo.processInfo.systemUptime>=until){[owner cancelPendingLaunch];owner.checking=NO;owner.start.enabled=YES;owner.status.text=NSSENCRYPT("Chưa kết nối được dịch vụ xác minh. Kiểm tra mạng rồi thử lại.");return;}
  if(verifying||NSProcessInfo.processInfo.systemUptime<retryAt)return;
  if(!MizzeIntegrityPermitted()){
   if(MizzeIntegrityReady()&&!MizzeIntegrityIsChecking()){[owner cancelPendingLaunch];owner.checking=NO;owner.start.enabled=YES;owner.status.text=MizzeIntegrityMessage();}
   return;
  }
  if(!MizzeLicenseConnectionReady()){owner.status.text=NSSENCRYPT("Đang chờ kết nối xác minh…");return;}
  verifying=YES;
  MizzeLicenseCheck(candidate,^(BOOL ok,NSString *text){
   __strong __typeof__(weakSelf) current=weakSelf;if(!current||ticket!=current.launchGeneration)return;
   verifying=NO;
   MizzeLeaseAccess access{};MizzeLicenseCopyAccess(MizzeMenu|MizzeKernel,&access);
   BOOL authorized=ok&&MizzeAccessValid(access,MizzeMenu|MizzeKernel,MizzeLeaseNow());
   if(!authorized&&MizzeLicenseRecovering()&&NSProcessInfo.processInfo.systemUptime<until){retryAt=NSProcessInfo.processInfo.systemUptime+1;current.status.text=NSSENCRYPT("Kết nối chậm, đang xác minh lại…");return;}
   [current.launchTimer invalidate];current.launchTimer=nil;current.checking=NO;current.start.enabled=YES;
   [current m6bdca1f7bd];if(!authorized){current.status.text=ok?MizzeLicenseMessage():text;return;}
   if(!launch)return;
   NSError *error=nil;if(!IsHUDEnabled()&&!StartHUD(&error)){current.status.text=error.localizedDescription;return;}
   [current waitForHUD];
  });
 }];[[NSRunLoop mainRunLoop]addTimer:self.launchTimer forMode:NSRunLoopCommonModes];
}
-(void)med30282435{MizzeStreamerSetEnabled(self.privacySwitch.on);self.status.text=MizzeStreamerEnabled()?NSSENCRYPT("Streamer Mode đã bật. Menu vẫn hiện trên máy."):NSSENCRYPT("Đã tắt Streamer Mode.");}
-(void)mc2c9d8d420{[self m9afdca4343:YES];}
-(void)mda19e31d6b{[self m9afdca4343:YES];}
-(void)m891dd21a6d{[self cancelPendingLaunch];self.checking=NO;StopHUD();self.status.text=NSSENCRYPT("Đã dừng menu.");}
-(void)m2d92b747e7{[self cancelPendingLaunch];StopHUD();MizzeLicenseForget();self.checking=NO;[self m6bdca1f7bd];}
-(void)mizzeCopyAimLog {
 NSString *message=[NSString stringWithFormat:@"Mizze MK29 · iOS %@ · %@\n%@",UIDevice.currentDevice.systemVersion,[NSString stringWithUTF8String:MizzeGameProfile::ID()],HUDAimStatusMessage()];
 UIPasteboard.generalPasteboard.string=message;self.status.text=@"Đã sao chép log aim.";
}
-(void)ma07114aabf {
 (void)MizzeBrandGuard::VerifyLauncherUI(self.wordmarkLabel.attributedText.string?:self.wordmarkLabel.text,self.hero.text,self.logoView.image);
 self.aimLog.text=HUDAimStatusMessage();
 if(self.checking||self.launching)return;
 if(!MizzeIntegrityPermitted()){if(self.displayedDashboard)[self m6bdca1f7bd];self.integrityNotice=YES;self.status.text=MizzeIntegrityMessage();self.start.enabled=NO;return;}
 if(self.integrityNotice){self.status.text=@"";self.integrityNotice=NO;}
 self.privacySwitch.on=MizzeStreamerEnabled();if(MizzeStreamerEnabled()&&MizzeStreamerCaptureStatus()==MizzeCaptureStatus::Unavailable)self.privacyDetail.text=NSSENCRYPT("iOS này chưa hỗ trợ ẩn bản quay.");else self.privacyDetail.text=NSSENCRYPT("Menu vẫn hiện trên máy.");
 if(self.checking||self.launching)return;
 self.start.enabled=YES;
 MizzeLeaseAccess access{};MizzeLicenseCopyAccess(MizzeMenu,&access);BOOL authorized=MizzeAccessValid(access,MizzeMenu,MizzeLeaseNow());if(self.displayedDashboard!=authorized){[self m6bdca1f7bd];if(!authorized)self.status.text=MizzeLicenseMessage();}
}
-(void)meb9121683e {
 if(IsHUDEnabled()){self.status.text=NSSENCRYPT("Dừng menu trước khi dọn dữ liệu tạm.");return;}
 NSString *cache=NSSearchPathForDirectoriesInDomains(NSCachesDirectory,NSUserDomainMask,YES).firstObject;
 NSArray *paths=@[[cache stringByAppendingPathComponent:NSSENCRYPT("MizzeTransient")],[NSTemporaryDirectory() stringByAppendingPathComponent:NSSENCRYPT("MizzeTransient")]];
 unsigned long long bytes=0;NSError *failure=nil;
 for(NSString *path in paths){NSString *resolved=path.stringByResolvingSymlinksInPath;NSString *base=[path.stringByDeletingLastPathComponent.stringByResolvingSymlinksInPath stringByAppendingString:NSSENCRYPT("/")];if(![resolved hasPrefix:base])continue;
  NSDirectoryEnumerator *it=[NSFileManager.defaultManager enumeratorAtPath:path];for(NSString *name in it){NSDictionary *a=[NSFileManager.defaultManager attributesOfItemAtPath:[path stringByAppendingPathComponent:name] error:nil];bytes+=[a fileSize];}
  if([NSFileManager.defaultManager fileExistsAtPath:path]&&![NSFileManager.defaultManager removeItemAtPath:path error:&failure])break;
 }
 self.status.text=failure?NSSENCRYPT("Chưa dọn được dữ liệu tạm."):[NSString stringWithFormat:NSSENCRYPT("Đã dọn %.2f MB dữ liệu tạm."),bytes/1048576.0];
}
-(void)dealloc{[self.timer invalidate];[self.launchTimer invalidate];}
@end
@implementation MainApplicationDelegate
-(BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
 self.window=[[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];self.window.rootViewController=[mfb23142867 new];[self.window makeKeyAndVisible];MizzeStreamerAttachAppWindow(self.window);return YES;
}
@end
