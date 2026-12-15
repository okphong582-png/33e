// Menu+SliderRow.mm 
#import "Menu+SliderRow.h"
#import "Menu+Internals.h"
#import "Menu+Theme.h"
#import "SliderRowControl.h"
#import "Fonts.h"
#import <QuartzCore/QuartzCore.h>

static inline CGFloat UI_RowH(void)   { return 34.0; }
static inline CGFloat UI_InsetX(void) { return 14.0; }
static inline CGFloat UI_Hair(void)   { return 1.5 / UIScreen.mainScreen.scale; }

@implementation Menu (SliderRow)

- (UIView *)makeSliderRowWithTitle:(NSString *)titleText
                          minValue:(CGFloat)min
                          maxValue:(CGFloat)max
                              step:(CGFloat)step
                           initial:(CGFloat)initial
                         sliderKey:(NSInteger)sliderKey
                            action:(SEL)selector
                            format:(NSString* _Nullable (^ _Nullable)(CGFloat v))format
{
    CGFloat W    = self.contentView.bounds.size.width;
    CGFloat rowW = W - 2.0 * UI_InsetX();
    CGFloat rowH = UI_RowH();
    CGFloat gapY = 4.0;
    CGFloat titleH = 18.0;

    UIView *group = [[UIView alloc] initWithFrame:CGRectMake(UI_InsetX(), 0, rowW, titleH + gapY + rowH)];
    group.backgroundColor = UIColor.clearColor;
    group.userInteractionEnabled = YES;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, rowW, titleH)];
    title.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    title.text = titleText;
    title.textColor = [self primaryTextColor];
    title.font = InterRegularFont(15.0);
    title.userInteractionEnabled = NO;
    title.lineBreakMode = NSLineBreakByTruncatingTail;
    [group addSubview:title];

    UILabel *valueLbl = [[UILabel alloc] initWithFrame:CGRectZero];
    valueLbl.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    valueLbl.textAlignment = NSTextAlignmentLeft;
    valueLbl.font = InterSemiBoldFont(13.0);
    valueLbl.textColor = [self accentColor];
    valueLbl.userInteractionEnabled = NO;
    valueLbl.lineBreakMode = NSLineBreakByClipping;
    valueLbl.adjustsFontSizeToFitWidth = YES;
    valueLbl.minimumScaleFactor = 0.8;
    [group addSubview:valueLbl];

    NSString *initialText = nil;
    if (format) {
        initialText = format(initial);
    } else {
        initialText = [NSString stringWithFormat:@"(%.2f)", initial];
    }
    valueLbl.text = initialText;

    CGFloat maxValueWidth   = 80.0;
    CGFloat gapTitleValue   = 6.0;

    CGSize valSize = [initialText boundingRectWithSize:CGSizeMake(CGFLOAT_MAX, titleH)
                                               options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                                            attributes:@{ NSFontAttributeName: valueLbl.font }
                                               context:nil].size;
    CGFloat valW = MIN(ceil(valSize.width) + 4.0, maxValueWidth);

    CGFloat availableForTitle = MAX(0.0, rowW - gapTitleValue - valW);

    CGSize titleSize = [titleText boundingRectWithSize:CGSizeMake(CGFLOAT_MAX, titleH)
                                               options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                                            attributes:@{ NSFontAttributeName: title.font }
                                               context:nil].size;
    CGFloat titleW = MIN(ceil(titleSize.width), availableForTitle);

    CGRect tFrame = title.frame;
    tFrame.size.width  = titleW;
    tFrame.size.height = titleH;
    title.frame = tFrame;

    CGRect vFrame = CGRectMake(CGRectGetMaxX(title.frame) + gapTitleValue,
                               0,
                               valW,
                               titleH);
    valueLbl.frame = vFrame;

    CGFloat yRow = CGRectGetMaxY(title.frame) + gapY;
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, yRow, rowW, rowH)];
    row.tag = kTagToggleRowBase + sliderKey;
    row.backgroundColor = [self dropdownPanelColor];
    row.layer.cornerRadius = rowH * 0.5;
    row.layer.masksToBounds = YES;
    if (@available(iOS 13.0, *)) row.layer.cornerCurve = kCACornerCurveContinuous;
    row.layer.borderWidth = UI_Hair();
    row.layer.borderColor = [self dropdownStrokeColor].CGColor;
    [group addSubview:row];

    UIColor *trackNeutral = [[self dropdownStrokeColor] colorWithAlphaComponent:0.45];
    CGRect sliderFrame = UIEdgeInsetsInsetRect(row.bounds, UIEdgeInsetsMake(0, 12.0, 0, 12.0));
    SliderRowControl *slider = [[SliderRowControl alloc]
        initWithFrame:sliderFrame
        minValue:min
        maxValue:max
        step:step
        value:initial
        accentColor:[self accentColor]
        trackColor:trackNeutral];

    slider.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    slider.animationsEnabled = !self.noAnimations;
    slider.sliderKey = sliderKey;

    __weak UILabel *wLbl = valueLbl;
    slider.formatValue = format;
    slider.externalValueSink = ^(NSString *txt){
        wLbl.text = txt;
    };

    if (!format) {
        wLbl.text = initialText;
    }

    if (selector && [self respondsToSelector:selector]) {
        [slider addTarget:self action:selector forControlEvents:UIControlEventValueChanged];
    } else {
        [slider addTarget:self action:@selector(_sliderValueChanged:) forControlEvents:UIControlEventValueChanged];
    }

    [row addSubview:slider];
    return group;
}

- (UIView *)makeFOVRowWithTitle:(NSString *)titleText
                       minValue:(CGFloat)min
                       maxValue:(CGFloat)max
                           step:(CGFloat)step
                        initial:(CGFloat)initial
                      sliderKey:(NSInteger)sliderKey
                         action:(SEL)selector
{
    NSString* (^fmt)(CGFloat) = ^NSString* (CGFloat v) {
        return [NSString stringWithFormat:@"(%.0f°)", v];
    };

    return [self makeSliderRowWithTitle:titleText
                               minValue:min
                               maxValue:max
                                   step:step
                                initial:initial
                              sliderKey:sliderKey
                                 action:selector
                                 format:fmt];
}

@end
