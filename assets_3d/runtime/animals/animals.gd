extends RefCounted
signal cried(a,far,about) # one of them has made a noise worth looking round for
## Every animal on this floor: pets with a home, residents of a painted area, and visitors who come
## in over the edge of the map and go again. Also what people make of them. See guides/animals.md.
const Animal=preload("res://runtime/animals/animal.gd")
const Creature=preload("res://runtime/animals/creature.gd")
const Hats=preload("res://runtime/animals/hats.gd")
const Dance=preload("res://runtime/animals/dance.gd")
const Noises=preload("res://runtime/animals/noise.gd")
const Cages=preload("res://runtime/animals/cages.gd")
const Company=preload("res://runtime/animals/company.gd")
const Backs=preload("res://runtime/animals/backs.gd")
const Plan=preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
const World=preload("res://world_data.gd")
const Layers=preload("res://layers.gd")
const FENCE={"Wooden":1.25,"Chain-link":2.45,"Invisible":0.}
const OFTEN={"never":0.,"rarely":.35,"sometimes":1.,"often":2.4}
const MOST=40            # on one floor at once
const LITTER=["Food","Wrapper","Dirty plate"]
const SHOO=["Shoo!","Go on, clear off!","Off you go!","Not today, thank you!","Hop it!"]
const FRIGHT=["Get it away from me!","It looked at me!","Is it meant to be in here?","No. No, no, no.","It's coming this way!"]
const HELP=["Somebody fetch maintenance!","Can somebody do something about that?","There's an animal loose!"]
const FOND={"cat":["Hello, you.","Who's a handsome boy?","Oh, you like that."],"any":["Look at its little face!","Oh, look!","Hello, you."]}
const CHASE=["Oi! Out!","Come here, you!","Not again!","I've got a boiler on!","That's hotel property!"]
const DONE=["And stay out!","Every time.","I'm too old for this.","It'll be back."]
var g
var voice=preload("res://runtime/guests/voice.gd").new()
var species:={}
var hats:=Hats.new()      # what comes off people
var noises:=Noises.new()
var company:=Company.new()
var cages:=Cages.new()
var backs:=Backs.new()    # the tops of the big ones, for a game with something in it that climbs
var way_out:=Vector2.INF  # where anything that works sheep would like the quarry to go
var lids:=[]             # [box on the ground, how high the bottom of it is], for upper floors and roofs
var scent:={}            # quarry -> [[where, when]], for anything with a nose
var sniffing:=0.
var list:=[]
var serial:=1
var still:={}            # person -> {"at","for","pace"}
var faith:={}            # "who/person" -> how far it trusts them, -1 to 1
var watching:={}         # animal -> who or where it is looking
var quarry:=[]           # what there is to hunt that is not one of these. See hunter.gd
var carried:={}          # animal -> what it has made off with
var thrown:=[]           # things in the air
var food:=[]             # scraps put down for animals
var temper:={}           # kind -> what a game changes in its species file
var calls:=[]            # nuisances somebody has been sent for
var later:=[]            # [when, what]
var shelves:={}          # model -> flat places on top of it
var due:={}              # species -> hotel minute of the next visit
var thoughts:=0
var turn_:=0
var wait:=0.
var notice_in:=0.
var count:={"visits":0,"left":0,"stolen":0,"thrown":0,"fed":0,"stroked":0,"photos":0,"shooed":0,"scared":0,"called":0,"chased":0,"rubbish":0,"room":0,"snatched":0,"liked":0,"minded":0}

func setup(game):
	g=game
	hats.setup(self)
	noises.h=self
	company.setup(self)
	cages.setup(self)
	backs.setup(self)
	Creature.root=g.base.path_join("animals")
	voice.read(g.base.path_join("people/voices/animals.txt"))
	species.clear()
	for file in Layers.files(Creature.root):
		if file.get_extension()!="json":continue
		var d=Layers.json(Creature.root.path_join(file))
		if d is Dictionary and d.has("body"):species[file.get_basename()]=d

func moves(id:String)->Dictionary:return Creature.moves(id)

func clear():
	for a in list:
		if not is_instance_valid(a):continue
		if a.hunt!=null and a.hunt.has_method("forget"):a.hunt.forget()
		a.queue_free()
	for t in thrown+food:if is_instance_valid(t.node):t.node.queue_free()
	for c in calls:stand_down(c)
	for x in [list,thrown,food,calls,later]:x.clear()
	for x in [still,watching,carried,due,scent,noises.last]:x.clear()
	company.clear()
	cages.clear()
	backs.clear()
	hats.clear()

func leave_floor():
	for a in carried.keys():if is_instance_valid(a):a.drop_it()
	clear()

# On top of whatever a bird lives on.
static func doorstep(node:Node3D)->Vector3:
	var box:AABB=node.mesh.get_aabb()
	return node.global_transform*Vector3(box.get_center().x*.3,box.end.y-.03,box.get_center().z*.3)

func outside()->bool:return not g.config.maps[g.map_id].get("staff_only",false)

func floor_changed():
	clear()
	lids.clear()
	company.roosts.clear()
	for o in g.world.objects.values():
		if not is_instance_valid(o.node) or not Cat.overhead(o.f):continue
		var box:AABB=o.node.global_transform*o.node.mesh.get_aabb()
		lids.append([Rect2(box.position.x,box.position.z,box.size.x,box.size.z),box.position.y])
		for r in Cat.entries[o.f.model].get("roosts",[]):
			company.roosts.append({"at":o.node.global_transform*Vector3(r[0],r[1],r[2]),"off":o.node.global_basis*Vector3(r[3],0,r[4])})
	cages.enter()
	# A bed for one, and somebody to go in it.
	for o in g.world.objects.values():
		var lives:Dictionary=Cat.entries.get(o.f.get("model",""),{}).get("home",{})
		if lives and species.has(lives.species):
			seed(hash(o.f.id))
			var called:String=o.f.name if o.f.name!=Cat.entries[o.f.model].title else species[lives.species].names.pick_random() if species[lives.species].names else ""
			randomize()
			var flier:bool=species[lives.species].has("fly")
			var a=add(lives.species,o.at if flier else o.at+Vector2(0,.6),o.f.variant if o.f.variant in Creature.model(species[lives.species].body).get("coats",[]) else lives.get("coat",""),called)
			if a==null:continue
			# And the family.
			for row in lives.get("with",[]):
				var b=add(row[0],o.at,row[1],species[row[0]].names.pick_random() if species[row[0]].names else "") if species.has(row[0]) else null
				if b:b.home={"at":o.at,"node":o.node,"id":"%s/%s"%[o.f.id,b.id]}
			a.home={"at":o.at,"node":o.node,"id":o.f.id}.merged({"up":lives.up} if lives.has("up") else {})
			if flier:
				# Up there, not under it.
				a.global_position=doorstep(o.node)
				a.rest("roost" if a.body.has_clip("roost") else "sit" if randf()<.5 else "stand",randf_range(4.,30.),{"up":true})
				continue
			a.traits.friendly=minf(100.,a.traits.friendly+22.)
			a.traits.timid=maxf(0.,a.traits.timid-16.)
	# Painted areas keep whoever lives there in.
	var doc:Dictionary=g.world.plan
	for key in doc.get("overlays",{}):
		var layer:Dictionary=doc.overlays[key]
		var who:String=layer.get("animal","")
		if not species.has(who):continue
		var cells:Array=layer.get("floor_tiles",{}).keys()
		if cells.is_empty():continue
		for i in clampi(int(layer.get("animals",3)),1,12):
			var a=add(who,Vector2(Plan.cell_at(cells.pick_random()))+Vector2.ONE*.5)
			if a:a.home={"area":key,"cells":cells}
			# Each of them somewhere of its own to begin with.
			if a and a.def.has("wide"):
				for k in 12:
					var at:=Vector2(Plan.cell_at(cells.pick_random()))+Vector2.ONE*.5
					if not roomy(a,at) or taken(a,at):continue
					a.global_position=g.world.ground(at)
					break
	for id in species:
		if chance(id)>0.:due[id]=g.minutes+randf_range(4.,minf(240.,900./maxf(.1,species[id].visits*chance(id))))

# How often this one comes here, as a multiple of usual. The map can say, or the edges decide.
func chance(id:String)->float:
	if not outside() or edges(id).is_empty():return 0.
	return OFTEN.get(wishes(id).get("often","sometimes"),1.)

func wishes(id:String)->Dictionary:return g.world.plan.get("animals",{}).get("visitors",{}).get(id,{})

func edges(id:String)->Array:
	var doc:Dictionary=g.world.plan
	if not World.active(doc):return []
	if wishes(id).has("edges"):return wishes(id).edges.map(func(i):return int(i))
	return range(4).filter(func(i):return doc.world.edges[i].landscape in species[id].get("habitat",[]))

func add(id:String,at:Vector2,coat:="",called:=""):
	if list.size()>=MOST or not species.has(id):return null
	var a:=Animal.new()
	g.world.add_child(a)
	if not a.setup(self,id,coat,called):
		a.queue_free()
		return null
	a.global_position=g.world.ground(at)
	a.rotation.y=randf()*TAU
	list.append(a)
	return a

# --- Coming and going -------------------------------------------------------

static func outward(i:int)->Vector2:return [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN][i]

func visit(id:String,edge:=-1)->Array:
	var d:Dictionary=species[id]
	var able:=edges(id)
	if edge<0:
		if able.is_empty():return []
		edge=able.pick_random()
	var box:Rect2=World.box(g.world.plan.world)
	var long:=World.length(box,edge)
	var spot=null
	for i in 24:
		var q:=World.point(box,edge,randf_range(3.,long-3.))-outward(edge)*1.4
		if g.world.routes.nearest(q,1.2)!=g.world.routes.INVALID and g.world.routes.route(g.world.routes.safe(q),g.world.routes.safe(q-outward(edge)*4.),.8,0.):
			spot=q+outward(edge)*1.4
			break
	if spot==null:
		if d.cross!="fly":return []
		spot=World.point(box,edge,long*randf_range(.2,.8))
	var out:=[]
	var stay:float=g.minutes+randf_range(d.stay[0],d.stay[1])
	for i in randi_range(d.group[0],d.group[1]):
		var a=add(id,spot)
		if a==null:break
		a.visitor=true
		a.leaves=stay+randf_range(-8.,12.)
		a.home={"edge":edge,"way":spot}
		come_in(a,spot+outward(edge).orthogonal()*randf_range(-2.4,2.4),edge,i*randf_range(1.,3.5))
		out.append(a)
	if out:count.visits+=1
	return out

func fence(edge:int)->float:return FENCE.get(g.world.plan.world.edges[edge].barrier,0.)

func come_in(a,at:Vector2,edge:int,delay:float):
	var out:=outward(edge)
	var inside:Vector2=stand(a,at-out*1.5)
	match a.def.cross:
		"fly":
			var far:=at+out*randf_range(30.,48.)
			a.global_position=g.world.ground(at)+Vector3(far.x-at.x,randf_range(7.,12.),far.y-at.y)
			a.rotation.y=atan2(-out.x,-out.y)
			a.fly_to(landing(a,at-out*randf_range(5.,28.)),{"by":[Vector3(at.x,g.world.ground(at).y+randf_range(5.,9.),at.y)]})
		"climb" when fence(edge)>0.:
			var foot:Vector2=at+out*.22
			a.global_position=g.world.ground(at+out*randf_range(8.,12.))
			if delay:a.rest("stand",delay)
			a.next({"do":"go","path":PackedVector2Array([foot]),"at":0,"run":true})
			var base:float=g.world.ground(foot).y
			a.next({"do":"climb","to":base+fence(edge),"way":-out})
			a.hop(Vector3(at.x,base+fence(edge)+.02,at.y))
			a.rest("look_out",randf_range(3.,9.),{"up":true})
			a.hop(g.world.ground(inside))
		_:
			a.global_position=g.world.ground(at+out*randf_range(8.,12.))
			if delay:a.rest("stand",delay)
			a.next({"do":"go","path":PackedVector2Array([at,inside]),"at":0,"run":false})

func depart(a):
	a.going=true
	a.clear()
	a.drop_it()
	if a.aloft() and not a.flies():
		a.get_down()
		return
	var edge:int=a.home.get("edge",0)
	var out:=outward(edge)
	var at:Vector2=a.home.get("way",a.here)
	if a.flies():
		var far:Vector2=at+out*50.
		a.fly_to(Vector3(far.x,g.world.ground(at).y+11.,far.y),{"last":true})
		return
	var inside:Vector2=stand(a,at-out*1.5)
	var hurry:bool=a.chaser!=null or a.alarm>.3
	if inside.distance_to(a.here)>.6 and not a.walk_to(inside,hurry):
		# Cannot get back the way it came. Anywhere along the edge will do.
		var box:Rect2=World.box(g.world.plan.world)
		a.home.way=World.point(box,edge,randf_range(3.,World.length(box,edge)-3.))
		a.lost+=1
		# No way out at all. It slips off when nobody is looking.
		if a.lost>12 and (g.cam.global_position.distance_to(a.global_position)>30. or not g.cam.is_position_in_frustum(a.global_position)):gone(a)
		return
	if a.def.cross=="climb" and fence(edge)>0.:
		var base:float=g.world.ground(at).y
		a.next({"do":"climb","to":base+fence(edge),"way":out,"scared":true})
		a.hop(Vector3(at.x,base+fence(edge)+.02,at.y),{"scared":true})
		if not hurry:a.rest("look_out",randf_range(1.5,4.),{"scared":true})
		a.hop(g.world.ground(at+out*1.3),{"scared":true})
	a.next({"do":"go","path":PackedVector2Array([at+out*14.]),"at":0,"run":hurry,"last":true,"scared":true})

func gone(a):
	count.left+=1
	remove(a)

func remove(a):
	list.erase(a)
	noises.forget(a)
	watching.erase(a)
	carried.erase(a)
	if is_instance_valid(a):
		if a.hunt!=null and a.hunt.has_method("forget"):a.hunt.forget()
		a.queue_free()

# --- Where they can be ------------------------------------------------------

func about(at:Vector3,far:float)->Array:
	var q:=Vector2(at.x,at.z)
	return g.people.filter(func(p):return p.floor_id==g.map_id and p.visible and p.here.distance_squared_to(q)<far*far)

func covered(q:Vector2)->bool:return g.world.daylight.sheltered(g.world.ground(q)+Vector3.UP*.3)

# How high anything can fly over here.
func lid(q:Vector2)->float:
	var d=g.world.daylight
	var px:=Vector2i(((q-Vector2(d.corner))*d.scale).floor())
	var h:float=d.coverage.get_pixelv(px).r if d.coverage and Rect2i(Vector2i.ZERO,d.coverage.get_size()).has_point(px) else 0.
	if h<=0.:h=INF
	for l in lids:if l[1]<h and l[0].has_point(q):h=l[1]
	return h

# Through the doors and under the ceilings, if there are any between here and there. Otherwise nothing.
func airway(a,from:Vector3,to:Vector3)->Array:
	if not a.def.get("indoors",false) or not a.flies():return []
	var p:=Vector2(from.x,from.z)
	var q:=Vector2(to.x,to.z)
	if lid(p)==INF and lid(q)==INF:return []
	var out:=[]
	# Off whatever it is perched on first, and up to the next one the same way.
	var off:Vector3=company.off(from)
	var on:Vector3=company.off(to)
	if off:
		out.append(from+off+Vector3.UP*.2)
		p+=Vector2(off.x,off.z)
	if on:q+=Vector2(on.x,on.z)
	var path:PackedVector2Array=g.world.routes.route(g.world.routes.safe(p),g.world.routes.safe(q),.6,0.)
	var spots:=[]
	var gone_:=0.
	for i in range(1,path.size()):
		gone_+=path[i].distance_to(path[i-1])
		if gone_>1.1:
			spots.append(path[i])
			gone_=0.
	var high:=spots.map(lid)
	for i in spots.size():
		var t:=(i+1.)/(spots.size()+1.)
		var base:float=g.world.ground(spots[i]).y
		var near_:=[high[maxi(0,i-1)],high[i],high[mini(high.size()-1,i+1)]]
		var y:=minf(lerpf(from.y,to.y,t)+1.3*sin(t*PI)+.3,near_.min()-.55)
		# Where one ceiling gives way to another there is a wall, and a way through lower down.
		if near_.max()-near_.min()>.6:y=minf(y,base+1.75)
		out.append(Vector3(spots[i].x,maxf(y,base+.7),spots[i].y))
	if on:out.append(to+on+Vector3.UP*.3)
	return out if out else [from.lerp(to,.5)]

# Room for all of it, and not only its feet.
func roomy(a,q:Vector2,share:=1.)->bool:
	if not a.def.has("wide"):return true
	var far:float=a.def.wide*a.size_()*share
	for i in 8:
		var c:=Vector2i(((q+Vector2.from_angle(i*TAU/8.)*far)*g.world.routes.N).floor())
		if not g.world.routes.grid.is_in_boundsv(c) or g.world.routes.grid.is_point_solid(c):return false
	return true

# Nose to tail, as far as anybody in the way is concerned.
func length(a)->float:
	var l:Array=lie_of(a)
	return l[0].distance_to(l[1])
func lie_of(a)->Array:
	var ahead:Vector2=Vector2(sin(a.rotation.y),cos(a.rotation.y))*a.size_()
	var lo:=0.
	var hi:=0.
	for row in a.def.get("back",[]):
		lo=minf(lo,minf(row[1][2],row[2][2]))
		hi=maxf(hi,maxf(row[1][2],row[2][2]))
	return [a.here+ahead*lo,a.here+ahead*(hi+a.def.get("wide",0.)*.3)]

# Two of them cannot be in one place, or both be on their way to it.
func taken(a,q:Vector2)->bool:
	if not a.def.has("wide"):return false
	var half:float=a.def.wide*a.size_()*.5+length(a)*.4
	for b in list:
		if b==a or not b.def.has("wide"):continue
		var l:Array=lie_of(b)
		var far:float=half+b.def.wide*b.size_()*.5
		if Geometry2D.get_closest_point_to_segment(q,l[0],l[1]).distance_to(q)<far:return true
		if b.now.get("do","")=="go" and b.now.path and b.now.path[-1].distance_to(q)<far+length(b)*.4:return true
	return false

# Whoever it is standing in, if it is.
func standing_in(a):
	var l:Array=lie_of(a)
	for b in list:
		if b==a or not b.def.has("wide") or b.pen!=null or b.here.distance_to(a.here)>4.:continue
		var k:Array=lie_of(b)
		var near:PackedVector2Array=Geometry2D.get_closest_points_between_segments(l[0],l[1],k[0],k[1])
		if near[0].distance_to(near[1])<(a.def.wide*a.size_()+b.def.wide*b.size_())*.46:return b
	return null

# One at a time has a look whether there is somebody else's nose in its lunch, and if so goes round
# and has it somewhere else.
func elbow_room():
	var big:=list.filter(func(a):return a.def.has("wide") and a.pen==null)
	if big.is_empty():return
	turn_=(turn_+1)%big.size()
	var a=big[turn_]
	if a.hunting() or a.now.get("do","") not in ["","rest"]:return
	var b=standing_in(a)
	if b==null or b.now.has("excuse") or b.todo.any(func(t):return t.has("excuse")):return
	var off:Vector2=(a.here-b.here).normalized() if a.here.distance_to(b.here)>.1 else Vector2.RIGHT.rotated(randf()*TAU)
	for i in 14:
		var to:Vector2=a.here+off.rotated(randf_range(-.25,.25)*i)*(length(a)+length(b))*randf_range(.7,1.2)
		if not allowed(a,to) or not roomy(a,to) or taken(a,to):continue
		a.clear()
		a.todo.append({"do":"go","path":PackedVector2Array([to]),"at":0,"run":false,"excuse":true})
		a.rest("graze",randf_range(6.,16.))
		count.room+=1
		return

# Is there anybody just in front of it?
func hemmed(a)->bool:
	var ahead:Vector2=Vector2(sin(a.rotation.y),cos(a.rotation.y))
	var far:float=a.def.wide*a.size_()
	for b in list:
		if b==a or not b.def.has("wide") or b.pen!=null:continue
		var by:Vector2=b.here-a.here
		if by.length()<(far+b.def.wide*b.size_())*.85 and by.normalized().dot(ahead)>.55:return true
	for p in about(a.global_position,far+.9):
		var by:Vector2=p.here-a.here
		if by.normalized().dot(ahead)>.6:return true
	return false

# The one something is sitting on, if it is sitting on one.
func under(q):return q.mount() if q.has_method("mount") else null

func allowed(a,q:Vector2)->bool:
	if a.home.has("area"):return Plan.level(g.world.plan,a.home.area,q)>0
	return a.def.get("indoors",false) or not covered(q)

# The nearest place like this that it could stand.
func stand(a,q:Vector2)->Vector2:
	for i in 7:
		var c=g.world.routes.nearest(q,1.6)
		if c!=g.world.routes.INVALID:
			var at:Vector2=g.world.routes.grid.get_point_position(c)
			if allowed(a,at) and roomy(a,at) and not taken(a,at) and g.world.terrain.pool_at(at).is_empty() and g.world.terrain.zone(at)==0:return at
		q=Vector2(Plan.cell_at(a.home.cells.pick_random()))+Vector2.ONE*.5 if a.home.has("cells") else a.here.lerp(q,.6)+Vector2.RIGHT.rotated(randf()*TAU)*(1.+i*.7)
	return a.here

func way(a,from:Vector2,to:Vector2)->PackedVector2Array:
	if a.def.has("wide") and not a.going:
		# In a field there is only ever one way, and it is straight across.
		var n:=ceili(from.distance_to(to)/.5)
		if range(1,n).all(func(i):
			var q:Vector2=from.lerp(to,i/float(n))
			return allowed(a,q) and roomy(a,q,.7) and not taken(a,q) or q.distance_to(from)<1.2):return PackedVector2Array([to])
		if a.home.has("cells") and allowed(a,from):return PackedVector2Array()
	var path:PackedVector2Array=g.world.routes.route(from,to,.6,0.)
	if a.going:return path
	if path.size()>190:return PackedVector2Array()
	for i in range(0,path.size(),5):if not allowed(a,path[i]) and allowed(a,from):return PackedVector2Array()
	return path

# Cats do not do doors.
func blocked(a,path:PackedVector2Array,at:int)->bool:
	for d in g.world.door_cells.get(g.world.door_cell(a.here),[]):
		if d.amount>.55:continue
		var c:Vector3=d.frame.global_position
		if a.here.distance_squared_to(Vector2(c.x,c.z))>1.7:continue
		var inv:Transform3D=d.frame.global_transform.affine_inverse()
		var last:=inv*Vector3(a.here.x,0,a.here.y)
		for i in range(at,mini(at+4,path.size())):
			var q:=inv*Vector3(path[i].x,0,path[i].y)
			if last.z*q.z<=0. and absf(q.x)<d.width*.5:return true
			last=q
	return false

# Flat places on top of things, worked out from the shape once for each model.
func flats(o)->Array:
	var key:=Cat.appearance(o.f)
	if shelves.has(key):return shelves[key]
	var out:=[]
	var mesh:Mesh=o.node.mesh
	shelves[key]=out
	if mesh==null or wet(o.f) or Cat.entries.get(o.f.model,{}).get("category","").begins_with("vehicles"):return out
	var box:=mesh.get_aabb()
	if box.end.y<.3 or box.end.y>6. or box.size.x<.24 or box.size.z<.24 or box.size.x>9.:return out
	var solid:=mesh.generate_triangle_mesh()
	if solid==null:return out
	var top:=func(x:float,z:float):
		var hit:Dictionary=solid.intersect_ray(Vector3(x,box.end.y+.5,z),Vector3.DOWN)
		return hit.position.y if hit and hit.normal.y>.85 else -9.
	for i in 5:
		for j in 5:
			var x:=box.position.x+box.size.x*(i+.7)/5.4
			var z:=box.position.z+box.size.z*(j+.7)/5.4
			var y:float=top.call(x,z)
			if y<.3:continue
			if [Vector2(.09,0),Vector2(-.09,0),Vector2(0,.09),Vector2(0,-.09)].all(func(v):return absf(top.call(x+v.x,z+v.y)-y)<.045):out.append(Vector3(x,y,z))
	return out

# Hot tubs and mud are not for sitting on.
static func wet(f:Dictionary)->bool:
	var looks:Dictionary=Cat.entries.get(f.model,{}).get("variants",{})
	return looks and looks.values()[0].values()[0].any(func(row):return row[0] in ["spa_water","mud"])

func used(o)->bool:return g.sessions.any(func(s):return s.obj.node==o.node)

func perch(a,far:float,way_:=Vector2.ZERO)->Dictionary:
	var best:={}
	var most:=-INF
	var tries:=0
	for o in g.world.objects.values():
		var d:float=o.at.distance_to(a.here)
		if d>far or d<.4 or o.prop or not is_instance_valid(o.node) or used(o):continue
		if way_ and (o.at-a.here).normalized().dot(way_)<.1:continue
		if not a.def.get("indoors",false) and covered(o.at):continue
		if a.home.has("area") and not allowed(a,o.at):continue
		var spots:=flats(o)
		if spots.is_empty():continue
		tries+=1
		if tries>30:break
		var top:Vector3=o.node.global_transform*spots.pick_random()
		var up:float=top.y-g.world.ground(o.at).y
		if up>a.def.jumps or up<.28 or list.any(func(b):return b!=a and b.global_position.distance_to(top)<.35):continue
		if about(top,1.1):continue
		var v:float=randf()*5.-d*.25+up
		if v>most:
			most=v
			best={"top":top,"foot":Vector2(top.x,top.z)+(a.here-Vector2(top.x,top.z)).normalized()*.55,"o":o}
	return best

# Somewhere to come down, on the ground or on top of something.
func landing(a,q:Vector2,far:=false)->Vector3:
	if a.def.get("indoors",false) and randf()<(.85 if a.def.habits.has("roosts") else .5):
		var up=company.roost(a,q)
		if up!=null:return up
	var box:Rect2=World.box(g.world.plan.world) if World.active(g.world.plan) else Rect2(q-Vector2.ONE*40.,Vector2.ONE*80.)
	q=q.clamp(box.position+Vector2.ONE*2.,box.end-Vector2.ONE*2.)
	var at:=stand(a,q)
	# Nobody who lives indoors is in a hurry to find out what weather is.
	if a.def.get("indoors",false) and covered(a.here) and randf()<.97:
		for i in 8:
			if covered(at):break
			at=stand(a,a.here.lerp(q,1.-i*.11)+Vector2.RIGHT.rotated(randf()*TAU)*i)
		if not covered(at):at=a.here
	for i in 5:
		if about(g.world.ground(at),a.trait_("timid")*.06+1.).is_empty():break
		at=stand(a,q+Vector2.RIGHT.rotated(randf()*TAU)*(4.+i*3.))
	if randf()<.4 or far and randf()<.3:
		for o in g.world.objects.values():
			if o.at.distance_to(at)>9. or o.prop or not is_instance_valid(o.node) or used(o) or covered(o.at) and not a.def.get("indoors",false) or randf()<.6:continue
			var spots:=flats(o)
			if spots:
				var top:Vector3=o.node.global_transform*spots.pick_random()
				if about(top,2.).is_empty() and top.y<lid(Vector2(top.x,top.z))-.4:return top
	return g.world.ground(at)

# --- Trust ------------------------------------------------------------------

# Pets remember for themselves. Wild ones pass it on to the rest of their kind.
func bond(a,p)->String:return (a.home.id if a.home.has("id") else a.kind)+"/"+str(g.register.of(p).get("id",p.get_instance_id()))
func trust(a,p)->float:return clampf(faith.get(bond(a,p),known(a,p)),0.,1.)
# Somebody's file can say they go back a long way: "animals": {"corgi": 0.9}.
func known(a,p)->float:return p.identity.get("appearance",{}).get("animals",{}).get(a.kind,0.) if p.get("identity") is Dictionary else 0.
func warm(a,p,by:float):
	var k:=bond(a,p)
	faith[k]=minf(1.,faith.get(k,known(a,p))+by)
func scorn(a,p,by:float):
	var k:=bond(a,p)
	faith[k]=maxf(-1.,faith.get(k,known(a,p))-by)

# --- Making up its mind -----------------------------------------------------

# A few think in any one moment, so that a crowd of them costs no more than one.
func may_think()->bool:
	if thoughts<=0:return false
	thoughts-=1
	return true

func awake(a)->bool:return g.schedule.within(g.minutes,a.def.hours[0],a.def.hours[1])

func decide(a):
	a.cooldown=randf_range(.2,1.2)
	if a.visitor and (a.going or g.minutes>a.leaves or not awake(a) or g.weather>=3 and not a.going):return depart(a)
	# Nobody with a home to go to stays out in that.
	if g.downpour.raining and not a.visitor and not a.flies() and not covered(a.here):
		var dry:Vector2=g.downpour.cover(a.here,null,false)
		if dry.is_finite() and a.walk_to(dry):return
	if cages.homesick(a) and cages.go_home(a):return
	if a.alarm>.4:return a.rest("look_out" if a.body.has_clip("look_out") else "stand",randf_range(1.5,4.))
	if a.home.has("cells") and not allowed(a,a.here):
		if a.walk_to(stand(a,Vector2(Plan.cell_at(a.home.cells.pick_random()))+Vector2.ONE*.5)):return
	if Dance.fancies(self,a):return
	var h:Dictionary=a.def.habits
	var odds:={}
	var night:=not awake(a)
	for id in h:
		var v:float=h[id]
		match id:
			"sleep":v*=9. if night else 1.+a.tired*.02
			"visit":v*=pull(a)
			"raid":v*=(.25+a.hunger*1.3)*(.4+a.trait_("mischief")*.012)
			"wander":v*=.2 if night else 1.
			"call","howl","bark":v*=.1 if night else 1.
		if id in Company.MINE:v*=company.odds(id,a)*(.15 if night else 1.)
		if g.weather>0 and id in ["lie","groom","soar"]:v*=.3
		if a.def.get("nudge","")==id:v*=2.
		if id==a.get_meta("last",""):v*=.35
		odds[id]=maxf(0.,v)
	if food.any(func(f):return edible(f.asset,a) and f.pos.distance_to(a.global_position)<14.):odds.raid=900.
	elif a.def.has("snatches") and odds.get("raid",0.)>0. and hats.tempting(a):odds.raid=odds.raid*3.+12.
	if a.home.has("at"):
		odds.home=(70. if night else 16.) if not a.home.has("cage") else 0.
	var pick:=weighted(odds)
	a.set_meta("last",pick)
	# Nobody walks off a roof who can fly off one.
	if a.flies() and pick in ["wander","visit","raid","home"] and (a.global_position.y-g.world.ground(a.here).y>1. or pick=="home" and is_instance_valid(a.home.get("node"))):
		if pick=="home":
			var step:=doorstep(a.home.node)
			if a.global_position.distance_to(step)>.3:a.fly_to(step)
			return a.rest("sleep" if night and not a.body.has_clip("roost") else ["roost","roost","preen"].pick_random() if a.body.has_clip("roost") else ["sit","preen","stand"].pick_random(),randf_range(20.,70.),{"up":true})
		return a.fly_to(landing(a,(a.home.at if a.home.has("at") and randf()<.4 else a.here)+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(4.,14.)))
	match pick:
		"wander" when a.def.has("wide"):amble(a,randf_range(4.,12.),6)
		"graze":
			# It is always better over there.
			if randf()<.7:amble(a,randf_range(1.2,4.5),4)
			var long:Array=a.def.get("takes",{}).get("graze",[10.,40.])
			a.rest("graze",randf_range(long[0],long[1]))
		"wander":a.walk_to(stand(a,(a.home.at if a.home.has("at") and randf()<.5 else a.here)+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(2.5,11.)))
		"home":
			if a.here.distance_to(a.home.at)>.8:a.walk_to(stand(a,a.home.at))
			if is_instance_valid(a.home.get("node")):a.hop(a.home.node.global_transform*Vector3(0,a.home.get("up",a.home.node.mesh.get_aabb().size.y*.34),0))
			a.rest("sleep" if night or randf()<.5 else "lie",randf_range(60.,200.) if night else randf_range(25.,80.),{"up":true})
			a.call_(a.get_down)
		"perch":
			var up:=perch(a,15.)
			if up:a.climb_onto(up)
		"soar":
			var to:=landing(a,a.here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(10.,26.))
			var by:=[]
			for i in randi_range(2,5):by.append(a.global_position+Vector3(randf_range(-15.,15.),randf_range(5.,10.),randf_range(-15.,15.)))
			a.fly_to(to,{"by":by,"soar":true})
		"visit":go_and_see(a)
		"raid":raid(a)
		"call","screech":
			a.rest(pick,maxf(2.6,moves(a.def.body)[pick].frames/24.-.05))
			a.say("happy")
		"stretch":a.act("stretch")
		"kick":a.act("zoom_kick")
		_:
			if pick in Company.MINE:return company.do(pick,a)
			if not moves(a.def.body).get(pick,{}).get("loop",true):
				a.act(pick)
				return
			var long:Array=a.def.get("takes",{}).get(pick,[30.,90.] if pick=="sleep" else [6.,24.])
			a.rest(pick,randf_range(long[0],long[1]))
			if pick=="preen":a.call_(company.shed.bind(a))

# Somewhere else in the same field, more or less the way it is facing.
func amble(a,far:float,tries:int):
	for i in tries:
		var to:Vector2=a.here+Vector2(sin(a.rotation.y),cos(a.rotation.y)).rotated(randf_range(-.6,.6)*(1.+i*.8))*far*(1.-i*.1)
		if not allowed(a,to) or not roomy(a,to) or taken(a,to) or to.distance_to(a.here)<.8:continue
		if a.walk_to(to):return

static func weighted(odds:Dictionary)->String:
	var all:=0.
	for k in odds:all+=odds[k]
	var at:=randf()*all
	for k in odds:
		at-=odds[k]
		if at<=0.:return k
	return odds.keys()[0]

# How much it fancies company. Somebody who has not moved for a while is very interesting.
func pull(a)->float:
	var v:float=.25+a.trait_("friendly")*.014
	for p in about(a.global_position,26.):v=maxf(v,interest(a,p))
	return v

func interest(a,p)->float:
	if p==a.chaser or p==a.scared_of and a.alarm>0. or not allowed(a,p.here) or p.asleep and randf()<.5:return 0.
	var calm:float=still.get(p,{}).get("for",0.)
	var v:float=.1+maxf(0.,a.trait_("friendly"))*.012+minf(.7,calm/110.)+trust(a,p)*1.1-p.here.distance_to(a.here)*.03
	# Once it has had a look, that will do for a good while. And one or two at a time is plenty.
	v*=clampf((g.behaviour.elapsed-a.met.get(p,-INF))/240.,0.,1.)
	return v/(1.+1.6*list.filter(func(b):return b!=a and b.now.get("look")==p).size())

func go_and_see(a):
	var best=null
	var most:=.3
	for p in about(a.global_position,30.):
		var v:float=interest(a,p)*randf_range(.5,1.)
		if v>most:
			most=v
			best=p
	if best==null:return
	var near:float=maxf(a.def.nearest,a.room_for(best)*1.12+.15)
	var side:Vector2=(a.here-best.here).normalized().rotated(randf_range(-.8,.8))
	var to:=stand(a,best.here+side*near)
	if to.distance_to(a.here)>.5 and not a.walk_to(to,false,{"bold":true}):return
	a.met[best]=g.behaviour.elapsed
	a.glance(best,randf_range(2.,5.))
	a.call_(func():
		if not is_instance_valid(best):return
		var d:float=a.here.distance_to(best.here)
		var pose:String="stand"
		if a.def.get("stroke",false) and d<.75 and a.trait_("friendly")>25.:
			pose=a.def.get("greets",["rub","rub","sit","flop"]).pick_random()
			a.say("happy" if randf()<.5 else "hello")
			if best!=g.player:charm(best,a,true)
		elif a.def.family=="monkeys":
			pose=["beg","sit","sit","scratch"].pick_random()
			if randf()<.4:a.say("hello")
		elif a.def.family=="birds":pose=["stand","peck","stand","preen"].pick_random()
		else:pose="sit"
		a.rest(pose,randf_range(5.,14.),{"look":best,"bold":true} if randf()<.6 or pose=="beg" else {"bold":true})
		a.glance(best,randf_range(2.,6.)))

# --- Up to no good ----------------------------------------------------------

func edible(asset:String,a)->bool:
	var tags:Array=Cat.entries.get(asset,{}).get("tags",[])
	return asset in a.def.eats or tags.any(func(t):return t in a.def.eats)

func small(o)->bool:
	if not o.prop or not is_instance_valid(o.node) or o.node.mesh==null:return false
	var s:Vector3=o.node.mesh.get_aabb().size
	return maxf(s.x,maxf(s.y,s.z))<.46

func raid(a):
	var near:=[]
	for f in food:
		if f.pos.distance_to(a.global_position)<14. and edible(f.asset,a) and not f.has("who"):near.append([f.pos.distance_to(a.global_position)*.3,"scrap",f])
	for r in g.mess.items.values():
		if r.kind in LITTER and is_instance_valid(r.node) and r.at.distance_to(a.here)<15. and allowed(a,r.at) and about(r.node.global_position,1.2).is_empty():near.append([r.at.distance_to(a.here)+3.,"litter",r])
	if a.holding().is_empty() and a.def.steals:
		for o in g.world.objects.values():
			if not o.prop or o.at.distance_to(a.here)>16. or not allowed(a,o.at) or not (small(o) if a.def.family!="monkeys" else is_instance_valid(o.node) and Creature.way({"asset":o.f.model,"variant":o.f.get("variant","")})):continue
			if not ("small" in a.def.steals and a.def.family=="monkeys" or edible(o.f.model,a)):continue
			near.append([o.at.distance_to(a.here)+randf()*6.-(5. if edible(o.f.model,a) else 0.),"prop",o])
		if a.def.family=="birds":
			for p in about(a.global_position,22.):
				if p.held and edible(p.held.asset,a) and not p.job and not p.action and p!=g.player and allowed(a,p.here):near.append([p.here.distance_to(a.here)*.4+randf()*9.,"snatch",p])
	if a.def.family=="monkeys":
		for o in g.mess.bins:
			if is_instance_valid(o.node) and o.at.distance_to(a.here)<16. and allowed(a,o.at) and g.mess.state.fill.get(o.f.id,0)>0:near.append([o.at.distance_to(a.here)+7.,"bin",o])
	# A hat is a great temptation to anything with hands.
	for t in hats.tempting(a):near.append([t[0].here.distance_to(a.here)*.5+randf()*12.-a.trait_("mischief")*.03,"hat",t])
	near.sort_custom(func(x,y):return x[0]<y[0])
	for x in near.slice(0,3):
		if call(x[1],a,x[2]):return

# Over to something on the ground or on a table. False if there is no way there.
func reach(a,at:Vector3)->bool:
	var q:=Vector2(at.x,at.z)
	var up:float=at.y-g.world.ground(q).y
	if a.flies() and (q.distance_to(a.here)>5. or up>.3):
		a.fly_to(at)
		return true
	if up>a.def.jumps:return false
	var beside:=stand(a,q+(a.here-q).normalized()*(.24 if up<.3 else .5))
	if beside.distance_to(q)>1.3:return false
	if beside.distance_to(a.here)>.3 and not a.walk_to(beside,randf()<.35):return false
	if up>.75 or a.def.family=="four legs" and up>.3:a.hop(at+Vector3(randf_range(-.08,.08),0,randf_range(-.08,.08)))
	return true

func hat(a,t:Array)->bool:return hats.snatch(a,t[0],t[1])

func scrap(a,f:Dictionary)->bool:
	if not reach(a,f.pos):return false
	f.who=a
	a.call_(func():
		if not food.has(f):return
		if a.global_position.distance_to(f.pos)>1.1:
			f.erase("who")
			return
		if a.def.family=="monkeys":
			a.act("pick_up",func():
				if not food.has(f):return
				food.erase(f)
				var n:Node3D=f.node
				if is_instance_valid(n):n.queue_free()
				# What it had already stays where it is.
				var kept:Dictionary=a.holding()
				if kept and kept.has("kept"):kept=kept.kept
				a.take(picture(f.asset),{"asset":f.asset,"gone":true,"kept":kept} if kept else {"asset":f.asset,"gone":true})
				a.rest("eat",randf_range(4.,8.),{"bold":true})
				a.call_(func():
					a.finish()
					fed(a,f)))
		else:
			a.rest("peck" if a.def.family=="birds" else "eat",2.6)
			a.call_(func():
				if not food.has(f):return
				food.erase(f)
				if is_instance_valid(f.node):f.node.queue_free()
				fed(a,f)))
	return true

func fed(a,f:Dictionary):
	a.hunger=0.
	a.say("fed")
	count.fed+=1
	var p=f.get("by")
	if not is_instance_valid(p):return
	hats.paid(a,p)
	warm(a,p,.24)
	remember(p,a,"fed")
	if p.mind and p!=g.player:g.feelings.moment(p,"positive","fed "+a.name_(),"",topic(a))

func litter(a,r:Dictionary)->bool:
	if not reach(a,r.node.global_position):return false
	a.call_(func():
		if not g.mess.items.has(r.id) or a.here.distance_to(r.at)>1.1:return
		a.rest("peck" if a.def.family=="birds" else "eat" if a.def.family=="four legs" else "sit",3.)
		a.call_(func():
			if g.mess.items.has(r.id):
				if r.kind=="Dirty plate":pass
				else:g.mess.remove(r)
			a.hunger=maxf(0.,a.hunger-.5)
			a.get_down()))
	return true

func prop(a,o)->bool:
	var at:Vector3=o.node.global_position
	if not reach(a,at):return false
	a.call_(func():
		if not g.world.objects.has(o.f.id) or a.here.distance_to(o.at)>1.2:return
		var high:bool=o.node.global_position.y-a.global_position.y>.3
		var grab:=func():
			if not g.world.objects.has(o.f.id):return
			var what:=thing(o)
			g.world.remove_prop(o)
			a.take(likeness(what),what)
			hats.taken(a,what)
			a.pest=minf(1.,a.pest+.4)
			count.stolen+=1
			g.note("%s has made off with %s"%[a.name_().capitalize(),"the "+str(what.name).to_lower()])
			run_off(a)
		if a.def.family=="monkeys":a.act("take" if high else "pick_up",grab)
		else:
			a.rest("peck",.5)
			a.call_(grab))
	return true

# Away from everybody with it. Eat it if it is food, and otherwise find out how far it goes.
func run_off(a):
	var from:Vector2=a.here
	a.get_down()
	var to:=stand(a,from+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(5.,9.))
	if a.flies():a.fly_to(landing(a,to,true))
	else:a.walk_to(to,true)
	var what:Dictionary=a.holding()
	if edible(what.get("asset",""),a):
		a.rest("eat" if a.def.family!="birds" else "peck",randf_range(6.,11.))
		a.call_(func():
			if a.holding().is_empty():return
			a.holding().gone=true
			a.drop_it()
			a.hunger=0.
			a.say("fed"))
	elif a.def.family=="monkeys":
		var fun:Array=a.body.amusements()
		a.rest(fun[0] if fun else "sit",randf_range(6.,12.))
		if randf()<.35:a.rest("look_out",3.)
		# It suits them. They might keep it on for a while.
		if a.body.loads and not a.body.loads.has("mouth") and not a.body.loads.has("arm") and randf()<.7:
			later.append([g.behaviour.elapsed+randf_range(50.,120.),func():if is_instance_valid(a) and a.holding()==what:a.drop_it()])
			return
		a.next({"do":"act","clip":"throw","then":Callable(),"release":throw_it.bind(a)})
		a.call_(func():a.say("happy"))
	else:a.call_(a.drop_it)

func throw_it(a):
	var what:Dictionary=a.holding()
	if what.is_empty():return
	carried.erase(a)
	a.empty_hands()
	var way_:Vector2=Vector2(sin(a.rotation.y),cos(a.rotation.y)).rotated(randf_range(-.5,.5))
	var to:Vector2=g.world.routes.safe(a.here+way_*randf_range(2.5,5.5))
	a.pest=minf(1.,a.pest+.25)
	count.thrown+=1
	toss(likeness(what),a.body.joint("hand_R"),g.world.ground(to),1.1,func():
		put_back(what,g.world.ground(to))
		# It is only ever a surprise.
		for p in about(g.world.ground(to),1.6):
			if p!=g.player and p.mind and not p.asleep and not p.job and not p.action:
				g.speech.say(p,["Did that monkey just throw something?","Oi!","That nearly had my eye out!"].pick_random(),2.6)
				blame(p,a))

func bin(a,o)->bool:
	if not reach(a,Vector3(o.at.x,g.world.ground(o.at).y,o.at.y)):return false
	a.call_(func():
		if not is_instance_valid(o.node) or a.here.distance_to(o.at)>1.4 or g.mess.state.fill.get(o.f.id,0)<=0:return
		for i in mini(3,int(g.mess.state.fill[o.f.id])):
			a.act("take",Callable(),{"release":func():pass})
			a.call_(func():
				if not is_instance_valid(o.node) or g.mess.state.fill.get(o.f.id,0)<=0:return
				g.mess.fill(o,-1)
				count.rubbish+=1
				a.pest=minf(1.,a.pest+.18)
				var to:Vector2=g.world.routes.safe(a.here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(.8,2.2))
				var sort:String=["Wrapper","Can","Newspaper"].pick_random()
				toss(picture("leftovers",sort,"Default"),a.global_position+Vector3.UP*.4,g.world.ground(to),.7,func():g.mess.add(sort,g.world.ground(to)+Vector3.UP*.01)))
		a.rest("eat",3.))
	return true

func snatch(a,p)->bool:
	a.fly_to(p.global_position+Vector3.UP*1.5,{"daring":true})
	a.call_(func():
		if is_instance_valid(p) and a.global_position.distance_to(p.global_position+Vector3.UP*1.3)<1.6 and p.held and edible(p.held.asset,a) and not p.job and not p.action:
			var what:={"asset":p.held.asset,"variant":p.held.variant,"state":p.held.state,"gone":true,"name":p.held.asset}
			var called:String=Cat.entries.get(what.asset,{}).get("title",what.asset).to_lower()
			p.remove_held()
			if p.mind:
				if p.mind.meal==what.asset:p.mind.meal=""
				if p.mind.drink==what.asset:p.mind.drink=""
			a.take(picture(what.asset,what.variant,what.state),what)
			a.pest=minf(1.,a.pest+.6)
			count.snatched+=1
			g.speech.say(p,["My %s!"%called,"Come back with that!","You thieving…!","I was eating that!"].pick_random(),3.)
			if p.mind:g.feelings.moment(p,"negative","%s stole their %s"%[a.name_(),called],"",topic(a))
			scorn(a,p,.1)
			remember(p,a,"robbed")
		run_off(a))
	return true

func picture(asset:String,variant:="",state:="")->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=Cat.mesh(Cat.appearance({"model":asset,"variant":variant,"state":state}))
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

# The very one, if it came off somebody.
func likeness(what:Dictionary)->MeshInstance3D:
	var n:=picture(what.asset,what.get("variant",""),what.get("state",""))
	if what.has("mesh"):n.mesh=what.mesh
	return n

# What a prop is, as something to make off with.
static func thing(o)->Dictionary:
	if o.node.has_meta("what"):return o.node.get_meta("what").duplicate()
	return {"asset":o.f.model,"variant":o.f.get("variant",""),"state":o.f.get("state",""),"name":o.f.get("name","")}

func put_back(what:Dictionary,at:Vector3):
	lay(what,g.world.ground(g.world.routes.safe(Vector2(at.x,at.z))))

# On the ground just here. Its owner will want it, unless told otherwise.
func lay(what:Dictionary,at:Vector3,wanted:=true):
	var kit:Dictionary=Cat.entries.get(what.asset,{})
	if kit.is_empty():return null
	var variant:String=what.get("variant","")
	if not kit.variants.has(variant):variant=kit.variants.keys()[0]
	var state:String=what.get("state","")
	var o=g.world.drop({"asset":what.asset,"variant":variant,"state":state if kit.variants[variant].has(state) else kit.variants[variant].keys()[0]},at)
	if o and what.has("of"):
		if what.has("mesh"):o.node.mesh=what.mesh
		var whose:=what.duplicate()
		o.node.set_meta("what",whose)
		if wanted and is_instance_valid(what.of) and what.of!=g.player:hats.dropped(whose,o)
	return o

func toss(node:Node3D,from:Vector3,to:Vector3,high:float,then:=Callable()):
	g.world.add_child(node)
	node.global_position=from
	thrown.append({"node":node,"from":from,"to":to,"high":high,"t":0.,"long":clampf(.35+from.distance_to(to)*.11,.45,1.2),"then":then})

# --- People -----------------------------------------------------------------

# Something to tell somebody about. The best of the day is kept, and it is stale by tomorrow.
const BEST=["saw","shooed","photo","fed","frightened","stroked","played","robbed","hat"]
func remember(p,a,did:String):
	if p==g.player or not p.mind:return
	var r:Dictionary=g.register.of(p)
	if r.is_empty():return
	var old:Dictionary=memory(r)
	if old and BEST.find(old.did)>BEST.find(did):return
	var own:String=did+"/"+a.kind
	var line:Dictionary=voice.pick(own if voice.has(own) and randf()<.65 else did,r)
	if line.is_empty():return
	r.beast={"what":a.title if a.title else a.def.shown_as,"kind":a.kind,"did":did,"antic":line.text.replace("{beast}",a.title if a.title else a.def.shown_as),"sticker":a.def.sticker,"at":g.minutes}
	if did!="saw" and randf()<.5:g.talk.jot(r,"animal","write beast",{"beast":r.beast.what,"antic":r.beast.antic,"place":g.behaviour.place(p.here)},{"beast":a.def.sticker})

func memory(r:Dictionary)->Dictionary:
	var b:Dictionary=r.get("beast",{})
	return b if b and g.minutes-b.at<600. else {}

func topic(a)->Dictionary:return {"topic":"animal","what":a.title if a.title else a.def.shown_as}

# What somebody makes of it: [how much they like it, how much it frightens them].
func feel(p,a)->Array:
	var t:Dictionary=p.mind.get("traits",{})
	# One person in nine cannot be doing with this sort of animal at all, and never could.
	var phobia:bool=hash([p.identity.name,a.kind])%9==0
	var like:float=(a.trait_("cute")-40.)*.6+a.trait_("majestic")*.25+(t.get("adventure",50)-50)*.35+(t.get("pleasant",50)-50)*.35+(t.get("fun",50)-50)*.15-a.pest*45.-a.def.nuisance*.5-(t.get("tidiness",50)-50)*.15-(70. if phobia else 0.)
	var fright:float=a.trait_("scary")*1.1+(58. if phobia else 0.)-(t.get("adventure",50)-50)*.6-20.
	return [like+randf_range(-16.,16.),fright+randf_range(-8.,8.)]

func notice():
	for a in list:
		if a.pen!=null or a.now.get("do","")=="fly" or a.going and a.chaser==null:continue
		for p in about(a.global_position,7.5):
			if p==g.player or p.asleep or not p.mind or p==a.chaser or p.mind.has("chasing"):continue
			var seen:Dictionary=p.mind.get_or_add("beasts",{})
			if g.minutes-seen.get(a.kind,-INF)<(35. if a.pest<.35 else 14.):continue
			if g.world.routes.walled(p.here,a.here) or randf()<.45:continue
			seen[a.kind]=g.minutes
			react(p,a)

func react(p,a):
	var f:=feel(p,a)
	p.mind.gaze={"at":a.here,"until":g.minutes+1.6}
	if f[1]>36.:return scare(p,a)
	if f[0]<-12.:
		count.minded+=1
		return blame(p,a)
	if p.mind.has("shift"):return
	if f[0]>13.:
		count.liked+=1
		if randf()<.4:g.speech.say(p,(FOND.any).pick_random(),2.2)
		remember(p,a,"saw")
		g.feelings.moment(p,"positive","saw "+a.name_(),"",topic(a))
		charm(p,a)

func idle(p)->bool:return p!=g.player and p.mind and p.orders=="Explore" and not p.job and not p.order and not p.action and not p.asleep and not p.swim.phase and not p.mind.visit and not p.mind.has("shift") and not p.mind.has("chasing") and not p.chat and not g.events.has(p) and not g.trips.has(p) and not g.commute.busy(p) and not g.talk.outings.busy(p) and not g.mischief.busy(p) and not g.romance.holds(p) and not g.pastimes.changing.has(p) and p.held.is_empty()

# Goes over for a closer look, one way or another.
func charm(p,a,close:=false):
	if p==g.player or p.mind.has("creature") or p.mind.has("shift") or p.asleep or p.mind.needs.has("toilet"):return
	var t:Dictionary=p.mind.get("traits",{})
	var odds:={"look":25.,"photo":22.+t.get("adventure",50)*.2}
	if a.def.get("stroke",false):odds.stroke=60. if close else 34.+a.trait_("friendly")*.3
	if a.def.has("fetches") and not a.aloft():odds.fetch=30.+t.get("fun",50)*.4
	if a.def.eats.has(a.def.get("treat","peanut")) or a.kind=="gull" and t.get("fun",50)>55:odds.feed=34.+t.get("pleasant",50)*.25
	p.mind.creature={"who":a,"want":weighted(odds),"until":g.behaviour.elapsed+110.,"stage":"go","tries":0}

func scare(p,a):
	count.scared+=1
	g.speech.say(p,FRIGHT.pick_random(),2.6)
	remember(p,a,"frightened")
	g.feelings.moment(p,"negative","frightened by "+a.name_(),"",topic(a))
	if idle(p) and not p.mind.has("flow"):
		p.halt()
		p.stride=1.9
		var away:Vector2=(p.here-a.here).normalized()
		p.go(g.world.routes.safe(p.here+away.rotated(randf_range(-.6,.6))*randf_range(6.,10.)),1.6)
		p.mind.why="Getting away from "+a.name_()
		later.append([g.behaviour.elapsed+3.5,func():if is_instance_valid(p):p.stride=1.])
	if randf()<.6:call_out(a,p)

func blame(p,a):
	if idle(p) and p.here.distance_to(a.here)<5.:shoo(p,a)
	elif randf()<.3:g.speech.say(p,["Shoo!","Horrible thing.","Who let that in?"].pick_random(),2.)
	if a.pest>.2:g.feelings.moment(p,"negative","pestered by "+a.name_(),"",topic(a))
	if a.pest>.35 or randf()<.25:call_out(a,p)

func turn_to(p,a):
	var way_:Vector2=a.here-p.here
	if way_:p.rotation.y=atan2(way_.x,way_.y)

func gesture(p,clip:String)->bool:
	var c:Dictionary=g.clip(p.styles,"prop",clip)
	if c.is_empty() or p.action or p.job:return false
	p.halt()
	p.action=c.duplicate(true)
	p.clock=0.
	return true

func shoo(p,a):
	turn_to(p,a)
	if not gesture(p,"shoo_away"):return
	count.shooed+=1
	g.speech.say(p,SHOO.pick_random(),2.)
	scorn(a,p,.3)
	remember(p,a,"shooed")
	later.append([g.behaviour.elapsed+.5,func():if is_instance_valid(a) and a in list and a.here.distance_to(p.here)<6.:a.flee(p)])

func stroke(p,a)->bool:
	if not is_instance_valid(a) or a.here.distance_to(p.here)>1.5 or a.aloft() or a.hunting():return false
	turn_to(p,a)
	# However this sort of animal likes it done, and what it does about it.
	var ways:Dictionary=a.def.get("fuss",{"stroke_the_cat":"rub"})
	var how:String=ways.keys().filter(func(k):return not g.clip(p.styles,"prop",k).is_empty()).pick_random()
	if not gesture(p,how):return false
	var long:float=g.clip(p.styles,"prop",how).frames/24.
	a.clear()
	if not a.def.has("wide"):
		var mine:String=ways[how]
		var ahead:Vector2=Vector2(sin(p.rotation.y),cos(p.rotation.y))
		a.next({"do":"go","path":PackedVector2Array([p.here+ahead*(.5 if mine in ["rub","flop"] else .30+a.def.get("tall",.5)*.46)]),"at":0,"run":false,"bold":true})
		a.rest(mine,long-.9,{"bold":true,("side" if mine in ["rub","flop"] else "look"):p})
	else:a.rest(ways[how],long,{"bold":true})
	a.glance(p,5.)
	a.say("happy")
	count.stroked+=1
	warm(a,p,.18)
	remember(p,a,"stroked")
	if p.mind and p!=g.player:
		if randf()<.5:g.speech.say(p,a.def.get("fond",FOND.cat).pick_random(),2.4)
		g.feelings.moment(p,"strong positive" if p.mind.get("traits",{}).get("pleasant",50)>60 else "positive","stroked "+a.name_(),"",topic(a))
	return true

func feed(p,a)->bool:
	if not is_instance_valid(a):return false
	turn_to(p,a)
	if not gesture(p,"throw_a_peanut"):return false
	var short:Vector2=a.here+(p.here-a.here).normalized()*minf(.7,a.here.distance_to(p.here)*.3)
	var to:Vector3=g.world.ground(g.world.routes.safe(short))
	var treat:String=a.def.get("treat","peanut")
	later.append([g.behaviour.elapsed+.85,func():
		if not is_instance_valid(p):return
		toss(picture(treat),p.position+p.basis.z*.4+Vector3.UP*1.25,to,.8,func():
			var n:=picture(treat)
			g.world.add_child(n)
			n.position=to
			food.append({"node":n,"pos":to,"asset":treat,"by":p,"until":g.behaviour.elapsed+90.})
			if is_instance_valid(a) and a in list and not a.now.get("scared",false):
				a.clear()
				if not edible(treat,a) or not scrap(a,food[-1]):a.cooldown=0.)])
	return true

func snap(p,a)->bool:
	turn_to(p,a)
	if not gesture(p,"take_a_photo"):return false
	count.photos+=1
	remember(p,a,"photo")
	return true

# It is the other side of something, and nobody goes all that way round for a look.
func round_about(p,d:float)->bool:
	var long:=0.
	var at:Vector2=p.here
	for q in p.path:
		long+=at.distance_to(q)
		at=q
	if long<d*2.2+7.:return false
	p.halt()
	return true

# Somebody free, who has taken an interest. True while that is what they are doing.
func step(p)->bool:
	if hats.step(p):return true
	if not p.mind.has("creature"):return false
	var c:Dictionary=p.mind.creature
	var a=c.who
	var over:bool=not is_instance_valid(a) or a not in list or g.behaviour.elapsed>c.until or p.mind.has("shift") or p.mind.needs.has("toilet")
	if c.stage=="fetch":
		# As long as there is a ball somewhere.
		if not over and g.behaviour.elapsed<c.since+45. and (company.playing(a) or g.behaviour.elapsed<c.since+3. or not p.action.is_empty()):
			p.cooldown=.3
			if company.playing(a):c.since=maxf(c.since,g.behaviour.elapsed-20.)
			if p.action.is_empty():turn_to(p,a)
			return true
		c.stage="done"
	if over or c.stage=="done" or a.going or a.hunting() or a.now.get("do","")=="fly":
		p.mind.erase("creature")
		p.stride=1.
		if not over and c.stage=="go" and p.mind:g.behaviour.log_event(p,"It didn't wait for them")
		return false
	# Whatever they were in the middle of comes first.
	if not idle(p):return false
	p.cooldown=.25
	if c.want=="stroke" and a.def.has("wide"):
		# Beside the neck of it, on whichever side they came from.
		var ahead:Vector2=Vector2(sin(a.rotation.y),cos(a.rotation.y))
		var side:Vector2=ahead.orthogonal()*(1. if (p.here-a.here).dot(ahead.orthogonal())>=0. else -1.)
		var l:Array=lie_of(a)
		var by:Vector2=a.here+ahead*l[1].distance_to(a.here)*.42
		if p.here.distance_to(by+side*(a.def.wide*.24+.46))>.3:
			c.tries+=1
			if c.tries>7 or p.here.distance_to(by)<.5:c.stage="done"
			p.stride=.62
			p.mind.why="Making friends with "+a.name_()
			if not p.go(g.world.routes.safe(by+side*(a.def.wide*.24+.46)),.3) or round_about(p,p.here.distance_to(a.here)):c.stage="done"
			elif p.here.distance_to(a.here)<12. and not a.now.get("scared",false) and not a.now.has("patient"):
				a.clear()
				a.rest("stand",9.,{"bold":true,"patient":true})
			return true
		p.stride=1.
		c.stage="done"
		if stroke(p,a):p.rotation.y=atan2(-side.x,-side.y)
		return true
	var near:float={"stroke":.85,"feed":4.4,"photo":5.,"look":3.4,"fetch":4.5}[c.want]
	near=maxf(near,0. if c.want=="stroke" else a.room_for(p)*1.05)
	var d:float=p.here.distance_to(a.here)
	if c.want in ["stroke","fetch"] and not c.has("called") and d>4.5 and call_over(p,a):
		c.called=g.behaviour.elapsed
		return true
	if c.has("called") and d>near+.35 and a.now.get("do","")=="go" and g.behaviour.elapsed<c.called+14.:return true
	if d>near+.35 or c.want=="stroke" and a.aloft():
		c.tries+=1
		if c.tries>7:
			c.stage="done"
			return true
		p.stride=.62        # nice and slow
		p.mind.why="Making friends with "+a.name_() if c.want=="stroke" else "Going for a look at "+a.name_()
		var to:Vector2=a.here+(p.here-a.here).normalized()*(near-.1)
		if not p.go(g.world.routes.safe(to),.5) or round_about(p,d):c.stage="done"
		elif c.want=="stroke" and d<6. and not a.now.get("scared",false) and a.room_for(p)<1.4 and a.now.get("look")!=p and a.now.get("do","") not in ["hop","fly","climb"]:
			# It has seen this before. It knows what comes next, and waits for it.
			a.clear()
			a.get_down()
			a.rest("sit",9.,{"look":p,"bold":true})
			a.glance(p,6.)
		return true
	p.stride=1.
	c.stage="done"
	match c.want:
		"stroke":stroke(p,a)
		"feed":feed(p,a)
		"fetch":
			if company.fetch(p,a):
				c.stage="fetch"
				c.since=g.behaviour.elapsed
		"photo":snap(p,a)
		_:
			turn_to(p,a)
			gesture(p,["admire_view","point_out","peer_in"].pick_random())
	p.mind.why={"stroke":"Stroking ","feed":"Feeding ","photo":"Taking a picture of ","look":"Watching ","fetch":"Playing with "}[c.want]+a.name_()
	g.behaviour.log_event(p,p.mind.why)
	return true

# --- On purpose -------------------------------------------------------------

# One of these that would like to be played with, for a chain with a Creature step. call_over is for
# one that belongs to somebody and is a good way off.
func willing(p,want:String,kinds:PackedStringArray,far:=34.)->Array:
	var out:=list.filter(func(a):
		if a.pen!=null or a.going or a.hunting() or a.pest>.2 or a.aloft() or a.now.get("do","") in ["fly","hop"] or company.playing(a):return false
		if kinds and a.kind not in kinds or a.here.distance_to(p.here)>far:return false
		if want=="fetch" and not a.def.has("fetches") or want=="stroke" and not a.def.get("stroke",false):return false
		if g.people.any(func(q):return q!=p and q.mind and q.mind.has("creature") and q.mind.creature.who==a):return false
		return not a.def.has("wide") or g.world.routes.nearest(a.here,1.6)!=g.world.routes.INVALID and allowed(a,a.here))
	out.sort_custom(func(a,b):return a.here.distance_to(p.here)<b.here.distance_to(p.here))
	return out

func play(p,want:String,kinds:PackedStringArray)->bool:
	var some:=willing(p,want,kinds)
	if some.is_empty():return false
	var a=some[0]
	p.mind.creature={"who":a,"want":want,"until":g.behaviour.elapsed+120.,"stage":"go","tries":0}
	return true

# It comes if it is called, if it is the sort that does.
func call_over(p,a)->bool:
	if not a.def.has("fetches") or a.hunting() or a.pen!=null or a.now.get("scared",false):return false
	a.clear()
	a.get_down()
	if not a.walk_to(stand(a,p.here+(a.here-p.here).normalized()*1.3),true,{"bold":true}):return false
	a.rest("hello" if a.body.has_clip("hello") else "sit",7.,{"look":p,"bold":true})
	turn_to(p,a)
	gesture(p,"call_it_back")
	g.speech.say(p,["Here, "+a.title+"!" if a.title else "Here, boy!","Come on, then!","Who's a good dog?"].pick_random(),2.)
	return true

# --- Sent for ---------------------------------------------------------------

static func handles(job:Dictionary)->String:
	for id in job.get("tasks",{}):
		var t:Dictionary=job.tasks[id]
		if t.lane=="Reactive" and t.enabled and t.weight>0 and t.get("request","")=="animal":return id
	return ""

func call_out(a,by):
	if a.pen!=null or a.home.has("id") and a.loose==-INF or a.home.has("area") and allowed(a,a.here) or a.going or calls.any(func(c):return c.who==a):return
	var hands:Array=g.people.filter(func(p):return p.floor_id==g.map_id and p.mind and p.mind.has("shift") and handles(p.mind.shift.job))
	var below:Array=g.register.records.values().filter(func(r):return r.where=="below" and r.has("saved") and r.saved.get("work",{}).get("floor","")==g.map_id and handles(g.shifts.Jobs.resolve(g.shifts.definitions,g.shifts.definitions.get(r.saved.work.job,{}))) and g.schedule.due(r)) if hands.is_empty() else []
	if hands.is_empty() and below.is_empty():return
	for r in below.slice(0,1):r.back=minf(r.back,g.minutes+.6)
	count.called+=1
	var c:={"who":a,"by":by,"worker":null,"since":g.behaviour.elapsed,"shout":0.,"ticket":g.orders.issue("animal",by.identity.name if by else "Somebody",a.here,a.here)}
	calls.append(c)
	if by:g.speech.say(by,HELP.pick_random(),2.8)
	g.note("Maintenance wanted · "+a.name_())

func pick_worker(c:Dictionary):
	var best=null
	for p in g.people:
		if p==g.player or p.floor_id!=g.map_id or not p.mind or not p.mind.has("shift") or p.mind.has("chasing") or p.orders!="Explore" or p.asleep or not handles(p.mind.shift.job):continue
		if best==null or p.here.distance_to(c.who.here)<best.here.distance_to(c.who.here):best=p
	if best==null:return
	# Whatever it was, it can wait.
	if best.job:
		if best.job.leader==best and not best.job.leaving:best.job.cancel()
		return
	if best.order or best.swim.phase:return
	g.maintenance.cancel(best)
	best.mind.erase("flow")
	best.action={}
	best.mind.chasing=c.who
	best.direct("Delivery")
	if g.repairs.box(best).held:g.repairs.put_down(best)
	c.worker=best
	c.task=handles(best.mind.shift.job)
	best.mind.why="Seeing off "+c.who.name_()
	g.behaviour.log_event(best,best.mind.why)
	g.orders.progress(c.ticket,"On the way",best)

func stand_down(c:Dictionary,done:=false):
	var w=c.worker
	if c.ticket:g.orders.progress(c.ticket,"Seen off" if done else "Cancelled",w if is_instance_valid(w) else null,true)
	if is_instance_valid(c.who):c.who.chaser=null
	if not is_instance_valid(w) or not w.mind:return
	w.mind.erase("chasing")
	w.stride=1.
	if w.orders=="Delivery":w.direct("Explore")
	w.cooldown=.8
	if done:
		count.chased+=1
		g.speech.say(w,DONE.pick_random(),2.8)
		if w.mind.has("shift"):g.shifts.record(g,w,"Reactive",g.behaviour.paths.library.get(c.get("task",""),{}).get("name","See off an animal"))
		gesture(w,"shoo_away")

func chase(dt:float):
	for c in calls.duplicate():
		var a=c.who
		if not is_instance_valid(a) or a not in list:
			calls.erase(c)
			stand_down(c,c.worker!=null)
			continue
		var w=c.worker
		if w==null:
			pick_worker(c)
			if g.behaviour.elapsed-c.since>150.:
				calls.erase(c)
				stand_down(c)
			continue
		if not is_instance_valid(w) or w==g.player or w.orders!="Delivery" or not w.mind.has("shift"):
			c.worker=null
			if is_instance_valid(w) and w.mind:
				w.mind.erase("chasing")
				w.stride=1.
			a.chaser=null
			continue
		var d:float=w.here.distance_to(a.here)
		w.stride=2.15
		if d<11.:
			a.chaser=w
			c.shout-=dt
			if c.shout<=0.:
				c.shout=randf_range(4.,8.)
				g.speech.say(w,CHASE.pick_random(),1.9)
		if a.tired>26. or a.going:
			if not a.going:depart(a) if a.visitor else a.flee(w)
			# Far enough. Honour is satisfied.
			if d>13. or a.tired>70. or not a.visitor and a.tired>34.:
				calls.erase(c)
				stand_down(c,true)
				continue
		# Close enough to wave his arms at. What he would do with it if he caught it has never come up.
		if d<1.7:
			if w.moving():w.halt()
			turn_to(w,a)
			continue
		if not w.moving() or w.path[-1].distance_to(a.here)>2.2:
			if not w.go(g.world.routes.safe(a.here),1.6) and d>2.5:a.tired+=1.

# --- Every moment -----------------------------------------------------------

# Whatever has been thrown and has not come down yet.
func airborne(dt:float):
	for i in range(thrown.size()-1,-1,-1):
		var t:Dictionary=thrown[i]
		t.t+=dt/t.long
		if not is_instance_valid(t.node):thrown.remove_at(i)
		elif t.t>=1.:
			thrown.remove_at(i)
			t.node.queue_free()
			if t.then.is_valid():t.then.call()
		else:
			t.node.global_position=t.from.lerp(t.to,t.t)+Vector3.UP*sin(t.t*PI)*t.high
			t.node.rotation+=Vector3(5.,3.,0)*dt

func tick(dt:float):
	for p in g.local_cast():
		var s:Dictionary=still.get_or_add(p,{"at":p.here,"for":0.,"pace":0.})
		var pace:float=p.here.distance_to(s.at)/maxf(dt,.0001)
		s.pace=lerpf(s.pace,pace,minf(1.,dt*8.))
		s.at=p.here
		if pace>.25:s.for=maxf(0.,s.for-dt*40.) if pace<6. else 0.
		else:s.for+=dt
	for i in range(later.size()-1,-1,-1):
		if later[i][0]<=g.behaviour.elapsed:
			var do:Callable=later[i][1]
			later.remove_at(i)
			do.call()
	airborne(dt)
	company.tick()
	smell(dt)
	thoughts=2
	var eye:Vector3=g.cam.global_position
	# They belong to the map, and go with it.
	list.assign(list.filter(func(a):return is_instance_valid(a)))
	elbow_room()
	for a in list.duplicate():
		if a not in list:continue
		var far:float=eye.distance_to(a.global_position)
		a.body.detail(0 if far<6.+a.def.get("wide",0.)*9. else 1)
		a.tick(dt,far<75. and (far<4. or g.cam.is_position_in_frustum(a.global_position+Vector3.UP*.2)))
	# Never right on top of it, however it doubles back.
	for c in calls:
		if is_instance_valid(c.worker) and is_instance_valid(c.who) and c.worker.moving() and c.worker.here.distance_to(c.who.here)<1.4:c.worker.halt()
	wait-=dt
	if wait>0.:return
	wait=.35
	chase(.35)
	hats.tick()
	notice_in-=.35
	if notice_in<=0.:
		notice_in=.7
		notice()
	for f in food.duplicate():
		if g.behaviour.elapsed>f.until or not is_instance_valid(f.node):
			food.erase(f)
			if is_instance_valid(f.node):f.node.queue_free()
	for p in still.keys():if not is_instance_valid(p):still.erase(p)
	for id in due:
		if g.minutes<due[id]:continue
		var d:Dictionary=species[id]
		var rate:float=maxf(.05,d.visits*chance(id))
		# Word gets round when there is somebody sitting quietly.
		due[id]=g.minutes+randf_range(.5,1.5)*(d.hours[1]-d.hours[0])/rate*(.8 if still.get(g.player,{}).get("for",0.)>60. else 1.)
		if not g.schedule.within(g.minutes,d.hours[0],d.hours[1]) or g.weather>=2 or chance(id)<=0. or list.filter(func(a):return a.kind==id and a.visitor).size()>=d.group[1]*2:continue
		visit(id)

# --- Heard and smelt --------------------------------------------------------

# Everybody that way looks round. about is whatever set it off.
func heard(a,far:float,about_=null):
	for p in about(a.global_position,far*.7):
		if p!=g.player and p.mind and not p.asleep and randf()<.8:p.mind.gaze={"at":a.here,"until":g.minutes+1.2}
	cried.emit(a,far,about_)

const FRESH:=60.         # seconds that anybody can still tell
# Where whatever is being hunted has been, a step at a time.
func smell(dt:float):
	if quarry.is_empty():return
	sniffing-=dt
	if sniffing>0.:return
	sniffing=.2
	for q in quarry:
		if not is_instance_valid(q) or q.wet:continue
		var been:Array=scent.get_or_add(q,[])
		if q.global_position.y-g.world.ground(q.here).y<.9 and (been.is_empty() or been[-1][0].distance_to(q.here)>.45):been.append([q.here,g.behaviour.elapsed])
		# Heavy rain washes it away nearly as fast as it is made.
		while been and g.behaviour.elapsed-been[0][1]>(FRESH if not g.downpour.raining else 4.):been.pop_front()

# --- The player -------------------------------------------------------------

func offers(p)->Array:
	var out:=[]
	var shut:Dictionary=cages.near(p.global_position+Vector3.UP*.7,1.2)
	if shut:out.append(["Open it","animal",shut,"open"])
	for a in list:
		if not is_instance_valid(a) or a.pen!=null:continue
		var d:float=a.here.distance_to(p.here)
		if d>6. or a.now.get("do","")=="fly":continue
		if a.def.get("stroke",false) and d<1.5 and not a.aloft():out.append(["Stroke "+a.name_(),"animal",a,"stroke"])
		if a.def.has("fetches") and d<5.5 and not a.aloft() and not company.playing(a):out.append(["Throw the ball for "+a.name_(),"animal",a,"fetch"])
		if d<5.5:out.append(["Throw %s a %s"%[a.name_(),Cat.entries.get(a.def.get("treat","peanut"),{}).get("title","peanut").to_lower()],"animal",a,"feed"])
		out.append(["Shoo "+a.name_()+" away","animal",a,"shoo"])
	return out.slice(0,6)

func answer(p,a,what:String):
	if what=="open":return cages.open(a,p)
	if not is_instance_valid(a) or a not in list or p.job or p.action:return
	match what:
		"stroke":stroke(p,a)
		"feed":feed(p,a)
		"fetch":company.fetch(p,a)
		"shoo":shoo(p,a)
