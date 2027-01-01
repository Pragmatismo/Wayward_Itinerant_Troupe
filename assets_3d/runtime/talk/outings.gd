extends RefCounted
## People doing something together. They set off as a loose bunch, wait for whoever is
## late, take turns while the others watch, and go home when it stops being fun.
## Anybody nearby may stop to look, and one or two of them will want a go.
##
## An outing never owns anybody. A person asks it what to do only when they have nothing
## more pressing, so the toilet, lunch and bed all come first and they catch up after.
const Words=preload("res://runtime/talk/words.gd")
const Chat=preload("res://runtime/talk/chat.gd")
const Lib=preload("res://brochure/activity_library.gd")
const Session=preload("res://runtime/session.gd")
const MOST=6
const NEAR=8.
# What a go is made of: each step and how many seconds it carries on for.
const GOES={
	"arcade_jim":[["play",10.],["victory|defeat",0.]],
	"coin_pusher":[["drop_coin",0.],["drop_coin",0.],["drop_coin",0.]],
	"golf_hole":[["address",0.],["putt",0.],["leave",0.]],
	"fruit_machine":[["pull",0.],["pull",0.]],
	"citrus_club":[["spin",0.],["hold",0.],["spin",0.]],
	"ruby_rush":[["spin",0.],["hold",0.],["spin",0.]],
	"lucky_tide":[["spin",0.],["hold",0.],["spin",0.]],
	"jukebox":[["play",0.],["dance",9.]],
	"dj_console":[["mix",14.]],
	"mini_trampoline":[["step_on",0.],["bounce",7.],["star",3.],["tuck",0.],["step_off",0.]],
	"dumbbell_rack":[["curl",12.]],
	"weight_bench":[["mount",0.],["press",12.],["rise",0.]],
	"tennis_net":[["rally",9.],["lob",4.],["rally",8.]],
	"air_hockey":[["rally",9.],["bank",0.],["rally",6.]],
	"pool_table_large":[["play",22.]]}
# How much of a spectacle something is. Anything else exciting counts as 1.
const SHOW={"tennis":1.5,"dancing":1.3,"archery":1.4,"axe_throwing":1.5,"jukebox":.9,"slots":.55,"bar_games":1.,"arcade":1.,"mini_golf":1.,"gym":.35,"yoga":.3}
const SIT=["armchairs","garden_seats","bar_tables","picnics","sunbathing"]
var g
var talk
var all:=[]
var dates:=[]
var watching:={}       # who -> what they stopped to look at
var wait:=0.
var last:=-1.
var serial:=1
# For tuning and for tests.
var count:={"started":0,"goes":0,"finished":0,"stopped":0,"joined":0,"tried":0,"dates":0,"stood_up":0}

func reset():
	for o in all.duplicate():end(o,"")
	watching.clear()

func of(p)->Dictionary:
	if not p.mind:return {}
	return p.mind.get("outing",{})

func has(p)->bool:return not of(p).is_empty()
func busy(p)->bool:return has(p) or g.romance.has(p) or watching.has(p) or g.events.has(p) or g.trips.has(p)
func busy_elsewhere(p)->bool:return has(p) or g.romance.has(p) or g.events.has(p) or g.trips.has(p)
func first(p)->String:return g.register.of(p).first
static func usable(p)->bool:return is_instance_valid(p) and not p.is_queued_for_deletion() and p.visible and not p.asleep and p.mind and not p.mind.has("bedtime")

# --- Setting off ------------------------------------------------------------

# Everybody in the team goes to do this. faces is how keen they each were, 0 to 5.
func begin(team:Array,id:String,who,faces:={},item=null)->Dictionary:
	team=team.filter(func(p):return usable(p) and p!=g.player and not busy_elsewhere(p))
	if team.size()<2:return {}
	if item==null:item=venue(id,team)
	if item==null:return {}
	var o:={"serial":serial,"id":id,"item":item,"at":item.at,"stage":"gather","people":team,"who":who if who in team else team[0],
		"since":g.minutes,"goes":{},"won":{},"spot":{},"keen":{},"late":{},"turn":{},"places":[],"chat":null,"rounds":randi_range(1,2) if id in ["tennis","bar_games"] else maxi(1,roundi(randf_range(4.,6.5)/team.size())),"trail":[item.f.id]}
	serial+=1
	for p in team:
		o.goes[p]=0
		o.won[p]=0
		# Patience for hanging about, topped up by enjoying it.
		o.keen[p]=12.+faces.get(p,4)*6.+p.mind.get("traits",{}).get("patience",50)*.3
		sign_up(p,o)
	all.append(o)
	count.started+=1
	return o

func sign_up(p,o:Dictionary):
	watching.erase(p)
	p.mind.outing=o
	p.mind.plan=[]
	for key in ["hunt","awaited","resume"]:p.mind.erase(key)
	if p.job and p.job.automatic and not p.job.leaving:p.job.cancel()
	p.cooldown=.2

# The best place for a group: open, free, not far, and with company nearby if they need more than one.
func venue(id:String,team:Array,skip:=[]):
	var mid:=Vector2.ZERO
	for p in team:mid+=p.here/float(team.size())
	var best=null
	var top:=INF
	for o in talk.places_for(id,team):
		if o.f.id in skip:continue
		var data=g.graph_for(team[0],o)
		if not data:continue
		var v:float=o.at.distance_to(mid)+randf()*4.
		if id in SIT and data.slots.size()<team.size():
			# Enough chairs close together matter more than a short walk.
			var seats:int=talk.places.free_seats(team[0],o.at,3.2).size()
			if seats<team.size():v+=40.
		if v<top:
			top=v
			best=o
	return best

func present(o:Dictionary)->Array:
	return o.people.filter(func(p):return usable(p) and p.here.distance_to(o.at)<NEAR+reach(o.item))

static func reach(item)->float:return maxf(item.f.width,item.f.depth)*.5

# Free to do as the group does. Lunch and the toilet are allowed.
func away(p)->bool:
	var m:Dictionary=p.mind
	return m.has("flow") or m.meal or m.drink or not m.needs.is_empty() or not m.visit.is_empty() or not p.order.is_empty() or p.swim.phase or p.swim.wet or p.orders!="Explore"

func drop(p,o:Dictionary):
	o.people.erase(p)
	for key in ["goes","won","spot","keen","late"]:o[key].erase(p)
	if not is_instance_valid(p):return
	p.stride=1.
	if p.mind and is_same(of(p),o):p.mind.erase("outing")
	if p.chat and is_same(p.chat.outing,o):p.chat.leave(p)

func end(o:Dictionary,why:String):
	all.erase(o)
	var c=o.chat
	var here:=present(o) if why else []
	# Being there counts, whoever ended up holding the cue.
	if o.stage=="sit" or not o.goes.is_empty() and o.goes.values().max()>0:
		for p in present(o):g.planner.did(p,o.id)
	for p in o.people.duplicate():
		if not is_instance_valid(p):continue
		p.stride=1.
		if p.mind and is_same(of(p),o):p.mind.erase("outing")
	if c and c in talk.chats:
		c.outing=null
		for p in c.people:c.mode[p]="standing"
		if why:
			# Off somewhere else together, or a proper goodbye.
			c.closing=""
			c.stage="end"
			c.decided=here.size()<2 or randf()<.4
		else:talk.drop(c)
	if why=="done":
		count.finished+=1
		var together:=here
		for p in together:
			if o.goes.get(p,0)>0:g.feelings.moment(p,"positive","%s with %s"%[Lib.activities[o.id].name.to_lower(),talk.names(together,p)] if together.size()>1 else "a go on something",o.id)
			for q in together:
				var l:Dictionary=talk.tie(g.register.of(p),g.register.of(q).id)
				if q!=p and l:l.bond=minf(99.,l.bond+1.5)

# --- What one of them does next ---------------------------------------------

# Called when somebody has nothing more urgent on. Returns true if this kept them busy.
func lead(p)->bool:
	if watching.has(p):return look_on(p)
	var o:=of(p)
	if o.is_empty():return false
	if o not in all or p not in o.people:
		p.mind.erase("outing")
		return false
	var name:String=Lib.activities[o.id].name.to_lower()
	p.cooldown=.7
	if o.stage=="gather":
		p.mind.why="Getting ready for "+name
		return true
	if o.stage=="sit":
		return take_seat(p,o)
	var gap:float=p.here.distance_to(o.at)
	if o.stage=="each":
		# One each, side by side if there are enough to go round.
		var item=o.item
		if not g.orders.rules.has(item.f.model) or g.orders.mode(item)!="staffed":
			var free:Array=talk.places_for(o.id,[p]).filter(func(x):return x.f.id not in o.places and x.at.distance_to(o.at)<14.)
			free.sort_custom(func(a,b):return a.at.distance_squared_to(o.at)<b.at.distance_squared_to(o.at))
			if free:item=free[0]
			o.places.append(item.f.id)
		drop(p,o)
		if g.orders.rules.has(item.f.model):return g.orders.request(p,item)
		return g.interact(p,item,"",true)
	if not o.spot.has(p) or p.here.distance_to(o.spot[p])>.9:
		var spot:Vector2=o.spot.get(p,Vector2.INF)
		if spot==Vector2.INF:
			spot=viewpoint(p,o.item,o.spot.values(),o.turn.get("people",[]))
			if spot==Vector2.INF:
				# No room to stand round it. Better luck next time.
				if gap<4.:return true
				spot=o.at
		o.spot[p]=spot
		if p.go(spot,.6):
			p.mind.why=("Catching up for " if o.late.has(p) else "Off to ")+name+" with "+talk.names(o.people,p)
			return true
		o.spot.erase(p)
		o.late[p]=o.late.get(p,0)+1
		if o.late[p]>5:
			drop(p,o)
			return false
		return true
	p.mind.why="Watching "+talk.names(o.turn.people,p) if o.turn and p not in o.turn.people else "Waiting for a go at "+name
	return true

# --- Every moment -----------------------------------------------------------

func tick(dt:float):
	for o in all:
		if o.turn and o.turn.session in g.sessions:
			var at:=focus(o.turn.people)
			for p in o.people:turn_to(p,at,dt)
		elif o.stage=="play":
			for p in o.people:turn_to(p,o.at,dt)
	for p in watching:
		if usable(p):turn_to(p,focus(watching[p].cast),dt)
	wait-=dt
	if wait>0.:return
	wait=.4
	var spent:=0. if last<0. else clampf(g.minutes-last,0.,10.)
	last=g.minutes
	for d in dates.duplicate():keep_date(d)
	for o in all.duplicate():run(o,spent)
	if talk.settings.values.on:notice(spent)

static func focus(cast:Array)->Vector2:
	var at:=Vector2.ZERO
	var n:=0
	for p in cast:
		if is_instance_valid(p):
			at+=p.here
			n+=1
	return at/maxi(1,n)

func turn_to(p,at:Vector2,dt:float):
	if not is_instance_valid(p) or p.moving() or p.job or p.action or p.asleep or p.chat and p.chat.mode.get(p,"")!="outing":return
	var way:Vector2=at-p.here
	if way.length()>.4:p.rotation.y=lerp_angle(p.rotation.y,atan2(way.x,way.y),minf(1.,dt*4.))

func run(o:Dictionary,spent:float):
	for p in o.people.duplicate():
		if not usable(p) or p.floor_id!=g.map_id or not is_same(of(p),o):drop(p,o)
	if o.people.size()<2 or g.minutes-o.since>300.:return end(o,"done" if o.people.size()>1 else "alone")
	if o.who not in o.people:o.who=o.people[0]
	if not is_instance_valid(o.item.node) or not g.schedule.usable(o.item):
		if not move_on(o):end(o,"shut")
		return
	chatter(o)
	match o.stage:
		"gather":
			# Give people time to get up and put things down.
			var free:Array=o.people.filter(func(p):return not p.job and not p.action)
			if free.size()==o.people.size() or g.minutes-o.since>10. and o.who in free:
				o.stage="walk"
				o.set_off=g.minutes
		"walk":
			keep_together(o)
			var here:=arrived(o)
			var waited:float=g.minutes-o.get("first",g.minutes)
			if here.size()>0 and not o.has("first"):o.first=g.minutes
			if here.size()==o.people.size() or here.size()>1 and waited>8. or here.size()>0 and waited>patience(here):settle_in(o,here)
			elif g.minutes-o.set_off>90.:end(o,"lost")
		"play":play(o,spent)
		"sit":
			var seated:Array=o.people.filter(func(p):return p.job and p.job.phase!="approach" and p.job.key!=p.job.doc.start and p.job.phase=="nodes")
			if seated.size()==o.people.size() or seated.size()>1 and g.minutes-o.sat>14. or g.minutes-o.sat>30.:
				end(o,"")
				count.finished+=1
				if seated.size()>1 and talk.settings.values.on and seated.all(func(p):return talk.ready(p)=="seated"):talk.begin(seated)
		"each":
			if g.minutes-o.sat>12.:end(o,"")

# Ten to forty minutes, as patient people wait longer.
func patience(here:Array)->float:
	var sum:=0.
	for p in here:sum+=p.mind.get("traits",{}).get("patience",50)
	return 10.+sum/here.size()*.3

func arrived(o:Dictionary)->Array:
	return o.people.filter(func(p):return not p.moving() and not away(p) and not p.job and p.here.distance_to(o.at)<NEAR+reach(o.item))

# Loose, but together. Whoever is ahead dawdles and whoever is behind hurries up.
func keep_together(o:Dictionary):
	var going:Array=o.people.filter(func(p):return p.moving() and not away(p))
	var sum:=0.
	for p in going:sum+=p.here.distance_to(o.at)
	for p in o.people:
		if p not in going or going.size()<2 or p.here.distance_to(o.at)<4.:p.stride=1.
		else:p.stride=clampf(1.+(p.here.distance_to(o.at)-sum/going.size())*.09,.72,1.22)

func settle_in(o:Dictionary,here:Array):
	for p in o.people:
		p.stride=1.
		if p not in here:o.late[p]=0
	if here.size()<2 and o.people.size()>1:
		# Still on their own after all that time. The others are not coming.
		if o.get("date",false):
			count.stood_up+=1
			for q in o.people:
				if q in here:continue
				var l:Dictionary=talk.tie(g.register.of(here[0]),g.register.of(q).id)
				if l:l.bond=maxf(1.,l.bond-6.)
				g.feelings.moment(here[0],"negative","stood up by "+first(q),"",{"topic":"stoodup","who":first(q)})
				talk.jot(g.register.of(here[0]),"met","write stood up",{"B":first(q)},{"plan":[Words.icon(o.id)]})
		return end(o,"alone")
	o.sat=g.minutes
	if o.id in SIT:o.stage="sit"
	elif g.orders.rules.has(o.item.f.model) or not GOES.has(o.item.f.model):
		o.stage="each"
	else:
		o.stage="play"
		o.next=g.behaviour.elapsed+randf_range(1.,3.)

func take_seat(p,o:Dictionary)->bool:
	var rest:Array=o.people.filter(func(q):return q!=p and q.job and q.job.phase!="approach" and q.job.obj.has("at"))
	var on_way:Array=o.people.filter(func(q):return q!=p and q.job and q.job.phase=="approach" and q.job.obj.has("at"))
	var stances:=rest.map(func(q):return talk.places.stance(q))
	for q in on_way:stances.append(talk.places.seat(q.job.obj,q.job.doc,q.job.slot))
	var choice:=[]
	for s in talk.places.free_seats(p,o.at,4.):
		var v:float=-p.here.distance_to(s[2].at)*.03+(.3 if is_same(s[0],o.item) else 0.)
		for there in stances:v+=talk.places.comfort(s[2],there)/stances.size()
		choice.append([v,s])
	choice.sort_custom(func(a,b):return a[0]>b[0])
	for x in choice.slice(0,5):
		if g.interact(p,x[1][0],x[1][1],true):
			p.mind.why="Joining "+talk.names(o.people,p)
			return true
	drop(p,o)
	return false

# --- Taking turns -----------------------------------------------------------

func play(o:Dictionary,spent:float):
	var here:Array=o.people.filter(func(p):return not away(p) and p.here.distance_to(o.at)<NEAR+reach(o.item))
	if o.turn:
		if o.turn.session in g.sessions:
			if o.turn.session.phase!="approach":o.turn.started=true
			for p in here:
				if p in o.turn.people:continue
				# Watching something you like is nearly as good as doing it.
				var like:=interest(p,o.id)
				o.keen[p]+=spent*(like*.7-.55)
				g.feelings.shift(p.mind,spent*(like-.15)*.12)
			return
		return finish_go(o,here)
	if g.behaviour.elapsed<o.next:return
	# Anybody who has had enough says so and goes.
	for p in here:
		o.keen[p]-=spent
		if o.keen[p]<=0. and o.people.size()>1 and p!=o.who:
			shout(o,"had enough",p,other(here,p))
			if o.goes[p]>0:g.planner.did(p,o.id)
			g.behaviour.log_event(p,"Had enough of "+Lib.activities[o.id].name.to_lower())
			drop(p,o)
			return
	if here.size()<2:
		if g.minutes-o.get("lonely",g.minutes)>14.:return end(o,"alone")
		if not o.has("lonely"):o.lonely=g.minutes
		return
	o.erase("lonely")
	var able:Array=here.filter(func(p):return not p.job and not p.moving() and o.goes[p]<o.rounds and game_for(p,o))
	if able.is_empty():
		if here.any(func(p):return p.moving() or p.job):return
		return wrap_up(o)
	if g.sessions.any(func(s):return s.obj.get("node")==o.item.node) or g.orders.busy(o.item):
		# Somebody got there first. Try next door, or wait.
		if not o.has("blocked"):o.blocked=g.minutes
		if g.minutes-o.blocked>5. and move_on(o):return
		if g.minutes-o.blocked>25.:end(o,"busy")
		return
	o.erase("blocked")
	able.sort_custom(func(a,b):return o.goes[a]<o.goes[b] if o.goes[a]!=o.goes[b] else o.keen[a]>o.keen[b])
	var data=g.graph_for(able[0],o.item)
	var need:int=data.roles.size()-data.get("optional_roles",[]).size()
	if able.size()<need:
		# One go left over. Somebody plays again to make up the numbers.
		for p in here:
			if p not in able and not p.job and not p.moving() and game_for(p,o) and able.size()<need:able.append(p)
		if able.size()<need:return wrap_up(o)
	var cast:=able.slice(0,need)
	# After you. No, after you.
	if need==1 and o.goes.values().max()==0 and randf()<.4:shout(o,"after you",cast[0],other(here,cast[0]))
	if not g.interact(cast[0],o.item,"",true,{},{},cast.slice(1)):
		o.tries=o.get("tries",0)+1
		o.next=g.behaviour.elapsed+2.
		if o.tries>5 and not move_on(o):end(o,"busy")
		return
	o.tries=0
	var s=cast[0].job
	s.scripted=true
	s.sequence=[]
	s.lasting=[]
	var won:=roll(cast,o)
	for step in GOES[o.item.f.model]:
		var key:String=step[0]
		if key.contains("|"):key=key.get_slice("|",0 if won.good else 1)
		if s.doc.actions.has(key):
			s.sequence.append(key)
			s.lasting.append(step[1]*randf_range(.75,1.3))
	o.turn={"people":cast,"session":s,"result":won,"started":false}
	for p in cast:p.mind.why="Having a go at "+Lib.activities[o.id].name.to_lower()
	count.goes+=1

# Tired people sit it out and hold the coats.
func game_for(p,o:Dictionary)->bool:
	return p.mind.energy>(.2 if Lib.feels(o.id).x<0 else .08) and o.keen.get(p,0.)>-5.

func interest(p,id:String)->float:
	return clampf(.55+g.feelings.taste(p,id)*.45+(talk.whim_today(p,id))*.25,0.,1.3)

# Mostly luck. Liking it and being awake help.
func roll(cast:Array,o:Dictionary)->Dictionary:
	var scores:=cast.map(func(p):return randi_range(1,20)+interest(p,o.id)*3.+p.mind.energy*3.)
	var top:int=scores.find(scores.max())
	return {"winner":cast[top] if cast.size()>1 else null,"good":scores[0]>13.5,"score":scores[top],"wild":scores[top]>22.}

func finish_go(o:Dictionary,here:Array):
	var t:Dictionary=o.turn
	o.turn={}
	o.next=g.behaviour.elapsed+randf_range(3.,6.)
	if not t.started:return
	for p in t.people:
		if o.goes.has(p):
			o.goes[p]+=1
			o.spot.erase(p)
			o.keen[p]+=4.
	var rest:=here.filter(func(p):return p not in t.people)
	var fans:Array=watching.keys().filter(func(p):return is_instance_valid(p) and is_same(watching[p].get("outing"),o))
	var good:bool=t.result.good or t.result.winner!=null
	for p in rest+fans:
		if randf()<.75:react(p,good,t.result.wild)
	audience(t.people,rest.size()+fans.size(),o.id)
	for p in t.people:g.romance.watched(p,p==t.result.winner if t.result.winner!=null else t.result.good)
	if t.result.winner!=null:
		var w=t.result.winner
		var l=t.people[0] if t.people[0]!=w else t.people[1]
		if usable(w) and usable(l):
			if o.won.has(w):o.won[w]+=1
			var tie:Dictionary=talk.tie(g.register.of(w),g.register.of(l).id)
			var back:Dictionary=talk.tie(g.register.of(l),g.register.of(w).id)
			tie.wins=tie.get("wins",0)+1
			react(w,true,true)
			g.planner.beaten(g.register.of(l),g.register.of(w),o.id)
			var c=o.chat
			if c:c.extra.score="%d–%d"%[tie.get("wins",0),back.get("wins",0)]
			shout(o,"beat you",w,l)
			var temper:float=l.mind.get("traits",{}).get("temper",50)
			if temper>70 and randf()<.4:g.feelings.moment(l,"negative","losing to "+first(w),o.id,{"topic":"lost","who":first(w)})
			if randf()<.4:talk.jot(g.register.of(w),"plan","write won",{"B":first(l)},{"plan":[Words.icon(o.id)]})
			if randf()<.3:talk.jot(g.register.of(l),"plan","write lost",{"B":first(w)},{"plan":[Words.icon(o.id)]})
	elif rest:
		shout(o,"good go" if good else "bad go",t.people[0],rest.pick_random())
		if t.result.wild and usable(t.people[0]):g.feelings.moment(t.people[0],"positive","played a blinder",o.id)
	# Golf goes round the course. Everybody plays the hole, then on to the next.
	if o.item.f.model=="golf_hole":
		o.hole=o.get("hole",0)+1
		if o.hole>=here.size():
			o.hole=0
			move_on(o)

# On to another of the same, not too far away.
func move_on(o:Dictionary)->bool:
	var next=venue(o.id,o.people,o.trail)
	if next==null or next.at.distance_to(o.at)>26.:return false
	o.item=next
	o.at=next.at
	o.trail.append(next.f.id)
	o.spot.clear()
	for key in ["first","blocked","tries"]:o.erase(key)
	o.stage="walk"
	o.set_off=g.minutes
	for w in watching.keys():
		if is_same(watching[w].get("outing"),o):watching.erase(w)
	return true

func wrap_up(o:Dictionary):
	end(o,"done")

func other(list:Array,p):
	var rest:=list.filter(func(q):return q!=p)
	return rest.pick_random() if rest else null

# Shy people hate being looked at. Show-offs live for it.
func audience(cast:Array,size:int,id:String):
	if size<3:return
	for p in cast:
		if not usable(p) or p==g.player:continue
		var t:Dictionary=p.mind.get("traits",{})
		var bold:float=t.get("sociability",50)*.6+t.get("fun",50)*.4
		if bold>58.:g.feelings.moment(p,"positive","had an audience",id)
		elif bold<34.:g.feelings.moment(p,"negative","everybody was watching",id,{"topic":"awkward"})

func react(p,good:bool,wild:bool):
	if not usable(p) or p.job or p.moving() or p.action:return
	var c:Dictionary=talk.gestures.clips
	p.gesture=c.cheer if good and wild else [c.clap,c.clap,c.nod].pick_random() if good else [c.wince,c.laugh,c.no].pick_random()

# --- What they say while they are at it -------------------------------------

func chatter(o:Dictionary):
	if not talk.settings.values.on:return
	var c=o.chat
	if c!=null and c not in talk.chats:
		c=null
		o.chat=null
	var near:Array=o.people.filter(func(p):return not away(p) and p.visible and p.floor_id==g.map_id)
	if c==null:
		if o.stage not in ["walk","play"] or g.minutes<o.get("hush",0.):return
		var cast:=near.filter(func(p):return p.chat==null and near.any(func(q):return q!=p and q.chat==null and q.here.distance_to(p.here)<6.))
		if cast.size()<2:return
		for a in cast:
			for b in cast:
				if a!=b:talk.introduce(g.register.of(a),g.register.of(b))
		o.hush=g.minutes+6.
		c=Chat.new()
		var how:={}
		for p in cast.slice(0,MOST):how[p]="outing"
		c.setup(talk,how.keys(),how)
		c.outing=o
		c.strangers=false
		c.stage="outing"
		c.settled=true
		talk.chats.append(c)
		o.chat=c
		return
	for p in near:
		if p.chat==null and c.people.size()<MOST and c.people.any(func(q):return is_instance_valid(q) and q.here.distance_to(p.here)<6.):c.join(p,"outing")

# Something just happened, so it goes to the front.
func shout(o:Dictionary,kind:String,a,b):
	var c=o.chat
	if c==null or c not in talk.chats or a not in c.people or b==null or b not in c.people:return
	c.line_up.clear()
	c.extra.plan=[Words.icon(o.id)]
	c.play(kind,a,b)
	c.wait=minf(c.wait,.6)

# Which sort of thing to talk about just now.
func topic(o:Dictionary)->Dictionary:
	if o.stage=="play":return {"spectating":30,"waiting a go":18 if not o.turn else 6,"musing":10,"gossip":7,"versus":7,"rate":7,"aside":10,"joke":9,"memory":5,"boast":7,"moan":4}
	return {"on the way":30,"musing":10,"gossip":10,"versus":7,"aside":10,"joke":8,"weather":5,"moan":6,"story":6,"rate":6}

# --- Meeting up later -------------------------------------------------------

# It goes in everybody's planner. Dates are kept by record, so they survive a lie down.
func make_date(team:Array,id:String,at:float):
	g.planner.arrange(team.map(func(p):return g.register.of(p)),id,snappedf(at,5.) if at>g.minutes+10. else at)

func add_date(d:Dictionary):
	dates.append(d)
	count.dates+=1
	while dates.size()>240:dates.pop_front()

# The next thing on today that they could all go to, if it is not too far off. Either
# the hotel is putting it on or one of them has it in the planner already.
func upcoming(team:Array)->Dictionary:
	var now:=fposmod(g.minutes,1440.)
	var plans:=[]
	for e in g.schedule.events:
		if g.schedule.on_day(e,g.schedule.today()) and (e.has("event") or talk.spots.has(e.activity)):plans.append({"id":e.activity,"at":g.minutes-now+e.starts})
	for p in team:
		for e in g.planner.on(g.register.of(p),g.schedule.today()):
			if e.state=="" and e.why!="meal":plans.append({"id":e.id,"at":e.at,"from":p})
	var out:={}
	for on in plans:
		if on.at<g.minutes+25. or on.at>g.minutes+240. or out and out.at<=on.at:continue
		var going:=team.filter(func(p):return g.planner.on(g.register.of(p),g.schedule.today()).any(func(e):return e.id==on.id and e.state=="" and absf(e.at-on.at)<45.))
		var rest:=team.filter(func(p):return p not in going)
		if rest.is_empty() or rest.any(func(p):return on.id in g.register.of(p).get("hates",[]) or not g.planner.free_at(g.register.of(p),on.at,45.)):continue
		out=on.merged({"in":going})
	return out

func keep_date(d:Dictionary):
	if g.events.about(d.id,d.at) and g.minutes>d.at-16.:
		# It is a class or a quiz. Everybody goes along to it and sits together there.
		dates.erase(d)
		for id in d.ids:
			var r:Dictionary=g.register.records.get(id,{})
			for e in g.planner.diary(r):
				if is_same(e.date,d):
					e.went=g.planner.others(r,e)
					e.date=null
		return
	if g.minutes<d.at-8.:return
	if g.minutes>d.at+35. or d.ids.is_empty():
		dates.erase(d)
		return
	var able:=[]
	for id in d.ids.duplicate():
		var r:Dictionary=g.register.records.get(id,{})
		var p=g.register.actor(r) if r else null
		if p==null or p.floor_id!=g.map_id or not usable(p) or has(p):continue
		var mine:Array=g.planner.diary(r).filter(func(e):return is_same(e.date,d))
		if mine.is_empty():
			d.ids.erase(id)
			continue
		# Everybody decides for themselves whether they still want to.
		if p!=g.player and not mine[0].has("asked"):
			mine[0].asked=true
			var no:String=g.planner.reluctant(r,p,mine[0])
			if no:
				g.planner.miss(r,mine[0],no)
				continue
		if p!=g.player:able.append(p)
	if d.ids.size()<2:
		# Just the one of them left, who may as well go anyway.
		dates.erase(d)
		for id in d.ids:
			for e in g.planner.diary(g.register.records.get(id,{})):
				if is_same(e.date,d):e.date=null
		return
	var free:=able.filter(func(p):return g.planner.idle(p))
	if able.size()<2:return
	if free.size()<able.size() and g.minutes<d.at+12. or free.is_empty():return
	dates.erase(d)
	var o:=begin(able,d.id,free[0]) if d.id not in ["swimming","sea_swimming"] else {}
	if o:
		o.date=true
		# No need to gather. Everybody makes their own way there.
		o.stage="walk"
		o.set_off=g.minutes
	for p in able:
		var r:Dictionary=g.register.of(p)
		if o:g.behaviour.log_event(p,"Off to meet %s for %s"%[talk.names(able,p),Lib.activities[d.id].name.to_lower()])
		for e in g.planner.diary(r):
			if not is_same(e.date,d):continue
			# No room for a group. They go along separately and see.
			e.state="doing" if o else ""
			e.went=g.planner.others(r,e)
			e.sent=g.minutes
			e.tries=1 if o else 0
			e.date=null
			g.planner.touch(r)

# --- Stopping to look -------------------------------------------------------

# Everything going on that is worth a look: somebody at a game, a dance, a good match.
func shows()->Array:
	var out:=[]
	for s in g.sessions:
		if s.phase=="approach" or s.leaving or s.staff_idle or s.appointment:continue
		var id:String=g.feelings.PARTNER_ACTS.get(s.doc.get("asset",""),g.feelings.activity_of(s.doc.get("asset","")))
		var draw:float=SHOW.get(id,1. if Lib.activities.get(id,{}).get("need","")=="excitement" else 0.)
		if id=="sunbathing" or draw<=0.:continue
		out.append({"session":s,"id":id,"draw":draw,"cast":s.actors.values(),"outing":of(s.leader),"at":focus(s.actors.values())})
	# A class is worth a look too, bagpipes more than most.
	for ev in g.events.live:
		if ev.running() and is_instance_valid(ev.leader):out.append({"session":null,"event":ev,"id":ev.activity(),"draw":ev.def.get("draw",.9),"cast":[ev.leader],"outing":{},"at":ev.leader.here})
	return out

func crowd(show:Dictionary)->int:
	var n:=watching.keys().filter(func(p):return watching[p].id==show.id and watching[p].at.distance_to(show.at)<6.).size()
	return n+maxi(0,show.outing.people.size()-show.cast.size() if show.outing else 0)

func notice(spent:float):
	for p in watching.keys():
		if not usable(p) or p.mind.has("outing") or away(p) or p.job or p.floor_id!=g.map_id:watching.erase(p)
	var on:=shows()
	if on.is_empty() or spent<=0.:return
	# Anybody sitting nearby glances up now and then.
	for p in g.local_cast():
		if p!=g.player and p.job and p.job.phase=="nodes" and p.mind and not p.chat and not p.asleep and randf()<spent*.35:
			for show in on:
				if p not in show.cast and p.here.distance_to(show.at)<8.:p.mind.gaze={"at":show.at,"until":g.minutes+randf_range(1.5,4.)}
	for p in g.local_cast():
		if p==g.player or watching.has(p) or not usable(p) or not p.mind.has("mood") or has(p) or g.romance.has(p):continue
		if not strolling(p) or p.chat or away(p) or p.mind.has("shift") or p.mind.has("hunt") or p.mind.has("awaited") or p.orders!="Explore" or p.mind.get("looked",-INF)>g.minutes-20.:continue
		for show in on:
			var gap:float=p.here.distance_to(show.at)
			if gap>9. or p in show.cast:continue
			if randf()<pull_of(p,show)*.4*(1.3-gap/11.)*spent*(1.5 if p.moving() else 1.):
				stop_by(p,show)
				break

# Dancing and the like need no furniture.
static func fixed(item:Dictionary)->bool:return item.has("f") and item.f.has("id") and item.f.has("width")

# On their feet with nothing pressing. A chair or a machine they were heading for will keep.
func strolling(p)->bool:
	var s=p.job
	if s==null:return true
	return s.phase=="approach" and s.automatic and s.actors.size()==1 and not s.scripted and not s.ticket and not s.appointment and not s.purchase and not s.requested and not s.staff_idle and s.obj.has("f") and s.obj.f.has("id")

# How much somebody wants to go and see, before distance comes into it. A small crowd
# draws a bigger one, and so does anybody they know.
func pull_of(p,show:Dictionary)->float:
	var size:=crowd(show)
	if size>=7:return 0.
	var known:bool=show.cast.any(func(q):return is_instance_valid(q) and talk.knows(g.register.of(p),g.register.of(q)))
	return talk.settings.values.curious*show.draw*(.25+interest(p,show.id))*(1.+minf(size,4)*.35)*(1.9 if known else 1.)*(.4 if p.mind.energy<.2 else 1.)

# At a loose end, with something going on over there.
func drawn(p)->bool:
	if not talk.settings.values.on or p==g.player or p.chat or away(p) or p.mind.has("shift") or p.mind.has("hunt") or p.mind.has("awaited") or p.mind.get("looked",-INF)>g.minutes-30.:return false
	for show in shows():
		var gap:float=p.here.distance_to(show.at)
		if gap<26. and p not in show.cast and randf()<pull_of(p,show)*.32*(1.15-gap/28.):return stop_by(p,show)
	return false

func stop_by(p,show:Dictionary)->bool:
	if g.downpour.hard() and p.mind.has("rain"):return false
	var prop:Dictionary=show.session.obj if show.session else {}
	var spot:=viewpoint(p,prop if fixed(prop) else {},watching.values().map(func(w):return w.spot)+(show.outing.spot.values() if show.outing else []),show.cast)
	if spot==Vector2.INF:return false
	if show.has("event") and show.event.people.any(func(q):return q.here.distance_to(spot)<1.1):return false
	if p.job:
		var o=p.job.obj
		p.job.finish()
		p.mind.avoid.erase(o.f.id)
		p.mind.plan=[{"kind":"object","id":o.f.id,"at":o.at,"label":o.f.name,"beach":g.behaviour.preferred.has(o.f.model)}]
	elif p.moving():p.mind.resume=p.path[-1]
	if not p.go(spot,.5):return false
	var t:Dictionary=p.mind.get("traits",{})
	watching[p]={"session":show.session,"id":show.id,"cast":show.cast,"outing":show.outing,"spot":spot,"at":show.at,"item":prop,"event":show.get("event"),"since":g.minutes,
		"until":g.minutes+randf_range(4.,12.)+interest(p,show.id)*14.+t.get("patience",50)*.08}
	p.mind.looked=g.minutes
	p.cooldown=.5
	p.mind.why="Stopping to watch "+first_names(show.cast)
	count.stopped+=1
	return true

func first_names(cast:Array)->String:
	return g.register.and_list(cast.filter(func(q):return is_instance_valid(q)).map(func(q):return "you" if q==g.player else g.register.of(q).get("first",q.identity.name)))

# One look at a time. Bored people wander off, keen ones ask for a go.
func look_on(p)->bool:
	var w:Dictionary=watching[p]
	p.cooldown=1.
	var ev=w.get("event")
	var live:bool=ev!=null and ev.running() if ev!=null else is_instance_valid(w.session) and w.session in g.sessions and not w.session.leaving
	var o:Dictionary=w.outing if w.outing else {}
	if o and o in all and o.stage=="play":
		# Between goes there is always the next one.
		if o.turn and is_instance_valid(o.turn.session):
			w.session=o.turn.session
			w.cast=o.turn.people
		live=true
	if live and g.minutes<w.until:
		if p.chat==null and not p.gesture and randf()<.05:react(p,randf()<.8,false)
		if g.minutes-w.since>2. and randf()<.5:g.feelings.shift(p.mind,interest(p,w.id)*.12)
		return true
	watching.erase(p)
	var like:=interest(p,w.id)
	if g.minutes-w.since>4. and like>.7:g.feelings.moment(p,"positive","watched "+first_names(w.cast),w.id,{"topic":"watched","who":first_names(w.cast)})
	# Ask to join in, or have a go once they have gone.
	if ev!=null and live and randf()<like*.5 and g.events.join(p,ev):
		count.joined+=1
		return true
	if o and o in all and randf()<like*.7 and ask_in(p,o):return true
	if fixed(w.item) and g.world.objects.has(w.item.f.id) and p.mind.energy>.25 and randf()<like*.5:
		p.mind.plan=[{"kind":"object","id":w.item.f.id,"at":w.item.at,"label":w.item.f.name,"beach":g.behaviour.preferred.has(w.item.f.model)}]
		p.mind.erase("resume")
		count.tried+=1
		g.behaviour.log_event(p,"Fancied a go after watching "+first_names(w.cast))
		return false
	if p.mind.has("resume"):
		var back:Vector2=p.mind.resume
		p.mind.erase("resume")
		return p.go(back)
	return false

func ask_in(p,o:Dictionary)->bool:
	if o.people.size()>=MOST or o.stage!="play" or not usable(o.who) or p.chat:return false
	var r:Dictionary=g.register.of(p)
	var host:Dictionary=g.register.of(o.who)
	if r.kind!="guest" or talk.gab(r)<.3:return false
	var knew:bool=talk.knows(host,r)
	var face:Dictionary=Chat.roll(host,talk.warmth(host,r)*.8+.15,not knew)
	for q in o.people:
		talk.introduce(r,g.register.of(q))
		talk.introduce(g.register.of(q),r)
	if o.chat and o.chat in talk.chats and o.chat.people.size()<MOST and o.who in o.chat.people:
		o.chat.join(p,"outing")
		o.chat.line_up.clear()
		o.chat.extra.plan=[Words.icon(o.id)]
		var beat:Dictionary=talk.book.pick("can I play",o.chat.tags_for(p,o.who),o.chat.heard)
		if beat:o.chat.perform(beat,p,o.who,face)
	if face.face<3:
		if p.chat:p.chat.line_up.append({"do":"wander","who":p})
		return false
	o.people.append(p)
	o.goes[p]=o.goes.values().min() if o.goes else 0
	o.won[p]=0
	o.keen[p]=24.
	sign_up(p,o)
	for q in o.people:
		if q==p:continue
		for pair in [[r,g.register.of(q)],[g.register.of(q),r]]:
			var l:Dictionary=talk.tie(pair[0],pair[1].id)
			l.bond=minf(99.,l.bond+6.)
			l.seen=g.minutes
			talk.title(l)
	count.joined+=1
	g.behaviour.log_event(p,"Joined in with "+talk.names(o.people,p))
	return true

# --- Where to stand ---------------------------------------------------------

# Round the outside, near whoever is playing, not in the way and not on somebody's toes.
func viewpoint(p,item:Dictionary,taken:Array,cast:Array)->Vector2:
	var at:Vector2=item.at if item.has("at") else focus(cast)
	var stands:=[]
	var side:=Vector2(1.,1.)
	var tr:=Transform3D(Basis.IDENTITY,Vector3(at.x,0,at.y))
	if item.has("f") and is_instance_valid(item.node):
		tr=item.node.transform
		side=Vector2(item.f.width,item.f.depth)
		var data=g.graph_for(p,item)
		if data:
			for slot in data.slots:
				for role in data.roles:
					var there:Vector3=Session.anchor(item,data,slot,role).origin
					stands.append(Vector2(there.x,there.z))
	for q in cast:
		if is_instance_valid(q) and q.job:stands.append(q.here)
	var player:Vector2=stands[0] if stands else at
	var spots:=[]
	var long:=maxf(side.x,side.y)
	if long>10.:
		# A court. The ends of the net are the best seats in the house.
		for end_of in [-1.,1.]:
			for along in [0.,1.2,-1.2,2.4,-2.4,3.6,-3.6]:
				for out in [.9,1.8]:
					var v:=Vector3(along,0,end_of*(long*.5+out)) if side.y>side.x else Vector3(end_of*(long*.5+out),0,along)
					spots.append(flat(tr*v))
	else:
		for ring in [.75,1.35]:
			var a:float=side.x*.5+ring
			var b:float=side.y*.5+ring
			var steps:=maxi(10,int((a+b)*3.))
			for i in steps:
				var turn:=TAU*i/steps
				spots.append(flat(tr*Vector3(clampf(cos(turn)*1.42,-1.,1.)*a,0,clampf(sin(turn)*1.42,-1.,1.)*b)))
		for q in stands:
			for i in 10:spots.append(q+Vector2.RIGHT.rotated(TAU*i/10.)*1.55)
	var ranked:=[]
	for spot in spots:
		if stands.any(func(s):return s.distance_to(spot)<1.15) or taken.any(func(s):return s.distance_to(spot)<.95):continue
		if not g.spacing.walkable(g.world.routes,spot) or not g.available_ground(spot) or g.behaviour.facilities.clearance(spot)>=2:continue
		if not g.spacing.vacant(g,spot,[p]):continue
		ranked.append([spot.distance_to(player)+spot.distance_to(p.here)*.12+randf()*.5,spot])
	ranked.sort_custom(func(a,b):return a[0]<b[0])
	for r in ranked.slice(0,6):
		# The other side of a wall is no good to anybody.
		var path:PackedVector2Array=g.world.routes.route(player,r[1],1.1,0.)
		if path.is_empty():continue
		var length:=0.
		for i in range(1,path.size()):length+=path[i].distance_to(path[i-1])
		if length<player.distance_to(r[1])*1.8+3.:return r[1]
	return Vector2.INF

static func flat(v:Vector3)->Vector2:return Vector2(v.x,v.z)
