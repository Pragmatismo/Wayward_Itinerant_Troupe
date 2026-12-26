extends RefCounted
## People doing things they are not supposed to. Nothing here knows about bars or pools.
## Something is off limits because of what it is and when: it is shut, it is there for the
## staff to use, or it is somewhere painted for staff. Put different things on the map and
## people will find different ways to misbehave.
## Whether they do comes down to nerve, who is about, and luck.
## Being noticed is separate. The game looks at what everybody is doing, however they
## came to be doing it, and anybody who can see them makes up their own mind about it.
const Lib=preload("res://brochure/activity_library.gd")
const Words=preload("res://runtime/talk/words.gd")
const SIGHT=13.
const WALL=4          # the layer walls are on
const SHUT=.45
const SEAT=.27
const STAFFS=.55
const PRIVATE=[0.,.2,.45,.7]
const FAR=45.
const FORGET=2880.    # two days, and then it is old news
const NIGHTFALL=1230.
var g
var voice=preload("res://runtime/guests/voice.gd").new()
var at_it:={}         # who -> what they are up to
var words_with:={}    # who is on the way over -> who they are after
var last:=-1.
# For tuning and for the check.
var tally:={"done":0,"caught":0,"away":0,"joined":0,"told":0,"blind":0,"dared":0}

func setup(game):
	g=game
	voice.read(g.base.path_join("people/voices/mischief.txt"))

func floor_changed():
	at_it.clear()
	words_with.clear()

func amount()->float:return g.talk.settings.values.naughty

# --- What is off limits -----------------------------------------------------

static func is_water(thing:Dictionary)->bool:return thing.has("pool")
static func key(thing:Dictionary)->String:return "pool:"+str(thing.pool.get("id",thing.pool.get("name",""))) if is_water(thing) else str(thing.f.get("id",""))
static func site(thing:Dictionary)->Vector2:return thing.deck if is_water(thing) else thing.at

func employed(p)->bool:return g.register.of(p).get("kind","")=="staff"

# Equipment for the people who work here, whatever it is. Guests may heat up their own lunch.
func staff_kit(model:String)->bool:return not g.behaviour.data.get("services",{}).has(model) and not g.feelings.activity_of(model) and g.feelings.activity_of(model,true)!=""

# A capital wherever a sentence starts.
static func start_big(text:String)->String:
	for i in text.length():
		if i==0 or i>1 and text[i-1]==" " and text[i-2] in ".!?":text[i]=text[i].to_upper()
	return text

# How much somebody ought not to, from 0 to 1, and why.
func wrong(p,thing:Dictionary,serving:=false)->Dictionary:
	if p.mind.has("shift"):return {"how":0.,"why":""}
	var parts:={}
	if is_water(thing):
		if not g.schedule.pool_open(thing):parts.shut=SHUT
	# A chair is still a chair at midnight.
	elif not g.schedule.usable(thing):parts.shut=SEAT if g.talk.SEATS.any(func(w):return thing.f.model.contains(w)) else SHUT
	if not employed(p):
		if not is_water(thing) and (serving or staff_kit(thing.f.get("model",""))):parts.staff=STAFFS
		parts.private=PRIVATE[clampi(g.behaviour.levels(site(thing)).x,0,3)]
	var fine:=1.
	var why:=""
	var most:=0.
	for id in parts:
		fine*=1.-parts[id]
		if parts[id]>most:
			most=parts[id]
			why=id
	return {"how":1.-fine,"why":"help" if serving and why=="staff" else why}

# --- Nerve ------------------------------------------------------------------

# Rule breakers and thrill seekers have the most. A drink, the dark and good company help.
func nerve(p)->float:
	var m:Dictionary=p.mind
	var t:Dictionary=m.get("traits",{})
	var v:float=.27+(50.-t.get("rules",50))*.0065+(t.get("adventure",50)-50.)*.0035+(t.get("fun",50)-50.)*.003
	v+=minf(.15,m.get("drinks",0)*.06)
	if g.rest.late():v+=.08
	v+=clampf((m.get("mood",60.)-60.)*.002,-.06,.08)
	var r:Dictionary=g.register.of(p)
	var company:=0
	for l in r.get("links",[])+r.get("met",[]):
		if l.bond<45:continue
		var q=g.register.actor(g.register.records.get(l.id,{}))
		if q and q!=p and q.floor_id==p.floor_id and q.here.distance_squared_to(p.here)<49.:company+=1
	v+=minf(.14,company*.07)+r.get("daring",0.)
	return clampf(v,0.,1.)

func needs(how:float)->float:return .24+how*.36

# It comes and goes. Even the worst behaved spend most of the day behaving.
func restless(p)->bool:
	if amount()<=0. or p==g.player:return false
	var m:Dictionary=p.mind
	if g.minutes>m.get("itch",{}).get("until",-INF):
		m.itch={"until":g.minutes+randf_range(35.,80.),"on":randf()<nerve(p)*(.85 if g.rest.late() else .42)*amount()}
	return m.itch.on

# People who would have something to say about it, as far as anybody can tell from here.
func eyes(p,at:Vector2)->float:
	var sum:=0.
	for q in g.local_cast():
		if q==p or q.asleep or not q.visible or not q.mind:continue
		var d:float=q.here.distance_to(at)
		if d>SIGHT:continue
		var bother:float=1. if q.mind.has("shift") else q.mind.get("rules",50)*.004
		if g.talk.tie(g.register.of(p),g.register.of(q).get("id","")).get("bond",0)>=45:bother*=.15
		sum+=bother*(1.-d/SIGHT)
	return sum

func others_at(thing:Dictionary,p)->int:
	var id:=key(thing)
	return at_it.values().filter(func(e):return e.key==id and e.p!=p).size()

# What being off limits does to the appeal of something, in the points used for choosing.
# Nothing at all if they would not dream of it.
func price(p,thing:Dictionary):
	if not is_water(thing) and g.events.aside(thing.f.id):return null
	var w:=wrong(p,thing)
	if w.how<=0.:return 0.
	if bold(p,key(thing)):return 4.
	var n:=nerve(p)
	if w.how<.25:return (n-.7)*8.
	if not restless(p) or n<needs(w.how):return null
	return w.how*(n*26.-19.)-eyes(p,site(thing))*w.how*13.*(1.2-n)+minf(9.,others_at(thing,p)*4.)

func fancies(p,lane:Dictionary)->bool:
	var v=price(p,lane)
	return v!=null and v>-5. and randf()<.6

# Nobody serving, so they would have to see to it themselves.
func would_help(p,o)->bool:
	if p.mind.has("shift") or g.events.aside(o.f.id):return false
	if bold(p,"help:"+o.f.id):return true
	if not restless(p) or nerve(p)<needs(wrong(p,o,true).how):return false
	return eyes(p,o.at)<.35+nerve(p)*.5

# --- Going through with it --------------------------------------------------

func dare(p,id:String,minutes:=50.):
	if not p.mind.has("cheek"):p.mind.cheek={}
	p.mind.cheek[id]=g.minutes+minutes

func bold(p,id:String)->bool:return p.mind.get("cheek",{}).get(id,-INF)>g.minutes

# The last look round before they do it.
func go_ahead(p,thing:Dictionary)->bool:
	var w:=wrong(p,thing)
	if w.how<=0. or bold(p,key(thing)):return true
	if w.how<.25 or p==g.player:return g.schedule.welcome(p,thing) if not is_water(thing) else true
	var v=price(p,thing)
	if v==null or v<-9.:
		p.mind.why="Thought better of it"
		return false
	dare(p,key(thing))
	return true

# Last orders, and somebody is not going anywhere. Asked once each time it shuts.
func stays(p,thing:Dictionary)->bool:
	if amount()<=0. or employed(p):return false
	var id:=key(thing)
	if bold(p,id):return true
	if not p.mind.has("asked"):p.mind.asked={}
	if p.mind.asked.get(id,-INF)>g.minutes:return false
	p.mind.asked[id]=g.minutes+420.
	var w:=wrong(p,thing)
	var n:=nerve(p)
	if n<needs(w.how) or randf()>n*amount():return false
	dare(p,id,randf_range(15.,55.))
	g.behaviour.log_event(p,"Staying put")
	return true

# Straight there, along with anybody else who is in on it.
func off_to(p,thing:Dictionary):
	var m:Dictionary=p.mind
	dare(p,key(thing),70.)
	m.plan=[{"kind":"swim","label":"Swim","at":thing.deck,"lane":thing,"beach":true} if is_water(thing) else {"kind":"object","id":thing.f.id,"at":thing.at,"label":thing.f.name,"beach":g.behaviour.preferred.has(thing.f.model)}]
	m.erase("resume")
	m.erase("pool_retry")
	if p.job and p.job.automatic and not p.job.leaving:p.job.cancel()
	p.cooldown=.3

# Another way in for the next one, or another one like it.
func beside(p,thing:Dictionary)->Dictionary:
	if is_water(thing):
		var ways:Array=g.lanes.filter(func(l):return l.pool==thing.pool or key(l)==key(thing))
		return ways.pick_random() if ways else thing
	if not g.orders.busy(thing):return thing
	for o in g.active_objects:
		if o.f.model==thing.f.model and o.at.distance_to(thing.at)<9. and not g.orders.busy(o) and not g.events.aside(o.f.id):return o
	return {}

# --- Dares ------------------------------------------------------------------

# The most tempting thing within reach that somebody ought to leave alone.
func temptation(p)->Dictionary:
	var best:={}
	var score:=2.5
	var pool:Array=g.lanes.filter(func(l):return not g.schedule.pool_open(l))
	pool.shuffle()
	pool=pool.slice(0,3)
	for i in mini(60,g.active_objects.size()):pool.append(g.active_objects.pick_random())
	for thing in pool:
		var d:float=site(thing).distance_to(p.here)
		if d>FAR:continue
		if not is_water(thing):
			if g.events.aside(thing.f.id) or g.orders.busy(thing) or g.orders.rules.has(thing.f.model):continue
			var data:Dictionary=g.graph_for(p,thing)
			if data.is_empty() or data.get("story",false) or data.has("service_request"):continue
		var w:=wrong(p,thing)
		if w.how<.25 or w.how>.8:continue
		var id:=activity(thing)
		if not Lib.activities.get(id,{}).get("icon",""):continue
		var v:float=w.how*5.+(g.feelings.mood_step(p,id)*2. if Lib.is_need(id) else 0.)+randf()*4.-d*.07-eyes(p,site(thing))*3.
		if v>score:
			score=v
			best=thing
	return best

func activity(thing:Dictionary)->String:
	if is_water(thing):return g.schedule.water(thing)
	var id:String=g.feelings.activity_of(thing.f.model)
	return id if id else g.feelings.activity_of(thing.f.model,true)

# Friends egging each other on, at the end of a conversation.
func dare_chat(c)->bool:
	if amount()<=0. or c.people.any(func(p):return p==g.player or not g.talk.can_plan(p)):return false
	var sum:=0.
	var bravest=null
	for p in c.people:
		var n:=nerve(p)
		sum+=n
		if bravest==null or n>nerve(bravest):bravest=p
	if randf()>sum/c.people.size()*(1. if g.rest.late() else .2)*amount() or nerve(bravest)<.4:return false
	var thing:=temptation(bravest)
	if thing.is_empty():return false
	c.extra.plan=[Words.icon(activity(thing))]
	var team:=[bravest]
	var first:=true
	for p in c.people:
		if p==bravest:continue
		var went:Dictionary=c.roll(c.recs[p],(nerve(p)-.45)*3.6+g.talk.warmth(c.recs[p],c.recs[bravest])*.5,false)
		c.say_list("dare" if first else "answer%d"%went.face,bravest,p,went)
		first=false
		if went.face>=3:team.append(p)
	c.line_up.append({"do":"dared","team":team,"thing":thing})
	tally.dared+=1
	return true

func dared(team:Array,thing:Dictionary):
	for p in team:
		if not is_instance_valid(p):continue
		var mine:=beside(p,thing) if p!=team[0] else thing
		if mine:off_to(p,mine)

# --- Up to something --------------------------------------------------------

func tick(_dt:float):
	var now:float=g.minutes
	var spent:=now-last
	if last<0. or spent<0. or spent>30.:
		last=now
		return
	if spent<.5:return
	last=now
	for p in g.local_cast():
		if p.mind and p.mind.has("mood"):look(p,now,spent)
	for p in at_it.keys():
		if not is_instance_valid(p) or now-at_it[p].seen>2.5:over(p)
	for q in words_with.keys():come_over(q)

# What somebody is doing this minute that they should not be.
func offence(p)->Dictionary:
	if p.mind.has("shift") or p.asleep or not p.visible or p.floor_id!=g.map_id or p.mind.has("bedtime"):return {}
	if g.events.has(p) or g.trips.has(p) or g.commute.riding.has(p) or p.orders not in ["Explore","Stay"] and p!=g.player:return {}
	var thing:={}
	var serving:=false
	if p.job:
		if p.job.phase=="approach" or p.job.leaving or p.job.appointment or not p.job.obj.f.has("id"):return {}
		thing=p.job.obj
		serving=p.job.purchase and g.orders.rules.has(thing.f.model) and g.orders.mode(thing)=="staffed"
	elif p.swim.lane and (p.swim.wet or p.swim.phase in ["out","play","back"]):thing=p.swim.lane
	if thing:
		var w:=wrong(p,thing,serving)
		if w.how>=.25:return w.merged({"thing":thing,"key":key(thing)})
		return {}
	if employed(p):return {}
	var level:int=g.behaviour.levels(p.here).x
	return {"how":PRIVATE[level],"why":"private","thing":{},"key":"staff area"} if level>=2 else {}

func look(p,now:float,spent:float):
	var w:=offence(p)
	if w.is_empty():return
	var e:Dictionary=at_it.get(p,{})
	if e and e.key!=w.key:
		over(p)
		e={}
	if e.is_empty():
		var r:Dictionary=g.register.of(p)
		if r.is_empty():return
		e=w.merged({"p":p,"r":r,"at":now,"spent":0.,"witnesses":{},"after":null,"caught":null,"blind":null,"raw":raw_deed(r,w,p)})
		e.deed=said(e.raw,r.says)
		at_it[p]=e
	e.seen=now
	# Passing through is one thing. Stopping for a look round is another.
	# You only count when you are the one doing the walking.
	if w.thing or p.moving()==(p==g.player):e.spent+=spent
	if e.spent<(2.5 if w.why=="private" else .8):return
	if not e.has("counted"):
		e.counted=true
		tally.done+=1
		g.behaviour.log_event(p,e.deed)
	if e.caught:return
	var dark:bool=not g.behaviour.sunshine() and g.behaviour.exposed(p.here)
	var reach:=SIGHT*(.62 if dark else 1.)
	for q in g.local_cast():
		if q==p or e.witnesses.has(q) or q.asleep or not q.visible or not q.mind or not q.mind.has("mood") or absf(q.position.y-p.position.y)>2.2:continue
		var d:float=q.here.distance_to(p.here)
		if d>reach or randf()>spent*(.04+.4*w.how*(1.-d/reach)) or not sees(q,p):continue
		e.witnesses[q]=true
		notice(q,e)

func sees(q,p)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(q.position+Vector3.UP*1.45,p.position+Vector3.UP*1.1,WALL)
	return q.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

# "using the jukebox after hours", to go after "caught" or "I saw Keith".
# {self} and {their} are left in, because it depends who is telling it.
func raw_deed(r:Dictionary,w:Dictionary,p)->String:
	var list:String=w.why
	if w.thing and is_water(w.thing):list="water"
	elif w.why=="private" and w.thing:list="there"
	var line:Dictionary=voice.pick("deed/"+list,r)
	if line.is_empty():return "misbehaving"
	var name:String=w.thing.pool.get("name","water") if w.thing and is_water(w.thing) else w.thing.f.name if w.thing else ""
	return line.text.replace("{thing}",plain(name)).replace("{place}",where(p.here))

# who is she, he, they, I or you.
static func said(text:String,who:String)->String:
	return text.replace("{self}",{"she":"herself","he":"himself","I":"myself","you":"yourself"}.get(who,"themselves")).replace("{their}",{"she":"her","he":"his","I":"my","you":"your"}.get(who,"their"))

# "Bar counter 3" is only a bar counter to the people using it.
static func plain(name:String)->String:
	name=name.to_lower().strip_edges()
	while name and (name[-1].is_valid_int() or name[-1] in [" ","#","-"]):name=name.left(-1)
	return name if name else "thing"

func where(at:Vector2)->String:
	var name:String=g.behaviour.place(at)
	return ("the "+name.trim_prefix("The ").trim_prefix("the ")).to_lower() if name else "there"

# --- Being seen -------------------------------------------------------------

func strict(q,e:Dictionary)->float:
	var t:Dictionary=q.mind.get("traits",{})
	var v:float=(t.get("rules",50)*.6+t.get("temper",50)*.2+(100.-t.get("fun",50))*.2)*.01
	var l:Dictionary=g.talk.tie(g.register.of(q),e.r.id)
	return clampf(v-(maxf(0.,l.bond-30.)*.009 if l else 0.),0.,1.)

func notice(q,e:Dictionary):
	var them:Dictionary=g.register.of(q)
	if q==g.player:
		if e.p!=g.player:g.note("You saw %s %s"%[e.r.first,e.deed])
		return
	if them.is_empty():return
	hear(them,e.r,e.raw,g.minutes,[])
	q.mind.gaze={"at":e.p.here,"until":g.minutes+3.}
	var v:=strict(q,e)
	if q.mind.has("shift"):
		if e.after!=null:return
		if randf()<.3+v*.8:after(q,e)
		else:
			e.blind=q
			tally.blind+=1
			g.behaviour.log_event(q,"Saw %s and said nothing"%e.r.first)
		return
	if at_it.has(q):return
	# It looks like fun. It looks like fun because it is.
	if e.thing and e.p!=g.player and nerve(q)>needs(e.how)-.06 and randf()<nerve(q)*.8*amount() and g.talk.can_plan(q) and (not q.job or q.job.automatic and not q.job.scripted and q.job.leader==q) and not q.order and not q.swim.phase and not q.chat:
		var mine:=beside(q,e.thing)
		if mine:
			tally.joined+=1
			g.behaviour.log_event(q,"Joining in with "+e.r.first)
			return off_to(q,mine)
	if v<.58 or randf()>v*.75 or e.after!=null or not at_large(q):return
	# Some people fetch somebody. Some people are somebody.
	var staff:Array=g.local_cast().filter(func(a):return a!=g.player and a.mind.has("shift") and not a.asleep and a.here.distance_to(q.here)<FAR)
	if staff:
		staff.sort_custom(func(a,b):return a.here.distance_squared_to(q.here)<b.here.distance_squared_to(q.here))
		words_with[q]={"e":e,"to":staff[0],"until":g.minutes+18.,"step":"go"}
		e.after=q
		g.behaviour.log_event(q,"Off to tell somebody about "+e.r.first)
	elif q.mind.get("traits",{}).get("temper",50)>52:after(q,e)

func after(q,e:Dictionary):
	e.after=q
	words_with[q]={"e":e,"to":null,"until":g.minutes+16.,"step":"go"}

func at_large(q)->bool:
	return q!=g.player and q.orders=="Explore" and not q.chat and not q.job and not q.order and not q.action and not q.swim.phase and not q.mind.visit and not q.mind.has("flow") and not q.mind.meal and not q.mind.drink and not g.events.has(q) and not g.trips.has(q) and not g.talk.outings.has(q)

# Nothing else gets decided for them until they have said their piece.
func busy(q)->bool:return words_with.has(q)

func come_over(q):
	var o:Dictionary=words_with[q]
	var e:Dictionary=o.e
	var p=e.p
	if not is_instance_valid(q) or not is_instance_valid(p) or q.asleep or g.minutes>o.until or not is_same(e.after,q):return give_up(q)
	if o.step=="talk":
		# Down off the thing, out of the water, and then the talking to.
		if not p.job and not p.swim.phase and not p.swim.wet and not p.moving() or p==g.player:
			if p!=g.player and q.here.distance_to(p.here)<6. and at_large(q) and g.talk.settings.values.on:have_out([q,p],"caught")
			words_with.erase(q)
		return
	var telling:bool=o.to!=null
	if telling and (not is_instance_valid(o.to) or not o.to.mind.has("shift")):return give_up(q)
	var gone:bool=not at_it.has(p) or not is_same(at_it[p],e)
	if gone and not telling:
		g.behaviour.log_event(q,"Too late. Nobody there")
		return give_up(q)
	var to:Vector2=o.to.here if telling else p.here if not e.thing or not is_water(e.thing) else e.thing.deck
	if q.here.distance_to(to)<(2.4 if telling else 3.4):
		q.halt()
		if telling:
			words_with.erase(q)
			e.after=null
			tally.told+=1
			hear(g.register.of(o.to),e.r,e.raw,g.minutes,[])
			if g.talk.settings.values.on:have_out([q,o.to],"telling")
			if not gone:
				e.witnesses[o.to]=true
				if randf()<.45+strict(o.to,e)*.6:after(o.to,e)
			return
		return catch(q,e)
	if q.moving():return
	if at_large(q) or q.mind.has("shift") and g.available_for_activity(q) and not q.held:
		q.mind.why="Going to tell somebody" if telling else "Having a word with "+e.r.first
		if not q.go(to,2.2):give_up(q)

# One exchange, and that is the end of it.
func have_out(cast:Array,kind:String):
	var c=g.talk.begin(cast,kind,1.)
	if c:c.stage="off"

func give_up(q):
	var e:Dictionary=words_with[q].e
	if is_instance_valid(q) and is_same(e.after,q) and not e.caught:e.after=null
	words_with.erase(q)

# --- Caught -----------------------------------------------------------------

func catch(q,e:Dictionary):
	var p=e.p
	var r:Dictionary=e.r
	var them:Dictionary=g.register.of(q)
	e.caught=q
	tally.caught+=1
	words_with[q].step="talk"
	words_with[q].until=g.minutes+9.
	var line:Dictionary=voice.pick("shout/water" if e.thing and is_water(e.thing) else "shout",them)
	if line:g.speech.say(q,line.text,3.)
	p.mind.erase("cheek")
	p.mind.itch={"until":g.minutes+randf_range(90.,240.),"on":false}
	if p==g.player:return g.note("%s has caught you %s"%[them.first,said(e.raw,"you")])
	if e.key!="staff area" and not is_water(e.thing):p.mind.avoid[e.key]=g.behaviour.elapsed+900.
	if p.swim.phase or p.swim.wet:p.swim.leave(p)
	elif p.job and p.job.leader==p and not p.job.leaving:p.job.cancel()
	elif not e.thing:p.go(g.world.routes.safe(Vector2(g.spawn_point.x,g.spawn_point.z)),2.)
	p.mind.plan.clear()
	r.daring=maxf(-.3,r.get("daring",0.)-.12)
	record(e,them.first)
	# Being told off is the best part, for some people.
	var t:Dictionary=p.mind.get("traits",{})
	var mine:=said(e.raw,"I")
	var cheeky:bool=t.get("fun",50)+t.get("adventure",50)-t.get("rules",50)>75
	g.feelings.moment(p,"positive" if cheeky else "negative","caught by %s, %s"%[them.first,mine],"",{"topic":"caught","who":them.first,"deed":mine})
	g.talk.jot(r,"naughty","write caught",{"B":them.first,"deed":mine})
	g.behaviour.log_event(q,"Had a word with "+r.first)
	g.note("%s has caught %s %s"%[them.first,r.first,e.deed])
	# Three times in one night is enough for anybody.
	var night:=floori((g.minutes-720.)/1440.)
	if r.get("told_off",{}).get("night",-99)!=night:r.told_off={"night":night,"n":0}
	r.told_off.n+=1
	if r.told_off.n>=3 and g.rest.late():p.mind.called=true

# Stopped by themselves. If nobody said anything, that is a win.
func over(p):
	var e:Dictionary=at_it[p]
	at_it.erase(p)
	if not is_instance_valid(p) or e.caught or not e.has("counted") or p==g.player or e.spent<1.2:return
	tally.away+=1
	e.r.daring=minf(.16,e.r.get("daring",0.)+.03)
	record(e,"")
	if e.how<.4:return
	var who:=""
	if e.blind!=null and is_instance_valid(e.blind):who=g.register.of(e.blind).first
	var mine:=said(e.raw,"I")
	var why:String=mine+(", and %s let it go"%who if who else ", and nobody said a thing" if e.witnesses else ", and nobody saw")
	g.feelings.moment(p,"positive",why,"",{"topic":"mischief","deed":mine})
	if randf()<.6:g.talk.jot(e.r,"naughty","write away",{"deed":mine})

func record(e:Dictionary,by:String):
	if not e.r.has("deeds"):e.r.deeds=[]
	e.r.deeds.push_front({"at":e.at,"deed":e.deed,"raw":e.raw,"by":by,"told":0})
	if e.r.deeds.size()>12:e.r.deeds.pop_back()

# --- Word gets about --------------------------------------------------------

func hear(r:Dictionary,about:Dictionary,what:String,at:float,extra:Array):
	if r.get("id","")==about.id or not r.has("id"):return
	if not r.has("scandal"):r.scandal=[]
	if r.scandal.any(func(s):return s.id==about.id and absf(s.at-at)<30.):return
	r.scandal.push_front({"id":about.id,"first":about.first,"deed":said(what,about.get("says","")),"raw":what,"at":at,"told":0,"extra":extra})
	if r.scandal.size()>6:r.scandal.pop_back()

func fresh(x:Dictionary)->bool:return g.minutes-x.at<FORGET and x.told<4

func gossip(a:Dictionary,b:Dictionary)->Dictionary:
	for s in a.get("scandal",[]):
		if fresh(s) and s.id!=b.get("id","") and not b.get("scandal",[]).any(func(x):return x.id==s.id and absf(x.at-s.at)<1.):return s
	return {}

func own(r:Dictionary)->Dictionary:
	for d in r.get("deeds",[]):
		if fresh(d):return d
	return {}

func seen_you(a:Dictionary,b:Dictionary)->Dictionary:
	for s in a.get("scandal",[]):
		if fresh(s) and s.id==b.get("id",""):return s
	return {}

# What a line in talk.txt means by {deed} and {culprit}.
func subject(kind:String,a:Dictionary,b:Dictionary)->Dictionary:
	match kind:
		"caught":
			var d:=own(b)
			return {"deed":said(d.raw,"you"),"first":b.first,"extra":[]} if d else {}
		"own up":
			var d:=own(a)
			return {"deed":said(d.raw,"I"),"first":a.first,"extra":[],"by":d.by} if d else {}
		"saw you":
			var s:=seen_you(a,b)
			return s.merged({"deed":said(s.raw,"you")},true) if s else {}
		"telling":
			for s in a.get("scandal",[]):return s
			return {}
	return gossip(a,b)

# It grows. Everybody who passes it on adds something.
func passed_on(kind:String,a:Dictionary,b:Dictionary):
	var s:=own(a) if kind=="own up" else seen_you(a,b) if kind=="saw you" else gossip(a,b) if kind=="scandal" else {}
	if s.is_empty():return
	s.told+=1
	if kind!="scandal":return
	var about:Dictionary=g.register.records.get(s.id,{"id":s.id,"first":s.first})
	hear(b,about,s.raw,s.at,(s.extra+[Words.kinds.odd.pick_random()]).slice(-2))
