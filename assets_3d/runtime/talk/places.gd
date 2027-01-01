extends RefCounted
## Where people are when they talk. Side by side or face to face is comfortable. The
## back of somebody's head, or shouting across the grass, is not. Once two people have
## decided to carry on, one of them may change seats or walk round to put it right.
const Session=preload("res://runtime/session.gd")
const Graph=preload("res://interactions.gd")
const SEATS=["chair","bench","table","sofa","lounger","tub","stool","jacuzzi","settee","seat"]
const REACH=9.
var g
var spots:={}   # model, variant and slot -> where the seat really is and which way it looks

# Where somebody's head is and which way they face. No direction if they are lying down.
static func stance(p)->Dictionary:
	var rig=p.body.rig
	var head:Vector3=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("head")).origin
	var c:int=rig.find_bone("chest")
	var basis:Basis=rig.global_basis*(rig.get_bone_global_pose(c).basis*rig.get_bone_global_rest(c).basis.inverse())
	var way:Vector2=Vector2(basis.z.x,basis.z.z)/maxf(.001,basis.z.length())
	return {"at":Vector2(head.x,head.z),"way":way.normalized() if way.length()>.55 else Vector2.ZERO}

# 1 is a good spot for talking, 0 is hopeless.
static func comfort(a:Dictionary,b:Dictionary)->float:
	var gap:Vector2=b.at-a.at
	var far:=gap.length()
	if far<.05:return .5
	var line:=gap/far
	var least:=1.
	if a.way:least=minf(least,a.way.dot(line))
	if b.way:least=minf(least,b.way.dot(-line))
	# Level with each other is fine. Behind is not.
	var turned:=clampf((least+.8)/.6,0.,1.)
	return turned*clampf((3.5-far)/1.7,0.,1.)

static func between(p,q)->float:return comfort(stance(p),stance(q))

# How well one stance suits everybody else in the conversation.
static func among(here:Dictionary,rest:Array)->float:
	var sum:=0.
	for q in rest:sum+=comfort(here,stance(q))
	return sum/maxi(1,rest.size())

# Where somebody would end up in a free seat, worked out from the seated pose.
func seat(o,data:Dictionary,slot:String)->Dictionary:
	var key:="%s/%s/%s"%[o.f.model,o.f.variant,slot]
	if not spots.has(key):
		var role:String=data.roles[0]
		var root:Array=Graph.beat(data,"nodes","seated",o.f.variant).get("roles",{}).get(role,{}).get("root",[]) if data.nodes.has("seated") else []
		var tr:Transform3D=Transform3D.IDENTITY
		if root and root[0].size()==7:
			var row:Array=root[0]
			tr=Transform3D(Basis.from_euler(Vector3(row[1],row[2],row[3])*PI/180.),Vector3(row[4],row[5],row[6]))
		spots[key]=tr
	var there:Transform3D=Session.anchor(o,data,slot,data.roles[0])*spots[key]
	var way:=Vector2(there.basis.z.x,there.basis.z.z)
	return {"at":Vector2(there.origin.x,there.origin.z),"way":way.normalized() if way.length()>.55 else Vector2.ZERO}

# Free seats near a point as [object, slot, stance].
func free_seats(p,near:Vector2,reach:float)->Array:
	var out:=[]
	for o in g.active_objects:
		if o.at.distance_to(near)>reach or not SEATS.any(func(w):return o.f.model.contains(w)):continue
		if g.orders.rules.has(o.f.model) or not is_instance_valid(o.node) or g.orders.tickets.has(o.f.id) or not g.schedule.welcome(p,o):continue
		var data=g.graph_for(p,o)
		if not data or data.roles.size()>1 or data.has("service_request"):continue
		# Laid for two, and not for just any two.
		if data.has("together") and (not p.mind or g.romance.partner(p)==null):continue
		var taken:Array=g.sessions.filter(func(s):return s.obj.node==o.node)
		if taken and (data.get("occupancy","") in ["exclusive","multiple"] or taken.any(func(s):return s.doc.get("occupancy","")=="exclusive")):continue
		for slot in data.slots:
			if not taken.any(func(s):return s.slot==slot):out.append([o,slot,seat(o,data,slot)])
	return out

# The seat that would suit talking to these people best.
func best_seat(p,rest:Array,least:float)->Array:
	var mid:=Vector2.ZERO
	for q in rest:mid+=stance(q).at/float(rest.size())
	var best:=[]
	var top:=least
	for s in free_seats(p,mid,4.5):
		var v:float=among(s[2],rest)-p.here.distance_to(s[2].at)*.02
		if v>top:
			top=v
			best=s
	return best

# Somewhere to stand in front of them, close enough to hear.
func best_ground(p,rest:Array,least:float)->Vector2:
	var best:=Vector2.INF
	var top:=least
	var to:=stance(rest[0])
	var way:Vector2=to.way if to.way else (p.here-to.at).normalized()
	for reach in [1.25,1.7]:
		for turn in [0.,.5,-.5,1.,-1.,1.5,-1.5,2.4,-2.4]:
			var at:Vector2=to.at+way.rotated(turn)*reach
			var v:float=among({"at":at,"way":Vector2.ZERO},rest)-p.here.distance_to(at)*.02
			if v>top and g.available_ground(at) and g.spacing.walkable(g.world.routes,at) and g.spacing.vacant(g,at,[p]):
				top=v
				best=at
	return best

# Two seats that go well together, for people who have neither.
func best_pair(a,b)->Array:
	var mid:Vector2=(a.here+b.here)*.5
	var free:=free_seats(a,mid,REACH)
	var best:=[]
	var top:=.75
	for i in free.size():
		for j in range(i+1,free.size()):
			if free[i][2].at.distance_squared_to(free[j][2].at)>9.:continue
			var v:float=comfort(free[i][2],free[j][2])-mid.distance_to(free[i][2].at)*.03
			if v>top:
				top=v
				best=[free[i],free[j]]
	return best
