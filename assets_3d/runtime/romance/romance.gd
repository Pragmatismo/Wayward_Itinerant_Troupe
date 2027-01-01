extends RefCounted
## Love. Who loves whom, how people get there, and how far they will go in company.
##
## Holding hands and an arm round somebody are fine anywhere. A quick kiss is fine where
## people are enjoying themselves. Anything more wants somewhere peaceful, and how many
## people can be about before the two of them stop is down to what they are like.
##
## Everything is kept on the register beside their friendships, so it lasts as long as
## they do. together.gd does the doing.
const Setting=preload("res://runtime/romance/setting.gd")
const Hands=preload("res://runtime/romance/hands.gd")
const Together=preload("res://runtime/romance/together.gd")
const Touch=preload("res://runtime/romance/touch.gd")
const DAY=1440.
const ADULT=21
# Wanting to see somebody again starts at 10. Saying so waits until 55.
const SWEET_ON=10.
const TELL=55.
enum {HOLD,PECK,CLOSE,KISS}
var g
var setting=Setting.new()
var hands=Hands.new()
var together=Together.new()
var pairs:=[]      # couples here now: {a, b, la, lb, key, sweet}
var state:={}      # pair key -> when they last had a moment, and so on
var wait:=0.
var last:=-1.
# For tuning and for tests.
var count:={"started":0,"finished":0,"kisses":0,"pecks":0,"shy":0,"told":0,"yes":0,"cheered":0,"kinds":{},"why":{}}

func setup(game):
	g=game
	setting.g=game
	hands.g=game
	together.g=game
	together.love=self
	together.supper.g=game
	together.supper.love=self
	together.supper.team=together

func amount()->float:return g.talk.settings.values.romance

func floor_changed():
	together.reset()
	hands.reset()
	setting.floor_changed()
	pairs.clear()
	wait=0.

func of(p)->Dictionary:return p.mind.get("together",{}) if is_instance_valid(p) and p.mind else {}
func has(p)->bool:return not of(p).is_empty()
# They have left the floor.
func gone(p):
	drop(p)
	hands.part(p)
	pairs=pairs.filter(func(w):return w.a!=p and w.b!=p)
func drop(p):together.end(of(p),"") if has(p) else null
# Nothing else gets to tell them what to do for the moment, apart from nature.
func holds(p)->bool:
	var o:=of(p)
	return not o.is_empty() and not (o.stage=="break" and is_same(o.gone,p) and p.mind.needs.has("toilet"))

# --- Who and how much -------------------------------------------------------

static func hash_of(a:Dictionary,b:Dictionary,what:String)->float:
	var ids:=[a.id,b.id]
	ids.sort()
	return (hash("%s/%s/%s"%[ids[0],ids[1],what])%1000)/1000.

func related(a:Dictionary,b:Dictionary)->bool:
	return g.talk.tie(a,b.id).get("says","") in g.talk.KIN or g.talk.tie(b,a.id).get("says","") in g.talk.KIN

# People who came as a couple already love each other, some more easily than others.
func ensure(r:Dictionary,l:Dictionary):
	if l.has("love"):return
	l.love=clampf(l.bond*.62+l.click*.30+randf_range(6.,24.),25.,99.)
	l.sweet=true

func sweethearts(a:Dictionary,b:Dictionary)->bool:
	var l:Dictionary=g.talk.tie(a,b.id)
	return l.get("says","") in g.talk.PAIRS and a.kind=="guest" and b.kind=="guest"

# Everybody downstairs with somebody they love, or are beginning to.
func look_about():
	pairs.clear()
	var here:={}
	for p in g.local_cast():
		if p==g.player or not p.mind or not p.visible or p.mind.has("shift"):continue
		var r:Dictionary=g.register.of(p)
		if r.get("kind")=="guest":here[r.id]=p
	for id in here:
		var r:Dictionary=g.register.of(here[id])
		for l in r.links+r.get("met",[]):
			if not here.has(l.id) or l.id<id:continue
			var them:Dictionary=g.register.of(here[l.id])
			var back:Dictionary=g.talk.tie(them,id)
			if back.is_empty():continue
			if mini(r.get("age",0),them.get("age",0))<ADULT:continue
			var sweet:bool=l.says in g.talk.PAIRS
			if sweet:
				ensure(r,l)
				ensure(them,back)
			elif not (l.get("heart",0.)>=SWEET_ON and back.get("heart",0.)>=SWEET_ON and not l.has("no") and may(r,them)):continue
			pairs.append({"a":here[id],"b":here[l.id],"la":l,"lb":back,"key":g.talk.pair(r,them),"sweet":sweet})

# A couple put down next to somewhere made for two did not come for the gate.
func at_home():
	look_about()
	for w in pairs:
		if not w.sweet or has(w.a) or has(w.b) or not together.can(w.a) or not together.can(w.b):continue
		var mid:Vector2=(w.a.here+w.b.here)*.5
		if w.a.here.distance_to(w.b.here)>4.:continue
		for s in together.seat_pairs(w.a,mid,4.):
			if g.graph_for(w.a,s.seats[0][0]).has("together") and together.begin(w,w.a,"seat",s):break

func pair_of(p)->Dictionary:
	var best:={}
	for w in pairs:
		if w.a!=p and w.b!=p:continue
		if best.is_empty() or w.sweet and not best.sweet or w.sweet==best.sweet and heart(w)>heart(best):best=w
	return best

func partner(p):
	var w:=pair_of(p)
	if w.is_empty() or not w.sweet:return null
	return w.b if w.a==p else w.a

# How strongly the two of them feel, taking the cooler of the two a bit more seriously.
static func heart(w:Dictionary)->float:
	var x:float=w.la.get("love",w.la.get("heart",0.))
	var y:float=w.lb.get("love",w.lb.get("heart",0.))
	return minf(x,y)*.6+(x+y)*.2

# Free, grown up and near enough in age, and not each other's brother. Nothing else matters.
func may(a:Dictionary,b:Dictionary)->bool:
	if a.get("kind")!="guest" or b.get("kind")!="guest" or related(a,b) or a.get("age",0)<ADULT or b.get("age",0)<ADULT:return false
	for r in [a,b]:if r.get("status","") not in ["single","divorced","widowed"]:return false
	return absi(a.age-b.age)<=maxi(15,int(minf(a.age,b.age)*.42))

# --- Nerve ------------------------------------------------------------------

# How much being looked at bothers somebody. 0 cannot bear it, 1 has not noticed.
static func bold(r:Dictionary)->float:
	var t:Dictionary=r.get("traits",{})
	return clampf((t.get("sociability",50)*.42+t.get("fun",50)*.23+t.get("adventure",50)*.15+(100.-t.get("rules",50))*.20)/100.,0.,1.)

func nerve(a,b)->float:
	var x:=bold(g.register.of(a))
	var y:=bold(g.register.of(b))
	return minf(x,y)*.6+(x+y)*.2

# How many people's worth of attention they can put up with.
func limit(a,b,level:int)->float:
	var n:=lerpf(.25,6.5,pow(nerve(a,b),1.7))
	match level:
		HOLD:return INF
		PECK:return n*2.4+1.5
		CLOSE:return n*1.7+.5
	return n

# slack over 1 is for carrying on, which takes less nerve than starting.
func allowed(level:int,a,b,slack:=1.)->bool:
	if level==HOLD:return true
	var at:Vector2=(a.here+b.here)*.5
	if level>=CLOSE:
		var calm:float=setting.peace(at)
		if calm<(.40 if level==KISS else .28)/slack:return false
	return setting.onlookers(at,[a,b])<=limit(a,b,level)*slack

# --- Time -------------------------------------------------------------------

func tick(dt:float):
	hands.tick(dt)
	if amount()<=0.:
		if together.all:together.reset()
		return
	together.tick(dt)
	wait-=dt
	if wait>0.:return
	wait=.5
	last=g.minutes
	look_about()
	stroll()

# After everybody has been posed.
func finish():
	together.finish()
	hands.finish()

func memory(w:Dictionary)->Dictionary:
	if not state.has(w.key):state[w.key]={"rest":g.minutes+randf_range(2.,25.)}
	return state[w.key]

# Any two people in love who happen to be walking the same way take hands.
func stroll():
	for w in pairs:
		if not w.sweet or heart(w)<34. or hands.linked(w.a,w.b):continue
		var a=w.a
		var b=w.b
		if has(a) or not hands.loose(a) or not hands.loose(b) or a.here.distance_to(b.here)>2.6:continue
		if a.orders!="Explore" or b.orders!="Explore" or a.mind.has("flow") or b.mind.has("flow") or a.mind.needs.has("toilet") or b.mind.needs.has("toilet"):continue
		if not a.moving() or not b.moving() or a.path[-1].distance_to(b.path[-1])>3.4:continue
		# Whoever is further along leads.
		if a.here.distance_to(a.path[-1])>b.here.distance_to(b.path[-1]):
			a=w.b
			b=w.a
		hands.take(a,b)

# --- Wanting to be together -------------------------------------------------

# Somebody with nothing pressing to do thinks of the person they love.
func seek(p)->bool:
	if amount()<=0. or p==g.player:return false
	var w:=pair_of(p)
	if w.is_empty() or has(p):return false
	var q=w.b if w.a==p else w.a
	var m:=memory(w)
	if g.minutes<m.rest or not together.can(p) or not together.can(q):return false
	var keen:=clampf(heart(w)/100.,.2,1.)*(1. if w.sweet else .5)*amount()
	if g.behaviour.weather_bad():keen*=.7
	if randf()>.25+keen*.75:return false
	if together.begin(w,p):return true
	m.rest=g.minutes+randf_range(4.,10.)
	return false

# --- Falling in love --------------------------------------------------------

# Two people have just had a talk. Now and then it is more than a talk.
func after_talk(r:Dictionary,them:Dictionary,l:Dictionary,fun:bool,score:float):
	if amount()<=0. or l.is_empty() or l.get("sweet",false):
		if l.has("love"):l.love=clampf(l.love+clampf(score*.12,-.8,.8),20.,99.)
		return
	if l.has("no") or not may(r,them):return
	# There is no telling who. Some people simply have it and most do not.
	var spark:=hash_of(r,them,"spark")
	if spark<.45 or l.get("click",50)<40:return
	var gain:float=(8.+score*2. if fun else -4.)*(.6+(spark-.45)*1.6)*(.6+l.click/125.)*amount()
	l.heart=clampf(l.get("heart",0.)+gain,0.,100.)

# A nice time together brings anybody closer.
func closer(w:Dictionary,by:float):
	for l in [w.la,w.lb]:
		if l.get("sweet",false):l.love=clampf(l.get("love",60.)+by*.12*(1.-l.get("love",60.)/110.),20.,99.)
		else:l.heart=clampf(l.get("heart",0.)+by*randf_range(.7,1.2),0.,100.)
		l.bond=clampf(l.bond+by*.18,1.,99.)

func ready_to_tell(w:Dictionary)->bool:
	return not w.sweet and w.la.get("heart",0.)>=TELL and w.la.get("dates",0)>=2

# Whether the answer is yes. Nobody asks twice.
func answer(w:Dictionary,asker)->bool:
	var theirs:Dictionary=w.lb if w.a==asker else w.la
	count.told+=1
	return randf()<clampf(.35+(theirs.get("heart",0.)-40.)/55.,.1,.95)

func say_yes(w:Dictionary):
	count.yes+=1
	for entry in [[w.a,w.la,w.b],[w.b,w.lb,w.a]]:
		var l:Dictionary=entry[1]
		var r:Dictionary=g.register.of(entry[0])
		l.says="sweetheart"
		l.sweet=true
		l.since=g.minutes
		l.love=clampf(l.get("heart",62.)+randf_range(4.,14.),60.,96.)
		l.bond=maxf(l.bond,74.)
		r.was=r.get("status","single")
		r.status="seeing"
		var name:String=l.first
		g.feelings.moment(entry[0],"strong positive",name+" loves them too","",{"topic":"love","who":name,"id":l.id})
		g.talk.jot(r,"met","write love told",{"B":name,"place":g.behaviour.place(entry[0].here)},{})
		g.register.log_event(r,"Fell in love with "+name)
		g.behaviour.log_event(entry[0],"In love with "+name)
	w.sweet=true
	g.register.touch()

func say_no(w:Dictionary,asker):
	for l in [w.la,w.lb]:
		l.no=true
		l.heart=0.
	var theirs:Dictionary=w.la if w.a==asker else w.lb
	g.feelings.moment(asker,"negative",theirs.first+" would rather be friends")
	g.talk.jot(g.register.of(asker),"met","write love no",{"B":theirs.first},{})

# Somebody has gone home and left somebody behind.
func parted(r:Dictionary):
	for l in r.links+r.get("met",[]):
		if not l.says in g.talk.PAIRS:continue
		var them:Dictionary=g.register.records.get(l.id,{})
		if them.is_empty() or them.where=="left" or g.register.party(them)==g.register.party(r):continue
		var p=g.register.actor(them)
		if p:
			g.feelings.moment(p,"negative","said goodbye to "+r.first,"",{"topic":"parting","who":r.first,"id":r.id})
			g.behaviour.log_event(p,"Said goodbye to "+r.first)
		g.talk.jot(them,"met","write love parted",{"B":r.first},{})

# --- Being proud of each other ----------------------------------------------

# Somebody has just won something, or not. The person who loves them saw it.
func watched(p,won:bool):
	if amount()<=0. or not is_instance_valid(p) or p==g.player:return
	var q=partner(p)
	if q==null or q.here.distance_to(p.here)>9. or q.asleep or q.job and q.job.phase!="nodes" or q.swim.phase or q.order or q.action:return
	if not won and randf()>.45:return
	together.cheer(p,q,won)

# --- In words ---------------------------------------------------------------

func tags(a:Dictionary,l:Dictionary,here:Vector2)->Dictionary:
	var t:={}
	if l.get("sweet",false):t["oldlove" if a.get("status","")=="married" and a.get("age",0)>=34 else "newlove"]=true
	if setting.peace(here)>=.45:t.peace=true
	return t

func describe(w:Dictionary)->String:
	var names:="%s and %s"%[w.la.name if w.la.id==g.register.of(w.a).id else g.register.of(w.a).name,g.register.of(w.b).name]
	if not w.sweet:return names+" · getting closer"
	var h:=heart(w)
	return names+" · "+("besotted" if h>84 else "very much in love" if h>66 else "in love" if h>46 else "fond of each other")
