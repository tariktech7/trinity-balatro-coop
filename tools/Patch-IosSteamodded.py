"""Patch Steamodded's resize hook for iOS startup and rotation.

Usage: python tools/Patch-IosSteamodded.py [path/to/TRINITY-iOS-mods.zip]

Steamodded 26.x creates its stencil canvas in love.resize with
G.WINDOWTRANS.real_window_w * G.CANV_SCALE. iOS can call resize before the
game has initialized either field, which crashes on the title screen. The
patched hook falls back to the real graphics size and a scale of 1.
"""

import hashlib
import io
import os
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODS = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(ROOT, "dist", "TRINITY-iOS-mods.zip")
UI = "smods/src/ui.lua"
MARKER = "local scale = (G and G.CANV_SCALE) or 1"

OLD = """local old_resize = love.resize
function love.resize(...)
    old_resize(...)
    SMODS.stencil_canvas = love.graphics.newCanvas(
        G.WINDOWTRANS.real_window_w*G.CANV_SCALE,
        G.WINDOWTRANS.real_window_h*G.CANV_SCALE,
        { 
            format = "stencil8",
            readable = false,
        }
    )
end
"""

NEW = """local old_resize = love.resize
function love.resize(...)
    old_resize(...)
    -- iOS may fire resize before the game has initialized WINDOWTRANS or
    -- CANV_SCALE. Never let the stencil canvas turn that into a title crash.
    local scale = (G and G.CANV_SCALE) or 1
    local real_w = (G and G.WINDOWTRANS and G.WINDOWTRANS.real_window_w)
        or love.graphics.getWidth()
    local real_h = (G and G.WINDOWTRANS and G.WINDOWTRANS.real_window_h)
        or love.graphics.getHeight()
    SMODS.stencil_canvas = love.graphics.newCanvas(
        real_w*scale,
        real_h*scale,
        {
            format = "stencil8",
            readable = false,
        }
    )
end
"""


def patch_ui(text):
    text = text.replace("\r\n", "\n")
    if MARKER in text:
        return text, False
    count = text.count(OLD)
    if count != 1:
        raise SystemExit(f"{UI}: expected exactly one resize block, found {count}")
    return text.replace(OLD, NEW, 1), True


def update_combined(sha):
    combined = os.path.join(os.path.dirname(MODS), "TRINITY-iOS-SHA256SUMS.txt")
    if not os.path.exists(combined):
        return
    base = os.path.basename(MODS)
    lines = []
    found = False
    for line in open(combined, encoding="utf-8").read().splitlines():
        if line.rstrip().endswith("  " + base):
            lines.append(f"{sha}  {base}")
            found = True
        elif line.strip():
            lines.append(line.rstrip())
    if not found:
        lines.append(f"{sha}  {base}")
    with open(combined, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


def main():
    if not os.path.exists(MODS):
        raise SystemExit(f"mods ZIP not found: {MODS}")

    with zipfile.ZipFile(MODS) as mods:
        names = mods.namelist()
        if UI not in names:
            raise SystemExit(f"{UI} not found in {MODS}")
        entries = {name: mods.read(name) for name in names}
        infos = mods.infolist()
        text = entries[UI].decode("utf-8")
        text, changed = patch_ui(text)
        entries[UI] = text.encode("utf-8")

    if changed:
        out = io.BytesIO()
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as new:
            for item in infos:
                target = zipfile.ZipInfo(item.filename, item.date_time)
                target.create_system = item.create_system
                target.external_attr = item.external_attr
                target.internal_attr = item.internal_attr
                target.compress_type = zipfile.ZIP_DEFLATED
                new.writestr(target, entries[item.filename])
        blob = out.getvalue()
        with open(MODS, "wb") as f:
            f.write(blob)
        with zipfile.ZipFile(MODS) as check:
            if check.testzip():
                raise SystemExit("patched mods ZIP is corrupt")
            if len(check.namelist()) != len(names):
                raise SystemExit("patched mods ZIP changed its entry count")
            if MARKER not in check.read(UI).decode("utf-8"):
                raise SystemExit("Steamodded resize patch missing")
    else:
        with zipfile.ZipFile(MODS) as check:
            if MARKER not in check.read(UI).decode("utf-8"):
                raise SystemExit("Steamodded resize patch missing")

    digest = hashlib.sha256()
    with open(MODS, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            digest.update(chunk)
    sha = digest.hexdigest()
    with open(MODS + ".sha256", "w", encoding="ascii", newline="\n") as f:
        f.write(f"{sha}  TRINITY-iOS-mods.zip\n")
    update_combined(sha)
    print(("patched" if changed else "already patched"), MODS)
    print("sha256", sha)
    print("entries", len(names))


if __name__ == "__main__":
    main()
