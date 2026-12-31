#include "HwbpAimVector.h"
#include "GameOffsets.h"
#include "GameLogic.h"
#include "../drawing_view/offset.h"
#include <QuartzCore/QuartzCore.h>
#include <mach/mach.h>
#include <mach/arm/thread_status.h>

extern "C" kern_return_t mach_vm_read_overwrite(vm_map_t target_task,
                                                mach_vm_address_t address,
                                                mach_vm_size_t size,
                                                mach_vm_address_t data,
                                                mach_vm_size_t *outsize);
extern "C" kern_return_t mach_vm_write(vm_map_t target_task,
                                       mach_vm_address_t address,
                                       vm_offset_t data,
                                       mach_msg_type_number_t dataCnt);
#include <pthread.h>
#include <atomic>
#include <cmath>
#include <cstring>
#include <mutex>

#ifdef MIZZE_KERNEL_BACKEND
#include "KernelMemory.h"
#endif

#if defined(__aarch64__) || defined(__arm64__)
namespace {

constexpr uint64_t kHandlerMethodRva  = GameOffsets::Rva(0x5C59B94); // MMEKAHLMNPB::AILMANIELEA
constexpr uint64_t kModifierMethodRva = GameOffsets::Rva(0x5C5D36C); // OIMHMHBKIHL::MJGFIIOFACL
constexpr uint64_t kHandlerWeaponOff  = 0x10;
constexpr uint64_t kHandlerInfoOff    = 0x28;
constexpr uint64_t kWeaponOwnerOff    = 0x60;
constexpr uint64_t kInfoDirOff        = 0x40;
constexpr uint64_t kInfoOriginOff     = 0x4C;
constexpr uint64_t kBcrEnable4B       = 0x1E5ULL; // E=1, PMC=0b11 (user), BAS=0b1111 (4-byte)
constexpr double   kSnapHoldSec       = 0.14;

struct HwbpSnap {
    bool active = false;
    uint64_t module = 0;
    uint64_t match = 0;
    uint64_t local = 0;
    uint64_t target = 0;
    Vector3 myLoc{};
    Vector3 head{};
    Vector3 body{};
    uint32_t headPercent = 75;
    double updated = 0.0;
};

#pragma pack(push, 4)
struct HwbpExcMsg {
    mach_msg_header_t Head;
    mach_msg_body_t msgh_body;
    mach_msg_port_descriptor_t thread;
    mach_msg_port_descriptor_t task;
    NDR_record_t NDR;
    exception_type_t exception;
    mach_msg_type_number_t codeCnt;
    int64_t code[2];
    char pad[64];
};
struct HwbpReplyMsg {
    mach_msg_header_t Head;
    NDR_record_t NDR;
    kern_return_t RetCode;
};
#pragma pack(pop)

std::mutex gSnapMtx;
HwbpSnap gSnap{};
std::atomic<bool> gEnabled{false};
std::atomic<bool> gArmed{false};
std::atomic<bool> gLoopRunning{false};
std::atomic<uint64_t> gHits{0};

mach_port_t gTargetTask = MACH_PORT_NULL;
mach_port_t gExcPort = MACH_PORT_NULL;
uint64_t gProcessId = 0;
uint64_t gBvr0 = 0;
uint64_t gBvr1 = 0;
double gNextArmCheck = 0.0;

Vector3 gActiveDir{};
bool gActiveDirValid = false;
uint32_t gHeadPhase = 35;

bool ReadMem(uint64_t addr, void *buf, size_t sz) {
    if (!isVaildPtr(addr) || !buf || !sz) return false;
#ifdef MIZZE_KERNEL_BACKEND
    if (_read(static_cast<long>(addr), buf, static_cast<int>(sz))) return true;
#endif
    if (gTargetTask == MACH_PORT_NULL) return false;
    mach_vm_size_t actual = 0;
    return mach_vm_read_overwrite(gTargetTask, addr, sz,
                                  reinterpret_cast<mach_vm_address_t>(buf), &actual) == KERN_SUCCESS &&
           actual == sz;
}

bool WriteMem(uint64_t addr, const void *buf, size_t sz) {
    if (!isVaildPtr(addr) || !buf || !sz) return false;
#ifdef MIZZE_KERNEL_BACKEND
    if (_write(static_cast<long>(addr), buf, static_cast<int>(sz))) return true;
#endif
    if (gTargetTask == MACH_PORT_NULL) return false;
    return mach_vm_write(gTargetTask, addr, reinterpret_cast<vm_offset_t>(buf),
                         static_cast<mach_msg_type_number_t>(sz)) == KERN_SUCCESS;
}

inline bool FiniteVec(const Vector3 &v) {
    return std::isfinite(v.x) && std::isfinite(v.y) && std::isfinite(v.z);
}

bool ComputeNormalizedDir(const Vector3 &from, const Vector3 &to, Vector3 &out) {
    Vector3 d{to.x - from.x, to.y - from.y, to.z - from.z};
    float len2 = d.x * d.x + d.y * d.y + d.z * d.z;
    if (!std::isfinite(len2) || len2 < 1e-6f) return false;
    float inv = 1.0f / std::sqrt(len2);
    out = {d.x * inv, d.y * inv, d.z * inv};
    return FiniteVec(out);
}

void ApplyDebugStateToTaskAndThreads(mach_port_t task, uint64_t bvr0, uint64_t bvr1, bool arm) {
    if (task == MACH_PORT_NULL) return;
    arm_debug_state64_t ds{};
    if (arm && bvr0 && bvr1) {
        ds.__bvr[0] = bvr0;
        ds.__bcr[0] = kBcrEnable4B;
        ds.__bvr[1] = bvr1;
        ds.__bcr[1] = kBcrEnable4B;
    }
    task_set_state(task, ARM_DEBUG_STATE64, reinterpret_cast<thread_state_t>(&ds), ARM_DEBUG_STATE64_COUNT);

    thread_act_array_t threads = nullptr;
    mach_msg_type_number_t tcount = 0;
    if (task_threads(task, &threads, &tcount) == KERN_SUCCESS && threads) {
        for (mach_msg_type_number_t i = 0; i < tcount; ++i) {
            arm_debug_state64_t tds{};
            mach_msg_type_number_t cnt = ARM_DEBUG_STATE64_COUNT;
            if (thread_get_state(threads[i], ARM_DEBUG_STATE64,
                                 reinterpret_cast<thread_state_t>(&tds), &cnt) == KERN_SUCCESS) {
                if (arm && bvr0 && bvr1) {
                    tds.__bvr[0] = bvr0;
                    tds.__bcr[0] = kBcrEnable4B;
                    tds.__bvr[1] = bvr1;
                    tds.__bcr[1] = kBcrEnable4B;
                } else {
                    tds.__bcr[0] = 0;
                    tds.__bcr[1] = 0;
                    tds.__mdscr_el1 &= ~1ULL;
                }
                thread_set_state(threads[i], ARM_DEBUG_STATE64,
                                 reinterpret_cast<thread_state_t>(&tds), ARM_DEBUG_STATE64_COUNT);
            }
            mach_port_deallocate(mach_task_self(), threads[i]);
        }
        vm_deallocate(mach_task_self(), reinterpret_cast<vm_address_t>(threads),
                      tcount * sizeof(thread_act_t));
    }
}

void HandleBreakpoint(mach_port_t thr) {
    arm_thread_state64_t ts{};
    mach_msg_type_number_t tsCnt = ARM_THREAD_STATE64_COUNT;
    arm_debug_state64_t ds{};
    mach_msg_type_number_t dsCnt = ARM_DEBUG_STATE64_COUNT;
    if (thread_get_state(thr, ARM_THREAD_STATE64, reinterpret_cast<thread_state_t>(&ts), &tsCnt) != KERN_SUCCESS ||
        thread_get_state(thr, ARM_DEBUG_STATE64, reinterpret_cast<thread_state_t>(&ds), &dsCnt) != KERN_SUCCESS) {
        return;
    }

    const uint64_t pc = reinterpret_cast<uint64_t>(__darwin_arm_thread_state64_get_pc(ts)) & 0x0000007FFFFFFFFFULL;
    const uint64_t bvr0 = gBvr0 & 0x0000007FFFFFFFFFULL;
    const uint64_t bvr1 = gBvr1 & 0x0000007FFFFFFFFFULL;

    if (pc == bvr0 || pc == bvr1) {
        HwbpSnap snap{};
        {
            std::lock_guard<std::mutex> lock(gSnapMtx);
            snap = gSnap;
        }
        const double now = CACurrentMediaTime();
        const bool valid = gEnabled.load() && snap.active && snap.target != 0 &&
                           snap.updated > 0.0 && (now - snap.updated) <= kSnapHoldSec;

        if (pc == bvr0 && valid) {
            const uint64_t handler = ts.__x[0];
            uint64_t weapon = 0, owner = 0, info = 0;
            if (ReadMem(handler + kHandlerWeaponOff, &weapon, sizeof(weapon)) &&
                ReadMem(weapon + kWeaponOwnerOff, &owner, sizeof(owner)) &&
                owner == snap.local &&
                ReadMem(handler + kHandlerInfoOff, &info, sizeof(info)) &&
                isVaildPtr(info)) {
                Vector3 origin = snap.myLoc;
                Vector3 candOrigin{};
                if (ReadMem(info + kInfoOriginOff, &candOrigin, sizeof(candOrigin)) && FiniteVec(candOrigin)) {
                    origin = candOrigin;
                }
                const bool useHead = (gHeadPhase < snap.headPercent);
                gHeadPhase = (gHeadPhase + 37u) % 100u;
                const Vector3 aimPt = useHead ? snap.head : snap.body;
                Vector3 dir{};
                if (ComputeNormalizedDir(origin, aimPt, dir)) {
                    WriteMem(info + kInfoDirOff, &dir, sizeof(dir));
                    gActiveDir = dir;
                    gActiveDirValid = true;
                    gHits.fetch_add(1);
                }
            }
        } else if (pc == bvr1 && valid && gActiveDirValid) {
            const uint64_t dirPtr = ts.__x[1];
            if (isVaildPtr(dirPtr)) {
                WriteMem(dirPtr, &gActiveDir, sizeof(gActiveDir));
            }
        }

        // Single-step past the instruction, then re-arm on next EXC_BREAKPOINT
        ds.__bcr[0] = 0;
        ds.__bcr[1] = 0;
        ds.__mdscr_el1 |= 1ULL;
        thread_set_state(thr, ARM_DEBUG_STATE64, reinterpret_cast<thread_state_t>(&ds), ARM_DEBUG_STATE64_COUNT);
    } else {
        // Single-step trap finished: clear SS and re-arm if still enabled
        ds.__mdscr_el1 &= ~1ULL;
        if (gEnabled.load() && gBvr0 && gBvr1) {
            ds.__bvr[0] = gBvr0;
            ds.__bcr[0] = kBcrEnable4B;
            ds.__bvr[1] = gBvr1;
            ds.__bcr[1] = kBcrEnable4B;
        } else {
            ds.__bcr[0] = 0;
            ds.__bcr[1] = 0;
        }
        thread_set_state(thr, ARM_DEBUG_STATE64, reinterpret_cast<thread_state_t>(&ds), ARM_DEBUG_STATE64_COUNT);
    }
}

void *HwbpExceptionLoop(void *) {
    while (gLoopRunning.load()) {
        HwbpExcMsg msg{};
        kern_return_t kr = mach_msg(&msg.Head, MACH_RCV_MSG | MACH_RCV_TIMEOUT,
                                    0, sizeof(msg), gExcPort, 250, MACH_PORT_NULL);
        if (kr == MACH_RCV_TIMED_OUT) continue;
        if (kr != KERN_SUCCESS) break;

        if (msg.thread.name != MACH_PORT_NULL) {
            HandleBreakpoint(msg.thread.name);
            mach_port_deallocate(mach_task_self(), msg.thread.name);
        }
        if (msg.task.name != MACH_PORT_NULL) {
            mach_port_deallocate(mach_task_self(), msg.task.name);
        }

        HwbpReplyMsg reply{};
        reply.Head.msgh_bits = MACH_MSGH_BITS(MACH_MSG_TYPE_MOVE_SEND_ONCE, 0);
        reply.Head.msgh_size = sizeof(reply);
        reply.Head.msgh_remote_port = msg.Head.msgh_remote_port;
        reply.Head.msgh_local_port = MACH_PORT_NULL;
        reply.Head.msgh_id = msg.Head.msgh_id + 100;
        reply.NDR = NDR_record;
        reply.RetCode = KERN_SUCCESS;
        mach_msg(&reply.Head, MACH_SEND_MSG, sizeof(reply), 0, MACH_PORT_NULL,
                 MACH_MSG_TIMEOUT_NONE, MACH_PORT_NULL);
    }
    return nullptr;
}

bool EnsureHwbpAttached(uint64_t moduleBase) {
#ifdef MIZZE_KERNEL_BACKEND
    const uint64_t curId = KernelProcessIdentity();
    if (!curId) return false;
    if (gProcessId != curId || gTargetTask == MACH_PORT_NULL) {
        if (gArmed.load() && gTargetTask != MACH_PORT_NULL) {
            ApplyDebugStateToTaskAndThreads(gTargetTask, 0, 0, false);
        }
        if (gTargetTask != MACH_PORT_NULL) {
            mach_port_deallocate(mach_task_self(), gTargetTask);
            gTargetTask = MACH_PORT_NULL;
        }
        kern_return_t err = KERN_SUCCESS;
        gTargetTask = KernelCopyTaskPort(moduleBase, &err);
        if (gTargetTask == MACH_PORT_NULL) return false;
        gProcessId = curId;
        gArmed.store(false);
    }
#else
    if (gTargetTask == MACH_PORT_NULL) return false;
#endif

    if (gExcPort == MACH_PORT_NULL) {
        if (mach_port_allocate(mach_task_self(), MACH_PORT_RIGHT_RECEIVE, &gExcPort) != KERN_SUCCESS) {
            return false;
        }
        if (mach_port_insert_right(mach_task_self(), gExcPort, gExcPort, MACH_MSG_TYPE_MAKE_SEND) != KERN_SUCCESS) {
            mach_port_destroy(mach_task_self(), gExcPort);
            gExcPort = MACH_PORT_NULL;
            return false;
        }
    }

    if (!gLoopRunning.load()) {
        gLoopRunning.store(true);
        pthread_t th{};
        if (pthread_create(&th, nullptr, HwbpExceptionLoop, nullptr) == 0) {
            pthread_detach(th);
        } else {
            gLoopRunning.store(false);
            return false;
        }
    }

    const uint64_t newBvr0 = moduleBase + kHandlerMethodRva;
    const uint64_t newBvr1 = moduleBase + kModifierMethodRva;
    const double now = CACurrentMediaTime();
    if (!gArmed.load() || gBvr0 != newBvr0 || gBvr1 != newBvr1 || now >= gNextArmCheck) {
        gBvr0 = newBvr0;
        gBvr1 = newBvr1;
        gNextArmCheck = now + 1.5;
        task_set_exception_ports(gTargetTask, EXC_MASK_BREAKPOINT, gExcPort,
                                 EXCEPTION_DEFAULT | MACH_EXCEPTION_CODES, THREAD_STATE_NONE);
        ApplyDebugStateToTaskAndThreads(gTargetTask, gBvr0, gBvr1, true);
        gArmed.store(true);
    }
    return true;
}

} // namespace

void HwbpAimVectorSetEnabled(bool enabled) {
    const bool prev = gEnabled.exchange(enabled);
    if (!enabled && prev) {
        gActiveDirValid = false;
        if (gArmed.load() && gTargetTask != MACH_PORT_NULL) {
            ApplyDebugStateToTaskAndThreads(gTargetTask, 0, 0, false);
            gArmed.store(false);
        }
    }
}

void HwbpAimVectorClearTarget(void) {
    std::lock_guard<std::mutex> lock(gSnapMtx);
    gSnap.active = false;
    gSnap.target = 0;
    gActiveDirValid = false;
}

int HwbpAimVectorUpdate(uint64_t moduleBase, uint64_t match, uint64_t local,
                        uint64_t target, const Vector3 &myLoc,
                        const Vector3 &head, const Vector3 &body,
                        uint32_t headPercent) {
    if (!moduleBase || !match || !local) return 1;
    gEnabled.store(true);
    if (!EnsureHwbpAttached(moduleBase)) return 2;

    std::lock_guard<std::mutex> lock(gSnapMtx);
    gSnap.module = moduleBase;
    gSnap.match = match;
    gSnap.local = local;
    gSnap.target = target;
    gSnap.myLoc = myLoc;
    gSnap.head = head;
    gSnap.body = body;
    gSnap.headPercent = headPercent > 100 ? 100 : headPercent;
    gSnap.active = (target != 0 && FiniteVec(head));
    gSnap.updated = CACurrentMediaTime();
    return gSnap.active ? 8 : 5;
}

uint64_t HwbpAimVectorHitCount(void) { return gHits.load(); }
bool HwbpAimVectorIsArmed(void) { return gArmed.load(); }

#else
void HwbpAimVectorSetEnabled(bool) {}
void HwbpAimVectorClearTarget(void) {}
int HwbpAimVectorUpdate(uint64_t, uint64_t, uint64_t, uint64_t, const Vector3 &, const Vector3 &, const Vector3 &, uint32_t) { return 0; }
uint64_t HwbpAimVectorHitCount(void) { return 0; }
bool HwbpAimVectorIsArmed(void) { return false; }
#endif
