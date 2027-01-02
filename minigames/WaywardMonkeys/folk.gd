extends RefCounted
## What everybody makes of the monkey who has no net to swing. First whether they notice it at
## all, and then what sort of person they are. Temperaments, odds and lines are in folk.json.
## guest.gd is one of them doing something about it. Metres and seconds.
const Guest=preload("res://guest.gd")
const Creature=preload("res://runtime/animals/creature.gd")
const FAR:=11.
const CLOSE:=1.3         # nearer than this, there is a monkey whatever is in the sky
const GAZE:=2.2          # seconds of looking up at one bang
const USED_TO:=40.       # seconds before the same bell is worth looking up for again
const ROUND:=.1
const SETTLED:=.55       # seconds of keeping still before it is a statue
const SECRET:=1.25       # this far up, nobody thinks to look
var g
var m
var rules:={}
var busy:={}             # person -> guest.gd, for whoever is doing something about it
var doubt:={}            # person -> 0 to 1, how sure they are they saw something
var calm:={}             # person -> not bothered again before this
var nature_:={}
var wait:=0.
var seen:=0.             # the surest anybody is, for the eye on the screen
var rings:=0             # how many times anybody has fallen for it
var tolled:=-INF         # when a bell last made anybody look
var wow:=0.              # seconds that everybody goes on looking up
var hurried:={}          # person -> until when they are rushing about
var up:={}               # person -> how far back their head is, and what it was before
var spotted:=0.          # seconds since somebody last had a proper look
var count:={"noticed":0,"stolen":0,"minded":0,"returned":0,"grabbed":0,"thrown":0,"wriggled":0,"pushed":0,"helped":0,"kinds":{}}

func setup(game):
	g=game
	m=g.monkey
	var d=JSON.parse_string(FileAccess.get_file_as_string("res://folk.json"))
	if d is Dictionary:rules=d
	else:push_error("folk.json cannot be read")

# --- Being seen -------------------------------------------------------------

# How quickly somebody is becoming sure there is a monkey, each second. Nothing if they cannot see it.
func sight(p)->float:
	var by:Vector2=m.here-p.here
	var far:=by.length()
	if far>FAR or not p.visible or p.asleep or m.scare.lucky>0. or wow>0. and far>CLOSE:return 0.
	var fast:float=m.pace
	var turned:=Vector2(sin(p.rotation.y),cos(p.rotation.y)).dot(by/maxf(far,.01))
	# Behind them it has to be close, and in a hurry.
	if turned<.15 and not (far<2.4 and fast>3.):return 0.
	var eye:Vector3=p.global_position+Vector3.UP*(1.55 if not p.job else 1.2)
	if not g.posse.clear(eye,m.heart()):return 0.
	var rate:=lerpf(3.4,.35,clampf(far/FAR,0.,1.))
	# Nobody misses that.
	if m.jig.on:return rate*1.6
	# It is mostly movement that people notice.
	rate*=.30 if fast<.3 else .62 if fast<2.2 else 1.5
	if statue():
		# Nobody looks twice at a statue. Nearly nobody. They do wonder about the hat.
		rate*=clampf(.02+.24*decked(),0.,1.)*(5. if far<2. else 1.)
	elif hidden():rate*=.07
	# With a film on, there is something better to look at, and it is dark.
	if g.world.daylight.in_the_dark(m.position):rate*=.45
	if g.posse.uproar():rate*=.4
	if m.loot.guilt()>.5:rate*=1.5
	if p.chat!=null or p.job:rate*=.5
	return rate

# --- A bang ------------------------------------------------------------------

func bang(at:Vector3):
	g.menu.tell("bang","Everybody looks up at the bangs. That is the moment.",5.)
	stare()

# Nobody expects a bell. Straight after, they do.
func bell(_at:Vector3):
	if g.behaviour.elapsed-tolled<USED_TO:return
	tolled=g.behaviour.elapsed
	if g.bells.list.any(func(b):return b.tannoy and b.at.distance_to(_at)<.1):g.menu.tell("tolled","Everybody looks at the ceiling. That is where voices come from",4.)
	else:g.menu.tell("tolled","Everybody looks up to see what time it is",4.)
	stare()
	rings+=1
	if rings<=int(rules.get("bell",{}).get("times",99)):return jump_to_it()
	# Once is the time. Twice is the time as well. After that somebody has had a word.
	for p in g.people:
		if is_instance_valid(p) and p.visible and p.mind and p.mind.has("shift") and rules.bell.get("wise",{}).has(p.mind.shift.job.id):
			g.speech.say(p,rules.bell.wise[p.mind.shift.job.id].pick_random(),3.)
			break

# Some people do more than look. It must be time.
func jump_to_it():
	var said:=false
	for p in g.people:
		if not is_instance_valid(p) or not p.visible or not p.mind or not p.mind.has("shift") or p.driver:continue
		var r=rules.get("bell",{}).get(p.mind.shift.job.id)
		if not r is Dictionary:continue
		g.maintenance.cancel(p)
		p.mind.erase("flow")
		if p.job:p.job.cancel()
		p.mind.shift.next=0.
		p.cooldown=0.
		p.stride=float(r.hurry)
		hurried[p]=g.behaviour.elapsed+float(r.get("for",30.))
		if not p.job and not p.action:g.behaviour.paths.run(g.behaviour,p,r.does.pick_random())
		if not said or randf()<.35:
			said=true
			g.speech.say(p,r.says.pick_random(),2.6)

func calm_down():
	for p in hurried.keys():
		if is_instance_valid(p) and g.behaviour.elapsed<hurried[p]:continue
		if is_instance_valid(p):p.stride=1.
		hurried.erase(p)

func stare():
	wow=GAZE
	for p in g.people:
		if not is_instance_valid(p) or not p.visible or p.asleep or p.position.distance_to(m.position)>32.:continue
		if not up.has(p):up[p]={"how":0.,"set":Quaternion.IDENTITY,"was":Quaternion.IDENTITY,"bone":p.body.rig.find_bone("head")}

# Heads back, whatever the rest of them is doing.
func look_up(dt:float):
	wow=maxf(0.,wow-dt)
	for p in up.keys():
		var u:Dictionary=up[p]
		if not is_instance_valid(p) or u.bone<0:
			up.erase(p)
			continue
		u.how=move_toward(u.how,1. if wow>0. else 0.,dt*(4. if wow>0. else 1.4))
		var rig:Skeleton3D=p.body.rig
		var now:=rig.get_bone_pose_rotation(u.bone)
		# Not posed again since, so that is still ours.
		if now.is_equal_approx(u.set):now=u.was
		u.was=now
		u.set=now*Quaternion(Vector3.RIGHT,-.62*smoothstep(0.,1.,u.how))
		rig.set_bone_pose_rotation(u.bone,u.set)
		if u.how<=0. and wow<=0.:
			rig.set_bone_pose_rotation(u.bone,u.was)
			up.erase(p)

# Up on something, or under something, and keeping still.
func hidden()->bool:
	if m.jig.on:return false
	if statue() and decked()<3:return true
	if m.pace>.35 or m.tricks.doing in ["person","legs"]:return false
	if m.position.y-g.world.ground(m.here).y>SECRET:return true
	return not under().is_empty()

# How many things it has on that no sculptor would have thought of.
func decked()->int:return m.loot.holding().filter(func(w):return not w.get("stash",false)).size()

# Keeping still where there might have been a statue, or in among the clipped hedges. Not if anybody
# who is after it saw it get up there. What counts is poses in folk.json.
func statue()->bool:
	if m.still<SETTLED or not m.standing or m.tricks.doing or m.scare.stage or m.wet or m.glad:return false
	if spot_.at!=m.here:
		spot_={"at":m.here,"ok":plinth()}
	if not spot_.ok:
		return false
	if m.posing>0.:return true
	return not g.posse.keepers.values().any(func(k):return k.busy() and k.shut<.7 and k.gap()<16.)
var spot_:={"at":Vector2.INF,"ok":false}

func plinth()->bool:
	var d:Dictionary=rules.get("poses",{})
	var hit:Dictionary=m.tricks.ray(m.position+Vector3.UP*.15,m.position+Vector3.DOWN*.3)
	if hit and hit.collider.has_meta("thing"):
		var o=g.world.objects.get(hit.collider.get_meta("thing"))
		if o and o.f.get("model","") in d.get("on",[]) and m.position.y-g.world.ground(m.here).y>.3:return true
	for o in g.world.objects.values():
		if o.f.get("model","") not in d.get("among",[]) or not is_instance_valid(o.node):continue
		var box:AABB=o.node.mesh.get_aabb()
		if o.at.distance_to(m.here)<maxf(box.size.x,box.size.z)*.5+float(d.get("near",.8)):return true
	return false

func under()->Dictionary:
	var hit:Dictionary=m.tricks.ray(m.heart()+Vector3.UP*.1,m.heart()+Vector3.UP*.95)
	return hit if hit and hit.collider.has_meta("thing") else {}

# --- What sort of person ----------------------------------------------------

# Always the same for the same person. Personality tips the scales and does not decide it.
func nature(p)->String:
	var key:String=p.identity.name
	if nature_.has(key):return nature_[key]
	var t:Dictionary=p.mind.get("traits",{}) if p.mind else {}
	var odds:={}
	var total:=0.
	for kind in rules.get("natures",{}):
		var n:Dictionary=rules.natures[kind]
		if n.get("guests",false) and p.mind and p.mind.has("shift"):continue
		var v:float=n.base
		for trait_ in n.get("traits",{}):v+=(float(t.get(trait_,50))-50.)*float(n.traits[trait_])
		odds[kind]=maxf(0.,v)
		total+=odds[kind]
	var dice:=float(absi(hash([key,"monkey"]))%10000)/10000.*total
	var out:="ignore"
	for kind in odds:
		dice-=odds[kind]
		if dice<=0.:
			out=kind
			break
	nature_[key]=out
	return out

# Would be delighted to have a monkey on their head. Not many people really would.
func fond(p)->bool:
	if nature(p) not in ["aww","laugh","photo"]:return false
	var t:Dictionary=p.mind.get("traits",{}) if p.mind else {}
	return (float(t.get("pleasant",50))+float(t.get("adventure",50)))*.5>=float(rules.get("fond",62))

func say(p,kind:String,seconds:=2.2,what:={}):
	var list:Array=rules.get("says",{}).get(kind,[])
	if list.is_empty() or not is_instance_valid(p):return
	var text:String=list.pick_random()
	if what:text=text.replace("{thing}",m.loot.title(what).to_lower())
	g.speech.say(p,text,seconds)

func at_leisure(p)->bool:
	return p.mind and p.floor_id==g.map_id and p.visible and not p.asleep and p.driver==null and not p.swim.phase and p.orders=="Explore" and not p.order and not g.commute.holds(p) and not g.trips.has(p) and not g.pastimes.changing.has(p) and not p.mind.get("visit",{})

func hand(p,what:String,more:={})->bool:
	if not is_instance_valid(p) or p==g.player:return false
	var k=busy.get(p)
	if k==null:
		if g.posse.keepers.has(p) or not at_leisure(p):return false
		k=Guest.new()
		k.setup(g.posse,p,{"run":3.6},"guest")
		k.folk=self
		busy[p]=k
	return k.begin(what,more)

# --- Every step -------------------------------------------------------------

func tick(dt:float):
	for p in busy.keys():
		var k=busy[p]
		if not is_instance_valid(p) or not k.busy():
			busy.erase(p)
			if is_instance_valid(p):calm[p]=g.behaviour.elapsed+randf_range(10.,22.)
	spotted+=dt
	wait-=dt
	if wait>0.:return
	wait=ROUND
	calm_down()
	seen=0.
	if g.posse.winner!=null:return
	for p in g.local_cast():
		if p==g.player or not p.mind or busy.has(p):continue
		var rate:=sight(p)
		var now:float=clampf(doubt.get(p,0.)+(rate if rate>0. else -.45)*ROUND,0.,1.)
		doubt[p]=now
		if g.posse.keepers.has(p):
			# They have their own ideas about it. See posse.gd.
			seen=maxf(seen,g.posse.keepers[p].doubt)
			continue
		seen=maxf(seen,now)
		if now>=1.:
			spotted=0.
			p.mind.gaze={"at":m.here,"until":g.minutes+.6}
			if g.behaviour.elapsed>calm.get(p,-INF):react(p)

func react(p):
	calm[p]=g.behaviour.elapsed+randf_range(9.,18.)
	count.noticed+=1
	var kind:=nature(p)
	# Even the keenest has something else on their mind now and then.
	if randf()<float(rules.get("distracted",.2)):kind="ignore"
	var n:Dictionary=rules.natures.get(kind,{})
	var far:float=p.here.distance_to(m.here)
	if far>float(n.get("within",99.)):kind="ignore"
	count.kinds[kind]=count.kinds.get(kind,0)+1
	# Comfortably sat down. They can say something without getting up.
	if p.job or p.chat!=null or kind=="ignore" or not hand(p,kind):
		if randf()<(.5 if kind!="ignore" else .2):say(p,kind)
		if kind in ["scream","shoo"] and far<2.6:m.scare.flinch(p)

# --- It is dancing ----------------------------------------------------------

# Whoever was always going to like it finds a peanut in their pocket. One at a time.
func admire(jig):
	var d:Dictionary=rules.get("tips",{})
	if not jig.ready() or jig.since<float(d.get("after",1.5)):return
	var near:=[]
	for p in g.local_cast():
		if p==g.player or not p.mind or g.posse.keepers.has(p) or nature(p) not in d.get("natures",[]):continue
		if g.behaviour.elapsed<jig.tipped.get(p,-INF) or busy.has(p) and (busy[p].doing!="fuss" or busy[p].kind=="peanut"):continue
		# Not if that is their hat.
		if m.loot.holding().any(func(w):return is_same(w.get("owner"),p)):continue
		var far:float=p.here.distance_to(m.here)
		if far<1. or far>float(d.get("within",8.)) or sight(p)<=0.:continue
		near.append([far,p])
	if near.is_empty():return
	near.sort_custom(func(a,b):return a[0]<b[0])
	var p=near[0][1]
	var again:Array=d.get("again",[14,26])
	jig.tipped[p]=g.behaviour.elapsed+randf_range(again[0],again[1])
	calm[p]=g.behaviour.elapsed+12.
	p.mind.gaze={"at":m.here,"until":g.minutes+1.}
	if busy.has(p) and busy[p].another("peanut"):return
	# Sat down with a cup of tea. They have one arm free.
	if p.job or p.chat!=null or not hand(p,"peanut"):
		say(p,"peanut",2.2)
		jig.tossed(p.global_position+Vector3.UP*1.1+(m.position-p.global_position).normalized()*.35,p)

# --- Things that happen to them ---------------------------------------------

func climbed(p):
	if g.posse.keepers.has(p):
		g.posse.keepers[p].mount()
		return
	hand(p,"climbed")
func ridden(_p):pass

# Somebody has been in the way of a hose. Off comes the hat.
func soaked(p,way:Vector2):
	unhat(p,way)
	if not hand(p,"soaked"):say(p,"soaked")

# It goes that way, and is anybody's.
func unhat(p,way:Vector2):
	for row in g.animals.hats.wearing(p):
		if row.what.slot!="head":continue
		g.animals.hats.undress(p,row.what)
		var q:Vector2=g.world.routes.safe(p.here+way.rotated(randf_range(-.6,.6))*randf_range(1.2,2.2))
		var at:Vector3=g.world.ground(q)
		g.animals.toss(g.animals.likeness(row.what),row.at,at,.6,func():m.loot.place(row.what,at,randf()*360.))
		return
func sprung(p):if busy.has(p) and busy[p].key not in ["monkey_off","monkey_unseat"]:busy[p].dismount()
func between(p):
	if g.posse.keepers.has(p):return
	if not hand(p,"between"):say(p,"between")

# It has something. Whose was it, and do they mind?
func stolen(what:Dictionary,at:Vector3,owner_,how:String):
	if g.posse.keepers.is_empty() and g.people.is_empty():return
	count.stolen+=1
	var minds:=Creature.minded(what.asset)
	var from:=Vector2(at.x,at.z)
	if what.has("shop") and g.posse.robbed(what):return
	if owner_==null:
		# Whoever is nearest will do, if they were looking.
		var most:=6.5
		for p in g.local_cast():
			if p==g.player or not p.mind or p.asleep or g.posse.keepers.has(p):continue
			var far:float=p.here.distance_to(from)
			if far>most or not g.posse.clear(p.global_position+Vector3.UP*1.4,m.heart()) or far>1.8 and sight(p)<=0.:continue
			if what.has("shop") and g.shop.keeper(p):far*=.3
			most=far
			owner_=p
	if owner_==null or not is_instance_valid(owner_) or g.posse.keepers.has(owner_):return
	what.owner=owner_
	doubt[owner_]=1.
	spotted=0.
	calm[owner_]=g.behaviour.elapsed+12.
	if randf()>=minds:
		say(owner_,"let it have it",2.6,what)
		if randf()<.6 and not (busy.has(owner_) and busy[owner_].doing=="climbed"):hand(owner_,"laugh")
		return
	count.minded+=1
	say(owner_,"robbed",2.6,what)
	if minds>.55:g.posse.alarm(from)
	hand(owner_,"robbed",{"what":what})
	rally(owner_,what,minds)

# Stop, thief! The better the thing, the further it carries and the more people come.
func rally(owner_,what:Dictionary,minds:float):
	var h:Dictionary=rules.get("help",{})
	var most:=0
	for row in h.get("most",[]):if minds>=float(row[0]):most=int(row[1])
	if most<=0:return
	var near:=[]
	var own:Dictionary=g.register.party(g.register.of(owner_))
	for p in g.local_cast():
		if p==owner_ or p==g.player or not p.mind or p.asleep or g.posse.keepers.has(p) or busy.has(p) or not at_leisure(p):continue
		var far:float=p.here.distance_to(owner_.here)
		if far>float(h.get("hears",9.))*(.5+minds*.7) or far>3.5 and g.world.routes.walled(p.here,owner_.here):continue
		var odds:float=h.get("natures",{}).get(nature(p),.3)
		# Yours is ours.
		if own and g.register.party(g.register.of(p)).get("id","")==own.get("id","-"):odds+=.45
		if randf()<odds*(.45+minds*.55):near.append([far,p])
	near.sort_custom(func(a,b):return a[0]<b[0])
	for i in mini(most,near.size()):
		if hand(near[i][1],"help",{"what":what,"whose":owner_,"wait":near[i][0]*.05+randf_range(.05,.5)}):count.helped+=1

# Put it back where it was, or on again.
func returned(what:Dictionary):
	count.returned+=1
	m.loot.give_back(what)
