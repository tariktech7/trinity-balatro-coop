# Phones and LAN co-op

Balatro on Android and iOS has no Steam client, so the Steam transport TRINITY
normally uses cannot work there. This build adds a second transport that talks
over the local network instead. It is enough for a group on the same Wi-Fi
(home, dorm, university) and needs no server or account.

## What this repository ships

- `Trinity/net/lan.lua`: the LAN transport (TCP plus UDP discovery: broadcast
  where the platform allows it, and a unicast sweep of the local /24).
- `Trinity/lan.example.json`: the opt-in file. Copy it to `Trinity/lan.json`
  next to the mod and set `name`.
- The mod itself and Steamodded compatibility.

It does **not** ship a Balatro app. Balatro is a paid game; an IPA or APK that
contains it cannot be published here. You build the app from your own Steam copy,
exactly as Steamodded's mobile guide describes.

## Build the app from your own copy

1. Own Balatro on Steam and have the game files on a PC.
2. Open **Lovely Mobile Maker** on that PC and follow its steps. It produces an
   installable Android app or an unsigned iOS app from your Steam files.
3. Install it on the phone. On iOS, sign and install with AltStore, Sideloadly or
   Xcode using your own Apple ID; on Android, install the APK.
4. Install **Steamodded** in the app's Mods folder:
   - Android: `ASET/Mods`
   - iOS: `Documents/game/Mods` through the Files app
     (**On My iPhone → Balatro → game → Mods**)
5. Copy the `Trinity` folder from the release ZIP into the same Mods folder.
   On iOS, Steamodded itself is the `smods` folder; keep both folders directly
   inside `Mods`, not one level deeper.
6. Start Balatro once after the first copy so the mod list is rebuilt. A phone
   needs no config: LAN is the transport there by default. `Trinity/lan.json`
   (copy `lan.example.json`) only customises the player name, the ports and an
   optional direct host address.

## Play on one network

1. Everyone joins the same Wi-Fi or hotspot.
2. One player opens **Co-op → Host lobby**. The menu shows the six-character
   code.
3. The others choose **Join**: the page lists the open lobbies of the network
   (up to three, for example `Anna · ABC123`) and one tap joins it - no code has
   to be typed.
   The list refreshes itself while the page is open, and the code field below
   stays for networks the browser cannot cover.
4. A typed code still works: the mod sends it over UDP - broadcast where the
   platform allows it, and, when the device has a private IPv4 address, a
   unicast sweep of its own /24 - then connects to the host it finds. A browsed
   lobby is joined straight from its answer, without that search.
5. The host relays messages between guests; no router port forwarding is needed.
6. On iOS, allow the local-network prompt on first use. Without it the sockets
   are blocked even though both phones are on the same Wi-Fi. iOS cannot send
   UDP broadcast without Apple's multicast entitlement, so discovery uses
   unicast: a phone host answers a direct query, and a guest also sweeps the
   host addresses of its own /24. Both devices need 0.4.21 or newer; on a normal
   home network nothing has to be configured. The first join on a device can
   take up to eight seconds, and a search that finds nothing gets one more
   window: iOS only answers after the local-network prompt is accepted with
   **Allow**, so answer it and let the search finish. If the permission was
   refused, the join page says so (Settings → Privacy → Local Network); otherwise
   the `host` field below is the deterministic fallback.

### iOS: join by host IP (works without Apple's multicast entitlement)

iOS 16 and later require Apple's restricted `com.apple.developer.networking.multicast`
entitlement for UDP broadcast. A build signed with a free Apple ID does not have
it, which is why discovery uses unicast instead: a direct query plus a sweep of
the local /24. That works on a normal home network; a network that isolates
clients, or a host on another subnet, still needs the address. On the **guest**
phone, put the host's Wi-Fi address in `Trinity/lan.json`:

```json
{
  "enabled": true,
  "name": "Guest iPhone",
  "host": "192.168.1.42",
  "port": 47830,
  "discovery_port": 47831
}
```

Then start Balatro, choose **Join**, and enter the host's six-character code.
The guest connects straight to that address over TCP; no broadcast and no
entitlement are used. The host IP is shown in iOS under **Settings → Wi-Fi → ⓘ**
(or in the router's client list). Give both phones the same `port`. If the host
address changes, update the guest's `lan.json`.

This path also works over the internet when the host's TCP port is reachable
(port forwarding or a public server); no relay is involved yet.

`lan.json` is optional. On iOS and Android the LAN transport is always on, so a
manual install needs no config at all; on desktop the same ZIP keeps using Steam
until `lan.json` opts in.

## Self-installing iOS test IPA

The manual route above is easy to get wrong: iOS Files creates a wrapper folder
when it unpacks a ZIP, and `smods`/`Trinity` must sit directly in
`Balatro/game/Mods`, not one level deeper. `dist/TRINITY-iOS-selfinstall.ipa`
removes that step. It contains the same unsigned game plus both mod folders
under `bootstrap/Mods`. On the first launch its game code copies them to
`Documents/game/Mods`, shows a restart notice and draws a short on-screen
reminder, then closes itself. Open Balatro again: Lovely loads Steamodded
and TRINITY on the second launch. An existing unpatched `smods` copy is
replaced; if the copy fails, the app reports it and quits instead of starting
the old crashing copy. If no valid `smods`/`Trinity` pair was
present, that first launch is vanilla because Lovely initializes before the
game's `love.load`; the self-install build then quits itself so a background
and reopen cannot accidentally count as the second launch. If both markers
were already there, the copy and quit are skipped and the game can load them
immediately.

### Updates install over the app, without deleting it

The IPA keeps the bundle identifier `org.htf65jud.balatro`; only its version
changes. `tools/Embed-IosMods.py` derives the iOS version from Trinity:
`0.4.27-dev` becomes marketing version `1.4.27` and build `1004027`. That is
higher than the old test builds (`1.0.8`), so AltStore or Sideloadly installs
the new IPA as an update over the existing app. iOS keeps the app container,
including `Documents/game/Mods` and the save files. Do not delete the app
first. Sign with the same Apple ID as the previous install; a different
certificate can still force one delete.

The first launch after an update sees the newer bundled mods, replaces the
installed `smods`/`Trinity` pair, shows the restart notice and quits; open the
app once more. Later launches skip the copy. `Trinity/lan.json` is preserved.

### Private AltStore source

The self-installing IPA also writes a fresh `Trinity/lan.json` with the name
`Player`; edit it later through Files. An existing `lan.json` is preserved
during an update, and a bundled version newer than the installed mods is
recopied. Use the self-installing IPA for a device test; the separate
`TRINITY-iOS-mods.zip` remains the manual/desktop handoff and deliberately has
no `lan.json`. Do not copy the manual folders as well. If the second launch still shows vanilla Balatro,
the remaining suspects are signing/JIT, a stale install or Lovely's log; send
the app's `game/Mods/lovely/log` and `game/Mods/TRINITY-bootstrap.txt` (or a
screenshot of the `Mods` folder) instead of re-copying files blindly. The
bootstrap log records the real save directory, the target path, how many files
were copied and whether both marker files exist. `game/Mods/TRINITY-loaded.txt`
is written after the first game frame and records whether the globals `SMODS`
and `TRINITY` actually loaded; false/false after a successful copy points at
the loader rather than the file path.

## One-command iOS build for your own Steam copy

Windows users do not need to run the three patch helpers by hand. Clone
[balatro-portrait-mobile](https://github.com/LoreanXavier/balatro-portrait-mobile)
next to this repository, then run from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/Build-IosIpa.ps1 `
  -SteamBalatro "C:\Program Files (x86)\Steam\steamapps\common\Balatro\Balatro.exe" `
  -BuilderDirectory "C:\Tools\balatro-portrait-mobile"
```

The wrapper calls the external builder with your Steam copy, adds the landscape,
Steamodded and local-network fixes, and embeds the reviewed mods. It writes
`dist/TRINITY-iOS-selfinstall.ipa` and prints its SHA-256. It never downloads or
commits game files, and it does not sign the app: sign it with AltStore,
Sideloadly or Xcode and your own Apple ID. On first launch the mods are copied
and the app closes; open it again. No Apple Developer account is included.

If the external builder already produced `balatro-portrait.ipa`, skip that step:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/Build-IosIpa.ps1 `
  -SkipBuilder -BuilderIpa "C:\path\to\balatro-portrait.ipa"
```

Both forms require Python 3 and the release `dist/TRINITY-iOS-mods.zip` (or a
path passed with `-ModsZip`). The helper keeps temporary files out of the
repository and removes them afterwards. Verify the three iOS files from inside
`dist/` with `sha256sum -c TRINITY-iOS-SHA256SUMS.txt`; the manifest uses bare
filenames, so running it from the repository root reports missing files.

Maintainers refreshing the mods ZIP from a reviewed Steamodded tree can run
`python tools/Pack-IosMods.py`; it replaces every old `Trinity/` entry with the
current repository files and leaves `smods/` intact.

## Reproducing the iOS test build manually

The unsigned IPA used for device testing was produced without a Mac, with
[balatro-portrait-mobile](https://github.com/LoreanXavier/balatro-portrait-mobile)
and the game files from the tester's own Steam copy:

```sh
python build.py --keep-crt --no-readabletro --ios --skip-apk \
  --balatro "<Steam>/steamapps/common/Balatro/Balatro.exe"
```

The output is `balatro-portrait.ipa`. The shell already contains
`lovely-injector`; the build output's "Lovely is Android-only" line is stale.
After building, reapply the repository helpers as shown below; they add
`NSLocalNetworkUsageDescription`, file sharing and the landscape fixes, then
re-zip the `Payload` folder as an `.ipa`. When repacking, preserve Unix modes: use `zip -r` or a Python
`ZipInfo` with `create_system = 3`; a plain archive tool can strip the
`+x` bit from the app binary and the signed app will not launch. The IPA is
intentionally unsigned and must be signed with the tester's own Apple ID by
Sideloadly or AltStore. The game files and the IPA are not committed to this
repository.

### iOS landscape and Steamodded startup (fixed in the test IPA)

The stock portrait builder can crash with
`functions/common_events.lua:1302: attempt to perform arithmetic on field
'real_window_w'` when iOS starts or resizes the app in landscape. Its mobile
landscape branch returned before setting `G.CANV_SCALE`, so Steamodded's
resize hook (`smods/src/ui.lua:76`) multiplied the real window size by nil.

The test IPA now patches both layers:

- `main.lua` initializes `G.CANV_SCALE` before any resize, removes the forced
  portrait flag and uses the normal windowed layout for landscape instead of
  the old early-return branch.
- `game.lua` initializes `real_window_w/h`, and `update_canvas_juice` falls back
  to `love.graphics.getWidth/Height` while a resize is settling.
- `Info.plist` allows portrait plus both landscape orientations on iPhone and
  all four on iPad.
- `smods/src/ui.lua` uses a `G.CANV_SCALE or 1` and real-window-size fallback,
  so an early Steamodded resize cannot crash the title screen.

These are game and mod-file patches, not repository files. A rebuild from the
external builder must reapply them with
`python tools/Patch-IosLandscape.py [path/to/unsigned.ipa]` (default:
`dist/TRINITY-iOS-unsigned.ipa`) and
`python tools/Patch-IosSteamodded.py [path/to/TRINITY-iOS-mods.zip]`. Both
helpers are idempotent, preserve archive metadata and executable mode, and
check their markers. The patched Lua parses under Balatro's LuaJIT; a runtime
harness exercises the resize path in both orientations with an empty
`WINDOWTRANS`, and the Steamodded hook with `CANV_SCALE = nil`. Actual iPad
Stage Manager, external-display and landscape-launch tests were not executed
here. The landscape view uses the normal Balatro windowed layout (centred room
with black side areas), not a separately designed mobile landscape UI.

## Limits

- **Discovery is unicast on iOS, broadcast plus sweep elsewhere.** iOS 16+ gates
  UDP broadcast behind Apple's multicast entitlement, which free sideloads lack,
  so the mod sends unicast queries to the host addresses of its own /24. That
  needs a private IPv4 address: a cellular-only phone, and networks that hand out
  100.64/10 (CGNAT, some campuses and hotels), have no /24 to sweep. It also
  needs both devices on the same subnet and a network that passes
  client-to-client traffic; guest Wi-Fi and some university APs block both. The
  `host` IP field above is the deterministic fallback.
- **Internet needs a reachable host.** There is no relay server yet. Port
  forwarding to TCP 47830 can work with the `host` field, but CGNAT and mobile
  networks usually block it. The planned self-hosted relay, its protocol and the
  remaining steps are described in `docs/ONLINE.md`.
- **The host is the hub.** If the host leaves, the lobby ends on LAN; Steam's host
  handover cannot move the connections to another phone. On desktop, leave
  `lan.json` out to keep handover.
- **iOS local network permission.** The built app needs
  `NSLocalNetworkUsageDescription` in its `Info.plist`, otherwise iOS blocks
  the sockets. `tools/Patch-IosLandscape.py` and `tools/Build-IosIpa.ps1` add
  the key before signing. The test build has it; iOS asks once on the first
  host or join and the answer must be **Allow**. iOS hosts skip UDP broadcast
  because the multicast entitlement is unavailable to free sideloads; they still
  answer unicast discovery queries.
- **Firewall.** The first LAN lobby on Windows asks to allow the game on private
  networks.
- **Host or join appears stuck.** 0.4.18/0.4.19 moved every socket call to a
  non-blocking path, but on iOS the variadic `ioctl(FIONBIO)` declaration was
  wrong, so the flag never took effect and 0.4.19 refused the lobby with
  `LAN socket setup failed`. 0.4.20 declares the call correctly, keeps the
  socket when the flag cannot be set (poll-guarded reads, `MSG_DONTWAIT` sends
  on iOS/macOS and a `WSAPoll` writability wait on Windows)
  and reports the errno only when the OS refuses the socket itself - for
  example TCP 47830 is already in use, so close a second Balatro instance and
  retry. An unreachable `host` address now reports the failure after the search
  window (three seconds on desktop, eight on iOS) instead of hanging. 0.4.21
  fixes the join side as well:
  `LAN discovery unavailable` no longer comes from a disabled iOS socket, a
  guest sweeps its own /24 when broadcast is unavailable, and the lobby-code
  field accepts digits again. The build also writes
  `Trinity/lan-trace.txt` in the save folder (Files app) with the last completed
  Create-lobby step, and the co-op menu header shows the running version. If it
  still freezes, send that file, `Mods/TRINITY-bootstrap.txt`,
  `Mods/TRINITY-loaded.txt`, the Lovely log and the `lan.json` used (host and
  port) with the report.
- **Not verified on a phone here.** The transport is covered by loopback tests in
  the native suite (broadcast discovery, unicast sweep discovery, unicast host-IP
  join, both directions, guest relay, timeout, closed lobby) plus a pure Darwin
  `sockaddr` layout test.
  Compatibility fingerprints use the installed versions and mod list on every
  platform instead of reading the 52 source files. The mobile app builds, touch
  layout, the patched landscape path and a real Wi-Fi round trip still need a
  device test; see `TEST_REPORT.md`.

## AltStore

AltStore installs apps (`.ipa`), not mods, and a source cannot write into
Balatro's `Documents` folder. The self-installing IPA carries the mods and
replaces them on its first launch after an update, so the app itself can be
served from a private source.

`tools/Make-AltStoreSite.py` builds such a source: a Worker plus the IPA split
into 16 MiB parts, all served only under a random capability path
(`/p/<slug>/source.json`). Every other path returns 404 and responses carry
`noindex`. The source title, app label, identifier and icon are deliberately
generic; the app entry still has to carry the real bundle identifier (and the
installed app keeps its own name) or AltStore cannot match an update. The
repository never contains the slug or the generated site.

A source URL is a capability, not an account: anyone who has the URL can read
the source and download the IPA, so keep it out of commits, screenshots and
public posts. This repository still does not contain or ship the game IPA; the
private source is generated locally from your own build and is meant for your
own devices, not as a public distribution channel.

In AltStore: **Sources → +**, enter the private source URL, then install or
update from **My Apps**. The source version (`1.4.27` for TRINITY `0.4.27-dev`)
is above the old test builds and the bundle identifier stays the same, so
AltStore should install it over the running app; saves and mods live in the
preserved app container. That in-place update is **expected but not yet
verified on a phone**. Use the same installer and Apple ID as the previous
install (switching from Sideloadly to AltStore or changing certificates can
still force one delete). After the update the first launch recopies the bundled
mods, including when their digest changed without a version bump, and quits,
so open the app once more.

To publish the next build, reuse the existing slug and site. The generated
directory keeps the slug in `site-info.json` and the Sites project in
`site.json`; both stay out of the repository. Pass `--site-id <id>` on a fresh
generation to record the project:

```powershell
python tools/Make-AltStoreSite.py --slug <same-slug> `
  --ipa dist/TRINITY-iOS-selfinstall.ipa --out ..\altstore-site
```

Then deploy `..\altstore-site\manifest.json` to the same Sites project. The
generator removes old `app-*.bin` parts and reads the new version, build and
size from the IPA, so the source JSON follows automatically. The iOS version
mapping is `0.minor.patch → 1.minor.patch` plus build `1NNNPPP`; it deliberately
stops at `1.0.0` so a future major version gets a new, still-increasing scheme
instead of silently going backwards.
