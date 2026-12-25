#pragma once
#include "SilentAimRemoteLayout.h"
#include <mach/mach.h>
#include "VMLeafRegion.h"
#include "ExecutablePagePolicy.h"
#include <cstdio>
#include <dlfcn.h>

// The iPhone SDK does not expose mach/mach_vm.h to application targets.
extern "C" {
kern_return_t mach_make_memory_entry_64(vm_map_t, memory_object_size_t *, memory_object_offset_t, vm_prot_t, mem_entry_name_port_t *, mem_entry_name_port_t);
kern_return_t mach_vm_map(vm_map_t, mach_vm_address_t *, mach_vm_size_t,
    mach_vm_offset_t, int, mem_entry_name_port_t, memory_object_offset_t,
    boolean_t, vm_prot_t, vm_prot_t, vm_inherit_t);
kern_return_t mach_vm_remap(vm_map_t, mach_vm_address_t *, mach_vm_size_t,
    mach_vm_offset_t, int, vm_map_t, mach_vm_address_t, boolean_t,
    vm_prot_t *, vm_prot_t *, vm_inherit_t);
kern_return_t mach_vm_protect(vm_map_t, mach_vm_address_t, mach_vm_size_t, boolean_t, vm_prot_t);
kern_return_t mach_vm_deallocate(vm_map_t, mach_vm_address_t, mach_vm_size_t);
kern_return_t mach_vm_region_recurse(vm_map_t, mach_vm_address_t *, mach_vm_size_t *,
    natural_t *, vm_region_recurse_info_t, mach_msg_type_number_t *);
}

namespace SilentAimMapping {
struct Result {
    mach_vm_address_t address = 0;
    const char *operation = "";
    kern_return_t error = KERN_SUCCESS;
};
inline kern_return_t RangeProtection(vm_map_t task, mach_vm_address_t address,
                               mach_vm_size_t bytes, vm_prot_t &current, vm_prot_t &maximum) {
    kern_return_t error=KERN_SUCCESS;VMLeafRegion::Region leaf{};
    const bool found=VMLeafRegion::Find(address,bytes,leaf,
        [&](uint64_t requested,unsigned nesting,VMLeafRegion::Region &out){
            mach_vm_address_t region=requested;mach_vm_size_t size=0;natural_t depth=nesting;
            vm_region_submap_info_data_64_t info{};
            mach_msg_type_number_t count=VM_REGION_SUBMAP_INFO_COUNT_64;
            error=mach_vm_region_recurse(task,&region,&size,&depth,
                reinterpret_cast<vm_region_recurse_info_t>(&info),&count);
            if(error!=KERN_SUCCESS)return false;
            out={region,size,depth,!!info.is_submap,info.protection,info.max_protection};return true;
        });
    if(!found)return error==KERN_SUCCESS?KERN_INVALID_ADDRESS:error;
    current=leaf.current;maximum=leaf.maximum;return KERN_SUCCESS;
}
inline kern_return_t Protection(vm_map_t task, mach_vm_address_t address,
                               vm_prot_t &current, vm_prot_t &maximum) {
    return RangeProtection(task,address,SILENT_REMOTE_PAGE,current,maximum);
}

// Share the existing executable file-backed page, retaining its backing object.
// Never write instructions into anonymous memory or request unsigned execution.
// The following anonymous page is private RW state; ADR uses this exact offset.
inline Result Map(vm_map_t target, const void *start, const void *end,
                  mach_vm_size_t stateSize = SILENT_REMOTE_PAGE,
                  mach_vm_size_t codeSize = SILENT_REMOTE_PAGE) {
    const auto source = reinterpret_cast<mach_vm_address_t>(start);
    const auto sourceEnd = reinterpret_cast<mach_vm_address_t>(end);
    if (!stateSize || stateSize % SILENT_REMOTE_PAGE || stateSize > 1024 * 1024 ||
        !source || source % SILENT_REMOTE_PAGE || sourceEnd < source ||
        !codeSize || codeSize % SILENT_REMOTE_PAGE || codeSize > 4*SILENT_REMOTE_PAGE || sourceEnd - source != codeSize)
        return {0, "trang mã sai kích thước/căn lề", KERN_INVALID_ARGUMENT};
    constexpr auto rx = VM_PROT_READ | VM_PROT_EXECUTE;
    constexpr auto rw = VM_PROT_READ | VM_PROT_WRITE;
    vm_prot_t current = 0, maximum = 0;
    auto error = RangeProtection(mach_task_self(), source, codeSize, current, maximum);
    if (error != KERN_SUCCESS) return {0, "đọc quyền trang mã", error};
    if ((current & (rx | VM_PROT_WRITE)) != rx)
        return {0, "trang mã nguồn không phải RX", KERN_PROTECTION_FAILURE};

    // Create a named entry for the original signed file-backed object. Mapping
    // that entry with explicit RX avoids asking vm_protect to add execute to
    // a cross-task remap whose effective maximum may have lost execute.
    memory_object_size_t entrySize = codeSize;
    mem_entry_name_port_t entry = MACH_PORT_NULL;
    const auto entryError = mach_make_memory_entry_64(mach_task_self(), &entrySize,
        source, rx, &entry, MACH_PORT_NULL);
    if (entryError != KERN_SUCCESS || entrySize != codeSize || entry == MACH_PORT_NULL) {
        if (entry != MACH_PORT_NULL) mach_port_deallocate(mach_task_self(), entry);
        return {0, "tạo memory entry cho mã đã ký",
            entryError != KERN_SUCCESS ? entryError : KERN_INVALID_ARGUMENT};
    }
    mach_vm_address_t region = 0;
    const mach_vm_size_t size = codeSize + stateSize;
    error = mach_vm_map(target, &region, size, SILENT_REMOTE_PAGE - 1,
        VM_FLAGS_ANYWHERE, MACH_PORT_NULL, 0, false, rw, rw, VM_INHERIT_NONE);
    if (error != KERN_SUCCESS) {
        mach_port_deallocate(mach_task_self(), entry);
        return {0, "cấp vùng mã và trạng thái", error};
    }
    const auto fail = [&](const char *operation, kern_return_t code) -> Result {
        mach_vm_deallocate(target, region, size);
        return {0, operation, code};
    };
    mach_vm_address_t code = region;
    error = mach_vm_map(target, &code, codeSize, 0,
        VM_FLAGS_FIXED | VM_FLAGS_OVERWRITE, entry, 0, false, rx, rx, VM_INHERIT_NONE);
    mach_port_deallocate(mach_task_self(), entry);
    if (error != KERN_SUCCESS) return fail("map memory entry đã ký với RX", error);
    if (code != region) return fail("địa chỉ memory entry sai", KERN_INVALID_ADDRESS);
    error = RangeProtection(target, region, codeSize, current, maximum);
    if (error != KERN_SUCCESS) return fail("đọc quyền memory entry", error);
    if (!ExecutablePagePolicy::CurrentReadExecute(current,maximum,
            VM_PROT_READ,VM_PROT_WRITE,VM_PROT_EXECUTE)) {
        // On some iOS maps the named entry succeeds but narrows execute away.
        // Try the newer remap RPC with explicit IN/OUT RX, then inspect the
        // target leaf. Never install a callback until the leaf really is RX.
        using RemapNew = kern_return_t (*)(vm_map_t, mach_vm_address_t *, mach_vm_size_t,
            mach_vm_offset_t, int, vm_map_t, mach_vm_address_t, boolean_t,
            vm_prot_t *, vm_prot_t *, vm_inherit_t);
        auto remapNew = reinterpret_cast<RemapNew>(dlsym(RTLD_DEFAULT,"mach_vm_remap_new"));
        if (!remapNew) return fail("iOS thiếu mach_vm_remap_new",KERN_NOT_SUPPORTED);
        mach_vm_address_t remapped = region;
        vm_prot_t requestedCurrent = rx, requestedMaximum = rx;
        error = remapNew(target,&remapped,codeSize,0,
            VM_FLAGS_FIXED | VM_FLAGS_OVERWRITE,mach_task_self(),source,false,
            &requestedCurrent,&requestedMaximum,VM_INHERIT_NONE);
        if (error != KERN_SUCCESS) return fail("remap_new trang mã RX",error);
        if (remapped != region) return fail("remap_new sai địa chỉ",KERN_INVALID_ADDRESS);
        error = RangeProtection(target,region,codeSize,current,maximum);
        if (error != KERN_SUCCESS) return fail("đọc quyền sau remap_new",error);
        if (!ExecutablePagePolicy::CurrentReadExecute(current,maximum,
                VM_PROT_READ,VM_PROT_WRITE,VM_PROT_EXECUTE)) {
            static thread_local char message[160];
            std::snprintf(message,sizeof(message),"remap_new vẫn chỉ đọc (cur=%d max=%d)",current,maximum);
            return fail(message,KERN_PROTECTION_FAILURE);
        }
    }
    error = RangeProtection(target, region + codeSize, stateSize, current, maximum);
    if (error != KERN_SUCCESS) return fail("đọc quyền trạng thái memory entry", error);
    if (current != rw || maximum != rw)
        return fail("trạng thái memory entry không phải RW", KERN_PROTECTION_FAILURE);
    return {region, "", KERN_SUCCESS};
}
} // namespace SilentAimMapping
