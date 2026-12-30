# Actual test report - native 0.5.12-dev

## Continue screen input (0.5.12-dev), 30 December 2026

- 331 local checks passed. The new fixture uses a nonzero room offset and a
  non-unit scale. It checks that tabs receive native input and that tapping the
  second visible Continue button selects exactly that save, with mouse and touch.
  Without the fix the list swallowed the tab click.
- In the game with simulated mouse clicks: 0.5.11-dev ignored the lower part of
  the Host and Join tabs and the Continue button; 0.5.12-dev reacts to all of
  them. Tabs checked at 1280x800 and 1600x720, Continue at 1280x800.

## All Hands In balance (0.5.11-dev), 30 December 2026

- Removed `coop_level` mail propagation and `level_seq`/`level_ack`; host now
  exposes `all_hands_others` and updates `s.seq` on valid `coop_own_levels`
  changes. `T.metadata()` always reports `trinity_own_levels` while
  `all_hands` is active or applied.
- Updated `tests/native/coop.lua` (sum-only, `all_hands_others`, `amount > 1`,
  two upgrades in one frame, legacy `coop_level` mail ignored, metadata guard).
- 330 unit checks pass. In the game over LAN loopback with 2 and 4 processes:
  buying, a real Jupiter card, a real Black Hole, The Arm twice, saving and
  selling. Each upgrade raised the sum by one and only the user's own level.
- `duo_suite` passes with 2 and 4 processes on the combined build. One earlier
  run with 4 windows showed a single 0.24 s delay in a teammate's hand; the
  repeat did not.
- `campaign_suite` with bots, before the All Hands In change and stopped by a time
  limit: 21 rounds up to Ante 8 with 2 seats, 12 rounds with 4 seats, no problem
  reported.
- Found and fixed: the game crashed when the lobby menu was closed before the
  first run. The unit test fails without the fix.

## Combined build, 30 December 2026

- 330 local checks passed with tools/Test-Native.ps1. These include the
  owner's Joker values, hidden cards, popup cleanup, shared hand levels,
  playback timing, vote circles and the side panel.
- Two campaign fixtures check that a returning seat selects the correct
  run even with a newer group save and that Joker X Mult applies before
  a flat Chain bonus. These fixtures use simulated game data.
- Balatro was not launched for this check. In-game runs, Steam and phone
  testing of the combined build are open.

All results below refer to earlier builds.

## Public repository (0.5.10-dev and 0.5.9-dev)

### Group saves and Continue list, 29 December 2026

- 315 local checks passed. Fixtures cover group and account separation,
  legacy pairs, stale rows, corrupt files, failed writes, cache rebuilds,
  a targeted join among 30 groups and Continue list controls.
- A separate Lua harness read copies of two seats' earlier isolated QA saves.
  It checked SHA-256, both recovery paths and Windows file replacement with
  a test serializer. The original files remained unchanged.
- The game's layout calculation with simulated font metrics fit 1, 4 and 30
  entries in all 15 languages. This was a sizing check without rendering.
- `duo_suite` with 2 and 4 real game processes over LAN loopback: pass. It
  saves a run, adds a different group and continues the right run; the other
  group's file is unchanged.
- One real game window at 1280x720 with 30 groups and one old checkpoint: all 31
  entries listed, a damaged file hides nothing, about 0.11 s for the first
  listing and 0.02 s afterwards. Wheel, swipe, bar, arrows and a click on a
  chosen row were driven with simulated input. A swipe that starts on a button
  only scrolls.
- Not tested: phones, controllers and separate Steam clients.

### All Hands In, offers and vote circles, 29 December 2026

On one Windows PC, isolated profiles, real game processes over the LAN transport.

- `duo_suite` with 2 and 4 processes on the final state: pass, including the vote
  circles after a vote, a change to Skip and back. Circles viewed on screenshots.
- Scoring a hand group with four players took about 35 seconds, the same as one
  run of 0.5.8-dev.
- All Hands In with 2 and 4 processes: buying, Planet cards, Black Hole, The Arm,
  saving and selling. Run before the vote circles were added.
- The Handshake: `coop_suite` passes; the overview was viewed. The player names in
  it are only covered by a unit test.
- Offer box: money, hand and consumable with four players, in shop and Blind.
- Unit: 299 checks pass.
- Test fix: the hover wobble of a real mouse over a test window was counted as a
  scoring effect and failed `duo_suite`. It is ignored now.

Not tested: Steam, several PCs, phones, macOS, controllers, balance in whole runs.

## From the old repository (called 0.5.9-dev and 0.5.10-dev there)

### Teammates' hands and the side panel (0.5.10-dev), 30 December 2026

On one Windows PC, isolated profiles, two to four real game processes over the LAN
transport on loopback.

- **Same count as the own hand:** each seat logged its own hand and every hand it
  watched. With four players at 4x speed the distance between two effects differed by
  0 to 4 ms on average and 90 ms at most; with two players at normal speed by 1 ms on
  average and 5 ms at most. A hand lasted as long for the watcher as for its owner.
  Before the change it was 16 to 41 ms on average and up to 195 ms.
- **Joker popups:** a test pointer (not the real mouse) went over every shown Joker,
  six per hand. The text was identical to the one the owner saw, including a grown,
  eternal Green Joker and the hand on To Do List.
- `duo_suite` with two, three and four processes: all checks pass on every seat.
- **Side panel:** rendered and viewed at 960x540, 1024x768 and 1280x720 with two to
  four seats, during play, in the shop and on the Blind screen, also in German and
  Russian. The other twelve languages were not viewed.
- Unit: 281 checks pass. The price tag test failed before the fix.

Not tested: Steam, several PCs, phones, a controller on a teammate's Joker.

### Whole co-op runs (0.5.9-dev), 30 December 2026

On one Windows PC at 4x speed, isolated profiles, two to four real game processes
over the LAN transport on loopback, played by a test bot (`campaign_suite`). The bot
gets free hand levels and, in most runs, a free team Joker, so nothing here says
anything about balance.

- **Scoring:** 318 plain hands were counted a second time, independent of the
  mod: 0 differences. For 537 hands with native Jokers, special cards or special
  Bosses only chips x Mult and the team sum were compared. In the four won runs
  team total, target, Ante and remaining hands agreed on all seats in every round.
- **Wins over the Ante 8 Boss:** two runs with two players and one each with three and four,
  the last one on this code, with no problem reported on any seat. The win reached the
  normal profile exactly once.
- **Dropout:** one game was killed in the middle of a hand group and came back after
  19 seconds with the right score. The first try froze the run and showed the bug
  fixed in this version; the same step then passed twice.
- **Cerulean Bell:** two players, forced Boss, a real right click after every Ready.
  Only the forced card stayed selected, and the full hand was still played.
- **Speed:** 192 to 200 FPS from the first to the last round, no growing object count
  beyond the cards that were bought.
- `duo_suite` with four processes: all checks pass on every seat.
- Runs that stopped early were caused by the bugs in the changelog or by the bot
  itself, for example picking a second card while a pack was closing.
- Unit: 276 checks pass.

Not tested: Steam, several PCs, phones, human balance. A dropout exactly while a pack
card is taken is only covered by a unit test.

## Setup without a GitHub account, 29 December 2026

- Windows Setup 2.3.0: built, 44 self-checks pass, window rendered and viewed.
- The published Setup, downloaded without a login, found v0.5.8-dev, downloaded
  everything anonymously and installed it over 0.5.7-dev on one Windows PC.
- Unit: 270 checks pass (three login tests removed or replaced).

- **Check for updates** in a real, isolated game: reads this public repository
  without an account and reports v0.5.8-dev as up to date.

Not tested: a PC without an earlier TRINITY, **Install and restart** from the game
(needs a newer release), the macOS Setup on a real Mac.

## Chains give Mult, 24 December 2026

On one Windows PC, isolated profiles, real game processes over the LAN transport.

- `duo_suite` with 2 and 4 processes now completes a Double Flush Chain. Only the
  next other player receives X1.5 Mult: with two in the next hand, with four still
  in the same group. The text appears on the owner's and every teammate's screen.
- The comparison of all effects found one leftover: cards on their way to the
  discard pile wobbled on teammates' screens. Fixed; all pairings match.
- `content_suite`: all 20 team Jokers score as expected. `visual_suite`,
  `preview_suite`, `ui_suite` and `coop_suite`: pass. `ui_suite` and `coop_suite`
  ran before the last two small display changes.
- Unit: 272 checks pass, including the X2 limit, expiry and canceled hands.

Not tested: Steam, several PCs, phones, balance in long runs, the other nine Mult
Chains in the running game (unit checks only), three real processes.

## Teammates' scoring and Tag packs, 24 December 2026

On one Windows PC, isolated profiles, real game processes over the LAN transport.

- New check in `duo_suite`: every text and wobble on a card is written down on
  the owner's screen and on each teammate's screen, then compared in order and
  time. 0.5.5-dev failed: 19 effects became 23, in another order and on other
  cards. Now all of them match, in every pairing of 2 and of 4 players, and with
  one player at game speed 1 and the other at 4.
- With two players, that build played a teammate's hand at 0.75x. This changed in 0.5.11-dev.
- Skipping the Big Blind after a shop with a Charm Tag: failed before for both
  players, now the pack opens and can be left.
- `preview_suite` and `visual_suite`: pass.
- Unit: 271 checks pass.

Not tested: Steam, several PCs, phones, picking a card out of the Tag pack, every
Joker's own effect, bonuses from consumables such as Observatory (not shown).

## Native menus and deck choice, 24 December 2026

On one Windows PC, isolated profiles, real game processes, LAN transport.

- `menu_cleanup` at 1280x720 in German: opens every co-op page, chooses a deck
  through the new and the classic New Run screen, refuses a locked deck, leaves
  with Escape, and checks that the Solo choice and deck list stay unchanged.
- `duo_suite` with 2 and 4 processes: pass, including the Continue tab.
- `memory_suite`, `menu_feedback_suite`, `ui_suite`, `coop_suite` and
  `shop_supply_suite`: pass.
- Progress, with a prepared win instead of a played one: a win on the Blue Deck
  at Red Stake showed its sticker, opened Green Stake on the New Run screen at
  once and unlocked the recorded Joker.
- All 15 decks and 8 stakes were drawn in the lobby. That found a crash with the
  Plasma Deck, fixed before release.
- Pages checked by eye in German and Russian, partly in English.
- Unit: 269 checks pass. The LAN check for large frames failed once and then
  passed in every later run.

Not tested: Steam, several PCs, phones, controller, other languages by eye, a
full run played to a rated win.

## Resuming a run together, 24 December 2026

On one Windows PC, isolated profiles, real game processes over the LAN
transport. Before the fix, 0.5.3-dev failed as reported: the resumed host got
no code and a teammate using Resume never arrived.

Every case below played on to the next Blind with the same run, round and score:

| Players | Before | Way back |
|---|---|---|
| 2 | Run saved in the shop by 0.5.3-dev, then updated | Code |
| 2 | Run saved in a hand by 0.5.2-dev, then updated | Code |
| 2 | Both games closed in the middle of a played hand | Resume |
| 2 | Both left through the main menu at the Blind selection | Resume |
| 2 | Only the host closed, the teammate's game stayed open | By itself |
| 2 | Only the teammate closed, the host kept playing | Code |
| 4 | Closed, open and main menu mixed, in the shop | Code |

- The rows for the 0.5.3-dev update and the open teammate's game were repeated
  with the final build. The others ran shortly before the last small fixes.
- `duo_suite` with 2, 3 and 4 processes: pass. New: everyone leaves, the host
  resumes, seat 2 joins by code and the others with Resume.
- Unit: 268 checks pass. The LAN check for large frames failed once while
  several games were running and then passed in every later run.
- `preview_suite`, `visual_suite`, `memory_suite` and `menu_cleanup`: pass. The
  last two used a LAN lobby, because Steam was not running.

Not tested: Steam (code search, invite, friend request into a resumed run),
several PCs, phones, saves older than 0.5.2-dev.


## Frame rate in co-op, 24 December 2026

On one Windows PC with integrated graphics, two connected game processes at
1920x1080 running at the same time, V-Sync off:

| Host / guest FPS | 0.5.2-dev | 0.5.3-dev |
|---|---|---|
| Hand screen, start of the run | 95 / 131 | 137 / 184 |
| Same screen after the panel updates of 15 minutes | 7 / 7 | 134 / 180 |

- The 15 minutes were simulated by running the panel's 9,000 updates at once.
  Unused objects grew from 345 to 18,415 before and stay at 71 now.
- Three Blinds with The Handshake: object counts grow no faster than in a run
  without TRINITY, apart from a few boxes in the Boss round.
- The new object check in `duo_suite` fails on 0.5.2-dev (776 to 1,176 objects).
- A solo run with TRINITY installed costs no measurable frame rate. Co-op still
  costs about one millisecond per frame for the panel and the team slot.

Not tested: Steam, several PCs, phones, a long run played by people.

## Native team score, 23 December 2026

On one Windows PC, with isolated profiles:

- Unit: 259 checks pass.
- `duo_suite` with 2, 3 and 4 connected processes: pass. The 2-player run was
  repeated with seat 2 frozen for 2.5 seconds after every shared Blind decision.
  0.5.1-dev hangs there, this version continues.
- In-game suites that pass: `visual_suite`, `coop_suite`, `preview_suite`,
  `shop_supply_suite`, `ui_suite`, `boss_suite` (all TRINITY Bosses),
  `content_suite` (all 20 team Jokers), `skin_suite`, `repair_suite`,
  `scoring_suite`, `run_suite`, `menu_feedback_suite`, `menu_cleanup`,
  `memory_suite` and `localization_art` (15 languages).
- `menu_suite` passes up to the lobby; its last steps need a real Steam session.
- `content_suite` scored all 20 Jokers, but was cut off by the time limit
  before its closing save checks. `vanilla_boss_suite` was stopped after 19
  Bosses without an error.

Not tested: Steam, several PCs, phones, a complete run played by people.

## New runs together, 23 December 2026

On one Windows PC:

- Unit: 257 checks pass, including the vote rules and the delayed team purchase.
- `duo_suite` with 2, 3 and 4 connected processes: seat 2 refuses a new run and
  the old one goes on; then all accept and reach the first hand of the new run
  with every seat connected. With 3 and 4 processes the same from the native
  defeat screen, which the test opens itself.
- `visual_suite`, `coop_suite` and `preview_suite`: pass.

Not tested: Steam, several PCs, phones, a new run after a real win.

## Card motion and seat counts, 23 December 2026

After merging the feedback round below, on one Windows PC:

- Unit: 255 checks pass. While three game instances ran in parallel, the
  existing LAN bulk-frame test once hit its time limit; alone it passed in
  every run.
- `duo_suite` with 2, 3 and 4 connected processes: pass.
- `visual_suite` (Handshake, team card, glass), `coop_suite`,
  `preview_suite` with 4 seats and team card, `shop_supply_suite`: pass.
- `content_suite`: all 20 team Jokers score natively as expected.
- One 3-process run of 0.5.0-dev without this change stopped at the second
  Blind: a guest's vote was refused because the host's plan was still the old
  one. A unit test reproduces the refused vote; three 3-process runs of the
  merged version passed, two of them with the fix.
- Frame sequences of the stage change (connected processes), trade, borrowed
  Jokers, buy, sell and a gifted Tarot (fixtures) were inspected by eye.

Not tested: Steam, several PCs, phones, controller input.

## Feedback round, 23 December 2026

One Windows PC, Balatro 1.0.1o, isolated save folders and mod folders.

| Check | Result |
|---|---|
| `tools/Test-Native.ps1` | 253 checks pass |
| `content_suite` | all 20 team Jokers: native score equals the expected score, next to Blueprint and Brainstorm |
| `duo_suite`, 2 / 3 / 4 processes over LAN loopback | pass: guests withdraw and ready three times, change Select to Skip and back, win the Blind, cash out, leave the shop, start the next Blind |
| `coop_suite`, `shop_supply_suite` | pass, including the new place of the shared Joker |
| `preview_suite` with 2 / 3 / 4 seats | shared Joker covers neither played cards, shop, Blinds, panel nor deck |

A group hand with four processes at game speed 4 took 24.8 s before and 20.0 s
after the replay changes (one run each).

Not tested: Steam lobbies with several accounts, several PCs, internet latency,
iOS, macOS, full runs to Ante 8, balance.

## Run deletion crash on iOS, 5 December 2026

`coop_runtime.lua:140: attempt to get length of field 'cards' (a nil value)`
was reported from `Game:update` → `delete_run` → native `Game:delete_run` →
`remove_all` → `Card:remove` → `CardArea:remove_card` → `parse_highlighted` →
`evaluate_poker_hand` → SMODS `four_fingers` → `find_card` →
`SMODS.get_card_areas('jokers')`.

Cause: `Game:delete_run` calls `remove_all(G.STAGE_OBJECTS[G.STAGE])` and then
nils the CardArea fields, but Joker lookups still run while cards are being
removed. Trinity's `SMODS.get_card_areas` override
appended the detached team Joker slot whenever a co-op view existed; by then
the slot's area had been cleared and `T.coop_slot.cards` was nil, so
`#T.coop_slot.cards` threw inside the poker evaluator.

Fix: the override checks `slot.cards`, `#slot.cards > 0` and `slot.REMOVED`
before `live()` and only then appends the slot. `Game:delete_run` also calls
`T.coop_remove()` before the native delete, so the team slot, borrowed Jokers
and worker cards are gone before the destructive pass. `T.coop_slot_area()`
and `T.coop_slot_card()` are now the only readers of the slot's card list
outside the slot's own cleanup in `coop_runtime.lua`; buy/sell mail, Mania,
row alignment, presentation targeting and replay, the solo test and both QA
galleries (`coop_qa.lua`, `shop_supply_qa.lua`) go through them.

New checks (245 total): a fixture loads `coop_runtime.lua`, gives
`get_card_areas` a cleared/removed slot (no crash), a live slot (still
listed), the same slot during its own evaluation (hidden) and outside a co-op
view (hidden), and checks both accessors; it also removes a stub Area whose
`remove()` nils `cards` and asks for Joker areas inside that call, which must
not find the slot; a gameplay fixture asserts `delete_run` calls the team
cleanup before the native delete; a static check rejects direct
`coop_slot.cards` reads in the five non-owner modules, and
`tools/Check-Repository.ps1` scans every Trinity Lua file except the owner.
The QA galleries are opt-in in-game runs: the suite parses them and guards
the accessor use, but does not execute their steps. Not executed: an iPhone/iPad run; the crash site
comes from the shipped Lua and the reported traceback.

## iOS update metadata and private source, 5 December 2026

The rebuilt self-installing IPA keeps the bundle identifier
`org.htf65jud.balatro` and now reports `CFBundleShortVersionString 1.4.27`
and `CFBundleVersion 1004027`, derived by `tools/Embed-IosMods.py` from the
embedded Trinity version `0.4.27-dev`; the previous test builds reported
`1.0.8`. The entry list is unchanged and the patched values were read back
from the finished IPA with `plistlib`. This is what lets AltStore/Sideloadly
install the new IPA over the existing app instead of requiring a delete.

The private AltStore source was generated with `tools/Make-AltStoreSite.py`
and deployed on Sites. The source JSON lists the same bundle identifier,
version, build and size (app label `Personal Game`), its `downloadURL` returns
the full 63,717,793-byte IPA, and the downloaded file matches SHA-256
`cb5568e879ab5a8b78d6823cdf4556b3d440647d41e10fe9c7da35bb16e7015e`. The
site root returns 404 and the source path is random. The Worker's split-part
reassembly was tested locally with Bun before deployment (same hash), and a
`HEAD` request now returns the same headers as `GET`.

The embedded bootstrap records `bootstrap/MODS-SHA256.txt` as
`Documents/game/Mods/TRINITY-mod-sha256.txt` after a copy and compares it on
later launches, so a changed mod set is recopied even when Trinity's version
string did not change. That check is read from the built `game.love`; it has
not run on a phone.

Not executed: adding the source and installing on a real iPhone, and the
actual in-place update with saved data; that still needs a device report.

## Game-speed crash on iOS, 5 December 2026

The phones reported `game.lua:2734: attempt to perform arithmetic on field
'GAMESPEED' (a nil value)` from `Game:update` (iOS, portrait update wrapper,
`dt = 0`). The statement that throws is
`G.ACC = math.min((G.ACC or 0) + dt*0.2*self.SETTINGS.GAMESPEED, 16)`; it sits
at line 2598 of the `game.lua` inside the IPA and at 2734 once Lovely's
runtime patches (about 136 inserted lines before it) are applied, which is the
line the phone reported. The setting itself was nil.

Cause: the native hand presentation wrote `GAMESPEED * 0.75` into Balatro's
setting (0.375/0.75/1.5/3 depending on the chosen speed) and restored it after
the hand. Balatro's own options cycle has only `{0.5, 1, 2, 4}` and builds
`current_option = G.SETTINGS.GAMESPEED + 1`; with 0.75 that is 1.75, so tapping
an arrow in Settings > Game Speed evaluated `options[2.75] = nil`, passed
`to_val = nil` to `G.FUNCS.change_gamespeed`, and stored nil in the setting.
The next frame then crashed on the multiplication above.

Fix: `presentation.lua` no longer writes `G.SETTINGS.GAMESPEED` at all. The
owner plays the hand at their real speed; observers replay the recorded tape
with a 0.75 playback clock (`stream.speed`, applied in `replay`/the ready
check) instead of slowing the game. `T.repair_gamespeed()` runs at the top of
the `Game:update` wrapper and restores `1` whenever the setting is nil; on the
first frame it also corrects the four legacy fractional values (0.375/0.75/
1.5/3). A settings file saved during the old slowdown is repaired before the
options cycle can compute its index from it, while a speed another mod sets
later is left alone.

New checks (241 total): the native presentation does not change
`G.SETTINGS.GAMESPEED` through `native_begin`, `native_finish` or
`native_reset`; the repair converts repeating nil plus each of
0.375/0.75/1.5/3 to 1 while leaving 2 and a speed set after the first frame
untouched; a fixture calls the real `Game:update` wrapper and asserts the
native update already sees the repaired value; and the ready helper holds an
acknowledgement until 0.4 s of a `.75` tape has used 1.6 s of real time, while
speeds of 0.001 or 64 are clamped to 1 instead of stalling or rushing it.

Both phones must install 0.4.27-dev: a 0.4.24 or 0.4.25 device still writes
the fractional speed as the scoring player, receives `speed=.75` as a viewer
and still crashes when a run is deleted. Not executed: an iPhone/iPad run; the
crash site comes from the shipped `game.lua` and the reported traceback.

## Shared Blind decision, 5 December 2026

The run, the join and the main menu worked on the phones, but the Blind screen
looked dead: a tap only registers a vote, and a tap that arrived before the
host's plan (until now built by the one-second heartbeat) was dropped without a
word. The top right also never named the partner's choice.

- `T.publish_plan_now()` captures and publishes the host plan in the frame the
  Blind screen opens instead of waiting for the heartbeat, and is reset with a
  new run.
- A tap without a plan is kept in `T.blind_intent` and repeated every second
  until the host has it; after four seconds the game reports the missing plan
  instead of staying silent. `session.lua` now answers a rejected `choice` with
  its reason ("Blind selection changed", "A player is recovering") instead of
dropping the packet.
- The team sidebar's Blind rows (`T.vote_ui_nodes`) now carry a Blind heading,
  name every seat's choice ("Anna: Small", "Ben: -"), mark disagreement and say
  what the panel waits for while the host's plan is missing. The panel already
  existed and is the one the preview fixtures bound-check; no second overlay was
  added, so the consumable slots keep their space. The slot comes from the shared
  plan key, so no extra vote state is stored.
- A rebuilt plan (Boss reroll) carries the registered tap over instead of
  clearing it, and the retry stops as soon as the own ballot is visible.

New assertions: a rejected choice answers with its reason (guest packet and own
message) and a valid one still reaches the ledger; a new plan drops the votes.
A permanent `gameplay.lua` fixture drives a real tap through the wrapper, the
repeat, the stop on the own ballot, the three-attempt cap and a vanished view -
the crash class the second audit found (a missing `view` local threw every frame
after a tap and no suite loaded that file before). A second fixture drives
`T.gameplay_update` with a unanimous choice and asserts the apply calls
`refs.select` exactly once and `T.choices_applied` blocks a second apply, so a
run cannot start twice. A third renders the Blind rows with named members and
asserts "Anna: Klein" / "Ben: waiting" instead of seat numbers, and that fixture
also asserts `T.update_blind_plan` syncs the shared choices without ever building
a native Blind card (`UIBox` throws if called): the rebuilt copies rendered blank
and swallowed every tap. A fourth fixture loads `session.lua` and asserts `T.leave`
clears a pending Boss reroll and the Blind intent again (a line-deleting cleanup
dropped those resets in the first 0.4.24 build). 237 checks
green. The panel itself is a UI fixture only - no phone showed it.

## Local lobby browser, 5 December 2026

The join flow still required a six-character code on a phone keyboard. The join
page now lists up to three open lobbies of the network and joins one with a tap.

Transport: the host answers a code-less `trinity-lan-discover` query on the same
UDP socket as the coded query, and only while the lobby is open (the same
`directory_set_open` gate as before). The guest keeps one socket while the page
is visible: a broadcast every 0.6 s, a /24 unicast sweep every 1.2 s, both built
by the same `probe` that sends the coded query, so the blocking-socket guard and
the broadcast gating cannot drift apart; the whole-subnet round runs every 2.5 s
because it costs a few milliseconds, and the first round is immediate. Replies
are cached per code with their address, fingerprint and name, but without the
join token: a listing only names the lobby. `directory_find` checks that cache
first, connects to the advertised address and fetches the token over TCP with
the `trinity-lan-lookup`/`trinity-lan-info` handshake the configured-host join
already used, so listening in the network is not enough to join. An entry is
listed for four seconds after its last answer and stays joinable from the cache
for twenty; only a failed connect drops it and lets the normal search run.

A missing `lan.json` used to leave a phone on the Steam transport, which no phone
has. `M.enabled()` now treats iOS and Android as LAN by default and keeps the
desktop opt-in unchanged. A refused sweep round sets `lan_blocked` (the join page
shows the local-network permission hint) and a lobby of another fingerprint is
counted in `lan_foreign` instead of disappearing silently.

The first audit of this build found a blocker in the old teardown: `Leave`
closed every socket but left the transport in the host role, so a phone that had
hosted once sent its next join through the host branch and timed out after 35
seconds. `directory_close` now returns to the guest role, and a loopback test
hosts, leaves and joins a second lobby. The same pass caught a stale browsed
lobby that reported the `lan.json` host message instead of running the normal
code search (fixed with a marked cache attempt that restarts the search), the LAN
section rendering on Steam desktops (now gated on the LAN transport), and an
explicit `"enabled": false` being ignored on phones (now respected).

The second audit found no blocker. Its three fixes are in: the browse reply no
longer hands out the join token (the TCP lookup provides it), `T.fingerprint()`
runs inside the same `pcall` as the browse start so a throwing hash cannot escape
into `Game:update`, and `directory_close` answers a pending search instead of
dropping it silently. The join page also reports a failed address lookup
(`lan_reason`) as "connect both devices to the same Wi-Fi" instead of an empty
list, and the documented triage header now names 0.4.22-dev.

The third audit found one gap: the browser rebuilt the menu only when the blocked
flag or the foreign count changed, so Wi-Fi dropping while the page was open
never showed the new hint. `browse_report` now includes the address reason in its
signature and a test covers it; the foreign hint also expires with the lobby that
caused it instead of lasting the session.

New checks (237 total): a loopback browse that lists a host without a code, a
cached join that resolves without opening a discovery socket, a foreign build
kept out of the list and counted, a closed lobby hidden, the browse socket closed
on stop, hosting then leaving then joining another lobby, a stale cached lobby
that falls back to the code search, the phone default without `lan.json` while
desktop stays off and an explicit `false` is respected, the join page row that
joins its own code, an empty list that still offers a rescan, a lost network
reason that reaches the menu while the list stays empty, a Steam join page
without any LAN UI, the session hand-off from the browser to the code search, and
a source guard for the exports. The runner also prints `FAIL <name>` before
raising now, because a red run used to end with only the last `PASS` line.

Not executed: an iPhone/iPad, a real Wi-Fi round trip, and the iOS local-network
prompt. The browse, the cached join and the code-less query run over real
loopback sockets on Windows.

## Join discovery and lobby-code digits, 5 December 2026

The join report was `LAN discovery unavailable`. That was not a network result:
`Transport:start_udp` returned `nil` unconditionally on iOS, so a phone guest
never opened a discovery socket and a phone host never answered one. 0.4.21
opens the UDP socket on iOS as well, skips only `SO_BROADCAST` and every
broadcast target there, and lets the host answer unicast queries.

Guests no longer depend on broadcast. `send_query` sends the code to each host
address of the device's own subnet (RFC 1918 only, at most 254 addresses, the
network and broadcast address excluded, three rounds per three-second search).
`getifaddrs` supplies the address and the real netmask, preferring `en*`/`wlan*`
and skipping cellular names (`pdp_ip*`, `rmnet*`, `ccmni*`, `clat*`, `ipsec*`,
`utun*`), whose queries cannot reach a LAN host and would spend metered traffic;
without that declaration the fallback connects a UDP socket to a probe address
and reads the source address with `getsockname` (itself a new cdecl). The address
is dropped at the start of every search unless the caller supplied one, because
`M.enabled()` builds the transport once per process and Wi-Fi can be switched on
or off while the game runs. A wider subnet is narrowed to the device's /24, and a
/30 keeps only the addresses that can hold a peer. ICMP port unreachable from a
dead sweep address is ignored inside both UDP read loops (guest and host) instead
of ending the round. On iOS the search window is eight seconds instead of three
and a search that expires gets exactly one more window, because the first socket
use opens the local-network prompt and a window that expires behind that dialog
is indistinguishable from the reported bug. A failed address lookup traces its
reason (`lan:sweep:no-ifaddrs|no-private-ip|no-route`) and a successful one
traces the target count, never the address.

The second report: no digits could be typed into the lobby-code field. The field
was built with `extended_corpus` and `all_caps`, and Balatro's `text_input_key`
maps `1234567890` to `!@#$%^&*()` under those flags; `#@%^*` are not in its
corpus, so those keys did nothing at all. The field now uses the base corpus,
which keeps `1-9` and delivers `0` as `O` (normalized back to `0` on join).

The seven new checks: the sweep list (253 addresses on a /24, no network or
broadcast address, no public range, /22 narrowed to /24, /30 kept as two), a real
loopback host found with broadcast simulated off and only the sweep enabled, a
sweep miss that reports "no LAN lobby", a phone search that is still running
after the first window and only then reports the miss, an address that is
re-resolved between two searches while a caller-supplied one survives, a source
guard against the old iOS early return, and a menu guard that the join field does
not request the extended corpus and that a typed `OK3M9P` becomes the searched
`0K3M9P`. Suite: 217 checks, all green.

Not executed: an iPhone/iPad, a real Wi-Fi round trip, and the iOS
`getifaddrs`/`getsockname` calls. The sockets, the sweep query and the reply are
exercised over loopback on Windows; the entitlement and local-network-permission
behaviour is Apple's documented rule, not a device observation.

## The arm64 variadic socket flag, 5 December 2026

The phone's next report was `LAN socket setup failed`, not a freeze. The socket
was created but the flag never applied: `ioctl(FIONBIO)` was declared with three
fixed parameters, and a variadic callee on arm64 Darwin reads its unnamed
arguments from the stack, so the pointer never reached the kernel. Windows
(`ioctlsocket`) and register-based 32-bit ABIs were unaffected.

0.4.20 declares `ioctl` and `fcntl` variadically and passes cdata flags; when
`ioctl(FIONBIO)` fails it tries `fcntl(F_SETFL, O_NONBLOCK)`. A refused flag no
longer closes the socket, and that includes an accepted peer: reads stay
poll-guarded, `send` passes `MSG_DONTWAIT`, `accept` runs only on a readable
listener, and an unanswerable poll on such a socket reports "not ready" instead
of entering `accept`/`recv`. `connect` is refused on such a socket (traced as
`lan:connect:blocking`), and a real `socket()` failure reports its errno in
`LAN socket setup failed (errno N)`. On Windows, where `MSG_DONTWAIT` does not
exist, a send on such a socket waits for `WSAPoll` to report it writable.

Guests that connect without a greeting are capped at 16 (the oldest is closed),
a socket that disconnects before its greeting is reaped at once, and the lobby
closes the rest; otherwise repeated join attempts leak fds until `socket()`
fails with EMFILE. The trace names the first successful mechanism
(`lan:nonblock:ioctl|fcntl|ioctlsocket`) and the failure paths.

Three checks cover it: the source guard requires the variadic declarations and
cdata flags, a simulated refusal opens a lobby, keeps the listener, admits a
real loopback guest through the poll guard and finishes the direct join, and a
pre-hello socket that disconnects is gone after the next pumps, and twenty
sequential joins settle at the 16-socket cap instead of growing.
Not executed: an iPhone/iPad and the Darwin `ioctl` call itself; the ABI
statement is Apple's arm64 rule, not a device observation.

## Freeze diagnostics and the poll guard, 5 December 2026

Every socket read path now asks the kernel whether data is waiting before it
calls `accept`/`recv`: a zero-timeout `poll` (POSIX) or `WSAPoll` (Windows),
capped at 8 accepts, 32 datagrams and 64 stream reads per frame. A raw `1` as
WSAPoll's event mask is `POLLERR`, not `POLLIN`, and made WSAPoll reject the
request; the guard uses `POLLRDNORM` (0x0100) there and `POLLIN` (1) on POSIX.
A poll error falls back to the non-blocking flag instead of starving a socket;
for a socket whose flag was refused, an unanswerable poll reports "not ready"
so `accept`/`recv` never run blind.

Create lobby, the short-code setup and the LAN listener write
`Trinity/lan-trace.txt` with the build version, the OS and the last completed
step, and the co-op menu header shows that version. If the app freezes, the file
names the step: `click:create`, `create:start`, `create:lan-ok`,
`code:directory-host`, `lan:host:bound`, `lan:host:done`, `menu:lobby:done`.
Tracing is pcall-wrapped and disables itself on the first failing write.

New check: the trace file carries the version and the steps in order, and a
failing write neither raises nor leaves tracing enabled. Suite: 210 checks.

Not executed: an iPhone/iPad. The poll guard and the trace are reasoned from the
WinSock/POSIX ABI and exercised over real loopback sockets on Windows; the device
freeze itself is still unreproduced here.

## Create Lobby freeze, 5 December 2026

The reported freeze is a blocking-socket bug, not a Lua error. The LAN transport switched sockets to non-blocking with `fcntl(sock, F_SETFL, flags)`.
LuaJIT passes a plain Lua number in a variadic C argument as a `double`, so the
flags value never reached the integer argument register; `fcntl` applied garbage
and left the listening socket blocking. The first `Transport:accept_peers()` in
the next `Game:update` then waited inside `accept()` with no pending guest, which
is the frozen game on iOS and macOS. Windows was unaffected because it uses
`ioctlsocket`.

Every socket now uses `ioctl(FIONBIO)` with an `int[1]` pointer, which LuaJIT
passes exactly. In 0.4.18/0.4.19 `set_nonblocking` had to return true before the
listener, the UDP discovery socket, a direct guest connection, a relay
connection or an accepted peer was used; otherwise the socket was closed and
the lobby reported `LAN socket setup failed`. 0.4.20 keeps the socket and
protects it with the poll guard instead (see the section above). iOS is
detected through `ffi.os` as well as `love.system.getOS()`, so a port that only
reports the kernel still skips the entitlement-gated UDP broadcast.

Seven checks in the 0.4.18 pass (203 at the time). A real loopback listener must return
from `accept_peers()` immediately and `_set_nonblocking` must report success, a
source guard requires the variadic `ioctl`/`fcntl` declarations with cdata flags
and the single `open_socket` factory, the platform `FIONBIO`
and `EISCONN` values are pinned per kernel, and a direct join to TEST-NET-1
(`192.0.2.1`) must return from `directory_find` in under half a second and then
fail with a message. The last one is the join-side freeze: the handshake is
non-blocking, retried once per frame and bounded by the existing three-second
windows, and the discovery reply uses the same path. A second `directory_find`
must answer the first job, and a retried connect on an established loopback
socket must report `connected` (the EISCONN branch). A 200 KB message must
survive a send buffer that cannot take it in one call: the remainder is queued
and flushed from the next pumps instead of dropping the peer. Not executed: an iPhone/iPad, a macOS host, the iOS local-network prompt
and a real Wi-Fi round trip. The POSIX `ioctl` call is therefore reasoned from
the ABI and the LuaJIT vararg rule, not observed on an Apple device.

## LAN co-op, 4 December 2026

210 local checks pass, including twenty-one transport cases: eighteen over real
loopback sockets (discovery, relay, unicast join, timeouts, readiness, connect
retry, buffered frames) and three pure checks (Darwin `sockaddr` layout, the
variadic-call source guard and the pinned platform constants). A guest finds the
host by its six-character code, messages flow in both directions, a guest
message reaches another guest through the host relay, an unknown code reports
"no LAN lobby" instead of hanging, a closed lobby is no longer offered, a
duplicate player id is rejected without disturbing the original guest, messages
keep flowing after the lobby closes for a run, and the module facade the game
loads forwards the public API while unknown names stay nil. The layout check
pins `sin_len`/`sin_family` at bytes 0/1 and the network-order port for Darwin,
where the old 16-bit family write would make `bind` and `sendto` fail. The
unicast case joins a host with `host = '127.0.0.1'` and no discovery reply, then
sends a message in both directions.

Not executed: two real phones, a real Wi-Fi network, the Android/iOS app build,
the iOS local-network permission and touch input. The transport is the same
LuaJIT FFI socket code on all platforms, but the POSIX branches (Android, iOS,
macOS) were not run on this Windows host; the Darwin address layout is covered
only by the pure byte test above. See docs/MOBILE.md.

## Host create hardening, 4 December 2026

Five native checks now cover the host path that crashed on the phone. The
fingerprint fixture proves that creating a host no longer reads any mod file:
the compatibility value is built from the Balatro, Steamodded and TRINITY
versions plus the enabled mod list, so a partial nativefs install cannot abort
the app and a desktop host accepts a phone with the identical build. The UI
fixture injects a host-side error and proves that the Create lobby button catches
it, shows `Lobby ...`, and returns to the Host page instead of leaving a broken
lobby or letting the error escape. A late short-code callback fixture proves the
same reset when the listener answers after `T.create` returned, and a
`session_update` fixture makes the LAN pump, packet receive and friend scan
throw; the frame survives each failure, records the error and keeps the game
loop running. A fifth fixture executes the generated self-installer bootstrap
with a virtual filesystem: old 0.4.16 mods are replaced by 0.4.17, the existing
user `lan.json` is preserved, the Steamodded marker survives, the copied count
matches, and a second call is a no-op. `T.create`
itself runs behind `xpcall`, short-code/socket setup behind `pcall`, and the
per-frame pump/receive/host-publish calls behind guarded calls; a failure resets
lobby, host, members and authority before showing the error.

iOS hosts skip the UDP broadcast socket (the multicast entitlement is not
available to free sideloads) and keep the TCP listener plus unicast host-IP
join. A phone without `lan.json` stops at a clear LAN message instead of trying
the absent Steam transport. Not executed: a real iPhone/iPad, a device crash log,
the iOS local-network prompt, signing, a landscape launch and a real Wi-Fi
round trip. The actual cause of the device termination is therefore not proven;
these changes remove the known pre-menu failure paths but are not a device
reproduction.

## iOS landscape and Steamodded crash fix, 4 December 2026

The iOS `game.love` was patched against the landscape crash
(`common_events.lua:1302`) and the Steamodded title crash
(`smods/src/ui.lua:76: attempt to perform arithmetic on field 'CANV_SCALE'`):
`main.lua` initializes `CANV_SCALE` before every resize, uses the normal
windowed layout in landscape and no longer forces portrait, `game.lua`
initializes `real_window_w/h`, and `update_canvas_juice` falls back to the
current graphics size. `smods/src/ui.lua` separately falls back to
`CANV_SCALE or 1` and the real window dimensions, so an early Steamodded resize
is safe. `Info.plist` now allows portrait plus both landscape orientations on
iPhone and all four on iPad.

The patched files parse under Balatro's LuaJIT. A runtime harness with
`WINDOWTRANS = {}` exercises `update_canvas_juice` without nil arithmetic; a
second harness calls the patched resize path at 874x402 and 402x874 and checks
`F_PORTRAIT`, `CANV_SCALE`, `WINDOWTRANS` and the canvas dimensions; a third
calls the patched Steamodded hook with `G.CANV_SCALE = nil` and `G.WINDOWTRANS
= nil`. The rebuilt IPA has 20 entries and a clean ZIP check, `game.love` has
295 entries, the executable keeps mode 0755 and `create_system=3`. Not
executed: signing, installation, a real iPhone/iPad, a true landscape launch,
iPad Stage Manager, an external display or touch input. Landscape uses the
normal Balatro windowed layout (centred room with side areas), not a separate
mobile landscape UI.

## Self-installing iOS IPA, 4 December 2026

`TRINITY-iOS-selfinstall.ipa` embeds `smods` and `Trinity` under
`bootstrap/Mods`. Its patched `main.lua` copies the tree to the LÖVE save
directory's `game/Mods`, shows a restart notice and draws an on-screen reminder;
the second launch is the one where Lovely can load the mods. The embedded
archive has 601 `game.love` entries and a clean ZIP check. The bootstrap embeds a
mod count and treats a read/write failure or a count mismatch as fatal, so an
old unpatched `smods` is replaced and a failed copy quits instead of launching
the crashing copy. It compares the bundled TRINITY version with the installed
one, so updating the IPA replaces 0.4.16 mods with 0.4.17, preserves an existing
`lan.json`, and keeps the 275 embedded files (including a fresh generic
`lan.json`) consistent with `MODS-COUNT.txt`. A native fixture executes the
extracted bootstrap against a virtual filesystem and checks the upgrade,
preservation, LAN-config repair and second-launch no-op; the generated IPA
itself was still not run on a phone. The self-install build also writes
`game/Mods/TRINITY-bootstrap.txt` with the save directory, target, copied-file
count and marker result for device diagnosis, then quits itself so the next
launch is a real restart. After the first frame it writes
`game/Mods/TRINITY-loaded.txt` with the `SMODS`/`TRINITY` global state. Not executed: signing,
installation, first launch on iOS, the write into the real Documents container
and the second launch.

## In-game updater, 4 December 2026

181 local LuaJIT checks pass, including seventeen updater cases: helper lookup,
Windows and macOS command construction, refusal without a helper or shell, an
available release carrying both versions, the up-to-date case, a release older
than the running build that must not be offered, the login request
for private releases, device-code display and completion, progress that is not
mistaken for an installation, verbatim helper errors, the install guard, the
short check timeout, the longer browser-login timeout, a failed background
install resurfacing on the next start, and every status string present in all
fifteen locales.

Executed on Windows x64: `TRINITY-Setup.exe --check-update <json>` against the
live private release returned
`{"ok":true,"release":"v0.4.14-dev","installed":"v0.4.13-dev","available":true,"private":true,"needsLogin":false}`.
The installer still compiles and packages the mod with the new modes.

Not executed: the in-game buttons inside a running Balatro, the login flow from
the game, a real apply (it would replace the installed mod and restart the game)
and both macOS headless modes. The macOS build script compiles the headless
sources, but the app was not built or run on this Windows host.

## Lobby host handover, 4 December 2026

164 local LuaJIT checks pass. The eleven new cases cover the deterministic successor
among connected seats, rejection of foreign lobbies, active runs, invalid seat
counts and settings, adoption that drops the previous host and requires a fresh
code, the host snapshot plus member redirect without a close broadcast, refusal
without a lobby or during a run, rejection of invalid handover packets, guest
redirect only from the host or an elected successor after twelve seconds of host
silence, the silent-host takeover after the grace window including its announcement,
a returning host stepping down cleanly, and a non-friend joining the adopted
host through its fresh code.

Not executed: an actual Steam session, the in-game menu entry and a handover
between two real clients. The .NET-hosted suite still faults intermittently
during cleanup; the counted run completed without that fault.

## All languages and regular Joker art, 20 November 2026

149 LuaJIT checks pass with tracing disabled in the test runner. The actual
Steam Balatro switched through all 15 languages at 1280 × 720. Each switch
loaded all mod dictionary keys, 27 Joker and 6 Blind descriptions, the mod
description and four skin labels. The compatibility fingerprint was identical
in every language. Screenshots were taken in all languages.

All 24 regular Jokers rendered in a native CardArea at 1× and 2× texture scales.
The 2× gallery used native Foil, Holographic, Polychrome and Negative editions.
This test used a detached gallery and no remote Steam peers.

## Menu cleanup, 20 November 2026

149 local LuaJIT checks pass, including menu visibility with and without local
checkpoints, the opt-in expert tools and grouped invitations. The opt-in native
menu suite opened a real Steam host lobby in the installed game, received its
short code and exercised Host, Join, Expert Mode, invitations, deck/stake, the
advanced settings and both Memory Poker rules screens at 1280 × 720.
There were no remote Steam players.

## Memory Poker, 20 November 2026

148 local LuaJIT checks pass. Five Memory Poker tests cover unique deals,
private snapshots, duplicate/stale actions, majority wins and round readiness,
tie redeals, category tiebreaks and host/guest packet routing with stub transports.
The opt-in native Memory Poker suite used the installed Steam game. It opened
the real one-account host lobby and exercised the Game Mode selector and the
native settings arrows in both directions.
A detached native UI fixture rendered each phase and both five-card results.
Balatro classified a low straight flush and a royal flush and resolved the displayed
fixture. Both ready inputs advanced to round two in the detached model.
There were no remote Steam players in these checks.

## Shop supply regression, 18 November 2026

The actual Co-op menu content-test callback, native blinds/cash-out and two shops
PASS32 checks. A separate team offer persists across normal rerolls and shops;
normal shop capacity stays2 and owned Joker capacity5. Insufficient funds,
$100 local team reroll, $50 local purchase, half-price sale and no second purchase
PASS. One real local wallet, no lobby members or simulated partners.

Native get_current_pool queries find all24 regular Trinity Jokers in each of the
five cooperative modes and zero in ordinary Solo. The three dedicated team Jokers
never enter ordinary shop pools. This is pool eligibility evidence, not five
multiplayer campaigns or a guarantee that regular RNG offers a custom Joker.
139 isolated ledger/content assertions PASS in the real Balatro Lua state.

The complete content-test -> menu -> ordinary Solo -> menu transition PASS.
This reproduces the reported missing-Blind save crash and the destroyed CardArea
cleanup path. Native serialization now requires a live run and Blind; cleanup is
idempotent after native destruction. Earlier development attempts exposed a Lua
syntax error and these lifecycle crashes; those attempts are not passing evidence.

Zero real remote peers were present. Online acceptance and campaign balance remain
open. The historical0.4.0 evidence below is retained separately.

## Shared co-op Jokers: local native evidence

All observations below use genuine installed Steam Balatro 1.0.1o, Steamodded
26.1104.0~dev-c and Lovely 0.10.0. Zero remote Steam peers were present. Explicit
ledger fixtures do not prove online synchronization or campaign balance.

Final candidate:134 isolated ledger/content assertions,80 reference/RNG assertions,
and129 full native assertions each at1280x720/2x and1024x768/1x PASS. The final
style/row/edition fixture stays at78 native objects over600 frames. The actual
shared Card's summary visibility and2/3/4-seat viewport bounds also PASS. Earlier
iteration counts below document the checks added while developing this candidate.

- 134 syntax/content/ledger assertions PASS inside the real Balatro Lua state,
  isolated from the active game globals. Equal 2/3/4-seat costs, unanimous decisions,
  irreversible purchase, duplicate mail, disconnect, consent revision invalidation,
  exact trade pairs, private snapshots, native resource locks and random distributions.
  Partner Joker order is preserved, including random subsets (Blueprint/Brainstorm).
- 80 assertions across 15 native optimized-versus-exhaustive shared-hand cases and
  an additional 500 native Lucky rolls PASS (101 mult triggers; expected20%):
  royal/wheel, category before numeric value, 20-card flush/flush house/four-kind,
  Stone, Wild, enhanced/debuffed/red-seal/edition cards and smaller pools. Native
  inventory, RNG, probability and sort state remain unchanged; Four Fingers excluded.
  Global math.random/math.randomseed are replaced with failure sentinels during
  construction/stepping: no calls escape the worker's private generator. Fractional
  pseudoseeds retain their entropy; no truncation to identical zero seeds.
- Full real-game suite at 1280x720 / 2x: 84 assertions PASS. Native scores base60,
  foil310, holo180, polychrome90; borrowed Jokers156/348, Stuntman1310 and foil1560.
  Handshake Straight Flush960, Glass+red4032, Flush Five3120, 20-card3120. Optimized
  last case 252 candidates / about0.087s versus the full15,504 candidate search.
- Native 1:1 transfer preserves Glass, polychrome, Red Seal and permanent+12 chips;
  native Hologram receives exactly one callback. Wallet100->50->75, duplicate
  deliveries safe; native Campfire receives exactly one shared sale callback.
- Native shop reached through normal cash-out; offer modal/artwork/slot inspected.
  600 unchanged-slot frames:80 objects before and80 after. Ordinary Joker/hand
  capacity unchanged. These fixtures explicitly label their artificial wallet seats.
- Subsequent UI correction uses the normal full-width native Joker placement and
  full-size cards, logical extra capacity, no separate background/counter, COOP
  anchored directly above. Native layout fixtures with1/5/8/12 ordinary Jokers PASS;
  a separate observer row reserves the same space without changing real inventory.
  107 assertions at1280x720/2x and109 at1024x768/1x PASS (observer assertions added
  in the latter). Stable89 objects over600 frames in the twelve-Joker layout.
- Genuine native Glass hand plus detached observer/summary fixture at1024x768 PASS:
  native score/delta90,19 replay events,600 frames,67->65 objects, mean3.96ms/frame.
  All2/3/4-seat summaries including a five-card Handshake fit the viewport; the
  four-seat box height9.4745 native units. No real session members or peers.
- Standalone C# installer remains2.0.0;41 transaction/archive/rollback checks PASS
  after building the0.4.0-dev package. Balatro must be closed for installer tests.
- Original Joker style audit: all150 native entries plus2 placeholders examined
  locally. Three original custom motifs regenerated with plain white stock, thinner
  slate outlines, native coral/blue/gold colours and matching central motif scale.
  Native frame/opaque-paper checks PASS at1x/2x; no original atlas ships. The first
  alpha-removal drafts had invalid paper holes and were rejected. Source figures
  were enlarged once more after the direct game comparison, not scaled at draw time.
  Native standard/standard and polychrome/polychrome comparisons are captured.
- Final expanded native suite at1280x720/2x PASS:129 assertions, now also Blueprint
  order156 and Brainstorm's first-local-Joker108. Original source abilities remain
  unchanged after native update baselining (compatibility UI initializes separately).
  Native paper is pure white and outer corner alpha matches the installed frame.
- Final summary fixture with an actual extra shared Card present PASS at1024x768:
  all2/3/4-seat Handshake summaries remain inside the viewport, COOP label and main
  shared card are hidden behind the summary, native sort IDs remain unchanged,
  600 frames/67->65 objects, about3.97ms mean frame time. Zero remote peers.

Failed QA-driver iterations were corrected and rerun; they are not passing runs.
In particular asynchronous cash-out/screenshot timing and ambiguous fixture editions
were fixed. A .NET/LuaJIT external test host occasionally faults during cleanup;
the clean in-game isolated suite above is the authoritative local ledger result.

Still required: genuine separate-account online acceptance, interrupted network
transactions, all-seat campaign balance, other machines/mod combinations. User saves
and original executable are preserved separately from the opt-in QA run.

## Setup 2.0 native C# replacement (current)

Compiled Windows Forms application replaces the old PowerShell host entirely.
Assembly/resource inspection confirms no Automation reference and only the
dependency-pin JSON as an embedded resource; no runtime scripts. The native
window was visually inspected, including the visible GitHub login button.
Clicking it opened the actual GitHub Device Activation page in the default
browser, displayed/copied the device code and waited in the app. Cancelling
restored usable controls and cleared the stale pending-login hint. No new OAuth
authorization/password was entered or automated. Authenticated private-release
lookup succeeded using existing GitHub CLI credentials. The C# WinVerifyTrust
implementation accepted the downloaded official Valve-signed SteamSetup.exe.
Older PowerShell/WPF test results below describe superseded builds.

41 C# installer checks PASS: fresh install, updates, retained backups, failures
after either mod folder and after loader replacement, rollback of all components,
unchanged game/other-mod/save canaries, safe archives, traversal/symlink rejection,
full runtime manifest validation, cache reuse/tamper rejection and process deadlines.
A real private-release install completed through the compiled C# executable,
using released manifest/package and pinned frameworks. An additional rerun passed
with the final bounded HttpWebRequest transport and verified package cache. No new
mod Lua changes or real multi-client gameplay acceptance are claimed.

## Installer 1.0.1 transport follow-up

Actual private release installation completed through Worker.ps1 with the released
manifest/package, pinned Lovely/Steamodded, backups and unchanged Balatro.exe hash.
The initially slow CDN transfer motivated bounded 45-second connection/read waits,
three transient retries and optional HTTPS proxy support in setup 1.0.1. The new
downloader fetched the official Lovely ZIP and matched its pinned SHA-256. No
certificate checks are bypassed. Installer progress reads tolerate temporary locks. A blocked CLI-process regression
passes its one-second test deadline; production API transfers have a two-minute cap.

## Windows installer / updater

17 PowerShell fixture checks PASS: fresh installation, existing mod/framework/loader
backup, injected failure after first replacement, rollback of both folders after
loader failure, unchanged Balatro.exe/other mods/Solo canary, rejected bad SHA-256
and ZIP traversal. The atomic .NET File.Replace call was corrected to pass a true
null string; its initial failed test is not counted as passing. PowerShell parsing,
C# compilation and an embedded WPF ContentRendered smoke test pass. The standalone
setup is about 19 KB before final source changes; no SDK/Python/Git prerequisite.

The real installer window was visually inspected. Three rapid Settings clicks
opened the owned GitHub-login window and generated a visible device code via the
official GitHub CLI. No password or OAuth approval was automated. Public dependency
downloads match the pinned GitHub hashes; official SteamSetup Authenticode was Valid,
O=Valve Corp. Steam was already installed, so Steam setup was not executed here.
No clean second Windows machine or completed new-user OAuth session is claimed.

After native QA, all 17 pre-existing non-mod user files matched their fresh pre-QA
SHA-256 baseline (three restored). qa.request was removed. Native screenshots/JSON
are private work artifacts. The release source ZIP includes corresponding installer
source/build scripts; original game files and credentials are excluded.

## 17 November: sequential native rebuild / FPS

110 regression assertions pass inside the genuine Balatro Lua state in an isolated
fixture environment. Existing authority/transfer/vote invariants plus stable serial
grants, all-viewer acknowledgement, stale/disconnect blocking, event validation,
original public-card retention and zero native allocations over 10,000 vote probes.
The old timed-show preference/interpolation tests were removed with that code.

Actual Steam-launched fixtures: native Joker hand score and counter delta 75/75;
Glass with guaranteed native destruction 90/90, 22 real native presentation events.
Native display/summary grids cover 2/3/4 seats at 1280x720 and 1024x768, five played
cards/eight Joker slots per summary seat, native Card draw layers, bounds and
unchanged gameplay sort IDs. 600 sampled frames per case: bounded Moveables
(67->67 normal, 67->65 Glass particles settling), ~3.95-3.97 ms mean frame interval.
These are one-account/native UI fixtures, not network peers or a two-client FPS
benchmark. Full remote timing and multi-player run acceptance remain UNVERIFIED.

The external .NET LuaJIT host and a ctypes reproducer executed assertions but
faulted during lua_close/GC; not clean passes. Running the isolated suite within
the actual game's initialized Lua state completed without a crash. Private native
JSON/screenshots stay outside the repository; no game pixels/binaries are packaged.

Integration of menu/anime branches with visual PR #15: **104 local checks PASS**,
77 tracked files pass repository hygiene, 71-file source package builds. The two
branches merge without conflicts; original visual regression checks remain included.
No additional native menu run or real-client claim.

## Menu feedback fix, 17 November

`tools/Test-Native.ps1`: **103 PASS**, including all 100 current-main checks.
Three new isolated Lua UI fixtures execute the actual ui.lua callbacks: failed
recovery/join errors remain during passive refresh, disappear on back/reentry and
reopen; valid paste clears stale feedback, invalid paste shows a fresh error;
Trinity refresh offset is zero and room jiggle unchanged, while first entry and
foreign overlays keep native entrance behaviour. Navigation cancels code lookup.

User reproduction: an incompatible-checkpoint message follows navigation into
other pages, and Paste code repeatedly replays the overlay entrance. Native
button_callbacks.lua confirms default offset y=10 and an unconditional room jiggle.
The fix scopes dismissal to navigation/new attempts, not rendering, and refreshes
existing Trinity overlays at offset zero without adding room jiggle.

An opt-in `menu_feedback_suite` checks actual UIBox transforms, clipboard handling,
recovery/back/reopen and a screenshot. NOT executed: an already running user game
was detected, so no restart/exit was forced. QA request removed; installed mod
source restored to its pre-preparation hashes. No profile/save restoration was
performed over the user's ongoing play. Actual menu/controller/online retest stays
open. The earlier anime native rendering evidence remains independently valid.

17 November, feature A/B (#14): 100 local checks pass. All original 88 checks
remain included. New coverage includes exact raw/authority endpoints without
recomputation, immutable visual snapshots, deterministic seats, unknown Joker
payload validation, stale hand groups, skip/off/short, native Blind unanimity,
Boss skip rejection, phase reset, transfer consent and completed/scoring peers.
The native visual_suite observed a real hand: native score 16, actual chip delta
16, accepted raw receipt 16 and detached authority total 16; Chips 16 / Mult 1.
Two-/three-/four-seat rendering uses explicitly detached fixtures, not peers.
Native JSON round trips, endpoint identity, bounds and Card ID checks passed:
31 cases at 1280x720 and 31 at 1024x768. Both runs include native hand play first,
2/3/4-seat single/combined stages, real local Sprite reuse, unknown/foil/debuffed
Jokers, natural show start, scoped skip, short/off and barrier completion, Blind
open/one/disagreement/unanimity/Boss, shop and hand readiness, scoring, transfer
pending/accept/decline, phase reset and disconnected-seat presentation. Detached
fixtures create zero session members. The accepted raw native score is 16, with
Chips 16 and Mult 1; completed stage display equals its authority-view endpoint.
Private evidence: visual-feedback-native/1280x720-release and 1024x768-complete.
New-run/lobby/leave cleanup also resets the local show cache and removes old UI.
All 26 pre-QA user-data files were restored and SHA-256 verified after the suites;
no extra QA save files remained. The opt-in QA request was removed for handoff.
An intermediate fixture omitted ready counts and exposed an unsafe UI concat;
the fixture was completed and the renderer now safely omits incomplete counts.
A .NET-hosted fixture process still intermittently hit AccessViolation after JIT
was disabled. Failed processes are not passes; a complete rerun passed all 100.
See docs/VISUAL_FEEDBACK.md for scope, compromises and real-client retest.

Historical feature A intermediate commit: 94 local checks pass. Coverage includes stable
seat order, accepted raw partials and exact authority endpoint, skipped/off/truncated
shows without ledger mutation, invalid/nonfinite visual payloads, bounded Joker
keys/editions and immutable accepted native score details. Native show layout and
real-client presentation are not yet verified at this intermediate commit.

Historical 17 November, issues #11/#12: 88 local checks passed. Shop regression advances
100 frames and repeated button input before deferred native removal, verifies
one scheduling, next-round freshness, controller lock and unchanged Solo delegation.
The .NET-hosted fixture suite now disables JIT tracing in its own Lua state after
intermittent AccessViolations; actual game JIT settings are unchanged.

Actual Steam-launched repair_suite passed: a genuine generated native shop and
native toggle_shop events, 72 update frames, exactly one Joker ending_shop call,
shop/sign removal and return to original Blind selection. The detached transition
condition creates no lobby/members/peers. Real-client shop acceptance remains open.

Runtime colour matching passed across 1x/2x and low/high contrast: all 12 court
cards use corner ink sampled from original numeric cards. 21,730 corner pixels
match RGB/alpha; 787,670 other pixels stay unchanged. The corner mask excludes
the illustration frame too. Own PNGs are unchanged;
no original atlas/image data is included in the package. Native evidence is private.

Historical 17 November, issue #9: 87 local LuaJIT checks pass. Added phase-specific readiness
coverage: each player, hand readiness, in-flight scoring, exhausted hands, shop
readiness and disconnection. User confirms actual code join and reports reaching
payout/shop; teammate hand cards were missing during a Blind. Native Team HUD
used an exterior top-right anchor. Consolidated team chips, hand barrier and team
actions into the bounded native sidebar, with own/remote names, readiness labels,
phase placeholders and canvas scaling above the original deck. Detailed player
statistics and the full status message remain available through Team actions.
Real-client card visibility after this patch still needs retesting. Capture logs
contain only phase and card counts, never hand identities or account IDs.
Detached native layouts passed at 1280x720 and 1024x768: 2/3/4 seats, hand/play/focus,
own name marker, canvas count, sprite bounds inside the panel, panel above the
original deck, unchanged native Card sort IDs and restored hand width. Screenshots
and JSON bounds stay private under local/. No network peers were simulated.
The final combined sidebar was rerun at 1280x720 with all bounds assertions.
1024x768 coverage was on the preceding scaling iteration. User data was restored
from the fresh backup after QA; QA-created extra files were preserved separately.
One PowerShell-hosted LuaJIT test process terminated with an AccessViolation;
the complete immediate rerun passed all 87 checks. This harness failure is not
counted as a pass or attributed to an actual Balatro game crash.

Historical 17 November, issues #6/#8: 86 local LuaJIT checks pass. Fixtures cover the
native run-start nil field, delayed Steam owner lookup until LobbyEnter, metadata
refresh/timeout, invalid credentials, cancellation/late cleanup and one-time
host-loss recovery/menu. API fixtures are not real multiplayer. Two real users
confirmed invitation join after 33b7230; the host crash contained both members
and identified the nil native Blind slot. Successful shared native scoring and
code join after this patch remain UNVERIFIED. See docs/COOP_JOIN_FIX.md.
Real Steam-launched menu_suite also passed: native Host/Join, callback registration,
actual lobby publication and own-code lookup, one account. Private evidence:
menu-suite.json and screenshots. No guest was simulated. The two QA-mutated
settings/profile files were restored from the fresh pre-QA backup; all 23 saved
user-data files then matched that baseline byte for byte. qa.request was removed.

Historical check before this patch: 77 local tests pass after adding the menu Steam
callback pump and opening the joining lobby from the invitation handler. The new
fixture checks callback registration before dispatch, menu joining, repeated frames,
and missing/failing dispatcher. Two real users reported invitation acceptance with
no join before this fix; their successful post-fix connection is not yet verified.
See docs/STEAM_INVITE_FIX.md. Historical native fixture results below are unchanged.

Executed 15â€“16 November 2026 on Windows x64. Balatro 1.0.1o-FULL, Steam build
17459173, LÃ–VE 11.5.0, Lovely 0.10.0, Steamodded 26.1104.0~dev-c at
6916f1e5cebcd39c2bf7689c765026ae88753594. Source: Trinity/. No standalone runtime.

## Executed local ledger/content checks

### Run scaling, stake progression and anime skins, 16 November 2026

Current suite: **76 PASS**. Eight added progression/hook checks cover each colour
through Gold per deck, read-only Solo unlock inheritance, lower-stake fill, seeded
and Quick exclusion, duplicate/resume victory receipts, native deck unlock conditions,
invalid data, completed Ante-eight Boss eligibility and a delayed client's shop race.
A gameplay-module fixture checks that preview and actual Blind scale exactly once
for 2/3/4 seats, Antes 1/4/8, four Boss factors and normal/Plasma multipliers; a
disconnected original seat remains counted and inactive Solo remains unchanged.

An explicit native `run_suite` ran 22 actual seeded setup/first-Blind cases:
all eight stakes on Red and all 14 other vanilla decks on White. Assertions checked
native selected deck/stake, cumulative no-Small-reward/Green-Purple curves/eternal/
perishable/rental modifiers, Blue-Stake discard budget, Blue/Black personal hands,
Plasma's doubled target and Abandoned's 40-card composition. Native Blind amounts
were sampled at Antes 1/2/4/8/10. No full campaigns or simulated peers were used.

The actual Steamodded front-sprite resolver checked all 52 cards in both palettes
(104 assertions): only J/Q/K resolve to the new atlas/correct cell; every numerical
card and Ace resolves to the original normal/high-contrast atlas. The original
deck-customization widgets displayed the generated Dragon Ball and One Piece skins.
Native German settings/rules were visually inspected at 1280x720. Stable co-op
progress records passed native checksum/backup fallback and wrong-owner rejection.
These are local setup/art/storage fixtures. Multiplayer victory propagation,
cross-process unlock progression and human eight-Ante balance remain unverified.
After QA, all 13 pre-existing non-mod save/settings files matched the fresh baseline
hashes (four QA-changed files restored). The original Balatro executable hash remained
unchanged. The installed opt-in QA request was removed before delivery.

### Host/Join, direct codes and Joker wording, 16 November 2026

Current suite: **68 PASS**. Six lobby/text tests normalize six-character input,
reject malformed/oversized input, enforce token/fingerprint/capacity/code policy,
ignore cancelled asynchronous lookups and incompatible results, bound/expire
provisional transport, and check all 24 native bilingual Joker
registrations for explicit line arrays. Tooltip wording does not change effects.
Two further regressions verify that the four-player Relay Station bonus survives
until the next reservation, and that pending effects expire after three released
groups rather than individual teammate commits or disconnected readiness resets.

Native menu QA checks the exact two-button Host/Join root, host/join/help/lobby
submenus, six-character code in the header without version/hash, self-code rejection and
successful registration of Steam's session-request callback. It created a real
Steam matchmaking discovery entry and resolved its code through a real filtered
Steam lobby-list request, matching actual owner/token/fingerprint. German 1280x720
screens were inspected; the host session contains only one real account. This
does not establish that callback data from a remote client, code copy/paste across
machines or nonfriend admission works end to end. Real Steam code join remains
UNVERIFIED, along with shared-hand/network acceptance already described below.

### Shared hand release and adaptive previews, 16 November 2026

The shared-hand iteration reported **60 PASS**. Eight new group/recovery checks cover
2/3/4-seat readiness without debits, atomic group reservation, withdrawal and replay,
zero-hand participants and delayed Blind entry, disconnect-generation resets,
in-flight target crossing, transfer locks, host grant routing and local host
rejection without a Steam loopback. A further preview test covers the four-second
result hold and priority of the next selection. These are local ledger/stub tests.

Actual Steam Balatro ran detached native UI fixtures for 2/3/4 seats, large raised
backs, five revealed played cards with small remaining backs and a focused view
at 1280x720. Screenshots were inspected. Native assertions confirm no extra Card
objects/sort IDs, 52 original playing cards, and restoration of the native hand-area
width when the wider sidebar closes. There were zero fixture session members and
no simulated connected peers. The fixture drives presentation only.

After the gameplay hooks changed, the native German UI/Solo suite was rerun:
selected Joker/Boss, native score/counter delta 32, original native save dispatcher
in an isolated profile, handoff save-deletion guards, Unicode/checksum/backup
fallback and a one-account Steam session passed. This is still not a Solo campaign,
controller signoff or real synchronized multiplayer run. Logical group release is
implemented; same-frame animation timing over real networks remains unverified.

### Teammate preview addition, 16 November 2026

The first preview addition reported **51 PASS** on the installed Balatro LuaJIT DLL.
Five added checks cover concealed hand identity, bounded/malformed/nonfinite data,
replay/round/connection-epoch handling, real-area capture including selection/drag
and face-down/Stone-card concealment, and host-stamped routing to other members.
Routing tests use stubbed transport; they are not real Steam sessions.

An explicit `preview_suite` QA request runs the actual Steam game with a seeded
native hand. Detached UI-only fixtures exercise two, three and four occupied seats,
three remote panels, selected/dragged backs and face-up/face-down play-area sprites.
The layouts passed at the original desktop size and at 1280x720.
No fixture is added to session membership or connected as a peer. Native screenshots
were inspected and the sidebar reduced/moved to keep the hand, consumable counter
and deck visible at four seats. The fixture asserts that drawing previews creates
no gameplay Card objects or extra sort IDs. Game files/assets are not packaged.
Local evidence is retained outside the repository in the QA workspace.

This does not establish real Steam preview traffic, latency or smooth motion over
different networks, full controller/small-resolution coverage, or 2/3/4-client
gameplay acceptance. Those remain UNVERIFIED. Miniatures currently omit edition
and seal shaders and do not reproduce the entire scoring animation.

`powershell -NoProfile -ExecutionPolicy Bypass -File tools/Test-Native.ps1`

**46 PASS**, using the actual installed Balatro LuaJIT DLL. Syntax for all shipped
Lua modules; 2/3/4-seat aggregation and personal budgets; accepted-in-flight barrier;
replay/collision/stale/unknown sender; finite large doubles/overflow; cancel/exhaust;
all 16 Chains and distinct contributors, priority, caps, expiry, once-per-Ante;
owned Joker event queues, safe modifier cancellation and once-only clear payouts;
consent money/hand/card conservation, source/role/capacity checks and Negative cards;
Sponsor/Delivery limits; native-target reduction/disabled Silence; genuine Mr. Bones;
explicit scaling; shared Blind/tag voting, serialized native Boss rerolls, stale
confirmations and reroll replay. These are deterministic module fixtures, NOT
Balatro scoring simulations or real network sessions. Source: tests/native/.

## Executed inside actual Steam-launched Balatro

Start command: Steam.exe -silent -applaunch 2379780. Actual process was the genuine
`C:/Program Files (x86)/Steam/steamapps/common/Balatro/Balatro.exe`. Lovely applied
the score-observer patch; Steamodded discovered/loaded Trinity. Steam networking
interfaces initialized. Native title retained, with the new Co-op menu.

| Suite | Observed result | Local evidence |
|---|---|---|
| Original baseline scoring | native score/counter delta 15, 337, 182, 345 | local/native-evidence/native-scoring-suite.json |
| 24 co-op Joker fixtures | 24/24 expected native deltas | local/content-native-evidence/native-scoring-suite.json |
| Six custom Boss fixtures | 6/6: 25, 25, 35, 32, 32, 26 | local/boss-native-evidence/native-scoring-suite.json |
| 28 vanilla Boss fixtures | 28/28 expected native first-hand deltas | local/vanilla-boss-evidence/native-scoring-suite.json |
| Joker edge fixtures | 10/10 hand results across eight cases | local/joker-edge-evidence/native-scoring-suite.json |
| Actual Solo content callback | selected native Joker/Boss, seeded real run, Pair 32 | local/ui-native-evidence/native-solo-menu.json |
| Original Solo save dispatcher | valid native version/card areas/hands in isolated profile | native-solo-save.json in native/UI evidence |
| Start-handoff save guards | Co-op and solo-test guards pass with QA guard disabled | local/ui-native-evidence/save-guards.json |
| Unicode/checksum/atomic backup | valid backup recovered after deliberately corrupt primary | local/ui-native-evidence/storage.json |
| Single-account Steam lobby | one real local host, interfaces available | local/ui-native-evidence/native-lobby.json |

Baseline fixtures include Stone/Steel, hand levels, Red Seal, Hack, Blueprint,
Brainstorm, bonus cards and Polychrome. Captured values equal native counter deltas.
There is no new poker evaluator. Native tests drive original selection/scoring and
wait for real event queues; targets are raised in fixtures to isolate first hands.

The 24 Joker cases use real native card registrations and scoring, but synthetic
teammate HISTORY/native modifier grants as clearly labeled unit stimuli. Support
cards that do not change their owner's current score correctly keep the baseline
32; their host reward behavior is checked separately by the ledger suite. This is
not proof that all 24 effects traveled between clients or every native interaction.

Joker edge results: Mutual Funds + Blueprint + Brainstorm 512; debuffed/sold Funds
32/32; Brotherhood before/after ordinary Joker 112/144; Negative Funds 192;
Brotherhood first/second hand 48/32; Low Roller + Blueprint + Brainstorm 1232/32.
The repeated cases reuse the same cards/Blind to exercise the one-use boundary.

Vanilla Boss checks include Water zero native Discards, Needle one native hand,
Arm lowering owner's Pair level, Tooth charging five cards to actual wallet âˆ’$1,
and Ox setting responsible wallet to zero. Remaining scope is in VANILLA_BOSSES.md;
a first-hand fixture is not a full Boss run. Taxman additionally checks native
shop-card cost base+2 and one-time removal of the surcharge before subsequent buys.

The real Solo content callback was invoked without a lobby/host/peers and checked
for the selected native Joker and Boss. Shared native Blind/Tag widgets were rebuilt by a local canonical-data fixture without peers (native-plan-ui.json). English/German Chain pages/settings were opened using
native menus. No simulated partner joined. A one-account lobby does not prove
invitation acceptance, Steam traffic/relay routing or multiplayer gameplay.

Save checks use an isolated native QA profile, plus a harmless separate save-file
canary to exercise actual remove_save guards. Unicode filename checksum-Ã¤.jkr and
intentional corruption test the real storage implementation. The parser's logged
'corrupt checkpoint' error is expected fault-injection evidence, followed by backup
recovery; it is not an ignored startup error.

## Failures found and fixed

Earlier startup crash: nonexistent SMODS.nativefs field, fixed with the module API.
During added QA: Joker edge setup initially ran before hand cards existed; moved to
the correct native state. Cerulean Bell driver duplicated an already forced-selected
card; corrected to retain one reference, and added the real input ownership/duplicate
guard. One test initially expected the wrong all-debuffed Leaf score; corrected from
32 to native 20. Initial failed logs remain local. No failures are counted as passes.
Also fixed asynchronous start-handoff Solo-save deletion protection, once-only mail
acknowledgement growth, ready-shop mutation and stale state when leaving Co-op.

## Not executed / UNVERIFIED

No second Steam account connected. No actual Steam invite acceptance, peer score
exchange, simultaneous network scoring, coordinated native transfer, shop/skip/tag
race, complete Ante/campaign, 3/4-client run, network loss/reordering injection,
remote process rejoin, host crash mid-payout or coordinated restore has passed.
No comprehensive Joker/mod compatibility percentage or human balance claim.
The original Solo save dispatcher and guards passed; this is not a complete Solo
campaign/progress regression or controller/small-screen accessibility acceptance.

The user has no second PC/account yet and explicitly requested online acceptance
LAST. Implementation continued independently. Gates 2â€“4/6 remain unverified; content
Gate 5 has local/native evidence, not a complete shared-run signoff. No COMPLETE or
stable-release claim. The ZIP is installable development source.

QA requests and local screenshots/logs are excluded from the ZIP. Original user
profile/settings are restored from the pre-test backup and checked by SHA-256 during
handoff. Baseline Balatro.exe SHA-256 is retained in DEPENDENCIES.lock. The package
contains neither game binaries/assets nor a replacement runtime.

## Anime enhancement fix, 17 November

17 November, anime enhancement fix (`fix/anime-native-enhancements`): **89 PASS**
with `tools/Test-Native.ps1` on the installed Balatro LuaJIT DLL. New ImageData
fixture covers transparent outer paper, enclosed opaque white art, preserved suit
ink, idempotence and last-cell handling at 1x/2x. All shipping Lua parses.

Reproduction: select an anime court skin, then apply Gold/Glass/Steel. The opaque
paper in its front atlas previously covered the native enhancement center. Runtime
edge-connected paper removal now exposes that center; no Card draw/scoring hooks,
original PNG changes or replacement enhancement textures were added.

Actual Steam-launched `skin_suite`: 180 detached native Card objects in menu grids,
four anime Kings and the installed Witcher King, each as base/Bonus/Mult/Wild/Glass/
Steel/Stone/Gold/Lucky, across 1x/2x and lc/hc. `set_ability` retains the original
front atlas and native center atlas. Four screenshots inspected: native enhancement
backgrounds visible, Stone hides the front, Witcher reference uses collab_TW.
Runtime paper pixels cleared: 31,512 per 1x atlas, 126,048 per 2x atlas, both palettes.
Source PNG hashes unchanged. Evidence stays private outside tracked source.

The first native attempt failed because QA asserted transparency at (35,2), an
actual brown illustration pixel, not paper. This caused the reported QA crash;
it is not counted as a pass. Corrected to known paper (5,30); complete rerun passed.
The new opt-in skin dispatcher catches fixture failures and records them instead
of taking down the game. qa.request removed after QA and original installed QA
module restored. Two QA-mutated user-data files restored; all 17 baseline files
matched their pre-QA SHA-256. Game restarted without QA; only skins.lua fix remains
installed. No run/save loading, peers, scoring or full edition/seal matrix tested.

## Published installer handoff, 17 November

Release `v0.3.1-dev.1` contains Windows Setup 1.0.1 and the same native mod
0.3.1-dev. The private GitHub updater completed a real installation against the
published release assets, including pinned Lovely and Steamodded. Installed
runtime file hashes match the release manifest. All 17 original user-data files
and the original Balatro.exe retained their baseline SHA-256; no qa.request was
installed. Normal Steam startup loaded TRINITY 0.3.1-dev with Steamodded
26.1104.0~dev-c and remained responsive. Installer and repository CI passed on
commit 0c5f74e. The local installer suite has 17 passing checks; the isolated
native game-hosted mod suite has 110 passing assertions. These checks do not
replace the outstanding real multi-client FPS, timing and full-run test.

0.4.1 final native regression:129 assertions PASS at1280x720/2x;78 native
objects before and after600 frames. No per-frame object growth. Zero real peers.
