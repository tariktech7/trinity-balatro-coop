# TRINITY â€” BALATRO CO-OP MOD: FINAL CODEX IMPLEMENTATION BRIEF

**Latest user amendment, 17 November 2026:** The old timed visual overlay caused
FPS loss and did not match the request. Reserve the ready group once, then actually
play each original run seat's native hand in sequence. Observers display native
public cards/Jokers and captured presentation events, never recompute a hand.
Later seats retain their cards in hand until their native grant. Finish with all
public played cards, accepted scores and co-op bonuses, with 25% slower native
speed. Viewer acknowledgement intentionally gates the next seat and summary exit.
This supersedes simultaneous group release and no-presentation-delay requirements.
Also provide a Windows installer/updater under Releases, public/no-auth ready and
private GitHub browser login from a visible login button. Latest user correction:
use a genuinely compiled Windows app with no PowerShell host/scripts at runtime;
open the default browser, detect login completion and return to the app. This
supersedes the earlier triple-Settings-click requirement. Latest authorization:
review/test all work, then push directly to main; no parallel work is occurring.

**Version 3.0 | 15 November 2026 | Hard reset of previous incorrect game design**

**Latest user amendment, 16 November 2026 (runs/skins):** Support all vanilla decks
and eight cumulative stakes with per-deck co-op progression. Read existing Solo
unlocks, keep newly earned co-op progress separate, award only a confirmed Boss
clear from Ante 8 on an unseeded/non-Quick run and preserve receipts across shop
readiness. Replace the old illustrative 2.8/4.8/7.0 coefficients with seat-linear
2.1/3.3/4.6 (5% additional workload per extra seat); native stake/Ante/Deck/Boss
rules remain in force. This supersedes the old scaling table below. Human balance
acceptance is still required. Add optional native anime DeckSkins for Hearts/Dragon
Ball, Spades/One Piece, Diamonds/Naruto and Clubs/Blue Lock; only J/Q/K change art,
numbers and Aces retain native fallback. Newly generated artwork may ship; original
game pixels may not. Final user decision: keep Steam required, no custom relay.

**User amendment, 16 November 2026:** Co-op hands now use a shared ready barrier.
Each player selects privately and presses Play Hand; every player who entered the
Blind and still has a personal hand must be ready before the host reserves and
releases that group together. Players with zero hands do not block it. Readiness
can be withdrawn before release, without spending a hand; a released group must
finish its accepted native scoring before the next group can release. Solo remains
immediate. This supersedes earlier descriptions of immediate independent HAND_BEGIN.
Pending co-op effects expire after three released hand groups, not three individual
commits; otherwise a four-player group's later results could erase a native bonus
before the next eligible hand. Readiness/disconnect resets do not advance that clock.
The teammate view must prioritize larger backs and raised selection before release,
then larger revealed played cards with smaller remaining backs. Adapt to 2/3/4 seats
and offer a focused single-player view. Real network timing still requires acceptance.
The Co-op root now offers only Host and Join. Settings, invitations, recovery and
content tests belong in scoped submenus. Add copy/paste direct lobby codes that
permit nonfriend admission with the same private-token/version/capacity checks;
Steam remains required. Rewrite all 24 Joker tooltips with clear trigger, effect,
recipient and limit, without changing their mechanics.
The final code is six characters, visible next to occupancy instead of version/hash.
It resolves through a searchable invisible Steam matchmaking entry; this discovery
entry is not a private friends-only/password boundary. No external custom server.

> **READ THIS FIRST.** This document REPLACES all earlier Trinity specifications wherever they conflict. The previous design drifted into a standalone RPG. That was wrong. **TRINITY MUST BE A MOD THAT RUNS *INSIDE THE ACTUAL PURCHASED BALATRO GAME*, NOT A STANDALONE GAME, CLONE, WEB PAGE, SIMULATOR, REIMPLEMENTATION, SEPARATE EXE, OR NEW ENGINE.** The user starts Balatro through Steam, selects Co-op from Balatro's own menus, invites two or three friends, and all play a single genuine Balatro run. The project is complete only when a real, installable mod is built and functional in the actual game.

## 0. EXECUTION CONTRACT â€” ACT, DO NOT JUST DESCRIBE

You are Codex with access to a software project. Your assignment is to **inspect the existing repository, correct its direction, implement the gameplay inside Balatro, and produce a tested distributable mod**. You are not writing another proposal. Existing Trinity work that is implemented as a standalone application must be treated as a technical mistake, not a product requirement. Reuse only genuinely useful logic, data, tests, or art; remove/exclude independent game runtimes from the shipping mod. Preserve unrelated user files and git history; create a safe branch before destructive refactors.

**Absolute prohibitions:**
- NO separate game, separate renderer, independent LÃ–VE game, standalone Lua program pretending to be Balatro, browser client, Electron app, Unity/Godot project, mock Balatro UI, HTML game, or independent poker-scoring engine.
- NO fictional enemies with attack bars, RPG combat, enemy health pools, player health/lives, armor, phases, attacks, special moves, damage numbers, mana, resurrection, class roles, or boss AI. **"Boss" means a Balatro Boss Blind; "health" means only the required *chip threshold* shown by the normal Blind UI.** Do not label it HP.
- NO replacement of Balatro's actual card scoring with a simplified poker formula. Use the existing game's real scoring functions, triggers, Joker order, card enhancements, editions, seals, and progression.
- NO full replacement of Balatro's main menu, card UI, shop, music, textures or animation system.
- NO blank buttons, placeholder packs, nonfunctional menus, fake Steam invites, simulated multiplayer, fake tests, TODO-only features, or claimed completion without in-game evidence.
- NO redistributing Balatro's proprietary game files, music, sprites, fonts, executable or other original assets. **Reference the player's installed assets at runtime** through the actual game, and use properly licensed/original assets only when adding new content.
- NO unverified Steamworks SDK methods or fabricated Steam callbacks. Inspect the actual bindings or existing working implementation first.

**Definition of done:** The finished deliverable is a Steamodded/Lovely-compatible Balatro mod folder with actual gameplay code, manifest, installable ZIP, documented dependencies, native in-game Co-op menu, functional real Steam friend invite/join, 2â€“4 person shared Balatro run, synchronized real scoring/shop/Blind progression, complete core modes and advertised playable content, end-to-end tests, and clear installation instructions. If actual multiplayer testing is impossible in the current environment, mark it UNVERIFIED, do not claim it is finished, and provide the usable code plus precise blockers and test steps.

## 1. PRIORITY 1: START WITH THE REAL BALATRO SOURCE AND MOD INFRASTRUCTURE

Inspect the existing repository and the locally installed Balatro instance before changing code.

Use the actual Balatro/Steamodded/Lovely extension points. Check version compatibility instead of assuming current interfaces.

Evaluate these maintained/known projects by reading their current source and licenses:

- Steamodded: https://github.com/Steamodded/smods
- Lovely Injector: https://github.com/ethangreen-dev/lovely-injector
- **Dallowin Balatro Co-op**: https://github.com/Dallowin/balatro-coop
- Balatro Multiplayer API (MPAPI): https://github.com/Balatro-Multiplayer/BalatroMultiplayerAPI
- MPAPI's gamemodes and server, if evaluating that route.

**Strong first preference:** Investigate extending/forking the existing **Dallowin/balatro-coop** working *in-game* Steam-enabled Balatro mod, because it already advertises one run, combined Blind scores, Steam friend invitations, simultaneous play, co-op cards, and a real Balatro UI. Inspect whether its architecture can reliably scale from 2 to **3 and 4** people. It is GPL-3.0; obey applicable source and attribution obligations if reused. Never just copy code without compliance.

**Alternative:** If extending it would be less reliable, use Steamodded/Lovely plus a verified multiplayer integration (including MPAPI where appropriate). MPAPI uses a Nakama server: Steam account login does not mean Steam peer-to-peer. Choose a single real transport and disclose server dependencies. Do not require users to run a private server or port-forward unless explicitly documented and unavoidable; Steam invite/join is a priority acceptance criterion.

Create an architecture decision record with:
1. Exact inspected game/mod/framework versions and file paths.
2. Existing install/game state detection.
3. Actual native scoring and Blind hooks used.
4. Source of Steam invite and network transport code.
5. Real versus missing 3â€“4 player support.
6. Licensing, dependency and compatibility constraints.
7. A small **real two-client proof-of-connection** before building extras.

**NO additional game runtime is allowed even if it appears easier to code.**

## 2. NON-NEGOTIABLE VANILLA BALATRO GAMEPLAY

Preserve the original gameplay experience:

- Normal Balatro title screen and audio, with one unobtrusive **Co-op** entry.
- Original playing cards, suits, poker hands and poker-hand levels.
- Original Deck selection, Antes, Small Blind, Big Blind and Boss Blind.
- Original Chips Ã— Mult scoring; individual Jokers resolve with original order and logic.
- Original money, interest, reward screen, shops, rerolls, Tarot/Planet/Spectral packs, card enhancements, editions, seals, tags, vouchers and stakes.
- Original end-of-Blind animations, scoring feedback, Blind-select presentation and win/lose flow, adapted only to the collective result.
- Original 8-Ante win condition for Standard Co-op; optional Endless uses Balatro's continuing Ante structure.
- Original Balatro save data, settings and Solo mode must remain unaffected by the mod.

Use the normal Balatro HUD and card/shop widgets. Add only compact and stylistically matching overlays, labels, icons and screens for multiplayer status.

Do not create a separate top-down arena, RPG health UI or second board. The primary central playing area must remain the user's ordinary Balatro hand. Teammates are shown as small status panels with hand-count, last scored hand, contribution and active shared bonuses; their exact hand cards are not required to be visible.

**Terminology:** The Boss Blind has a **required chip total**, not HP. A scored hand contributes **chips**, not attack damage. Do not call a normal poker hand an "attack."

## 3. THE PLAY EXPERIENCE: ONE RUN, 2â€“4 INDEPENDENT HANDS, ONE BLIND TARGET

Three-player Discord is the default design target; support two and four properly.

Every player:
- Has a distinct real Balatro deck, hand, draw/discard zones, Jokers, consumables, hand levels, card enhancements, money and shop state.
- Uses normal Balatro UI to select and score cards and use Discards.
- Can inspect, sort Jokers, use consumables, and make scoring decisions without a teammate controlling their actions.
- Can act independently while other friends are sorting cards; **there are no mandatory synchronized hand-selection phases or live timers.**

Every lobby/run shares:
- Same run seed, Ante number, current selected Blind, required chip target and overall Blind progress.
- **One cumulative team chip total** (sum of all ACCEPTED and FULLY RESOLVED individual hand scoring + explicit bounded co-op bonuses).
- A common result: pass Blind together when chip threshold is met; fail together when available team hands are exhausted.
- A synchronized Blind-selection/skip outcome and transition to next stage.
- Optional team bonuses and selected co-op-mode settings.

**Illustrative example:** The Big Blind requires 24,000 chips. Player A's actual Balatro hand scores 4,100, B's scores 8,300, C's scores 12,400. Display `24,800 / 24,000 chips â€” BLIND CLEARED`. This is exactly the normal score target concept expanded to a team. No enemy life bar is created.

### Shared hand economy: preserve Balatro's identity and fairness

Default Standard rules: every player starts each Blind with their regular vanilla hand allowance (normally four, subject to actual deck, boss, voucher and other effects). These form a *team total* displayed on the HUD, but **charges are owned/reserved per player at first**. Each player can play their normal Balatro number of hands. A quick `Give unused hand` button can transfer one unused charge to another player (explicit sender action; no duplicate hands created). Optional alternate rule `Flexible Shared Hands`: after everyone has played at least one hand or willingly unlocked their allocation, remaining charges may be freely used, with a protected final charge per player until released. **Do not let the fastest player consume everyone's turns without consent.**

Discards stay per-player under normal vanilla rules. Hand-size changes, Needle restrictions, vouchers, jokers and negative effects must apply through the original game state, not a fake separate hand budget.

The team wins immediately *after safe resolution of already-accepted in-flight hands* once the required chips are reached. Remaining unaccepted hand submissions are canceled without resource loss. Never award Blind rewards twice or leave a player stranded in their own Blind while teammates advanced.

The team loses when the chip target is not met and no legal scoring hands remain across the active players. Present a Balatro-style defeat screen and regular **New Run / Main Menu** actions. There are **NO TEAM LIVES, NO RESURRECTIONS and NO automatic second chances** in Standard Co-op unless a genuine vanilla-compatible explicit voucher/joker effect adds a hand.

## 4. EXACT SCORING SEMANTICS: DO NOT REWRITE BALATRO

Treat original Balatro scoring as authoritative for **what a given player's played hand scores**. Do not calculate `chips * mult` manually from cards in a new engine. Vanilla scoring can contain retriggers, hand-level effects, card changes, held-in-hand effects, variable XMult, custom Joker hooks and very large numbers.

Implementation principle:
1. Player selects and plays cards using real Balatro functions.
2. Game executes the complete normal scoring pipeline locally/in the verified authoritative replicated context.
3. Capture the *fully resolved final hand score* exactly once at the correct hook.
4. Submit event with player ID, run ID, Blind ID, turn/action ID, authoritative proof/state fingerprint, resolved score and any allowed co-op bonus metadata.
5. Host/session authority checks legality, replay/order and deduplication as supported by the chosen framework, then commits score to common Blind total.
6. Broadcast canonical team score and UI state.
7. Finish Blind once, at safe event barrier.

**Important Balatro constraint:** Balatro uses global mutable state such as `G.GAME`. Do not assume one host LÃ–VE process can safely run three independent simultaneous global `G.GAME` contexts. Inspect how the existing real Balatro co-op implementation isolates/synchronizes players. If a host cannot independently recompute remote players' Joker calculations without invasive rewrites, use the proven in-game deterministic action/state-replication strategy and host verification/consistency checks; do not invent a second scoring engine. Be explicit about trust and validation limitations.

Include support for huge scores and the numeric representation provided by the installed game/mod environment. Preserve formatting and serialization of large scores; reject NaN/inf and numeric corruption.

**Idempotence:** Reordered, retried or duplicate network packets must never score a hand twice. Effects that change cards or Jokers while scoring must complete before canonical score commit.

## 5. VANILLA BOSS BLINDS: REAL SPECIAL RULES, NOT ENEMY ATTACKS

Keep existing Balatro Boss Blinds with their original identities, artwork and effects. Scale their required chip threshold for team size and chosen difficulty; do not implement HP, armor, attacking bosses, monster portraits or phase transitions.

For each vanilla Blind, create a tested multiplayer behavior table. Default policy: the Blind's native per-player restrictions apply to each player's normal game state; group-wide conditions are explicit and not silently invented.

Required examples, to be verified against the real version:
- **The Needle:** each player's allowed hands follow a consistent multiplayer adaptation (initial suggestion: one hand *per player*, not one hand for the entire lobby); UI displays this clearly.
- **The Water:** each affected player's Discards become zero for that Blind under the native effect.
- **The Wall / Violet Vessel:** increased shared chip target, never an HP bar.
- **The Flint:** native base Chips/Mult penalty in each player's scoring context, not a global double-penalty after results are added.
- **The Eye / The Mouth:** decide and document whether restrictions apply per player (default) or globally; never count teammates' hand categories as repeats without an explicit rule.
- **The Tooth / The Ox:** charges and money loss apply to the responsible player's wallet, not randomly to the entire lobby.
- **The Arm:** original played poker-hand level adjustment applies only to the relevant player using the original hook.
- **The Hook, The Fish, The House, The Serpent, The Manacle, The Mark, The Pillar, The Goad, The Club, The Head, The Window, The Plant:** preserve native effect scope and update for each player's independent hand/deck where needed.
- **Verdant Leaf:** team-wide debuff may be removed by the first qualifying Joker sale by an active player if that is the documented multiplayer adaptation; verify no double triggers.
- **Amber Acorn / Crimson Heart / Cerulean Bell:** preserve finisher-Blind behavior, per-player Joker/card ownership, and correct synchronization.

For any boss with an effect inherently incompatible with a shared target, make a minimal Balatro-style adaptation and state it in the in-game rules glossary. Never silently disable a vanilla Boss Blind or replace it with a generic RPG enemy.

Optional Trinity-exclusive **Boss Blinds** must be implemented as genuine Balatro Blind objects with native-style names, one visual Blind icon, a chip threshold and concise rule text. They may modify poker-hand types, Joker debuffing, discards, shop economics, or cross-player scoring, but **never use attacks, enemy HP or additional combat systems.**

## 6. SCALING AND ACTUAL DIFFICULTY

The user wants difficult shared runs, not an automatic easy win because three players have many Jokers and hands.

Start with a transparent, configurable formula for the team-required chips:

`required_team_chips = vanilla_blind_target Ã— party_scaling(N, ante, stake, mode) Ã— boss_modifier`

Use the vanilla target as computed by Balatro, **including its existing Ante, stake and native Boss Blind scaling**; never accidentally apply stake/Wall multipliers twice. The proposed calibration seed for Standard (NOT an untested final truth):
- 2 players: 2.8Ã— vanilla requirement.
- 3 players: 4.8Ã— vanilla requirement.
- 4 players: 7.0Ã— vanilla requirement.

Rationale: the team combines multiple card/joker economies and additional hands. These values need real testing against early/mid/late antes and unusual builds; read actual `blind.chips`/native target correctly rather than hardcoding displayed numbers. Keep per-Ante tunable coefficients in a config table; avoid linear assumptions on late-Ante exponential scores.

Game should feel dangerous for a team of three, but a first-run failure must be attributable to missed chips, bad shop choices, counterable Boss restrictions or genuinely unlucky RNG â€” not an unbeatable target. Real winning strategies should use a variety of builds: High Card, Pair, Flush, Straight, Full House, Four of a Kind, Stone/Steel cards, retrigger setups, economy and consumables.

Optional team contribution bonus (small enough not to override Balatro): if all active players have scored at least one hand in the current Blind, award `+10%` of the next scored hand as **separately labeled Co-op Chips**, once per Blind. Cap this at 10% of the remaining required chip total at time of trigger. Preserve and separately display raw Balatro scoring. This rewards cooperation without making everyone play a scripted role.

Never forcibly cap individual raw Balatro Joker scores: massively overpowered builds are part of Balatro's identity. Instead balance the shared requirement, available hands, card economy, stakes and bosses. Do not implement arbitrary class-based damage quotas.

## 7. CO-OP SYSTEM: MINIMAL, POWERFUL AND BALATRO-NATIVE

The primary purpose of playing together must be more than adding independent scores. Add **Balatro-style cooperative synergies** triggered by ordinary played poker hands, Joker effects, or between-Blind decisions.

### 7A. Two distinct rule presets

**CLASSIC CO-OP (default, closest to vanilla):**
- Original content (original decks, Jokers, Boss Blinds and shops).
- Separate personal card/deck/Joker/shop states.
- Shared target and shared outcome.
- Vanilla reward pacing and calibrated target.
- Small built-in collaboration bonus and consensual hand gifting.
- No custom currency, battle bars, or new boss systems.

**TRINITY CO-OP (expanded, opt-in):**
- Everything in Classic, plus original Balatro-style co-op Jokers, a capped team Chain mechanic, team tags/vouchers and optional Trinity Boss Blinds.
- Keep extra systems compact and discoverable; never overwhelm normal Balatro card play.
- This should be the more replayable primary mode after the base is proved stable.

### 7B. Resonance / Team Chains â€” strictly after vanilla hand scoring

Track only the last three committed poker-hand categories plus their player IDs. A Chain requires at least two distinct players. A given hand-scoring event may complete **at most one** Chain and cannot be consumed by several simultaneous Chain rewards. Make deterministic selection and cap triggering per Blind. A Chain never changes the already-scored hand's raw vanilla value retroactively.

Chains give a small bonus to the next player's normal score, a consumable economy benefit, a discard, or a reroll; only when allowed by the stated cap. Example full initial catalogue (use exact effects, icons, text and tests):

1. Pair + Pair (different players) â€” **Twin Pair**: next different player's scored hand earns +10% Co-op Chips; once per Blind.
2. Pair + Three of a Kind â€” **Build Up**: each contributor gets +$1 after clearing the Blind; once per Blind.
3. Pair + Four of a Kind â€” **Big Brother**: next different player's hand earns +15% Co-op Chips, once per Blind.
4. Two Pair + Two Pair â€” **Double Up**: restore one eligible personal Discard to the second contributor, once per Blind.
5. Two Pair + Full House â€” **House Edge**: next different player's hand gets +40 base Chips before normal scoring only if implemented with a safe native modifier; otherwise grant an equivalent separately labeled fixed +40 Co-op Chips after scoring.
6. Three of a Kind + Three of a Kind â€” **Threefold**: +12% Co-op Chips on next different player's hand, once per Blind.
7. Three of a Kind + Four of a Kind â€” **Heavy Hit**: +20% Co-op Chips on next different player's hand, once per Blind.
8. Straight + Straight â€” **Sequence**: +1 personal Discard to second contributor, once per Blind.
9. Straight + Full House â€” **Cross Pattern**: +$2 to team-distributed reward (each contributor $1), once per Blind.
10. Straight + Flush â€” **Cross Suit**: next different player's hand gets +15% Co-op Chips, once per Blind.
11. Flush + Flush â€” **Double Flush**: next different player's hand gets +15% Co-op Chips, once per Blind.
12. Flush + Full House â€” **Full Tide**: grant contributors a free personal shop reroll credit after clearing, once per Ante.
13. Full House + Full House â€” **House Party**: grant a one-use +1 personal Discard to the second contributor, once per Blind.
14. Four of a Kind + Four of a Kind â€” **Fourfold**: +25% Co-op Chips on next different player's hand, once per Blind.
15. Straight Flush + Flush â€” **Royal Link**: next different player's hand earns +25% Co-op Chips, once per Blind.
16. Three DIFFERENT poker-hand types from three DIFFERENT players across three consecutive accepted hands â€” **Trinity**: a one-use +20% Co-op Chips bonus for the next different player's hand; once per Blind. In a two-player lobby, use three different types where both players contributed, capped to +12%.

**Important global cap:** No ordinary Chain can add more than 20% of the chip requirement remaining immediately before its triggering bonus is applied. All pending percentage bonuses together cap at +35% of the recipient hand's raw score, and may not stack by repeated Joker cloning into an infinite chain. Each combo has a documented expiry window (default next three committed team hands). Combo-derived earnings must not be duplicable by replay/reconnect.

High Card is intentionally viable: special co-op Jokers allow it to participate in cooperative rewards; it should not be punished for not being a flush/straight.

### 7C. Optional simple team actions, NOT a separate economy

Use a tiny team panel within the existing Blind/shop UI:
- `Give Hand` â€” transfer one unused hand charge to a teammate who accepts; original charge moves, no new charge created.
- `Gift $` â€” transfer $1â€“$5 of your **actual personal Balatro money** outside scoring animations; sender spends exactly the amount recipient receives, with host-verified confirmation.
- `Send Consumable` â€” transfer an owned eligible Tarot/Planet/Spectral card, not duplicate it; recipient must have a legal slot or choose a replacement explicitly.
- `Ready` â€” indicate finished with your own shop; advance only when everyone is ready.

No parallel 'team bank', lives, health regeneration, tactical spellbar or separate RPG ability menu in this revision.

## 8. CONTENT: NEW CARDS ONLY THROUGH REAL STEAMODDED CARD APIs

Vanilla Jokers remain available and score normally. Implement **24 supplementary co-op Jokers** (only available in Trinity Co-op preset), using Steamodded registrations, ordinary Joker tooltips, rarity, cost, localization and card atlas/render hooks. They **do not replace original Jokers**.

Exact initial effects; where an effect changes scoring, hook at the correct native timing and prevent double application:

1. **The Conductor (Common, $4):** When a different player scores after you, the next eligible player's scoring hand gets +20 Chips from this Joker. Once per player transition, max three triggers per Blind.
2. **Relay Station (Common, $4):** Your first scored hand per Blind grants the next different player's hand +15 Mult (native trigger if safe; otherwise explicitly separate Co-op Chips equivalent, not fake Mult).
3. **Shared Spark (Uncommon, $6):** When the team first triggers a Chain this Blind, grant +10% Co-op Chips to the next different player's scored hand.
4. **Echo Pair (Uncommon, $6):** If a teammate's last hand was the same category as yours, your next hand gets +30 Chips; once per Blind.
5. **High Card Courier (Common, $4):** After your High Card, next teammate to score gets +25 Chips; once per Blind.
6. **Low Roller (Uncommon, $6):** If you contributed less than 10% of the current Blind requirement when you first score, grant your next scored hand +25 Mult; once per Blind. No retroactive recomputation.
7. **Brotherhood (Rare, $8):** After every active player has scored once in this Blind, owner gets x1.5 Mult on their next native Joker trigger; once per Blind.
8. **Chain Weaver (Uncommon, $6):** Owner's first completed Chain each Ante grants $2 personal reward upon Blind clear.
9. **The Sponsor (Uncommon, $6):** After a successful Blind, owner may donate $2 from their reward to a teammate and receive $1 interest bonus if legal and funds remain; no money from nothing without a capped source.
10. **The Accountant (Common, $4):** If all players contribute a scored hand to a cleared Blind, owner earns +$2; once per Blind.
11. **Mutual Funds (Rare, $8):** Earn +1 Chips for each $1 held by other players in total, max +100 Chips, on owner's Joker scoring trigger.
12. **Double Shift (Rare, $8):** After a teammate scores a Pair, your next eligible Pair gets +40 Mult; once per Blind.
13. **Full House Party (Uncommon, $6):** After a teammate scores Full House, owner's next hand scores +30 Chips; once per Blind.
14. **The Mechanic (Uncommon, $6):** After you score Straight, the next different player gets one free personal Discard if still in Blind; once per Ante.
15. **Flush Signal (Uncommon, $6):** Your first Flush per Blind marks the next teammate hand for +10% Co-op Chips.
16. **Four-Leaf Pact (Rare, $8):** After two different players score Four of a Kind this Ante, give $3 to each participant at Blind completion; once per Ante.
17. **Mirror Friends (Rare, $8):** Once per Blind, safely copy the *numeric effect* of an eligible immediately preceding co-op Joker trigger owned by a teammate; strict allowlist, never copy copy-effects or state mutation.
18. **Lucky Delivery (Uncommon, $6):** When owner opens a standard Booster Pack, first qualifying card that would otherwise be discarded may instead be offered to another player through a verified transfer action; once per Ante.
19. **Cleanup Crew (Common, $4):** If another player uses their final Discard, your next scored hand receives +30 Chips, once per Blind.
20. **Red Thread (Rare, $8):** When two players make their first contribution this Blind, grant the team a one-use +10% Co-op Chips modifier on the next accepted hand.
21. **Sidekick (Common, $4):** If another player's immediately preceding hand scored less than yours, give that player +30 Chips on their next hand; once per Blind.
22. **The Anchor (Rare, $8):** When your first Joker is debuffed by a Boss Blind, your next eligible hand gets +50 Chips from a safe vanilla-scoring hook, once per Blind; does not remove the Boss's debuff.
23. **Encore (Rare, $8):** After the team's third distinct scored poker-hand category, your next normal scored hand gets x1.5 Mult on a legal native trigger; once per Blind.
24. **The Syndicate (Legendary, $12):** If every active player has scored this Blind, grant owner x1.5 Mult on next hand and each teammate +10% Co-op Chips on their next hand. Once per Ante; all bonus sources individually capped.

**Implementation rule:** A Joker triggers only when it genuinely exists in the owner's Joker area. It must work with selling, reordering, copies, blueprint/brainstorm edge cases, debuffing, negative editions, per-run resets, normal inventory caps and actual display text. Never show a tooltip claiming a mechanic not coded. If a specific numeric effect is incompatible with native scoring, adjust the design *before release* to a precise equivalent; document and test it. Never silently deliver a no-op.

Other content, such as team Vouchers, special editions or new Blind icons, is allowed only when it genuinely enhances Balatro and is implemented via normal game APIs. New artwork must be original/licensed and aesthetically compatible; using vanilla textures already loaded by Balatro is encouraged.

## 9. OPTIONAL BALATRO-NATIVE BONUS BOSSES, NO RPG

In Trinity Co-op add at least **six new Boss Blinds** (actual Steamodded Blinds) in addition to all vanilla Boss Blinds. Each must have a proper effect and a scaled chip threshold:

1. **The Chorus:** repeated identical poker-hand categories across *different* players temporarily reduce the next matching hand's base Mult; encourages variety.
2. **The Divider:** the team's first scored hand from each player receives a mild native debuff, subsequent hands score normally.
3. **The Relay:** after a player scores, the *next different player's* hand has a small bonus; consecutive hands by the same player do not.
4. **The Taxman:** each player's first shop purchase after defeating this Blind costs $2 extra; show cost before purchase and do not overdraw funds.
5. **The Silence:** co-op Chain bonuses are disabled for this Blind; vanilla scoring remains untouched.
6. **The Croupier:** one clearly telegraphed, deterministic suit restriction rotates after every two committed team hands; players retain possible scoring options.

Do not add boss attacks, armor, phases or HP. Blind descriptions must fit the existing Balatro UI. Ensure Boss unlock/exclusion rules and seeded appearance. New Boss Blinds are enabled only in Trinity preset, not Classic.

## 10. CO-OP GAME MODES THAT STILL USE NORMAL BALATRO

All modes use original Balatro scoring, shops, Blinds and UI:

1. **Classic Co-op** â€” Original Balatro game content, 2â€“4 players, shared chip target; primary stable baseline.
2. **Trinity Co-op** â€” Same run plus new co-op Jokers, Chains and optional team transfers/bonus Boss Blinds.
3. **Hardcore Co-op** â€” Standard Balatro stakes plus stricter target scaling and no hand gifting by default; retains original boss rules. No arbitrary RPG mechanics.
4. **Endless Co-op** â€” Continue normal Ante progression after win, with scaling chip thresholds and team score records.
5. **Quick Run** â€” Start from a documented existing Balatro challenge-style setup with fewer target Antes and legal seed/start resources; no alternate game loop.

Additional challenge seeds/mutators may be implemented as normal Balatro challenge modifications, not as separate modes built in a new interface. Don't advertise a mode in UI until its full rules, scoring and end screen work.

## 11. BLIND SELECTION, SKIPS, TAGS AND WIN CONDITION

At each Ante, the group sees the normal Blind-select UI. Only one collective Blind can be active.

- Ordinary Blind selection: host proposes, others confirm or auto-ready according to lobby settings.
- Skip: require all active players to agree; use existing vanilla Skip Blind semantics with a documented team rule. Default: each player receives the same type of vanilla skip Tag once, not an exploitable repeated grant. Verify interactions with Tag copy/duplicate effects.
- Rewards: individual normal Balatro Blind reward according to actual native rules; payouts exactly once per player, including modifiers and money Jokers.
- Shops: each player has their own **real vanilla shop**, reroll cost, packs and vouchers unless a documented lobby preset deliberately chooses shared shops. Avoid generating an independent fake shop screen. Synchronize advance after all active clients click Ready.
- Consumables can only be transferred with an explicit owner action; no auto-duplicating Tarot/Planet/Spectral cards.
- Boss win: use Balatro's normal Ante advancement and eventually the original victory screen with a modest team summary overlay. No separate invented victory game.

Record contribution stats for fun, but **do not rank players or declare individual winners**. Shared victory is the only outcome.

## 12. STEAM ONLINE LOBBIES: REAL, NOT COSMETIC

The end user should:

1. Install Steamodded, Lovely and Trinity as documented.
2. Launch purchased Balatro normally from Steam.
3. See a `Co-op` entry in the native main menu.
4. Click `Create Lobby`.
5. Invite Steam friends using the proven library; friends accept from Steam/overlay or the in-game list.
6. All joined players see the same lobby, run settings and Ready state.
7. Host chooses Classic/Trinity, stake, player count, seed, and starting deck policy.
8. Start only when 2â€“4 compatible clients are ready.
9. Play the whole eight-Ante run together, including every shop and Blind.
10. Return to normal Balatro menu at completion.

Require exactly one functioning transport backend. Verify Steam invite to a friend **whose game is currently not open** only if the chosen actual backend/platform supports launch/deep-link; don't claim that feature without a real test. Otherwise provide a friendly in-game invite flow. Must work for ordinary friends on separate PCs/networks; testing two processes on one PC alone is insufficient for release.

Lobby must include: native invite, private join, host identity, slot count, player avatars/names if permitted, ping/connection, Ready check, effective version and mod fingerprint, failed join explanations, incompatible mods warning, password/invite-only if supported, and leaving/disbanding cleanly.

If Steam P2P is used, document actual Steamworks binding and relay/NAT support. If MPAPI backend is used, disclose backend/Nakama requirement and availability; Steam auth â‰  guaranteed pure Steam P2P. Do not fake direct Steam features by showing inert buttons.

### Host authority and reconnect

- Host/session authority owns shared Ante, Blind, target, accepted score total, completion, team transfers and transition state.
- Clients own their actual local Balatro hand/Joker UI, with validated synchronization as available in the selected proven framework.
- Stable unique run ID, Blind ID, player ID and event IDs.
- Host rejects duplicate, stale, illegal or cross-run submissions.
- On transient disconnect, freeze that player's input/slot, preserve run state and support rejoining into exactly the same slot when feasible.
- Pause **shared transitions** while a client is recovering; do not demand the whole game crash or instantly declare a loss.
- If host disappears, support tested host migration OR safe checkpoint-based recovery into a new lobby. **Do not claim seamless migration if only save/rehost works.**
- Automatically take atomic snapshots at Blind completion and shop transition; avoid losing a whole run due to a power loss.

## 13. NETWORK MESSAGE MODEL AND RACE CONDITIONS

Use an explicit deterministic event state machine. Suggested phases:

`MAIN_MENU -> LOBBY -> BLIND_SELECT -> BLIND_ACTIVE -> RESOLVING -> BLIND_COMPLETE -> SHOPS -> READY -> NEXT_BLIND / VICTORY / DEFEAT`.

Suggested message types (adapt to actual API):
`LOBBY_JOIN`, `LOBBY_LEAVE`, `READY`, `RUN_START`, `SELECT_BLIND`, `VOTE_SKIP`, `HAND_BEGIN`, `HAND_SCORE_COMMIT`, `DISCARD_EVENT`, `CONSUMABLE_USE`, `JOKER_STATE_DELTA`, `TRANSFER_REQUEST`, `TRANSFER_ACCEPT`, `SHOP_READY`, `BLIND_CLEAR`, `RUN_COMPLETE`, `SNAPSHOT`, `RESYNC`.

Every authoritative action has a sequence number and idempotency key. Exactly-once logical application must be enforced even over at-least-once network delivery.

**Critical sequencing:** Balatro score calculation contains animation/event queues. A hand is not final merely because the initial `play_hand` button was pressed. Lock that player's scoring input until all native score effects and callbacks resolve. Only then commit the finalized score once. Players may be resolving different hands simultaneously, but their team-score commits serialize at the shared authority.

**Edge cases that MUST work:**
- Three players play at nearly the same instant.
- Two commits cross the threshold simultaneously; clear rewards happen once.
- Boss debuffs affect an in-flight scoring event.
- Joker is sold and a card is played during the same network tick.
- A player opens a Booster Pack while another marks Shop Ready.
- The last shared hand is transferred while another player tries to consume it.
- The host crashes mid-payout.
- The joining player has an old mod version, altered Joker content or other incompatible mods.
- Duplicate packet arrives after rejoining.
- Steam Overlay is disabled/unavailable.
- A player exits to main menu while others are shopping.
- A run loads after a Balatro or Steamodded version change.
- Spectral cards alter hand/deck while a snapshot is written.
- Very large scoring values serialize and display consistently.
- Negative Joker slots, discounts and vouchers remain per-player.
- Cards are face down or debuffed; other clients must not require unmasked card identities for UI to function.
- The same tag, consumable, money reward or skip cannot be received twice.
- Leaving Co-op must restore vanilla UI state cleanly.

If a feature cannot be verified in the actual game, do not silently fall back to a fake offline simulation.

## 14. SAVES, STATE CONSISTENCY AND MOD COMPATIBILITY

Preserve vanilla save format; isolate Co-op save data under separate names and schema. Never overwrite a Solo save with a multiplayer snapshot.

Persist at minimum:
- run/Blind/Ante IDs and seed/RNG state;
- mode, stake, player count and exact mod compatibility fingerprint;
- each player's deck and card modifiers, Jokers, consumables, money, reroll/shop state, hand level, used/remaining hands and discards;
- shared chip target, current chip total and accepted hand events;
- Chain history, pending co-op modifiers and granted payouts;
- ready/skip/transition status;
- host identity and reconnect slot assignments;
- event sequence and snapshot schema version.

Implement atomic write+rename with error handling, backup of previous checkpoint, checksums or validation, and migration where reasonable. If state is corrupt/incompatible, show a clear recovery/error screen rather than silently destroying saves.

Validate mod conflicts with known multiplayer mods, scoring mods, custom Jokers and big-number mods. Make at least a supported baseline modpack explicit. Do not imply broad compatibility if only vanilla + the pinned dependencies are tested. Keep original Solo mode usable when the co-op mod is installed but inactive.

## 15. UX / FEEL: LOOK AND SOUND LIKE BALATRO

Use Balatro's existing card atlases, shader effects, animations, sound events, buttons, menus, overlay utilities and typography at runtime. Where assets are accessible through documented game APIs, reference them. No separate launcher, no duplicate copied game assets in ZIP.

Visual additions should be compact:

**During a Blind:**
- Normal Blind chip requirement, displayed as `TEAM CHIPS 12,450 / 30,000` or integrated native counter.
- Native played-hand scoring and chip animations.
- Small status strips for 2â€“4 players, showing name, personal hands/discards, last hand type and pending bonus.
- Simple pop-up such as `TRINITY CHAIN +1,200 CHIPS` (or a localized native-style badge) when a team bonus fires.
- Disconnect/reconnect label that does not block scoring animations.

**In shop:** the real Balatro shop with a compact `Ready (2/3)` / `Gift` overlay, never an independent invented store.

**At end:** original Balatro-style Blind-clear/Victory/Game Over animation and a compact shared-run summary.

Provide English and German UI strings, correctly pluralized. No missing localization keys. Tooltips must accurately explain team vs personal effects, exact limits and boss restrictions. Controller and mouse support must follow native menus. Respect reduced-motion and graphics preferences wherever the game provides them.

## 16. CONTENT COMPLETENESS, NO PLACEHOLDERS

Do not advertise a feature that does not function. A release must contain fully implemented, registered, documented and tested versions of:
- Co-op main menu and lobby;
- two, three and four-player runs;
- real Steam joining/invites;
- normal Balatro scoring and score sharing;
- shared Blind progression, original Boss Blind adaptation, shops and payouts;
- stable Classic and Trinity Co-op rules;
- the 16 listed Chains;
- all 24 listed custom Jokers;
- six listed optional Boss Blinds;
- the additional modes listed above if shipped in menu;
- reconnect/save/recover paths;
- complete localization, config, install and uninstall instructions.

Use the original game assets at runtime for all original content, plus original/appropriately licensed artwork where new Joker/Blind art is needed. Do not make empty image files or crop/copy copyrighted game sprite sheets into mod distribution.

**If not enough time or environment access for the full scope, deliver a truly installable, tested Classic Co-op release first; label Trinity add-ons unfinished and keep them out of the game menu.** Never present incomplete content as production-ready. Continue implementing until requested targets are genuinely achieved when the working environment permits.

## 17. TEST PLAN â€” REAL GAME INSTANCES ARE MANDATORY

Static checks are not sufficient. Set up repeatable tests:

### A. Build/integration
- Steamodded discovers and loads mod without errors.
- Balatro original title menu renders; Co-op button works.
- Solo original game still scores and saves normally.
- Actual card/Joker score matches vanilla results for representative hands, including retriggers, Steel/Stone cards, Editions, Planet levels, Blueprint and Brainstorm.
- No independent executable is required or launched.

### B. Multiplayer acceptance
- Two separate Steam accounts on separate machines join from Steam invites.
- Three separate Steam accounts complete a full eight-Ante run.
- Four separate Steam accounts join and play multiple Blinds.
- Every client sees exactly the same team chip total and Blind state.
- Player A, B, C can all play normal hands simultaneously without deadlock, race conditions or lost scores.
- Private lobby and invite restrictions work.
- Full Shop Ready and shared transition work.

### C. Failure recovery
- Abrupt guest disconnect and rejoin mid-Blind.
- Host disconnect with explicit rehost/restore or true verified migration.
- Steam temporarily offline, overlay absent and NAT differences handled gracefully.
- Save-and-quit and restore from Blind and shop checkpoints.
- Corrupt save rejected with recovery message; Solo save untouched.

### D. Exploit and gameplay tests
- Last available hand cannot be spent twice.
- Double Blind-clear cannot award duplicated money/tags/unlocks.
- Hand transfer cannot duplicate or destroy hand charges.
- Gift transfers are atomic; no negative balances or item duplication.
- All vanilla Boss Blind effects tested in multiple player contexts.
- Every one of 24 new Jokers triggers and resets correctly.
- Every one of 16 Chains triggers once when legal, never infinitely.
- Extremely high Balatro scores display/sync safely.
- Different mod list/version prevents unsafe joins.
- Joker cloning, Negative edition, debuffs, retriggers and special consumables cannot softlock the shared run.

### E. Difficulty
- Simulate many seeds *with actual scoring rules where possible*, and separately test human runs.
- Document no-Joker early Ante feasibility for two, three and four players.
- Standard should challenge experienced players, not become impossible on Ante 1.
- All starting hands/archetypes should have a viable strategy; powerful vanilla Jokers may dominate a run, but the shared goal remains fair.

Record executed tests with commands, environment, observed results and logs. Clearly label simulations vs real Steam client tests. Do not fabricate tests, screenshots or coverage percentages.

## 18. INSTALLATION / DELIVERABLES

Deliver a mod that requires the user's purchased Steam copy of Balatro.

Target packaging:

```
TRINITY-release.zip
  Trinity/
    <actual Steamodded-compatible manifest and source files>
    localization/
    assets/   # only original or appropriately licensed *new* assets
    config/
    ...
README.md
INSTALL_WINDOWS_STEAM.md
CHANGELOG.md
LICENSES_AND_CREDITS.md
TEST_REPORT.md
KNOWN_ISSUES.md
```

Adapt to the actual framework's required manifest names and layout. The ZIP must extract into the genuine Balatro Mods directory; no standalone application. Installation instructions must include where to obtain legitimate Balatro, Lovely, Steamodded and the chosen verified Steam-network library, plus Windows paths, dependency version requirements and how to launch normally via Steam. Explain which files go into the game install directory vs `%AppData%\Balatro\Mods` when applicable.

Do not bundle Balatro's paid assets, binary or game code. Include only code/content with lawful distribution rights. Check third-party GPL obligations and preserve attribution and source availability as required.

Publish source code and a reproducible build command where licenses permit/require. No dependency on your development machine's absolute paths. Any configuration secret must not be in committed files.

## 19. IMPLEMENTATION PLAN THAT CODEx MUST FOLLOW

This is a development assignment, not an essay. In the project repository:

1. Inspect existing files, game installation and current previous Trinity attempt; identify *which files are incorrectly standalone*.
2. Verify actual Balatro mod support and select the proven online infrastructure; test two real clients as early as possible.
3. Create a protected refactor branch and preserve useful code/assets.
4. Build the actual Balatro-loading mod skeleton with native menu integration.
5. Build **Classic Co-op** completely: real scoring, shared chip target, 2â€“4 players, shared result, normal shops and bosses, Steam invites, save/reconnect.
6. Play a full real run with three Steam clients and fix defects; do not substitute a mock game.
7. Add **Trinity Co-op** features inside ordinary Balatro: Chains, Joker cards, new Boss Blinds, gifting and extra modes.
8. Verify each feature in the actual game, run all regressions, tune score scaling from real evidence.
9. Prepare final installable ZIP and instructions, logs and honest test report.
10. Iterate on blockers and defects; do not declare complete based on file count or a successful syntax check alone.

### Hard milestone gates

- **GATE 1:** Game starts in real Balatro with Steamodded/Lovely; Co-op menu is native; Solo remains intact.
- **GATE 2:** Two Steam clients join and combine *real native scores* against a shared vanilla Blind.
- **GATE 3:** Three clients play, finish a Blind, use native shops, and progress to a vanilla Boss Blind.
- **GATE 4:** Two-, three-, and four-player long runs work, with save/reconnect and no scoring desync.
- **GATE 5:** Expanded co-op Joker/Chain/Blind content runs entirely inside the real Balatro card system.
- **GATE 6:** A zipped installable release passes acceptance testing on real clients.

If a gate fails, fix it before implementing distracting extras. Do not create a custom standalone prototype to simulate the gate.

## 20. REPORTING AND FINAL HANDOFF

At end of each work session, report:
- Files changed with concise descriptions.
- Current installable mod path and release ZIP path.
- Exact versions and libraries used.
- Implemented features vs not implemented (truthful).
- Tests actually executed and their observed outcomes.
- Reproduction instructions and known issues.
- Next technically necessary actions.

At FINAL release, provide concise instructions:
1. Download/copy the Trinity mod into Balatro Mods folder.
2. Launch actual Balatro from Steam.
3. Click Co-op, invite Steam friends, choose a shared run and start.
4. Play normal Balatro hands and add together the team's scored **CHIPS** to meet the Blind target.

**Final release statement may say COMPLETE only if GATE 1â€“6 really passed. Do not imply that a prompt or an unfinished folder is itself a complete mod.**

---

# FINAL NON-NEGOTIABLE REMINDER TO CODEX

**THIS IS BALATRO. NOT A DIFFERENT GAME.**

- The real game starts through Steam.
- The real Balatro graphics and sounds are loaded by the existing purchased game.
- The real Balatro playing cards, Jokers, poker hands, consumables, shops and Blinds drive gameplay.
- The real native scoring system produces each player's points.
- The team's points are **combined chips toward the Blind's required chip total**.
- A Boss is a **Balatro Boss Blind that changes rules**, not an entity with HP or attacks.
- Two to four friends can play simultaneously online, using functioning Steam invitations.
- You ship a complete, working, tested **Balatro mod** â€” never a separate game.

Start by opening the actual repository and correcting any standalone-game architecture. Then **write and test the mod code**. Stop producing designs in place of implementation.

## 17 November 2026: authorized shared-Joker amendment

The latest user request adds one shared native Joker slot and one unanimous
purchase per run, mandatory equal personal shares, expensive rerolls, permanent
mutually confirmed card swaps and borrowing native scoring Jokers. Handshake
explicitly adds one highest shared native poker hand with played-card bonuses
but WITHOUT another ordinary Joker chain. Use native game classification and
card methods; no independent poker evaluator. Current rules and balance are in
[COOP_JOKERS.md](COOP_JOKERS.md). Original player score ledgers remain native observations.
The user authorizes autonomous balancing, repeated in-game QC and direct main
push after review. Real separate-client acceptance remains a distinct final gate.
