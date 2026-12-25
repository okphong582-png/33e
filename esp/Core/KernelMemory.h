#pragma once
#include <cstdint>
#include <mach/mach.h>

void KernelBeginReadFrame(void);
uint64_t KernelProcessIdentity();
bool KernelAimWriteReady();
mach_port_t KernelCopyTaskPort(uint64_t module, kern_return_t *error);
#include "KernelAimCommit.h"
KernelAimCommit::Result KernelCommitFireRotation(uint64_t module, uint64_t match,
    uint64_t local, uint64_t enemy, const KernelAimCommit::Rotation &rotation);
void KernelUpdateAimWorker(uint64_t module, uint64_t match, uint64_t local,
    uint64_t target, bool isNeck, float aimSpeed);
void KernelStopAimWorker(void);
