// Menu+Utils.h
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

#define UIColorFromHex(hex) [UIColor colorWithRed:(((hex)>>16)&0xFF)/255.0 \
                                            green:(((hex)>>8)&0xFF)/255.0  \
                                             blue:((hex)&0xFF)/255.0       \
                                            alpha:1.0]

CGFloat PixelAlign(CGFloat v);
NSInteger ClampIndex(NSInteger idx, NSInteger max);

UIView * _Nullable DirectSubviewWithTag(UIView * _Nonnull host, NSInteger tag);

NS_ASSUME_NONNULL_END
