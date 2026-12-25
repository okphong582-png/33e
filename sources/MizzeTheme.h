#pragma once
#import <UIKit/UIKit.h>
#import "../esp/drawing_view/ESPStyle.h"
static inline UIColor *MizzeMint(){return [UIColor colorWithRed:.48 green:.84 blue:1 alpha:1];}
static inline UIColor *MizzeBackground(){return [UIColor colorWithRed:.05 green:.075 blue:.12 alpha:.34];}
static inline UIColor *MizzeSurface(){return [UIColor colorWithWhite:1 alpha:.075];}
static inline UIColor *MizzeRaised(){return [UIColor colorWithWhite:1 alpha:.095];}
static inline UIColor *MizzeBorder(){return [UIColor colorWithWhite:1 alpha:.24];}
static inline UIColor *MizzeText(){return [UIColor colorWithWhite:.97 alpha:1];}
static inline UIColor *MizzeMuted(){return [UIColor colorWithWhite:.72 alpha:.92];}
static inline UIFont *MizzeFont(CGFloat size,UIFontWeight weight=UIFontWeightMedium){return [UIFont systemFontOfSize:size weight:weight];}
