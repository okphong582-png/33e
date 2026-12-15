// SliderRowControl.h
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SliderRowControl : UIControl

@property (nonatomic, strong, readonly) UIView  *track;
@property (nonatomic, strong, readonly) UIView  *fill;
@property (nonatomic, strong, readonly) UIView  *thumb;

@property (nonatomic, assign, readonly) CGFloat minValue;
@property (nonatomic, assign, readonly) CGFloat maxValue;
@property (nonatomic, assign, readonly) CGFloat step;
@property (nonatomic, assign, readonly) CGFloat value;

@property (nonatomic, assign) NSInteger sliderKey;
@property (nonatomic, strong) UIColor *accentColor;
@property (nonatomic, strong) UIColor *trackColor;

@property (nonatomic, copy, nullable) NSString* (^formatValue)(CGFloat v);
@property (nonatomic, copy, nullable) void (^externalValueSink)(NSString *text);
@property (nonatomic, assign) BOOL animationsEnabled;

- (instancetype)initWithFrame:(CGRect)frame
                     minValue:(CGFloat)min
                     maxValue:(CGFloat)max
                         step:(CGFloat)step
                        value:(CGFloat)value
                  accentColor:(UIColor * _Nullable)accent
                   trackColor:(UIColor * _Nullable)track NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;
- (instancetype)initWithFrame:(CGRect)frame NS_UNAVAILABLE;

- (void)setValue:(CGFloat)value animated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
