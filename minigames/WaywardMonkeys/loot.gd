extends RefCounted
## Helping itself. What there is to take, taking it, losing it again, and the heap of it all
## under the tree. How each thing is carried is in assets_3d/animals/carry.json, and what lies
## about where is in loot.json. Metres and seconds.
const REACH:=.66         # from the middle of the monkey
const HOLD:=.35          # holding the button this long puts the last thing down
const HOME:=1.9          # near enough to the tree to unload
const EACH:=.22          # between one thing and the next
const Creature=preload("res://runtime/animals/creature.gd")
const World=preload("res://runtime/world.gd")
var m
var g
var rules:={}
var order:=[]            # where it is carrying things, in the order it took them
var near:={}             # the best thing in reach just now
var look:=0.
var pressed:=-1.
var unload:=0.
var nest:=Vector2.ZERO
var hoard:=[]            # what is at home
var emptied:={}          # fixture id -> [how many it has had, when]
var tag:=Label3D.new()   # what you would get
var tally:=Label.new()
var shown:=0.
var count:={"taken":0,"dropped":0,"home":0,"lost":0,"snatched":0}

static func read()->Dictionary:
	var d=JSON.parse_string(FileAccess.get_file_as_string("res://loot.json"))
	if d is Dictionary:return d
	push_error("loot.json cannot be read")
	return {}

func setup(monkey):
	m=monkey
	g=m.g
	rules=read()
	nest=Vector2(g.level.start[0],g.level.start[1])
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test=true
	tag.fixed_size=true
	tag.pixel_size=.00075
	tag.font_size=34
	tag.outline_size=10
	tag.modulate=Color("fff4d6")
	tag.outline_modulate=Color("24352b")
	tag.hide()
	g.add_child(tag)
	tally.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	tally.offset_left=26
	tally.offset_top=20
	tally.add_theme_font_size_override("font_size",24)
	tally.add_theme_color_override("font_color",Color("fff4d6"))
	tally.add_theme_color_override("font_outline_color",Color("24352b"))
	tally.add_theme_constant_override("outline_size",9)
	tally.modulate.a=0.
	g.screen.add_child(tally)

static func title(what:Dictionary)->String:
	return World.Cat.entries.get(what.asset,{}).get("title",str(what.asset).capitalize())

# --- What it has ------------------------------------------------------------

func has()->bool:return not order.is_empty()
func holding()->Array:return order.map(func(s):return m.body.loads[s].what)
# The worst of it, 0 to 1: how much anybody would mind.
func guilt()->float:
	var most:=0.
	for w in holding():if not w.get("stash",false):most=maxf(most,Creature.minded(w.asset))
	return most
func burden()->float:
	var slow:=1.
	if m.body.loads.has("arm"):slow*=.84
	if m.body.loads.has("mouth") and m.body.loads.mouth.way.big>.4:slow*=.95
	return slow

# --- What is in reach -------------------------------------------------------

func clear(at:Vector3)->bool:
	var h:Vector3=m.heart()
	var hit:Dictionary=m.tricks.place_ray(h,at.move_toward(h,.05))
	return hit.is_empty()

func fits(what:Dictionary)->bool:return not Creature.way(what).is_empty()

func seek()->Dictionary:
	var h:Vector3=m.heart()
	var best:={}
	var most:=INF
	for id in g.solid.made:
		var o=g.world.objects.get(id)
		if o==null or not is_instance_valid(o.node):continue
		var model:String=o.f.get("model","")
		if o.prop:
			var at:Vector3=o.node.global_transform*o.node.mesh.get_aabb().get_center()
			var far:=at.distance_to(h)
			if far>REACH or far>=most:continue
			var what:={"asset":model,"variant":o.f.get("variant",""),"state":o.f.get("state","")}
			if not fits(what) or not clear(at):continue
			most=far
			best={"what":what,"at":at,"from":o.node.global_transform,"kind":"prop","o":o}
		else:
			var goods:=display(o)
			if goods.is_empty():continue
			var box:AABB=o.node.mesh.get_aabb().grow(.02)
			var mine:Vector3=o.node.global_transform.affine_inverse()*h
			var q:=mine.clamp(box.position,box.end)
			q.y=clampf(mine.y,box.position.y+box.size.y*.35,box.end.y)
			var at:Vector3=o.node.global_transform*q
			var far:=at.distance_to(h)+.18
			if far>REACH or far>=most or not clear(at):continue
			var n:int=emptied.get(o.f.id,[0,0.])[0]
			var row:Array=goods[(n+absi(hash(o.f.id)))%goods.size()]
			var what:={"asset":row[0],"variant":row[1] if row.size()>1 else "","state":""}
			if not fits(what):continue
			most=far
			best={"what":what,"at":at,"from":Transform3D(Basis(),at),"kind":"display","o":o}
	for p in g.local_cast():
		if not m.people.there(p) or p.here.distance_to(m.here)>1.1:continue
		for row in on(p):
			var far:float=row.at.distance_to(h)*(.6 if m.people.who==p else 1.)
			if far>REACH or far>=most:continue
			most=far
			best=row
	return best

# What a fixture has out for the taking.
func display(o)->Array:
	var list:Array=rules.get("displays",{}).get(o.f.model,[])
	if list.is_empty() and g.shop.sells(o):list=g.shop.goods(o)
	var e:Array=emptied.get(o.f.id,[0,-INF])
	return [] if e[0]>=int(rules.get("out",5)) and g.behaviour.elapsed-e[1]<float(rules.get("refill",90)) else list

# What somebody has on, or in their hand, that would come away.
func on(p)->Array:
	var out:=[]
	if p.held and not p.job and not p.action:
		var what:={"asset":p.held.asset,"variant":p.held.get("variant",""),"state":p.held.get("state","")}
		var hand:Vector3=p.body.rig.global_transform*p.body.rig.get_bone_global_pose(p.body.rig.find_bone("hand_R")).origin
		if fits(what):out.append({"what":what,"at":hand,"from":Transform3D(Basis(),hand),"kind":"hand","who":p})
	if p.preview or not p.outfit:return out
	var top:Vector3=m.people.head(p)
	for part in ["outer","extras"]:
		for slot in p.outfit.get(part,{}):
			var item=p.outfit[part][slot]
			var id:String=item[0].id if item is Array and item and item[0] is Dictionary else item.get("id","") if item is Dictionary else str(item)
			var gives:Array=rules.get("worn",{}).get(id,[])
			if gives.is_empty():continue
			var at:Vector3=top+Vector3.UP*({"head":.16,"face":.06}.get(slot,-.12))
			out.append({"what":{"asset":gives[0],"variant":gives[1] if gives.size()>1 else "","state":"","part":part,"slot":slot,"item":item,"of":p},"at":at,"from":Transform3D(p.global_basis,at),"kind":"worn","who":p})
	return out

# --- Taking it --------------------------------------------------------------

func press():
	pressed=0.
	if m.scare.butter>0. or m.scare.helpless():return
	near=seek()
	if near:
		take(near)
		pressed=-1.

func release():pressed=-1.

func take(t:Dictionary)->bool:
	var what:Dictionary=t.what
	var slot:String=Creature.way(what).slot
	if m.body.loads.has(slot):put_down(slot)
	var owner_=t.get("who")
	match t.kind:
		"prop":
			what.home=t.o.node.global_position
			what.turn=t.o.f.get("rotation",0.)
			what.stash=t.o.f.id in hoard
			owner_=t.o.f.get("belongs")
			hoard.erase(t.o.f.id)
			g.world.remove_prop(t.o)
			g.solid.forget(t.o.f.id)
		"display":
			var e:Array=emptied.get(t.o.f.id,[0,0.])
			emptied[t.o.f.id]=[(e[0] if g.behaviour.elapsed-e[1]<float(rules.get("refill",90)) else 0)+1,g.behaviour.elapsed]
			what.shop=t.o.f.id
		"hand":
			owner_.remove_held()
			if owner_.mind:
				if owner_.mind.get("meal","")==what.asset:owner_.mind.meal=""
				if owner_.mind.get("drink","")==what.asset:owner_.mind.drink=""
		"worn":undress(owner_,what)
	m.body.carry(what,t.from)
	if slot=="eyes":m.body.loosely(slot)
	order.append(slot)
	m.idle=""
	count.taken+=1
	if t.kind in ["hand","worn"]:count.snatched+=1
	near={}
	if g.menu:g.menu.tell("home","Take it home to the tree · hold F to put it down",5.)
	if g.folk and not what.get("stash",false):g.folk.stolen(what,t.at,owner_,t.kind)
	return true

func undress(p,what:Dictionary):
	var now:Dictionary=p.outfit.duplicate()
	now[what.part]=now[what.part].duplicate()
	now[what.part].erase(what.slot)
	g.outfits.dress(p,now)

func dress(what:Dictionary):
	var p=what.of
	if not is_instance_valid(p) or not p.outfit:return
	var now:Dictionary=p.outfit.duplicate()
	now[what.part]=now.get(what.part,{}).duplicate()
	now[what.part][what.slot]=what.item
	g.outfits.dress(p,now)

# --- Losing it --------------------------------------------------------------

func let_go(slot:String)->Dictionary:
	order.erase(slot)
	return m.body.let_go(slot)

func put_down(slot:String,way:=Vector3.ZERO):
	var what:=let_go(slot)
	if what.is_empty():return
	count.dropped+=1
	if way==Vector3.ZERO:way=Vector3(sin(m.rotation.y),0,cos(m.rotation.y))*.35
	var at:Vector3=g.world.ground(g.world.routes.safe(m.here+Vector2(way.x,way.z)))
	g.animals.toss(g.animals.picture(what.asset,what.get("variant",""),what.get("state","")),m.heart(),at,.4,func():place(what,at))

func place(what:Dictionary,at:Vector3,turn:=0.):
	if World.Cat.entries.get(what.asset,{}).is_empty():return null
	var state:String=what.get("state","")
	var o=g.world.drop({"asset":what.asset,"variant":what.get("variant",""),"state":state},at)
	if o:
		o.node.rotation.y=deg_to_rad(turn)
		o.f.rotation=turn
	return o

# Everything, in every direction. How many that was.
func scatter_all(way:Vector3)->int:
	var n:=order.size()
	for slot in order.duplicate():put_down(slot,Vector3(way.x,0,way.z).rotated(Vector3.UP,PI+randf_range(-1.2,1.2))*randf_range(.3,.9))
	return n

# Back where it came from, or on to whoever it came off.
func give_back(what:Dictionary):
	count.lost+=1
	if what.has("of"):dress(what)
	elif what.has("home"):place(what,what.home,what.get("turn",0.))

func give_all_back():
	for slot in order.duplicate():give_back(let_go(slot))

# --- Every step -------------------------------------------------------------

func tick(dt:float):
	if pressed>=0.:
		pressed+=dt
		if pressed>HOLD:
			pressed=-1.
			if order:put_down(order[-1])
	look-=dt
	if look<=0.:
		look=.08
		near=seek() if m.scare.butter<=0. and not m.scare.helpless() else {}
		tag.visible=not near.is_empty()
	if near:
		tag.text=title(near.what)
		if g.menu:g.menu.tell("take","F to take it",4.,3 if count.taken==0 else 1)
		tag.global_position=near.at+Vector3.UP*.14
	shown-=dt
	tally.modulate.a=move_toward(tally.modulate.a,1. if shown>0. else 0.,dt*2.)
	if order and m.here.distance_to(nest)<HOME and m.scare.stage=="":
		unload+=dt
		if unload>EACH:
			unload=0.
			for slot in order:
				if m.body.loads[slot].what.get("stash",false):continue
				stash(slot)
				break
	else:unload=-.25

# On to the heap.
func stash(slot:String):
	var what:=let_go(slot)
	count.home+=1
	var n:int=count.home
	var a:float=n*2.4
	var at:Vector3=g.world.ground(nest+Vector2(cos(a),sin(a))*(.35+.11*sqrt(n)))
	g.animals.toss(g.animals.picture(what.asset,what.get("variant",""),what.get("state","")),m.heart(),at,.5,func():
		var o=place(what,at,randf()*360.)
		if o:hoard.append(o.f.id))
	var words:Dictionary=rules.get("praise",{})
	var line:String=words.get(what.asset,words.get("any",[""]).pick_random() if words.get("any",[]) else "")
	tally.text="In the nest: %d\n%s. %s"%[n,title(what),line]
	shown=5.

# --- What people leave lying about ------------------------------------------

# Puts things on tables, desks and sunbeds, the sort of thing somebody would. Nothing is saved.
func strew():
	var hers:=RandomNumberGenerator.new()
	hers.seed=hash(g.map_id)
	for o in g.world.objects.values():
		if o.prop or not is_instance_valid(o.node):continue
		for row in rules.get("strew",[]):
			if o.f.get("model","") not in row.on or hers.randf()>float(row.get("odds",.5)):continue
			var tri:TriangleMesh=o.node.mesh.generate_triangle_mesh()
			var box:AABB=o.node.mesh.get_aabb()
			for n in int(row.get("most",1)):
				var pick:Array=row.things[hers.randi()%row.things.size()].split("|")
				if not World.Cat.entries.has(pick[0]):continue
				for go in 8:
					var q:=Vector3(lerpf(box.position.x,box.end.x,hers.randf_range(.12,.88)),box.end.y+.2,lerpf(box.position.z,box.end.z,hers.randf_range(.12,.88)))
					var hit:Dictionary=tri.intersect_ray(q,Vector3.DOWN)
					if hit.is_empty() or hit.normal.y<.93 or hit.position.y<.28 or hit.position.y>1.15:continue
					# Not on top of the salt.
					if [Vector3(.05,0,0),Vector3(-.05,0,0),Vector3(0,0,.05),Vector3(0,0,-.05)].any(func(by):
						var h:Dictionary=tri.intersect_ray(q+by,Vector3.DOWN)
						return h.is_empty() or absf(h.position.y-hit.position.y)>.02):continue
					place({"asset":pick[0],"variant":pick[1] if pick.size()>1 else World.Cat.entries[pick[0]].variants.keys()[hers.randi()%World.Cat.entries[pick[0]].variants.size()],"state":""},o.node.global_transform*hit.position,hers.randf()*360.)
					break
			break
