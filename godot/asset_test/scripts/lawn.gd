extends SceneTree

# One repeatable four-metre swatch for every lawn, including rotated tiles.
static func bake() -> Image:
	const SIZE = 2048
	var noise := FastNoiseLite.new()
	noise.seed = 2468
	noise.frequency = 0.006
	noise.fractal_octaves = 6
	var image := noise.get_seamless_image(SIZE, SIZE, false, false, 0.15)
	image.convert(Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 724
	# Scattered fans of three tapered strokes. Wrap both ends across the swatch.
	for tuft in 12500:
		var x := rng.randi_range(0, SIZE-1)
		var y := rng.randi_range(0, SIZE-1)
		var angle := rng.randf_range(0, TAU)
		var base := image.get_pixel(x,y).r
		for blade in [-1,0,1]:
			var direction := Vector2.from_angle(angle + blade * rng.randf_range(.45,.95))
			var side := direction.orthogonal()
			var length := rng.randi_range(9,32)
			var shade := clampf(base + rng.randf_range(-.26,.27),0,1)
			var ink := Color(shade,shade,shade)
			for i in length:
				var point := Vector2(x,y) + direction*i + side*i*i*.006
				var width := roundi(2.5*(1.0-float(i)/length))
				for j in range(-width,width+1):
					var p := (point + side*j).round()
					image.set_pixel(int(p.x)&2047,int(p.y)&2047,ink)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0,.28,.70,1])
	ramp.colors = PackedColorArray([Color("#305c34"),Color("#507d3b"),Color("#719842"),Color("#adc761")])
	# Apply colour with a lookup table.
	var table := PackedColorArray()
	for i in 256:
		table.append(ramp.sample(i/255.0))
	var pixels := image.get_data()
	for i in range(0,pixels.size(),3):
		var c := table[pixels[i]]
		pixels[i] = c.r8
		pixels[i+1] = c.g8
		pixels[i+2] = c.b8
	image.set_data(SIZE,SIZE,false,Image.FORMAT_RGB8,pixels)
	return image

# Regenerate with godot --headless -s scripts/lawn.gd
func _init():
	var im := bake()
	im.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
	quit(im.save_jpg("res://lawn.jpg",.85))
