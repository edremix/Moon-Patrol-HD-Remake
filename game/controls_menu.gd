extends CanvasLayer
signal closed
signal display_changed

var bindings: RefCounted
var device = -1
var capture = ""
var status: Label
var buttons: Dictionary = {}
var previous_focus: Control
var panel: PanelContainer
var aspect_picker: OptionButton
var resolution_picker: OptionButton
var mode_picker: OptionButton
var resolutions = ["1280x960", "1600x1200", "1920x1080", "2560x1440", "3840x2160", "2560x1080", "3440x1440", "3840x1080", "5120x1440"]
var resolution_labels = ["1280 × 960", "1600 × 1200", "1920 × 1080", "2560 × 1440", "3840 × 2160", "2560 × 1080", "3440 × 1440", "3840 × 1080", "5120 × 1440"]

func _ready() -> void:
	layer = 30
	var font = FontVariation.new()
	font.base_font = preload("res://assets/hd/Oxanium-Variable.ttf")
	font.variation_opentype = {"wght": 900.0}
	var dim = ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	panel = PanelContainer.new()
	panel.size = Vector2(1024, 768)
	panel.custom_minimum_size = panel.size
	panel.add_theme_stylebox_override("panel", _box(Color("111a2b"), Color("344861"), 2, 22))
	add_child(panel)
	var theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 18
	theme.set_color("font_color", "Label", Color("e8f1ff"))
	theme.set_color("font_color", "Button", Color("e8f1ff"))
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_color", "OptionButton", Color("e8f1ff"))
	for control_type in ["Label", "Button", "OptionButton"]:
		theme.set_color("font_outline_color", control_type, Color("10243d"))
		theme.set_color("font_shadow_color", control_type, Color(0.0, 0.7, 0.9, 0.32))
		theme.set_constant("outline_size", control_type, 1)
		theme.set_constant("shadow_offset_x", control_type, 0)
		theme.set_constant("shadow_offset_y", control_type, 2)
		theme.set_constant("shadow_outline_size", control_type, 2)
	theme.set_font_size("font_size", "Label", 18)
	theme.set_font_size("font_size", "Button", 18)
	theme.set_font_size("font_size", "OptionButton", 17)
	panel.theme = theme
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)
	var title = Label.new()
	title.text = "CONTROLS & DISPLAY"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("56ecdf"))
	layout.add_child(title)
	var help = Label.new()
	help.text = "Select a binding, then press a key, gamepad button or axis. Escape cancels."
	help.add_theme_font_size_override("font_size", 17)
	layout.add_child(help)
	var source = LinkButton.new()
	source.text = "edremix · GPL-3.0 · SOURCE CODE"
	source.uri = "https://github.com/edremix/Moon-Patrol-HD-Remake"
	source.add_theme_font_size_override("font_size", 15)
	layout.add_child(source)
	var headings = HBoxContainer.new()
	headings.add_theme_constant_override("separation", 10)
	var blank = Label.new()
	blank.text = "ACTION"
	blank.custom_minimum_size.x = 220
	headings.add_child(blank)
	for heading in ["KEYBOARD", "GAMEPAD"]:
		var label = Label.new()
		label.text = heading
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		headings.add_child(label)
	layout.add_child(headings)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for action in bindings.ACTIONS:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		rows.add_child(row)
		var name_label = Label.new()
		name_label.text = _action_name(action)
		name_label.custom_minimum_size.x = 220
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name_label)
		for kind in ["key", "pad"]:
			var button = Button.new()
			button.custom_minimum_size = Vector2(0, 38)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.focus_mode = Control.FOCUS_ALL
			button.add_theme_stylebox_override("normal", _box(Color("1c2940"), Color("354b67"), 1, 8))
			button.add_theme_stylebox_override("hover", _box(Color("273a55"), Color("56ecdf"), 1, 8))
			button.add_theme_stylebox_override("focus", _box(Color("273a55"), Color("56ecdf"), 2, 8))
			var id: String = action + "/" + kind
			buttons[id] = button
			button.pressed.connect(func(): capture = id; previous_focus = button; status.text = "PRESS INPUT FOR " + _action_name(action) + " (ESC CANCELS)")
			row.add_child(button)
	var divider = HSeparator.new()
	layout.add_child(divider)
	var video_title = Label.new()
	video_title.text = "SCREEN FORMAT"
	video_title.add_theme_font_size_override("font_size", 20)
	video_title.add_theme_color_override("font_color", Color("56ecdf"))
	layout.add_child(video_title)
	var video = HBoxContainer.new()
	video.add_theme_constant_override("separation", 10)
	layout.add_child(video)
	aspect_picker = OptionButton.new()
	aspect_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for option in ["Automatic", "4:3", "16:9", "21:9", "32:9"]:
		aspect_picker.add_item(option)
	aspect_picker.selected = ["auto", "4:3", "16:9", "21:9", "32:9"].find(bindings.aspect_mode)
	aspect_picker.item_selected.connect(_aspect_selected)
	video.add_child(aspect_picker)
	resolution_picker = OptionButton.new()
	resolution_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resolution_picker.item_selected.connect(_resolution_selected)
	video.add_child(resolution_picker)
	mode_picker = OptionButton.new()
	mode_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_picker.add_item("Borderless fullscreen")
	mode_picker.add_item("Windowed")
	mode_picker.selected = 0 if str(bindings.window_mode) == "borderless" else 1
	mode_picker.item_selected.connect(func(index): bindings.window_mode = "borderless" if index == 0 else "windowed"; _persist(); display_changed.emit())
	video.add_child(mode_picker)
	if OS.get_name() == "Android":
		resolution_picker.disabled = true
		mode_picker.visible = false
	var display_help = Label.new()
	display_help.text = "Presets keep the image proportional. Resolution applies in windowed mode; fullscreen uses your display's native resolution."
	display_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	display_help.add_theme_font_size_override("font_size", 15)
	layout.add_child(display_help)
	_update_resolutions()
	var options = HBoxContainer.new()
	options.add_theme_constant_override("separation", 10)
	layout.add_child(options)
	var deadzone = HSlider.new()
	deadzone.min_value = 0.05
	deadzone.max_value = 0.5
	deadzone.step = 0.01
	deadzone.value = bindings.deadzone
	deadzone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deadzone.value_changed.connect(func(value): bindings.deadzone = value; _persist(); status.text = "STICK DEADZONE: %d%%" % roundi(value * 100))
	options.add_child(deadzone)
	var prompts = OptionButton.new()
	var families = ["auto", "xbox", "playstation", "switch", "generic"]
	for family in families:
		prompts.add_item("PAD LABELS: " + family.to_upper())
	prompts.selected = families.find(bindings.family)
	prompts.item_selected.connect(func(index): bindings.family = families[index]; _persist(); _refresh())
	options.add_child(prompts)
	var footer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	layout.add_child(footer)
	status = Label.new()
	status.text = ""
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.add_theme_color_override("font_color", Color("56ecdf"))
	footer.add_child(status)
	var reset = Button.new()
	reset.text = "RESET"
	reset.custom_minimum_size = Vector2(110, 42)
	reset.add_theme_stylebox_override("normal", _box(Color("273a55"), Color("354b67"), 1, 8))
	reset.pressed.connect(func(): bindings.overrides.clear(); bindings.clear_held(); _persist(); _refresh())
	footer.add_child(reset)
	var back = Button.new()
	back.text = "DONE"
	back.custom_minimum_size = Vector2(120, 42)
	back.add_theme_stylebox_override("normal", _box(Color("0e9f9b"), Color("56ecdf"), 1, 8))
	back.pressed.connect(_close)
	footer.add_child(back)
	_refresh()
	get_viewport().size_changed.connect(_layout_panel)
	_layout_panel()
	back.grab_focus()

func _box(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _action_name(action: String) -> String:
	return {"auto_fire": "AUTO FIRE", "turbo_fire": "TURBO FIRE", "coin": "ADD CREDIT", "display": "DISPLAY MODE"}.get(action, action.to_upper())

func _layout_panel() -> void:
	if panel == null:
		return
	var viewport = get_viewport().get_visible_rect().size
	var scale_factor = minf(viewport.x / 1024.0, viewport.y / 768.0)
	panel.scale = Vector2.ONE * scale_factor
	panel.position = (viewport - panel.size * scale_factor) * 0.5

func _aspect_selected(index: int) -> void:
	bindings.aspect_mode = ["auto", "4:3", "16:9", "21:9", "32:9"][index]
	_update_resolutions()
	_persist()
	display_changed.emit()

func _update_resolutions() -> void:
	if resolution_picker == null:
		return
	resolution_picker.clear()
	var aspect = str(bindings.aspect_mode)
	var indexes = []
	match aspect:
		"4:3": indexes = [0, 1]
		"16:9": indexes = [2, 3, 4]
		"21:9": indexes = [5, 6]
		"32:9": indexes = [7, 8]
		_: indexes = [2, 3, 4]
	resolution_picker.add_item("Native display")
	for index in indexes:
		resolution_picker.add_item(resolution_labels[index])
	resolution_picker.set_item_metadata(0, "native")
	for item in range(indexes.size()):
		resolution_picker.set_item_metadata(item + 1, resolutions[indexes[item]])
	var selected = 0
	var found = str(bindings.resolution) == "native"
	for item in resolution_picker.item_count:
		if str(resolution_picker.get_item_metadata(item)) == str(bindings.resolution):
			selected = item
			found = true
	if not found:
		bindings.resolution = "native"
	resolution_picker.selected = selected

func _resolution_selected(index: int) -> void:
	bindings.resolution = str(resolution_picker.get_item_metadata(index))
	_persist()
	display_changed.emit()

func _persist() -> void:
	if bindings.persist() != OK:
		status.text = "Could not save settings. Check free space."

func _refresh() -> void:
	for id in buttons:
		buttons[id].text = bindings.label(id.get_slice("/", 0), device, id.ends_with("/pad"))

func _input(event: InputEvent) -> void:
	if capture.is_empty():
		if (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE) or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
			get_viewport().set_input_as_handled()
			_close()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		capture = ""
		get_viewport().set_input_as_handled()
		status.text = "Binding cancelled."
		return
	var token: String = bindings.token_for(event)
	if token.is_empty() or not bindings.valid_token(token, capture.get_slice("/", 1)):
		return
	bindings.overrides[capture] = token
	bindings.clear_held()
	capture = ""
	get_viewport().set_input_as_handled()
	_persist()
	_refresh()
	status.text = "Binding saved. Menu navigation always keeps the standard D-pad and face buttons."
	if previous_focus != null:
		previous_focus.grab_focus()

func _close() -> void:
	bindings.clear_held()
	closed.emit()
	queue_free()
