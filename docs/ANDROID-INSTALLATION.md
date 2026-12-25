# Android installation — ROM import edition 1.4.0

Moon Patrol HD Remake Arcade PC-Port by edremix

1. Download **Moon-Patrol-HD-1.4.0-Android-ROM-Import.apk** from the [joint v1.4.0 GitHub release](https://github.com/edremix/Moon-Patrol-HD-Remake/releases/tag/v1.4.0), alongside the Windows portable ZIP. Compare its SHA-256 with the release's SHA-256 file.
2. Requirements: Android 7.0/API 24 or newer, ARMv7 or ARM64, OpenGL ES 3, and enough free app storage for the APK, imported graphics and optional music. This is a sideloaded APK, not a Play Store app.
3. Open the APK and, if Android asks, allow installation from the browser/file manager you are using. You can turn that permission off after installation.
4. Open **Moon Patrol HD**. Choose **SELECT MPATROL.ZIP** and select your own original Irem **mpatrol.zip** in Android Files. Download cloud files locally first. Other sets/clones are not interchangeable. Matching repacked ZIPs are accepted.
5. Wait for verification and local decoding, then choose **CONTINUE TO GAME**. The app creates the five original graphic sheets/backgrounds and both courses. It keeps generated data in private app storage and does not change or retain your source ROM archive.
6. Original music is optional and requires a separate private ZIP from your Windows installation. See [Android setup](ANDROID-SETUP.md). The ROM-only Android import supplies gameplay and sound effects, but does not generate the original soundtrack.

The APK contains no ROM archive, original graphic atlas, original course JSON or rendered original music. It contains the new HD artwork, engine, font and native data-import code. No emulator runs in this Android edition, including during import. It requests neither Internet nor broad shared-storage access; Android's Storage Access Framework grants access only to the selected document, which is copied temporarily to private cache and removed after import.

The application ID remains **de.edremix.moonpatrolnative**; version code 16 supersedes the earlier code 15 build. The APK uses the same existing development signing certificate (SHA-256 **9f9f9228e829c9e03a975a1ebb8e8f0890407fa9d18b050259e610ca4eaebe4b**). It is not signed with a new production/store identity. Installing over a matching earlier APK should preserve app data. If Android rejects an update due to a different signature, uninstalling the old app removes its app-private save states and imported data; preserve any accessible personal data first.

Clearing app storage or uninstalling removes imported assets, optional music and save slots. The original source ZIP remains wherever you saved it. Failed import attempts do not replace the previously selected working data.

**Validation status:** image pixels and all course tables match the Windows importer; worker/UI persistence, music copying, native gameplay, rewind, saves, touch layout, APK signatures and ROM-free payload checks passed locally. No physical Android device was attached for this release. Treat the Android build as a preview; the actual document-provider, Bluetooth-controller and device lifecycle behavior still need handset testing.
