#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
build_ipa.py - build HoangHa IPA without Theos.

Compiles every .m/.c in the tree with any iOS arm64 clang that is already on
the machine (ios-clang, Xcode's xcrun clang, or a Theos toolchain), signs the
executable with ldid / zsign / codesign, and writes a standard IPA
(Payload/HoangHa.app/...).

Examples
--------
    python3 build_ipa.py                     # build full + lite + source zip
    python3 build_ipa.py --ver v18           # stamp output names
    python3 build_ipa.py --full-only
    python3 build_ipa.py --compiler clang --sdk /opt/sdk/iPhoneOS16.5.sdk
    python3 build_ipa.py --dry-run           # print the commands only

Environment overrides (optional)
--------------------------------
    HOANGHA_CC      path to clang (iOS arm64 capable)
    IOS_SDK         path to iPhoneOS*.sdk
    LDID            path to ldid (or ZSIGN for zsign)
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
import zipfile

HH = os.path.dirname(os.path.abspath(__file__))

FRAMEWORKS = [
    "UIKit", "Foundation", "AVFoundation", "AVKit", "CoreMedia", "CoreVideo",
    "QuartzCore", "CoreGraphics", "AudioToolbox", "IOSurface", "CoreText",
]
EXTRA_LDFLAGS = ["-lcompression", "-lz"]

CFLAGS = [
    "-fobjc-arc", "-Os", "-Wall",
    "-Wno-unused-function", "-Wno-unused-variable",
    "-Wno-deprecated-declarations", "-Wno-objc-method-access",
    "-DMPO_EXCEPTION_PORT=0x100u",
]
INCLUDE_DIRS = [
    ".",
    "krw_src/krw", "krw_src/kaslr",
    "krw_src/third_party/libgrabkernel2/include",
    "krw_src/third_party/partial/include",
    "remotecall",
]
# App sources at the top level, then the vendored support directories.
APP_SOURCES = [
    "main.m", "HHAppDelegate.m", "HHOverlay.m", "HHKernel.m", "HHCrash.m",
    "HHSceneDelegate.m", "HHRemoteCall.m", "HHProcessList.m", "HHKeepAlive.m",
    "HHProcMem.m", "HHGameOffsets.m", "HHIl2Cpp.m", "HHIOSurfaceOverlay.m",
    "HHVmRead.m",
]
SOURCE_DIRS = [
    ("remotecall", (".m", ".c")),
    ("krw_src/krw", (".m", ".c")),
    ("krw_src/kaslr", (".c", ".m")),
    ("krw_src/third_party/libgrabkernel2/src", (".m", ".c")),
    ("krw_src/third_party/partial/src", (".m", ".c")),
]


def say(msg):
    print("[build] " + msg, flush=True)


def die(msg, code=1):
    print("[build] ERROR: " + msg, file=sys.stderr, flush=True)
    sys.exit(code)


class Tools(object):
    def __init__(self, args):
        self.cc = args.compiler or self._find_cc()
        self.sdk = args.sdk or self._find_sdk()
        self.signer = args.signer or self._find_signer()
        self.verbose = args.verbose

    # --- compiler -------------------------------------------------------
    @staticmethod
    def _which(name):
        p = shutil.which(name)
        return p

    def _find_cc(self):
        env = os.environ.get("HOANGHA_CC")
        if env:
            return env
        for name in ("ios-clang", "ios-clang++"):
            p = self._which(name)
            if p:
                return p
        theos = os.environ.get("THEOS", "/opt/theos")
        for cand in (
            os.path.join(theos, "toolchain/linux/iphone/bin/clang"),
            os.path.join(theos, "toolchain/darwin/iphone/bin/clang"),
            os.path.join(theos, "toolchain/iphone/bin/clang"),
        ):
            if os.path.isfile(cand):
                return cand
        if self._which("xcrun"):
            try:
                out = subprocess.run(["xcrun", "--sdk", "iphoneos", "--find", "clang"],
                                     capture_output=True, text=True, timeout=20)
                p = out.stdout.strip()
                if out.returncode == 0 and p and os.path.isfile(p):
                    return p
            except Exception:
                pass
        for name in ("clang", "clang-15", "clang-16", "clang-17", "clang-18"):
            p = self._which(name)
            if p:
                return p
        return None

    # --- SDK ------------------------------------------------------------
    def _find_sdk(self):
        env = os.environ.get("IOS_SDK")
        if env:
            return env
        theos = os.environ.get("THEOS", "/opt/theos")
        for root in (os.path.join(theos, "sdks"), "/opt/sdks", "/usr/local/sdks"):
            if os.path.isdir(root):
                cands = sorted(d for d in os.listdir(root) if d.startswith("iPhoneOS") and d.endswith(".sdk"))
                if cands:
                    return os.path.join(root, cands[-1])
        if self._which("xcrun"):
            try:
                out = subprocess.run(["xcrun", "--sdk", "iphoneos", "--show-sdk-path"],
                                     capture_output=True, text=True, timeout=20)
                p = out.stdout.strip()
                if out.returncode == 0 and p and os.path.isdir(p):
                    return p
            except Exception:
                pass
        dev = "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs"
        if os.path.isdir(dev):
            cands = sorted(d for d in os.listdir(dev) if d.startswith("iPhoneOS") and d.endswith(".sdk"))
            if cands:
                return os.path.join(dev, cands[-1])
        return None

    # --- signer ---------------------------------------------------------
    def _find_signer(self):
        for name in ("ldid", "zsign", "zcodesign", "codesign"):
            p = self._which(name)
            if p:
                return p
        theos = os.environ.get("THEOS", "/opt/theos")
        for cand in (os.path.join(theos, "bin/ldid"), "/usr/local/bin/ldid"):
            if os.path.isfile(cand):
                return cand
        return None

    def sign(self, path, entitlements):
        """Ad-hoc sign `path` with `entitlements`. Returns True on success."""
        s = os.path.basename(self.signer).lower()
        if s.startswith("ldid"):
            argv = [self.signer, "-S" + entitlements, path]
        elif s.startswith("codesign"):
            argv = [self.signer, "--force", "--sign", "-", "--entitlements", entitlements, path]
        elif s.startswith("zsign"):
            # zsign refuses to run without a certificate; fall back to ldid if present.
            ldid = shutil.which("ldid")
            if ldid:
                argv = [ldid, "-S" + entitlements, path]
            else:
                argv = None
        else:
            argv = None
        if argv is None:
            return False
        if self.verbose:
            say(" ".join(argv))
        return subprocess.run(argv).returncode == 0


def collect_sources():
    files = []
    for name in APP_SOURCES:
        p = os.path.join(HH, name)
        if os.path.isfile(p):
            files.append(p)
    for sub, exts in SOURCE_DIRS:
        d = os.path.join(HH, sub)
        if not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if f.endswith(exts):
                files.append(os.path.join(d, f))
    return files


def compile_all(tools, objdir, jobs):
    sources = collect_sources()
    if not sources:
        die("no source files found under " + HH)
    say("compiling %d source file(s)" % len(sources))

    includes = []
    for inc in INCLUDE_DIRS:
        p = os.path.join(HH, inc)
        if os.path.isdir(p):
            includes += ["-I", p]

    base = [tools.cc, "-target", "arm64-apple-ios15.0", "-isysroot", tools.sdk]
    cmds = []
    objs = []
    for src in sources:
        rel = os.path.relpath(src, HH)
        obj = os.path.join(objdir, rel.replace(os.sep, "_") + ".o")
        objs.append(obj)
        cmd = base + CFLAGS + includes + ["-c", src, "-o", obj]
        cmds.append((cmd, rel))

    # compile (simple pool of subprocesses)
    failed = []
    running = []
    limit = max(1, jobs)
    idx = 0
    while idx < len(cmds) or running:
        while idx < len(cmds) and len(running) < limit:
            cmd, rel = cmds[idx]
            idx += 1
            if tools.verbose:
                say(" ".join(cmd))
            running.append((subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                             text=True), rel))
        proc, rel = running.pop(0)
        out, err = proc.communicate()
        if proc.returncode != 0:
            failed.append((rel, err))
    if failed:
        for rel, err in failed:
            print("---- %s ----" % rel)
            print(err)
        die("%d file(s) failed to compile" % len(failed))
    return objs


def link_app(tools, objdir, objs):
    binary = os.path.join(objdir, "HoangHa")
    cmd = [tools.cc, "-target", "arm64-apple-ios15.0", "-isysroot", tools.sdk,
           "-arch", "arm64", "-fobjc-arc", "-dead_strip"]
    cmd += objs
    for fw in FRAMEWORKS:
        cmd += ["-framework", fw]
    cmd += EXTRA_LDFLAGS
    cmd += ["-o", binary]
    if tools.verbose:
        say(" ".join(cmd))
    r = subprocess.run(cmd)
    if r.returncode != 0:
        die("link failed")
    if not os.path.isfile(binary):
        die("link produced no binary")
    return binary


def stage_app(hh, binary, appdir):
    if os.path.isdir(appdir):
        shutil.rmtree(appdir)
    os.makedirs(appdir)
    shutil.copy2(binary, os.path.join(appdir, "HoangHa"))
    shutil.copy2(os.path.join(hh, "Resources", "Info.plist"), os.path.join(appdir, "Info.plist"))
    res = os.path.join(hh, "Resources")
    for f in sorted(os.listdir(res)):
        if f == "Info.plist":
            continue
        p = os.path.join(res, f)
        if os.path.isfile(p):
            shutil.copy2(p, os.path.join(appdir, f))
    os.chmod(os.path.join(appdir, "HoangHa"), 0o755)
    return appdir


def make_ipa(appdir, entitlements, out_path, signer, tools):
    tmp = tempfile.mkdtemp(prefix="hh_ipa_")
    try:
        payload = os.path.join(tmp, "Payload")
        os.makedirs(payload)
        dst = os.path.join(payload, "HoangHa.app")
        shutil.copytree(appdir, dst)
        binp = os.path.join(dst, "HoangHa")
        os.chmod(binp, 0o755)
        if not tools.sign(binp, entitlements):
            die("no signer available (install ldid or zsign, or pass --signer)")
        if os.path.exists(out_path):
            os.remove(out_path)
        dirs_out, files_out = [payload], []
        for root, dirs, files in os.walk(payload):
            dirs.sort()
            files.sort()
            for d in dirs:
                dirs_out.append(os.path.join(root, d))
            for f in files:
                files_out.append(os.path.join(root, f))
        with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as z:
            for p in sorted(dirs_out, key=lambda x: x.count(os.sep)):
                arc = os.path.relpath(p, tmp).replace(os.sep, "/") + "/"
                zi = zipfile.ZipInfo(arc)
                zi.compress_type = zipfile.ZIP_STORED
                zi.external_attr = (0o40755 << 16) | 0x10
                z.writestr(zi, b"")
            for p in sorted(files_out):
                arc = os.path.relpath(p, tmp).replace(os.sep, "/")
                mode = 0o100755 if os.path.basename(p) == "HoangHa" else 0o100644
                zi = zipfile.ZipInfo(arc)
                zi.compress_type = zipfile.ZIP_DEFLATED
                zi.external_attr = mode << 16
                with open(p, "rb") as fh:
                    z.writestr(zi, fh.read())
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    zf = zipfile.ZipFile(out_path)
    names = zf.namelist()
    ok = (names[0] == "Payload/" and names[1] == "Payload/HoangHa.app/"
          and zf.getinfo("Payload/HoangHa.app/").is_dir()
          and zf.testzip() is None)
    if not ok:
        die("packaging check failed for " + out_path)
    say("%s: %d entries, %.0f KB, testzip ok"
        % (os.path.basename(out_path), len(names), os.path.getsize(out_path) / 1024.0))
    return names


def make_source_zip(out_path):
    skip = {".theos", "packages", "build", "__pycache__", ".git"}
    selfpath = os.path.abspath(out_path)
    with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as z:
        for root, dirs, files in os.walk(HH):
            dirs[:] = [d for d in dirs if d not in skip and not d.endswith(".app")]
            for f in sorted(files):
                if f.endswith((".ipa", ".o", ".zip")):
                    continue
                p = os.path.join(root, f)
                if os.path.abspath(p) == selfpath:
                    continue
                z.write(p, os.path.relpath(p, HH))
    say("source zip: %s (%.0f KB)" % (os.path.basename(out_path), os.path.getsize(out_path) / 1024.0))


def main():
    ap = argparse.ArgumentParser(description="Build HoangHa IPA without Theos")
    ap.add_argument("--ver", default="v19", help="version tag used in output names (default: v19)")
    ap.add_argument("--compiler", help="clang binary (must target arm64-apple-ios)")
    ap.add_argument("--sdk", help="path to iPhoneOS*.sdk")
    ap.add_argument("--signer", help="ldid / zsign / codesign binary")
    ap.add_argument("--full-only", action="store_true")
    ap.add_argument("--lite-only", action="store_true")
    ap.add_argument("--no-source-zip", action="store_true")
    ap.add_argument("--jobs", type=int, default=os.cpu_count() or 4)
    ap.add_argument("--out-dir", default=HH)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("-v", "--verbose", action="store_true")
    args = ap.parse_args()

    if not os.path.isfile(os.path.join(HH, "main.m")):
        die("run this script from the HoangHa source directory")

    tools = Tools(args)
    if not args.dry_run:
        if not tools.cc:
            die("no iOS-capable clang found. Install Xcode command line tools, "
                "ios-clang, or set HOANGHA_CC=/path/to/clang")
        if not tools.sdk:
            die("no iPhoneOS SDK found. Pass --sdk or set IOS_SDK")
        if not tools.signer:
            die("no signer found (ldid/zsign/codesign). Pass --signer")
        say("compiler : %s" % tools.cc)
        say("sdk      : %s" % tools.sdk)
        say("signer   : %s" % tools.signer)
    else:
        say("dry run: cc=%s sdk=%s signer=%s" % (tools.cc, tools.sdk, tools.signer))
        for s in collect_sources():
            say("  src " + os.path.relpath(s, HH))
        return

    objdir = tempfile.mkdtemp(prefix="hh_obj_")
    try:
        objs = compile_all(tools, objdir, args.jobs)
        binary = link_app(tools, objdir, objs)
        appdir = stage_app(HH, binary, os.path.join(HH, "build", "Payload", "HoangHa.app"))
        outdir = os.path.abspath(args.out_dir)
        os.makedirs(outdir, exist_ok=True)
        made = []
        if not args.lite_only:
            out = os.path.join(outdir, "HoangHa-ANE-%s_full.ipa" % args.ver)
            make_ipa(appdir, os.path.join(HH, "entitlements.plist"), out, tools.signer, tools)
            made.append(out)
        if not args.full_only:
            out = os.path.join(outdir, "HoangHa-ANE-%s_lite.ipa" % args.ver)
            make_ipa(appdir, os.path.join(HH, "entitlements-lite.plist"), out, tools.signer, tools)
            made.append(out)
        if not args.no_source_zip:
            sz = os.path.join(outdir, "HoangHa-ANE-%s-source.zip" % args.ver)
            make_source_zip(sz)
            made.append(sz)
        say("done: " + ", ".join(os.path.basename(x) for x in made))
    finally:
        shutil.rmtree(objdir, ignore_errors=True)


if __name__ == "__main__":
    main()
