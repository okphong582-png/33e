#pragma once
#import <UIKit/UIKit.h>
#import "../esp/drawing_view/ESPStyle.h"
static inline UIColor *MizzeMint(){return [UIColor colorWithWhite:.93 alpha:1];}
static inline UIColor *MizzeBackground(){return [UIColor colorWithWhite:.035 alpha:.97];}
static inline UIColor *MizzeSurface(){return [UIColor colorWithWhite:.05 alpha:1];}
static inline UIColor *MizzeRaised(){return [UIColor colorWithWhite:.085 alpha:1];}
static inline UIColor *MizzeBorder(){return [UIColor colorWithWhite:1 alpha:.14];}
static inline UIColor *MizzeText(){return [UIColor colorWithWhite:.93 alpha:1];}
static inline UIColor *MizzeMuted(){return [UIColor colorWithWhite:.53 alpha:1];}
static inline UIFont *MizzeFont(CGFloat size,UIFontWeight weight=UIFontWeightMedium){return [UIFont systemFontOfSize:size weight:weight];}
