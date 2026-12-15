#include "patch.h"
#include <string.h> // strstr/strncmp

bool getType(unsigned int data) {
    int a = data & 0xffff8000;
    int b = a + 0x00008000;
    int c = b & 0xffff7fff;
    return c;
}

void* get_image_header(const char* image_name, intptr_t* slide) {
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; i++) {
        const char* name = _dyld_get_image_name(i);
        if (name && strstr(name, image_name)) {
            if (slide) *slide = _dyld_get_image_vmaddr_slide(i);
            return (void*)_dyld_get_image_header(i);
        }
    }
    return NULL;
}

MemoryFileInfo getBaseInfo(void) {
    MemoryFileInfo _info = {};
    std::string applicationsPath = "/private/var/containers/Bundle/Application";
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char* name = _dyld_get_image_name(i);
        if (!name) continue;
        std::string fullpath(name);
        if (strncmp(fullpath.c_str(), applicationsPath.c_str(), applicationsPath.size()) == 0) {
            _info.index   = i;
            _info.header  = _dyld_get_image_header(i);
            _info.name    = _dyld_get_image_name(i);
            _info.address = _dyld_get_image_vmaddr_slide(i);
            break;
        }
    }
    return _info;
}

#ifdef __cplusplus
MemoryFileInfo getMemoryFileInfo(const std::string& fileName) {
    MemoryFileInfo _info = {};
    const uint32_t imageCount = _dyld_image_count();
    for (uint32_t i = 0; i < imageCount; i++) {
        const char* name = _dyld_get_image_name(i);
        if (!name) continue;
        std::string fullpath(name);
        if (fullpath.length() < fileName.length()) continue;
        // termina com fileName?
        if (fullpath.compare(fullpath.length() - fileName.length(), fileName.length(), fileName) != 0)
            continue;

        _info.index   = i;
        _info.header  = _dyld_get_image_header(i);
        _info.name    = _dyld_get_image_name(i);
        _info.address = _dyld_get_image_vmaddr_slide(i);
        break;
    }
    return _info;
}
#endif

// Wrapper C (aceita const char*)
MemoryFileInfo getMemoryFileInfoC(const char* fileName) {
#ifdef __cplusplus
    if (fileName && *fileName) {
        return getMemoryFileInfo(std::string(fileName));
    } else {
        // Sem nome → retorna vazio
        MemoryFileInfo empty = {};
        return empty;
    }
#else
    // Se compilado como C puro, devolve vazio
    MemoryFileInfo empty = {};
    (void)fileName;
    return empty;
#endif
}

uintptr_t getAbsoluteAddress(const char* fileName, uintptr_t address) {
    MemoryFileInfo info = {};
    if (fileName && *fileName) {
#ifdef __cplusplus
        info = getMemoryFileInfo(std::string(fileName));
#else
        info = getMemoryFileInfoC(fileName);
#endif
    } else {
        info = getBaseInfo();
    }
    if (info.address == 0) return 0;
    return (uintptr_t)(info.address + (long long)address);
}

bool vm(long long offset, unsigned int data) {
    const char* fileName = NULL;
    uintptr_t address = getAbsoluteAddress(fileName, (uintptr_t)offset);
    if (address == 0) return false;

    kern_return_t err;
    mach_port_t port = mach_task_self();

    err = vm_protect(port, (mach_vm_address_t)address, sizeof(data), false,
                     VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);
    if (err != KERN_SUCCESS) return false;

    if (getType(data)) {
        data = CFSwapInt32(data);
        err = vm_write(port, (mach_vm_address_t)address, (vm_offset_t)&data, sizeof(data));
    } else {
        unsigned short v16 = (unsigned short)data;
        v16 = CFSwapInt16(v16);
        err = vm_write(port, (mach_vm_address_t)address, (vm_offset_t)&v16, sizeof(v16));
    }
    if (err != KERN_SUCCESS) return false;

    err = vm_protect(port, (mach_vm_address_t)address, sizeof(data), false,
                     VM_PROT_READ | VM_PROT_EXECUTE);
    if (err != KERN_SUCCESS) return false;

    return true;
}

uintptr_t GetUnityFrameworkBaseAddr(void) {
    static uintptr_t cachedBase = 0;
    if (cachedBase != 0) return cachedBase;

    const uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; i++) {
        const char* name = _dyld_get_image_name(i);
        if (!name) continue;
        size_t len = strlen(name);
        if ((len >= 15 && strcmp(name + len - 15, "/UnityFramework") == 0) ||
            strstr(name, "UnityFramework.framework/UnityFramework") != nullptr) {
            cachedBase = (uintptr_t)_dyld_get_image_header(i);
            return cachedBase;
        }
    }
    return 0;
}

uint64_t getRealOffset(uint64_t offset) {
    if (offset == 0) return 0;
    uintptr_t ufBase = GetUnityFrameworkBaseAddr();
    if (ufBase != 0) {
        return (uint64_t)(ufBase + (uintptr_t)offset);
    }
    return (uint64_t)getAbsoluteAddress(NULL, (uintptr_t)offset);
}
