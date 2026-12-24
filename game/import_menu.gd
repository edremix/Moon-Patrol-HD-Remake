extends CanvasLayer
## Native Android document picker; only generated data is kept in app-private storage.
signal closed
var panel: PanelContainer
var status: Label
var picker: FileDialog
var rom_button: Button
var music_button: Button
var back_button: Button
var music_mode = false
var busy = false
var has_data = false
var worker: Thread
var import_directory = ""
var android_picker
var picker_pending = false

func _ready() -> void:
	layer = 100
	if OS.get_name() == "Android":
		android_picker = JavaClassWrapper.wrap("com.godot.game.ImportAp")
	var backdrop = ColorRect.new()
	var height = get_viewport().get_visible_rect().size.y
	var theme = Theme.new()
	var display_font = FontVariation.new()
	display_font.base_font = preload("res://assets/hd/Oxanium-Variable.ttf")
	display_font.variation_opentype = {"wght": 900.0}
	theme.default_font = display_font
	theme.default_font_size = maxi(20, int(height / 28))
	for control_type in ["Label", "Button"]:
		theme.set_color("font_outline_color", control_type, Color("10243d"))
		theme.set_color("font_shadow_color", control_type, Color(0.0, 0.7, 0.9, 0.32))
		theme.set_constant("outline_size", control_type, 1)
		theme.set_constant("shadow_offset_x", control_type, 0)
		theme.set_constant("shadow_offset_y", control_type, 2)
		theme.set_constant("shadow_outline_size", control_type, 2)
	backdrop.theme = theme
	backdrop.color = Color("101b2c")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	backdrop.add_child(margin)
	panel = PanelContainer.new()
	margin.add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title = Label.new()
	title.text = "MOON PATROL HD — ROM IMPORT"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", maxi(24, int(height / 23)))
	box.add_child(title)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.size_flags_vertical = Control.SIZE_EXPAND_FILL
	status.text = "Select your own original Irem mpatrol.zip.\nThe app verifies it and creates graphics and both courses locally.\nNo ROM or original music is included.\n\nOptional soundtrack: import a music ZIP created from your Windows installation.\nWithout it, gameplay and sound effects work; original music is unavailable."
	box.add_child(status)
	rom_button = Button.new()
	rom_button.text = "SELECT MPATROL.ZIP"
	rom_button.custom_minimum_size.y = height * 0.1
	rom_button.pressed.connect(func(): _choose(false))
	box.add_child(rom_button)
	music_button = Button.new()
	music_button.text = "IMPORT OPTIONAL MUSIC ZIP"
	music_button.custom_minimum_size.y = height * 0.1
	music_button.pressed.connect(func(): _choose(true))
	box.add_child(music_button)
	back_button = Button.new()
	back_button.text = "CONTINUE TO GAME"
	back_button.custom_minimum_size.y = height * 0.1
	back_button.disabled = not has_data
	back_button.pressed.connect(func(): closed.emit(); queue_free())
	box.add_child(back_button)
	var notices = Button.new()
	notices.text = "OPEN-SOURCE NOTICES"
	notices.pressed.connect(_show_notices)
	box.add_child(notices)
	picker = FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(["*.zip ; ZIP archive"])
	picker.file_selected.connect(_selected)
	add_child(picker)
	rom_button.grab_focus()
	var quit_button = Button.new()
	quit_button.text = "QUIT GAME"
	quit_button.custom_minimum_size.y = 48
	quit_button.pressed.connect(func(): get_tree().quit())
	box.add_child(quit_button)

func _show_notices() -> void:
	var window = Window.new()
	window.title = "Open-source notices"
	window.size = Vector2i(get_viewport().get_visible_rect().size * 0.9)
	window.close_requested.connect(window.queue_free)
	add_child(window)
	var text = TextEdit.new()
	text.editable = false
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.offset_bottom = -80
	for filename in ["Project-NOTICE.txt", "Project-GPL3.txt", "Godot-LICENSE.txt", "Godot-Third-Party.txt", "Rajdhani-OFL.txt", "Oxanium-OFL.txt", "RecompLauncher-GPL3.txt"]:
		text.text += filename + "\n\n" + FileAccess.get_file_as_string("res://legal/" + filename) + "\n\n"
	window.add_child(text)
	var close = Button.new()
	close.text = "BACK"
	close.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	close.offset_top = -76
	close.pressed.connect(window.queue_free)
	window.add_child(close)
	window.popup_centered()

func _choose(music: bool) -> void:
	if busy or picker_pending:
		return
	music_mode = music
	if OS.get_name() == "Android":
		if android_picker == null or not android_picker.openDocument():
			status.text = "Cannot open the Android document picker. Restart the app and try again."
			return
		picker_pending = true
		rom_button.disabled = true
		music_button.disabled = true
		back_button.disabled = true
		status.text = "Choose your ZIP in Android Files. Only this selected document will be read."
		return
	picker.popup_centered_ratio(0.85)

func _selected(file: String) -> void:
	if busy:
		return
	busy = true
	rom_button.disabled = true
	music_button.disabled = true
	back_button.disabled = true
	status.text = "Importing locally… please wait. Your source ZIP is not modified."
	# Keep Android's UI responsive while decoding and writing app-private data.
	import_directory = "user://%s-import-%s" % ["music" if music_mode else "rom", str(Time.get_ticks_usec())]
	worker = Thread.new()
	if worker.start(_decode.bind(file, import_directory, music_mode)) != OK:
		_finish({"success": false, "error": "Cannot start importer. Restart the app and try again."})

func _decode(file: String, directory: String, music: bool) -> Dictionary:
	var importer = preload("res://rom_import.gd").new()
	var result = importer.import_music(file, directory) if music else importer.import_rom(file, directory)
	return {"success": result, "error": importer.error}

func _process(_delta: float) -> void:
	if picker_pending:
		var selected: String = android_picker.getResult()
		if not selected.is_empty():
			picker_pending = false
			if selected == "CANCELLED" or selected.begins_with("ERROR:"):
				status.text = "Selection cancelled. Choose a ZIP when you are ready." if selected == "CANCELLED" else selected.trim_prefix("ERROR:")
				android_picker.clearResult()
				rom_button.disabled = false
				music_button.disabled = false
				back_button.disabled = not has_data
			else:
				_selected(selected)
	if worker != null and worker.is_started() and not worker.is_alive():
		var result: Dictionary = worker.wait_to_finish()
		worker = null
		_finish(result)

func _exit_tree() -> void:
	if worker != null and worker.is_started():
		worker.wait_to_finish()

func _finish(response: Dictionary) -> void:
	if android_picker != null:
		android_picker.clearResult()
	var result: bool = response.success
	if result:
		var settings = ConfigFile.new()
		settings.load("user://rom-import.cfg")
		settings.set_value("import", "music_directory" if music_mode else "directory", import_directory)
		result = settings.save("user://rom-import.cfg") == OK
		if result:
			has_data = preload("res://asset_source.gd").ready()
			status.text = "Music imported. Continue to resume the game." if music_mode else "ROM verified. Graphics and both courses imported.\nYou can now play, or add the optional original music ZIP."
		else:
			status.text = "Cannot save import settings. Check free storage and try again."
	else:
		status.text = response.error + "\nPrevious working data has been kept. You can try another ZIP."
	busy = false
	rom_button.disabled = false
	music_button.disabled = false
	back_button.disabled = not has_data
	(back_button if has_data else rom_button).grab_focus()
