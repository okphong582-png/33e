#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef struct {
    BOOL valid;
    float fov;
    float origin[3];
    float viewProj[16];
} HHEspCameraState;

typedef struct {
    float x, y, z;
    float headX, headY, headZ;
    float hp;
    float maxHp;
    float dist;
    BOOL isBot;
} HHEspPlayerState;

typedef struct {
    int hpUnread;
    int dead;
    int team;
    int noBone;
    int headFar;
} HHEspRejectStats;

/// Resolves IL2CPP API entry points inside the game's UnityFramework image.
///
/// The addresses come from the Mach-O export trie of the target image, read
/// through HHProcMem (read-only). Nothing is hardcoded: a new game build with
/// different offsets still resolves, because exports are looked up by name.
@interface HHIl2Cpp : NSObject

/// Looks up one exported symbol in the Mach-O image mapped at `base` inside
/// `proc`. Returns 0 when the symbol is absent.
+ (uint64_t)exportNamed:(NSString *)name
              inImageAt:(uint64_t)base
              inProcess:(NSDictionary *)proc;

/// Resolves the usual IL2CPP set and logs it:
///   il2cpp_domain_get, il2cpp_domain_get_assemblies, il2cpp_assembly_get_image,
///   il2cpp_class_from_name, il2cpp_image_get_name
+ (void)runDiagnostics:(NSDictionary *)gameInfo;

/// Read-only ESP snapshot using resolved IL2CPP metadata (no hardcoded offsets).
+ (BOOL)readEspCamera:(HHEspCameraState *)outCam
              players:(HHEspPlayerState *)outPlayers
           maxPlayers:(int)maxPlayers
             outCount:(int *)outCount
              rejects:(HHEspRejectStats * _Nullable)outRejects
             gameInfo:(NSDictionary *)gameInfo
            failCount:(int *)ioFailCount;

@end

NS_ASSUME_NONNULL_END
