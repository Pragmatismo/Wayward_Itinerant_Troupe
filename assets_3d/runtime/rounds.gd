extends RefCounted
## Going round with a tray. Whoever has it finds people standing about with nothing in their hands,
## holds it out, and they help themselves. The step is Offer: "Champagne thirst 6" is what is on the
## tray, which need it sees to and how many people before going back for more. A fourth word is what
## it is carried on, out of TRAYS, when that is not a silver tray. Metres and seconds.
const Plan=preload("res://plan.gd")
# How each is held out, what people do when they say yes, what they were at, and how they tell it.
const TRAYS:={
	"silver_tray":{"offer":"offer_tray","takes":{"thirst":"take_a_glass","hunger":"take_a_nibble"},"at":"garden_party","told":"somebody came round with %s on a silver tray"},
	"usher_tray":{"offer":"offer_usher_tray","takes":{"hunger":"lick_ice_cream"},"at":"cinema","told":"somebody came round with %s on a tray with a light on it"}}
const FAR:=26.           # will not go further than this for one person
const NEAR:=1.05         # how close it is held out
const AGAIN:=9.*60.      # nobody is offered the same again for this long
var g
var offered:={}          # person -> {need: when}
var promised:={}         # person -> who is on their way to them
var count:={"offered":0,"taken":0,"refused":0}

func order(f)->Dictionary:
	var words:PackedStringArray=f.doc.nodes[f.at].get("arg","").split(" ",false)
	return {"with":words[0].replace("_"," ") if words else "Champagne","need":words[1] if words.size()>1 else "thirst","legs":int(words[2]) if words.size()>2 else 5,"gear":words[3] if words.size()>3 and TRAYS.has(words[3]) else "silver_tray"}

func start(p,f)->bool:
	var o:=order(f)
	load_up(p,o.with,o.gear)
	f.memory.trays=o.legs
	f.memory.erase("guest")
	if next(p,f):return true
	finish(p)
	return false

# The tray, with that on it.
func load_up(p,with:String,gear:String):
	p.work_gear=gear
	for key in ["work_clip","work_still"]:
		var c:Dictionary=p.get(key).duplicate(true)
		for q in c.get("props",[]):if q.asset==gear and g.Props.assets[gear].variants.has(with):q.variant=with
		p.set(key,c)

func finish(p):
	if TRAYS.has(p.work_gear):p.work_gear=""
	for q in promised.keys():if promised[q]==p or not is_instance_valid(q):promised.erase(q)

# Standing about, nothing in their hands, and not in the middle of telling somebody something.
func ready(q)->bool:
	return is_instance_valid(q) and q.visible and q!=g.player and q.mind and not q.mind.has("shift") and not q.job and not q.action and not q.order and not q.held and not q.asleep and not q.swim.phase and not q.moving() and q.floor_id==g.map_id and not (q.chat and q.chat.moves.has(q))

func next(p,f)->bool:
	var o:=order(f)
	var best=null
	var most:=INF
	var mine:String=p.mind.shift.area if p.mind.get("shift") else ""
	for q in g.local_cast():
		if q==p or not ready(q) or is_instance_valid(promised.get(q)) and promised[q]!=p:continue
		if g.behaviour.elapsed-offered.get(q,{}).get(o.need,-INF)<AGAIN:continue
		if mine and Plan.level(g.world.plan,mine,q.here)<=0:continue
		var far:float=p.here.distance_to(q.here)-(8. if q.mind.needs.has(o.need) else 0.)+randf()*4.
		if far<most and far<FAR:
			most=far
			best=q
	if best==null:return false
	f.memory.guest=best
	promised[best]=p
	f.memory.tries=0
	return approach(p,best)

func approach(p,q)->bool:
	var way:Vector2=(p.here-q.here).normalized()
	for turn in [0.,.6,-.6,1.3,-1.3]:
		var at:Vector2=g.world.routes.safe(q.here+way.rotated(turn)*NEAR)
		if at.distance_to(q.here)>NEAR+.6 or g.world.routes.walled(at,q.here) or not g.spacing.vacant(g,at,[p]):continue
		if p.here.distance_to(at)<.35 or p.go(at,.3):return true
	return false

# Called each time whoever it is has stopped. True while there is more to do.
func carry_on(p,f)->bool:
	var o:=order(f)
	var q=f.memory.get("guest")
	if f.memory.get("served",false):
		f.memory.served=false
		promised.erase(q)
	elif q!=null and is_instance_valid(q):
		if ready(q) and p.here.distance_to(q.here)<NEAR+.55:
			offer(p,q,o)
			f.memory.served=true
			f.memory.trays-=1
			return true
		f.memory.tries+=1
		if f.memory.tries<3 and ready(q) and approach(p,q):return true
		promised.erase(q)
	if f.memory.get("trays",0)>0 and next(p,f):return true
	finish(p)
	return false

func offer(p,q,o:Dictionary):
	var how:Dictionary=TRAYS[o.gear]
	for pair in [[p,q],[q,p]]:
		var way:Vector2=pair[1].here-pair[0].here
		pair[0].rotation.y=atan2(way.x,way.y)
	var held_out:Dictionary=g.clip(p.styles,"prop",how.offer).duplicate(true)
	if held_out.is_empty():return
	for it in held_out.props:if it.asset==o.gear and g.Props.assets[o.gear].variants.has(o.with):it.variant=o.with
	p.halt()
	p.action=held_out
	p.clock=0.
	count.offered+=1
	if not offered.has(q):offered[q]={}
	offered[q][o.need]=g.behaviour.elapsed
	# Hardly anybody says no, and those are the ones who want asking twice.
	var wants:float=.62+.0025*q.mind.get("traits",{}).get("fun",50)+(.4 if q.mind.needs.has(o.need) else 0.)
	var yes:=randf()<wants
	var clip:Dictionary=g.clip(q.styles,"prop",how.takes.get(o.need,how.takes.values()[0]) if yes else "smarten_up")
	if clip.is_empty():return
	q.halt()
	q.action=clip.duplicate(true)
	q.clock=0.
	if not yes:
		count.refused+=1
		return
	count.taken+=1
	if q.mind.needs.has(o.need):g.behaviour.clear(q,o.need)
	g.feelings.moment(q,"positive",how.told%o.with.to_lower(),how.at,{"topic":"activity"})
