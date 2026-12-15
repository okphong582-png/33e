// Menu+ActionButton.mm
#import "Menu+ActionButton.h"
#import "Menu+Internals.h" 
#import "Fonts.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "Menu+Theme.h"

@implementation Menu (ActionButton)

- (UIView *)makeActionButtonRowWithTitle:(NSString *)title action:(SEL)selector {
    CGFloat W    = self.contentView.bounds.size.width;
    CGFloat inset = 14.0;
    CGFloat rowH  = 42.0;

    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(inset, 0, W - 2*inset, rowH)];
    row.backgroundColor = [self dropdownPanelColor];
    row.layer.cornerRadius = rowH * 0.5;
    row.layer.masksToBounds = YES;
    if (@available(iOS 13.0, *)) row.layer.cornerCurve = kCACornerCurveContinuous;

    CGFloat hair = 1.5 / UIScreen.mainScreen.scale;
    row.layer.borderWidth = hair;
    row.layer.borderColor = [self dropdownStrokeColor].CGColor;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(18.0, 0, row.bounds.size.width - 36.0, rowH)];
    lbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    lbl.text = title;
    lbl.textColor = [self primaryTextColor];
    lbl.font = InterRegularFont(16.0);
    lbl.userInteractionEnabled = NO;
    [row addSubview:lbl];

    UIButton *tap = [UIButton buttonWithType:UIButtonTypeCustom];
    tap.frame = row.bounds;
    tap.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [tap addTarget:self action:selector forControlEvents:UIControlEventTouchUpInside];
    [row addSubview:tap];

    return row;
}

@end