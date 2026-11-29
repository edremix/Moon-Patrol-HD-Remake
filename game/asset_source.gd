extends RefCounted
## Original assets can be bundled or created by the Windows ROM importer.
static func external_root() -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--data-dir="):
			return argument.trim_prefix("--data-dir=")
	var candidate = OS.get_executable_path().get_base_dir().path_join("GameData")
	return candidate if FileAccess.file_exists(candidate.path_join("asset-index.json")) else ""

static func path(name: String) -> String:
	var directory = external_root()
	return directory.path_join(name) if not directory.is_empty() else "res://assets/" + name

static func texture(name: String) -> Texture2D:
	var filename = path(name)
	if filename.begins_with("res://"):
		return load(filename) if ResourceLoader.exists(filename) else null
	var image = Image.load_from_file(filename)
	return ImageTexture.create_from_image(image) if image != null else null

static func ready() -> bool:
	for filename in ["original_course.json","sprites.png","tiles.png","background0.png","background1.png","background2.png","music/main_theme.wav","music/game_start.wav","music/stage_clear.wav","music/course_clear.wav","music/game_over.wav","music/life_lost.wav"]:
		if not FileAccess.file_exists(path(filename)) and not ResourceLoader.exists(path(filename)):
			return false
	return true
