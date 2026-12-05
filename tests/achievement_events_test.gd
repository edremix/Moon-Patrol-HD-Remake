extends SceneTree
var messages: Array = []
var failures = 0
func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + label)
func _init() -> void:
	var tracker = load("res://achievement_events.gd").new()
	tracker.sink = func(message): messages.append(message)
	tracker.new_run()
	tracker.tick()
	tracker.score_changed(9900, 50000)
	check(messages.size() == 3, "all crossed score thresholds")
	tracker.score_changed(0, 50000)
	check(messages.size() == 3, "score events deduplicated")
	tracker.checkpoint(0, 1)
	tracker.checkpoint(0, 1)
	check(messages.size() == 5, "checkpoint and clean section once")
	for i in 20:
		tracker.aircraft()
	check(messages.size() == 7, "first aircraft and twenty aircraft")
	tracker.loaded()
	check(messages[-2].t == "casual" and messages[-1].t == "save_loaded", "Casual precedes loaded")
	tracker.casual("rewind")
	check(messages.size() == 9, "session Casual sticky")
	tracker.new_run()
	check(tracker.tainted and tracker.frame == 1, "new run preserves taint and monotonic frame")
	tracker.game_over(12345)
	tracker.game_over(12345)
	check(messages.size() == 10 and messages[-1].value == 12345, "one current-run leaderboard submission")
	tracker.new_run()
	tracker.clean = false
	tracker.checkpoint(0, 5)
	check(messages[-1].name == "normal_f", "normal milestone")
	check(not tracker.emitted.has("clean_section"), "partial restored section not clean")
	tracker.checkpoint(1, 26)
	check(messages[-1].name == "champion_course_clear", "champion clear")
	print("Achievement tracker: ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
