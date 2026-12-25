#pragma once
#include <cctype>
#include <string>
#include "MizzeArmor.h"
namespace MizzeTweakPolicy {
#define MIZZE_TW_FIND(hay, seed, lit) ([&]() -> bool { \
 static constexpr MizzeArmor::ArmorStrBox<MizzeArmor::Mix64((uint64_t)(seed) ^ 0x6D7A7477ULL), sizeof(lit)> _tw(lit); \
 char _tb[sizeof(lit)]; _tw.Decode(_tb); \
 const bool _ok = (hay).find(_tb) != std::string::npos; \
 MizzeArmor::WipeBuffer(_tb); \
 return _ok; \
}())
#define MIZZE_TW_EQ(str, seed, lit) ([&]() -> bool { \
 static constexpr MizzeArmor::ArmorStrBox<MizzeArmor::Mix64((uint64_t)(seed) ^ 0x6D7A7478ULL), sizeof(lit)> _tw(lit); \
 char _tb[sizeof(lit)]; _tw.Decode(_tb); \
 const bool _ok = (str) == _tb; \
 MizzeArmor::WipeBuffer(_tb); \
 return _ok; \
}())
inline bool Root(const std::string &root) {
 if (root.empty() || MIZZE_TW_EQ(root, 101, "/var/jb") || MIZZE_TW_EQ(root, 102, "/private/var/jb")) return true;
 {
  MIZZE_ARMOR_DECODE_CSTR(pre, "/private/preboot/");
  MIZZE_ARMOR_DECODE_CSTR(proc, "/procursus");
  const size_t pl = sizeof("/private/preboot/") - 1;
  const size_t prl = sizeof("/procursus") - 1;
  const bool okPre = root.compare(0, pl, pre) == 0 && root.size() > pl + prl &&
                     root.compare(root.size() - prl, prl, proc) == 0;
  MIZZE_ARMOR_WIPE_CSTR(pre); MIZZE_ARMOR_WIPE_CSTR(proc);
  if (okPre) return true;
 }
 MIZZE_ARMOR_DECODE_CSTR(prefix, "/private/var/containers/Bundle/Application/.jbroot-");
 const size_t plen = sizeof("/private/var/containers/Bundle/Application/.jbroot-") - 1;
 if (root.compare(0, plen, prefix) != 0) { MIZZE_ARMOR_WIPE_CSTR(prefix); return false; }
 MIZZE_ARMOR_WIPE_CSTR(prefix);
 const std::string id = root.substr(plen);
 return !id.empty() && id.find('/') == std::string::npos;
}
inline std::string LowerASCII(std::string text) {
 for (char &ch : text) ch = (char)std::tolower((unsigned char)ch);
 return text;
}
inline bool BlockedTool(const std::string &tail) {
 const std::string lower = LowerASCII(tail);
 return MIZZE_TW_FIND(lower,  1, "frida")
     || MIZZE_TW_FIND(lower,  2, "cycript")
     || MIZZE_TW_FIND(lower,  3, "flex")
     || MIZZE_TW_FIND(lower,  4, "sslkill")
     || MIZZE_TW_FIND(lower,  5, "killswitch")
     || MIZZE_TW_FIND(lower,  6, "localiap")
     || MIZZE_TW_FIND(lower,  7, "satella")
     || MIZZE_TW_FIND(lower,  8, "igamegod")
     || MIZZE_TW_FIND(lower,  9, "dlgmemor")
     || MIZZE_TW_FIND(lower, 10, "h5gg")
     || MIZZE_TW_FIND(lower, 11, "dumpdecrypted")
     || MIZZE_TW_FIND(lower, 12, "clutch")
     || MIZZE_TW_FIND(lower, 13, "bfdecrypt")
     || MIZZE_TW_FIND(lower, 14, "reveal")
     || MIZZE_TW_FIND(lower, 15, "lookin")
     || MIZZE_TW_FIND(lower, 16, "crack")
     || MIZZE_TW_FIND(lower, 17, "keygen")
     || MIZZE_TW_FIND(lower, 18, "patcher")
     || MIZZE_TW_FIND(lower, 19, "mizze")
     || MIZZE_TW_FIND(lower, 20, "lemon")
     || MIZZE_TW_FIND(lower, 21, "synix")
     || MIZZE_TW_FIND(lower, 22, "ffvn-mon");
}
inline bool EndsWith(const std::string &s, const char *suffix) {
 const std::string tail = suffix;
 return s.size() >= tail.size() && s.compare(s.size() - tail.size(), tail.size(), tail) == 0;
}
inline bool ValidTail(const std::string &tail, bool requireDylib) {
 if (tail.empty() || tail[0] == '/') return false;
 if (requireDylib) {
  MIZZE_ARMOR_DECODE_CSTR(dext, ".dylib");
  const bool ok = EndsWith(tail, dext);
  MIZZE_ARMOR_WIPE_CSTR(dext);
  if (!ok) return false;
 }
 return !BlockedTool(tail);
}
inline bool Entry(const std::string &path) {
 MIZZE_ARMOR_DECODE_CSTR(dotApp, ".app/");
 const bool bad = path.empty() || path[0] != '/' || path.find("/../") != std::string::npos ||
                  path.find("/./") != std::string::npos || path.find(dotApp) != std::string::npos;
 MIZZE_ARMOR_WIPE_CSTR(dotApp);
 if (bad) return false;
 struct MarkerSpec { bool requireDylib; bool allowNested; bool isFw; };
 auto checkMarker = [&](const char *dir, bool requireDylib, bool allowNested, bool isFw) -> bool {
  const std::string dirStr = dir;
  size_t pos = path.rfind(dirStr);
  while (pos != std::string::npos) {
   const std::string root = path.substr(0, pos);
   const std::string tail = path.substr(pos + dirStr.size());
   if (Root(root) && ValidTail(tail, requireDylib)) {
    if (isFw) {
     MIZZE_ARMOR_DECODE_CSTR(fwExt, ".framework/");
     const bool fwOk = tail.find(fwExt) != std::string::npos;
     MIZZE_ARMOR_WIPE_CSTR(fwExt);
     if (fwOk) return true;
    } else if (allowNested) {
     return true;
    }
   }
   if (pos == 0) break;
   pos = path.rfind(dirStr, pos - 1);
  }
  return false;
 };
 MIZZE_ARMOR_DECODE_CSTR(d1, "/Library/MobileSubstrate/DynamicLibraries/");
 if (checkMarker(d1, true, true, false)) { MIZZE_ARMOR_WIPE_CSTR(d1); return true; }
 MIZZE_ARMOR_WIPE_CSTR(d1);
 MIZZE_ARMOR_DECODE_CSTR(d2, "/usr/lib/TweakInject/");
 if (checkMarker(d2, true, true, false)) { MIZZE_ARMOR_WIPE_CSTR(d2); return true; }
 MIZZE_ARMOR_WIPE_CSTR(d2);
 MIZZE_ARMOR_DECODE_CSTR(d3, "/Library/Frameworks/");
 if (checkMarker(d3, false, true, true)) { MIZZE_ARMOR_WIPE_CSTR(d3); return true; }
 MIZZE_ARMOR_WIPE_CSTR(d3);
 MIZZE_ARMOR_DECODE_CSTR(d4, "/Library/Application Support/");
 if (checkMarker(d4, true, true, false)) { MIZZE_ARMOR_WIPE_CSTR(d4); return true; }
 MIZZE_ARMOR_WIPE_CSTR(d4);
 MIZZE_ARMOR_DECODE_CSTR(d5, "/usr/local/lib/");
 if (checkMarker(d5, true, true, false)) { MIZZE_ARMOR_WIPE_CSTR(d5); return true; }
 MIZZE_ARMOR_WIPE_CSTR(d5);
 MIZZE_ARMOR_DECODE_CSTR(d6, "/usr/lib/");
 if (checkMarker(d6, true, true, false)) { MIZZE_ARMOR_WIPE_CSTR(d6); return true; }
 MIZZE_ARMOR_WIPE_CSTR(d6);
 return false;
}
}
