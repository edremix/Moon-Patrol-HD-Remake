# Building the ROM-import edition

For the launcher-compatible portable Windows ZIP, use [RecompLauncher build instructions](RECOMPLAUNCHER.md#build-and-checks). The older setup EXE below is for standalone installation and is not accepted by RecompLauncher.

Moon Patrol HD Remake Arcade PC-Port by edremix

Build on Windows 10/11 x64 with Godot 4.5.1, its Windows x64 release export template and the .NET Framework C# compiler. Supply an unmodified standalone Node.js v24.22.1 executable and the compatible unmodified FBNeo libretro x64 DLL. Their full license notices are included under installer/Import; do not replace a binary with a differently licensed/versioned component without reviewing the matching notices.

From the repository root:

    powershell -File tools/build-installer.ps1 -Godot PATH-TO-GODOT-CONSOLE-EXE -WindowsTemplate PATH-TO-WINDOWS-RELEASE-TEMPLATE -NodeExe PATH-TO-NODE-EXE -FbneoDll PATH-TO-FBNEO-DLL

No ROM is needed to build this edition. The script audits the source, patches a copy of the export template with the new icon, exports the asset-free runtime and compiles the import-only installer. Local build/dist directories are ignored and must not be committed. The finished EXE is under dist/. Do not publish a build folder, old APK, raw ROM or generated GameData.

At installation time the user's own matching ROM is validated, decoded and rendered locally. Node.js handles extraction and FBNeo renders original audio using an independent temporary sound-command harness. Those tools are removed before installation is committed. The installed executable loads GameData and does not use an emulator.

For local development, run the import script with the supplied tools against your own archive and put its output in an ignored game/GameData directory. Launch Godot with the --data-dir=ABSOLUTE-PATH argument to use that directory. After importing you can run --smoke-test, excluding the private original-execution trace fixture that is intentionally not distributed here.

Public binary releases include the Windows ROM-import installer and the new Android 1.3.0 ROM-import APK. Earlier APKs containing original-derived assets remain excluded. Third-party sources: https://github.com/nodejs/node and https://github.com/finalburnneo/FBNeo.

## Android 1.3.0

Use Godot 4.5.1, the unmodified Godot 4.5.1 Android release template, JDK 17, Android SDK platform 35 and build-tools 35.0.0. Configure Godot's Java SDK and Android SDK paths first. Supply your own signing keystore; keys/passwords are never stored in the repository. Set the process environment variable **MOON_ANDROID_KEY_PASSWORD**, then run from the repository root:

    powershell -File tools/build-android.ps1 -Godot PATH-TO-GODOT-CONSOLE-EXE -AndroidTemplate PATH-TO-OFFICIAL-ANDROID-RELEASE.apk -JavaSdk PATH-TO-JDK -AndroidSdk PATH-TO-ANDROID-SDK -Keystore PATH-TO-KEYSTORE -KeyAlias YOUR-ALIAS

The build is offline. The script compiles the small Storage Access Framework Activity under **android/src**, converts only that Activity to classes2.dex using D8, and adds it to a copy of the official Godot template. It changes the equal-length Activity name in the binary manifest from **com.godot.game.GodotApp** to **com.godot.game.ImportAp**; Godot's real GodotApp class remains unchanged in classes.dex. The compile stub is not packaged. An unexpected template layout fails the build rather than guessing. Godot then exports and signs the APK; temporary signing settings are restored in a finally block.

Output: **dist/Moon-Patrol-HD-1.3.0-Android-ROM-Import.apk**. No ROM, original data or soundtrack is needed to build. Audit the resulting package separately:

    node tools/check-android-apk.cjs dist/Moon-Patrol-HD-1.3.0-Android-ROM-Import.apk

Verify its signature with Android's **apksigner verify --verbose --print-certs**. The public APK is signed with the project's existing development certificate, not a new store certificate. Preserve the signing identity for compatible in-place updates; never publish the private key.

For importer parity testing, pass your own ROM ZIP, an independently generated Windows GameData directory and a private scratch directory to **game/tools/test-rom-import.gd** with Godot's **--script** option. **test-import-flow.gd** accepts your ROM, private music ZIP and screenshot output path; run it in a separate test profile. The tests contain no original fixtures. Also run the normal **--smoke-test** with your imported data. These desktop checks do not replace testing document selection, app lifecycle and Bluetooth input on a physical Android device.

