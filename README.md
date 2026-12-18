![MagicEFI Plus by kaoskinkae](Screenshots/Header.png)

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · [🇷🇺 Русский](README.ru.md) · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.15

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="32" height="32" align="middle" alt="SwiftUI"> <strong>Built with SwiftUI</strong></a>

[**Download the universal app**](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Universal.zip) · [**Download the complete Xcode project**](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Source.zip) · [Release notes](https://github.com/kaoskinkae/MagicEFIPlus/releases/tag/v0.8.15)

MagicEFI Plus is a SwiftUI menu bar utility for physical EFI partitions on macOS 13.5 or later. The universal build contains x86_64 and arm64 code. Intel drive listing has been tested. Community members confirmed app launch on Apple Silicon with 0.8.6. External EFI detection on Apple Silicon still needs testing. The app is ad hoc signed and not notarized. If Gatekeeper blocks it, keep your security settings in place and use the Xcode project to build locally.

Right-click a mounted EFI and choose the red **⏏ Unmount EFI** command. The drive row keeps the Finder shortcut. This unmounts only the EFI partition and does not eject the entire drive.

## 0.8.15 — Direct update downloads

Starting with 0.8.15, click the update banner or notification to download the universal ZIP directly to Downloads. MagicEFI Plus checks its size and SHA-256 digest and preserves existing files. Installation remains manual. Earlier versions still open GitHub for this update.

## 0.8.14 — Identify the Mac model on each EFI

Mount an internal or USB EFI to see the configured SMBIOS model beside OpenCore. In the example below, both drives use OpenCore 1.0.8, but the internal SanDisk uses iMac19,1 and the USB stick uses iMac17,1.

The app reads SystemProductName from EFI/OC/config.plist without changing it. The model describes the configuration on that partition, not necessarily the running Mac. No serial numbers are displayed. When a partition UUID is available, the last model can appear as cached after unmounting. Remount to refresh it. Missing or invalid models leave the original bootloader label intact.

![Internal and USB EFI partitions with different SMBIOS models](Screenshots/SMBIOS.png)

## 0.8.13 — Stable build 28

- Turn on **Glass appearance** in Settings for translucent drive rows. Classic is the default. Older systems use a material background. Reduce Transparency takes priority.
- USB drives have a small badge next to the model. The icon size stays the same.
- Close Settings and reopen the menu within ten seconds to resume. After ten seconds the menu opens on Drives. Settings stays open while you use it.
- Optional desktop credits appear only at macOS login. The manta ray swims once after a seven-second delay. The panel closes after ten seconds. Opening the app manually skips the credits.
- Right-click a mounted EFI to find the red **⏏ Unmount EFI** command. The Finder shortcut stays on the row. This does not eject the entire device.

## Source code

Choose **Code → Download ZIP** or [download the main branch](https://github.com/kaoskinkae/MagicEFIPlus/archive/refs/heads/main.zip). Extract the archive and open **MagicEFIPlus-main**. All icons and translations are included.

Browse [the SwiftUI menu and disk detection](Sources/MagicEFIPlus.swift), [EFI inspection and backups](Sources/EFIContents.swift), [translations](Languages), [icons](Icons) and [tests](Tests). Open [MagicEFIPlus.xcodeproj](MagicEFIPlus.xcodeproj) in Xcode, select the MagicEFIPlus scheme and choose **Product → Build**.

## Windows detection in 0.8.11

MagicEFI Plus recognizes UFSD_NTFS and checks for Windows system files or a Windows Recovery partition on the same drive. Thanks to kgp for confirming the Windows icon on a Samsung 840 EVO with its EFI unmounted. Keep Drive icons set to Automatic to use detection.

## Earlier drive icon improvements

Some Linux and Windows drives still showed a generic EFI icon, and a cached APFS icon could hide a macOS installation. This release rechecks APFS system volumes, improves Windows and Linux detection and adds KGP’s Tux, Arch, Debian, Fedora, Mint and Ubuntu icons. Right-click a drive and choose **Drive icons** to override the artwork or restore **Automatic**. A GRUB folder is only a hint about the distribution.

## Mount an EFI to see the bootloader version

The drive row can show **OpenCore 1.0.8** or **Clover r5176** alongside free EFI space. Version detection covers matching official OpenCore X64 RELEASE builds 1.0.5 through 1.0.8 and Clover binaries with a readable revision. Other builds may show only the loader name. After unmounting, a cached label reflects the last scan. Remount to refresh it.

With update checks enabled, a small orange dot pulses when a newer stable bootloader release is available. Hover for the version or click to open the official release page. Reduce Motion keeps the dot steady. MagicEFI Plus never installs bootloader updates. Drive information also distinguishes EFI space from available APFS container or supported mounted volume space.

## Getting started

Quit any earlier copy. Unzip the app, move it to Applications and click the manta ray in the menu bar. Click the gear to choose your language, enable launch at login, or switch between compact and detailed drive information.

| Drives | Settings |
| --- | --- |
| ![Drive list with sample disks](Screenshots/Drives.png) | ![Settings and credits](Screenshots/Settings.png) |

Screenshots use sample disks. The interface supports English, Spanish, French, German, Italian, Portuguese, Russian and Simplified Chinese.

## Working with EFI partitions

- Right-click a drive to mount it read-only, mark it as a favorite, copy its identifier or inspect its details. Mounting and unmounting request administrator approval.
- A mounted EFI shows available space. MagicEFI Plus looks for files associated with OpenCore, Clover, Windows Boot Manager, GRUB and rEFInd. A cached OpenCore label reflects a previous detection. Only a separate blue flag indicates a matched boot path.
- Choose **Back up EFI…** and select a folder outside the EFI partition. The app checks ZIP integrity before saving. This is a folder backup, not a disk image. Keep the ZIP private as it may include device identifiers.
- Compact mode shows the drive list first, identifies missing icons in the background and reuses them on later scans. Unrecognized drives keep the generic EFI icon. Turn on **Show drive details** to refresh cached icons and identify the current macOS volume. Some labels are inferred from the volume name.

## Updates

With **Launch at login** enabled, the app starts when you sign in. **Check for updates at launch** is on by default and checks public GitHub releases in the background on every launch. The app can retry if the network is unavailable. It sends no drive inventory. A newer stable release appears in the panel. If you allow notifications, macOS can also alert you once per new version. Click to review the release and download it manually.

## Build and tests

With Xcode 26 installed, open Terminal in the extracted folder containing `build.sh` and run the following commands.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

The universal app is built in `build/Build/Products/Release/`. The Windows detection check uses sample disk layouts.

Run the fixture tests with `swiftc Sources/EFIContents.swift Tests/EFIContentsTests.swift -o /tmp/MagicEFIPlusTests && /tmp/MagicEFIPlusTests`. The tests use temporary sample folders and do not mount partitions.

[View the drive icon gallery](Icons/README.md)

## Contributors · 3

| | Contributor | Contribution |
|:---:|:---|:---|
| <a href="https://github.com/kaoskinkae"><img src="https://github.com/kaoskinkae.png?size=96" width="44" height="44" alt=""></a> | **[kaoskinkae](https://github.com/kaoskinkae)** | Created MagicEFI Plus, designed the interface and tested it on real hardware. |
| <a href="https://github.com/kgp-macPro"><img src="https://github.com/kgp-macPro.png?size=96" width="44" height="44" alt=""></a> | **[KGP](https://github.com/kgp-macPro)** | Designed the drive icons in the [Tahoe Drive Icons Pack](https://github.com/kgp-macPro/Tahoe-Drive-Icons-Pack). |
| <a href="https://openai.com/codex/"><img src="https://github.com/openai.png?size=96" width="44" height="44" alt="OpenAI"></a> | **[OpenAI Codex](https://openai.com/codex/)** | AI coding assistant used for SwiftUI development, debugging and automated tests. |

## Original idea

Special thanks to **[plvxt](https://plvxt.github.io/magicefi/)** for the original idea and for creating **MagicEFI**, the app that inspired MagicEFI Plus. MagicEFI Plus was built independently in SwiftUI and includes no code or artwork from the original app.

## Licensing

The [MIT license](LICENSE) covers the original MagicEFI Plus source code, tests and build scripts. Artwork and screenshots are excluded. The drive icons by KGP are provided under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). See [Credits.txt](Credits.txt) for individual files and attribution.
