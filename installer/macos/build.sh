#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")/../.."
output="${1:-dist}"
mkdir -p "$output"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
app="$work/TRINITY Setup.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/Trinity.iconset"
cp installer/macos/Info.plist "$app/Contents/"
cp installer/dependencies.json "$app/Contents/Resources/windows-dependencies.json"
cp installer/macos/{dependencies.json,launch.sh} "$app/Contents/Resources/"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" Trinity/assets/2x/trinity_icon.png --out "$work/Trinity.iconset/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size * 2))" "$((size * 2))" Trinity/assets/2x/trinity_icon.png --out "$work/Trinity.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$work/Trinity.iconset" -o "$app/Contents/Resources/Trinity.icns"
sdk="$(xcrun --sdk macosx --show-sdk-path)"
for arch in arm64 x86_64; do
    xcrun swiftc -sdk "$sdk" -target "$arch-apple-macos13.0" -O \
        installer/macos/{Installer,Setup,SelfTest,Headless}.swift -o "$work/setup-$arch"
done
lipo -create "$work/setup-arm64" "$work/setup-x86_64" -output "$app/Contents/MacOS/TRINITY Setup"
lipo "$app/Contents/MacOS/TRINITY Setup" -verify_arch arm64 x86_64
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
"$app/Contents/MacOS/TRINITY Setup" --self-test
if [[ $# -eq 3 ]]; then
    "$app/Contents/MacOS/TRINITY Setup" --verify-package "$2" "$3"
fi
archive="$output/TRINITY-Setup-macOS.zip"
ditto -c -k --keepParent "$app" "$archive"
ditto -x -k "$archive" "$work/unpacked"
codesign --verify --strict "$work/unpacked/TRINITY Setup.app"
