extends SceneTree
func _init() -> void:
	call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value:
		push_error(message)
		quit(1)
		assert(value, message)
func run() -> void:
	var bindings = load("res://control_bindings.gd").new()
	bindings.overrides["jump/pad"] = "button:6"
	var button = InputEventJoypadButton.new()
	button.device = 12
	button.button_index = 6
	button.pressed = true
	var translated = bindings.translate(button)
	check(translated.size() == 1 and translated[0].keycode == KEY_SPACE and translated[0].pressed, "Button remapping drives jump")
	check(bindings.held("jump"), "Remapped held state")
	check(bindings.translate(button).is_empty(), "Held mapped jump has one edge")
	button.pressed = false
	bindings.translate(button)
	check(not bindings.held("jump"), "Remapped release")
	bindings.overrides["fire/pad"] = "axis:3:1"
	var motion = InputEventJoypadMotion.new()
	motion.axis = 3
	motion.axis_value = 0.8
	check(bindings.translate(motion)[0].keycode == KEY_X and bindings.held("fire"), "Nonstandard trigger remap")
	motion.axis_value = 0.0
	bindings.translate(motion)
	check(not bindings.held("fire"), "Trigger release")
	bindings.overrides["left/key"] = "key:%d" % KEY_Q
	var key = InputEventKey.new()
	key.keycode = KEY_Q
	key.pressed = true
	check(bindings.translate(key)[0].keycode == KEY_LEFT and bindings.held("left"), "Keyboard remap")
	bindings.clear_held()
	check(not bindings.held("left"), "Focus/disconnect releases input")
	var touch = InputEventScreenTouch.new()
	check(bindings.translate(touch) == [touch], "Touch is preserved through remapping")
	bindings.family = "playstation"
	check(bindings.button_name(0, -1) == "CROSS", "PlayStation prompts")
	bindings.family = "switch"
	check(bindings.button_name(0, -1) == "B", "Switch prompts use physical positions")
	check(not bindings.valid_token("axis:99:1", "pad") and not bindings.valid_token("key:-1", "key"), "Reject invalid saved bindings")
	check(bindings.persist() == OK, "Write controls in managed settings")
	var again = load("res://control_bindings.gd").new()
	again.load_settings()
	check(again.overrides == bindings.overrides and again.family == bindings.family, "Bindings survive restart")
	again.overrides.clear()
	again.family = "auto"
	again.persist()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._pause()
	game.menu_row = 4
	game._menu_action()
	check(game.controls_open, "Controls reachable from controller menu")
	var panel = game.get_child(game.get_child_count()-1)
	panel._close()
	await process_frame
	check(not game.controls_open, "Controls closes safely")
	game.menu_row = 5
	game._menu_action()
	check(game.quit_dialog.visible, "Quit reachable from controller menu")
	game.quit_dialog.hide()
	game.queue_free()
	await process_frame
	print("CONTROLLER PASS: remapping, axis release, persistence, families, touch, menu and quit")
	quit()

