extends SceneTree
func _init() -> void:
	var master = Image.new()
	if master.load_svg_from_string(FileAccess.get_file_as_string("res://assets/rover-icon.svg")) != OK:
		quit(1)
		return
	master.save_png("res://assets/icon.png")
	var foreground = Image.create(432, 432, false, Image.FORMAT_RGBA8)
	foreground.fill(Color.TRANSPARENT)
	var inset = master.duplicate()
	inset.resize(288, 288, Image.INTERPOLATE_LANCZOS)
	foreground.blit_rect(inset, Rect2i(0, 0, 288, 288), Vector2i(72, 72))
	foreground.save_png("res://assets/icon-adaptive-foreground.png")
	var background = Image.create(432, 432, false, Image.FORMAT_RGBA8)
	background.fill(Color("111b3c"))
	background.save_png("res://assets/icon-adaptive-background.png")
	var monochrome = Image.new()
	monochrome.load_svg_from_string(FileAccess.get_file_as_string("res://assets/rover-icon-monochrome.svg"))
	monochrome.save_png("res://assets/icon-adaptive-monochrome.png")
	var sizes = [16, 24, 32, 48, 64, 128, 256]
	var buffers: Array[PackedByteArray] = []
	for size in sizes:
		var frame = master.duplicate()
		frame.resize(size, size, Image.INTERPOLATE_LANCZOS)
		buffers.append(frame.save_png_to_buffer())
	var file = FileAccess.open("res://assets/icon.ico", FileAccess.WRITE)
	file.store_16(0)
	file.store_16(1)
	file.store_16(sizes.size())
	var offset = 6 + sizes.size() * 16
	for index in sizes.size():
		file.store_8(sizes[index] % 256)
		file.store_8(sizes[index] % 256)
		file.store_16(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(buffers[index].size())
		file.store_32(offset)
		offset += buffers[index].size()
	for buffer in buffers:
		file.store_buffer(buffer)
	file.close()
	quit()
