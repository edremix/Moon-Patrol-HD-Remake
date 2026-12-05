# Third-party notices

Moon Patrol HD Remake Arcade PC-Port by edremix

- Godot Engine: licenses/Godot-LICENSE.txt and licenses/Godot-Third-Party.txt.
- Rajdhani font and derived font atlas: licenses/Rajdhani-OFL.txt.
- Temporary Node.js importer runtime: installer/Import/Node-LICENSE.txt.
- Temporary unmodified FBNeo audio renderer and related MAME material: installer/Import/FBNeo-LICENSE.txt and MAME-LICENSE.txt. Engine source: https://github.com/finalburnneo/FBNeo. Frontend source is included as RenderAudio.cs.

The source release does not include Node/FBNeo binaries; a ROM-import installer includes them temporarily for offline asset generation. They are not installed as game runtime dependencies. Original ROMs are supplied by the user, not this repository.

The Android ROM-import APK contains Godot and Rajdhani notices under game/legal (exported as legal/), also accessible through OPEN-SOURCE NOTICES in the import screen. It contains neither Node nor FBNeo. Its Storage Access Framework Activity and native data decoder are project source; the small GodotApp compile stub is not packaged.
