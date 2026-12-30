# Known limits — 0.5.12-dev

Everyone in a lobby needs 0.5.12-dev. The Continue screen fix was checked
with simulated mouse clicks in the game, not by touch on a phone. The previous build was
tested with two and four game processes on one PC. Steam and phone testing
remain open. The observations below come from earlier builds.

## New in 0.5.10 — 29 December 2026

- **Continue list:** scrolling was tried with the mouse and with simulated
  touches on one Windows PC, not on a phone and not with a controller.
- **Loopback only:** continuing the right group was tested with two and four game
  processes on one PC, not over Steam.
- **Same group, two runs:** a new run with the same people replaces that group's
  entry. The run before it is not kept.

## New in 0.5.9 — 29 December 2026

- **Loopback only:** tested with two and four game processes on one PC, not over
  Steam or on phones.
- **Balance is open:** The Handshake and All Hands In (now sum-only without
  teammate level-ups) still need whole four-player runs to confirm balance.
- **Offer box:** not tried with a controller or on a phone screen.
- **All Hands In (0.5.11-dev):** level propagation (`coop_level` mail) was
  removed; each player's own level is synced directly, so a rejoin from an older
  checkpoint no longer repeats a teammate-wide level-up.

## From the old repository (called 0.5.9-dev and 0.5.10-dev there)

The timing and balance measurements below also come from those runs.

### Teammates' Jokers and the side panel — 30 December 2026

- **Loopback only:** seen with two to four game processes on one PC. On a slow
  connection a teammate's hand may start up to 0.6 s later, and effects that arrive
  even later are shown in a burst.
- **Misprint shows no hint:** its own text gives away the next card of the owner's
  deck, so teammates only see the general text.
- **Four players:** the small cards in the side panel stay small; there is no room for
  three larger rows above the deck.

## Team score and side panel — 23 December 2026

- **Loopback only:** seen with two to four game processes on one PC, not over
  Steam or on phones.
- **Four players wait longest:** a full hand group with four players took about
  23 to 32 seconds in the tests, because every hand is shown one after another.

## New run together — 23 December 2026

- **Loopback only:** tested with two to four game processes on one PC. The
  defeat screen was opened by the test. The win screen was reached in whole runs,
  but its New Run button, which uses the same hook, was not pressed. Not tested over Steam or on phones.
- **Every seat must be connected:** a new run waits for a disconnected player.
- **Deck, stake and mode stay the same.** To change them, leave to the main menu
  and host again.

## Card motion — 23 December 2026

- **Only seen on one Windows PC:** stage changes ran with two to four connected
  game processes; swaps, gifts and borrowed Jokers only with simulated
  teammates. Real latency and the frame rate on phones are untested.
- **LAN bulk-frame test under load:** it uses a wall-clock limit and can fail
  when the computer is busy. Run it again on its own before suspecting the
  transport.

## 0.5.0 — 23 December 2026

- **Not yet played over Steam or on several PCs.** Two, three and four real game
  processes played through the LAN transport on one PC.
- **Balance of the 20 new Jokers is a first draft** and needs full runs. Their
  bonuses reach every player, so four players grow much faster than the target:
  with one free team Joker each, a test team made 14,300 of 1,380 needed chips.
- **Hieroglyph and Petroglyph stack:** every seat that buys one lowers the Ante
  for the whole team.
- **Old co-op runs:** saves load across versions since 0.5.4-dev. Tested with
  saves of 0.5.2-dev and 0.5.3-dev, not with 0.4.x.
- **Everyone needs 0.5.12-dev;** older versions are rejected when joining.

## Deleting a run — 5 December 2026

- **The `cards` crash is fixed in code, not seen on hardware:** starting a new
  run or leaving cleared the team Joker slot's CardArea while the native poker
  evaluator still asked for Joker areas. `SMODS.get_card_areas` now ignores a
  cleared or removed slot, and `Game:delete_run` removes the team objects
  before the native delete. If a run still crashes while being deleted, send
  `Trinity/lan-trace.txt` and the message; the header must read
  `TRINITY 0.5.12-dev`.

## Game speed — 5 December 2026

- **The `GAMESPEED` crash is fixed in code, not seen on hardware:** the phones
  reported `game.lua:2734: attempt to perform arithmetic on field 'GAMESPEED'
  (a nil value)`. The presentation no longer writes the setting and the update
  wrapper repairs a missing or legacy fractional value before the native
  update reads it. If the game still crashes after installing 0.5.12-dev,
  send `Trinity/lan-trace.txt` and the message; the header must read
  `TRINITY 0.5.12-dev`.
- **Update both phones:** a 0.4.24 or 0.4.25 device still writes the fractional
  speed while it scores, receives the slow playback speed as a viewer and still
  crashes when a run is deleted, so it can hit either reported crash on its own.
  Install 0.5.12-dev on every phone.

## iOS updates and the private source — 5 December 2026

- **The in-place update is not device-tested:** the IPA now keeps its bundle
  ID and reports `1.5.3` (build `1005003`) instead of `1.0.8`, and the hosted
  source serves exactly that IPA, but no iPhone has installed it over an old
  build yet. If AltStore shows no update, check the installed version and use
  the same Apple ID as the previous install. Switching certificates can still
  force one delete.
- **The source URL is a capability, not an account:** anyone who has the URL
  can read the source and download the IPA. Keep it out of commits,
  screenshots and public posts. The deployed site returns 404 outside the
  random path and sends `noindex`; source title, app label, identifier and icon
  are generic. The app entry keeps the real bundle identifier (required for
  updates) and the installed app still shows its own name.

## Shared Blind decision — 5 December 2026

- **The Blind rows are not device-tested:** they live in the existing team
  sidebar, whose bounds the preview fixtures check, but no phone has shown them
  yet. If the rows crowd the panel on a small screen, report it with a
  screenshot.
- **A tap needs the host's plan:** the host now publishes it in the frame the
  Blind screen opens, and an early tap is repeated until it is registered. A
  choice that stays unanswered for four seconds is reported instead of
  disappearing silently.

## LAN co-op — 4 December 2026

- **The join list stays empty:** all devices must be on the same Wi-Fi (not a
  guest network that isolates clients) and run the same TRINITY version. The
  list only offers matching fingerprints; lobbies of another build are counted
  and named under the list. A phone needs the local-network permission — if it
  was refused, the join page names the setting. The code field and the `host`
  fallback stay available.
- **A browsed join is instant, a typed one can take eight seconds:** the browser
  already knows the host address. A code search sweeps the /24 and, on iOS, waits
  for the local-network prompt.

- **Create Lobby freeze (fixed in 0.4.18, not yet seen on hardware):** the
  POSIX non-blocking call was variadic and received a double instead of the
  flags value, so `accept()` blocked in the game loop right after hosting. The
  transport now uses `ioctl(FIONBIO)` and fails closed when a socket cannot be
  made non-blocking. The host-IP join and the discovery reply connect the same
  way, so an unreachable or firewalled address now fails within about six
  seconds instead of blocking. A
  real-socket listener check, a source guard and an unreachable-address join
  cover this on Windows; the iOS/macOS calls still need a device run.
- **If Create lobby still freezes:** the co-op menu header must read
  `TRINITY 0.5.12-dev`; an older header means the old mods are still installed.
  0.4.18 was reported to freeze as well, so the LAN fixes do not claim the device
  bug is gone until a device report shows the trace taking the non-blocking path. It
  draws the lobby page once before the listener opens and writes
  `Trinity/lan-trace.txt` with the last completed step (plus
  `lan:poll:unavailable` if the readiness guard cannot run on that platform);
  send it with `TRINITY-loaded.txt`, the Lovely log and the `lan.json` used.
- **`LAN socket setup failed (errno N)`:** the OS refused the TCP socket
  itself; the errno names why (for example 24 = too many open files). A refused
  *non-blocking* flag no longer produces this message: 0.4.20 keeps that socket
  and the trace records `lan:nonblock:off`. If the message still appears, send
  `Trinity/lan-trace.txt` with the report.
- **Same network only:** discovery and play use the local network, and the
  unicast sweep only covers the guest's own /24. Guest Wi-Fi and networks that
  isolate clients block them; there is no relay or internet play. A phone with
  Wi-Fi off has no LAN subnet to sweep and reports "no LAN lobby".
- **The host is the hub:** if the host leaves, the LAN lobby ends. Steam's host
  handover only works without `lan.json`.
- **Unverified on phones:** the transport and the lobby browser pass loopback
  tests on Windows, but no Android/iOS device, real Wi-Fi round trip, touch
  layout or mobile app build was executed here. The POSIX socket branches are
  untested on this host, and so is the local-network permission hint.
- **iOS permission and firewall:** iOS needs `NSLocalNetworkUsageDescription` in
  the built app; Windows asks once to allow the game on private networks.
- **iOS broadcast entitlement:** iOS 16+ gates UDP broadcast behind Apple's
  restricted `com.apple.developer.networking.multicast` entitlement, which a
  free sideload does not get. 0.4.21 removes the dependency: a phone host answers
  unicast queries and a guest also sweeps the host addresses of its own /24.
  Both devices need this build. The first join on a device waits up to eight
  seconds for the iOS local-network prompt, and a search that finds nothing gets
  one more window; answer the prompt with **Allow** and let it finish. A network that isolates clients, hands out 100.64/10 (CGNAT) or
  has no private IPv4 address, or a host on another subnet, still needs
  `"host"` in the guest's `lan.json` (unicast TCP).
- **Phone discovery is untested here:** the sweep, its target list and the
  unicast query/reply are covered over loopback sockets on Windows; `getifaddrs`
  on iOS, the local-network prompt and a real Wi-Fi round trip were not executed.
- **Lobby-code field:** a typed `0` is displayed as `O`, because Balatro's text
  corpus has no zero. `lobby_code.normalize` maps it back to `0`, so the code the
  join searches for is still right.
- **Darwin socket layout:** the iOS/macOS `sockaddr_in` layout is now built
  explicitly (`sin_len`/`sin_family`) and covered by a pure layout test. Actual
  socket calls on an Apple device or Mac were still not executed here.
- **Host create on a phone was not re-tested on hardware:** 0.4.17 removes the
  pre-menu source reads, catches lobby/code errors and skips iOS UDP broadcast,
  but no iPhone/iPad or crash log was available. If Create lobby still exits,
  send the latest `TRINITY-bootstrap.txt`, `TRINITY-loaded.txt` and Lovely log
  before replacing files blindly.
- **iOS landscape:** the test IPA patches `main.lua` and `game.lua`, allows
  portrait plus both landscape orientations in `Info.plist`, and patches
  Steamodded's resize hook against the nil `CANV_SCALE` crash. Landscape uses
  the normal windowed Balatro layout, not a separately designed mobile
  landscape UI. A real iPhone/iPad test is still open; a rebuild from the
  external builder must reapply the game-file and mod patches.

## In-game updater — 4 December 2026

- **Setup install required:** The menu reads `Trinity/updater.json`, which only
  TRINITY Setup writes. A hand-copied mod folder shows "updater not installed".
- **The game closes:** Files cannot be replaced while Balatro runs, so installing
  quits the game; the helper waits for the process to end, installs and restarts
  through Steam. A failed install keeps the backup and the previous version.
- **Unverified surface:** The Windows check mode ran live against the private
  release and the Lua bridge is covered by local checks. The menu buttons inside
  a running game, a real apply and both
  macOS headless modes are not executed yet.
- **Request limit:** GitHub allows 60 anonymous requests per hour and network.
  Above that, Setup asks you to try again later.

**Memory Poker:** A real duel across two Steam clients is still open. If one
participant loses the connection, the duel ends. There is no saved mid-duel
restart for this match type.

The solo content test offers the team Joker for the regular own share, but cannot
invent partner hands or partner Jokers. Its preview explains this limit. The 24
regular Trinity Jokers have their own art. They appear as random shop offers,
while the separate three-card team offer is guaranteed until the one-time purchase.

## Host handover — 4 December 2026

- **Lobby only:** The host can hand the lobby to a connected player; leaving
  transfers it automatically while no run is active. A silent host is replaced
  after a short grace window by the connected player with the lowest Steam ID.
  A running run cannot be transferred because the score ledger lives on the host;
  the original host has to resume it.
- **Split lobby view:** If a host that was already replaced comes back, two
  lobbies can exist side by side. Guests then have to join again; without a
  distributed journal the mod cannot resolve that.
- **Acceptance:** Eleven local election/handover/timeout checks pass. Switching
  between two real Steam clients and the in-game menu flow are not yet accepted.

## Shared Jokers

Local native scoring and protocol fixtures are checked; real 2/3/4-PC runs,
reconnects during a team transaction and complete balance campaigns are still
open. No claim of crash-free operation. A version change needs new co-op runs and
identical builds on every PC.

The Handshake chooses the best cards before evaluating the first and last
eligible Joker per seat. Four Fingers cannot change that choice. Abstract Joker
counts the shared row. Bull and Blue Joker use the owner's money and draw pile
size at confirmation. No held cards are shared, so held-card effects and
Blackboard's conditional bonus are unavailable. A failed Joker is skipped.
Balance over full runs still needs verification.
Jokermania borrows scoring behavior;
permanent inventory, shop and Blind-start effects are not borrowed afterwards.
Original partner Jokers keep their values. Final balance needs real shared runs.
On unexpected native errors the team scoring pauses with an error message; no
substitute score is invented. Unusual hand types from other mods fall back to the
full native search (up to 15,504 candidates, spread across frames).

## Installer

Setup 2.0: Windows 10/11 x64 with the built-in .NET Framework; no PowerShell
runtime or scripts. The Setup EXE is unsigned; checksums and source ship in the
release. Network, proxy or write permissions can block installations; errors are
shown and backups kept. Steam sign-in happens in the official client. No GitHub
account is needed. Saved co-op runs continue
after an update. New framework pins require an updated Setup. No evidence from a
second clean Windows system or for all third-party mod combinations.

## 0.3.1-dev: current visual fix

The old parallel spotlight display and its per-frame object accumulation are
replaced. Native single hands with viewer confirmation, then the co-op overview.
Local native measurements are stable; two-PC FPS, exact remote timing and long
runs still need both players to retest. Standard display events are capped at 512
per hand and 32 Jokers; foreign mod callbacks are never executed remotely. The old
full/short/off show and its historical screenshots no longer describe current
behavior. A new version needs identical files and a new lobby.

## Menu feedback fix, 17 November

Old submenu errors and repeated overlay entrance are fixed in source. Navigation
or a new attempt dismisses stale feedback; passive refresh retains current errors.
103 local LuaJIT checks passed; the actual menu and controller retest is still
open because the user was playing during preparation. No automatic QA request
remains installed.

- **Show/votes #14:** Both implemented; local and detached native fixtures exist.
  Real shared animations, voices after reconnect and signal delays still need
  retesting. Details: docs/VISUAL_FEEDBACK.md.
- **Play show #14:** A fixed seat order replaces the contradictory "partner first
  on every client". The team final value comes from the authority, not from the
  personal native_score. If the native lock window ends sooner, the show ends
  without a new lock. Individual Joker effect contributions are not guessed; the
  native evaluation stays on the responsible client.

- **Shop crash #11:** Repeatedly scheduled native shop closing corrected. A local
  real shop exit and a delayed callback regression passed; the next shared shop
  round with the same fix on both PCs still needs a retest.
- **Symbol colors #12:** Anime corner marks are matched to the original ink
  colors at runtime, checked natively for normal and high contrast and 1x/2x. No
  change to the character illustrations or the shipped PNGs; other graphics mods
  untested.

- **Team display #9:** Code join with two accounts now confirmed; cards were
  missing according to the user even during the Blind. The team HUD's outer anchor
  was replaced by integration into the visible sidebar; both names/readiness, team
  chips/actions and bounded card layouts were added. A retest on both machines is
  still open; local UI fixtures do not replace it.

- **Historical retest #6/#8:** Two real clients connected through a Steam invite.
  The nil Blind start crash, the owner query before Steam membership and the
  repeated host-loss message are corrected in code (86 local checks). Code join,
  shared play and host-loss exit after the fix remain UNVERIFIED. Both need an
  identical source build; docs/COOP_JOIN_FIX.md.

- **Full online acceptance UNVERIFIED:** Two accounts connected by invite; the
  following start crashed before the current fix. Simultaneous hands, 2/3/4-client
  runs and network edge cases are not yet accepted. Local checks and one lobby join
  do not replace a successful shared round.
- **Code join:** Six characters, real Steam directory publication and lookup,
  admission and callback registration checked; no real non-friend has joined yet.
  The Steam search directory is not a friend or password protection. Offline/LAN
  without Steam is not included. Collisions are rejected; the host then has to
  create a new lobby. Identical mod files required; no external own server needed.
- **Shared play:** A logical host barrier is implemented and locally checked. No
  evidence for frame-exact identical animations across different networks.
  Readiness can be withdrawn before release; afterwards the hands are accepted and
  scored to completion. Group and reconnect acceptance with real clients is still
  open; solo stays an immediate play.
- **Live view:** Local protocol and native layout fixtures for 2/3/4 seats exist; no
  real machine-to-machine acceptance. At most ten updates per second, no video or
  pixel transfer. Hand cards stay hidden; miniatures show native values, suits and
  basic enhancements after playing, currently no edition or seal shaders and no
  complete scoring animations. A short preview flip, result hold and single view
  exist. Boss-hidden cards stay hidden. Upper bound 128 hand cards and 5 played
  cards; arbitrarily large modified hands are not displayed in full.
- **Recovery** requires the original host and compatible saves on all seats.
  If a teammate is ahead, try **Previous save** on that teammate's Continue row.
  A player resuming from an older copy can miss a small reward already credited.
  The earlier single-save flow ran on one PC. The new group list still needs
  in-game testing, including phone layouts and recovery across Steam clients.
- **Trust:** Foreign native scores are not recomputed on the host. Identity, round,
  action, hand budget and repetitions are checked; no anti-cheat and no trusted
  ranking format.
- **Compatibility:** The baseline is only original Balatro plus the pinned
  Lovely/Steamodded versions and Trinity on Windows x64. Other multiplayer,
  Talisman, Cryptid and big-number mods are not supported. NaN and infinity are
  rejected; native finite doubles are the number format.
- **Test scope:** The 28 vanilla Boss tests check one native scoring case each, not
  complete Boss runs. Joker fixtures and ten edge cases do not cover all copy, pack,
  tag, voucher, money or multiplayer combinations.
- **Solo content test:** No artificial teammates. Team-dependent Jokers and Chains
  need real players. The chosen Joker and Boss are natively testable, not
  automatically their full co-op effect. Test runs are unranked and isolated.
- **Balance:** 2.1/3.3/4.6 and Hardcore additionally 1.25 are starting values. No
  human balance sample yet; whole runs were only played by test bots. Quick Run uses a legal
  Red or chosen Deck, a normal start and a win after Ante 4, not a separate game.
- **Stake progression:** One ladder with solo. Rated co-op wins, stickers,
  discoveries and card unlocks reach the normal profile in the main menu. Career
  counters other than wins, high scores and achievements earned mid-run do not. Random runs count despite an internally shared seed; own seeds,
  Quick and tests do not. Local victory, replay and shop-race fixtures passed. Test
  bots have won whole runs together over Ante 8; no human team has yet, and a
  restart straight after such a win is untested.
- **Anime skins:** Twelve generated court cards, normal and high-contrast 1x/2x
  atlases. Native mapping checked for all 52 cards in both palettes. No new logos
  on number cards or Aces. Not tested with other graphics mods or on consoles.
- **Language/UI:** Main menus, cards, Blinds and public messages German and
  English; raw error details and Steam or filesystem diagnostics may stay English.
  No complete controller, small-resolution or special-character acceptance yet.
  Avatars not added.
- **Optional extras:** Flexible shared hands, new team tags/vouchers and own
  graphics are not included. Personal hands with accepted transfers are
  implemented. The extra cards reference existing native atlases.
- **Framework:** The pinned Steamodded is a development version; its unchanged
  back.lua patch warning remains. The logged native tests ran.

No stable or complete claim. Online play is tested last per user instruction.

## Anime enhancement fix, 17 November

- **Anime enhancements:** Opaque paper of the own front art made transparent at
  runtime. 89 local checks and 180 real native menu cards with a Witcher reference
  passed (normal plus eight enhancements, 1x/2x, lc/hc). White art details stay
  enclosed and preserved. No new scoring pipeline; edition and seal combinations
  and a shared run after the fix are not separately accepted. The opt-in graphics
  test is not shipped automatically.
