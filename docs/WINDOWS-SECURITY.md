# Windows package security review — 1.1.4

Moon Patrol HD Remake Arcade PC-Port by edremix

## Report examined

On 10 December 2026, the [VirusTotal report for the published 1.1.2 ZIP](https://www.virustotal.com/gui/file/a0946b87c3ce846a984eacbf05cf86abc9e58a93a1cc0572a8ddb3c028b99dac) showed 3/62 detections: Bkav Pro, Elastic and SentinelOne Static ML. Its bundled-file table identified:

- `ImportTools/RenderAudio.exe`, SHA-256 `edf9ea97f1c15b112514a6ce7c5de85a2279088f66bb789752e782e10e956dc6`: 6/69, including Bkav, CrowdStrike, Cynet, Elastic, SecureAge and SentinelOne.
- `Moon-Patrol.exe`, SHA-256 `4b5492643dab8167fd5fc214ff4646bfa2f4ed9d085a6ea85286126740f58bde`: 3/67.
- The listed Node executable and FBNeo DLL had no detections in that table. The DLL matched the pinned upstream binary used by the build.

These are observations of that report, not proof of either malware or false positives. Archive behaviour labels are not a line-by-line diagnosis of this game's code.

## Changes

- Replace arbitrary `LoadLibrary` / `GetProcAddress` loading in the audio frontend with fixed libretro P/Invoke entry points. Accept only the adjacent, SHA-256-pinned FBNeo core, keep it read-only while rendering, and restrict native DLL searches to the executable directory and Windows System32.
- Remove unused audio tracing/gameplay modes. Validate the frontend's arguments, bound native memory access, and release callback/string/audio allocations when finished.
- Use compact scratch names and reject paths exceeding the legacy audio core's supported length. This prevents a silently missed ROM patch from producing incorrect audio when setup data is deeply nested.
- Compile the distributed runtime/import-tool hashes into the starter. Check the original package inventory before preparation or play; refuse changed or missing dependencies. Include `BUILD-INVENTORY.json` for independent inspection.
- Give both managed programs product, author, purpose and version resources, an explicit `asInvoker` manifest, normal ASLR/DEP-compatible output and deterministic optimized Roslyn compilation. There is no packer, obfuscator, random padding, antivirus exclusion, protection disabling or security-warning bypass.
- Preserve the trusted Node/FBNeo inputs and their existing build-time hashes. Gameplay remains native Godot; FBNeo runs only during offline music import.

## Build and verification

Build with the official .NET SDK, installed .NET Framework assemblies, Godot 4.5.1 and the pinned import dependencies using `tools/build-portable.ps1`. `tools/compile-managed.ps1` records the SDK version used. Deterministic output requires the same compiler, references, sources, resources and options; this is not a claim that different SDK versions or whole ZIPs are byte-identical.

The source audit, package audit, native-tool validation and existing preparation/gameplay tests remain required. Native-tool tests check identity, integrity guards and repeated compilation. Private-ROM regression tests additionally compare all twelve generated files to the previous audio frontend and exercise preparation, recovery, startup and achievements. No ROM or generated original content is included in these sources.

## Scan and approval status

The rebuilt package requires a fresh VirusTotal analysis and RecompLauncher review. Source review and local tests cannot promise zero detections or approve a listing. The older report belongs to a different file hash and will not change merely because a new version exists.

The project binaries are not Authenticode-signed. Publisher/version resources and checksums are identification and integrity information, not a certificate or an antivirus verdict. If engines still flag the final build, submit the exact file, its source/build information and its new report to the affected vendors for review rather than altering the program to evade detection.
