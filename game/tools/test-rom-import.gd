extends SceneTree
## Private fixtures supplied as arguments; never distributed with the source.
func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var args = OS.get_cmdline_user_args()
	assert(args.size() == 3, "Pass ROM ZIP, Windows GameData directory, scratch output directory")
	var importer = preload("res://rom_import.gd").new()
	assert(importer.import_rom(args[0], args[2]), importer.error)
	for name in importer.GRAPHICS:
		var actual = Image.load_from_file(args[2].path_join(name))
		var expected = Image.load_from_file(args[1].path_join(name))
		actual.convert(Image.FORMAT_RGBA8)
		expected.convert(Image.FORMAT_RGBA8)
		assert(actual.get_size() == expected.get_size() and actual.get_data() == expected.get_data(), "Pixel parity: " + name)
	var original = JSON.parse_string(FileAccess.get_file_as_string(args[1].path_join("original_course.json")))
	var native = JSON.parse_string(FileAccess.get_file_as_string(args[2].path_join("original_course.json")))
	for key in ["raw", "holes", "courses", "controller", "horizontalCurve", "verticalProfile", "alienSpawns"]:
		assert(native[key] == original[key], "Exact original data parity: " + key)
	var invalid = args[2].path_join("invalid.zip")
	var zip = ZIPPacker.new()
	assert(zip.open(invalid) == OK)
	zip.start_file("mp-s1.1a")
	zip.write_file(PackedByteArray([1, 2, 3]))
	zip.close_file()
	zip.close()
	assert(not importer.verify(invalid) and "checksum" in importer.error, "Wrong ROM rejected")
	assert(zip.open(invalid) == OK)
	zip.start_file("../mp-s1.1a")
	zip.write_file(PackedByteArray([1]))
	zip.close_file()
	zip.close()
	assert(not importer.verify(invalid) and "Unsafe" in importer.error, "Traversal rejected")
	var music_zip = args[2].path_join("music-test.zip")
	assert(zip.open(music_zip) == OK)
	for name in importer.TRACKS:
		zip.start_file("music/" + name + ".wav")
		zip.write_file(FileAccess.get_file_as_bytes(args[1].path_join("music/" + name + ".wav")))
		zip.close_file()
	zip.close()
	assert(importer.import_music(music_zip, args[2].path_join("music")), importer.error)
	for name in importer.TRACKS:
		assert(FileAccess.get_sha256(args[2].path_join("music/" + name + ".wav")) == FileAccess.get_sha256(args[1].path_join("music/" + name + ".wav")), "Audio byte parity")
	assert(not importer.import_music(invalid, args[2].path_join("music")), "Invalid music package rejected")
	print("ANDROID IMPORT PASS: five pixel-exact images; complete byte-equivalent course tables; six exact WAVs; invalid ROM, traversal and invalid music rejected")
	quit()
