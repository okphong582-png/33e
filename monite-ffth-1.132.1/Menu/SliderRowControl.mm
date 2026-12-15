// SliderRowControl.mm 
#import "SliderRowControl.h"
#import <QuartzCore/QuartzCore.h>
#import <float.h>

static const CGFloat kPadX      = 18.0;
static const CGFloat kTrackH    = 4.0;
static const CGFloat kThumbSize = 18.0;
static const CGFloat kHitSlopY  = 22.0;

@interface SliderRowControl () {
    UIImpactFeedbackGenerator *_h;
    __weak UIScrollView *_hostScroll;
    CADisplayLink *_dl;
    CFTimeInterval _t0, _dur;
    CGFloat _fromV, _toV;
    BOOL _isTracking;
}
@property (nonatomic, strong, readwrite) UIView  *track;
@property (nonatomic, strong, readwrite) UIView  *fill;
@property (nonatomic, strong, readwrite) UIView  *thumb;
@property (nonatomic, assign, readwrite) CGFloat minValue;
@property (nonatomic, assign, readwrite) CGFloat maxValue;
@property (nonatomic, assign, readwrite) CGFloat step;
@property (nonatomic, assign, readwrite) CGFloat value;
@end

@implementation SliderRowControl

- (instancetype)initWithFrame:(CGRect)frame
                     minValue:(CGFloat)min
                     maxValue:(CGFloat)max
                         step:(CGFloat)step
                        value:(CGFloat)value
                  accentColor:(UIColor *)accent
                   trackColor:(UIColor *)track
{
    if (!(self = [super initWithFrame:frame])) return nil;
    self.multipleTouchEnabled = NO;
    self.exclusiveTouch = YES;
    self.animationsEnabled = YES;

    if (@available(iOS 10.0, *)) {
        _h = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    }

    self.minValue = min;
    self.maxValue = max;
    self.step     = (step > 0 ? step : 0.01);
    self.value    = fmin(fmax(value, min), max);

    if (@available(iOS 13.0, *)) {
        self.trackColor  = track  ?: [UIColor separatorColor];
        self.accentColor = accent ?: [UIColor systemBlueColor];
    } else {
        self.trackColor  = track  ?: [UIColor colorWithWhite:0.75 alpha:1.0];
        self.accentColor = accent ?: [UIColor blueColor];
    }

    UIView *trackV = [[UIView alloc] initWithFrame:CGRectZero];
    trackV.userInteractionEnabled = NO;
    trackV.backgroundColor = self.trackColor;
    trackV.layer.cornerRadius = kTrackH * 0.5;
    trackV.layer.masksToBounds = YES;
    trackV.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [self addSubview:trackV];
    self.track = trackV;

    UIView *fillV = [[UIView alloc] initWithFrame:CGRectZero];
    fillV.userInteractionEnabled = NO;
    fillV.backgroundColor = self.accentColor;
    fillV.layer.cornerRadius = kTrackH * 0.5;
    fillV.layer.masksToBounds = YES;
    fillV.autoresizingMask = UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [self addSubview:fillV];
    self.fill = fillV;

    UIView *thumbV = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kThumbSize, kThumbSize)];
    thumbV.userInteractionEnabled = NO;
    thumbV.backgroundColor = self.accentColor;
    thumbV.layer.cornerRadius = kThumbSize * 0.5;
    thumbV.layer.masksToBounds = NO;
    thumbV.layer.shadowOpacity = 0.0;
    thumbV.layer.shadowRadius  = 0.0;
    thumbV.layer.shadowOffset  = CGSizeZero;
    [self addSubview:thumbV];
    self.thumb = thumbV;

    [self _layoutTrackThumb];
    [self _applyVisualsAnimated:NO];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self _layoutTrackThumb];
    [self _applyVisualsAnimated:NO];
}

- (void)_layoutTrackThumb {
    CGFloat W = self.bounds.size.width;
    CGFloat H = self.bounds.size.height;
    CGFloat trackY = floor((H - kTrackH) * 0.5);
    self.track.frame = CGRectMake(kPadX, trackY, W - 2*kPadX, kTrackH);
    self.track.layer.cornerRadius = kTrackH * 0.5;
}

- (CGFloat)_xForValue:(CGFloat)v {
    CGFloat tMin = CGRectGetMinX(self.track.frame);
    CGFloat tMax = CGRectGetMaxX(self.track.frame);
    CGFloat p = (v - self.minValue) / fmax(FLT_EPSILON, (self.maxValue - self.minValue));
    p = fmin(fmax(p, 0.0), 1.0);
    return tMin + p * (tMax - tMin);
}

- (CGFloat)_snap:(CGFloat)v {
    if (self.step <= 0) return v;
    CGFloat k = round((v - self.minValue) / self.step);
    return fmin(fmax(self.minValue + k * self.step, self.minValue), self.maxValue);
}

- (void)_applyVisualsAnimated:(BOOL)animated {
    CGFloat tMin = CGRectGetMinX(self.track.frame);
    CGFloat trackY = CGRectGetMinY(self.track.frame);
    CGFloat x = [self _xForValue:self.value];

    void (^apply)(void) = ^{
        self.fill.frame   = CGRectMake(tMin, trackY, MAX(0, x - tMin), kTrackH);
        self.thumb.center = CGPointMake(x, trackY + kTrackH/2.0);
    };

    BOOL doAnim = animated && self.animationsEnabled && !_isTracking;
    if (doAnim) {
        [UIView animateWithDuration:0.16 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:0.5 options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionCurveEaseInOut animations:apply completion:nil];
    } else {
        apply();
    }
}

- (void)_stopTween { [_dl invalidate]; _dl = nil; }

- (void)_tick:(CADisplayLink *)dl {
    CFTimeInterval t = CACurrentMediaTime() - _t0;
    CGFloat u = (CGFloat)fmin(fmax(t/_dur, 0.0), 1.0);
    u = 1.0 - powf(1.0 - u, 3.0);
    CGFloat v = _fromV + ( _toV - _fromV ) * u;
    if (self.externalValueSink) {
        NSString *txt = self.formatValue ? self.formatValue(v) : [NSString stringWithFormat:@"%.2f", v];
        self.externalValueSink(txt);
    }
    if (u >= 1.0) [self _stopTween];
}

- (void)_animateValueNumberFrom:(CGFloat)from to:(CGFloat)to {
    if (!self.animationsEnabled || _isTracking) { [self _stopTween]; return; }
    [self _stopTween];
    _fromV = from; _toV = to; _dur = 0.18; _t0 = CACurrentMediaTime();
    _dl = [CADisplayLink displayLinkWithTarget:self selector:@selector(_tick:)];
    [_dl addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)setValue:(CGFloat)value animated:(BOOL)animated {
    CGFloat nv = [self _snap:fmin(fmax(value, self.minValue), self.maxValue)];
    if (fabs(nv - self.value) < FLT_EPSILON) return;
    CGFloat old = self.value;
    self.value = nv;

    if (self.externalValueSink) {
        if (animated && self.animationsEnabled && !_isTracking) {
            [self _animateValueNumberFrom:old to:nv];
        } else {
            NSString *txt = self.formatValue ? self.formatValue(nv) : [NSString stringWithFormat:@"%.2f", nv];
            self.externalValueSink(txt);
        }
    }

    if (@available(iOS 10.0, *)) { [_h impactOccurred]; [_h prepare]; }
    [self _applyVisualsAnimated:(animated && self.animationsEnabled && !_isTracking)];
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    _isTracking = YES;
    if (!_hostScroll) {
        UIView *v = self.superview; while (v && ![v isKindOfClass:UIScrollView.class]) v = v.superview;
        _hostScroll = (UIScrollView *)v;
    }
    if (_hostScroll) _hostScroll.scrollEnabled = NO;

    CGPoint p = [touch locationInView:self];
    CGFloat tMin = CGRectGetMinX(self.track.frame);
    CGFloat tMax = CGRectGetMaxX(self.track.frame);
    CGFloat ratio = fmin(fmax((p.x - tMin) / (tMax - tMin), 0.0), 1.0);
    CGFloat v = self.minValue + ratio * (self.maxValue - self.minValue);
    [self setValue:v animated:NO];
    return YES;
}

- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    CGPoint p = [touch locationInView:self];
    CGFloat tMin = CGRectGetMinX(self.track.frame);
    CGFloat tMax = CGRectGetMaxX(self.track.frame);
    CGFloat ratio = fmin(fmax((p.x - tMin) / (tMax - tMin), 0.0), 1.0);
    CGFloat v = self.minValue + ratio * (self.maxValue - self.minValue);
    [self setValue:v animated:NO];
    return YES;
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    _isTracking = NO;
    [self setValue:self.value animated:YES];
    if (_hostScroll) _hostScroll.scrollEnabled = YES;
    [super endTrackingWithTouch:touch withEvent:event];
}

- (void)cancelTrackingWithEvent:(UIEvent *)event {
    _isTracking = NO;
    if (_hostScroll) _hostScroll.scrollEnabled = YES;
    [super cancelTrackingWithEvent:event];
}

- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)event {
    CGRect hit = CGRectInset(self.track.frame, -24.0, -kHitSlopY);
    hit = CGRectUnion(hit, CGRectInset(self.thumb.frame, -14.0, -14.0));
    hit = CGRectUnion(hit, CGRectInset(self.bounds, 0.0, -kHitSlopY));
    return CGRectContainsPoint(hit, p);
}

@end