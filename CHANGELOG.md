# Changes

## 1.1.2 — RecompLauncher portable integration (unreleased)

- Add a portable Windows x64 ZIP with recomplauncher.json next to a stable setup/play entry point; no installer or original game material is required in the download.
- Add windowless verified ROM preparation, UTF-8 progress/errors, retained-copy rebuilds, current-build detection and recovery of interrupted setup.
- Launcher sessions now keep native save slots, existing INI settings, logs, original-content imports and caches under RECOMPLAUNCHER_DATA. Existing standalone per-user paths and save/config formats are unchanged; no automatic old-profile migration runs. Restore any existing launcher save backup through the launcher's Saves tab.
- Expose HD/pixel mode, mute and window mode in the launcher; Big Picture starts fullscreen. No self-update or network download runs.
- Android's existing ROM-import implementation is unchanged. Android release upload and physical-device validation remain pending from the earlier work.
