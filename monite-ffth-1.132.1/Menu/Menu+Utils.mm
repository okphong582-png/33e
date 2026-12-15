// Menu+Utils.mm
#import "Menu+Utils.h"

CGFloat PixelAlign(CGFloat v) {
    CGFloat s = UIScreen.mainScreen.scale;
    return round(v * s) / s;
}
NSInteger ClampIndex(NSInteger idx, NSInteger max) {
    if (max <= 0) return 0;
    if (idx < 0) return 0;
    if (idx >= max) return max - 1;
    return idx;
}
UIView *DirectSubviewWithTag(UIView *host, NSInteger tag) {
    for (UIView *s in host.subviews) if (s.tag == tag) return s;
    return nil;
}
