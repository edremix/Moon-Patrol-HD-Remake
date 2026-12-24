# RecompLauncher support

Moon Patrol HD Remake Arcade PC-Port by edremix

## 1.4.0 update

The current integration adds verified-copy metadata, controller Quit, controller-family prompts, remappable keys/buttons/axes, Android private-save/cloud mapping, high-resolution aspect presets and explicit startup settings. Windows and Android 1.4.0 ship together from the shared gameplay source; earlier downloads remain unchanged. The historical build details below describe the initial portable integration.

## Play

Use the **Moon-Patrol-HD-1.1.3-Windows-x64.zip** portable build, not the older setup EXE. The ZIP puts **Moon-Patrol.exe** and **recomplauncher.json** at its root. In RecompLauncher, add/install that build, choose your own original Irem **mpatrol.zip** in Easy Setup, wait for the local import, then press Play. No ROM or generated original graphics, course tables or audio is shipped. The importer accepts matching repacked ZIPs and verifies all 16 entries against the existing ROM manifest.

The portable ZIP must be attached to a versioned GitHub release before catalog users can download this support. A descriptor only in the source repository does not enable existing installer releases. Android's APK is separate; this desktop manifest does not advertise Android cloud saves.

## Entry point and preparation

**Moon-Patrol.exe** is the stable entry point for both setup and play. It invokes the shipped native Godot runtime under **Runtime/**; it neither generates nor relocates an executable. The same program runs windowlessly for setup:

    Moon-Patrol.exe --prepare --game="PATH-TO-YOUR-mpatrol.zip"

Preparation reuses **ImportTools/import-rom.cjs**, including its existing graphics/course extraction, per-entry length/SHA-1 checks and temporary offline FBNeo audio rendering. It prints UTF-8 **progress** lines; a wrong archive prints **wrong-input game ...** and returns 2, other failures return 3. No download, installation, registry edit, admin prompt, or self-update runs.

The importer fingerprint, original archive hash and hashes/sizes of all generated files decide whether a build is current. An unchanged build returns **progress 1 Already built** without needing the original input. The verified source archive is retained in **{data}/ROMs/mpatrol.zip**, allowing a later version to rebuild without asking for it again. The manifest passes the archive as a single **--game={input:game}** argument and sets **keeps_copy**. A completion marker is written only after verified content is committed.

Preparation takes an exclusive OS file handle; a killed process releases it without depending on a finally block. The next run cleans stale **cache/prepare-staging**, recovers any displaced old content, and retries. The live content is not changed until the replacement passes validation. A power loss is not guaranteed fully transactional; the next setup detects missing markers or invalid file hashes and rebuilds from the retained ROM.

## Data and settings

When **RECOMPLAUNCHER_DATA** is set it wins over portable mode. All game/importer output is contained below that directory:

| Data | Actual place |
|---|---|
| Generated original assets | **{data}/GameData** |
| Retained user's ROM | **{data}/ROMs/mpatrol.zip** |
| Build completion | **{data}/prepare.done.json** |
| Native save slots | **{data}/states/slot_1.mps** through **slot_3.mps** |
| Existing INI settings/high score | **{data}/score.cfg** |
| Game logs | **{data}/logs/game.log**, **previous.log**, plus Godot's bounded rotated log files |
| Engine profile/shader cache | **{data}/cache/profile**, **cache/local** |
| Interrupted preparation/scratch | **{data}/cache/prepare-staging** |

Godot initializes its profile before scripts run. The entry point redirects the runtime child's APPDATA/LOCALAPPDATA into the managed cache before starting it; the small GDScript change independently points saves and settings at **{data}**. No release ships a **recompdata** directory or a player's settings. The manifest backs up only **states** and **settings**, never ROMs, original assets, import caches or helper binaries. The launcher passes HD/pixel and sound on/muted choices as explicit startup arguments; the game applies them after its standalone INI fallback. Window mode is a real entry-point option, **--window-mode=auto|windowed|fullscreen**. Automatic keeps the game's borderless-fullscreen default; windowed mode can be selected explicitly.

Without launcher variables the native game keeps its usual per-user paths. The new portable entry point offers the normal Windows ROM picker when it needs content. An optional **portable.txt** beside the entry point opts into **recompdata** there; **RECOMPLAUNCHER_DATA** takes precedence. No old profile is automatically copied into managed data. There is no updater in either the game or importer; resource-icon patching is a build-time operation, not a game self-update.

## Build and checks

Use the same pinned Godot 4.5.1 Windows template, Node executable and FBNeo DLL as the existing installer build (see [BUILD.md](BUILD.md)):

    powershell -File tools/build-portable.ps1 -Godot PATH-TO-GODOT-CONSOLE-EXE -WindowsTemplate PATH-TO-WINDOWS-RELEASE-TEMPLATE -NodeExe PATH-TO-NODE-EXE -FbneoDll PATH-TO-FBNEO-DLL

The script exports the native runtime, compiles the stable entry point with the .NET Framework compiler, copies the full import-tool notices, and automatically includes the root descriptor in each portable ZIP. Only pristine staged release files are archived; player data cannot be picked up from an existing installation. Run **node tools/check-rom-free.cjs** on source and inspect the ZIP separately before publishing.

The build now automatically runs **node tools/check-portable.cjs PATH-TO-ZIP** too: it checks the actual ZIP's root descriptor, declared programs, helper/license files, forbidden data paths and known-ROM hashes. A separate exported-runtime audit confirmed that original_course.json, original sprite/tile atlases, all three original backgrounds and main_theme.wav are absent from its embedded pack. Locally, schema validation, the portable build, first prepare, no-copy no-op/rebuild, invalid input without content replacement, interrupted staging/truncated marker recovery, exported startup and standalone startup all passed. Source gameplay/rewind/save/control tests passed with launcher-managed paths. The pre-existing Godot ObjectDB shutdown warning remains.

**GitHub publication:** the Portable Windows release workflow builds and audits on the integration branch, then builds and publishes **v1.1.3** when merged to main. It downloads Godot 4.5.1 from the official release and checks pinned SHA-256 values. The exact already-published Node/FBNeo dependencies are read from the earlier ROM-free installer's managed resource without running that installer, and their hashes are checked separately. No ROM or private signing key is needed. A release stays draft until the uploaded ZIP and checksum file match GitHub's server digests. Published downloads are never overwritten; only this workflow's own marked, bot-authored interrupted draft can be resumed. Drafts are addressed by numeric release ID because a Git tag does not exist until publication. The public runner checks schema, source, package and embedded-asset absence; private-ROM setup/gameplay tests remain local.

Validate **recomplauncher.json** with the official schema from the RecompLauncher repository, using a JSON Schema validator such as PowerShell's **Test-Json -LiteralPath recomplauncher.json -SchemaFile PATH-TO-OFFICIAL-SCHEMA**. For integration testing, run **tools/test-recomplauncher.ps1** with **-PackageFolder** (the unzipped release), **-RomZip** (your own original archive) and **-TestRoot** (a new private test directory). It checks setup/rebuild/recovery, progress, managed paths, exported startup and unchanged standalone startup. Source **--smoke-test** checks native gameplay, rewind, saves and controls separately: release exports omit debug assertions, and the historical source tests have side effects inside assertions.

## Scope and remaining work

This integration targets the shipped **Windows x64 desktop build**. No native Linux or macOS build is shipped, and Linux, Proton, Steam Deck, macOS and Flatpak execution have not been tested. There are no Linux manifest paths to trace: a future native port must add its program and verify all writes remain in **{data}** with APPIMAGE unset. Windows-through-Proton support is unverified; the Win32/.NET entry point and offline audio helper must be tested there before claiming it.

The 1.3.0 descriptor declares one locally content-verified ZIP variant in **dumps** (24120 bytes, CRC32 b4338806). This earns exact-copy verification for that variant; repacked sets still pass preparation when every expected ROM matches. No mod loader/folder or fake Mods action is advertised.

Implemented for 1.3.0: confirmed controller Quit, family-specific text prompts, remappable gameplay keys/buttons/axes and adjustable deadzone. Desktop input uses Godot 4.5.1's SDL3 backend. The official private Android save door exposes only states/settings and uses the same two ordered backup roots as PC. Remaining: physical-controller/device/cloud roundtrip coverage, native Linux/macOS builds and path checks, hosted achievement activation and real-launcher validation. Settings now live under settings; see the migration note linked above.

The web catalog could not be retrieved during integration, so the README badge links to the RecompLauncher homepage rather than guessing a listing ID. Claim or submit the project at **https://recomplauncher.com/dev** and set the verified game-page link when its catalog ID is known. End-to-end use inside RecompLauncher itself still needs its Developer tools test; schema validation and direct invocation do not replace that check.

## Recomp Achievements

Windows 1.1.3 adds a game-specific events client and a 15-achievement template. Hosted list activation and real-launcher validation remain separate steps. See [ACHIEVEMENTS.md](ACHIEVEMENTS.md). Android achievements are not included.
