extends Node2D
## Native gameplay. No CPU, ROM interpreter or emulation core.
const GROUND = 208.0
const WHITE = Color("fff4dc")
const CYAN = Color("4affee")
const PINK = Color("f759bd")
const LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const VERSION = "1.4.0"
const AssetSource = preload("res://asset_source.gd")
var achievements = preload("res://achievement_events.gd").new()
var assets_ready = false
var import_open = false
var import_shortcut: Button
var controls = preload("res://control_bindings.gd").new()
var controls_open = false
var quit_dialog: ConfirmationDialog
var input_focused = true
const CourseData = preload("res://course_data.gd")
const OriginalMotion = preload("res://original_motion.gd")
var atlas: Texture2D = AssetSource.texture("sprites.png")
var mountains: Texture2D = AssetSource.texture("background0.png")
var hills: Texture2D = AssetSource.texture("background1.png")
var city: Texture2D = AssetSource.texture("background2.png")
var font_atlas: Texture2D = AssetSource.texture("tiles.png")
var state = "title"
var score = 0
var highscore = 10000
var lives = 3
var credits = 0
var checkpoint = 0
var course = 0
var distance = 0.0
var elapsed = 0.0
var clock = 0.0
var x = 62.0
var jump_y = 0.0
var velocity_y = 0.0
var speed = 48.0
var fire_cooldown = 0.0
var death_timer = 0.0
var banner_timer = 0.0
var checkpoint_time = 0.0
var next_obstacle = 190.0
var next_enemy = 7.0
var obstacle_number = 0
var enemies: Array[Dictionary] = []
var obstacles: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var bombs: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var touch_points: Dictionary = {}
var muted = false
var audio: AudioStreamPlayer
var synth: AudioStreamGeneratorPlayback
var sound_phase = 0.0
var sound_time = 0.0
var sound_freq = 0.0
var sound_length = 0.0
var sound_kind = ""
var melody_step = -1
var saved_checkpoint = 0
var gamepad_start_was = false
var screenshot_mode = false
var hd_enabled = true
var hd_sky = preload("res://assets/hd/sky.svg")
var hd_far = preload("res://assets/hd/mountains.svg")
var hd_near = preload("res://assets/hd/hills.svg")
var hd_rover = preload("res://assets/hd/rover.svg")
var hd_ufo = preload("res://assets/hd/ufo.svg")
var hd_rock = preload("res://assets/hd/rock.svg")
var hd_font_atlas: Texture2D = preload("res://assets/hd/font-atlas.png")
var hd_ui_font: FontVariation = FontVariation.new()
var active_pad = -1
var pad_buttons: Dictionary = {}
var pad_axis = 0.0
var pad_trigger = 0.0
var music: AudioStreamPlayer
var music_next = ""
var music_track = ""
var route: Array[Dictionary] = []
var route_cursor = 0
var groups: Dictionary = {}
var next_group = 0
var test_mode = false
var capture_path = "res://../Vorschau.png"
var route_start_section = 0
var original_motion: RefCounted
var pending_air: Array[Dictionary] = []
var air_timer = 0.0
var fire_was_held = false
var forward_slot = 0.0
var caution = 0
var caution_until = 0.0
var intro_remaining = 0.0
var jump_world_y = 208.0
var test_invulnerable = false
var skip_music = false
var applied_events = 0
const REWIND_FIELDS = ["state", "score", "highscore", "lives", "credits", "checkpoint", "course", "distance", "elapsed", "clock", "x", "jump_y", "velocity_y", "speed", "fire_cooldown", "death_timer", "banner_timer", "checkpoint_time", "next_obstacle", "next_enemy", "obstacle_number", "saved_checkpoint", "route_cursor", "route_start_section", "next_group", "air_timer", "fire_was_held", "forward_slot", "caution", "caution_until", "intro_remaining", "jump_world_y", "applied_events"]
const REWIND_ARRAYS = ["enemies", "obstacles", "shots", "bombs", "particles", "pending_air"]
var game_rng = RandomNumberGenerator.new()
var rewind_history: Array[Dictionary] = []
var rewinding = false
var rewind_timer = 0.0
var rewind_key_down = false
var rewind_music: Dictionary = {}

func _snapshot() -> Dictionary:
	var result: Dictionary = {}
	for field in REWIND_FIELDS:
		result[field] = get(field)
	for field in REWIND_ARRAYS:
		result[field] = get(field).duplicate(true)
	result.groups = groups.duplicate(true)
	result.rng = game_rng.state
	result.motion = {}
	for field in ["x_fp", "vx_fp", "road_fp", "frame", "remainder"]:
		result.motion[field] = original_motion.get(field)
	result.music = {"track": music_track, "next": music_next, "position": music.get_playback_position(), "playing": music.playing}
	return result

func _restore_snapshot(snapshot: Dictionary) -> void:
	var previous_course = course
	for field in REWIND_FIELDS:
		set(field, snapshot[field])
	for field in REWIND_ARRAYS:
		get(field).assign(snapshot[field].duplicate(true))
	groups = snapshot.groups.duplicate(true)
	game_rng.state = snapshot.rng
	if previous_course != course:
		route = CourseData.build(course > 0)
	for field in snapshot.motion:
		original_motion.set(field, snapshot.motion[field])
	rewind_music = snapshot.music.duplicate()

func _record_rewind() -> void:
	rewind_history.append(_snapshot())
	if rewind_history.size() > 901:
		rewind_history.pop_front()

func _rewind_held() -> bool:
	return not save_menu and (rewind_key_down or controls.held("rewind") or (active_pad >= 0 and pad_buttons.get(JOY_BUTTON_Y, false)) or (mobile_layout and _touch_control("rewind")))

func _end_rewind() -> void:
	rewinding = false
	audio.play()
	synth = audio.get_stream_playback()
	sound_time = 0
	music.stream_paused = false
	if not rewind_music.is_empty():
		if rewind_music.playing:
			_play_music(rewind_music.track, rewind_music.next)
			music.seek(rewind_music.position)
		else:
			music.stop()


# Three persistent native save slots. No objects or executable resources in files.
const SAVE_FORMAT = 1
var selected_slot = 1
var save_menu = false
var menu_previous_state = "title"
var menu_row = 0
var menu_axis_latched = false
var notice = ""
var notice_until = 0
var save_root = AssetSource.user_path("states")

func _message(value: String) -> void:
	notice = value
	notice_until = Time.get_ticks_msec() + 3000
	queue_redraw()

func _slot_path(slot: int) -> String:
	return save_root + "/slot_%d.mps" % slot

func _read_slot(slot: int) -> Dictionary:
	var file = FileAccess.open(_slot_path(slot), FileAccess.READ)
	if file == null or file.get_length() > 4194304:
		return {}
	var value: Variant = file.get_var(false)
	if not value is Dictionary or value.get("format", 0) != SAVE_FORMAT or value.get("game", "") != "moonpatrol-native":
		return {}
	var snapshot: Variant = value.get("snapshot")
	if not snapshot is Dictionary:
		return {}
	for field in REWIND_FIELDS:
		if not snapshot.has(field):
			return {}
		if field == "state":
			if not snapshot[field] is String:
				return {}
		elif field == "fire_was_held":
			if not snapshot[field] is bool:
				return {}
		elif not (snapshot[field] is int or snapshot[field] is float) or not is_finite(float(snapshot[field])):
			return {}
	for field in REWIND_ARRAYS:
		if not snapshot.get(field) is Array:
			return {}
		for item in snapshot[field]:
			if not item is Dictionary:
				return {}
	if not snapshot.get("groups") is Dictionary or not snapshot.get("motion") is Dictionary or not snapshot.get("music") is Dictionary or not snapshot.get("rng") is int:
		return {}
	for field in ["x_fp", "vx_fp", "road_fp", "frame", "remainder"]:
		if not snapshot.motion.has(field) or not (snapshot.motion[field] is int or snapshot.motion[field] is float):
			return {}
	if snapshot.state not in ["playing", "dying"] or snapshot.checkpoint < 0 or snapshot.checkpoint > 25 or snapshot.course < 0 or snapshot.lives < 0 or snapshot.distance < 0 or not is_finite(snapshot.distance):
		return {}
	if not snapshot.music.get("track") is String or not snapshot.music.get("next") is String or not snapshot.music.get("playing") is bool or not (snapshot.music.get("position") is int or snapshot.music.get("position") is float):
		return {}
	if snapshot.music.next not in ["", "main_theme"]:
		return {}
	if snapshot.music.track not in ["", "game_start", "main_theme", "stage_clear", "game_over", "course_clear", "life_lost"]:
		return {}
	return value

func _save_state(slot: int = selected_slot) -> bool:
	var actual_state = menu_previous_state if save_menu else state
	if rewinding or actual_state not in ["playing", "dying"]:
		_message("NO ACTIVE GAME")
		return false
	if DirAccess.make_dir_recursive_absolute(save_root) != OK:
		_message("SAVE FAILED")
		return false
	var snapshot = _snapshot()
	snapshot.state = actual_state
	# A paused stream is still an active music track.
	snapshot.music.playing = music.playing
	var payload = {"format": SAVE_FORMAT, "game": "moonpatrol-native", "saved_at": Time.get_datetime_string_from_system(), "snapshot": snapshot}
	var temporary = _slot_path(slot) + ".tmp"
	var file = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		_message("SAVE FAILED")
		return false
	file.store_var(payload, false)
	file.flush()
	var error = file.get_error()
	file.close()
	if error != OK or DirAccess.rename_absolute(temporary, _slot_path(slot)) != OK:
		_message("SAVE FAILED")
		return false
	_message("SLOT %d SAVED" % slot)
	return true

func _load_state(slot: int = selected_slot) -> bool:
	var payload = _read_slot(slot)
	if payload.is_empty():
		_message("SLOT EMPTY OR INVALID")
		return false
	if original_motion == null:
		original_motion = OriginalMotion.new(CourseData.DATA)
	achievements.loaded()
	route = CourseData.build(payload.snapshot.course > 0)
	_restore_snapshot(payload.snapshot)
	save_menu = false
	rewind_history.clear()
	rewind_timer = 0
	rewind_key_down = false
	pad_buttons.clear()
	touch_points.clear()
	pad_axis = 0
	pad_trigger = 0
	_end_rewind()
	music.stream_paused = false
	_message("SLOT %d LOADED" % slot)
	return true

func _open_controls() -> void:
	if controls_open:
		return
	controls_open = true
	controls.clear_held()
	pad_buttons.clear()
	pad_axis = 0
	pad_trigger = 0
	var panel = preload("res://controls_menu.gd").new()
	panel.bindings = controls
	panel.device = active_pad
	panel.closed.connect(func(): controls_open = false; pad_buttons.clear(); rewind_key_down = false)
	panel.display_changed.connect(_apply_display_settings)
	add_child(panel)
	get_viewport().set_input_as_handled()

func _confirm_quit() -> void:
	if quit_dialog == null:
		quit_dialog = ConfirmationDialog.new()
		quit_dialog.title = "Quit Moon Patrol HD"
		quit_dialog.dialog_text = "Return to the launcher? Save your current run in a slot first if you want to resume it."
		quit_dialog.ok_button_text = "QUIT GAME"
		quit_dialog.cancel_button_text = "BACK"
		quit_dialog.confirmed.connect(_shutdown)
		add_child(quit_dialog)
	controls.clear_held()
	quit_dialog.popup_centered(Vector2i(640, 200))
	quit_dialog.get_cancel_button().grab_focus()
	get_viewport().set_input_as_handled()

func _menu_action() -> void:
	match menu_row:
		0: selected_slot = selected_slot % 3 + 1
		1: _save_state()
		2: _load_state()
		3: _pause()
		4: _open_controls()
		5: _confirm_quit()

func _menu_pad(button: int) -> void:
	match button:
		JOY_BUTTON_DPAD_UP: menu_row = posmod(menu_row - 1, 6)
		JOY_BUTTON_DPAD_DOWN: menu_row = (menu_row + 1) % 6
		JOY_BUTTON_DPAD_LEFT: selected_slot = posmod(selected_slot - 2, 3) + 1
		JOY_BUTTON_DPAD_RIGHT: selected_slot = selected_slot % 3 + 1
		JOY_BUTTON_A: _menu_action()
		JOY_BUTTON_X: _save_state()
		JOY_BUTTON_Y: _load_state()
		JOY_BUTTON_B, JOY_BUTTON_START: _pause()
	queue_redraw()

func _draw_save_menu() -> void:
	draw_rect(Rect2(12, 42, 232, 193), Color(0.02, 0.04, 0.1, 0.97))
	_center("SAVE STATES", 55, CYAN)
	var rows = ["< SLOT %d >" % selected_slot, "SAVE  " + controls.button_name(JOY_BUTTON_X, active_pad), "LOAD  " + controls.button_name(JOY_BUTTON_Y, active_pad), "BACK", "CONTROLS", "QUIT GAME"]
	for row in 6:
		draw_style_box(_button_style(menu_row == row), Rect2(20, 73 + row * 20, 216, 18))
		_center(rows[row], 77 + row * 20, CYAN if menu_row == row else WHITE)
	var payload = _read_slot(selected_slot)
	_center("EMPTY SLOT" if payload.is_empty() else "%06d POINTS  %d LIVES" % [payload.snapshot.score, payload.snapshot.lives], 199, WHITE)
	_center(controls.button_name(JOY_BUTTON_A, active_pad) + " SELECT / " + controls.button_name(JOY_BUTTON_B, active_pad) + " BACK" if active_pad >= 0 else "ENTER SELECT / ESC BACK", 218, CYAN)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		input_focused = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		input_focused = false
	if import_open or not assets_ready:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		controls.clear_held()
		rewind_key_down = false
		pad_buttons.clear()
		pad_axis = 0
		pad_trigger = 0
		touch_points.clear()
		if rewinding:
			_end_rewind()
		if state == "playing" and not save_menu:
			_pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_pause()

func _ready() -> void:
	hd_ui_font.base_font = preload("res://assets/hd/Oxanium-Variable.ttf")
	hd_ui_font.variation_opentype = {"wght": 900.0}
	controls.load_settings()
	for argument in OS.get_cmdline_user_args():
		if argument.contains("test") or argument.contains("preview") or argument.begins_with("--section") or argument.begins_with("--distance"):
			achievements.casual("debug")
	if OS.get_name() == "Android":
		_update_layout()
		var overlay = CanvasLayer.new()
		overlay.layer = 20
		add_child(overlay)
		import_shortcut = Button.new()
		import_shortcut.text = "ROM / MUSIC"
		import_shortcut.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		import_shortcut.offset_left = -210
		import_shortcut.offset_right = -12
		import_shortcut.offset_top = 12
		import_shortcut.offset_bottom = 68
		import_shortcut.pressed.connect(_open_import)
		overlay.add_child(import_shortcut)
	_apply_display_settings(true)
	assets_ready = AssetSource.ready() and CourseData.ensure_loaded()
	if "--audit-assets" in OS.get_cmdline_user_args():
		for name in ["original_course.json","sprites.png","tiles.png","background0.png","background1.png","background2.png","music/main_theme.wav"]:
			print("BUNDLED_ASSET ", name, " = ", FileAccess.file_exists("res://assets/" + name) or ResourceLoader.exists("res://assets/" + name))
	if not assets_ready:
		queue_redraw()
		if OS.get_name() == "Android" or "--import-menu" in OS.get_cmdline_user_args():
			_open_import.call_deferred()
		return
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	randomize()
	game_rng.randomize()
	Input.joy_connection_changed.connect(_on_pad_connection)
	var connected = Input.get_connected_joypads()
	if not connected.is_empty():
		active_pad = connected[0]
	var save = ConfigFile.new()
	if save.load(AssetSource.user_path("score.cfg")) == OK:
		highscore = save.get_value("game", "highscore", 10000)
		hd_enabled = save.get_value("settings", "hd", true)
		muted = save.get_value("settings", "muted", false)
	# RecompLauncher settings arrive as launch arguments, so apply them after the
	# standalone INI fallback and before any audio or graphics are initialized.
	for argument in OS.get_cmdline_user_args():
		if argument == "--graphics=hd":
			hd_enabled = true
		elif argument == "--graphics=pixels":
			hd_enabled = false
		elif argument == "--sound=on":
			muted = false
		elif argument == "--sound=muted":
			muted = true
	audio = AudioStreamPlayer.new()
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 22050
	generator.buffer_length = 0.12
	audio.stream = generator
	add_child(audio)
	audio.play()
	synth = audio.get_stream_playback()
	music = AudioStreamPlayer.new()
	music.volume_db = -7.0
	add_child(music)
	music.finished.connect(_on_music_finished)
	_play_music("main_theme")
	if "--achievement-test" in OS.get_cmdline_user_args():
		test_mode = true
		_achievement_test.call_deferred()
	if "--state-restart-test" in OS.get_cmdline_user_args():
		test_mode = true
		_state_restart_test.call_deferred()
	if "--smoke-test" in OS.get_cmdline_user_args():
		test_mode = true
		_smoke_test.call_deferred()
	if "--title-preview" in OS.get_cmdline_user_args():
		screenshot_mode = true
		capture_path = "res://../Release-1.1-Titel.png"
		_capture_preview.call_deferred()
	if "--preview" in OS.get_cmdline_user_args():
		screenshot_mode = true
		_start_game()
		distance = 330
		obstacles.append({"x": 154.0, "kind": "rock", "w": 14.0})
		obstacles.append({"x": 224.0, "kind": "crater", "w": 25.0})
		enemies.append({"x": 173.0, "y": 66.0, "phase": 0.0, "bomb": 5.0, "type": 0})
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--section="):
				course = 1 if "--champion" in OS.get_cmdline_user_args() else 0
				checkpoint = clampi(arg.get_slice("=", 1).to_int(), 0, 25)
				distance = checkpoint * CourseData.LENGTH + (220 if course > 0 and checkpoint == 7 else 0)
				_reset_field()
				_process_route()
			if arg.begins_with("--capture="):
				capture_path = arg.trim_prefix("--capture=")
			if arg.begins_with("--distance="):
				distance = maxf(0,arg.trim_prefix("--distance=").to_float())
				_reset_field()
				_process_route()
		if "--save-menu-preview" in OS.get_cmdline_user_args():
			_pause()
		_capture_preview.call_deferred()

func _capture_preview() -> void:
	for frame in 24:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_path)
	_shutdown()

func _course_test() -> void:
	assert(CourseData.LENGTH == 1280, "Original checkpoint spacing")
	assert(CourseData.DATA.raw.size() == 665, "Complete original script")
	for current_course in 2:
		var markers: Array = CourseData.DATA.courses[current_course].markers
		assert(markers.size() == 27 and markers[26] == 33280, "Complete course markers")
		for index in 27:
			assert(markers[index] == index * 1280, "Byte-exact marker positions")
	print("COURSE MARKERS PASS: validated imported data; private trace fixture not distributed")
	skip_music = true
	test_invulnerable = true
	var before_events = applied_events
	course = 0
	distance = 0
	checkpoint = 0
	saved_checkpoint = 0
	_reset_field()
	state = "playing"
	for current_course in 2:
		for frame in 32000:
			_process_route()
			_update_game(OriginalMotion.TICK)
			if course > current_course:
				break
		assert(course == current_course + 1, "Full native course simulation completes")
	var expected = CourseData.DATA.courses[0].events.size() + CourseData.DATA.courses[1].events.size()
	assert(applied_events - before_events == expected, "Every original script command consumed")
	print("ORIGINAL COURSE PASS: ", expected, " commands consumed through both courses")
	skip_music = false
	test_invulnerable = false

func _shutdown() -> void:
	_save_score()
	if music != null:
		music.stop()
		music.stream = null
	if audio != null:
		audio.stop()
		audio.stream = null
	synth = null
	# Let the audio thread release stopped playbacks before the process exits.
	get_tree().create_timer(0.25).timeout.connect(get_tree().quit)

func _exit_tree() -> void:
	_save_score()

func _open_import() -> void:
	if OS.get_environment("RECOMPLAUNCHER") == "1":
		return # Easy Setup owns content selection in a launcher-managed desktop session.
	if import_open:
		return
	import_open = true
	var menu = preload("res://import_menu.gd").new()
	menu.has_data = assets_ready
	menu.closed.connect(func():
		CourseData.DATA.clear()
		get_tree().reload_current_scene())
	add_child(menu)

func _input(event: InputEvent) -> void:
	if not input_focused:
		return
	if controls_open or (quit_dialog != null and quit_dialog.visible):
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.3):
			_select_pad(event.device)
		if event.device != active_pad:
			return
	# Standard navigation is always available, even after gameplay rebinding.
	if save_menu and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		_input_mapped(event)
		return
	for mapped in controls.translate(event):
		_input_mapped(mapped)

func _input_mapped(event: InputEvent) -> void:
	if import_open:
		return
	if not assets_ready:
		return
	if state == "title" and ((event is InputEventKey and event.pressed and event.keycode == KEY_I) or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK)):
		_open_import()
		return
	if event is InputEventKey and event.pressed and not event.echo and not rewinding:
		if event.keycode == KEY_F5:
			_save_state()
			return
		if event.keycode == KEY_F9:
			_load_state()
			return
		if save_menu:
			match event.keycode:
				KEY_LEFT: selected_slot = posmod(selected_slot - 2, 3) + 1
				KEY_RIGHT: selected_slot = selected_slot % 3 + 1
				KEY_UP: menu_row = posmod(menu_row - 1, 6)
				KEY_DOWN: menu_row = (menu_row + 1) % 6
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _menu_action()
				KEY_ESCAPE, KEY_P: _pause()
			queue_redraw()
			return
	if event is InputEventKey and event.keycode == KEY_Y:
		rewind_key_down = event.pressed
	if event is InputEventJoypadMotion:
		if absf(event.axis_value) > 0.2:
			_select_pad(event.device)
		if event.device == active_pad:
			if save_menu and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
				if absf(event.axis_value) < 0.3:
					menu_axis_latched = false
				elif absf(event.axis_value) > 0.6 and not menu_axis_latched:
					menu_axis_latched = true
					if event.axis == JOY_AXIS_LEFT_X:
						selected_slot = posmod(selected_slot - 1 + (1 if event.axis_value > 0 else -1), 3) + 1
					else:
						menu_row = posmod(menu_row + (1 if event.axis_value > 0 else -1), 6)
			elif event.axis == JOY_AXIS_LEFT_X:
				pad_axis = event.axis_value
			elif event.axis == JOY_AXIS_TRIGGER_RIGHT:
				pad_trigger = event.axis_value
	if event is InputEventJoypadButton:
		if event.pressed:
			_select_pad(event.device)
		if event.device == active_pad:
			var was_pressed: bool = pad_buttons.get(event.button_index, false)
			pad_buttons[event.button_index] = event.pressed
			if event.pressed and not was_pressed and not rewinding and not _rewind_held():
				_pad_pressed(event.button_index)
	if event is InputEventKey and event.pressed and not event.echo and not rewinding and not _rewind_held():
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				_start_or_credit()
			KEY_5:
				credits += 1
				_tone("coin", 1100, 0.18)
			KEY_SPACE, KEY_Z, KEY_UP:
				_jump()
			KEY_ESCAPE, KEY_P:
				_pause()
			KEY_M:
				muted = not muted
			KEY_H:
				hd_enabled = not hd_enabled
			KEY_F11:
				controls.window_mode = "windowed" if controls.window_mode == "borderless" else "borderless"
				controls.persist()
				_apply_display_settings()
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_points[event.index] = _screen_to_game(event.position)
			_touch_pressed(_screen_to_game(event.position))
		else:
			touch_points.erase(event.index)
	if event is InputEventScreenDrag:
		touch_points[event.index] = _screen_to_game(event.position)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			touch_points[-1] = _screen_to_game(event.position)
			_touch_pressed(_screen_to_game(event.position))
		else:
			touch_points.erase(-1)

func _select_pad(device: int) -> void:
	if active_pad != device:
		controls.clear_held()
		pad_buttons.clear()
		pad_axis = 0
		pad_trigger = 0
		active_pad = device

func _on_pad_connection(device: int, connected: bool) -> void:
	controls.clear_held()
	_message("GAMEPAD CONNECTED" if connected else "GAMEPAD DISCONNECTED")
	if connected and active_pad < 0:
		_select_pad(device)
	elif not connected and active_pad == device:
		if rewinding:
			_end_rewind()
		active_pad = -1
		pad_buttons.clear()
		pad_axis = 0
		pad_trigger = 0
		if state == "playing":
			_pause()

func _pad_pressed(button: int) -> void:
	if save_menu:
		_menu_pad(button)
		return
	match button:
		JOY_BUTTON_START:
			if state in ["title", "gameover"]:
				_start_or_credit()
			else:
				_pause()
		JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_DPAD_UP:
			if state in ["title", "gameover", "paused"]:
				_start_or_credit()
			else:
				_jump()
		JOY_BUTTON_BACK:
			credits += 1
			_tone("coin", 1100, 0.18)
		JOY_BUTTON_LEFT_STICK:
			_pause()
		JOY_BUTTON_LEFT_SHOULDER:
			muted = not muted
		JOY_BUTTON_RIGHT_STICK:
			hd_enabled = not hd_enabled

func _horizontal_input() -> float:
	if _held("left") or _held("right"):
		return float(_held("right")) - float(_held("left"))
	if controls.overrides.has("left/pad") or controls.overrides.has("right/pad"):
		return 0.0
	if absf(pad_axis) <= controls.deadzone:
		return 0.0
	return signf(pad_axis) * (absf(pad_axis) - controls.deadzone) / (1.0 - controls.deadzone)

func _rumble(strength: float, duration: float) -> void:
	if active_pad in Input.get_connected_joypads():
		Input.start_joy_vibration(active_pad, strength * 0.4, strength, duration)

func _play_music(track: String, next_track: String = "") -> void:
	if skip_music:
		return
	var path = AssetSource.path("music/" + track + ".wav")
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		push_warning("Music asset is missing: " + path)
		return
	music_track = track
	music_next = next_track
	var stream: AudioStreamWAV = load(path) if path.begins_with("res://") else AudioStreamWAV.load_from_file(path)
	if stream == null:
		push_warning("Music asset could not be loaded: " + path)
		return
	if track == "main_theme":
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		stream.loop_begin = 0
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.stream = stream
	music.play()

func _on_music_finished() -> void:
	if rewinding:
		return
	if not music_next.is_empty():
		var next = music_next
		music_next = ""
		_play_music(next)

func _touch_pressed(pos: Vector2) -> void:
	if save_menu:
		for row in 6:
			if Rect2(20, 73 + row * 20, 216, 18).has_point(pos):
				menu_row = row
				if row == 0:
					selected_slot = posmod(selected_slot - 1 + (-1 if pos.x < 128 else 1), 3) + 1
				else:
					_menu_action()
				return
		return
	if pos.y < 25 and pos.x >= 192 and pos.x <= 224:
		_pause()
		return
	if rewinding or _rewind_held():
		return
	if pos.y < 25 and pos.x > 220:
		_pause()
	elif state in ["title", "gameover"]:
		_start_or_credit()
	elif state == "paused":
		_pause()
	elif _touch_rects()["jump"].has_point(pos):
		_jump()

func _pause() -> void:
	controls.clear_held()
	menu_axis_latched = false
	pad_axis = 0
	pad_trigger = 0
	rewind_key_down = false
	touch_points.clear()
	if save_menu:
		state = menu_previous_state
		save_menu = false
	else:
		menu_previous_state = state
		state = "paused"
		save_menu = true
		menu_row = 0
	queue_redraw()

func _start_or_credit() -> void:
	if state in ["title", "gameover"]:
		if credits == 0:
			credits = 1
		_start_game()
	elif state == "paused":
		_pause()

func _start_game() -> void:
	achievements.new_run()
	save_menu = false
	rewind_history.clear()
	rewind_music.clear()
	rewind_timer = 0
	credits = maxi(0, credits - 1)
	score = 0
	lives = 3
	checkpoint = 0
	saved_checkpoint = 0
	course = 0
	distance = 0
	elapsed = 0
	checkpoint_time = 0
	obstacle_number = 0
	_reset_field()
	state = "playing"
	banner_timer = 2.0
	_play_music("game_start", "main_theme")
	intro_remaining = 260.0 / OriginalMotion.FPS if not test_mode else 0.0

func _reset_field() -> void:
	obstacles.clear()
	enemies.clear()
	shots.clear()
	bombs.clear()
	particles.clear()
	x = 62
	jump_y = 0
	velocity_y = 0
	speed = 48
	next_obstacle = distance + 170
	next_enemy = elapsed + 4
	fire_cooldown = 0
	original_motion = OriginalMotion.new(CourseData.DATA)
	x = 80
	pending_air.clear()
	air_timer = 0
	forward_slot = 0
	fire_was_held = false
	caution = 0
	route = CourseData.build(course > 0)
	route_cursor = 0
	route_start_section = int(distance / CourseData.LENGTH)
	groups.clear()
	while route_cursor < route.size() and (route[route_cursor].at < distance - 40 or route[route_cursor].section < int(distance / CourseData.LENGTH)):
		route_cursor += 1

func _held(control: String) -> bool:
	if controls.held(control):
		return true
	if control == "left" and not controls.overrides.has("left/key") and (Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)):
		return true
	if control == "right" and not controls.overrides.has("right/key") and (Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D)):
		return true
	if control == "fire" and not controls.overrides.has("fire/key") and (Input.is_physical_key_pressed(KEY_X) or Input.is_physical_key_pressed(KEY_CTRL)):
		return true
	if active_pad >= 0:
		if control == "left" and not controls.overrides.has("left/pad") and pad_buttons.get(JOY_BUTTON_DPAD_LEFT, false):
			return true
		if control == "right" and not controls.overrides.has("right/pad") and pad_buttons.get(JOY_BUTTON_DPAD_RIGHT, false):
			return true
		if control == "fire" and not controls.overrides.has("fire/pad") and (pad_buttons.get(JOY_BUTTON_X, false) or pad_buttons.get(JOY_BUTTON_RIGHT_SHOULDER, false) or pad_trigger > 0.35):
			return true
	return _touch_control(control)

func _jump() -> void:
	if state == "playing" and jump_y >= -0.5 and intro_remaining <= 0:
		achievements.jumped()
		velocity_y = original_motion.jump_impulse()
		jump_y = -1
		jump_world_y = _ground_y(x) - 1
		_tone("jump", 350, 0.16)
		_rumble(0.12, 0.08)

func _fire() -> void:
	if state != "playing" or intro_remaining > 0:
		return
	var shots_before = shots.size()
	if forward_slot <= 0:
		forward_slot = 21.0 / OriginalMotion.FPS
		shots.append({"pos": Vector2(x + 12, _ground_y(x) - 18 + jump_y), "vel": Vector2((4 + 93.0 / 256.0) * OriginalMotion.FPS, 0), "age": 0.0})
	if shots.filter(func(s): return s.vel.y < 0 and not s.get("dead", false)).size() < 4:
		shots.append({"pos": Vector2(x - 6, _ground_y(x) - 26 + jump_y), "vel": Vector2(0, -3 * OriginalMotion.FPS), "age": 0.0})
	if shots.size() > shots_before:
		achievements.fired()
	_tone("shot", 1300, 0.06)

func _physics_process(delta: float) -> void:
	achievements.tick()
	if import_shortcut != null:
		import_shortcut.visible = state == "title" and not import_open
	if not assets_ready or import_open:
		return
	if not screenshot_mode and state in ["playing", "dying", "gameover"] and _rewind_held():
		if not rewinding:
			rewinding = true
			rewind_timer = 0
			audio.stop()
			synth = null
			music.stream_paused = true
			if active_pad in Input.get_connected_joypads():
				Input.stop_joy_vibration(active_pad)
		rewind_timer += delta * 120.0
		while rewind_timer >= 1 and not rewind_history.is_empty():
			rewind_timer -= 1
			achievements.casual("rewind")
			_restore_snapshot(rewind_history.back())
			if rewind_history.size() > 1:
				rewind_history.pop_back()
			else:
				rewind_timer = 0
				break
		queue_redraw()
		return
	if rewinding:
		_end_rewind()
	if not screenshot_mode and state in ["playing", "dying"]:
		_record_rewind()
	clock += delta
	music.volume_db = -80.0 if muted else -7.0
	music.stream_paused = state == "paused"
	if state == "playing" and not screenshot_mode:
		_update_game(delta)
	elif state == "dying":
		death_timer -= delta
		_update_particles(delta)
		if death_timer <= 0:
			if lives > 0:
				distance = saved_checkpoint * CourseData.LENGTH
				checkpoint = saved_checkpoint
				_reset_field()
				state = "playing"
				banner_timer = 1.5
				_play_music("main_theme")
			else:
				state = "gameover"
				achievements.game_over(score)
				_save_score()
				_play_music("game_over", "main_theme")
	_update_audio()
	queue_redraw()

func _checkpoint_name(point: int) -> String:
	return "0" if point <= 0 else LETTERS[clampi(point - 1, 0, 25)]

func _ground_y(screen_x: float) -> float:
	return CourseData.height(distance + screen_x, course > 0)

func _enemy_pos(enemy: Dictionary) -> Vector2:
	var amplitude = [5.0, 16.0, 8.0][int(enemy.type)]
	return Vector2(enemy.x, enemy.y + sin(enemy.phase) * amplitude)

func _process_route() -> void:
	while route_cursor < route.size() and route[route_cursor].at <= distance + 280:
		if route[route_cursor].section >= route_start_section:
			_spawn_route_event(route[route_cursor])
		route_cursor += 1

func _spawn_route_event(event: Dictionary) -> void:
	if event.has("rom_command"):
		_apply_original_event(event)
		return
	var token = String(event.token)
	if token == "wave":
		_spawn_wave(String(event.wave))
		return
	var kind = {"p":"crater", "P":"crater", "r":"rock", "d":"double", "s":"small", "m":"mine", "k":"tank", "c":"rocket", "l":"plant"}.get(token, "boulder")
	var width = {"crater":18.0, "rock":14.0, "double":23.0, "small":9.0, "mine":8.0, "tank":23.0, "rocket":26.0, "plant":16.0, "boulder":14.0}[kind]
	var ob = {"x": float(event.at) - distance, "kind": kind, "w": width, "hp": 1, "timer": 1.4, "size": 1, "deep": token == "P"}
	if token == "P":
		ob.w = 25.0
	if kind == "double":
		ob.hp = 2
	if kind == "tank":
		ob.hp = 3
	if kind == "plant":
		ob.hp = 2
		obstacles.append({"x": ob.x, "kind": "crater", "w": 25.0, "deep": true})
	if kind == "rocket":
		ob.x = -22.0
		ob.timer = 2.0
	if kind == "boulder":
		ob.size = clampi(token.trim_prefix("b").to_int(), 1, 3)
		ob.w = 8.0 + ob.size * 4
		ob.hp = 2 if ob.size == 3 else 1
	obstacles.append(ob)

func _apply_original_event(event: Dictionary) -> void:
	applied_events += 1
	var command = int(event.rom_command)
	if command >= 32:
		var family = int((command - 32) / 8)
		var kind = [2, 0, 1][mini(2, family)]
		var count = (command - 32) % 8
		pending_air = pending_air.filter(func(p): return p.type != kind)
		if count == 0:
			for enemy in enemies:
				if enemy.type == kind:
					enemy.exit = true
		else:
			next_group += 1
			groups[next_group] = {"remaining":count,"total":count}
			pending_air.append({"type":kind,"count":count,"group":next_group,"priority":family})
			pending_air.sort_custom(func(a,b): return a.priority < b.priority)
		return
	if command in [25, 26, 27]:
		caution = command - 24
		caution_until = distance + 512
		return
	if command == 28:
		for enemy in enemies:
			if enemy.type == 2 and not enemy.get("dead",false):
				var origin = _enemy_pos(enemy)
				bombs.append({"pos":origin,"vel":Vector2(0,44),"dig":true})
				break
		return
	if command == 24:
		for ob in obstacles:
			if ob.kind == "rocket":
				ob.armed = true
				ob.timer = 128.0 / OriginalMotion.FPS
		return
	if command < 7 or command == 13:
		return
	var converted = event.duplicate(true)
	converted.erase("rom_command")
	converted.at = event.world_x
	var first = obstacles.size()
	_spawn_route_event(converted)
	for i in range(first, obstacles.size()):
		var ob = obstacles[i]
		ob.original = true
		ob.rom_command = command
		ob.hp = 1
		if ob.kind == "crater":
			ob.w = event.width
			ob.deep = ob.w > 32
			ob.anchor_delta = float(ob.w) / 2.0 - 6
			ob.x += ob.anchor_delta
			ob.hole_hit = event.hit
		elif ob.kind == "plant":
			ob.original = false
			ob.x += 8
			ob.hp = 2
		elif ob.kind == "rocket":
			ob.x = -8.0
			ob.armed = false
			ob.timer = 999.0
		else:
			ob.x += 8
			ob.anchor_delta = 8.0
			ob.collision = event.collision
			ob.y_offset = event.y_offset

func _tick_original_air(dt: float) -> void:
	air_timer -= dt
	if air_timer > 0 or pending_air.is_empty():
		return
	air_timer = game_rng.randi_range(1,32) / OriginalMotion.FPS
	var pending = pending_air[0]
	var spawn: Array = CourseData.DATA.alienSpawns[game_rng.randi_range(0,15)]
	enemies.append({"x":float(spawn[1]),"y":float(spawn[0]),"vx":32.0 if spawn[1] < 128 else -32.0,"phase":0.0,"bomb":1.5,"type":pending.type,"group":pending.group,"scripted":true})
	pending.count -= 1
	if pending.count <= 0:
		pending_air.pop_front()

func _original_ground_collision(ob: Dictionary) -> bool:
	var anchor: float = ob.x - float(ob.get("anchor_delta",0))
	if ob.kind == "crater":
		var hit: Array = ob.hole_hit
		return jump_y >= 0 and ((int(x - 16 - anchor) + int(hit[0])) & 255) < int(hit[1])
	if not ob.has("collision"):
		return absf(ob.x - x) < 16 and jump_y > -10
	var table: Array = ob.collision
	var position = (int(x - 16 - anchor) + int(table[1])) & 255
	if position >= int(table[2]):
		position = (maxi(0,position - int(table[3])) + int(table[2])) & 255
	if position >= int(table[4]):
		return false
	var profile = int(CourseData.DATA.verticalProfile[(position + int(table[6])) & 255])
	var player_y = int(_ground_y(x) - 28 + jump_y)
	var object_y = int(_ground_y(ob.x) + float(ob.y_offset))
	return ((player_y + profile - object_y - 1 + int(table[5])) & 255) < 128


func _spawn_wave(code: String) -> void:
	var kind = {"n":0, "e":1, "t":2}[code.left(1)]
	var count = code.substr(1).to_int()
	next_group += 1
	groups[next_group] = {"remaining":count, "total":count}
	for i in count:
		enemies.append({"x": 244.0 + i * 22, "y": 61.0 + (i % 2) * 18, "phase": i * 0.7, "bomb": 1.1 + i * 0.35, "type": kind, "group": next_group})

func _kill_enemy(enemy: Dictionary) -> void:
	if enemy.get("dead", false):
		return
	enemy.dead = true
	achievements.aircraft(int(enemy.type))
	_burst(_enemy_pos(enemy), CYAN, 14)
	_add_score(100)
	var group_id: int = enemy.get("group", -1)
	if groups.has(group_id):
		groups[group_id].remaining -= 1
		if groups[group_id].remaining == 0:
			var count: int = groups[group_id].total
			achievements.squadron(count)
			_add_score({3:500, 4:800, 5:1000}.get(count, 0))

func _hit_ground(ob: Dictionary) -> void:
	if ob.kind in ["crater", "mine"] or ob.get("dead", false):
		return
	ob.hp = int(ob.get("hp", 1)) - 1
	_burst(Vector2(ob.x, _ground_y(ob.x) - 8), PINK, 5)
	if ob.hp <= 0:
		ob.dead = true
		achievements.ground_destroyed(String(ob.kind))
		_add_score(500 if ob.kind == "rocket" else 200 if ob.kind in ["tank", "plant"] else 100)
		_splash_small(Vector2(ob.x, _ground_y(ob.x) - 7))

func _splash_small(pos: Vector2) -> void:
	for ob in obstacles:
		if ob.kind == "small" and not ob.get("dead", false) and pos.distance_to(Vector2(ob.x, _ground_y(ob.x) - 3)) < 20:
			ob.dead = true
			_add_score(100)
	_burst(pos, WHITE, 5)

func _update_game(dt: float) -> void:
	if intro_remaining > 0:
		intro_remaining = maxf(0, intro_remaining - dt)
		return
	elapsed += dt
	checkpoint_time += dt
	banner_timer = maxf(0, banner_timer - dt)
	var direction = _horizontal_input()
	achievements.movement(direction, jump_y < -0.5 or velocity_y < 0)
	var movement: Vector2 = original_motion.advance(dt, direction)
	x = movement.y
	var step = movement.x
	speed = step / maxf(0.00001, dt)
	if not test_mode:
		_process_route()
	distance += step
	if jump_y == 0 and int(distance / 16.0) > int((distance - step) / 16.0):
		_wheel_dust()
	if jump_y < 0 or velocity_y < 0:
		jump_world_y += velocity_y * dt
		velocity_y += OriginalMotion.GRAVITY * dt
		jump_y = jump_world_y - _ground_y(x)
		if jump_y >= 0 and velocity_y >= 0:
			jump_y = 0
			velocity_y = 0
			_tone("land", 90, 0.05)
	fire_cooldown -= dt
	forward_slot -= dt
	var fire_held = _held("fire")
	var auto_held = _held("auto_fire")
	var turbo_held = _held("turbo_fire")
	if turbo_held or auto_held:
		if fire_cooldown <= 0.0:
			_fire()
			fire_cooldown = 1.0 / (14.0 if turbo_held else 5.0)
	elif fire_held and not fire_was_held:
		_fire()
		fire_cooldown = 0.0
	fire_was_held = fire_held
	_tick_original_air(dt)
	for ob in obstacles:
		if ob.kind == "rocket":
			if ob.get("original", false):
				if ob.get("armed", false):
					ob.timer -= dt
					ob.x += 1.5 * OriginalMotion.FPS * dt if ob.timer <= 0 else 0.0
				else:
					ob.x = move_toward(ob.x, 24, 0.4375 * OriginalMotion.FPS * dt)
			else:
				ob.timer -= dt
				ob.x = move_toward(ob.x, x - 35, 26 * dt) if ob.timer > 0 else ob.x + 95 * dt
		else:
			ob.x -= step + (OriginalMotion.FPS * 0.25 * dt if ob.kind == "boulder" else 0.0)
		if ob.kind in ["tank", "plant"]:
			ob.timer -= dt
			if ob.timer <= 0 and ob.x > x + 28 and ob.x < 255:
				bombs.append({"pos":Vector2(ob.x - 12, _ground_y(ob.x) - (18 if ob.kind == "plant" else 10)), "vel":Vector2(-100, 0), "ground":true})
				ob.timer = 1.9 if ob.kind == "tank" else 1.6
		if not ob.get("passed", false) and ob.x < x - 15 and ob.kind != "rocket":
			ob.passed = true
			if ob.kind == "crater":
				_add_score(50)
		var body_half = 6 if ob.kind == "crater" else 3 if ob.kind == "mine" else 9
		var threshold = {"crater":4, "rock":14, "double":17, "small":5, "mine":6, "tank":20, "plant":24, "rocket":14, "boulder":14}.get(ob.kind, 14)
		var hit = _original_ground_collision(ob) if ob.get("original", false) else absf(ob.x - x) < ob.w * 0.5 + body_half and jump_y > -threshold
		if not ob.get("dead", false) and hit and not test_invulnerable:
			_die()
			return
	obstacles = obstacles.filter(func(o): return o.x > -40 and o.x < 330 and not o.get("dead", false))
	for enemy in enemies:
		if enemy.get("scripted",false):
			if enemy.get("exit",false):
				enemy.x -= 90 * dt
			else:
				enemy.x += enemy.vx * dt
				if (enemy.x < 4 and enemy.vx < 0) or (enemy.x > 248 and enemy.vx > 0):
					enemy.vx = -enemy.vx
		else:
			enemy.x -= (24 + int(enemy.type) * 4 + course * 2) * dt
		enemy.phase += dt * 2
		enemy.bomb -= dt
		if enemy.bomb <= 0 and not (enemy.type == 2 and enemy.get("scripted",false)):
			var origin = _enemy_pos(enemy)
			bombs.append({"pos":origin, "vel":Vector2(clampf((x - origin.x) / 2.3, -55, 20), 44 + course * 3), "dig":enemy.type == 2})
			enemy.bomb = maxf(1.3, 2.8 - course * 0.2) + float(int(enemy.type)) * 0.15
	enemies = enemies.filter(func(e): return e.x > -25 and not e.get("dead", false))
	for shot in shots:
		if shot.get("dead", false):
			continue
		shot.pos += shot.vel * dt
		shot.age = float(shot.get("age", 0.0)) + dt
		for enemy in enemies:
			if not shot.get("dead", false) and not enemy.get("dead", false) and shot.pos.distance_to(_enemy_pos(enemy)) < 12:
				_kill_enemy(enemy)
				shot.dead = true
		for ob in obstacles:
			if shot.get("dead", false):
				break
			var height = 6 if ob.kind == "small" else 28 if ob.kind == "plant" else 20
			if not ob.get("dead", false) and ob.kind not in ["crater", "mine", "small"] and Rect2(ob.x - ob.w / 2, _ground_y(ob.x) - height, ob.w, height).has_point(shot.pos):
				_hit_ground(ob)
				shot.dead = true
		for bomb in bombs:
			if not shot.get("dead", false) and not bomb.get("dead", false) and shot.pos.distance_to(bomb.pos) < 7:
				bomb.dead = true
				achievements.projectile(bool(bomb.get("dig", false)))
				shot.dead = true
				_burst(bomb.pos, WHITE, 6)
				_add_score(50)
		if shot.vel.x > 0 and shot.age > 11.0 / OriginalMotion.FPS and not shot.get("dead", false):
			_splash_small(shot.pos)
			shot.dead = true
	shots = shots.filter(func(s): return not s.get("dead", false) and s.pos.x < 268 and s.pos.y > -10)
	obstacles = obstacles.filter(func(o): return not o.get("dead", false))
	for bomb in bombs:
		if bomb.get("dead", false):
			continue
		bomb.pos += bomb.vel * dt
		if bomb.get("ground", false):
			bomb.pos.y = _ground_y(bomb.pos.x) - 11
		if not test_invulnerable and Rect2(x - 12, _ground_y(x) - 24 + jump_y, 26, 23).has_point(bomb.pos):
			_die()
			return
		if not bomb.get("ground", false) and bomb.pos.y >= _ground_y(bomb.pos.x):
			bomb.dead = true
			_burst(bomb.pos, PINK, 5)
			if bomb.get("dig", false) and bomb.pos.x > 0 and bomb.pos.x < 256:
				obstacles.append({"x":bomb.pos.x, "kind":"crater", "w":20.0, "deep":false})
	bombs = bombs.filter(func(b): return not b.get("dead", false) and b.pos.x > -30)
	_update_particles(dt)
	var new_checkpoint = clampi(int((distance + x - 16 - 248) / CourseData.LENGTH), 0, CourseData.COUNT)
	if new_checkpoint > checkpoint:
		achievements.checkpoint(course, new_checkpoint, checkpoint_time)
		checkpoint = new_checkpoint
		saved_checkpoint = checkpoint
		banner_timer = 2.2
		_tone("checkpoint", 880, 0.3)
		if checkpoint in [5, 10, 15, 20, 26]:
			_play_music("stage_clear", "main_theme")
			saved_checkpoint = checkpoint
			var averages = [80,80,100,100,100] if course == 0 else [100,100,120,120,120]
			var average = averages[mini(4, int((checkpoint - 1) / 5))]
			var time_points = maxi(0, int((average - checkpoint_time) * 100))
			achievements.time_bonus(time_points)
			_add_score(time_points)
			checkpoint_time = 0
		if checkpoint == CourseData.COUNT:
			_play_music("course_clear", "main_theme")
			_add_score(5000)
			course += 1
			checkpoint = 0
			saved_checkpoint = 0
			distance = 0
			_reset_field()


func _die() -> void:
	if state != "playing":
		return
	achievements.died()
	lives -= 1
	state = "dying"
	death_timer = 2.8
	_rover_explosion(Vector2(x, _ground_y(x) - 19 + jump_y))
	_tone("explosion", 140, 0.5)
	_play_music("life_lost")
	_rumble(0.7, 0.4)

func _add_score(points: int) -> void:
	var old = score
	score += points
	achievements.score_changed(old, score)
	for threshold in [10000, 30000, 50000]:
		if old < threshold and score >= threshold:
			lives += 1
			achievements.extra_life()
	highscore = maxi(highscore, score)

func _save_score() -> void:
	var save = ConfigFile.new()
	save.set_value("game", "highscore", highscore)
	save.set_value("settings", "hd", hd_enabled)
	save.set_value("settings", "muted", muted)
	var path = AssetSource.user_path("score.cfg")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	save.save(path)

func _burst(pos: Vector2, color: Color, count: int) -> void:
	for i in count:
		var velocity = Vector2(game_rng.randf_range(-78, 78), game_rng.randf_range(-115, 25))
		var life = game_rng.randf_range(0.3, 0.95)
		particles.append({"pos": pos, "vel": velocity, "life": life, "ttl": life, "color": color, "size": 1.1 + fposmod(i * 0.71, 1.4), "kind": "spark"})

func _rover_explosion(pos: Vector2) -> void:
	# A hard impact: white flash, layered flame tongues, lifted armor and a dirty smoke column.
	for i in 38:
		var angle = TAU * float(i) / 38.0 + game_rng.randf_range(-0.12, 0.12)
		var speed_out = game_rng.randf_range(34, 128)
		var life = game_rng.randf_range(0.5, 1.05)
		particles.append({"kind":"flame", "pos":pos + Vector2(game_rng.randf_range(-5,5), game_rng.randf_range(-4,4)), "vel":Vector2(cos(angle) * speed_out, sin(angle) * speed_out - 24), "life":life, "ttl":life, "size":game_rng.randf_range(6.5, 12.5), "color": [Color("ff4a1f"), Color("ff7a22"), Color("ffb52e"), Color("ffe36a")][i % 4]})
	for i in 20:
		var angle = TAU * float(i) / 20.0 + game_rng.randf_range(-0.14, 0.14)
		var speed_out = game_rng.randf_range(62, 176)
		var life = game_rng.randf_range(0.8, 1.65)
		particles.append({"kind":"shard", "pos":pos + Vector2(game_rng.randf_range(-7,7), game_rng.randf_range(-5,5)), "vel":Vector2(cos(angle) * speed_out, sin(angle) * speed_out - 44), "life":life, "ttl":life, "size":game_rng.randf_range(6.0, 11.5), "rotation":game_rng.randf_range(0, TAU), "spin":game_rng.randf_range(-15,15), "color": [Color("ff75ca"), Color("55edec"), Color("e5e9f8"), Color("f6aa48")][i % 4]})
	for i in 15:
		var life = game_rng.randf_range(1.15, 2.1)
		particles.append({"kind":"smoke", "pos":pos + Vector2(game_rng.randf_range(-12,12), game_rng.randf_range(-8,6)), "vel":Vector2(game_rng.randf_range(-31,31), game_rng.randf_range(-58,-30)), "life":life, "ttl":life, "size":game_rng.randf_range(6,11), "color": [Color("30394e"), Color("46516d"), Color("5d5267")][i % 3]})
	# Brief central flash and a hot, expanding shock ring make the blast read at a glance.
	particles.append({"kind":"blast", "pos":pos, "vel":Vector2.ZERO, "life":0.26, "ttl":0.26, "size":20.0, "color":Color("fff1a1")})
	_burst(pos, Color("fff0a0"), 56)

func _wheel_dust() -> void:
	if not hd_enabled:
		return
	for index in 2:
		var wheel_x = x - 12.0 + index * 12.0
		var ground = _ground_y(wheel_x)
		particles.append({"pos": Vector2(wheel_x - 2, ground - 1), "vel": Vector2(-11.0 - index * 3.0, -8.0 - index * 2.0), "life": 0.42, "color": Color("e9b9a2"), "size": 1.3 + index * 0.25, "kind": "dust"})

func _update_particles(dt: float) -> void:
	for p in particles:
		p.pos += p.vel * dt
		var kind = p.get("kind", "spark")
		if kind == "dust":
			p.vel.y -= 5 * dt
			p.size = minf(4.5, p.size + dt * 3.0)
		elif kind == "shard":
			p.vel.y += 150 * dt
			p.rotation += p.spin * dt
		elif kind == "flame":
			p.vel *= maxf(0.0, 1.0 - dt * 1.6)
			p.vel.y -= 14 * dt
			p.size = maxf(0.5, p.size - dt * 8.0)
		elif kind == "smoke":
			p.vel *= maxf(0.0, 1.0 - dt * 0.7)
			p.size += dt * 4.2
		elif kind == "spark":
			p.vel.y += 130 * dt
		elif kind == "blast":
			p.size += dt * 95.0
		else:
			p.vel.y += 130 * dt
		p.life -= dt
	particles = particles.filter(func(p): return p.life > 0)

func _tone(kind: String, freq: float, length: float) -> void:
	sound_kind = kind
	sound_freq = freq
	sound_time = length
	sound_length = length

func _update_audio() -> void:
	if synth == null:
		return
	var frames = mini(synth.get_frames_available(), 4096)
	for i in frames:
		var sample = 0.0
		if state == "playing":
			sample = sin(sound_phase * 0.14) * 0.012
		if sound_time > 0:
			var progress = sound_time / sound_length
			var freq = sound_freq
			if sound_kind == "jump":
				freq *= 2 - progress
			elif sound_kind in ["shot", "explosion"]:
				freq *= progress
			sound_phase += TAU * freq / 22050
			sample += (1.0 if sin(sound_phase) > 0 else -1.0) * 0.08 * progress
			if sound_kind == "explosion":
				sample += randf_range(-0.12, 0.12) * progress
			sound_time -= 1.0 / 22050
		else:
			sound_phase += TAU * 70 / 22050
		synth.push_frame(Vector2.ONE * (0.0 if muted or state == "paused" else sample))

func _sprite(tile: int, pos: Vector2, palette: int = 0, scale_factor: float = 1.0) -> void:
	var source = Rect2((tile % 16) * 16, (palette * 8 + int(tile / 16)) * 16, 16, 16)
	draw_texture_rect_region(atlas, Rect2(pos, Vector2.ONE * 16 * scale_factor), source)

func _text(value: String, pos: Vector2, color: Color = WHITE, scale_factor: float = 1.0) -> void:
	# Keep the futuristic face crisp with one restrained offset shadow.
	var font_size = maxi(1, roundi(13 * scale_factor))
	var baseline = pos + Vector2(0, 12 * scale_factor)
	var label = value.to_upper()
	draw_string(hd_ui_font, baseline + Vector2(1.0, 1.0) * scale_factor, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("07182d"))
	draw_string_outline(hd_ui_font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(2, roundi(scale_factor * 1.5)), Color("132d48"))
	draw_string(hd_ui_font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _text_width(value: String, scale_factor: float = 1.0) -> float:
	return hd_ui_font.get_string_size(value.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, roundi(13 * scale_factor))).x

# Expand only the scenery: the original simulation and its timing stay centered.
var world_left = 0.0
var world_right = 256.0

var mobile_layout = false

func _update_layout() -> void:
	mobile_layout = OS.get_name() == "Android" or "--android-preview" in OS.get_cmdline_user_args()
	var viewport_size = get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var target_aspect = viewport_size.x / viewport_size.y
	match controls.aspect_mode:
		"4:3": target_aspect = 4.0 / 3.0
		"16:9": target_aspect = 16.0 / 9.0
		"21:9": target_aspect = 21.0 / 9.0
		"32:9": target_aspect = 32.0 / 9.0
	var world_width = 288.0 * target_aspect
	var view_scale = minf(viewport_size.y / 288.0, viewport_size.x / world_width)
	scale = Vector2.ONE * view_scale
	position = viewport_size * 0.5 - Vector2(128.0, 144.0) * view_scale
	world_left = 128.0 - world_width * 0.5
	world_right = 128.0 + world_width * 0.5
	queue_redraw()

func _apply_display_settings(use_launcher_mode: bool = false) -> void:
	if OS.get_name() != "Android":
		var selected_mode = controls.window_mode
		if use_launcher_mode:
			for argument in OS.get_cmdline_user_args():
				if argument == "--window-mode=windowed":
					selected_mode = "windowed"
				elif argument in ["--window-mode=fullscreen", "--window-mode=auto"]:
					selected_mode = "borderless"
			controls.window_mode = selected_mode
		var borderless = selected_mode == "borderless"
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, borderless)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if borderless else DisplayServer.WINDOW_MODE_WINDOWED)
		if not borderless:
			var requested = Vector2i(1280, 720)
			if controls.resolution != "native":
				var parts = str(controls.resolution).split("x")
				if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
					requested = Vector2i(int(parts[0]), int(parts[1]))
			var screen = DisplayServer.window_get_current_screen()
			var display_size = DisplayServer.screen_get_size(screen)
			requested.x = mini(requested.x, display_size.x)
			requested.y = mini(requested.y, display_size.y)
			DisplayServer.window_set_size(requested)
			DisplayServer.window_set_position(DisplayServer.screen_get_position(screen) + (display_size - requested) / 2)
	_update_layout()

func _touch_rects() -> Dictionary:
	if mobile_layout:
		var width = minf(56.0, (world_right - world_left - 48.0) / 5.0)
		return {"left":Rect2(world_left + 12,248,width,32),"right":Rect2(world_left + 18 + width,248,width,32),"jump":Rect2(world_right - 18 - width * 2,248,width,32),"fire":Rect2(world_right - 12 - width,248,width,32),"rewind":Rect2(world_right - 24 - width * 3,248,width,32)}
	return {"left":Rect2(4,248,56,32),"right":Rect2(66,248,56,32),"jump":Rect2(132,248,56,32),"fire":Rect2(196,248,56,32)}

func _touch_control(control: String) -> bool:
	var buttons = _touch_rects()
	if not buttons.has(control):
		return false
	for point in touch_points.values():
		if buttons[control].has_point(point):
			return true
	return false

func _screen_to_game(point: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * point

func _draw_panorama_sky() -> void:
	# Continue the SVG's vertical gradient; keep its planet at original size.
	for row in 191:
		var t = row / 190.0
		var color = Color("050a25").lerp(Color("18204e"), t / 0.65) if t < 0.65 else Color("18204e").lerp(Color("563550"), (t - 0.65) / 0.35)
		draw_rect(Rect2(world_left, 48 + row, world_right - world_left, 1.1), color)
	for star in range(int(floor(world_left / 13)), int(ceil(world_right / 13))):
		var px = star * 13.0 + fposmod(star * 7.618, 11)
		if px < 0 or px > 256:
			draw_circle(Vector2(px, 50 + fposmod(star * star * 3.173, 120)), 0.25, Color("8badd2"))
	draw_texture_rect(hd_sky, Rect2(0, 48, 256, 191), false)

func _center(value: String, y: float, color: Color = WHITE) -> void:
	_text(value, Vector2((256 - _text_width(value)) / 2.0, y), color)

func _draw() -> void:
	if not assets_ready:
		draw_rect(Rect2(0,0,256,288),Color("111b3c"))
		_center("ROM IMPORT REQUIRED",100,CYAN)
		_center("SELECT YOUR OWN ROM ZIP",122,WHITE)
		return
	draw_rect(Rect2(world_left, 0, world_right - world_left, 288), Color("111321"))
	_draw_world()
	_draw_hud()
	if state == "title":
		draw_rect(Rect2(7, 51, 242, 116), Color(0, 0, 0, 0.88))
		_center("MOON", 62, CYAN)
		_center("PATROL", 80, PINK)
		_center("HD REMAKE " + VERSION, 103, WHITE)
		_center("UNOFFICIAL REMAKE", 116, PINK)
		if int(clock * 2) % 2 == 0:
			_center("ENTER / TAP", 128, CYAN)
		_center(controls.label("start", active_pad) + " START / LS MENU" if active_pad >= 0 else "ENTER START / P MENU", 149, WHITE)
	elif state == "gameover":
		draw_rect(Rect2(18, 80, 220, 75), Color(0, 0, 0, 0.9))
		_center("GAME OVER", 94, PINK)
		_center("ENTER / TAP", 124, WHITE)
	elif state == "paused":
		draw_rect(Rect2(20, 90, 216, 65), Color(0, 0, 0, 0.9))
		_center("PAUSED", 102, CYAN)
		_center("P / TAP", 128, WHITE)
	elif banner_timer > 0:
		_center(("CHAMPION COURSE" if course > 0 else "BEGINNER COURSE") if checkpoint == 0 else "CHECKPOINT " + _checkpoint_name(checkpoint), 112, CYAN)
	_draw_controls()
	if state != "title":
		draw_rect(Rect2(8, 241, 240 * maxf(0, rewind_history.size() - 1) / 900.0, 2), CYAN)
	if rewinding:
		draw_rect(Rect2(world_left, 50, world_right - world_left, 177), Color(0.05, 0.6, 0.9, 0.15))
		_center("<< REWIND", 80, CYAN)
		_center("%.1f SEC" % (maxi(0, rewind_history.size() - 1) / 60.0), 94, WHITE)

	if save_menu:
		_draw_save_menu()
	if Time.get_ticks_msec() < notice_until:
		var notice_y = 177 if save_menu else 214
		draw_rect(Rect2(8, notice_y, 240, 13), Color(0, 0, 0, 0.9))
		_center(notice, notice_y + 2, CYAN)

func _draw_world() -> void:
	if hd_enabled:
		_draw_hd_world()
		return
	var scroll = distance if state != "title" else clock * 20
	var far_x = -fmod(scroll * 0.18, 256)
	for i in range(int(floor(world_left / 256)) - 1, int(ceil(world_right / 256)) + 1):
		draw_texture(mountains, Vector2(far_x + i * 256, 71))
	var near_x = -fmod(scroll * 0.38, 256)
	for i in range(int(floor(world_left / 256)) - 1, int(ceil(world_right / 256)) + 1):
		draw_texture(city if CourseData.stage(checkpoint) in [1,3] else hills, Vector2(near_x + i * 256, 99))
	var ground_edge = PackedVector2Array()
	for px in range(int(floor(world_left / 8)) * 8, int(ceil(world_right / 8)) * 8 + 1, 8):
		ground_edge.append(Vector2(px, _ground_y(px)))
	var ground_fill = PackedVector2Array(ground_edge)
	ground_fill.append(Vector2(ceil(world_right / 8) * 8, 239))
	ground_fill.append(Vector2(floor(world_left / 8) * 8, 239))
	draw_colored_polygon(ground_fill, Color("b94078"))
	draw_polyline(ground_edge, Color("ff9bd9"), 2)
	for i in int(ceil((world_right - world_left) / 7)):
		var px = world_left + fposmod(i * 37.0 - scroll * (1.0 if i % 2 == 0 else 0.8), world_right - world_left)
		draw_line(Vector2(px, _ground_y(px) + 7 + i % 4 * 5), Vector2(px + 4, _ground_y(px) + 7 + i % 4 * 5), Color("61223d"))
	for ob in obstacles:
		if ob.kind == "rock":
			_sprite(49 + (obstacle_number % 5), Vector2(ob.x - 8, _ground_y(ob.x) - 16), 3)
		else:
			_draw_hd_hazard(ob)
	for enemy in enemies:
		if not enemy.get("dead", false):
			_sprite(36 + enemy.type, _enemy_pos(enemy) - Vector2(8,8), 9 + enemy.type)
	for shot in shots:
		draw_rect(Rect2(shot.pos, Vector2(5, 2) if shot.vel.x > 0 else Vector2(2, 5)), WHITE)
	for bomb in bombs:
		draw_circle(bomb.pos, 2, CYAN)
	if state != "dying":
		_draw_rover(Vector2(x, _ground_y(x) + jump_y))
	for p in particles:
		_draw_particle(p)

func _draw_rover(pos: Vector2) -> void:
	if hd_enabled:
		_draw_hd_rover(pos)
		return
	# Body uses extracted arcade tiles; wheel movement follows native physics.
	var bob = sin(clock * speed * 0.3) * 0.6 if jump_y == 0 else 0.0
	_sprite(1, pos + Vector2(-16, -30 + bob), 0)
	_sprite(2, pos + Vector2(0, -30 + bob), 0)
	draw_colored_polygon(PackedVector2Array([pos + Vector2(-17, -14 + bob), pos + Vector2(16, -14 + bob), pos + Vector2(12, -5 + bob), pos + Vector2(-13, -5 + bob)]), PINK)
	draw_line(pos + Vector2(-14, -13 + bob), pos + Vector2(14, -13 + bob), CYAN, 2)
	for i in 3:
		_sprite(64 + int(clock * 12) % 2, pos + Vector2(-16 + i * 11, -10), 0, 0.65)

func _draw_hud() -> void:
	_text("1UP", Vector2(8, 4), PINK)
	_text("HI-SCORE", Vector2(104, 4), CYAN)
	_text("%06d" % score, Vector2(8, 15))
	_text("%06d" % highscore, Vector2(112, 15))
	_text("SAV", Vector2(200, 7), CYAN)
	_text("II", Vector2(232, 7))
	_text("%s-%s" % ["EX" if course > 0 else "BG", _checkpoint_name(checkpoint)], Vector2(8, 31), CYAN)
	_text("TIME %03d" % int(checkpoint_time), Vector2(128, 31))
	_text(["A-E", "F-J", "K-O", "P-T", "U-Z"][CourseData.stage(checkpoint)], Vector2(208, 31), PINK)
	draw_line(Vector2(8, 47), Vector2(248, 47), Color("625068"))
	for i in 26:
		var px = 8 + i * 9.6
		draw_rect(Rect2(px, 45, 2, 4), CYAN if i <= checkpoint else Color("625068"))
	_text("LIVES %d" % lives, Vector2(8, 229), CYAN)
	_text("CREDIT %02d" % credits, Vector2(160, 229))
	if caution > 0 and distance < caution_until and int(clock * 3) % 2 == 0:
		_center("CAUTION " + str(caution), 60, PINK)

func _draw_controls() -> void:
	draw_rect(Rect2(world_left, 243, world_right - world_left, 45), Color("111321"))
	if active_pad >= 0 and mobile_layout:
		_center(controls.label("jump", active_pad) + " JUMP " + controls.label("fire", active_pad) + " FIRE", 229, CYAN)
	if active_pad >= 0 and not mobile_layout:
		_center(controls.label("jump", active_pad) + " JUMP " + controls.label("fire", active_pad) + " FIRE", 251, CYAN)
		_center(controls.label("rewind", active_pad) + " REWIND " + controls.label("pause", active_pad) + " MENU", 268, WHITE)
		return
	var labels = {"left":"L", "right":"R", "jump":"JUMP", "fire":"FIRE", "rewind":"RWND"}
	var buttons = _touch_rects()
	for control in buttons:
		var rect: Rect2 = buttons[control]
		var active = _touch_control(control)
		draw_style_box(_button_style(active), rect)
		_text(labels[control], Vector2(rect.position.x + (rect.size.x - _text_width(labels[control])) / 2, 260), CYAN if control in ["left","right","rewind"] else PINK)

func _button_style(active: bool) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color("343649") if active else Color("1d2032")
	style.border_color = Color("565a72")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	return style

func _draw_hd_rover(pos: Vector2) -> void:
	var slope = atan2(_ground_y(x + 14) - _ground_y(x - 14), 28)
	draw_set_transform(pos, slope)
	pos = Vector2.ZERO
	var bob = sin(clock * speed * 0.3) * 0.35 if jump_y == 0 else 0.0
	draw_texture_rect(hd_rover, Rect2(pos + Vector2(-21, -32 + bob), Vector2(42, 26.25)), false, Color("ff9999") if course > 0 else Color.WHITE)
	var center_ground = _ground_y(x)
	for i in 3:
		var wheel_x = -12.0 + i * 12.0
		var wheel = pos + Vector2(wheel_x, -4)
		# Each wheel follows the road independently around the chassis pitch.
		var road_delta = _ground_y(x + wheel_x) - center_ground
		var chassis_delta = tan(slope) * wheel_x
		var travel = clampf(road_delta - chassis_delta, -3.5, 3.5) if jump_y == 0 else 0.0
		wheel.y += travel
		var mount = pos + Vector2(wheel_x, -12 + bob)
		var spring_top = mount + Vector2(0, 1)
		var spring_bottom = wheel + Vector2(0, -3.8)
		draw_line(mount, wheel + Vector2(0, -2.5), Color("25263b"), 2.1, true)
		draw_line(spring_top, spring_bottom, Color("d5d9e8"), 1.15, true)
		for coil in 3:
			var t = (coil + 1.0) / 4.0
			var spring_y = lerpf(spring_top.y, spring_bottom.y, t)
			var zig = 1.1 if coil % 2 == 0 else -1.1
			draw_line(Vector2(wheel.x - 1.1, spring_y - 0.8), Vector2(wheel.x + zig, spring_y), Color("f3c7e4"), 0.65, true)
		draw_circle(wheel, 5, Color("182136"), true, -1, true)
		draw_arc(wheel, 4.2, 0, TAU, 32, Color("aab4cc"), 0.8, true)
		draw_circle(wheel, 2.8, Color("344f72"), true, -1, true)
		for spoke in 5:
			var angle = distance * 0.18 + spoke * TAU / 5
			draw_line(wheel + Vector2.from_angle(angle) * 0.8, wheel + Vector2.from_angle(angle) * 2.6, CYAN, 0.6, true)
		draw_circle(wheel, 0.8, WHITE, true, -1, true)
	draw_set_transform(Vector2.ZERO)

func _draw_hd_hazard(ob: Dictionary) -> void:
	var gy = _ground_y(ob.x)
	match String(ob.kind):
		"crater":
			var depth = 20 if ob.get("deep", false) else 10
			var left = Vector2(ob.x - ob.w / 2, _ground_y(ob.x - ob.w / 2))
			var right = Vector2(ob.x + ob.w / 2, _ground_y(ob.x + ob.w / 2))
			var points = PackedVector2Array([left, right, right + Vector2(-4, depth), left + Vector2(4, depth)])
			draw_colored_polygon(points, Color("10101d"))
			draw_polyline(PackedVector2Array([points[0], points[3], points[2]]), Color("b48c94"), 0.8, true)
		"mine":
			draw_rect(Rect2(ob.x - 5, gy - 3, 10, 3), Color("48344c"))
			draw_circle(Vector2(ob.x, gy - 3), 3, Color("ff514d") if int(clock * 7) % 2 == 0 else WHITE, true, -1, true)
			draw_line(Vector2(ob.x, gy - 8), Vector2(ob.x, gy - 5), Color("f78780"), 0.6, true)
		"tank":
			draw_style_box(_tank_style(), Rect2(ob.x - 13, gy - 8, 26, 8))
			for i in 5:
				draw_circle(Vector2(ob.x - 9 + i * 4.5, gy - 4), 2.1, Color("bdab81"), true, -1, true)
			draw_rect(Rect2(ob.x - 11, gy - 15, 22, 9), Color("718d83"))
			draw_rect(Rect2(ob.x - 5, gy - 20, 12, 7), Color("9eb8a1"))
			draw_line(Vector2(ob.x - 4, gy - 17), Vector2(ob.x - 18, gy - 17), Color("bcd2ac"), 3, true)
		"plant":
			var stem = Vector2(ob.x, gy - 7)
			draw_line(stem, stem + Vector2(sin(clock * 4) * 2, -17), Color("69c975"), 3, true)
			for direction in [-1, 1]:
				draw_colored_polygon(PackedVector2Array([stem + Vector2(0,-5), stem + Vector2(direction * 10,-15), stem + Vector2(direction * 6,-3)]), Color("58ab80"))
			draw_circle(stem + Vector2(sin(clock * 4) * 2, -18), 5, Color("ef8bc1"), true, -1, true)
			draw_circle(stem + Vector2(sin(clock * 4) * 2 - 2, -18), 1.8, Color("fff2b5"), true, -1, true)
		"rocket":
			var pos = Vector2(ob.x, gy)
			draw_texture_rect(hd_rover, Rect2(pos + Vector2(-17,-22), Vector2(30,19)), false, Color("ff9983"))
			for wheel in [-10, 8]:
				draw_circle(pos + Vector2(wheel, -3), 3, Color("283245"), true, -1, true)
			if ob.timer <= 0:
				draw_colored_polygon(PackedVector2Array([pos + Vector2(-16,-12),pos + Vector2(-27 - sin(clock * 30) * 4,-8),pos + Vector2(-16,-4)]), Color("ffe2a1"))
			elif ob.x > 0:
				_text("!", pos + Vector2(-3,-37), PINK)
		"double":
			draw_texture_rect(hd_rock, Rect2(ob.x - 12, gy - 17, 17, 18), false)
			if ob.get("hp", 2) > 1:
				draw_texture_rect(hd_rock, Rect2(ob.x - 1, gy - 20, 16, 20), false, Color("dad1e6"))
		"small":
			draw_texture_rect(hd_rock, Rect2(ob.x - 5, gy - 6, 10, 7), false)
		"boulder":
			var size: float = ob.w
			draw_set_transform(Vector2(ob.x, gy - size * 0.5), -distance * 0.09)
			draw_texture_rect(hd_rock, Rect2(-size / 2, -size / 2, size, size), false, Color("e8d4b3"))
			draw_set_transform(Vector2.ZERO)
		_:
			draw_texture_rect(hd_rock, Rect2(ob.x - 9, gy - 17, 18, 18), false)

func _tank_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color("2a3c43")
	style.set_corner_radius_all(4)
	return style

func _draw_aircraft(enemy: Dictionary) -> void:
	var ep = _enemy_pos(enemy)
	if enemy.type == 2:
		for i in 3:
			var orb = ep + Vector2.from_angle(-PI / 2 + i * TAU / 3) * 5
			draw_line(ep, orb, Color("fca0cc"), 1.5, true)
			draw_circle(orb, 4.2, Color("e3a3cb"), true, -1, true)
			draw_circle(orb + Vector2(-1,-1), 2, Color("b8fff1"), true, -1, true)
	elif enemy.type == 1:
		draw_texture_rect(hd_ufo, Rect2(ep - Vector2(13,4), Vector2(26,8)), false, Color("d3b1ff"))
	else:
		draw_texture_rect(hd_ufo, Rect2(ep - Vector2(12,6), Vector2(24,12)), false)

func _draw_hd_world() -> void:
	var section = clampi(int(distance / CourseData.LENGTH), 0, 25)
	var stage = CourseData.stage(section)
	var scroll = distance if state != "title" else clock * 20
	var road_colors = [Color("c56c96"), Color("d68172"), Color("9f79b8"), Color("6f9aa4"), Color("b19a65")]
	var scene_tints = [Color("e5edff"), Color("ffe5d9"), Color("e3dbff"), Color("d9fff3"), Color("fff0d0")]
	var road: Color = road_colors[stage]
	var tint: Color = scene_tints[stage]
	_draw_panorama_sky()
	var far_x = -fmod(scroll * 0.18, 256)
	var near_x = -fmod(scroll * 0.38, 256)
	for i in range(int(floor(world_left / 256)) - 1, int(ceil(world_right / 256)) + 1):
		draw_texture_rect(hd_far, Rect2(far_x + i * 256, 62, 256, 146), false, tint)
	for i in range(int(floor(world_left / 256)) - 1, int(ceil(world_right / 256)) + 1):
		draw_texture_rect(hd_near, Rect2(near_x + i * 256, 104, 256, 104), false, tint)
	# Background control selection translated from 0C08–0C17: hills/city alternate.
	if stage in [1,3]:
		for i in int(ceil((world_right - world_left) / 16)) + 2:
			var bx = world_left + fposmod(i * 19 - scroll * 0.45, world_right - world_left + 34) - 18
			var height = 10 + (i * 13) % 31
			draw_rect(Rect2(bx, 196 - height, 10, height), Color("263e40"))
			draw_line(Vector2(bx, 196 - height), Vector2(bx + 10, 196 - height), Color("a5d79b"), 0.5, true)
			for window in 3:
				draw_rect(Rect2(bx + 3, 199 - height + window * 6, 2, 2), Color("a0b56e"))
	var top = PackedVector2Array()
	for px in range(int(floor(world_left / 4)) * 4, int(ceil(world_right / 4)) * 4 + 1, 4):
		top.append(Vector2(px, _ground_y(px)))
	var floor_poly = PackedVector2Array(top)
	floor_poly.append(Vector2(ceil(world_right / 8) * 8, 239))
	floor_poly.append(Vector2(floor(world_left / 8) * 8, 239))
	draw_colored_polygon(floor_poly, road.darkened(0.45))
	for row in 76:
		var stripe = PackedVector2Array()
		for point in top:
			stripe.append(Vector2(point.x, minf(239, point.y + row)))
		draw_polyline(stripe, road.lerp(road.darkened(0.7), row / 75.0), 1.1)
	draw_polyline(top, road.lightened(0.5), 0.8, true)
	for i in int(ceil((world_right - world_left) / 6)):
		var px = world_left + fposmod(i * 37.0 - scroll, world_right - world_left)
		var py = _ground_y(px) + 4 + i % 6 * 4
		draw_line(Vector2(px, py), Vector2(px + 2 + i % 4, py), road.darkened(0.4), 0.6, true)
	for ob in obstacles:
		_draw_hd_hazard(ob)
	for enemy in enemies:
		if not enemy.get("dead", false):
			_draw_aircraft(enemy)
	for shot in shots:
		draw_circle(shot.pos, 3, Color(0.4, 1, 1, 0.12), true, -1, true)
		draw_line(shot.pos, shot.pos - shot.vel.normalized() * 5, Color("a4fff4"), 1.3, true)
	for bomb in bombs:
		var color = PINK if bomb.get("dig", false) else Color("ffe8b2") if bomb.get("ground", false) else CYAN
		draw_circle(bomb.pos, 3.5, Color(color, 0.2), true, -1, true)
		draw_circle(bomb.pos, 1.8, color, true, -1, true)
		if bomb.get("dig", false):
			draw_line(Vector2(bomb.pos.x - 3, _ground_y(bomb.pos.x)), Vector2(bomb.pos.x + 3, _ground_y(bomb.pos.x)), Color("df7896"), 0.6, true)
	if state != "dying":
		_draw_hd_rover(Vector2(x, _ground_y(x) + jump_y))
	for p in particles:
		_draw_particle(p)

func _draw_particle(p: Dictionary) -> void:
	var kind: String = p.get("kind", "spark")
	var life_ratio = clampf(float(p.life) / maxf(0.01, float(p.get("ttl", 1.0))), 0.0, 1.0)
	var alpha = clampf(float(p.life) * 1.6, 0.0, 1.0)
	var pos: Vector2 = p.pos
	var color: Color = p.color
	if kind == "dust":
		draw_circle(pos, p.size * 1.8, Color(color, life_ratio * 0.1), true, -1, true)
		draw_circle(pos, p.size, Color(color, life_ratio * 0.3), true, -1, true)
	elif kind == "smoke":
		var radius: float = p.size * (1.0 - life_ratio * 0.2)
		draw_circle(pos, radius * 1.45, Color(color.lightened(0.18), alpha * 0.08), true, -1, true)
		draw_circle(pos, radius, Color(color, alpha * 0.28), true, -1, true)
	elif kind == "flame":
		var radius: float = p.size * (0.35 + life_ratio * 0.75)
		var direction: Vector2 = p.vel.normalized()
		var tip: Vector2 = pos - direction * radius * 1.65 + Vector2(0, -radius * 0.6)
		var side = direction.orthogonal() * radius * 0.7
		var flame_shape = PackedVector2Array([pos + side, pos - side, tip])
		draw_circle(pos, radius + 3.0, Color("ff3d1a", alpha * 0.2), true, -1, true)
		draw_colored_polygon(flame_shape, Color(color, alpha))
		draw_circle(pos - direction * radius * 0.25, radius * 0.42, Color("fff2a1", alpha * 0.95), true, -1, true)
	elif kind == "shard":
		var angle: float = p.rotation
		var axis = Vector2(cos(angle), sin(angle))
		var side = axis.orthogonal()
		var length: float = p.size * (0.7 + life_ratio * 0.3)
		var shard = PackedVector2Array([pos - axis * length, pos + side * length * 0.32, pos + axis * length * 0.8 - side * length * 0.15, pos - side * length * 0.35])
		draw_colored_polygon(shard, Color(color, alpha))
		draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2]]), Color("fff1dc", alpha * 0.95), 1.15, true)
		draw_line(shard[1], shard[3], Color(color.darkened(0.62), alpha), 1.0, true)
	elif kind == "blast":
		draw_circle(pos, p.size * 0.76, Color("ff512c", alpha * 0.22), true, -1, true)
		draw_circle(pos, p.size * 0.46, Color("ffd34f", alpha * 0.46), true, -1, true)
		draw_circle(pos, p.size * 0.19, Color("fff9d8", alpha * 0.9), true, -1, true)
	elif kind == "spark":
		var radius: float = p.get("size", 1.4) * (0.5 + life_ratio * 0.5)
		var trail = p.vel.normalized() * minf(8.0, p.vel.length() * 0.075)
		draw_line(pos - trail, pos + trail * 0.25, Color(color, alpha * 0.7), maxf(0.8, radius * 0.7), true)
		draw_circle(pos, radius + 1.5, Color(color, alpha * 0.12), true, -1, true)
		draw_circle(pos, radius, Color("fff3bd", alpha), true, -1, true)


func _achievement_test() -> void:
	# Explicit checks and side effects also execute in an exported release.
	test_invulnerable = true
	_start_game()
	_add_score(25000)
	_kill_enemy({"x":170.0,"y":60.0,"type":1,"phase":0.0})
	distance = CourseData.LENGTH * 5 + 512
	_update_game(0.01)
	var passed = achievements.emitted.has("arcade_score_20000") and achievements.emitted.has("arcade_interceptor")
	save_root = AssetSource.user_path("achievement-test-states")
	var saved = _save_state(1)
	var loaded = _load_state(1)
	passed = passed and saved and loaded and achievements.tainted
	_record_rewind()
	rewind_key_down = true
	_physics_process(0.02)
	rewind_key_down = false
	_physics_process(0.02)
	lives = 1
	_die()
	_physics_process(3.0)
	passed = passed and state == "gameover" and achievements.submitted
	print("GAME ACHIEVEMENTS ", "PASS" if passed else "FAIL")
	music.stop()
	music.stream = null
	audio.stop()
	synth = null
	audio.stream = null
	await get_tree().create_timer(0.25).timeout
	get_tree().quit(0 if passed else 1)

func _smoke_test() -> void:
	_start_game()
	_jump()
	assert(velocity_y < 0, "Jump impulse")
	_fire()
	assert(shots.size() == 2, "Horizontal + vertical fire")
	for attempt in 4:
		_fire()
	assert(shots.filter(func(s): return s.vel.x > 0).size() == 1 and shots.filter(func(s): return s.vel.y < 0).size() == 4, "Original one forward / four air slots")
	for i in 120:
		_update_game(1.0 / 120)
	assert(jump_y == 0, "Jump lands")
	assert(distance > 0, "Scrolling")
	_add_score(10000)
	assert(lives == 4, "Extra life")
	obstacles.clear()
	obstacles.append({"x": x, "kind": "rock", "w": 14.0})
	_update_game(0.001)
	assert(state == "dying" and lives == 3, "Collision")
	_reset_field()
	state = "playing"
	obstacles.append({"x": 100.0, "kind": "rock", "w": 14.0})
	shots.append({"pos": Vector2(99.0, GROUND - 14), "vel": Vector2(180, 0)})
	_update_game(0.001)
	assert(obstacles.is_empty(), "Projectile destroys rock")
	touch_points[1] = Vector2(24, 265)
	touch_points[2] = Vector2(225, 265)
	assert(_held("left") and _held("fire"), "Multitouch")
	touch_points.clear()
	_pause()
	assert(state == "paused", "Pause")
	_pause()
	assert(state == "playing", "Resume")
	_reset_field()
	checkpoint = 25
	distance = CourseData.LENGTH * CourseData.COUNT + 512
	next_obstacle = 99999
	next_enemy = elapsed + 100
	_update_game(0.1)
	assert(course == 1 and checkpoint == 0, "Course completion")
	# Exercise real Godot input events, including edge handling and disconnect.
	state = "title"
	var button = InputEventJoypadButton.new()
	button.device = 900
	button.button_index = JOY_BUTTON_START
	button.pressed = true
	_input(button)
	assert(state == "playing", "Gamepad starts game")
	button.pressed = false
	_input(button)
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	_input(button)
	assert(velocity_y < 0, "Gamepad jump")
	jump_y = 0
	velocity_y = 0
	_input(button)
	assert(velocity_y == 0, "Held jump does not retrigger")
	button.pressed = false
	_input(button)
	button.button_index = JOY_BUTTON_X
	button.pressed = true
	_input(button)
	assert(_held("fire"), "Gamepad fire")
	button.pressed = false
	_input(button)
	assert(not _held("fire"), "Gamepad fire release")
	var motion = InputEventJoypadMotion.new()
	motion.device = 900
	motion.axis = JOY_AXIS_LEFT_X
	motion.axis_value = 0.1
	_input(motion)
	assert(_horizontal_input() == 0, "Analog deadzone")
	motion.axis_value = 0.6
	_input(motion)
	assert(_horizontal_input() > 0.4 and _horizontal_input() < 0.6, "Proportional analog movement")
	motion.axis = JOY_AXIS_TRIGGER_RIGHT
	motion.axis_value = 0.8
	_input(motion)
	assert(_held("fire"), "Trigger fire")
	_on_pad_connection(900, false)
	assert(state == "paused" and not _held("fire") and pad_axis == 0, "Disconnect releases inputs and pauses")
	_pause()
	_play_music("game_start", "main_theme")
	assert(music.stream != null and music_track == "game_start", "Original intro loaded")
	_on_music_finished()
	assert(music_track == "main_theme" and music.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Original theme loops after intro")
	assert(music.stream.get_length() > 24 and music.stream.get_length() < 25, "Full theme loop duration")
	var touch = InputEventScreenTouch.new()
	touch.index = 44
	touch.position = get_global_transform() * Vector2(24, 265)
	touch.pressed = true
	_input(touch)
	assert(_held("left"), "HD touch coordinates")
	touch.pressed = false
	_input(touch)
	assert(not _held("left"), "Touch release")
	_course_test()
	_rewind_test()
	_save_state_test()
	_mobile_layout_test()
	_save_score()
	print("SMOKE PASS: native imported course scheduling, controls, jump, shots, score, audio")
	_shutdown()



func _rewind_test() -> void:
	_start_game()
	obstacles.append({"x": 180.0, "kind": "rock", "w": 14.0})
	var past = _snapshot()
	var expected_random = game_rng.randi()
	obstacles[0].x = 999.0
	score = 500
	lives = 1
	state = "gameover"
	course = 1
	route = CourseData.build(true)
	original_motion.advance(0.3, 1)
	_restore_snapshot(past)
	assert(state == "playing" and lives == 3 and score == 0 and course == 0, "Rewind restores death and course")
	assert(obstacles[0].x == 180 and original_motion.frame == 0, "Actors and fixed-point motion restored")
	assert(game_rng.randi() == expected_random, "Random future repeats")
	obstacles[0].x = 200
	assert(past.obstacles[0].x == 180, "Snapshots do not alias live actors")
	for frame in 930:
		score = frame
		_record_rewind()
	assert(rewind_history.size() == 901, "History bounded to 15 seconds")
	active_pad = 900
	pad_buttons[JOY_BUTTON_Y] = true
	assert(_rewind_held() and not _held("fire"), "Y rewinds without firing")
	_physics_process(0.1)
	assert(rewinding and score < 925 and rewind_history.size() < 901, "Held Y moves backwards")
	var restored_score = score
	pad_buttons.clear()
	_physics_process(0.0)
	assert(not rewinding and rewind_history.back().score == restored_score, "Release branches from restored state")
	var key = InputEventKey.new()
	key.keycode = KEY_Y
	key.pressed = true
	_input(key)
	assert(_rewind_held(), "Keyboard Y")
	key.pressed = false
	_input(key)
	assert(not _rewind_held(), "Keyboard release")
	# Replaying a live stretch must reproduce spawned objects and random timers.
	test_invulnerable = true
	_start_game()
	var beginning = _snapshot()
	for tick in 240:
		_update_game(1.0 / 60)
	var future = _snapshot()
	_restore_snapshot(beginning)
	for tick in 240:
		_update_game(1.0 / 60)
	var repeated = _snapshot()
	for field in REWIND_FIELDS + REWIND_ARRAYS + ["groups", "rng", "motion"]:
		assert(future[field] == repeated[field], "Deterministic replay: " + field)
	test_invulnerable = false
	active_pad = -1
	print("REWIND PASS: bounded history, actors, death, course, motion, RNG, branch, keyboard and gamepad Y")

func _save_state_test() -> void:
	var usual_root = save_root
	save_root = "user://save-state-tests"
	_start_game()
	course = 1
	checkpoint = 12
	saved_checkpoint = 12
	distance = 15500
	lives = 2
	_reset_field()
	_process_route()
	_play_music("main_theme")
	_jump()
	_fire()
	var expected: Dictionary
	for slot in range(1, 4):
		selected_slot = slot
		score = 12345 + slot
		expected = _snapshot()
		assert(_save_state(), "Write save slot")
		assert(_read_slot(slot).snapshot.score == score, "Independent persistent slots")
	# Write over an existing slot through the same temporary-file path.
	assert(_save_state(3), "Atomic overwrite")
	_pause()
	assert(_save_state(3), "Saving while paused records underlying gameplay")
	var paused_snapshot = _read_slot(3).snapshot
	assert(paused_snapshot.state == "playing", "Saved pause can resume")
	_pause()
	score = 0
	course = 0
	original_motion = null
	state = "title"
	obstacles.clear()
	assert(_load_state(3), "Load from title with fresh motion object")
	var actual = _snapshot()
	for field in REWIND_FIELDS + REWIND_ARRAYS + ["groups", "rng", "motion"]:
		assert(actual[field] == expected[field], "Persistent roundtrip: " + field)
	assert(music_track == "main_theme" and rewind_history.is_empty(), "Load resumes music and starts a fresh rewind branch")
	var corrupt = FileAccess.open(_slot_path(2), FileAccess.WRITE)
	corrupt.store_var({"format": 99, "snapshot": {}}, false)
	corrupt.close()
	assert(not _load_state(2) and score == 12348, "Reject invalid save without changing game")
	assert(not _load_state(4), "Empty slot handled")
	_on_pad_connection(901, true)
	_pad_pressed(JOY_BUTTON_START)
	assert(save_menu, "Controller opens menu")
	selected_slot = 3
	var button = InputEventJoypadButton.new()
	button.device = 901
	button.button_index = JOY_BUTTON_Y
	button.pressed = true
	_input(button)
	assert(not save_menu and not _rewind_held() and score == 12348, "Menu Y loads rather than rewinds")
	_on_pad_connection(901, false)
	assert(save_menu and state == "paused" and not _held("fire"), "Disconnect safely pauses")
	_on_pad_connection(902, true)
	menu_row = 3
	_pad_pressed(JOY_BUTTON_A)
	assert(state == "playing" and active_pad == 902, "Reconnected controller resumes")
	_pause()
	selected_slot = 1
	_touch_pressed(Vector2(180, 80))
	assert(selected_slot == 2, "Touch selects slot")
	_touch_pressed(Vector2(120, 140))
	assert(not save_menu, "Touch returns to game")
	active_pad = -1
	save_root = usual_root
	print("SAVE STATE PASS: 3 slots, atomic overwrite, paused save, title load, exact roundtrip, invalid files, touch, controller load and reconnect")

func _state_restart_test() -> void:
	save_root = "user://save-state-tests"
	assert(original_motion == null, "Fresh process has no live simulation")
	assert(_load_state(3), "Load persisted state in a new process")
	assert(course == 1 and checkpoint == 12 and score == 12348 and lives == 2, "Restart preserves progress")
	assert(original_motion != null and not route.is_empty() and not shots.is_empty(), "Restart restores simulation and projectiles")
	print("SAVE RESTART PASS: persisted slot loaded in fresh process")
	_shutdown()

func _mobile_layout_test() -> void:
	var old_mobile = mobile_layout
	var old_left = world_left
	var old_right = world_right
	mobile_layout = true
	for width in [256.0,384.0,512.0,640.0,1024.0]:
		world_left = (256.0 - width) * 0.5
		world_right = 256.0 - world_left
		var buttons = _touch_rects()
		for key in buttons:
			var rect: Rect2 = buttons[key]
			assert(rect.position.x >= world_left and rect.end.x <= world_right, "Touch stays on display")
			for other in buttons:
				if other != key:
					assert(not rect.intersects(buttons[other]), "Touch targets never overlap")
		touch_points[101] = buttons.left.get_center()
		touch_points[102] = buttons.fire.get_center()
		assert(_held("left") and _held("fire"), "Panorama multitouch")
		touch_points.clear()
		touch_points[103] = buttons.rewind.get_center()
		assert(_rewind_held(), "Touch rewind")
		touch_points.clear()
	mobile_layout = old_mobile
	world_left = old_left
	world_right = old_right
	print("MOBILE LAYOUT PASS: proportional panorama, disjoint targets, multitouch and touch rewind")
