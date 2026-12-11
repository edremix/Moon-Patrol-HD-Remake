# Arcade-inspired Recomp Achievements — Windows 1.2.0

Moon Patrol HD Remake Arcade PC-Port by edremix

The 1.2.0 development build replaces the preliminary 15-goal list with 26 native-event goals inspired by [PaulGoesDEV's Moon Patrol Arcade set on RetroAchievements](https://retroachievements.org/game/15659), reviewed on 11 December 2026. Credit belongs to PaulGoesDEV for the source challenge design. The event implementation, English titles/descriptions and native adaptations are project work. No RetroAchievements badges, artwork, memory rules, account tokens or unlock histories are copied.

## What players get

The set covers score milestones, three course completions, five deathless Champion sectors, three earned bonus vehicles, special opponents/projectiles, complete UFO groups and section-specific driving challenges. The current-run score leaderboard submits once at natural Game Over. Beaten requires the first Beginner sector (progression) and the Beginner course (win); Mastered requires all 26 goals. All points use Recomp's supported 5/10/25/50 scale (400 total); four 1-point arcade goals become 5 points here.

The runtime remains a native Godot game. Windows sends events through the game-specific C# client in Moon-Patrol.exe. There is no emulated RAM interface, RetroAchievements login or transfer of RA points/progress. The launcher handles its own accounts, notifications, awards and Ranked classification. Outside a valid launcher session the channel is inactive. Android achievement integration is not included.

## Native rules and adaptations

- Checkpoints consistently mean 0 at the course start and A–Z for points 1–26. Sector ends are E/J/O/T/Z; HUD and banners use the same mapping.
- Runs start with three vehicles. Score bonuses grant one at each of 10,000, 30,000 and 50,000, at most three per run. Course completion grants none. Deathless collection therefore permits six lives. A single score increase crossing several thresholds handles each award.
- Deathless Champion goals require a fresh uninterrupted run with no death, including before Champion starts. Dying disqualifies them until a new run. All three score bonuses must likewise be earned without a death; historical score or loaded lives cannot reconstruct this evidence.
- Course clears distinguish Beginner, first Champion and second Champion loops. Progress must traverse consecutive checkpoints; skipping/restoring past checkpoints cannot invent a clear.
- Throttle goals require continuous full right/full left input (at least 95% stick travel) across the entire named section, with observed input samples. They do not measure screen position. Returning the stick to centre or moving it in the other direction cancels that attempt.
- The P–R objective rejects any actual jump, including being airborne when entering the section. The V–W objective rejects actual fired shots. Death or restoring progress cancels an active section attempt. A later complete section can start a new attempt.
- The 058 target means displayed 058 or less at Beginner E, with a continuous 0–E attempt and no death/restoration. Native motion calibration at 60 Hz with full right input reaches E in approximately 58.75 seconds, displayed 058. This accepts a faster completion rather than requiring an exact timer coincidence. The calibration verifies motion, not a human collision-free playthrough.
- The arcade diving-UFO goal is adapted to destroying the violet type-1 interceptor. That enemy has no true dive in the current remake; the goal does not claim otherwise. Hovercraft maps to the native ground-skimming `rocket` object (original command 23); lunar plants to `plant`.
- Projectile goals distinguish the native `dig` flag: crater-making projectiles versus other enemy shots. Squad goals require killing all members of one original four/five-ship group, not accumulating unrelated kills.

## Fairness, saves and rewind

Actual rewind or a successful state load emits Casual before restoration; loading also emits save_loaded. Invalid or empty slots do not affect eligibility. Saving without loading does not affect it. A new run preserves the session's Casual status and monotonically increasing frame. Test/preview launches are Casual before events.

Evidence is not part of save files or rewind snapshots. Restoration discards pending section evidence and fresh-run deathless/fleet eligibility. New section attempts can be tracked from an observed starting boundary, but are still Casual in that launcher session. Restoring a saved course/score does not recreate past goals. The native save format is unchanged; old saves load as Casual and continue using the new bonus-life rules for future score crossings.

## Hosted list and migration

`docs/achievements.template.json` contains the 26-goal list for >=1.2.0 <2.0. IDs 101–126 are new. IDs 1–15 and their former event names are retired, never reassigned to different goals. `docs/achievements-legacy-1.1.x.json` archives the earlier list restricted to >=1.1.3 <1.2.0. This preserves identifier meaning; it does not migrate old unlocks into the new set.

1. Claim the game in the [Developer Hub](https://recompstore.com/hub) and obtain its exact published catalog ID.
2. Generate the list: `node tools/export-achievements.cjs ACTUAL_CATALOG_ID dist/recomp-achievements.json` (create dist first if needed).
3. Review/upload it under PC recomps → Achievements. The template deliberately omits game until the real ID is supplied.
4. Check hello version 1.2.0 and event messages in launcher dev tools, then validate live awards and Casual classification. RecompLauncher must host the list before online awards can work.

The published Windows 1.1.4 and Android 1.1.1 downloads remain unchanged. Version 1.2.0 is a development build; it needs its own antivirus review and release validation. Earlier VirusTotal results do not apply to these new bytes.

## Validation

`tools/test-achievements.ps1 -Godot PATH_TO_GODOT` runs ROM-free named-pipe transport and tracker tests. The tracker suite reaches every one of the 26 events and checks failed attempts, duplicate messages, skipped checkpoints, death, partial stick input, carried-in jumps, loaded sections and session state. It reads only the goal template; no ROM is required.

After privately generating GameData, run Godot with `--headless --path game --script PATH_TO_tests/arcade_rules_test.gd -- --data-dir=ABSOLUTE_GAMEDATA_PATH`. This checks the actual score/life, course-transition, squad/target/projectile and jump/fire hooks, labels and native motion calibration. Run the existing source --smoke-test for course, control, rewind and save regressions. Use --achievement-test for the release-safe starter/game/channel integration test; test launches always count as Casual.

The Windows protocol client uses bounded background I/O and safe standalone/disconnect behaviour. It is a custom events-only implementation of [RecompAchievements protocol v1](https://github.com/elripalda/RecompAchievements), reference commit ba51afdb16f59bd6bb3a7171a39c9b7ef2ae96f6. It does not link the C SDK, rcheevos or cJSON. See licenses/RecompAchievements-LICENSE.txt.
