# Native architecture, 0.3

Each real Balatro process owns its native G.GAME, cards, decks, Jokers, shops, RNG
and event queues. The host never swaps simultaneous global game contexts or runs a
replacement poker evaluator. A player-specific suffix only on native deck shuffling
separates personal cards; the common seed still controls the shared Blind sequence.

lovely.toml observes SMODS.calculate_round_score() at the native score-easing site
and returns the value unchanged. Game:update_hand_played finalizes after native
queued scoring, then submits the resolved value, remaining native hands, category,
action ID and consistency fingerprint. HAND_BEGIN first queues private readiness
without spending a hand. authority.lua releases all eligible ready participants in
one host update, reserving one personal hand each. Zero-hand players are excluded;
all players must have entered the Blind, and a previous pending group must finish.
Queued readiness can be withdrawn without cost. Disconnect clears queued readiness
and advances its generation so delayed packets cannot silently ready again.
Host receipts deduplicate commits. Reaching target closes new submissions; already
accepted hands finish before shared outcome. Local counters reconcile outside scoring.

scaling.lua applies 2.8/4.8/7.0 once to the already computed native target, with
optional per-Ante tuning and Hardcore 1.25. Native disable/target reductions are
shared without double-applying Wall modifiers. Boss effects on cards remain local;
shared Mr. Bones requires an actual eligible owned card and at least 25% team score.
Native Select/Skip is unanimous, with each local original callback invoked once. Shared native Boss/tag plans invalidate stale votes. Native voucher and Boss-Tag rerolls reserve the shared selection before the original callback spends/rolls; commits are replay-safe, and subsequent tag rerolls queue. flow.lua owns these decisions; it never generates a Boss or Tag itself.
Native shops stay personal; Next Round becomes a reversible Ready toggle and all
ready clients advance together. Purchases/use/sales lock while ready or disconnected.

SteamNetworkingMessages channel 19 is the sole transport, derived from Dallowin
under GPL-3.0. Real Steam identity, a random private invitation token, source/mod
fingerprint and capacity gate entry. Only host state is canonical. JSON packets
have size/rate limits; no network-provided Lua is evaluated. This is cooperative-trust
code: remote scores are not independently recomputed; fingerprints are not anti-cheat.

lobby_code.lua generates/normalizes six-character codes. net/steam.lua publishes
a searchable invisible Steam matchmaking lobby with namespace/code and connection
metadata. RequestLobbyList filters by exact namespace/code worldwide and rejects
multiple matches. The owner comes from Steam, never an untrusted metadata owner.
Uint64 handles remain FFI values/decimal strings. SteamUtils polls CreateLobby (513)
and LobbyMatchList (510) results. Full/started rooms close discovery; leave removes
the entry, including late cancelled creations. This is discovery, not a private
friends-only directory or password boundary. The P2P handshake still checks token,
source, capacity, started-run and recovery state. Valve's session-request
callback 1251 permits provisional transport for nonfriends, capped at 8 pending
identities and 15 seconds; membership still requires the valid join packet.
See [Valve's API](https://partner.steamgames.com/doc/api/ISteamNetworkingMessages).
Root UI exposes only Host/Join, with scoped lobby/settings/invite/code/test menus.
The lobby header shows the short code and connected count; version/fingerprint
stay internal. Cancelled searches cannot asynchronously join after leaving the page.
joker_text.lua provides explicit bilingual tooltip lines used by native registrations.

preview.lua owns ephemeral bounded spectator frames. Hand entries contain opaque
card IDs, normalized positions and selection/drag flags, never ranks or suits.
Only native face-up play-area cards expose identity/enhancement. Host stamps the
owner and connection epoch, validates run/sequence/bounds and relays to members.
Updates are capped at 10 Hz per sender and do not touch the score ledger or saves.
preview_ui.lua uses native UIBoxes and Sprites for up to three remote views; it
creates no gameplay Card/CardArea objects and hides stale frames after 3 seconds.
The presentation reallocates space between large raised backs and larger played
faces, with a four-second result hold and optional focused view. Native hand-area
width is temporarily reduced for the wider sidebar and restored on hide/leave;
this changes layout, never card limits or budgets. Focus uses native menu buttons.
Local UI QA fixtures are detached from session membership and are not online proof.

synergy.lua records only committed categories and real nondebuffed inventory metadata.
Chains grant bounded separate Co-op Chips, native next-hand modifiers or once-only
resource mail. Native modifiers reserve/cancel with HAND_BEGIN. content.lua registers
20 SMODS.Joker cards; numeric effects use actual native scoring contexts and respect
order/Blueprint behavior. blinds.lua registers six SMODS.Blind objects. All use
existing atlases at runtime. Classic and other baseline modes exclude this content.

transactions.lua owns consent offers. Accepted hand/money/card transfers produce
paired once-only native mail. Source inventory locks during consent; recipient is
revalidated. No team bank, duplicate cards or synthetic hand budget. Negative
consumables retain editions/slot semantics. Payout mail waits for the native shop
or Blind-select state to avoid changing money before normal interest evaluation.

storage.lua wraps complete native serializer output with shared ledger/view and
identity/options. SHA-256 envelope, temp validation, UTF-16 Windows MoveFileExW,
previous valid backup, layout number instead of a version check. Mid-score/offer saves
are deferred. recovery.lua picks each seat's copy that fits the host's ledger; the
original seats and host are required. No host
migration or distributed durable event journal is claimed. See SAVE_FORMAT.md.

handover.lua elects a deterministic successor: the connected member with the lowest
Steam ID that is not the leaving host. A lobby handover sends seats, settings and the
previous host identity to that successor; session.lua redirects the other guests only
after the current host or that elected successor announces the change, then the new
host publishes a fresh short code and the old host leaves without a close broadcast.
A successor may claim the lobby only after twelve seconds without a host heartbeat; the
current host may redirect at any time, and a host that was already replaced leaves
cleanly instead of keeping a second lobby. Only lobbies without an active run are
transferable: the authoritative ledger is never copied, so a mid-run loss still requires
matching checkpoints.

new_run.lua turns the native New Run buttons into a team vote; session.lua swaps
the run (`T.restart_run`, `T.next_run`) without touching the lobby.

ui.lua adds native menus, a compact HUD, Team actions, Chain browser and native
solo content test. qa.lua is inert without local qa.request. It drives the actual
Steam game for fixtures and guards the user's save/profile. Ledger fixtures are
separate from native scoring and real-client acceptance; see TEST_REPORT.md.
