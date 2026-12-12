# Controls, verified copies and Android saves — 1.3.0

Moon Patrol HD Remake Arcade PC-Port by edremix

## Controller play

Open the pause/save menu with Start (Options on PlayStation), P/Escape, or the touch SAV target. Choose **CONTROLS** to bind keyboard keys, controller buttons or axis directions. Choose a keyboard/controller chip, then press the desired input. Escape cancels capture. Reset restores the defaults. Standard D-pad/left-stick menu navigation, south-face confirm and east-face back remain available so a bad gameplay binding does not lock the player out. Choose **QUIT GAME**, then confirm; cancellation is selected initially. High score/settings are flushed on exit. Save the current run in a slot before quitting if it should be resumed.

Bindings are in **settings/controls.cfg**. The stick deadzone is adjustable from 5% to 50%. Button labels can be automatic, Xbox, PlayStation, Switch or generic. Automatic uses the active device's name, then RECOMPLAUNCHER_PAD; labels refer to physical button positions. Both platforms use the same binding implementation. Godot 4.5.1 already uses SDL3 for desktop gamepads; Android uses Godot's Android controller backend. Remapping provides a fallback for unusual button/axis arrangements. This is not a claim that every physical controller has been tested. Gyro, touchpad aiming, steering-wheel force feedback and a new Android SDL backend are not added.

## Checks the player's copy

The named game input now declares one documented **dumps** entry: size **24120**, CRC32 **b4338806**, a locally verified original Irem mpatrol.zip archive variant. It was checked read-only with **tools/inspect-verified-copy.cjs**: every expected entry matched the existing ROM manifest's size and SHA-1. No archive or ROM bytes are published. This is a verified project reference, not a claim of canonical No-Intro/Redump ZIP packaging.

The launcher can recognize this exact archive before setup. A differently compressed/repacked ZIP may have a different size/CRC and will not receive that exact-copy badge; it remains accepted by the importer when all 16 required ROM entries match. Unknown ZIP metadata is never added without validating the contents. Use **node tools/inspect-verified-copy.cjs PATH-TO-YOUR-ZIP** to inspect another private copy without exporting ROM files.

## Private Android save door

The unchanged upstream **RecompSaveDoor.java** is compiled into the APK, with authority **de.edremix.moonpatrolnative.recompsaves**. It checks both the caller package **com.recomplauncher.app** and the official launcher signing certificate. No new Android permission or Internet access is requested. Only these two private folders are exposed, in this order:

| Android provider place | PC saves entry | Contents |
|---|---|---|
| `{files}/states` | `{data}/states` | Three native .mps slots |
| `{files}/settings` | `{data}/settings` | score.cfg and controls.cfg |

Godot 4.5.1's Android OS/JNI implementation maps user:// directly to getFilesDir(), not an app_userdata subdirectory. ROM imports, soundtrack, import settings and caches are outside both places. The desktop descriptor sets **android_saves_shared: true**, since both builds use the same Godot save-state and configuration formats. There is no android_saves shared-storage fallback. RecompLauncher discovers the private provider and transfers saves while the game is closed; the game itself uploads nothing. Cloud use requires the official Android launcher and the player's configured launcher account/sync settings.

**Upgrade note:** the second desktop save entry changes in place from the score.cfg file to the settings folder, preserving the first states entry and their ordering. score.cfg is now under settings on both platforms. No old profile is automatically copied. Existing slots remain at the same path. Restore the earlier settings/high-score backup through the launcher, or manually preserve the old score.cfg under settings when using standalone builds. ROM imports do not move. A full before/after cloud restore on physical Android is still required before calling this device-verified.

## Build and verification

The non-Gradle Android builder compiles the official provider with the existing SAF bridge. A bounded binary-XML patch adds the provider and launcher visibility query to the copied pinned template. Godot rewrites provider authorities during export, so the builder repairs only this provider's authority afterward, aligns the resulting APK and signs/verifies the final bytes with the existing key. It audits the final APK for provider identity, expected folders, caller certificate, SAF bridge, no broad-storage/Internet permissions, no ROMs or generated original graphics/course/music. Signing keys remain private.

Local checks: controller rebinding/button/axis release/persistence/family labels, controls and Quit menu reachability; the existing gameplay/save/rewind/touch suite; descriptor schema and package audits; final APK manifest and signature inspection. No physical Android device is attached: authorized/unauthorized provider calls, real cloud roundtrip, Android process lifecycle and controller model coverage remain device-test items. The 1.3.0 packages are built and released together; earlier published downloads are not overwritten.

**Known Windows limitation:** the exported headless achievement integration test intermittently exits with 0xC0000005 after printing GAME ACHIEVEMENTS PASS. Other runs exit normally. This shutdown instability is unresolved; passing gameplay/event assertions do not mean the exported test is consistently clean. The source gameplay/control/save/rewind suites pass. Controller Quit is reachable and flushes settings before requesting exit, but a crash-free exit on every machine is not claimed. Existing Godot ObjectDB shutdown warnings also remain.

References: [launcher support guide](https://github.com/elripalda/RecompLauncher/blob/main/docs/DEVELOPERS.md), [official provider source](https://github.com/elripalda/RecompLauncher/blob/main/docs/android/RecompSaveDoor.java), [Godot controller support](https://docs.godotengine.org/en/4.5/tutorials/inputs/controllers_gamepads_joysticks.html).

