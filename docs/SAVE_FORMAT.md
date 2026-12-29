# Native checkpoints — schema 2

Co-op progression is a separate stable record, described in RUNS_AND_SKINS.md:
`Trinity/progress-<owner-hash>.jkr`, kind `coop_progress_v1`, model schema 1.
Its owner combines transport identity and native profile. It uses the same checksum,
atomic-write and backup envelope but deliberately does not require a source
fingerprint, so future source updates retain unlocks. Invalid existing progress is preserved and reported;
failed writes remain dirty and retry. QA uses only TrinityQA records.

Balatro's original save_run serializer supplies the complete native table: game,
card areas/cards, Joker ability/edition state, hand levels, RNG, wallet, shops,
current hands/discards, native state and save version. Trinity intercepts its
pending Solo-file dispatch only during Co-op/test and stores it separately.
remove_save and profile/settings saving are guarded during both active play and
the asynchronous start handoff. Normal Solo uses the original functions unchanged.

## One co-op run per group

Each account keeps a file under the Balatro save directory at
`Trinity/run-<account>-<group>.jkr` and its own `.jkr.bak`. The account part
is the first 24 hex digits of SHA-256 of the local transport ID. For the group,
prefix each ID (including your own) with its byte length and a colon. Sort the
resulting strings, concatenate them and use the full SHA-256 hex digest.
Changing seats or hosting the next run does not create another group. Changing
the local account does. An incomplete lobby that disagrees with the run's
player list cannot replace a smaller group's file.

The first safe checkpoint of a new run replaces only that group's primary.
Winning, losing or leaving a run does not delete the last checkpoint. The
existing save guards still apply. Groups never expire.

Continue lists the current account's groups by save time, newest first. Four
rows are visible. Scroll with the mouse wheel, by dragging the list or its bar,
or with the arrow buttons. The list
caches small summaries in memory by file size and modification time. The
first listing after launch rebuilds them from the files. A write invalidates
the affected summaries even if the timestamps match. Loading always reopens
the file and checks the account, group, run and checksum.

### Upgrading from a single checkpoint

The old `Trinity/checkpoint.jkr` and `.jkr.bak` are read in place. If they
belong to different groups, each group keeps its own entry. A grouped file
takes precedence over its legacy copy. The first grouped save uses the
matching legacy pair for backup rotation. Both originals stay on disk.
An unreadable primary is marked on its row. Use **Previous save** on that
row if a verified backup survives. A damaged file cannot hide other groups.

Native Solo still uses `<profile>/save.jkr`. Solo content tests and standalone
QA keep `TrinityQA/checkpoint.jkr`. The isolated multiplayer suite exercises
grouped files in `TrinityQA`. Progress and Memory Poker use separate records.

## Validation and replacement

Outer envelope: schema=2, packed payload, SHA-256 checksum. Payload: checkpoint
format, optional `saved_at` (Unix seconds, falling back to file modification time),
Trinity version and mod-list fingerprint (both for diagnosis only), lobby code,
native table, run/host/player/lobby
IDs, members, options, host authority (host only) and owner-specific view. Authority
contains accepted action receipts, hand reservations, Chains, pending effects,
offers, mail serials/readiness and team statistics. Applied mail IDs and action
serials are also in the native GAME table so a local reload cannot pay twice.

Local STR_PACK/STR_UNPACK only; no network Lua deserialization. Files limited to
32 MiB. Repeated saves at the same position keep the last distinct position
as backup. A new run can leave the prior run in the physical backup. While the
primary is readable, only copies of its run are offered for recovery.

Each grouped write stages the new primary and any replacement backup in
temporary files and verifies their checksums before publishing either one.
The primary is replaced first. A failed primary replacement leaves both old
positions intact. Each rename is atomic. If the second rename fails, the new
primary is usable and the backup may be older than one step. Windows uses
UTF-8 conversion and MoveFileExW with REPLACE_EXISTING and WRITE_THROUGH.

Mod updates: `P.format` in storage.lua is the only version gate. A normal update
leaves it alone, and new ledger fields must tolerate being absent. Raise it only
when an old layout can no longer be read, and convert that layout in `read_one`.
Cards of a mod that is no longer installed are refused before loading.

## Recovery procedure

1. All players use the same Trinity version and their original account.
2. The original host selects the group on **Continue**. The lobby uses the
   saved code (a new code for saves before 0.5.4) and stays open while a player
   is missing.
3. Teammates join by code, invite, friend request or **Continue**. The host
   asks an original player for one run and its two to four player IDs.
   The guest derives the path locally and offers at most two positions with
   checksums. No save catalogue or native table travels over the network.
   Choosing a row pins the run. Choosing **Previous save** also pins the copy.
   The host picks the closest position at or slightly before its own.
4. Joining counts as Ready. The host starts; every game loads its own native table.
   The host's total and remaining hands apply. A seat that saved earlier repeats the
   team's shop exit and Blind decision by itself.

A player who restarts while the run is still going joins the same way and is let in
immediately: an unfinished hand is returned, open transfers are declined. A game that
stayed open while the host restarted keeps waiting, offers its copies and reloads on
start. Only the original host can resume; the ledger is never moved to another player.
Rewards that were already credited but came after a player's older copy are not
credited again.

Executed locally in actual Balatro: original isolated-profile Solo save dispatch,
real native save-table validation, Unicode filename, checksum corruption → previous
valid backup, and separate remove_save guards for Co-op start and solo-test start
with the QA guard explicitly disabled. These are local checks, not multiplayer proof.
