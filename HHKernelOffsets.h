// HHKernelOffsets.h — kernel structure offsets used by HHProcMem.
//
// Every value here is a *candidate*. HHProcMem discovers the name/pid offsets
// at runtime by scanning each `proc` struct with kread (see -probeProcs), so
// those two are only fallbacks. The remaining fields (task pointer, pmap,
// translation-table root) cannot be guessed safely: they must be confirmed for
// the exact kernelcache of the running build (iPhone12,5 / 24B156).
//
// How to confirm one offset quickly:
//   1. grab the decompressed kernelcache (tools/kc_symbols.py can decompress
//      the cached .im4p: `python3 kc_symbols.py <im4p> --dump kernel.bin`)
//   2. Disassemble around a function that touches the field, e.g. for the task
//      pointer: `ptrace`/`proc_task` users, or just look at `_proc_task`? or
//      `getproc`/`kaslr` symbols. `ipsw` and `jtool2` both work for step 2.
//   3. Put the byte offset in the table below, rebuild, and read the
//      "pmap probe" lines in Documents/hoangha.log.
//
// As soon as a value is confirmed on device, replace it here and delete the
// TODO comment. Values marked UNVERIFIED have never been tested on hardware.

#ifndef HH_KERNEL_OFFSETS_H
#define HH_KERNEL_OFFSETS_H

// struct proc: LIST_ENTRY(proc) p_list is first on every xnu build.
#define kOffProcListNext        0x00   // next proc in the allproc list

// struct proc: task pointer. UNVERIFIED on 27.2.1 / xnu-1xxxx.
#define kOffProcTask            0x48   // TODO verify (proc->task)

// struct proc: pid / name. UNVERIFIED — HHProcMem re-discovers both at
// runtime by scanning the struct, these are only printed as a cross-check.
#define kOffProcPID             0x10   // TODO verify
#define kOffProcName            0x16C  // TODO verify (p_name / p_comm)

// struct task: pmap pointer and exc_guard/ast fields. UNVERIFIED.
#define kOffTaskPmap            0xA8   // TODO verify (task->map->pmap is at
                                       // kOffTaskMap + kOffPmapMap; the direct
                                       // field is task->pmap)
#define kOffTaskMap             0x28   // TODO verify (task->map, vm_map_t)
#define kOffPmapMap             0x48   // TODO verify (pmap->pmap? map backref)

// struct pmap: translation table root pointer (ttep). UNVERIFIED.
#define kOffPmapTtep            0x80   // TODO verify (pmap->ttep)

// arm64 with 16 KiB pages: table-entry address mask. Shows up as the mask
// applied to an L1/L2 entry before it is used as a table pointer.
#define kMaskTableEntryAddr     0x0000FFFFFFFFF000ULL  // TODO verify
#define kMaskPageEntryAddr      0x0000FFFFFFFFF000ULL  // TODO verify

// Bits 61:59 of a table descriptor (0b011 = table, 0b001 = block, 0b111 = pte)
#define kMaskDescriptorType     0x7000000000000000ULL

#endif /* HH_KERNEL_OFFSETS_H */
