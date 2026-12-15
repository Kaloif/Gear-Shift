extends SceneTree
## Pixel-art converter: removes the flat background colour found in the
## top-left corner, then downscales with nearest-neighbour sampling.
##
## Usage (from the project root):
##   godot --headless --path . --script res://tools/pixelize.gd -- \
##       <src> <dst> <width> <height> [bg_tolerance]
##
## <height> = 0 keeps the source aspect ratio. Default tolerance is 60 (0-255).
## Accepts PNG, JPEG and WebP input.

const DEFAULT_TOLERANCE: int = 60


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 4:
		printerr("pixelize: usage: -- <src> <dst> <width> <height> [bg_tolerance]")
		quit(1)
		return

	var src: String = args[0]
	var dst: String = args[1]
	var width: int = int(args[2])
	var height: int = int(args[3])
	var tolerance: int = DEFAULT_TOLERANCE
	if args.size() > 4:
		tolerance = int(args[4])

	if width <= 0:
		printerr("pixelize: width must be positive")
		quit(1)
		return

	var image: Image = _load_image(src)
	if image.is_empty():
		printerr("pixelize: cannot load ", src)
		quit(1)
		return

	image.convert(Image.FORMAT_RGBA8)
	_remove_background(image, tolerance)

	if height <= 0:
		height = maxi(1, roundi(float(width) * float(image.get_height()) / float(image.get_width())))
	image.resize(width, height, Image.INTERPOLATE_NEAREST)

	var dir_path: String = dst.get_base_dir()
	if not dir_path.is_empty():
		var dir_err: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir_path))
		if dir_err != OK:
			printerr("pixelize: cannot create ", dir_path, " (error ", dir_err, ")")
			quit(1)
			return

	var err: Error = image.save_png(dst)
	if err != OK:
		printerr("pixelize: cannot save ", dst, " (error ", err, ")")
		quit(1)
		return

	print("pixelize: wrote ", dst, " ", width, "x", height)
	quit()


func _load_image(path: String) -> Image:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var image: Image = Image.new()
	if bytes.is_empty():
		return image

	var err: Error = ERR_FILE_UNRECOGNIZED
	if bytes.size() >= 8 and bytes[0] == 0x89 and bytes[1] == 0x50 and bytes[2] == 0x4E and bytes[3] == 0x47:
		err = image.load_png_from_buffer(bytes)
	elif bytes.size() >= 2 and bytes[0] == 0xFF and bytes[1] == 0xD8:
		err = image.load_jpg_from_buffer(bytes)
	elif bytes.size() >= 12 and bytes[0] == 0x52 and bytes[1] == 0x49 and bytes[2] == 0x46 and bytes[3] == 0x46:
		err = image.load_webp_from_buffer(bytes)

	if err != OK:
		return Image.new()
	return image


func _remove_background(image: Image, tolerance: int) -> void:
	var w: int = image.get_width()
	var h: int = image.get_height()
	if w <= 0 or h <= 0:
		return

	var ref: Color = image.get_pixel(0, 0)
	if ref.a == 0.0:
		return

	var visited: PackedByteArray = PackedByteArray()
	visited.resize(w * h)

	var stack: PackedInt32Array = PackedInt32Array()
	for x: int in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y: int in h:
		stack.append(y * w)
		stack.append(y * w + (w - 1))

	while not stack.is_empty():
		var index: int = stack[stack.size() - 1]
		stack.remove_at(stack.size() - 1)
		if visited[index] == 1:
			continue
		visited[index] = 1

		var x: int = index % w
		var y: int = int(index / float(w))
		var pixel: Color = image.get_pixel(x, y)
		if not _is_close(pixel, ref, tolerance):
			continue

		image.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
		if x > 0:
			stack.append(index - 1)
		if x < w - 1:
			stack.append(index + 1)
		if y > 0:
			stack.append(index - w)
		if y < h - 1:
			stack.append(index + w)


func _is_close(a: Color, b: Color, tolerance: int) -> bool:
	var t: float = float(tolerance) / 255.0
	return absf(a.r - b.r) <= t and absf(a.g - b.g) <= t and absf(a.b - b.b) <= t
