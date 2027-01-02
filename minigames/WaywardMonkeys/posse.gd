extends RefCounted
## Who minds about the monkey, and what they do about it. Some people guard a room: set foot in it
## and they are after you, and once you are out of it you never existed. Others go looking. Anybody
## can be either, by job or by name, in chasers.json. keeper.gd is one of them on the hunt.
##
## A level can hire people it needs, for a map that has none of its own yet.
const Keeper=preload("res://keeper.gd")
const Signs=preload("res://signs.gd")
const Plan=preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
const EDGE:=.45          # a toe over the line does not count as leaving
const ALOFT:=2.55        # up on the roof is not in the room
const LINGER:=[5.,16.]   # how long people leave a door open behind them
const WARY:=30.          # and for how long they do not, with a monkey about
const LETS_BE:=1.6       # out of doors with nothing on it for this long, and nobody goes looking
var g
var m
var rules:={}
var keepers:={}          # person -> keeper.gd, for everybody who minds
var rooms:={}            # key in chasers.json -> polygons
var patches:={}          # and the places round the things they look after
var home:=Vector2.ZERO
var safe:=7.             # nobody goes this near its tree
var up:=0.               # how high up that is
var clips:={}
var outside:=0.
var wait:=0.
var asked_for:=-INF      # when it was last indoors, or had something that was not its own
var heard:=[]            # [when, where]
var wary:=-INF           # somebody saw a monkey
var propped:={}          # doors the map leaves open
var winner=null          # who caught it
var since:=0.
var signs:=Signs.new()
var card:=Control.new()
var cover:=ColorRect.new()
var big:=Label.new()
var small:=Label.new()
var count:={"caught":0,"entered":0,"alarms":0}

static func read()->Dictionary:
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://chasers.json"))
	if not data is Dictionary:
		push_error("chasers.json cannot be read")
		return {}
	return data

# --- Rooms ------------------------------------------------------------------

# The rooms with enough of those things in them. No names, so it does not matter what they are called.
static func rooms_with(doc:Dictionary,models:Array,least:=2)->Array:
	var seen:={}
	for f in doc.features:
		if f.kind!="Object" or f.get("model","") not in models:continue
		var at:=Plan.regions_at(doc.features,Plan.points(f)[0])
		if at:seen[at[0].id]=seen.get(at[0].id,0)+1
	return doc.features.filter(func(f):return f.kind=="Region" and seen.get(f.id,0)>=least).map(func(f):return PackedVector2Array(Plan.points(f)))

# Work out which rooms anybody hired is going to need, before the map is built.
static func prepare(doc:Dictionary,level:Dictionary):
	var known:Dictionary=read().get("people",{})
	# Everybody any stage will want, since the building is only put up once.
	for h in level.get("everybody",level.get("hire",[])):
		if doc.get("people",{}).values().any(func(r):return r.get("job","")==h.job):continue
		var d:Dictionary=known.get(h.job,{})
		var tiles:={}
		for row in [[d.get("works",[]),"1"],[d.get("guards",[]),"2"]]:
			for room in rooms_with(doc,row[0]):
				var box:=Rect2(room[0],Vector2.ZERO)
				for q in room:box=box.expand(q)
				for x in range(floori(box.position.x),ceili(box.end.x)):
					for y in range(floori(box.position.y),ceili(box.end.y)):
						if Geometry2D.is_point_in_polygon(Vector2(x,y)+Vector2.ONE*.5,room):tiles[Plan.cell_key(Vector2i(x,y))]=row[1]
		if tiles.is_empty() and d.get("guards",[]):
			push_warning("There is nowhere for a %s to work"%h.job)
			continue
		if tiles:
			if not doc.has("overlays"):doc.overlays={}
			doc.overlays["Hired "+h.job]={"floor_tiles":tiles,"job":h.job,"team_id":"hired_"+h.job}

# Spots along everything of those kinds, near enough together to walk between.
func round_things(models:Array)->Array:
	var out:=[]
	for o in g.world.objects.values():
		if o.f.get("model","") not in models or not is_instance_valid(o.node):continue
		var box:AABB=o.node.mesh.get_aabb()
		var n:=maxi(1,ceili(box.size.x/1.6))
		for i in n:
			var q:Vector3=o.node.global_transform*Vector3(box.position.x+box.size.x*(i+.5)/n,0,box.get_center().z)
			out.append(Vector2(q.x,q.z))
	return out

func hire():
	for h in g.level.get("hire",[]):
		if g.world.plan.get("people",{}).values().any(func(r):return r.get("job","")==h.job):continue
		var area:Dictionary=g.world.plan.get("overlays",{}).get("Hired "+h.job,{})
		if area.is_empty() and rules.people.get(h.job,{}).get("guards",[]):continue
		# Some of them may be here from last time.
		for i in int(h.get("count",1))-g.hired.get(h.job,0):
			var at=null
			for k in 60:
				var q:Vector2
				if h.has("at"):
					# One place, or several to share out.
					var to:Array=h.at[i%h.at.size()] if h.at[0] is Array else h.at
					q=Vector2(to[0],to[1])+Vector2.RIGHT.rotated(randf()*TAU)*randf()*k*.05
				else:q=Vector2(Plan.cell_at(area.floor_tiles.keys().filter(func(c):return area.floor_tiles[c]=="2").pick_random()))+Vector2(randf(),randf())
				if g.spacing.walkable(g.world.routes,q) and g.available_ground(q) and g.spacing.vacant(g,q,[]):
					at=q
					break
			if at==null:continue
			var p=g.behaviour.spawn("Group · "+h.group if h.has("group") else "",h.job,"hired_"+h.job if area else "",at)
			if p==null:continue
			g.hired[h.job]=g.hired.get(h.job,0)+1
			var r:Dictionary=g.register.of(p)
			# Here for as long as the level is.
			if r:r.hired=true

# --- Setting up -------------------------------------------------------------

func setup(game):
	g=game
	m=g.monkey
	rules=read()
	home=Vector2(g.level.start[0],g.level.start[1])
	up=float(g.level.get("up",0.))
	safe=float(g.level.get("safe",rules.get("safe",7.)))
	for id in rules.get("people",{}):
		var d:Dictionary=rules.people[id]
		if d.has("guards"):rooms[id]=rooms_with(g.world.plan,d.guards)
		if d.has("around"):patches[id]=round_things(d.around.things)
	for q in g.world.doors:if q.open:propped[q.id]=true
	ending()
	if g.level.get("people",true):
		hire()
		visitors(int(g.level.get("visitors",0)))

# A few guests, for a level that does not have a hotel full.
func visitors(n:int):
	var floors:Array=g.world.plan.get("ceilings",{}).keys()
	for i in n:
		for k in 40:
			var q:Vector2=Vector2(Plan.cell_at(floors.pick_random()))+Vector2(randf(),randf()) if floors and randf()<.7 else home+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(8.,16.)
			if not g.spacing.walkable(g.world.routes,q) or not g.available_ground(q) or not g.spacing.vacant(g,q,[]):continue
			g.behaviour.spawn("","","",q)
			break

# Everybody goes back to what they were doing.
func dismiss():
	for k in keepers.values()+(g.folk.busy.values() if g.folk else []):
		if k.has_method("retire"):k.retire()
		elif k.busy():k.hand_back()
		k.put_down()
		if is_instance_valid(k.p):k.p.body.without=[]
	keepers.clear()

func ending():
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cover.color=Color("15201a")
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cover.modulate.a=0.
	card.add_child(cover)
	for row in [[big,76,-208.],[small,26,-104.]]:
		var l:Label=row[0]
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		l.offset_left=-600
		l.offset_right=600
		l.offset_top=row[2]
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size",row[1])
		l.add_theme_color_override("font_color",Color("fff1d0"))
		l.add_theme_color_override("font_outline_color",Color("3a1410"))
		l.add_theme_constant_override("outline_size",16 if l==big else 9)
		card.add_child(l)
	card.hide()
	signs.setup(g)
	g.screen.add_child(signs)
	g.screen.add_child(card)

# --- What anybody can tell --------------------------------------------------

func ray(a:Vector3,b:Vector3,what:int=-1)->Dictionary:
	return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,g.Solid.MASK if what<0 else what))
func clear(a:Vector3,b:Vector3)->bool:return ray(a,b).is_empty()
func walled(a:Vector3,b:Vector3)->bool:return not ray(a,b,g.Solid.PLACE).is_empty()

# Everybody goes about it the same way, whatever they have in their hands.
func clip(p,id:String)->Dictionary:
	if id in ["run","walk","idle"]:return p.motions[id]
	var tool:String=keepers[p].d.get("tool","") if keepers.has(p) else ""
	var name_:=id+"|"+tool
	if not clips.has(name_):
		var c:Dictionary=g.clip(p.styles,"prop",id).duplicate(true)
		for q in c.get("props",[]):
			if q.asset!="catch_net":continue
			if tool:
				q.asset=tool
				q.variant="Default"
				q.state="Default"
			else:q.state="No bag"
		clips[name_]=c
	return clips[name_]

func rule(p)->String:
	var known:Dictionary=rules.get("people",{})
	if known.has(p.identity.name):return p.identity.name
	return p.mind.shift.job.id if p.mind and p.mind.has("shift") and known.has(p.mind.shift.job.id) else ""

func inside(id:String,q:Vector2,edge:=0.)->bool:
	for room in rooms.get(id,[]):
		if Geometry2D.is_point_in_polygon(q,room):return true
		if edge>0.:
			for i in room.size():
				if Geometry2D.get_closest_point_to_segment(q,room[i],room[(i+1)%room.size()]).distance_to(q)<edge:return true
	return false

func at_home()->bool:return m.here.distance_to(home)<safe and (up<=0. or m.position.y>g.home().y-1.)
# Under a ceiling, or a glass roof that is part of a building, whatever is going on over a bar in the garden.
func indoors()->bool:return (g.world.plan.get("ceilings",{}).has(Plan.cell_key(Vector2i(m.here.floor()))) or under_glass()) and g.world.daylight.sheltered(m.position+Vector3.UP*.1)
var glass=null           # [which way round it is, half its width and depth] for each roof like that
func under_glass()->bool:
	if glass==null:
		glass=[]
		for o in g.world.objects.values():
			var kit:Dictionary=g.World.Cat.entries.get(o.f.get("model",""),{})
			if not kit.get("overhead",false) or not is_instance_valid(o.node):continue
			for row in kit.get("shelter",[]):glass.append([(o.node.global_transform*Transform3D(Basis(),Vector3(row[0],0,row[1]))).affine_inverse(),Vector2(row[2],row[3])*.5])
	return glass.any(func(q):
		var at:Vector3=q[0]*m.position
		return absf(at.x)<=q[1].x and absf(at.z)<=q[1].y)
# A monkey in the garden with nothing on it is only a monkey in the garden.
func wanted()->bool:return g.behaviour.elapsed-asked_for<LETS_BE
func aloft()->bool:return m.position.y-g.world.ground(m.here).y>ALOFT

# The stall somebody has, if they have one.
func stall(k)->Dictionary:
	for s in g.shop.shops:if s.has("stall") and s.who==k.p and is_instance_valid(s.stall.node):return s.stall
	return {}
func has_from(o:Dictionary)->bool:return not o.is_empty() and m.loot.holding().any(func(w):return w.get("shop","")==o.f.id)

# Is this somewhere they look after? Rooms, the places round certain things, or the stall they have.
func ground(k,q:Vector2,edge:=0.)->bool:
	if k.d.has("around"):
		var far:float=float(k.d.around.get("far",4.))+edge
		return patches.get(k.rule,[]).any(func(at):return at.distance_squared_to(q)<far*far)
	if k.d.has("stall"):
		var o:=stall(k)
		return not o.is_empty() and q.distance_to(o.at)<float(k.d.stall.far if has_from(o) else k.d.stall.near)+edge
	return inside(k.rule,q,edge)

# And do they mind just now? Some only do if it is making off with something.
func minds(k)->bool:return not k.d.get("around",{}).get("loot",false) or m.loot.holding().any(func(w):return not w.get("stash",false))

# Is it none of their business any more?
func over(k)->bool:
	if winner!=null:return k!=winner
	if k.has_method("beyond"):return at_home() or k.beyond()
	if k.d.has("seeks"):return at_home() or not wanted()
	return at_home() or not ground(k,m.here,EDGE) or aloft() or not minds(k)

func allowed(k,q:Vector2)->bool:return true if k.has_method("beyond") else q.distance_to(home)>safe or up>2. if k.d.has("seeks") else ground(k,q)

# A monkey coming the other way at some speed. True if it met anybody who minds.
func bowled(v:Vector3)->bool:
	for k in keepers.values():
		var by:Vector3=m.position-k.p.global_position
		if by.y<-.3 or by.y>1.9 or Vector2(by.x,by.z).length()>.62:continue
		if k.topple(Vector2(v.x,v.z).normalized(),"bowled"):
			count.bowled=count.get("bowled",0)+1
			return true
	return false

# Something has gone off a stall, and there is somebody behind it. True if they will see to it.
func robbed(what:Dictionary)->bool:
	for k in keepers.values():
		if not k.d.has("stall"):continue
		var o:=stall(k)
		if o.is_empty() or o.f.id!=what.get("shop",""):continue
		if k.gap()>9. or not k.busy() and g.behaviour.elapsed<k.bored-6.:return false
		k.bored=-INF
		if k.alert():
			alarm(m.here)
			return true
	return false

# --- Every step -------------------------------------------------------------

func tick(dt:float):
	if winner!=null:return finale(dt)
	if m.loot.guilt()>0. or indoors():asked_for=g.behaviour.elapsed
	manners()
	wait-=dt
	for h in heard.duplicate():
		if g.behaviour.elapsed<h[0]:continue
		heard.erase(h)
		for k in keepers.values():
			if k.d.has("seeks") and not k.busy() and not over(k) and k.here().distance_to(h[1])<k.d.seeks.get("hears",40.):k.called(h[1])
	if wait>0.:return
	wait=.1
	muster()
	# Some have somewhere else to be.
	for k in keepers.values():if k.has_method("settle"):k.settle()
	if m.scare.lucky>0.:return
	for k in keepers.values():
		if k.busy():
			# Somebody else may be nearer the door it came back in by.
			if k.doing in ["stay_out","away"] and not over(k) and not k.d.has("seeks"):k.alert()
			continue
		if g.behaviour.elapsed<k.bored and not (k.gap()<3.5 and k.height()<1.5):continue
		if not k.d.has("seeks"):
			if ground(k,m.here) and minds(k) and not at_home() and not aloft() and k.gap()<k.d.get("near",16.) and (k.gap()<4. or k.d.has("guards") or spots(k)) and k.alert():
				count.entered+=1
				alarm(m.here)
		elif spots(k):
			if k.alert():alarm(m.here)

# Everybody on duty who has something to say about monkeys.
func muster():
	for p in keepers.keys():
		var k=keepers[p]
		if not is_instance_valid(p) or not p.mind or not k.busy() and (rule(p)!=k.rule or p.floor_id!=g.map_id):
			k.put_down()
			if k.has_method("retire"):k.retire()
			keepers.erase(p)
	for p in g.people:
		if keepers.has(p) or p.floor_id!=g.map_id or not p.visible:continue
		var id:=rule(p)
		if not id:continue
		# Most go about it with a net. by names another way, one of this folder's scripts.
		var k=(load("res://%s.gd"%rules.people[id].by) if rules.people[id].has("by") else Keeper).new()
		k.setup(self,p,rules.people[id],id)
		keepers[p]=k

# Half the pet shop is out. Whoever is looking for a monkey has other things to look at.
const LOOSE:=4
func uproar()->bool:return g.animals.cages.list.filter(func(c):return c.open and g.minutes-c.get("since",-INF)<40.).size()>=LOOSE

# Something moved. The nearer it is and the faster it goes, the sooner they are sure.
func spots(k)->bool:
	var s:Dictionary=k.d.get("seeks",{})
	var rate:float=g.folk.sight(k.p) if not over(k) and k.gap()<s.get("sees",12.) else 0.
	k.doubt=clampf(k.doubt+(.1*rate*s.get("sharp",1.) if rate>0. else -.04),0.,1.)
	return k.doubt>=1.

# An animal has made a great deal of noise about it. Anybody looking for a monkey now knows where.
func tattled(a,_far:float,about):
	if about!=m or m.scare.lucky>0. or at_home():return
	alarm(m.here)
	if not g.menu:return
	if a.def.has("tells"):g.menu.tell("peacock","The %s has given you away! Go round them, and go slowly"%a.def.name.to_lower(),4.5,3)
	elif a.def.has("works"):g.menu.tell("collie","They want you gone the way they have left open. Get up on something, or keep them guessing",5.,3)
	elif a.def.has("tracks"):g.menu.tell("corgi","A %s has your scent! Get up on something, or drop it something to eat"%a.def.name.to_lower(),4.5,3)

func alarm(at:Vector2):
	wary=g.behaviour.elapsed
	count.alarms+=1
	heard.append([g.behaviour.elapsed+rules.get("word",1.2),at])

# People mostly leave doors open for a while. Not with a monkey about.
func manners():
	var jumpy:bool=g.behaviour.elapsed-wary<WARY
	for d in g.world.doors:
		if d.get("cubicle",false) or d.get("sliding",false) or d.get("locked",false):continue
		if not d.open:
			d.erase("lingered")
			if propped.has(d.id) and not jumpy and randf()<.0006:g.world.toggle(d,true)
		elif d.has("auto_close"):
			if d.auto_close<1. and not d.has("lingered"):
				d.lingered=true
				if not jumpy and randf()<.55:d.auto_close=randf_range(LINGER[0],LINGER[1])
			elif jumpy and d.auto_close>1.3:d.auto_close=1.
		elif jumpy and propped.has(d.id):
			var at:Vector2=Vector2(d.frame.global_position.x,d.frame.global_position.z)
			if at.distance_to(m.here)<14. and g.local_cast().any(func(p):return p.moving() and p.here.distance_to(at)<1.1):d.auto_close=1.2

# --- Caught -------------------------------------------------------------------

func got(k):
	winner=k
	since=0.
	count.caught+=1
	k.swing=""
	k.speed=0.
	k.play("net_got",1.,.12)
	k.start("triumph")
	k.say("got",3.4)
	for o in keepers.values():
		if o!=k and o.busy():
			o.start("applaud")
			if o.gap()<9. and randf()<.7:o.say("hurrah",2.6)
	big.text=rules.get("words",{}).get("caught","CAUGHT!")
	var lines:Array=k.d.get("ends",rules.get("words",{}).get("ends",["Out you go."]))
	small.text=lines.pick_random().replace("{name}",k.p.identity.name)
	card.modulate.a=0.
	card.show()

func finale(dt:float):
	since+=dt
	card.modulate.a=clampf((since-.9)*2.5,0.,1.) if since<5.2 else clampf(1.-(since-5.6)*2.,0.,1.)
	cover.modulate.a=clampf((since-3.6)*1.8,0.,1.)
	if since>4.6 and m.scare.stage=="netted":put_out()
	if since>6.2:
		card.hide()
		cover.modulate.a=0.
		winner=null

# Carried all the way back to its tree and tipped out. What it had goes back where it was, what is
# on the heap is left alone, and whoever did it has the whole way to walk back.
func put_out():
	for k in keepers.values():
		if k.busy() and k!=winner:k.hand_back()
		k.doubt=0.
		k.bored=g.behaviour.elapsed+6.
	m.loot.give_all_back()
	heard.clear()
	asked_for=-INF
	# Back to where it lives, or out by the bins if a level says where those are: x, z and which way it faces.
	var bins:Array=g.level.get("out",[])
	var facing:=deg_to_rad(bins[2] if bins else g.level.get("face",0.))
	var at:Vector2=Vector2(bins[0],bins[1]) if bins else home
	m.position=(g.world.ground(at) if bins else g.home())+Vector3.UP*.05
	m.safe=m.position
	m.velocity=Vector3.ZERO
	m.rotation.y=facing
	m.easing=0.
	m.shown=m.global_transform
	m.scare.let_out()
	m.body.play("land",1.,.0)
	g.solid.follow(m.here,1.,true)
	g.eye.yaw=m.rotation.y+PI
	g.eye.pitch=-.22
	g.eye.at=m.position+Vector3.UP*g.eye.HIGH
	winner.tip_out(g.world.routes.safe(at+Vector2(sin(facing),cos(facing))*2.2))
