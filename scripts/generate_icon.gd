extends SceneTree
## Generate both window PNG and a complete multi-resolution Windows ICO.
func _init():
	var source = Image.new()
	var error = source.load_svg_from_string(FileAccess.get_file_as_string("res://assets/icon.svg"),2.0)
	if error!=OK:
		quit(error)
		return
	source.resize(256,256,Image.INTERPOLATE_LANCZOS)
	source.save_png("res://assets/icon.png")
	var sizes = [16,32,48,64,128,256]
	var images: Array[PackedByteArray] = []
	for size in sizes:
		var resized = source.duplicate()
		resized.resize(size,size,Image.INTERPOLATE_LANCZOS)
		images.append(resized.save_png_to_buffer())
	var file = FileAccess.open("res://assets/icon.ico",FileAccess.WRITE)
	file.store_16(0)
	file.store_16(1)
	file.store_16(sizes.size())
	var offset = 6+16*sizes.size()
	for i in range(sizes.size()):
		file.store_8(sizes[i]%256)
		file.store_8(sizes[i]%256)
		file.store_8(0)
		file.store_8(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(images[i].size())
		file.store_32(offset)
		offset += images[i].size()
	for data in images:
		file.store_buffer(data)
	print("Generated PNG and ICO sizes: ",sizes)
	quit()
