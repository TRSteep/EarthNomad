extends SceneTree
## Exercise the frames between history rebuilds, not just freshly rebuilt meshes.
var failures = 0
var checks = 0

func _init():
	call_deferred("run")

func check(condition: bool, message: String):
	checks += 1
	if not condition:
		push_error(message)
		failures += 1

func run():
	var app = load("res://main.tscn").instantiate()
	app.mobile_mode = true
	app.settings_path = "user://trail-motion-test.cfg"
	root.add_child(app)
	app.set_process(false)
	app._activate_view("galaxy")
	app._set_moon_path_mode("trails")
	# Start years into playback, as in the user's recording.
	for step in range(16000):
		app.sim.step()
	app.history.clear()
	app._seed_history()
	for compression in [1.0,50.0,500.0]:
		app._set_distance_compression(compression)
		for focus in [0,3,5,-1]:
			if focus<0:
				app._set_overview()
			else:
				app._select(focus)
			for speed in [0,2,4,5]:
				app.speed_index = speed
				app.playing = true
				app._update_bodies()
				app._refresh_paths()
				app.trail_clock = 0.0
				var previous_mesh = app.trail_instance.mesh
				var old_vertex: Vector3 = previous_mesh.surface_get_arrays(3)[Mesh.ARRAY_VERTEX][0]
				var sample: Dictionary = app.history[0]
				for frame in range(5):
					app._process(1.0/60.0)
					check(app.trail_instance.mesh==previous_mesh,"Motion must not rebuild long history every frame")
					for group in [[app.trail_instance,app.trail_materials,app.bodies],[app.moon_trail_instance,app.moon_trail_materials,app.moon_nodes]]:
						for i in range(group[1].size()):
							var actual: Vector3 = group[0].position+group[1][i].get_shader_parameter("tip_position")
							var target: Vector3 = group[2][i].position
							check(actual.distance_to(target)<maxf(0.00003,target.length()*0.000002),"Live GPU endpoint stays on body between rebuilds")
					var direct: Vector3 = app._trajectory_point(3,sample.day,app._relative_sample_position(3,sample.p))
					var cached: Vector3 = old_vertex+app.trail_instance.position
					check(cached.distance_to(direct)<maxf(0.00003,direct.length()*0.000002),"Cached historical point follows floating origin every frame")
					check(app.trail_instance.custom_aabb.has_point(app.bodies[3].position-app.trail_instance.position),"Moving endpoint remains in render bounds")
				app._refresh_paths()
				var refreshed: Vector3 = app.trail_instance.mesh.surface_get_arrays(3)[Mesh.ARRAY_VERTEX][0]
				check(refreshed.distance_to(app._trajectory_point(3,app.history[0].day,app._relative_sample_position(3,app.history[0].p)))<0.000001,"Rebuild preserves the same current render frame")
	app.playing = false
	app._select_moon(0)
	app._process(1.0/60.0)
	check(app.selected_moon==0 and app.galaxy,"Moon tracking retains flight")
	# Stable short chord even at very large galactic epochs.
	var delta: Vector3 = app._galactic_delta(1000000.01,1000000.0)
	check(delta.length()>0.001 and delta.length()<0.002,"Short galactic displacement remains resolved after a million days")
	print("TRAIL MOTION: %s (%d checks, four speeds, three compressions, Sun/planet/overview)" % ["PASS" if failures==0 else "FAIL",checks])
	app.queue_free()
	await process_frame
	quit(1 if failures else 0)
