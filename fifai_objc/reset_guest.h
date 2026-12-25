#pragma once

#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

static inline const char *rg_find_unityframework_path(void) {
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; ++i) {
        const char *name = _dyld_get_image_name(i);
        if (name && strstr(name, "UnityFramework") != NULL) {
            return name;
        }
    }
    return NULL;
}

static inline void *rg_resolve_symbol(void *ufHandle, const char *sym) {
    if (!sym) return NULL;
    if (ufHandle) {
        void *p = dlsym(ufHandle, sym);
        if (p) return p;
    }
    return dlsym(RTLD_DEFAULT, sym);
}

static inline bool ResetGuestAccountInternal(void) {
    const char *ufPath = rg_find_unityframework_path();
    if (!ufPath) {
        return false;
    }

    void *ufHandle = dlopen(ufPath, RTLD_NOLOAD | RTLD_LOCAL);

    typedef void *(*Il2CppDomainGetFn)(void);
    typedef void **(*Il2CppDomainGetAssembliesFn)(const void *domain, size_t *size);
    typedef const void *(*Il2CppAssemblyGetImageFn)(const void *assembly);
    typedef void *(*Il2CppClassFromNameFn)(const void *image, const char *namespaze, const char *name);
    typedef const void *(*Il2CppClassGetMethodFn)(void *klass, const char *name, int argsCount);
    typedef void *(*Il2CppRuntimeInvokeFn)(const void *method, void *obj, void **params, void **exc);
    typedef void *(*Il2CppThreadCurrentFn)(void);
    typedef void *(*Il2CppThreadAttachFn)(void *domain);

    Il2CppDomainGetFn p_domain_get = (Il2CppDomainGetFn)rg_resolve_symbol(ufHandle, "il2cpp_domain_get");
    Il2CppDomainGetAssembliesFn p_get_assemblies = (Il2CppDomainGetAssembliesFn)rg_resolve_symbol(ufHandle, "il2cpp_domain_get_assemblies");
    Il2CppAssemblyGetImageFn p_asm_get_image = (Il2CppAssemblyGetImageFn)rg_resolve_symbol(ufHandle, "il2cpp_assembly_get_image");
    Il2CppClassFromNameFn p_class_from_name = (Il2CppClassFromNameFn)rg_resolve_symbol(ufHandle, "il2cpp_class_from_name");
    Il2CppClassGetMethodFn p_get_method = (Il2CppClassGetMethodFn)rg_resolve_symbol(ufHandle, "il2cpp_class_get_method_from_name");
    Il2CppRuntimeInvokeFn p_runtime_invoke = (Il2CppRuntimeInvokeFn)rg_resolve_symbol(ufHandle, "il2cpp_runtime_invoke");
    Il2CppThreadCurrentFn p_thread_current = (Il2CppThreadCurrentFn)rg_resolve_symbol(ufHandle, "il2cpp_thread_current");
    Il2CppThreadAttachFn p_thread_attach = (Il2CppThreadAttachFn)rg_resolve_symbol(ufHandle, "il2cpp_thread_attach");

    if (p_domain_get && p_get_assemblies && p_asm_get_image && p_class_from_name && p_get_method) {
        void *domain = p_domain_get();
        if (!domain) {
            return false;
        }
        if (p_thread_current && p_thread_attach && !p_thread_current()) {
            p_thread_attach(domain);
        }

        size_t asmCount = 0;
        void **assemblies = p_get_assemblies(domain, &asmCount);
        if (!assemblies || asmCount == 0) {
            return false;
        }

        void *mgrClass = NULL;
        for (size_t i = 0; i < asmCount; ++i) {
            const void *image = assemblies[i] ? p_asm_get_image(assemblies[i]) : NULL;
            if (!image) continue;
            mgrClass = p_class_from_name(image, "GarenaMSDK", "GarenaMSDKMgr");
            if (mgrClass) break;
        }
        if (!mgrClass) {
            return false;
        }

        const void *getInstMethod = p_get_method(mgrClass, "get_Instance", 0);
        const void *resetMethod   = p_get_method(mgrClass, "ResetGuest", 0);
        if (!getInstMethod || !resetMethod) {
            return false;
        }

        if (p_runtime_invoke) {
            void *exc = NULL;
            void *manager = p_runtime_invoke(getInstMethod, NULL, NULL, &exc);
            if (exc || !manager) {
                return false;
            }
            exc = NULL;
            p_runtime_invoke(resetMethod, manager, NULL, &exc);
            return (exc == NULL);
        }

        typedef void *(*GetManagerDirectFn)(const void *);
        typedef void (*ResetGuestDirectFn)(void *, const void *);
        void *getPtr   = *(void *const *)getInstMethod;
        void *resetPtr = *(void *const *)resetMethod;
        if (!getPtr || !resetPtr) {
            return false;
        }

        void *manager = ((GetManagerDirectFn)getPtr)(getInstMethod);
        if (!manager) {
            return false;
        }
        ((ResetGuestDirectFn)resetPtr)(manager, resetMethod);
        return true;
    }

    uintptr_t base = 0;
    for (int i = 0; i < (int)_dyld_image_count(); i++) {
        const char *nm = _dyld_get_image_name(i);
        if (nm && strstr(nm, "UnityFramework")) {
            base = (uintptr_t)_dyld_get_image_header(i);
            break;
        }
    }
    if (!base) return false;

    typedef void *(*GetManagerFn)();
    typedef void (*ResetGuestFn)(void *);

    uintptr_t getManagerAddress = base + 0x7333464;
    uintptr_t resetGuestAddress = base + 0x7334E68;

    void *manager = ((GetManagerFn)getManagerAddress)();
    if (!manager) {
        return false;
    }

    ((ResetGuestFn)resetGuestAddress)(manager);
    return true;
}