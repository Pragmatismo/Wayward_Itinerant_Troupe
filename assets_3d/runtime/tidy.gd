extends RefCounted
## People clear up after themselves, up to a point. Staff who finish a meal, a snack or a drink
## take what is left to the nearest bin before doing anything else, unless they are rushed off
## their feet or in no mood for it. Guests leave plates and glasses for somebody else. They will
## walk to a bin with a can, a bottle or a wrapper if it is no further than they can be bothered
## to go, which depends on how tidy they are. Otherwise it stays on the table, or the ground.
const Attach=preload("res://attachments.gd")
const Props=preload("res://prop_library.gd")
const Handling=preload("res://runtime/handling.gd")
const REACH=45.
# What is left over, and what that looks like in the hand.
const LEFT={"Dirty plate":"dining_plate","Wrapper":"snack","Can":"drink_can","Bottle":"island_beer"}
const OWN=["Wrapper","Can","Bottle"]
var g
var count:={"binned":0,"left":0,"guests":0}

static func staff(p)->bool:return p.mind and p.mind.has("employment")

# Why somebody would leave it on the table this once, or nothing.
func excuse(p)->String:
	var m:Dictionary=p.mind
	if m.needs.has("toilet"):return "Bursting"
	if m.has("pending_duty"):return "Late for work"
	if g.behaviour.mood(m)<32:return "Fed up"
	for t in g.orders.tickets.values():
		if t.buyer!=p and g.orders.waiting(t) and g.orders.can_serve(p,t):return "Somebody waiting"
	return ""

# They have just finished something. True if they are going to deal with it.
func takes(p,kind:String,look:={})->bool:
	if p==g.player or not p.mind or not LEFT.has(kind) or not staff(p) and kind not in OWN:return false
	var why:=excuse(p)
	var near:=bins(p)
	if not why and near and not staff(p) and near[0].at.distance_to(p.here)>effort(p):why="Too far to a bin"
	if why or near.is_empty():
		count.left+=1
		if why:g.behaviour.log_event(p,why+" · left it on the table")
		return false
	p.mind.clearing={"kind":kind,"until":g.behaviour.elapsed+120.,"tries":0,"bin":null,"look":look}
	return true

# How many metres a guest will go to be rid of something.
func effort(p)->float:
	var t:Dictionary=p.mind.get("traits",{})
	var far:float=2.+t.get("tidiness",50)*.24+t.get("rules",50)*.06
	if p.mind.get("drinks",0)>=2:far*=.6
	return far*(1.-g.feelings.weary(p.mind)*.5)*randf_range(.6,1.4)

func bins(p)->Array:
	var near:Array=g.mess.bins.filter(func(o):return is_instance_valid(o.node) and o.at.distance_to(p.here)<REACH)
	near.sort_custom(func(a,b):return a.at.distance_squared_to(p.here)<b.at.distance_squared_to(p.here))
	return near

func drop(p):
	if not p.mind or not p.mind.has("clearing"):return
	p.mind.erase("clearing")
	if p.held and not p.bag.any(func(x):return is_same(x,p.held)):p.equip({})

# What they do about it whenever they have a moment. True if that kept them busy.
func step(p)->bool:
	if not p.mind.has("clearing"):return false
	var c:Dictionary=p.mind.clearing
	if c.has("thrown"):
		var bin=c.bin
		drop(p)
		if is_instance_valid(bin.node):g.mess.fill(bin,1)
		count["binned" if staff(p) else "guests"]+=1
		g.behaviour.log_event(p,"Put their "+{"Dirty plate":"plate","Wrapper":"wrapper","Can":"can","Bottle":"empty bottle"}[c.kind]+" in the bin")
		return false
	if g.behaviour.elapsed>c.until or c.tries>4 or excuse(p)=="Somebody waiting":
		drop(p)
		count.left+=1
		g.mess.discard(p,c.kind,{},c.get("look",{}))
		return false
	if not p.held:
		var look:Dictionary=c.get("look",{})
		var asset:String=look.get("asset",LEFT[c.kind])
		var kit:Dictionary=Props.assets[asset]
		var variant:String=look.get("variant",kit.variants.keys()[0])
		p.equip(Attach.create([kit.title,asset,variant,kit.variants[variant].keys()[0]]))
	p.cooldown=.2
	p.mind.why="Clearing up after themselves"
	if c.bin!=null and is_instance_valid(c.bin.node) and p.here.distance_to(c.bin.at)<1.25 and not g.world.routes.walled(p.here,c.bin.at):
		var way:Vector2=c.bin.at-p.here
		p.rotation.y=atan2(way.x,way.y)
		c.thrown=true
		var clip:Dictionary=g.clip(p.styles,"prop","throw_away")
		if clip and p.held:
			p.halt()
			p.action=Handling.fit(clip.duplicate(true),p.held)
			p.clock=0.
		return true
	# The nearest on foot, which is not always the nearest.
	c.tries+=1
	var best=null
	var path:=PackedVector2Array()
	for o in bins(p).slice(0,4):
		var to:PackedVector2Array=g.world.routes.route(p.here,o.at+(p.here-o.at).normalized()*.6,.75,p.staff_avoidance())
		if to and not g.world.routes.walled(to[-1],o.at) and (best==null or to.size()<path.size()):
			best=o
			path=to
	if best==null:return c.tries<=4
	c.bin=best
	p.halt()
	p.path=path
	return true
