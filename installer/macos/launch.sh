#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
# Steam adds the normal command after the script. Keep any game arguments.
if [[ ${1:-} == *.app || ${1:-} == */Contents/MacOS/* ]]; then shift; fi
libraries="$PWD/liblovely.dylib"
if [[ -n ${STEAM_DYLD_INSERT_LIBRARIES:-} ]]; then
    libraries="$libraries:$STEAM_DYLD_INSERT_LIBRARIES"
fi
arch="$(cat ./trinity-architecture.txt)"
case "$arch" in arm64|x86_64) ;; *) echo "Invalid TRINITY architecture" >&2; exit 1 ;; esac
open_args=(--arch "$arch" --env "DYLD_INSERT_LIBRARIES=$libraries" --env "TRINITY_MAC_GAME=$PWD/Balatro.app")
# LaunchServices must pass through Steam's own IDs when Steam supplied them.
for key in SteamAppId SteamGameId SteamOverlayGameId SteamClientLaunch; do
    value="${!key-}"
    if [[ -n "$value" ]]; then open_args+=(--env "$key=$value"); fi
done
exec /usr/bin/open "${open_args[@]}" -nW "$PWD/Balatro.app" --args "$@"
