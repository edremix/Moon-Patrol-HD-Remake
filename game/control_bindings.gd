extends RefCounted
## User overrides, stored separately from save-state snapshots.
const Source = preload("res://asset_source.gd")
const ACTIONS = ["left", "right", "jump", "fire", "auto_fire", "turbo_fire", "rewind", "pause", "start", "coin", "save", "load", "mute", "graphics", "display"]
const KEYS = {"left": KEY_LEFT, "right": KEY_RIGHT, "jump": KEY_SPACE, "fire": KEY_X, "auto_fire": KEY_G, "turbo_fire": KEY_V, "rewind": KEY_Y, "pause": KEY_P, "start": KEY_ENTER, "coin": KEY_5, "save": KEY_F5, "load": KEY_F9, "mute": KEY_M, "graphics": KEY_H, "display": KEY_F11}
const BUTTONS = {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "jump": JOY_BUTTON_A, "fire": JOY_BUTTON_X, "auto_fire": -1, "turbo_fire": -1, "rewind": JOY_BUTTON_Y, "pause": JOY_BUTTON_START, "start": JOY_BUTTON_A, "coin": -1, "save": JOY_BUTTON_X, "load": JOY_BUTTON_Y, "mute": JOY_BUTTON_LEFT_SHOULDER, "graphics": JOY_BUTTON_RIGHT_STICK, "display": -1}
var overrides: Dictionary = {}
var down: Dictionary = {}
var axis_down: Dictionary = {}
var deadzone = 0.18
var family = "auto"
var aspect_mode = "auto"
var resolution = "1920x1080"
var window_mode = "borderless"

func load_settings() -> void:
	var file = ConfigFile.new()
	if file.load(Source.user_path("settings/controls.cfg")) != OK:
		return
	deadzone = clampf(float(file.get_value("input", "deadzone", 0.18)), 0.05, 0.5)
	family = str(file.get_value("input", "family", "auto"))
	if family not in ["auto", "xbox", "playstation", "switch", "generic"]:
		family = "auto"
	aspect_mode = str(file.get_value("video", "aspect", "auto"))
	if aspect_mode not in ["auto", "4:3", "16:9", "21:9", "32:9"]:
		aspect_mode = "auto"
	resolution = str(file.get_value("video", "resolution", "1920x1080"))
	window_mode = str(file.get_value("video", "window_mode", "borderless"))
	if window_mode not in ["borderless", "windowed"]:
		window_mode = "borderless"
	for action in ACTIONS:
		for kind in ["key", "pad"]:
			var id = action + "/" + kind
			var token = str(file.get_value("bindings", id, ""))
			if kind == "key" and token.begins_with("keyname:"):
				var key_name = token.trim_prefix("keyname:")
				if key_name.length() == 2 and key_name.begins_with("D") and key_name[1].is_valid_int():
					key_name = key_name[1]
				var key_code = KEY_0 + int(key_name) if key_name.length() == 1 and key_name.is_valid_int() else OS.find_keycode_from_string(key_name)
				if key_name == "Space":
					key_code = KEY_SPACE
				elif key_name in ["Return", "Enter"]:
					key_code = KEY_ENTER
				elif key_name == "Escape":
					key_code = KEY_ESCAPE
				token = "key:%d" % key_code if key_code > 0 else ""
			if valid_token(token, kind):
				overrides[id] = token

func valid_token(token: String, kind: String) -> bool:
	var parts = token.split(":")
	if parts.size() < 2 or not parts[1].is_valid_int():
		return false
	var index = int(parts[1])
	if kind == "key":
		return parts[0] == "key" and index > 0 and index < (1 << 25)
	return (parts[0] == "button" and index >= 0 and index < 128) or (parts[0] == "axis" and index >= 0 and index < 16 and parts.size() == 3 and parts[2] in ["-1", "1"])

func persist() -> Error:
	var file = ConfigFile.new()
	file.set_value("input", "deadzone", deadzone)
	file.set_value("input", "family", family)
	file.set_value("video", "aspect", aspect_mode)
	file.set_value("video", "resolution", resolution)
	file.set_value("video", "window_mode", window_mode)
	for id in overrides:
		file.set_value("bindings", id, overrides[id])
	var path = Source.user_path("settings/controls.cfg")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	return file.save(path)

func token_for(event: InputEvent) -> String:
	if event is InputEventKey and event.pressed and not event.echo:
		return "key:%d" % event.keycode
	if event is InputEventJoypadButton and event.pressed:
		return "button:%d" % event.button_index
	if event is InputEventJoypadMotion and absf(event.axis_value) > 0.65:
		return "axis:%d:%d" % [event.axis, 1 if event.axis_value > 0 else -1]
	return ""

func held(action: String) -> bool:
	for kind in ["key", "pad"]:
		var token: String = overrides.get(action + "/" + kind, "")
		if down.get(token, false):
			return true
	if not overrides.has(action + "/key") and down.get("key:%d" % KEYS[action], false):
		return true
	if not overrides.has(action + "/pad") and BUTTONS[action] >= 0 and down.get("button:%d" % BUTTONS[action], false):
		return true
	return false

func clear_held() -> void:
	down.clear()
	axis_down.clear()

func translate(event: InputEvent) -> Array[InputEvent]:
	if event is InputEventKey and event.echo:
		return []
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return [event]
	var kind = "key" if event is InputEventKey else "pad"
	var token = ""
	var pressed = false
	if event is InputEventKey:
		token = "key:%d" % event.keycode
		pressed = event.pressed
	elif event is InputEventJoypadButton:
		token = "button:%d" % event.button_index
		pressed = event.pressed
		if pressed and down.get(token, false):
			return []
	var result: Array[InputEvent] = []
	if event is InputEventJoypadMotion:
		for direction in [-1, 1]:
			var axis_token = "axis:%d:%d" % [event.axis, direction]
			var active = event.axis_value * direction > maxf(deadzone, 0.2)
			if active != bool(axis_down.get(axis_token, false)):
				axis_down[axis_token] = active
				down[axis_token] = active
				for action in ACTIONS:
					if overrides.get(action + "/pad", "") == axis_token:
						result.append(key_event(action, active))
	else:
		down[token] = pressed
		for action in ACTIONS:
			if overrides.get(action + "/" + kind, "") == token:
				result.append(key_event(action, pressed))
	# Existing defaults remain active unless that action was explicitly rebound.
	var suppress = not result.is_empty()
	if event is InputEventJoypadMotion:
		for binding in overrides.values():
			if str(binding).begins_with("axis:%d:" % event.axis):
				suppress = true
	if event is InputEventKey:
		for action in ACTIONS:
			if KEYS[action] == event.keycode and overrides.has(action + "/key"):
				suppress = true
	elif event is InputEventJoypadButton:
		for action in ACTIONS:
			if BUTTONS[action] == event.button_index and overrides.has(action + "/pad") and action not in ["start", "save", "load"]:
				suppress = true
	if not suppress:
		result.append(event)
	return result

func key_event(action: String, pressed: bool) -> InputEventKey:
	var event = InputEventKey.new()
	event.keycode = KEYS[action]
	event.pressed = pressed
	return event

func detected_family(device: int) -> String:
	if family != "auto":
		return family
	var name = Input.get_joy_name(device).to_lower() if device >= 0 else ""
	if name.contains("playstation") or name.contains("dualshock") or name.contains("dualsense") or name.contains("ps4") or name.contains("ps5"):
		return "playstation"
	if name.contains("nintendo") or name.contains("switch"):
		return "switch"
	var supplied = OS.get_environment("RECOMPLAUNCHER_PAD").to_lower()
	return supplied if supplied in ["xbox", "playstation", "switch"] else "xbox"

func button_name(index: int, device: int) -> String:
	var style = detected_family(device)
	if index < 4:
		if style == "playstation":
			return ["CROSS", "CIRCLE", "SQUARE", "TRIANGLE"][index]
		if style == "switch":
			return ["B", "A", "Y", "X"][index]
		if style == "generic":
			return "BUTTON %d" % (index + 1)
		return ["A", "B", "X", "Y"][index]
	return {JOY_BUTTON_START: "OPTIONS" if style == "playstation" else "START", JOY_BUTTON_BACK: "SELECT", JOY_BUTTON_LEFT_SHOULDER: "L1" if style == "playstation" else "LB", JOY_BUTTON_RIGHT_SHOULDER: "R1" if style == "playstation" else "RB", JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS", JOY_BUTTON_DPAD_LEFT: "LEFT", JOY_BUTTON_DPAD_RIGHT: "RIGHT"}.get(index, "BUTTON %d" % (index + 1))

func label(action: String, device: int, pad: bool = true) -> String:
	var token: String = overrides.get(action + ("/pad" if pad else "/key"), "")
	if token.is_empty():
		return ("UNBOUND" if BUTTONS[action] < 0 else button_name(BUTTONS[action], device)) if pad else OS.get_keycode_string(KEYS[action])
	var parts = token.split(":")
	if parts[0] == "axis":
		return "AXIS %s%s" % [parts[1], "+" if parts[2] == "1" else "-"]
	return button_name(int(parts[1]), device) if pad else OS.get_keycode_string(int(parts[1]))
