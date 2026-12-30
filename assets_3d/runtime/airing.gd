extends RefCounted
## Letting some air in. On a fair day somebody opens a window here and there, and they are shut
## again in the evening, or by whoever is nearest when it starts to rain. No window is anybody's
## job. A person with a moment to spare and a window near by sees to it.
const ROOM:=.55          # stands this far from it
const NEAR:=7.           # and will go this far to do it
const SOME:=.45          # the share of windows that are ever opened
const FROM:=480.         # minutes past midnight
const TO:=1230.
var g
var fresh:={}            # id -> which side the room is on, for the windows here
var opener:={}           # the ones that get opened
var claimed:={}          # id -> who is on their way
var count:={"opened":0,"shut":0}

func enter():
	fresh.clear()
	opener.clear()
	claimed.clear()
	for p in g.people:if p.mind:p.mind.erase("airing")
	for d in g.world.openings:
		if not d.has("panes"):continue
		var inside:=side(d)
		if not inside:continue
		fresh[d.id]=inside
		if float(absi(hash(d.id))%1000)/1000.<SOME:opener[d.id]=true
		# However the day has gone so far.
		if not g.world.changes.doors.has(d.id) and opener.has(d.id) and fair() and not d.open:
			g.world.toggle(d,true)
			g.world.pose_door(d,1.)

# 1 if the room is on the +Z side, -1 if it is behind, 0 if there is a room on both sides or on neither.
func side(d)->int:
	var a:bool=g.world.daylight.sheltered(d.frame.to_global(Vector3(0,0,.6)))
	var b:bool=g.world.daylight.sheltered(d.frame.to_global(Vector3(0,0,-.6)))
	return 0 if a==b else 1 if a else -1

func fair()->bool:
	var t:=fposmod(g.minutes,1440.)
	return g.weather==0 and t>=FROM and t<TO

# Should it be the other way? Rain comes in at any window, whoever opened it.
func wrong(d)->bool:
	if not fresh.has(d.id):return false
	return not d.open and opener.has(d.id) if fair() else d.open

func stand(d)->Vector2:
	var at:Vector3=d.frame.to_global(Vector3(0,0,ROOM*fresh[d.id]))
	return Vector2(at.x,at.z)

# When they have a moment. True if that kept them busy.
func step(p)->bool:
	if p.mind.has("airing"):return seeing_to(p,p.mind.airing)
	if fresh.is_empty() or p.held or p.work_gear or randf()>.25:return false
	for d in g.world.openings:
		if not d.has("panes") or not wrong(d) or is_instance_valid(claimed.get(d.id)):continue
		var at:=stand(d)
		if p.here.distance_to(at)>NEAR or g.world.routes.walled(p.here,at) or not g.available_ground(at) or g.behaviour.facilities.clearance(at)>=2:continue
		if p.here.distance_to(at)>.4 and not p.go(at,.4,true):continue
		claimed[d.id]=p
		p.mind.airing={"d":d,"at":at,"until":g.behaviour.elapsed+25.,"done":false}
		p.mind.why="Letting some air in" if not d.open else "Shutting the window"
		p.cooldown=.2
		return true
	return false

# Called away from it.
func drop(p):
	if not p.mind.has("airing"):return
	claimed.erase(p.mind.airing.d.id)
	p.mind.erase("airing")

func seeing_to(p,w:Dictionary)->bool:
	var d:Dictionary=w.d
	p.cooldown=.2
	if w.done or g.behaviour.elapsed>w.until or not wrong(d) or p.here.distance_to(w.at)>.75:
		claimed.erase(d.id)
		p.mind.erase("airing")
		return false
	w.done=true
	var to:Vector3=d.frame.global_position
	p.rotation.y=atan2(to.x-p.here.x,to.z-p.here.y)
	var clip:Dictionary=g.clip(p.styles,"prop","open_window" if not d.open else "shut_window")
	if clip:
		p.halt()
		p.action=clip
		p.clock=0.
	count["shut" if d.open else "opened"]+=1
	g.behaviour.log_event(p,"Opened a window" if not d.open else "Shut a window")
	d.wait=.55
	g.world.toggle(d,not d.open)
	return true
