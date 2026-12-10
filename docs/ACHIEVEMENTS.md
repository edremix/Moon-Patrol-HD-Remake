# Recomp Achievements — Windows integration

Moon Patrol HD Remake Arcade PC-Port by edremix

Windows version 1.1.3 adds an events-only client for Recomp Achievements protocol v1. The game reports native gameplay events through its existing Windows entry point. It does not emulate arcade memory, contact an achievement server, handle accounts, or unlock achievements itself. Outside a valid RecompLauncher session it remains inactive. Android integration is not included in this change.

## Player behaviour

Launch through RecompLauncher with achievements enabled. Its hosted list must first be activated for this game. The launcher owns notifications, progress, syncing and Ranked classification. This repository alone cannot activate the hosted service.

The proposed set has 15 achievements: normal-course milestones B/F/K/P/U and course completion; champion F/P and completion; 10,000/25,000/50,000 points in one run; first aircraft; 20 aircraft in one run; and one checkpoint stretch without a death, rewind or loaded state. A score leaderboard receives the current run's score once at natural Game Over, never a saved high score. Normal-course progression plus its win permits Beaten; completing the entire set permits Mastered.

Rewinding actual history or successfully loading a state marks the entire launcher session Casual. Loading also sends `save_loaded`. Starting a new run does not restore Ranked eligibility. Saving without loading and an invalid/empty load do not mark Casual. Test/preview launches are Casual before gameplay events. Event counters and the monotonic session frame are outside save and rewind snapshots.

## Activate the hosted list

1. Claim the game in the [Developer Hub](https://recompstore.com/hub).
2. Obtain the exact game ID from the published PC catalog. Do not substitute the repository name or invent an ID.
3. Generate the list: `node tools/export-achievements.cjs ACTUAL_CATALOG_ID dist/recomp-achievements.json` (create `dist` if needed).
4. Open PC recomps → Achievements, upload/paste that JSON, review it and save. `docs/achievements.template.json` deliberately omits `game`; it is a template, not an already activated list.
5. Test a new Windows 1.1.3 launcher session with dev tools: hello version, list acknowledgment, natural checkpoint/score events, a loaded state, rewind and normal Game Over. Verify the launcher's Casual handling and actual hosted awards before advertising live availability.

## Implementation and local validation

`launcher/AchievementChannel.cs` is a game-specific C# client of the documented Windows named-pipe protocol. It uses local Win32 pipe paths, bounded queues and message sizes, background I/O and bounded shutdown. A missing, busy, malformed or disconnected channel cannot block gameplay; it is disabled for that process without reconnecting and losing Casual state. Event messages are filtered; no arbitrary unlock or memory messages are forwarded. The hello omits the optional game ID because the launcher already identifies the session. Events-only lists acknowledge zero memory rules, zero memory boards and no memory presence script.

Compile `launcher/AchievementChannel.cs` with `tests/AchievementChannelTest.cs` using .NET Framework's compiler and System.Web.Extensions.dll, then run `node tests/achievement-channel.cjs PATH_TO_TEST_EXE`. Run Godot headless with `--path game --script PATH_TO_tests/achievement_events_test.gd` to check tracker rules. `tools/test-achievements.ps1` runs both. No ROM is required for these checks. Full gameplay tests additionally need the player's own imported GameData.

The local fake-launcher tests are protocol checks; they do not prove that the hosted catalog/list is active or that the real launcher's server accepts an award.

Protocol reference: [RecompAchievements](https://github.com/elripalda/RecompAchievements), docs/adding-it.md and docs/SPEC.md at commit `ba51afdb16f59bd6bb3a7171a39c9b7ef2ae96f6`. The custom client does not link the C SDK, rcheevos or cJSON. Its protocol license is preserved in `licenses/RecompAchievements-LICENSE.txt` and packaged in Docs/licenses.
