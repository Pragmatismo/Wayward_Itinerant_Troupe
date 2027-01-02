extends RefCounted
## Getting changed. Somewhere private if there is somewhere near enough, the lift and their own
## room if not, or under a towel where they stand. How far they will walk to avoid being seen
## depends on how modest they are, and brazen people do not look round first.
##
## Private places are painted in the map editor on the Private layer, low to high. On a map
## with none, toilets and showers will do. Nobody is ever seen without something on.
const Plan=preload("res://plan.gd")
const Layer="Private"
const ROOMS=["toilet","public_wc","shower_single","shower_double","bathtub"]
const PATIENCE=80.      # seconds to get there before thinking again
# Clip, and the frames where the clothes change: into the towel, out of the old, into the new.
const TOWEL=["change_under_towel",44,150]
const QUICK=["change_clothes",0,62]
var g
var spots:=[]           # [{at, level}]
var busy:={}            # who -> what they are changing into and how
var count:={"private":0,"lift":0,"towel":0,"back":0}

static func modesty(p)->float:
	var t:Dictionary=p.mind.get("traits",{}) if p.mind else {}
	return clampf(t.get("modesty",50.+(t.get("rules",50)-50)*.3-(t.get("adventure",50)-50)*.3),0.,100.)

func floor_changed():
	for p in busy.keys():drop(p)
	spots.clear()
	var doc:Dictionary=g.world.plan
	var layer:Dictionary=doc.get("overlays",{}).get(Layer,{}).get("floor_tiles",{})
	for cell in layer:
		var at:=Vector2(Plan.cell_at(cell))+Vector2(.5,.5)
		var level:int=Plan.level(doc,Layer,at)
		if level>0 and g.world.routes.nearest(at,.3)!=g.world.routes.INVALID:spots.append({"at":at,"level":level})
	if spots:return
	for o in g.world.objects.values():
		if o.f.get("model","") not in ROOMS or Plan.level(doc,"Staff",o.at)>0:continue
		var front:Vector3=o.node.transform*Vector3(0,0,.75)
		var at:=Vector2(front.x,front.z)
		if g.world.routes.nearest(at,.5)!=g.world.routes.INVALID:spots.append({"at":at,"level":2,"by":o.f.id})

# --- What to put on ---------------------------------------------------------

# The clothes for a wardrobe group, or an exact costume. Empty when what they have on will do.
func clothes(p,tag:String,uniform:={})->Dictionary:
	var body:Dictionary=p.identity.get("appearance",{})
	if not p.identity.get("personal",false):return {}
	if not uniform.is_empty():
		var Jobs=g.shifts.Jobs
		var chosen=Jobs.Rules.choose(g.outfits.catalogue,uniform,p.identity.model)
		return g.shifts.resolve(g,Jobs.outfit(p.identity.personal_items,uniform,chosen))
	if not tag:return {}
	# Nobody takes a change of clothes to the shops.
	if tag!="swimming" and g.config.get("day_out",false):return {}
	if tag=="swimming":
		var suit:Dictionary=g.behaviour.swimwear(p)
		return shady(p,suit if suit else g.outfits.bought(tag,p.identity.name,p.identity.model))
	return g.outfits.filtered(body,tag) if body.has("wardrobe") else {}

# Down to next to nothing, but not the hat. Some bring sunglasses, and it is always the same ones who do.
const SUNNY:=["straw","panama","boater","cap","visor","headscarf","bowler","sweatband"]
const SHADES:=["sun_aviator","sun_cat","sun_way"]
func shady(p,suit:Dictionary)->Dictionary:
	if suit.is_empty():return suit
	var now:Dictionary=normal(p)
	var who:=absi(hash(p.identity.name+"/sun"))
	var out:=suit.duplicate()
	var head=now.get("outer",{}).get("head")
	if head is Array and head[0].id in SUNNY and who%10<7:
		out.outer=out.get("outer",{}).duplicate()
		out.outer.head=head
	var face=now.get("extras",{}).get("face")
	if face==null and (who/10)%10<5:face=g.outfits.jewel_ids.get(SHADES[(who/100)%SHADES.size()])
	if face:
		out.extras=out.get("extras",{}).duplicate()
		out.extras.face=face
	return out

func wearing(p)->String:return p.mind.get("changed",{}).get("tag","swimming" if p.before_swim else "")
func normal(p)->Dictionary:
	return p.mind.changed.home if p.mind.has("changed") else p.before_swim if p.before_swim else p.outfit

# --- Where to do it ---------------------------------------------------------

# How they would go about it on the way to somewhere: {how, at}.
func plan(p,to:Vector2)->Dictionary:
	var shy:=modesty(p)
	var straight:float=p.here.distance_to(to)
	var under:={"how":"towel","at":to}
	var want:=1 if shy<45. else 2 if shy<75. else 3
	var best:={}
	var least:=INF
	# The best on offer has to do, however good that is.
	want=mini(want,spots.reduce(func(top,s):return maxi(top,s.level),0))
	for s in spots:
		if s.level<want and not (s.level==2 and shy<90.):continue
		var round:float=p.here.distance_to(s.at)+s.at.distance_to(to)-straight+(3-s.level)*shy*.05
		if round<least and not taken(p,s.at):
			least=round
			best={"how":"private","at":s.at}
	if shy<22.:return best if best and least<4. else under
	if best and least<=lerpf(8.,75.,shy*.01):return best
	if shy<72.:return under
	var lift=g.world.portals.get(g.config.get("lift",""))
	if lift!=null:
		var round:float=p.here.distance_to(lift)+lift.distance_to(to)-straight
		if best.is_empty() or round<least:return {"how":"lift","at":lift}
	return best if best else under

func taken(p,at:Vector2)->bool:
	for q in busy:if q!=p and busy[q].at.distance_to(at)<1.1:return true
	return g.local_cast().any(func(q):return q!=p and q.visible and q.here.distance_to(at)<.7)

# --- Doing it ---------------------------------------------------------------

# Start changing on the way to somewhere. False if there is nothing to change into.
func begin(p,recipe:Dictionary,tag:String,to:Vector2,keep:=false)->bool:
	if recipe.is_empty() or busy.has(p) or p==g.player and p.job:return false
	var way:=plan(p,to)
	busy[p]={"to":recipe,"tag":tag,"how":way.how,"at":way.at,"stage":"go","since":g.behaviour.elapsed,"home":normal(p),"keep":keep,"done":0,"tries":0}
	return true

func has(p)->bool:return busy.has(p)
func hidden(p)->bool:return busy.has(p) and busy[p].stage=="away"

# Whenever they have a moment. True while they are still at it.
func step(p)->bool:
	if not busy.has(p):return false
	var c:Dictionary=busy[p]
	p.cooldown=.2
	if c.stage=="on":
		if p.action:return true
		finish(p)
		return false
	if c.how=="towel":
		# Out of the way, and not on the road.
		if c.tries<4 and not g.spacing.vacant(g,p.here,[p]):
			c.tries+=1
			if p.go(p.here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.,2.4),.6):return true
		p.mind.why="Getting changed under a towel"
		return play(p,TOWEL)
	p.mind.why="Going up to change" if c.how=="lift" else "Off to get changed"
	if p.here.distance_to(c.at)>(2.2 if c.how=="lift" else .9):
		if g.behaviour.elapsed-c.since>PATIENCE or c.tries>5:
			# Not going to happen. Up in the lift if they cannot face it, or make the best of it.
			c.how="towel" if modesty(p)<80. or c.how=="lift" else "lift"
			c.at=g.world.portals.get(g.config.get("lift",""),p.here) if c.how=="lift" else p.here
			c.since=g.behaviour.elapsed
			c.tries=0
			return true
		if not p.go(c.at,1.8 if c.how=="lift" else .6):
			c.tries+=1
			p.cooldown=.8
		return true
	if c.how=="lift":
		p.halt()
		p.hide()
		p.collision_layer=0
		c.stage="away"
		c.until=g.behaviour.elapsed+randf_range(9.,20.)
		return true
	p.mind.why="Getting changed"
	return play(p,QUICK)

func play(p,how:Array)->bool:
	var c:Dictionary=busy[p]
	var clip:Dictionary=g.clip(p.styles,"prop",how[0])
	if clip.is_empty():
		finish(p)
		return false
	p.halt()
	p.equip({})
	p.action=clip.duplicate(true)
	p.clock=0.
	c.stage="on"
	c.marks=how
	return true

# Every moment, because clothes change in the middle of a clip.
func tick():
	for p in busy.keys():
		if not is_instance_valid(p):
			busy.erase(p)
			continue
		var c:Dictionary=busy[p]
		if c.stage=="away" and g.behaviour.elapsed>=c.until:
			p.show()
			p.collision_layer=2
			finish(p)
		elif c.stage=="on" and p.action and c.get("marks"):
			if c.done==0 and p.clock>=c.marks[1] and c.marks[1]>0:
				c.done=1
				g.outfits.dress(p,in_towel(p))
			elif c.done<2 and p.clock>=c.marks[2]:
				c.done=2
				g.outfits.dress(p,c.to)

# Nothing but a towel. They are holding on to it.
func in_towel(p)->Dictionary:
	var item:Dictionary=g.outfits.attached_ids.get("towel_body",{})
	if item.is_empty():return p.outfit
	return {"base":{},"outer":{"body":[item,hash(p.identity.name)%item.variants.size()]},"extras":{}}

func finish(p):
	var c:Dictionary=busy[p]
	busy.erase(p)
	count[c.how]+=1
	if c.done<2:g.outfits.dress(p,c.to)
	p.before_swim={}
	if c.tag:
		p.mind.changed={"tag":c.tag,"home":c.home,"keep":c.keep}
		g.behaviour.log_event(p,"Changed "+{"towel":"under a towel","lift":"upstairs","private":"in private"}[c.how])
	else:
		p.mind.erase("changed")
		count.back+=1
		g.behaviour.log_event(p,"Changed back")

# Called away in the middle of it. They end up in one thing or the other.
func drop(p):
	if not busy.has(p):return
	var c:Dictionary=busy[p]
	busy.erase(p)
	if not is_instance_valid(p):return
	if c.stage=="away":
		p.show()
		p.collision_layer=2
	if c.stage=="on" and p.action:
		p.action={}
		if c.done>0:
			g.outfits.dress(p,c.to)
			if c.tag:p.mind.changed={"tag":c.tag,"home":c.home,"keep":c.keep}
			else:p.mind.erase("changed")

# Straight back into their own clothes, for when nobody is looking.
func home(p):
	drop(p)
	if not p.mind.has("changed"):return
	g.outfits.dress(p,p.mind.changed.home)
	p.mind.erase("changed")
	g.behaviour.log_event(p,"Changed back")
