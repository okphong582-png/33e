#pragma once
#include "MizzeArmor.h"
#include <atomic>
#include <cctype>
#include <cstdint>
#include <cstring>
#include <mutex>

#if defined(__APPLE__)
#include <dlfcn.h>
#include <mach/mach.h>
#include <mach/mach_time.h>
#include <sys/sysctl.h>
#include <sys/types.h>
#include <unistd.h>
#if defined(__aarch64__) || defined(__arm64__)
#include <mach/arm/thread_status.h>
#endif
#endif

namespace MizzeAntiDebug {

#if defined(__APPLE__) && (defined(__aarch64__) || defined(__arm64__))

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline pid_t RawSyscallGetppid() {
    register uint64_t x0 __asm__("x0") = 0;
    register uint64_t x16 __asm__("x16") = static_cast<uint64_t>(MizzeArmor::ArmorConst64<39ULL, 0x1122334455667701ULL>::Get());
    __asm__ volatile(
        "svc #0x80\n"
        : "=r"(x0)
        : "r"(x16)
        : "memory", "cc"
    );
    return static_cast<pid_t>(x0);
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline pid_t RawSyscallGetpid() {
    register uint64_t x0 __asm__("x0") = 0;
    register uint64_t x16 __asm__("x16") = static_cast<uint64_t>(MizzeArmor::ArmorConst64<20ULL, 0x1122334455667702ULL>::Get());
    __asm__ volatile(
        "svc #0x80\n"
        : "=r"(x0)
        : "r"(x16)
        : "memory", "cc"
    );
    return static_cast<pid_t>(x0);
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline int RawSyscallSysctl(int *name, unsigned int namelen, void *oldp, size_t *oldlenp, void *newp, size_t newlen) {
    register uint64_t x0 __asm__("x0") = reinterpret_cast<uint64_t>(name);
    register uint64_t x1 __asm__("x1") = static_cast<uint64_t>(namelen);
    register uint64_t x2 __asm__("x2") = reinterpret_cast<uint64_t>(oldp);
    register uint64_t x3 __asm__("x3") = reinterpret_cast<uint64_t>(oldlenp);
    register uint64_t x4 __asm__("x4") = reinterpret_cast<uint64_t>(newp);
    register uint64_t x5 __asm__("x5") = static_cast<uint64_t>(newlen);
    register uint64_t x16 __asm__("x16") = static_cast<uint64_t>(MizzeArmor::ArmorConst64<202ULL, 0x1122334455667703ULL>::Get());
    uint32_t errFlag = 0;
    __asm__ volatile(
        "svc #0x80\n"
        "cset %w[err], cs\n"
        : "+r"(x0), [err] "=r"(errFlag)
        : "r"(x1), "r"(x2), "r"(x3), "r"(x4), "r"(x5), "r"(x16)
        : "memory", "cc"
    );
    return errFlag ? -1 : static_cast<int>(x0);
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline void EngageDenyAttachOnce() {
    static std::once_flag once;
    std::call_once(once, []() {
        register uint64_t x0 __asm__("x0") = static_cast<uint64_t>(MizzeArmor::ArmorConst64<31ULL, 0x4433221100AABBCCULL>::Get()); // PT_DENY_ATTACH
        register uint64_t x1 __asm__("x1") = 0;
        register uint64_t x2 __asm__("x2") = 0;
        register uint64_t x3 __asm__("x3") = 0;
        register uint64_t x16 __asm__("x16") = static_cast<uint64_t>(MizzeArmor::ArmorConst64<26ULL, 0x5566778899AABBCCULL>::Get()); // SYS_ptrace
        __asm__ volatile(
            "svc #0x80\n"
            : "+r"(x0)
            : "r"(x1), "r"(x2), "r"(x3), "r"(x16)
            : "memory", "cc"
        );
    });
}

#else

inline pid_t RawSyscallGetppid() { return getppid(); }
inline pid_t RawSyscallGetpid() { return getpid(); }
inline int RawSyscallSysctl(int *name, unsigned int namelen, void *oldp, size_t *oldlenp, void *newp, size_t newlen) {
    return sysctl(name, namelen, oldp, oldlenp, newp, newlen);
}
inline void EngageDenyAttachOnce() {}

#endif

MIZZE_ARMOR_INLINE bool ContainsLowerSubstring(const char *haystack, size_t maxLen, const char *needle) {
    if (!haystack || !needle || !needle[0]) return false;
    char lower[64]{};
    size_t n = 0;
    while (n < maxLen && n + 1 < sizeof(lower) && haystack[n] != '\0') {
        lower[n] = static_cast<char>(std::tolower(static_cast<unsigned char>(haystack[n])));
        ++n;
    }
    lower[n] = '\0';
    return std::strstr(lower, needle) != nullptr;
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline uint64_t CheckPrologueInstructions(const void *fn) {
    if (!fn) return MizzeArmor::ArmorConst64<0x50524F4C4E554C4CULL, 0x9988776655443311ULL>::Get();
#if defined(__aarch64__) || defined(__arm64__)
    const volatile uint32_t *insns = reinterpret_cast<const volatile uint32_t *>(fn);
    const uint32_t w0 = MizzeArmor::Barrier(insns[0]);
    const uint32_t w1 = MizzeArmor::Barrier(insns[1]);
    const uint32_t w2 = MizzeArmor::Barrier(insns[2]);
    // Software breakpoint BRK #imm (0xD4200000) / HLT (0xD4400000) / UDF (0x00000000)
    if (w0 == 0u || (w0 & 0xFFE00000u) == 0xD4200000u || (w0 & 0xFFE00000u) == 0xD4400000u ||
        (w1 & 0xFFE00000u) == 0xD4200000u) {
        return MizzeArmor::ArmorConst64<0x42524B50524F4C31ULL, 0x9988776655443312ULL>::Get();
    }
    // 16-byte literal pool hook trampoline: LDR Xn, #imm; BR Xn
    if ((w0 & 0xFF000000u) == 0x58000000u && (w1 & 0xFFFFFC1Fu) == 0xD61F0000u && (w0 & 0x1Fu) == ((w1 >> 5) & 0x1Fu)) {
        return MizzeArmor::ArmorConst64<0x484F4F4B5452414DULL, 0x9988776655443313ULL>::Get();
    }
    // Substrate / ElleKit / Dobby ADRP X16/17; ADD X16/17; BR X16/17
    if ((w0 & 0x9F00001Eu) == 0x90000010u && (w1 & 0xFFC003DEu) == 0x91000010u && (w2 & 0xFFFFFCDFu) == 0xD61F0200u) {
        return MizzeArmor::ArmorConst64<0x454C4C45484F4F4BULL, 0x9988776655443314ULL>::Get();
    }
#endif
    return MizzeArmor::OpaqueZero();
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline uint64_t CheckMachExceptionPorts() {
#if defined(__APPLE__)
    exception_mask_t masks[EXC_TYPES_COUNT]{};
    mach_port_t ports[EXC_TYPES_COUNT]{};
    exception_behavior_t behaviors[EXC_TYPES_COUNT]{};
    thread_state_flavor_t flavors[EXC_TYPES_COUNT]{};
    mach_msg_type_number_t count = EXC_TYPES_COUNT;
    const exception_mask_t queryMask = EXC_MASK_BREAKPOINT;
    using TaskGetExcPortsFn = kern_return_t (*)(task_t, exception_mask_t, exception_mask_array_t,
                                                mach_msg_type_number_t *, exception_port_array_t,
                                                exception_behavior_array_t, exception_flavor_array_t);
    static TaskGetExcPortsFn fnTaskGetExc = nullptr;
    if (!fnTaskGetExc) {
        MIZZE_ARMOR_DECODE_CSTR(sym, "task_get_exception_ports");
        fnTaskGetExc = reinterpret_cast<TaskGetExcPortsFn>(dlsym(RTLD_DEFAULT, sym));
        MIZZE_ARMOR_WIPE_CSTR(sym);
    }
    if (!fnTaskGetExc) return MizzeArmor::OpaqueZero();
    kern_return_t kr = fnTaskGetExc(mach_task_self(), queryMask, masks, &count, ports, behaviors, flavors);
    uint64_t delta = 0;
    if (kr == KERN_SUCCESS) {
        for (mach_msg_type_number_t i = 0; i < count && i < EXC_TYPES_COUNT; ++i) {
            if (MACH_PORT_VALID(ports[i])) {
                delta |= MizzeArmor::ArmorConst64<0x455843504F525421ULL, 0x7766554433221101ULL>::Get();
                mach_port_deallocate(mach_task_self(), ports[i]);
            }
        }
    }
    return MizzeArmor::Barrier(delta ^ MizzeArmor::OpaqueZero());
#else
    return 0ULL;
#endif
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline uint64_t CheckHardwareDebugRegisters() {
#if defined(__APPLE__) && (defined(__aarch64__) || defined(__arm64__))
    arm_debug_state64_t dbg{};
    mach_msg_type_number_t count = ARM_DEBUG_STATE64_COUNT;
    thread_t selfThread = mach_thread_self();
    const kern_return_t kr = thread_get_state(selfThread, ARM_DEBUG_STATE64, reinterpret_cast<thread_state_t>(&dbg), &count);
    mach_port_deallocate(mach_task_self(), selfThread);
    if (kr == KERN_SUCCESS) {
        uint64_t active = (dbg.__mdscr_el1 & 1ULL);
        for (int i = 0; i < 16; ++i) {
            active |= (dbg.__bcr[i] & 1ULL) | (dbg.__wcr[i] & 1ULL);
        }
        if (active != 0ULL) {
            return MizzeArmor::ArmorConst64<0x4857425054524150ULL, 0x7766554433221102ULL>::Get();
        }
    }
#endif
    return MizzeArmor::OpaqueZero();
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline uint64_t CheckStepCadence() {
#if defined(__APPLE__)
    static std::atomic<uint32_t> consecutiveSlow{0};
    static double nsScale = []() {
        mach_timebase_info_data_t tb{};
        mach_timebase_info(&tb);
        return tb.denom ? (static_cast<double>(tb.numer) / static_cast<double>(tb.denom)) : 1.0;
    }();
    const uint64_t t0 = mach_absolute_time();
    uint64_t acc = MizzeArmor::Barrier(t0 ^ 0x9E3779B97F4A7C15ULL);
    for (unsigned i = 0; i < 128; ++i) {
        acc = MizzeArmor::AddMBA(MizzeArmor::Rol64(acc, (i & 15u) + 1u), static_cast<uint64_t>(i) * 0xBF58476D1CE4E5B9ULL);
        acc = MizzeArmor::XorMBA(acc, MizzeArmor::OpaqueZero());
    }
    const uint64_t t1 = mach_absolute_time();
    (void)MizzeArmor::Barrier(acc);
    if (t1 > t0) {
        const double elapsedMs = static_cast<double>(t1 - t0) * nsScale / 1000000.0;
        if (elapsedMs > 1500.0) {
            if (consecutiveSlow.fetch_add(1, std::memory_order_relaxed) + 1 >= 4u) {
                return MizzeArmor::ArmorConst64<0x5354455054524150ULL, 0x7766554433221103ULL>::Get();
            }
        } else {
            consecutiveSlow.store(0, std::memory_order_relaxed);
        }
    }
#endif
    return MizzeArmor::OpaqueZero();
}

MIZZE_ARMOR_NOINLINE MIZZE_ARMOR_HIDDEN
inline uint64_t MeasureDeepDelta(bool includeStepTiming) {
#if defined(__APPLE__)
    uint64_t accDelta = 0;
    pid_t selfPid = 0, parentPid = 0;
    struct kinfo_proc rawInfo{}, libcInfo{}, parentInfo{};
    int rawOk = -1, libcOk = -1;

    MIZZE_CFF_BEGIN(1u, 0x414E5449444247ULL, 16u)
        case 1u: {
            EngageDenyAttachOnce();
            selfPid = RawSyscallGetpid();
            parentPid = RawSyscallGetppid();
            MIZZE_CFF_NEXT(2u);
            break;
        }
        case 2u: {
            int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, selfPid};
            size_t szRaw = sizeof(rawInfo);
            rawOk = RawSyscallSysctl(mib, 4, &rawInfo, &szRaw, nullptr, 0);
            size_t szLibc = sizeof(libcInfo);
            using SysctlFn = int (*)(int *, u_int, void *, size_t *, void *, size_t);
            static SysctlFn fnSysctl = nullptr;
            if (!fnSysctl) {
                MIZZE_ARMOR_DECODE_CSTR(sym, "sysctl");
                fnSysctl = reinterpret_cast<SysctlFn>(dlsym(RTLD_DEFAULT, sym));
                MIZZE_ARMOR_WIPE_CSTR(sym);
            }
            libcOk = fnSysctl ? fnSysctl(mib, 4, &libcInfo, &szLibc, nullptr, 0) : -1;
            MIZZE_CFF_NEXT(3u);
            break;
        }
        case 3u: {
            const bool rawTraced = (rawOk == 0 && (rawInfo.kp_proc.p_flag & P_TRACED) != 0);
            const bool libcTraced = (libcOk == 0 && (libcInfo.kp_proc.p_flag & P_TRACED) != 0);
            if (rawTraced || libcTraced) {
                accDelta |= MizzeArmor::ArmorConst64<0x5054524143454421ULL, 0xA1B2C3D4E5F60001ULL>::Get();
            }
            if (rawOk == 0 && libcOk == 0 && rawTraced != libcTraced) {
                accDelta |= MizzeArmor::ArmorConst64<0x484F4F4B53595343ULL, 0xA1B2C3D4E5F60002ULL>::Get();
            }
            MIZZE_CFF_NEXT(4u);
            break;
        }
        case 4u: {
            if (parentPid > 1) {
                int pmib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, parentPid};
                size_t psz = sizeof(parentInfo);
                if (RawSyscallSysctl(pmib, 4, &parentInfo, &psz, nullptr, 0) == 0) {
                    const char *comm = parentInfo.kp_proc.p_comm;
                    MIZZE_ARMOR_WITH_CSTR(d1, "debugserver", { if (ContainsLowerSubstring(comm, sizeof(parentInfo.kp_proc.p_comm), d1)) accDelta |= 0x5050494444424731ULL; });
                    MIZZE_ARMOR_WITH_CSTR(d2, "lldb",        { if (ContainsLowerSubstring(comm, sizeof(parentInfo.kp_proc.p_comm), d2)) accDelta |= 0x5050494444424732ULL; });
                    MIZZE_ARMOR_WITH_CSTR(d3, "frida",       { if (ContainsLowerSubstring(comm, sizeof(parentInfo.kp_proc.p_comm), d3)) accDelta |= 0x5050494444424733ULL; });
                    MIZZE_ARMOR_WITH_CSTR(d4, "cycript",     { if (ContainsLowerSubstring(comm, sizeof(parentInfo.kp_proc.p_comm), d4)) accDelta |= 0x5050494444424734ULL; });
                }
            }
            MIZZE_CFF_NEXT(5u);
            break;
        }
        case 5u: {
            // Note: do not fail on generic task exception ports alone because jailbreak
            // crash-reporter tweaks (e.g., Cr4shed) can register EXC_MASK_ALL handlers.
            (void)CheckMachExceptionPorts();
            accDelta |= CheckHardwareDebugRegisters();
            if (includeStepTiming) accDelta |= CheckStepCadence();
            return MizzeArmor::Barrier(accDelta | MizzeArmor::OpaqueZero());
        }
    MIZZE_CFF_END(0x444247u)
    return accDelta;
#else
    (void)includeStepTiming;
    return 0ULL;
#endif
}

} // namespace MizzeAntiDebug
