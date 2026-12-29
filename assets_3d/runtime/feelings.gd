extends RefCounted
## Energy and mood. Activities say how they feel in words.
## Energy goes up and down as they do things. Some of what they spend is only being out
## of puff, and a sit down gives that back. The rest needs a bed.
## Mood is slower. Every quarter of an hour the game averages what somebody actually did,
## so ten short goes and one long one come to the same thing, and the bar glides there
## over the next quarter.
const Lib=preload("res://brochure/activity_library.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const Rest=preload("res://runtime/rest.gd")
const Places=preload("res://runtime/talk/places.gd")
const QUARTER=15.
# Share of a full tank for each minute, from very tiring to very restful.
const EFFORT=[-.0150,-.0090,-.0007,.0050,.0080]
const WALK=-.0009
const STAND=-.0004
# On top of whatever else they are doing.
const TALK=-.0006
# People on a shift pace themselves, or they would never see the end of it.
const STEADY=.2
# How much of a hard go is just being out of puff.
const PUFF=.65
# A sit down when there is no puff to get back. It still beats standing.
const EASE=.0011
# Upstairs with their feet up, for each quarter of an hour.
const IDLE=.010
const MOOD_STEP=2.
# How quickly a mood fades back to normal for that person.
const SETTLE=.08
# Five busy minutes colour a whole quarter. Less than that counts in part.
const ENOUGH=5.
const MOMENT=[-10.,-5.,0.,5.,10.]
const PARTNER_ACTS={"activity_dance":"dancing","activity_social":"dancing","activity_sunbathe":"sunbathing","activity_towels":"sunbathing"}
var g
var last:=-1.

# --- What somebody is like --------------------------------------------------

static func normal(traits:Dictionary)->float:
	return 60.-(traits.get("temper",50)-50.)*.14+(traits.get("fun",50)-50.)*.06

func morning(traits:Dictionary)->float:
	var awake:=clampf((fposmod(g.minutes,1440.)-420.)/QUARTER,0.,64.)
	return clampf(randf_range(.88,1.)-awake*.0125*drain(traits),.45,1.)

# Lively people get more out of a day.
static func drain(traits:Dictionary)->float:return 1.35-traits.get("energy",50)*.007

# Loves lift a word one step, hates drop it two, and everyone else leans a little.
func taste(p,id:String)->float:
	var a:Dictionary=Lib.activities.get(id,{})
	if a.is_empty() or not Lib.is_need(id):return 0.
	var r:Dictionary=g.register.of(p)
	if id in r.get("loves",[]) or id==r.get("secret",""):return 1.
	if id in r.get("hates",[]):return -2.
	var traits:Dictionary=p.mind.get("traits",{})
	if traits.size()<10:return 0.
	return clampf((Maker.fancy(a.need,a.branch,traits)-50.)/50.,-1.,1.)*.6

# The fun wears off, slowly for patient people and slower still for lying about.
func fade(p,id:String)->float:
	var grace:float=60.+p.mind.get("traits",{}).get("patience",50)*1.2
	if Lib.activities.get(id,{}).get("need","")=="relaxation":grace*=2.
	return clampf(1.-(p.mind.familiar.get(id,0.)-grace)/240.,.25,1.)

func mood_step(p,id:String)->float:
	var base:=float(Lib.feels(id).y)
	var step:=clampf(base+taste(p,id),-2.,2.)
	if g.schedule.during(id):step=minf(2.,step+.5)
	return step*fade(p,id) if step>0. else step

# --- What they are doing ----------------------------------------------------

# The activity a fixture mostly stands for. Staff are working at it instead.
func activity_of(model:String,working:=false)->String:
	var parts:Dictionary=Lib.objects.get(model,{})
	var best:=""
	var strength:=0.
	for id in parts:
		if parts[id].part!="active" or (Lib.activities[id].need=="work")!=working:continue
		var s:float=parts[id].strength+(.5 if Lib.is_need(id) else 0.)
		if s>strength:
			strength=s
			best=id
	return best

func doing(p)->String:
	if p.mind.has("event") and g.events.has(p) and p.mind.event.running() and p.mind.event.states.get(p,{}).get("at","")=="ready":return p.mind.event.activity()
	if p.swim.phase in ["out","back","play"] or p.swim.wet:return g.schedule.water(p.swim.lane) if p.swim.lane else ("sea_swimming" if p.swim.offshore(p) else "swimming")
	if p.job:
		if p.job.phase=="approach":return ""
		var model:String=p.job.doc.get("asset","")
		if model=="activity_romance":return "dancing" if p.job.key in ["slow_dance","twirl"] else ""
		if PARTNER_ACTS.has(model):return PARTNER_ACTS[model]
		if p.mind.has("shift"):
			var task:=activity_of(model,true)
			return task if task else "front_desk"
		if p.job.key in ["dine","eat"] and model=="restaurant_chair":return "dining"
		return activity_of(model)
	if p.order or p.mind.get("visit",{}).get("phase","")=="queue":return "" if p.moving() or p.chat else "waiting"
	return g.pastimes.doing(p)

# --- Time passing -----------------------------------------------------------

func tick():
	var now:float=g.minutes
	var dt:=now-last
	if last<0. or dt<0. or dt>30.:
		last=now
		return
	if dt<.1:return
	last=now
	var bell:=floori(now/QUARTER)
	for p in g.local_cast():
		if p.mind and p.mind.has("mood"):live(p,dt,now,bell)

func live(p,dt:float,now:float,bell:int):
	var m:Dictionary=p.mind
	if m.get("bell",-1)!=bell:
		if m.has("quarter"):close(p)
		m.bell=bell
		m.quarter={"busy":0.,"mood":0.,"length":0.}
	var q:Dictionary=m.quarter
	if p.asleep:
		m.energy=clampf(m.energy+(Rest.RATE if p.asleep.get("bed",false) else Rest.ROUGH)*dt/QUARTER,0.,1.)
		m.erase("glide")
		m.puff=0.
		m.familiar.clear()
		return remember(p,"",dt,now)
	q.length+=dt
	g.reviews.live(p,dt,now)
	var id:=doing(p)
	for key in m.familiar.keys():
		if key!=id:
			m.familiar[key]-=dt*.5
			if m.familiar[key]<=0.:m.familiar.erase(key)
	if id:
		q.busy+=dt
		if id=="waiting":
			q.mood-=dt
		else:
			m.familiar[id]=m.familiar.get(id,0.)+dt
			q.mood+=mood_step(p,id)*dt
	spend(p,id,dt)
	enjoy(m,mood_step(p,id) if id and id!="waiting" else -1. if id else around(p),dt)
	remember(p,id,dt,now)
	var glide:Dictionary=m.get("glide",{})
	if glide:
		var part:=minf(dt,glide.left)
		shift(m,glide.mood*part/QUARTER)
		glide.left-=part
		if glide.left<=0.:m.erase("glide")

# Sitting at a table counts, whatever is on it.
static func sitting(p)->bool:
	if not p.job or p.job.phase!="nodes" or p.job.key==p.job.doc.start:return false
	var model:String=p.job.doc.get("asset","")
	return Places.SEATS.any(func(w):return model.contains(w))

# What this minute is costing them, or giving back.
func rate(p,id:String)->float:
	var m:Dictionary=p.mind
	var step:=0 if id=="" or id=="waiting" else int(Lib.feels(id).x)
	var v:=0.
	if step:
		v=EFFORT[step+2]
		if v<0.:
			if m.has("shift"):v*=STEADY
			# Nobody keeps up the first ten minutes for an hour.
			elif m.get("spell",{}).get("id","")==id:v/=1.+m.spell.minutes/12.
	elif sitting(p):v=EFFORT[3]*.7
	elif id and id!="waiting":v=EFFORT[2]
	else:v=(WALK if p.moving() else STAND)*(.6 if m.has("shift") else 1.)
	if v<=0.:v*=drain(m.get("traits",{}))
	return v

func spend(p,id:String,dt:float):
	var m:Dictionary=p.mind
	var v:=rate(p,id)*dt
	var puff:float=m.get("puff",0.)
	if v>0.:
		var back:=minf(v,puff)
		puff-=back
		# A chair is no substitute for a bed once it gets to ten at night.
		v=back+(EASE*dt*(1.-back/v)*(1.5 if v>EFFORT[3]*dt*1.2 else 1.) if not g.rest.night() else STAND*.5*dt)
	elif id and id!="waiting" and not m.has("shift"):puff=minf(.3,puff+maxf(0.,-v+EFFORT[2]*dt)*PUFF)
	else:puff=maxf(0.,puff-.0008*dt)
	if p.chat and not p.chat.over:v+=TALK*dt*drain(m.get("traits",{}))
	m.puff=puff
	m.energy=clampf(m.energy+v,0.,1.)

# How much they like what they are doing right now, evened out over ten minutes or so.
# Half is take it or leave it.
static func enjoy(m:Dictionary,step:float,dt:float):
	m.enjoying=lerpf(m.get("enjoying",.5),clampf(.5+step*.25,0.,1.),1.-exp(-dt/6.))

# The quarter is over. Work out what it was like, then let the bars drift there.
func close(p):
	var m:Dictionary=p.mind
	var q:Dictionary=m.quarter
	if q.length<=0.:return
	var share:=clampf(q.busy/ENOUGH,0.,1.)
	var feeling:float=lerpf(around(p),q.mood/maxf(q.busy,.001),share)
	# Nothing is much fun when you can hardly stand.
	if m.energy<.15:feeling-=1.
	var ran:=minf(1.,q.length/QUARTER)
	var left:Dictionary=m.get("glide",{})
	if left:shift(m,left.mood*left.left/QUARTER)
	m.glide={"mood":(feeling*MOOD_STEP+(normal(m.get("traits",{}))-m.mood)*SETTLE)*ran,"left":QUARTER}

# With nothing much on, it comes down to where you are standing and the weather.
func around(p)->float:
	var here:float=clampf(g.behaviour.influence(p,p.here,"walk")*.2,-1.,1.)
	if g.weather>=2 and g.behaviour.exposed(p.here):here-=1.
	return clampf(here,-2.,1.)

# The happier somebody is, the less one more nice thing adds, and the same going down.
# Otherwise everybody ends up at a hundred by tea time and nobody stands out.
static func shift(m:Dictionary,by:float):
	m.mood=clampf(m.mood+by*clampf((100.-m.mood if by>0. else m.mood)/45.,.12,1.),0.,100.)

func rested(p,minutes:float,rate:=IDLE):
	var quarters:=clampf(minutes/QUARTER,0.,60.)
	p.mind.energy=clampf(p.mind.energy+rate*quarters,0.,1.)
	p.mind.mood+=(normal(p.mind.get("traits",{}))-p.mind.mood)*(1.-pow(1.-SETTLE,quarters))

# --- Things worth remembering -----------------------------------------------

func remember(p,id:String,dt:float,now:float):
	var m:Dictionary=p.mind
	var spell:Dictionary=m.get("spell",{})
	if id=="waiting" or id=="":
		if spell and now-spell.seen>12.:file(p)
		return
	if spell and spell.id!=id:
		file(p)
		spell={}
	if spell.is_empty():
		spell={"id":id,"at":now,"minutes":0.}
		m.spell=spell
	spell.minutes+=dt
	spell.seen=now
	if spell.minutes>=1.2 and not spell.has("told"):
		spell.told=true
		g.planner.did(p,id)

# One line for the filofax, and later the diary.
func file(p):
	var s:Dictionary=p.mind.get("spell",{})
	p.mind.erase("spell")
	if s.is_empty() or s.minutes<2. or not Lib.is_need(s.id):return
	var r:Dictionary=g.register.of(p)
	var why:=""
	if s.id in r.get("hates",[]):why="never again"
	elif s.id in r.get("loves",[]):why="loves it"
	elif s.id==r.get("secret",""):why="always wanted to try it"
	elif fade(p,s.id)<.6:why="had enough of it for one day"
	mark(p,{"at":s.at,"id":s.id,"mood":word(mood_step(p,s.id)),"why":why})

func mark(p,entry:Dictionary,about:={}):
	g.reviews.recalled(p,entry,about)
	var marks:Array=p.mind.marks
	if marks and entry.id and marks[0].id==entry.id and entry.at-marks[0].at<60.:
		marks[0].mood=entry.mood
		if entry.why:marks[0].why=entry.why
		return
	marks.push_front(entry)
	if marks.size()>40:marks.pop_back()

static func word(step:float)->String:return Lib.MOOD[clampi(roundi(step)+2,0,4)]

# Something that happens all at once: a win, a soaking, a terrible haircut.
# The same thing cannot count twice in two hours.
# about says what a review would call it: {"topic":"wait","place":"bar counter"}.
func moment(p,feeling:String,why:String,id:="",about:={}):
	if not is_instance_valid(p) or not p.mind or not p.mind.has("mood"):return
	for entry in p.mind.marks:
		if entry.why==why and g.minutes-entry.at<120.:return
	shift(p.mind,MOMENT[maxi(0,Lib.MOOD.find(feeling))])
	mark(p,{"at":g.minutes,"id":id,"mood":feeling,"why":why,"moment":true},about)

# --- Choosing ---------------------------------------------------------------

# 0 while there is plenty left, creeping up to 1 when there is nothing left at all.
# Somebody just out of the pool is weary too, until they get their breath back.
static func weary(mind:Dictionary)->float:
	return minf(1.,pow(clampf((.62-mind.get("energy",1.))/.57,0.,1.),1.35)+mind.get("puff",0.)*6.)

# What an easy option is worth to somebody, in the points used for choosing things.
# step is -2 very tiring to 2 very restful, metres is how far they would have to walk.
# A lift in a buggy is a restful way of covering no metres, so it wins when they are
# tired even if it is slower or costs more.
func effort(p,step:float,metres:=0.)->float:
	var w:=weary(p.mind)
	var fresh:=clampf((p.mind.energy-.62)/.38,0.,1.)
	return step*(w*13.-fresh*(1.-minf(1.,w*2.))*2.2)-minf(40.,metres)*w*.55

# Tired people drift towards sofas. Everybody drifts a little towards what they love.
func pull(p,model:String)->float:
	var id:=activity_of(model)
	if not id:return 0.
	var value:=effort(p,Lib.feels(id).x)+mood_step(p,id)*1.4
	if g.schedule.during(id):value+=8.
	# It is on the list, after all.
	if g.planner.wants(g.register.of(p),id):value+=3.
	return value
