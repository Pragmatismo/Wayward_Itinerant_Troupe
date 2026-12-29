extends RefCounted
## The hotel's own timetable. Opening hours come first. Shifts, the brochure, what
## guests can use and what is on all read from here. Edits last until the game closes.
const Lib=preload("res://brochure/activity_library.gd")
const DAY=1440
const SKIES=["Sunny","Light rain","Steady rain","Heavy rain","Storm","Heavy storm","Cloudy","Sunny, soft breeze"]
var g
var rows:={}
var order:=[]
var events:=[]
var teams:={}
var setup_time:=30
var forecast_on:=true
var skies:={}
var seed_number:=randi()
var sky_key:=""
var wait:=0.
var shut:={}
var revision:=0
signal changed

func setup(game):
	g=game
	Lib.read(g.base)
	var data={}
	var file:String=g.project.path_join(g.config.get("schedule","schedule.json"))
	if FileAccess.file_exists(file):data=JSON.parse_string(FileAccess.get_file_as_string(file))
	if not data is Dictionary:data={}
	Lib.hours=data.get("places",{}).duplicate(true)
	Lib.live=true
	teams=data.get("teams",{})
	setup_time=int(data.get("setup",30))
	forecast_on=data.get("weather",{}).get("forecast",false)
	for e in data.get("events",[]):
		events.append({"name":e.get("name",""),"activity":e.get("activity",""),"starts":Lib.minutes(e.starts),"ends":Lib.minutes(e.ends),"days":e.get("days",[0,1,2,3,4,5,6]).map(func(d):return int(d))}.merged({"event":e.event,"place":e.get("place",""),"leader":e.get("leader","")} if e.has("event") else {}))
	for name in Lib.hours:row(name)
	g.bookings.setup(g,data.get("guests",{}))

func touch():
	revision+=1
	shut.clear()
	for name in rows:
		var r:Dictionary=rows[name]
		Lib.hours[name]={"opens":r.opens,"closes":r.closes,"always":r.always}
	changed.emit()

# --- Places -----------------------------------------------------------------

# A place on the timetable. Made the first time something mentions it.
func row(name:String)->Dictionary:
	if rows.has(name):return rows[name]
	var set_by:Dictionary=Lib.hours.get(name,{})
	var usual:Dictionary=Lib.tree.get("hours",{})
	rows[name]={"name":name,"icon":"clock","opens":Lib.minutes(set_by.get("opens",usual.get("opens","7:00"))),"closes":Lib.minutes(set_by.get("closes",usual.get("closes","23:00"))),
		"always":set_by.get("always",false),"staff":set_by.get("staff","all"),"activities":[]}
	if rows[name].staff is float:rows[name].staff=int(rows[name].staff)
	order.append(name)
	return rows[name]

# Everything on this floor that somebody could go and do gets a line.
func floor_changed():
	var found:={}
	for o in g.active_objects:
		var parts:Dictionary=Lib.objects.get(o.f.get("model",""),{})
		for id in parts:
			if parts[id].part=="active" and Lib.is_need(id):found[id]=true
	for lane in g.lanes:found[water(lane)]=true
	for id in found:
		var fresh:=not rows.has(Lib.place_name(id))
		var r:=row(Lib.place_name(id))
		if fresh:r.always=Lib.activities[id].get("open","")=="always"
		if id not in r.activities:
			r.activities.append(id)
			if r.icon=="clock" or id==signature(Lib.place_name(id)):r.icon=Lib.activities[id].icon
	touch()

# The staffed activity gives a place its sticker, if it has one.
func signature(name:String)->String:
	for id in Lib.activities:
		if Lib.activities[id].has("staff") and Lib.is_need(id) and Lib.place_name(id)==name:return id
	return ""

static func within(at:float,from:float,to:float)->bool:
	var t:=fposmod(at,1440.)
	return t>=from and t<to or t+DAY>=from and t+DAY<to

func is_open(name:String)->bool:
	var r:=row(name)
	if r.always or within(g.minutes,r.opens,r.closes):return true
	return r.activities.any(func(id):return during(id))

# A fixture is shut when every public thing it is for is shut. Plain seats, food
# machines and toilets never are.
func usable(o)->bool:
	var id:String=o.f.id
	if g.events.aside(id) or g.shop.shut(o):return false
	# A shelf that is not in a shop does not keep shop hours.
	if o in g.shop.loose:return true
	if shut.get("until",-1.)<g.minutes or shut.get("from",INF)>g.minutes:
		shut={"from":g.minutes,"until":g.minutes+1.}
	if not shut.has(id):
		var parts:Dictionary=Lib.objects.get(o.f.get("model",""),{})
		var uses:=parts.keys().filter(func(a):return parts[a].part=="active" and Lib.activities[a].need!="work" and Lib.is_need(a))
		shut[id]=not uses.is_empty() and not uses.any(func(a):return is_open(Lib.place_name(a)))
	return not shut[id]

# People at work can use their own equipment at any hour.
func welcome(p,o)->bool:
	return p.mind.has("shift") or usable(o) or g.mischief.bold(p,o.f.id) and not g.events.aside(o.f.id)

static func water(lane)->String:return "sea_swimming" if lane.pool.get("natural",false) else "swimming"
func pool_open(lane)->bool:return is_open(Lib.place_name(water(lane)))

# --- Events -----------------------------------------------------------------

func weekday(day:int)->int:return posmod(day+5,7)
func today()->int:return floori(g.minutes/DAY)

# A one-off has a date. Anything regular has days of the week.
func on_day(e:Dictionary,day:int)->bool:return day==e.date if e.has("date") else weekday(day) in e.days
func running(e:Dictionary)->bool:
	var t:=fposmod(g.minutes,1440.)
	return on_day(e,today()) and t>=e.starts and t<e.ends or on_day(e,today()-1) and t+DAY>=e.starts and t+DAY<e.ends
func during(id:String)->bool:
	for e in events:
		if e.activity==id and running(e):return true
	return false

# --- Who works when ---------------------------------------------------------

# The place a job belongs to: its own team, or whichever activity asks for it.
func place_for(job:String)->String:
	for id in teams:
		if Lib.job_fits(job,id):
			var r:=row(teams[id].name)
			r.icon=teams[id].icon
			return r.name
	for id in Lib.activities:
		var wanted:String=Lib.activities[id].get("staff","")
		if wanted and Lib.job_fits(job,wanted):return Lib.place_name(id)
	return g.shifts.definitions.get(job,{}).get("name","Staff")

func team(name:String)->Array:
	var list:Array=g.register.records.values().filter(func(r):return r.kind=="staff" and place_for(r.job)==name)
	list.sort_custom(func(a,b):return a.id.naturalnocasecmp_to(b.id)<0)
	return list

func away(r:Dictionary,day:int)->bool:return r.has("absent") and day>=r.absent.from and day<r.absent.until

# Whole hours of the day for each person: {id: [[start, end], ...]}.
# Long days split into halves or thirds. Spare people get days off in turn, and a
# short team simply works longer.
func rota(name:String,day:int)->Dictionary:
	var r:=row(name)
	var out:={}
	var pool:=[]
	for who in team(name):
		out[who.id]=[]
		if away(who,day):continue
		if who.has("hours"):out[who.id]=[[who.hours[0],who.hours[1]]]
		else:pool.append(who)
	if pool.is_empty():return out
	var from:int=0 if r.always else r.opens
	var to:int=DAY if r.always else r.closes
	var parts:=1 if to-from<=9*60 else (2 if to-from<=18*60 else 3)
	var wanted:int=pool.size() if r.staff is String else mini(r.staff,pool.size())
	if r.staff is String:parts=1
	# Shuffled round once a week, so nobody is stuck with the late shift.
	var turn:int=day*wanted*parts+day/7
	for part in parts:
		var a:int=from if part==0 else roundi((from+(to-from)*float(part)/parts)/30.)*30
		var b:int=to if part==parts-1 else roundi((from+(to-from)*float(part+1)/parts)/30.)*30
		for i in wanted:
			var who:Dictionary=pool[posmod(turn+part*wanted+i,pool.size())]
			var spans:Array=out[who.id]
			if spans and spans[-1][1]==a:spans[-1][1]=b
			else:spans.append([a,b])
	if not r.always:
		for id in out:
			if g.register.records[id].has("hours"):continue
			for span in out[id]:
				if span[0]==from:span[0]-=setup_time
				if span[1]==to:span[1]+=setup_time
	return out

# People who come in to run something work when it is on.
func shift_of(r:Dictionary,day:int)->Array:return g.events.hours(r,day) if r.job=="run_event" else rota(place_for(r.job),day).get(r.id,[])

func due(r:Dictionary)->bool:
	var t:=fposmod(g.minutes,1440.)
	for span in shift_of(r,today()):
		if t>=span[0] and t<span[1]:return true
	for span in shift_of(r,today()-1):
		if t+DAY>=span[0] and t+DAY<span[1]:return true
	for span in shift_of(r,today()+1):
		if span[0]<0 and t-DAY>=span[0]:return true
	return false

static func span_text(spans:Array)->String:
	return " and ".join(spans.map(func(s):return "%s to %s"%[Lib.clock(s[0]),Lib.clock(s[1])]))

# When somebody is next needed, today or tomorrow.
func next_start(r:Dictionary)->float:
	for day in [today(),today()+1]:
		for span in shift_of(r,day):
			if day*DAY+span[0]>g.minutes:return day*DAY+span[0]
	return INF

func call_away(r:Dictionary,why:String,days:int):
	r.absent={"why":why,"from":today(),"until":today()+days}
	g.register.log_event(r,why)
	touch()

func call_back(r:Dictionary):
	r.erase("absent")
	touch()

# --- Weather ----------------------------------------------------------------

# [[minute, sky], ...] for one day. The same day always gives the same answer.
func forecast(day:int)->Array:
	if skies.has(day):return skies[day]
	var dice:=RandomNumberGenerator.new()
	dice.seed=hash([seed_number,day])
	var fine:=func():return [0,0,7,6][dice.randi_range(0,3)]
	var plan:=[[0,0 if day==0 else fine.call()]]
	var kind:=dice.randf()
	var noon:=dice.randi_range(13,17)*60
	if kind<.55:plan.append([noon,fine.call()])
	elif kind<.8:plan.append_array([[noon-60,6],[noon,dice.randi_range(1,2)],[noon+dice.randi_range(3,8)*15,0]])
	elif kind<.92:plan.append_array([[dice.randi_range(9,11)*60 if day else noon,1],[noon+60,2],[19*60,6]])
	else:plan.append_array([[noon,6],[noon+90,3],[noon+150,dice.randi_range(4,5)],[noon+240,1],[22*60,0]])
	skies[day]=plan
	return plan

func sky_now()->Array:
	var t:=fposmod(g.minutes,1440.)
	var current:Array=forecast(today())[0]
	for entry in forecast(today()):
		if entry[0]<=t:current=entry
	return current

# --- Running it -------------------------------------------------------------

func tick(dt:float):
	wait-=dt
	if wait>0.:return
	wait=.5
	if forecast_on:
		var now:=sky_now()
		var key:="%d/%d"%[today(),now[0]]
		if key!=sky_key:
			# Weather picked by hand stays until the forecast next changes.
			if sky_key:g.set_weather(now[1])
			sky_key=key
	for r in g.register.records.values():
		if r.kind=="staff":clock_in(r)
	for p in g.local_cast():
		if p!=g.player and p.mind and p.orders=="Explore":turn_out(p)

func clock_in(r:Dictionary):
	var gone:=away(r,today())
	if g.commute.trip_of(r):return
	if r.where=="asleep":return
	if r.where=="away":
		if g.commute.looks_after(r):return
		if not gone:g.register.return_to_work(r)
		return
	var p=g.register.actor(r)
	if not p or not p.mind.has("employment"):return
	if gone:
		if p==g.player or p.job or p.order or p.action or p.swim.phase or p.mind.has("flow") or p.mind.visit or p==g.delivery.worker:
			if p!=g.player and not p.mind.has("pending_duty") and p.mind.has("shift"):g.shifts.duty(g,p,false)
			return
		g.register.send_away(p)
		return
	var on:=due(r)
	# Time to get off the sun lounger. Work gets finished first, leisure does not.
	if on and p!=g.player and p.mind.get("pending_duty",false) and p.job and p.job.leader==p and not p.job.leaving and not p.job.ticket and not p.asleep:p.job.cancel()
	# Only the moment a shift starts or ends matters, so hand-made changes hold.
	if r.has("rota") and r.rota==on:return
	r.rota=on
	if p.mind.get("pending_duty",p.mind.has("shift"))!=on:
		p.mind.erase("pending_duty")
		g.shifts.duty(g,p,on)
		g.behaviour.log_event(p,"Started work" if on else "Finished work")

# Last orders. Finish properly, then find somewhere else to be.
func turn_out(p):
	if p.mind.has("shift") or p.asleep or g.events.has(p):return
	if p.job and p.job.leader==p and p.job.phase!="approach" and not p.job.leaving and p.job.obj.f.has("id") and not welcome(p,p.job.obj):
		if not g.events.aside(p.job.obj.f.id) and g.mischief.stays(p,p.job.obj):return
		g.behaviour.log_event(p,p.job.obj.f.name+" closed")
		p.job.cancel()
	elif p.swim.phase=="play" and p.swim.lane and not pool_open(p.swim.lane) and not g.mischief.stays(p,p.swim.lane):p.swim.leave(p)
