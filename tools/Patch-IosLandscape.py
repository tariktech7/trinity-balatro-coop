"""Patch an iOS game.love and Info.plist for Steamodded-safe landscape use.

Usage: python tools/Patch-IosLandscape.py [path/to/unsigned.ipa]

The stock portrait builder exposes only portrait in Info.plist and its mobile
resize branch returns before G.CANV_SCALE is initialized. Steamodded's resize
hook then multiplies the real window size by nil. This tool patches the script,
the orientation list and the iOS local-network/file-sharing keys, leaving the
rest of the app bundle alone.
"""

import hashlib
import io
import os
import plistlib
import shutil
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IPA = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(ROOT, "dist", "TRINITY-iOS-unsigned.ipa")
BACKUP = IPA + ".orientation-backup"
GAME = "Payload/Lovely Mobile Maker.app/game.love"
INFO = "Payload/Lovely Mobile Maker.app/Info.plist"
EXE = "Payload/Lovely Mobile Maker.app/Lovely Mobile Maker"

ORIENTATIONS = [
    "UIInterfaceOrientationPortrait",
    "UIInterfaceOrientationLandscapeLeft",
    "UIInterfaceOrientationLandscapeRight",
]
IPAD_ORIENTATIONS = ORIENTATIONS + ["UIInterfaceOrientationPortraitUpsideDown"]
LOCAL_NETWORK_DESCRIPTION = (
    "TRINITY sucht Koop-Partner im selben WLAN. "
    "Die Verbindung bleibt in deinem Netzwerk."
)

LOAD_OLD = (
    "\tlocal w, h = love.graphics.getDimensions()\n"
    "\tG.F_PORTRAIT = (h > w)\n"
)
LOAD_NEW = (
    "\tlocal w, h = love.graphics.getDimensions()\n"
    "\tG.F_PORTRAIT = (h > w)\n"
    "\tG.CANV_SCALE = G.CANV_SCALE or 1\n"
)

FORCE_PORTRAIT_OLD = (
    "\t\tG.F_PORTRAIT = true\n"
    "\n"
    "\t\tpcall(function()\n"
    "\t\t\tlove.window.setFullscreen(true, 'desktop')\n"
)
FORCE_PORTRAIT_NEW = (
    "\t\tpcall(function()\n"
    "\t\t\tlove.window.setFullscreen(true, 'desktop')\n"
)

RESIZE_GUARD_OLD = (
    "function love.resize(w, h)\n"
    "\tif not G or not G.ROOM then\n"
)
RESIZE_GUARD_NEW = (
    "function love.resize(w, h)\n"
    "\tif G then G.CANV_SCALE = G.CANV_SCALE or 1 end\n"
    "\tif not G or not G.ROOM then\n"
)

MOBILE_RESIZE_OLD = (
    "\tlocal os_name = love.system.getOS()\n"
    "\tif (os_name == 'Android' or os_name == 'iOS') then\n"
    "\t\tif w > h then\n"
    "\t\t\tif not G.window_prev or not G.CANV_SCALE then return end\n"
    "\t\t\tif G.CANVAS then G.CANVAS:release() end\n"
    "\t\t\tG.CANVAS = love.graphics.newCanvas(w*G.CANV_SCALE, h*G.CANV_SCALE, {type = '2d', readable = true})\n"
    "\t\t\tif G.CANVAS then G.CANVAS:setFilter('linear', 'linear') end\n"
    "\t\t\tif G.CANVAS then G.CANVAS:setWrap('clampzero') end\n"
    "\t\t\treturn\n"
    "\t\tend\n"
    "\t\tG.F_PORTRAIT = true\n"
    "\telse\n"
    "\t\tG.F_PORTRAIT = (h > w)\n"
    "\tend\n"
)
MOBILE_RESIZE_NEW = (
    "\tlocal os_name = love.system.getOS()\n"
    "\t-- Keep the dedicated portrait layout in portrait, but use the normal\n"
    "\t-- windowed layout in landscape so the room is fitted and centred.\n"
    "\tG.F_PORTRAIT = (h > w)\n"
)

RESIZE_COMMENT_OLD = (
    "\t-- The mobile landscape branch below returns before rebuilding\n"
    "\t-- WINDOWTRANS. Keep the real window size current for every resize so\n"
    "\t-- update_canvas_juice never divides with nil.\n"
)
RESIZE_COMMENT_NEW = (
    "\t-- Keep the real window size current for every resize and make sure\n"
    "\t-- CANV_SCALE exists before Steamodded's resize wrapper reads it.\n"
)

REAL_MAIN_OLD = (
    "\tif not G or not G.ROOM then\n"
    "\t\treturn\n"
    "\tend\n"
    "\n"
    "\tlove.graphics.setScissor()"
)
REAL_MAIN_NEW = (
    "\tif not G or not G.ROOM then\n"
    "\t\treturn\n"
    "\tend\n"
    "\n"
    "\t-- Keep the real window size current for every resize so\n"
    "\t-- update_canvas_juice never divides with nil.\n"
    "\tG.WINDOWTRANS = G.WINDOWTRANS or {}\n"
    "\tG.WINDOWTRANS.real_window_w = w\n"
    "\tG.WINDOWTRANS.real_window_h = h\n"
    "\n"
    "\tlove.graphics.setScissor()"
)

REAL_GAME_OLD = (
    "        w = self.TILE_W+2*self.ROOM_PADDING_W, \n"
    "        h = self.TILE_H+2*self.ROOM_PADDING_H\n"
    "    }"
)
REAL_GAME_NEW = (
    "        w = self.TILE_W+2*self.ROOM_PADDING_W, \n"
    "        h = self.TILE_H+2*self.ROOM_PADDING_H,\n"
    "        real_window_w = love.graphics.getWidth(),\n"
    "        real_window_h = love.graphics.getHeight()\n"
    "    }"
)

VISIBLE_RESIZE_OLD = (
    "\t\t\tif w > 0 and h > 0 and G.TILESCALE and h > w then\n"
)
VISIBLE_RESIZE_NEW = (
    "\t\t\tif w > 0 and h > 0 and G.TILESCALE then\n"
)

EVENT_SX = (
    "    G.ARGS.eased_cursor_pos.sx = G.ARGS.eased_cursor_pos.sx*(1-3*dt) + "
    "3*dt*(shake_amt*G.CONTROLLER.cursor_position.x + (1-shake_amt)*G.WINDOWTRANS.real_window_w/2)\n"
)
EVENT_SY = (
    "    G.ARGS.eased_cursor_pos.sy = G.ARGS.eased_cursor_pos.sy*(1-3*dt) + "
    "3*dt*(shake_amt*G.CONTROLLER.cursor_position.y + (1-shake_amt)*G.WINDOWTRANS.real_window_h/2)\n"
)
EVENT_LOCALS = (
    "    -- Keep working if the game is launched or rotated in landscape before\n"
    "    -- main.lua's resize callback has filled WINDOWTRANS.\n"
    "    local real_window_w = (G.WINDOWTRANS and G.WINDOWTRANS.real_window_w) or love.graphics.getWidth()\n"
    "    local real_window_h = (G.WINDOWTRANS and G.WINDOWTRANS.real_window_h) or love.graphics.getHeight()\n"
)
EVENT_SX_NEW = EVENT_SX.replace("G.WINDOWTRANS.real_window_w/2", "real_window_w/2")
EVENT_SY_NEW = EVENT_SY.replace("G.WINDOWTRANS.real_window_h/2", "real_window_h/2")


def replace_once(text, old, new, label):
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"{label}: expected exactly one match, found {count}")
    return text.replace(old, new, 1)


def patch_main(text):
    if "G.CANV_SCALE = G.CANV_SCALE or 1" not in text:
        text = replace_once(text, LOAD_OLD, LOAD_NEW, "main.lua love.load CANV_SCALE")
        text = replace_once(text, RESIZE_GUARD_OLD, RESIZE_GUARD_NEW, "main.lua love.resize CANV_SCALE")
    elif RESIZE_GUARD_OLD in text:
        text = replace_once(text, RESIZE_GUARD_OLD, RESIZE_GUARD_NEW, "main.lua love.resize CANV_SCALE")

    if FORCE_PORTRAIT_OLD in text:
        text = text.replace(FORCE_PORTRAIT_OLD, FORCE_PORTRAIT_NEW, 1)

    if MOBILE_RESIZE_OLD in text:
        text = replace_once(text, MOBILE_RESIZE_OLD, MOBILE_RESIZE_NEW, "main.lua mobile resize branch")
    elif "if not G.window_prev or not G.CANV_SCALE then return end" in text:
        raise SystemExit("main.lua still has the old landscape early return; rebuild from the source IPA")

    if RESIZE_COMMENT_OLD in text:
        text = text.replace(RESIZE_COMMENT_OLD, RESIZE_COMMENT_NEW, 1)

    if VISIBLE_RESIZE_OLD in text:
        text = text.replace(VISIBLE_RESIZE_OLD, VISIBLE_RESIZE_NEW, 1)
    elif "if w > 0 and h > 0 and G.TILESCALE and h > w then" in text:
        text = text.replace(
            "if w > 0 and h > 0 and G.TILESCALE and h > w then",
            "if w > 0 and h > 0 and G.TILESCALE then",
            1,
        )

    return text


def main():
    if not os.path.exists(IPA):
        raise SystemExit(f"IPA not found: {IPA}")

    with zipfile.ZipFile(IPA) as ipa:
        original_names = ipa.namelist()
        love_bytes = ipa.read(GAME)
        info_before = ipa.read(INFO)

    with zipfile.ZipFile(io.BytesIO(love_bytes)) as love:
        love_names = love.namelist()
        main_text = love.read("main.lua").decode("utf-8")
        game_text = love.read("game.lua").decode("utf-8")
        events = love.read("functions/common_events.lua").decode("utf-8")

        if "G.WINDOWTRANS.real_window_w = w" not in main_text:
            anchor = "\tif not G or not G.ROOM then\n\t\treturn\n\tend\n"
            if main_text.count(anchor) != 1:
                raise SystemExit("main.lua real-window fields: resize guard anchor not found once")
            main_text = main_text.replace(
                anchor,
                anchor + "\n\t-- Keep the real window size current for every resize so\n"
                "\t-- update_canvas_juice never divides with nil.\n"
                "\tG.WINDOWTRANS = G.WINDOWTRANS or {}\n"
                "\tG.WINDOWTRANS.real_window_w = w\n"
                "\tG.WINDOWTRANS.real_window_h = h\n",
                1,
            )
        if "real_window_w = love.graphics.getWidth()" not in game_text:
            game_text = replace_once(game_text, REAL_GAME_OLD, REAL_GAME_NEW, "game.lua real-window fields")
        if "local real_window_w = (G.WINDOWTRANS and G.WINDOWTRANS.real_window_w)" not in events:
            events = replace_once(events, EVENT_SX + EVENT_SY, EVENT_LOCALS + EVENT_SX_NEW + EVENT_SY_NEW, "common_events.lua cursor fallback")

        main_text = patch_main(main_text)
        if "G.CANV_SCALE = G.CANV_SCALE or 1" not in main_text:
            raise SystemExit("CANV_SCALE guard missing after patch")
        if "G.F_PORTRAIT = true" in main_text:
            raise SystemExit("main.lua still forces portrait")

        patched = {
            "main.lua": main_text.encode("utf-8"),
            "game.lua": game_text.encode("utf-8"),
            "functions/common_events.lua": events.encode("utf-8"),
        }
        love_out = io.BytesIO()
        with zipfile.ZipFile(love_out, "w", zipfile.ZIP_DEFLATED) as out:
            for item in love.infolist():
                data = patched.get(item.filename, love.read(item.filename))
                target = zipfile.ZipInfo(item.filename, item.date_time)
                target.create_system = item.create_system
                target.external_attr = item.external_attr
                target.internal_attr = item.internal_attr
                target.compress_type = item.compress_type
                out.writestr(target, data)

    info = plistlib.loads(info_before)
    info["UISupportedInterfaceOrientations"] = ORIENTATIONS
    info["UISupportedInterfaceOrientations~ipad"] = IPAD_ORIENTATIONS
    # LAN sockets are blocked without this key on iOS 14+. File sharing keeps
    # the manual Mods route usable after a build from the user's own Steam copy.
    info.setdefault("NSLocalNetworkUsageDescription", LOCAL_NETWORK_DESCRIPTION)
    info["UIFileSharingEnabled"] = True
    info["LSSupportsOpeningDocumentsInPlace"] = True
    info_data = plistlib.dumps(info, fmt=plistlib.FMT_BINARY, sort_keys=False)

    shutil.copy2(IPA, BACKUP)
    with zipfile.ZipFile(BACKUP) as old, zipfile.ZipFile(IPA + ".new", "w", zipfile.ZIP_DEFLATED) as new:
        for item in old.infolist():
            if item.filename == GAME:
                data = love_out.getvalue()
            elif item.filename == INFO:
                data = info_data
            else:
                data = old.read(item.filename)
            target = zipfile.ZipInfo(item.filename, item.date_time)
            target.create_system = item.create_system
            target.external_attr = item.external_attr
            target.internal_attr = item.internal_attr
            target.compress_type = zipfile.ZIP_DEFLATED
            new.writestr(target, data)
    os.replace(IPA + ".new", IPA)

    with zipfile.ZipFile(IPA) as ipa, zipfile.ZipFile(io.BytesIO(ipa.read(GAME))) as love:
        if love.testzip():
            raise SystemExit("patched game.love is corrupt")
        if len(love.namelist()) != len(love_names):
            raise SystemExit("patched game.love changed its entry count")
        if len(ipa.namelist()) != len(original_names) or ipa.testzip():
            raise SystemExit("patched IPA is corrupt")
        if ipa.read(INFO) != info_data:
            raise SystemExit("Info.plist patch did not persist")
        plist = plistlib.loads(ipa.read(INFO))
        if plist.get("UISupportedInterfaceOrientations") != ORIENTATIONS:
            raise SystemExit("iPhone orientations missing")
        if plist.get("UISupportedInterfaceOrientations~ipad") != IPAD_ORIENTATIONS:
            raise SystemExit("iPad orientations missing")
        if not plist.get("NSLocalNetworkUsageDescription"):
            raise SystemExit("local-network usage description missing")
        if plist.get("UIFileSharingEnabled") is not True:
            raise SystemExit("file sharing is not enabled")
        exe = ipa.getinfo(EXE)
        if exe.create_system != 3 or ((exe.external_attr >> 16) & 0o777) & 0o111 == 0:
            raise SystemExit("IPA executable permission was lost")
        main_patched = love.read("main.lua").decode("utf-8")
        if "G.CANV_SCALE = G.CANV_SCALE or 1" not in main_patched:
            raise SystemExit("main.lua CANV_SCALE patch missing")
        if "if not G.window_prev or not G.CANV_SCALE then return end" in main_patched:
            raise SystemExit("old landscape early return still present")
        if "G.F_PORTRAIT = true" in main_patched:
            raise SystemExit("forced portrait still present")
        game_text = love.read("game.lua").decode("utf-8")
        events = love.read("functions/common_events.lua").decode("utf-8")
        if "real_window_w = love.graphics.getWidth()" not in game_text:
            raise SystemExit("game.lua patch missing")
        if "local real_window_w = (G.WINDOWTRANS and G.WINDOWTRANS.real_window_w)" not in events:
            raise SystemExit("common_events.lua patch missing")

    digest = hashlib.sha256()
    with open(IPA, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            digest.update(chunk)
    sha = digest.hexdigest()
    with open(IPA + ".sha256", "w", encoding="ascii", newline="\n") as f:
        f.write(f"{sha}  TRINITY-iOS-unsigned.ipa\n")
    combined = os.path.join(os.path.dirname(IPA), "TRINITY-iOS-SHA256SUMS.txt")
    if os.path.exists(combined):
        lines = []
        for line in open(combined, encoding="utf-8"):
            if line.rstrip().endswith("  TRINITY-iOS-unsigned.ipa"):
                line = f"{sha}  TRINITY-iOS-unsigned.ipa\n"
            lines.append(line)
        with open(combined, "w", encoding="utf-8", newline="\n") as f:
            f.writelines(lines)
    print("patched", IPA, os.path.getsize(IPA), "bytes")
    print("sha256", sha)
    print("game.love entries", len(love_names), "ipa entries", len(original_names))
    print("orientations", ORIENTATIONS)
    os.remove(BACKUP)


if __name__ == "__main__":
    main()
