# Android setup, controls and optional music

Moon Patrol HD Remake Arcade PC-Port by edremix

## First start and later imports

Import your own original Irem **mpatrol.zip** as described in [Android installation](ANDROID-INSTALLATION.md). **CONTINUE TO GAME** becomes available after a successful ROM import. Wrong names/checksums, encrypted entries, oversized archives and unsafe ZIP paths are rejected. The decoder runs on a worker thread while the menu stays responsive.

To reopen the import screen, tap **ROM / MUSIC** at the top right of the title screen, press **I** on a connected keyboard, or press gamepad **Back/Select**. Import settings return you to the title screen. **OPEN-SOURCE NOTICES** shows the included Godot and font licenses.

## Optional original soundtrack

Android directly decodes the ROM's graphics/course data, but has no built-in renderer for its original sound program. Music is not supplied with the APK. For the six original tracks:

1. Install the ROM-import Windows edition with your own matching ROM and wait for setup to generate **GameData/music**.
2. In Windows File Explorer, open that music folder, select only these six WAVs, and use **Compress to ZIP file** (or **Send to > Compressed (zipped) folder** on older Windows): **main_theme.wav**, **game_start.wav**, **stage_clear.wav**, **course_clear.wav**, **game_over.wav**, **life_lost.wav**. A ZIP containing a **music/** folder with those six files is also accepted.
3. Alternatively, with Node.js available and this source repository downloaded, run:

       node tools/pack-android-music.cjs "PATH-TO-INSTALLED-GameData" "PATH-TO-PRIVATE-MUSIC.zip"

   This helper verifies the WAVs against the Windows-generated asset index. Its output is for your own transfer only, never for a public release.
4. Copy that private ZIP to your Android device. On the import screen choose **IMPORT OPTIONAL MUSIC ZIP**, select it in Android Files, wait for **Music imported**, then choose **CONTINUE TO GAME**.

The importer accepts only the expected PCM stereo 44.1 kHz/16-bit WAV layout for all six tracks. ZIPs are limited to 64 MiB total and 16 MiB per file. The app copies the six WAVs into its private storage and resumes them through native audio playback. Without this optional step, gameplay and synthesized sound effects still work. Do not upload the WAVs, music ZIP, ROM or generated data to GitHub.

## Touch and Bluetooth gamepads

The display runs in landscape, preserving the game's proportions. On-screen **L/R**, **JUMP**, **FIRE** and **RWND** controls support simultaneous touches. Tap to start; use **SAV** for the three-slot save menu. Hold **RWND** to rewind up to 15 seconds.

Pair your compatible controller in Android's Bluetooth settings before opening the game. The app uses the controller already connected to Android, without performing Bluetooth pairing itself. Left stick/D-pad moves; **A/B** jumps; **X/RB/RT** fires; **Y** rewinds during play; **Start** opens the pause/save menu; right-stick click switches HD/pixel mode; **LB** mutes. In the save menu, left/right selects a slot, **X** saves and **Y** loads. **A** activates a row and **B/Start** returns. Physical button labels may vary; positions follow the Xbox layout.

Open **CONTROLS** from the pause menu to remap keyboard keys, gamepad buttons or axes. **G** and **V** provide auto fire and faster turbo fire by default, and can be assigned to gamepad inputs. The display setting supports Auto, 4:3, 16:9, 21:9 and 32:9 framing without stretching; Android keeps its native output resolution and letterboxes the selected format when needed.

Controller disconnection or losing app focus pauses play. Save slots survive app restarts, but clearing Android app storage or uninstalling removes them. Imported original music is also needed to hear it after loading an older save.

## Troubleshooting

- **Cannot copy the selected ZIP:** download it locally, check free space, and select it through Android Files. The app does not need an all-files storage permission.
- **ROM checksum mismatch/missing file:** use the original Irem set; clones and renamed unrelated files are not accepted.
- **No original music:** import the six-track ZIP separately. Importing mpatrol.zip alone does not produce music on Android.
- **No controller response:** confirm Android recognizes the controller in system settings, then reconnect or restart the app. Actual Bluetooth behavior depends on your device/controller and has not yet been tested on a physical handset for this build.
