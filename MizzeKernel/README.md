# Mizze Kernel MK217

- Detects non-approved loaded images and modified key-screen method implementations.
- Retains signed license, device binding, short server lease and signed integrity checks.
- Waits for a nonzero HUD window context and readiness before opening the game.
- Capture privacy stays separate from local visibility. New installs enable it by default; an existing saved preference is respected.
- New TIPA keys start their purchased duration on first server activation. Existing active keys keep their expiry.

The workflow verifies and packages an exact native binary compiled and signed locally. It does **not** compile new native machine code on GitHub. The offline signing key, service account, license stock, admin passwords and private backups are not in this repository. `source/integrity/cover.bin` is omitted from the public source review; this is not a standalone native build kit.

Run `node MizzeKernel/scripts/verify.cjs` then `python MizzeKernel/scripts/package.py`.

The checks run on a host computer. Native iPhone launch, library compatibility and screenshot/recording behavior require device testing. No claim of unbreakable client protection or support for every recorder is made.

The launcher now uses the Mizze website font and black/blue/white styling. Extra greeting, STUDIO label and build footer are removed. Capture privacy keeps menu and ESP visible on the phone.

MK217 removes the Head/Neck aim choices and ignores their saved activation values. It defers library admission out of the dyld loader callback and uses actual shared-cache mapping membership; unsupported images produce an integrity error instead of an unconditional pre-main process exit. Signed key and HUD capability checks remain. This fixes a code path that could cause launch exit; actual device launch has not been verified.

Direct native weapon/fist/outfit/emote skin modifications are not implemented in this release: the available Windows 32-bit skin mechanism is not a verified FFVN iOS 64-bit cosmetic binding. No placeholder skin controls are exposed.

MK217 corrects the false rejection of Apple libobjc-trampolines.dylib, which objc4 deliberately loads outside the shared cache. The exception resolves fixed system/Cryptex paths, checks root ownership and file permissions, and requires the already-loaded Objective-C trampoline symbol to resolve to the scanned Mach-O image. Copies under app Frameworks and other foreign paths remain rejected. Source: https://github.com/apple-oss-distributions/objc4/blob/main/runtime/objc-block-trampolines.mm . Native device launch is still unverified.

MK217 queues a single verification and launch request, waits for network and integrity readiness, and suppresses repeated button taps. Transient verification errors retry within the same 30-second attempt. Login proceeds directly into menu startup. The launcher waits for the actual hosted menu window to stay ready for one second before opening the game; kernel progress can no longer mark the window ready.

Session timing pairs each server observation with its own monotonic request start, avoiding repeated subtraction of earlier network latency from a fresh 12-second lease. HUD handoff is read before the full integrity preflight; imported data alone grants no access. The child verifies its stable parent session identity and current live lease, allowing the parent's ordinary refresh nonce to change. Expired capabilities remain unusable. An in-flight or transient renewal can keep the hidden HUD process alive for bounded recovery rather than closing it immediately; invalid/revoked credentials still fail closed. These changes have native compilation and policy tests, but have not been run on an iPhone.

MK217 addresses the floating-button blink reported in a device recording. Capture configuration and the compositor context are no longer reapplied on each startup poll. The hosted-window state now gates streamer visibility, one stable context gets one host registration, and the runtime method signature supplies the correct context/level argument sizes. Mode and game controls stay locked during verification and launch so selecting a mode cannot kill an in-progress child.

The launcher reaps a failed child even if no PID file was created and displays its actual startup stage or exit status immediately. A malformed handoff reports a visible failure before exiting. Kernel progress no longer overwrites startup diagnostics. Key validation, lease expiry and kernel authorization remain unchanged. The regression test runs 200 host polls, context changes and authorization failures. Hardware behavior still requires an iPhone test; the recording alone does not establish a crash cause.

MK217 fixes a device-reported library admission failure for libchoma.dylib. Before loading a selected root-owned, non-writable libjailbreak, the guard parses its arm64 Mach-O imports (thin/FAT32/FAT64) and resolves a declared ChOma dependency through loader-relative, absolute or explicit rpath locations. It snapshots the exact device/inode/size of the secure files before dlopen; runtime aliases of those files are accepted, while same-name copies and app-bundled foreign images remain rejected. Malformed imports, invalid file ownership and unsafe permissions fail closed. Key/lease verification and kernel read/write code are unchanged. The duplicate MK build suffix in launcher errors is removed.

Dopamine declares this dependency in its own build: https://github.com/opa334/Dopamine/blob/2.x/BaseBin/libjailbreak/Makefile . Native iPhone execution remains unverified.
