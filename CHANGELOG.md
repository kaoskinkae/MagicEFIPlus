# MagicEFI Plus release notes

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
