# Phones and LAN co-op

Balatro on Android and iOS has no Steam client, so the Steam transport TRINITY
normally uses cannot work there. This build adds a second transport that talks
over the local network instead. It is enough for a group on the same Wi-Fi
(home, dorm, university) and needs no server or account.

## What this repository ships

- `Trinity/net/lan.lua`: the LAN transport (TCP plus a UDP code broadcast).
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
   - iOS: `Documents/Mods` through the Files app
5. Copy the `Trinity` folder from the release ZIP into the same Mods folder.
6. In `Trinity/lan.json`, set your player name. Start Balatro once after the
   first copy so the mod list is rebuilt.

## Play on one network

1. Everyone joins the same Wi-Fi or hotspot.
2. One player opens **Co-op → Host lobby**. The menu shows the six-character
   code.
3. The others choose **Join** and enter that code. The mod broadcasts the code on
   the network and connects to the host it finds.
4. The host relays messages between guests; no router port forwarding is needed.

`lan.json` is only read when it exists. Without it the mod keeps using Steam, so
the same ZIP serves desktop and phones.

## Limits

- **Same network only.** There is no internet play and no relay server. Networks
  that isolate clients (guest Wi-Fi, some university APs) block discovery and
  the connection.
- **The host is the hub.** If the host leaves, the lobby ends on LAN; Steam's host
  handover cannot move the connections to another phone. On desktop, leave
  `lan.json` out to keep handover.
- **iOS local network permission.** The built app needs
  `NSLocalNetworkUsageDescription` in its `Info.plist`, otherwise iOS blocks the
  sockets. Add it before signing if Lovely Mobile Maker's template lacks it.
- **Firewall.** The first LAN lobby on Windows asks to allow the game on private
  networks.
- **Not verified on a phone here.** The transport is covered by loopback tests in
  the native suite (discovery, both directions, guest relay, timeout, closed
  lobby). The mobile app builds, touch layout and a real Wi-Fi round trip still
  need a device test; see `TEST_REPORT.md`.

## AltStore

AltStore installs apps (`.ipa`), not mods. A TRINITY source for AltStore is
therefore not possible: the mod lives inside Balatro's Mods folder. You can keep
the app you built in your own AltStore source; that app is your copy of Balatro
and must not be published.
