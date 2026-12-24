# Changes

## 1.4.0 — presentation, controls and soundtrack

- Replace the rover's soft burst with a layered fireball, drifting smoke, bright streaking sparks and spinning body fragments.
- Replace HUD/menu text with bold Oxanium, a dark bevel and cyan depth shadow for a crisp, dimensional sci-fi finish.
- Add 4:3, 16:9, 21:9 and 32:9 proportional framing, matching windowed resolution presets and borderless/windowed selection. Keep the controls panel centered in a compact 4:3 layout on every display.
- Replace pixel-atlas HUD/prompt text with the bundled high-resolution font in both artwork modes.
- Add separately remappable auto-fire and turbo-fire actions; hold G or V by default for continuous shots at two rates.
- Make RecompLauncher graphics and sound choices explicit game startup options; apply them over the standalone settings fallback. Keep Automatic fullscreen, Windowed and Fullscreen behavior aligned with the actual game display mode.
- Add independently moving wheel suspension, wheel dust, brighter explosion sparks and changing landscape/road palettes by course stage.
- Use the bundled Rajdhani font for the HD HUD and game prompts; start Windows in borderless fullscreen.
- Ship Windows and Android from the same 1.4.0 gameplay source (Android version code 16). Windows imports and renders soundtrack files from the player's own ROM; Android retains private soundtrack import. Both release packages exclude ROMs and generated original game assets.
- Improve Windows startup reliability for imported game data and bring the correct runtime/launcher together in the portable package. Rebuild Android with the same signing certificate and include all bundled font notices.
- Add 4:3, 16:9, 21:9 and 32:9 layouts, high-resolution Oxanium text, compact controls remapping, separate auto-fire/turbo-fire bindings, independent wheel suspension and a layered vehicle explosion.

## 1.3.0 — controls and Android save integration

- License the project's own application code under GPL-3.0-only with full license text, scope, source/build links and application notices. Original game material and artwork are outside this source-code grant; third-party terms remain intact.

- Add controller-accessible Controls and confirmed Quit actions. Use controller-family button labels and RECOMPLAUNCHER_PAD defaults.
- Add persistent keyboard/button/axis remapping, configurable stick deadzone and prompt-family override on both platforms. Desktop input continues to use Godot 4.5.1's SDL3 backend.
- Register one independently content-verified ROM ZIP size/CRC for the launcher's Verified Copies badge. Repacked valid sets remain accepted by the existing per-ROM importer checks.
- Add the official Android private save provider, restricted to states and settings, with the same two ordered desktop backup roots and android_saves_shared. ROMs and generated original data are never exposed. Physical-device/cloud roundtrip validation remains pending.
- Move the second backup entry from score.cfg to settings in place; score.cfg and controls.cfg now live there. Existing state slots do not move. No old profile is automatically copied: restore earlier high-score/settings backups through the launcher, or preserve score.cfg manually under settings for standalone use.
- Build both platforms as 1.3.0 (Android code 15). Fix the stale Android title-screen version label. Existing published 1.2.0 downloads remain unchanged.

## 1.2.0 — arcade-inspired achievements

- Ship Windows and Android from the same game source at version 1.2.0. Android package code 14 preserves the existing signing identity. Shared extra-life and sector-label fixes now reach Android too.
- Enforce platform version parity in the source audit. RecompLauncher hosted achievement transport remains Windows-only; Android music import and touch controls remain platform-specific.

- Replace the preliminary achievement template with 26 arcade-inspired native event goals, credited to PaulGoesDEV’s RetroAchievements design; new IDs 101–126 avoid reusing retired 1–15.
- Add separate Champion loop completions, strict fresh-run deathless/fleet rules, group/target/projectile events and section-specific jump/fire/throttle checks. The non-diving violet interceptor and displayed 058-or-less target are documented adaptations.
- Match score-based extra lives to 10,000/30,000/50,000 and remove course-completion extra lives; standardize 0/A–Z sector labels.
- Keep achievement evidence outside save/rewind snapshots; preserve session Casual and the frame across new runs. Add 26-goal positive/negative tests and native gameplay/motion regressions. Hosted activation and new-binary antivirus verification remain pending.


## 1.1.4 — Windows package hardening

- Restrict offline audio rendering to the bundled checksum-pinned FBNeo core and fixed native entry points; remove unused diagnostic modes.
- Add embedded dependency verification, build inventory, product/version resources and deterministic managed builds.
- Guard the native audio core against overly long scratch paths and use shorter private scratch names.
- Add native-tool regression checks and a documented review of the 1.1.2 VirusTotal findings. A fresh external scan and listing review are still required; no clean scan is claimed.


## 1.1.3 — Recomp Achievements client (hosted activation pending)

- Add an optional Windows events channel through Moon-Patrol.exe, with standalone no-op behaviour and bounded background communication.
- Prepare 15 achievements and a current-run score leaderboard. The hosted list must be activated separately in the Recomp Developer Hub.
- Mark actual rewind, successful loaded states and test/preview runs Casual for the session; keep event metadata outside rewind/save snapshots.
- Add ROM-free tracker and named-pipe transport tests, a release-safe gameplay integration test and English setup documentation. Android 1.1.1 is unchanged.

## 1.1.2 — RecompLauncher portable integration

- Add a portable Windows x64 ZIP with recomplauncher.json next to a stable setup/play entry point; no installer or original game material is required in the download.
- Add windowless verified ROM preparation, UTF-8 progress/errors, retained-copy rebuilds, current-build detection and recovery of interrupted setup.
- Launcher sessions now keep native save slots, existing INI settings, logs, original-content imports and caches under RECOMPLAUNCHER_DATA. Existing standalone per-user paths and save/config formats are unchanged; no automatic old-profile migration runs. Restore any existing launcher save backup through the launcher's Saves tab.
- Expose HD/pixel mode, mute and window mode in the launcher; Big Picture starts fullscreen. No self-update or network download runs.
- Attach the exact signed Android 1.1.1 ROM-import preview, English installation/setup guides and Android checksums alongside the Windows portable ZIP. Its original development signing identity is preserved without publishing a private key. Physical-device validation remains pending; original music uses optional private transfer from Windows.
