extends CanvasLayer
signal closed
var bindings: RefCounted
var device = -1
var capture = ""
var status: Label
var buttons: Dictionary = {}
var previous_focus: Control

func _ready() -> void:
	layer = 30
	var panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var scroll = ScrollContainer.new()
	panel.add_child(scroll)
	var rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	status = Label.new()
	status.text = "CONTROLS — choose an action, then press a key, button or axis. Escape cancels."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(status)
	var license_notice = Label.new()
	license_notice.text = "Application code: GPL-3.0 — no warranty. Copyright 2026 edremix."
	license_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(license_notice)
	var source = LinkButton.new()
	source.text = "SOURCE CODE AND LICENSE"
	source.uri = "https://github.com/edremix/Moon-Patrol-HD-Remake"
	rows.add_child(source)
	for action in bindings.ACTIONS:
		var row = HBoxContainer.new()
		rows.add_child(row)
		var name_label = Label.new()
		name_label.text = action.to_upper()
		name_label.custom_minimum_size.x = 130
		row.add_child(name_label)
		for kind in ["key", "pad"]:
			var button = Button.new()
			button.custom_minimum_size = Vector2(180, 48)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var id: String = action + "/" + kind
			buttons[id] = button
			button.pressed.connect(func(): capture = id; previous_focus = button; status.text = "PRESS INPUT FOR " + action.to_upper() + " (ESC cancels)")
			row.add_child(button)
	var deadzone = HSlider.new()
	deadzone.min_value = 0.05
	deadzone.max_value = 0.5
	deadzone.step = 0.01
	deadzone.value = bindings.deadzone
	deadzone.custom_minimum_size.y = 48
	deadzone.value_changed.connect(func(value): bindings.deadzone = value; _persist(); status.text = "STICK DEADZONE: %d%%" % roundi(value * 100))
	rows.add_child(deadzone)
	var prompts = OptionButton.new()
	var families = ["auto", "xbox", "playstation", "switch", "generic"]
	for family in families:
		prompts.add_item("BUTTON LABELS: " + family.to_upper())
	prompts.selected = families.find(bindings.family)
	prompts.item_selected.connect(func(index): bindings.family = families[index]; _persist(); _refresh())
	rows.add_child(prompts)
	var reset = Button.new()
	reset.text = "RESET ALL CONTROLS"
	reset.custom_minimum_size.y = 48
	reset.pressed.connect(func(): bindings.overrides.clear(); bindings.clear_held(); _persist(); _refresh())
	rows.add_child(reset)
	var back = Button.new()
	back.text = "BACK"
	back.custom_minimum_size.y = 48
	back.pressed.connect(_close)
	rows.add_child(back)
	_refresh()
	back.grab_focus()

func _persist() -> void:
	if bindings.persist() != OK:
		status.text = "Cannot save controls. Check free space."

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
	previous_focus.grab_focus()

func _close() -> void:
	bindings.clear_held()
	closed.emit()
	queue_free()

