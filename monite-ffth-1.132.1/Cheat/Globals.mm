// Cheat/Globals.mm — Missing state globals & stub replacing legacy MoniteAPI.a
#import <UIKit/UIKit.h>

bool showFpsDynamicIsland = false;

bool forceHighFPS = false;
bool resetguest = false;
bool norecoil = false;
bool swapweapon = false;
bool aimsilent = false;
bool fastReload = false;
bool enableBlood = false;
bool noWater = false;
bool fastMedikit = false;
bool infiniteAmmo = false;
bool fastRunWithWeapon = false;
float fastRunSpeed = 1.0f;
float medikitRate = 1.0f;
bool aimsilent2 = false;
bool freemove = false;
bool freeswim = false;
bool forcefog = false;
bool forceHitGroup = false;
bool ghost = false;
bool fastparachute = false;
bool kick = false;

bool aimsilentnew = false;
int g_AimSilentTargetMode = 0; // 0 = NearestToMe, 1 = NearestToCrosshair
int hitaimsilent = 1;          // 1 = Head, 2 = Neck

extern "C" void patch(long int) {
    // Legacy MoniteAPI.a patch() intentionally replaced by verified FFTH 1.132.1 offsets + Dobby hook.
}
