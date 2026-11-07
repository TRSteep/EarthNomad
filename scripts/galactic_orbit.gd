extends Node3D
## Full galactocentric overview; local flight renders only recorded history.
const Physics = preload("res://scripts/physics.gd")
const ORBIT_COLOR = Color("cf8cff")
const MAP_RADIUS = 80.0
const MAP_LAYER = 2
var map_root = Node3D.new()
var map_orbit = MeshInstance3D.new()
var sun_marker: MeshInstance3D
var direction_arrow = MeshInstance3D.new()
var map_labels: Array[Label3D] = []
const SYSTEM_SCALE = 0.32 # Schematic units per AU, independent of the galactic scale.
var system_root = Node3D.new()
var planet_markers: Array[MeshInstance3D] = []
var planet_orbits: Array[MeshInstance3D] = []
var travelled_arc = MeshInstance3D.new()
var preview_years = 0.0
var preview_rate = 5e6
var preview_playing = true
const PERIOD_YEARS = Physics.GALACTIC_PERIOD_DAYS/365.25

func _ready():
	add_child(map_root)
	var mesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in range(513):
		mesh.surface_set_color(ORBIT_COLOR)
		mesh.surface_add_vertex(map_position(TAU*float(i)/512.0))
	mesh.surface_end()
	map_orbit.mesh = mesh
	map_orbit.material_override = line_material()
	map_orbit.layers = MAP_LAYER
	map_root.add_child(map_orbit)
	sun_marker = marker(0.85,Color("ffd284"))
	marker(0.65,Color("b2e7ef"))
	map_root.add_child(direction_arrow)
	direction_arrow.layers = MAP_LAYER
	direction_arrow.material_override = line_material()
	map_labels.append(map_label("Солнечная система",Color("ffd284")))
	map_labels.append(map_label("Центр Млечного Пути",Color("b2e7ef")))
	map_labels.append(map_label("Орбита Солнца",ORBIT_COLOR))
	map_labels[1].position = Vector3.UP*5.0
	map_labels[2].position = map_position(PI*1.4)
	map_root.visible = false
	map_root.add_child(system_root)
	map_root.add_child(travelled_arc)
	travelled_arc.layers = MAP_LAYER
	var trail_material = line_material()
	trail_material.no_depth_test = true
	trail_material.render_priority = 1
	travelled_arc.material_override = trail_material

static func map_position(phase: float) -> Vector3:
	return Vector3(cos(phase),sin(phase)*sin(PI/3.0),sin(phase)*cos(PI/3.0))*MAP_RADIUS

func line_material() -> StandardMaterial3D:
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material

func marker(radius: float, color: Color) -> MeshInstance3D:
	var sphere = SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius*2.0
	sphere.radial_segments = 24
	sphere.rings = 12
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	var instance = MeshInstance3D.new()
	instance.mesh = sphere
	instance.material_override = material
	instance.layers = MAP_LAYER
	map_root.add_child(instance)
	return instance

func map_label(caption: String, color: Color) -> Label3D:
	var label = Label3D.new()
	label.text = caption
	label.modulate = color
	label.font_size = 36
	label.pixel_size = 0.13
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.layers = MAP_LAYER
	map_root.add_child(label)
	return label

func set_solar_state(sim, colors: Array):
	if planet_markers.is_empty():
		for i in range(1,9):
			var body = marker(0.22,colors[i])
			body.reparent(system_root)
			planet_markers.append(body)
			var mesh = ImmediateMesh.new()
			mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
			for j in range(129):
				var p = sim.kepler(i-1,sim.epoch_jd,TAU*float(j)/128.0)
				mesh.surface_set_color(Color(colors[i],0.65))
				mesh.surface_add_vertex(Vector3(p[0],p[1],p[2])*SYSTEM_SCALE)
			mesh.surface_end()
			var orbit = MeshInstance3D.new()
			orbit.mesh = mesh
			orbit.layers = MAP_LAYER
			orbit.material_override = line_material()
			system_root.add_child(orbit)
			planet_orbits.append(orbit)
	# Snapshot, not a 230-million-year ephemeris: common translation preserves
	# the entire local system without numerically integrating an impossible span.
	for i in range(1,9):
		planet_markers[i-1].position = sim.relative_position(i,0)*SYSTEM_SCALE

func advance_preview(seconds: float):
	if preview_playing:
		preview_years = minf(PERIOD_YEARS,preview_years+maxf(seconds,0.0)*preview_rate)
		if preview_years>=PERIOD_YEARS:
			preview_playing = false

func reset_preview():
	preview_years = 0.0
	preview_playing = true

func update_map(day: float, show_labels: bool):
	var start_phase = TAU*day/Physics.GALACTIC_PERIOD_DAYS
	var phase = start_phase+TAU*preview_years/PERIOD_YEARS
	sun_marker.position = map_position(phase)
	system_root.position = sun_marker.position
	map_labels[0].position = sun_marker.position+Vector3.UP*5.0
	for label in map_labels:
		label.visible = show_labels
	# Arrow tangent to the same orbit, indicating the actual direction of travel.
	var tangent = Vector3(-sin(phase),cos(phase)*sin(PI/3.0),cos(phase)*cos(PI/3.0))
	var radial = sun_marker.position.normalized()
	var tip = sun_marker.position+tangent*8.0
	var points = [sun_marker.position,tip,tip,tip-tangent*3.0+radial*1.8,tip,tip-tangent*3.0-radial*1.8]
	var mesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for point in points:
		mesh.surface_set_color(Color("ffd284"))
		mesh.surface_add_vertex(point)
	mesh.surface_end()
	direction_arrow.mesh = mesh

	travelled_arc.visible = preview_years>0.0
	if travelled_arc.visible:
		var progress_mesh = ImmediateMesh.new()
		progress_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		var steps = maxi(1,int(ceil(512.0*preview_years/PERIOD_YEARS)))
		for i in range(steps+1):
			progress_mesh.surface_set_color(Color("ffd284"))
			progress_mesh.surface_add_vertex(map_position(lerpf(start_phase,phase,float(i)/steps)))
		progress_mesh.surface_end()
		travelled_arc.mesh = progress_mesh
