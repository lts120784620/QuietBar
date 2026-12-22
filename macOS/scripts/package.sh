#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
app=.build/QuietBar.app
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' macOS/Resources/Info.plist)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
if [[ -n "${RELEASE_TAG:-}" && "$RELEASE_TAG" != "v$version" ]]; then
    echo "Expected v$version but received $RELEASE_TAG" >&2
    exit 1
fi
cmp macOS/Resources/Info.plist "$app/Contents/Info.plist"
codesign --verify --strict "$app"
xcrun lipo "$app/Contents/MacOS/QuietBar" -verify_arch arm64 x86_64
stage=$(mktemp -d "$PWD/.build/package.XXXXXX")
mkdir -p "$stage/root" dist
# Exclude Finder metadata, extended attributes and local ACLs from releases.
ditto --norsrc --noextattr --noacl --noqtn "$app" "$stage/root/QuietBar.app"
codesign --verify --strict "$stage/root/QuietBar.app"
ln -s /Applications "$stage/root/Applications"
base="QuietBar-$version-macOS-universal"
(cd "$stage/root" && zip -q -X -r -y "$stage/$base.zip" QuietBar.app)
unzip -tq "$stage/$base.zip"
hdiutil create -volname "QuietBar $version" -fs HFS+ -srcfolder "$stage/root" \
    -format UDZO "$stage/$base.dmg"
hdiutil verify -quiet "$stage/$base.dmg"
cp "$stage/$base.zip" "$stage/$base.dmg" dist/
cd dist
shasum -a 256 "$base.zip" "$base.dmg" > SHA256SUMS
shasum -a 256 -c SHA256SUMS
