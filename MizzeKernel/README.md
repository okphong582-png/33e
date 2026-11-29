# Mizze Kernel MK213

- Detects non-approved loaded images and modified key-screen method implementations.
- Retains signed license, device binding, short server lease and signed integrity checks.
- Waits for a nonzero HUD window context and readiness before opening the game.
- Capture privacy stays separate from local visibility. New installs enable it by default; an existing saved preference is respected.
- New TIPA keys start their purchased duration on first server activation. Existing active keys keep their expiry.

The workflow verifies and packages an exact native binary compiled and signed locally. It does **not** compile new native machine code on GitHub. The offline signing key, service account, license stock, admin passwords and private backups are not in this repository. `source/integrity/cover.bin` is omitted from the public source review; this is not a standalone native build kit.

Run `node MizzeKernel/scripts/verify.cjs` then `python MizzeKernel/scripts/package.py`.

The checks run on a host computer. Native iPhone launch, library compatibility and screenshot/recording behavior require device testing. No claim of unbreakable client protection or support for every recorder is made.

The launcher now uses the Mizze website font and black/blue/white styling. Extra greeting, STUDIO label and build footer are removed. Capture privacy keeps menu and ESP visible on the phone.

MK213 removes the Head/Neck aim choices and ignores their saved activation values. It defers library admission out of the dyld loader callback and uses actual shared-cache mapping membership; unsupported images produce an integrity error instead of an unconditional pre-main process exit. Signed key and HUD capability checks remain. This fixes a code path that could cause launch exit; actual device launch has not been verified.

Direct native weapon/fist/outfit/emote skin modifications are not implemented in this release: the available Windows 32-bit skin mechanism is not a verified FFVN iOS 64-bit cosmetic binding. No placeholder skin controls are exposed.
