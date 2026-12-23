extends SceneTree
var failures = 0

func _init():
	call_deferred("run")

func run():
	var app = load("res://main.tscn").instantiate()
	app.mobile_mode = true
	app.settings_path = "user://mobile-render.cfg"
	root.add_child(app)
	app.playing = false
	for dimensions in [Vector2i(360,780),Vector2i(412,892),Vector2i(892,412)]:
		root.size = dimensions
		for frame in range(5):
			await process_frame
		app.mobile_ui.layout()
		await process_frame
		await RenderingServer.frame_post_draw
		var center = app.mobile_ui.size/2
		if app.mobile_ui.covers(center):
			push_error("Closed mobile panels cover scene center: %s" % dimensions)
			failures += 1
		for page in ["objects","views","sizes","time","info"]:
			app.mobile_ui.toggle_sheet(page)
			for frame in range(3):
				await process_frame
			var sheet: Rect2 = app.mobile_ui.sheet.get_global_rect()
			if sheet.position.y<app.mobile_ui.header.get_global_rect().end.y or sheet.end.y>app.mobile_ui.dock.position.y:
				push_error("Sheet overlaps header/navigation: %s/%s" % [dimensions,page])
				failures += 1
			app.mobile_ui.close_sheet()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/mobile-%dx%d.png" % [dimensions.x,dimensions.y])
	print("MOBILE RENDER: %d failures (360/412dp portrait and landscape; all five sheets)" % failures)
	app.queue_free()
	await process_frame
	quit(1 if failures else 0)
