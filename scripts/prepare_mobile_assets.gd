extends SceneTree
var failed = false
## Build-time downsampling: Android never loads the original 8K textures.
func _init():
	prepare("res://assets/textures", "res://assets/mobile")
	if failed:
		quit(1)
		return
	var foreground = Image.create(432,432,false,Image.FORMAT_RGBA8)
	foreground.fill(Color.TRANSPARENT)
	var svg = FileAccess.get_file_as_string("res://assets/icon.svg")
	svg = svg.replace('<rect width="256" height="256" rx="58" fill="#07121c"/>',"")
	var emblem = Image.new()
	emblem.load_svg_from_string(svg)
	foreground.blit_rect(emblem,Rect2i(0,0,256,256),Vector2i(88,88))
	foreground.save_png("res://assets/mobile/launcher_foreground.png")
	var background = Image.create(432,432,false,Image.FORMAT_RGB8)
	background.fill(Color("07121c"))
	background.save_png("res://assets/mobile/launcher_background.png")
	print("MOBILE ASSETS: ready (2K Earth/sky, 1K planets/moons, adaptive launcher)")
	quit()

func prepare(source: String, destination: String):
	DirAccess.make_dir_recursive_absolute(destination)
	for file in DirAccess.get_files_at(source):
		if file.get_extension().to_lower() not in ["jpg","jpeg","png"]:
			continue
		var input_path = source.path_join(file)
		var output_path = destination.path_join(file)
		if FileAccess.file_exists(output_path) and FileAccess.get_modified_time(output_path)>=FileAccess.get_modified_time(input_path):
			continue
		var image = Image.load_from_file(ProjectSettings.globalize_path(input_path))
		if image==null:
			push_error("Cannot prepare mobile texture: "+input_path)
			failed = true
			return
		var limit = 2048 if "earth" in file or "stars" in file else 1024
		if image.get_width()>limit:
			image.resize(limit,maxi(1,int(float(image.get_height())*limit/image.get_width())),Image.INTERPOLATE_LANCZOS)
		if file.get_extension().to_lower()=="png":
			image.save_png(output_path)
		else:
			image.save_jpg(output_path,0.90)
	for directory in DirAccess.get_directories_at(source):
		prepare(source.path_join(directory),destination.path_join(directory))
