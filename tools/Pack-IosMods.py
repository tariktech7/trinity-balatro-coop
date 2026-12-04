"""Rebuild the iOS mods ZIP from this repository's Trinity tree.

Usage: python tools/Pack-IosMods.py [base_mods.zip] [output.zip]

The base ZIP supplies the reviewed Steamodded (`smods/`) tree, which is not part
of this repository. Its old Trinity/ entries are discarded and replaced with the
current repository files, so a rebuilt IPA can never silently ship stale Lua.
"""

import hashlib
import os
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "dist", "TRINITY-iOS-mods.zip")
OUTPUT = sys.argv[2] if len(sys.argv) > 2 else BASE
MOD_ROOT = os.path.join(ROOT, "Trinity")
STAMP = (2026, 12, 5, 0, 0, 0)


def main():
    if not os.path.exists(BASE):
        raise SystemExit(
            f"base mods ZIP not found: {BASE}. Build one from Steamodded first or pass it as the first argument."
        )
    if not os.path.isdir(MOD_ROOT):
        raise SystemExit("Trinity/ is missing")

    with zipfile.ZipFile(BASE) as base:
        smods = {
            name: base.read(name)
            for name in base.namelist()
            if name.startswith("smods/") and not name.endswith("/")
        }
        readme = base.read("README-iOS.txt") if "README-iOS.txt" in base.namelist() else None
    if not smods.get("smods/manifest.json"):
        raise SystemExit("base ZIP has no smods/manifest.json")

    files = {}
    ignored = {"lan.json", "qa.request", "qa-request.json"}
    for directory, _, names in os.walk(MOD_ROOT):
        for name in names:
            if name in ignored or name.endswith((".log", ".tmp", ".bak")):
                continue
            path = os.path.join(directory, name)
            relative = os.path.relpath(path, ROOT).replace(os.sep, "/")
            with open(path, "rb") as handle:
                files[relative] = handle.read()

    with zipfile.ZipFile(OUTPUT, "w", zipfile.ZIP_DEFLATED) as out:
        if readme is not None:
            target = zipfile.ZipInfo("README-iOS.txt", STAMP)
            target.compress_type = zipfile.ZIP_DEFLATED
            out.writestr(target, readme)
        for name in sorted(smods):
            target = zipfile.ZipInfo(name, STAMP)
            target.compress_type = zipfile.ZIP_DEFLATED
            out.writestr(target, smods[name])
        for name in sorted(files):
            target = zipfile.ZipInfo(name, STAMP)
            target.compress_type = zipfile.ZIP_DEFLATED
            out.writestr(target, files[name])

    digest = hashlib.sha256(open(OUTPUT, "rb").read()).hexdigest()
    count = len(smods) + len(files) + (1 if readme is not None else 0)
    print(f"iOS mods ZIP: {count} files ({len(files)} Trinity, {len(smods)} smods)")
    print(f"SHA256: {digest}")
    print("Next: python tools/Patch-IosSteamodded.py " + OUTPUT)


if __name__ == "__main__":
    main()
