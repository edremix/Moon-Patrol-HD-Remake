extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var args = OS.get_cmdline_user_args()
	assert(args.size() == 3, "Pass ROM ZIP, music ZIP, screenshot path")
	var menu = preload("res://import_menu.gd").new()
	root.add_child(menu)
	await process_frame
	assert(menu.back_button.disabled, "First run cannot continue without ROM")
	menu._selected(args[0])
	var frames = 0
	var deadline = Time.get_ticks_msec() + 60000
	while menu.busy and Time.get_ticks_msec() < deadline:
		frames += 1
		await process_frame
	assert(not menu.busy and menu.has_data and not menu.back_button.disabled, menu.status.text)
	assert(frames > 5, "UI frames keep running while worker imports")
	assert(preload("res://asset_source.gd").ready(), "Persisted ROM data ready")
	menu.music_mode = true
	menu._selected(args[1])
	while menu.busy and Time.get_ticks_msec() < deadline:
		await process_frame
	assert(not menu.busy and "Music imported" in menu.status.text, menu.status.text)
	assert(FileAccess.file_exists(preload("res://asset_source.gd").path("music/main_theme.wav")), "Private music path restored")
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[2])
	print("IMPORT FLOW PASS: first-run gate, responsive worker, ROM and music selection, persistent private paths; UI frames=", frames)
	menu.queue_free()
	await process_frame
	quit()
