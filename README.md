![MagicEFI Plus by kaoskinkae](Screenshots/Header.png)

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · [🇷🇺 Русский](README.ru.md) · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.24

Manage internal and USB EFI partitions from the macOS menu bar.

[![Download the universal app](Screenshots/Download-en.svg)](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.24/MagicEFIPlus-0.8.24-build40-Universal.zip)

[Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.24/MagicEFIPlus-0.8.24-Source.zip) · [Changelog](CHANGELOG.md) · [Report a bug](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · [InsanelyMac](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/)

**New in 0.8.24** · When Spotlight blocks an EFI unmount, the alert identifies the drive. Choose **Retry unmount** after a few seconds or **Leave mounted**. MagicEFI Plus checks the partition again before retrying and never forces an unmount.

MagicEFI Plus recognizes the official OpenCore 1.0.9 X64 RELEASE binary. An orange notice appears on a mounted EFI only when a newer stable OpenCore version is available. MagicEFI Plus does not download or install OpenCore.

Open **Updates and history** in Settings to review changes by version, skip a build, ask for a reminder in 24 hours or install now. Automatic installation of future updates is optional.

Optional Spotlight protection disables indexing and search on each EFI mounted for writing. It is off by default. Existing exclusions persist after you switch it off.

**[EFI failed to unmount? See the Spotlight case and screenshots](EFI-unmount.md)**

**[Compare EFI mounting tools →](COMPARISON.md)**

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="24" height="24" align="middle" alt="SwiftUI"> <strong>Built with SwiftUI</strong></a> · macOS 13.5+ · Intel / Apple Silicon

![Internal and USB EFI partitions with different SMBIOS models](Screenshots/SMBIOS.png)

## Getting started

Quit any earlier copy. Unzip the app, move it to Applications and click the manta ray in the menu bar. Click the gear to choose your language, enable launch at login, or switch between compact and detailed drive information.

Click the red **⏏** beside the Finder button to unmount just that EFI partition. The same command is available by right-clicking the drive. Eject the whole device separately before unplugging it.

Designed primarily for Hackintosh and Intel Macs. App launch has been confirmed on Apple Silicon. External EFI detection there still needs testing. The app is ad hoc signed and has not been notarized. If Gatekeeper blocks it, keep your security settings in place and build locally with Xcode.

## Updates

MagicEFI Plus checks at launch, every 15 minutes and when you open the menu after at least a minute since the last check. Choose **Update now** to download, verify, install and reopen the app. It waits for active EFI operations and keeps the previous copy for recovery. The download stays in a temporary folder. **Later** postpones the automatic reminder for that build for 24 hours in the current session. You can still update from the menu. The app folder must be writable.

**Try the new manta.** Click the icon in Settings to replay the credits at any time. To check for updates manually, choose **Settings → Check for updates**. The number in parentheses is the build. If you are on 0.8.15 or earlier, install the universal ZIP manually.

<img src="Screenshots/UpdateGuide.png" width="448" alt="Example version check and update steps">

<details>
<summary>Drives, OpenCore and backups</summary>

Mount an internal or USB EFI to see the configured SMBIOS model beside OpenCore. In the screenshot above, both drives use OpenCore 1.0.8, but the internal SanDisk uses iMac19,1 and the USB stick uses iMac17,1.

The app reads SystemProductName from EFI/OC/config.plist without changing it. The model describes the configuration on that partition, not necessarily the running Mac. No serial numbers are displayed. When a partition UUID is available, the last model can appear as cached after unmounting. Remount to refresh it. Missing or invalid models leave the original bootloader label intact.

- Right-click a drive to mount it read-only, mark it as a favorite, copy its identifier or inspect its details. Mounting and unmounting request administrator approval.
- A mounted EFI shows available space. MagicEFI Plus looks for files associated with OpenCore, Clover, Windows Boot Manager, GRUB and rEFInd. A cached OpenCore label reflects a previous detection. Only a separate blue flag indicates a matched boot path.
- Choose **Back up EFI…** and select a folder outside the EFI partition. The app checks ZIP integrity before saving. This is a folder backup, not a disk image. Keep the ZIP private as it may include device identifiers.
- Compact mode shows the drive list first, identifies missing icons in the background and reuses them on later scans. Unrecognized drives keep the generic EFI icon. Turn on **Show drive details** to refresh cached icons and identify the current macOS volume. Some labels are inferred from the volume name.

| Drives | Settings |
| --- | --- |
| ![Drive list with sample disks](Screenshots/Drives.png) | ![Settings and credits](Screenshots/Settings.png) |

Screenshots use sample disks. The interface supports English, Spanish, French, German, Italian, Portuguese, Russian and Simplified Chinese.



</details>

<details>
<summary>Build and tests</summary>

With Xcode 26 installed, open Terminal in the extracted folder containing `build.sh` and run the following commands.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

The universal app is built in `build/Build/Products/Release/`. The Windows detection check uses sample disk layouts.

</details>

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
