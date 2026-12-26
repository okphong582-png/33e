#import "MizzeIntegrity.h"
#import "MizzeLicense.h"
#import "MizzeLeaseAccess.h"
#import "HUDHelper.h"
#include "../esp/Core/MizzeGameProfile.h"
#include <atomic>
#include <cstring>
#include <unistd.h>

static BOOL isHUD = NO;
static std::atomic<MizzeHUDState> hudState{MizzeHUDState::LeaseVerified};

uint64_t MizzeLicenseRuntimeDelta(void) {
    return 0ULL;
}

void MizzeLicenseCopyAccess(unsigned feature, MizzeLeaseAccess *out) {
    if (!out) return;
    *out = {};
    MizzeIntegrityWitness proof{};
    MizzeIntegrityCopyWitness(&proof);
    const double now = MizzeLeaseNow();
    out->epoch = 1ULL;
    out->sessionTag = 1ULL;
    out->integrityBuildTag = proof.buildTag ? proof.buildTag : 1ULL;
    out->proofDelta = 0ULL;
    out->features = MizzeMenu | MizzeKernel | MizzeESP | MizzeAim;
    out->deadline = now + 10.0;
    std::memcpy(out->unityUUID, MizzeGameProfile::UUID(), 16);
    unsigned anyByte = 0;
    for (auto b : out->unityUUID) anyByte |= b;
    if (anyByte == 0) out->unityUUID[0] = 1;
}

void MizzeLicenseMarkKernelReady(unsigned long long tag) {
    (void)tag;
    hudState.store(MizzeHUDState::KernelReady);
}

MizzeHUDState MizzeLicenseHUDState() {
    return hudState.load();
}

BOOL MizzeLicenseConnectionReady() {
    return YES;
}

BOOL MizzeLicenseRecovering() {
    return NO;
}

BOOL MizzeLicenseAuthorized() {
    return YES;
}

NSString *MizzeLicenseMessage() {
    if (!MizzeIntegrityPermitted()) return MizzeIntegrityMessage();
    return @"";
}

NSString *MizzeLicenseSavedKey() {
    return @"";
}

void MizzeLicenseCheck(NSString *key, void (^completion)(BOOL, NSString *)) {
    (void)key;
    if (completion) completion(YES, @"");
}

void MizzeLicenseForget() {
    // No-key build: keep menu authorized.
}

NSData *MizzeLicenseExportSession() {
    const char tag[4] = {'M', 'Z', 'N', 'K'};
    return [NSData dataWithBytes:tag length:sizeof(tag)];
}

BOOL MizzeLicenseImportSession(int fd) {
    isHUD = YES;
    if (fd >= 0) {
        char buf[64];
        (void)read(fd, buf, sizeof(buf));
        close(fd);
    }
    hudState.store(MizzeHUDState::KernelReady);
    return YES;
}

void MizzeLicenseBegin() {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        MizzeIntegrityStart(isHUD);
        hudState.store(isHUD ? MizzeHUDState::KernelReady : MizzeHUDState::LeaseVerified);
    });
}

void MizzeLicenseSelectGame(bool global) {
    if (isHUD || MizzeGameProfile::Global() == global) return;
    StopHUD();
    MizzeGameProfile::Select(global);
}
