# MagicEFI Plus · BETA BETA BETA

[**Download MagicEFI Plus 0.6.2 beta for macOS**](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.6.2-beta/MagicEFIPlus-0.6.2-beta-Universal.zip) · [Release notes](https://github.com/kaoskinkae/MagicEFIPlus/releases/tag/v0.6.2-beta)

A SwiftUI menu bar utility for macOS 13.5 and later. The universal build includes Intel and Apple Silicon code. Unzip the app, launch it and click the manta ray in the menu bar. Click the gear to open Settings.

## Show drive details

**On by default.** Each row shows the drive model, EFI identifier, mount status and available operating system or filesystem details. The app uses artwork from KGP’s Tahoe Drive Icons Pack.

**Switch it off for a faster scan.** Compact mode skips OS and filesystem checks, keeps OpenCore detection and reuses saved drive icons. New drives may show a generic EFI icon until you enable details. Turn details back on to refresh the icons and identify the active macOS volume. The app remembers your choice.

One local scan of five physical drives took 3.50 seconds with details and 2.13 seconds without. Results vary by hardware. All screenshots below use sample drives.

| Details on | Compact mode |
| --- | --- |
| ![Settings with drive details enabled](Screenshots/settings-dark.png) | ![Settings with drive details disabled](Screenshots/fast-settings-dark.png) |
| ![Detailed drive list](Screenshots/disks-dark.png) | ![Compact drive list](Screenshots/compact-dark.png) |
| ![Settings in light mode](Screenshots/settings-light.png) | ![Compact settings in light mode](Screenshots/fast-settings-light.png) |
| ![Drive details in light mode](Screenshots/disks-light.png) | ![Compact list in light mode](Screenshots/compact-light.png) |

## About and credits

Enable **Show credits at launch** for a four-second introduction when you first open the panel. Credits remain available in Settings.

| Light | Dark |
| --- | --- |
| ![Credits in light mode](Screenshots/credits-light.png) | ![Credits in dark mode](Screenshots/credits-dark.png) |

## Testing notes

Intel disk enumeration has been tested. Testing on Apple Silicon hardware and mount/unmount validation are pending. The app is ad hoc signed and not notarized. Start with the drive list. Mounting or unmounting requires administrator approval. Back up your EFI before making changes.

OpenCore means that EFI/OC/OpenCore.efi was detected or previously seen on that partition. It does not identify the active bootloader. OS and filesystem labels are indicative and may reflect only one partition per physical disk.

## Acknowledgements

Independent implementation inspired by [MagicEFI by plvxt](https://www.insanelymac.com/forum/topic/361643-magicefi-manage-your-esp-partitions-like-a-pro-works-on-tahoe/). SwiftUI migration reference: [About This Hack by perez987](https://github.com/perez987/About-This-Hack).

**Drive icons by KGP (kgp-macPro)** from [Tahoe Drive Icons Pack](https://github.com/kgp-macPro/Tahoe-Drive-Icons-Pack). Unmodified artwork under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Non-commercial use. See Credits.txt for the asset list.
