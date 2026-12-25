extends Control
## What people are saying, floating over them. Two styles: one shared groupchat for
## the whole conversation, or a bubble each. Faint until you pick a conversation or
## somebody in it, so the hotel stays easy to see and to click on.
const Art=preload("res://brochure/art.gd")
const Paper=preload("res://runtime/guests/paper.gd")
const INK=Color("23305c")
const PAGE=Color("fffaf0")
const SOFT=Color("8a8fa8")
var g
var looks:={}      # chat -> how it is drawn just now
var picked=null
var pressed:=Vector2.INF
var hovering=null
var box_style:StyleBoxFlat

func setup(game):
	g=game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	Art.base=g.base
	box_style=Paper.box(PAGE,13,0,0,INK,5)

# Somebody in it is selected, followed, being played or has their card open.
func lit(c)->bool:
	if c==picked:return true
	return c.people.any(func(p):return p==g.chosen or p==g.watching or p==g.player)

func select(c):
	picked=c
	if c:c.dismissed=false

func tick(dt:float):
	if not g.ui:return
	var v:Dictionary=g.talk.settings.values
	var speed:=minf(1.,dt*9.)
	if picked and picked not in g.talk.chats and not looks.has(picked):picked=null
	for c in g.talk.chats:
		if not looks.has(c) and c.rows:looks[c]={"seen":0.,"at":Vector2.INF,"size":Vector2.ZERO,"rows":[],"tails":{},"told":0,"done":0.,"was_lit":false}
	hovering=null
	var mouse:=get_viewport().get_mouse_position()
	var busy:bool=get_viewport().gui_get_hovered_control()!=null
	for c in looks.keys():
		var look:Dictionary=looks[c]
		var ended:bool=c not in g.talk.chats
		if ended:look.done+=dt
		var on:=lit(c)
		# Choosing one of the people brings back a conversation that was waved away.
		if on and not look.was_lit:c.dismissed=false
		look.was_lit=on
		look.over=not busy and not c.dismissed and look.has("rects") and look.rects.any(func(r):return r.has_point(mouse))
		if look.over:hovering=c
		var fresh:float=c.clock-c.rows[-1].at if c.rows else 0.
		var want:float=v.lit if on else maxf(v.quiet,.85) if look.over else v.quiet
		if c.dismissed or ended and look.done>v.show or not v.on:want=0.
		elif not ended and fresh>v.linger:want*=.0 if not on else .55
		look.seen=lerpf(look.seen,want,speed*(1. if want>look.seen else .6))
		if ended and look.seen<.02:looks.erase(c)
	queue_redraw()

# --- Clicking ---------------------------------------------------------------

func under(at:Vector2):
	var found=null
	for c in looks:
		if looks[c].seen>.08 and not c.dismissed and looks[c].get("rects",[]).any(func(r):return r.has_point(at)):found=c
	return found

# Left picks a conversation out. Right waves it away, unless that was a drag to look round.
func _unhandled_input(e):
	if not (e is InputEventMouseButton) or not g or g.placing:return
	if e.button_index==MOUSE_BUTTON_RIGHT:
		if e.pressed:pressed=e.position
		elif pressed.distance_to(e.position)<5.:
			var c=under(e.position)
			if c:
				c.dismissed=true
				if picked==c:picked=null
				looks[c].was_lit=lit(c)
				get_viewport().set_input_as_handled()
	elif e.button_index==MOUSE_BUTTON_LEFT and e.pressed and not e.ctrl_pressed:
		var c=under(e.position)
		if c:
			select(null if picked==c else c)
			get_viewport().set_input_as_handled()
		elif picked:picked=null

# --- Laying out -------------------------------------------------------------

func head(p)->Vector3:
	var rig=p.body.rig
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone("head")).origin)+Vector3.UP*.24

# Words and stickers in rows no wider than the page. Returns pieces and a size.
func lay(bits:Array,font:Font,points:int,wide:float,start:=0.)->Dictionary:
	var pic:=points*1.62
	var tall:=points*1.55
	var out:=[]
	var x:=start
	var y:=0.
	var most:=start
	var space:=font.get_string_size(" ",HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	for bit in bits:
		if bit is Dictionary:
			if x+pic>wide and x>start:
				x=start
				y+=tall
			out.append({"s":bit.s,"at":Vector2(x,y)})
			x+=pic+1.
			most=maxf(most,x)
			continue
		var words:PackedStringArray=bit.split(" ")
		for i in words.size():
			if i:x+=space
			if not words[i]:continue
			var w:=font.get_string_size(words[i],HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
			if x+w>wide and x>start:
				x=start
				y+=tall
			out.append({"t":words[i],"at":Vector2(x,y)})
			x+=w
			most=maxf(most,x)
	return {"parts":out,"size":Vector2(most,y+tall)}

func put(parts:Array,at:Vector2,font:Font,points:int,see:float):
	var pic:=points*1.62
	var tall:=points*1.55
	for q in parts:
		if q.has("s"):draw_texture_rect(Art.sticker(q.s,96),Rect2(at+q.at+Vector2(0,(tall-pic)*.5),Vector2(pic,pic)),false,Color(1,1,1,see))
		else:draw_string(font,at+q.at+Vector2(0,tall*.5+points*.36),q.t,HORIZONTAL_ALIGNMENT_LEFT,-1,points,Color(INK,see))

func room()->Rect2:return Rect2(Vector2(8,64),size-Vector2(16,72))

func _draw():
	if not g or not g.talk:return
	var v:Dictionary=g.talk.settings.values
	var placed:=[]
	# Bright ones are drawn last and get first pick of the space.
	var order:=looks.keys()
	order.sort_custom(func(a,b):return lit(a) and not lit(b) if lit(a)!=lit(b) else a.serial<b.serial)
	var sheets:=[]
	for c in order:
		var look:Dictionary=looks[c]
		look.rects=[]
		if look.seen<.02 or c.rows.is_empty():continue
		var heads:={}
		for p in c.colours:
			if not is_instance_valid(p) or not p.is_visible_in_tree():continue
			var top:=head(p)
			if g.cam.is_position_behind(top):continue
			var tip:Vector2=g.cam.unproject_position(top)
			if Rect2(Vector2(-40,-40),size+Vector2(80,80)).has_point(tip):heads[p]=tip
		if heads.is_empty():continue
		var far:bool=v.shrink and not lit(c) and not look.over and scale_of(heads.keys()[0])<34.
		if far:sheets.append([dot.bind(c,look,heads),false])
		elif v.style=="group":sheets.append([group.bind(c,look,heads,placed),lit(c)])
		else:sheets.append([each.bind(c,look,heads,placed),lit(c)])
		sheets[-1][0]=sheets[-1][0].call()
	sheets.reverse()
	for s in sheets:
		if s[0] is Callable:s[0].call()

# How many pixels a metre takes up where somebody is standing.
func scale_of(p)->float:
	var a:Vector2=g.cam.unproject_position(p.global_position)
	return a.distance_to(g.cam.unproject_position(p.global_position+Vector3.UP))

# Moves a box up, down or along until it is clear of the ones already placed.
func find_room(want:Rect2,placed:Array)->Rect2:
	var area:=room()
	want.position=want.position.clamp(area.position,(area.end-want.size).max(area.position))
	for i in 9:
		var hit:Rect2
		for r in placed:
			if r.intersects(want):hit=r
		if not hit:return want
		var up:=hit.position.y-want.size.y-6.
		if up>=area.position.y:want.position.y=up
		elif hit.end.x+6.+want.size.x<=area.end.x:want.position.x=hit.end.x+6.
		elif hit.position.x-6.-want.size.x>=area.position.x:want.position.x=hit.position.x-6.-want.size.x
		else:break
	return want

# --- Groupchat --------------------------------------------------------------

func group(c,look:Dictionary,heads:Dictionary,placed:Array):
	var v:Dictionary=g.talk.settings.values
	var font:=Art.font("body")
	var points:=int(roundf(15.*v.size))
	var name_points:=maxi(9,points-1)
	var pad:Vector2=Vector2(12,8)*v.size
	var rows:Array=c.rows.slice(-int(v.lines))
	var names:=0.
	for p in c.colours:
		if c.recs.has(p):names=maxf(names,font.get_string_size(c.recs[p].first,HORIZONTAL_ALIGNMENT_LEFT,-1,name_points).x)
	names+=9.*v.size
	var y:=0.
	var wide:=0.
	var laid:=[]
	var before:=-1
	for row in rows:
		var l:=lay(row.bits,font,points,names+270.*v.size,names)
		laid.append({"row":row,"lay":l,"y":y,"named":row.turn!=before})
		before=row.turn
		y+=l.size.y
		wide=maxf(wide,l.size.x)
	# Three little dots while the next person makes up their mind.
	var next=c.line_up[0].get("who") if c.line_up else null
	var typing:bool=next!=null and next!=rows[-1].who and c.wait<v.gap+.15 and c.wait>0. and is_instance_valid(next)
	var want:Vector2=Vector2(wide,y)+pad*2.
	look.size=want if look.size==Vector2.ZERO else look.size.lerp(want,.22)
	var mid:=Vector2.ZERO
	var top:=INF
	for p in heads:
		mid+=heads[p]/float(heads.size())
		top=minf(top,heads[p].y)
	var goal:=Vector2(mid.x-look.size.x*.5,top-look.size.y-26.*v.size)
	var spot:=find_room(Rect2(goal,look.size),placed)
	look.at=spot.position if look.at==Vector2.INF or look.at.distance_to(spot.position)>260. else look.at.lerp(spot.position,.18)
	var sheet:=Rect2(look.at.round(),look.size.round())
	placed.append(sheet.grow(3))
	look.rects=[sheet]
	return func():
		var see:float=look.seen
		var last=rows[-1].who
		for p in heads:tail(sheet,heads[p],Color(c.colours[p]),see,p==last)
		box_style.bg_color=Color(PAGE,see)
		box_style.shadow_color=Color(0,0,0,.26*see)
		box_style.set_border_width_all(2 if c==picked else 0)
		box_style.border_color=Color(Color("ffb52e"),see)
		draw_style_box(box_style,sheet)
		var foot:float=sheet.end.y-pad.y-y
		for i in laid.size():
			var l:Dictionary=laid[i]
			var age:float=c.clock-l.row.at
			# The newest line pops in. Older ones fade a little.
			var come:=clampf(age*7.,0.,1.) if i==laid.size()-1 else 1.
			var dim:float=minf(1.,see*1.65)*come*(1. if i>=laid.size()-2 else .62)
			var at:=Vector2(sheet.position.x+pad.x,foot+l.y+(1.-come)*7.)
			if at.y<sheet.position.y-2.:continue
			if l.named and c.recs.has(l.row.who):draw_string(font,at+Vector2(0,points*1.55*.5+name_points*.36),c.recs[l.row.who].first,HORIZONTAL_ALIGNMENT_LEFT,-1,name_points,Color(Color(c.colours[l.row.who]),dim))
			put(l.lay.parts,at,font,points,dim)
			if v.dice and l.row.dice:dice(Vector2(sheet.end.x-4,at.y+points*.75),l.row.dice,see)
		if typing:dots(Vector2(sheet.position.x+20,sheet.end.y+1),Color(c.colours[next]),c.clock,see)
		if v.dice:tally(c,sheet,see)

# A curved stalk from the page to somebody's head. The one talking has the solid one.
func tail(sheet:Rect2,tip:Vector2,colour:Color,see:float,talking:bool):
	var below:=tip.y>sheet.get_center().y
	var root:=Vector2(clampf(tip.x,sheet.position.x+18,sheet.end.x-18),sheet.end.y-3 if below else sheet.position.y+3)
	var way:=tip-root
	if way.length()<4.:return
	var points:=PackedVector2Array()
	var bend:=root+Vector2(0,way.y*.72)
	for i in 11:
		var t:=i/10.
		points.append(root.lerp(bend,t).lerp(bend.lerp(tip,t),t))
	if talking:
		var left:=PackedVector2Array()
		var right:=PackedVector2Array()
		for i in points.size():
			var dir:=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized().orthogonal()
			var w:=lerpf(9.,1.,i/10.)
			left.append(points[i]+dir*w)
			right.append(points[i]-dir*w)
		right.reverse()
		left.append_array(right)
		if not Geometry2D.triangulate_polygon(left).is_empty():draw_colored_polygon(left,Color(PAGE,see))
	else:draw_polyline(points,Color(PAGE,see*.75),2.4,true)
	draw_circle(tip,5.2 if talking else 4.,Color(PAGE,see),true,-1,true)
	draw_circle(tip,3.6 if talking else 2.6,Color(colour,see),true,-1,true)

func dots(at:Vector2,colour:Color,clock:float,see:float):
	box_style.bg_color=Color(PAGE,see)
	box_style.set_border_width_all(0)
	draw_style_box(box_style,Rect2(at-Vector2(6,8),Vector2(36,16)))
	for i in 3:draw_circle(at+Vector2(3+i*9,sin(clock*9.-i*.9)*1.6),2.6,Color(colour,see),true,-1,true)

func dice(at:Vector2,value:int,see:float):
	var font:=Art.font("body")
	var tint:=Color("1b8a50") if value==20 else Color("d1273a") if value==1 else INK
	draw_circle(at,11,Color(tint,see),true,-1,true)
	draw_string(font,at+Vector2(-11,4.4),str(value),HORIZONTAL_ALIGNMENT_CENTER,22,12,Color(1,1,1,see))

# Who has enjoyed how many exchanges. Only shown with the dice.
func tally(c,sheet:Rect2,see:float):
	var font:=Art.font("body")
	var x:=sheet.position.x+10.
	for p in c.colours:
		if not c.recs.has(p):continue
		var t:Dictionary=c.tally[c.recs[p].id]
		var words:="%s %d of %d"%[c.recs[p].first,t.won,t.rounds]
		var w:=font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		draw_style_box(Paper.box(Color(Color(c.colours[p]),see),7),Rect2(x-6,sheet.position.y-17,w+12,16))
		draw_string(font,Vector2(x,sheet.position.y-5),words,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color(1,1,1,see))
		x+=w+18.

# --- A bubble each ----------------------------------------------------------

func each(c,look:Dictionary,heads:Dictionary,placed:Array):
	var v:Dictionary=g.talk.settings.values
	var font:=Art.font("body")
	var points:=int(roundf(16.*v.size))
	var pad:Vector2=Vector2(12,7)*v.size
	var drawn:=[]
	for p in heads:
		var mine:Array=c.rows.filter(func(r):return r.who==p)
		if mine.is_empty():continue
		var row:Dictionary=mine[-1]
		var age:float=c.clock-row.at
		var stay:float=v.show*(2.1 if row==c.rows[-1] else 1.35)
		if row.turn<c.turn-1 or age>maxf(stay,v.linger if row==c.rows[-1] else 0.):continue
		var l:=lay(row.bits,font,points,230.*v.size)
		var s:Vector2=l.size+pad*2.
		var goal:=Rect2(heads[p]-Vector2(s.x*.5,s.y+24.*v.size),s)
		var spot:=find_room(goal,placed)
		var key="at%d"%p.get_instance_id()
		var at:Vector2=look.get(key,spot.position)
		at=spot.position if at.distance_to(spot.position)>200. else at.lerp(spot.position,.25)
		look[key]=at
		var sheet:=Rect2(at.round(),s.round())
		placed.append(sheet.grow(2))
		look.rects.append(sheet)
		drawn.append([p,row,l,sheet,age])
	return func():
		for d in drawn:
			var come:=clampf(d[4]*8.,0.,1.)
			var see:float=look.seen*come*(1. if d[1]==c.rows[-1] else .7)
			tail(d[3],heads[d[0]],Color(c.colours[d[0]]),see,true)
			box_style.bg_color=Color(PAGE,see)
			box_style.shadow_color=Color(0,0,0,.26*see)
			box_style.set_border_width_all(2)
			box_style.border_color=Color(Color(c.colours[d[0]]),see) if not c==picked else Color(Color("ffb52e"),see)
			draw_style_box(box_style,d[3])
			put(d[2].parts,d[3].position+pad,font,points,minf(1.,see*1.65))
			if v.dice and d[1].dice:dice(d[3].position+Vector2(d[3].size.x,4),d[1].dice,see)

# From far away, just the latest sticker, so the page does not cover the hotel.
func dot(c,look:Dictionary,heads:Dictionary):
	var mid:=Vector2.ZERO
	for p in heads:mid+=heads[p]/float(heads.size())
	var id:=""
	for row in c.rows:
		for bit in row.bits:
			if bit is Dictionary:id=bit.s
	var at:=mid-Vector2(0,24)
	look.rects=[Rect2(at-Vector2(16,16),Vector2(32,32))]
	look.at=Vector2.INF
	return func():
		var see:float=look.seen
		draw_colored_polygon(PackedVector2Array([at+Vector2(-6,12),at+Vector2(6,12),at+Vector2(0,21)]),Color(PAGE,see))
		draw_circle(at,16,Color(PAGE,see),true,-1,true)
		if id:draw_texture_rect(Art.sticker(id,96),Rect2(at-Vector2(12,12),Vector2(24,24)),false,Color(1,1,1,minf(1.,see*1.9)))
		else:
			for i in 3:draw_circle(at+Vector2(i*7-7,0),2.4,Color(SOFT,see),true,-1,true)
