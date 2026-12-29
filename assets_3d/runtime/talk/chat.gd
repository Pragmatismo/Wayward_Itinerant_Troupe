extends RefCounted
## One conversation, from hello to goodbye. Underneath it is a dice game: somebody
## says something, a d20 rolls, and the answer is a face from 0 to 5. What people
## actually say comes from the phrasebook, so no two turns need look alike.
const Words=preload("res://runtime/talk/words.gd")
const Maker=preload("res://runtime/guests/maker.gd")
const Mischief=preload("res://runtime/mischief.gd")
const MOST=6
const COLOURS=["c22f4e","1f6fc4","1b8a50","a5530a","7d49c9","0f7f86","b3268c","7a4a22"]
# How likely each sort of thing is to come up. Anything without a suitable line is left out.
const STRANGERS={"day trip":34,"same trip":16,"diary":4,"musing":14,"gossip":13,"headlines":6,"versus":15,"rate":16,"confess":6,"dream":4,"moan":10,"boast":8,"story":8,"food":9,"weather":7,"view":10,"tryit":10,"event":8,"flirt":13,"three":14,"scandal":30,"own up":12,"saw you":18,"wildlife":26}
const KNOWN={"day trip":46,"same trip":26,"diary":9,"musing":18,"gossip":17,"headlines":5,"versus":14,"rate":12,"confess":8,"dream":6,"moan":10,"boast":4,"story":10,"food":8,"weather":4,"view":8,"memory":10,"tryit":8,"event":8,"couple":18,"family":18,"staffroom":26,"three":16,"flirt":4,"joke":14,"scandal":34,"own up":26,"saw you":24,"wildlife":26}
var g
var talk
var people:=[]
var recs:={}
var mode:={}
var colours:={}
var regaled:=[]    # who has already said where they have been
var strangers:=false
var tags:={}
var left:=1.
var pace:="normal"
var stage:="hello"
var line_up:=[]
var rows:=[]
var transcript:=PackedStringArray()
var clock:=0.
var wait:=.3
var check:=0.
var tally:={}
var old:=[]
var heard:=[]
var kinds_used:=[]
var extra:={}
var last:=[]
var liked:={}
var loathed:={}
var noted:={}
var closing:=""
var over:=false
var decided:=false
# The outing they are on, if any. Then the talk goes along with what they are doing.
var outing=null
var settled:=false
# People changing places: who -> {"seat" or "ground", "step", "until"}.
var moves:={}
# Some days two people just click, or don't. It has nothing to do with who they are.
var spark:=randfn(0.,.35)
var cold:=false
var began:=0.
var turn:=0
# A tour guide, a yoga teacher or a quizmaster. They open every exchange if set.
var lead=null
# Set by the bubbles: thrown away by the player, or picked out.
var dismissed:=false
var serial:=0

# Somebody whose colour went to somebody else is written in grey.
func colour(p)->String:return colours.get(p,"6b7280")

func setup(owner,cast:Array,how:Dictionary):
	talk=owner
	g=talk.g
	mode=how
	began=g.minutes
	serial=talk.serial
	talk.serial+=1
	for p in cast:join(p,how[p])
	strangers=not talk.knows(recs[people[0]],recs[people[1]])
	look_round()

func join(p,how:String):
	people.append(p)
	mode[p]=how
	recs[p]=g.register.of(p)
	p.chat=self
	var id:String=recs[p].id
	tally[id]={"won":0,"rounds":0,"score":0.}
	var free:=COLOURS.filter(func(c):return c not in colours.values())
	colours[p]=free[hash(id)%free.size()] if free else COLOURS[hash(id)%COLOURS.size()]

func leave(p):
	people.erase(p)
	moves.erase(p)
	line_up=line_up.filter(func(l):return l.get("who")!=p)
	if is_instance_valid(p):
		p.chat=null
		p.gesture={}
	if lead==p:lead=null

func others(p)->Array:return people.filter(func(q):return q!=p)

# --- Where and when ---------------------------------------------------------

func look_round():
	tags=talk.surroundings(people[0],mode[people[0]])
	if people.size()>2:tags.three=true

# What is true for this pair, with a speaking.
func tags_for(a,b)->Dictionary:
	var t:=tags.duplicate()
	var ra:Dictionary=recs[a]
	var rb:Dictionary=recs[b]
	var tie:Dictionary=talk.tie(ra,rb.id)
	var back:Dictionary=talk.tie(rb,ra.id)
	if tie.is_empty() or tie.get("at",-INF)>=began:t.strangers=true
	else:
		t.known=true
		var says:String=tie.says
		if says in talk.PAIRS:t.couple=true
		elif says in talk.KIN:t.family=true
		elif tie.bond>=40:t.friends=true
	if ra.kind=="staff" and a.mind.has("shift") and rb.kind=="staff":t.staff=true
	elif rb.kind=="staff" and b.mind.has("shift") and strangers:t.staff=true
	if not t.has("family") and talk.fancies(ra,rb) and not (ra.kind=="staff" and a.mind.has("shift")):t.flirt=true
	if tie:t.merge(g.romance.tags(ra,tie,a.here))
	if tie.get("bond",0)>62 and back.get("bond",0)<48:t.smitten=true
	if tie.get("common",""):t.common=true
	if tie.get("gripe",""):t.gripe=true
	if tie and g.minutes-tie.get("seen",g.minutes)>240.:t.missed=true
	if talk.shared(ra,rb):t.joke=true
	if g.trips.shared(ra,rb):t.sametrip=true
	elif g.trips.tale(ra):t.trip=true
	if g.animals.memory(ra):t.beast=true
	if g.mischief.gossip(ra,rb):t.scandal=true
	if g.mischief.own(ra):
		t.guilty=true
		if g.mischief.own(ra).by:t.nicked=true
	if g.mischief.seen_you(ra,rb):t.sawyou=true
	var m:Dictionary=a.mind
	if m.energy<.3:t.tired=true
	if m.needs.has("hunger"):t.hungry=true
	if m.needs.has("thirst"):t.thirsty=true
	if m.needs.has("toilet"):t.toilet=true
	if m.mood<46.:t.bored=true
	var next:Dictionary=g.planner.next(ra)
	if next and next.why!="meal" and next.at<g.minutes+300.:t["due" if next.at<g.minutes+20. else "plans"]=true
	if g.planner.errand(ra):t.curious=true
	if m.drinks>=2 or b.mind.drinks>=2:t.drunk=true
	t["old" if ra.age>=58 else "young" if ra.age<30 else "middling"]=true
	return t

func racy(a,b)->bool:
	return talk.settings.values.spice>0. and talk.tie(recs[a],recs[b].id).get("says","") not in talk.KIN

# --- Time -------------------------------------------------------------------

func tick(dt:float):
	clock+=dt
	wait-=dt
	check-=dt
	if check<=0.:
		check=.25
		for p in people.duplicate():
			if not is_instance_valid(p) or not talk.fit(p,self):leave(p)
		if people.size()<2:
			over=true
			return talk.finish(self,"cut")
	for p in people:face(p,dt)
	for p in moves.keys():talk.shift(self,p)
	if wait>0.:return
	while line_up:
		var l:Dictionary=line_up.pop_front()
		if l.has("do"):
			call(l.do,l)
			continue
		if l.has("rest"):
			wait=l.rest
			return
		if not is_instance_valid(l.who) or l.who not in people:continue
		return say(l)
	if over:return talk.finish(self,"done")
	# Give them a moment to sit down again.
	if moves:return
	# Somebody has just walked off. Do not talk to thin air.
	if people.size()<2:
		check=0.
		return
	carry_on()
	if line_up.is_empty() and wait<=0.:wait=.2

func say(l:Dictionary):
	if rows.is_empty() or rows[-1].who!=l.who:turn+=1
	rows.append({"who":l.who,"bits":l.bits,"at":clock,"turn":turn,"dice":l.get("dice",0)})
	if rows.size()>12:rows.pop_front()
	transcript.append("%s: %s"%[recs[l.who].first,spell(l.bits)])
	var v:Dictionary=talk.settings.values
	var size:=0.
	for bit in l.bits:
		if bit is Dictionary:talk.g.planner.heard(recs.values(),bit.s)
	for bit in l.bits:size+=1.6 if bit is Dictionary else bit.length()*.12
	wait=v.show*clampf(.62+size*.085,.7,1.7)
	if line_up and line_up[0].get("who")!=l.who:wait+=v.gap
	else:wait*=.8
	talk.act_out(self,l)

static func spell(bits:Array)->String:
	var out:=""
	for bit in bits:out+="["+Words.name_of(bit.s)+"]" if bit is Dictionary else bit
	return out

# Turn towards whoever is talking.
func face(p,dt:float):
	if mode[p] not in ["standing","staff"] or p.moving() or p.job or p.action or p==g.player and g.mode in [2,3]:return
	var at:=Vector2.ZERO
	var who=rows[-1].who if rows else null
	if who!=null and is_instance_valid(who) and who!=p and who in people:at=who.here
	else:
		for q in others(p):at+=q.here/float(people.size()-1)
	var way:Vector2=at-p.here
	if way.length()>.1:p.rotation.y=lerp_angle(p.rotation.y,atan2(way.x,way.y),minf(1.,dt*5.))

# --- What happens next ------------------------------------------------------

func carry_on():
	if closing and stage!="off":
		stage="off"
		play("bye",speaker_for(closing),null,{closing:true})
		return
	look_round()
	match stage:
		"hello":hello()
		"names":
			stage="talk"
			if randf()<.8:play("names")
			for a in people:
				for b in others(a):talk.introduce(recs[a],recs[b])
		"talk":
			if left<=0.:
				stage="end"
				return
			# The ice is broken. Is this really the best place to do this?
			if not settled and left>=2.:
				settled=true
				if talk.settle(self):return
			chatter()
		"outing":commentary()
		"end":
			stage="off"
			# A good chat often ends with somebody suggesting something.
			if not decided and not strangers and (g.mischief.dare_chat(self) or randf()<.35 and decide()):return
			stage="off"
			goodbye()
		_:over=true

func hello():
	var a=people[0]
	var b=people[1]
	if strangers:
		var went:=play("hello",a,b)
		# A greeting has to land before anything else can happen.
		if went.get("face",3)>=3:
			stage="names"
			return
		cold=true
		stage="off"
		if randf()<.35:play("snub",a,b)
		return
	stage="talk"
	if talk.tie(recs[a],recs[b].id).get("bond",50)<26 and tags_for(a,b).has("gripe"):
		play("again",a,b)
		left=minf(left,1.)
	elif pace!="quick" and not talk.lately(recs[a],recs[b],50.):play("hi",a,b)

# Somebody chatty is likelier to start. Nobody gets left out for long.
func pick_speaker():
	if lead!=null and lead in people:return lead
	var table:={}
	for p in people:table[p]=.4+talk.gab(recs[p])*1.2+(.5 if rows and rows[-1].who!=p else 0.)
	return Maker.weighted(table)

func speaker_for(why:String):
	for p in people:
		if tags_for(p,others(p)[0]).has(why):return p
	return people[0]

func pick_listener(a):
	var table:={}
	for p in others(a):table[p]=1.+(.8 if rows and rows[-1].who!=p else 0.)
	return Maker.weighted(table)

func chatter():
	# Whoever has been out for the day gets it in early.
	for p in people:
		if p in regaled or p==g.player or not g.trips.bursting(recs[p]):continue
		var listener=pick_listener(p)
		regaled.append(p)
		if g.trips.shared(recs[p],recs[listener]) or randf()>.35+talk.gab(recs[p]):continue
		if play("day trip",p,listener):
			kinds_used.append("day trip")
			left-=1.
			if pace=="slow":pause()
			return
	var a=pick_speaker()
	var b=pick_listener(a)
	if not decided and not strangers and (pace!="slow" or left<4.) and randf()<.17 and decide():return
	var here:=tags_for(a,b)
	if pace=="slow" and randf()<.34 and play("quiet",a,b):
		left-=1.
		return pause()
	var table:Dictionary=(STRANGERS if strangers else KNOWN).duplicate()
	if pace=="quick":table={"aside":60,"musing":14,"gossip":10,"rate":12,"versus":10,"headlines":5,"event":8,"joke":14}
	for kind in table.keys():
		if kind in kinds_used.slice(-2):table[kind]*=.12
		if not talk.book.has(kind,here):table.erase(kind)
	var kind:String=Maker.weighted(table)
	kinds_used.append(kind)
	if kind=="joke":joke_again(a,b)
	else:play(kind,a,b)
	left-=1.
	if pace=="slow":pause()

# People who are comfortable do not have to fill every silence.
func pause():
	line_up.append({"rest":randf_range(3.,9.) if randf()<.45 else randf_range(9.,26.)})

func goodbye():
	var a=people[0]
	var b=people[1]
	if strangers and not cold:
		var fine:bool=people.all(func(p):return talk.enjoyed(self,p))
		if fine and randf()<.6:play("warm",a,b)
		play("bye" if fine or randf()<.3 else "bail",a if fine else grumpiest(),null)
	elif pace!="quick" and people.any(func(p):return mode[p] in ["standing","staff"]) and randf()<.7:play("bye",a,b)

func grumpiest():
	var worst=people[0]
	for p in people:
		if tally[recs[p].id].score<tally[recs[worst].id].score:worst=p
	return worst

# --- One exchange -----------------------------------------------------------

# Finds something that fits and puts it in the queue. Returns how it went down.
func play(kind:String,a=null,b=null,more:={})->Dictionary:
	if a==null:a=pick_speaker()
	if b==null:b=pick_listener(a)
	var t:=tags_for(a,b)
	t.merge(more)
	var skip:=heard.duplicate()
	if not racy(a,b):
		for beat in talk.book.kinds.get(kind,[]):
			if "spicy" in beat.slots.values():skip.append(beat.id)
	var beat:Dictionary=g.characters.line(recs[a],kind,t,skip,closing)
	if not beat:beat=talk.book.pick(kind,t,skip,closing)
	if beat.is_empty() or not racy(a,b) and "spicy" in beat.slots.values():return {}
	heard.append(beat.id)
	if heard.size()>26:heard.pop_front()
	return perform(beat,a,b)

func perform(beat:Dictionary,a,b,known:={})->Dictionary:
	var cast:={"A":a,"B":b}
	var rest:=people.filter(func(p):return p!=a and p!=b)
	for i in mini(4,rest.size()):cast["CDEF"[i]]=rest[i]
	var used:={}
	for n in beat.slots:used[n]=choose(beat.slots[n],a,b,used.values())
	weigh(beat.judge,a,b,beat.slots,used)
	var went:=known if known else answer(beat.judge,a,b,used)
	var kind:String=beat.id.get_slice(":",0)
	var context:={"used":used,"went":went,"who":someone(a),"cast":cast,"about":g.mischief.subject(kind,recs[a],recs[b])}
	var agreed:bool=went.face>=3
	var quiet=null
	var maybe:=-1
	var shown:=false
	var opened:=false
	var run:=[]
	for l in beat.lines:
		var p=cast.get(l.who)
		if p==null:continue
		var m:String=l.marks
		if "+" in m and not agreed or "-" in m and agreed:continue
		# Optional lines in a row go together, so nobody answers something that was never said.
		if "?" in m:
			if maybe<0:maybe=int(randf()>.45)
			if not maybe:continue
		else:maybe=-1
		var gab:float=talk.gab(recs[p])
		if "~" in m and randf()>gab*1.5-.25:continue
		if quiet!=null and p!=quiet:quiet=null
		if "." in m:
			if randf()>(.62-gab)*2.2:continue
			quiet=p
		elif quiet==p:continue
		var text:String=talk.book.choose(l.text)
		if not opened and gab>.6 and randf()<.22 and text.length()<26 and (KNOWN.has(kind) or STRANGERS.has(kind)):text=ramble(text)
		opened=true
		var bits:=fill(text,p,context)
		if bits.is_empty():continue
		var line:={"who":p,"bits":bits}
		if p==b and not shown:
			line.dice=went.dice
			shown=true
		line_up.append(line)
		var here:=bits.filter(func(x):return x is Dictionary and Words.all.get(x.s,{}).get("kind","face") not in ["face","sign"]).map(func(x):return x.s)
		if here.size()>1 or here and run.is_empty():run=here
	g.mischief.passed_on(kind,recs[a],recs[b])
	var apart:=[]
	for id in run:
		if id not in apart:apart.append(id)
	if apart:last=apart.slice(0,3)
	line_up.append({"do":"score","a":a,"b":b,"went":went,"judge":beat.judge,"used":used,"notes":beat.notes,"context":context})
	for n in used:
		if Words.all.get(used[n],{}).get("kind") in Words.ODD:old.append(used[n])
	while old.size()>5:old.pop_front()
	# A natural twenty has them both in bits, and it might stick.
	if went.dice==20 and last and (KNOWN.has(kind) or STRANGERS.has(kind)) and kind!="joke":
		extra.last=last.duplicate()
		# One sticker is not much of a joke on its own.
		for id in old:
			if extra.last.size()<2 and id not in extra.last:extra.last.append(id)
		var laugh:Dictionary=talk.book.pick("laugh",{"three":true} if people.size()>2 else {},heard)
		if laugh:
			heard.append(laugh.id)
			perform(laugh,a,b,{"face":5,"real":5.,"dice":0})
			line_up.append({"do":"keep","a":a,"b":b,"stickers":extra.last})
	return went

func ramble(text:String)->String:
	var head:String=talk.book.loose.get("so",["So,"]).pick_random()
	var first:=text.get_slice(" ",0)
	if head.ends_with(",") and first not in ["I","I'm","I've","I'll","I'd"] and not text.begins_with("[") and not text.begins_with("{"):text=text.left(1).to_lower()+text.substr(1)
	return head+" "+text

# --- Stickers ---------------------------------------------------------------

func choose(kind:String,a,b,taken:Array)->String:
	var pool:Array=[]
	match kind:
		"here":pool=talk.local
		"event":pool=talk.events
		"":
			if old and randf()<.2:
				var back=old.pick_random()
				if back not in taken:return back
			# Something they have been meaning to ask somebody about.
			var ask:String=talk.g.planner.errand(recs[a]) if recs.has(a) and randf()<.07 else ""
			if ask and ask not in taken:return ask
			pool=Words.kinds.odd
		_:pool=Words.kinds.get(kind,Words.kinds.odd)
	if pool.is_empty():pool=Words.kinds.activity
	var spice:float=talk.settings.values.spice if racy(a,b) else 0.
	var id:=""
	for i in 24:
		id=pool.pick_random()
		if id in taken:continue
		if kind!="spicy":
			var saucy:bool=Words.all.get(id,{}).get("spicy",false)
			if saucy and randf()>spice:continue
			if not saucy and kind=="" and spice>1. and randf()<(spice-1.)*.35:continue
		return id
	return id

# Nobody brings up something they have no feelings about.
func weigh(judge:Array,a,b,slots:Dictionary,used:Dictionary):
	if judge[0] in ["like","hate"] and used.has(judge[1]):
		var way:=1. if judge[0]=="like" else -1.
		var best:String=used[judge[1]]
		var score:=Words.opinion(recs[a],best)*way
		for i in 6:
			var id:=choose(slots[judge[1]],a,b,used.values())
			var v:=Words.opinion(recs[a],id)*way+randf()*.3
			if v>score:
				score=v
				best=id
		used[judge[1]]=best
	elif judge.size()>2 and used.has(judge[0]) and used.has(judge[2]) and Words.opinion(recs[a],used[judge[0]])<Words.opinion(recs[a],used[judge[2]]):
		var swap=used[judge[0]]
		used[judge[0]]=used[judge[2]]
		used[judge[2]]=swap

func someone(p)->String:
	var here:=people.map(func(q):return recs[q].id)
	var r:Dictionary=recs[p]
	var names:Array=(r.links+r.get("met",[])).filter(func(l):return l.id not in here).map(func(l):return l.first)
	if names and randf()<.75:return names.pick_random()
	var pack:Dictionary=g.register.maker.names.get(r.get("pack",""),{})
	return pack.get(["she_old","he_old","she_young","he_young"].pick_random(),["Keith"]).pick_random()

# Turns a written line into words and stickers.
func fill(text:String,p,context:Dictionary)->Array:
	if text.contains("{tale}") or text.contains("{trip}"):
		var teller:Dictionary=recs[context.cast.A]
		var t:Dictionary=g.trips.tale(teller)
		if t.is_empty():return []
		text=text.replace("{trip}",t.did).replace("{tale}",g.trips.tell(teller) if text.contains("{tale}") else "")
	if text.contains("{beast}") or text.contains("{antic}"):
		var met:Dictionary=g.animals.memory(recs[context.cast.A])
		if met.is_empty():return []
		text=Mischief.start_big(text.replace("{beast}",met.what).replace("{antic}",met.antic))
	if text.contains("{deed}") or text.contains("{culprit}") or text.contains("{by}"):
		var s:Dictionary=context.get("about",{})
		if s.is_empty() or text.contains("{by}") and not s.get("by",""):return []
		text=Mischief.start_big(text.replace("{deed}",s.deed).replace("{culprit}",s.first).replace("{by}",s.get("by","")))
	for key in context.cast:text=text.replace("{%s}"%key,recs[context.cast[key]].first)
	text=text.replace("{who}",context.who).replace("{town}",recs[p].get("home","home")).replace("{score}",str(extra.get("score","1–0"))).replace("{time}",str(extra.get("time","later"))).replace("{when}",when(recs[p])).replace("{job}",g.register.maker.card(recs[p].job).a)
	if text.contains("{place}"):text=text.replace("{place}",g.behaviour.place(p.here) if g.behaviour.place(p.here) else "here")
	var bits:=[]
	var at:=0
	for m in talk.book.slots.search_all(text):
		var ids:=resolve(m.get_string(1),p,context)
		if ids.is_empty():return []
		if m.get_start()>at:bits.append(text.substr(at,m.get_start()-at))
		for i in ids.size():
			if i:bits.append(" ")
			bits.append({"s":ids[i]})
		at=m.get_end()
	if at<text.length():bits.append(text.substr(at))
	return bits

func when(r:Dictionary)->String:
	var e:Dictionary=g.planner.next(r)
	return talk.Lib.clock(e.at) if e else "later"

func resolve(slot:String,p,context:Dictionary)->Array:
	var n:=slot.get_slice(":",0)
	if context.used.has(n):return [context.used[n]]
	var r:Dictionary=recs[p]
	var b=context.cast.A if p==context.cast.B else context.cast.B
	match n:
		"face":return ["face%d"%context.went.face]
		"old":return [old[0] if old else choose("",p,b,[])]
		"love":return [Words.icon(r.loves.pick_random())] if r.loves else []
		"hate":return [Words.icon(r.hates.pick_random())] if r.hates else []
		"secret":return [Words.icon(r.secret)] if r.secret else []
		"now":return [talk.sky()]
		"trip":
			var t:Dictionary=g.trips.tale(recs[context.cast.A])
			return [t.icon] if t else []
		"beast":
			var met:Dictionary=g.animals.memory(recs[context.cast.A])
			return [met.sticker] if met else []
		"next":
			var e:Dictionary=g.planner.next(r)
			return [Words.icon(e.id)] if e and e.why!="meal" else []
		"ask":return [g.planner.errand(r)] if g.planner.errand(r) else []
		"rumour":
			var s:Dictionary=context.get("about",{})
			return s.extra if s.get("extra") else [context.used[1] if context.used.has(1) else Words.kinds.odd.pick_random()] if s else []
		"last":return extra.get("last",last)
		"joke","plan","owed","meet":return extra.get(n,[])
		"common","gripe":
			var tie:Dictionary=talk.tie(r,recs[b].id)
			if not tie.get(n,""):tie=talk.tie(recs[b],r.id)
			return [tie[n]] if tie.get(n,"") else []
	if Words.all.has(n):return [n]
	push_warning("Nobody knows what [%s] is"%slot)
	return []

# --- Dice -------------------------------------------------------------------

# How the listener takes it. "real" is what they think. "face" is what they show.
func answer(judge:Array,a,b,used:Dictionary)->Dictionary:
	var ra:Dictionary=recs[a]
	var rb:Dictionary=recs[b]
	var warm:float=talk.warmth(rb,ra)
	var v:=0.
	match judge[0]:
		"like":v=Words.opinion(rb,used[judge[1]])*1.5+warm*.6
		"hate":v=-Words.opinion(rb,used[judge[1]])*1.5+warm*.6
		"none":v=.8+warm*.5+taste(rb,used)
		"vibe":v=.12+warm*.9+(rb.traits.get("sociability",50)-50.)/100.+taste(rb,used)
		_:v=(Words.opinion(rb,used[judge[0]])-Words.opinion(rb,used[judge[2]]))*1.35+warm*.5+.1
	v+=spark
	if b.mind.has("mood"):v+=(b.mind.mood-58.)/80.
	return roll(rb,v,strangers)

# Whatever was said was about something, so it always counts for a little. A nudge, never
# the answer: the dice are worth four times as much.
static func taste(r:Dictionary,used:Dictionary)->float:
	var sum:=0.
	for n in used:sum+=Words.opinion(r,used[n])
	return clampf(sum/maxf(1.,used.size())*.7,-.4,.4)

static func roll(r:Dictionary,v:float,polite:bool)->Dictionary:
	var d:=randi_range(1,20)
	var real:=2.05+v+(d-10.5)*.155
	if d==20:real=maxf(real,4.6)
	elif d==1:real=minf(real,.8)
	real=clampf(real,0.,5.)
	# Kind people nod along, which is how one-sided friendships start.
	var shown:=real
	if real<3.:shown+=clampf((r.traits.get("pleasant",50)+r.traits.get("rules",50)-90.)/60.,0.,1.)*(1.1 if polite else .5)
	elif r.traits.get("temper",50)>75:shown-=.3
	return {"dice":d,"real":real,"face":clampi(roundi(shown),0,5)}

func score(l:Dictionary):
	if not is_instance_valid(l.a) or not is_instance_valid(l.b):return
	var ra:Dictionary=recs[l.a]
	var rb:Dictionary=recs[l.b]
	for entry in [[l.a,ra,rb,float(l.went.face)],[l.b,rb,ra,float(l.went.real)]]:
		var t:Dictionary=tally[entry[1].id]
		t.rounds+=1
		t.won+=1 if entry[3]>=2.5 else 0
		t.score+=entry[3]-2.5
		var m:Dictionary=entry[0].mind
		if m.has("mood"):g.feelings.shift(m,clampf(entry[3]-2.4,-2.,2.6)*.45)
		var tie:Dictionary=talk.tie(entry[1],entry[2].id)
		if tie:tie.bond=clampf(tie.bond+(entry[3]-2.3)*(.35 if tie.bond<80 else .12),1.,99.)
	# What they agreed on, and what they will never agree on.
	var about:=""
	if l.judge[0] in ["like","hate"]:about=l.used.get(l.judge[1],"")
	elif l.judge.size()>2:about=l.used.get(l.judge[0],"")
	if about:
		if l.went.real>=4. and l.judge[0]!="hate":liked[about]=l.went.real
		elif l.went.face<=1:loathed[about]=l.went.real
	for n in l.notes:
		if "+" in n.marks and l.went.face<3 or "-" in n.marks and l.went.face>=3:continue
		var p=l.context.cast.get(n.who)
		if p==null or noted.has(p) or randf()>.4:continue
		noted[p]=true
		var bits:=fill(talk.book.choose(n.text),p,l.context)
		if bits:talk.note(recs[p],"said",bits)

func keep(l:Dictionary):
	if is_instance_valid(l.a) and is_instance_valid(l.b):talk.new_joke(self,l.a,l.b,l.stickers)

func joke_again(a,b):
	var joke:Dictionary=talk.shared(recs[a],recs[b])
	if joke.is_empty():return
	extra.joke=joke.stickers.duplicate()
	var tired:=randf()<clampf((joke.told-4)*.13,0.,.8)
	var beat:Dictionary=talk.book.pick("stale" if tired else "joke",tags_for(a,b),heard)
	if beat.is_empty():return
	heard.append(beat.id)
	perform(beat,a,b,{"dice":0,"face":2 if tired else 5,"real":1.6 if tired else 4.6})
	talk.told(joke,tired)

# --- Deciding what to do ----------------------------------------------------

# Anything from two to six people settling on something they can all face.
func decide()->bool:
	decided=true
	var team:Array=people.filter(func(p):return talk.can_plan(p))
	if team.size()<2 or team.size()<people.size():return false
	# Something is on later. Worth making an arrangement.
	var on:Dictionary=talk.outings.upcoming(team) if randf()<.4 else {}
	if on and plan_ahead(team,on):return true
	var options:Array=talk.options(team)
	if options.is_empty():return false
	var tried:=[]
	var table:={}
	for p in team:table[p]=pow(maxf(12.,recs[p].traits.get("sociability",50)),1.6)
	var best:={}
	for attempt in mini(3,options.size()):
		var a=Maker.weighted(table)
		table[a]*=.25
		var owed:Dictionary=talk.owed(recs[a],team.map(func(p):return recs[p].id),options) if attempt==0 else {}
		var id:String=owed.id if owed else talk.favourite(a,options.filter(func(o):return o not in tried))
		if not id:break
		tried.append(id)
		extra.plan=[Words.icon(id)]
		var answers:={}
		for p in team:
			if p!=a:answers[p]=talk.keen(p,recs[a],id,2.2 if owed else 0.)
		say_list("cash" if owed else "suggest",a,answers.keys()[0],answers.values()[0])
		var low:=5
		var low_who=null
		var sum:=0
		for p in answers:
			if not owed or p!=answers.keys()[0]:say_list("answer%d"%answers[p].face,a,p,answers[p])
			sum+=answers[p].face
			if low_who==null or answers[p].face<low:
				low=answers[p].face
				low_who=p
		var mean:=float(sum)/answers.size()
		if best.is_empty() or mean>best.mean:best={"mean":mean,"id":id,"who":a,"answers":answers}
		if low>=2 and mean>=2.5:
			say_list("deal",a,low_who,{"face":4,"real":4.,"dice":0})
			line_up.append({"do":"go","faces":faces(answers),"team":team,"id":id,"who":a,"paid":owed})
			return true
		# One person holding out can be bought off with next time.
		if low==1 and mean>=2. or low==2:
			var swap:String=talk.favourite(low_who,options.filter(func(o):return o!=id))
			if swap and randf()<.35+recs[low_who].traits.get("pleasant",50)*.005:
				extra.owed=[Words.icon(swap)]
				say_list("owe",a,low_who,{"face":3,"real":2.6,"dice":0})
				line_up.append({"do":"go","faces":faces(answers),"team":team,"id":id,"who":a,"promise":{"to":low_who,"id":swap}})
				return true
	# Nobody can agree, so go separately and meet up again after.
	var a=best.who
	var b=null
	for p in best.answers:
		if b==null or best.answers[p].face<best.answers[b].face:b=p
	var other:String=talk.favourite(b,options.filter(func(o):return o!=best.id))
	if not other:return true
	extra.plan=[Words.icon(best.id)]
	extra.owed=[Words.icon(other)]
	var meet:String=talk.meeting_place()
	extra.meet=[Words.icon(meet)]
	say_list("split",a,b,{"face":3,"real":3.,"dice":0})
	var going:=team.filter(func(p):return p==a or best.answers[p].face>=3)
	line_up.append({"do":"part","one":going,"two":team.filter(func(p):return p not in going),"id":best.id,"other":other,"meet":meet})
	return true

static func faces(answers:Dictionary)->Dictionary:
	var out:={}
	for p in answers:out[p]=answers[p].face
	return out

func plan_ahead(team:Array,on:Dictionary)->bool:
	extra.plan=[Words.icon(on.id)]
	extra.time=talk.Lib.clock(on.at)
	var a=on.get("from",pick_speaker())
	if a not in team:a=team[0]
	var coming:=[a]
	var first:=true
	for p in team:
		if p==a:continue
		# Already going, so there is nothing to ask.
		if on.get("in",[]).has(p):
			coming.append(p)
			continue
		var went:Dictionary=talk.keen(p,recs[a],on.id,.4)
		say_list("later" if first else "answer%d"%went.face,a,p,went)
		if first:say_list("answer%d"%went.face,a,p,went)
		first=false
		if went.face>=2:coming.append(p)
	if coming.size()>1:line_up.append({"do":"later","team":coming,"id":on.id,"at":on.at})
	return true

func say_list(kind:String,a,b,went:Dictionary):
	var beat:Dictionary=talk.book.pick(kind,tags_for(a,b),heard)
	if beat.is_empty():return
	heard.append(beat.id)
	perform(beat,a,b,went)

func later(l:Dictionary):
	talk.agreed_later(self,l)

func go(l:Dictionary):
	talk.agreed(self,l)
	left=0.
	stage="off"
	over=true

func dared(l:Dictionary):
	g.mischief.dared(l.team,l.thing)
	left=0.
	stage="off"
	over=true

func part(l:Dictionary):
	talk.parted(self,l)
	left=0.
	stage="off"
	over=true

# Said while walking somewhere, waiting for a go or watching. Plenty of gaps.
func commentary():
	if outing==null:
		stage="end"
		return
	if outing.get("love",false):
		if outing.get("brief",false):over=true
		else:g.romance.together.say(self)
		return
	extra.plan=[Words.icon(outing.id)]
	var players:Array=outing.turn.get("people",[])
	var idle:=people.filter(func(p):return p not in players)
	var a=pick_speaker()
	# Mostly the ones with nothing to do, though people do like to talk while they play.
	if a in players and idle and randf()<.75:a=idle.pick_random()
	var b=pick_listener(a)
	if b in players and idle.size()>1 and randf()<.6:b=idle.filter(func(p):return p!=a).pick_random()
	if b==null:b=pick_listener(a)
	var here:=tags_for(a,b)
	var table:Dictionary=talk.outings.topic(outing)
	for kind in table.keys():
		if kind in kinds_used.slice(-2):table[kind]*=.2
		if not talk.book.has(kind,here):table.erase(kind)
	if table.is_empty():return
	var kind:String=Maker.weighted(table)
	kinds_used.append(kind)
	if kind=="joke":joke_again(a,b)
	else:play(kind,a,b)
	line_up.append({"rest":randf_range(3.,9.)*(1.5-talk.gab(recs[a])*.6)})

func wander(l:Dictionary):
	if is_instance_valid(l.who) and l.who in people:leave(l.who)

# Asked to wrap up: a need, a bedtime, a shift. False if there is nothing to wait for.
func excuse(why:String,who=null)->bool:
	if outing!=null and outing.get("love",false):
		if who!=null:g.romance.drop(who)
		return false
	if outing!=null:
		# The others carry on without them.
		if who!=null:talk.outings.drop(who,outing)
		return false
	if not closing:
		closing=why
		talk.stay_put(self)
		line_up.clear()
		wait=minf(wait,1.2)
	return true
