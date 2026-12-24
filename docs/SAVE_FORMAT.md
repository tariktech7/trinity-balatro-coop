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

Co-op: `%APPDATA%/Balatro/Trinity/checkpoint.jkr`; previous valid `.jkr.bak`.
Solo content/QA: `%APPDATA%/Balatro/TrinityQA/checkpoint.jkr`.
Native Solo remains `%APPDATA%/Balatro/<profile>/save.jkr`.

Outer envelope: schema=2, packed payload, SHA-256 checksum. Payload: checkpoint
format, Trinity version and mod-list fingerprint (both for diagnosis only), lobby code, native table, run/host/player/lobby
IDs, members, options, host authority (host only) and owner-specific view. Authority
contains accepted action receipts, hand reservations, Chains, pending effects,
offers, mail serials/readiness and team statistics. Applied mail IDs and action
serials are also in the native GAME table so a local reload cannot pay twice.

Local STR_PACK/STR_UNPACK only; no network Lua deserialization. Files limited to
32 MiB. A valid primary is preserved as backup before a validated temporary envelope
replaces it, unless both show the same moment of the run: then the backup stays one
real step behind. Windows uses UTF-8 conversion plus MoveFileExW(REPLACE_EXISTING |
WRITE_THROUGH). A failed checksum or an unknown newer format tries the backup, reports the
reason, and preserves the data.

Mod updates: `P.format` in storage.lua is the only version gate. A normal update
leaves it alone, and new ledger fields must tolerate being absent. Raise it only
when an old layout can no longer be read, and convert that layout in `read_one`.
Cards of a mod that is no longer installed are refused before loading.

Recovery procedure:
1. All players use the same Trinity version and their original account.
2. The original host chooses Resume. The lobby opens with the code of the saved run
   (a new code for saves before 0.5.4) and stays open while a player is missing.
3. Teammates join with the code, an invite, a friend request or Resume. Each game
   sends a short list of its two local copies (run, round, screen, hands, checksum).
   `recovery.lua` picks the closest one that is at the host's place or slightly
   before it. Nobody can join with a copy that is ahead or from another run.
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
