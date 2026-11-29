# Building the ROM-import edition

Moon Patrol HD Remake Arcade PC-Port by edremix

Build on Windows 10/11 x64 with Godot 4.5.1, its Windows x64 release export template and the .NET Framework C# compiler. Supply an unmodified standalone Node.js v24.22.1 executable and the compatible unmodified FBNeo libretro x64 DLL. Their full license notices are included under installer/Import; do not replace a binary with a differently licensed/versioned component without reviewing the matching notices.

From the repository root:

    powershell -File tools/build-installer.ps1 -Godot PATH-TO-GODOT-CONSOLE-EXE -WindowsTemplate PATH-TO-WINDOWS-RELEASE-TEMPLATE -NodeExe PATH-TO-NODE-EXE -FbneoDll PATH-TO-FBNEO-DLL

No ROM is needed to build this edition. The script audits the source, patches a copy of the export template with the new icon, exports the asset-free runtime and compiles the import-only installer. Local build/dist directories are ignored and must not be committed. The finished EXE is under dist/. Do not publish a build folder, old APK, raw ROM or generated GameData.

At installation time the user's own matching ROM is validated, decoded and rendered locally. Node.js handles extraction and FBNeo renders original audio using an independent temporary sound-command harness. Those tools are removed before installation is committed. The installed executable loads GameData and does not use an emulator.

For local development, run the import script with the supplied tools against your own archive and put its output in an ignored game/GameData directory. Launch Godot with the --data-dir=ABSOLUTE-PATH argument to use that directory. After importing you can run --smoke-test, excluding the private original-execution trace fixture that is intentionally not distributed here.

Public binary releases are limited to the ROM-import Windows installer. The existing Android APK is excluded until an Android-local import edition exists. Third-party sources: https://github.com/nodejs/node and https://github.com/finalburnneo/FBNeo.
