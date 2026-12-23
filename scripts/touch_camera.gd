extends RefCounted
## Track only fingers that began on the scene, never fingers on UI panels.
var app
var points: Dictionary = {}
var multi_touch = false
var last_tap_ms = 0
var last_tap_position = Vector2.ZERO

func _init(owner_node):
	app = owner_node

func clear():
	points.clear()
	multi_touch = false
	last_tap_ms = 0

func handle(event: InputEvent):
	if event is InputEventScreenTouch:
		if event.pressed:
			points[event.index] = {"position":event.position,"start":event.position,"time":Time.get_ticks_msec()}
			if points.size()>1:
				multi_touch = true
				last_tap_ms = 0
		else:
			finish(event)
	elif event is InputEventScreenDrag and points.has(event.index):
		if points.size()==1:
			var side = maxf(200.0,minf(app.get_viewport().get_visible_rect().size.x,app.get_viewport().get_visible_rect().size.y))
			app.yaw -= event.relative.x*PI/side
			app.pitch = clampf(app.pitch+event.relative.y*PI/side,-1.48,1.48)
		else:
			var ids = points.keys()
			var before: float = points[ids[0]].position.distance_to(points[ids[1]].position)
			points[event.index].position = event.position
			var after: float = points[ids[0]].position.distance_to(points[ids[1]].position)
			if before>1.0 and after>1.0 and not OS.has_feature("android"):
				app._zoom(before/after)
		points[event.index].position = event.position

func finish(event: InputEventScreenTouch):
	if not points.has(event.index):
		return
	var point: Dictionary = points[event.index]
	var now = Time.get_ticks_msec()
	if not multi_touch and now-point.time<350 and point.start.distance_to(event.position)<12.0:
		if last_tap_ms>0 and now-last_tap_ms<350 and last_tap_position.distance_to(event.position)<36.0:
			app._mobile_refocus()
			last_tap_ms = 0
		else:
			last_tap_ms = now
			last_tap_position = event.position
	points.erase(event.index)
	if points.is_empty():
		multi_touch = false
