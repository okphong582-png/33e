#import "Shared.h"
#import "Offsets.h"
#import "reset_guest.h"
#import <mach-o/dyld.h>
#import <mach/mach_time.h>
#import <mach/mach.h>
#import <objc/runtime.h>
#import <pthread.h>
#include <string.h>
#include <stdio.h>
#include <math.h>
#include <dlfcn.h>

#pragma clang diagnostic ignored "-Wdeprecated-declarations"

uintptr_t g_base = 0;
BOOL g_master = NO, g_box = NO, g_line = NO, g_count = NO;
BOOL g_name = NO, g_dist = NO, g_hp = NO, g_bot = YES;
BOOL g_silentAim = NO;
float g_fov = 150.0f;
float g_silentHSRate = 100.0f;
AimBodyPart g_aimBodyPart = AimBodyPartHead;
BOOL g_skipKnocked = YES;
BOOL g_wallCheck = YES;
BOOL g_resetGuest = NO;
BOOL g_speedfire = NO, g_speed = NO, g_noReload = NO, g_noRecoil = NO;
BOOL g_aimHead = NO, g_aimNeck = NO, g_straightBullet = NO;
float g_speedfireLevel = 2.0f, g_speedLevel = 1.5f;
float g_maxDist = 250.0f;
float g_uScreenW = 1920.0f;
float g_uScreenH = 1080.0f;
os_unfair_lock g_lock = OS_UNFAIR_LOCK_INIT;
NSMutableDictionary<NSNumber*, ESPTarget*> *g_targets = nil;
volatile BOOL g_inMatch = NO;
volatile BOOL g_localAlive = NO;
int g_recoveryFrames = 0;
BOOL g_isActivated = YES;

@implementation ESPTarget
@end

static const NSUInteger kMaxTargets = 64;

static volatile uintptr_t g_silentMyPawn = 0;
static volatile uintptr_t g_silentTargetPawn = 0;
static volatile int g_silentBodyPart = 0;
static volatile BOOL g_silentActive = NO;
static volatile BOOL g_silentTargetValid = NO;
static volatile float g_silentTargetX = 0.0f;
static volatile float g_silentTargetY = 0.0f;
static volatile float g_silentTargetZ = 0.0f;
static BOOL g_silentThreadStarted = NO;

static uintptr_t g_lastLocalPlayer = 0;
static void* g_lastCam = NULL;
static BOOL g_wasAlive = NO;
static NSTimeInterval g_lastClassAttempt = 0;

typedef void* (*F_il2cpp_domain_get)();
typedef void** (*F_il2cpp_domain_get_assemblies)(void*, size_t*);
typedef void* (*F_il2cpp_assembly_get_image)(void*);
typedef const char* (*F_il2cpp_image_get_name)(void*);
typedef void* (*F_il2cpp_class_from_name)(void*, const char*, const char*);
typedef void  (*F_il2cpp_class_init)(void*);
typedef void* (*F_il2cpp_class_get_type)(void*);
typedef void* (*F_il2cpp_type_get_object)(void*);
typedef void* (*F_il2cpp_class_get_method_from_name)(void*, const char*, int);
typedef void* (*F_il2cpp_runtime_invoke)(void*, void*, void**, void**);
typedef void* (*F_il2cpp_thread_attach)(void*);

static F_il2cpp_domain_get p_domain_get = NULL;
static F_il2cpp_domain_get_assemblies p_domain_get_assemblies = NULL;
static F_il2cpp_assembly_get_image p_asm_img = NULL;
static F_il2cpp_image_get_name p_image_get_name = NULL;
static F_il2cpp_class_from_name p_cls_from_name = NULL;
static F_il2cpp_class_init p_cls_init = NULL;
static F_il2cpp_class_get_type p_cls_get_type = NULL;
static F_il2cpp_type_get_object p_type_get_obj = NULL;
static F_il2cpp_class_get_method_from_name p_cls_get_method = NULL;
static F_il2cpp_runtime_invoke p_runtime_invoke = NULL;
static F_il2cpp_thread_attach p_thread_attach = NULL;

typedef void* (*T_getTransform)(void*);
typedef Vec3  (*T_getPos)(void*);
typedef void* (*T_camMain)(void);
typedef void* (*T_currentMatch)(void);
typedef void* (*T_getLocalPlayer)(void*);
typedef Vec3  (*T_w2s)(void*, Vec3);
typedef bool  (*T_raycast3)(Vec3, Vec3, float);
typedef bool  (*T_raycast4)(Vec3, Vec3, float, int);
typedef void* (*T_objGetType)(void*);
typedef void* (*T_findObjects)(void*);
typedef Quat  (*T_getAimRot)(void*);
typedef Quat  (*T_lookRot)(Vec3);
typedef Quat  (*T_quatSlerp)(Quat, Quat, float);
typedef void  (*T_setAimRot)(void*, Quat, bool);
typedef int   (*T_getInt)(void*);
typedef bool  (*T_isBool)(void*);
typedef bool  (*T_isBoolArg)(void*, bool);
typedef void* (*T_getPtr)(void*);
typedef void* (*T_getCollider)(void*);

static T_getTransform pGetTransform = NULL;
static T_getPos  pPos = NULL;
static T_camMain pCam = NULL;
static T_currentMatch pCurrentMatch = NULL;
static T_getLocalPlayer pGetLocalPlayer = NULL;
static T_w2s     pW2S = NULL;
static T_raycast3 pRaycast3 = NULL;
static T_raycast4 pRaycast4 = NULL;
static T_objGetType pObjectGetType = NULL;
static T_findObjects pFindObjectsOfType = NULL;
static T_getAimRot pGetAimRotation = NULL;
static T_lookRot pLookRotation = NULL;
static T_quatSlerp pQuatSlerp = NULL;
static T_setAimRot pSetAimRotation = NULL;
static T_isBool pIsFiring = NULL;
static T_isBool pIsSighting = NULL;
static T_getPos pTransformForward = NULL;
static void* g_playerTypeObj = NULL;
static void* g_cachedPlayers[180] = {0};
static uintptr_t g_cachedLen = 0;
static NSTimeInterval g_lastPlayerScan = 0;
static int g_missFrames = 0;
static volatile float g_camFwdX = 0.0f, g_camFwdY = 0.0f, g_camFwdZ = 1.0f;
static volatile BOOL g_camFwdValid = NO;
static T_getInt  pGetW = NULL;
static T_getInt  pGetH = NULL;
static T_getInt  pGetCurHP = NULL;
static T_getInt  pGetMaxHP = NULL;
static T_isBool  pIsDieing = NULL;
static T_isBool  pIsDead = NULL;
static T_isBool  pIsVisible = NULL;
static T_isBool  pIsLocalPlayer = NULL;
static T_isBool  pIsCrouching = NULL;
static T_isBoolArg pIsTeammate = NULL;
static T_getPtr  pGetNickName = NULL;
static T_getPtr  pGetHeadTF = NULL;
static T_getCollider pGetHeadCollider = NULL;
static T_getCollider pGetGameObject = NULL;

static void* g_playerCls = NULL;
static void* g_compCls = NULL;
static void* g_goCls = NULL;
static void* g_objCls = NULL;
static void* g_findMethod = NULL;
static void* g_isLocalMtd = NULL;
static void* g_isTeamMtd = NULL;
static void* g_nickMtd = NULL;
static void* g_hpMtd = NULL;
static void* g_maxHpMtd = NULL;
static void* g_headMtd = NULL;
static void* g_npTypeObj = NULL;
static BOOL g_classesCached = NO;
static BOOL g_threadAttached = NO;

static void* g_sitMethods[8] = {0};
static int g_sitMethodCount = 0;

__attribute__((constructor))
static void esp_ctor(void) {
    if (!g_targets) g_targets = [NSMutableDictionary dictionary];
}

void ResetGuestAccount(void) {
    ResetGuestAccountInternal();
}

static void u16to8(void* str, char* out, int cap) {
    out[0] = 0;
    if (!IsValidPtr((uintptr_t)str) || cap < 2) return;
    ILStr* s = (ILStr*)str;
    int n = s->len;
    if (n <= 0 || n > 64) return;
    if (n > cap - 1) n = cap - 1;
    int j = 0;
    for (int i = 0; i < n && j < cap - 4; i++) {
        uint16_t c = s->c[i];
        if (c == 0) break;
        if (c < 0x80) out[j++] = (char)c;
        else if (c < 0x800) { out[j++]=(char)(0xC0|(c>>6)); out[j++]=(char)(0x80|(c&0x3F)); }
        else { out[j++]=(char)(0xE0|(c>>12)); out[j++]=(char)(0x80|((c>>6)&0x3F)); out[j++]=(char)(0x80|(c&0x3F)); }
    }
    out[j] = 0;
}

static void load_il2cpp() {
    if (p_domain_get) return;
    p_domain_get            = (F_il2cpp_domain_get)dlsym(RTLD_DEFAULT, "il2cpp_domain_get");
    p_domain_get_assemblies = (F_il2cpp_domain_get_assemblies)dlsym(RTLD_DEFAULT, "il2cpp_domain_get_assemblies");
    p_asm_img               = (F_il2cpp_assembly_get_image)dlsym(RTLD_DEFAULT, "il2cpp_assembly_get_image");
    p_image_get_name        = (F_il2cpp_image_get_name)dlsym(RTLD_DEFAULT, "il2cpp_image_get_name");
    p_cls_from_name         = (F_il2cpp_class_from_name)dlsym(RTLD_DEFAULT, "il2cpp_class_from_name");
    p_cls_init              = (F_il2cpp_class_init)dlsym(RTLD_DEFAULT, "il2cpp_class_init");
    p_cls_get_type          = (F_il2cpp_class_get_type)dlsym(RTLD_DEFAULT, "il2cpp_class_get_type");
    p_type_get_obj          = (F_il2cpp_type_get_object)dlsym(RTLD_DEFAULT, "il2cpp_type_get_object");
    p_cls_get_method        = (F_il2cpp_class_get_method_from_name)dlsym(RTLD_DEFAULT, "il2cpp_class_get_method_from_name");
    p_runtime_invoke        = (F_il2cpp_runtime_invoke)dlsym(RTLD_DEFAULT, "il2cpp_runtime_invoke");
    p_thread_attach         = (F_il2cpp_thread_attach)dlsym(RTLD_DEFAULT, "il2cpp_thread_attach");
}

static void resolveFns() {
    if (!g_base || pCam) return;
    pCam             = (T_camMain)(g_base + RVA_Camera_get_main);
    pCurrentMatch    = (T_currentMatch)(g_base + RVA_GameFacade_CurrentMatch);
    pGetLocalPlayer  = (T_getLocalPlayer)(g_base + RVA_Match_GetLocalPlayer);
    pW2S             = (T_w2s)(g_base + RVA_Camera_WorldToScreenPoint);
    pRaycast3        = (T_raycast3)(g_base + RVA_Physics_Raycast3);
    pRaycast4        = (T_raycast4)(g_base + RVA_Physics_Raycast4);
    pObjectGetType   = (T_objGetType)(g_base + RVA_Object_GetType);
    pFindObjectsOfType = (T_findObjects)(g_base + RVA_UnityObject_FindObjectsOfType);
    pGetAimRotation  = (T_getAimRot)(g_base + RVA_Player_GetAimRotation);
    pLookRotation    = (T_lookRot)(g_base + RVA_Quaternion_LookRotation);
    pQuatSlerp       = (T_quatSlerp)(g_base + RVA_Quaternion_Slerp);
    pSetAimRotation  = (T_setAimRot)(g_base + RVA_Player_SetAimRotation);
    pIsFiring        = (T_isBool)(g_base + RVA_Player_IsFiring);
    pIsSighting      = (T_isBool)(g_base + RVA_Player_get_IsSighting);
    pTransformForward = (T_getPos)(g_base + RVA_Transform_get_forward);
    pGetW            = (T_getInt)(g_base + RVA_Camera_get_pixelWidth);
    pGetH            = (T_getInt)(g_base + RVA_Camera_get_pixelHeight);
    pGetTransform    = (T_getTransform)(g_base + RVA_Component_get_transform);
    pPos             = (T_getPos)(g_base + RVA_Transform_get_position);
    pGetCurHP        = (T_getInt)(g_base + RVA_Player_get_CurHP);
    pGetMaxHP        = (T_getInt)(g_base + RVA_Player_get_MaxHP);
    pIsDieing        = (T_isBool)(g_base + RVA_Player_IsDieing);
    pIsDead          = (T_isBool)(g_base + RVA_Entity_IsDead);
    pIsVisible       = (T_isBool)(g_base + RVA_Player_IsVisible);
    pIsLocalPlayer   = (T_isBool)(g_base + RVA_Player_IsLocalPlayer);
    pIsCrouching     = (T_isBool)(g_base + RVA_Player_IsCrouching);
    pIsTeammate      = (T_isBoolArg)(g_base + RVA_Player_IsLocalTeammate);
    pGetNickName     = (T_getPtr)(g_base + RVA_Player_get_NickName);
    pGetHeadTF       = (T_getPtr)(g_base + RVA_Player_GetHeadTF);
    pGetHeadCollider = (T_getCollider)(g_base + RVA_Player_get_HeadCollider);
    pGetGameObject   = (T_getCollider)(g_base + RVA_Component_get_gameObject);
    g_classesCached  = YES;
}

static void cacheClasses() {
    if (g_classesCached) return;
    if (!p_domain_get || !p_domain_get_assemblies || !p_cls_from_name) return;
    void* domain = p_domain_get();
    if (!IsValidPtr((uintptr_t)domain)) return;
    if (p_thread_attach) p_thread_attach(domain);
    size_t count = 0;
    void** assemblies = p_domain_get_assemblies(domain, &count);
    if (!assemblies || count == 0 || count > 2048) return;
    void* imgCore = NULL, *gameCls = NULL;
    for (size_t i = 0; i < count; i++) {
        void* image = p_asm_img(assemblies[i]);
        if (!IsValidPtr((uintptr_t)image)) continue;
        const char* nm = p_image_get_name(image);
        if (!nm) continue;
        if (!imgCore && strstr(nm, "UnityEngine.CoreModule")) imgCore = image;
        if (!gameCls && strstr(nm, "Assembly-CSharp"))         gameCls = image;
    }
    if (!imgCore || !gameCls) return;
    g_playerCls = p_cls_from_name(gameCls, "COW.GamePlay", "Player");
    g_compCls   = p_cls_from_name(imgCore, "UnityEngine", "Component");
    g_goCls     = p_cls_from_name(imgCore, "UnityEngine", "GameObject");
    g_objCls    = p_cls_from_name(imgCore, "UnityEngine", "Object");
    if (!g_playerCls || !g_compCls || !g_goCls || !g_objCls) return;
    if (p_cls_init) {
        p_cls_init(g_playerCls);
        p_cls_init(g_objCls);
        p_cls_init(g_goCls);
        p_cls_init(g_compCls);
    }
    g_findMethod = p_cls_get_method(g_objCls, "FindObjectsOfType", 1);
    g_isLocalMtd = p_cls_get_method(g_playerCls, "IsLocalPlayer", 0);
    g_isTeamMtd  = p_cls_get_method(g_playerCls, "IsLocalTeammate", 1);
    g_nickMtd    = p_cls_get_method(g_playerCls, "get_NickName", 0);
    g_hpMtd      = p_cls_get_method(g_playerCls, "get_CurHP", 0);
    if (!g_hpMtd) g_hpMtd = p_cls_get_method(g_playerCls, "GetHp", 0);
    g_maxHpMtd   = p_cls_get_method(g_playerCls, "get_MaxHP", 0);
    g_headMtd    = p_cls_get_method(g_playerCls, "GetHeadTF", 0);
    if (!g_headMtd) g_headMtd = p_cls_get_method(g_playerCls, "get_HeadBoneTransform", 0);
    if (!g_headMtd) g_headMtd = p_cls_get_method(g_playerCls, "GetHeadPositions", 0);
    void* npType = p_cls_get_type(g_playerCls);
    if (npType) g_npTypeObj = p_type_get_obj(npType);
    const char* sitNames[] = {"get_IsCrouching","IsCrouching","get_IsProne","IsProne","get_IsSitting","IsSitting","get_IsLie","IsLie"};
    g_sitMethodCount = 0;
    for (int k = 0; k < 8; k++) {
        void* m = p_cls_get_method(g_playerCls, sitNames[k], 0);
        if (m) g_sitMethods[g_sitMethodCount++] = m;
    }
    if (g_findMethod && g_npTypeObj) g_classesCached = YES;
}

static inline BOOL SafeRead(uintptr_t addr, void* out, size_t size) {
    if (!IsValidPtr(addr)) return NO;
    vm_size_t outSize = 0;
    kern_return_t kr = vm_read_overwrite(mach_task_self(), (vm_address_t)addr, (vm_size_t)size, (vm_address_t)out, &outSize);
    return (kr == KERN_SUCCESS && outSize == size);
}

static inline BOOL IsUnityObjectAliveFast(void* obj) {
    uintptr_t p = (uintptr_t)obj;
    if (!IsValidPtr(p)) return NO;
    uintptr_t klass = 0, cached = 0;
    if (!SafeRead(p, &klass, sizeof(klass)) || !IsValidPtr(klass)) return NO;
    if (!SafeRead(p + 0x10, &cached, sizeof(cached)) || !IsValidPtr(cached)) return NO;
    return YES;
}

static void clearTargets() {
    os_unfair_lock_lock(&g_lock);
    [g_targets removeAllObjects];
    os_unfair_lock_unlock(&g_lock);
}

static void enterRecovery(int frames) {
    g_inMatch = NO;
    g_localAlive = NO;
    g_wasAlive = NO;
    g_silentActive = NO;
    g_silentTargetValid = NO;
    g_silentMyPawn = 0;
    g_silentTargetPawn = 0;
    g_lastLocalPlayer = 0;
    g_lastCam = NULL;
    g_recoveryFrames = frames;
    clearTargets();
}

static BOOL HasLineOfSight(Vec3 from, Vec3 to, uintptr_t targetPlayer) {
    (void)targetPlayer;
    if (!g_wallCheck) return YES;
    if (pRaycast3 && IsValidVec3(from) && IsValidVec3(to)) {
        Vec3 dir = V3_Sub(to, from);
        float dist = V3_Len(dir);
        if (dist > 1.5f && isfinite(dist)) {
            dir.x /= dist; dir.y /= dist; dir.z /= dist;
            Vec3 start = { from.x + dir.x * 0.55f, from.y + dir.y * 0.55f, from.z + dir.z * 0.55f };
            float rayDist = dist - 1.25f;
            if (rayDist > 0.2f && pRaycast3(start, dir, rayDist)) return NO;
        }
    }
    return YES;
}

static void ApplySilentAimRaw(uintptr_t hitObj, uintptr_t targetPlayer, Vec3 targetPos) {
    if (!IsValidPtr(hitObj)) return;
    if (targetPos.x == 0 && targetPos.y == 0 && targetPos.z == 0) return;
    if (isnan(targetPos.x) || isnan(targetPos.y) || isnan(targetPos.z)) return;

    Vec3 origin = *(Vec3*)(hitObj + OFFSET_HitObject_BulletOrigin);
    if (isnan(origin.x) || isnan(origin.y) || isnan(origin.z)) return;
    if (isinf(origin.x) || isinf(origin.y) || isinf(origin.z)) return;
    if (fabsf(origin.x) > 10000.0f || fabsf(origin.y) > 10000.0f || fabsf(origin.z) > 10000.0f) return;
    if (origin.x == 0 && origin.y == 0 && origin.z == 0) return;

    Vec3 dir = V3_Sub(targetPos, origin);
    float len = V3_Len(dir);
    if (len < 0.001f || isnan(len) || isinf(len)) return;

    Vec3 origDir = *(Vec3*)(hitObj + OFFSET_HitObject_RayDir);
    float origLen = V3_Len(origDir);
    if (origLen < 0.001f || isnan(origLen) || isinf(origLen)) origLen = len;
    float k = origLen / len;

    Vec3 newDir = { dir.x * k, dir.y * k, dir.z * k };
    if (isnan(newDir.x) || isnan(newDir.y) || isnan(newDir.z)) return;

    *(Vec3*)(hitObj + OFFSET_HitObject_RayDir)      = newDir;
    *(Vec3*)(hitObj + OFFSET_HitObject_HitLocation) = targetPos;

    if (IsValidPtr(targetPlayer) && pGetHeadCollider && pGetGameObject) {
        void* headCollider = pGetHeadCollider((void*)targetPlayer);
        if (IsValidPtr((uintptr_t)headCollider)) {
            *(uintptr_t*)(hitObj + OFFSET_HitObject_HitCollider) = (uintptr_t)headCollider;
            void* go = pGetGameObject(headCollider);
            if (IsValidPtr((uintptr_t)go)) {
                *(uintptr_t*)(hitObj + OFFSET_HitObject_HitGameObject) = (uintptr_t)go;
            }
        }
    }

    if (isfinite(len) && len > 0.01f) {
        *(float*)(hitObj + OFFSET_HitObject_Distance) = len;
    }
}

static Vec3 GetLiveAimWorld(uintptr_t player, int bodyPart) {
    Vec3 result = {0,0,0};
    if (!g_inMatch || !g_localAlive || !IsValidPtr(player)) return result;
    if (!pGetHeadTF || !pGetTransform || !pPos) return result;
    if (!IsUnityObjectAliveFast((void*)player)) return result;

    void* retH = pGetHeadTF((void*)player);
    if (!IsUnityObjectAliveFast(retH)) return result;

    void* headTrans = pGetTransform(retH);
    if (!IsValidPtr((uintptr_t)headTrans)) return result;

    Vec3 headWS = pPos(headTrans);
    if (!IsValidVec3(headWS)) return result;

    if (bodyPart == 0) {
        result = headWS; result.y += 0.05f;
    } else if (bodyPart == 1) {
        result = headWS; result.y -= 0.16f;
    } else {
        result = headWS; result.y -= 0.45f;
    }
    return result;
}

static int RollSilentBodyPart(int defaultPart) {
    float rate = g_silentHSRate;
    if (rate >= 100.0f) return 0;
    if (rate <= 0.0f)   return 2;
    uint32_t rnd = arc4random_uniform(10000);
    if ((float)rnd < (rate * 100.0f)) return 0;
    return (defaultPart == 0) ? 2 : defaultPart;
}

static void* silentThreadFunc(void* arg) {
    (void)arg;
    if (p_domain_get && p_thread_attach) {
        void* domain = p_domain_get();
        if (IsValidPtr((uintptr_t)domain)) p_thread_attach(domain);
    }
    uintptr_t lastHitObj = 0;
    Vec3 lastBulletOrigin = {0,0,0};
    uintptr_t lastCachedHitObj = 0;
    uint64_t lastHitObjTimeNs = 0;
    mach_timebase_info_data_t tb;
    mach_timebase_info(&tb);
    Vec3 liveTarget = {0,0,0};
    BOOL liveValid = NO;
    int shotBodyPart = 0;

    while (1) {
        @autoreleasepool {
            @try {
                if (!g_isActivated || !g_inMatch || !g_localAlive ||
                    ((!g_silentAim || !g_silentActive || !g_silentTargetValid) && !g_straightBullet)) {
                    lastHitObj = 0;
                    lastBulletOrigin = (Vec3){0,0,0};
                    lastCachedHitObj = 0;
                    liveTarget = (Vec3){0,0,0};
                    liveValid = NO;
                    usleep(3000);
                    continue;
                }
                uintptr_t mp = g_silentMyPawn;
                if (!IsValidPtr(mp) || !IsUnityObjectAliveFast((void*)mp)) { usleep(500); continue; }

                uintptr_t lo = 0;
                if (!SafeRead(mp + OFFSET_Player_LocalHitObject, &lo, sizeof(lo)) || !IsValidPtr(lo)) lo = 0;

                uintptr_t ho = 0;
                uint64_t nowNs = mach_absolute_time();
                if (lo) {
                    ho = lo;
                    lastCachedHitObj = lo;
                    lastHitObjTimeNs = nowNs;
                } else if (lastCachedHitObj) {
                    uint64_t elapsedNs = nowNs - lastHitObjTimeNs;
                    uint64_t elapsedUs = (elapsedNs * tb.numer / tb.denom) / 1000;
                    if (elapsedUs < 200000 && IsValidPtr(lastCachedHitObj)) ho = lastCachedHitObj;
                }
                if (!ho) { usleep(300); continue; }

                if ((!g_silentAim || !g_silentActive || !g_silentTargetValid) && g_straightBullet && g_camFwdValid) {
                    Vec3 origDir = {0,0,0};
                    if (SafeRead(ho + OFFSET_HitObject_RayDir, &origDir, sizeof(origDir))) {
                        float olen = V3_Len(origDir);
                        if (olen > 0.001f && isfinite(olen)) {
                            Vec3 fwd = { g_camFwdX * olen, g_camFwdY * olen, g_camFwdZ * olen };
                            *(Vec3*)(ho + OFFSET_HitObject_RayDir) = fwd;
                        }
                    }
                    usleep(200);
                    continue;
                }

                Vec3 bo = {0,0,0};
                if (!SafeRead(ho + OFFSET_HitObject_BulletOrigin, &bo, sizeof(bo)) ||
                    isnan(bo.x) || isnan(bo.y) || isnan(bo.z)) { usleep(300); continue; }

                BOOL bulletChanged = (ho != lastHitObj) ||
                    (fabsf(bo.x - lastBulletOrigin.x) > 0.0005f) ||
                    (fabsf(bo.y - lastBulletOrigin.y) > 0.0005f) ||
                    (fabsf(bo.z - lastBulletOrigin.z) > 0.0005f);

                uintptr_t targetPawn = g_silentTargetPawn;
                if (!IsValidPtr(targetPawn)) { usleep(300); continue; }

                if (bulletChanged) {
                    lastHitObj = ho;
                    lastBulletOrigin = bo;
                    shotBodyPart = RollSilentBodyPart(g_silentBodyPart);

                    Vec3 fresh = GetLiveAimWorld(targetPawn, shotBodyPart);
                    if (fresh.x != 0 || fresh.y != 0 || fresh.z != 0) {
                        liveTarget = fresh;
                        liveValid = YES;
                    } else if (!IsUnityObjectAliveFast((void*)targetPawn)) {
                        usleep(200);
                        continue;
                    }
                    Vec3 targetPos = liveValid ? liveTarget : (Vec3){g_silentTargetX, g_silentTargetY, g_silentTargetZ};
                    if (targetPos.x == 0 && targetPos.y == 0 && targetPos.z == 0) { usleep(200); continue; }

                    uint64_t start = mach_absolute_time();
                    uint64_t elapsedUs;
                    int guard = 0;
                    do {
                        if (!g_isActivated || !g_inMatch || !g_localAlive || !g_silentActive) break;
                        ApplySilentAimRaw(ho, targetPawn, targetPos);
                        guard++;
                        if ((guard & 1) == 0) {
                            Vec3 f2 = GetLiveAimWorld(targetPawn, shotBodyPart);
                            if (f2.x != 0 || f2.y != 0 || f2.z != 0) {
                                targetPos = f2;
                                liveTarget = f2;
                                liveValid = YES;
                            }
                        }
                        uint64_t t = mach_absolute_time() - start;
                        elapsedUs = (t * tb.numer / tb.denom) / 1000;
                        uintptr_t cur = *(uintptr_t*)(mp + OFFSET_Player_LocalHitObject);
                        if (IsValidPtr(cur) && cur != ho) break;
                    } while (elapsedUs < 50000 && guard < 50000);
                } else {
                    Vec3 fresh = GetLiveAimWorld(targetPawn, shotBodyPart);
                    Vec3 targetPos;
                    if (fresh.x != 0 || fresh.y != 0 || fresh.z != 0) {
                        targetPos = fresh;
                        liveTarget = fresh;
                        liveValid = YES;
                    } else if (!IsUnityObjectAliveFast((void*)targetPawn)) {
                        usleep(200);
                        continue;
                    } else {
                        targetPos = liveValid ? liveTarget : (Vec3){g_silentTargetX, g_silentTargetY, g_silentTargetZ};
                    }
                    if (targetPos.x != 0 || targetPos.y != 0 || targetPos.z != 0) {
                        ApplySilentAimRaw(ho, targetPawn, targetPos);
                    }
                    usleep(100);
                }
            } @catch (NSException *e) {
                lastHitObj = 0;
                lastCachedHitObj = 0;
                usleep(5000);
            }
        }
    }
    return NULL;
}

void StartSilentAimThread(void) {
    if (g_silentThreadStarted) return;
    g_silentThreadStarted = YES;
    pthread_t th;
    pthread_create(&th, NULL, silentThreadFunc, NULL);
    pthread_detach(th);
}

static BOOL isPlayerSittingOrLying(void* player, Vec3 footWS, Vec3 headWS) {
    if (pIsCrouching && IsUnityObjectAliveFast(player)) {
        if (pIsCrouching(player)) return YES;
    }
    float hf = headWS.y - footWS.y;
    if (hf > 0.1f && hf < 1.2f) return YES;
    return NO;
}

static float BodyPartOffsetY(int part) {
    if (part == AimBodyPartHead) return 0.05f;
    if (part == AimBodyPartNeck) return -0.20f;
    return -0.45f;
}

static void applyNoHookMods(uintptr_t localPlayerPtr) {
    static BOOL prevSpeedfire = NO, prevSpeed = NO, prevNoReload = NO;
    uintptr_t attrs = 0;
    if (SafeRead(localPlayerPtr + OFFSET_Player_Attributes, &attrs, sizeof(attrs)) && IsValidPtr(attrs)) {
        if (g_speedfire) {
            float scale = 1.0f / (g_speedfireLevel > 1.0f ? g_speedfireLevel : 1.0f);
            if (scale < 0.1f) scale = 0.1f;
            *(float*)(attrs + OFFSET_Attributes_FireIntervalScale)    = scale;
            *(float*)(attrs + OFFSET_Attributes_FireIntervalScaleTwo) = scale;
            prevSpeedfire = YES;
        } else if (prevSpeedfire) {
            *(float*)(attrs + OFFSET_Attributes_FireIntervalScale)    = 1.0f;
            *(float*)(attrs + OFFSET_Attributes_FireIntervalScaleTwo) = 1.0f;
            prevSpeedfire = NO;
        }

        if (g_speed) {
            float spd = g_speedLevel >= 1.0f ? g_speedLevel : 1.0f;
            *(float*)(attrs + OFFSET_Attributes_RunSpeedUpScale) = spd;
            *(float*)(attrs + OFFSET_Attributes_MoveSpeedScale)  = spd;
            prevSpeed = YES;
        } else if (prevSpeed) {
            *(float*)(attrs + OFFSET_Attributes_RunSpeedUpScale) = 1.0f;
            *(float*)(attrs + OFFSET_Attributes_MoveSpeedScale)  = 1.0f;
            prevSpeed = NO;
        }

        if (g_noReload) {
            *(uint8_t*)(attrs + OFFSET_Attributes_ReloadNoConsume) = 1;
            *(uint8_t*)(attrs + OFFSET_Attributes_ShootNoReload)   = 1;
            *(float*)(attrs + OFFSET_Attributes_ReloadScale)       = 0.01f;
            prevNoReload = YES;
        } else if (prevNoReload) {
            *(uint8_t*)(attrs + OFFSET_Attributes_ReloadNoConsume) = 0;
            *(uint8_t*)(attrs + OFFSET_Attributes_ShootNoReload)   = 0;
            *(float*)(attrs + OFFSET_Attributes_ReloadScale)       = 1.0f;
            prevNoReload = NO;
        }
    }

    if (g_noRecoil || g_straightBullet || g_aimHead || g_aimNeck) {
        uintptr_t weapon = 0;
        if (SafeRead(localPlayerPtr + OFFSET_Player_ActiveWeapon, &weapon, sizeof(weapon)) && IsValidPtr(weapon)) {
            uintptr_t feel = 0;
            if (SafeRead(weapon + OFFSET_Weapon_GunFeelProfile, &feel, sizeof(feel)) && IsValidPtr(feel)) {
                *(uint8_t*)(feel + OFFSET_GunFeel_EnableRecoil)       = 0;
                *(uint8_t*)(feel + OFFSET_GunFeel_EnableVisualRecoil) = 0;
                *(float*)(feel + OFFSET_GunFeel_VisualPitchScale)     = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_VisualFollowRealRecoil) = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_HipRecoilPitchNoise)  = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_CrouchRecoilScale)    = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_HipRecoilPitchMax)    = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_HipRecoilYawScale)    = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_HipRecoilPitchMin)    = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsSpreadLimit)       = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsSpreadStart)       = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_HipSpreadLimit)       = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_HipSpreadStart)       = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsRecoilYawNoise)    = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsRecoilPitchNoise)  = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_HipRecoilYawMin)      = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsRecoilYawMin)      = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsRecoilPitchMax)    = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsRecoilPitchScale)  = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_HipRecoilYawMax)      = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsRecoilYawScale)    = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsRecoilPitchMin)    = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsRecoilYawMax)      = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_HipRecoilPitchScale)  = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_VisualMaxPitch)       = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_VisualMaxYaw)         = 0.0f;
                *(float*)(feel + OFFSET_GunFeel_VisualYawScale)       = 0.0f;
            }
        }
    }

    if (g_aimHead || g_aimNeck) {
        uintptr_t weapon = 0;
        if (SafeRead(localPlayerPtr + OFFSET_Player_ActiveWeapon, &weapon, sizeof(weapon)) && IsValidPtr(weapon)) {
            uintptr_t feel = 0;
            if (SafeRead(weapon + OFFSET_Weapon_GunFeelProfile, &feel, sizeof(feel)) && IsValidPtr(feel)) {
                *(float*)(feel + OFFSET_GunFeel_AdsSoftMaxH)         = 1.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsSoftMaxV)         = 1.0f;
                *(float*)(feel + OFFSET_GunFeel_AdsSoftSustain)      = 1.0f;
                *(float*)(feel + OFFSET_GunFeel_HipSoftSustain)      = 1.0f;
                *(uint32_t*)(feel + OFFSET_GunFeel_StrongAimAssistShot) = 1;
            }
        }
    }
}

static void pollTick(void) {
    @autoreleasepool {
    @try {
        if (!g_isActivated) { enterRecovery(5); return; }
        if (g_recoveryFrames > 0) {
            g_recoveryFrames--;
            g_inMatch = NO; g_localAlive = NO;
            g_silentActive = NO; g_silentTargetValid = NO;
            return;
        }
        if (!g_base || !pCam || !pCurrentMatch) { enterRecovery(2); return; }
        void* cam = pCam();
        if (!IsUnityObjectAliveFast(cam)) {
            if (g_inMatch && g_missFrames < 6) { g_missFrames++; return; }
            enterRecovery(2); return;
        }
        g_lastCam = cam;

        if (!pW2S || !pGetTransform || !pPos || !pGetW || !pGetH) { clearTargets(); return; }

        int pw = pGetW(cam);
        int ph = pGetH(cam);
        if (pw <= 0 || ph <= 0 || pw > 8192 || ph > 8192) {
            if (g_inMatch && g_missFrames < 6) { g_missFrames++; return; }
            enterRecovery(2); return;
        }
        g_uScreenW = (float)pw;
        g_uScreenH = (float)ph;

        void* camTrans = pGetTransform(cam);
        if (!IsValidPtr((uintptr_t)camTrans)) {
            if (g_inMatch && g_missFrames < 6) { g_missFrames++; return; }
            enterRecovery(2); return;
        }
        Vec3 camPos = pPos(camTrans);
        if (!IsValidVec3(camPos)) {
            if (g_inMatch && g_missFrames < 6) { g_missFrames++; return; }
            enterRecovery(2); return;
        }
        if (pTransformForward) {
            Vec3 fwd = pTransformForward(camTrans);
            float fl = V3_Len(fwd);
            if (fl > 0.01f && isfinite(fl)) {
                g_camFwdX = fwd.x / fl; g_camFwdY = fwd.y / fl; g_camFwdZ = fwd.z / fl;
                g_camFwdValid = YES;
            }
        }

        NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];

        void* match = pCurrentMatch();
        if (!IsValidPtr((uintptr_t)match)) {
            if (g_inMatch && g_missFrames < 6) { g_missFrames++; return; }
            enterRecovery(2); return;
        }

        uintptr_t localPlayerPtr = 0;
        uintptr_t lpRaw = 0;
        if (SafeRead((uintptr_t)match + OFFSET_Match_LocalPlayer, &lpRaw, sizeof(lpRaw)) && IsUnityObjectAliveFast((void*)lpRaw)) {
            localPlayerPtr = lpRaw;
        }
        if (!localPlayerPtr && pGetLocalPlayer) {
            void* lp = pGetLocalPlayer(match);
            if (IsUnityObjectAliveFast(lp)) localPlayerPtr = (uintptr_t)lp;
        }
        if (!IsUnityObjectAliveFast((void*)localPlayerPtr)) {
            if (g_inMatch && g_missFrames < 6) { g_missFrames++; return; }
            enterRecovery(2); return;
        }
        g_missFrames = 0;

        if (!g_playerTypeObj && pObjectGetType) {
            void* tObj = pObjectGetType((void*)localPlayerPtr);
            if (IsValidPtr((uintptr_t)tObj)) g_playerTypeObj = tObj;
        }

        if (g_cachedLen == 0 || (now - g_lastPlayerScan) >= 0.12) {
            g_lastPlayerScan = now;
            uintptr_t newLen = 0;
            if (g_playerTypeObj && pFindObjectsOfType) {
                void* arr = pFindObjectsOfType(g_playerTypeObj);
                uintptr_t arrLen = 0;
                if (IsValidPtr((uintptr_t)arr) && SafeRead((uintptr_t)arr + 0x18, &arrLen, sizeof(arrLen)) && arrLen > 0 && arrLen <= 180) {
                    for (uintptr_t k = 0; k < arrLen; k++) {
                        void* pObj = NULL;
                        if (SafeRead((uintptr_t)arr + 0x20 + k * sizeof(void*), &pObj, sizeof(pObj)) && IsUnityObjectAliveFast(pObj)) {
                            g_cachedPlayers[newLen++] = pObj;
                        }
                    }
                }
            }
            if (newLen == 0) {
                uintptr_t dictOffsets[2] = { OFFSET_Match_PlayersDict1, OFFSET_Match_PlayersDict2 };
                for (int di = 0; di < 2; di++) {
                    uintptr_t dictPtr = 0;
                    if (!SafeRead((uintptr_t)match + dictOffsets[di], &dictPtr, sizeof(dictPtr)) || !IsValidPtr(dictPtr)) continue;
                    uintptr_t entries = 0;
                    int32_t count = 0;
                    uintptr_t entLen = 0;
                    if (!SafeRead(dictPtr + 0x18, &entries, sizeof(entries)) || !IsValidPtr(entries)) continue;
                    if (!SafeRead(dictPtr + 0x20, &count, sizeof(count)) || count <= 0 || count > 180) continue;
                    if (!SafeRead(entries + 0x18, &entLen, sizeof(entLen)) || entLen == 0 || (uintptr_t)count > entLen) continue;
                    for (int32_t k = 0; k < count && newLen < 180; k++) {
                        uintptr_t e = entries + 0x20 + (uintptr_t)k * 24;
                        int32_t hashCode = -1;
                        void* val = NULL;
                        if (SafeRead(e, &hashCode, sizeof(hashCode)) && hashCode >= 0) {
                            if (SafeRead(e + 0x10, &val, sizeof(val)) && IsUnityObjectAliveFast(val)) {
                                BOOL dup = NO;
                                for (uintptr_t d = 0; d < newLen; d++) { if (g_cachedPlayers[d] == val) { dup = YES; break; } }
                                if (!dup) g_cachedPlayers[newLen++] = val;
                            }
                        }
                    }
                }
            }
            if (newLen > 0) g_cachedLen = newLen;
        }
        uintptr_t len = g_cachedLen;
        void** data = g_cachedPlayers;

        BOOL localAlive = YES;
        if (pIsDead   && pIsDead((void*)localPlayerPtr))   localAlive = NO;
        if (pIsDieing && pIsDieing((void*)localPlayerPtr)) localAlive = NO;

        BOOL wasAlive = g_wasAlive;
        g_localAlive = localAlive;
        g_wasAlive = localAlive;

        if (localPlayerPtr != g_lastLocalPlayer) {
            g_lastLocalPlayer = localPlayerPtr;
            clearTargets();
        }
        g_inMatch = YES;

        if (wasAlive && !g_localAlive) {
            g_silentActive = NO; g_silentTargetValid = NO;
            g_silentMyPawn = 0; g_silentTargetPawn = 0;
            clearTargets();
        }

        if (!g_localAlive) {
            g_silentActive = NO; g_silentTargetValid = NO;
            g_silentMyPawn = 0; g_silentTargetPawn = 0;
            return;
        }

        applyNoHookMods(localPlayerPtr);

        Vec3 losOrigin = camPos;
        if (pGetHeadTF && pGetTransform && pPos) {
            void* lHead = pGetHeadTF((void*)localPlayerPtr);
            if (IsUnityObjectAliveFast(lHead)) {
                void* lHeadTr = pGetTransform(lHead);
                if (IsValidPtr((uintptr_t)lHeadTr)) {
                    Vec3 lh = pPos(lHeadTr);
                    if (IsValidVec3(lh)) losOrigin = lh;
                }
            }
        }

        void* closestEnemy = NULL;
        float minScreenDist = 9999.0f;
        Vec3 closestAimWorld = {0,0,0};
        CGPoint screenCenter = CGPointMake(g_uScreenW/2.0f, g_uScreenH/2.0f);
        NSMutableDictionary *newTargets = [NSMutableDictionary dictionaryWithCapacity:kMaxTargets];

        os_unfair_lock_lock(&g_lock);
        NSDictionary *prevTargets = g_targets ? [g_targets copy] : nil;
        os_unfair_lock_unlock(&g_lock);

        for (uintptr_t j = 0; j < len; j++) {
            if (newTargets.count >= kMaxTargets) break;
            void* player = data[j];
            if (!player || (uintptr_t)player == localPlayerPtr) continue;
            if (!IsUnityObjectAliveFast(player)) continue;

            uint32_t pID = 0;
            if (!SafeRead((uintptr_t)player + OFFSET_Player_PlayerID, &pID, sizeof(pID)) || pID == 0) continue;

            if (pIsDead && pIsDead(player)) continue;
            BOOL isKnocked = (pIsDieing && pIsDieing(player)) ? YES : NO;

            NSNumber *key = @((uintptr_t)player);
            ESPTarget *t = prevTargets[key];
            if (!t) { t = [[ESPTarget alloc] init]; t.teamCached = NO; }

            if (!t.teamCached && pIsTeammate) {
                t.isTeammate = pIsTeammate(player, false) ? YES : NO;
                t.teamCached = YES;
            }
            if (t.isTeammate) continue;

            int hp = t.cachedHp;
            if (now - t.hpLastPoll > 0.25 || hp <= 0) {
                if (pGetCurHP) hp = pGetCurHP(player);
                t.hpLastPoll = now;
            }
            int maxHp = t.cachedMaxHp;
            if (maxHp <= 0 && pGetMaxHP) {
                maxHp = pGetMaxHP(player);
                if (maxHp > 0 && maxHp < 100000) t.cachedMaxHp = maxHp;
            }
            if (maxHp <= 0 || maxHp > 100000) maxHp = 100;
            if (hp <= 0) continue;
            if (hp > maxHp) hp = maxHp;
            t.cachedHp = hp;

            uint8_t botByte = 0;
            SafeRead((uintptr_t)player + OFFSET_Player_IsClientBot, &botByte, sizeof(botByte));
            BOOL isBot = (botByte != 0);
            if (isBot && !g_bot) continue;

            char tName[64] = {0};
            if (t.name.length > 0) strncpy(tName, [t.name UTF8String], 63);
            else {
                if (pGetNickName) {
                    void* retN = pGetNickName(player);
                    if (IsValidPtr((uintptr_t)retN)) u16to8(retN, tName, 64);
                }
                if (tName[0] == 0) {
                    strcpy(tName, isBot ? "Bot" : "Player");
                }
            }

            void* trans = pGetTransform(player);
            if (!IsValidPtr((uintptr_t)trans)) continue;
            Vec3 footWS = pPos(trans);
            if (!IsValidVec3(footWS)) continue;

            Vec3 headWS = {0,0,0};
            BOOL headFresh = NO;
            if (t.headCached && (now - t.headLastPoll) < 0.05) {
                headWS = t.cachedHeadWS;
                headFresh = YES;
            }
            if (!headFresh && pGetHeadTF) {
                void* retHH = pGetHeadTF(player);
                if (IsUnityObjectAliveFast(retHH)) {
                    void* headTrans = pGetTransform(retHH);
                    if (IsValidPtr((uintptr_t)headTrans)) {
                        Vec3 hw = pPos(headTrans);
                        if (IsValidVec3(hw)) {
                            headWS = hw;
                            t.cachedHeadWS = hw;
                            t.headCached = YES;
                        }
                    }
                }
                t.headLastPoll = now;
            }
            if (!IsValidVec3(headWS)) { headWS = footWS; headWS.y += 1.6f; }
            if (isKnocked) headWS.y = footWS.y + 0.6f;

            float heightDiff = headWS.y - footWS.y;
            if (heightDiff < -0.5f || heightDiff > 3.2f) continue;

            if (!IsValidVec3(t.refPos)) {
                t.refPos = footWS; t.lastMoveTime = now; t.isGhost = NO;
            } else {
                float dR = V3_Len(V3_Sub(footWS, t.refPos));
                if (dR > 0.25f) { t.refPos = footWS; t.lastMoveTime = now; }
            }

            BOOL sitting;
            if (t.sitCached && (now - t.sitLastPoll) < 0.5) {
                sitting = t.cachedSitting;
            } else {
                sitting = isPlayerSittingOrLying(player, footWS, headWS);
                t.cachedSitting = sitting;
                t.sitLastPoll = now;
                t.sitCached = YES;
            }
            t.isGhost = NO;
            t.lastSeen = now;

            Vec3 footSp = pW2S(cam, footWS);
            if (!isfinite(footSp.x) || !isfinite(footSp.y) || !isfinite(footSp.z)) continue;

            float dx = footWS.x - camPos.x, dy = footWS.y - camPos.y, dz = footWS.z - camPos.z;
            float dist3d = sqrtf(dx*dx + dy*dy + dz*dz);
            if (!isfinite(dist3d) || dist3d < 0.2f || dist3d > g_maxDist) continue;

            t.name = [NSString stringWithUTF8String:tName];
            t.hpRatio = (float)hp / (float)maxHp;
            t.isBot = isBot; t.isKnocked = isKnocked; t.distance = dist3d;
            t.isTarget = NO; t.hasValidPos = NO;

            if (footSp.z <= 0.1f) continue;

            Vec3 headSp = pW2S(cam, headWS);
            if (!isfinite(headSp.x) || !isfinite(headSp.y) || !isfinite(headSp.z)) continue;

            Vec3 aimWorld = headWS;
            aimWorld.y += BodyPartOffsetY((int)g_aimBodyPart);

            Vec3 aimSp = pW2S(cam, aimWorld);
            float distC = 9999.0f;
            if (isfinite(aimSp.x) && isfinite(aimSp.y)) {
                distC = sqrtf((aimSp.x-screenCenter.x)*(aimSp.x-screenCenter.x) + (aimSp.y-screenCenter.y)*(aimSp.y-screenCenter.y));
            }
            BOOL canAim = !(isKnocked && g_skipKnocked);

            BOOL wantLock = (g_silentAim || g_aimHead || g_aimNeck);
            if (wantLock && canAim && distC <= g_fov && distC < minScreenDist) {
                if (g_wallCheck && !HasLineOfSight(losOrigin, aimWorld, (uintptr_t)player)) continue;
                minScreenDist = distC;
                closestEnemy = player;
                closestAimWorld = aimWorld;
                t.isTarget = YES;
            }

            t.footScreen = CGPointMake(footSp.x, footSp.y);
            t.headScreen = CGPointMake(headSp.x, headSp.y);
            t.hasValidPos = YES;
            if (!t.renderInit) { t.renderFoot = t.footScreen; t.renderHead = t.headScreen; t.renderInit = YES; }
            newTargets[key] = t;
        }

        if (g_isActivated && closestEnemy && localPlayerPtr && g_inMatch && g_localAlive && g_recoveryFrames == 0) {
            if ((g_aimHead || g_aimNeck) && pLookRotation && pSetAimRotation) {
                BOOL firingOrAim = NO;
                if (pIsFiring && pIsFiring((void*)localPlayerPtr)) firingOrAim = YES;
                if (pIsSighting && pIsSighting((void*)localPlayerPtr)) firingOrAim = YES;
                if (firingOrAim) {
                    int usePart = g_aimHead ? AimBodyPartHead : AimBodyPartNeck;
                    Vec3 boneTarget = closestAimWorld;
                    boneTarget.y = closestAimWorld.y - BodyPartOffsetY((int)g_aimBodyPart) + BodyPartOffsetY(usePart);
                    Vec3 adir = V3_Sub(boneTarget, camPos);
                    float alen = V3_Len(adir);
                    if (alen > 0.1f && isfinite(alen)) {
                        adir.x /= alen; adir.y /= alen; adir.z /= alen;
                        Quat targetRot = pLookRotation(adir);
                        Quat finalRot = targetRot;
                        if (pGetAimRotation && pQuatSlerp) {
                            Quat curRot = pGetAimRotation((void*)localPlayerPtr);
                            finalRot = pQuatSlerp(curRot, targetRot, 0.95f);
                        }
                        pSetAimRotation((void*)localPlayerPtr, finalRot, true);
                    }
                }
            }
            if (g_silentAim || g_straightBullet) {
                StartSilentAimThread();
                g_silentMyPawn = localPlayerPtr;
                if (g_silentAim) {
                    g_silentTargetPawn = (uintptr_t)closestEnemy;
                    g_silentBodyPart = (int)g_aimBodyPart;
                    g_silentTargetX = closestAimWorld.x;
                    g_silentTargetY = closestAimWorld.y;
                    g_silentTargetZ = closestAimWorld.z;
                    g_silentTargetValid = YES;
                    g_silentActive = YES;
                } else {
                    g_silentActive = NO;
                    g_silentTargetValid = NO;
                    g_silentTargetPawn = 0;
                }
            }
        } else {
            if (g_straightBullet && localPlayerPtr && g_inMatch && g_localAlive) {
                StartSilentAimThread();
                g_silentMyPawn = localPlayerPtr;
            } else {
                g_silentMyPawn = 0;
            }
            g_silentActive = NO;
            g_silentTargetValid = NO;
            g_silentTargetPawn = 0;
        }

        NSTimeInterval cutoff = now - 0.45;
        NSMutableArray *dead = [NSMutableArray array];
        for (NSNumber *k in newTargets.allKeys) {
            ESPTarget *t = newTargets[k];
            if (t.lastSeen < cutoff) [dead addObject:k];
        }
        if (dead.count > 0) [newTargets removeObjectsForKeys:dead];

        os_unfair_lock_lock(&g_lock);
        g_targets = newTargets;
        os_unfair_lock_unlock(&g_lock);
    } @catch (NSException *e) {
        enterRecovery(25);
    }
    }
}

void startPolling(void) {
    [NSTimer scheduledTimerWithTimeInterval:0.016 repeats:YES block:^(NSTimer * _Nonnull timer) {
        @autoreleasepool { pollTick(); }
    }];
}

void tryFindUnity(void) {
    if (g_base) return;
    for (int i = 0; i < (int)_dyld_image_count(); i++) {
        const char* nm = _dyld_get_image_name(i);
        if (nm && strstr(nm, "UnityFramework")) {
            g_base = (uintptr_t)_dyld_get_image_header(i);
            resolveFns();
            return;
        }
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        tryFindUnity();
    });
}