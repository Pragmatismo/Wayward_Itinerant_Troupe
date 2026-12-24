extends RefCounted
## Rounded paper, shared by the windows and the small parts drawn inside them.
const INK=Color("23305c")

static func box(fill:Color,radius:=8,pad:=0,edge:=0,edge_colour:=INK,shadow:=0)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.set_border_width_all(edge)
	s.border_color=edge_colour
	s.shadow_size=shadow
	s.shadow_offset=Vector2(0,shadow*.4)
	s.shadow_color=Color(0,0,0,.28)
	s.anti_aliasing_size=1.
	return s
