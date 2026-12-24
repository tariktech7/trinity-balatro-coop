# Acceptance matrix — 0.3.0-dev, 16 November 2026

Online checks happen last per user instruction. PASS labels below are scoped to
observed evidence; they do not sign off an unexecuted release gate.

| Requirement | Current evidence | Status |
|---|---|---|
| Genuine Steam game + mod load/native menu | actual process/log/native UI | local PASS |
| Steam networking interfaces | initialized in actual Balatro | interface PASS only |
| Original native scoring unchanged when inactive | 4 actual representative hand fixtures | fixture PASS |
| Native Solo save and handoff deletion protection | actual isolated save + guard canaries | local PASS; full campaign OPEN |
| 2/3/4 personal hands, score ledger, in-flight barrier | included in 46 LuaJIT checks | unit PASS only |
| All 16 capped Chains | legal/illegal/reuse/priority/expiry/cap fixtures | unit PASS; Double Flush in 2 and 4 local processes PASS; Steam UNVERIFIED |
| 20 real SMODS Jokers | 24 native cases + host reward tests + 10 edge hand results | fixture PASS; joint runs OPEN |
| Six genuine SMODS Boss Blinds | six native hand cases and Taxman cost check | fixture PASS; full runs OPEN |
| Every vanilla Boss | 28 actual first-hand cases, scope table | partial fixture PASS; multiplayer OPEN |
| Setup, modes and rules/solo-test UI | actual native menu/solo callback | local UI PASS; full modes OPEN |
| Teammate cards, selection/drag and lobby occupancy | 5 protocol/privacy tests; detached native 2/3/4-seat UI fixtures | local PASS; real network UNVERIFIED |
| Shared Play Hand / withdraw / zero-hand exclusion | 8 ledger/routing/recovery checks; native Solo regression | unit PASS; real group timing UNVERIFIED |
| Larger dynamic backs/faces, focused view, result hold | retained-result test; native hand/play/focus screenshots at 1280x720; width restoration assertion | fixture PASS; human/controller acceptance OPEN |
| Money/hand/card consent, Negative edition | conservation/role/replay fixtures | unit PASS; real transfers UNVERIFIED |
| Shared Boss/tag plan and serialized reroll | four state-machine unit cases | unit PASS; network/native reroll OPEN |
| Atomic checkpoint, checksum, Unicode, backup | actual local save/fault-injection | local PASS |
| Recovery lobby and original matching seats | implemented validation | coordinated clients UNVERIFIED |
| Lobby host handover and silent-host takeover | 11 local election/session/timeout cases | unit PASS; real clients UNVERIFIED |
| Invitation/join with two separate Steam clients | unavailable second account | UNVERIFIED |
| Six-character code / Host-Join menus / clearer Joker text | 6 input/admission/lookup/text checks; native menus, Steam directory publication and own-code lookup | local/service PASS; remote code join UNVERIFIED |
| Three-client eight-Ante run / four-client multi-Blind | not executed | UNVERIFIED |
| Disconnection/rejoin/host-loss/soak and NAT | not executed | UNVERIFIED |
| Balance, controller, broad Solo/mod regression | no full human campaigns | OPEN |
| Vanilla deck/stake setup and scaling hook | 22 actual native starts, 76 local tests including one-time preview/Blind composition | fixture PASS; human/team campaigns OPEN |
| Co-op stake/deck progression | local eligibility, per-deck ladder, replay/shop race, native atomic record/owner/backup checks | local PASS; real shared victory/restart OPEN |
| Anime DeckSkins, numbers/Aces unchanged | 104 native atlas checks, four new generated skins, inspected native menus at 720p | local PASS; other graphics mods OPEN |
| Native source/license-only installable ZIP | packaging allowlist; reproducible hash check | package validation |
| Gates 1–6 fully complete / stable release | not achieved | NOT RELEASED AS STABLE |

## Final real-client checklist

1. Separate legitimate accounts/PCs, identical pinned framework+Trinity; back up saves.
2. Invite/join while games open; test Steam launch-invite separately if supported.
   Reject wrong token/version/mod list and capacity >4; leave/disband cleanly.
3. Two then three/four clients: same run/Blind/target, independent decks and shops.
   Score simultaneously, cross target with several accepted hands, exhaust, clear once.
4. Test each native Boss policy (VANILLA_BOSSES.md), disable Wall/Leaf, Mr. Bones,
   voucher/Boss-Tag rerolls, skips/Double Tags; same canonical Boss and skip Tag.
5. Buy/reroll/use/sell before Ready; block after Ready; unready/rejoin. Open pack
   during others' Ready. Transfer final unused hand/money/card; accept/reject/cancel,
   full/Negative slots, source sale/use attempts, reconnect/replay of accepted mail.
6. Exercise every added Joker/Chain and six new Blinds in actual Trinity runs;
   Blueprint/Brainstorm/negative/debuff/edition/seal/retrigger/Planet combinations.
7. Kill guest process, reconnect same slot; kill host mid-hand/payout; restore matching
   primary/backup checkpoints on original accounts. Corrupt saves must
   preserve data; saves of an older version must load. Verify Solo save/progress before/after leaving and restart.
8. Full Classic/Trinity three-player eight-Antes, 2/4-player soak, Quick Ante-4 win,
   Hardcore no hand gifts, Endless beyond Ante 8, native victory/defeat and statistics.
9. Human balance seeds across 2/3/4 players, early no-Joker viability and varied builds.
   Controller, small resolution and German/English readability; no fake test peers.

Record exact versions, source fingerprint, participants, events, logs and observed
outcomes. A failure is fixed and rerun; it is never replaced by a simulated client.
