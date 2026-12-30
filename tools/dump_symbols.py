# Dump or search kernelcache symbols offline.
#
#   python3 dump_symbols.py <kernelcache-file> [name-substring ...]
#
# Accepts a raw Mach-O kernelcache, or an .im4p (IMG4) wrapper. For .im4p the
# LZFSE payload is decoded with the `ipsw` or `lzfse` CLI when available; if
# neither exists the script prints the command to run manually.
#
# Why: HHProcMem on the device parses the same file and resolves `allproc`,
# `gPhysBase`, `gVirtBase`, `dyld_all_image_infos`. Use this tool on a desktop
# to check which of those symbols a given build actually carries, so you do
# not have to guess from the phone log.

import shutil
import struct
import subprocess
import sys
import tempfile
import os


MH_MAGIC_64 = 0xFEEDFACF
LC_SYMTAB = 0x2
LC_FILESET_ENTRY = 0x80000035


def decode_im4p(path, tmpdir):
    out = os.path.join(tmpdir, "kernel.bin")
    if shutil.which("ipsw"):
        subprocess.run(["ipsw", "kernel", "dec", path, out], check=False)
    if not os.path.exists(out) and shutil.which("lzfse"):
        req = os.path.join(tmpdir, "payload.bin")
        raw = open(path, "rb").read()
        off = raw.find(b"bvx")
        if off < 0:
            raise SystemExit("no bvx magic inside " + path)
        open(req, "wb").write(raw[off:])
        subprocess.run(["lzfse", "-decode", "-i", req, "-o", out], check=False)
    if not os.path.exists(out):
        raise SystemExit(
            "cannot decode .im4p here: install `ipsw` (brew install blacktop/tap/ipsw) "
            "or `lzfse`, or pass the already-decoded raw kernelcache")
    return out


def parse_image(buf, base, anchor, anchor_len, depth, out):
    if len(buf) - base < 32:
        return
    magic, cputype, cpusub, filetype, ncmds, sizeofcmds, flags, _ = struct.unpack_from(
        "<8I", buf, base)
    if magic != MH_MAGIC_64 or sizeofcmds > len(buf) - base - 32:
        return
    p = base + 32
    end = p + sizeofcmds
    for _ in range(ncmds):
        if end - p < 8:
            break
        cmd, cmdsize = struct.unpack_from("<2I", buf, p)
        if cmdsize < 8 or p + cmdsize > end:
            break
        if cmd == LC_SYMTAB and cmdsize >= 24:
            symoff, nsyms, stroff, strsize = struct.unpack_from("<4I", buf, p + 8)
            sym_base = base + symoff
            str_base = base + stroff
            if not (sym_base + nsyms * 16 <= len(buf) and str_base + strsize <= len(buf)):
                sym_base = anchor + symoff
                str_base = anchor + stroff
            if sym_base + nsyms * 16 <= len(buf) and str_base + strsize <= len(buf):
                for i in range(nsyms):
                    strx, ntype, sect, desc, value = struct.unpack_from(
                        "<IBBHQ", buf, sym_base + i * 16)
                    if strx == 0 or strx >= strsize:
                        continue
                    e = buf.find(b"\0", str_base + strx)
                    name = buf[str_base + strx:(e if e > 0 else str_base + strsize)].decode(
                        "utf-8", "replace")
                    if name:
                        out[name] = value
        elif cmd == LC_FILESET_ENTRY and cmdsize >= 32 and depth < 2:
            vmaddr, fileoff, entry_id = struct.unpack_from("<QQI", buf, p + 8)
            parse_image(buf, base + fileoff, anchor, anchor_len, depth + 1, out)
        p += cmdsize


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        return 1
    path = sys.argv[1]
    needles = [n.lower() for n in sys.argv[2:]]
    data = open(path, "rb").read()
    if struct.unpack_from("<I", data, 0)[0] != MH_MAGIC_64:
        with tempfile.TemporaryDirectory() as td:
            data = open(decode_im4p(path, td), "rb").read()
    out = {}
    parse_image(data, 0, 0, len(data), 0, out)
    print(f"{len(out)} symbols")
    for name, value in sorted(out.items(), key=lambda kv: kv[1]):
        if not needles or any(n in name.lower() for n in needles):
            print(f"0x{value:016x}  {name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
