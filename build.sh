#!/bin/bash
set -eu
cd "$(dirname "$0")"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
xcodebuild -project MagicEFIPlus.xcodeproj -scheme MagicEFIPlus -configuration Release -destination 'generic/platform=macOS' -derivedDataPath "$PWD/build" build
lipo "build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus" -verify_arch x86_64 arm64
