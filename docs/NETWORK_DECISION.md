# ADR — native Steam transport, specification v3

Inspected 15 November 2026. Exact source/dependency pins in `Trinity/DEPENDENCIES.lock`.

Selected **one transport: SteamNetworkingMessages via the game's existing Steam DLL**.
`Trinity/net/steam.lua` derives from Dallowin/balatro-coop commit 167476b1, GPL-3.0.
Its single-partner lobby/domain modules were not imported: TRINITY implements a new
2–4-member session and native-score ledger. Upstream credits and full license ship.

The binding uses the concrete native interfaces present in the examined source:
NetworkingMessages v002, NetworkingUtils v004, SteamFriends v017, SteamUser v022,
SteamApps v008, native rich-presence connect strings and join callback 337. On this
machine the mod successfully initialized the required interfaces inside actual
Steam-launched Balatro. That is **not** proof that another account connected or that
traffic actually traversed Valve's relays. Relay/NAT behavior and launch-invite
acceptance need real separate-client evidence.

Native Balatro 1.0.1o-FULL, Steam build 17459173; Lovely v0.10.0; Steamodded source
6916f1e5, reporting 26.1104.0~dev-c. Genuine executable in the Steam install is used;
no patched game executable is built or shipped. See local report for exact paths.

MPAPI/Nakama remains an evaluated alternative, not a dependency or fallback. Its
Steam login does not establish Steam-P2P transport. It offers existing server lobby
lifecycles but adds service/backend compatibility and availability dependencies.

Experimental repo commit 303edef uses LuaSocket TCP to a configured external server,
JSON framing, a LÖVE network thread and reconnect-token messages. Its separation of
transport/protocol/domain state is useful; it is not our transport, and no foreign
server was contacted. No TLS wrapper was found in its examined socket setup.

Current gaps: authenticated two-client proof, native-invite roundtrip, three/four
clients, replay/rejoin after disconnect, full host recovery and NAT/CGNAT tests.
No production-network acceptance is passed. The single-account interface probe is
recorded separately in `TEST_REPORT.md` to avoid conflating it with a session test.

Sources:
- https://github.com/Dallowin/balatro-coop/tree/167476b1fe7b5f380b1175b16ad88e599d4c201b
- https://github.com/Steamodded/smods/tree/6916f1e5cebcd39c2bf7689c765026ae88753594
- https://github.com/ethangreen-dev/lovely-injector/releases/tag/v0.10.0
- https://github.com/ashraf17m/BalatroMultiplayerExperimental/tree/303edef5936e76484e3829c3caedab5c01ea18d3
- https://github.com/Balatro-Multiplayer/BalatroMultiplayerAPI
