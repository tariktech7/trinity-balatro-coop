"""Embed the iOS mod folders into a self-installing IPA.

Usage: python tools/Embed-IosMods.py [source.ipa] [mods.zip] [output.ipa]

The source IPA is not modified. The output keeps the original bundle ID and
Info.plist, so it installs over an existing build. On first launch the game
copies bootstrap/Mods into Documents/game/Mods; the game then asks for one
restart so Lovely can load Steamodded and Trinity.
"""

import hashlib
import io
import os
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "dist", "TRINITY-iOS-unsigned.ipa")
MODS = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "dist", "TRINITY-iOS-mods.zip")
OUTPUT = sys.argv[3] if len(sys.argv) > 3 else os.path.join(ROOT, "dist", "TRINITY-iOS-selfinstall.ipa")
GAME = "Payload/Lovely Mobile Maker.app/game.love"
INFO = "Payload/Lovely Mobile Maker.app/Info.plist"
EXE = "Payload/Lovely Mobile Maker.app/Lovely Mobile Maker"
SMODS_UI = "smods/src/ui.lua"
SMODS_IOS_MARKER = "local scale = (G and G.CANV_SCALE) or 1"

HELPER = """local function trinity_copy_tree(src, dst)
    local copied = 0
    local items = love.filesystem.getDirectoryItems(src)
    for _, item in ipairs(items) do
        local source = src .. "/" .. item
        local target = dst .. "/" .. item
        local info = love.filesystem.getInfo(source)
        if not info then error("missing source " .. source) end
        if info.type == "directory" then
            love.filesystem.createDirectory(target)
            copied = copied + trinity_copy_tree(source, target)
        else
            local data = love.filesystem.read(source)
            if not data then error("read failed " .. source) end
            if not love.filesystem.write(target, data) then error("write failed " .. target) end
            copied = copied + 1
        end
    end
    return copied
end

local function trinity_remove_tree(path)
    if not love.filesystem.getInfo(path, "directory") then return end
    for _, item in ipairs(love.filesystem.getDirectoryItems(path)) do
        local child = path .. "/" .. item
        if love.filesystem.getInfo(child, "directory") then
            trinity_remove_tree(child)
        else
            love.filesystem.remove(child)
        end
    end
    love.filesystem.remove(path)
end

local function trinity_mod_root()
    local save = ""
    if love.filesystem.getSaveDirectory then
        save = love.filesystem.getSaveDirectory()
    end
    save = save:gsub("/+$", "")
    if save:sub(-5) == "/game" then
        return "Mods"
    end
    return "game/Mods"
end

local function trinity_write_bootstrap_log(root, copied, installed, err)
    local save = ""
    if love.filesystem.getSaveDirectory then
        save = love.filesystem.getSaveDirectory()
    end
    local text = table.concat({
        "TRINITY mod bootstrap",
        "save=" .. save,
        "target=" .. root,
        "copied=" .. tostring(copied),
        "markers=" .. tostring(installed),
        "error=" .. tostring(err or ""),
    }, "\\n") .. "\\n"
    pcall(function()
        love.filesystem.write(root .. "/TRINITY-bootstrap.txt", text)
    end)
end

local function trinity_version(path)
    local text = love.filesystem.read(path)
    return text and string.match(text, '"version"%s*:%s*"([^"]+)"')
end

local function trinity_mods_ready(root)
    if not love.filesystem.getInfo(root .. "/smods/manifest.json")
        or not love.filesystem.getInfo(root .. "/Trinity/Trinity.json") then
        return false
    end
    local expected = trinity_version("bootstrap/Trinity/Trinity.json")
    local installed = trinity_version(root .. "/Trinity/Trinity.json")
    if expected and installed ~= expected then
        return false
    end
    if love.filesystem.getInfo("bootstrap/Mods/Trinity/lan.json")
        and not love.filesystem.getInfo(root .. "/Trinity/lan.json") then
        return false
    end
    local ui = love.filesystem.read(root .. "/smods/src/ui.lua")
    return ui ~= nil and string.find(ui, "local scale = (G and G.CANV_SCALE) or 1", 1, true) ~= nil
end

local function trinity_bootstrap_mods()
    local root = trinity_mod_root()
    if trinity_mods_ready(root) then
        trinity_write_bootstrap_log(root, 0, true, nil)
        return false
    end
    local copied = 0
    local old_lan = love.filesystem.read(root .. "/Trinity/lan.json")
    local expected = tonumber(love.filesystem.read("bootstrap/MODS-COUNT.txt") or "")
    local ok, err = pcall(function()
        love.filesystem.createDirectory(root)
        trinity_remove_tree(root .. "/smods")
        trinity_remove_tree(root .. "/Trinity")
        copied = trinity_copy_tree("bootstrap/Mods", root)
        if old_lan then
            if not love.filesystem.write(root .. "/Trinity/lan.json", old_lan) then
                error("write failed " .. root .. "/Trinity/lan.json")
            end
        end
        if expected and copied ~= expected then
            error("copied " .. copied .. " of " .. expected .. " files")
        end
    end)
    local installed = ok and trinity_mods_ready(root)
    if not ok then
        TRINITY_BOOTSTRAP_ERROR = tostring(err)
        print("TRINITY mod bootstrap failed: " .. TRINITY_BOOTSTRAP_ERROR)
    elseif not installed then
        TRINITY_BOOTSTRAP_ERROR = "copy incomplete or old mods"
    end
    trinity_write_bootstrap_log(root, copied, installed, TRINITY_BOOTSTRAP_ERROR)
    return installed
end

"""

LOAD_OLD = "function love.load()"
LOAD_NEW = """function love.load()
    if trinity_bootstrap_mods() then
        TRINITY_BOOTSTRAP_RESTART = true
        pcall(function()
            love.window.showMessageBox("TRINITY", "Die Mods wurden installiert. Balatro bitte einmal schliessen und neu starten.", "info", false)
        end)
        pcall(function() love.event.quit() end)
        return
    end
    if TRINITY_BOOTSTRAP_ERROR then
        pcall(function()
            love.window.showMessageBox("TRINITY", "Die Mods konnten nicht installiert werden. Bitte Balatro neu starten und TRINITY-bootstrap.txt pruefen.", "error", false)
        end)
        pcall(function() love.event.quit() end)
        return
    end
"""

DRAW_OLD = "\tG:draw()\nend"
DRAW_NEW = "\tG:draw()\n\tif TRINITY_BOOTSTRAP_RESTART and G then\n\t\tlove.graphics.setColor(1, 1, 1, 1)\n\t\tlove.graphics.print(\"TRINITY: Mods installiert - Balatro bitte einmal neu starten.\", 20, 40)\n\telseif TRINITY_BOOTSTRAP_ERROR and G then\n\t\tlove.graphics.setColor(1, 0.5, 0.5, 1)\n\t\tlove.graphics.print(\"TRINITY Mods: \" .. tostring(TRINITY_BOOTSTRAP_ERROR), 20, 40)\n\tend\n\tif not TRINITY_LOAD_CHECKED and G and G.STAGE then\n\t\tTRINITY_LOAD_CHECKED = true\n\t\tlocal root = trinity_mod_root()\n\t\tpcall(function()\n\t\t\tlove.filesystem.write(root .. \"/TRINITY-loaded.txt\", \"smods=\" .. tostring(type(SMODS) ~= \"nil\") .. \"\\ntrinity=\" .. tostring(type(TRINITY) ~= \"nil\") .. \"\\n\")\n\t\tend)\n\tend\nend"


def replace_once(text, old, new, label):
    if text.count(old) != 1:
        raise SystemExit(f"{label}: expected exactly one match, found {text.count(old)}")
    return text.replace(old, new, 1)


def build_game_love(source_ipa, mods_zip):
    with zipfile.ZipFile(source_ipa) as ipa:
        love_bytes = ipa.read(GAME)
    with zipfile.ZipFile(io.BytesIO(love_bytes)) as love:
        names = love.namelist()
        main = love.read("main.lua").decode("utf-8")
        if "TRINITY_BOOTSTRAP_RESTART" in main:
            raise SystemExit("source already contains the bootstrap")
        main = replace_once(main, LOAD_OLD, HELPER + LOAD_NEW, "main.lua love.load")
        main = replace_once(main, DRAW_OLD, DRAW_NEW, "main.lua love.draw")
        entries = {name: love.read(name) for name in names}
        entries["main.lua"] = main.encode("utf-8")

    mods_count = 0
    with zipfile.ZipFile(mods_zip) as mods:
        if SMODS_UI not in mods.namelist():
            raise SystemExit(f"{SMODS_UI} not found; run tools/Patch-IosSteamodded.py first")
        if SMODS_IOS_MARKER not in mods.read(SMODS_UI).decode("utf-8"):
            raise SystemExit("Steamodded CANV_SCALE guard missing; run tools/Patch-IosSteamodded.py first")
        for name in mods.namelist():
            if name.endswith("/"):
                continue
            if name == "README-iOS.txt":
                continue
            if not (name.startswith("smods/") or name.startswith("Trinity/")):
                continue
            target = "bootstrap/Mods/" + name
            if target in entries:
                raise SystemExit(f"duplicate embedded mod path: {target}")
            entries[target] = mods.read(name)
            mods_count += 1

    # The self-installing IPA is phone-only. Give a fresh install a working LAN
    # config so Host -> Create lobby does not stop at the missing-file message;
    # the name stays editable through the enabled Files sharing.
    lan_entry = "bootstrap/Mods/Trinity/lan.json"
    if lan_entry not in entries:
        entries[lan_entry] = (
            '{"enabled":true,"name":"Player","port":47830,"discovery_port":47831}\n'
        ).encode("utf-8")
        mods_count += 1

    entries["bootstrap/MODS-COUNT.txt"] = f"{mods_count}\n".encode("ascii")
    mods_digest = hashlib.sha256(open(mods_zip, "rb").read()).hexdigest()
    entries["bootstrap/MODS-SHA256.txt"] = (
        f"{mods_digest}  {os.path.basename(mods_zip)}\n"
    ).encode("ascii")

    # LÖVE reads directories from a zipped game.love. Keep explicit directory
    # entries so getDirectoryItems() also works on shells that do not infer
    # virtual ZIP directories.
    directories = set()
    for name in list(entries):
        if not name.startswith("bootstrap/"):
            continue
        parts = name.split("/")
        for index in range(1, len(parts)):
            directories.add("/".join(parts[:index]) + "/")
    for name in directories:
        entries.setdefault(name, b"")

    out = io.BytesIO()
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as love:
        for name in sorted(entries):
            target = zipfile.ZipInfo(name, (2026, 12, 4, 0, 0, 0))
            target.compress_type = zipfile.ZIP_DEFLATED
            love.writestr(target, entries[name])
    return out.getvalue(), len(entries)


def update_combined_sums(sha, mods_sha):
    combined = os.path.join(os.path.dirname(OUTPUT), "TRINITY-iOS-SHA256SUMS.txt")
    if not os.path.exists(combined):
        return
    wanted = {
        os.path.basename(OUTPUT): sha,
        os.path.basename(MODS): mods_sha,
    }
    lines = []
    seen = set()
    for line in open(combined, encoding="utf-8").read().splitlines():
        for name, digest in wanted.items():
            if line.rstrip().endswith("  " + name):
                lines.append(f"{digest}  {name}")
                seen.add(name)
                break
        else:
            if line.strip():
                lines.append(line.rstrip())
    for name, digest in wanted.items():
        if name not in seen:
            lines.append(f"{digest}  {name}")
    with open(combined, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


def main():
    if not os.path.exists(SOURCE):
        raise SystemExit(f"source IPA not found: {SOURCE}")
    if not os.path.exists(MODS):
        raise SystemExit(f"mods ZIP not found: {MODS}")

    with zipfile.ZipFile(SOURCE) as ipa:
        original_names = ipa.namelist()
        info_before = ipa.read(INFO)

    love_data, love_entries = build_game_love(SOURCE, MODS)
    with zipfile.ZipFile(io.BytesIO(love_data)) as love:
        if love.testzip():
            raise SystemExit("new game.love is corrupt")
        if "bootstrap/Mods/smods/manifest.json" not in love.namelist():
            raise SystemExit("smods was not embedded")
        if "bootstrap/Mods/Trinity/Trinity.json" not in love.namelist():
            raise SystemExit("Trinity was not embedded")
        if "bootstrap/MODS-COUNT.txt" not in love.namelist():
            raise SystemExit("mod count was not embedded")
        embedded_count = int(love.read("bootstrap/MODS-COUNT.txt").decode("ascii").strip())
        actual_count = sum(
            1 for n in love.namelist()
            if n.startswith("bootstrap/Mods/") and not n.endswith("/")
        )
        if embedded_count != actual_count:
            raise SystemExit("embedded mod count does not match the files")

    with zipfile.ZipFile(SOURCE) as old, zipfile.ZipFile(OUTPUT, "w", zipfile.ZIP_DEFLATED) as new:
        for item in old.infolist():
            data = love_data if item.filename == GAME else old.read(item.filename)
            target = zipfile.ZipInfo(item.filename, item.date_time)
            target.create_system = item.create_system
            target.external_attr = item.external_attr
            target.internal_attr = item.internal_attr
            target.compress_type = zipfile.ZIP_DEFLATED
            new.writestr(target, data)

    with zipfile.ZipFile(OUTPUT) as ipa:
        if ipa.testzip():
            raise SystemExit("new IPA is corrupt")
        if ipa.namelist() != original_names:
            raise SystemExit("IPA entry list changed")
        if ipa.read(INFO) != info_before:
            raise SystemExit("Info.plist changed")
        exe = ipa.getinfo(EXE)
        if exe.create_system != 3 or ((exe.external_attr >> 16) & 0o777) & 0o111 == 0:
            raise SystemExit("IPA executable permission changed")
        with zipfile.ZipFile(io.BytesIO(ipa.read(GAME))) as love:
            if love.testzip():
                raise SystemExit("embedded game.love is corrupt")
            if len(love.namelist()) != love_entries:
                raise SystemExit("embedded game.love entry count changed")
            main = love.read("main.lua").decode("utf-8")
            if "trinity_bootstrap_mods" not in main:
                raise SystemExit("bootstrap helper missing")

    digest = hashlib.sha256()
    with open(OUTPUT, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            digest.update(chunk)
    sha = digest.hexdigest()
    with open(OUTPUT + ".sha256", "w", encoding="ascii", newline="\n") as f:
        f.write(f"{sha}  {os.path.basename(OUTPUT)}\n")
    mods_sha = hashlib.sha256(open(MODS, "rb").read()).hexdigest()
    update_combined_sums(sha, mods_sha)
    print("built", OUTPUT, os.path.getsize(OUTPUT), "bytes")
    print("sha256", sha)
    print("game.love entries", love_entries, "IPA entries", len(original_names))


if __name__ == "__main__":
    main()
