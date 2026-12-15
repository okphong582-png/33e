#ifndef ESP_H
#define ESP_H

const float PI = 3.141592653589793f;
#define RAD2DEG(x) ((float)(x) * (180.f / PI))
#define DEG2RAD(x) ((float)(x) * (PI / 180.f))
#import <Foundation/Foundation.h>
#import <os/lock.h>
#import <sys/stat.h>
#import <fcntl.h>
#import <unistd.h>
#include <cmath>
#include <unordered_map>
#include <unordered_set>
#include <vector>
#include <string>
#include <UIKit/UIKit.h>
#include <algorithm>

#include "obfuscate.h"
#include "globals.h"
#include "GameEnums.hpp"
#import "Menu/Menu+Theme.h"
#include "Functions.h"

#pragma once
#include <cstdint>
#include <cstring> 
#include <cmath>

#ifdef __OBJC__
#import <QuartzCore/QuartzCore.h> 
#endif

inline float clamp(float value, float min, float max) {
    return value < min ? min : (value > max ? max : value);
}

bool ESPEnable = false, ESPLine = false, ESPBox = false, ESP2DBox = false, ESP3DBox = false, ESP3DBox2 = false, Fov = false;
bool ESPCount = false, ESPArrow = false, ESPArrow2 = false, ESPHealth = false, ESPHealth2 = false, ESPName = false;
bool ESPOutline = false, ESPDistance = false, ESPDistance2 = false, RS = false;

float sliderDistanceValue = 300.0f;
float AimbotFOV = 90.0f;
int AimCheck = 0;
int AimType = 0;
int AimWhen = 1;
bool Aimbot = false;
float AimDis = 150.0f;
bool Enable = true;
bool isAiming = false;
bool IgnoreBots = false;
int AimMode = 1;
bool IgnoreKnocked = false;
bool OnlyVisibleEnemies = false;
int AimTarget = 0;
bool ESPSkeleton = false;
bool SilentAim = false;
bool LimitToFOV = false;
bool enableESP = false;
float AimSpeed = 1.0f;
float colorVisible[4]   = { 0.8f, 0.498f, 1.0f, 1.0f };
float colorInvisible[4] = { 0.8f, 0.498f, 1.0f, 1.0f };
bool ESPEnemies = false;
bool _ignorefreezeenemies = false;
bool _ignoreenemiesinvehicle = false;
bool aimkillenable = false;
bool istelekill = false;
bool norenderespandaimbot = false;
bool AimKill = false;
bool SowDamage = true;
bool autochangeweapon = false;
bool POFFNNMOOBM = false;
int GDKLMFLNNGM = 0;
bool isfly = false;
bool isBigHead = false;
bool dash = false;
bool BackJump = false;
float FlyautoSpeed;
bool enemyVisibilityOverride = false;
bool isbackjump = false;

    void* DamageInfo;
    clock_t AimDelay;
    int AimFPS = (1000000 / 50);


static UIWindow     *ESP_Window       = nil;
UIView              *ESP_Host         = nil;
static CAShapeLayer *ESP_Shape        = nil;
static CAShapeLayer *ESP_FillShape    = nil;
static CAShapeLayer *ESP_AccentShape  = nil;
static CAShapeLayer *ESP_HealthShape  = nil;
static CATextLayer  *ESP_EnemiesLabel = nil;
static CAShapeLayer *ESP_FOVShape     = nil;

extern UIFont *SpaceMonoRegularFont(CGFloat size);
extern UIFont *SpaceMonoBoldFont(CGFloat size);
extern UIFont *InterSemiBoldFont(CGFloat size);
extern UIFont *InterRegularFont(CGFloat size);

static std::unordered_map<void*, CATextLayer*> nameLayers;
static std::unordered_map<void*, CAShapeLayer*> healthLayers; // reservado se quiser cachear por inimigo depois

UIColor *panelAccentColor = nil;
extern void _ApplyStreamMaskIfNeeded(void);

static int ESPThrottleFrames = 1;
static int ESPMaxEnemies = 64;
static bool ESPConfigured = false;

static inline void ESPConfigurePerformanceProfile(void) {
    if (ESPConfigured) return;
    NSInteger maxFPS = 60;
    if (@available(iOS 10.3, *)) {
        maxFPS = UIScreen.mainScreen.maximumFramesPerSecond;
    }
    if (maxFPS >= 120) {
        ESPThrottleFrames = 1;
        ESPMaxEnemies = 128;
    } else if (maxFPS >= 60) {
        ESPThrottleFrames = 2;
        ESPMaxEnemies = 64;
    } else {
        ESPThrottleFrames = 3;
        ESPMaxEnemies = 48;
    }
    ESPConfigured = true;
}
void ESPUpdateAccentColor(void) {
    UIColor *acc = MoniteAccentColor();
    if (ESP_FOVShape)    ESP_FOVShape.strokeColor    = acc.CGColor;
    if (ESP_AccentShape) ESP_AccentShape.strokeColor = acc.CGColor;
}

static inline void ESPOverlaySyncFrames(UIView *menuTopView) {
    if (!ESP_Host || !menuTopView.superview) return;

    UIView *parent = menuTopView.superview;
    ESP_Host.frame = parent.bounds;

    CGRect B = ESP_Host.bounds;
    if (ESP_Shape)       ESP_Shape.frame       = B;
    if (ESP_FillShape)   ESP_FillShape.frame   = B;
    if (ESP_FOVShape)    ESP_FOVShape.frame    = B;
    if (ESP_AccentShape) ESP_AccentShape.frame = B;
    if (ESP_HealthShape) ESP_HealthShape.frame = B;
    if (ESP_EnemiesLabel)
        ESP_EnemiesLabel.frame = (CGRect){ .origin = {0, 30.0}, .size = { B.size.width, 32.0 } };

    // Garantir ordem do FOV
    if (ESP_FOVShape) {
        [ESP_FOVShape removeFromSuperlayer];
        NSUInteger idx = 2;
        NSArray<CALayer*> *subs = ESP_Host.layer.sublayers;
        if (subs.count >= idx) {
            [ESP_Host.layer insertSublayer:ESP_FOVShape atIndex:idx];
        } else {
            [ESP_Host.layer addSublayer:ESP_FOVShape];
        }
    }

    [parent insertSubview:ESP_Host belowSubview:menuTopView];

    _ApplyStreamMaskIfNeeded();
}

inline void ESPEnsureOverlayBelowMenuView(UIWindow *menuWindow, UIView *menuTopView) {
    if (ESP_Shape && ESP_Host) { ESPOverlaySyncFrames(menuTopView); return; }

    dispatch_async(dispatch_get_main_queue(), ^{
        if (!menuWindow || !menuTopView) return;
        ESPConfigurePerformanceProfile();

        UIView *menuParent = menuTopView.superview;
        if (!menuParent) return;

        if (!ESP_Host) {
            UIView *hostView = [[UIView alloc] initWithFrame:menuParent.bounds];
            hostView.backgroundColor = UIColor.clearColor;
            hostView.userInteractionEnabled = NO;
            hostView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            hostView.layer.shouldRasterize = YES;
            hostView.layer.rasterizationScale = UIScreen.mainScreen.scale;

            [menuParent insertSubview:hostView belowSubview:menuTopView];
            ESP_Host = hostView;

            _ApplyStreamMaskIfNeeded();
        } else {
            [menuParent insertSubview:ESP_Host belowSubview:menuTopView];
            ESP_Host.frame = menuParent.bounds;
            _ApplyStreamMaskIfNeeded();
        }

        // Shapes básicos podem nascer aqui; detalhes de cor/paths são geridos em ESPRun
        if (!ESP_Shape) {
            ESP_Shape = [CAShapeLayer layer];
            ESP_Shape.fillColor = nil;
            ESP_Shape.strokeColor = [UIColor whiteColor].CGColor;
            ESP_Shape.lineWidth = 0.5;
            ESP_Shape.lineJoin = kCALineJoinMiter;
            ESP_Shape.contentsScale = UIScreen.mainScreen.scale;
            ESP_Shape.shouldRasterize = YES;
            ESP_Shape.rasterizationScale = UIScreen.mainScreen.scale;
            [ESP_Host.layer addSublayer:ESP_Shape];
        }

        if (!ESP_FillShape) {
            ESP_FillShape = [CAShapeLayer layer];
            ESP_FillShape.fillColor = [UIColor colorWithRed:6/255.0
                                                      green:9/255.0
                                                       blue:14/255.0
                                                      alpha:1.0].CGColor;
            ESP_FillShape.strokeColor = nil;
            ESP_FillShape.contentsScale = UIScreen.mainScreen.scale;
            [ESP_Host.layer addSublayer:ESP_FillShape];
        }

        if (!ESP_AccentShape) {
            ESP_AccentShape = [CAShapeLayer layer];
            ESP_AccentShape.fillColor = nil;
            CGFloat r=1, g=0.5, b=1, a=1;
            UIColor *acc = MoniteAccentColor();
            if ([acc getRed:&r green:&g blue:&b alpha:&a]) {
                ESP_AccentShape.strokeColor = acc.CGColor;
            } else {
                ESP_AccentShape.strokeColor = [UIColor colorWithRed:r green:g blue:b alpha:a].CGColor;
            }
            ESP_AccentShape.lineWidth = 1.0;
            ESP_AccentShape.contentsScale = UIScreen.mainScreen.scale;
            [ESP_Host.layer addSublayer:ESP_AccentShape];
        }

        if (!ESP_HealthShape) {
            ESP_HealthShape = [CAShapeLayer layer];
            ESP_HealthShape.fillColor   = [UIColor colorWithRed:6/255.0
                                                          green:9/255.0
                                                           blue:14/255.0
                                                          alpha:0.8].CGColor;
            ESP_HealthShape.strokeColor = [UIColor blackColor].CGColor;
            ESP_HealthShape.lineWidth   = 0.5;
            ESP_HealthShape.contentsScale = UIScreen.mainScreen.scale;
            ESP_HealthShape.shouldRasterize = YES;
            ESP_HealthShape.rasterizationScale = UIScreen.mainScreen.scale;
            [ESP_Host.layer addSublayer:ESP_HealthShape];
        }

        if (!ESP_EnemiesLabel) {
            ESP_EnemiesLabel = [CATextLayer layer];
            ESP_EnemiesLabel.contentsScale   = UIScreen.mainScreen.scale;
            ESP_EnemiesLabel.alignmentMode   = kCAAlignmentCenter;
            ESP_EnemiesLabel.truncationMode  = kCATruncationEnd;
            ESP_EnemiesLabel.backgroundColor = UIColor.clearColor.CGColor;
            ESP_EnemiesLabel.hidden          = YES;
            NSDictionary *attrs = @{
                NSFontAttributeName: InterSemiBoldFont(18.0),
                NSForegroundColorAttributeName: [UIColor redColor]
            };
            ESP_EnemiesLabel.string = [[NSAttributedString alloc] initWithString:@"" attributes:attrs];
            ESP_EnemiesLabel.shouldRasterize = YES;
            ESP_EnemiesLabel.rasterizationScale = UIScreen.mainScreen.scale;
            [ESP_Host.layer addSublayer:ESP_EnemiesLabel];
        }

        ESPOverlaySyncFrames(menuTopView);
        _ApplyStreamMaskIfNeeded();
    });
}

static inline void PathAddRect(CGMutablePathRef path, CGRect r) {
    CGPathAddRect(path, NULL, r);
}
static inline void PathAddLine(CGMutablePathRef path, CGPoint a, CGPoint b) {
    CGPathMoveToPoint(path, NULL, a.x, a.y);
    CGPathAddLineToPoint(path, NULL, b.x, b.y);
}

Vector2 world2screen_i(Vector3 pos) {
    auto cam = get_main();
    if (!cam) return {0, 0};

    Vector3 worldPoint = WorldToViewpoint(cam, pos, 2);
    Vector3 location;

    CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
    CGFloat screenHeight = [UIScreen mainScreen].bounds.size.height;

    location.x = screenWidth * worldPoint.x;
    location.y = screenHeight - (screenHeight * worldPoint.y);
    location.z = worldPoint.z;

    return {location.x, location.y};
}

Vector2 world2screen_c(Vector3 pos, bool& checker) {
    auto cam = get_main();
    if (!cam) return {0, 0};

    Vector3 worldPoint = WorldToViewpoint(cam, pos, 2);
    Vector3 location;

    CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
    CGFloat screenHeight = [UIScreen mainScreen].bounds.size.height;

    location.x = screenWidth * worldPoint.x;
    location.y = screenHeight - (screenHeight * worldPoint.y);
    location.z = worldPoint.z;

    checker = location.z > 1;
    return {location.x, location.y};
}

bool get_isLiving(void* player) {
    if (get_HP(player) > 0) {
        return true;
    } else {
        return false;
    }
}

bool isFov(Vector3 vec1, Vector3 vec2, float diameter) {
    int x = vec1.x;
    int y = vec1.y;

    int x0 = vec2.x;
    int y0 = vec2.y;

    float radius = diameter / 2.0f;

    if ((pow(x - x0, 2) + pow(y - y0, 2)) <= pow(radius, 2)) {
        return true;
    } else {
        return false;
    }
}

Vector3 GetPlayerLocation(void* player) {
    Vector3 location;
    location = get_position(get_transform(player));
    return location;
}

bool ShouldIgnoreEnemy(void* enemy) {
    if (!enemy) return true;
    if (IgnoreBots && IsClientBot(enemy)) return true;
    if (IgnoreKnocked && get_IsDieing(enemy)) return true;
    if (get_HP(enemy) <= 0) return true;
    return false;
}

std::vector<void*> players;
void clearPlayers() {
    std::vector<void*> validPlayers;

    for (auto player : players) {
        if (!player) continue;
        if (!get_isLiving(player)) continue;
        if (get_HP(player) <= 0) continue;
        if (ShouldIgnoreEnemy(player)) continue;

        validPlayers.push_back(player);
    }

    players = validPlayers;
}

bool playerFind(void* pl) {
    if (pl != NULL) {
        for (int i = 0; i < players.size(); i++) {
            if (pl == players[i]) return true;
        }
    }
    return false;
}

void* targetEnemy = nullptr;
static float lastTargetChangeTime = 0.0f;

struct BoneMovementTracker {
    Vector3 lastHip;
    int framesMoved = 0;
};

static std::unordered_map<void*, BoneMovementTracker> boneHistory;

void ClearBoneHistory() {
    boneHistory.clear();
}

std::vector<void*> GetEnemies(void* match) {
    std::vector<void*> enemies;
    if (!match) return enemies;


    const bool spect = IsSpectating_Strong_Debounced(match);
    if (spect && norenderespandaimbot) {
        ClearBoneHistory();
        return enemies;
    }


    void* localPlayer = GetLocalPlayer(match);
    if (!localPlayer) return enemies;

    std::vector<void*> matchPlayers;
    CollectMatchPlayers(match, matchPlayers);
    if (matchPlayers.empty()) return enemies;

    Vector3 localPos = GetPlayerLocation(localPlayer);

    for (void* player : matchPlayers) {
        if (!player || player == localPlayer) continue;

        if (IsTeammate(player)) continue;
        if (!Camera_main()) continue;
        if (!IsAvatar(player)) continue;
        if (get_HP(player) <= 0) continue;
        if (!get_isLiving(player)) continue;
        if (!GetTransform(player)) continue;
        if (!GetAnimator(player)) continue;

        Vector3 pos = GetPlayerLocation(player);
        if (!std::isfinite(pos.x) || !std::isfinite(pos.y) || !std::isfinite(pos.z)) continue;
        if (pos.x == 0 && pos.y == 0 && pos.z == 0) continue;
        if (std::fabs(pos.x) > 10000 || std::fabs(pos.y) > 10000 || std::fabs(pos.z) > 10000) continue;

        float distance = Vector3::Distance(pos, localPos);
        if (!std::isfinite(distance) || distance > sliderDistanceValue) continue;

        Vector3 head = GetHeadPosition(player);
        if (!std::isfinite(head.x) || !std::isfinite(head.y) || !std::isfinite(head.z)) continue;
        if (head.x == 0 && head.y == 0 && head.z == 0) continue;

        enemies.push_back(player);
        if ((int)enemies.size() >= ESPMaxEnemies) break;
    }

    return enemies;
}

static inline float sqrDist(const Vector3& a, const Vector3& b) {
    float dx = a.x - b.x;
    float dy = a.y - b.y;
    float dz = a.z - b.z;
    return dx*dx + dy*dy + dz*dz;
}

static std::vector<void*> g_AllEnemies;
static std::map<void*, std::vector<Vector3>> BacktrackMap;

void* GetClosestEnemyToAimkill(void* match) {
    g_AllEnemies.clear();

    if (!match)
        return nullptr;

    void* local = GetLocalPlayer(match);
    if (!local || !Component_GetTransform(local))
        return nullptr;

    std::vector<void*> matchPlayers;
    CollectMatchPlayers(match, matchPlayers);
    if (matchPlayers.empty())
        return nullptr;

    const Vector3 localPos = GetHeadPosition(local);
    float bestDist2 = std::numeric_limits<float>::infinity();
    void* best = nullptr;

    for (void* enemy : matchPlayers) {
        if (!enemy || enemy == local)
            continue;

        if (get_isLocalTeam(enemy))
            continue;
        if (get_IsDieing(enemy))
            continue;
        if (!get_maxHP(enemy))
            continue;
        if (get_HP(enemy) <= 0)
            continue;
        if (!IsVisible(enemy))
            continue;

        Vector3 head = GetHeadPosition(enemy);
        if (head != Vector3::Zero()) {
            auto& history = BacktrackMap[enemy];
            history.push_back(head);
            if (history.size() > 10)
                history.erase(history.begin());
        }

        g_AllEnemies.push_back(enemy);

        const float d2 = sqrDist(localPos, GetHeadPosition(enemy));
        if (d2 < bestDist2) {
            bestDist2 = d2;
            best = enemy;
        }
    }

    return best;
}

int TimerTakeDamageinit = 0;

float maxDistanceAimkill = 5000.0f;

void PlayerTakeDamage() {
    void* current_Match = Curent_Match();
    if (!current_Match) {
        TimerTakeDamageinit = 0;
        return;
    }

    void* local_player = GetLocalPlayer(current_Match);
    if (!local_player) {
        TimerTakeDamageinit = 0;
        return;
    }

    bool isLocalDying = get_IsDieing(local_player);
    if (isLocalDying) {
        TimerTakeDamageinit = 0;
        return;
    }

    void* enemy = GetClosestEnemyToAimkill(current_Match);
    if (!enemy) {
        TimerTakeDamageinit = 0;
        return;
    }

    if (!IsVisible(enemy) || get_IsDieing(enemy)) {
        TimerTakeDamageinit = 0;
        return;
    }

    void* PlayerAttributes = *(void**)((uint64_t)local_player + Offsets::LocalPlayer_PlayerAttributes);
    if (!PlayerAttributes) return;

    void* DamageModule = *(void**)((uint64_t)PlayerAttributes + Offsets::PlayerAttributes_DamageModule);
    if (!DamageModule) return;

    void* DamageInfo = *(void**)((uint64_t)DamageModule + 0x10);
    if (!DamageInfo) return;

    void* ObjectPool = AllocCopyFrom();
    if (!ObjectPool) return;

    auto PlayerID2Ptr = (uintptr_t)local_player + Offsets::LocalPlayer_PlayerID2;
    auto PlayerID2 = *(PlayerID*)PlayerID2Ptr;

    const int kTicksBetweenShots = 6;  
    const int kHitChancePercent  = 35;  

    for (int i = 0; i < 5; i++) {
        SwapWeapon(local_player, i, 1);

        void* weaponOnHand = GetWeaponOnHand1(local_player);
        if (!weaponOnHand) continue;

        int WeaponID   = GetWeapon(weaponOnHand);
        int baseDamage = *(int*)((uintptr_t)weaponOnHand + 0xA0);
        if (WeaponID == -1 || baseDamage == 0) continue;

        void* HeadTFEnemy  = GetHeadTF(enemy);
        void* HeadTFLocal  = GetHeadTF(local_player);
        void* HeadColliderEnemy = get_HeadCollider(enemy);
        if (!HeadTFEnemy || !HeadTFLocal || !HeadColliderEnemy) continue;

        Vector3 localLocation = GetHeadPosition(local_player);
        Vector3 enemyLocation = GetHeadPosition(enemy);
        float distanceToEnemy = Vector3::Distance(localLocation, enemyLocation);

        auto DamageS2c = (message_CHDLJFJCPFN_o *)((void* (*)(void*))getRealOffset(Offsets::DamageMessage_Ctor))(local_player);
        if (!DamageS2c) continue;

        *(int*)((char*)DamageInfo + 0x10)       = baseDamage;
        *(int*)((char*)DamageInfo + 0x14)       = 2;
        *(void**)((char*)DamageInfo + 0x40)     = weaponOnHand;
        *(int*)((char*)DamageInfo + 0x48)       = WeaponID;
        *(PlayerID*)((char*)DamageInfo + 0x28)  = PlayerID2;

        float* damagePtr = (float*)((uintptr_t)DamageInfo + 0x54);
        *damagePtr = 999.0f;

        *(void**)((uintptr_t)ObjectPool + 0x18) = get_gameObject(HeadColliderEnemy);
        *(void**)((uintptr_t)ObjectPool + 0x20) = HeadColliderEnemy;
        *(int*)((uintptr_t)ObjectPool + 0x64)   = 2;

        void* attackInstance = GKHECDLGAJA(local_player, ObjectPool);
        if (!attackInstance) continue;

        monoList<float*>* shotParams =
            LCLHHHKFCFP(weaponOnHand, attackInstance, HeadColliderEnemy, false, DamageInfo);

        TimerTakeDamageinit++;
        if ((TimerTakeDamageinit % kTicksBetweenShots) != 0) {
            continue;
        }

        int weaponType = GetTypeWeapon(weaponOnHand);
        bool shouldHit = false;

        if (weaponType == 3 && distanceToEnemy <= 3.0f) {
            shouldHit = true;
        } else {
            if ((rand() % 100) < kHitChancePercent) {
                shouldHit = true;
            }
        }

        if (!shouldHit) {
            continue;
        }

        StartFiring(local_player, weaponOnHand);

        TakeDamage(enemy,
                   baseDamage,
                   PlayerID2,
                   DamageInfo,
                   WeaponID,
                   localLocation,
                   enemyLocation,
                   shotParams,
                   shotParams,
                   0);
    }

    if (TimerTakeDamageinit >= 1000) {
        TimerTakeDamageinit = 0;
    }
}

void aimkill() {
    if (!aimkillenable) return;
    void* CurrentMatch = Curent_Match();
    if (!CurrentMatch) {
        return;
    }
    PlayerTakeDamage();
}

#include "SilentAimFFTH.h"

void SilentAimRun() {
    void* CurrentMatch = Curent_Match();
    if (!CurrentMatch) {
        SilentAimFFTH_SetEnabled(false);
        return;
    }
    void* LocalPlayer = GetLocalPlayer(CurrentMatch);
    SilentAimFFTH_Tick(CurrentMatch, LocalPlayer);
}

void AimbotRun() {
    CGFloat screenWidth = [UIScreen mainScreen].bounds.size.width;
    CGFloat screenHeight = [UIScreen mainScreen].bounds.size.height;
    Vector2 screenCenter(screenWidth / 2.0f, screenHeight / 2.0f);
    Vector2 vecScreenCenter(screenCenter.x, screenCenter.y);

    void* CurrentMatch = Curent_Match();
    if (!CurrentMatch) {
        ClearBoneHistory();
        return;
    }

    void* LocalPlayer = GetLocalPlayer(CurrentMatch);
    void* Camera = Camera_main();

    if (!LocalPlayer || !Camera) {
        targetEnemy = nullptr;
        ClearBoneHistory();
        return;
    }

    std::vector<void*> currentPlayers = GetEnemies(CurrentMatch);
    if (currentPlayers.empty()) return;

    float closestDistance = FLT_MAX;
    void* closestEnemy = nullptr;
    float switchThreshold = 5.0f;

    if (targetEnemy && !ShouldIgnoreEnemy(targetEnemy) && !IsTeammate(targetEnemy)) {
        if (OnlyVisibleEnemies && !IsVisible(targetEnemy)) {
            targetEnemy = nullptr;
        } else {
            Vector3 targetPos = (AimTarget == 0) ? GetHeadPosition(targetEnemy) :
                                 (AimTarget == 1) ? GetNeckPosition(targetEnemy) :
                                                    GetHipPosition(targetEnemy);
            bool onScreen = false;
            Vector2 screenPos = world2screen_c(targetPos, onScreen);
            Vector2 vecScreenPos(screenPos.x, screenPos.y);

            float dist2D = Vector2::Distance(vecScreenCenter, vecScreenPos);

            if (onScreen && dist2D <= AimbotFOV) {
                closestEnemy = targetEnemy;
                closestDistance = (AimMode == 0) ?
                    Vector3::Distance(targetPos, CameraMain(LocalPlayer)) :
                    dist2D;
            }
        }
    }

    for (void* enemy : currentPlayers) {
        if (!enemy || IsTeammate(enemy) || ShouldIgnoreEnemy(enemy)) continue;
        if (OnlyVisibleEnemies && !IsVisible(enemy)) continue;
        if (!IsTargetInPlayerView(LocalPlayer, enemy)) continue;
        if (_ignorefreezeenemies && get_InPhysicFreeze(enemy)) continue;
        if (_ignoreenemiesinvehicle && IsInVehicle(enemy)) continue;

        Vector3 targetPos = (AimTarget == 0) ? GetHeadPosition(enemy) :
                             (AimTarget == 1) ? GetNeckPosition(enemy) :
                                                GetHipPosition(enemy);

        bool onScreen = false;
        Vector2 screenPos = world2screen_c(targetPos, onScreen);
        if (!onScreen) continue;

        Vector2 vecScreenPos(screenPos.x, screenPos.y);
        float dist2D = Vector2::Distance(vecScreenCenter, vecScreenPos);
        if (dist2D > AimbotFOV) continue;

        float dist = (AimMode == 0) ?
            Vector3::Distance(targetPos, CameraMain(LocalPlayer)) :
            dist2D;

        if (dist + switchThreshold < closestDistance) {
            closestDistance = dist;
            closestEnemy = enemy;
        }
    }

    if (closestEnemy) {
        targetEnemy = closestEnemy;
        Vector3 targetPos = (AimTarget == 0) ? GetHeadPosition(closestEnemy) :
                             (AimTarget == 1) ? GetNeckPosition(closestEnemy) :
                                                GetHipPosition(closestEnemy);

        Quaternion aimRot = GetRotationToLocation(targetPos, 0.0f, CameraMain(LocalPlayer));
        Quaternion currentRot = GetRotation(Component_GetTransform(LocalPlayer));
        Quaternion finalRot = Quaternion::Lerp(currentRot, aimRot, clamp(AimSpeed, 0.05f, 1.0f));

        bool scoped = get_IsSighting(LocalPlayer);
        bool firing = get_IsFiring(LocalPlayer);
        bool walking = get_IsWalking(LocalPlayer);
        bool crouching = get_IsCrouching(LocalPlayer);

        if (AimWhen == 0 || (AimWhen == 1 && firing) || (AimWhen == 2 && scoped) || (AimWhen == 3 && walking) || (AimWhen == 4 && crouching)) {
            set_aim_manual(LocalPlayer, finalRot);
        }
    } else {
        targetEnemy = nullptr;
    }
}

void BackJump1() {
    if(!isbackjump) {
        return;
    }
void* LocalPlayer = get_CurrentLocalPlayer(); 
if (!LocalPlayer) return;
Vector3 lpPos = get_position(get_transform(LocalPlayer));
Vector3 forward = GetForward(get_transform(Camera_main())); 

float t = FlyautoSpeed;

Vector3 newPos = lpPos - forward * t;

Transform_INTERNAL_SetPosition(
    get_transform(LocalPlayer),
    Vvector3(newPos.x, newPos.y, newPos.z)
);
IsFalling(LocalPlayer);
}

static std::map<void*, float> enemyOriginalY;

void RunRevealEnemy() {
    if (!enemyVisibilityOverride)
        return;
    void *match = Curent_Match();
    if (!match) return;
    void *local = GetLocalPlayer(match);
    if (!local || !Component_GetTransform(local)) return;
    Vector3 localPos = get_position(Component_GetTransform(local));
    auto players = *(Dictionary<uint8_t*, void**>**)((uintptr_t)match + Offsets::MatchPlayers);
    if (!players || players->getNumValues() == 0) return;
    for (int i = 0; i < players->getNumValues(); ++i) {
        void* enemy = players->getValues()[i];
        if (!enemy || enemy == local) continue;
        if (!Component_GetTransform(enemy)) continue;
        if (!get_maxHP(enemy)) continue;
        if (get_IsDieing(enemy)) continue;
        if (get_HP(enemy) <= 0) continue;
        if (get_isLocalTeam(enemy)) continue;
        if (IsVisible(enemy)) continue;
        void *enemyTF = Component_GetTransform(enemy);
        Vector3 enemyPos = get_position(enemyTF);
        if (enemyOriginalY.find(enemy) == enemyOriginalY.end()) {
            enemyOriginalY[enemy] = enemyPos.y;
        }
        Vector3 originalPos = enemyPos;
        float maxMoveDistance = 7.0f;
        float minDistance = maxMoveDistance + 1.0f;
        Vector3 bestPos = originalPos;
        bool moved = false;
        float angles[6] = {0.0f, 60.0f, 120.0f, 180.0f, 240.0f, 300.0f};
        for (float angle : angles) {
            float rad = angle * 3.14159f / 180.0f;
            for (float distance = 1.0f; distance <= maxMoveDistance; distance += 2.0f) {
                Vector3 newPos = originalPos + Vector3(cos(rad) * distance, 0, sin(rad) * distance);
                if (Vector3::Distance(originalPos, newPos) > maxMoveDistance) continue;
                Transform_INTERNAL_SetPosition(enemyTF, Vvector3(newPos.x, newPos.y, newPos.z));
                if (IsVisible(enemy)) {
                    if (distance < minDistance) {
                        minDistance = distance;
                        bestPos = newPos;
                        moved = true;
                        break;
                    }
                }
            }
            if (moved) break;
        }
        if (moved) {
            Transform_INTERNAL_SetPosition(enemyTF, Vvector3(bestPos.x, bestPos.y, bestPos.z));
        } else {
            Transform_INTERNAL_SetPosition(enemyTF, Vvector3(originalPos.x, originalPos.y, originalPos.z));
        }
    }
}

void RunTelekill() {
    if (!istelekill)
        return;

    void *match = Curent_Match();
    if (!match) return;

    void *local = GetLocalPlayer(match);
    if (!local || !Component_GetTransform(local)) return;

    Dictionary<uint8_t *, void **> *players = *(Dictionary<uint8_t *, void **> **)((long)match + Offsets::MatchPlayers);
    if (!players || !players->getValues()) return;

    void *localTF = Component_GetTransform(local);
    Vector3 localPos = get_position(localTF);
    Vector3 forward = GetForward(localTF);

    for (int i = 0; i < players->getNumValues(); i++) {
        void *enemy = players->getValues()[i];
        if (!enemy || enemy == local) continue;
        if (!Component_GetTransform(enemy)) continue;
        if (!get_maxHP(enemy)) continue;
        if (get_IsDieing(enemy)) continue;
        if (get_HP(enemy) <= 0) continue;
        if (get_isLocalTeam(enemy)) continue;

        void *enemyTF = Component_GetTransform(enemy);
        Vector3 enemyPos = get_position(enemyTF);
        float distance = Vector3::Distance(localPos, enemyPos);

        if (distance > 8.0f)
            continue;

        
        Vector3 stableFront = localPos + forward * 1.2f;
        stableFront.y = localPos.y; // 

        Transform_INTERNAL_SetPosition(enemyTF, Vvector3(stableFront.x, stableFront.y, stableFront.z));
    }
}

void RunUpPlayer() {
   if (!isfly)
        return;

    void *match = Curent_Match();
    if (!match) return;

    void *local = GetLocalPlayer(match);
    if (!local || !Component_GetTransform(local)) return;

    Dictionary<uint8_t *, void **> *players = *(Dictionary<uint8_t *, void **> **)((long)match + Offsets::MatchPlayers);
    if (!players || !players->getValues()) return;

    for (int i = 0; i < players->getNumValues(); i++) {
        void *enemy = players->getValues()[i];
        if (!enemy || enemy == local) continue;
        if (!Component_GetTransform(enemy)) continue;
        if (!get_maxHP(enemy)) continue;
        if (get_IsDieing(enemy)) continue;
        if (get_HP(enemy) <= 0) continue;
        if (get_isLocalTeam(enemy)) continue;

        void *enemyTF = Component_GetTransform(enemy);
        void *localTF = Component_GetTransform(local);
        if (!enemyTF || !localTF) continue;

        Vector3 enemyPos = get_Position(enemyTF);
        Vector3 localPos = get_Position(localTF);
        float distance = Vector3::Distance(localPos, enemyPos);

        float groundY = enemyPos.y;
        float targetY = groundY + 5.7f;

        float step = 0.35f;
        
        if (enemyPos.y < targetY - 0.1f)
            enemyPos.y += step;

        Transform_INTERNAL_SetPosition(enemyTF, Vvector3(enemyPos.x, enemyPos.y, enemyPos.z));
    }
}

void rundash()
{
    if (!dash)
        return;

    void* match = Curent_Match();
    if (!match) return;

    void* local_player = GetLocalPlayer(match);
    if (!local_player) return;

    float speed = 0.75f;

    Vector3 mountPlayer = Transform_INTERNAL_GetPosition(Component_GetTransform(local_player));

    Vector3 forwardMove = GetForward(Component_GetTransform(Camera_main())) * speed;
    Vector3 newPosition = mountPlayer + forwardMove;

    newPosition.y = mountPlayer.y;

    Vvector3 vPosition = {newPosition.x, newPosition.y, newPosition.z};

    Transform_INTERNAL_SetPosition(Component_GetTransform(local_player), vPosition);
}

static inline void ESP_SetEnemiesLabelHidden(BOOL hidden) {
    if (!ESP_EnemiesLabel) return;
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ ESP_SetEnemiesLabelHidden(hidden); });
        return;
    }
    ESP_EnemiesLabel.hidden = hidden;
}

static inline void ESP_UpdateEnemiesLabelCount(int count) {
    if (!ESP_EnemiesLabel) return;
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ ESP_UpdateEnemiesLabelCount(count); });
        return;
    }
    static int lastCount = -1;
    if (lastCount == count) return;
    lastCount = count;
    NSString *txt = [NSString stringWithFormat:@"Players: %d", count];
    CGFloat baseSize = 14.0;
    NSDictionary *attrs = @{
        NSFontAttributeName: [UIFont boldSystemFontOfSize:baseSize],
        NSForegroundColorAttributeName: [UIColor colorWithRed:0.95 green:0.2 blue:0.2 alpha:1.0]
    };
    NSAttributedString *attr = [[NSAttributedString alloc] initWithString:txt attributes:attrs];
    ESP_EnemiesLabel.string = attr;
}

static inline void ESPRun(void) {
    auto HideEnemiesLabel = [](){
        if (ESP_EnemiesLabel) {
            ESP_EnemiesLabel.hidden = YES;
            ESP_EnemiesLabel.string = nil;
        }
    };

    static CGFloat screenScale = 0.0f;
    if (screenScale == 0.0f) {
        screenScale = UIScreen.mainScreen.scale;
    }
    static int frameCounter = 0;
    frameCounter++;
    if (ESPThrottleFrames > 1) {
        if ((frameCounter % ESPThrottleFrames) != 0) return;
    }

    static CGFloat screenWidth = 0.0f;
    if (screenWidth == 0.0f) {
        screenWidth = UIScreen.mainScreen.bounds.size.width;
    }

    static CAShapeLayer *ESP_HealthFillGreen  = nil;
    static CAShapeLayer *ESP_HealthFillYellow = nil;
    static CAShapeLayer *ESP_HealthFillRed    = nil;

    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ ESPRun(); });
        return;
    }

    if (!ESP_Host) {
        UIWindow *win = nil;
        if (@available(iOS 13.0, *)) {
            for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                if (scene.activationState == UISceneActivationStateForegroundActive &&
                    [scene isKindOfClass:UIWindowScene.class]) {
                    UIWindowScene *ws = (UIWindowScene *)scene;
                    for (UIWindow *w in ws.windows) {
                        if (w.isKeyWindow) { win = w; break; }
                    }
                    if (!win && ws.windows.count) win = ws.windows.firstObject;
                }
            }
        } else {
            win = UIApplication.sharedApplication.keyWindow ?: UIApplication.sharedApplication.windows.firstObject;
        }
        if (win) {
            ESP_Host = [[UIView alloc] initWithFrame:win.bounds];
            ESP_Host.backgroundColor = UIColor.clearColor;
            ESP_Host.userInteractionEnabled = NO;
            ESP_Host.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

            UIView *menuView = nil;
            for (UIView *sub in win.subviews) {
                if ([sub isKindOfClass:NSClassFromString(@"Menu")]) { menuView = sub; break; }
            }
            if (menuView) { [win insertSubview:ESP_Host belowSubview:menuView]; }
            else          { [win addSubview:ESP_Host]; }

            _ApplyStreamMaskIfNeeded();
        }
    }

    if (!ESP_FOVShape && ESP_Host && Fov) {
        ESP_FOVShape = [CAShapeLayer layer];
        ESP_FOVShape.fillColor     = nil;
        ESP_FOVShape.strokeColor   = (panelAccentColor ?: [MoniteAccentColor() colorWithAlphaComponent:1.0]).CGColor;
        ESP_FOVShape.lineWidth     = 0.5f;
        ESP_FOVShape.contentsScale = screenScale;

        NSUInteger idx = 2;
        NSArray<CALayer*> *subs = ESP_Host.layer.sublayers;
        if (subs.count >= idx) { [ESP_Host.layer insertSublayer:ESP_FOVShape atIndex:idx]; }
        else                   { [ESP_Host.layer addSublayer:ESP_FOVShape]; }
        ESP_FOVShape.frame = ESP_Host.bounds;

        _ApplyStreamMaskIfNeeded();
    }

    bool anyFeature =
        (Fov || ESPLine || ESPBox || ESPHealth || ESPName || ESPEnemies || ESPSkeleton);

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [CATransaction setAnimationDuration:0.0];

    if (!anyFeature) {
        if (ESP_FOVShape)         ESP_FOVShape.path = nil;
        if (ESP_Shape)            ESP_Shape.path = nil;
        if (ESP_FillShape)        ESP_FillShape.path = nil;
        if (ESP_AccentShape)      ESP_AccentShape.path = nil;
        if (ESP_HealthShape)      ESP_HealthShape.path = nil;
        if (ESP_HealthFillGreen)  ESP_HealthFillGreen.path = nil;
        if (ESP_HealthFillYellow) ESP_HealthFillYellow.path = nil;
        if (ESP_HealthFillRed)    ESP_HealthFillRed.path = nil;
        for (auto &pair : nameLayers) { [pair.second removeFromSuperlayer]; }
        nameLayers.clear();
        HideEnemiesLabel();
        [CATransaction commit];
        return;
    }

    if (ESP_Host) {
        if (!ESP_Shape) {
            ESP_Shape = [CAShapeLayer layer];
            ESP_Shape.fillColor     = nil;
            ESP_Shape.strokeColor   = [UIColor whiteColor].CGColor;
            ESP_Shape.lineWidth     = 0.5;
            ESP_Shape.lineJoin      = kCALineJoinMiter;
            ESP_Shape.contentsScale = screenScale;
            [ESP_Host.layer addSublayer:ESP_Shape];
        }
        if (!ESP_FillShape) {
            ESP_FillShape = [CAShapeLayer layer];
            ESP_FillShape.fillColor     = [UIColor colorWithRed:6/255.0
                                                          green:9/255.0
                                                           blue:14/255.0
                                                          alpha:1.0].CGColor;
            ESP_FillShape.strokeColor   = nil;
            ESP_FillShape.contentsScale = screenScale;
            [ESP_Host.layer addSublayer:ESP_FillShape];
        }
        if (!ESP_AccentShape) {
            ESP_AccentShape = [CAShapeLayer layer];
            ESP_AccentShape.fillColor = nil;
            CGFloat r=1, g=0.5, b=1, a=1;
            UIColor *acc = MoniteAccentColor();
            if ([acc getRed:&r green:&g blue:&b alpha:&a]) {
                ESP_AccentShape.strokeColor = acc.CGColor;
            } else {
                ESP_AccentShape.strokeColor = [UIColor colorWithRed:r green:g blue:b alpha:a].CGColor;
            }
            ESP_AccentShape.lineWidth     = 1.0;
            ESP_AccentShape.contentsScale = screenScale;
            [ESP_Host.layer addSublayer:ESP_AccentShape];
        }
        if (!ESP_HealthShape) {
            ESP_HealthShape = [CAShapeLayer layer];
            ESP_HealthShape.fillColor   = [UIColor colorWithRed:6/255.0
                                                          green:9/255.0
                                                           blue:14/255.0
                                                          alpha:0.8].CGColor;
            ESP_HealthShape.strokeColor = [UIColor blackColor].CGColor;
            ESP_HealthShape.lineWidth   = 0.5;
            ESP_HealthShape.contentsScale = screenScale;
            [ESP_Host.layer addSublayer:ESP_HealthShape];
        }
        if (!ESP_HealthFillGreen) {
            ESP_HealthFillGreen = [CAShapeLayer layer];
            ESP_HealthFillGreen.fillColor     = [UIColor colorWithRed:0.12 green:0.85 blue:0.29 alpha:1.0].CGColor;
            ESP_HealthFillGreen.strokeColor   = nil;
            ESP_HealthFillGreen.lineWidth     = 0.0;
            ESP_HealthFillGreen.contentsScale = screenScale;
            [ESP_Host.layer addSublayer:ESP_HealthFillGreen];
        }
        if (!ESP_HealthFillYellow) {
            ESP_HealthFillYellow = [CAShapeLayer layer];
            ESP_HealthFillYellow.fillColor     = [UIColor colorWithRed:0.96 green:0.78 blue:0.16 alpha:1.0].CGColor;
            ESP_HealthFillYellow.strokeColor   = nil;
            ESP_HealthFillYellow.lineWidth     = 0.0;
            ESP_HealthFillYellow.contentsScale = screenScale;
            [ESP_Host.layer addSublayer:ESP_HealthFillYellow];
        }
        if (!ESP_HealthFillRed) {
            ESP_HealthFillRed = [CAShapeLayer layer];
            ESP_HealthFillRed.fillColor     = [UIColor colorWithRed:0.93 green:0.16 blue:0.16 alpha:1.0].CGColor;
            ESP_HealthFillRed.strokeColor   = nil;
            ESP_HealthFillRed.lineWidth     = 0.0;
            ESP_HealthFillRed.contentsScale = screenScale;
            [ESP_Host.layer addSublayer:ESP_HealthFillRed];
        }
        if (!ESP_EnemiesLabel) {
            ESP_EnemiesLabel = [CATextLayer layer];
            ESP_EnemiesLabel.contentsScale   = screenScale;
            ESP_EnemiesLabel.alignmentMode   = kCAAlignmentCenter;
            ESP_EnemiesLabel.truncationMode  = kCATruncationEnd;
            ESP_EnemiesLabel.backgroundColor = UIColor.clearColor.CGColor;
            ESP_EnemiesLabel.hidden          = YES;
            NSDictionary *attrs = @{
                NSFontAttributeName: InterSemiBoldFont(18.0),
                NSForegroundColorAttributeName: [UIColor redColor]
            };
            ESP_EnemiesLabel.string = [[NSAttributedString alloc] initWithString:@"" attributes:attrs];
            [ESP_Host.layer addSublayer:ESP_EnemiesLabel];
        }

        _ApplyStreamMaskIfNeeded();
    }

    void *match = Curent_Match();
    if (!match) {
        if (ESP_Shape)            ESP_Shape.path = nil;
        if (ESP_FillShape)        ESP_FillShape.path = nil;
        if (ESP_AccentShape)      ESP_AccentShape.path = nil;
        if (ESP_HealthShape)      ESP_HealthShape.path = nil;
        if (ESP_HealthFillGreen)  ESP_HealthFillGreen.path = nil;
        if (ESP_HealthFillYellow) ESP_HealthFillYellow.path = nil;
        if (ESP_HealthFillRed)    ESP_HealthFillRed.path = nil;
        if (ESP_FOVShape)         ESP_FOVShape.path = nil;
        for (auto &pair : nameLayers) { [pair.second removeFromSuperlayer]; }
        nameLayers.clear();
        HideEnemiesLabel();
        [CATransaction commit];
        return;
    }

    void *me = GetLocalPlayer(match);
    if (!me) {
        if (ESP_Shape)            ESP_Shape.path = nil;
        if (ESP_FillShape)        ESP_FillShape.path = nil;
        if (ESP_AccentShape)      ESP_AccentShape.path = nil;
        if (ESP_HealthShape)      ESP_HealthShape.path = nil;
        if (ESP_HealthFillGreen)  ESP_HealthFillGreen.path = nil;
        if (ESP_HealthFillYellow) ESP_HealthFillYellow.path = nil;
        if (ESP_HealthFillRed)    ESP_HealthFillRed.path = nil;
        for (auto &pair : nameLayers) { [pair.second removeFromSuperlayer]; }
        nameLayers.clear();
        HideEnemiesLabel();
        [CATransaction commit];
        return;
    }

    if (ESP_FOVShape) {
        if (Fov && ESP_Host && match) {
            CGMutablePathRef fovPath = CGPathCreateMutable();
            CGRect B = ESP_Host.bounds;
            CGPoint center = CGPointMake(CGRectGetMidX(B), CGRectGetMidY(B));
            CGFloat radius = MAX(0.0f, (CGFloat)AimbotFOV);
            CGPathAddEllipseInRect(fovPath, NULL,
                                   CGRectMake(center.x - radius,
                                              center.y - radius,
                                              radius * 2.0f,
                                              radius * 2.0f));
            ESP_FOVShape.path = fovPath;
            ESP_FOVShape.strokeColor =
                (MoniteAccentColor() ?: [UIColor colorWithRed:1.0 green:0.286 blue:0 alpha:1.0]).CGColor;
            CGPathRelease(fovPath);
        } else {
            ESP_FOVShape.path = nil;
        }
    }

    auto enemies = GetEnemies(match);
    if (enemies.empty()) {
        if (ESP_Shape)            ESP_Shape.path = nil;
        if (ESP_FillShape)        ESP_FillShape.path = nil;
        if (ESP_AccentShape)      ESP_AccentShape.path = nil;   // <- limpa sempre skeleton
        if (ESP_HealthShape)      ESP_HealthShape.path = nil;
        if (ESP_HealthFillGreen)  ESP_HealthFillGreen.path = nil;
        if (ESP_HealthFillYellow) ESP_HealthFillYellow.path = nil;
        if (ESP_HealthFillRed)    ESP_HealthFillRed.path = nil;

        for (auto &pair : nameLayers) { [pair.second removeFromSuperlayer]; }
        nameLayers.clear();

        if (ESP_EnemiesLabel && ESPEnemies) {
            NSDictionary *attrs = @{
                NSFontAttributeName: InterSemiBoldFont(18.0),
                NSForegroundColorAttributeName: [UIColor redColor]
            };
            ESP_EnemiesLabel.string = [[NSAttributedString alloc] initWithString:@"Players: 0" attributes:attrs];
            ESP_EnemiesLabel.hidden = NO;
        } else {
            HideEnemiesLabel();
        }

        [CATransaction commit];
        return;
    }

    CGMutablePathRef path       = CGPathCreateMutable();
    CGMutablePathRef fillPath   = CGPathCreateMutable();
    CGMutablePathRef accentPath = CGPathCreateMutable();
    CGMutablePathRef healthPath = CGPathCreateMutable();
    CGMutablePathRef greenPath  = CGPathCreateMutable();
    CGMutablePathRef yellowPath = CGPathCreateMutable();
    CGMutablePathRef redPath    = CGPathCreateMutable();

    std::unordered_set<void*> currentEnemies;
    int aliveCount = 0;

    auto AddBone2D = [&](const Vector3 &a3, const Vector3 &b3) {
        bool aOn = false, bOn = false;
        Vector2 a2 = world2screen_c(a3, aOn);
        Vector2 b2 = world2screen_c(b3, bOn);
        if (!(aOn || bOn)) return;
        PathAddLine(accentPath,
                    CGPointMake(a2.x, a2.y),
                    CGPointMake(b2.x, b2.y));
    };

    for (void *enemy : enemies) {
        if (!enemy || IsTeammate(enemy) || ShouldIgnoreEnemy(enemy)) continue;

        // --- Estado de vida do inimigo (usado por Health e Skeleton) ---
        int   health  = 0;
        int   maxHP   = 0;
        bool  isDying = false;

        if (ESPHealth || ESPSkeleton) {
            health  = get_HP(enemy);
            maxHP   = get_maxHP(enemy);
            isDying = get_IsDieing(enemy);
        }

        Vector3 head = GetHeadPosition(enemy);
        Vector3 foot = get_position(Component_GetTransform(enemy));
        if (foot.x == 0 && foot.y == 0 && foot.z == 0) {
            foot = Vector3(head.x, head.y - 1.0f, head.z);
        }

        bool headOn = false, footOn = false;
        Vector2 head2d = world2screen_c(head, headOn);
        Vector2 foot2d = world2screen_c(foot, footOn);
        if (!(headOn || footOn)) continue;

        float yHead   = head2d.y;
        float yFoot   = foot2d.y;
        float yTop    = fminf(yHead, yFoot);
        float yBottom = fmaxf(yHead, yFoot);
        float h       = yBottom - yTop;
        if (h <= 0.0f) continue;

        float w       = h * 0.6f;
        float xCenter = (head2d.x + foot2d.x) * 0.5f;
        float x0      = xCenter - w * 0.5f;
        float y0      = yTop;

        currentEnemies.insert(enemy);
        aliveCount++;

        if (ESPLine) {
            CGPoint start = CGPointMake(screenWidth * 0.5f, 0.0f);
            CGPoint end   = CGPointMake(x0 + w * 0.5f, y0);
            PathAddLine(path, start, end);
        }
        if (ESPBox) {
            PathAddRect(path, CGRectMake(x0, y0, w, h));
        }

        if (ESPName) {
            std::string nickname = IsClientBot(enemy) ? "BOT" : getPlayerNickname(enemy);
            if (!nickname.empty()) {
                auto it = nameLayers.find(enemy);
                CATextLayer *textLayer;
                if (it == nameLayers.end()) {
                    textLayer = [CATextLayer layer];
                    textLayer.contentsScale = screenScale;
                    [ESP_Host.layer addSublayer:textLayer];
                    nameLayers[enemy] = textLayer;
                } else {
                    textLayer = it->second;
                }

                float scale    = clamp(h / 200.0f, 0.5f, 1.5f);
                float fontSize = 12.0f * scale;

                NSDictionary *attributes = @{
                    NSFontAttributeName: InterRegularFont(fontSize),
                    NSForegroundColorAttributeName: [UIColor whiteColor]
                };

                NSString *name = [NSString stringWithUTF8String:nickname.c_str()];
                NSAttributedString *attrStr = [[NSAttributedString alloc] initWithString:name
                                                                               attributes:attributes];
                textLayer.string = attrStr;

                CGSize textSize    = [attrStr size];
                CGFloat boxCenterX = xCenter;
                CGFloat nameY      = y0 - textSize.height - 5.0f * scale;

                textLayer.frame = CGRectMake(boxCenterX - textSize.width / 2.0f,
                                             nameY,
                                             textSize.width,
                                             textSize.height);
            }
        }

        if (ESPHealth) {
            float scale       = clamp(h / 200.0f, 0.5f, 1.5f);
            float hpBarWidth  = 4.5f * scale;
            float hpBarHeight = h;
            float offset      = 2.0f * scale;

            float healthRatio = (maxHP > 0) ? (float)health / (float)maxHP : 0.0f;
            healthRatio       = clamp(healthRatio, 0.0f, 1.0f);

            CGMutablePathRef selectedFillPath = nullptr;
            if (isDying || health <= 0 || maxHP <= 0) {
                selectedFillPath = redPath;
            } else {
                if (healthRatio >= 0.60f) {
                    selectedFillPath = greenPath;
                } else if (healthRatio >= 0.30f) {
                    selectedFillPath = yellowPath;
                } else {
                    selectedFillPath = redPath;
                }
            }

            CGFloat barX       = x0 - hpBarWidth - offset;
            CGFloat barBottomY = yBottom;
            CGFloat barTopY    = barBottomY - hpBarHeight;

            CGPathAddRect(healthPath, NULL,
                          CGRectMake(barX, barTopY, hpBarWidth, hpBarHeight));

            if (selectedFillPath && healthRatio > 0.0f) {
                float innerInset    = 0.7f * scale;
                CGFloat innerX      = barX + innerInset;
                CGFloat innerWidth  = MAX(1.0f, hpBarWidth - 2.0f * innerInset);
                float  innerHeight  = MAX(0.0f, hpBarHeight - 2.0f * innerInset);
                float  filledHeight = innerHeight * healthRatio;

                CGFloat innerBottomY = barBottomY - innerInset;
                CGFloat innerTopY    = innerBottomY - filledHeight;

                CGPathAddRect(selectedFillPath, NULL,
                              CGRectMake(innerX,
                                         innerTopY,
                                         innerWidth,
                                         filledHeight));
            }
        }

        if (ESPSkeleton) {
            // não desenhar skeleton para inimigos mortos / a morrer
            if (!(isDying || health <= 0 || maxHP <= 0)) {
                auto W2S = [&](const Vector3 &v3, bool &onScreen) -> CGPoint {
                    Vector2 p2 = world2screen_c(v3, onScreen);
                    if (!onScreen) {
                        return CGPointZero;
                    }
                    return CGPointMake(roundf(p2.x), roundf(p2.y));
                };

                Vector3 headPos   = GetHeadPosition(enemy);
                Vector3 neckPos   = GetNeckPosition(enemy);
                Vector3 hipPos    = GetHipPosition(enemy);

                Vector3 lShoulder3 = GetLeftShoulderPosition(enemy);
                Vector3 rShoulder3 = GetRightShoulderPosition(enemy);
                Vector3 lForeArm3  = GetLeftForeArmPosition(enemy);
                Vector3 rForeArm3  = GetRightForeArmPosition(enemy);
                Vector3 lHand3     = GetLeftHandPosition(enemy);
                Vector3 rHand3     = GetRightHandPosition(enemy);

                Vector3 lAnkle3    = GetLeftAnklePosition(enemy);
                Vector3 rAnkle3    = GetRightAnklePosition(enemy);
                Vector3 lToe3      = GetLeftToePosition(enemy);
                Vector3 rToe3      = GetRightToePosition(enemy);

                auto valid3D = [](const Vector3 &v) {
                    return !(v.x == 0.0f && v.y == 0.0f && v.z == 0.0f);
                };

                auto DrawBone = [&](const Vector3 &a3, const Vector3 &b3) {
                    if (!valid3D(a3) || !valid3D(b3)) return;

                    bool aOn = false, bOn = false;
                    CGPoint a2 = W2S(a3, aOn);
                    CGPoint b2 = W2S(b3, bOn);
                    if (!(aOn || bOn)) return;

                    CGPathMoveToPoint(accentPath, NULL, a2.x, a2.y);
                    CGPathAddLineToPoint(accentPath, NULL, b2.x, b2.y);
                };

                DrawBone(neckPos, hipPos);
                DrawBone(neckPos, lShoulder3);
                DrawBone(neckPos, rShoulder3);
                DrawBone(lShoulder3, lForeArm3);
                DrawBone(rShoulder3, rForeArm3);
                DrawBone(lForeArm3, lHand3);
                DrawBone(rForeArm3, rHand3);
                DrawBone(hipPos, lAnkle3);
                DrawBone(hipPos, rAnkle3);
                DrawBone(lAnkle3, lToe3);
                DrawBone(rAnkle3, rToe3);
            }
        }
    }

    for (auto it = nameLayers.begin(); it != nameLayers.end(); ) {
        if (currentEnemies.find(it->first) == currentEnemies.end()) {
            [it->second removeFromSuperlayer];
            it = nameLayers.erase(it);
        } else {
            ++it;
        }
    }

    if (!ESPName) {
        if (ESP_FillShape)   ESP_FillShape.path = nil;
        if (!ESPSkeleton && ESP_AccentShape) {
            ESP_AccentShape.path = nil;
        }
        for (auto &pair : nameLayers) { [pair.second removeFromSuperlayer]; }
        nameLayers.clear();
    }
    if (!ESPHealth) {
        if (ESP_HealthShape)      ESP_HealthShape.path = nil;
        if (ESP_HealthFillGreen)  ESP_HealthFillGreen.path = nil;
        if (ESP_HealthFillYellow) ESP_HealthFillYellow.path = nil;
        if (ESP_HealthFillRed)    ESP_HealthFillRed.path = nil;
    }

    if (ESP_Shape)       ESP_Shape.path       = path;
    CGPathRelease(path);

    if (ESP_FillShape)   ESP_FillShape.path   = fillPath;
    CGPathRelease(fillPath);

    if (ESP_AccentShape) ESP_AccentShape.path = accentPath;
    CGPathRelease(accentPath);

    if (ESP_HealthShape) ESP_HealthShape.path = healthPath;
    CGPathRelease(healthPath);

    if (ESP_HealthFillGreen)  ESP_HealthFillGreen.path  = greenPath;
    CGPathRelease(greenPath);

    if (ESP_HealthFillYellow) ESP_HealthFillYellow.path = yellowPath;
    CGPathRelease(yellowPath);

    if (ESP_HealthFillRed)    ESP_HealthFillRed.path    = redPath;
    CGPathRelease(redPath);

    if (ESP_EnemiesLabel) {
        if (ESPEnemies) {
            NSString *txt = [NSString stringWithFormat:OBFNS("Players: %d"), aliveCount];
            NSDictionary *attrs = @{
                NSFontAttributeName: InterSemiBoldFont(18.0),
                NSForegroundColorAttributeName: [UIColor redColor]
            };
            ESP_EnemiesLabel.string = [[NSAttributedString alloc] initWithString:txt attributes:attrs];
            ESP_EnemiesLabel.hidden = NO;

            CGRect hostB = ESP_Host ? ESP_Host.bounds : UIScreen.mainScreen.bounds;
            CGFloat y = 36.0;
            ESP_EnemiesLabel.frame = CGRectMake(0, y, hostB.size.width, 32.0);
        } else {
            ESP_EnemiesLabel.hidden = YES;
            ESP_EnemiesLabel.string = nil;
        }
    }

    [CATransaction commit];
}

#endif
