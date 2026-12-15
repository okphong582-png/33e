// Menu+Tabs.mm — Mizze Liquid Glass (Only real Aimbot Head/Neck, Silent Head/Neck, ESP, Streamer Mode)
#import "Menu+Internals.h"
#import "Menu+Header.h"
#import "Menu+Checkbox.h"
#import "Menu+Combo.h"
#import "Menu+SliderRow.h"
#import "Menu+ActionButton.h"
#import "Menu+Theme.h"
#import "Menu+Utils.h"
#import "MoniteLocalization.h"
#import "Icons.h"
#import "Fonts.h"
#import "obfuscate.h"
#import <string>

@implementation Menu (Tabs)

- (void)_buildTab:(MenuTab)tab into:(UIView *)container {
    const CGFloat kGapRow          = 10.0;
    const CGFloat kGapRowTight     = 12.0;
    const CGFloat kGapAfterDivider = 14.0;
    const CGFloat kGapBeforeDivider= 14.0;
    const CGFloat kGapBetweenCombos= 16.0;
    const CGFloat kGapAfterComboGrp= 20.0;
    const CGFloat kGapSectionEnd   = 16.0;
    const CGFloat kInsetXDiv       = kCheckboxInsetX;

    CGFloat topY = self.sidebarEdgePad;
    UIView *header = [self _makeHeaderForTab:tab inBounds:container.bounds];
    header.frame = CGRectMake(0,
                              PixelAlign(topY),
                              PixelAlign(container.bounds.size.width),
                              PixelAlign(kHeaderHeight));
    [container addSubview:header];
    [container bringSubviewToFront:header];

    CGFloat y = CGRectGetMaxY(header.frame) + kHeaderBottomGap;
    CGFloat dividerWidth = self.contentView.bounds.size.width - 2.0 * kInsetXDiv;

    if (tab == MenuTabAimbot) {
        UIScrollView *scroll = [self _makeContentScrollBelowY:y inContainer:container];
        CGFloat curY = 0.0;

        int computedStyle = 0;
        if (aimsilentnew) {
            computedStyle = 2; // Silent
        } else if (Aimbot) {
            computedStyle = 1; // Vectored
        }
        AimbotStyleBinding = computedStyle;

        NSArray<NSString *> *allStyleOptions = @[
            ML("Off"),
            ML("Vectored"),
            ML("Silent")
        ];
        [self _registerComboKey:AimbotComboKeyAimbotStyle
                        options:allStyleOptions
                        binding:&AimbotStyleBinding];
        NSArray<NSString *> *styleOptions = [self _optionsForKey:AimbotComboKeyAimbotStyle];
        NSInteger idxStyle = ClampIndex(AimbotStyleBinding, (NSInteger)styleOptions.count);
        UIView *comboAimbot = [self makeComboRowWithTitle:ML("Aimbot")
                                                  options:styleOptions
                                             initialIndex:idxStyle
                                                 comboKey:AimbotComboKeyAimbotStyle];
        CGRect rA = comboAimbot.frame;
        rA.origin.y = PixelAlign(curY);
        comboAimbot.frame = rA;
        [scroll addSubview:comboAimbot];
        curY = CGRectGetMaxY(comboAimbot.frame) + kGapSectionEnd;

        [self _registerToggleKey:AimbotToggleKeyIgnoreBots    binding:&IgnoreBots];
        [self _registerToggleKey:AimbotToggleKeyIgnoreKnocked binding:&IgnoreKnocked];
        [self _registerToggleKey:AimbotToggleKeyOnlyVisible   binding:&OnlyVisibleEnemies];

        UIView *rowIgnoreBots = [self makeCheckboxRowWithTitle:ML("Ignore Bots")
                                                     toggleKey:AimbotToggleKeyIgnoreBots
                                                     initialOn:(IgnoreBots ? YES : NO)];
        CGRect r2 = rowIgnoreBots.frame; r2.origin.y = PixelAlign(curY); rowIgnoreBots.frame = r2;
        [scroll addSubview:rowIgnoreBots];
        curY = CGRectGetMaxY(rowIgnoreBots.frame) + kGapRow;

        UIView *rowIgnoreKnocked = [self makeCheckboxRowWithTitle:ML("Ignore Knocked")
                                                        toggleKey:AimbotToggleKeyIgnoreKnocked
                                                        initialOn:(IgnoreKnocked ? YES : NO)];
        CGRect r3 = rowIgnoreKnocked.frame; r3.origin.y = PixelAlign(curY); rowIgnoreKnocked.frame = r3;
        [scroll addSubview:rowIgnoreKnocked];
        curY = CGRectGetMaxY(rowIgnoreKnocked.frame) + kGapRow;

        UIView *rowOnlyVisible = [self makeCheckboxRowWithTitle:ML("Only Visible")
                                                      toggleKey:AimbotToggleKeyOnlyVisible
                                                      initialOn:(OnlyVisibleEnemies ? YES : NO)];
        CGRect r4 = rowOnlyVisible.frame; r4.origin.y = PixelAlign(curY); rowOnlyVisible.frame = r4;
        [scroll addSubview:rowOnlyVisible];
        curY = CGRectGetMaxY(rowOnlyVisible.frame) + kGapRowTight;

        BOOL isSilentStyle = (AimbotStyleBinding == 2);
        if (!isSilentStyle) {
            [self _registerToggleKey:AimbotToggleKeyIgnoreEnemiesInVehicle binding:&_ignoreenemiesinvehicle];
            UIView *rowIgnoreVehicle = [self makeCheckboxRowWithTitle:ML("Ignore In Vehicle")
                                                            toggleKey:AimbotToggleKeyIgnoreEnemiesInVehicle
                                                            initialOn:(_ignoreenemiesinvehicle ? YES : NO)];
            CGRect r6 = rowIgnoreVehicle.frame; r6.origin.y = PixelAlign(curY); rowIgnoreVehicle.frame = r6;
            [scroll addSubview:rowIgnoreVehicle];
            curY = CGRectGetMaxY(rowIgnoreVehicle.frame) + kGapBeforeDivider;

            UIView *hdiv = [self _makeHorizontalDividerInWidth:dividerWidth];
            CGRect dvf = hdiv.frame; dvf.origin.x = PixelAlign(kInsetXDiv); dvf.origin.y = PixelAlign(curY);
            hdiv.frame = dvf;
            [scroll addSubview:hdiv];
            curY = CGRectGetMaxY(hdiv.frame) + kGapAfterDivider;

            [self _registerComboKey:AimbotComboKeyMode
                            options:@[ ML("Closest to Player"), ML("Closest to Crosshair") ]
                            binding:&AimMode];
            [self _registerComboKey:AimbotComboKeyBone
                            options:@[ ML("Head"), ML("Neck") ]
                            binding:&AimTarget];
            [self _registerComboKey:AimbotComboKeyWhen
                            options:@[
                                ML("Always"),
                                ML("Only When Shooting"),
                                ML("Only When Aiming"),
                                ML("Only When Walking"),
                                ML("Only When Crouching")
                            ]
                            binding:&AimWhen];

            NSInteger idxMode = ClampIndex(AimMode, 2);
            UIView *comboMode = [self makeComboRowWithTitle:ML("Aim Mode")
                                                    options:[self _optionsForKey:AimbotComboKeyMode]
                                               initialIndex:idxMode
                                                   comboKey:AimbotComboKeyMode];
            CGRect f1 = comboMode.frame; f1.origin.y = PixelAlign(curY); comboMode.frame = f1;
            [scroll addSubview:comboMode];
            curY = CGRectGetMaxY(comboMode.frame) + kGapBetweenCombos;

            if (AimTarget > 1) AimTarget = 0;
            NSInteger idxBone = ClampIndex(AimTarget, 2);
            UIView *comboBone = [self makeComboRowWithTitle:ML("Target Bone")
                                                    options:[self _optionsForKey:AimbotComboKeyBone]
                                               initialIndex:idxBone
                                                   comboKey:AimbotComboKeyBone];
            CGRect f2 = comboBone.frame; f2.origin.y = PixelAlign(curY); comboBone.frame = f2;
            [scroll addSubview:comboBone];
            curY = CGRectGetMaxY(comboBone.frame) + kGapBetweenCombos;

            NSInteger idxWhen = ClampIndex(AimWhen, 5);
            UIView *comboWhen = [self makeComboRowWithTitle:ML("Aim Trigger")
                                                    options:[self _optionsForKey:AimbotComboKeyWhen]
                                               initialIndex:idxWhen
                                                   comboKey:AimbotComboKeyWhen];
            CGRect f3 = comboWhen.frame; f3.origin.y = PixelAlign(curY); comboWhen.frame = f3;
            [scroll addSubview:comboWhen];
            curY = CGRectGetMaxY(comboWhen.frame) + kGapAfterComboGrp;

            [self _registerSliderKey:AimbotSliderKeyFOV   binding:&AimbotFOV];
            [self _registerSliderKey:AimbotSliderKeySpeed binding:&AimSpeed];

            UIView *hdiv2 = [self _makeHorizontalDividerInWidth:dividerWidth];
            CGRect dvf2 = hdiv2.frame; dvf2.origin.x = PixelAlign(kInsetXDiv); dvf2.origin.y = PixelAlign(curY);
            hdiv2.frame = dvf2;
            [scroll addSubview:hdiv2];
            curY = CGRectGetMaxY(hdiv2.frame) + kGapAfterDivider;

            UIView *rowFOVSlider = [self makeFOVRowWithTitle:ML("FOV")
                                                    minValue:1.0
                                                    maxValue:360.0
                                                       step:1.0
                                                     initial:AimbotFOV
                                                   sliderKey:AimbotSliderKeyFOV
                                                      action:nil];
            CGRect rf = rowFOVSlider.frame; rf.origin.y = PixelAlign(curY); rowFOVSlider.frame = rf;
            [scroll addSubview:rowFOVSlider];
            curY = CGRectGetMaxY(rowFOVSlider.frame) + kGapRow;

            UIView *rowSpd = [self makeSliderRowWithTitle:ML("Aim Speed")
                                                 minValue:0.05
                                                 maxValue:1.0
                                                    step:0.01
                                                  initial:AimSpeed
                                                sliderKey:AimbotSliderKeySpeed
                                                   action:nil
                                                   format:^NSString* (CGFloat v) {
                return [NSString stringWithFormat:OBFNS("(%.2f)"), v];
            }];
            CGRect rs = rowSpd.frame; rs.origin.y = PixelAlign(curY); rowSpd.frame = rs;
            [scroll addSubview:rowSpd];
            curY = CGRectGetMaxY(rowSpd.frame) + kGapSectionEnd;
        } else {
            static int silentBoneBinding;
            silentBoneBinding = (hitaimsilent == 2) ? 1 : 0; // 0=Head, 1=Neck
            [self _registerComboKey:AimbotComboKeySilentTargetMode
                            options:@[ ML("Closest to Player"), ML("Closest to Crosshair") ]
                            binding:&g_AimSilentTargetMode];
            [self _registerComboKey:AimbotComboKeySilentBone
                            options:@[ ML("Head"), ML("Neck") ]
                            binding:&silentBoneBinding];
            [self _registerSliderKey:AimbotSliderKeyFOV binding:&AimbotFOV];

            UIView *hdivS = [self _makeHorizontalDividerInWidth:dividerWidth];
            CGRect dvs = hdivS.frame; dvs.origin.x = PixelAlign(kInsetXDiv); dvs.origin.y = PixelAlign(curY + 2.0);
            hdivS.frame = dvs;
            [scroll addSubview:hdivS];
            curY = CGRectGetMaxY(hdivS.frame) + kGapAfterDivider;

            NSInteger idxSMode = ClampIndex(g_AimSilentTargetMode, 2);
            UIView *comboSMode = [self makeComboRowWithTitle:ML("Aim Mode")
                                                     options:[self _optionsForKey:AimbotComboKeySilentTargetMode]
                                                initialIndex:idxSMode
                                                    comboKey:AimbotComboKeySilentTargetMode];
            CGRect fs1 = comboSMode.frame; fs1.origin.y = PixelAlign(curY); comboSMode.frame = fs1;
            [scroll addSubview:comboSMode];
            curY = CGRectGetMaxY(comboSMode.frame) + kGapBetweenCombos;

            NSInteger idxSBone = ClampIndex(silentBoneBinding, 2);
            UIView *comboSBone = [self makeComboRowWithTitle:ML("Target Bone")
                                                     options:[self _optionsForKey:AimbotComboKeySilentBone]
                                                initialIndex:idxSBone
                                                    comboKey:AimbotComboKeySilentBone];
            CGRect fs2 = comboSBone.frame; fs2.origin.y = PixelAlign(curY); comboSBone.frame = fs2;
            [scroll addSubview:comboSBone];
            curY = CGRectGetMaxY(comboSBone.frame) + kGapAfterComboGrp;

            UIView *rowSFOV = [self makeFOVRowWithTitle:ML("FOV")
                                               minValue:1.0
                                               maxValue:360.0
                                                  step:1.0
                                                initial:AimbotFOV
                                              sliderKey:AimbotSliderKeyFOV
                                                 action:nil];
            CGRect rsf = rowSFOV.frame; rsf.origin.y = PixelAlign(curY); rowSFOV.frame = rsf;
            [scroll addSubview:rowSFOV];
            curY = CGRectGetMaxY(rowSFOV.frame) + kGapSectionEnd;
        }

        CGFloat contentH = MAX(scroll.bounds.size.height + 1.0, curY + 8.0);
        scroll.contentSize = CGSizeMake(scroll.bounds.size.width, PixelAlign(contentH));

    } else if (tab == MenuTabVisuals) {
        UIScrollView *scroll = [self _makeContentScrollBelowY:y inContainer:container];
        CGFloat curY = 0.0;

        [self _registerToggleKey:VisualsToggleKeyCircleFOV   binding:&Fov];
        [self _registerToggleKey:VisualsToggleKeyESPLine     binding:&ESPLine];
        [self _registerToggleKey:VisualsToggleKeyESPBox      binding:&ESPBox];
        [self _registerToggleKey:VisualsToggleKeyESPSkeleton binding:&ESPSkeleton];
        [self _registerToggleKey:VisualsToggleKeyESPHealth   binding:&ESPHealth];
        [self _registerToggleKey:VisualsToggleKeyESPName     binding:&ESPName];
        [self _registerToggleKey:VisualsToggleKeyESPEnemies  binding:&ESPEnemies];

        struct ESPToggleEntry {
            NSString *title;
            VisualsToggleKey key;
            bool *ptr;
        } espRows[] = {
            { ML("Circle FOV"),      VisualsToggleKeyCircleFOV,   &Fov         },
            { ML("Lines"),           VisualsToggleKeyESPLine,     &ESPLine     },
            { ML("Boxes"),           VisualsToggleKeyESPBox,      &ESPBox      },
            { ML("Skeleton"),        VisualsToggleKeyESPSkeleton, &ESPSkeleton },
            { ML("Health"),          VisualsToggleKeyESPHealth,   &ESPHealth   },
            { ML("Names"),           VisualsToggleKeyESPName,     &ESPName     },
            { ML("Enemies Counter"), VisualsToggleKeyESPEnemies,  &ESPEnemies  },
        };
        for (size_t i = 0; i < sizeof(espRows) / sizeof(espRows[0]); ++i) {
            UIView *row = [self makeCheckboxRowWithTitle:espRows[i].title
                                               toggleKey:espRows[i].key
                                               initialOn:(*espRows[i].ptr ? YES : NO)];
            CGRect f = row.frame;
            f.origin.y = PixelAlign(curY);
            row.frame = f;
            [scroll addSubview:row];
            curY = CGRectGetMaxY(row.frame) + kGapRow;
        }

        CGFloat contentH = MAX(scroll.bounds.size.height + 1.0, curY + 8.0);
        scroll.contentSize = CGSizeMake(scroll.bounds.size.width, PixelAlign(contentH));

    } else if (tab == MenuTabSettings) {
        UIScrollView *scroll = [self _makeContentScrollBelowY:y inContainer:container];
        CGFloat curY = 0.0;

        [self _registerToggleKey:SettingsToggleKeyStreamMode             binding:&StreamMode];
        [self _registerToggleKey:SettingsToggleKeyDisableEspInSpectator binding:&norenderespandaimbot];

        UIView *rowStreamMode = [self makeCheckboxRowWithTitle:ML("Stream Mode")
                                                     toggleKey:SettingsToggleKeyStreamMode
                                                     initialOn:(StreamMode ? YES : NO)];
        CGRect fStream = rowStreamMode.frame; fStream.origin.y = PixelAlign(curY); rowStreamMode.frame = fStream;
        [scroll addSubview:rowStreamMode];
        curY = CGRectGetMaxY(rowStreamMode.frame) + kGapRow;

        UIView *rowHideSpec = [self makeCheckboxRowWithTitle:ML("Hide on Spectate")
                                                   toggleKey:SettingsToggleKeyDisableEspInSpectator
                                                   initialOn:(norenderespandaimbot ? YES : NO)];
        CGRect fSpec = rowHideSpec.frame; fSpec.origin.y = PixelAlign(curY); rowHideSpec.frame = fSpec;
        [scroll addSubview:rowHideSpec];
        curY = CGRectGetMaxY(rowHideSpec.frame) + kGapBeforeDivider;

        UIView *hdiv = [self _makeHorizontalDividerInWidth:dividerWidth];
        CGRect dvf = hdiv.frame; dvf.origin.x = PixelAlign(kInsetXDiv); dvf.origin.y = PixelAlign(curY);
        hdiv.frame = dvf;
        [scroll addSubview:hdiv];
        curY = CGRectGetMaxY(hdiv.frame) + kGapAfterDivider;

        NSArray<NSString *> *langOptions = MoniteAvailableLanguageTitles();
        NSInteger langIdx = MoniteLanguageIndex();
        _languageIndexBinding = (int)langIdx;

        [self _registerComboKey:SettingsComboKeyLanguage
                        options:langOptions
                        binding:&_languageIndexBinding];
        UIView *comboLang = [self makeComboRowWithTitle:ML("Language")
                                                options:langOptions
                                           initialIndex:langIdx
                                               comboKey:SettingsComboKeyLanguage];
        CGRect fLang = comboLang.frame; fLang.origin.y = PixelAlign(curY); comboLang.frame = fLang;
        [scroll addSubview:comboLang];
        curY = CGRectGetMaxY(comboLang.frame) + kGapBetweenCombos;

        [self _registerComboKey:SettingsComboKeyPerformanceMode
                        options:@[ ML("Normal"), ML("High") ]
                        binding:&_performanceMode];
        NSInteger perfIdx = ClampIndex(_performanceMode, 2);
        UIView *comboPerf = [self makeComboRowWithTitle:ML("Performance Mode")
                                                options:[self _optionsForKey:SettingsComboKeyPerformanceMode]
                                           initialIndex:perfIdx
                                               comboKey:SettingsComboKeyPerformanceMode];
        CGRect fPerf = comboPerf.frame; fPerf.origin.y = PixelAlign(curY); comboPerf.frame = fPerf;
        [scroll addSubview:comboPerf];
        curY = CGRectGetMaxY(comboPerf.frame) + kGapBetweenCombos;

        NSArray<NSString *> *accentOptions = [self localizedAccentColorNames];
        [self _registerComboKey:SettingsComboKeyAccentColor
                        options:accentOptions
                        binding:&_accentIndexBinding];
        NSInteger accentIdx = ClampIndex(self.accentColorIndex, (NSInteger)accentOptions.count);
        UIView *comboAccent = [self makeComboRowWithTitle:ML("Accent Color")
                                                  options:accentOptions
                                             initialIndex:accentIdx
                                                 comboKey:SettingsComboKeyAccentColor];
        CGRect fAccent = comboAccent.frame; fAccent.origin.y = PixelAlign(curY); comboAccent.frame = fAccent;
        [scroll addSubview:comboAccent];
        curY = CGRectGetMaxY(comboAccent.frame) + kGapAfterComboGrp;

        UIView *hdiv2 = [self _makeHorizontalDividerInWidth:dividerWidth];
        CGRect dvf2 = hdiv2.frame; dvf2.origin.x = PixelAlign(kInsetXDiv); dvf2.origin.y = PixelAlign(curY);
        hdiv2.frame = dvf2;
        [scroll addSubview:hdiv2];
        curY = CGRectGetMaxY(hdiv2.frame) + kGapAfterDivider;

        UIView *rowSave = [self makeActionButtonRowWithTitle:ML("Save Settings")
                                                      action:@selector(_actionSaveSettings)];
        CGRect fs = rowSave.frame; fs.origin.y = PixelAlign(curY); rowSave.frame = fs;
        [scroll addSubview:rowSave];
        curY = CGRectGetMaxY(rowSave.frame) + kGapRow;

        UIView *rowRestore = [self makeActionButtonRowWithTitle:ML("Restore Settings")
                                                         action:@selector(_actionRestoreDefaults)];
        CGRect fr = rowRestore.frame; fr.origin.y = PixelAlign(curY); rowRestore.frame = fr;
        [scroll addSubview:rowRestore];
        curY = CGRectGetMaxY(rowRestore.frame) + kGapSectionEnd;

        CGFloat contentH = MAX(scroll.bounds.size.height + 1.0, curY + 8.0);
        scroll.contentSize = CGSizeMake(scroll.bounds.size.width, PixelAlign(contentH));

        self.noAnimations = (_performanceMode == 1);
        [self _applyPerformanceModeToToggles];
    }
}

@end
