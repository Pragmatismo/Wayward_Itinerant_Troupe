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
var nest_y:=0.           # and how high up that is
var hoard:=[]            # what is at home
var whose:={}            # and what each of them was
var laid:=[]             # left lying about by strew()
var nailed:=[]           # and which of those are fixed to something
var emptied:={}          # fixture id -> [how many it has had, when]
var tag:=Label3D.new()   # what you would get
var tally:=Label.new()
var shown:=0.
var wobble:=0.           # how near something balanced is to coming down
var count:={"topples":0,"taken":0,"dropped":0,"home":0,"lost":0,"snatched":0}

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
	nest_y=g.home().y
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
	tally.offset_top=20 if not g.stage else 300
	tally.add_theme_font_size_override("font_size",24)
	tally.add_theme_color_override("font_color",Color("fff4d6"))
	tally.add_theme_color_override("font_outline_color",Color("24352b"))
	tally.add_theme_constant_override("outline_size",9)
	tally.modulate.a=0.
	g.screen.add_child(tally)

static func title(what:Dictionary)->String:
	return World.Cat.entries.get(what.asset,{}).get("title",str(what.asset).capitalize())

# --- What it has ------------------------------------------------------------

func at_nest()->bool:return m.here.distance_to(nest)<HOME and absf(m.position.y-nest_y)<1.4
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

# It knows what it came for. That is a little nearer than anything else.
func eager(what:Dictionary)->float:return .34 if g.stage and not what.get("stash",false) and g.stage.after(what) else 0.

static func offered(row:Array)->Dictionary:return {"asset":row[0],"variant":row[1] if row.size()>1 else "","state":""}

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
			if far>REACH:continue
			# Nailed up. That takes both hands, and something to sit on while you do it.
			if o.f.id in nailed and not (m.standing or m.mount()!=null):continue
			var what:Dictionary=g.animals.thing(o)
			far-=eager(what)
			if far>=most or not fits(what) or not clear(at):continue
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
			if far>REACH or not clear(at):continue
			var n:int=emptied.get(o.f.id,[0,0.])[0]
			var row:Array=goods[(n+absi(hash(o.f.id)))%goods.size()]
			# Out of everything there is, the one it was sent for.
			if g.stage:for r in goods:if eager(offered(r))>0.:row=r
			var what:=offered(row)
			far-=eager(what)
			if far>=most or not fits(what):continue
			most=far
			best={"what":what,"at":at,"from":Transform3D(Basis(),at),"kind":"display","o":o}
	# Drinks that have come round on a tray.
	for f in g.afloat.floats:
		if f.at.distance_to(m.here)>1.6:continue
		var goods:=display(f.o)
		if goods.is_empty() or not fits(offered(goods[0])):continue
		var at:Vector3=f.o.node.global_position+Vector3.UP*.2
		var far:=at.distance_to(h)
		if far>REACH or far>=most:continue
		most=far
		best={"what":offered(goods[int(emptied.get(f.o.f.id,[0,0.])[0])%goods.size()]),"at":at,"from":Transform3D(Basis(),at),"kind":"display","o":f.o}
	for p in g.local_cast():
		if not m.people.there(p) and not m.people.bathing(p) or p.here.distance_to(m.here)>1.1:continue
		for row in on(p):
			var far:float=row.at.distance_to(h)*(.6 if m.people.who==p else 1.)
			if far>REACH:continue
			far-=eager(row.what)
			if far>=most:continue
			most=far
			best=row
	return best

# What a fixture has out for the taking.
func display(o)->Array:
	var all:Dictionary=rules.get("displays",{})
	var list:Array=all.get(o.f.model,all.get(o.f.model+"|"+o.f.get("variant","").get_slice(" · ",0),[]))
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
	out.append_array(g.animals.hats.wearing(p))
	return out

# --- Taking it --------------------------------------------------------------

func press():
	pressed=0.
	if m.scare.butter>0. or m.scare.helpless():return
	near=seek()
	if near:
		take(near)
		pressed=-1.
	elif g.bells and g.bells.pull(m.heart()) or g.taps and g.taps.turn(m.heart()):pressed=-1.
	else:
		var shut:Dictionary=g.animals.cages.near(m.heart(),REACH)
		if shut:
			g.animals.cages.open(shut,m)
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
			what.laid=t.o.f.id in laid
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
		"worn":g.animals.hats.undress(owner_,what)
	m.body.carry(what,t.from)
	if slot=="eyes":m.body.loosely(slot)
	order.append(slot)
	m.idle=""
	count.taken+=1
	if t.kind in ["hand","worn"]:count.snatched+=1
	near={}
	if g.menu:g.menu.tell("home","Take it home to %s · hold F to put it down"%g.level.get("home","the tree"),5.)
	if is_instance_valid(owner_):what.owner=owner_
	if g.folk and not what.get("stash",false):g.folk.stolen(what,t.at,owner_,t.kind)
	return true

# --- Something that has to be kept level -----------------------------------------------

# A cake. steady in carry.json is how many seconds of running it will stand for.
func balance(dt:float):
	var slot:=""
	var long:=0.
	for s in order:
		long=float(Creature.book().things.get(m.body.loads[s].what.asset,{}).get("steady",0.))
		if long>0.:
			slot=s
			break
	if not slot:
		wobble=0.
		return
	if g.menu:g.menu.tell("steady","Walk with that. Running is what drops it",4.5,2)
	var quick:float=m.pace
	if m.scare.stage in ["tumble","thrown","bolt","fright"] or m.tricks.doing in ["swing","slide","dive","vine"]:wobble+=dt*2.
	elif not m.standing:wobble+=dt*.35
	elif quick>2.4:wobble+=dt*clampf(quick/m.RUN,.5,1.2)/long
	else:wobble=maxf(0.,wobble-dt*(.55 if quick>.4 else .9))
	if m.landed==0. and m.hard>3.:wobble+=.25
	var how:=smoothstep(0.,1.,clampf(wobble,0.,1.))
	var t:float=g.behaviour.elapsed
	m.body.loads[slot].tip=Basis(Vector3.RIGHT,sin(t*7.3)*how*.44)*Basis(Vector3.BACK,cos(t*5.9)*how*.50)
	if wobble<1.:return
	wobble=0.
	count.topples+=1
	m.body.loads[slot].erase("tip")
	if g.menu:g.menu.tell("toppled","The right way up, by some miracle",3.5,3)
	put_down(slot,Vector3(m.velocity.x,0,m.velocity.z).limit_length(1.)*.6 if quick>.5 else Vector3.ZERO)

# --- Losing it --------------------------------------------------------------

func let_go(slot:String)->Dictionary:
	order.erase(slot)
	return m.body.let_go(slot)

func put_down(slot:String,way:=Vector3.ZERO):
	var what:=let_go(slot)
	if what.is_empty():return
	count.dropped+=1
	if way==Vector3.ZERO:way=Vector3(sin(m.rotation.y),0,cos(m.rotation.y))*.35
	var at:=rest_at(way)
	g.animals.toss(g.animals.likeness(what),m.heart(),at,.4,func():place(what,at))

# The floor, or the roof or the balcony if that is what it is standing on.
func rest_at(way:Vector3)->Vector3:
	var q:Vector3=m.position+Vector3(way.x,0,way.z)
	if m.position.y-g.world.ground(m.here).y>2.4:
		for p in [q,m.position]:
			var hit:Dictionary=m.tricks.ray(p+Vector3.UP*.4,p+Vector3.DOWN*.9)
			if hit and hit.normal.y>.8:return hit.position+Vector3.UP*.01
	# In it goes. It will be along in a minute.
	var wet=g.afloat.surface(Vector2(q.x,q.z))
	if wet!=null and m.position.y<wet+2.4:return Vector3(q.x,wet,q.z)
	return g.world.ground(g.world.routes.safe(Vector2(q.x,q.z)))

func place(what:Dictionary,at:Vector3,turn:=0.,wanted:=true):
	var o=g.animals.lay(what,at,wanted)
	if o:
		o.node.rotation.y=deg_to_rad(turn)
		o.f.rotation=turn
		if g.afloat.surface(o.at)!=null and absf(at.y-g.afloat.surface(o.at))<.1:g.afloat.wash(o)
		if what.get("laid",false):laid.append(o.f.id)
	return o

# Everything, in every direction. How many that was.
func scatter_all(way:Vector3)->int:
	var n:=order.size()
	for slot in order.duplicate():put_down(slot,Vector3(way.x,0,way.z).rotated(Vector3.UP,PI+randf_range(-1.2,1.2))*randf_range(.3,.9))
	return n

# Back where it came from, or on to whoever it came off.
func give_back(what:Dictionary):
	count.lost+=1
	if what.has("of"):g.animals.hats.dress(what)
	elif what.has("home"):place(what,what.home,what.get("turn",0.))

func give_all_back():
	for slot in order.duplicate():give_back(let_go(slot))

# --- Every step -------------------------------------------------------------

func tick(dt:float):
	balance(dt)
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
		if near.is_empty() and g.bells and m.scare.butter<=0. and not m.scare.helpless():
			var bell:Dictionary=g.bells.near(m.heart())
			if bell:
				tag.text=bell.get("word","Ring it")
				tag.global_position=bell.at+Vector3.UP*.1
				tag.show()
				if g.menu:g.menu.tell("bell","F to %s"%bell.get("word","Ring it").to_lower(),4.,2)
			elif g.taps and g.taps.near(m.heart()):
				var tap:Dictionary=g.taps.near(m.heart())
				tag.text="Turn it off" if tap.left>0. else "Turn it on"
				tag.global_position=tap.at+Vector3.UP*.14
				tag.show()
				if g.menu:g.menu.tell("a_tap","F to turn on the tap. Mind who is in front of it",4.,2)
			else:
				var shut:Dictionary=g.animals.cages.near(m.heart(),REACH)
				if shut:
					tag.text="Open it"
					tag.global_position=m.heart()+Vector3.UP*.42
					tag.show()
					if g.menu:g.menu.tell("cage","F to undo the latch",4.,2)
	if near:
		tag.text=title(near.what)
		if g.menu:g.menu.tell("take","F to take it",4.,3 if count.taken==0 else 1)
		tag.global_position=near.at+Vector3.UP*.14
	shown-=dt
	tally.modulate.a=move_toward(tally.modulate.a,1. if shown>0. else 0.,dt*2.)
	if g.stage and g.stage.ready_to_go() and at_nest() and m.scare.stage=="":g.stage.home_in_style()
	elif g.stage and g.stage.over>=0.:pass
	elif order and at_nest() and m.scare.stage=="":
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
	var q:=nest+Vector2(cos(a),sin(a))*(.35+.11*sqrt(n))
	var at:=Vector3(q.x,nest_y if g.level.has("up") else g.world.ground(q).y,q.y)
	g.animals.toss(g.animals.likeness(what),m.heart(),at,.5,func():
		var o=place(what,at,randf()*360.,false)
		if o:
			hoard.append(o.f.id)
			whose[o.f.id]=what)
	var words:Dictionary=rules.get("praise",{})
	var line:String=words.get(what.asset,words.get("any",[""]).pick_random() if words.get("any",[]) else "")
	tally.text="In the nest: %d\n%s. %s"%[n,title(what),line]
	shown=5.
	if g.stage:g.stage.banked(what)

# As if it had never been here. Everything goes back to whoever it came off, and wherever it was.
func clear_up():
	give_all_back()
	for id in hoard+laid:
		var o=g.world.objects.get(id)
		if o==null or not is_instance_valid(o.node):continue
		g.world.remove_prop(o)
		if g.solid.made.has(id):g.solid.forget(id)
		if whose.has(id) and not whose[id].get("laid",false):give_back(whose[id])
	hoard.clear()
	laid.clear()
	nailed.clear()

# --- What people leave lying about ------------------------------------------

# Whatever belongs on something in particular, in its place.
func fit_out():
	var all:Dictionary=rules.get("fitted",{})
	for o in g.world.objects.values():
		if o.prop or not is_instance_valid(o.node):continue
		var model:String=o.f.get("model","")
		for row in all.get(model+"|"+o.f.get("variant",""),all.get(model,[])):
			var what:Array=row[0].split("|")
			if not World.Cat.entries.has(what[0]):continue
			var thing=place({"asset":what[0],"variant":what[1] if what.size()>1 else "","state":"","laid":true},o.node.global_transform*Vector3(row[1],row[2],row[3]),o.f.get("rotation",0.),false)
			# Up on a wall, facing out: which way it is tipped, in degrees.
			if thing and row.size()>4:
				thing.node.global_basis=o.node.global_basis.orthonormalized()*Basis.from_euler(Vector3(deg_to_rad(row[4][0]),deg_to_rad(row[4][1]),deg_to_rad(row[4][2])))
				nailed.append(thing.f.id)

# Puts things on tables, desks and sunbeds, the sort of thing somebody would. Nothing is saved.
func strew():
	var hers:=RandomNumberGenerator.new()
	hers.seed=hash(g.map_id)
	# And whatever this stage makes sure of.
	var away:float=float(g.level.get("away",0.))
	var rows:Array=g.level.get("put",[])+rules.get("strew",[])
	for o in g.world.objects.values():
		if o.prop or not is_instance_valid(o.node) or o.at.distance_to(nest)<away and absf(o.node.global_position.y-nest_y)<2.:continue
		for row in rows:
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
					place({"asset":pick[0],"variant":pick[1] if pick.size()>1 else World.Cat.entries[pick[0]].variants.keys()[hers.randi()%World.Cat.entries[pick[0]].variants.size()],"state":"","laid":true},o.node.global_transform*hit.position,hers.randf()*360.)
					break
			break
