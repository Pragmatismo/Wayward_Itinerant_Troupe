extends RefCounted
## One event, from somebody walking in with a clipboard to somebody sweeping up. What
## happens and what gets said come from its file in assets_3d/events. This works out who
## stands where, who can manage it, who can't, and who has had quite enough.
const Voice=preload("res://runtime/events/voice.gd")
const Lib=preload("res://brochure/activity_library.gd")
const Words=preload("res://runtime/talk/words.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const DONE={"say":"say_done","show":"show_done","try":"join_in_done","walk":"walk_done","wait":"rest_done","question":"question_done","answers":"answers_done","scores":"scores_done","clap":"clap_done"}
const EARLY=14.      # Minutes before the start that people begin turning up.
const CLOSING=7.     # Minutes at the end for the last part.
var g
var M                # events.gd, which looks after all of them
var def:Dictionary
var entry:Dictionary # its line on the hotel schedule
var starts:=0.
var ends:=0.
var area:Dictionary
var stand:Dictionary # {at, way, places}
var pile:=Vector2.INF
var leader=null
var record:={}       # whoever is running it, in the register
var busy:=[]    # staff who were asked and could not get away
var heard:={}   # bystander -> when they last noticed the noise
var piped:={}   # bystander -> has said something about it
var people:=[]
var states:={}       # who -> how they are getting on
var stage:="waiting" # waiting, setup, gather, run, pack
var phase:=""        # start, during, finish
var todo:=[]
var step:={}
var step_for:=0.
var step_at:=0.
var last_pick:=-1
var clock:=0.
var wait:=0.
var voice
var over:=false
var why:=""
var teams:={}
var asked:=[]
var lead:={}         # what the leader is up to: walking round, standing on a mat
var items:=[]
var outdoors:=false
var next_remark:=0.
# For tuning and for tests.
var count:={"came":0,"good":0,"fine":0,"wobble":0,"refuse":0,"left":0,"most":0}

func setup(manager,row:Dictionary,at:float):
	M=manager
	g=M.g
	def=M.defs[row.event]
	entry=row
	starts=at
	ends=at+row.ends-row.starts
	voice=Voice.new()
	voice.begin(g.talk,self)

func title()->String:return entry.name
func room()->String:return area.get("name","")
func activity()->String:return def.activity
func most()->int:return mini(int(def.people[1]),stand.get("places",[]).size())
func running()->bool:return stage=="run"
func started()->bool:return stage in ["run","pack"]
# Is there room for one more, and is it still worth turning up?
func open()->bool:return not over and stage!="pack" and stand and people.size()<most() and g.minutes>starts-EARLY and g.minutes<lerpf(starts,ends,.4)
func ready()->Array:return people.filter(func(p):return states[p].at=="ready")
func first(p)->String:return g.register.of(p).get("first",p.identity.name)

# --- Words ------------------------------------------------------------------

func line(list:String,words:={},stickers:={})->Array:
	var choices:Array=def.get("lines",{}).get(list,[])
	if choices.is_empty() or M.common.get("lines",{}).has(list) and randf()<.25:choices=choices+M.common.get("lines",{}).get(list,[])
	if choices.is_empty():return []
	var least:int=choices.map(func(t):return M.said.get(t,0)).min()
	var text:String=choices.filter(func(t):return M.said.get(t,0)==least).pick_random()
	M.said[text]=least+1
	var odd:Array=Words.kinds.odd.duplicate()
	odd.shuffle()
	return g.talk.scribble(text,{"name":title().to_lower(),"place":room().to_lower() if room() else "place","leader":first(leader) if leader else "somebody"}.merged(words,true),{"1":[odd[0]],"2":[odd[1]],"plan":[def.icon]}.merged(stickers,true))

func speak(list:String,to=null,words:={},matters:=true):
	if leader==null:return
	var bits:=line(list,({"B":first(to)} if to else {"B":"you"}).merged(words,true))
	if bits.is_empty():return
	voice.add(leader,bits,matters)
	if leader.job or leader.moving():return
	var clip:Dictionary=M.clip(leader,def.get("leader",{}).get("talk",""))
	var hands:Dictionary=clip if clip else g.talk.gestures.pick(bits,.9)
	if hands and not leader.gesture:leader.gesture=hands

func remark(p,list:String,words:={}):
	if not is_instance_valid(p):return
	voice.add(p,line(list,{"A":first(leader) if leader else "","B":first(leader) if leader else ""}.merged(words,true)))

# --- Time -------------------------------------------------------------------

func tick(dt:float):
	clock+=dt
	for p in people:
		var s:Dictionary=states[p]
		if s.at in ["ready","hello","hover"] and is_instance_valid(p):look_at_front(p,dt)
	if leader and is_instance_valid(leader) and lead.get("at","")=="front" and not leader.job:turn(leader,focus(),dt)
	wait-=dt
	if wait>0.:return
	wait=.25
	if over:return
	for p in people.duplicate():
		if not fit(p):drop(p,"gone")
		else:attend(p,states[p])
	if leader and (not is_instance_valid(leader) or leader.is_queued_for_deletion() or leader.floor_id!=g.map_id or leader.asleep or leader==g.player):
		return finish("the leader has gone")
	if lead.has("owed") and leader.job and leader.job.phase=="nodes" and leader.job.key!=leader.job.doc.start:
		do_move(leader,lead.owed[0],lead.owed[1])
		lead.erase("owed")
	match stage:
		"waiting":find_leader()
		"setup":
			leader.mind.why="Getting ready for "+title()
			set_up()
		"gather":gather()
		"run":
			leader.mind.why="Running "+title()
			run()
		"pack":pack_up()
	count.most=maxi(count.most,people.size())

func turn(p,at:Vector2,dt:float):
	if p.moving() or p.job or p.action or p.asleep:return
	var way:Vector2=at-p.here
	if way.length()>.3:p.rotation.y=lerp_angle(p.rotation.y,atan2(way.x,way.y),minf(1.,dt*4.))

func look_at_front(p,dt:float):
	turn(p,leader.here if leader and is_instance_valid(leader) and stage!="waiting" else stand.at,dt)

func focus()->Vector2:
	var talking=lead.get("to")
	if talking!=null and is_instance_valid(talking):return talking.here
	return stand.at+stand.way*4.

# --- Whoever is running it --------------------------------------------------

func find_leader():
	var p=M.leader_for(self)
	if p==null:
		if g.minutes>starts+30.:finish("nobody came to run it")
		elif g.minutes>starts+3. and people and clock>next_remark:
			next_remark=clock+randf_range(9.,18.)
			remark(ready().pick_random() if ready() else people.pick_random(),"waiting")
		return
	leader=p
	record=g.register.of(p)
	leader.mind.leads=self
	leader.mind.plan=[]
	leader.mind.erase("flow")
	g.maintenance.cancel(leader)
	if leader.chat:leader.chat.leave(leader)
	if leader.job:leader.job.cancel()
	leader.mind.why="Getting ready for "+title()
	g.behaviour.log_event(leader,"Off to run "+title())
	stage="setup"
	lead={"at":"going","tries":0}

func set_up():
	if leader.job or leader.action:return
	if leader.here.distance_to(stand.at)>1.1:
		if leader.moving():return
		lead.tries+=1
		if lead.tries>6:
			g.jump_to(stand.at,leader)
			return
		leader.go(stand.at,.5,true)
		return
	if leader.moving():return
	if lead.at=="going":
		lead.at="laying out"
		lead.until=clock+3.
		leader.gesture=M.bare("clear_surface",leader)
		return
	if clock<lead.until:return
	lead={"at":"front"}
	if def.spots.has("mat"):lay_out()
	stage="gather"
	speak("setup")
	next_remark=clock+8.
	for p in people:
		if states[p].at in ["ready","hello"] and randf()<.5:p.gesture=g.talk.gestures.clips.nod

# A few mats stood on end beside the teacher, and one down for the teacher.
func lay_out():
	var side:Vector2=stand.way.orthogonal()
	for q in [stand.at+side*1.25,stand.at-side*1.25,stand.at+side*1.5-stand.way*.5,stand.at-side*1.5-stand.way*.5,stand.at+side*.95+stand.way*.4]:
		if g.spacing.walkable(g.world.routes,q) and M.stage.sees(stand.at,q):
			pile=q
			break
	if pile==Vector2.INF:pile=stand.at
	for i in 4:
		var at:Vector2=pile-stand.way*.12+Vector2.RIGHT.rotated(i*1.7)*.11
		items.append(M.put("yoga_mat_rolled",at,randf()*TAU,["Teal","Plum","Ochre"][i%3],.32))
	lead.mat=M.put(def.spots.mat,stand.at+stand.way*.45,yaw_of(stand.way)+PI)
	items.append(lead.mat)

static func yaw_of(way:Vector2)->float:return atan2(way.x,way.y)

func gather():
	var here:=ready().size()
	var need:=int(def.people[0])
	if g.minutes>=starts and (here>=need and people.all(func(p):return states[p].at in ["ready","free","greet"]) or here>0 and g.minutes>starts+7.):
		stage="run"
		phase="start"
		todo=[def.get("start",[])]
		if here<need:speak("few")
		return
	if g.minutes>starts+(40. if people else 24.):
		speak("nobody")
		if leader.mind.has("mood"):g.feelings.moment(leader,"negative","nobody came to "+title().to_lower())
		return finish("nobody came")
	if clock<next_remark:return
	next_remark=clock+randf_range(11.,20.)
	if g.minutes>starts+3. and here==0:speak("empty",null,{},false)
	elif randf()<.55:speak("gathering",null,{},false)
	elif here>1:remark(ready().pick_random(),"arriving")

# --- People turning up ------------------------------------------------------

func fit(p)->bool:
	return is_instance_valid(p) and not p.is_queued_for_deletion() and p.floor_id==g.map_id and p.visible and not p.asleep and p.mind and (p==g.player or p.orders=="Explore" and not p.mind.has("bedtime"))

func join(p):
	states[p]={"at":"free","since":g.minutes,"grumble":0,"tries":0,"place":{},"move":"","result":""}
	people.append(p)
	count.came+=1
	p.mind.event=self
	p.mind.plan=[]
	for key in ["hunt","awaited","resume"]:p.mind.erase(key)
	p.mind.why="Off to "+title()
	p.cooldown=.5

# Early on, lunch and the toilet still come first. Once they are settled they hold on.
func holds(p)->bool:
	if p==leader:return true
	var s:Dictionary=states.get(p,{})
	return not s.is_empty() and not (s.at in ["free","greet","hover"] and p.mind.needs)

func attend(p,s:Dictionary):
	match s.at:
		"free":
			if M.loose(p):
				s.at="find"
				s.until=g.minutes+18.
				if at_front():s.at="greet" if randf()<.94 else "find"
				# The mats come with the teacher, so hang about at the front until then.
				elif not def.spots.has("seats") and not started() and g.minutes<starts+8.:s.at="hover"
			elif g.minutes-s.since>20.:drop(p,"held up")
		"hover":
			if at_front():
				s.at="greet"
				s.until=g.minutes+18.
			elif started() or g.minutes>starts+8.:s.at="find"
			elif not s.has("post"):
				for i in 7:
					var q:Vector2=stand.at+stand.way.rotated(randf_range(-1.,1.))*randf_range(2.2,4.)
					if g.spacing.walkable(g.world.routes,q) and g.spacing.vacant(g,q,[p]) and p.go(q,.6):
						s.post=q
						return
				s.post=p.here
			elif not p.moving() and p.here.distance_to(s.post)>1.5 and s.tries<4:
				s.tries+=1
				p.go(s.post,.6)
		"greet":
			if p.mind.needs:return
			if not s.has("near"):
				# Say hello first. It is only polite.
				for i in 7:
					var q:Vector2=stand.at+stand.way.rotated(randf_range(-1.1,1.1))*randf_range(1.35,1.9)
					if g.spacing.walkable(g.world.routes,q) and g.spacing.vacant(g,q,[p]) and p.go(q,.6):
						s.near=true
						return
				s.at="find"
			elif not p.moving():
				if p.here.distance_to(leader.here if leader else stand.at)<3.:
					greet(p)
					s.at="hello"
					s.until=clock+randf_range(2.,3.4)
				else:s.at="find"
			elif g.minutes>s.until:s.at="find"
		"hello":
			if clock>s.until:s.at="find"
		"find":
			if s.place.is_empty():
				s.place=choose_place(p)
				if s.place.is_empty():
					remark(p,"full")
					return drop(p,"full")
				if started() and not s.get("late",false):
					s.late=true
					remark(p,"sorry late")
					if randf()<.6:speak("latecomer",p,{},false)
			s.until=g.minutes+26.
			s.at="fetch" if def.spots.has("mat") and pile!=Vector2.INF else "settle"
		"fetch":fetch(p,s)
		"carry":carry(p,s)
		"settle":settle(p,s)
		"ready":
			if s.place.has("obj") and p.job==null:
				# Got up, or somebody moved them on.
				if p==g.player:return drop(p,"wandered off")
				s.at="settle"
				s.tries+=1
				if s.tries>4:drop(p,"wandered off")
				return
			if s.place and not s.place.has("obj") and not p.moving() and p.here.distance_to(s.place.at)>1.2:p.go(s.place.at,.4)
			if p!=g.player and running():weigh_up(p,s)
		"roll up":roll_up(p,s)
	if s.at in ["fetch","carry","settle"] and g.minutes>s.until:drop(p,"held up")

func at_front()->bool:return stage=="gather" and lead.get("at","")=="front"

func greet(p):
	if leader==null:return
	var l:Dictionary=g.talk.tie(g.register.of(p),record.id)
	lead.to=p
	if l and l.bond>=40:remark(p,"hello again")
	else:remark(p,"hello")
	speak("greet",p,{},false)
	for pair in [[g.register.of(p),record],[record,g.register.of(p)]]:g.talk.introduce(pair[0],pair[1])
	p.gesture=g.talk.gestures.clips.nod

# Near friends if they have any. Show-offs go to the front and shy people don't.
func choose_place(p)->Dictionary:
	var r:Dictionary=g.register.of(p)
	var taken:=people.filter(func(q):return q!=p and states[q].place).map(func(q):return [q,states[q].place])
	var bold:float=(r.get("traits",{}).get("sociability",50)*.5+r.get("traits",{}).get("fun",50)*.5-50.)/50.
	var best:={}
	var top:=-INF
	for place in stand.places:
		if taken.any(func(t):return t[1]==place or place.has("obj") and t[1].get("obj")==place.obj and t[1].slot==place.slot):continue
		if place.has("obj") and not M.seat_free(p,place):continue
		var v:float=randf()*.8-stand.at.distance_to(place.at)*(.22+bold*.12)
		for t in taken:
			var gap:float=place.at.distance_to(t[1].at)
			var tie:Dictionary=g.talk.tie(r,g.register.of(t[0]).id)
			if tie.get("bond",0.)>=45:v+=maxf(0.,2.6-gap)*1.2
			# At a table, company is the whole point.
			elif place.has("obj") and is_same(t[1].get("obj"),place.obj):v+=.9
		if place.has("obj") and taken.filter(func(t):return is_same(t[1].get("obj"),place.obj)).size()>=5:v-=3.
		if v>top:
			top=v
			best=place
	return best

func fetch(p,s:Dictionary):
	if not s.has("got"):
		if not s.has("going"):
			s.going=true
			if not p.go(pile+stand.way*.5,1.1):s.at="settle"
			return
		if p.moving():return
		if p.here.distance_to(pile)>2.4:
			s.erase("going")
			s.tries+=1
			if s.tries>4:s.at="settle"
			return
		s.got=clock+1.5
		p.gesture=M.bare("small_pick_up",p)
		return
	if clock<s.got:return
	p.gesture={}
	p.work_clip=M.clip(p,"carry_yoga_mat")
	s.at="carry"

# They stand at the back of it, facing the front, and roll it out ahead of them.
func carry(p,s:Dictionary):
	var spot:Vector2=s.place.at-s.place.way*1.16
	if s.has("down"):
		if clock<s.down:return
		p.gesture={}
		p.work_clip={}
		s.place=s.place.merged({"obj":M.put(def.spots.mat,s.place.at,yaw_of(s.place.way)+PI),"slot":"front"})
		items.append(s.place.obj)
		s.at="settle"
		return
	if p.moving():return
	if p.here.distance_to(spot)>.75 and s.tries<6:
		s.tries+=1
		p.go(spot,.5,true)
		return
	s.down=clock+1.7
	p.rotation.y=yaw_of(s.place.way)
	p.work_clip={}
	p.gesture=M.bare("small_put_down",p)

func settle(p,s:Dictionary):
	if s.place.has("obj"):
		if p.job:
			if is_same(p.job.obj,s.place.obj):
				if p.job.phase=="nodes" and p.job.key!=p.job.doc.start:s.at="ready"
				return
			p.job.cancel()
			return
		if s.get("next",0.)>clock or p.action:return
		s.next=clock+1.2
		s.tries+=1
		if s.tries>9:
			s.place={"at":p.here,"way":-stand.way}
			s.at="ready"
			return
		if g.interact(p,s.place.obj,s.place.slot,true):hold_session(p.job)
		elif not def.spots.has("mat"):s.place={}
		if s.place.is_empty():s.at="find"
		return
	if p.moving():return
	if p.here.distance_to(s.place.at)>.8 and s.tries<7:
		s.tries+=1
		p.go(s.place.at,.45)
		return
	s.at="ready"

# On the mat or in the chair, and staying put until told otherwise.
func hold_session(s):
	s.scripted=true
	s.steady=true
	s.sequence=[["step_on","sit","mount"].filter(func(k):return s.doc.actions.has(k)).front()]
	s.lasting=[]

# --- The running order ------------------------------------------------------

func run():
	if lead.at=="round" and not lead.has("visit") and lead.get("round",0)<=0:back_to_front()
	if people.is_empty():
		speak("nobody")
		return finish("everybody left")
	if step:
		var spent:=clock-step_at
		if not call(DONE[step.kind],spent):return
		step={}
	if phase=="during" and g.minutes>=ends-CLOSING or phase=="start" and g.minutes>=ends-CLOSING*.5:
		phase="finish"
		todo=[def.get("finish",[])]
	for i in 40:
		if todo.is_empty():
			match phase:
				"start","during":
					phase="during"
					todo=[def.get("during",[])]
					if def.get("during",[]).is_empty():return
				_:
					stage="pack"
					step_at=clock
					return
		var next=todo.pop_front()
		if next is Array:
			todo=next.duplicate()+todo
			continue
		if next.has("in order"):todo=next["in order"].duplicate()+todo
		elif next.has("one of"):todo.push_front(pick(next["one of"]))
		elif next.has("times"):
			var n:=randi_range(int(next.times[0]),int(next.times[1])) if next.times is Array else int(next.times)
			for k in n:todo.push_front(next.do)
		elif next.has("chance"):
			if randf()<next.chance:todo.push_front(next.do)
		else:
			begin(next)
			return

# Not the same thing twice running, if there is a choice.
func pick(choices:Array)->Dictionary:
	var table:={}
	for i in choices.size():
		if i!=last_pick or choices.size()==1:table[i]=float(choices[i].get("often",1.))
	last_pick=Maker.weighted(table)
	return choices[last_pick]

func begin(n:Dictionary):
	var kind:=""
	for k in ["show","try","walk","wait","question","answers","scores","clap","say"]:
		if n.has(k):
			kind=k
			break
	step=n.merged({"kind":kind},true)
	step_at=clock
	var span=n.get("for",[4.,7.])
	step_for=randf_range(span[0],span[1])
	lead.to=null
	match kind:
		"say":speak(n.say,ready().pick_random() if n.get("to","")=="one" and ready() else null)
		"show":
			if n.has("say"):speak(n.say)
			leader_move(n.show,step_for)
		"try":
			if n.has("say"):speak(n.say)
			if n.get("lead",true):leader_move(n.try,step_for)
			elif randf()<.75:lead.round=mini(2,ready().size())
			for p in ready():attempt(p,n)
		"walk":lead.round=int(n.walk)
		"clap":
			if n.has("say"):speak(n.say)
			for p in ready():
				if randf()<.88 and not p.job:p.gesture=g.talk.gestures.clips.clap
				elif p.job:do_move(p,"chat",2.)
			if randf()<.6 and ready():remark(ready().pick_random(),"clap")
		"question":ask()
		"answers":step.at=0
		"scores":give_scores()

# Enough time for it to be said, or a few seconds if nobody can hear it.
func spoken(spent:float)->bool:return spent>1.2 and (voice.line_up.is_empty() and voice.wait<=.4 or spent>9.) and spent>(0. if g.talk.settings.values.on else 3.)
func say_done(spent:float)->bool:return spoken(spent)
func rest_done(spent:float)->bool:return spent>step_for
func clap_done(spent:float)->bool:return spent>3.2
func scores_done(spent:float)->bool:return spent>2. and spoken(spent)
func show_done(spent:float)->bool:
	if spent<step_for:return false
	still(leader)
	return true
func walk_done(spent:float)->bool:return not go_round() or spent>40.
func join_in_done(spent:float)->bool:
	if lead.get("round",0)>0 or lead.has("visit"):go_round()
	if step.get("loud",def.has("noise")):M.racket(self)
	if spent<step_for:return false
	if lead.has("visit") and spent<step_for+14.:return false
	lead.round=0
	if lead.at!="front" and not back_to_front():return spent>step_for+30.
	still(leader)
	for p in ready():still(p)
	afterwards()
	return true

# --- Moving about -----------------------------------------------------------

func leader_move(move:String,seconds:float):
	if lead.has("mat") and leader.job==null and lead.at=="front":
		if g.interact(leader,lead.mat,"front",true):
			hold_session(leader.job)
			lead.owed=[move,seconds]
			return
	do_move(leader,move,seconds)

# A move is something the mat or chair knows, a clip somebody can hold, or a dance step.
func do_move(p,move:String,seconds:float,wrong:=""):
	if p.job:
		if p.job.phase!="nodes" or not p.job.doc.actions.has(move):return
		p.job.choose(move,seconds)
		return
	if p.moving() or p.action:return
	var c:Dictionary=M.clip(p,wrong if wrong else move)
	if c:p.gesture=c

func still(p):
	if not is_instance_valid(p):return
	if p.job:p.job.repeat_left=0.
	elif p.gesture.get("loop",false):p.gesture={}

# Down among them, putting somebody's elbow right. Then back to the front.
func go_round()->bool:
	if lead.has("visit"):
		var v:Dictionary=lead.visit
		if not is_instance_valid(v.who) or v.who not in people or clock>v.until:
			lead.erase("visit")
			return true
		if leader.moving():return true
		if not v.has("said"):
			v.said=clock+2.6
			lead.to=v.who
			if leader.here.distance_to(v.who.here)<2.6:
				speak("help",v.who)
				var like:float=.5+g.talk.warmth(g.register.of(v.who),record)*.5
				if like>.35:g.feelings.shift(v.who.mind,2.)
				states[v.who].helped=true
				if like<.1 or randf()<.12:remark(v.who,"hands off")
				elif randf()<.45:remark(v.who,"thanks")
			return true
		if clock>v.said:lead.erase("visit")
		return true
	if lead.get("round",0)>0 and ready():
		if leader.job:
			if not leader.job.leaving:leader.job.cancel()
			return true
		lead.round-=1
		# Whoever is struggling most, if they have not been already.
		var choice:=ready()
		var needs:={}
		for p in choice:needs[p]=need(p)
		choice.sort_custom(func(a,b):return needs[a]>needs[b])
		var who=choice[0]
		for turn_ in [.9,-.9,1.7,-1.7,0.]:
			var q:Vector2=who.here+(-states[who].place.get("way",-stand.way)).rotated(turn_+PI)*1.15
			if g.spacing.walkable(g.world.routes,q) and M.stage.sees(q,who.here) and leader.go(q,.5):
				lead.at="round"
				lead.visit={"who":who,"until":clock+14.}
				return true
		return true
	return not back_to_front()

func need(p)->float:
	var s:Dictionary=states[p]
	return {"wobble":2.,"refuse":1.4,"fine":.5,"good":.2}.get(s.result,.4)-(2. if s.get("helped",false) else 0.)+randf()*.6

# Everybody is looking at that spot, so that is where the teacher belongs.
func back_to_front()->bool:
	if leader.job or lead.at=="front" and not leader.moving():
		lead.at="front"
		return true
	if leader.here.distance_to(stand.at)<.7 and not leader.moving():
		lead.at="front"
		lead.to=null
		return true
	if not leader.moving() and not leader.go(stand.at,.4,true):
		lead.tries=lead.get("tries",0)+1
		if lead.tries>12:
			g.jump_to(stand.at,leader)
			lead.tries=0
	return false

# --- Can they do it, and will they? -----------------------------------------

# Something mildly related, how often they have tried, how awake they are, and luck.
func able(p)->float:
	var t:Dictionary=g.register.of(p).get("traits",{})
	var v:=0.
	var total:=0.
	for key in def.get("skill",{}):
		v+=t.get(key,50)*def.skill[key]
		total+=absf(def.skill[key])
	v=v/(total*100.) if total>0. else .5
	return v+minf(.2,g.register.of(p).get("practice",{}).get(def.id,0)*.04)-g.feelings.weary(p.mind)*.2

func willing(p)->float:
	var r:Dictionary=g.register.of(p)
	var v:float=.95+(p.mind.mood-55.)*.003+g.feelings.taste(p,def.activity)*.05+g.talk.warmth(r,record)*.03
	return clampf(v-states[p].grumble*.05,.45,.995)

func attempt(p,n:Dictionary):
	var s:Dictionary=states[p]
	var hard:float=n.get("hard",.4)
	var v:float=able(p)-hard+.38+randfn(0.,.2)
	s.move=n.try
	if p==g.player:s.result="fine"
	elif randf()>willing(p):s.result="refuse"
	else:s.result="good" if v>.78 else "fine" if v>.12 else "wobble"
	count[s.result]+=1
	# Not everybody starts at once.
	s.owed=clock+randf_range(.2,1.8)
	s.owed_for=step_for*(randf_range(.25,.5) if s.result=="wobble" else randf_range(.85,1.))

func afterwards():
	var told:=0
	var list:=ready()
	list.shuffle()
	for p in list:
		var s:Dictionary=states[p]
		match s.result:
			"wobble":
				g.feelings.shift(p.mind,-.8)
				if g.register.of(p).get("traits",{}).get("temper",50)>58:s.grumble+=1
				if told<2 and randf()<.55:
					told+=1
					remark(p,"wobble")
					if randf()<.5:speak("encourage",p,{},false)
				# It is very hard not to look.
				for q in list:
					if q!=p and q.here.distance_to(p.here)<2.8 and randf()<.3 and not q.job:q.gesture=g.talk.gestures.clips.laugh
			"refuse":
				s.grumble+=1
				if told<2:
					told+=1
					remark(p,"refuse")
					if randf()<.4:speak("never mind",p,{},false)
			"good":
				g.feelings.shift(p.mind,1.4)
				if told<2 and randf()<.6:
					told+=1
					if randf()<.6:speak("praise",p,{},false)
					else:remark(p,"proud")
			"fine":
				g.feelings.shift(p.mind,.4)
				if told<1 and randf()<.12:
					told+=1
					remark(p,"comment")
		s.result=""

# Still worth being here?
func weigh_up(p,s:Dictionary):
	if s.has("owed") and clock>s.owed:
		s.erase("owed")
		if s.result=="refuse":
			if not p.job:p.gesture=g.talk.gestures.clips.no
		elif s.result=="wobble" and step.has("wrong"):do_move(p,s.move,s.owed_for,step.wrong)
		else:do_move(p,s.move,s.owed_for)
	if clock<s.get("think",0.):return
	s.think=clock+randf_range(8.,14.)
	if p.mind.needs.has("toilet") and g.behaviour.elapsed-p.mind.needs.toilet>45. and randf()<.3:
		remark(p,"excuse me")
		return drop(p,"toilet")
	if p.mind.energy<.12:
		remark(p,"worn out")
		return drop(p,"worn out")
	var temper:float=g.register.of(p).get("traits",{}).get("temper",50)
	if s.grumble>=2 and randf()<.08+s.grumble*.06+(temper-50.)*.003:
		remark(p,"storm off")
		if randf()<.6:speak("somebody left",p,{},false)
		g.feelings.moment(p,"negative","walked out of "+title().to_lower(),def.activity,{"topic":"event","event":title().to_lower(),"who":record.get("first",""),"id":record.get("id","")})
		var l:Dictionary=g.talk.tie(g.register.of(p),record.get("id",""))
		if l:l.bond=maxf(1.,l.bond-12.)
		count.left+=1
		# One person going gives everybody else ideas.
		for q in ready():
			if q!=p and g.talk.tie(g.register.of(q),g.register.of(p).id).get("bond",0.)>60 and randf()<.4:states[q].grumble+=1
		drop(p,"storm")

# --- Quizzes ----------------------------------------------------------------

func tables()->Dictionary:
	var out:={}
	for p in ready():
		var o=states[p].place.get("obj")
		var id:String=o.f.id if o else "standing"
		if not out.has(id):out[id]=[]
		out[id].append(p)
	return out

func ask():
	var choices:Array=range(def.questions.size()).filter(func(i):return M.said.get("%s/q%d"%[def.id,i],0)==range(def.questions.size()).map(func(k):return M.said.get("%s/q%d"%[def.id,k],0)).min() and not asked.any(func(a):return a.i==i))
	var i:int=choices.pick_random() if choices else randi()%def.questions.size()
	M.said["%s/q%d"%[def.id,i]]=M.said.get("%s/q%d"%[def.id,i],0)+1
	var odd:Array=Words.kinds.odd.duplicate()
	odd.shuffle()
	var gaps:={"1":[odd[0]],"2":[odd[1]],"3":[odd[2]]}
	var q:={"i":i,"gaps":gaps,"right":{}}
	asked.append(q)
	speak("question",null,{"n":asked.size()})
	voice.add(leader,g.talk.scribble(def.questions[i][0],{},gaps),true)
	step.confer=1
	for id in tables():
		if not teams.has(id):teams[id]={"name":name_team(id),"score":0}

func name_team(id:String)->String:
	var used:=teams.values().map(func(t):return t.name)
	var free:Array=def.get("teams",["Table one"]).filter(func(n):return n not in used)
	return free.pick_random() if free else "Table %d"%(teams.size()+1)

func question_done(spent:float)->bool:
	if spent<3. or not spoken(spent) and step.confer==1:return false
	if step.confer==1:
		step.confer=2
		step_at=clock
		var all:=tables()
		var chatty:=all.keys()
		chatty.shuffle()
		for id in all:
			# The cleverest person at the table does most of the work.
			var best:float=all[id].map(func(p):return able(p)).max()
			asked[-1].right[id]=randf()<clampf(.18+best*.6+all[id].size()*.03,.1,.92)
			for p in all[id]:
				if randf()<.5:do_move(p,"chat",3.)
				count.fine+=1
		if chatty:
			var p=all[chatty[0]].pick_random()
			remark(p,"confer",{"B":first(p)})
			if all[chatty[0]].size()>1:remark(all[chatty[0]].filter(func(q):return q!=p).pick_random(),"confer back",{"B":first(p)})
		return false
	return spent>step_for

func answers_done(spent:float)->bool:
	if not spoken(spent) or spent<1.5:return false
	step_at=clock
	if step.at>=asked.size():
		asked.clear()
		return true
	var q:Dictionary=asked[step.at]
	step.at+=1
	var bits:Array=line("answer",{"n":step.at})
	voice.add(leader,bits+[" "]+g.talk.scribble(def.questions[q.i][1],{},q.gaps),true)
	var all:=tables()
	for id in q.right:
		if teams.has(id) and q.right[id]:teams[id].score+=1
	var id=all.keys().pick_random() if all else ""
	if id and randf()<.6:remark(all[id].pick_random(),"knew it" if q.right.get(id,false) else "robbed")
	return false

func give_scores():
	var all:=tables()
	var order:=teams.keys().filter(func(id):return all.has(id))
	order.sort_custom(func(a,b):return teams[a].score<teams[b].score)
	for id in order.slice(maxi(0,order.size()-3)):
		speak("so far" if step.scores!="final" and id==order[-1] else "winner" if id==order[-1] else "score",null,{"team":teams[id].name,"points":teams[id].score})
	if order.is_empty() or step.scores!="final":return
	for p in all[order[-1]]:
		g.feelings.moment(p,"strong positive","won "+title().to_lower()+" with "+teams[order[-1]].name,def.activity,{"topic":"won"})
		g.talk.jot(g.register.of(p),"plan","write won",{"B":teams[order[0]].name if order.size()>1 else "everybody"},{"plan":[def.icon]})
	if order.size()>1:
		var sore:Array=all[order[0]].filter(func(p):return g.register.of(p).get("traits",{}).get("temper",50)>55)
		if sore:remark(sore.pick_random(),"robbed")

# --- Home time --------------------------------------------------------------

func pack_up():
	if not step.has("packing"):
		step={"packing":true}
		step_at=clock
		for p in people.duplicate():
			var s:Dictionary=states[p]
			reward(p,s)
			s.at="roll up"
			s.go=clock+randf_range(.5,7.)
		if record.get("job","")=="run_event" and g.commute.maybe_stay(record,leader,count.most):speak("staying")
	if people and clock-step_at<30.:return
	for p in people.duplicate():drop(p,"over")
	if leader.job:
		if not leader.job.leaving:leader.job.cancel()
		if clock-step_at<45.:return
	if not step.has("swept"):
		step.swept=clock+2.6
		leader.gesture=M.bare("clear_surface",leader)
		return
	if clock<step.swept:return
	finish("")

func reward(p,s:Dictionary):
	if s.at!="ready":return
	var r:Dictionary=g.register.of(p)
	if not r.has("practice"):r.practice={}
	r.practice[def.id]=r.practice.get(def.id,0)+1
	g.planner.did(p,def.activity)
	var liked:float=g.feelings.taste(p,def.activity)+(p.mind.mood-58.)*.02-s.grumble*.5+g.talk.warmth(r,record)*.4
	g.feelings.moment(p,"positive" if liked>-.35 else "negative",title().to_lower()+" with "+record.get("first","somebody"),def.activity,{"topic":"event","event":title().to_lower(),"who":record.get("first",""),"id":record.get("id","")})
	var l:Dictionary=g.talk.tie(r,record.get("id",""))
	if l:
		l.bond=clampf(l.bond+(9. if liked>0. else -4.),1.,99.)
		l.seen=g.minutes
		g.talk.title(l)
	var back:Dictionary=g.talk.tie(record,r.id)
	if back:back.bond=clampf(back.bond+3.,1.,99.)
	if randf()<.25:remark(p,"loved it" if liked>0. else "not for me")

func roll_up(p,s:Dictionary):
	if clock<s.go:return
	if p.job:
		if not p.job.leaving:p.job.cancel()
		return
	if def.spots.has("mat") and s.place.has("obj") and M.exists(s.place.obj):
		p.gesture=M.bare("small_pick_up",p)
		M.take_away(s.place.obj)
		items.erase(s.place.obj)
		s.go=clock+1.6
		return
	drop(p,"over")

func drop(p,reason:String):
	people.erase(p)
	var s:Dictionary=states.get(p,{})
	states.erase(p)
	if not is_instance_valid(p):return
	p.gesture={}
	p.work_clip={}
	if p.mind and is_same(p.mind.get("event"),self):p.mind.erase("event")
	if p.job and s.get("place",{}).has("obj") and is_same(p.job.obj,s.place.obj):p.job.cancel()
	p.cooldown=randf_range(.5,2.5)
	if reason not in ["over","gone",""]:g.behaviour.log_event(p,{"storm":"Walked out of ","toilet":"Slipped out of ","worn out":"Too tired for ","full":"No room at "}.get(reason,"Missed ")+title())

func finish(reason:String):
	if over:return
	over=true
	why=reason
	for p in people.duplicate():
		if is_instance_valid(p) and reason and states[p].at=="ready" and reason!="":g.feelings.moment(p,"negative",title().to_lower()+" never happened" if not started() else title().to_lower()+" stopped early",def.activity,{"topic":"missed"})
		drop(p,"over")
	for o in items:M.take_away(o)
	items.clear()
	if leader and is_instance_valid(leader):
		if leader.mind and is_same(leader.mind.get("leads"),self):leader.mind.erase("leads")
		if leader.job and leader.job.get("steady"):leader.job.cancel()
		leader.gesture={}
		leader.cooldown=1.5
		g.behaviour.log_event(leader,"Finished "+title() if not reason else title()+": "+reason)
	M.ended(self)
