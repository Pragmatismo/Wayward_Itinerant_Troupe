extends RefCounted
## Tiredness, naps, bedtime and nodding off. Bedrooms are not built yet, so going to
## bed means taking the lift and staying out of sight until morning.
const Motion=preload("res://motion.gd")
const Lib=preload("res://brochure/activity_library.gd")
const TIRED=.30  # Starts to fancy a lie down, some time soon.
const URGENT=.15 # Goes now.
const GONE=.05   # Asleep wherever they happen to be.
const RESTED=.42 # No longer needs the nap.
const RATE=.035  # Share of a full tank for each quarter hour in bed.
const NAP=.06    # An hour or so upstairs does wonders.
const ROUGH=.026 # The same on a floor or in a chair.
const PAIRS=["wife","husband","spouse","girlfriend","boyfriend","partner","sweetheart"]
const HALF_TWO=1590. # Half past two. After this it takes a bit of nerve.
var g
var wait:=0.

func clock()->float:return fposmod(g.minutes,1440.)
func night()->bool:return clock()>=1320. or clock()<300.
func late()->bool:return clock()>=1230. or clock()<300.

# From ten o'clock, the lower the energy the sooner. Rebels with plenty of go in them
# last longest. Nobody is ever sent to bed by the clock, but at half past two everybody
# still up asks themselves one question, and most of them do the sensible thing.
func drowsy(mind:Dictionary,only_asking:=false)->bool:
	var t:=clock()
	if t<720.:t+=1440.
	if t<1320.:return false
	if mind.has("called"):return true
	# Bed can wait. They have had an idea.
	if t<HALF_TWO and mind.get("itch",{}).get("on",false) and mind.itch.until>g.minutes and mind.energy>.2:return false
	var traits:Dictionary=mind.get("traits",{})
	var night:=floori((g.minutes-720.)/1440.)
	if t>=HALF_TWO:
		if mind.get("night",{}).get("day",-99)!=night:
			# They slept through it.
			if t>=1740.:return false
			if only_asking:return mind.energy<.4
			mind.night={"day":night,"out":randf()<naughty(mind)}
		return mind.energy<=.2 if mind.night.out else t<1740.
	var owl:=clampf(traits.get("fun",50)+traits.get("energy",50)-traits.get("rules",50)-50.,0.,90.)
	return mind.energy<=lerpf(.24,.62,clampf((t-1320.-owl)/150.,0.,1.))

# The chance of staying up past half two. Rule breakers, thrill seekers, people having
# a very good night and people on their third drink. Hardly anybody else.
func naughty(mind:Dictionary)->float:
	var t:Dictionary=mind.get("traits",{})
	var v:float=.10+(50.-t.get("rules",50))*.0065+(t.get("fun",50)-50.)*.004+(t.get("adventure",50)-50.)*.0025
	v+=clampf((mind.get("mood",60.)-60.)*.004,-.08,.14)+minf(.12,mind.get("drinks",0)*.05)
	if mind.get("chatted",-INF)>g.minutes-25.:v+=.08
	return clampf(v,.01,.75)

func tick(dt:float):
	wait-=dt
	if wait>0.:return
	wait=.5
	for r in g.register.records.values():
		if r.where=="asleep" and g.minutes>=r.wakes:
			wake(r)
			break
	for p in g.local_cast().duplicate():
		if is_instance_valid(p) and p.mind and p.mind.has("energy"):check(p)

func check(p):
	var m:Dictionary=p.mind
	if p.asleep:return doze(p)
	# They will see it through to the end of the class.
	if g.events.has(p) or g.commute.riding.has(p) or g.trips.has(p):return
	if m.energy<=GONE and drop_off(p):return
	if p==g.player:
		m.erase("bedtime")
		if m.energy<URGENT and not m.has("warned"):
			m.warned=true
			g.note("Very tired. Find the lift and go to bed, or you'll drop off where you stand.")
		elif m.energy>TIRED:m.erase("warned")
		return
	if m.has("bedtime"):return walk(p)
	# People with a bed of their own at home go home to it.
	if g.commute.goes_home(g.register.of(p)) and not m.has("shift"):return
	if p.orders!="Explore" or p in g.delivery.guests or p==g.delivery.worker or m.has("shift"):return
	if m.energy>RESTED:m.erase("tired")
	elif m.energy<TIRED and not m.has("tired"):
		m.tired=g.minutes+randf_range(20.,90.)
		g.behaviour.log_event(p,"Could do with a lie down")
	if m.has("tired") and m.energy<URGENT:m.tired=minf(m.tired,g.minutes)
	var up:bool=m.get("night",{}).get("out",false)
	if drowsy(m):
		# Say goodnight first.
		if p.chat and m.energy>.1 and p.chat.excuse("tired",p):return
		return turn_in(p,"night")
	if not up and m.get("night",{}).get("out",false):
		g.behaviour.log_event(p,"Staying up past half two")
		g.feelings.moment(p,"positive","up past half two, against all advice")
		g.talk.jot(g.register.of(p),"late","write late",{})
	if not m.has("tired") or g.minutes<m.tired:return
	# A good lounger does the job, so there is no need for bed as well.
	var doing:String=g.feelings.doing(p)
	if doing and doing!="waiting" and Lib.feels(doing).x>0:return
	if p.chat and m.energy>URGENT and p.chat.excuse("tired",p):return
	turn_in(p,"night" if late() else "nap")

# --- Going to bed -----------------------------------------------------------

func turn_in(p,kind:String):
	if not g.config.has("lift") or not g.world.portals.has(g.config.lift):return
	if g.romance.has(p):g.romance.drop(p)
	# Finish the drink, get out of the pool, then go.
	if p.job:
		if p.job.leader==p and p.job.automatic and p.job.phase=="nodes" and not p.job.leaving and not p.job.ticket:p.job.cancel()
		return
	if p.swim.phase=="play":p.swim.leave(p)
	if p.order or p.action or p.swim.phase or p.swim.immersed(p) or p.mind.visit or p.mind.has("flow") or p.mind.drink or p.mind.meal:return
	g.behaviour.change_back(p,true)
	p.mind.plan.clear()
	p.mind.bedtime={"kind":kind,"since":g.behaviour.elapsed}
	p.direct("Delivery")
	p.mind.why="Off to bed" if kind=="night" else "Going for a lie down"
	g.behaviour.log_event(p,p.mind.why)
	p.go(g.world.portals[g.config.lift],.6)
	if kind=="night":call_others(p)

# Couples mostly go up together.
func call_others(p):
	var r:Dictionary=g.register.of(p)
	for l in r.get("links",[])+r.get("met",[]):
		if l.says not in PAIRS or randf()>.7:continue
		var other=g.register.actor(g.register.records.get(l.id,{}))
		if other and other!=g.player and other.mind.energy<.75:other.mind.called=true

func walk(p):
	var lift=g.world.portals.get(g.config.get("lift",""))
	if lift==null or p.orders!="Delivery":
		p.mind.erase("bedtime")
		return
	if p.here.distance_to(lift)<2.2 or g.behaviour.elapsed-p.mind.bedtime.since>150.:to_bed(p,p.mind.bedtime.kind)
	elif not p.moving():p.go(lift,.9)

func to_bed(p,kind:String):
	var m:Dictionary=p.mind
	var when:=wakes(p,kind)
	for key in ["bedtime","tired","called"]:m.erase(key)
	p.asleep={}
	var r:Dictionary=g.register.pack(p)
	if r:
		r.where="asleep"
		r.nap=kind=="nap"
		r.slept=g.minutes
		r.wakes=when
		if r.kind=="guest":g.register.log_event(r,"Went up for a lie down" if r.nap else "Went to bed")
	g.register.take_out(p)
	g.register.touch()

# Early birds are up at half six. The rest surface by half nine.
func wakes(p,kind:String)->float:
	var m:Dictionary=p.mind
	if kind=="nap":return g.minutes+randf_range(60.,105.)
	var morning:=(floorf(g.minutes/1440.)+(1. if clock()>720. else 0.))*1440.
	var up:float=morning+390.+(100.-m.get("traits",{}).get("energy",50))*1.3+randf_range(-15.,35.)
	up=maxf(up,minf(g.minutes+(1.-m.energy)/RATE*15.,morning+660.))
	var r:Dictionary=g.register.of(p)
	var start:float=g.schedule.next_start(r) if r.get("kind")=="staff" else INF
	return maxf(g.minutes+30.,minf(up,start-40.))

func wake(r:Dictionary):
	var lift=g.world.portals.get(g.config.lift)
	if r.kind=="staff":
		if g.schedule.away(r,g.schedule.today()):
			r.where="away"
			return
		g.register.return_to_work(r,"Up and about")
	else:
		if lift==null or g.config.maps[g.map_id].get("staff_only",false):return
		if g.register.party(r).get("leaves",INF)<=g.minutes:return g.register.goodbye(null,r)
		g.register.come_down(r)
	var p=g.register.actor(r)
	if p and not r.get("nap",false):g.feelings.moment(p,"positive","slept like a log","",{"topic":"sleep"})

# --- Nodding off ------------------------------------------------------------

func drop_off(p)->bool:
	if p in g.delivery.guests or p==g.delivery.worker or p.swim.wet or (g.buggy.vehicle and p==g.player):return false
	if p.swim.phase or p.swim.immersed(p):
		p.swim.leave(p)
		return false
	var comfy:=false
	if p.job:
		if p.job.leader!=p or p.job.ticket:return false
		var doing:String=g.feelings.activity_of(p.job.doc.get("asset",""))
		comfy=p.job.phase=="nodes" and not p.job.leaving and (doing and Lib.feels(doing).x>0 or p.job.key in ["seated","resting"])
		if not comfy:
			if p!=g.player or p.mind.energy<=.01:p.job.cancel()
			return false
	if p.order:g.orders.cancel(p.order)
	if p.mind.visit:g.behaviour.cancel(p)
	if p.mind.has("flow"):
		g.maintenance.cancel(p)
		p.mind.erase("flow")
	for key in ["bedtime","tired"]:p.mind.erase(key)
	if p.orders=="Delivery":p.direct("Explore")
	var place:String=g.behaviour.place(p.here)
	p.asleep={"comfy":comfy,"target":.35,"place":place,"since":g.minutes}
	if not comfy:
		p.halt()
		p.action=pose(p)
		p.clock=0.
	var where:=("at work" if p.mind.has("shift") else "in a chair" if comfy else "on the floor")+(", "+place if place else "")
	p.mind.why="Fast asleep"
	g.speech.sleepers.append(p)
	g.feelings.moment(p,"no effect" if comfy else "negative","dropped off "+where)
	g.changed()
	return true

# Flat on their back or on their front, and very still.
func pose(p)->Dictionary:
	var clip:Dictionary=Motion.empty()
	clip.frames=1000000
	clip.loop=true
	clip.name="Fast asleep"
	var front:=hash(p.identity.name)%2==0
	clip.tracks={"hips":[[0,90,180,0,0,-.78,0]],"head":[[0,-8,68,0]],"foot_L":[[0,36,0,0]],"foot_R":[[0,36,0,0]],
		"upper_arm_L":[[0,-12,0,116]],"forearm_L":[[0,-18,-95,0]],"upper_arm_R":[[0,-12,0,-116]],"forearm_R":[[0,-18,95,0]]} if front else {
		"hips":[[0,-90,0,0,0,-.781,0]],"head":[[0,8,24,0]],"thigh_L":[[0,-4,0,7]],"shin_L":[[0,9,0,0]],"thigh_R":[[0,-2,0,-9]],"shin_R":[[0,6,0,0]],
		"foot_L":[[0,-10,0,0]],"foot_R":[[0,-10,0,0]],"upper_arm_L":[[0,2,0,-24]],"forearm_L":[[0,-4,0,0]],"upper_arm_R":[[0,-20,0,16]],"forearm_R":[[0,-62,-38,0]]}
	return clip

func doze(p):
	var s:Dictionary=p.asleep
	if s.get("bed",false):
		if p!=g.player:to_bed(p,"night" if late() else "nap")
		elif g.minutes>=s.until:rouse(p)
		return
	# Something moved them: a takeover, a reset or closing time.
	if s.comfy and not p.job or not s.comfy and p.action.is_empty():
		p.asleep={}
		return
	var due:bool=g.register.of(p).get("kind")=="staff" and g.schedule.due(g.register.of(p)) and not p.mind.has("shift")
	if p.mind.energy>=s.target or due and p.mind.energy>.12:rouse(p)

func rouse(p):
	var s:Dictionary=p.asleep
	if s.is_empty():return
	if s.get("bed",false):
		p.asleep={}
		p.show()
		p.collision_layer=2
		if g.minutes-s.since>240.:g.feelings.moment(p,"positive","slept like a log","",{"topic":"sleep"})
		g.changed()
		return
	p.asleep={}
	if not s.comfy:
		p.action={}
		g.feelings.moment(p,"negative","woke up on the floor"+(", "+s.place if s.place else ""),"",{"topic":"floor"})
	elif p.job and p!=g.player:p.job.cancel()
	p.mind.why="Where am I?"
	g.changed()

# --- The player -------------------------------------------------------------

func bed(p):
	if p.job or p.action or p.order:return
	var kind:="night" if late() or p.mind.energy<.5 else "nap"
	p.asleep={"bed":true,"since":g.minutes,"until":wakes(p,kind)}
	p.halt()
	g.behaviour.change_back(p)
	p.hide()
	p.collision_layer=0
	g.behaviour.log_event(p,"Went to bed")
	g.changed()

func shake(p):
	if p.asleep.get("bed",false) or p.mind.energy>=.1:rouse(p)
	else:g.note("Out cold. Give it a little while.")
