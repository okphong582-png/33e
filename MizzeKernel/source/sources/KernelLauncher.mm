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
#import "../esp/drawing_view/ESPPrefs.h"
#include "../esp/Core/MizzeGameProfile.h"
static UIColor *StudioColor(CGFloat white){return [UIColor colorWithWhite:white alpha:1];}
static UIColor *MizzeWebBlue(){return [UIColor colorWithRed:.25 green:.48 blue:.94 alpha:1];}
static UIFont *MizzeWebFont(CGFloat size,UIFontWeight weight){UIFont *font=[UIFont fontWithName:@"Tektur-Regular" size:size];return font?:[UIFont systemFontOfSize:size weight:weight];}
@interface MizzeWebCard:UIView @end
@implementation MizzeWebCard
-(void)layoutSubviews{[super layoutSubviews];CGFloat w=self.bounds.size.width,h=self.bounds.size.height,c=12;UIBezierPath *path=[UIBezierPath bezierPath];[path moveToPoint:CGPointMake(c,0)];[path addLineToPoint:CGPointMake(w,0)];[path addLineToPoint:CGPointMake(w,h-c)];[path addLineToPoint:CGPointMake(w-c,h)];[path addLineToPoint:CGPointMake(0,h)];[path addLineToPoint:CGPointMake(0,c)];[path closePath];CAShapeLayer *mask=[CAShapeLayer layer];mask.path=path.CGPath;self.layer.mask=mask;}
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
@property(nonatomic,strong) UILabel *hero,*subtitle,*privacyDetail;
@property(nonatomic,strong) UISwitch *privacySwitch;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic,strong) CAGradientLayer *gradient;
@property(nonatomic,strong) UISegmentedControl *gamePicker;
@property(nonatomic,strong) UILabel *gameDetail;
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
 [b setTitleColor:primary?StudioColor(.06):StudioColor(.82) forState:UIControlStateNormal];b.backgroundColor=primary?StudioColor(.94):StudioColor(.075);b.layer.cornerRadius=2;b.layer.borderWidth=primary?0:1;b.layer.borderColor=MizzeWebBlue().CGColor;
 [b.heightAnchor constraintEqualToConstant:52].active=YES;[b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];return b;
}
-(void)viewDidLoad{
 [super viewDidLoad];self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;self.view.backgroundColor=[UIColor colorWithRed:.025 green:.032 blue:.048 alpha:1];
 self.gradient=[CAGradientLayer layer];self.gradient.colors=@[(id)[UIColor colorWithRed:.045 green:.06 blue:.095 alpha:1].CGColor,(id)StudioColor(.022).CGColor,(id)StudioColor(.022).CGColor];self.gradient.locations=@[@0,@.45,@1];self.gradient.startPoint=CGPointMake(0,0);self.gradient.endPoint=CGPointMake(1,.9);[self.view.layer insertSublayer:self.gradient atIndex:0];
 self.scroll=[UIScrollView new];self.scroll.translatesAutoresizingMaskIntoConstraints=NO;self.scroll.alwaysBounceVertical=NO;self.scroll.keyboardDismissMode=UIScrollViewKeyboardDismissModeInteractive;self.scroll.showsVerticalScrollIndicator=NO;[self.view addSubview:self.scroll];
 UIStackView *outer=[UIStackView new];outer.axis=UILayoutConstraintAxisVertical;outer.spacing=20;outer.translatesAutoresizingMaskIntoConstraints=NO;[self.scroll addSubview:outer];
 UIStackView *header=[UIStackView new];header.spacing=12;header.alignment=UIStackViewAlignmentCenter;
 UIImageView *logo=[[UIImageView alloc]initWithImage:MizzeLogoImage()];logo.contentMode=UIViewContentModeScaleAspectFit;logo.layer.cornerRadius=22;logo.clipsToBounds=YES;logo.layer.borderWidth=.5;logo.layer.borderColor=StudioColor(.14).CGColor;[logo.widthAnchor constraintEqualToConstant:48].active=YES;[logo.heightAnchor constraintEqualToConstant:48].active=YES;[header addArrangedSubview:logo];
 UILabel *wordmark=[self label:NSSENCRYPT("MIZZE KERNEL") size:17 weight:UIFontWeightHeavy];NSMutableAttributedString *brand=[[NSMutableAttributedString alloc]initWithString:NSSENCRYPT("MIZZE KERNEL") attributes:@{NSKernAttributeName:@.8,NSForegroundColorAttributeName:StudioColor(.95),NSFontAttributeName:MizzeWebFont(17,UIFontWeightHeavy)}];[brand addAttribute:NSForegroundColorAttributeName value:MizzeWebBlue() range:NSMakeRange(6,6)];wordmark.attributedText=brand;[header addArrangedSubview:wordmark];UIView *spacer=[UIView new];[header addArrangedSubview:spacer];[wordmark setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
 [outer addArrangedSubview:header];[outer setCustomSpacing:24 afterView:header];
 UIStackView *intro=[UIStackView new];intro.axis=UILayoutConstraintAxisVertical;intro.spacing=8;self.hero=[self label:NSSENCRYPT("NHẬP KEY CỦA BẠN") size:27 weight:UIFontWeightHeavy];self.hero.adjustsFontSizeToFitWidth=YES;self.hero.minimumScaleFactor=.75;self.subtitle=[self label:NSSENCRYPT("Nhập key để tiếp tục.") size:14 weight:UIFontWeightRegular];self.subtitle.textColor=StudioColor(.5);[intro addArrangedSubview:self.hero];self.subtitle.hidden=YES;[outer addArrangedSubview:intro];
 UIStackView *games=[UIStackView new];games.axis=UILayoutConstraintAxisVertical;games.spacing=10;
 UILabel *gameTitle=[self label:NSSENCRYPT("CHỌN TRÒ CHƠI") size:10 weight:UIFontWeightSemibold];gameTitle.textColor=StudioColor(.55);[games addArrangedSubview:gameTitle];
 self.gamePicker=[[UISegmentedControl alloc]initWithItems:@[NSSENCRYPT("Free Fire VN"),NSSENCRYPT("Global · FFTH")]];
 self.gamePicker.selectedSegmentIndex=MizzeGameProfile::Global()?1:0;self.gamePicker.selectedSegmentTintColor=[MizzeWebBlue() colorWithAlphaComponent:.25];
 [self.gamePicker setTitleTextAttributes:@{NSForegroundColorAttributeName:StudioColor(.95)} forState:UIControlStateNormal];
 [self.gamePicker.heightAnchor constraintEqualToConstant:46].active=YES;[self.gamePicker addTarget:self action:@selector(mizzeGameChanged) forControlEvents:UIControlEventValueChanged];[games addArrangedSubview:self.gamePicker];
 self.gameDetail=[self label:NSSENCRYPT("FFVN 1.134.1 · Kernel") size:11 weight:UIFontWeightRegular];self.gameDetail.textColor=StudioColor(.5);self.gameDetail.hidden=YES;[outer addArrangedSubview:games];
 UIView *card=[MizzeWebCard new];card.backgroundColor=[UIColor colorWithRed:.055 green:.065 blue:.09 alpha:1];card.layer.cornerRadius=0;card.layer.borderWidth=.75;card.layer.borderColor=StudioColor(.145).CGColor;card.clipsToBounds=YES;[outer addArrangedSubview:card];
 UIVisualEffectView *glass=[[UIVisualEffectView alloc]initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];glass.translatesAutoresizingMaskIntoConstraints=NO;glass.userInteractionEnabled=NO;[card addSubview:glass];
 [NSLayoutConstraint activateConstraints:@[[glass.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],[glass.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],[glass.topAnchor constraintEqualToAnchor:card.topAnchor],[glass.bottomAnchor constraintEqualToAnchor:card.bottomAnchor]]];
 self.content=[UIStackView new];self.content.axis=UILayoutConstraintAxisVertical;self.content.spacing=14;self.content.translatesAutoresizingMaskIntoConstraints=NO;[card addSubview:self.content];
 UIView *privacy=[MizzeWebCard new];privacy.backgroundColor=StudioColor(.035);privacy.layer.cornerRadius=0;privacy.layer.borderWidth=.75;privacy.layer.borderColor=StudioColor(.105).CGColor;[outer addArrangedSubview:privacy];
 UILabel *privacyTitle=[self label:NSSENCRYPT("Ẩn khi chụp / quay") size:13 weight:UIFontWeightMedium];self.privacyDetail=[self label:NSSENCRYPT("Menu vẫn hiện trên máy.") size:11 weight:UIFontWeightRegular];self.privacyDetail.textColor=StudioColor(.48);
 UIStackView *privacyText=[[UIStackView alloc]initWithArrangedSubviews:@[privacyTitle,self.privacyDetail]];privacyText.axis=UILayoutConstraintAxisVertical;privacyText.spacing=4;privacyText.translatesAutoresizingMaskIntoConstraints=NO;[privacy addSubview:privacyText];
 self.privacySwitch=[UISwitch new];self.privacySwitch.translatesAutoresizingMaskIntoConstraints=NO;self.privacySwitch.onTintColor=MizzeWebBlue();self.privacySwitch.thumbTintColor=UIColor.whiteColor;self.privacySwitch.accessibilityLabel=NSSENCRYPT("Streamer Mode — giữ menu hiện trên máy");[self.privacySwitch addTarget:self action:@selector(med30282435) forControlEvents:UIControlEventValueChanged];[privacy addSubview:self.privacySwitch];
 NSLayoutConstraint *preferredWidth=[outer.widthAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.widthAnchor constant:-40];preferredWidth.priority=999;
 [NSLayoutConstraint activateConstraints:@[[self.scroll.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],[self.scroll.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],[self.scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],[self.scroll.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor],[outer.centerXAnchor constraintEqualToAnchor:self.scroll.frameLayoutGuide.centerXAnchor],[outer.topAnchor constraintEqualToAnchor:self.scroll.contentLayoutGuide.topAnchor constant:24],[outer.bottomAnchor constraintEqualToAnchor:self.scroll.contentLayoutGuide.bottomAnchor constant:-24],preferredWidth,[outer.widthAnchor constraintLessThanOrEqualToConstant:440],[self.content.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],[self.content.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20],[self.content.topAnchor constraintEqualToAnchor:card.topAnchor constant:16],[self.content.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-20],[privacyText.leadingAnchor constraintEqualToAnchor:privacy.leadingAnchor constant:16],[privacyText.topAnchor constraintEqualToAnchor:privacy.topAnchor constant:16],[privacyText.bottomAnchor constraintEqualToAnchor:privacy.bottomAnchor constant:-16],[privacyText.trailingAnchor constraintEqualToAnchor:self.privacySwitch.leadingAnchor constant:-14],[self.privacySwitch.centerYAnchor constraintEqualToAnchor:privacy.centerYAnchor],[self.privacySwitch.trailingAnchor constraintEqualToAnchor:privacy.trailingAnchor constant:-16]]];
 MizzeStreamerInitializeLauncher();MizzeLicenseBegin();[self m6bdca1f7bd];self.timer=[NSTimer scheduledTimerWithTimeInterval:.5 target:self selector:@selector(ma07114aabf) userInfo:nil repeats:YES];
}
-(void)viewDidLayoutSubviews{[super viewDidLayoutSubviews];self.gradient.frame=self.view.bounds;}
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
 if(self.checking||self.launching){self.aimPicker.selectedSegmentIndex=ESPPrefsBool(NSSENCRYPT("SilentAim"),NO)?1:0;return;}
 [self cancelPendingLaunch];self.checking=NO;
 // Stop the old worker before changing the mode; start requires the normal
 // license check and kernel authorization again.
 StopHUD();
 NSInteger mode=self.aimPicker.selectedSegmentIndex;
 ESPPrefsSetFloat(NSSENCRYPT("AimType"),2);
 ESPPrefsSetFloat(NSSENCRYPT("AimActivation"),0);
 ESPPrefsSetBool(NSSENCRYPT("SilentAim"),mode==1);
 self.status.text=NSSENCRYPT("Đã đổi chế độ. Nhấn Bắt đầu menu để áp dụng.");
}
-(void)m6bdca1f7bd{
 MizzeLeaseAccess access{};MizzeLicenseCopyAccess(MizzeMenu,&access);BOOL dashboard=MizzeAccessValid(access,MizzeMenu,MizzeLeaseNow());self.displayedDashboard=dashboard;
 for(UIView *v in self.content.arrangedSubviews.copy){[self.content removeArrangedSubview:v];[v removeFromSuperview];}self.start=nil;self.key=nil;
 self.hero.text=dashboard?NSSENCRYPT("MIZZE MENU"):NSSENCRYPT("NHẬP KEY CỦA BẠN");self.subtitle.hidden=YES;
 self.status=[me73325a944 new];self.status.font=[UIFont systemFontOfSize:12 weight:UIFontWeightRegular];self.status.textColor=StudioColor(.6);self.status.numberOfLines=0;self.status.text=@"";
 UIStackView *row=[UIStackView new];row.alignment=UIStackViewAlignmentCenter;UILabel *caption=[self label:dashboard?NSSENCRYPT("ĐIỀU KHIỂN"):NSSENCRYPT("KEY TRUY CẬP") size:10 weight:UIFontWeightSemibold];caption.textColor=StudioColor(.5);[row addArrangedSubview:caption];[row addArrangedSubview:[UIView new]];
 UIButton *erase=[UIButton buttonWithType:UIButtonTypeSystem];[erase setTitle:NSSENCRYPT("Xóa key") forState:UIControlStateNormal];[erase setTitleColor:StudioColor(.47) forState:UIControlStateNormal];erase.titleLabel.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium];erase.accessibilityLabel=NSSENCRYPT("Xóa key đã lưu và dừng menu");[erase.heightAnchor constraintEqualToConstant:36].active=YES;[erase.widthAnchor constraintEqualToConstant:60].active=YES;[erase addTarget:self action:@selector(m2d92b747e7) forControlEvents:UIControlEventTouchUpInside];[row addArrangedSubview:erase];[self.content addArrangedSubview:row];[self.content setCustomSpacing:4 afterView:row];
 if(!dashboard){self.key=[UITextField new];self.key.delegate=self;self.key.placeholder=NSSENCRYPT("Nhập key của bạn");self.key.attributedPlaceholder=[[NSAttributedString alloc]initWithString:NSSENCRYPT("Nhập key của bạn") attributes:@{NSForegroundColorAttributeName:StudioColor(.35)}];self.key.font=[UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightRegular];self.key.backgroundColor=StudioColor(.025);self.key.text=MizzeLicenseSavedKey();self.key.secureTextEntry=YES;self.key.autocapitalizationType=UITextAutocapitalizationTypeNone;self.key.autocorrectionType=UITextAutocorrectionTypeNo;self.key.spellCheckingType=UITextSpellCheckingTypeNo;self.key.textColor=StudioColor(.92);self.key.tintColor=MizzeWebBlue();self.key.layer.cornerRadius=0;self.key.layer.borderWidth=.75;self.key.layer.borderColor=StudioColor(.16).CGColor;self.key.returnKeyType=UIReturnKeyGo;self.key.enablesReturnKeyAutomatically=YES;self.key.accessibilityLabel=NSSENCRYPT("Key truy cập");
 UIView *left=[[UIView alloc]initWithFrame:CGRectMake(0,0,40,56)];UIImageView *icon=[[UIImageView alloc]initWithImage:[UIImage systemImageNamed:NSSENCRYPT("key.horizontal")]];icon.frame=CGRectMake(14,19,16,16);icon.contentMode=UIViewContentModeScaleAspectFit;icon.tintColor=StudioColor(.4);[left addSubview:icon];self.key.leftView=left;self.key.leftViewMode=UITextFieldViewModeAlways;
 UIButton *eye=[UIButton buttonWithType:UIButtonTypeSystem];eye.frame=CGRectMake(0,0,44,56);eye.tintColor=StudioColor(.42);[eye setImage:[UIImage systemImageNamed:NSSENCRYPT("eye")] forState:UIControlStateNormal];eye.accessibilityLabel=NSSENCRYPT("Hiện key");[eye addTarget:self action:@selector(m03df5158b8:) forControlEvents:UIControlEventTouchUpInside];self.key.rightView=eye;self.key.rightViewMode=UITextFieldViewModeAlways;[self.key.heightAnchor constraintEqualToConstant:56].active=YES;[self.content addArrangedSubview:self.key];
 self.start=[self button:NSSENCRYPT("ĐĂNG NHẬP") action:@selector(mda19e31d6b) primary:YES];[self.content addArrangedSubview:self.start];
 }else{self.start=[self button:NSSENCRYPT("BẮT ĐẦU") action:@selector(mc2c9d8d420) primary:YES];[self.content addArrangedSubview:self.start];[self.content addArrangedSubview:[self button:NSSENCRYPT("DỪNG MENU") action:@selector(m891dd21a6d) primary:NO]];UIButton *clean=[UIButton buttonWithType:UIButtonTypeSystem];[clean setTitle:NSSENCRYPT("Dọn dữ liệu tạm") forState:UIControlStateNormal];[clean setTitleColor:StudioColor(.48) forState:UIControlStateNormal];clean.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightRegular];[clean.heightAnchor constraintEqualToConstant:32].active=YES;[clean addTarget:self action:@selector(meb9121683e) forControlEvents:UIControlEventTouchUpInside];[self.content addArrangedSubview:clean];}
 if(dashboard){
  UILabel *aimTitle=[self label:NSSENCRYPT("CHẾ ĐỘ AIM") size:10 weight:UIFontWeightSemibold];aimTitle.textColor=StudioColor(.5);[self.content addArrangedSubview:aimTitle];
  self.aimPicker=[[UISegmentedControl alloc]initWithItems:@[NSSENCRYPT("Tắt"),NSSENCRYPT("Silent")]];
  NSInteger type=(NSInteger)ESPPrefsFloat(NSSENCRYPT("AimType"),2);BOOL active=ESPPrefsFloat(NSSENCRYPT("AimActivation"),0)!=0;
  self.aimPicker.selectedSegmentIndex=type==2&&ESPPrefsBool(NSSENCRYPT("SilentAim"),NO)?1:0;
  self.aimPicker.selectedSegmentTintColor=[MizzeWebBlue() colorWithAlphaComponent:.25];[self.aimPicker.heightAnchor constraintEqualToConstant:42].active=YES;
  [self.aimPicker addTarget:self action:@selector(mizzeAimChanged) forControlEvents:UIControlEventValueChanged];[self.content addArrangedSubview:self.aimPicker];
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
  if(HUDStartFailed()){NSString *why=HUDLastStatusMessage();[owner cancelPendingLaunch];owner.status.text=[why containsString:@"MK217"]?why:[why stringByAppendingString:@" · MK217"];return;}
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
-(void)ma07114aabf {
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
