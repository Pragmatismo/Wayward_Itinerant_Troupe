extends HSlider
## Single editable handle. The two fills are always visible, even in a scoped edit.
const Colours=preload("res://clamp_slider.gd")
var female=0.
var male=0.
var scope=""

func _init():
	custom_minimum_size.y=26
	size_flags_vertical=SIZE_SHRINK_CENTER
	step=1
	for part in ["slider","grabber_area","grabber_area_highlight"]:
		add_theme_stylebox_override(part,StyleBoxEmpty.new())
	# Keep native drag, focus and keyboard behaviour with a 12 px handle.
	var blank=ImageTexture.create_from_image(Image.create(12,22,false,Image.FORMAT_RGBA8))
	for part in ["grabber","grabber_highlight","grabber_disabled"]:
		add_theme_icon_override(part,blank)

func configure(f,m,mode,label):
	female=f
	male=m
	scope=mode
	var mixed=scope=="" and f!=m
	set_value_no_signal(f if scope=="mara" else (m if scope=="leo" else roundf((f+m)*.5)))
	label.text="F %d  /  M %d"%[f,m] if mixed else "%d%%"%value
	queue_redraw()

func _draw():
	var width=size.x-12
	var y=floorf(size.y*.5)
	draw_rect(Rect2(6,y-5,width,10),Color("425965"))
	draw_rect(Rect2(6,y-5,width*maxf(female,male)/100.,10),Colours.PINK if female>male else Colours.BLUE)
	draw_rect(Rect2(6,y-5,width*minf(female,male)/100.,10),Colours.TEAL)
	var x=roundf(6+width*ratio)
	var ink={"":Colours.TEAL,"mara":Colours.PINK,"leo":Colours.BLUE}[scope]
	draw_rect(Rect2(x-6,y-11,12,22),Color("13232c"))
	draw_rect(Rect2(x-4,y-9,8,18),Color.WHITE if get_viewport().gui_get_hovered_control()==self else ink)
