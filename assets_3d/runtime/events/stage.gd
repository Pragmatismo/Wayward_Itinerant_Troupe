extends RefCounted
## Finds the best place in a room for somebody to stand and be looked at. The one with
## the most mats, tables or bare floor in front of it wins. Everybody else then fills
## that space, front to back. Nothing needs marking on the map beyond the room's name.
const Plan=preload("res://plan.gd")
const NEAREST=1.7   # Nobody sits with their nose against the teacher.
const FURTHEST=8.5
const WAYS=8
const LOOK=400      # Samples of each kind, however big the room is.
var g
var walls:=[]
var flat_things:=[]

func setup(game):g=game

# --- Rooms ------------------------------------------------------------------

# Every named region on this floor, and every painted team zone with anything in it.
func rooms()->Array:
	var out:=[]
	for f in g.behaviour.regions:
		var name:String=f.name.strip_edges()
		if name and name not in out:out.append(name)
	for name in g.world.plan.get("overlays",{}):
		var layer:Dictionary=g.world.plan.overlays[name]
		if layer.get("job","")=="run_event" and layer.floor_tiles and name not in out:out.append(name)
	return out

# The patch painted for somebody's work in the map editor.
func zone_of(team:String)->String:
	for name in g.world.plan.get("overlays",{}):
		var layer:Dictionary=g.world.plan.overlays[name]
		if team and layer.get("team_id","")==team and layer.floor_tiles:return name
	return ""

# A room is an outline or some paint. Either way it can say whether a point is inside.
func room(name:String)->Dictionary:
	var best:={}
	for f in g.behaviour.regions:
		if f.name.strip_edges()!=name:continue
		var poly:=Plan.points(f)
		if best.is_empty() or Plan.area(poly)>Plan.area(best.poly):best={"name":name,"poly":poly,"box":Plan.footprint(f)}
	if best:return best
	var layer:Dictionary=g.world.plan.get("overlays",{}).get(name,{})
	if layer.get("floor_tiles",{}).is_empty():return {}
	var box:=Rect2()
	for key in layer.floor_tiles:
		var tile:=Rect2(Vector2(Plan.cell_at(key)),Vector2.ONE)
		box=box.merge(tile) if box.has_area() else tile
	return {"name":name,"paint":name,"box":box}

func inside(area:Dictionary,at:Vector2)->bool:
	if area.has("poly"):return Geometry2D.is_point_in_polygon(at,area.poly)
	return Plan.level(g.world.plan,area.paint,at)>0

# --- Looking round ----------------------------------------------------------

func look_round(area:Dictionary):
	walls.clear()
	flat_things.clear()
	var near:Rect2=area.box.grow(1.)
	for f in g.world.plan.features:
		if f.kind!="Wall":continue
		var p:=Plan.points(f)
		if near.intersects(Rect2(p[0],Vector2.ZERO).expand(p[1]).grow(.01)):walls.append(p)
	# Mats, towels and beach balls do not block the way, but nobody wants to lie on one.
	for o in g.world.objects.values():
		if near.has_point(o.at) and is_instance_valid(o.node) and float(o.f.get("elevation",0.))<.3 and maxf(o.f.get("width",.3),o.f.get("depth",.3))<2.6:
			if g.spacing.walkable(g.world.routes,o.at):flat_things.append(o)

func sees(a:Vector2,b:Vector2)->bool:
	for w in walls:
		if Geometry2D.segment_intersects_segment(a,b,w[0],w[1])!=null:return false
	return true

func clear(at:Vector2)->bool:
	return g.spacing.walkable(g.world.routes,at) and g.available_ground(at) and g.behaviour.facilities.clearance(at)<2

# Enough bare floor for something this big, turned this way.
func patch(area:Dictionary,at:Vector2,way:Vector2,size:Vector2)->bool:
	var side:=way.orthogonal()
	var across:=maxi(1,ceili((size.x-.3)/.3))
	var along:=maxi(1,ceili((size.y-.3)/.35))
	for i in across+1:
		for j in along+1:
			var q:=at+side*lerpf(-.5,.5,float(i)/across)*maxf(0.,size.x-.3)+way*lerpf(-.5,.5,float(j)/along)*maxf(0.,size.y-.3)
			if not inside(area,q) or not clear(q):return false
	for o in flat_things:
		var gap:Vector2=o.at-at
		var big:float=maxf(o.f.get("width",.3),o.f.get("depth",.3))*.42
		if absf(gap.dot(side))<size.x*.5+big*.5 and absf(gap.dot(way))<size.y*.5+big:return false
	return true

func samples(area:Dictionary,most:int)->Array:
	var box:Rect2=area.box
	var step:=maxf(.5,sqrt(box.get_area()/most))
	var out:=[]
	var y:=box.position.y+step*.5
	while y<box.end.y:
		var x:=box.position.x+step*.5
		while x<box.end.x:
			var q:=Vector2(x,y)
			if inside(area,q) and clear(q):out.append(q)
			x+=step
		y+=step
	return out

# --- Choosing ---------------------------------------------------------------

# spots is the event's own rule: {"seats": [...]}, {"mat": model} or {"floor": [w, d]}.
# Returns {at, way, places}, or nothing if the room will not do.
func find(area:Dictionary,spots:Dictionary,most:int)->Dictionary:
	look_round(area)
	var stands:=samples(area,170)
	if stands.is_empty():return {}
	var seats:=chairs(area,spots.seats) if spots.has("seats") else []
	var targets:=[]
	if spots.has("seats"):targets=seats.map(func(s):return s.at)
	else:targets=samples(area,LOOK)
	if targets.is_empty():return {}
	# A quick guess first. Then the promising ones get looked at properly.
	var ranked:=[]
	var mid:Vector2=area.box.get_center()
	for at in stands:
		var fan:=[]
		fan.resize(WAYS)
		fan.fill(0.)
		for i in targets.size():
			var gap:Vector2=targets[i]-at
			var far:=gap.length()
			if far<NEAREST or far>FURTHEST:continue
			var worth:=1.2-far/FURTHEST*.5
			# A chair that already looks this way is worth more than the back of one.
			if seats and seats[i].way:worth*=.75+.35*seats[i].way.dot(-gap/far)
			var turn:=gap.angle()
			for k in WAYS:
				if absf(angle_difference(turn,TAU*k/WAYS))<1.08:fan[k]+=worth
		for k in WAYS:
			if fan[k]>0.:ranked.append([fan[k]*(1.+randf()*.03),at,Vector2.RIGHT.rotated(TAU*k/WAYS)])
	ranked.sort_custom(func(a,b):return a[0]>b[0])
	var best:={}
	var top:=0.
	var tried:=0
	for r in ranked:
		if tried>=28 or best and best.places.size()>=most and tried>=10:break
		if g.behaviour.facilities.clearance(r[1])>=1:continue
		tried+=1
		var places:=seating(r[1],r[2],seats) if spots.has("seats") else rows(area,r[1],r[2],spots,most)
		var v:=0.
		for i in mini(places.size(),most):v+=1.3-r[1].distance_to(places[i].at)*.05
		# A wall behind you is better than a crowd.
		if not inside(area,r[1]-r[2]*1.6) or not clear(r[1]-r[2]*1.6):v+=.6
		v-=mid.distance_to(r[1])*.01
		if v>top:
			top=v
			best={"at":r[1],"way":r[2],"places":places.slice(0,maxi(most,most*2 if spots.has("seats") else most)),"score":v}
	return best

func chairs(area:Dictionary,models:Array)->Array:
	var out:=[]
	for o in g.active_objects:
		if o.f.model not in models or not inside(area,o.at) or not is_instance_valid(o.node):continue
		var data=g.graph_for(g.player,o)
		if not data or data.roles.size()>1:continue
		for slot in data.slots:
			var s:Dictionary=g.talk.places.seat(o,data,slot)
			out.append({"at":s.at,"way":s.way,"obj":o,"slot":slot})
	return out

# Seats this person could see and be seen from, best first.
func seating(at:Vector2,way:Vector2,seats:Array)->Array:
	var out:=[]
	for s in seats:
		var gap:Vector2=s.at-at
		var far:=gap.length()
		if far<NEAREST*.8 or far>FURTHEST or way.dot(gap/far)<.3 or not sees(at,s.at):continue
		out.append(s.merged({"rank":far-(s.way.dot(-gap/far)*1.6 if s.way else 0.)}))
	out.sort_custom(func(a,b):return a.rank<b.rank)
	return out

# Rows facing the front, each a little offset so people can see between heads.
func rows(area:Dictionary,at:Vector2,way:Vector2,spots:Dictionary,most:int)->Array:
	var size:=Vector2(spots.floor[0],spots.floor[1]) if spots.has("floor") else Vector2(.95,2.35)
	var gap:=size+Vector2(.15,.12)
	var side:=way.orthogonal()
	var first:float=NEAREST+size.y*.5
	var best:=[]
	for shift in [0.,.5]:
		var out:=[]
		var r:=0
		while first+gap.y*r<FURTHEST+2. and out.size()<most:
			var middle:=at+way*(first+gap.y*r)
			var line:=[]
			for c in range(-6,7):
				var x:float=(c+shift+(.5 if r%2 else 0.))*gap.x
				var q:=middle+side*x
				if absf(x)>1.+(first+gap.y*r)*1.15 or not patch(area,q,way,size) or not sees(at,q):continue
				line.append({"at":q,"way":-way,"row":r,"off":absf(x)})
			line.sort_custom(func(a,b):return a.off<b.off)
			out.append_array(line)
			r+=1
		if out.size()>best.size():best=out
	return best.slice(0,most)
