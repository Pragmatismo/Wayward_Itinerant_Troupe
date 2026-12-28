extends RefCounted
## Staff clear up after themselves. When one of them finishes a meal, a snack or a can they
## take what is left to the nearest bin before doing anything else. They only leave it where
## it is when they are rushed off their feet, or in no mood for it.
const Attach=preload("res://attachments.gd")
const Props=preload("res://prop_library.gd")
const Handling=preload("res://runtime/handling.gd")
const REACH=45.
# What is left over, and what that looks like in the hand.
const LEFT={"Dirty plate":"dining_plate","Wrapper":"snack","Can":"drink_can"}
var g
var count:={"binned":0,"left":0}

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
func takes(p,kind:String)->bool:
	if p==g.player or not staff(p) or not LEFT.has(kind):return false
	var why:=excuse(p)
	if why or bins(p).is_empty():
		count.left+=1
		if why:g.behaviour.log_event(p,why+" · left it on the table")
		return false
	p.mind.clearing={"kind":kind,"until":g.behaviour.elapsed+120.,"tries":0,"bin":null}
	return true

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
		count.binned+=1
		g.behaviour.log_event(p,"Put their "+{"Dirty plate":"plate","Wrapper":"wrapper","Can":"can"}[c.kind]+" in the bin")
		return false
	if g.behaviour.elapsed>c.until or c.tries>4 or excuse(p)=="Somebody waiting":
		drop(p)
		count.left+=1
		g.mess.discard(p,c.kind)
		return false
	if not p.held:
		var kit:Dictionary=Props.assets[LEFT[c.kind]]
		var variant:String=kit.variants.keys()[0]
		p.equip(Attach.create([kit.title,LEFT[c.kind],variant,kit.variants[variant].keys()[0]]))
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
