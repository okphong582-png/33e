#pragma once
#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#include <stdint.h>
#include <math.h>
#include <os/lock.h>

typedef struct { float x, y, z; } Vec3;
typedef struct { float x, y, z, w; } Quat;
typedef struct { void* k; void* m; int32_t len; uint16_t c[1]; } ILStr;

static inline Vec3 V3_Sub(Vec3 a, Vec3 b) { return (Vec3){a.x-b.x, a.y-b.y, a.z-b.z}; }
static inline float V3_Len(Vec3 v) { return sqrtf(v.x*v.x + v.y*v.y + v.z*v.z); }

static inline BOOL IsValidPtr(uintptr_t p) {
    return (p >= 0x100000000ULL && p <= 0x4000000000ULL && (p & 0x3) == 0);
}

static inline BOOL IsValidVec3(Vec3 v) {
    return (isfinite(v.x) && isfinite(v.y) && isfinite(v.z) &&
            !(v.x == 0.0f && v.y == 0.0f && v.z == 0.0f) &&
            fabsf(v.x) < 10000.0f && fabsf(v.y) < 10000.0f && fabsf(v.z) < 10000.0f);
}

typedef NS_ENUM(NSInteger, AimBodyPart) {
    AimBodyPartHead = 0, AimBodyPartNeck = 1, AimBodyPartBody = 2
};

@interface ESPTarget : NSObject
@property (nonatomic, assign) CGPoint footScreen;
@property (nonatomic, assign) CGPoint headScreen;
@property (nonatomic, assign) CGPoint renderFoot;
@property (nonatomic, assign) CGPoint renderHead;
@property (nonatomic, assign) float distance;
@property (nonatomic, copy)   NSString *name;
@property (nonatomic, assign) float hpRatio;
@property (nonatomic, assign) BOOL isBot;
@property (nonatomic, assign) BOOL isKnocked;
@property (nonatomic, assign) BOOL isTarget;
@property (nonatomic, assign) BOOL hasValidPos;
@property (nonatomic, assign) BOOL isGhost;
@property (nonatomic, assign) BOOL renderInit;
@property (nonatomic, assign) NSTimeInterval lastSeen;
@property (nonatomic, assign) Vec3 refPos;
@property (nonatomic, assign) NSTimeInterval lastMoveTime;
@property (nonatomic, assign) int cachedMaxHp;
@property (nonatomic, assign) int cachedHp;
@property (nonatomic, assign) NSTimeInterval hpLastPoll;
@property (nonatomic, assign) BOOL isTeammate;
@property (nonatomic, assign) BOOL teamCached;
@property (nonatomic, assign) Vec3 cachedHeadWS;
@property (nonatomic, assign) NSTimeInterval headLastPoll;
@property (nonatomic, assign) BOOL headCached;
@property (nonatomic, assign) BOOL cachedSitting;
@property (nonatomic, assign) NSTimeInterval sitLastPoll;
@property (nonatomic, assign) BOOL sitCached;
@property (nonatomic, assign) BOOL losCached;
@property (nonatomic, assign) NSTimeInterval losLastPoll;
@end

@interface ESPLayer : UIView
@property (nonatomic, strong) NSDictionary<NSNumber*, ESPTarget*> *targets;
@property (nonatomic, strong) NSString *countText;
@property (nonatomic, assign) BOOL showLine, showBox, showName, showDist, showHp, showAimFov;
@end

@interface ModMenuWindow : UIWindow
@property (nonatomic, strong) UIView *menuView;
@property (nonatomic, strong) UIButton *floatingBtn;
@property (nonatomic, strong) UISegmentedControl *tabControl;
@property (nonatomic, strong) UIScrollView *espView, *aimView, *miscView;
@property (nonatomic, strong) UIButton *speedfireBtn, *speedBtn, *noReloadBtn, *noRecoilBtn;
@property (nonatomic, strong) UIButton *straightBulletBtn;
@property (nonatomic, strong) UISegmentedControl *aimModeSegment, *aimBoneSegment;
@property (nonatomic, strong) UISlider *speedfireSlider, *speedSlider;
@property (nonatomic, strong) UILabel *speedfireLbl, *speedLbl;
@property (nonatomic, strong) UIButton *checkESP, *espBoxBtn, *espLineBtn, *espNameBtn, *espDistBtn, *espHpBtn, *espCountBtn, *espBotBtn;
@property (nonatomic, strong) UIButton *silentAimBtn, *skipKnockedBtn, *wallCheckBtn;
@property (nonatomic, strong) UIButton *resetGuestBtn;
@property (nonatomic, strong) UISegmentedControl *bodyPartSegment;
@property (nonatomic, strong) UISlider *fovSlider, *hsRateSlider, *espDistSlider;
@property (nonatomic, strong) ESPLayer *espLayer;
- (void)tickESP;
@end

extern uintptr_t g_base;
extern BOOL g_master, g_box, g_line, g_count, g_name, g_dist, g_hp, g_bot;
extern BOOL g_silentAim;
extern float g_fov;
extern float g_silentHSRate;
extern AimBodyPart g_aimBodyPart;
extern BOOL g_skipKnocked;
extern BOOL g_wallCheck;
extern BOOL g_resetGuest;
extern BOOL g_speedfire, g_speed, g_noReload, g_noRecoil;
extern BOOL g_aimHead, g_aimNeck, g_straightBullet;
extern volatile uintptr_t g_vecTargetPawn;
extern volatile int g_vecBodyPart;
extern float g_speedfireLevel, g_speedLevel;
extern float g_maxDist;
extern float g_uScreenW, g_uScreenH;
extern os_unfair_lock g_lock;
extern NSMutableDictionary<NSNumber*, ESPTarget*> *g_targets;
extern volatile BOOL g_inMatch;
extern volatile BOOL g_localAlive;
extern int g_recoveryFrames;
extern BOOL g_isActivated;

void  startPolling(void);
void  tryFindUnity(void);
void  StartSilentAimThread(void);
void  ResetGuestAccount(void);