#!/usr/bin/env python3
"""Build v10 IPA from .theos build output: correct Payload/ layout, ldid-signed."""
import os, shutil, subprocess, sys, zipfile, tempfile

HH = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(HH, ".theos", "obj", "debug", "HoangHa.app")
VER = "v23"


def sign(app_dir, ent):
    subprocess.run(["ldid", "-S" + ent, os.path.join(app_dir, "HoangHa")], check=True)
    subprocess.run(["ldid", "-S" + ent, os.path.join(app_dir, "HoangHa")], check=True)


def make_ipa(ent, out, tag):
    tmp = tempfile.mkdtemp()
    payload = os.path.join(tmp, "Payload")
    os.makedirs(payload)
    dst = os.path.join(payload, "HoangHa.app")
    shutil.copytree(APP, dst)
    # keep Info.plist from Resources (has scene manifest + file sharing)
    shutil.copy2(os.path.join(HH, "Resources", "Info.plist"), os.path.join(dst, "Info.plist"))
    for junk in ("HoangHa.dSYM",):
        p = os.path.join(dst, junk)
        if os.path.isdir(p):
            shutil.rmtree(p)
    binp = os.path.join(dst, "HoangHa")
    os.chmod(binp, 0o755)
    subprocess.run(["ldid", "-S" + ent, binp], check=True)
    ent_out = subprocess.run(["ldid", "-e", binp], capture_output=True, text=True).stdout
    assert "platform-application" in ent_out or tag == "lite", ent_out

    top = os.path.join(tmp, "Payload")
    if os.path.exists(out):
        os.remove(out)
    dirs_out, files_out = [top], []
    for root, dirs, files in os.walk(top):
        dirs.sort(); files.sort()
        for d in dirs:
            dirs_out.append(os.path.join(root, d))
        for f in files:
            files_out.append(os.path.join(root, f))
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        # explicit directory entries first: trailing slash + S_IFDIR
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
    shutil.rmtree(tmp)
    zf = zipfile.ZipFile(out)
    names = zf.namelist()
    assert names[0] == "Payload/", names[:3]
    assert names[1] == "Payload/HoangHa.app/", names[:3]
    assert zf.getinfo("Payload/HoangHa.app/").is_dir()
    assert not any(i.filename.endswith("/") and not i.is_dir() for i in zf.infolist())
    bad = zf.testzip()
    print(f"{os.path.basename(out)}: {len(names)} entries, testzip={bad}, {os.path.getsize(out)} bytes")
    return names


full = os.path.join(HH, f"HoangHa-ANE-{VER}_full.ipa")
lite = os.path.join(HH, f"HoangHa-ANE-{VER}_lite.ipa")
make_ipa(os.path.join(HH, "entitlements.plist"), full, "full")
make_ipa(os.path.join(HH, "entitlements-lite.plist"), lite, "lite")

# source archive
srcz = os.path.join(HH, f"HoangHa-ANE-{VER}-source.zip")
skip = {".theos", "packages", "theos", ".git"}
if os.path.exists(srcz):
    os.remove(srcz)
with zipfile.ZipFile(srcz, "w", zipfile.ZIP_DEFLATED) as z:
    for root, dirs, files in os.walk(HH):
        dirs[:] = [d for d in dirs if d not in skip and not d.endswith(".app")]
        for f in files:
            if f.endswith(".ipa") or f.endswith(".zip"):
                continue
            p = os.path.join(root, f)
            if os.path.islink(p) or not os.path.isfile(p):
                continue
            z.write(p, os.path.relpath(p, HH))
print("source zip:", os.path.getsize(srcz))
