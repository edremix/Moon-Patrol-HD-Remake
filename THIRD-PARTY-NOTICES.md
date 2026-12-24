# Third-party notices

Moon Patrol HD Remake Arcade PC-Port by edremix

- Godot Engine: licenses/Godot-LICENSE.txt and licenses/Godot-Third-Party.txt.
- Recomp Achievements protocol and documentation: licenses/RecompAchievements-LICENSE.txt. Windows uses a custom game-specific C# events client; no C SDK, rcheevos or cJSON is linked. Reference revision ba51afdb16f59bd6bb3a7171a39c9b7ef2ae96f6.
- Rajdhani font and derived font atlas: licenses/Rajdhani-OFL.txt.
- Oxanium display font: licenses/Oxanium-OFL.txt.
- Temporary Node.js importer runtime: installer/Import/Node-LICENSE.txt.
- Temporary unmodified FBNeo audio renderer and related MAME material: installer/Import/FBNeo-LICENSE.txt and MAME-LICENSE.txt. Engine source: https://github.com/finalburnneo/FBNeo. Frontend source is included as RenderAudio.cs.

The source release does not include Node/FBNeo binaries; a ROM-import installer includes them temporarily for offline asset generation. They are not installed as game runtime dependencies. Original ROMs are supplied by the user, not this repository.

The Android ROM-import APK contains Godot, Rajdhani and Oxanium notices under game/legal (exported as legal/), also accessible through OPEN-SOURCE NOTICES in the import screen. It contains neither Node nor FBNeo. Its Storage Access Framework Activity and native data decoder are project source; the small GodotApp compile stub is not packaged.

The 1.2.0 achievement challenge design is inspired by PaulGoesDEV’s Moon Patrol Arcade set: https://retroachievements.org/game/15659. Native event implementation and adapted titles/descriptions are project work. No RA badges, artwork, memory conditions or account data are bundled.
## Android private-save provider (1.3.0)

RecompSaveDoor.java is copied unchanged from elripalda/RecompLauncher, upstream blob c71fbfd56d7266f860ca4e1fd6105179a85aa194. Upstream's repository license is GNU GPL version 3; its full text is in licenses/RecompLauncher-GPL3.txt and the Android app's open-source notices. No separate permission exception was found for this file. Own application code is now GPL-3.0-only; see LICENSE and LICENSE-SCOPE.md. Corresponding source and build scripts accompany the release, without signing keys or original game content.

