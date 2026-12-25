#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
./build.sh
bash Tests/ReleaseChecks.sh
app=build/Build/Products/Release/MagicEFIPlus.app
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
build=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$app/Contents/Info.plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$build" =~ ^[0-9]+$ ]] || exit 1
archive="build/MagicEFIPlus-$version-build$build-Universal.zip"
if [[ -e "$archive" ]]; then echo "Already exists: $archive" >&2; exit 1; fi
ditto -c -k --keepParent "$app" "$archive"
unzip -tq "$archive"
shasum -a 256 "$archive"
echo "GitHub release tag: v$version"
