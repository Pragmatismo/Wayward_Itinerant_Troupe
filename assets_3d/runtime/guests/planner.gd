extends RefCounted
## What people mean to do. Everybody keeps a diary and a to-do list on their record.
## Tidy people fill the day in, free spirits write "swim?" and leave it at that.
##
## Plans never own anybody either. When the time comes they go if they still feel like
## it, and if they don't it gets crossed out with a reason. Anything they do by accident
## that was on the list gets ticked off just the same.
##
## r.diary  [{at, id, ink, date, why, state, words, tail, note}]
## r.todo   [{key, kind, id, who, sticker, words, done}]
const Lib=preload("res://brochure/activity_library.gd")
const Words=preload("res://runtime/talk/words.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const Voice=preload("res://runtime/guests/voice.gd")
const Plan=preload("res://plan.gd")
const DAY=1440.
# The middle of each part of the day, in minutes after midnight.
const PARTS={"morning":[555.,690.],"midday":[690.,810.],"afternoon":[810.,1065.],"evening":[1080.,1260.],"night":[1260.,1370.]}
const MEALS=["buffet","bar_meals","dining","coffee"]
# Buying a drink and sitting down with it are the same thing on paper.
const SAME={"bar":["bar","bar_tables"],"bar_tables":["bar","bar_tables"]}
const GAP=70.     # Room to breathe between two things.
const LIST=11     # Nobody needs a longer list than this.
const OPEN=["","doing"]
var g
var voice
var known:={}     # what there is to do here -> whether it is out in the open
var wait:=0.
var last:=-1.
var survey:=-1.
var count:={"plans":0,"shared":0,"done":0,"missed":0,"instead":0,"ticked":0,"why":{}}

func setup(game):
	g=game
	reload()

func reload():voice=Voice.new(g.base.path_join("people/voices/planner.txt"))

func amount()->float:return g.talk.settings.values.plans
func today()->int:return floori(g.minutes/DAY)
static func diary(r:Dictionary)->Array:
	if not r.has("diary"):r.diary=[]
	return r.diary
static func todo(r:Dictionary)->Array:
	if not r.has("todo"):r.todo=[]
	return r.todo
static func touch(r:Dictionary):r.pages=r.get("pages",0)+1
static func on(r:Dictionary,day:int)->Array:return diary(r).filter(func(e):return floori(e.at/DAY)==day)

# From 0, sees how the day goes, to 1, has a ruler.
static func order(r:Dictionary)->float:
	var t:Dictionary=r.get("traits",{})
	return clampf((t.get("tidiness",50)*.5+t.get("rules",50)*.2+t.get("patience",50)*.15+(100.-t.get("adventure",50))*.15)/100.,0.,1.)

# --- Handwriting ------------------------------------------------------------

func line(list:String,r:Dictionary,words:={},stickers:={})->Array:
	var found:Dictionary=voice.pick(list,r)
	return g.talk.scribble(found.text,words,stickers) if found else []

func names(ids:Array)->String:
	var list:=ids.map(func(id):return g.register.records.get(id,{}).get("first","")).filter(func(n):return n!="")
	return g.register.and_list(list) if list.size()<4 else "everybody"

func others(r:Dictionary,e:Dictionary)->Array:
	return e.date.ids.filter(func(id):return id!=r.id) if e.get("date") else []

# Who is coming, as they would write it.
func company(r:Dictionary,e:Dictionary)->String:
	var ids:=others(r,e)
	if ids.is_empty():ids=e.get("went",[])
	return e.get("tail","with {B}").replace("{B}",names(ids)) if ids else ""

# --- What there is ----------------------------------------------------------

func look_about():
	if g.config.maps[g.map_id].get("staff_only",false) or g.talk.survey==survey:return
	survey=g.talk.survey
	known.clear()
	for id in g.talk.spots:
		if id not in MEALS and g.talk.spots[id].any(served):known[id]=g.talk.spots[id].all(func(o):return g.behaviour.outside.get(o.f.id,false))
	for e in g.schedule.events:
		if e.has("event") and not known.has(e.activity):known[e.activity]=false
	for lane in g.lanes:
		var id:String=g.schedule.water(lane)
		known[id]=known.get(id,true) and lane.get("open_air",true)

# Is there anybody whose area takes in this couch, on duty or not?
func served(o)->bool:
	var ask:Dictionary=g.graph_for(g.player,o).get("service_request",{})
	if ask.is_empty() or not g.orders.appointments.configured(ask):return true
	return g.local_cast().any(func(a):
		var work:Dictionary=a.mind.get("employment",{})
		if work.is_empty() or not work.job.tasks.values().any(func(t):return t.get("request","")==ask.request):return false
		return not work.area or Plan.level(g.world.plan,work.area,o.at)>0)

static func part_of(at:float)->String:
	var t:=fposmod(at,DAY)
	for name in PARTS:
		if t<PARTS[name][1] and t>=PARTS[name][0]-(120. if name=="morning" else 15.):return name
	return "night"

func event_at(id:String,at:float)->Dictionary:
	var t:=fposmod(at,DAY)
	for e in g.schedule.events:
		if e.activity==id and g.schedule.on_day(e,floori(at/DAY)) and t>=e.starts-5. and t<e.ends-20.:return e
	return {}

func open_at(id:String,at:float)->bool:
	# Some things only happen when somebody is running them.
	if Lib.activities[id].get("event",false):return not event_at(id,at).is_empty()
	var t:Array=Lib.times(id)
	return t.is_empty() or g.schedule.within(at,t[0],t[1]-30.) or not event_at(id,at).is_empty()

# How much they like the sound of it, then. 0 is no.
func fancy(r:Dictionary,id:String,at:float)->float:
	if id in r.get("hates",[]) or not open_at(id,at):return 0.
	var a:Dictionary=Lib.activities[id]
	var special:=not event_at(id,at).is_empty()
	var suits:PackedStringArray=a.get("when","").split(" ",false)
	if suits and part_of(at) not in suits and not special:return 0.
	var v:=(2.6 if id in r.get("loves",[]) else 0.)+(1.2 if id==r.get("secret","") else 0.)
	var traits:Dictionary=r.get("traits",{})
	if traits.size()>=10:v+=clampf((Maker.fancy(a.need,a.branch,traits)-50.)/50.,-1.,1.)*1.5
	v+=(hash("%s/%s/%d"%[r.id,id,floori(at/DAY)])%2001)/1000.-1.
	if special:v+=2.
	if wants(r,id):v+=1.6
	var before:=diary(r).filter(func(e):return e.id==id)
	if before.any(func(e):return absf(e.at-at)<DAY*.7):v-=3.
	elif before:v-=.6
	return exp(v*.8)

# Once in the book, twice in the diary.
func wants(r:Dictionary,id:String)->bool:
	return todo(r).any(func(x):return x.id==id and not x.done and x.kind!="chore")

func choose(cast:Array,at:float,dry:=false)->String:
	var table:={}
	for id in known:
		if dry and known[id]:continue
		var v:=1.
		for r in cast:v*=fancy(r,id,at)
		if v>0.:table[id]=pow(v,1./cast.size())
	return Maker.weighted(table) if table else ""

# --- Finding time -----------------------------------------------------------

func free_at(r:Dictionary,at:float,gap:=GAP)->bool:
	if g.trips.booked(r,at):return false
	if diary(r).any(func(e):return e.state in OPEN and (absf(e.at-at)<(45. if e.why=="meal" else gap) or e.has("until") and at>e.at-gap*.5 and at<e.until+20.)):return false
	if r.kind=="staff":
		for span in g.schedule.shift_of(r,floori(at/DAY)):
			var t:=fposmod(at,DAY)
			if t>span[0]-60. and t<span[1]+20.:return false
		return not g.schedule.away(r,floori(at/DAY))
	return at<g.register.party(r).get("leaves",INF)-90.

# Something in ink that they would not want to be late for.
func soon(r:Dictionary,minutes:float)->bool:
	return diary(r).any(func(e):return e.state=="" and e.ink and e.why!="meal" and e.at>g.minutes-20. and e.at<g.minutes+minutes)

func next(r:Dictionary)->Dictionary:
	var best:={}
	for e in diary(r):
		if e.state in OPEN and e.at>g.minutes-45. and (best.is_empty() or e.at<best.at):best=e
	return best

# --- Writing things in ------------------------------------------------------

func enter(r:Dictionary,at:float,id:String,ink:bool,why:String,words:={})->Dictionary:
	var list:="plan/"+id
	var e:={"at":at,"id":id,"ink":ink,"why":why,"state":"","date":null,"note":[],"tail":""}
	var special:=event_at(id,at) if Lib.activities.has(id) else {}
	if special and why!="meal":
		list="event"
		words=words.merged({"name":special.name})
	elif not voice.has(list) or randf()<.12 and why!="meal":list="plan/any"
	var things:={"plan":[words.get("icon",Words.icon(id))],"1":[Words.kinds.odd.pick_random()]}
	e.words=line(list,r,words,things)
	if why=="instead":e.words=line("instead",r)+[" "]+e.words
	e.tail=voice.pick("with",r).get("text","with {B}")
	diary(r).append(e)
	r.diary.sort_custom(func(a,b):return a.at<b.at)
	if r.diary.size()>70:r.diary.pop_front()
	touch(r)
	count.plans+=1
	return e

# The same thing in everybody's diary, and one arrangement that they all share.
func arrange(cast:Array,id:String,at:float,why:="friend",ink:=true)->Dictionary:
	if cast.size()==1:return enter(cast[0],at,id,ink,why)
	var d:={}
	for r in cast:
		for e in diary(r):
			if e.id==id and e.state=="" and absf(e.at-at)<45. and d.is_empty():
				at=e.at
				d=e.date if e.date else {}
	if d.is_empty():
		d={"ids":[],"id":id,"at":at,"no":[]}
		g.talk.outings.add_date(d)
	var out:={}
	for r in cast:
		if r.id not in d.ids:d.ids.append(r.id)
		var mine:=diary(r).filter(func(e):return e.id==id and e.state=="" and absf(e.at-at)<45.)
		var e:Dictionary=mine[0] if mine else enter(r,at,id,ink or why!="habit" and order(r)>.4,why)
		e.date=d
		e.ink=e.ink or ink
		if out.is_empty():out=e
		touch(r)
	for other in d.ids:touch(g.register.records.get(other,{}))
	count.shared+=1
	return out

func cross_out(r:Dictionary,e:Dictionary):
	e.state="crossed"
	if e.date:e.date.ids.erase(r.id)
	e.date=null
	var p=g.register.actor(r)
	if p and p.mind.get("errand_for")==e.at:p.mind.erase("errand_for")
	touch(r)

func put_back(r:Dictionary,e:Dictionary):
	e.state=""
	touch(r)

func jot(r:Dictionary,kind:String,key:String,id:="",words:={},more:={}):
	if amount()<=0. or todo(r).any(func(x):return x.key==key and not x.done):return
	if todo(r).filter(func(x):return not x.done).size()>=LIST:return
	var item:={"key":key,"kind":kind,"id":id,"sticker":"","words":[],"done":0.,"made":g.minutes}
	item.merge(more,true)
	item.words=line("todo/"+kind,r,words,{"plan":[Words.icon(id)] if id else [],"1":[item.sticker]})
	if item.words.is_empty():return
	r.todo.append(item)
	touch(r)

func tick_off(r:Dictionary,item:Dictionary):
	if item.done:return
	item.done=g.minutes
	count.ticked+=1
	touch(r)

func tick_key(r:Dictionary,key:String):
	for x in todo(r):
		if x.key==key:tick_off(r,x)

# --- A fresh page -----------------------------------------------------------

# What anybody would jot down on the way over.
func start_list(r:Dictionary):
	r.listed=true
	var tidy:=order(r)
	for id in r.get("loves",[]):
		if known.has(id) and randf()<.45+tidy*.5:jot(r,"love","do/"+id,id)
	var dare:String=r.get("secret","")
	if known.has(dare) and randf()<.55:jot(r,"secret","do/"+dare,dare)
	for e in g.schedule.events:
		if randf()>.08+tidy*.24 or e.activity in r.get("hates",[]) or not known.has(e.activity):continue
		for day in range(today(),today()+4):
			if not g.schedule.on_day(e,day) or day*DAY+e.starts<g.minutes or day*DAY+e.starts>g.register.party(r).get("leaves",INF):continue
			jot(r,"event","event/"+e.name,e.activity,{"name":e.name,"day":g.register.date(day*DAY).get_slice(" ",0)})
			break
	for i in [0,1,1,2].pick_random():
		var odd:String=Words.kinds.odd.pick_random()
		if not Words.all[odd].get("spicy",false):jot(r,"errand","ask/"+odd,"",{},{"sticker":odd})
	for i in [0,1,1,2,2,3].pick_random():jot(r,"chore","chore/%d"%i,"",{},{"due":g.minutes+randf_range(120.,2600.)})

# Tidy people have the whole day down by breakfast. Others leave most of it blank.
func plan_day(r:Dictionary,day:int):
	if not r.has("planned"):r.planned={}
	r.planned[day]=true
	var now:float=g.minutes
	var tidy:=order(r)
	meals(r,day)
	# Anything on at the hotel comes first, because it will not wait.
	for e in g.schedule.events:
		var at:float=day*DAY+e.starts
		if not g.schedule.on_day(e,day) or at<now+20. or not known.has(e.activity) or not free_at(r,at):continue
		var like:=fancy(r,e.activity,at)
		if randf()<clampf(like*.035,0.,.4)*(.6+tidy*.6)*minf(1.5,amount()):together(r,e.activity,at,tidy)
	g.pastimes.pencil(r,day)
	var want:=(lerpf(.2,4.6,tidy)+randf_range(-.9,.9))*amount()
	if r.kind=="staff":want*=.35
	# An afternoon at the beach does not leave room for much else.
	want*=.7
	want*=clampf((1320.-maxf(now-day*DAY,540.))/780.,0.,1.)
	want-=on(r,day).filter(func(e):return e.why!="meal").size()
	var step:=30. if tidy<.75 else 15.
	var parts:=PARTS.keys()
	if r.get("traits",{}).get("energy",50)+r.get("traits",{}).get("fun",50)<110:parts.erase("night")
	for i in roundi(maxf(0.,want)):
		for attempt in 6:
			var span:Array=PARTS[parts.pick_random()]
			var at:float=day*DAY+snappedf(randf_range(span[0],span[1]),step)
			if at<now+25. or not free_at(r,at):continue
			# Nobody plans a picnic while looking at the rain.
			var id:=choose([r],at,g.weather>0 and at<now+150.)
			if not id:continue
			together(r,id,at,tidy)
			break

# How many can sensibly go along at once. Nobody shares a massage couch.
func room_for(id:String)->int:
	if id in ["bar","swimming","sea_swimming"] or id in g.talk.outings.SIT:return 6
	var spots:Array=g.talk.spots.get(id,[])
	if spots.any(func(o):return g.talk.outings.GOES.has(o.f.model)):return 6
	if spots.any(func(o):return g.orders.rules.has(o.f.model) and g.orders.mode(o)=="staffed"):return 1
	if spots.any(func(o):return o.f.model=="massage_couch"):return 1
	return clampi(spots.size(),1,6)

# Put it in, and put it in for whoever is coming as well.
func together(r:Dictionary,id:String,at:float,tidy:float):
	var cast:=[r]
	var most:=room_for(id)
	for l in r.get("links",[])+r.get("met",[]):
		var them:Dictionary=g.register.records.get(l.id,{})
		if cast.size()>=most or them.is_empty() or them.where in ["left","expected","away"] or l.bond<45:continue
		var chance:float=(.72 if l.says in g.talk.PAIRS else .45 if l in r.get("links",[]) else .16)*clampf(l.bond/62.,.5,1.2)
		if randf()<chance and fancy(them,id,at)>.45 and free_at(them,at):cast.append(them)
	arrange(cast,id,at,"habit",randf()<tidy*1.1-.05)

# Breakfast and dinner happen when they get hungry. People who came together sit down together.
func meals(r:Dictionary,day:int):
	var p=g.register.actor(r)
	if p==null or day!=today() or p.mind.get("day",-1)!=day:return
	for hour in p.mind.events:
		if hour[0]!="hunger" or on(r,day).any(func(e):return e.why=="meal" and absf(e.at-hour[1])<150.):continue
		var name:="breakfast" if fposmod(hour[1],DAY)<700. else "dinner"
		var icon:="pastry" if name=="breakfast" else "plate"
		var cast:=[r]
		for l in r.get("links",[]):
			var them:Dictionary=g.register.records.get(l.id,{})
			var q=g.register.actor(them) if them else null
			if q==null or q.mind.get("day",-1)!=day or randf()>.8:continue
			var theirs:Array=q.mind.events.filter(func(x):return x[0]=="hunger" and absf(x[1]-hour[1])<150.)
			if theirs.is_empty() or on(them,day).any(func(e):return e.why=="meal" and absf(e.at-hour[1])<150.):continue
			theirs[0][1]=hour[1]+randf_range(0.,2.)
			q.mind.events.sort_custom(func(a,b):return a[1]<b[1])
			cast.append(them)
		var at:=snappedf(hour[1],15.)
		var ids:=cast.map(func(x):return x.id)
		for x in cast:
			var e:=enter(x,at,name,false,"meal",{"icon":icon})
			e.icon=icon
			e.went=ids.filter(func(id):return id!=x.id)

# --- When the time comes ----------------------------------------------------

# "" to go ahead, or the reason not to.
func reluctant(r:Dictionary,p,e:Dictionary)->String:
	var m:Dictionary=p.mind
	if m.has("shift"):return "work"
	if m.has("bedtime") or p.asleep:return "asleep" if p.asleep else "tired"
	if known.get(e.id,false) and g.weather>0:return "rain"
	if not (g.lanes.any(func(l):return g.schedule.water(l)==e.id and g.schedule.pool_open(l)) if e.id in ["swimming","sea_swimming"] else open_at(e.id,g.minutes)):return "shut"
	if e.why=="you":return ""
	var hard:=-minf(0.,Lib.feels(e.id).x)
	if m.energy<.12+hard*.08 or m.has("tired") and hard>0.:return "tired"
	var go:float=(.97 if e.ink else .74)+(.2 if e.id in r.get("loves",[]) else 0.)-g.feelings.weary(m)*hard*.25+(m.mood-55.)*.002
	return "" if randf()<go else "any"

func due(r:Dictionary,p,e:Dictionary):
	var late:float=g.minutes-e.at
	if late<-7. or e.why=="trip":return
	if e.get("pastime",false):return g.pastimes.due(r,p,e,late)
	if e.why=="meal":
		if late>170.:e.state="blank"
		return
	if p==null or p.floor_id!=g.map_id:
		if late>40.:miss(r,e,"asleep" if r.where=="asleep" else "any")
		return
	if p==g.player:
		if e.state=="" and not e.has("told"):
			e.told=true
			var who:=company(r,e)
			g.note("In your planner for %s: %s%s"%[Lib.clock(e.at),Lib.activities[e.id].name.to_lower()," "+who if who else ""])
		if late>75.:miss(r,e,"any")
		return
	# A class or a quiz. They join in with everybody else rather than going to a machine.
	var show:Dictionary=g.events.about(e.id,e.at)
	if show and not e.date:return attend(r,p,e,show,late)
	# Shared ones wait for everybody. See keep_date in outings.gd.
	if e.date and e.state=="":
		if late>45.:miss(r,e,held(p))
		return
	if e.state=="doing":
		if late>95.:return miss(r,e,"busy")
		if g.talk.outings.busy(p) or at_it(p,e) or g.minutes-e.sent<9.:return
		if e.tries>=4:return miss(r,e,"busy")
		return set_off(r,p,e)
	if not e.has("asked"):
		e.asked=true
		var no:=reluctant(r,p,e)
		if no:return miss(r,e,no)
	if late>38.:return miss(r,e,e.get("held","any"))
	set_off(r,p,e)

func attend(r:Dictionary,p,e:Dictionary,show:Dictionary,late:float):
	var ev=g.events.running(show)
	if g.events.of(p)!=null:
		e.state="doing"
		return
	if e.state=="doing":
		# They were there. Whether it counts was settled when it finished.
		return miss(r,e,"any")
	if not e.has("asked"):
		e.asked=true
		var no:=reluctant(r,p,e)
		if no and no!="rain" and no!="shut":return miss(r,e,no)
	if ev==null:
		if late>20.:miss(r,e,"company")
		return
	if g.events.join(p,ev):
		e.state="doing"
		e.sent=g.minutes
		e.tries=1
		p.mind.why="Off to "+ev.title()
		touch(r)
	elif late>40. or late>4. and not ev.open():miss(r,e,"busy")

func at_it(p,e:Dictionary)->bool:
	var id:String=g.feelings.doing(p)
	if id==e.id or id in SAME.get(e.id,[]) or id=="waiting":return true
	if p.order or p.mind.drink or not p.mind.visit.is_empty() or not p.mind.needs.is_empty() or p.swim.phase:return true
	return p.job and p.job.obj.has("f") and g.feelings.activity_of(p.job.obj.f.get("model",""))==e.id

# Down tools, say goodbye, go.
func set_off(r:Dictionary,p,e:Dictionary):
	if not idle(p,e.ink):
		e.held=held(p)
		return
	var free:bool=e.id in ["swimming","sea_swimming"] or not g.talk.places_for(e.id,[p]).is_empty()
	e.tries=e.get("tries",0)
	if not free:
		e.tries+=1
		e.sent=g.minutes
		if e.tries>=4:miss(r,e,"busy")
		else:e.state="doing"
		return
	g.talk.send(p,e.id,[])
	if p.mind.plan.is_empty():return
	e.state="doing"
	e.tries+=1
	e.sent=g.minutes
	p.mind.why="Off to "+Lib.activities[e.id].name.to_lower()+", as planned"
	touch(r)

# What is keeping them, for the note afterwards.
func held(p)->String:
	if p.chat:return "talk"
	if g.talk.outings.busy(p):return "dragged"
	if p.mind.meal or p.mind.needs.has("hunger"):return "hungry"
	return "any"

# Could they get up and go now? Polite people finish the sentence first.
func idle(p,firm:=true)->bool:
	if not is_instance_valid(p) or not p.visible or p.asleep or p.orders!="Explore" or p.action or g.talk.outings.busy(p):return false
	if p in g.delivery.guests or p==g.delivery.worker or p.mind.has("bedtime"):return false
	if p.chat:
		if firm and p.chat.stage!="off":
			if p.chat.people.size()>2:p.chat.leave(p)
			else:p.chat.excuse("due",p)
		return false
	if p.swim.phase or p.swim.wet:
		if p.swim.phase=="play":p.swim.leave(p)
		return false
	if g.talk.outings.away(p):return false
	return not p.job or p.job.leader==p and p.job.automatic and p.job.phase=="nodes" and not p.job.leaving and not p.job.ticket

func miss(r:Dictionary,e:Dictionary,why:String):
	e.state="missed"
	e.missed=why
	if e.date:e.date.ids.erase(r.id)
	e.date=null
	e.note=line("missed/"+why if voice.has("missed/"+why) else "missed/any",r,{},{"rain":["rain"]})
	count.missed+=1
	count.why[why]=count.why.get(why,0)+1
	touch(r)
	var p=g.register.actor(r)
	if p==null or p==g.player:return
	if e.ink and why in ["rain","shut","busy","asleep"] and (e.id in r.get("loves",[]) or order(r)>.66):
		g.feelings.moment(p,"negative","missed "+Lib.activities[e.id].name.to_lower()+(", rained off" if why=="rain" else ""),e.id,{"topic":"missed"})
	if why in ["rain","shut","busy"] and e.why!="instead" and randf()<.5:instead(r,why=="rain")

func instead(r:Dictionary,dry:bool):
	var at:float=g.minutes+9.
	if not free_at(r,at,40.):return
	var id:=choose([r],at,dry or g.weather>0)
	if not id:return
	enter(r,at,id,false,"instead")
	count.instead+=1

# --- Things that happened ---------------------------------------------------

# Somebody has been at something for a few minutes, planned or not.
func did(p,id:String,went:=[]):
	var r:Dictionary=g.register.of(p)
	if r.is_empty():return
	var alike:Array=SAME.get(id,[id])
	var step:float=g.feelings.mood_step(p,id) if Lib.activities.has(id) else 0.
	for e in diary(r):
		if e.state not in OPEN or e.id not in alike or e.why=="meal":continue
		var early:float=e.at-g.minutes
		# Doing it early only counts if nobody is expecting them.
		if early>(25. if e.date else 140.) or early<-100.:continue
		if e.state=="" and e.date:e.date.ids.erase(r.id)
		e.went=others(r,e) if e.date else e.get("went",went)
		e.date=null
		e.state="done"
		if randf()<.7 or absf(step)>1.4:e.note=line("done/"+g.feelings.word(step),r)
		count.done+=1
		touch(r)
		break
	for x in todo(r):
		if x.done or x.id not in alike:continue
		if x.kind in ["love","secret","again"] or x.kind=="event" and g.schedule.during(x.id):tick_off(r,x)
	if step>1.4 and amount()>0. and id not in MEALS and not wants(r,id) and randf()<.12:jot(r,"again","again/"+id,id)

func ate(p):
	var r:Dictionary=g.register.of(p)
	if r.is_empty():return
	for e in diary(r):
		if e.why=="meal" and e.state in OPEN and absf(e.at-g.minutes)<170.:
			e.state="done"
			touch(r)
			return

# A word came up. It may be the very thing somebody has been meaning to ask about.
func heard(records:Array,sticker:String):
	for r in records:
		for x in r.get("todo",[]):
			if x.kind=="errand" and x.sticker==sticker and not x.done:tick_off(r,x)

func errand(r:Dictionary)->String:
	var list:Array=r.get("todo",[]).filter(func(x):return x.kind=="errand" and not x.done)
	return list.pick_random().sticker if list else ""

func talked(r:Dictionary,them:Dictionary,fun:bool,strangers:bool):
	if fun:
		for x in todo(r):
			if x.kind in ["person","fancy"] and x.get("who","")==them.id and g.minutes-x.made>10.:tick_off(r,x)
	if not strangers or not fun:return
	if g.talk.fancies(r,them) and randf()<.7:jot(r,"fancy","see/"+them.id,"",{"B":them.first},{"who":them.id})
	elif randf()<.3:jot(r,"person","see/"+them.id,"",{"B":them.first},{"who":them.id})

func promised(to:Dictionary,from:Dictionary,id:String):
	jot(to,"owed","owed/%s/%s"%[from.id,id],id,{"B":from.first},{"who":from.id})
	jot(from,"owe","owe/%s/%s"%[to.id,id],id,{"B":to.first},{"who":to.id})

func paid(to:Dictionary,from:Dictionary,id:String):
	tick_key(to,"owed/%s/%s"%[from.id,id])
	tick_key(from,"owe/%s/%s"%[to.id,id])

func beaten(loser:Dictionary,winner:Dictionary,id:String):
	tick_key(winner,"beat/%s/%s"%[loser.id,id])
	if randf()<.25+loser.get("traits",{}).get("temper",50)*.006:jot(loser,"rematch","beat/%s/%s"%[winner.id,id],id,{"B":winner.first},{"who":winner.id})

# --- Every moment -----------------------------------------------------------

func tick(dt:float):
	wait-=dt
	if wait>0.:return
	wait=.5
	look_about()
	var now:float=g.minutes
	var jumped:=last>=0. and (now<last-1. or now-last>40.)
	last=now
	if known.is_empty():return
	var fresh:=false
	for r in g.register.records.values():
		if r.where in ["left","expected"]:continue
		var p=g.register.actor(r)
		for e in diary(r).duplicate():
			if e.state not in OPEN:continue
			if jumped and e.at<now-20.:
				if e.date:e.date.ids.erase(r.id)
				e.date=null
				e.state="blank"
				touch(r)
			elif e.at<now+10.:due(r,p,e)
		for x in r.get("todo",[]):
			if x.kind=="chore" and not x.done and now>x.due:tick_off(r,x)
		# One person at a time gets their pen out.
		if fresh or amount()<=0. or p==null or p.asleep or r.where!="here" or p.mind.has("bedtime") or r.get("traits",{}).size()<10:continue
		if not r.get("listed",false):
			start_list(r)
			fresh=true
		elif p!=g.player and not r.get("planned",{}).has(today()) and fposmod(now,DAY)>300.:
			plan_day(r,today())
			fresh=true
		elif p!=g.player and fposmod(now,DAY)>1200. and order(r)>.6 and not r.planned.has(today()+1) and (r.kind=="staff" or g.register.party(r).get("leaves",0.)>(today()+1)*DAY+720.):
			plan_day(r,today()+1)
			fresh=true
