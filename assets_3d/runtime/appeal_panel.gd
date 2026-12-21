extends Control
var grid=preload("res://runtime/appeal.gd").new()
var g
var ui
var legend
var report
var who
var timer=0.
var personal=false
var markers=true
var smooth=false
var through=true
var opacity=.68
var rebuild=false

func stop():
	hide()
	if is_instance_valid(grid.plane):grid.plane.hide()

func toggle(text,on,cb):
	var box=CheckButton.new()
	box.text=text
	box.focus_mode=Control.FOCUS_NONE
	box.button_pressed=on
	box.toggled.connect(cb)
	ui.list.add_child(box)

func slider(title,value,lo,hi,step,cb):
	var row=ui.row()
	var label=ui.label(title,Color.WHITE,row)
	var bar=HSlider.new()
	bar.custom_minimum_size.x=140
	bar.min_value=lo
	bar.max_value=hi
	bar.step=step
	bar.value=value
	bar.focus_mode=Control.FOCUS_NONE
	row.add_child(bar)
	var n=Label.new()
	n.custom_minimum_size.x=42
	n.text=str(value)
	row.add_child(n)
	bar.value_changed.connect(func(v):n.text=str(v);cb.call(v))

func open(hud):
	ui=hud
	g=ui.g
	ui.title.text="Appeal overlays"
	if not is_instance_valid(grid.plane) and not grid.init(g):
		ui.label("This map has no usable ground grid.")
		return
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	show()
	grid.plane.show()
	timer=0.
	var names={}
	for i in grid.LAYERS.size():names[i]=grid.LAYERS[i]
	ui.picker(names,grid.layer,func(i):grid.layer=i;timer=0.)
	var strip=TextureRect.new()
	var gradient=GradientTexture1D.new()
	gradient.gradient=grid.ramp
	strip.texture=gradient
	strip.custom_minimum_size.y=9
	strip.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	ui.list.add_child(strip)
	legend=ui.label("",ui.CREAM)
	ui.weather_control()
	var row=ui.row()
	for pair in [["Dawn",6],["Noon",12],["Dusk",18],["Night",22]]:ui.button(pair[0],g.seek.bind(pair[1]*60),row)
	row=ui.row()
	for rate in [0,1,2,4,8]:ui.button("Pause" if not rate else str(rate)+"×",ui.set_rate.bind(rate),row)
	toggle("Use selected personality",personal,func(v):personal=v;timer=0.)
	who=ui.label("",ui.MINT)
	var inspector=ScrollContainer.new()
	inspector.custom_minimum_size.y=145
	inspector.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	ui.list.add_child(inspector)
	report=ui.label("",ui.CREAM,inspector)
	slider("Opacity",opacity,0.,1.,.01,func(v):opacity=v;style())
	toggle("Show through scenery",through,func(v):through=v;style())
	toggle("Highlight mess",markers,func(v):markers=v)
	toggle("Staff areas in red",grid.staff,func(v):grid.staff=v;timer=0.)
	toggle("Smooth colours",smooth,func(v):smooth=v;style())
	style()
	ui.label("INFLUENCE   /   SESSION ONLY",ui.MINT)
	for i in 4:
		ui.label(["Minor mess","Mess","Major mess","Decor & activities"][i],ui.CREAM)
		slider("Radius (m)",grid.radius[i],1.,9.,.5,func(v):grid.radius[i]=v;invalidate(i))
		slider("Multiplier" if i==3 else "Strength",grid.strength[i],0.,3. if i==3 else 40.,.1 if i==3 else 1.,func(v):grid.strength[i]=v;invalidate(i))
	ui.button("Back to sandbox",ui.show_page.bind("tools"))

func invalidate(i):
	if i==3:rebuild=true
	grid.revision=-1
	timer=.2

func style():
	grid.mat.albedo_color=Color(1,1,1,opacity)
	grid.mat.no_depth_test=through
	grid.mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR if smooth else BaseMaterial3D.TEXTURE_FILTER_NEAREST

func _process(dt):
	if not visible or not is_instance_valid(grid.plane):return
	var person=(g.chosen if g.chosen else g.player) if personal else null
	timer-=dt
	if timer<=0.:
		if rebuild:grid.build();rebuild=false
		grid.update(person)
		legend.text={6:"Empty           4 nearby             10+",8:"Red intensity   ·   staff restriction",4:"Severe mess                 Clean at zero"}.get(grid.layer,"−60   Avoid           0 Neutral          +60 Draw")
		timer=.5
		who.text=("%s   ·   "%g.clock_text())+(person.identity.name if person else "General appeal")
	queue_redraw()
	var mouse=get_viewport().get_mouse_position()
	if ui.panel.get_global_rect().has_point(mouse):return
	var origin=g.cam.project_ray_origin(mouse)
	var dir=g.cam.project_ray_normal(mouse)
	if dir.y>=-.001:return
	var y=0.
	var q=Vector2.ZERO
	for j in 3:
		var pos=origin+dir*((y-origin.y)/dir.y)
		q=Vector2(pos.x,pos.z)
		y=g.world.ground(q).y+.055
	report.text=grid.describe(grid.index(q))

func _draw():
	if not markers or not is_instance_valid(grid.plane):return
	for pair in grid.marks:
		var at=g.world.ground(pair[0])+Vector3.UP*.09
		if not g.cam.is_position_in_frustum(at):continue
		var pixel=g.cam.unproject_position(at)
		draw_circle(pixel,5+pair[1],Color("23152e"))
		draw_circle(pixel,3+pair[1],[Color("ffdb45"),Color("ff8c35"),Color("ff3861")][pair[1]])
