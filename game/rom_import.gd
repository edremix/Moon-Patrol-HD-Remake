extends RefCounted
## Offline, native data decoding only. No CPU interpreter or executable ROM code.
const GRAPHICS = ["sprites.png", "tiles.png", "background0.png", "background1.png", "background2.png"]
const TRACKS = ["main_theme", "game_start", "stage_clear", "course_clear", "game_over", "life_lost"]
var error = ""
var roms: Dictionary = {}

func _fail(message: String) -> bool:
	error = message
	return false

func _hash(bytes: PackedByteArray, type: HashingContext.HashType) -> String:
	var context = HashingContext.new()
	context.start(type)
	context.update(bytes)
	return context.finish().hex_encode()

func _zip(file: String, limit: int, entry_limit: int) -> ZIPReader:
	# Bound central-directory sizes before ZIPReader allocates decompressed entries.
	var handle = FileAccess.open(file, FileAccess.READ)
	if handle == null or handle.get_length() > limit or handle.get_length() < 22:
		_fail("Cannot open ZIP, or archive exceeds the size limit.")
		return null
	var data = handle.get_buffer(handle.get_length())
	var end = -1
	for i in range(data.size() - 22, maxi(-1, data.size() - 65558), -1):
		if data.decode_u32(i) == 0x06054b50:
			end = i
			break
	if end < 0 or data.decode_u16(end + 4) != 0 or data.decode_u16(end + 6) != 0:
		_fail("Invalid or split ZIP archive.")
		return null
	var count = data.decode_u16(end + 10)
	var cursor = data.decode_u32(end + 16)
	if count > 100 or count != data.decode_u16(end + 8):
		_fail("ZIP has too many entries or uses an unsupported format.")
		return null
	var total = 0
	var names: Dictionary = {}
	for i in count:
		if cursor + 46 > end or data.decode_u32(cursor) != 0x02014b50:
			_fail("Invalid ZIP directory.")
			return null
		var size = data.decode_u32(cursor + 24)
		var length = data.decode_u16(cursor + 28)
		var next = cursor + 46 + length + data.decode_u16(cursor + 30) + data.decode_u16(cursor + 32)
		if next > end or size > entry_limit or (data.decode_u16(cursor + 8) & 1) != 0 or data.decode_u16(cursor + 10) not in [0, 8]:
			_fail("Encrypted, oversized or unsupported ZIP entry.")
			return null
		var name = data.slice(cursor + 46, cursor + 46 + length).get_string_from_utf8().replace("\\", "/")
		if name.begins_with("/") or ":" in name or ".." in name.split("/") or names.has(name.get_file()):
			_fail("Unsafe or duplicate ZIP entry.")
			return null
		if not name.ends_with("/"):
			names[name.get_file()] = true
		total += size
		if total > limit:
			_fail("Unpacked ZIP exceeds the size limit.")
			return null
		cursor = next
	var zip = ZIPReader.new()
	if zip.open(file) != OK:
		_fail("Cannot read ZIP archive.")
		return null
	return zip

func verify(file: String) -> bool:
	error = ""
	roms.clear()
	var zip = _zip(file, 4194304, 131072)
	if zip == null:
		return false
	var entries: Dictionary = {}
	for name in zip.get_files():
		entries[name.replace("\\", "/").get_file()] = name
	for line in FileAccess.get_file_as_string("res://rom-manifest.txt").strip_edges().split("\n"):
		var fields = line.strip_edges().split("|")
		var name = fields[2]
		if not entries.has(name):
			zip.close()
			return _fail("Missing ROM file: " + name + ". Select the original Irem mpatrol.zip set.")
		var bytes = zip.read_file(entries[name])
		if bytes.size() != fields[1].to_int() or _hash(bytes, HashingContext.HASH_SHA1) != fields[0]:
			zip.close()
			return _fail("ROM checksum mismatch: " + name)
		roms[name] = bytes
	zip.close()
	return true

func _bit(bytes: PackedByteArray, index: int) -> int:
	return (bytes[index >> 3] >> (7 - (index & 7))) & 1

func _rgb(value: int, sprite: bool = false) -> Color:
	var red = value >> 6 if sprite else value
	var blue = value if sprite else value >> 6
	var green = value >> 3
	var r = ((red & 1) * 81 + ((red >> 1) & 1) * 174) if sprite else ((red & 1) * 33 + ((red >> 1) & 1) * 71 + ((red >> 2) & 1) * 151)
	var b = ((blue & 1) * 33 + ((blue >> 1) & 1) * 71 + ((blue >> 2) & 1) * 151) if sprite else ((blue & 1) * 81 + ((blue >> 1) & 1) * 174)
	return Color8(r, (green & 1) * 33 + ((green >> 1) & 1) * 71 + ((green >> 2) & 1) * 151, b)

func _sheet(file: String, bytes: PackedByteArray, count: int, size: int, planes: Array, stride: int, palettes: int) -> bool:
	var image = Image.create(16 * size, int(ceil(count / 16.0)) * size * palettes, false, Image.FORMAT_RGBA8)
	for palette in palettes:
		for tile in count:
			for y in size:
				for x in size:
					var value = 0
					for plane in planes:
						value = (value << 1) | _bit(bytes, tile * stride + plane + y * 8 + (x if x < 8 else 128 + x - 8))
					var color = Color(1, 1, 1, 1 if value else 0)
					if size == 16:
						var lookup: int = roms["mpc-2.2h"][(palette * 8 + value) & 255]
						color = _rgb(roms["mpc-1.1f"][lookup & 31], true)
						color.a = 0 if lookup == 0 else 1
					image.set_pixel((tile % 16) * size + x, (palette * int(ceil(count / 16.0)) + int(tile / 16)) * size + y, color)
	return image.save_png(file) == OK

func decode_graphics(directory: String) -> bool:
	var sprites: PackedByteArray = roms["mpb-2.3m"] + roms["mpb-1.3n"]
	sprites.resize(12288)
	if not _sheet(directory.path_join("sprites.png"), sprites, 128, 16, [65536, 0, 32768], 256, 32):
		return _fail("Cannot save sprite graphics. Check free storage.")
	var chars: PackedByteArray = roms["mpe-5.3e"] + roms["mpe-4.3f"]
	if not _sheet(directory.path_join("tiles.png"), chars, 512, 8, [0, 32768], 64, 1):
		return _fail("Cannot save tile graphics.")
	for layer in 3:
		var bytes: PackedByteArray = roms[["mpe-1.3l", "mpe-2.3k", "mpe-3.3h"][layer]].duplicate()
		bytes.resize(8192)
		bytes.fill(255)
		var original: PackedByteArray = roms[["mpe-1.3l", "mpe-2.3k", "mpe-3.3h"][layer]]
		for i in original.size():
			bytes[i] = original[i]
		var image = Image.create(256, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 256:
				var offset = (y % 32) * 512 + int(y / 32) * 16384 + ((x & 252) << 1) + (x & 3)
				var value = (_bit(bytes, offset + 4) << 1) | _bit(bytes, offset)
				var index = value * 4 if layer == 0 else value if layer == 1 else 0 if value == 0 else 16 + value
				var color = _rgb(roms["mpc-3.1m"][index])
				color.a = 1 if value else 0
				image.set_pixel(x, y, color)
		if image.save_png(directory.path_join("background%d.png" % layer)) != OK:
			return _fail("Cannot save background graphics.")
	return true

func _rol(value: int) -> int:
	return ((value << 1) | (value >> 7)) & 255

func _terrain(rom: PackedByteArray, events: Array) -> Array:
	var row = 4
	var mode = 2
	var count = 0
	var cursor = 0
	var samples: Array = []
	samples.resize(62)
	samples.fill(218)
	for column in 4224:
		var tile = 240
		if mode < 3:
			tile = rom[0x2cb4 + (32 if mode == 2 else 0) + column % 32]
		else:
			var up = mode == 3
			count -= 1
			if count < 0:
				count = 11
				if not up and row == 7:
					mode = 2
					tile = rom[0x2cd4 + column % 32]
				else:
					tile = 242 if up else 240
			elif not up:
				if count == 0:
					row -= 1
				tile = (count + 243) & 255
				if tile >= 252:
					tile = (tile - 12) & 255
			else:
				if count == 9:
					row += 1
				tile = ((count ^ 255) + 242) & 255
				if tile < 240:
					tile = (tile + 12) & 255
		var packed = rom[0x2c24 + tile]
		var value = _rol(packed & 0x70) | (row ^ 31)
		value = _rol(_rol(_rol(value)))
		samples.append(value)
		samples.append((value & 248) + (packed & 7))
		while cursor < events.size() and events[cursor].column == column:
			var command: int = events[cursor].command & 127
			cursor += 1
			if command >= 1 and command <= 5:
				mode = command - 1
	return samples

func decode_course() -> Dictionary:
	var rom: PackedByteArray = roms["mpa-1.3m"] + roms["mpa-2.3l"] + roms["mpa-3.3k"] + roms["mpa-4.3j"]
	var raw: Array = []
	var markers: Array = []
	var wrap = 0
	var previous = 0
	for address in range(0x2160, 0x2692, 2):
		var pos = rom[address]
		if pos < previous:
			wrap += 256
		previous = pos
		var event = {"address": address, "column": wrap + pos, "command": rom[address + 1]}
		raw.append(event)
		if (event.command & 127) == 6:
			markers.append(event)
	if markers.size() != 53:
		_fail("Invalid course checkpoint data.")
		return {}
	var holes: Dictionary = {}
	for command in range(7, 13):
		var pointer = 0x3000 + rom[0x304a + command - 7]
		var columns: Array = [[]]
		var plant = false
		for i in 150:
			var value = rom[pointer]
			pointer += 1
			if value < 128 and value > 0:
				if value == 1:
					break
				if value == 3:
					plant = true
				columns.append([])
			else:
				columns[-1].append(value)
		holes[str(command)] = {"columns": columns, "plant": plant, "width": columns.size() * 8, "collision": Array(rom.slice(0x2e00 + mini(command - 7, 4) * 4, 0x2e04 + mini(command - 7, 4) * 4))}
	var courses: Array = []
	for course in 2:
		var start = course * 4160
		var records: Array = []
		for event in raw:
			if event.column >= start and event.column < start + 4160:
				var item: Dictionary = event.duplicate()
				item.column -= start
				records.append(item)
		var events: Array = []
		for event in records:
			var command: int = event.command & 127
			var trigger: int = event.column * 8
			var token = "control"
			if command >= 7 and command <= 12:
				token = "l" if holes[str(command)].plant else "p"
			elif command >= 14 and command <= 22:
				token = ["s", "r", "r", "r", "m", "k", "b1", "b2", "b3"][command - 14]
			elif command == 23:
				token = "c"
			var item = {"at": trigger + 280, "trigger": trigger, "world_x": trigger + 254, "section": mini(25, int(event.column / 160)), "rom_command": command, "raw_command": event.command, "rom_address": event.address, "token": token}
			if command >= 7 and command <= 12:
				var hole: Dictionary = holes[str(command)]
				item.merge({"width": hole.width, "hole_columns": hole.columns, "hit": hole.collision})
			if command >= 14 and command <= 23:
				var pointer = 0x1000 + (command - 14) * 8
				item.merge({"object_type": rom[pointer], "layout": rom[pointer + 1], "handler": rom[pointer + 2], "y_offset": rom[pointer + 3] - (256 if rom[pointer + 3] >= 128 else 0), "collision": Array(rom.slice(0x311c + rom[pointer] * 8, 0x3124 + rom[pointer] * 8))})
			events.append(item)
		var positions: Array = []
		for i in range(course * 26, course * 26 + 27):
			positions.append((markers[i].column - start) * 8)
		courses.append({"events": events, "terrain": _terrain(rom, records), "markers": positions})
	var spawns: Array = []
	for i in 16:
		spawns.append(Array(rom.slice(0x3008 + i * 2, 0x300a + i * 2)))
	return {"source": "User supplied original Irem mpatrol ROMs", "raw": raw, "holes": holes, "courses": courses, "controller": Array(rom.slice(0x3028, 0x3030)), "horizontalCurve": Array(rom.slice(0x3030, 0x3049)), "verticalProfile": Array(rom.slice(0x3200, 0x3300)), "alienSpawns": spawns}

func import_rom(file: String, directory: String) -> bool:
	if not verify(file):
		return false
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return _fail("Cannot create private data directory. Check free storage.")
	if not decode_graphics(directory):
		return false
	var course = decode_course()
	if course.is_empty():
		return false
	var output = FileAccess.open(directory.path_join("original_course.json"), FileAccess.WRITE)
	if output == null:
		return _fail("Cannot save course data.")
	output.store_string(JSON.stringify(course))
	output.close()
	var index = FileAccess.open(directory.path_join("asset-index.json"), FileAccess.WRITE)
	if index == null:
		return _fail("Cannot finish asset import.")
	index.store_string(JSON.stringify({"format": 1, "importer": "Android native data decoder", "music": false}))
	index.close()
	return true

func import_music(file: String, directory: String) -> bool:
	error = ""
	var zip = _zip(file, 67108864, 16777216)
	if zip == null:
		return false
	var entries: Dictionary = {}
	for name in zip.get_files():
		entries[name.get_file()] = name
	var tracks: Dictionary = {}
	for name in TRACKS:
		if not entries.has(name + ".wav"):
			zip.close()
			return _fail("Music ZIP must contain all six WAV tracks from your Windows GameData/music folder.")
		var bytes = zip.read_file(entries[name + ".wav"])
		if bytes.size() < 44 or bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE" or bytes.decode_u16(20) != 1 or bytes.decode_u16(22) != 2 or bytes.decode_u32(24) != 44100 or bytes.decode_u16(34) != 16 or bytes.slice(36, 40).get_string_from_ascii() != "data" or bytes.decode_u32(40) != bytes.size() - 44 or bytes.decode_u32(4) != bytes.size() - 8:
			zip.close()
			return _fail("Invalid music WAV format: " + name)
		tracks[name] = bytes
	zip.close()
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return _fail("Cannot create private music directory.")
	for name in tracks:
		var output = FileAccess.open(directory.path_join(name + ".wav"), FileAccess.WRITE)
		if output == null:
			return _fail("Cannot save music. Check free storage.")
		output.store_buffer(tracks[name])
		output.close()
	return true
