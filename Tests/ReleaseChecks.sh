#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
app=build/Build/Products/Release/MagicEFIPlus.app
bin="$app/Contents/MacOS/MagicEFIPlus"
codesign --verify --deep --strict "$app"
lipo "$bin" -verify_arch x86_64 arm64
"$bin" --test-versions
"$bin" --test-menu
"$bin" --check-locales
"$bin" --test-windows
for marker in 'Toggle(tr("Glass appearance")' 'DriveGlass(enabled: glassRows)' 'if d.isUSB' 'Self.settingsReturn.reopen()' 'Self.settingsReturn.close(' 'Self.isLoginLaunch(NSAppleEventManager' 'LaunchCredits.current?.show(replay:true)' 'MantaIcon.artwork' '.help(tr("Unmount EFI"))' 'updates.checkIfDue()' 'CreditManta(atLaunch: true)' 'Label(tr("Unmount EFI"), systemImage: "eject.fill")' '.foregroundColor: NSColor.systemRed' '.contextMenu { actions(d) }'; do
    grep -Fq "$marker" Sources/MagicEFIPlus.swift || { echo "Missing integration: $marker"; exit 1; }
done
for f in Languages/*.lproj/Localizable.strings; do grep -q '^"Glass appearance"' "$f"; done
for f in Icons/*.png; do test -s "$app/Contents/Resources/${f##*/}"; done
echo "PASS: menu integration and artwork checks"
