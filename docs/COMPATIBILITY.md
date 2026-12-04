# Native baseline compatibility

Verified local startup: Windows x64; Balatro 1.0.1o-FULL, Steam build 17459173,
LÖVE 11.5.0, Lovely 0.10.0, Steamodded 26.1104.0~dev-c (pinned source commit).
Exact download pins/hashes are in Trinity/DEPENDENCIES.lock.

Balatro.exe SHA-256 must remain
`0D75FE164ACCF3312734D4B37AC98788DD15F0B8E4F9BB8B7F90C4E59DE93F47`.
No game source/binary is patched by the native mod installer, except installing
the documented Lovely proxy DLL beside the original executable.

Supported test baseline is only the pinned framework plus Trinity. Other multiplayer
mods, Talisman and Cryptid are declared conflicts. Full scoring mod compatibility
and other operating systems are not established. Mismatched Trinity version and
enabled mod-list fingerprints block admission; two source builds that keep the
same version and mod list are treated as compatible, so this is not an asset
integrity proof. A version bump is required for source changes that must not mix.
