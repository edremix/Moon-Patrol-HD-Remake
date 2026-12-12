extends RefCounted
## Original assets can be bundled or created by the Windows ROM importer.
static func user_path(name: String) -> String:
	var directory = OS.get_environment("RECOMPLAUNCHER_DATA")
	if name == "score.cfg":
		name = "settings/score.cfg"
	return directory.path_join(name) if not directory.is_empty() else "user://" + name

static func external_root() -> String:
	var launcher_data = OS.get_environment("RECOMPLAUNCHER_DATA")
	if not launcher_data.is_empty():
		return launcher_data.path_join("GameData")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--data-dir="):
			return argument.trim_prefix("--data-dir=")
	var settings = ConfigFile.new()
	if settings.load("user://rom-import.cfg") == OK:
		var imported: String = settings.get_value("import", "directory", "")
		if imported.begins_with("user://rom-import-") and FileAccess.file_exists(imported.path_join("asset-index.json")):
			return imported
	var candidate = OS.get_executable_path().get_base_dir().path_join("GameData")
	return candidate if FileAccess.file_exists(candidate.path_join("asset-index.json")) else ""

static func path(name: String) -> String:
	var launcher_data = OS.get_environment("RECOMPLAUNCHER_DATA")
	if not launcher_data.is_empty():
		return launcher_data.path_join("GameData").path_join(name)
	if name.begins_with("music/"):
		var settings = ConfigFile.new()
		if settings.load("user://rom-import.cfg") == OK:
			var music_directory: String = settings.get_value("import", "music_directory", "")
			if music_directory.begins_with("user://music-import-") and FileAccess.file_exists(music_directory.path_join(name.get_file())):
				return music_directory.path_join(name.get_file())
	var directory = external_root()
	return directory.path_join(name) if not directory.is_empty() else "res://assets/" + name

static func texture(name: String) -> Texture2D:
	var filename = path(name)
	if filename.begins_with("res://"):
		return load(filename) if ResourceLoader.exists(filename) else null
	var image = Image.load_from_file(filename)
	return ImageTexture.create_from_image(image) if image != null else null

static func ready() -> bool:
	for filename in ["original_course.json","sprites.png","tiles.png","background0.png","background1.png","background2.png"]:
		if not FileAccess.file_exists(path(filename)) and not ResourceLoader.exists(path(filename)):
			return false
	return true

