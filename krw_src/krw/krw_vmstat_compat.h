#ifndef KRW_VMSTAT_COMPAT_H
#define KRW_VMSTAT_COMPAT_H

#import <mach/mach_host.h>
#import <stdint.h>

// The Terminus sources target the iOS 27 SDK, where HOST_VM_INFO64 is
// 0x68 words (0x1a0 bytes). Older SDK headers ship a shorter struct, so we
// carry our own buffer type and the newer count instead of relying on the
// SDK's vm_statistics64_data_t. Only the leading 0xc8 bytes are consumed by
// the primitive (offsets 0x48, 0x70, 0x90, 0xa0, 0xa8, 0xc0), and that head
// layout is unchanged between SDK generations, so the tail is opaque.

#define KRW_HOST_VM_INFO64_COUNT 0x68

#undef HOST_VM_INFO64_COUNT
#define HOST_VM_INFO64_COUNT KRW_HOST_VM_INFO64_COUNT

typedef struct {
    uint32_t raw[KRW_HOST_VM_INFO64_COUNT];
} KRWVMStatistics64;

_Static_assert(sizeof(KRWVMStatistics64) == 0x1a0,
               "HOST_VM_INFO64 buffer must stay 0x1a0 bytes");

#endif
