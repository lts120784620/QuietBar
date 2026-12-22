#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p .build/cache
stage=$(mktemp -d "$PWD/.build/app.XXXXXX")
app="$stage/QuietBar.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cp macOS/Resources/Info.plist "$app/Contents/"
cp -R macOS/Resources/*.lproj macOS/Resources/*.icns "$app/Contents/Resources/"
plutil -lint "$app/Contents/Info.plist" macOS/Resources/*.lproj/*.strings
for arch in arm64 x86_64; do
    xcrun swiftc -O -swift-version 5 -target "$arch-apple-macos13.0" -module-name QuietBar \
        -module-cache-path "$PWD/.build/cache" macOS/Sources/*.swift -o "$stage/$arch"
done
xcrun lipo -create "$stage/arm64" "$stage/x86_64" -output "$app/Contents/MacOS/QuietBar"
xcrun lipo "$app/Contents/MacOS/QuietBar" -verify_arch arm64 x86_64
codesign --force --sign - "$app"
codesign --verify --strict --verbose "$app"
if [[ -d .build/QuietBar.app ]]; then mv .build/QuietBar.app "$stage/previous.app"; fi
mv "$app" .build/
echo "Built .build/QuietBar.app"
