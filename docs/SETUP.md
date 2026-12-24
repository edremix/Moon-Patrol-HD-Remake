# First-run setup

Moon Patrol HD Remake Arcade PC-Port by edremix

This document covers Windows. Android controls, first start and optional soundtrack transfer are described in [Android setup](ANDROID-SETUP.md).

Launch the Start-menu/desktop shortcut or Moon-Patrol.exe. The game opens in borderless fullscreen by default. Open **CONTROLS** from the pause menu to choose Auto, 4:3, 16:9, 21:9 or 32:9. The artwork is scaled proportionally and letterboxed when the selected format differs from the display. Resolution presets apply in windowed mode; borderless fullscreen uses the monitor's native output resolution. The Controls panel stays centered in a 4:3 layout on every monitor. F11 toggles the display mode; H switches HD/original-art graphics; M mutes sound.

Left/right or A/D moves, Space/Z/Up jumps, X/Ctrl fires on a fresh press, and holding Y rewinds up to 15 seconds. Open **CONTROLS** to remap every action to a keyboard key or gamepad button/axis. **G** is auto fire and **V** is turbo fire by default; hold either to fire continuously, with turbo firing faster. Compatible system-connected gamepads work through normal Windows input. Disconnecting the active controller or losing focus pauses play.

P/Esc, SAV or Start opens the English save menu. Left/right selects slot 1–3; F5/X saves and F9/Y loads. A/Enter activates a menu row; B/Start/Esc returns. Y is rewind during play and Load inside the menu.

States normally live in your Windows profile under AppData/Roaming/Godot/app_userdata/Moon Patrol – Native Remake/states. Keep that directory to preserve slot_1.mps through slot_3.mps. It is outside the installation directory and is not removed by uninstall. Loading discards the previous rewind branch.

If you see ROM IMPORT REQUIRED, GameData is absent or incomplete: rerun setup with the matching original archive. The executable does not recreate original assets from nothing and does not run the ZIP itself.
