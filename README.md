# Moon Patrol HD Remake

<a href="https://recomplauncher.com/game/moon-patrol-hd-remake"><picture><source media="(prefers-color-scheme: dark)" srcset="https://recomplauncher.com/assets/press/launcher/badge-light.svg"><img alt="Get it on RecompLauncher" src="https://recomplauncher.com/assets/press/launcher/badge-dark.svg" height="48"></picture></a>

**Moon Patrol HD Remake Arcade PC-Port by edremix**

**Latest release: 1.4.0 for Windows and Android.** Both ROM-free packages use the same gameplay source. The Windows launcher imports your own `mpatrol.zip` and generates the soundtrack locally; Android accepts a private music transfer from your Windows import. Download both from the [joint v1.4.0 release](https://github.com/edremix/Moon-Patrol-HD-Remake/releases/tag/v1.4.0).

An unofficial native Godot remake with HD/pixel views, original-data course playback, gamepad controls, rewind and persistent save states.

<a href="https://www.buymeacoffee.com/edremix" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me a Coffee" style="height: 60px !important;width: 217px !important;" ></a>

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/J3J51IXR7B)

Windows 1.1.4 hardens the offline import tools and verifies packaged dependencies. The exact published ZIP was scanned by VirusTotal (0/66); the starter has 2/67 detections and the audio importer 1/67. See the release notes for exact report links and [Windows security review](docs/WINDOWS-SECURITY.md) for implementation details. These scan observations do not constitute listing approval.

## Windows 1.2.0: arcade-inspired achievements

Windows 1.2.0 replaces the preliminary 15-goal list with 26 goals inspired by PaulGoesDEV’s [Moon Patrol RetroAchievements set](https://retroachievements.org/game/15659). Score-based extra lives now follow 10,000/30,000/50,000, course-completion extra lives are removed, and sector labels are consistent. The violet-interceptor goal is adapted to the remake; the 058 target means displayed 058 or less. See [the full mapping, fairness rules and migration notes](docs/ACHIEVEMENTS.md). The joint 1.4.0 release contains the current Windows and Android packages; Android still needs physical-device testing. No new VirusTotal scan is claimed for 1.4.0.

## Platform release policy

**1.4.0:** aspect-ratio presets, clearer high-resolution sci-fi text, separate auto-fire/turbo-fire bindings, improved suspension and explosions, and the repaired Windows soundtrack path are included. See [controls, cloud mapping and upgrade notes](docs/CONTROLS-AND-CLOUD.md). Android cloud validation remains pending. Own application code is GPL-3.0-only; see LICENSE-SCOPE.md.

Windows and Android always use the same release version and shared gameplay source. Publish both packages together for each update; the source audit rejects mismatched version settings. Platform-specific integration remains explicit: RecompLauncher hosted achievement transport is Windows-only; Android uses touch controls and optional private music import. Android 1.4.0 includes the shared graphics, controls and gameplay updates. Physical-device validation remains pending.

## RecompLauncher / portable play

Use your own original Irem **mpatrol.zip** with the **Windows-x64.zip** portable build. Easy Setup verifies and imports it locally, then Play starts the native game. The separate setup EXE is a legacy v1.1.0 standalone installer; v1.4.0 ships a portable ZIP and Android APK. See [launcher support, build and test status](docs/RECOMPLAUNCHER.md). The portable ZIP with its root launcher descriptor is available in the [joint v1.4.0 release](https://github.com/edremix/Moon-Patrol-HD-Remake/releases/tag/v1.4.0).

## ROM-import edition only

Windows 1.4.0 includes a Recomp Achievements client, 26 arcade-inspired achievements and a current-run score leaderboard. Rewind and loaded states are Casual. Hosted achievements still require activation in the Developer Hub; this does not add Android achievements. See [integration, list preparation and tests](docs/ACHIEVEMENTS.md).

This repository and its release contain **no ROM archive, original pixel atlases/backgrounds, extracted original course JSON or rendered original music**. Bring your own matching original Irem mpatrol.zip. Windows setup and the Android first-run importer validate its files and generate graphics/course data locally. Windows also renders music; Android can import a private music ZIP from that installation. New HD artwork, application icons and the open-font atlas are included.

The earlier standalone **Moon-Patrol-HD-1.1.0-ROM-Import-Setup.exe** remains available in [v1.1.0](https://github.com/edremix/Moon-Patrol-HD-Remake/releases/tag/v1.1.0-rom-import). For portable/RecompLauncher play, download the **Windows-x64.zip** from [v1.4.0](https://github.com/edremix/Moon-Patrol-HD-Remake/releases/tag/v1.4.0). Windows 10/11 x64, OpenGL 3.3 and .NET Framework 4.5+ are required. The installer is unsigned. It installs for the current user without administrator privileges and does not download anything during setup.

The source ROM is never modified. Generated assets and the copied archive stay on your computer; do not commit or upload them. The standalone installer uses temporary Node.js/FBNeo audio helpers and removes them after setup. The portable ZIP retains its import helpers for later content rebuilds; they run only during preparation. **Gameplay remains native: no emulator runs inside the game.** Third-party import-tool licenses are supplied verbatim.

The [joint v1.4.0 release](https://github.com/edremix/Moon-Patrol-HD-Remake/releases/tag/v1.4.0) also includes **Moon-Patrol-HD-1.4.0-Android-ROM-Import.apk** (Android 7.0/API 24+, ARMv7/ARM64, OpenGL ES 3). It asks for your own ROM at first launch. Read [Android installation](docs/ANDROID-INSTALLATION.md) and [Android setup and optional music](docs/ANDROID-SETUP.md). The APK contains no ROM or generated original graphics, course tables or soundtrack. Earlier ready-to-play APKs/portable builds remain excluded. Android remains a preview: importer/gameplay/package checks passed locally, but the document picker and Bluetooth controller flow have not been tested on a physical Android device.

## What is new in the HD version?

**Moon Patrol HD Remake Arcade PC-Port by edremix** rebuilds the arcade game as a native Godot game and adds modern presentation, controls and convenience features.

### Graphics and display

- New high-resolution artwork for the rover, UFOs, rocks, sky, mountains and hills, with layered scrolling scenery and a clearer HD interface.
- Switch between HD artwork and the imported original pixel graphics during play with **H** or the right-stick button.
- Borderless fullscreen by default, with selectable **4:3, 16:9, 21:9 and 32:9** framing. The scene keeps its proportions and uses centered bars when the chosen format does not match the display. Windowed mode offers matching resolution presets; fullscreen uses the display's native output resolution.
- A centered, compact 4:3 controls panel stays the same shape on ultrawide displays. HUD, menus and prompts use bold Oxanium lettering with a dark bevel and cyan depth shadow.
- New Windows and Android application icons.

### Courses and arcade behavior

- Reworked the initially repetitive sections around the original course data, rather than repeating one generic obstacle pattern.
- Both original courses and the A–Z checkpoint progression, including section-specific holes, rocks, mines, slopes, rolling boulders and aerial attacks.
- Native movement rules translated from the original code, including acceleration, road scrolling and speed-dependent jumping.
- Original-style firing limits and shot timing, checkpoint restarts, lives, scoring and stage transitions.
- This is an unofficial remake, not a cycle-accurate reproduction: some enemy behavior, collision and gameplay details remain simplified.

### Music and controls

- Original soundtrack and game-event music: game start, main theme, stage clear, life lost, game over and course clear. Windows generates these locally from your ROM; Android imports them optionally from your own Windows installation. The Android ROM decoder itself does not render the soundtrack.
- Remappable keyboard/gamepad buttons and axes, including movement, jump, fire, rewind, menus, save/load, mute, graphics, auto fire and turbo fire.
- Hold **G** for auto fire or **V** for faster turbo fire by default; either action can be rebound independently on keyboard or gamepad.
- Automatic pause when the game loses focus or the active controller disconnects.

### Rewind and save states

- Hold **Y** on the keyboard or gamepad to rewind up to **15 seconds**, then release it to continue from the restored moment.
- Rewind restores the gameplay state and resumes music from the corresponding saved position.
- **Three persistent save-state slots**, with keyboard and gamepad menu controls. Save with **F5**, load with **F9**, or use the English save menu.
- Save states survive restarting the game and are stored separately from the installation. In the save menu, gamepad **Y loads a slot**; during play, it rewinds.

### Android work and public release scope

The Android ROM-import preview implements proportional landscape display, on-screen multitouch controls (including rewind), compatible system-paired Bluetooth gamepads and three persistent save slots. Its first-run screen opens Android's document picker, verifies the original Irem ZIP, and creates graphics and both courses in app-private storage. It needs no Internet or broad storage permissions. Use **ROM / MUSIC** on the title screen (or gamepad Back/Select) to reopen import settings. Without the optional music ZIP, the game has sound effects but no original soundtrack.

The current portable Windows edition uses a ROM-selection launcher, validates the supplied archive and generates assets locally. The earlier standalone installer provides Start-menu/desktop shortcuts. The guides, checksums and screenshots document both routes. Setup works offline and installs for the current user without administrator privileges. The ROM archive and generated original assets are excluded from GitHub, with an automated repository check.

**No emulator runs during gameplay.** Temporary Node.js/FBNeo tools are used only to generate audio during installation and are removed afterwards.

## Screenshots

Native HD/interface screenshots rendered with a locally supplied ROM. The ROM and generated GameData are not included in the repository or download.

### Title screen
![Title screen](docs/screenshots/title.png)

### Opening section
![Opening section](docs/screenshots/opening.png)

### Minefield
![Minefield](docs/screenshots/minefield.png)

### Slopes and rolling boulders
![Slopes](docs/screenshots/slopes.png)

### English save-state menu
![Save states](docs/screenshots/save-states.png)

### ROM-import setup
![ROM import installer](docs/screenshots/installer.png)

## Controls

| Action | Keyboard | Gamepad (Xbox positions) |
|---|---|---|
| Start | Enter | Start or A/B |
| Move | Left/right or A/D | Left stick/D-pad |
| Jump | Space/Z/Up | A/B or D-pad up |
| Fire | X/Ctrl, press again for each shot | X/RB/RT |
| Rewind | Hold Y | Hold Y |
| Pause/save menu | P/Esc or SAV | Start; LS also opens at the title |
| Save/load | F5/F9 | X/Y in the menu |
| Fullscreen | F11 | — |
| HD/pixel mode | H | RS |
| Mute | M | LB |

Three save slots remain compatible with the earlier 0.7+ builds. Windows panorama preserves proportions on 16:9, 21:9 and 32:9 displays; added scenery does not expand the original action area.

## Documentation and source

- [Windows installation](docs/INSTALLATION.md) and [Windows setup](docs/SETUP.md)
- [Android installation](docs/ANDROID-INSTALLATION.md) and [Android setup/music](docs/ANDROID-SETUP.md)
- [Build instructions](docs/BUILD.md)
- [ROM-free publication policy](docs/ROM-FREE-POLICY.md)
- [Third-party notices](THIRD-PARTY-NOTICES.md)

The ROM-dependent reference trace and test recordings from private development are not distributed. Course, control, rewind and save tests can run after you generate GameData locally; the public tests do not include an original execution-trace fixture. Some gameplay/AI details are simplified. Known low-priority Godot shutdown resource warnings remain.

## Attribution and rights

Moon Patrol and original game material belong to their respective rights holders. This unofficial project is not affiliated with them. No original game content is licensed by this repository. Own application code is GPL-3.0-only; see LICENSE and LICENSE-SCOPE.md. Artwork is outside that code-license grant, and third-party components retain their own licenses. Removing ROM files does not constitute a commercial or redistribution-rights clearance.
