extends RefCounted
## What people do with an afternoon. A pastime is a bit like a job: there is somewhere to be,
## something to wear and a list of things to do. The difference is that nobody makes them.
## They go because they fancy it, wander off when they are hungry, stay longer if they are
## having a good time, and ask themselves now and then whether they still are.
##
## The files are in assets_3d/pastimes. Zones come from the overlays in the map editor. Without
## any paint, a pastime finds the places that have what it needs. Nothing here names a map.
const Attach=preload("res://attachments.gd")
const Files=preload("res://pastime_library.gd")
const Lib=preload("res://brochure/activity_library.gd")
const Plan=preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
const Layers=preload("res://layers.gd")
const Session=preload("res://runtime/session.gd")
const Voice=preload("res://runtime/guests/voice.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const Pathways=preload("res://runtime/pathways.gd")
const LINK=11.         # Things nearer than this belong to the same place, if nothing is painted.
const WIDE=21.         # And no place found that way is bigger than this.
const PACE=1.45        # metres a second, allowing for doors
const CHECK=[9.,15.]   # minutes between asking whether this is still fun
const SPOT="activity_beach_spot"
const TOWELS=["Beach","Beach sunburst","Beach palms"]
const SOAK=[0.,.5,.95,1.6,2.6,3.2]    # how much each sort of weather gets to somebody out in it
var g
var changing=preload("res://runtime/changing.gd").new()
var defs:={}
var sites:={}          # pastime id -> places on this floor
var parties:=[]        # who is at what, together
var made:=[]           # sandcastles and the like, and when
var voice
var wait:=0.
var sky:=0
var count:={"started":{},"checks":0,"stayed":0,"left":{},"minutes":{},"things":{},"chains":{},"failed":{},"towels":0,"forgotten":0,"shared":0}

func setup(game):
	g=game
	changing.g=game
	reload()

func reload():
	defs.clear()
	var book:Dictionary=Files.scan(g.base.path_join("pastimes"))
	for id in book:
		var d:=Files.whole(book,book[id])
		if d.is_empty():continue
		if Lib.activities.has(id) and not Lib.activities[id].get("pastime",false):
			push_warning("%s is already the name of an activity. Give the pastime another id."%id)
			continue
		defs[id]=d
		# So that diaries, stickers and moments can call it by name.
		Lib.activities[id]={"id":id,"name":d.name,"icon":d.icon,"need":"pastime","path":"","branch":"","place":d.name,"open":"always","when":d.when,"feels":{"energy":"no effect","mood":"positive"},"pastime":true}
	voice=Voice.new(g.base.path_join("people/voices/pastimes.txt"))

func floor_changed():
	for party in parties.duplicate():finish(party,"")
	parties.clear()
	sites.clear()
	made.clear()
	flowers.clear()
	sights.clear()
	changing.floor_changed()
	if g.config.maps[g.map_id].get("staff_only",false):return
	var layers:Dictionary=g.world.plan.get("overlays",{})
	for key in layers:
		var id:String=layers[key].get("pastime","")
		if defs.has(id) and layers[key].get("floor_tiles",{}):place(id,painted(id,key))
	for id in defs:
		if not sites.has(id):
			for s in found(id):place(id,s)

func place(id:String,s:Dictionary):
	if s.is_empty():return
	if not sites.has(id):sites[id]=[]
	sites[id].append(s)

# --- Where ------------------------------------------------------------------

func weight_of(d:Dictionary,o)->float:
	var model:String=o.f.get("model","")
	if d.things.has(model):return float(d.things[model])
	var best:=0.
	var parts:Dictionary=Lib.objects.get(model,{})
	for id in parts:
		if parts[id].part=="active" and d.things.has(id):best=maxf(best,float(d.things[id])*(.5+parts[id].strength*.07))
	return best

# Anything in this area belongs to it, as long as it has something to do with the pastime.
func painted(id:String,key:String)->Dictionary:
	var doc:Dictionary=g.world.plan
	var cells:=[]
	for cell in doc.overlays[key].floor_tiles:
		var at:=Vector2(Plan.cell_at(cell))+Vector2(.5,.5)
		var level:int=Plan.level(doc,key,at)
		if level>0:cells.append([at,level])
	if cells.is_empty():return {}
	return furnish({"id":id,"key":key,"name":key,"cells":cells,"radius":0.},defs[id])

func inside(s:Dictionary,at:Vector2)->int:
	if s.key:return Plan.level(g.world.plan,s.key,at)
	return 2 if at.distance_to(s.at)<=s.radius else 0

func furnish(s:Dictionary,d:Dictionary)->Dictionary:
	s.items=g.active_objects.filter(func(o):return inside(s,o.at)>0 and weight_of(d,o)>0.)
	s.lanes=g.lanes.filter(func(l):return inside(s,l.deck)>0 or inside(s,l.end)>0)
	if not s.has("at"):
		# The middle of the best part of it, on the ground.
		var top:int=s.cells.map(func(c):return c[1]).max()
		var best:Array=s.cells.filter(func(c):return c[1]==top)
		var mid:Vector2=best.reduce(func(sum,c):return sum+c[0],Vector2.ZERO)/best.size()
		best.sort_custom(func(a,b):return a[0].distance_squared_to(mid)<b[0].distance_squared_to(mid))
		s.at=best[0][0]
		for c in best:
			if g.world.routes.nearest(c[0],.4)!=g.world.routes.INVALID:
				s.at=c[0]
				break
		s.radius=s.cells.map(func(c):return c[0].distance_to(s.at)).max()
	s.open_air=g.behaviour.exposed(s.at)
	s.edge=shoreline(s.lanes)
	s.floor=tiles_for(d).filter(func(at):return inside(s,at)>0)
	s.region=g.behaviour.place(s.at)
	return s

# Floor that is there for this, such as somewhere to dance.
func tiles_for(d:Dictionary)->Array:
	var tiles:Dictionary=g.world.plan.get("floor_tiles",{})
	var out:=[]
	for cell in tiles:
		var parts:Dictionary=Lib.objects.get(tiles[cell],{})
		if parts and d.place.any(func(a):return parts.get(a,{}).get("part","")=="active"):out.append(Vector2(Plan.cell_at(cell))+Vector2(.5,.5))
	return out

# Some things are only there to be looked at. A garden is all scenery, so any of it counts.
func scenic(id:String)->bool:
	if not looks.has(id):looks[id]=Lib.activities.has(id) and not Lib.objects.values().any(func(parts):return parts.get(id,{}).get("part","")=="active")
	return looks[id]
var looks:={}

# Without paint, wherever enough of the right things are close together.
func found(id:String)->Array:
	var d:Dictionary=defs[id]
	var points:=tiles_for(d)
	for o in g.world.objects.values():
		var model:String=o.f.get("model","")
		if not model or Plan.level(g.world.plan,"Staff",o.at)>0:continue
		if d.get("outdoors",false) and g.world.daylight.sheltered(g.world.ground(o.at)):continue
		var parts:Dictionary=Lib.objects.get(model,{})
		if model in d.place or d.place.any(func(a):return parts.has(a) and (parts[a].part=="active" or scenic(a))):points.append(o.at)
	for lane in g.lanes:
		if g.schedule.water(lane) in d.place and (not d.ground or lane.pool.has(d.ground) or ground_is(lane.deck,d.ground)):points.append(lane.deck)
	var out:=[]
	while points:
		var first:Vector2=points.pop_back()
		var clump:=[first]
		var pending:=[first]
		while pending:
			var from:Vector2=pending.pop_back()
			for i in range(points.size()-1,-1,-1):
				if points[i].distance_to(from)<LINK and points[i].distance_to(first)<WIDE*1.6:
					pending.append(points[i])
					clump.append(points[i])
					points.remove_at(i)
		if clump.size()<d.at_least:continue
		var mid:Vector2=clump.reduce(func(a,b):return a+b,Vector2.ZERO)/clump.size()
		clump.sort_custom(func(a,b):return a.distance_squared_to(mid)<b.distance_squared_to(mid))
		var s:={"id":id,"key":"","name":"","cells":[],"at":clump[0],"radius":clampf(clump[-1].distance_to(clump[0])+4.,6.,WIDE)}
		s=furnish(s,d)
		s.name=s.region if s.region else d.name
		out.append(s)
	out.sort_custom(func(a,b):return a.items.size()+a.lanes.size()>b.items.size()+b.lanes.size())
	return out.slice(0,6)

# Places to stand along the water, in order.
func shoreline(lanes:Array)->Array:
	var pts:=[]
	for l in lanes:
		if not l.has("gear") and pts.all(func(q):return q.distance_to(l.deck)>1.2):pts.append(l.deck)
	if pts.size()<3:return pts
	var line:=[pts.pop_front()]
	while pts:
		var near:Vector2=pts.reduce(func(a,b):return a if a.distance_to(line[-1])<=b.distance_to(line[-1]) else b)
		var front:Vector2=pts.reduce(func(a,b):return a if a.distance_to(line[0])<=b.distance_to(line[0]) else b)
		if near.distance_to(line[-1])<=front.distance_to(line[0]):
			line.append(near)
			pts.erase(near)
		else:
			line.push_front(front)
			pts.erase(front)
	return line

func minutes_to(from:Vector2,to:Vector2)->float:
	return from.distance_to(to)*1.25/PACE*24./maxf(1.,g.day_length)*maxf(.01,g.clock_rate)

func busyness(s:Dictionary)->float:
	var here:=0
	for party in parties:if is_same(party.site,s):here+=party.people.size()
	return here/maxf(2.,s.items.size()*.9+minf(8.,s.lanes.size()*.5)+(minf(6.,s.cells.size()*.02) if s.cells else 1.))

# --- Who and when -----------------------------------------------------------

func of(p)->Dictionary:return p.mind.get("pastime",{}) if is_instance_valid(p) and p.mind else {}
func has(p)->bool:return not of(p).is_empty()
func at_it(p)->bool:return has(p) and of(p).stage=="on"
# Dressed for it, so nobody should change them back.
func dressed(p)->bool:return has(p) and p.mind.has("changed") or changing.has(p)

func can(p)->bool:
	var m:Dictionary=p.mind
	if not is_instance_valid(p) or not p.visible or p.asleep or p==g.player or p.orders!="Explore" or has(p) or changing.has(p):return false
	if m.has("shift") or m.has("bedtime") or m.has("flow") or m.has("leads") or m.has("wanted") or m.meal or m.drink or m.visit or p.order or p.swim.phase or p.swim.wet:return false
	if g.downpour.hard() and m.has("rain") or g.talk.outings.busy(p) or g.events.holds(p) or g.commute.busy(p) or g.trips.has(p) or g.mischief.busy(p) or p in g.delivery.guests:return false
	return m.energy>.24 and not m.has("tired") and not g.rest.drowsy(m,true)

# Minutes until they have to be somewhere else.
func spare(r:Dictionary)->float:
	var left:=INF
	for e in g.planner.diary(r):
		if e.state in g.planner.OPEN and e.ink and e.why!="meal" and not e.get("pastime",false) and e.at>g.minutes-5.:left=minf(left,e.at-g.minutes)
	var party:Dictionary=g.register.party(r)
	if r.kind=="guest":left=minf(left,party.get("leaves",INF)-g.minutes-40.)
	elif not r.is_empty():
		for day in [g.planner.today(),g.planner.today()+1]:
			for span in g.schedule.shift_of(r,day):
				if day*1440.+span[1]>g.minutes:left=minf(left,day*1440.+span[0]-g.minutes-25.)
	# Nobody starts a long one at bedtime.
	var t:=fposmod(g.minutes,1440.)
	return minf(left,(1500. if t>300. else 120.)-t)

# How much they like the sound of it, there and then. 0 is not at all.
func fancy(r:Dictionary,d:Dictionary,s:Dictionary,from:Vector2,at:float,room:float)->float:
	var far:=minutes_to(from,s.at)
	if room<far*2.+d.minutes[0]*.7:return 0.
	var part:String=g.planner.part_of(at)
	if d.when and part not in d.when.split(" ",false):return 0.
	var now:bool=absf(at-g.minutes)<40.
	if now and d.fair and s.open_air and g.weather>0:return 0.
	if now and s.items and not s.items.any(g.schedule.usable):return 0.
	if now and s.items.is_empty() and s.lanes and not s.lanes.any(g.schedule.pool_open):return 0.
	var t:Dictionary=r.get("traits",{})
	var v:=0.
	for key in d.suits:v+=d.suits[key]*(t.get(key,50)-50.)/42.
	var loves:=0
	for id in d.place+d.things.keys():
		if id in r.get("loves",[]):loves+=1
		elif id in r.get("hates",[]):v-=1.1 if id in d.place else .2
		if id==r.get("secret",""):v+=.4
	v+=minf(2.,loves*.9)
	# Not the same thing all day.
	var before:Array=r.get("pastimes",[])
	for old in before:
		if old.id==d.id:v-=2.6 if at-old.at<600. else .7 if at-old.at<1700. else 0.
	if now and d.fair and s.open_air and g.behaviour.sunshine():v+=.8
	v-=maxf(0.,busyness(s)-.7)*2.
	v-=far/maxf(30.,room)*1.5
	v+=(hash("%s/%s/%d"%[r.get("id",""),d.id,floori(at/1440.)])%2001)/1000.-1.
	return exp(clampf(v,-6.,5.)*.85)

func choose(p,r:Dictionary,at:float,room:float,only:="")->Array:
	var table:={}
	var places:={}
	for id in sites:
		if only and id!=only:continue
		var d:Dictionary=defs[id]
		var here:={}
		for s in sites[id]:
			var v:=fancy(r,d,s,p.here if p else s.at,at,room)
			if only:v=maxf(v,.05)
			if v>0.:here[here.size()]=[v,s]
		if here.is_empty():continue
		# Plenty of places for it does not make it any more fun.
		table[id]=here.values().map(func(x):return x[0]).max()
		places[id]=here
	if table.is_empty():return []
	var id:String=Maker.weighted(table)
	var odds_of:={}
	for i in places[id]:odds_of[i]=places[id][i][0]
	return [defs[id],places[id][Maker.weighted(odds_of)][1]]

# How long they have in mind. It is only an idea.
func length(r:Dictionary,d:Dictionary,s:Dictionary,from:Vector2,room:float)->float:
	var t:Dictionary=r.get("traits",{})
	var far:=minutes_to(from,s.at)
	var keen:float=.22+randf()*.42+(t.get("patience",50)-50)*.003
	for key in d.suits:keen+=d.suits[key]*(t.get(key,50)-50)*.0025
	if d.place.any(func(id):return id in r.get("loves",[])):keen+=.15
	var want:=lerpf(d.minutes[0],d.minutes[1],clampf(keen,0.,1.))
	# Nobody walks an hour to stay for ten minutes.
	want=maxf(want,far*2.6)
	return clampf(want,d.minutes[0]*.6,maxf(d.minutes[0]*.6,room-far*2.))

# --- Setting off ------------------------------------------------------------

func begin(p,d:Dictionary,s:Dictionary,mates:=[],for_minutes:=0.,why:="")->Dictionary:
	var r:Dictionary=g.register.of(p)
	var room:=spare(r)
	var party:={"id":d.id,"def":d,"site":s,"people":[],"who":p,"since":g.minutes,"arrived":-1.,"want":for_minutes if for_minutes>0. else length(r,d,s,p.here,room),
		"next":INF,"checks":0,"wet":0,"why":why,"said":""}
	for q in [p]+mates:
		if not can(q):continue
		party.people.append(q)
		q.mind.pastime={"party":party,"stage":"set","done":{},"last":"","spot":{},"from":g.minutes,"arrived":-1.,"tries":0,"pause":0.}
		q.mind.plan=[]
		for key in ["hunt","awaited","resume"]:q.mind.erase(key)
		if q.job and q.job.automatic and not q.job.leaving:q.job.cancel()
		q.cooldown=randf_range(.1,.8)
		var them:Dictionary=g.register.of(q)
		g.behaviour.log_event(q,"On the way · "+d.name+(" with "+g.talk.names([p]+mates,q) if mates else ""))
		if not them.is_empty():
			if not them.has("pastimes"):them.pastimes=[]
			them.pastimes.append({"id":d.id,"at":g.minutes})
			if them.pastimes.size()>12:them.pastimes.pop_front()
			g.planner.touch(them)
	if party.people.is_empty():return {}
	parties.append(party)
	count.started[d.id]=count.started.get(d.id,0)+1
	if party.people.size()>1:
		count.shared+=1
		say(party,"off")
	return party

# In the middle of it already, for a place that has been going a while before anybody looked.
# share is how many of the parties staying, 0 to 1. Whatever they would carry is in their hands.
# only is the names of the ones who would, if it is not for everybody.
func under_way(id:String,share:float,only:=[]):
	for group in g.bookings.staying():
		var who:Array=group.members.map(func(r):return g.register.actor(r)).filter(func(p):return is_instance_valid(p) and p!=g.player and p.mind and can(p) and not p.mind.has("shift"))
		if only:who=who.filter(func(p):return p.identity.name in only)
		if who.is_empty() or randf()>=share:continue
		var pick:=choose(who[0],g.register.of(who[0]),g.minutes,600.,id)
		if pick.is_empty():return
		var party:=begin(who[0],pick[0],pick[1],who.slice(1),randf_range(45.,100.))
		if party.is_empty():continue
		party.arrived=g.minutes
		party.next=g.minutes+randf_range(CHECK[0],CHECK[1])
		for p in party.people:
			var s:Dictionary=p.mind.pastime
			s.stage="on"
			s.arrived=g.minutes
			bring(p,s,pick[0])
			var look:Dictionary=changing.clothes(p,pick[0].wear,pick[0].uniform) if pick[0].wear else {}
			if look and changing.begin(p,look,pick[0].wear,party.site.at,pick[0].keep_on):changing.finish(p)
			# By now a good many of them are in the water.
			if wades(pick[0]) and randf()<.62:g.afloat.already(p,party.site.lanes)

# Does this one have anything in it for a river? See water/dip.gd.
func wades(d:Dictionary)->bool:
	return d.tasks.keys().any(func(id):return g.behaviour.paths.library.get(id,{}).get("nodes",{}).values().any(func(n):return n.op=="Swim" and n.arg.begins_with("about ")))

# Whoever would come along. Two people in love always ask each other.
func company(p,d:Dictionary,s:Dictionary,room:float)->Array:
	var out:=[]
	var r:Dictionary=g.register.of(p)
	if r.is_empty():return out
	var w:Dictionary=g.romance.pair_of(p)
	var dear=null
	if not w.is_empty() and w.sweet:dear=w.b if w.a==p else w.a
	if dear!=null and is_instance_valid(dear) and dear.mind and dear!=g.player:
		if can(dear) and dear.here.distance_to(p.here)<70. and spare(g.register.of(dear))>d.minutes[0]*.6:out.append(dear)
	for l in r.get("links",[])+r.get("met",[]):
		if out.size()>=d.most-1:break
		var q=g.register.actor(g.register.records.get(l.id,{}))
		if q==null or q==p or q in out or not q.mind or not can(q) or l.bond<45 or q.here.distance_to(p.here)>45.:continue
		var them:Dictionary=g.register.of(q)
		if g.romance.pair_of(q).get("sweet",false):continue
		if randf()<d.share*.01*clampf(l.bond/80.,.4,1.) and fancy(them,d,s,q.here,g.minutes,spare(them))>.5:out.append(q)
	return out

# Now and then somebody with nothing on decides what to do with themselves.
func drawn(p)->bool:
	if sites.is_empty() or g.planner.amount()<=0.:return false
	var m:Dictionary=p.mind
	if not m.has("potter"):m.potter=g.minutes+randf_range(6.,110.)
	if g.minutes<m.potter or not can(p):return false
	var r:Dictionary=g.register.of(p)
	var room:=spare(r)
	m.potter=g.minutes+randf_range(18.,50.)
	if room<40.:return false
	# Something is already in the book for later. No sense starting now.
	if g.planner.diary(r).any(func(e):return e.get("pastime",false) and e.state=="" and e.at>g.minutes and e.at<g.minutes+75.):return false
	var pick:=choose(p,r,g.minutes,room)
	if pick.is_empty():return false
	return not begin(p,pick[0],pick[1],company(p,pick[0],pick[1],room)).is_empty()

# Put it in the diary, for people who like to know where they will be.
func pencil(r:Dictionary,day:int):
	var p=g.register.actor(r)
	if p==null or p==g.player or sites.is_empty() or r.kind=="staff" and randf()<.6:return
	var tidy:float=g.planner.order(r)
	var most:=clampi(roundi(tidy*2.6+randf_range(-.7,.7)*g.planner.amount()),0,3)
	for i in most:
		for attempt in 5:
			var span:Array=g.planner.PARTS.values().pick_random()
			var at:float=day*1440.+snappedf(randf_range(span[0],span[1]),30.)
			if at<g.minutes+35. or not g.planner.free_at(r,at,60.):continue
			var pick:=choose(null,r,at,400.)
			if pick.is_empty():continue
			var want:=length(r,pick[0],pick[1],pick[1].at,280.)
			var cast:=[r]
			for l in r.get("links",[])+r.get("met",[]):
				var them:Dictionary=g.register.records.get(l.id,{})
				if cast.size()>=pick[0].most or them.is_empty() or them.where in ["left","expected","away"] or l.bond<45 or not g.planner.free_at(them,at,60.):continue
				if randf()<(.85 if l.says in g.talk.PAIRS else pick[0].share*.005):cast.append(them)
			var ids:=cast.map(func(x):return x.id)
			for x in cast:
				var e:Dictionary=g.planner.enter(x,at,pick[0].id,randf()<tidy,"pastime")
				e.pastime=true
				e.until=at+want
				e.went=ids.filter(func(id):return id!=x.id)
				e.place=pick[1].name
			break

# The time has come round for something in the diary.
func due(r:Dictionary,p,e:Dictionary,late:float):
	if e.state=="doing":
		if p==null or not has(p) or of(p).party.id!=e.id:
			e.state="done" if g.minutes-e.at>25. else "missed"
			g.planner.touch(r)
		return
	if p==null or p.floor_id!=g.map_id:
		if late>40.:g.planner.miss(r,e,"asleep" if r.where=="asleep" else "any")
		return
	if p==g.player:
		if not e.has("told"):
			e.told=true
			g.note("In your planner for %s: %s"%[Lib.clock(e.at),Lib.activities[e.id].name.to_lower()])
		if late>75.:g.planner.miss(r,e,"any")
		return
	if has(p):
		if of(p).party.id==e.id:e.state="doing"
		elif late>30.:g.planner.miss(r,e,"busy")
		return
	if not e.has("asked"):
		e.asked=true
		var no:=""
		if p.mind.has("shift"):no="work"
		elif p.mind.has("bedtime") or p.mind.energy<.2:no="tired"
		elif not sites.has(e.id):no="any"
		elif defs[e.id].fair and g.weather>0 and sites[e.id].any(func(s):return s.open_air):no="rain"
		elif randf()>(.95 if e.ink else .75):no="any"
		if no:return g.planner.miss(r,e,no)
	if late>42.:return g.planner.miss(r,e,g.planner.held(p))
	if not g.planner.idle(p,e.ink) or not can(p):return
	var pick:=choose(p,r,g.minutes,maxf(60.,spare(r)),e.id)
	if pick.is_empty():return
	var mates:=[]
	for id in e.get("went",[]):
		var q=g.register.actor(g.register.records.get(id,{}))
		if q and q!=g.player and can(q):mates.append(q)
	var party:=begin(p,pick[0],pick[1],mates,minf(maxf(25.,e.until-e.at),maxf(25.,spare(r)-10.)))
	if party.is_empty():return
	for q in party.people:
		for x in g.planner.diary(g.register.of(q)):
			if x.get("pastime",false) and x.id==e.id and x.state=="" and absf(x.at-e.at)<20.:
				x.state="doing"
				g.planner.touch(g.register.of(q))

# --- What next --------------------------------------------------------------

# Called when they have nothing more urgent on. True if this kept them busy.
func step(p)->bool:
	if changing.step(p):return true
	if not has(p):return false
	var s:Dictionary=p.mind.pastime
	var party:Dictionary=s.party
	var d:Dictionary=party.def
	p.cooldown=randf_range(.3,.9)
	match s.stage:
		"set":
			s.stage="walk"
			var look:Dictionary=changing.clothes(p,d.wear,d.uniform)
			var same:bool=changing.wearing(p)==d.wear and d.uniform.is_empty()
			if look and not same and changing.begin(p,look,d.wear if d.wear else "costume",arrival(p,party),d.keep_on):return changing.step(p)
			if not look and changing.wearing(p) and not d.wear and not p.mind.get("changed",{}).get("keep",false):
				changing.begin(p,changing.normal(p),"",party.site.at)
				return changing.step(p)
			return true
		"walk":
			if inside(party.site,p.here)>0 or s.tries>7:
				s.stage="on"
				s.arrived=g.minutes
				bring(p,s,d)
				if party.arrived<0.:
					party.arrived=g.minutes
					party.next=g.minutes+randf_range(CHECK[0],CHECK[1])
				if s.tries>7 and inside(party.site,p.here)<1:
					release(p,"lost")
					return false
				return true
			p.mind.why="On the way · "+d.name+with(p,party)
			if not p.go(arrival(p,party),1.2):s.tries+=1
			return true
		"on":return carry_on(p,s,party)
		"pack":
			if part(p,s,party,"Leave"):return true
			clear_spot(p,s,false)
			release(p,s.get("why",""))
			return true
	return false

func with(p,party:Dictionary)->String:return " with "+g.talk.names(party.people,p) if party.people.size()>1 else ""

# Somewhere just inside to head for, near the others if they are there.
func arrival(p,party:Dictionary)->Vector2:
	var s:Dictionary=party.site
	for q in party.people:
		if q!=p and of(q).get("stage","")=="on":return q.here+Vector2.RIGHT.rotated(randf()*TAU)*1.4
	return somewhere(p,s,p.here,3.)

# A good bit of the zone to stand in, not too far from there.
func somewhere(p,s:Dictionary,from:Vector2,reach:=INF)->Vector2:
	var best:Vector2=s.at
	var top:=-INF
	for i in 14:
		var at:Vector2
		var level:=2
		if s.cells:
			var c:Array=s.cells.pick_random()
			at=c[0]
			level=c[1]
		else:at=s.at+Vector2.RIGHT.rotated(randf()*TAU)*sqrt(randf())*s.radius
		if g.world.routes.nearest(at,.3)==g.world.routes.INVALID or not g.available_ground(at) or not g.spacing.vacant(g,at,[p]):continue
		var v:=level*2.+randf()*3.-(from.distance_to(at)*.12 if reach==INF else absf(from.distance_to(at)-reach)*.05)
		if v>top:
			top=v
			best=at
	return best

func carry_on(p,s:Dictionary,party:Dictionary)->bool:
	var m:Dictionary=p.mind
	var d:Dictionary=party.def
	if called(p,s):return true
	if g.behaviour.elapsed<s.pause:
		p.cooldown=.4
		return true
	if s.has("shelter"):
		if g.weather==0:s.erase("shelter")
		elif p.here.distance_to(s.shelter)>1.2 and p.go(s.shelter,.9):
			m.why="Getting out of the rain"
			return true
		else:
			m.why="Waiting for it to stop"
			s.pause=g.behaviour.elapsed+randf_range(2.,5.)
			if randf()<.3 and g.talk.seek(p):return true
			return true
	if part(p,s,party,"Arrive"):return true
	# Company is half of it, and so is having a wander.
	if randf()<.16 and (g.romance.seek(p) or g.talk.seek(p)):return true
	if g.shop.loose and randf()<.35 and g.shop.nip(p,g.behaviour.elapsed):return true
	if randf()<.10 and g.talk.outings.drawn(p):return true
	var weary:float=g.feelings.weary(m)
	var easy:bool=s.last=="Main" and randf()<.38 or randf()<weary*1.4
	for lane in (["Easy","Main"] if easy else ["Main","Easy"]):
		if follow(p,s,party,lane) or something(p,s,party,lane):
			s.last=lane
			s.tries=0
			return true
	s.tries+=1
	if s.tries>9:
		count.failed[d.id]=count.failed.get(d.id,0)+1
		leaving(party,"nothing",[p])
		return true
	m.why="Seeing what's going on"
	if randf()<.6:p.go(somewhere(p,party.site,p.here),.8)
	s.pause=g.behaviour.elapsed+randf_range(.6,2.5)
	return true

# Things done once, on the way in and on the way out. The weight is how likely.
func part(p,s:Dictionary,_party:Dictionary,lane:String)->bool:
	var table:=Files.possible(s.party.def,lane,g.behaviour.paths.library)
	for id in table:
		if s.done.has(id):continue
		s.done[id]=1
		if randf()*100.<table[id] and run(p,s,id):return true
	return false

func run(p,s:Dictionary,id:String)->bool:
	if not g.behaviour.paths.run(g.behaviour,p,id):return false
	s.done[id]=s.done.get(id,0)+1
	count.chains[id]=count.chains.get(id,0)+1
	# Friends often copy each other. Couples nearly always.
	var chain:Dictionary=g.behaviour.paths.library[id]
	if chain.get("company",false):
		for q in s.party.people:
			var o:=of(q)
			if q==p or o.get("stage","")!="on" or q.job or q.action or q.mind.has("flow") or q.swim.phase or q.moving() and q.mind.has("flow"):continue
			if randf()<.8:o.copy=id
	return true

func follow(p,s:Dictionary,_party:Dictionary,lane:String)->bool:
	if s.has("copy"):
		var id:String=s.copy
		s.erase("copy")
		if run(p,s,id):return true
	var table:=Files.possible(s.party.def,lane,g.behaviour.paths.library)
	# What there is to use in the zone competes with the things they do off their own bat.
	var rest:float=things(s.party,lane)
	for id in table:
		var times:int=s.done.get(id,0)
		table[id]*=(.12 if id==s.get("recent","") else 1.)/(1.+times*.45)
		if not feasible(p,s,id):table[id]=0.
	var sum:=0.
	for id in table:sum+=table[id]
	if sum<=0. or randf()*(sum+rest)<rest:return false
	var id:String=Maker.weighted(table)
	s.recent=id
	return run(p,s,id)

func things(party:Dictionary,lane:String)->float:
	var total:=0.
	for id in party.def.things:
		if not Lib.activities.has(id) and not Lib.objects.has(id):continue
		if fits_in(party.def,id,lane):total=maxf(total,float(party.def.things[id]))
	return total*1.3 if party.site.items else 0.

# A massage is restful, and on a spa day it is also the whole idea.
func fits_in(d:Dictionary,id:String,lane:String)->bool:
	return restful(id)==(lane=="Easy") or float(d.things.get(id,0))>=70.

func restful(id:String)->bool:
	var a:=id if Lib.activities.has(id) else g.feelings.activity_of(id) as String
	return a!="" and Lib.feels(a).x>=0 and Lib.activities[a].need not in ["excitement"]

# Could this be done here at all? The first step has to work, and so does anything
# further on that the whole thing depends on: no showing off to a machine nobody has.
func feasible(p,s:Dictionary,id:String)->bool:
	var chain:Dictionary=g.behaviour.paths.library[id]
	var n:Dictionary=chain.nodes[chain.start]
	match n.op:
		"Use","Find":
			if not reachable(p,s,chain,chain.start):return false
		"Swim":
			if lanes_for(p,n.get("arg","")).is_empty():return false
		"Share":
			if not beckon(p,false):return false
		"Creature":
			var to:String=n.get("arg","")
			if g.animals.willing(p,to.get_slice(" ",0),to.get_slice(" ",1).split("|",false) if to.contains(" ") else PackedStringArray()).is_empty():return false
		"Stroll":
			var to:String=n.get("arg","").get_slice(" ",0)
			if to=="shore" and s.party.site.edge.size()<2:return false
			if to.begins_with("@") and sights_near(to.substr(1),s.party.site).is_empty():return false
	return essentials(chain).all(func(at):return reachable(p,s,chain,at))

func reachable(p,s:Dictionary,chain:Dictionary,at:String)->bool:
	var n:Dictionary=chain.nodes[at]
	return s.party.site.items.any(func(o):return g.behaviour.paths.fits(n,o)) or g.behaviour.paths.targets(g.behaviour,p,n,{"memory":{},"visits":{},"doc":chain,"at":at}).size()>0

# Later steps that end the chain when there is nothing to use. Something the chain
# puts down for itself, like a sandcastle, does not count.
func essentials(chain:Dictionary)->Array:
	var out:=[]
	var seen:=[]
	var at:String=chain.start
	while chain.nodes.has(at) and at not in seen:
		seen.append(at)
		var n:Dictionary=chain.nodes[at]
		if at!=chain.start and n.op in ["Use","Find"] and not n.get("models","").begins_with("$"):
			var otherwise:String=n.get("no","")
			if not chain.nodes.has(otherwise) or chain.nodes[otherwise].op=="Finish":out.append(at)
		at=n.get("yes","")
	return out

# Anything in the zone that belongs to the pastime, however it came to be there.
func something(p,s:Dictionary,party:Dictionary,lane:String)->bool:
	var d:Dictionary=party.def
	var list:=[]
	for o in party.site.items:
		if not is_instance_valid(o.node) or p.mind.avoid.get(o.f.id,0.)>g.behaviour.elapsed or o.f.id==s.get("used","") or not g.schedule.welcome(p,o):continue
		var a:String=g.feelings.activity_of(o.f.model)
		if a and not fits_in(d,a,lane):continue
		if g.orders.busy(o) and not g.orders.rules.has(o.f.model) and g.graph_for(p,o).get("occupancy","")!="single":continue
		var v:=weight_of(d,o)*randf_range(.4,1.)*(.6+inside(party.site,o.at)*.2)
		v/=1.+s.get("had",{}).get(o.f.model,0)*.6
		v-=p.here.distance_to(o.at)*1.1
		for q in party.people:
			if q!=p and q.job and q.job.obj.has("at"):v+=22.*maxf(0.,1.-q.job.obj.at.distance_to(o.at)/6.)
		if g.weather and g.behaviour.outside.get(o.f.id,false):v-=g.weather*12.
		list.append([v,o])
	list.sort_custom(func(a,b):return a[0]>b[0])
	for x in list.slice(0,4):
		var o=x[1]
		s.used=o.f.id
		if use(p,o):
			count.things[o.f.model]=count.things.get(o.f.model,0)+1
			if not s.has("had"):s.had={}
			s.had[o.f.model]=s.had.get(o.f.model,0)+1
			return true
		p.mind.avoid[o.f.id]=g.behaviour.elapsed+15.
	return false

func use(p,o)->bool:
	var b=g.behaviour
	if g.shop.sells(o):return g.shop.visit(p,o)
	if g.orders.rules.has(o.f.model):return g.orders.request(p,o)
	if b.data.services.has(o.f.model):return g.orders.approach(p,o)
	return g.interact(p,o,"",true)

# --- Steps that behaviour chains can ask for --------------------------------

# How well a fixture suits somebody at a pastime, for the ordinary Use and Find steps.
func strength(p,o)->int:return inside(of(p).party.site,o.at)

func lanes_for(p,kind:String)->Array:
	var from:Array=of(p).party.site.lanes if has(p) else g.lanes
	return from.filter(func(l):
		if not g.schedule.pool_open(l) or p.mind.has("no_swim"):return false
		var wild:bool=l.pool.get("natural",false)
		if kind.begins_with("about "):return g.afloat.possible(l,kind.substr(6))
		match kind:
			"sea":return wild
			"pool":return not wild and not (l.has("gear") and l.gear.f.model=="diving_board")
			"dive":return l.has("gear") and l.gear.f.model=="diving_board"
		return true)

func swim(p,kind:String)->bool:
	var list:=lanes_for(p,kind)
	list.shuffle()
	for q in of(p).get("party",{}).get("people",[]):
		# Next to whoever they came with.
		if q!=p and q.swim.lane and randf()<.8:list.sort_custom(func(a,b):return a.deck.distance_squared_to(q.swim.lane.deck)<b.deck.distance_squared_to(q.swim.lane.deck))
	if kind.begins_with("about "):list=g.afloat.best(list,kind.substr(6))
	for lane in list.slice(0,4):if (g.afloat.take(p,lane,kind.substr(6)) if kind.begins_with("about ") else p.swim.start(p,lane)):return true
	return false

# One leg of a walk. The chain says what sort of place to walk to and how many legs.
func stroll(p,f)->bool:
	var words:PackedStringArray=f.doc.nodes[f.at].get("arg","zone").split(" ",false)
	if not f.memory.has("legs"):f.memory.legs=int(words[1]) if words.size()>1 else 1
	var at:=next_stop(p,words[0],f)
	if at==Vector2.INF:return false
	f.memory.legs-=1
	f.memory.stop=at
	return p.go(at,.7) or p.here.distance_to(at)<1.

func strolling(p,f)->bool:
	if p.here.distance_to(f.memory.get("stop",p.here))>2.2 and f.memory.get("retry",0)<2:
		f.memory.retry=f.memory.get("retry",0)+1
		if p.go(f.memory.stop,.8):return true
	f.memory.erase("retry")
	if f.memory.get("legs",0)>0 and stroll(p,f):return true
	f.memory.erase("legs")
	f.memory.erase("way")
	return false

func next_stop(p,kind:String,f)->Vector2:
	var s:Dictionary=of(p).party.site if has(p) else {}
	if kind.begins_with("@"):return beside(p,kind.substr(1),s,f)
	match kind:
		"shore":
			var line:Array=s.get("edge",[])
			if line.size()<2:return Vector2.INF
			var i:=0
			for k in line.size():if line[k].distance_squared_to(p.here)<line[i].distance_squared_to(p.here):i=k
			if not f.memory.has("way"):f.memory.way=1 if randf()<float(line.size()-i)/line.size() else -1
			var walked:=0.
			var k:=i
			while walked<randf_range(6.,13.) and k+f.memory.way>=0 and k+f.memory.way<line.size():
				walked+=line[k].distance_to(line[k+f.memory.way])
				k+=f.memory.way
			if k==i:
				# As far as it goes. Turn round.
				f.memory.way=-f.memory.way
				k=clampi(i+f.memory.way*3,0,line.size()-1)
			return line[k]
		"floor":
			var free:Array=s.get("floor",[]).filter(func(at):return g.spacing.vacant(g,at,[p]) and g.world.routes.nearest(at,.3)!=g.world.routes.INVALID)
			if free.is_empty():return next_stop(p,"music",f)
			var at:Vector2=free.pick_random()
			f.memory.look=s.at
			return at
		"spot":
			var spot:Dictionary=of(p).get("spot",{})
			return Vector2(spot.tr.origin.x,spot.tr.origin.z) if spot else Vector2.INF
		"flowers":
			# Something in bloom if there is anything, and otherwise whatever is nice to look at.
			var near:Array=blooms().filter(func(n):return s.is_empty() or inside(s,n[0])>0)
			if near.is_empty():near=g.romance.setting.nice.map(func(n):return [n[0],1.05]).filter(func(n):return s.is_empty() or inside(s,n[0])>0)
			near.shuffle()
			# Not all the way across the garden for the next one.
			near=near.slice(0,16)
			near=near.map(func(n):return [n[0],n[1],n[0].distance_to(p.here)+randf()*7.])
			near.sort_custom(func(a,b):return a[2]<b[2])
			for n in near.slice(0,8):
				if n[0].distance_to(p.here)<n[1]+.55 and near.size()>2:continue
				var at:Vector2=n[0]+(p.here-n[0]).normalized()*n[1]
				if g.world.routes.nearest(at,.5)!=g.world.routes.INVALID and g.spacing.vacant(g,at,[p]):
					f.memory.look=n[0]
					return at
			return Vector2.INF
		"music":
			var players:Array=g.active_objects.filter(func(o):return (o.f.model in ["jukebox","dj_console"] or g.strings.playing(o)) and (s.is_empty() or inside(s,o.at)>0))
			if players.is_empty():return somewhere(p,s,p.here) if s else Vector2.INF
			var o=players.pick_random()
			for i in 12:
				var at:Vector2=o.at+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.8,4.6)
				if g.world.routes.nearest(at,.3)!=g.world.routes.INVALID and g.spacing.vacant(g,at,[p]) and not g.world.routes.walled(at,o.at):
					f.memory.look=o.at
					return at
			return Vector2.INF
		"people":
			var q=mate(p)
			if q==null:return Vector2.INF
			f.memory.look=q.here
			return q.here+(p.here-q.here).normalized()*1.2
	return somewhere(p,s,p.here) if s else Vector2.INF

# Up to one of the things that belong to some activity, to have a look at it. What is out on the
# water or up on a shelf is looked at from as near as anybody can get.
func beside(p,id:String,s:Dictionary,f)->Vector2:
	var list:=sights_near(id,s)
	list.shuffle()
	list=list.slice(0,10).map(func(o):return [o.at.distance_to(p.here)+randf()*9.+(14. if o.f.id==f.memory.get("seen","") else 0.),o])
	list.sort_custom(func(a,b):return a[0]<b[0])
	for x in list.slice(0,5):
		var o=x[1]
		var far:float=maxf(o.f.get("width",.6),o.f.get("depth",.6))*.5+.7
		for i in 6:
			var way:Vector2=(p.here-o.at).normalized().rotated(randf_range(-.5,.5)*(1.+i*.7))
			var spot:Vector2i=g.world.routes.nearest(o.at+way*far,3.2)
			if spot==g.world.routes.INVALID:continue
			var at:Vector2=(Vector2(spot)+Vector2(.5,.5))/g.world.routes.N
			if not g.available_ground(at) or not g.spacing.vacant(g,at,[p]) or g.world.routes.walled(at,o.at):continue
			f.memory.look=o.at
			f.memory.seen=o.f.id
			return at
	return Vector2.INF
var sights:={}
func sights_near(id:String,s:Dictionary)->Array:
	if not sights.has(id):sights[id]=g.world.objects.values().filter(func(o):return Lib.objects.get(o.f.get("model",""),{}).has(id))
	return sights[id].filter(func(o):return is_instance_valid(o.node) and (s.is_empty() or inside(s,o.at)>0 or not s.key and o.at.distance_to(s.at)<s.radius+9.))

# Everything in flower on this floor, and how close to stand.
const BLOOM=["flower","flowers","rose","butterfly","wisteria"]
var flowers:=[]
func blooms()->Array:
	if flowers.is_empty():
		for o in g.world.objects.values():
			if Cat.entries.get(o.f.get("model",""),{}).get("tags",[]).any(func(t):return t in BLOOM) and g.behaviour.exposed(o.at):flowers.append([o.at,clampf(maxf(o.f.get("width",.6),o.f.get("depth",.6))*.5+.45,.7,1.7)])
		if flowers.is_empty():flowers.append([Vector2.INF,1.])
	return flowers

# Turn to whatever this step is about.
func face(p,what:String,f):
	var to:=Vector2.INF
	match what:
		"look":to=f.memory.get("look",Vector2.INF)
		"sea":
			var line:Array=of(p).get("party",{}).get("site",{}).get("lanes",[])
			if line:
				var lane=line.reduce(func(a,b):return a if a.deck.distance_squared_to(p.here)<=b.deck.distance_squared_to(p.here) else b)
				to=p.here+(lane.end-lane.deck)
		"mate":
			var q=mate(p,12.)
			if q:to=q.here
	if to!=Vector2.INF and to.distance_to(p.here)>.2:p.rotation.y=atan2(to.x-p.here.x,to.y-p.here.y)

# Somebody they came with who could join in.
func mate(p,reach:=26.):
	var best=null
	for q in of(p).get("party",{}).get("people",[]):
		if q==p or not is_instance_valid(q) or of(q).get("stage","")!="on" or not g.available_for_activity(q) or q.mind.has("flow") or q.mind.visit or q.held or q.here.distance_to(p.here)>reach:continue
		if best==null or q.here.distance_to(p.here)<best.here.distance_to(p.here):best=q
	return best

# Nobody is free this moment, so give one of them a shout and wait for them to finish.
func beckon(p,ask:=true):
	var best=null
	for q in of(p).get("party",{}).get("people",[]):
		if q==p or not is_instance_valid(q) or of(q).get("stage","")!="on" or q.asleep or q.swim.phase or q.mind.visit or q.mind.needs or q.here.distance_to(p.here)>26. or of(q).has("shelter"):continue
		if of(q).has("call") and of(q).call.who!=p:continue
		if best==null or q.here.distance_to(p.here)<best.here.distance_to(p.here):best=q
	if best!=null and ask:
		of(best).call={"who":p,"until":g.behaviour.elapsed+34.}
		# Only lying about. That can wait.
		var s=best.job
		if s and s.automatic and s.actors.size()==1 and not s.leaving and s.phase!="approach" and not s.ticket and not s.purchase and not s.appointment and (s.doc.asset==SPOT and s.key not in ["lay","pack"] or restful(g.feelings.activity_of(s.doc.asset))):s.cancel()
	return best

# Somebody wants them for something. Over they go. False once it has come to nothing.
func called(p,s:Dictionary)->bool:
	if not s.has("call"):return false
	var who=s.call.who
	if not is_instance_valid(who) or g.behaviour.elapsed>s.call.until or not at_it(who) or not who.mind.has("flow") or who.mind.flow.goal!="Beckon":
		s.erase("call")
		return false
	p.mind.why="Coming, "+who.identity.name.get_slice(" ",0)
	if p.here.distance_to(who.here)>5.:p.go(who.here+(p.here-who.here).normalized()*1.8,1.)
	s.pause=g.behaviour.elapsed+.8
	return true

# A freestanding scene for one or two people: "activity first,second,third".
func scene(p,arg:String,cast:Array,tr=null)->bool:
	var id:=arg.get_slice(" ",0)
	var doc:Dictionary=g.clip(p.styles,"object",id)
	if doc.is_empty() or doc.roles.size()!=cast.size() or cast.any(func(q):return not g.available_for_activity(q)):return false
	var want:=arg.get_slice(" ",1) if arg.contains(" ") else "|".join(doc.actions.keys().filter(func(k):return doc.actions[k].from==doc.start))
	var steps:Array=Pathways.unfold(doc,"Default",want,"",{},true)
	if steps.is_empty():return false
	if tr==null:tr=pool_edge(p) if doc.get("edge","")=="pool" else stand_at(p,doc,cast)
	if tr==null:return false
	var s=Session.new()
	g.add_child(s)
	s.transform=tr
	s.automatic=true
	s.scripted=true
	var node={"node":s,"f":{"variant":"Default","state":"Default","name":doc.get("title",id.capitalize())}}
	var goal:Vector3=Session.anchor(node,doc,"here",doc.roles[0]).origin
	var path:PackedVector2Array=g.world.routes.route(p.here,Vector2(goal.x,goal.z),.6,0.)
	if path.is_empty() and p.here.distance_to(Vector2(goal.x,goal.z))>.7 or not s.setup(g,node,doc,"here",cast,path if path else PackedVector2Array([p.here])):
		if is_instance_valid(s) and not s.is_queued_for_deletion():s.queue_free()
		return false
	s.sequence=steps
	s.lasting=Pathways.spans(doc,"Default",steps)
	g.sessions.append(s)
	g.changed()
	return true

# Beside the water with nobody else there, facing in.
func pool_edge(p):
	var list:=lanes_for(p,"pool")
	list.sort_custom(func(a,b):return a.deck.distance_squared_to(p.here)<b.deck.distance_squared_to(p.here))
	for lane in list:
		if lane.has("gear") or not g.spacing.vacant(g,lane.deck,[p],.3) or g.sessions.any(func(s):return s.doc.get("edge","")=="pool" and flat(s.position).distance_to(lane.deck)<.8):continue
		if g.people.any(func(q):return q!=p and q.swim.phase and q.here.distance_to(lane.deck)<1.6) or randf()<.3:continue
		var way:Vector2=(lane.end-lane.deck).normalized()
		return Transform3D(Basis(Vector3.UP,atan2(way.x,way.y)),g.world.ground(lane.deck)+Vector3(way.x,0,way.y)*.06)
	return null

# Level ground big enough for it, close by.
func stand_at(p,doc:Dictionary,cast:Array):
	var space:Dictionary=doc.get("personal_space",{})
	var long:float=space.get("length",.3)
	var wide:float=space.get("across",.35)
	var from:Vector2=p.here
	if cast.size()>1:from=(p.here+cast[1].here)*.5
	var base:float=atan2(cast[1].here.x-p.here.x,cast[1].here.y-p.here.y) if cast.size()>1 and cast[1].here!=p.here else p.rotation.y
	var site:Dictionary=of(p).get("party",{}).get("site",{})
	for i in 22:
		var at:Vector2=from+Vector2.RIGHT.rotated(randf()*TAU)*(i*.22)
		if site and inside(site,at)<1:continue
		for turn in [0.,PI/2,-PI/2,PI]:
			var tr:=Transform3D(Basis(Vector3.UP,base+turn),g.world.ground(at))
			if clear(tr,cast,long,wide,.05):return tr
	return null

func clear(tr:Transform3D,cast:Array,long:float,wide:float,slope:float)->bool:
	for x in [-wide,0.,wide]:
		for i in ceili(long/.5)+1:
			var v:Vector3=tr*Vector3(x,0,minf(long,i*.5))
			var q:=Vector2(v.x,v.z)
			if not g.spacing.walkable(g.world.routes,q) or not g.available_ground(q) or absf(g.world.ground(q).y-tr.origin.y)>slope+.02*i or not g.spacing.vacant(g,q,cast,.18):return false
	return true

# --- A towel of their own ---------------------------------------------------

func spots()->Array:
	var out:=[]
	for party in parties:
		for q in party.people:
			var s:Dictionary=of(q).get("spot",{})
			if s:out.append([q,s])
	return out

# Is somebody's towel here? It keeps the place while they are in the water.
func claimed(at:Vector2,but:Array,r:float)->bool:
	for x in spots():
		if x[0] in but:continue
		var a:=flat(x[1].tr.origin)
		var b:=flat(x[1].tr*Vector3(0,0,2.25))
		if Geometry2D.get_closest_point_to_segment(at,a,b).distance_to(at)<r+.34:return true
	return false
static func flat(v:Vector3)->Vector2:return Vector2(v.x,v.z)

# Beside the others if there is room, and otherwise somewhere nice with its feet to the water.
func pitch(p)->Variant:
	var party:Dictionary=of(p).party
	var site:Dictionary=party.site
	for q in party.people:
		var s:Dictionary=of(q).get("spot",{})
		if q==p or s.is_empty():continue
		for x in [1.02,-1.02,2.04,-2.04,3.06,-3.06]:
			var tr:Transform3D=s.tr.translated_local(Vector3(x,0,0))
			tr.origin=g.world.ground(flat(tr.origin))
			if clear(tr,[p],2.3,.4,.02):return tr
	var near:Array=site.edge.duplicate()
	near.shuffle()
	for i in 46:
		var at:=somewhere(p,site,p.here,4.) if near.is_empty() or i%3==0 else near[i%near.size()]+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(2.6,8.5) as Vector2
		if inside(site,at)<1 or not g.behaviour.exposed(at):continue
		var look:Vector2=g.romance.setting.outlook(at)
		if not look:look=Vector2.RIGHT.rotated(randf()*TAU)
		for turn in [0.,.35,-.35,.8,-.8]:
			var way:=look.rotated(turn)
			var tr:=Transform3D(Basis(Vector3.UP,atan2(way.x,way.y)),g.world.ground(at))
			if clear(tr,[p],2.3,.4,.02):return tr
	return null

# Do these things on the towel. It gets put down first if it is not already.
func at_spot(p,arg:String)->bool:
	if not has(p):return false
	var s:Dictionary=p.mind.pastime
	if arg=="pack" and not s.spot.get("down",false):return false
	if s.spot.is_empty():
		var tr=pitch(p)
		if tr==null:return false
		s.spot={"tr":tr,"towel":TOWELS[absi(hash(p.identity.name))%TOWELS.size()],"down":false,"node":null}
	var steps:=arg
	if not s.spot.down:steps="lay,"+arg
	var doc:Dictionary=g.clip(p.styles,"object",SPOT)
	if doc.is_empty():return false
	if not scene(p,SPOT+" "+steps,[p],s.spot.tr):
		if not s.spot.down:s.spot={}
		return false
	p.job.set_meta("spot",s.spot)
	dye(p.job,s.spot.towel)
	return true

# The clip shows a towel while it is being handled. Give it their own.
func dye(s,variant:String):
	s.doc=s.doc.duplicate(true)
	for a in s.doc.actions.values():
		for list in a.get("props",{}).values():
			for prop in list:if prop.asset=="towel":prop.variant=variant
	s.ensemble.doc=s.doc

func lay_down(spot:Dictionary):
	if spot.node:return
	var n:=MeshInstance3D.new()
	n.mesh=Cat.mesh("towel|%s|Default"%spot.towel)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world.add_child(n)
	n.transform=spot.tr*Transform3D(Basis(),Vector3(0,.012,1.32))
	spot.node=n
	spot.down=true
	count.towels+=1

func take_up(spot:Dictionary):
	if spot.get("node") and is_instance_valid(spot.node):spot.node.queue_free()
	spot.node=null
	spot.down=false

# On their way without it. Somebody will have to pick that up.
func clear_spot(p,s:Dictionary,rushed:bool):
	var spot:Dictionary=s.spot
	if spot.is_empty():return
	s.spot={}
	if not spot.down:return
	take_up(spot)
	if not rushed:return
	if randf()*100.>p.mind.get("traits",{}).get("tidiness",50)*.8+10.:
		count.forgotten+=1
		g.behaviour.log_event(p,"Left their towel behind")
		g.mess.add("Towel",spot.tr*Vector3(0,.012,1.32),0.,{"asset":"towel","variant":spot.towel},spot.tr.basis.get_euler().y)

# --- Things they make -------------------------------------------------------

# Puts something new on the ground close by, for the chain to use next.
func put(p,arg:String)->Dictionary:
	var asset:=arg.get_slice(" ",0)
	var kit:Dictionary=g.World.Cat.entries.get(asset,{})
	if kit.is_empty() or not has(p):return {}
	var site:Dictionary=p.mind.pastime.party.site
	# Carry on with one that somebody gave up on.
	for x in made:
		if x.asset==asset and g.world.objects.has(x.id) and g.minutes-x.touched>12. and x.at.distance_to(p.here)<14. and not g.sessions.any(func(s):return s.obj.get("f",{}).get("id","")==x.id) and randf()<.5:
			var old=g.world.objects[x.id]
			if old.f.state!=kit.variants[old.f.variant].keys()[-1]:
				x.touched=g.minutes
				return old
	if made.filter(func(x):return x.asset==asset).size()>=8:return {}
	var floor_only:String=kit.get("only_on","")
	var line:Array=site.edge
	for i in 60:
		var at:Vector2=line.pick_random()+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.6,5.5) if line and i%3 else p.here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.2,7.)
		if inside(site,at)<1 or not g.available_ground(at) or g.world.routes.nearest(at,.2)==g.world.routes.INVALID:continue
		if floor_only and not ground_is(at,floor_only):continue
		if absf(g.world.ground(at+Vector2(.5,0)).y-g.world.ground(at-Vector2(.5,0)).y)>.12:continue
		if [Vector2.ZERO,Vector2(.7,0),Vector2(-.7,0),Vector2(0,.7),Vector2(0,-.7)].any(func(q):return not g.spacing.vacant(g,at+q,[p]) or claimed(at+q,[],.3)):continue
		var variant:String=arg.get_slice(" ",1) if arg.contains(" ") else kit.variants.keys().pick_random()
		var o:Dictionary=g.world.drop({"asset":asset,"variant":variant,"state":kit.variants[variant].keys()[0]},g.world.ground(at))
		var way:Vector2=p.here-at
		o.f.rotation=rad_to_deg(atan2(way.x,way.y))
		o.node.rotation.y=deg_to_rad(o.f.rotation)
		g.active_objects.append(o)
		g.behaviour.outside[o.f.id]=true
		made.append({"id":o.f.id,"asset":asset,"at":o.at,"born":g.minutes,"touched":g.minutes})
		return o
	return {}

func ground_is(at:Vector2,kind:String)->bool:
	var tile:String=g.world.plan.get("floor_tiles",{}).get(Plan.cell_key(Vector2i(at.floor())),"")
	if tile:return tile.begins_with(kind)
	return g.world.plan.get("world",{}).get("ground","").to_lower() in ["sand","beach","golden sand"] or g.world.terrain.has_method("sandy") and g.world.terrain.sandy(at)

# Sandcastles do not last. Nor does anything else left out all night.
func weather_away():
	for x in made.duplicate():
		if not g.world.objects.has(x.id):
			made.erase(x)
			continue
		var o=g.world.objects[x.id]
		var age:float=g.minutes-x.touched
		if age>420. or g.weather>=2 and age>12.:
			if g.sessions.any(func(s):return s.obj.get("f",{}).get("id","")==x.id):continue
			made.erase(x)
			g.active_objects.erase(o)
			g.world.remove_prop(o)

# --- Still having fun? ------------------------------------------------------

# How much somebody wants to stay, around 0 when they are in two minds.
func keen(p,party:Dictionary)->float:
	var m:Dictionary=p.mind
	var t:Dictionary=m.get("traits",{})
	var d:Dictionary=party.def
	var v:float=(m.get("enjoying",.5)-.5)*2.6+(m.mood-58.)*.012
	var r:Dictionary=g.register.of(p)
	if d.place.any(func(id):return id in r.get("loves",[])):v+=.45
	if party.people.size()>1:v+=.3
	# Stubborn people see it through.
	v+=(t.get("patience",50)-50)*.008
	v-=maxf(0.,g.feelings.weary(m)-.15)*1.7
	var spent:float=g.minutes-party.arrived
	if spent<party.want:v+=.85*(1.-spent/party.want)
	else:v-=minf(3.,(spent-party.want)/maxf(20.,party.want)*1.5)
	if g.weather and party.site.open_air:
		var out:bool=g.behaviour.exposed(p.here)
		var wet:float=SOAK[g.weather]*(1.+.4*party.wet)*(1. if out else .5)
		# Water is water, if you are dressed for it.
		if m.get("changed",{}).get("tag","")=="swimming" and g.weather<4:wet*=.7
		v-=wet
	return v

static func odds(v:float)->float:return 1./(1.+exp(1.15+2.6*v))

func ask(party:Dictionary):
	var here:Array=party.people.filter(func(p):return of(p).get("stage","")=="on")
	party.next=g.minutes+randf_range(CHECK[0],CHECK[1])
	if here.is_empty():return
	party.checks+=1
	count.checks+=1
	party.wet=party.wet+1 if g.weather and party.site.open_air else 0
	var views:={}
	var sum:=0.
	for p in here:
		views[p]=keen(p,party)
		sum+=views[p]
	var mood:float=sum/here.size()
	if randf()>odds(mood):
		count.stayed+=1
		# Somebody may still have had enough on their own.
		for p in here:
			if here.size()>1 and views[p]<mood-1.1 and randf()<odds(views[p]):
				leaving(party,"enough",[p])
				return
		if g.weather and g.weather<4 and party.site.open_air:shelter(party,here)
		elif party.wet>0 or party.checks%3==0:say(party,"stay rain" if g.weather and party.site.open_air else "stay")
		return
	var why:="rain" if g.weather and party.site.open_air else "enough"
	# Anybody who is having the time of their life lets the others go.
	var staying:=here.filter(func(p):return views[p]>mood+1.2 and not sweet(p,here))
	leaving(party,why,here.filter(func(p):return p not in staying))

func sweet(p,among:Array)->bool:
	var w:Dictionary=g.romance.pair_of(p)
	return not w.is_empty() and w.sweet and (w.a in among and w.b in among)

# Under a tree or a roof until it passes, if there is one.
func shelter(party:Dictionary,here:Array):
	var roofs:=[]
	for i in 40:
		var at:Vector2=party.site.at+Vector2.RIGHT.rotated(randf()*TAU)*randf()*(party.site.radius+8.)
		if g.world.daylight.sheltered(g.world.ground(at)) and g.world.routes.nearest(at,.3)!=g.world.routes.INVALID and g.behaviour.levels(at).x==0:roofs.append(at)
	for p in here:
		if roofs.is_empty() or of(p).has("shelter") or p.swim.phase or randf()<.35:continue
		roofs.sort_custom(func(a,b):return a.distance_squared_to(p.here)<b.distance_squared_to(p.here))
		of(p).shelter=roofs[0]
	if roofs:say(party,"shelter")

# Finish what they are doing, pack up and go.
func leaving(party:Dictionary,why:String,who:Array):
	if who.size()<party.people.size():
		var rest:=party.duplicate()
		rest.people=who
		rest.who=who[0]
		party.people=party.people.filter(func(p):return p not in who)
		if party.who in who:party.who=party.people[0]
		parties.append(rest)
		for p in who:of(p).party=rest
		party=rest
	say(party,"go "+why)
	for p in who:
		var s:=of(p)
		if s.is_empty():continue
		s.stage="pack" if s.stage=="on" else s.stage
		s.why=why
		s.erase("shelter")
		s.erase("copy")
		s.pause=0.
		if why in ["rain","storm","plan"]:
			# No time to fold anything.
			clear_spot(p,s,true)
			for id in Files.possible(party.def,"Leave",g.behaviour.paths.library):s.done[id]=1
			if p.mind.has("flow") and p.mind.flow.doc.get("need","")=="pastime":p.mind.erase("flow")
			if p.swim.phase=="play":p.swim.leave(p)
		if p.job and p.job.automatic and p.job.leader==p and not p.job.leaving and not p.job.ticket and not p.job.purchase:p.job.cancel()
		if s.stage!="pack":release(p,why)

# That is that. Back into their own clothes, somewhere suitable, and a bit of a wander.
# Something to have in a hand the whole time, if there is one free.
func bring(p,s:Dictionary,d:Dictionary):
	if not d.get("brings") or p.held:return
	# A third part says whose hands it is for, and an empty one is nothing at all.
	var some:Array=d.brings.filter(func(b):return b.get_slice_count("|")<3 or b.get_slice("|",2)==p.identity.model)
	var what:PackedStringArray=some.pick_random().split("|") if some else PackedStringArray([""])
	if not what[0]:return
	s.brought=Attach.create([what[0],what[0],what[1],g.Props.assets[what[0]].variants[what[1]].keys()[0]])
	p.bag.append(s.brought)
	p.equip(s.brought)

func release(p,why:String):
	var s:=of(p)
	if s.is_empty():return
	var party:Dictionary=s.party
	var d:Dictionary=party.def
	clear_spot(p,s,why in ["rain","storm","plan","called"])
	if s.has("brought") and is_same(p.held,s.brought):p.remove_held()
	p.mind.erase("pastime")
	party.people.erase(p)
	if party.people.is_empty():parties.erase(party)
	elif party.who==p:party.who=party.people[0]
	if p.mind.has("flow") and p.mind.flow.doc.get("need","")=="pastime":p.mind.erase("flow")
	var spent:float=g.minutes-s.arrived if s.arrived>=0. else 0.
	count.left[why]=count.left.get(why,0)+1
	count.minutes[d.id]=count.minutes.get(d.id,[])+[roundi(spent)]
	p.mind.potter=g.minutes+randf_range(45.,150.)*(1.35-p.mind.get("traits",{}).get("energy",50)*.006)
	if spent>10.:
		var good:bool=p.mind.get("enjoying",.5)>.52
		g.behaviour.log_event(p,"Had enough of "+d.name.to_lower() if not good else "Enjoyed the "+d.name.to_lower())
		var words:String=phrase("memory good" if good else "memory wet" if why=="rain" else "memory flat",p,d)
		if words:g.feelings.moment(p,"positive" if good else "no effect" if why!="rain" else "negative",words,d.place[0] if d.place else "",{"topic":"activity"} if good and d.place else {})
	var r:Dictionary=g.register.of(p)
	for e in g.planner.diary(r) if not r.is_empty() else []:
		if e.get("pastime",false) and e.id==d.id and e.state=="doing":
			e.state="done" if spent>12. else "missed"
			var mood:String="positive" if p.mind.get("enjoying",.5)>.55 else "no effect"
			if e.state=="done":e.note=g.planner.line("done/"+mood,r)
			g.planner.count["done" if e.state=="done" else "missed"]+=1
			g.planner.touch(r)
	var quick:bool=why in ["called","gone",""]
	if p.mind.has("changed"):
		if quick:changing.home(p)
		elif not d.keep_on:changing.begin(p,p.mind.changed.home,"",p.here)

# Told to, from the panel. They go whatever the hour and whatever they make of it.
func send(p,id:String)->bool:
	if not is_instance_valid(p) or p==g.player or not p.mind or not sites.has(id) or p.mind.has("shift") or p.asleep:return false
	if has(p):release(p,"called")
	changing.drop(p)
	if p.job:p.job.cancel()
	var r:Dictionary=g.register.of(p)
	var pick:=choose(p,r,g.minutes,600.,id)
	if pick.is_empty():return false
	return not begin(p,pick[0],pick[1],[],0.).is_empty()

# Something else has hold of them: bed, a trip, work, or whoever is playing.
func stop(p,why:="called"):
	if not is_instance_valid(p) or not p.mind:return
	if has(p):release(p,why)
	changing.home(p)

func finish(party:Dictionary,why:String):
	for p in party.people.duplicate():
		if is_instance_valid(p) and p.mind:
			if has(p):release(p,why)
			changing.home(p)
	parties.erase(party)

# --- What they say about it -------------------------------------------------

func phrase(kind:String,p,d:Dictionary)->String:
	for list in [kind+"/"+d.id,kind]:
		if not voice.has(list) or list==kind and randf()<0.:continue
		var pick:Dictionary=voice.pick(list,g.register.of(p))
		if pick:return pick.text.replace("{pastime}",d.name.to_lower())
	return ""

func say(party:Dictionary,kind:String):
	var here:Array=party.people.filter(func(p):return is_instance_valid(p) and p.visible and not p.chat)
	if here.is_empty() or here.size()==1 and randf()<.55:return
	var p=party.who if party.who in here else here[0]
	var words:=phrase(kind,p,party.def)
	if words:g.speech.say(p,words,clampf(words.length()*.07,2.2,4.6))
	party.said=words

# For the cards: what it is and roughly how much longer.
func describe(p)->String:
	var s:=of(p)
	if s.is_empty():return ""
	var party:Dictionary=s.party
	if changing.has(p):return party.def.name+"  ·  getting changed"
	if s.stage in ["set","walk"]:return party.def.name+"  ·  on the way"
	if s.stage=="pack":return party.def.name+"  ·  heading off"
	var left:float=party.want-(g.minutes-party.arrived)
	return party.def.name+("  ·  until about "+Lib.clock(snappedf(party.arrived+party.want,15.)) if left>8. else "  ·  no hurry to leave")

# What the feelings page should call it when no fixture is involved.
func doing(p)->String:
	if not at_it(p):return ""
	if p.mind.has("flow"):
		var id:String=p.mind.flow.doc.get("counts","")
		if id:return id
	return ""

# --- Every moment -----------------------------------------------------------

func tick(dt:float):
	changing.tick()
	for x in spots():
		var spot:Dictionary=x[1]
		var s=x[0].job
		var handling:bool=s!=null and s.has_meta("spot") and s.phase=="actions" and s.key in ["lay","pack"]
		if s!=null and s.has_meta("spot") and not spot.down and s.phase!="approach" and s.key not in ["standing","lay"]:lay_down(spot)
		if spot.node and is_instance_valid(spot.node):
			spot.node.visible=not handling
			if handling and s.key=="pack" and s.frame>s.beat.frames-3:
				take_up(spot)
				of(x[0]).spot={}
	wait-=dt
	if wait>0.:return
	wait=.5
	if made:weather_away()
	# A change for the worse makes everybody look up.
	if g.weather>sky:
		for party in parties:
			if party.site.open_air and party.next<INF:party.next=minf(party.next,g.minutes+(randf_range(.4,2.) if g.weather>=4 else randf_range(3.,8.)))
	sky=g.weather
	for party in parties.duplicate():
		for p in party.people.duplicate():
			if not is_instance_valid(p) or not p.mind:
				party.people.erase(p)
				continue
			var s:=of(p)
			if s.is_empty() or not is_same(s.party,party):
				party.people.erase(p)
				continue
			if p.floor_id!=g.map_id or p.asleep or p.mind.has("shift") or p.mind.has("bedtime") or p==g.player or p.orders!="Explore" and not changing.hidden(p) or g.events.has(p) or g.trips.has(p) or p.mind.has("wanted"):
				release(p,"called")
				continue
			var r:Dictionary=g.register.of(p)
			if s.stage=="on" and not r.is_empty():
				# Something they said they would be at.
				var lead:=15.+minf(15.,minutes_to(p.here,Vector2(g.spawn_point.x,g.spawn_point.z))*.5)
				if g.planner.diary(r).any(func(e):return e.state=="" and e.ink and e.why!="meal" and not e.get("pastime",false) and e.at>g.minutes and e.at<g.minutes+lead) or r.kind=="guest" and g.register.party(r).get("leaves",INF)<g.minutes+35.:
					leaving(party,"plan",[p])
					break
			if s.stage in ["set","walk"] and g.minutes-s.from>95.:release(p,"lost")
		if party.people.is_empty():parties.erase(party)
		elif g.minutes>=party.next:ask(party)
