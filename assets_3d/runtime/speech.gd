extends Control
## Short, screen-sized dialogue anchored to the speaker's animated head.
## A line replaces that speaker's previous line. Pausing freezes its timer.
const GOLD=Color("ffcf59")
const INK=Color("142639")
const SIZE=19
var lines={}
var sleepers=[]
var snore=0.
const Art=preload("res://brochure/art.gd")
var camera
var panel=StyleBoxFlat.new()

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel.bg_color=INK
	panel.set_corner_radius_all(14)
	panel.shadow_size=4
	panel.shadow_offset=Vector2(0,2)
	panel.shadow_color=Color(0,0,0,.28)

func say(actor,text,seconds=2.,icon="",gold=""):
	lines[actor]={"text":text,"left":seconds,"icon":icon,"gold":gold}
	queue_redraw()

func hush(actor):
	if lines.erase(actor):queue_redraw()

func tick(cam,dt):
	if sleepers:
		sleepers=sleepers.filter(func(p):return is_instance_valid(p) and p.asleep and p.is_visible_in_tree())
		snore+=dt
		camera=cam
		queue_redraw()
	if not lines:return
	camera=cam
	for actor in lines.keys():
		var line=lines[actor]
		line.left-=dt
		if line.left<=0 or not is_instance_valid(actor) or not actor.is_visible_in_tree():
			lines.erase(actor)
	queue_redraw()

# Draw a small keyring without requiring an emoji font.
func keys(at):
	for angle in [.37,-.35]:
		var axis=Vector2.DOWN.rotated(angle)
		var side=axis.orthogonal()
		draw_line(at+axis*4,at+axis*16,GOLD,3.,true)
		for tooth in [11,15]:
			var point=at+axis*tooth
			draw_line(point,point+side*4,GOLD,2.4,true)
	draw_arc(at,5,0,TAU,28,GOLD,2.7,true)

# Three letters drifting up from anybody who has nodded off.
func zeds(p):
	var rig=p.body.rig
	var head=rig.to_global(rig.get_bone_global_pose(rig.find_bone("head")).origin)+Vector3.UP*.2
	if camera.is_position_behind(head):return
	var tip=camera.unproject_position(head)
	if not Rect2(Vector2.ZERO,size).has_point(tip):return
	var letters=Art.font("title")
	for i in 3:
		var t=fposmod(snore*.33+i/3.+hash(p.identity.name)%10*.1,1.)
		var points=int(13+t*15)
		var at=tip+Vector2(6+t*26+sin(t*9.)*4.,-6-t*50)
		var see=minf(1.,minf(t*5.,(1.-t)*3.))
		draw_string_outline(letters,at,"Z",HORIZONTAL_ALIGNMENT_LEFT,-1,points,8,Color(INK,see))
		draw_string(letters,at,"Z",HORIZONTAL_ALIGNMENT_LEFT,-1,points,Color(Color("b9e4ff"),see))

func _draw():
	if not camera:return
	for p in sleepers:
		if is_instance_valid(p) and p.asleep:zeds(p)
	var font=get_theme_default_font()
	for actor in lines:
		if not is_instance_valid(actor):continue
		var rig=actor.body.rig
		var head=rig.to_global(rig.get_bone_global_pose(rig.find_bone("head")).origin)+Vector3.UP*.28
		if camera.is_position_behind(head):continue
		var tip=camera.unproject_position(head).round()
		if not Rect2(Vector2.ZERO,size).has_point(tip):continue
		var line=lines[actor]
		var icon_width=30 if line.icon=="keys" else 0
		var text_width=font.get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE).x
		var extra=0. if not line.gold else 6.+font.get_string_size(line.gold,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE).x
		var w=ceilf(text_width+icon_width+extra)+32.
		var x=roundf(clampf(tip.x-w*.5,6.,maxf(6.,size.x-w-6.)))
		var y=tip.y-56 if tip.y>=62 else tip.y+12
		var tail=Vector2(clampf(tip.x,x+22,x+w-22),y+42 if y<tip.y else y+2)
		draw_style_box(panel,Rect2(x,y,w,44))
		draw_colored_polygon(PackedVector2Array([tail-Vector2(9,0),tip,tail+Vector2(9,0)]),INK)
		if icon_width:keys(Vector2(x+26,y+16))
		var at=Vector2(x+16+icon_width,y+29)
		draw_string(font,at,line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE,Color.WHITE)
		if line.gold:draw_string(font,at+Vector2(text_width+6,0),line.gold,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE,GOLD)
