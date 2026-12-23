extends SceneTree
var failures = 0

func _init():
	call_deferred("run")

func check(condition: bool, message: String):
	if not condition:
		push_error(message)
		failures += 1

func touch(index: int, position: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event = InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	return event

func run():
	var app = load("res://main.tscn").instantiate()
	app.mobile_mode = true
	app.settings_path = "user://mobile-test.cfg"
	root.add_child(app)
	app.playing = false
	await process_frame
	await process_frame
	check(app.mobile_ui.visible and not app.mobile_ui.sheet.visible,"Phone starts with unobstructed scene")
	for page in ["objects","views","sizes","time","info"]:
		app.mobile_ui.toggle_sheet(page)
		check(app.mobile_ui.pages[page].visible,"Phone page opens: "+page)
		app.mobile_ui.back()
		check(not app.mobile_ui.sheet.visible,"Android Back closes sheet")
	var controller = app.touch_camera
	# Fix logical geometry independently of the headless display's 64px default.
	app.mobile_ui.size = Vector2(412,892)
	app.mobile_ui.layout()
	app._input(touch(7,app.mobile_ui.dock.position+Vector2(20,20),true))
	check(not controller.points.has(7),"Touch on navigation never starts camera gesture")
	var yaw = app.yaw
	app._input(touch(0,Vector2(200,300),true))
	var drag = InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(240,310)
	drag.relative = Vector2(40,10)
	controller.handle(drag)
	check(app.yaw!=yaw,"Single finger rotates camera")
	app._input(touch(1,Vector2(300,310),true))
	var before = app.target_distance
	drag.index = 1
	drag.position = Vector2(360,310)
	drag.relative = Vector2(60,0)
	controller.handle(drag)
	check(app.target_distance<before,"Two-finger spread zooms in")
	before = app.target_distance
	var magnify = InputEventMagnifyGesture.new()
	magnify.factor = 1.2
	app._input(magnify)
	check(app.target_distance<before,"Android native magnify changes camera distance")
	app._input(touch(1,Vector2(360,800),false))
	check(not controller.points.has(1),"Release over UI never leaves a stuck finger")
	app.mobile_ui.toggle_sheet("sizes")
	check(controller.points.is_empty(),"Opening a panel cancels scene gesture")
	app._set_scale_mode(true)
	check(app.distance_compression==1 and app._planet_scale()==1 and app._sun_scale()==1 and app._moon_scale()==1,"Phone 1:1 resets all dimensions and compression")
	app._set_scale_mode(false)
	var preset = app._read_visual_preset()
	check(app._planet_scale()==preset.planets and app.distance_compression==preset.compression,"Visual preset loads on phone")
	app.mobile_ui.open_galactic_overview()
	check(app.galaxy and app.galactic_map,"Phone opens full galactic orbit")
	app._activate_view("system")
	app.mobile_ui.choose_planet(6)
	check(app.selected==6 and not app.mobile_ui.sheet.visible,"Planet selection closes panel")
	app._update_mobile_fit(Vector2(412,892))
	var portrait = app.target_distance
	app._update_mobile_fit(Vector2(892,412))
	check(is_equal_approx(portrait/app.target_distance,892.0/412.0),"Rotation preserves framing across aspect ratios")
	app._notification(app.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not app.playing and not app.galactic_orbit.preview_playing,"Background suspends both clocks")
	print("MOBILE TESTS: %d failures" % failures)
	app.queue_free()
	await process_frame
	quit(1 if failures else 0)
