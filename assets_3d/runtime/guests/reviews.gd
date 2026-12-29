extends RefCounted
## What guests thought of it. Everybody keeps a running account of their stay: how they
## felt on the whole and the things that stuck. About half of them write it down, on a
## card at the desk, in the visitors' book, or in a letter once they are home.
## Good word brings in a few more bookings and bad word loses a few.
const Lib=preload("res://brochure/activity_library.gd")
const Words=preload("res://runtime/talk/words.gd")
const DAY=1440.
const KEEP=200
const RECENT=40       # how many reviews the rating looks at
const BANDS=["low","low","mid","high","high"]
const FACE=["dreadful","poor","fair","good","wonderful"]
# How much each kind of thing sticks. Anything not here counts 1.
const WEIGHT={"activity":.55,"trip":2.6,"event":1.3,"service":.8,"sleep":.45,"wait":.9,"standing":1.,"floor":1.6,"won":.8,"people":.8,"friend":1.4,"love":1.6,"parting":1.2,"missed":.8,"mess":1.,"clean":.7,"rain":.7,"sun":.6,"toilet":1.2,"watched":.5,"awkward":.7,"mischief":1.3,"caught":1.3,"noise":.8,"food":.7,"animal":.9}
# What the owner sees on the front page. Activities use their own names.
const TITLES={"trip":"Day trips","event":"Events","service":"Friendly staff","sleep":"A good night's sleep","people":"The company","friend":"Making friends","love":"Romance","parting":"Saying goodbye","won":"Winning things","lost":"Losing at things","wait":"Waiting to be served","standing":"Nowhere to sit and eat","floor":"Sleeping on the floor","hungry":"Finding something to eat","thirsty":"Finding a drink","toilet":"Finding a toilet","mess":"Mess lying about","clean":"How clean it is","rain":"The weather","sun":"The weather","noise":"The noise","missed":"Things not happening","stoodup":"Being stood up","boat":"Missing the day trip","watched":"Things to watch","awkward":"Being stared at","mischief":"Getting away with it","caught":"Getting caught","food":"The cooking","animal":"The wildlife"}
var g
var voice=preload("res://runtime/guests/voice.gd").new()
var list:=[]          # newest first
var post:=[]          # written, on its way
var spread:=true      # word gets round
var serial:=0
var heard:=[]         # lines used lately, so ten people do not say the same thing about the sea
var revision:=0
var bell:=-1
var last:=-1.

func setup(game):
	g=game
	Words.read(g.base)
	voice.read(g.base.path_join("people/voices/reviews.txt"))

# --- How it is going --------------------------------------------------------

static func stay(r:Dictionary)->Dictionary:
	if not r.has("stay_so_far"):r.stay_so_far={"minutes":0.,"mood":0.,"lately":-1.,"up":{},"down":{},"look":0,"mess":0,"wet":0,"dry":0,"day":{}}
	return r.stay_so_far

# Runs with the mood, a few times a second for everybody who is awake.
func live(p,dt:float,_now:float):
	var r:Dictionary=g.register.of(p)
	if r.get("kind")!="guest":return
	var s:=stay(r)
	s.minutes+=dt
	s.mood+=p.mind.mood*dt
	s.lately=p.mind.mood if s.lately<0. else lerpf(s.lately,p.mind.mood,1.-exp(-dt/300.))

# Something happened. It only has to be said once, so more of the same adds less each time.
func noted(p,way:int,topic:String,id:="",words:={},strong:=false):
	var r:Dictionary=g.register.of(p)
	if r.get("kind")!="guest" or way==0:return
	var side:Dictionary=stay(r)["up" if way>0 else "down"]
	var name:=topic+"/"+(id if topic=="activity" else str(words.get("who","")) if topic in ["friend","people","event","service","love","parting"] else "")
	if not side.has(name):side[name]={"topic":topic,"id":id,"words":words,"n":0,"weight":0.}
	var t:Dictionary=side[name]
	t.n+=1
	t.words=words if words else t.words
	t.weight+=WEIGHT.get(topic,1.)*(1.7 if strong else 1.)/t.n

# A line in somebody's memory, from feelings.gd. Spells of an activity have no topic.
func recalled(p,entry:Dictionary,about:Dictionary):
	var way:int=Lib.MOOD.find(entry.mood)-2
	if about.has("topic"):noted(p,way,about.topic,entry.id,about,absi(way)>1)
	elif entry.id and not entry.get("moment",false):noted(p,way,"activity",entry.id,{},absi(way)>1)

func served(buyer,server):
	if server==null or server==g.player:return
	var who:Dictionary=g.register.of(server)
	if who:noted(buyer,1,"service","",{"who":who.first,"id":who.id})

# Four times an hour people look round at the state of the place.
func look_about():
	var wet:bool=g.weather>=2
	for p in g.local_cast():
		if p==g.player or p.asleep or not p.mind or not p.visible:continue
		var r:Dictionary=g.register.of(p)
		if r.get("kind")!="guest" or r.where!="here":continue
		var s:=stay(r)
		s.look+=1
		if g.mess.near(g.mess.buckets,p.here,3.).size()>=3:
			s.mess+=1
			if s.mess in [3,9]:noted(p,-1,"mess")
		elif s.look-s.mess*4==60:noted(p,1,"clean")
		if g.behaviour.exposed(p.here):
			s["wet" if wet else "dry"]+=1
			if wet and s.wet in [3,12]:noted(p,-1,"rain")
			if not wet and s.dry==14 and s.wet<3:noted(p,1,"sun")
		for need in p.mind.needs:
			var topic:String={"hunger":"hungry","thirst":"thirsty","toilet":"toilet"}.get(need,"")
			# Wanting one is nobody's fault. Still wanting one an hour and a half later is.
			if topic and g.behaviour.elapsed-p.mind.needs[need]>225. and s.day.get(topic,-1)!=g.planner.today():
				s.day[topic]=g.planner.today()
				noted(p,-1,topic)

# --- Stars ------------------------------------------------------------------

static func total(side:Dictionary)->float:
	var sum:=0.
	for t in side.values():sum+=t.weight
	return sum

# What they would give it if you asked them now. Mostly how they felt, then what stuck,
# and some people are just easier to please.
func opinion(r:Dictionary)->float:
	var s:=stay(r)
	if s.minutes<30.:return 3.5
	var t:Dictionary=r.get("traits",{})
	var mood:float=lerpf(s.mood/s.minutes,s.lately,.4)
	var up:=total(s.up)
	var down:=total(s.down)
	var stuck:=(up-down*1.7)/(up+down*1.7+3.)
	return clampf(3.+(mood-70.)*.045+stuck*.9+(t.get("pleasant",50)-50.)*.011-(t.get("temper",50)-50.)*.011,1.,5.)

func rating()->float:
	var recent:=list.slice(0,RECENT)
	if recent.is_empty():return 0.
	var sum:=0.
	for v in recent:sum+=v.stars
	return sum/recent.size()

# It takes a few reviews before anybody pays attention.
func word_of_mouth()->float:
	if not spread or list.is_empty():return 1.
	var n:=mini(list.size(),RECENT)
	return clampf(1.+(rating()-3.5)*.15*n/(n+6.),.7,1.2)

# --- Writing it down --------------------------------------------------------

# Leaving. Whoever booked is likeliest to have something to say, and so is anybody cross.
func leaving(r:Dictionary):
	if r.get("kind")!="guest" or r.has("wrote_last") or r==g.register.of(g.player):return
	r.wrote_last=true
	var s:=stay(r)
	if s.minutes<90.:return
	var v:=opinion(r)
	var keen:float=(.6 if r.get("leads",true) else .34)+absf(v-3.4)*.12+(r.get("traits",{}).get("sociability",50)-50.)*.003
	if r.get("reviews",[]):keen*=.35
	if randf()<keen:write(r)

func write(r:Dictionary,mid:=false)->Dictionary:
	var t:Dictionary=r.get("traits",{})
	var v:=opinion(r)
	var stars:=clampi(roundi(v+randfn(0.,.45)),1,5)
	# Some people never give five, and some have a lovely time complaining.
	var never:bool=stars==5 and randf()<.05+maxf(0.,55.-t.get("pleasant",50))*.006
	if never:stars=4
	var how:="card"
	if not mid:
		if stars<=2 and randf()<.55 or r.age>=62 and randf()<.4 or randf()<.12:how="letter"
		elif stars>=3 and t.get("sociability",50)>45 and randf()<.4:how="book"
	var entry:=compose(r,stars,how,mid,never)
	entry.due=g.minutes if how!="letter" else (floorf(g.minutes/DAY)+randi_range(1,4))*DAY+randf_range(500.,560.)
	if not r.has("reviews"):r.reviews=[]
	r.reviews.push_front(entry)
	if how=="letter":post.append(entry)
	else:publish(entry)
	return entry

func publish(entry:Dictionary):
	entry.at=g.minutes
	list.push_front(entry)
	if list.size()>KEEP:list.pop_back()
	revision+=1
	if g.ui:g.note({"card":"Comment card","book":"In the visitors' book","letter":"A letter"}[entry.how]+" · %s · %d out of 5"%[entry.name,entry.stars])

func pick(id:String,r:Dictionary,words:Dictionary,said:Array,extra:Array)->bool:
	for i in 12:
		var line:Dictionary=voice.pick(id,r,said+(heard if id.contains("up/") or id.contains("down/") else []),extra)
		if line.is_empty():return false
		var gaps:Array=g.talk.book.slots.search_all(line.text)
		var text:String=line.text
		for key in words:
			if str(words[key]):text=text.replace("{%s}"%key,str(words[key]))
		if "{" in text:continue
		said.append(line.text)
		heard.append(line.text)
		if heard.size()>70:heard.pop_front()
		words._out.append(g.talk.scribble(capitals(text),{},{"1":[Words.kinds.odd.pick_random()],"2":[Words.kinds.odd.pick_random()]}) if gaps else [capitals(text)])
		return true
	return false

static func capitals(text:String)->String:
	for i in text.length():
		if i==0 or i>1 and text[i-1]==" " and text[i-2] in ".!?":text[i]=text[i].to_upper()
	return text

func hotel_name(how:String)->String:
	var name:String=g.register.hotel()
	return name.trim_prefix("the ") if how=="letter" else name

func compose(r:Dictionary,stars:int,how:String,mid:bool,never:=false)->Dictionary:
	var s:=stay(r)
	var t:Dictionary=r.get("traits",{})
	var band:String=BANDS[stars-1]
	var group:Dictionary=g.register.party(r)
	var extra:=[how,"mid" if mid else "gone",group.get("kind","solo"),group.get("reason","")]
	var link:Dictionary=r.links[0] if r.get("links") else {}
	var words:={"_out":[],"hotel":hotel_name(how),"room":g.register.room(r),"nights":{3:"three",4:"four",7:"seven"}.get(group.get("nights",3),str(group.get("nights",3))),"first":r.first,"name":r.name,"other":link.get("first",""),"rel":link.get("says","")}
	var said:=[]
	var used:=[]
	# Some people do not go on.
	var chatty:float=t.get("sociability",50)*.6+t.get("temper",50)*.2+(18. if how=="letter" else 0.)
	if how!="letter" and not mid and randf()<.2-(chatty-40.)*.004:
		var best:=ranked(r,1,1)
		words.who=best[0].words.get("who","") if best else ""
		pick("short/"+band,r,words,said,extra)
	else:
		if mid:pick("mid stay",r,words,said,extra)
		elif randf()<.85 or how=="letter":pick("open/"+band,r,words,said,extra)
		if link and not mid and randf()<.6 and list.any(func(o):return o.id==link.id and absi(o.stars-stars)>=2):pick("differ",r,words,said,extra)
		var more:=int(chatty>52.)+int(chatty>38. and randf()<.5)
		var plan:=[]
		match band:
			"high":plan=ranked(r,1,2+more)+(ranked(r,-1,1) if randf()<.35 else [])
			"mid":plan=ranked(r,1,1+int(more>1))+ranked(r,-1,1+int(more>0))
			"low":plan=ranked(r,-1,2+more)+(ranked(r,1,1) if randf()<.45 else [])
		if band!="high" and randf()<.5:plan.reverse()
		# Whatever has just been said about something, somebody else can say something else.
		for topic in plan:
			if tell(topic,r,words,said,extra):used.append(topic)
			else:
				for other in ranked(r,topic.way,6):
					if plan.any(func(t):return t.topic==other.topic and t.id==other.id) or used.any(func(t):return t.topic==other.topic and t.id==other.id):continue
					if tell(other,r,words,said,extra):
						used.append(other)
						break
		if used.is_empty():pick("plain/"+band,r,words,said,extra)
		if never:pick("never",r,words,said,extra)
		elif band=="high" and used.filter(func(u):return u.way<0).size()>0 and total(s.down)>total(s.up) and randf()<.7:pick("moan",r,words,said,extra)
		elif randf()<.3:
			pick("odd",r,words,said,extra)
			if randf()<.5 and words._out.size()>2:words._out.insert(randi_range(1,words._out.size()-1),words._out.pop_back())
		if not mid and (randf()<.8 or how=="letter"):pick("close/"+band,r,words,said,extra)
	# Letters are set out like letters.
	var bits:=[]
	for i in words._out.size():
		var part:Array=words._out[i]
		if bits:bits.append("\n" if how=="letter" and i in [1,words._out.size()-1] else " ")
		bits.append_array(part)
	words._out=[]
	pick("again/"+band,r,words,said,extra)
	var again:Array=words._out[0] if words._out else []
	serial+=1
	return {"serial":serial,"id":r.id,"name":r.name,"home":r.home,"room":g.register.room(r),"company":group.get("company",""),"stars":stars,"how":how,"mid":mid,"bits":bits,"again":again,"wrote":g.minutes,
		"about":used.map(func(u):return {"topic":u.topic,"id":u.id,"way":u.way,"who":u.words.get("id","")})}

# What stuck most, with a little luck in it, and never the same subject twice running.
static func ranked(r:Dictionary,way:int,n:int)->Array:
	var all:=[]
	for t in stay(r)["up" if way>0 else "down"].values():
		var copy:Dictionary=t.duplicate()
		# What they love, or can't stand, is what they go on about.
		copy.score=t.weight*randf_range(.55,1.45)*(2. if t.id and (t.id in r.get("loves",[]) or t.id in r.get("hates",[]) or t.id==r.get("secret","")) else 1.)
		copy.way=way
		all.append(copy)
	all.sort_custom(func(a,b):return a.score>b.score)
	var out:=[]
	for t in all:
		if out.size()<n and not out.any(func(o):return o.topic==t.topic and t.topic!="activity"):out.append(t)
	return out

func tell(t:Dictionary,r:Dictionary,words:Dictionary,said:Array,extra:Array)->bool:
	var id:String=("up/" if t.way>0 else "down/")+(t.id if t.topic=="activity" else t.topic)
	var mine:=words.duplicate()
	mine._out=words._out
	mine.merge(t.words,true)
	if Lib.activities.has(t.id):mine.activity=Lib.activities[t.id].name.to_lower()
	# They did get to it in the end.
	if t.topic=="missed" and stay(r).up.has("activity/"+t.id):return false
	if t.topic=="trip":
		if not r.get("trips"):return false
		var tale:Dictionary=r.trips[-1]
		mine.trip=tale.name.to_lower() if tale.name.count(" ")<3 else tale.name
		mine.tale=tale.line.replace("{n}",str(tale.n)).replace("[1]","["+tale.thing+"]")
	return pick(id if voice.has(id) else id.get_slice("/",0)+"/any",r,mine,said,extra)

# Somebody who has been here long enough to have a view. For the button, and quiet evenings.
func ask()->Dictionary:
	var able:Array=g.register.records.values().filter(func(r):return r.kind=="guest" and r.where in ["here","upstairs"] and not r.get("reviews",[]) and stay(r).minutes>90. and g.register.actor(r)!=g.player)
	return write(able.pick_random(),true) if able else {}

# --- What it adds up to -----------------------------------------------------

func title(topic:String,id:String)->String:
	return Lib.activities[id].name if topic=="activity" and Lib.activities.has(id) else TITLES.get(topic,topic.capitalize())

# The things that keep coming up, most mentioned first.
func themes(way:int)->Array:
	var found:={}
	for v in list.slice(0,RECENT):
		for a in v.about:
			if a.way!=way:continue
			var name:=title(a.topic,a.id)
			if not found.has(name):found[name]={"name":name,"n":0,"icon":Words.icon(a.id) if a.topic=="activity" else ""}
			found[name].n+=1
	var out:=found.values()
	out.sort_custom(func(a,b):return a.n>b.n)
	return out

# Staff who were mentioned by name.
func praised()->Array:
	var found:={}
	for v in list.slice(0,RECENT):
		for a in v.about:
			if a.topic=="service" and a.way>0 and g.register.records.has(a.who):found[a.who]=found.get(a.who,0)+1
	var out:=found.keys().map(func(id):return {"r":g.register.records[id],"n":found[id]})
	out.sort_custom(func(a,b):return a.n>b.n)
	return out

func tick(_dt:float):
	var now:float=g.minutes
	var quarter:=floori(now/15.)
	if quarter==bell:return
	var jumped:=bell>=0 and absi(quarter-bell)>2
	bell=quarter
	g.bookings.demand=word_of_mouth()
	for entry in post.duplicate():
		if entry.due<=now:
			post.erase(entry)
			publish(entry)
	if jumped:return
	look_about()
	# Once or twice a day somebody fills in a card before they go.
	if fposmod(now,DAY)>600. and randf()<.025:ask()
