# Changes

## 1.1.2 — RecompLauncher portable integration

- Add a portable Windows x64 ZIP with recomplauncher.json next to a stable setup/play entry point; no installer or original game material is required in the download.
- Add windowless verified ROM preparation, UTF-8 progress/errors, retained-copy rebuilds, current-build detection and recovery of interrupted setup.
- Launcher sessions now keep native save slots, existing INI settings, logs, original-content imports and caches under RECOMPLAUNCHER_DATA. Existing standalone per-user paths and save/config formats are unchanged; no automatic old-profile migration runs. Restore any existing launcher save backup through the launcher's Saves tab.
- Expose HD/pixel mode, mute and window mode in the launcher; Big Picture starts fullscreen. No self-update or network download runs.
- Attach the exact signed Android 1.1.1 ROM-import preview, English installation/setup guides and Android checksums alongside the Windows portable ZIP. Its original development signing identity is preserved without publishing a private key. Physical-device validation remains pending; original music uses optional private transfer from Windows.
