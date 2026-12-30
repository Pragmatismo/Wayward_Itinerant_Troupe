extends RefCounted
## Things that come off people. A monkey up on somebody's shoulders and away with their hat, the
## bargaining afterwards, and getting it back on. What it may take is snatches in its species file.
## Which garment comes off as which prop is in clothing/undressing.json for hats and worn in
## animals/carry.json for the rest. Metres and seconds.
const Creature=preload("res://runtime/animals/creature.gd")
const Handling=preload("res://runtime/handling.gd")
const Cat=preload("res://catalog.gd")
const LONG=170.          # how long anybody goes on about it
const PATIENCE=3         # peanuts
const AGAIN=[70.,190.]   # between one and the next, whoever does it
const SIGHT=42.          # spots a hat this far off
const NEAR=4.2           # as close as somebody goes to bargain
const SAYS={
	"gone":["My {hat}!","Give me back my {hat}!","Oi! I was wearing that!","It's had my {hat}!","I felt FINGERS."],
	"offer":["Peanut? Peanut for the {hat}?","Now. Let's be sensible about this.","I've a peanut here with your name on it.","You want this. I want that.","This is a very good offer."],
	"again":["You've HAD one!","Another? Oh, for heaven's sake.","It's haggling. It's actually haggling.","That was my last… all right. Last but one."],
	"back":["Pleasure doing business.","Thank you. It's warm.","There. Nobody needs to know about this.","And it still fits.","I'll check it for passengers later."],
	"found":["There you are.","It's only been chewed a bit.","No harm done. Apart from the smell."],
	"keep":["Fine. Keep it. It suits you.","That was a present from my mother-in-law. Keep it.","I'm not buying my own {hat} back.","You'll be hearing from me."]}
var herd                 # animals.gd
var g
var lost:={}             # owner -> {"what","who","o","fed","next","until","tries","off"}
var due:=0.
var count:={"taken":0,"back":0,"found":0,"kept":0,"offers":0}

func setup(animals):
	herd=animals
	g=animals.g

func clear():lost.clear()

func say(p,kind:String,what:={},seconds:=2.8):
	var called:String=Cat.entries.get(what.get("asset",""),{}).get("title","hat").to_lower()
	g.speech.say(p,SAYS[kind].pick_random().replace("{hat}",called),seconds)

# --- What comes off, and goes on again --------------------------------------

# Everything somebody has on that something quick could have off them.
func wearing(p)->Array:
	var out:=[]
	if p.preview or not p.outfit:return out
	var rig:Skeleton3D=p.body.rig
	var top:Vector3=(rig.global_transform*rig.get_bone_global_pose(rig.find_bone("head"))).origin
	var table:Dictionary=Creature.book().get("worn",{})
	for part in ["outer","extras"]:
		for slot in p.outfit.get(part,{}):
			var item=p.outfit[part][slot]
			var gives:=[]
			if part=="outer" and slot=="head":
				var r:Dictionary=Handling.rules(g.base).head
				gives=[r.asset,Handling.look(p,r)]
			else:
				var id:String=item[0].id if item is Array and item and item[0] is Dictionary else item.get("id","") if item is Dictionary else str(item)
				gives=table.get(id,[])
			if gives.is_empty():continue
			var what:={"asset":gives[0],"variant":gives[1] if gives.size()>1 else "","state":"","name":Cat.entries.get(gives[0],{}).get("title",gives[0]),"part":part,"slot":slot,"item":item,"of":p}
			if slot=="head":what.mesh=g.outfits.loose_hat(p)
			var at:Vector3=top+Vector3.UP*({"head":.16,"face":.06}.get(slot,-.12))
			out.append({"what":what,"at":at,"from":Transform3D(p.global_basis,at),"kind":"worn","who":p})
	return out

func undress(p,what:Dictionary):
	var now:Dictionary=p.outfit.duplicate()
	now[what.part]=now[what.part].duplicate()
	now[what.part].erase(what.slot)
	g.outfits.dress(p,now)

func dress(what:Dictionary):
	var p=what.of
	if not is_instance_valid(p) or not p.outfit or p.outfit.get(what.part,{}).has(what.slot):return
	var now:Dictionary=p.outfit.duplicate()
	now[what.part]=now.get(what.part,{}).duplicate()
	now[what.part][what.slot]=what.item
	g.outfits.dress(p,now)

# --- Taking it --------------------------------------------------------------

func tempting(a)->Array:
	var out:=[]
	var slots:Dictionary=a.def.get("snatches",{})
	if slots.is_empty() or g.behaviour.elapsed<due or not a.holding().is_empty():return out
	for p in herd.about(a.global_position,SIGHT):
		if not easy(a,p):continue
		for row in wearing(p):
			if slots.has(row.what.slot) and randf()<slots[row.what.slot] and not Creature.way(row.what).is_empty():out.append([p,row.what.slot])
	return out

# Somebody who is not going anywhere, and not up to anything.
func easy(a,p)->bool:
	return p!=g.player and p.mind and p.visible and not p.asleep and not p.action and not p.order and not p.swim.phase and not lost.has(p) and p.orders=="Explore" and not p.moving() and not g.events.has(p) and not g.trips.has(p) and not g.commute.holds(p) and not g.romance.holds(p) and not (p.job and p.mind.has("shift")) and herd.allowed(a,p.here)

func head(p)->Vector3:
	var rig:Skeleton3D=p.body.rig
	return (rig.global_transform*rig.get_bone_global_pose(rig.find_bone("head"))).origin

func snatch(a,p,slot:String)->bool:
	var top:=head(p)
	var at:=Vector2(top.x,top.z)
	var behind:Vector2=herd.stand(a,at-Vector2(sin(p.rotation.y),cos(p.rotation.y))*.75)
	if behind.distance_to(at)>1.6 or not a.walk_to(behind,true,{"daring":true}):return false
	due=g.behaviour.elapsed+15.
	a.call_(func():
		if not is_instance_valid(p) or not easy(a,p) or a.global_position.distance_to(g.world.ground(Vector2(head(p).x,head(p).z)))>1.9:return
		a.hop(head(p)+Vector3.UP*.12,{"daring":true})
		a.act("take",func():off(a,p,slot),{"daring":true})
		a.call_(func():
			var away:Vector2=herd.stand(a,a.here+(a.here-p.here).normalized().rotated(randf_range(-.6,.6))*1.4 if is_instance_valid(p) and a.here.distance_to(p.here)>.05 else a.here+Vector2.RIGHT.rotated(randf()*TAU)*1.4)
			a.hop(g.world.ground(away),{"daring":true})
			if a.holding().is_empty():return
			# Out of reach, and no further. It knows how this goes.
			for k in 8:
				var to:Vector2=herd.stand(a,away+(away-p.here).normalized().rotated(randf_range(-.8,.8))*randf_range(3.5,5.5)) if is_instance_valid(p) else away
				if to.distance_to(p.here)>3.2 and a.walk_to_from(away,to,true,{"daring":true}):break
			var fun:Array=a.body.amusements()
			a.rest(fun[0] if fun else "sit",randf_range(4.,7.),{"look":p,"bold":true})
			a.rest("sit",randf_range(25.,40.),{"look":p,"bold":true})
			a.glance(p,20.),{"daring":true}),{"daring":true})
	return true

func off(a,p,slot:String):
	if not is_instance_valid(p) or not a.holding().is_empty():return
	var row={}
	for r in wearing(p):if r.what.slot==slot:row=r
	if row.is_empty():return
	var what:Dictionary=row.what
	undress(p,what)
	var n:MeshInstance3D=herd.likeness(what)
	g.world.add_child(n)
	n.global_transform=row.from
	a.take(n,what)
	if is_instance_valid(n) and not n.is_queued_for_deletion() and n.get_parent()==g.world:n.queue_free()
	a.pest=minf(1.,a.pest+.3)
	a.say("happy")
	what.bored=g.behaviour.elapsed+LONG*randf_range(.8,1.1)
	count.taken+=1
	due=g.behaviour.elapsed+randf_range(AGAIN[0],AGAIN[1])
	herd.count.stolen+=1
	lost[p]={"what":what,"who":a,"o":null,"fed":0,"next":0.,"until":g.behaviour.elapsed+LONG,"tries":0,"off":false}
	say(p,"gone",what)
	herd.remember(p,a,"hat")
	herd.scorn(a,p,.05)
	g.feelings.moment(p,"negative","%s took their %s"%[a.name_(),str(what.name).to_lower()],"",herd.topic(a))
	g.note("%s has %s's %s"%[a.name_().capitalize(),p.identity.name,str(what.name).to_lower()])
	if p.chat!=null:p.chat.leave(p)
	if p.job:
		if p.job.leader==p and not p.job.leaving:p.job.cancel()
	else:
		p.halt()
		herd.gesture(p,"monkey_gone")

# The hat it has on its head, or had before it was given something to eat.
func on(a)->Dictionary:
	var what:Dictionary=a.holding()
	what=what.get("kept",{}) if what.get("kept",{}) else what
	return what if what.has("of") else {}

# Something has picked it up off the ground before they could.
func taken(a,what:Dictionary):
	if not what.has("of") or not lost.has(what.of):return
	what.bored=g.behaviour.elapsed+LONG*.6
	lost[what.of].merge({"what":what,"who":a,"o":null,"fed":0,"next":0.,"tries":0,"off":false,"until":g.behaviour.elapsed+LONG},true)

# --- Getting it back --------------------------------------------------------

func free_(p,h:Dictionary)->bool:
	return p.orders=="Explore" and not p.job and not p.order and not p.action and not p.asleep and not p.swim.phase and not p.mind.visit and not p.mind.has("chasing") and not p.chat and not g.events.has(p) and not g.trips.has(p) and not g.commute.busy(p) and not g.mischief.busy(p) and not g.romance.holds(p) and not g.pastimes.changing.has(p) and (p.held.is_empty() or p.held.asset==h.what.asset)

# It is on the ground somewhere.
func dropped(what:Dictionary,o):
	var h:Dictionary=lost.get(what.of,{})
	if h.is_empty():
		h={"what":what,"who":null,"fed":0,"next":0.,"tries":0,"off":false}
		lost[what.of]=h
	h.o=o
	h.what=what
	h.who=null
	h.tries=0
	h.next=0.
	h.off=false
	h.until=g.behaviour.elapsed+LONG

# True while that is what somebody is doing about it.
func step(p)->bool:
	var h:Dictionary=lost.get(p,{})
	if h.is_empty():return false
	var a=h.who
	if g.behaviour.elapsed>h.until or p.mind.needs.has("toilet") or p.outfit.get(h.what.part,{}).has(h.what.slot) or p.before_swim:
		lost.erase(p)
		return false
	if not free_(p,h):return false
	p.cooldown=.3
	if p.held:return on_it_goes(p,h)
	if h.o!=null:
		if not is_instance_valid(h.o.node) or not g.world.objects.has(h.o.f.id):
			lost.erase(p)
			return false
		h.tries+=1
		if h.tries>9:
			lost.erase(p)
			return false
		p.mind.why="Getting their %s back"%str(h.what.name).to_lower()
		if p.here.distance_to(h.o.at)>1.7:
			if not p.go(g.world.routes.safe(h.o.at),1.2):lost.erase(p)
			return true
		h.found=true
		if not Handling.approach(p,h.o):lost.erase(p)
		return true
	if not is_instance_valid(a) or a not in herd.list or not is_same(on(a),h.what):
		# In the air, or gone for good.
		if g.behaviour.elapsed<=h.get("air",0.):return true
		lost.erase(p)
		return false
	if h.off:return false
	return bargain(p,a,h)

func bargain(p,a,h:Dictionary)->bool:
	var temper:Dictionary=p.mind.get("traits",{})
	if h.tries==0 and h.fed==0:
		h.tries=1
		# Some people do not negotiate.
		if randf()<clampf(.18+(temper.get("temper",50)-50)*.006-(temper.get("pleasant",50)-50)*.004,.04,.6):
			herd.shoo(p,a)
			return true
	p.mind.why="Negotiating with "+a.name_()
	if g.behaviour.elapsed<h.next:
		herd.turn_to(p,a)
		return true
	var d:float=p.here.distance_to(a.here)
	if d>maxf(NEAR,a.room_for(p)*1.05)+.35:
		h.tries+=1
		p.stride=.8
		if h.tries>14 or not p.go(g.world.routes.safe(a.here+(p.here-a.here).normalized()*NEAR),.6):give_up(p,h)
		return true
	p.stride=1.
	if h.fed>=PATIENCE:
		give_up(p,h)
		return true
	if a.busy():return true
	h.fed+=1
	h.next=g.behaviour.elapsed+15.
	count.offers+=1
	say(p,"offer" if h.fed==1 else "again",h.what)
	herd.feed(p,a)
	g.behaviour.log_event(p,p.mind.why)
	return true

func give_up(p,h:Dictionary):
	h.off=true
	p.stride=1.
	count.kept+=1
	say(p,"keep",h.what,3.2)
	herd.gesture(p,"monkey_tell_off")

# It has had something to eat from somebody. Is that enough?
func paid(a,by):
	var what:Dictionary=a.holding()
	if not what.has("of"):return
	var h:Dictionary=lost.get(what.of,{})
	# The first offer is not always the best one.
	if h and h.fed<PATIENCE and randf()<.12+maxf(0.,a.trait_("mischief"))*.003:
		h.next=minf(h.next,g.behaviour.elapsed+3.)
		a.rest("beg",9.,{"look":by,"bold":true})
		return
	var to=what.of if is_instance_valid(what.of) and what.of.visible and what.of.here.distance_to(a.here)<9. else by
	if h:h.next=INF
	a.rest("sit",.7,{"look":to,"bold":true})
	a.next({"do":"act","clip":"throw","then":Callable(),"bold":true,"release":throw_back.bind(a,to)})
	a.call_(func():a.say("happy"))

func throw_back(a,to):
	var what:Dictionary=a.holding()
	if what.is_empty() or not is_instance_valid(to):return
	herd.carried.erase(a)
	a.empty_hands()
	var h:Dictionary=lost.get(what.of,{})
	if h:h.air=g.behaviour.elapsed+3.
	var hands:Vector3=to.position+to.basis.z*.34+Vector3.UP*1.25
	herd.toss(herd.likeness(what),a.body.joint("hand_R"),hands,.7,func():
		if to!=what.of or not lost.has(to) or not free_(to,h) or to.held or to.here.distance_to(Vector2(hands.x,hands.z))>.8:
			var q:Vector2=g.world.routes.safe(Vector2(hands.x,hands.z))
			herd.lay(what,g.world.ground(q))
			return
		herd.turn_to(to,a)
		to.receive(what.asset,what.variant)
		on_it_goes(to,h))

func on_it_goes(p,h:Dictionary)->bool:
	var what:Dictionary=h.what
	var clip:Dictionary=g.clip(p.styles,"prop","put_on_hat") if what.slot=="head" else {}
	p.halt()
	lost.erase(p)
	var then:=func():
		if not is_instance_valid(p):return
		if p.held and p.held.asset==what.asset:p.remove_held()
		dress(what)
	if clip and p.held:
		p.action=Handling.fit(clip.duplicate(true),p.held)
		p.clock=0.
		herd.later.append([g.behaviour.elapsed+float(clip.on)/clip.fps,then])
	else:then.call()
	count["found" if h.get("found",false) else "back"]+=1
	say(p,"found" if h.get("found",false) else "back",what)
	g.feelings.moment(p,"positive","got their %s back"%str(what.name).to_lower(),"",{"topic":"animal","what":"a monkey"})
	return true

func tick():
	# It lets go by itself when it is bored of it.
	for a in herd.carried.keys():
		if is_instance_valid(a) and a.holding().get("bored",INF)<g.behaviour.elapsed:a.drop_it()
	for p in lost.keys():
		# Nobody forgets because they were busy.
		if is_instance_valid(p) and (p.job or g.events.has(p) or g.trips.has(p)):lost[p].until=maxf(lost[p].until,g.behaviour.elapsed+60.)
		if not is_instance_valid(p) or p.floor_id!=g.map_id or g.behaviour.elapsed>lost[p].until:lost.erase(p)
