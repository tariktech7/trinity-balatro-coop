# Sequential native hands and performance, 17 November 2026

The latest user instruction replaces the old timed spotlight: actual player 1,
then actual player 2 (and 3/4), then one shared overview. It expressly supersedes
previous requirements to grant every native hand simultaneously and never wait
for presentation. The existing ready barrier still reserves each hand once.

## Flow

1. All eligible players select privately and ready. The host reserves the group
   atomically using the existing authority code. Only the first stable sorted
   original run seat receives a native play grant. Later players keep their actual
   selected cards in their native hands. Repeated begin packets cannot grant a
   queued seat. The grant is used only after its matching state has arrived.
2. The current owner runs the original Balatro hand once, with the original play
   and Joker areas, actual card effects, and native score expression, at the
   player's own game speed. The recording is replayed by observers at a 0.75
   playback rate; Balatro's game-speed setting is never written.
3. Observers show detached native Card/CardArea objects at those same native play
   and Joker positions. Their real hand remains drawn. The owner streams bounded
   native status text, Chips/Mult, juice, flip, dissolve and shatter events at a
   0.75 playback rate: an effect recorded one second into the hand fires after
   1.33 s for the observer. Balatro's game-speed setting is never written, so
   the observer's animations run at their own speed. No observer evaluates a
   Joker, poker hand or enhancement. Display cards are never
   added to an inventory, deck or playing_cards, and gameplay sort IDs are unchanged.
4. The host accepts the existing native score exactly once, then waits for all
   original viewers to finish that stage. Acknowledgements carry round, group,
   stage index and phase. Missing/disconnected viewers freeze advancement rather
   than silently skip a hand. Reliable event chunks are bounded and retransmitted
   on pending score retries; an incomplete tape cannot complete the stage.
5. The old owner's presentation is removed before the next owner plays. After
   every native hand and its display are complete, a native popup layer shows all
   public played cards/Jokers, each accepted raw contribution and its co-op bonus,
   last Chain and the exact authoritative team total/target. It remains for
   2 seconds, or until all viewers choose Continue. Only afterwards
   may the next hand group or normal end-of-Blind transition proceed.

The renderer never adds chips, calculates a substitute score, changes F.vote or
manufactures per-Joker numeric effects. Show Full/Short/Off and the old running
0/0 spotlight were removed. The native area order and temporary display objects
replace the wide multi-player overlay; the only combined screen is the final one.
A small seat label and queued/scoring sidebar states explain whose turn is active.
Single-player delegates to the existing game unless the explicit QA fixture runs.

## Performance repair

The old vote builder created native Moveable dots and Sprite checks BEFORE its
signature test every frame. Unused nodes never entered a UIBox, so nothing removed
them. It also captured/cleaned the entire local preview every rendering frame.

Vote signatures now probe using plain Lua data. Native widgets are constructed
only after a real structure change and are owned/removed by the sidebar UIBox.
Sidebar structure checks run at most 10 Hz. Presentation cards are allocated once
per actual stage/descriptor change and removed on stage/phase/leave cleanup;
parented proxy areas cannot be drawn a second time by the global CardArea loop.
Snapshots are captured at the existing 10 Hz interval plus the final synchronous
capture (so fast hands still have a frame). No per-frame Card creation or scoring.

## Evidence and bounds

The genuine Steam game executed a normal native hand with Joker: score/counter
75/75; then a Glass card with native destruction: 90/90 and 22 captured events.
The unusual 90 is the actual native pipeline result, not a mod recomputation.
Native rendering fixtures at 1280x720 and 1024x768 cover stage rendering and final
2/3/4-seat grids with five card and eight Joker slots per seat. Summaries fit the
viewport and draw above the real hand. Native shader/edition/Stone behaviour stays
with Card:draw. Old pixel/full-show screenshots are historical, not new evidence.

Over 600 sampled frames per scene, Moveable counts stayed bounded (normal 67->67,
Glass 67->65 after particles expired), mean frame intervals around 3.95-3.97 ms on
this PC. Ten thousand unchanged vote probes create zero native objects. These are
local fixture measurements, not a promised FPS on another PC or a real peer run.

110 regression checks ran in an isolated environment inside the actual Balatro Lua
state. Several external .NET/ctypes LuaJIT harness runs passed their assertions but
faulted at lua_close/GC. They are not clean passes. The native game-hosted suite
completed successfully; this avoids attributing the known embedding-host fault to
a game crash. No independent game runtime or simulated connected peer was used.

Wire limits: 5 played cards, 32 public Jokers, 512 primitive native effects/group
owner, chunks of 32, bounded strings/numbers and allowed display methods only.
Face-down/held identities stay concealed. Unsupported mod-specific callbacks are
not executed remotely; the exact result is still the accepted native result.
Arbitrary mod animation compatibility is not established. A third-party mod that
changes scoring/state is outside the pinned baseline compatibility contract.

## Two-client acceptance still required

Both install the same full build, restart and make a new lobby. Verify that the
same player 1 runs first on both PCs, player 2's actual cards stay in hand, the next
stage waits for completion, native card/Joker effects appear centrally once, and
all contributions/bonuses match the final authority total. Exercise Glass, seals,
retriggering Jokers, 2/3/4 seats, disconnect/rejoin and next-Blind transitions.
Real-client latency, per-effect timing, long campaigns and all special combinations
are still UNVERIFIED. Native fixtures and CI do not establish online acceptance.

The user authorized this source to main and an installer Release. Older co-op
checkpoints remain version-fingerprint bound: preserve them and the old build if
an unfinished run must be resumed; the updater never rewrites those saves.
