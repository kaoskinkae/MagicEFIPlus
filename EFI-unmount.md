# When macOS says “Volume EFI failed to unmount”

In MagicEFI Plus 0.8.20 (build 36), clicking the red eject button left the EFI partition of a SanDisk SSD mounted. The same request failed in macOS Disk Utility’s command-line tool, `diskutil`, with the volume busy.

![Actual alert for the SanDisk EFI on disk3s1](Screenshots/EFI-unmount.png)

## What changed since 0.8.19?

Version 0.8.20 added a visible eject button next to Finder and checks the result after unmounting. Earlier versions used the same normal unmount command. We found no evidence that the new button caused this failure.

<img src="Screenshots/Drives.png" width="350" alt="Example menu with red eject buttons beside the Finder icons">

*Example menu. Disk identifiers vary. In the actual alert above, the SanDisk EFI was disk3s1.*

## What worked on this Mac

Spotlight still had files open in the EFI partition’s index. Disabling indexing and search for that EFI alone left one index file open. Restarting the Spotlight process holding it (`mds_stores`) released the file. A normal unmount then succeeded. We mounted the partition again and verified a second normal unmount. Indexing remained disabled on that EFI.

## If you see this alert

1. Save your changes, finish any copies or backups, and close files and Finder windows using the EFI.
2. Check the drive name and retry the red eject button. Avoid forcing an unmount while files may be in use.
3. If it persists, check which process is using the volume before changing Spotlight settings. Other processes can cause the same alert. [Report the issue](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) with your macOS and app versions and the exact message. Remove personal identifiers from screenshots.

This was a local fix. No app update is required for this case.
