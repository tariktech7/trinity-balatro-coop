# Native hand show and consensus feedback

Implementation issue #14. These are presentation features, not new game rules.

## Decisions that resolve the conflicting brief

All clients use the same sorted original run seats: player 1, player 2, player 3,
player 4. Colours stay red, green, blue and yellow, including after reconnect.
The local player is not moved to a different position on each client.

A native personal hand result is not the team total. The accepted raw result is
copied into a bounded, read-only hand-group snapshot. Individual stages animate
accepted raw contributions; the final stage targets the exact authority total,
including co-op bonuses. Missing/unaccepted contributions never get guessed.
Chips and Mult are observed at the existing native score hook, not multiplied
or reevaluated by the mod. Display formatting remains native Balatro formatting.
No displayed number is ever written to the ledger. A reconciliation logs a boolean
once per group, without account names, IDs, tokens or raw run identifiers.

The host barrier remains the only gameplay gate. The show starts when public played
cards for the first seat exist. It runs while the barrier is active and ends when
the host releases it. Consequently a fast hand may truncate the storyboard; fixed
multi-second playback cannot be guaranteed without changing the gameplay contract.
Full/short/off are local cosmetic preferences in native settings/Team actions.
Skip affects only the current presentation group. It never sends a score or vote.

## Code map

- `gameplay.lua:22`, `T.capture_score`, and `lovely.toml`: observe existing final raw
  score, Chips and Mult. The original native scoring expression runs once.
- `authority.lua:96`, `A.release_hands`, `A.score`, `A.view`: bounded visual snapshot
  of accepted contributions. Existing hand allocation, arithmetic and settlement
  remain in their existing paths. Renderers receive copies of the snapshot.
- `preview.lua:10`: validate at most 32 public Joker keys/editions/debuff flags, plus
  the current hand-group number. A held old result cannot leak into another group.
- `visual.lua:25`: read-only sequence and consensus models, finite-value checks,
  stable seats, exact endpoint and stale round/group rejection.
- `preview_ui.lua:140`: existing native UIBox/Sprite canvas renders centered single
  seats and the combined view. Local native sprites are reused with transforms
  restored after drawing; original areas are suppressed only during show drawing.
  Remote editions/debuff overlays use native shaders. Unknown Jokers use neutral
  card backs. No gameplay Card objects are created by rendering.
- `authority.lua`, `session.lua`: project current votes and transfer replies to
  numeric seats. `flow.lua` / `F.vote` is unchanged. Existing routing still uses
  Steam identities internally; new presentation fields contain no account IDs.
- `ui.lua`, both localization files: native controls and matched German/English
  keys. Detailed statistics remain in Team actions.

The spotlight/juice is cosmetic, not a claim that every shown Joker triggered.
The native hand result includes the original game's effects. The mod does not
invent a per-Joker numeric effect breakdown. Hidden/unavailable Joker identities
remain concealed, and unknown centers are not replaced with a guessed Joker.

## Consensus indicators

The sidebar integrates one compact fixed-colour row and a count. Filled circles
represent existing choices, hollow circles represent missing choices. Mixed Blind
actions say Disagree/Uneinig and show no check. A native check icon appears only
when all required choices agree. Boss Skip remains rejected by the existing rules.
Shop ready, hand ready/scoring/completed contributions and transfer offers/replies
use the same seat colours. Transfer decline is distinct from acceptance. Native
phase/key/signature changes drop old votes; new rounds clear transfer feedback.

## Validation and limits

100 local checks include stable order, no double arithmetic, exact authority
endpoint, native raw-score identity, invalid Joker/visual payloads, skipped/off/
short shows, stale groups, disagreement, Boss Skip rejection, consent-preserving
transfer projection, disconnect and phase changes. A .NET-hosted LuaJIT process
still occasionally produced AccessViolations despite interpreted fixture execution;
complete reruns passed. This remains a test-host reliability limitation.

Native opt-in `visual_suite` first plays a real Solo hand and compares its score
observer with the real chip-counter delta and the accepted ledger result. It then
runs detached native rendering cases for 2/3/4 seats, unknown/foil/debuffed Jokers,
every show stage, skip/off/short/barrier completion and vote states. These are UI
fixtures with zero session members; they are not connected multiplayer peers.
JSON round trips, UI/card bounds, no extra Card IDs and exact final displayed
values are asserted. Evidence stays under local/, outside source and packages.
Executed: 31 cases at 1280x720 and 31 at 1024x768. The original native hand scored
16; actual counter delta, accepted raw receipt and isolated authority total were
also exactly 16 (native Chips 16, Mult 1). These identity checks do not assert that
a multi-player team total must equal one player's hand result.

Acceptance status:

- Implemented/local verified: raw-score identity, exact team endpoint, no display
  writes/double additions, fixed seats, concealed/unknown Joker fallback, native
  editions/debuffs, skip/short/off and barrier cancellation, vote disagreement,
  phase reset, transfer consent, bilingual keys, both requested viewport bounds.
- Remaining real-client proof: matching remote timing/order, actual remote Joker
  presentation, full group scoring, consensus display during real disconnect and
  reconnect. Per-Joker numeric effect decomposition is intentionally not invented.

## Two-client retest

1. Both close Balatro, replace the full Trinity folder with the same build, and
   start through Steam. Different source is intentionally rejected by fingerprint.
2. Create a new lobby and join by code/invitation. Set show Full on both clients.
3. Before a Small/Big Blind, host votes Skip and guest Select. Both must see the
   same red/green seat mapping, two different labels, no check and no transition.
   Guest changes to Skip: show the shared check and existing native transition.
   Boss Skip must remain unavailable/rejected.
4. Select a Blind, select native hands, and ready one player at a time. Observe
   1/2 then shared readiness. During resolution, compare the same fixed seat order,
   public cards/Jokers and native Chips/Mult. Do not expect a full long show if
   native scoring has already finished; input must resume at the original gate.
5. Compare final team totals on both clients. Bonuses reconcile to the authority;
   the log may say `Visual score reconciliation needed=true` once. No per-stage
   animation may add another hand or duplicate a payout.
6. Try Short, Off and Skip. They must not affect cards, money, remaining hands,
   readiness, release or scoring. Unknown/hidden Jokers must show safe backs.
7. In the shop ready only one player, then both. Offer a transfer, first decline,
   then accept a fresh offer. Check the same seat colours and distinct reply,
   with resource changes only after the existing acceptance path.
8. Disconnect/rejoin using the supported checkpoint path; after a new native
   phase/Blind there must be no old votes or held cards from the previous group.

Real-client timing, simultaneous remote animation and reconnect presentation need
this retest. Neither native fixtures nor successful CI prove online acceptance.
