#!/usr/bin/env python3
"""
offsets_from_dump.py - doc Il2CppDumper dump.cs cua Free Fire VN, xuat ra:
  - HHGameOffsets_Dump.h  (macro offset cho HHIl2Cpp.m)
  - offsets_report.txt    (bang day du de doi chieu)

Cach dung:
  python3 tools/offsets_from_dump.py dump.cs
  python3 tools/offsets_from_dump.py dump.cs --class COW.GamePlay.Player --all

Khong can game, khong can mang. Chi doc file text.
"""
import argparse, json, re, sys, os

# Cac class can tim (ten co the khac nhau giua cac ban FFVN -> dung --all de lay tat ca)
DEFAULT_FILTER = [
    "GameFacade", "MatchGame", "Player", "Match", "Camera",
    "Battle", "GameMatch", "Fight", "Aim", "Hud", "Utility",
]

CLASS_RE = re.compile(r'^(?:public |internal |private |protected |sealed |abstract |static |'
                      r'readonly )*(class|struct|enum|interface)\s+([A-Za-z0-9_.`<>]+)')
FIELD_RE = re.compile(r'^\s*(?:public|private|protected|internal|static|readonly|const|\s)*'
                      r'[\w<>\[\].,?*` ]+?\s+([A-Za-z_]\w*)\s*;\s*//\s*(0x[0-9A-Fa-f]+)')


def parse(path):
    out = {}
    cur = None
    ns = ""
    with open(path, "r", errors="replace") as f:
        for line in f:
            s = line.strip()
            if s.startswith("// Namespace:"):
                ns = s.split(":", 1)[1].strip()
                continue
            m = CLASS_RE.match(s)
            if m and m.group(1) in ("class", "struct"):
                name = m.group(2)
                full = (ns + "." + name) if ns and not name.startswith(ns) else name
                cur = {"name": name, "full": full, "fields": {}, "static": {}}
                out.setdefault(full, cur)
                out.setdefault(name, cur)
                continue
            if cur is not None:
                fm = FIELD_RE.match(line)
                if fm:
                    fname, off = fm.group(1), fm.group(2)
                    cur["fields"][fname] = off
                if s.startswith("}"):
                    cur = None
    # dedupe
    seen = {}
    for k, v in out.items():
        seen[v["full"]] = v
    return seen


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dump")
    ap.add_argument("--class", dest="classes", action="append", default=[])
    ap.add_argument("--all", action="store_true", help="xuat tat ca class co field")
    ap.add_argument("--out", default="HHGameOffsets_Dump.h")
    ap.add_argument("--report", default="offsets_report.txt")
    args = ap.parse_args()

    classes = parse(args.dump)
    print("parsed %d class" % len(classes))

    want = set(args.classes) if args.classes else None
    picked = {}
    for full, c in classes.items():
        hit = args.all or (want and full in want)
        if not hit and want is None:
            hit = any(f.lower() in full.lower() for f in DEFAULT_FILTER)
        if hit and c["fields"]:
            picked[full] = c

    with open(args.report, "w") as r:
        for full, c in sorted(picked.items()):
            r.write("=== %s  (%d fields)\n" % (full, len(c["fields"])))
            for k, v in c["fields"].items():
                r.write("    %-38s %s\n" % (k, v))
            r.write("\n")
    print("wrote %s (%d class)" % (args.report, len(picked)))

    with open(args.out, "w") as h:
        h.write("// Tu dong sinh tu dump.cs - KHONG sua tay\n")
        h.write("// Nguon: %s\n" % os.path.basename(args.dump))
        h.write("#ifndef HH_OFFSETS_DUMP_H\n#define HH_OFFSETS_DUMP_H\n\n")
        for full, c in sorted(picked.items()):
            mac = re.sub(r'[^A-Za-z0-9]', '_', full).upper()
            h.write("// %s\n" % full)
            for k, v in c["fields"].items():
                mk = re.sub(r'[^A-Za-z0-9]', '_', k).upper()
                h.write("#define OFF_%s__%s %s\n" % (mac, mk, v))
            h.write("\n")
        h.write("#endif\n")
    print("wrote %s" % args.out)


if __name__ == "__main__":
    main()
