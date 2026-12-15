#pragma once
#include <string>
#include <mach/mach.h>
#include <mach-o/dyld.h>
#include <CoreFoundation/CoreFoundation.h>

#ifdef __cplusplus
extern "C" {
#endif

// Tipos totalmente definidos ANTES do bloco C-linkage
typedef struct MemoryFileInfo {
    uint32_t index;
    const struct mach_header *header;
    const char *name;
    long long address;
} MemoryFileInfo;

// Funções com interface C (sem std::string em assinatura)
bool      getType(unsigned int data);
void*     get_image_header(const char* image_name, intptr_t* slide);
uintptr_t getAbsoluteAddress(const char* fileName, uintptr_t address);
bool      vm(long long offset, unsigned int data);
uint64_t  getRealOffset(uint64_t offset);
uintptr_t GetUnityFrameworkBaseAddr(void);

// Pode retornar struct em C: é POD
MemoryFileInfo getBaseInfo(void);

// Wrapper C para quem não pode usar std::string no chamador
MemoryFileInfo getMemoryFileInfoC(const char* fileName);

#ifdef __cplusplus
} // extern "C"
#endif

// Assinatura C++ (fora do extern "C") — permite uso de std::string
#ifdef __cplusplus
MemoryFileInfo getMemoryFileInfo(const std::string& fileName);
#endif
