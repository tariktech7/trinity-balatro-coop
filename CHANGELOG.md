# Changes

## 0.5.12-dev

The Host and Join tabs and the Continue buttons respond to clicks again on the Continue page.

## 0.5.11-dev - Both versions in one

This build brings the two separate 0.5.10-dev builds together.
Everyone in the lobby needs 0.5.11-dev.

### All Hands In balance

- **Your level-ups raise only your own level.** All Hands In still scores every
  poker hand with the sum of all players' own levels, but Planets, Black Hole,
  Space Joker, Orbital tags and similar upgrades no longer raise teammates' own
  levels as well. Selling leaves each player with only the levels they earned
  themselves. Legacy `coop_level` mails from 0.5.10 saves are silently ignored.

### Lobby crash

- Closing the lobby menu before the first run no longer crashes the game.

### Teammates' hands like your own

- **Point at a teammate's Joker.** While a teammate's hand is on the table, their
  Jokers answer the mouse like your own: name, text, rarity, edition and stickers.
  The numbers are the owner's, so a grown Green Joker shows its real Mult.
  Words such as a poker hand or a suit appear in your own language.
- **A teammate's hand counts exactly like your own.** Effects used to arrive in
  bursts ten times a second. They now follow the original timing, even with
  two players. Earlier local tests measured an average difference of 1 to 5 ms.
  The score field pulses, the sum counts down with sound, and the cards arrive
  and leave one after another.
- **A side panel you can read.** Same frame, boxes and text sizes as Balatro's own
  field on the left, one box per player, bigger buttons. It names every vote in one
  list and stays readable at 960x540.
- **The team Joker keeps clear of the Boss Blind** when the side panel is tall.
- **The price leaves the team Joker once it is bought.** The tag stayed on the card,
  and the deck covered half of it. It now hangs above the card as in the shop.
- You can no longer click or drag a teammate's cards during scoring.

### Fixes from full four-player test runs

- **No freeze after a dropout.** When a player lost the connection while the hands
  of the group were being shown, the next player's game threw its own accepted hand
  away. After the reconnect everybody waited for that hand forever. It is kept now.
- **Packs always close.** When a player dropped out just while a teammate took a
  card from a pack, that pack stayed off screen and the teammate could not go on.
- **Cerulean Bell no longer rejects a ready hand.** A right click after Ready clears
  the selection, and TRINITY picks the cards again when the hand is due. It counted
  the forced card twice and threw the hand out of the group.
- **Hieroglyph and Petroglyph count for the team.** They lowered the Ante only for
  the player who bought them. From then on that player saw other targets, missed
  shared Boss and Tag changes and would have won at another time. Now everybody
  goes back one Ante per bought voucher; only the buyer loses the hand or discard.
- **Boss Tags no longer block the Blind screen.** When several players rerolled the
  Boss, a tap on Select in between was lost and the panel kept saying "Waiting for
  the host's Blind plan". The tap is now kept, and when a reroll withdraws the
  votes, the panel asks again.
- **Everybody sees an open team purchase.** When one player wanted to buy the team
  Joker, the others saw nothing and their Next Round button did nothing. The side
  panel now shows "Team purchase 1/4", and Next Round says what it waits for.
- **Whole numbers as targets.** With four players the Big Blind in Ante 2 asked for
  5,518.5 chips. Targets are now always whole numbers.
- **Start waits for everyone.** The host's Start button stays grey until all
  players are ready. Before, a click only answered "All players must be ready and
  connected". The lobby also no longer shows its Steam error twice.
- **The side panel says Shop in the shop.** It showed "Cash out" for every player
  who was already shopping, and "Waiting for hand cards" outside of Blinds.
- **No wasted Chains.** A Chain that finds the X2 limit already reached now waits
  for the next hand instead of being used up without effect.

## 0.5.10-dev - Continue with every group

- **Continue** keeps the latest co-op run for each group on your account.
  Pick a group by player names, deck, stake, Ante, round and save time.
  The original host can reopen it. Teammates who join by code or invite
  automatically offer the matching save.
- Older checkpoints stay available. Each group has its own backup.
  **Previous save** is next to the run it belongs to.
- The list shows four runs at a time and scrolls with the mouse wheel, by
  dragging, with the bar or with the arrow buttons.
- **The Trader** has new artwork text: "I receive" and "you receive".

## 0.5.9-dev - All Hands In

- New team Joker **All Hands In** ($50 per player): every poker hand uses the sum
  of all players' own levels. Level one up and it rises for everyone. Selling
  ends the sum; the levels gained on the way stay.
- **The Handshake** now counts each player's first and last Joker, editions
  included. An overview shows what every Joker added before the total.
- Offers (money, a hand, a consumable) open a small box at the right edge with
  **Accept** and **Decline**. No more searching in the team menu.
- Send as much money as you have, chosen with a slider. The limit of $5 is gone.
- Team Jokers move and show their amount (Chips, Mult, X Mult, money, growth) on
  every screen, at your own hand and at a teammate's.
- Hover a teammate's Joker while their hand is scored: the description shows the
  owner's values.
- A vote for a Blind or a skip puts a circle in the voter's colour on that button.
- When everyone waits for somebody in a menu, the table says who:
  "Alex is in the settings".

## 0.5.8-dev - No GitHub account needed

- Setup for Windows (2.3.0) and macOS (1.1.0) and the in-game update no longer
  know any GitHub login. Open Setup, click Install, done.
- Setup no longer downloads or starts the GitHub command line tool.
- TRINITY has a new public home. **Download the new Setup once**: Setup and in-game
  updates from 0.5.7-dev and older still look at the old, private place.
- A clear message when GitHub limits anonymous requests.

## 0.5.7-dev - Chains give real Mult

- **Mult instead of late Chips.** Ten Team Chains now multiply the next hand of
  another player, for example Double Flush with X1.5 Mult. Balatro counts it like
  any other bonus, and every player sees "Double Flush X1.5" on the played cards.
  Before, a few Chips were added after the hands had already been scored.
- House Edge gives +10 Mult. X Mult from Chains is limited to X2 per hand. The
  old limit of 20% of the missing score is gone for Chains.
- The end of a team hand names the Chain you just completed.
- Bonuses from team Jokers appear on the played hand too, not at the deck, so
  teammates see them.
- Chains exist in Trinity mode only, as before. The numbers are a first draft.
- All players need this version.

## 0.5.6-dev - Teammates' hands count exactly like yours

- **Same order, no extra wobble.** While a teammate's hand was counted, the
  "+11" and "+3 Mult" texts and the card wobbles ran on two different clocks, so
  cards wobbled a second time without a bonus. Every effect is now recorded when
  it appears and shown once, at that moment.
- **Played cards lie in the right order.** They were shown in the order they were
  clicked instead of from left to right.
- Scoring cards rise like on your own screen, and bonuses from held cards such as
  Steel now appear over the teammate's hand. Which hidden card gave it stays
  secret.
- **Packs from skipped Blinds open again.** After the first shop, a Mega Pack
  from a skip Tag stayed on the screen as a loose card. Selling and using cards
  on the Blind screen was blocked for the same reason.
- All players need this version.

## 0.5.5-dev - Menus that look like Balatro

- **Choose the deck like in single player.** Deck and stake now open the game's
  own New Run screen with deck stacks, descriptions, stake chips, win stickers,
  locks, random choice and seed. The last button applies the choice to the lobby
  and leaves your Solo selection alone.
- **One progress for Solo and co-op.** The screen shows your real unlocks. Rated
  co-op wins on a new deck now appear there at once instead of after a restart.
  Cards unlocked during a rated co-op run are unlocked in your profile too.
- **All co-op menus are rebuilt from the game's own parts.** Host, Join and
  Continue are tabs like in the Play menu, and Continue shows the saved run. The
  lobby shows every seat, the deck and the stake to all players. Rules, modes,
  invitations, New Run and the team Joker menu follow the same style.
- Fixed a few misspelled German and Russian texts.
- All players need this version.

## 0.5.4-dev - Resume a run together

- **A resumed run can be joined again.** The recovery lobby never got a code and
  closed itself to the Steam search, and a teammate who used a code was refused.
  Now the host resumes and the lobby shows its old code again. Teammates join
  with that code, a Steam invite, a friend request or Resume. Each game finds
  its matching saved run by itself, and joining counts as Ready.
- **Back into a run that is still going.** A player whose game was closed can
  join again and continues from the last save. A hand that was in the air is
  given back. If only the host restarted, the teammates' open games wait and
  reload the run as soon as the host starts it again.
- **A mod update no longer loses the run.** Saves of older versions, including
  0.5.2-dev and 0.5.3-dev, load normally. Everyone still needs the same new
  version. A save from a newer version or with cards of a missing mod is refused
  with a reason and stays untouched.
- **Small differences between the saves are fine.** The host's score counts, and
  a player who saved slightly earlier catches up on their own.
- **No silence after a trip to the main menu.** Balatro sets its clock back there.
  A longer session then stopped sending and dropped messages for minutes, so
  joining again seemed to do nothing.
- All players need this version.

## 0.5.3-dev - Steady frame rate

- **Co-op no longer gets slower the longer you play.** Since 0.5.2-dev the side
  panel created one unused seat marker per player ten times a second and never
  removed it. After a while the game updated tens of thousands of them every
  frame. Markers are now only created when the panel really changes.
- **Tests:** the connected `duo_suite` fails if an unchanged side panel leaves
  objects behind.
- All players need this version.

## 0.5.2-dev - The team score, told natively

- **The team score runs in Balatro's own score field.** After your hand and your
  teammates' hands, a shared hand is dealt and counted there like any native
  hand, a bonus shows its name and value, then the team total appears and drains
  into the Round score. The separate overlay title is gone.
- **The Round score moves once.** It waits for the team total instead of jumping
  after every single hand.
- **Nobody is left behind at the Blind.** If one player's game hitched while the
  host entered or skipped the Blind, that player stayed on the Blind screen for
  good. Every seat now keeps the shared decision until it has followed.
- **Calmer side panel.** One row per player with the seat colour, green once
  ready, plus the teammate's remaining hands and money with two players.
  Duplicate vote rows and the second score line are gone during a hand.
- **Cleanup:** removed the unused "hand show" preview code, an unused snapshot
  check and 19 unused texts per language.
- **Tests:** 259 checks; the outdated menu suites know the update button again.
- All players need this version.

## 0.5.1-dev - New runs together

Contains the new team Jokers of 0.5.0-dev and the card motion below.

- **New Run keeps the team together.** New Run in the pause menu, after a win or
  a defeat, or by holding the key now asks every player. Once all agree, the
  host starts a fresh run with the same lobby, deck, stake and mode. One refusal
  keeps the current run. Before, New Run closed the lobby for everyone.
- **A team purchase no longer hangs after everyone accepted.** If a teammate's
  menu or animation was still open at the last vote, the purchase now completes
  as soon as it ends.
- **The team bonus title is readable.** Title and total were drawn into each
  other ("Trinity28").
- **Tests:** 257 checks; `duo_suite` also refuses and accepts a new run and
  starts one from the defeat screen.
- All players need this version. Co-op runs saved with an older version cannot
  be continued; finish them before updating.

### Card motion: cards travel instead of popping

- **Watching a teammate looks like native play.** Observer cards are matched by
  identity instead of rebuilt on every change: hands slide in and out, played
  cards lift, fly to the table and flip, destroyed ones stay gone. Card backs
  now follow the teammate's deck (they were always red), and the caption shows
  the player's name in the free consumable row.
- **Swaps, gifts and borrowed Jokers fly between players.** `motion.lua` moves
  display copies only; decks, areas and the ledger still change at once.
- **The team Joker behaves like a shop card.** Buying keeps the card, selling
  and rerolling dissolve it, new offers materialize. Price and Co-op tag are
  readable and the menu uses the native description box.
- **The side panel keeps its cards.** A redraw no longer redeals them, a played
  card travels from hand to table and new votes bounce once.
- **Seats for 2, 3 and 4 players.** A run shows its own seat count instead of a
  fixed `/4`, and at most two votes share a row.
- **An early Blind tap is no longer lost.** A guest who reached the next Blind
  before the host voted on the previous plan and was refused with "Blind
  selection changed". The tap now waits for the host's plan.
- **Score pop-ups sit above the played cards** while watching a teammate, as in
  native play, and long status lines in the panel end in `...`.
- **Tests:** 255 checks. The in-game sequence fixture now also covers a stage
  change, a card played mid-stage, a destroyed Joker and leaked cards.

## 0.5.0-dev - New team Jokers, reliable Withdraw, co-op progress

- **Withdraw and ready again.** The Play button now turns into Withdraw while
  your hand is locked in and back afterwards. Vanilla disables one-press
  buttons before the mod sees the click; every intercepted button (Play,
  Discard, Select, Skip, buy, use, reroll) is armed again.
- **Blind choice can be changed** between Select and Skip until everyone
  agrees. The host's answer has to match the latest tap, not any older vote.
- **20 new co-op Jokers replace the old 24.** Every one works for the whole
  team with two, three or four players. None depends on "the next teammate",
  none asks for a manual trade.
- **The shared ultra-rare Joker left the Joker row.** Handshake, Trader and
  Jokermania now sit at the deck and never cover the hand, shop or Blinds.
- **Co-op wins count in the normal profile:** Deck and Stake wins, Joker
  stickers, discoveries and unlock checks, once per run.
- **Less waiting.** With three or four players teammate hands replay at full
  speed, the empty pause after each replay is shorter, and the two-second
  summary only appears when there is a team bonus to read.
- **Tests:** a new `duo_suite` starts two to four real game processes that play
  through the LAN transport and click the native buttons.
- All players need this version. Co-op runs saved with an older version cannot
  be continued; finish them before updating.

## 0.4.27-dev - QA galleries read the guarded team slot

- **The same nil crash is removed from both QA galleries.** `coop_qa.lua` and
  `shop_supply_qa.lua` indexed `T.coop_slot.cards` directly; a gallery step
  after a removal could hit the nil length the player crash had. Both now take
  `T.coop_slot_area()`/`T.coop_slot_card()`, which return nothing once the area
  is cleared or removed, and fail with a named assertion instead of a nil
  index.
- **Tests:** 245 checks, all green. New: a static check over the five
  non-owner modules, and `tools/Check-Repository.ps1` scans every Trinity Lua
  file except `coop_runtime.lua` for direct `coop_slot.cards` reads.
- **iOS updates install over the existing app.** The IPA keeps the bundle
  identifier and now reports a version derived from Trinity (`0.4.27-dev` →
  `1.4.27`, build `1004027`) instead of the constant `1.0.8`, so AltStore and
  Sideloadly can install it as an update over the existing app and iOS keeps
  the app container. The first launch after an update recopies the new mods
  and quits once. The bootstrap now also records the bundled mod digest, so a
  changed mod set is recopied even without a version bump. Deleting the app is
  no longer part of the update; the in-place install still needs a device
  report.
- **Private AltStore source.** `tools/Make-AltStoreSite.py` generates a Worker
  and split IPA served only under a random capability path; the source name,
  identifier and icon are generic, every other path is a 404, and the slug is
  never committed. The hosted build was verified by downloading the full IPA
  and matching its SHA-256.

## 0.4.26-dev - Deleting a run keeps Joker lookups safe

- **iOS crash `coop_runtime.lua:140: attempt to get length of field 'cards'
  (a nil value)` fixed.** `Game:delete_run` clears the stage's CardAreas
  (`remove_all(G.STAGE_OBJECTS[G.STAGE])`); the native poker
  evaluator still runs while the cards go, and Trinity's
  `SMODS.get_card_areas` override kept offering the detached team Joker slot.
  That slot had already been cleared and no longer had a `cards` field. The
  override now only offers a slot that still has cards and is not removed, and
  it checks the slot before touching the co-op view.
- **The team slot is removed before the destructive pass.** `Game:delete_run`
  now drops the team slot, borrowed Jokers and worker cards before calling the
  native delete, instead of leaving them to be swept up afterwards.
- **One accessor owns the slot:** `T.coop_slot_area()`/`T.coop_slot_card()`
  return the team slot only while it still has a live `cards` list.
  Purchase/sale mail, Mania, row alignment, presentation targeting/replay and
  the local solo test ask through it instead of indexing a cleared area.
- **Tests:** 244 checks, all green. New: a `coop_runtime` fixture offers a
  cleared/removed slot to Joker lookups without crashing, keeps a live slot in
  the list, hides it during its own evaluation and outside co-op; a gameplay
  fixture asserts the delete wrapper removes team objects before the native
  pass.

## 0.4.25-dev - The game-speed setting stays Balatro's

- **iOS crash `game.lua:2734: attempt to perform arithmetic on field
  'GAMESPEED' (a nil value)` fixed.** The hand presentation slowed scoring by
  writing `G.SETTINGS.GAMESPEED * 0.75` into Balatro's own setting. Balatro's
  options cycle only offers 0.5/1/2/4 and derives its index as
  `GAMESPEED + 1`; with 0.75 it looked up `options[2.75]`, and one tap on the
  speed option stored `nil`, so the next `Game:update` crashed on
  `dt*0.2*GAMESPEED`. Trinity no longer writes the setting at all: the observer
  replays the recorded hand at its own 0.75 playback rate, and the player who
  scores plays at their real speed.
- **A poisoned setting repairs itself.** At the top of `Game:update`,
  `T.repair_gamespeed()` restores `1` when the value is missing and, on the
  first frame, when it is one of the fractional values older builds could have
  saved (0.375/0.75/1.5/3). A settings file written during the old slowdown is
  repaired before the options cycle can read it again; valid and later modded
  speeds stay untouched.
- **Tests:** 241 checks, all green. New: the native presentation never changes
  `G.SETTINGS.GAMESPEED` through begin/finish/reset, the repair handles nil plus
  the legacy values while leaving valid and later modded speeds alone, the
  `Game:update` wrapper repairs the setting before the native update runs, and
  an observer acknowledges only after the stretched tape has played while a
  malformed playback speed is clamped instead of stalling it.

## 0.4.24-dev - A clear Blind screen

- **The native Blind cards stay the buttons.** The mod used to rebuild the three
  Blind choice cards from the shared plan; the copies rendered as blank panes
  and took no taps, so the screen sat at "0/2" and nothing could be selected.
  The plan now only syncs choices and tags; the native cards are never replaced.
- **No card display on top of the Blinds.** A stale hand presentation and the
  partner preview cards were still drawn on the Blind screen and covered the
  native cards. Both are now removed while the Blind screen is up.

## 0.4.23-dev - Pick the Blind together

- **A tap on a Blind is never swallowed again.** The shared decision needs the
  host's plan. Until now a tap that arrived before the next one-second heartbeat
  was dropped without a word, so the Blind screen looked like a dead button.
  The host now publishes the plan the moment the screen opens, and a tap that
  still arrives early is kept and repeated (at most twice) until the host has
  registered it. A rejected or unconfirmed choice answers with its reason
  instead of silence; a dropped connection no longer discards the tap either.
- **The team sidebar names what each player picked.** Its Blind rows now read
  "Anna: Small", "Ben: -", carry a Blind heading and mark a disagreement; while
  the host's plan is missing they say what the panel is waiting for. The team
  menu uses the same names.
- **The plan survives a Boss reroll.** A reroll rebuilds the plan, which used to
  clear the player's choice; the registered tap is carried over to the rebuilt
  plan instead of being lost.

## 0.4.22-dev - Find a local match without typing a code

- **The join page lists local lobbies.** Every open host answers a new
  code-less discovery query (`trinity-lan-discover`) on the same UDP socket it
  already uses for six-character codes; the reply is the same advert with code,
  name, port and fingerprint, and without the join token. The guest shows up to
  three lobbies above the code field and joins one with a single tap. While the page is open the browser keeps one
  socket: a broadcast every 0.6 s and a unicast sweep of its own /24 every
  2.5 s - the only discovery two sideloaded phones have (the first round is
  immediate, so a lobby appears at once). An entry leaves the
  list after four seconds without a reply, so a host that quits stops being
  offered. Only a lobby of the same fingerprint (game and mod versions) is
  listed.
- **A listed lobby is joined from its advert.** `directory_find` checks the
  browser cache first, connects straight to the listed address and fetches the
  token over the TCP lookup the configured-host join already used: no second UDP
  search window. A stale entry is dropped and the normal search runs instead,
  so a wrong cache cannot block a join.
- **LAN is the default transport on a phone.** Without `lan.json` the mod kept
  the Steam transport, which no phone has, so a manual install could neither
  host nor join. iOS and Android now enable the LAN transport even without that
  file (player name and ports use their defaults); desktop stays opt-in exactly
  as before, and `lan.json` still customises name, ports and the direct host.
- **An empty list explains itself.** A sweep round that the kernel refuses as a
  whole (`lan:sweep:blocked:errno`) shows the iOS local-network permission hint
  instead of "no lobby", and a lobby of another build is counted and named
  ("install the same version on both devices") instead of silently missing.
- **The listing keeps the join token private.** A discover reply carries the
  code, name, port and fingerprint only. The token is fetched over TCP with the
  lookup that the configured-host join already used, so a device that only
  listens in the network cannot join without asking the host, and a tap still
  needs no code.
- **A phone without Wi-Fi says so.** The reason an address lookup failed
  (`no-private-ip`, `no-route`) reaches the join page, which asks for the same
  Wi-Fi instead of showing an empty list.
- **Hosting once no longer blocks joining.** Leaving a lobby tore its sockets
  down but left the transport in the host role, so every later join in the same
  app session sent through the host branch and died as "Join timed out". The
  teardown point now returns to the guest role; a loopback test hosts, leaves
  and joins another lobby. A browsed lobby that stopped answering also falls
  back to the normal code search now instead of reporting the `lan.json` host
  message.
- **Desktop is untouched.** The LAN section of the join page only renders on the
  LAN transport, so a Steam session shows the same page as before.
- **Tests:** 237 checks, all green. New: a real loopback browse that lists a
  host without a code, a cached join that opens no discovery socket, a foreign
  build kept out of the list and counted, a closed lobby hidden, the browser
  socket closed on stop, hosting then leaving then joining another lobby, a
  stale cached lobby that falls back to the code search, the phone default
  without `lan.json` (desktop still off, explicit `false` respected), a
  join-page row that joins its own code, an empty list that still offers a
  rescan, a Steam join page without any LAN UI, a lost network reason that
  reaches the menu while the list stays empty, and the browser feed into the
  session. The runner now prints `FAIL <name>` before it raises, so a red run
  names the check instead of ending silently.
- Not verified: an iPhone/iPad and a real Wi-Fi round trip. The browser, the
  cached join, the code-less query and its reply are exercised over real
  loopback sockets.

## 0.4.21-dev - Discovery works on iOS, and lobby codes accept digits

- **`LAN discovery unavailable` on join (iOS).** `start_udp` returned `nil` on
  every Apple build, so a guest never opened a discovery socket and a phone host
  never answered one: the message appeared before anything had been tried.
  0.4.21 opens the UDP socket on iOS too and only skips what needs Apple's
  multicast entitlement (the `SO_BROADCAST` option and every broadcast send).
  A phone host now answers unicast queries.
- **Unicast sweep.** A guest no longer depends on broadcast. On every platform it
  also sends the six-character query to each host address of its own /24 (at
  most 254 addresses, three rounds per search, never the network or broadcast
  address, never a public range). `getifaddrs` supplies address and netmask;
  without it a connected UDP socket reports the source address the kernel
  picked. The address is resolved again for every search, so switching from
  cellular to Wi-Fi cannot leave the sweep on the old subnet, and cellular
  interfaces (`pdp_ip*`, `rmnet*`, `utun*`) are never swept: those queries cannot
  reach a LAN host and would spend metered traffic. This is the only discovery
  that works between two sideloaded phones. The phone search window is eight
  seconds instead of three and gets one more window when it expires, so the iOS
  local-network prompt can be answered before the search gives up; the trace
  records the retry (`lan:sweep:retry`), why an address lookup failed
  (`lan:sweep:no-ifaddrs`, `no-private-ip`, `no-route`) and how many targets a
  sweep used (`lan:sweep:targets:N`) without writing the address itself.
- **A dead sweep address is not a failed search.** ICMP port unreachable arrives
  as a one-shot socket error; the discovery read loop ignores it instead of
  ending the round. When no socket can be opened at all, the message now names
  the errno: `LAN discovery unavailable (errno N)`.
- **Digits in a lobby code.** The join field was created with `extended_corpus`
  and `all_caps`; Balatro's `text_input_key` then maps `1-9` to `!@#$%^&*(`, and
  most of those characters are not in its corpus, so the digits were dropped on
  the phone keyboard and on Balatro's own on-screen keyboard. The field uses the
  base corpus now: `1-9` type normally, and a typed `0` arrives as `O`, which
  `lobby_code.normalize` turns back into `0`. The field also shows the normalized
  code after a join attempt, so it never keeps an `O` the host did not generate.
- Local suite: 217 checks, including the sweep target list (network/broadcast
  address excluded, public ranges untouched, a wide subnet narrowed to /24), a
  real loopback discovery with broadcast simulated off that succeeds through the
  sweep alone, a sweep miss that must report "no LAN lobby", the phone retry that
  outlives the first window, a re-resolved address between two searches, and a
  guard that the join field does not set `extended_corpus`.
- Not verified: an iPhone/iPad, a real Wi-Fi round trip and the iOS
  `getifaddrs`/`getsockname` calls. The unicast query/reply path itself is
  exercised over real loopback sockets.

## 0.4.20-dev - The socket flag survives arm64, and a refused flag no longer blocks the lobby

- **Why 0.4.18/0.4.19 still failed on the phone: the variadic declaration.**
  `ioctl(FIONBIO)` was declared with three fixed parameters. A variadic callee
  on arm64 Darwin reads its unnamed arguments from the stack, so the flag
  pointer never reached the kernel, the socket stayed blocking and the
  fail-closed path refused the lobby with `LAN socket setup failed`. `ioctl` and
  `fcntl` are now declared variadic and called with cdata arguments.
- **A refused flag is a degradation, not a failure.** If neither
  `ioctl(FIONBIO)` nor `fcntl(F_SETFL, O_NONBLOCK)` takes effect, the socket is
  kept — the listener and every accepted peer. Reads wait for the zero-timeout
  poll guard (an unanswerable poll reports "not ready" on such a socket),
  `send` passes `MSG_DONTWAIT` and an idle listener never reaches `accept()`.
  Create lobby no longer needs the flag to succeed. On Windows, where there is
  no `MSG_DONTWAIT`, a send on such a socket first waits for `WSAPoll` to report
  it writable.
- **Pre-hello sockets are bounded and reaped.** At most 16 guests that connected
  without a greeting are kept; the oldest is closed, a socket that disconnects
  before its greeting is closed at once, and the lobby closes the rest. Without
  this, repeated join attempts leak fds until `socket()` fails with EMFILE - the
  same message this build fixes.
- The trace records the first successful mechanism and the failure paths
  (`lan:nonblock:ioctl|fcntl|ioctlsocket|off`, `lan:connect:blocking`,
  `lan:pending:evicted`) plus a failed `socket()` with its errno; the status text
  is now `LAN socket setup failed (errno N)`.
- The POSIX cdef block falls back to per-symbol declarations, so a mod that
  already declares one of these symbols differently cannot disable the
  transport.
- Local suite: 210 checks, including a simulated-refusal case that opens a
  lobby, admits a real loopback guest through the poll guard and finishes the
  direct join, a reaping check for a guest that disconnects before hello, and a
  cap check where twenty sequential joins settle at sixteen sockets.

## 0.4.19-dev - Never wait in a socket call, and record where it stops

- Every `accept`, `recv` and `recvfrom` is now preceded by a zero-timeout
  `poll`/`WSAPoll` readiness check with a per-frame read cap, so a frame cannot
  stall even if a platform ignores the non-blocking flag. Winsock needs
  `POLLRDNORM` (0x0100), not a raw `1`, which it reads as `POLLERR`.
- **`Trinity/lan-trace.txt` records the Create lobby path**: version, OS and the
  last completed step (`click:create`, `create:start`, `code:directory-host`,
  `lan:host:bound`, `lan:host:done`, `menu:lobby:done`, ...). If the game still
  freezes, that file names the step it stopped in. Tracing is best-effort and
  disables itself on a failing disk instead of affecting the menu.
- **The listener opens one drawn frame after the click.** `Game:update` runs the
  click and the session tick in the same frame, so the code and the listener are
  held for two ticks; the lobby page is drawn once before any socket exists.
  0.4.18 was reported to freeze as well, so this build does not claim the device
  hang is gone: it moves the socket work out of the click and the trace records
  `pump:start`, `pump:done`, `frame:code-start`, `frame:code-done` and
  `frame:end`, so the step that stops is named.
- The co-op menu header shows the running version, so a device report can be
  matched to the build that is actually installed.
- New native checks: the trace file content, a failing write, kernel readiness
  before `accept`, the deferred listener, and a throwing frame disarming the
  trace. Local suite: 207 checks.

## 0.4.18-dev - Create Lobby no longer freezes

- **Host → Create lobby no longer stalls in `accept()`.** The LAN transport made its
  sockets non-blocking with a variadic C call; LuaJIT passes a plain Lua number
  in a vararg slot as a double, so the flag argument arrived as garbage,
  `O_NONBLOCK` was never applied and the first `accept()` after hosting blocked
  inside `Game:update` forever. Every socket now uses `ioctl(FIONBIO)`, which
  takes a pointer and is exact, on iOS, macOS, Linux and Android.
- Socket setup fails closed: host, join, UDP discovery and accepted peers close
  the socket and report "LAN socket setup failed" instead of keeping one that
  can block the game loop. iOS detection also honours the LuaJIT OS name, so a
  port that only reports the kernel still skips the entitlement-gated broadcast.
- Joining no longer blocks in `connect()` either, on the host-IP path and on
  the LAN discovery reply. The handshake starts non-blocking, is retried once
  per frame and ends with the existing "host did not accept" message within
  about six seconds, so a wrong, switched-off or firewalled address cannot
  freeze the menu. One `open_socket` factory now owns that invariant, and a
  second search answers the first one instead of leaking its socket.
- A frame that does not fit the non-blocking send buffer is queued and flushed
  on the next frame instead of dropping the peer, so a short stall cannot
  disconnect a guest during play.
- Two native checks pin the behaviour: a real listener must answer
  `accept_peers()` immediately, and the module must not call the variadic
  file-control function again, plus the join handshake, the abandoned-search
  cleanup, the platform constants and a 200 KB frame that exceeds the send
  buffer. Local suite: 203 checks.

## 0.4.17-dev - Host crash hardening and one-command iOS builds

- **Host → Create lobby** no longer aborts on an unreadable phone mod file:
  the lobby, host menu and code setup run behind `xpcall`/`pcall` with a visible
  error instead of taking the app down. A late code failure now clears the
  half-created lobby and returns to the Host page, and the per-frame LAN pump,
  packet receive and host publish are guarded so an error cannot escape the
  game update loop.
- Every platform now uses the installed game/mod versions and mod list as the
  compatibility fingerprint. This avoids the 52 host-only source reads that
  could trigger an early iOS nativefs failure and lets a desktop host accept a
  phone with the identical build.
- iOS hosts skip UDP broadcast (Apple multicast entitlement) and use the TCP
  listener plus the documented host-IP join. Mobile host/join without
  `lan.json` now show a clear LAN message instead of attempting Steam.
- The self-installer preserves an existing `Trinity/lan.json`, replaces old
  mods when the bundled version changes, and ships 0.4.17-dev.
- Added `tools/Build-IosIpa.ps1`, `tools/Pack-IosMods.py` and local-network/file
  sharing keys in `tools/Patch-IosLandscape.py` for the one-command build from
  a user's own Steam copy.

## 0.4.16-dev - LAN co-op for phones

- Add a LAN transport. On one network, a host opens a lobby and everyone joins with the six-character code; the host relays messages between guests. It needs no Steam client, which is what Android and iOS Balatro builds lack.
- Discovery broadcasts the code on the local network and falls back to a clear "no LAN lobby found" instead of hanging.
- It is opt-in through `lan.json` in the mod folder. Steam stays the default, and desktop online co-op is unchanged.
- Mobile install notes in `docs/MOBILE.md`. Device builds are not part of this repository; the mod still needs the game from the player's own Steam copy.
- Fix the LAN socket layout on Apple platforms. Darwin's `sockaddr_in` stores `sin_len` at byte 0 and `sin_family` at byte 1; the previous 16-bit family write made `bind`, `connect` and `sendto` fail on iOS and macOS. A pure byte-layout test now pins both the Darwin and the Windows/Linux form.
- Add a unicast join path for phones: a guest can set `"host"` in `lan.json` and connect straight to the host's TCP port, without UDP broadcast. This is the path that works on iOS 16+, where broadcast requires Apple's restricted multicast entitlement. Local suite: 191 checks.
- Fix the iOS Steamodded startup crash and enable landscape: `main.lua` initializes `CANV_SCALE` before any resize, uses the normal windowed layout for landscape and no longer forces portrait; `Info.plist` allows both landscape orientations; `game.lua` keeps the real window size initialized; and `smods/src/ui.lua` falls back to `CANV_SCALE or 1` and the real window dimensions. `tools/Patch-IosLandscape.py` and `tools/Patch-IosSteamodded.py` reapply and verify the patches after a rebuild from the external builder.
- Add `TRINITY-iOS-selfinstall.ipa`: it embeds Steamodded and Trinity and copies them to `Documents/game/Mods` on first launch, avoiding the common wrapper-folder install mistake. The first launch copies them, shows a restart notice and quits itself; an old unpatched `smods` is replaced, and a failed copy quits instead of launching it. The second launch loads the mods. It also writes `TRINITY-bootstrap.txt` and `TRINITY-loaded.txt` for diagnosis. `tools/Embed-IosMods.py` rebuilds the variant.

## 0.4.15-dev - In-game updater

- Add **Check for updates** to the co-op menu. The mod starts the installed TRINITY Setup headlessly, shows the available version and installs it without opening the installer by hand.
- Use the same browser GitHub login as the installer, only when the current private releases need it. Anonymous access is tried first, so a public repository needs no account and the login path simply stops appearing.
- The helper keeps checksum verification, backups and the atomic replace. It waits for Balatro to close, installs and restarts the game through Steam.
- Windows and macOS helpers implement the same three modes. The in-game buttons and the macOS modes are not exercised yet; the Windows check mode and the Lua bridge are covered locally.

## 0.4.14-dev - Lobby host handover

- Hand the lobby to a connected player from the host menu; the successor keeps the seats and settings and publishes a fresh short code.
- Leaving as host now transfers the lobby instead of closing it for everyone. A silent host is replaced by the connected player with the lowest Steam ID after a short grace window; other guests only follow that elected successor.
- Handover covers lobbies without an active run. The authoritative score ledger stays with the host, so mid-run loss still needs matching checkpoints.
- Local suite: 164 checks, including 11 new election, handover and timeout cases. No in-game or real-client run.

## 0.4.13-dev - macOS Steam connection

- Locate the Steam library alongside Balatro's native Lua module, support the Steam interface versions shipped with different builds, and retry when the session is still initializing.
- Pass Steam's launch context through the macOS launcher and show a diagnostic code if the co-op connection is unavailable.

## 0.4.12-dev - macOS package verification

- Verify the extracted mod using paths relative to its directory on macOS.
- Test the exact release ZIP on macOS before publishing.

## 0.4.11-dev - macOS Setup

- Add native macOS Setup for Intel and Apple Silicon with Steam library discovery, pinned dependencies, backups, private release login and the optional anime card pack.
- Add the macOS Steam library lookup and use Valve's platform-specific matchmaking callback layout.

## 0.4.10-dev - TRINITY jester emblem

- Replace the three-card mark with an original jester mask and a red-and-blue pixel swirl.
- Ship the emblem in the Steamodded mod list, project README and Windows Setup 2.2.1.

## 0.4.9-dev - TRINITY branding and Windows setup

- Reorganize setup into a compact window with the game folder, options and one primary action.
- Enable native per-monitor DPI rendering on Windows. Scale controls and text for high-DPI displays.
- Use an original three-card TRINITY logo in the mod list, the project README and the Windows installer.

## 0.4.8-dev - Optional anime card pack

- Choose whether to install the anime card textures using a Setup checkbox.

## 0.4.7-dev - Memory Poker match history

- Show the local all-time match record against the current opponent.

## 0.4.6-dev - Languages and regular Joker art

- Since the last published download, add Memory Poker for two players and simplify
  the co-op menus with an optional Expert Mode.
- Follow Balatro’s language settings across all 15 languages in the installed game.
- Localize mode explanations, menus, status messages, custom tooltips and skin names.
- Add 24 original regular Joker sprites in native 71 × 95 cells with 1× and 2× atlases.

## 0.4.5-dev - Menu cleanup

- Consolidate lobby sharing, compact Join and show recovery only when a save exists.
- Add a local expert preference for content tests, backups and advanced run options.
- Use native arrows for deck and stake and move mode instructions behind How to Play.
- Keep live-view settings together and show transfer and shared Joker options in context.

## 0.4.4-dev - Memory Poker

- Add the host's Game Mode selector and rules for the active mode.
- Add a two-player Memory Poker duel with a shared 4×4 deal, private picks,
  poker tiebreaks, Best-of settings and a confirmed round transition.
- Add the approved native table, selection markers and five-card result rows.

## 0.4.3-dev - Native co-op scoring flow

- Keep all reserved players in the scoring sequence and defer hand refill until it completes.
- Restore native hand preview and show authoritative round chips and timed team bonuses in the native HUD.
- Replace local card rows during the other seat's playback.
- Add a host setting for separate or shared native shop draws. Separate offers are the default.

## 0.4.2-dev - Steam join and clipboard

- Handle duplicate invites, rejected handshakes and stale invite tokens.
- Paste lobby codes with Ctrl+V and request access from a Steam friend in game.
- Compare source fingerprints independently of Windows line endings.

## 0.4.1-dev - Guaranteed shop supply and all-mode Joker arsenal

- Give the real Trinity solo content test its own persistent team-Joker offer,
  one actual wallet and the same buy/reroll/sell ledger; no simulated teammates.
- Keep the offer in every shop until purchase, independent of normal rerolls and
  ordinary shop/owned Joker slots. Sale never restores the run purchase.
- Enable all24 regular Trinity Jokers in native pools in every cooperative mode,
  including Classic. Owned-Joker rewards and associated chains work across modes.
  Classic without a Trinity Joker keeps its original score-ledger behavior.
- Keep ordinary Solo free of these offers/cards and clear stale content-test flags
  when starting a normal run. Special boss eligibility is unchanged.

- Guard native saves during menu/new-run handoffs and tolerate already-destroyed
  team CardAreas during cleanup, fixing the missing-Blind and nil-cards crashes.

## 0.4.0-dev - Shared co-op Jokers

- Add one shared extra Joker slot, persistent shop offer and exactly one purchase
  per run. Every original seat pays its own equal share; unanimous buy/reroll/sell.
- Add The Handshake: one highest shared native hand, card bonuses without a
  second ordinary Joker chain; bounded evaluation before final Blind settlement.
- Add The Trader: authorized revealed partner previews and three mutually
  confirmed permanent 1:1 card exchanges per Blind for the whole team.
- Add Jokermania: at most one randomly scheduled borrowed scoring-Joker hand per
  player/Blind, later weighted, 25% no activation. Scale borrowed counts by seats.
- Add original pixel artwork, native rare positive editions, bilingual descriptions,
  replay-safe receipts and explicit purchase/transfer resource locks.
- Align the full-size shared card with the normal native Joker row, including
  overflow and observer rows, without shrinking its width or adding a second counter.
  Anchor COOP above the card. Isolate fractional native RNG seeds during extra scoring.
- Match the original white-paper Joker family after auditing all150 native cards.
  Preserve native copy-Joker order and hide the shared row/label during final summary.
- See docs/COOP_JOKERS.md and TEST_REPORT.md for balance and local/native evidence.
  This development release still needs genuine separate-client online acceptance.

## Windows Setup 2.0.0 - 17 November 2026

- Replace the PowerShell/WPF host with a compiled C# Windows application.
- No runtime scripts, shell, PowerShell assembly, Git or SDK prerequisite.
- Visible GitHub login button opens the default browser, copies the device code,
  detects completion and returns to the app; remember login for future updates.
- Keep pinned downloads, safe archives, persistent backups and rollback in C#.
- Native mod remains 0.3.1-dev; no gameplay files changed in this installer release.

## 0.3.1-dev - 17 November 2026

- Fix native vote-widget allocation leak and stop per-frame preview capture.
- Replace timed spotlight with serial native hands, observer presentation events,
  stage acknowledgements and a final co-op summary at 75% native speed.
- Keep waiting cards in hand; retain exact native/authority score semantics.
- Include anime enhancement transparency and menu feedback fixes from main.
- Windows installer/updater: pinned dependency hashes, backups/rollback,
  Steam setup assistance and optional private-repository GitHub browser login.
- Development release: real-client timing, FPS and campaign retest still open.

## 0.3.0-dev — 16 November 2026

- Added native vanilla deck/stake progression for co-op, durable separate account/
  profile unlocks, deck win/discovery unlocks, seeded/Quick exclusion and replay safety.
- Replaced party targets with x2.1/x3.3/x4.6, one shared native preview/Blind basis;
  native stake/Ante/Boss/Plasma effects remain intact. Human balance testing pending.
- Added four optional anime DeckSkins and 12 newly generated pixel court cards,
  normal/high-contrast 1x/2x atlases; numbered cards and Aces retain native fallback.
- Kept clear receipts across shop readiness so delayed clients can finish/win.
- Local suite: 76 PASS; actual native setup: 22 cases; card atlas checks: 104.

- Reorganized Co-op into Host/Join with scoped submenus. Added copy/paste direct
  six-character Steam-directory lobby codes and bounded nonfriend session requests;
  no second-client code join has been verified. Rewrote all 24 bilingual Joker
  tooltips into explicit condition/effect/limit lines. Local suite now 68 PASS.
- Moved the short lobby code directly beside occupancy and removed visible version/
  fingerprint. Verified real Steam directory publication and own-code lookup.
- Fixed native follow-up bonuses expiring inside four-player batches; expiry now
  counts released groups, independently of cancelled readiness generations.
- Reworked spectator readability: large raised backs before play, larger revealed
  faces with tiny remaining backs, party-size scaling, four-second result hold,
  native flip animation and controller-accessible focused view. Restores hand layout.
- Added shared Play Hand readiness with withdrawal before release, atomic personal
  hand reservations, zero-hand exclusion and disconnect-generation invalidation.
- Fixed host self-rejection on disconnect; expanded local suite to 60 and reran
  native 720p layouts and Solo/save guards. Group release is not online-verified.
- Enforced status updates in push CI as well as PR CI for the direct-main workflow.
- Added native teammate previews for up to three other players: live occupancy,
  concealed hand selection/drag/reordering and revealed played cards. Host-relayed
  bounded 10-Hz frames, stale/replay/rejoin handling, hide/show in Team actions.
- Expanded local tests to 51; verified detached native 2/3/4-seat layouts including
  1280x720. Real Steam preview exchange remains unverified. Audited the project plan,
  documented missing extras and enabled the user-requested direct-main workflow.
- Fixed missing project-plan/contribution documents in the native source package.
- Implemented all 16 capped Chains, 24 native co-op Jokers and six native Boss Blinds.
- Added native setup controls, Classic/Trinity/Hardcore/Endless/4-Ante Quick rules,
  explicit party/per-Ante scaling, team HUD/records and Chain glossary.
- Added consent transfers for owned hands, actual money and eligible consumables;
  Sponsor/Lucky Delivery, edition/slot validation and once-only resource mail.
- Added schema-2 native checkpoints, checksum/Unicode atomic replace/backup and
  original-identity recovery lobby; coordinated online restore remains unverified.
- Fixed asynchronous Solo-save protection, stale state on leave, ready-shop mutation,
  target-disable reconciliation, genuine shared Mr. Bones and modifier reservations.
- Added real native solo content test; validated 24 Joker fixtures, six custom and
  28 vanilla Boss first-hand fixtures, ten Joker edge results and save/backup guards.
- Expanded LuaJIT syntax/ledger/content tests to 46. Updated native-only package/docs.
- Online acceptance is last per user instruction; no real second-client test claimed.

## 0.2.0-dev — 15 November 2026

- Replaced retired Practice/RPG architecture with a Steamodded mod in Trinity/.
- Preserved prior work/backups; excluded standalone runtimes from distribution.
- Integrated GPL Steam transport, 4-seat session, native menu, score observation,
  personal hand allowances, host chip ledger and safe completion barrier.
- Installed pinned Lovely/Steamodded and tested original Steam-launched Balatro.
- Fixed startup filesystem API; added source/license and honest development package.
