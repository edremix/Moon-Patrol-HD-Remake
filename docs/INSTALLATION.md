# Windows installation — current 1.4.0 portable and legacy 1.1.0 installer

## Current portable release (1.4.0)

Download `Moon-Patrol-HD-1.4.0-Windows-x64.zip` from [v1.4.0](https://github.com/edremix/Moon-Patrol-HD-Remake/releases/tag/v1.4.0), verify `SHA256SUMS-1.4.0.txt`, extract to a writable folder and run `Moon-Patrol.exe`, or use [RecompLauncher Easy Setup](RECOMPLAUNCHER.md). Supply your own matching `mpatrol.zip`. No setup EXE is included in this release. Back up saves before changing installations.

## Earlier standalone installer (1.1.0, historical)

Moon Patrol HD Remake Arcade PC-Port by edremix

This document covers Windows. For the APK in the same release, see [Android installation](ANDROID-INSTALLATION.md).

1. Download the ROM-import setup EXE from [v1.1.0](https://github.com/edremix/Moon-Patrol-HD-Remake/releases/tag/v1.1.0-rom-import). Check its SHA-256 against SHA256SUMS.txt.
2. Have your own matching original mpatrol.zip ready. Other ROM sets/clones are not interchangeable. Matching repacked ZIPs are accepted.
3. Close the game, start setup and select a dedicated empty folder or a previous setup-created installation. Allow about 1 GB free during installation/update.
4. Browse to your archive. Setup verifies expected entry names, lengths and SHA-1 values; it rejects corrupt, mismatched and duplicate entries.
5. Choose shortcuts and click Install. Graphics and course data are decoded; six music tracks are rendered offline. Wait until setup finishes.
6. Setup installs the native executable and generated GameData. It retains a copy at ROMs/mpatrol.zip and removes its temporary import tools before committing the installation.

The selected original archive is never changed or moved. No ROM or generated original assets are bundled in the download. The installer includes newly drawn HD assets plus temporary offline tools and their notices. No network download or emulation is required by the installed game.

Run Uninstall.exe or use Windows Installed apps to remove unchanged installed files. Modified/untracked files and external save states are preserved. Setup stages writes and attempts rollback on copying errors, but is not guaranteed crash-safe under forced termination.

