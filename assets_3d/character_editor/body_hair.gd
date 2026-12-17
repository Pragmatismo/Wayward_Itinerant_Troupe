extends RefCounted
## Shared seamless coverage texture in rest space. Red holds the first fine
## strands, green fills them in, and blue adds short curls on the torso.
const SIDE=512
static var texture:ImageTexture

static func sheet():
	if not texture:
		var img=make_tile()
		img.generate_mipmaps()
		texture=ImageTexture.create_from_image(img)
	return texture

static func make_tile():
	var rng=RandomNumberGenerator.new()
	rng.seed=19731
	var svg=PackedStringArray()
	svg.append('<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512"><rect width="512" height="512" fill="black"/>')
	# Paint the sparse layer last so turning density up only adds detail.
	for channel in [2,1,0]:
		var curl=channel==2
		var colour=["#ff0000","#00ff00","#0000ff"][channel]
		for i in [605,1080,820][channel]:
			var root=Vector2(rng.randf(),rng.randf())*SIDE
			var sway=.24*sin(root.x*TAU*2/SIDE)+.14*sin(root.y*TAU*3/SIDE)
			var angle=sway+rng.randfn(0.,.65 if curl else .29)
			var direction=Vector2.DOWN.rotated(angle)
			var side=direction.orthogonal()
			var length=rng.randf_range(17.,45.)*(.68 if curl else 1.)
			var bend=rng.randf_range(-.34,.34)*length
			if curl:bend+=signf(bend)*length*.54
			var width=rng.randf_range(.57,1.13)*(1.27 if curl else 1.)
			var mid=root+direction*length*.46+side*bend
			var tip=root+direction*length+side*bend*.44
			var opacity=rng.randf_range(.48,.97)
			var bounds=Rect2(root,Vector2.ZERO).expand(mid).expand(tip).grow(3.)
			# Wrap whole curves across the tile edges, including the corners.
			for x in range(floori(bounds.position.x/SIDE),floori(bounds.end.x/SIDE)+1):
				for y in range(floori(bounds.position.y/SIDE),floori(bounds.end.y/SIDE)+1):
					var offset=Vector2(x,y)*SIDE
					var a=root-offset
					var b=mid-offset
					var c=tip-offset
					var w=side*width
					svg.append('<path fill="%s" opacity="%.2f" d="M%.2f %.2f Q%.2f %.2f %.2f %.2f Q%.2f %.2f %.2f %.2f Z"/>'%[
						colour,opacity,a.x+w.x*.6,a.y+w.y*.6,b.x+w.x,b.y+w.y,c.x,c.y,b.x-w.x,b.y-w.y,a.x-w.x*.6,a.y-w.y*.6])
	svg.append('</svg>')
	var img=Image.new()
	if img.load_svg_from_string("".join(svg))!=OK:push_error("Cannot draw body hair")
	img.convert(Image.FORMAT_RGB8)
	return img
