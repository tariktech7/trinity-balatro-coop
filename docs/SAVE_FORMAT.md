# Native checkpoints — schema 2

Co-op progression is a separate stable record, described in RUNS_AND_SKINS.md:
`Trinity/progress-<owner-hash>.jkr`, kind `coop_progress_v1`, model schema 1.
Its owner combines transport identity and native profile. It uses the same checksum,
atomic-write and backup envelope but deliberately does not require a source
fingerprint, so future source updates retain unlocks. No checkpoint compatibility
checks have been relaxed. Invalid existing progress is preserved and reported;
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

Outer envelope: schema=2, packed payload, SHA-256 checksum. Payload: exact Trinity
version and version/mod-list compatibility fingerprint, native table, run/host/player/lobby
IDs, members, options, host authority (host only) and owner-specific view. Authority
contains accepted action receipts, hand reservations, Chains, pending effects,
offers, mail serials/readiness and team statistics. Applied mail IDs and action
serials are also in the native GAME table so a local reload cannot pay twice.

Local STR_PACK/STR_UNPACK only; no network Lua deserialization. Files limited to
32 MiB. A valid primary is preserved as backup before a validated temporary envelope
replaces it. Windows uses UTF-8 conversion plus MoveFileExW(REPLACE_EXISTING |
WRITE_THROUGH). Failed checksum/version/fingerprint tries the backup, reports the
reason, and preserves incompatible data. No silent migration to different code.

Recovery procedure (implemented; coordinated real-client test UNVERIFIED):
1. Use the same Trinity/framework versions and each original Steam account.
2. Original host: Co-op → Recover saved Co-op lobby (or previous checkpoint).
3. Every original guest loads its own corresponding local checkpoint. Join must
   match run, Blind, total and every seat's last action/played/remaining hands.
4. Recovered guests Ready, host starts. Each original native table resumes locally.
5. If states differ, use a matching previous backup on all affected clients. Do not
   edit totals or import another player's native save to bypass validation.

Transient loss blocks new hands/shared transitions; existing accepted scores can
resolve. A still-running guest may reconnect to its preserved slot. Full process
loss uses the explicit recovery lobby. Original host identity is required for these
checkpoints; a lobby without an active run can hand over its host separately, but a
live ledger is never migrated. Independent native autosaves do not form a distributed
commit journal, so arbitrary mismatched checkpoints cannot be merged. Host-loss
mid-payout and real coordinated recovery remain final online acceptance cases.

Executed locally in actual Balatro: original isolated-profile Solo save dispatch,
real native save-table validation, Unicode filename, checksum corruption → previous
valid backup, and separate remove_save guards for Co-op start and solo-test start
with the QA guard explicitly disabled. These are local checks, not multiplayer proof.
