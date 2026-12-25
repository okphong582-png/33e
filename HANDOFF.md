# Handoff — FFVN 1.135.1 request

Request: update the Mizze FFVN TIPA project for Free Fire VN 1.135.1, build all features, and fix F04/46 shown during key login.

Measured from supplied IPA: bundle com.garena.ffvn; version 1.135.1; build 2019121493; UnityFramework Mach-O UUID 0f7b57399aa63200a43a28e92b19b104. Supplied UnityFramework.txt has the same UUID and is 207215760 bytes, SHA-256 306f3eb310e3e313f04cc1e111588357695ae231bf0dc716b1f4226a15d7b42f. IPA metadata entry is 58848572 bytes. These are file identities, not verified feature offsets or runtime behavior.

Measured from source: README, kernel-profile.json, VnProfile.h and package_tipa.py target FFVN 1.134.1 build 2019121262 with Unity UUID e50b0e3ad931385b9e4c9ffde6d1b923. F04/46 is raised in sources/MizzeIntegrity.mm when MizzeBrandGuard::VerifyBundleDelta() or CurrentDelta() is nonzero. MizzeBrandGuard.h covers bundle display/name/identifier/executable, App Transport Security, logo integrity, and cached UI checks. Exact failing component was not measured. Source Resources/Info.plist identifies Mizze MK29 and bundle com.mizze.ffvn.kernel.

Build: not attempted. Native Windows session has no make, Theos, iOS SDK, clang, or MIZZE_INTEGRITY_SIGNING_KEY; wsl -l did not show an installed distribution. No iPhone runtime was observed. The toolchain/signing key and installed failing TIPA are absent from this session.

Changes: no game offsets, feature code, or integrity code changed. This handoff is newly created. Read-only IPA/source inspections and work/inspect_ffvn.py succeeded (exit code 0). No feature validation or in-game check was run.

Next verification: inspect the exact installed TIPA and its runtime integrity diagnostic to identify which brand check produces F04/46; obtain a compatible iOS build/signing environment before claiming a package is built. Any game profile requires build-specific evidence and runtime validation.
