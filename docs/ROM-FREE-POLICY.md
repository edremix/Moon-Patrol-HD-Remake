# ROM-free publication policy

The audited **Windows-x64.zip** portable release is also allowed. Its root recomplauncher.json and stable setup/play entry point are required; it must not contain recompdata, retained ROMs, GameData, settings or save slots. ImportTools are retained as immutable release helpers so future preparation can rebuild locally; they never run during gameplay.

Moon Patrol HD Remake Arcade PC-Port by edremix

Publish only this curated source tree, its source archive, the Windows ROM-import installer, the audited Android ROM-import APK, checksums and these text guides. Do not upload any old ready-to-play package or APK, ROM archive, generated GameData, original graphics/audio, private music-transfer ZIP, trace fixture, cache, signing key, player save or private development log.

The only raster images permitted in the source tree are the new application icons, the atlas generated from the separately licensed Rajdhani font, and the six specifically allowlisted HD/interface screenshots under docs/screenshots. Oxanium is bundled as a separately licensed font file. The screenshots show the new HD artwork and interface, rendered locally with user-supplied data; they are not original pixel atlases, audio, ROM files or reusable course-data files. HD SVGs were drawn for this project. ROM hashes and the extraction/renderer code are metadata/algorithms, not bundled ROM files.

Run node tools/check-rom-free.cjs before committing and before creating release files. GitHub Actions applies the same tracked-file check. Ignored local data is permitted for personal testing but is never part of source/release uploads. Release payloads are separately inspected for absent GameData/ROMs and the exported native runtime is audited for absent original assets.

The offline renderer is included only in the edition that contains no ROM images. Preserve Node, FBNeo, MAME, Godot, Rajdhani and Oxanium notices. Do not add commercial-license claims or an arbitrary blanket source license.

Android import is a native data decoder and does not include Node, FBNeo or an audio renderer. The six optional soundtrack WAVs can be transferred privately from a user's Windows installation. The Android APK must pass **node tools/check-android-apk.cjs PATH-TO-APK** in addition to the source audit. Its checked package must contain the SAF Activity and ROM hash metadata, no known ROM payloads or generated original graphics/course/audio, and no Internet or broad external-storage permissions. Godot, Rajdhani and Oxanium notices are included in **game/legal** and accessible from the import screen.
