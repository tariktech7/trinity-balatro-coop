# Vanilla Boss Blind scope — 0.3

Default: each player's original native effect applies to that player's cards,
Jokers, hand history, money, hand size, draw and discard state. Only chips/target
and explicitly documented disable effects are shared. Team hand categories do not
become native Eye/Mouth history. No Boss is silently removed from the pool.

All 28 below had one actual native five-card first-hand fixture with a controlled
Pair (Ox uses High Card). Target was recorded then raised to isolate scoring.
This proves that fixture, NOT all restrictions/full Blind outcomes or multiplayer
adaptations. Repeated hands, actual sales/disable/rerolls and every real-client
interaction remain UNVERIFIED unless listed separately in TEST_REPORT.md.

| Native Boss | Intended co-op scope | Executed fixture observation |
|---|---|---|
| The Arm | owner's poker-hand level only | native Pair lowered from level 2 to 1, score 32 |
| The Club | owner's Clubs debuffed | native Pair 32 for fixture suits |
| The Eye | each owner's own repeated categories | first Pair 32; repeat restriction not covered |
| Amber Acorn | owner's Joker shuffle/face-down | first Pair 32 |
| Cerulean Bell | owner's forced native card selection | forced card retained, valid Pair 32 |
| Crimson Heart | owner's random Joker debuff | first Pair 32; Joker inventory empty in fixture |
| Verdant Leaf | native debuff on each owner; first qualifying sale shares disable | debuffed native cards score 20; shared sale not online tested |
| Violet Vessel | native target multiplier then party scaling once | recorded original target 1800; Pair 32 |
| The Fish | owner's native face-down draw | first Pair 32; later draws not covered |
| The Flint | native base Chips/Mult penalty per hand | native score 11, no postscore penalty |
| The Goad | owner's Spades debuffed | native score 26 |
| The Head | owner's Hearts debuffed | native score 26 |
| The Hook | owner's native random discards | native Pair 32 |
| The House | owner's first drawn cards face down | native Pair 32 |
| The Manacle | owner's native hand-size reduction | native Pair 32 |
| The Mark | owner's face cards face down | Pair 32 with number cards |
| The Mouth | owner's own category restriction | first Pair 32; follow-up not covered |
| The Needle | one native hand per player | actual hands_left=1 before scoring, Pair 32 |
| The Ox | responsible owner's wallet only | actual dollars=0 after native High Card 14 |
| The Pillar | owner's own played-card memory | first Pair 32; prior-card debuffs not covered |
| The Plant | owner's face-card debuffs | Pair 32 with number cards |
| The Psychic | original five-card requirement per owner | legal five-card Pair 32 |
| The Serpent | owner's native postplay draw | first Pair 32; next draw not covered |
| The Tooth | responsible owner's played-card charge | five played cards charge actual wallet to −$1, Pair 32 |
| The Wall | native target then party scaling once; shared disable reduction | recorded original target 1200, Pair 32; reduction has unit check |
| The Water | each owner's native Discards=0 | actual zero Discards, Pair 32 |
| The Wheel | owner's native face-down draw probability | first Pair 32; distribution not measured |
| The Window | owner's Diamonds debuffed | native Pair 32 for fixture suits |

Boss disabling (e.g. actual native sale/Luchador/Chicot hook) synchronizes the
resulting lower target and disabled flag after local native scoring is safe.
The receiving client invokes native disable once, then sets canonical target;
Wall's reduction is not applied twice. A queued hand keeps its accepted native
context. Cross-client timing of in-flight debuffs still needs real acceptance.
Native Boss reroll choices/interactions with vouchers/tags need common-run testing.