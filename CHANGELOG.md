# MagicEFI Plus release notes

## 0.8.25 — EFI mount history

- Right-click a drive and choose **EFI mount history** to see mounts, read-only mounts and unmounts with dates and times, newest first.
- MagicEFI Plus keeps the last 100 operations per EFI partition on your Mac. Nothing is written to the EFI for history.
- Recording starts with this update and covers operations performed in MagicEFI Plus. Cancelled requests and failed disk operations are excluded.

## 0.8.24 — Retry an EFI unmount blocked by Spotlight

- A localized alert identifies the affected drive when macOS reports a Spotlight process blocking the unmount.
- Choose Retry unmount or Leave mounted. Each retry checks the device identifier, partition UUID and mount point before requesting a normal unmount.
- The retry does not stop Spotlight or change indexing settings.

## 0.8.23 — OpenCore 1.0.9 X64 detection

- Recognize the official OpenCore 1.0.9 X64 RELEASE binary on mounted EFI partitions.
- Show a non-interactive orange notice only when a newer stable OpenCore version is available. Unknown builds keep the plain OpenCore label.
- No OpenCore downloads, installation or changes to boot files.

## 0.8.22 — Redesigned update window

- Compare installed and available builds above a scrollable history of changes.
- Skip a build, ask for a reminder in 24 hours or install immediately. Manual checks still show skipped builds.
- Optionally enable automatic download and installation of future updates. This is off by default.

## 0.8.21 — Spotlight protection and release history

- In Settings, enable Protect EFIs from Spotlight to disable indexing and search when mounting an EFI for writing. The option is off by default. It skips read-only mounts. Switching it off leaves existing exclusions in place.
- Open Updates and history to compare installed and published builds and read changes grouped by version, even when the app is up to date.

## 0.8.20 — One-click updates and a visible EFI unmount button

MagicEFI Plus checks for new releases at launch, every 15 minutes and when reopening the menu after at least a minute. Choose Update now once to download, verify, install and relaunch. The app waits for active EFI operations and uses temporary storage instead of Downloads.

Click the red eject button next to Finder to unmount an EFI without ejecting the entire disk. Click the new manta icon in Settings to replay the launch credits. The same artwork appears at startup when credits are enabled.

## 0.8.19 — Detect newer builds of the same version

The update dialog now shows the installed and published versions with their build numbers. MagicEFI Plus detects a higher build even when the version number stays the same. It checks the downloaded package against the published digest and verifies the build before installation.

## 0.8.18 — Update and relaunch with one confirmation

The new manta ray appears in the app icon, menu bar and launch credits. For future releases, review GitHub release notes in the app and choose Update now or Later. After approval, MagicEFI Plus verifies the download, waits for EFI operations to finish, installs the update and reopens automatically. Users on 0.8.17 can use the existing Install and relaunch button to get this version.

## 0.8.17 — Stable startup disk icon

MagicEFI Plus now waits for APFS detection before showing the drive list. The active macOS drive keeps its green icon when you open the app or refresh the list.

## 0.8.16 — Install and relaunch

MagicEFI Plus checks for stable releases at launch and every 24 hours. Automatic ZIP downloads are optional. For future updates, choose Install and relaunch in a writable location. The app keeps the previous copy for recovery. No macOS logout is required. Install 0.8.16 manually when upgrading from 0.8.15 or earlier.

## 0.8.15 — Direct update downloads

Starting with 0.8.15, click the update banner or notification to download the universal ZIP directly to Downloads. MagicEFI Plus checks its size and SHA-256 digest and preserves existing files. Installation remains manual. Earlier versions still open GitHub for this update.

## 0.8.14 — Identify the Mac model on each EFI

Mount an internal or USB EFI to see the configured SMBIOS model beside OpenCore. In the example below, both drives use OpenCore 1.0.8, but the internal SanDisk uses iMac19,1 and the USB stick uses iMac17,1.

The app reads SystemProductName from EFI/OC/config.plist without changing it. The model describes the configuration on that partition, not necessarily the running Mac. No serial numbers are displayed. When a partition UUID is available, the last model can appear as cached after unmounting. Remount to refresh it. Missing or invalid models leave the original bootloader label intact.

## 0.8.13 — Stable build 28

- Turn on **Glass appearance** in Settings for translucent drive rows. Classic is the default. Older systems use a material background. Reduce Transparency takes priority.
- USB drives have a small badge next to the model. The icon size stays the same.
- Close Settings and reopen the menu within ten seconds to resume. After ten seconds the menu opens on Drives. Settings stays open while you use it.
- Optional desktop credits appear only at macOS login. The manta ray swims once after a seven-second delay. The panel closes after ten seconds. Opening the app manually skips the credits.
- Right-click a mounted EFI to find the red **⏏ Unmount EFI** command. The Finder shortcut stays on the row. This does not eject the entire device.

## 0.8.13

Right-click a mounted EFI and choose the red **⏏ Unmount EFI** command. The drive row keeps the Finder shortcut. This unmounts only the EFI partition and does not eject the entire drive.

## 0.8.12

Optional animated desktop credits appear seven seconds after launch and close after ten seconds.

## 0.8.11 — Stable release

Fix Windows drive icons when a third-party NTFS driver reports UFSD_NTFS. Detection uses filesystem metadata and Windows installation or recovery evidence on the same drive. No additional mounts or disk queries are required. Thanks to kgp for confirming the fix on a Samsung 840 EVO.

## 0.8.10 — Stable release

A small orange dot pulses beside a drive when a newer stable OpenCore or Clover release is available. Hover for the version or click to open the official release page. Reduce Motion keeps the dot steady. Cached entries reflect the last observed version.

Checks use the existing automatic update preference. GitHub receives requests for public release metadata only. Comparison happens locally. No bootloader is downloaded or installed.

## 0.8.9 — Local test build

Generic EFI icons made Linux and Windows drives hard to distinguish. This build uses EFI loader hints when available, adds KGP artwork for Arch, Debian, Fedora, Mint and Ubuntu, and lets you choose an icon manually. A GRUB folder is a hint, not proof of the installed distribution. Shared or ambiguous Linux setups can use Tux.

The existing status line shows known OpenCore X64 release versions (1.0.5–1.0.8) and readable Clover revisions. Mount the EFI once to read the files. A cached label reflects a previous scan. No boot files are changed.
## 0.8.8 — Local test build

A cached APFS icon could hide a macOS installation after a drive was repurposed. Compact scans now recheck APFS system volumes. A macOS volume can be identified even when its version is unavailable.

Linux partition types now use KGP’s Tux artwork. Windows recovery partitions provide an additional detection hint. Right-click a drive and choose Drive icons to override artwork for that EFI partition or return to Automatic. The override changes only the icon.

Drive information separates EFI free space from available APFS container space and supported mounted data volumes. Shared APFS capacity is reported per container.


## 0.8.7

### Why this update was needed

With drive details off, version 0.8.6 only displayed icons saved by a previous detailed scan. On another Mac or in a new user account, all drives could show the same silver EFI icon.

### What changed

- Compact mode now lists drives immediately, identifies missing icons in the background and saves recognized icons for future scans. No need to turn on Show drive details.
- Unrecognized drives keep the generic EFI icon. Enable details to refresh the current macOS startup volume highlight.
- The footer now shows the copyright notice without the EFI drive count.

## Baseline through 0.8.6

The original stable series introduced the compact menu bar drive list, EFI mounting and unmounting, drive artwork, localized settings, launch at login and update checks. See the README for current platform limitations.
