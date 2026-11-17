# Co-op join and native run-start fix, 17 November 2026

Related: issues #6/#8 and PR #7. Online acceptance remains open.

## Causes and changes

The users confirmed two real Steam clients joined by invitation after 33b7230.
The host crash identifies `session.lua`, `T.publish`: it concatenated the native
`G.GAME.blind_on_deck` before Balatro's Blind-selection UI initialized that field.
Both participants were in the authority. This is a native initialization race,
not evidence of a rejected invitation or a callback crash. `flow.native_key` now
waits for complete native selection data; publication and gameplay hooks share
that guard and preserve the actual Small/Big/Boss slot.

Code lookup queried `GetLobbyOwner` immediately after `RequestLobbyList`.
[Valve requires membership for GetLobbyOwner](https://partner.steamgames.com/doc/api/ISteamMatchmaking#GetLobbyOwner).
A guest searching a lobby is not yet a member. The combined validation therefore
reported `Lobby data unavailable; retry`. Invisible lobbies remain searchable;
their type is unchanged. Lookup now waits for `JoinLobby` / `LobbyEnter_t` (504),
then reads the canonical owner. It requests metadata and polls for at most eight
seconds, refreshing at one-second intervals. Temporary directory membership is
left after lookup; gameplay still uses authenticated Steam P2P. Cancellation,
late success and timeouts clean up membership without admitting stale results.
Own-directory QA retains the host lobby. Token, exact code, fingerprint and
gameplay admission checks stay mandatory. Diagnostics show only lengths and
boolean validity, never tokens or account IDs.

`Invalid lobby code` is a separate input-validation error. Paste all six
characters from a new host lobby. Case, hyphens and spaces are normalized.

Host-loss timeout now enters recovery once and opens the native Co-op lobby
overlay with its Leave action. Input/shared transitions stay paused. This does
not promise seamless migration; checkpoints and rehosting remain the recovery path.

## Validation

86 local tests use the actual installed LuaJIT. Steam API fixtures verify lookup
ordering, delayed/invalid metadata, cancellation, failed entry and late cleanup.
Session fixtures reproduce the missing native field and repeated heartbeat timeout.
These are not separate-client network evidence.

Actual Steam-launched `menu_suite` passed: native Host/Join, callback registration,
real directory publication and own-code lookup. One account, no simulated guest.

Changed installed files: `Trinity/flow.lua`, `Trinity/gameplay.lua`,
`Trinity/session.lua`, `Trinity/net/steam.lua`. Both clients need the full identical
Trinity folder because these files participate in the fingerprint. Lovely,
Steamodded and original Balatro files are unchanged.

## Two-client retest

1. Both close Balatro, install the same fixed Trinity folder, start through Steam.
   Steam must be logged in for code join too; there is no offline transport.
2. Host: Co-op > Host > new lobby. Guest: Co-op > Join > paste six characters.
   Expect both members on both screens. Guest log should show
   `Steam lobby metadata: owner_len=17 token_len=32 token_hex=true code_match=true fingerprint_len=64`
   and `Steam code lookup validated`. A version mismatch must remain rejected.
3. Guest becomes ready; host starts. Both must reach the original Blind-selection
   screen without a nil-field error. Agree on the same Small Blind, then play real
   native hands. Compare team chips, one clear/payout, native shop and Big Blind.
4. Return to menu and repeat through a fresh invitation. In an already running
   guest game, expect `Steam invite callback received; valid=true`.
5. In a disposable test run, close host. After more than 12 seconds guest should
   get one host-loss message and the native leave overlay. Leave must return to
   menu, without repeated log spam. Do not claim migration from this test.

Record source revision and failing step. Keep full logs containing tokens or
account IDs private. Code join, native shared scoring after start and host-loss
escape still require this actual two-client retest.
