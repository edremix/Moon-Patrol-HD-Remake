# Moon Patrol HD Remake

**Moon Patrol HD Remake Arcade PC-Port by edremix**

An unofficial native Godot remake with HD/pixel views, original-data course playback, gamepad controls, rewind and persistent save states.

## ROM-import edition only

This repository and its release contain **no ROM archive, original pixel atlases/backgrounds, extracted original course JSON or rendered original music**. Bring your own matching original Irem mpatrol.zip. The installer validates its files and generates those assets locally. New HD artwork, application icons and the open-font atlas are included.

Download **Moon-Patrol-HD-1.1.0-ROM-Import-Setup.exe** from [Releases](https://github.com/edremix/Moon-Patrol-HD-Remake/releases). Windows 10/11 x64, OpenGL 3.3 and .NET Framework 4.5+ are required. The installer is unsigned. It installs for the current user without administrator privileges and does not download anything during setup.

The source ROM is never modified. Generated assets and the copied archive stay on your computer; do not commit or upload them. Temporary Node.js/FBNeo helpers render audio during installation and are removed from the installed game directory. **Gameplay remains native: no emulator runs inside the game.** Third-party import-tool licenses are supplied verbatim.

The existing Android APK and ready-to-play portable Windows builds are deliberately **not published here** because they contain original-derived assets. There is no ROM-free Android release in this repository.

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

- [Installation](docs/INSTALLATION.md) and [first-run setup](docs/SETUP.md)
- [Build instructions](docs/BUILD.md)
- [ROM-free publication policy](docs/ROM-FREE-POLICY.md)
- [Third-party notices](THIRD-PARTY-NOTICES.md)

The ROM-dependent reference trace and test recordings from private development are not distributed. Course, control, rewind and save tests can run after you generate GameData locally; the public tests do not include an original execution-trace fixture. Some gameplay/AI details are simplified. Known low-priority Godot shutdown resource warnings remain.

## Attribution and rights

Moon Patrol and original game material belong to their respective rights holders. This unofficial project is not affiliated with them. No original game content is licensed by this repository. No blanket license for the project code or artwork has been selected; third-party components retain their own licenses. Removing ROM files does not constitute a commercial or redistribution-rights clearance.
