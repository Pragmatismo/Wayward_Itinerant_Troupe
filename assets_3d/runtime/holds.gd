extends RefCounted
## Where a small creature can hold on: thin bars and the tops of things to run along, edges to
## hang from, and what can be scrambled up. All of it is worked out from the models and the map,
## so nothing has to be marked. See guides/holds.md.
##
## A hold is {"a","b","rail","out","in"}. a and b are its ends. A rail is thin and clear on both
## sides, so it can be run along as well as hung from. out is the open side of an edge. in is
## the safe side of a fence at the edge of the world. ring is true for part of a round rim, which
## has no particular direction to swing in.
const Layers=preload("res://layers.gd")
const Cat=preload("res://catalog.gd")
const Plan=preload("res://plan.gd")
const Roof=preload("res://ceilings.gd")
const Scenery=preload("res://scenery.gd")
const NONE:=0
const ROUGH:=1
const EASY:=2
const THIN:=.2           # wider than this is a floor, not a rail
const SHORT:=.26
const DROP:=.03          # anything with more of it than this below its own 0 is hung from somewhere
const CELL:=4.
static var known:={}     # look -> holds, in the object's own space
static var rules:={}
var world
var solid
var fixed:={}            # cell -> holds that belong to the building

func enter(s):
	solid=s
	world=s.world
	fixed.clear()
	if rules.is_empty():
		var d=Layers.json(Layers.root().path_join("grip.json"))
		rules=d if d is Dictionary else {"walls":{},"things":{}}
	walls()
	roofs()
	fences()
	sills()
	prepare()

# --- What will take a claw --------------------------------------------------

static func level(words:Array,set_:Dictionary)->int:
	for say in ["none","easy"]:
		for key in set_.get(say,[]):
			if words.any(func(w):return key.to_lower() in str(w).to_lower()):return EASY if say=="easy" else NONE
	return ROUGH

# hit is what a ray found.
func grip(hit:Dictionary)->int:
	var body=hit.get("collider")
	if not is_instance_valid(body):return NONE
	if body.has_meta("roof"):return ROUGH
	if body.has_meta("fence"):
		var kind:String=body.get_meta("fence")
		if hit.position.y>Scenery.RAILS[kind]:return NONE
		return EASY if kind=="Chain-link" else ROUGH
	if body.has_meta("wall"):
		var f:Dictionary=body.get_meta("wall")
		if hit.position.y>f.height+.03:return NONE
		var p:=Plan.points(f)
		var along:=p[0].direction_to(p[1])
		var from:=Vector2(hit.position.x,hit.position.z)-p[0]
		var u:=from.dot(along)
		# Glass, and doors.
		for it in f.get("inserts",[]):
			if it.asset in Plan.Walls.GROUPS["Wall items"]:continue
			var size:Array=Plan.Walls.dimensions(it)
			if absf(u-it.u)<size[1]*.5 and hit.position.y>it.y and hit.position.y<it.y+size[2]:return NONE
		return level([Plan.Walls.finish(f,"A" if from.dot(Vector2(-along.y,along.x))>0. else "B",u)],rules.walls)
	if body.has_meta("thing"):
		var o=world.objects.get(body.get_meta("thing"))
		return thing(o.f.get("model","")) if o else NONE
	return NONE

static func thing(id:String)->int:
	var kit:Dictionary=Cat.entries.get(id,{})
	if kit.has("climb"):return {"none":NONE,"easy":EASY}.get(kit.climb,ROUGH)
	return level([id,kit.get("category","")+"/"],rules.get("things",{}))

# --- Holds near somewhere ---------------------------------------------------

# [how far, hold, the nearest point on it, how far along that is], nearest first.
func near(at:Vector3,reach:float,rails_only:=false)->Array:
	var out:=[]
	var c:=Vector2i((Vector2(at.x,at.z)/CELL).floor())
	for x in [-1,0,1]:
		for z in [-1,0,1]:look(fixed.get(c+Vector2i(x,z),[]),at,reach,rails_only,out)
	for id in solid.made:
		var m:Dictionary=solid.made[id]
		if m.body==null or m.at.origin.distance_to(at)>reach+solid.size(m.look):continue
		if m.get("holds_at")!=m.at:
			m.holds_at=m.at
			m.holds=[]
			var floor_:float=world.ground(Vector2(m.at.origin.x,m.at.origin.z)).y
			for h in of(m.look):
				if not h.rail and h.a.y<=.42 and (m.at*h.a).y<floor_+.42:continue
				m.holds.append({"a":m.at*h.a,"b":m.at*h.b,"rail":h.rail,"out":(m.at.basis*h.out).normalized() if h.out else Vector3.ZERO,"ring":h.has("ring"),"thing":id})
		look(m.holds,at,reach,rails_only,out)
	out.sort_custom(func(a,b):return a[0]<b[0])
	return out

static func look(list:Array,at:Vector3,reach:float,rails_only:bool,out:Array):
	for h in list:
		if rails_only and not h.rail or h.has("window") and h.window.amount<.6:continue
		var q:=Geometry3D.get_closest_point_to_segment(at,h.a,h.b)
		var d:=q.distance_to(at)
		if d<=reach:out.append([d,h,q,h.a.distance_to(q)])

func add(h:Dictionary):
	if h.a.distance_to(h.b)<SHORT:return
	var seen:={}
	for i in ceili(h.a.distance_to(h.b)/1.5)+1:
		var q:Vector3=h.a.lerp(h.b,float(i)/ceili(h.a.distance_to(h.b)/1.5))
		var c:=Vector2i((Vector2(q.x,q.z)/CELL).floor())
		if seen.has(c):continue
		seen[c]=true
		fixed.get_or_add(c,[]).append(h)

# --- The building -----------------------------------------------------------

func roof_at(q:Vector2)->float:
	var d=world.daylight
	var pixel:=Vector2i(((q-Vector2(d.corner))*d.scale).floor())
	return d.coverage.get_pixelv(pixel).r if Rect2i(Vector2i.ZERO,d.coverage.get_size()).has_point(pixel) else 0.

# The top of every wall: a rail where it stands alone, an edge where a roof comes up to it.
func walls():
	for f in world.plan.features:
		if f.kind!="Wall":continue
		var p:=Plan.points(f)
		var long:=p[0].distance_to(p[1])
		var along:=p[0].direction_to(p[1])
		var side:=along.orthogonal()
		var h:float=f.height
		var n:=maxi(1,ceili(long/.25))
		var was=null
		var from:=0
		for i in n+1:
			var now=null
			if i<n:
				var q:=p[0].lerp(p[1],(i+.5)/n)
				var over:=[]
				for s in [1,-1]:
					var r:=roof_at(q+side*s*(f.width*.5+.06))
					over.append(r>0. and r<h+.42 and r>h-.1)
				now=0 if over[0] and over[1] else 2 if over[0] else -2 if over[1] else 1 if f.width<=THIN+.001 else 3
			if i==n or now!=was:
				if was!=null and was!=0:
					var a:=p[0].lerp(p[1],float(from)/n)
					var b:=p[0].lerp(p[1],float(i)/n)
					var out:Vector2=[Vector2.ZERO,Vector2.ZERO,-side,Vector2.ZERO][was] if was>0 else side
					for o in ([out] if was!=3 else [side,-side]):
						var by:Vector2=o*f.width*.5
						add({"a":Vector3(a.x+by.x,h,a.y+by.y),"b":Vector3(b.x+by.x,h,b.y+by.y),"rail":was==1,"out":Vector3(o.x,0,o.y)})
				was=now
				from=i

# Round the outside of every roof, where there is no wall under the edge to do it.
func roofs():
	var doc:Dictionary=world.plan
	var low:Dictionary=Roof.resting(doc)
	var runs:={}
	for key in doc.get("ceilings",{}):
		var c:=Vector2(Plan.cell_at(key))
		for part in Roof.faces(doc,key):
			if part.id=="":continue
			var h:=float(str(part.id).get_slice("@",1))*.001
			if is_equal_approx(h,Plan.Walls.HEIGHTS.Full):h=low.get(key,h)
			var poly:=Roof.polygon(part)
			for i in poly.size():
				var a:=c+poly[i]
				var b:=c+poly[(i+1)%poly.size()]
				if a.distance_to(b)<.1:continue
				var out:=(b-a).normalized().orthogonal()
				if Geometry2D.is_point_in_polygon((a+b)*.5-c+out*.01,poly):out=-out
				if absf(roof_at((a+b)*.5+out*.13)-h)<.1:continue
				if walled((a+b)*.5,h):continue
				# Straight runs of tiles are one edge.
				var way:=out.orthogonal()
				runs.get_or_add([roundi(out.x*50),roundi(out.y*50),roundi(a.dot(out)*20),roundi(h*50)],[]).append([minf(a.dot(way),b.dot(way)),maxf(a.dot(way),b.dot(way)),out,way,a.dot(out),h])
	for list in runs.values():
		list.sort_custom(func(x,y):return x[0]<y[0])
		var now:Array=list[0].duplicate()
		for r in list.slice(1)+[null]:
			if r!=null and r[0]<=now[1]+.06:
				now[1]=maxf(now[1],r[1])
				continue
			var a:Vector2=now[3]*now[0]+now[2]*now[4]
			var b:Vector2=now[3]*now[1]+now[2]*now[4]
			add({"a":Vector3(a.x,now[5],a.y),"b":Vector3(b.x,now[5],b.y),"rail":false,"out":Vector3(now[2].x,0,now[2].y)})
			if r!=null:now=r.duplicate()

func walled(q:Vector2,h:float)->bool:
	return world.plan.features.any(func(f):
		if f.kind!="Wall" or absf(f.height-h)>.12:return false
		var p:=Plan.points(f)
		return Geometry2D.get_closest_point_to_segment(q,p[0],p[1]).distance_to(q)<.22)

# The bottom of every window that opens, for as long as it is open.
func sills():
	for d in world.openings:
		if not d.has("panes"):continue
		var t:Transform3D=d.frame.global_transform
		var half:float=d.width*.5-.12
		var deep:=0.
		var y:=INF
		for body in d.panes:
			var box:Rect2=body.get_parent().get_meta("pane")
			y=minf(y,body.get_parent().get_meta("at").y+box.position.y-box.size.y*.5)
			half=minf(half,maxf(absf(body.get_parent().get_meta("at").x),box.size.x*.5))
		for part in d.frame.get_children():
			if part is MeshInstance3D and part.position.y<.1:deep=maxf(deep,part.mesh.size.z*part.scale.z*.5)
		for s in [1.,-1.]:
			add({"a":t*Vector3(-half,y,deep*s),"b":t*Vector3(half,y,deep*s),"rail":false,"out":(t.basis*Vector3(0,0,s)).normalized(),"window":d})

# Round the edge of the world. Somebody up there is let down on the inside.
func fences():
	if not Plan.WorldData.active(world.plan):return
	var w:Dictionary=world.plan.world
	var box:=Plan.WorldData.box(w)
	for i in 4:
		if not Scenery.RAILS.has(w.edges[i].barrier):continue
		var gaps:=[]
		for gate in w.gates:if gate.edge==i:gaps.append([gate.offset-Plan.WorldData.half(gate),gate.offset+Plan.WorldData.half(gate)])
		for j in world.terrain.jetties:
			if j.side==i:
				var u:float=(j.foot-box.position)[1-i%2]
				gaps.append([u-1.2,u+1.2])
		gaps.append([Plan.WorldData.length(box,i),INF])
		gaps.sort_custom(func(a,b):return a[0]<b[0])
		var from:=0.
		for gap in gaps:
			if gap[0]>from:
				var a:=Plan.WorldData.point(box,i,from)
				var b:=Plan.WorldData.point(box,i,gap[0])
				var h:float=Scenery.RAILS[w.edges[i].barrier]
				var inside:Vector3=[Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD][i]
				# A post every few metres stands above it. Go over them.
				add({"a":Vector3(a.x,h+.01,a.y),"b":Vector3(b.x,h+.01,b.y),"rail":true,"out":Vector3.ZERO,"in":inside})
			from=gap[1]

# --- One model --------------------------------------------------------------

static func of(look_:String)->Array:
	if not known.has(look_):known[look_]=work(look_)
	return known[look_]

# A whole street of houses is a lot of ledges, so they are worked out while something else goes on.
const BIG:=60
var busy:=-1
var asked:=[]
# The game is closing. Nothing can close while any of this is going on, so the rest is dropped.
static var closing:=false
static var at_work:=[]   # every one of those, wherever it was started
static func finish(job:int):
	if job not in at_work:return
	at_work.erase(job)
	WorkerThreadPool.wait_for_group_task_completion(job)
static func drop_everything():
	closing=true
	for job in at_work.duplicate():finish(job)
var got:=[]

func prepare():
	var looks:={}
	for id in world.objects:
		var look_:=Cat.appearance(world.objects[id].f)
		var keys:=look_.split("|")
		if keys.size()==3 and not known.has(look_) and Cat.entries[keys[0]].variants[keys[1]][keys[2]].size()>=BIG:looks[look_]=true
	if looks.is_empty() or busy>=0:return
	asked=looks.keys()
	got.resize(asked.size())
	busy=WorkerThreadPool.add_group_task(func(i):got[i]=[] if closing else work(asked[i]),asked.size(),-1,false,"Holds")
	at_work.append(busy)

func collect():
	if busy<0 or not WorkerThreadPool.is_group_task_completed(busy):return
	finish(busy)
	busy=-1
	for i in asked.size():known[asked[i]]=got[i]

func _notification(what):
	if what==NOTIFICATION_PREDELETE and busy>=0:finish(busy)

static func work(look_:String)->Array:
	var keys:=look_.split("|")
	var out:=[]
	if keys.size()!=3 or not Cat.entries.has(keys[0]):return out
	var parts:=[]
	for row in Cat.entries[keys[0]].variants[keys[1]][keys[2]]:
		if not row[0] is String or row[0] not in ["box","padded","round","cone","pillow","quarter","wall"] or row.size()>12 and row[12] is String and row[12]=="loose":continue
		var spin:=Basis(Vector3.UP,deg_to_rad(row[8] if row.size()>8 else 0.))*Basis(Vector3.BACK,deg_to_rad(row[10] if row.size()>10 else 0.))*Basis(Vector3.RIGHT,deg_to_rad(row[11] if row.size()>11 else 0.))
		var half:=Vector3(row[5],row[6],row[7]).abs()*.5
		parts.append({"at":Vector3(row[2],row[3],row[4]),"spin":spin,"back":spin.inverse(),"half":half,"canvas":row.size()>12 and row[12] is String and row[12]=="canvas","disc":row[0] in ["round","cone"],"cone":row[0]=="cone","far":half.length()})
	# What hangs from something, or sticks out of a wall, can be any height. What stands on the ground cannot.
	var hung:=parts.any(func(p):return p.at.y-p.half.y<-DROP)
	var close:=[]
	var full:=func(q:Vector3)->bool:
		for p in close:
			var d:Vector3=q-p.at
			if d.length_squared()>p.far*p.far:continue
			d=p.back*d
			if p.disc:
				var wide:=clampf(.5-d.y/maxf(.001,p.half.y*2.),0.,1.) if p.cone else 1.
				if absf(d.y)<=p.half.y and (Vector2(d.x,d.z)/Vector2(p.half.x,p.half.z)).length()<=wide:return true
				continue
			d=d.abs()
			if d.x<=p.half.x and d.y<=p.half.y and d.z<=p.half.z:return true
		return false
	for p in parts:
		var up:=-1
		for i in 3:if absf(p.spin[i].y)>.77:up=i
		if up<0:continue
		var top:Vector3=p.at+p.spin[up]*signf(p.spin[up].y)*p.half[up]
		if top.y<.2 and not hung:continue
		if p.cone:continue
		close.assign(parts.filter(func(o):return o.at.distance_to(p.at)<o.far+p.far+.3))
		if p.disc and up==1:
			# A round top. Its rim is a ring of short edges.
			if p.half.x<.17:continue
			for i in 12:
				var a:=Vector3(cos(i*TAU/12)*p.half.x,0,sin(i*TAU/12)*p.half.z)
				var b:=Vector3(cos((i+1)*TAU/12)*p.half.x,0,sin((i+1)*TAU/12)*p.half.z)
				var away:Vector3=(p.spin*(a+b)).normalized()
				var mid:Vector3=top+p.spin*(a+b)*.5
				if not full.call(mid+away*.05) and not full.call(mid-away*.02+Vector3.UP*.05):out.append({"a":top+p.spin*a,"b":top+p.spin*b,"rail":false,"out":away,"ring":true})
			continue
		for l in 3:
			if l==up or p.half[l]<.02:continue
			var w:int=3-up-l
			var way:Vector3=p.spin[l]
			var across:Vector3=p.spin[w]
			var free:=[]
			for s in [1.,-1.]:
				var ok:=0
				for u in [-.6,0.,.6]:
					var e:Vector3=top+way*p.half[l]*u+across*s*p.half[w]
					if not full.call(e+across*s*.05-Vector3.UP*.008) and not full.call(e+across*s*.05+Vector3.UP*.04) and not full.call(e-across*s*minf(.02,p.half[w])+Vector3.UP*.06):ok+=1
				free.append(ok>=2)
			# Room for somebody on top of it.
			var clear:=[-.5,0.,.5].filter(func(u):return not full.call(top+way*p.half[l]*u+Vector3.UP*.2)).size()>=2
			if free[0] and free[1] and p.half[w]*2.<=THIN and p.half[l]>p.half[w] and not p.canvas:
				if not clear:continue
				out.append({"a":top-way*p.half[l],"b":top+way*p.half[l],"rail":true,"out":Vector3.ZERO})
			else:
				for i in 2:
					if free[i]:
						var side:Vector3=across*[1.,-1.][i]
						out.append({"a":top-way*p.half[l]+side*p.half[w],"b":top+way*p.half[l]+side*p.half[w],"rail":false,"out":side})
	join(out)
	# Too short to be any use, or too near the ground to be worth it.
	out.assign(out.filter(func(h):return (h.a.distance_to(h.b)>=SHORT or h.has("ring")) and absf(h.a.y-h.b.y)<h.a.distance_to(h.b)*.35 and (h.a.y>.42 or h.rail or hung)))
	return out

# Boards laid side by side have one edge between them.
static func join(list:Array):
	var i:=0
	while i<list.size():
		var a:Dictionary=list[i]
		var again:=false
		if not a.has("ring"):
			for k in range(list.size()-1,i,-1):
				var b:Dictionary=list[k]
				if b.rail!=a.rail or b.has("ring") or a.out.dot(b.out)<.97 and not a.rail:continue
				var way:Vector3=(a.b-a.a).normalized()
				if absf(way.dot((b.b-b.a).normalized()))<.985:continue
				var spots:=[0.,(a.b-a.a).dot(way),(b.a-a.a).dot(way),(b.b-a.a).dot(way)]
				var off:Vector3=b.a-a.a-way*spots[2]
				if absf(off.y)>.035 or Vector2(off.x,off.z).length()>.04:continue
				if maxf(spots[2],spots[3])<-.06 or minf(spots[2],spots[3])>spots[1]+.06:continue
				var from:Vector3=a.a
				a.a=from+way*spots.min()
				a.b=from+way*spots.max()
				list.remove_at(k)
				again=true
		if not again:i+=1
