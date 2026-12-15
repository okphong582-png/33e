#pragma once
#include <mach-o/dyld.h>
#include <vector>
#include <map>
#include <string>
#include <sstream>
#include <string.h>     // memcpy, strlen
#import <Foundation/Foundation.h>

#define ASLR_BIAS _dyld_get_image_vmaddr_slide

#ifdef MONO_THROW
#  undef MONO_THROW
#endif

#if defined(__cplusplus)
#  if __has_feature(cxx_exceptions)
     // Compilação COM exceções (ex.: -fexceptions)
#    define MONO_THROW(e) throw e
#  else
     // Compilação SEM exceções (ex.: -fno-exceptions)
#    define MONO_THROW(e) do { (void)sizeof(e); } while(0)
#  endif
#else
   // Código C puro nunca lança exceções
#  define MONO_THROW(e) do { } while(0)
#endif
// ---------------------------------------------------------------------------
template <typename T>
struct monoArray {
    void *klass;
    void *monitor;
    void *bounds;
    int32_t capacity;
    T m_Items[0];

    int32_t getCapacity() const { return capacity; }
    T* getPointer() { return m_Items; }

    std::vector<T> toCPPlist() const {
        std::vector<T> ret;
        ret.reserve(capacity);
        for (int i = 0; i < capacity; i++) ret.push_back(m_Items[i]);
        return ret;
    }

    bool copyFrom(const std::vector<T>& vec) {
        return copyFrom((T*)vec.data(), (int)vec.size());
    }

    bool copyFrom(T* arr, int size) {
        if (size < capacity) return false;
        memcpy(m_Items, arr, size * sizeof(T));
        return true;
    }

    void copyTo(T* arr) const {
        memcpy(arr, m_Items, sizeof(T) * capacity);
    }

    // operator[] sem verificação
    T& operator[](int index) { return m_Items[index]; }
    const T& operator[](int index) const { return m_Items[index]; }

    // 'at' com verificação; sem exceções, retorna dummy estático
    T& at(int index) {
        if (index < 0 || index >= getCapacity()) {
            static T dummy{};
            MONO_THROW(std::out_of_range("Index out of range"));
            return dummy;
        }
        return m_Items[index];
    }
    const T& at(int index) const {
        if (index < 0 || index >= getCapacity()) {
            static T dummy{};
            MONO_THROW(std::out_of_range("Index out of range"));
            return dummy;
        }
        return m_Items[index];
    }

    bool empty() const { return getCapacity() <= 0; }

    static monoArray<T>* Create(int cap) {
        size_t bytes = sizeof(monoArray<T>) + sizeof(T) * cap;
        auto monoArr = (monoArray<T>*)malloc(bytes);
        if (monoArr) {
            memset(monoArr, 0, bytes);
            monoArr->capacity = cap;
        }
        return monoArr;
    }
    static monoArray<T>* Create(const std::vector<T>& vec) { return Create((T*)vec.data(), (int)vec.size()); }
    static monoArray<T>* Create(T* arr, int size) {
        monoArray<T>* monoArr = Create(size);
        if (monoArr) monoArr->copyFrom(arr, size);
        return monoArr;
    }
};

typedef struct _monoString {
    void *klass;
    void *monitor;
    int length;     // número de chars UTF-16
    char chars[1];  // UTF-16LE inline (pareado)

    int getLength() const { return length; }
    char* getChars() { return chars; }

    NSString* toNSString() const {
        return [[NSString alloc] initWithBytes:(const void*)(chars)
                                        length:(NSUInteger)(length * 2)
                                      encoding:(NSStringEncoding)NSUTF16LittleEndianStringEncoding];
    }

    // Retorna buffer alocado (o chamador deve dar free())
    char* toCString() const {
        NSString* s = toNSString();
        const char* utf8 = [s UTF8String];
        if (!utf8) return nullptr;
        size_t n = strlen(utf8) + 1;
        char* dup = (char*)malloc(n);
        if (dup) memcpy(dup, utf8, n);
        return dup;
    }

    std::string toCPPString() const {
        NSString* s = toNSString();
        const char* utf8 = [s UTF8String];
        return utf8 ? std::string(utf8) : std::string();
    }
} monoString;

static inline monoString* il2cpp_string_new(const char* str) {
    using tCreate = monoString* (*)(void*, const char*, int, int);
    tCreate String_CreateString = (tCreate)getRealOffset(0x896B6B4);
    return String_CreateString(nullptr, str, 0, (int)strlen(str));
}

template <typename T>
struct monoList {
    void *unk0;
    void *unk1;
    monoArray<T>* items;
    int size;
    int version;

    T* getItems() { return items ? items->getPointer() : nullptr; }
    int getSize() const { return size; }
    int getVersion() const { return version; }
};

template <typename TKey, typename TValue>
struct monoDictionary {
    struct Entry {
        int hashCode, next;
        TKey key;
        TValue value;
    };
    void *klass;
    void *monitor;
    monoArray<int>*    buckets;
    monoArray<Entry>*  entries;
    int count;
    int version;
    int freeList;
    int freeCount;
    void *comparer;
    monoArray<TKey>*   keys;
    monoArray<TValue>* values;
    void *syncRoot;

    std::map<TKey, TValue> toMap() const {
        std::map<TKey, TValue> ret;
        if (!entries) return ret;
        for (int i = 0; i < count; ++i) {
            const Entry& e = entries->at(i);
            ret.emplace(e.key, e.value);
        }
        return ret;
    }

    std::vector<TKey> getKeys() const {
        std::vector<TKey> ret;
        ret.reserve(count);
        if (!entries) return ret;
        for (int i = 0; i < count; ++i) ret.emplace_back(entries->at(i).key);
        return ret;
    }

    std::vector<TValue> getValues() const {
        std::vector<TValue> ret;
        ret.reserve(count);
        if (!entries) return ret;
        for (int i = 0; i < count; ++i) ret.emplace_back(entries->at(i).value);
        return ret;
    }

    int getSize() const { return count; }
    int getVersion() const { return version; }

    bool TryGet(const TKey& key, TValue& out) const {
        if (!entries) return false;
        for (int i = 0; i < count; ++i) {
            const Entry& e = entries->at(i);
            if (e.key == key) { out = e.value; return true; }
        }
        return false;
    }

    TValue Get(const TKey& key) const {
        TValue ret{};
        (void)TryGet(key, ret);
        return ret;
    }

    TValue operator[](const TKey& key) const { return Get(key); }
};
