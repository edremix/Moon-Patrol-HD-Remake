# ROM-free publication policy

Moon Patrol HD Remake Arcade PC-Port by edremix

Publish only this curated source tree, its source archive, the ROM-import installer, checksums and these text guides. Do not upload any old ready-to-play package, Android APK, ROM archive, generated GameData, original graphics/audio, trace fixture, cache, signing key, player save or private development log.

The only raster images permitted in the source tree are the new application icons, the atlas generated from the separately licensed Rajdhani font, and the six specifically allowlisted HD/interface screenshots under docs/screenshots. The screenshots show the new HD artwork and interface, rendered locally with user-supplied data; they are not original pixel atlases, audio, ROM files or reusable course-data files. HD SVGs were drawn for this project. ROM hashes and the extraction/renderer code are metadata/algorithms, not bundled ROM files.

Run node tools/check-rom-free.cjs before committing and before creating release files. GitHub Actions applies the same tracked-file check. Ignored local data is permitted for personal testing but is never part of source/release uploads. Release payloads are separately inspected for absent GameData/ROMs and the exported native runtime is audited for absent original assets.

The offline renderer is included only in the edition that contains no ROM images. Preserve Node, FBNeo, MAME, Godot and Rajdhani notices. Do not add commercial-license claims or an arbitrary blanket source license.
