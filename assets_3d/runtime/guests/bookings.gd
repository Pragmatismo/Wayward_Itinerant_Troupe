extends RefCounted
## Keeps the hotel about as full as you asked for. Parties are booked ahead with a
## time to arrive. Guests who leave are replaced, sometimes before, sometimes the day
## after, so the number wanders. A fuller hotel wanders less: one out, one in.
const FIRST=9*60+15
const LAST=20*60+30
const GAP=16.
const Appearance=preload("res://appearance.gd")
var g
var limit:=60
var busy:=50
# For reviews and disasters later. 1 is normal, 1.2 is word getting round.
var demand:=1.
var dice:=randi()
var wait:=0.
var began:=false
# Who they are, for somewhere that is not all one sort: groups in characters/groups, and how much of each.
var crowd:={}

func setup(game,data:Dictionary):
	g=game
	limit=int(data.get("limit",60))
	busy=int(data.get("occupancy",0))
	crowd=data.get("crowd",{})

# The design the next party is made from. Whichever group is furthest short of its share.
func design()->Dictionary:
	var all:Dictionary=g.behaviour.sources
	var usual:Dictionary=all.get(g.behaviour.default_group(),{})
	var total:=0.
	for id in crowd:if all.has("Group · "+id):total+=crowd[id]
	if total<=0.:return usual
	var here:={}
	var n:=1
	for p in g.register.parties.values():
		if p.status not in ["Here","Expected"]:continue
		here[p.get("sort","")]=here.get(p.get("sort",""),0)+p.members.size()
		n+=p.members.size()
	var best:={}
	for id in crowd:
		if all.has("Group · "+id):best[id]=maxf(.02,crowd[id]/total-here.get(id,0)/float(n)+.06)
	return all["Group · "+g.register.maker.weighted(best)]

# How many to aim for on a day. Quiet hotels have better and worse days.
func target(day:int)->int:
	if busy<=0:return 0
	var share:=clampf(busy*.01*demand,0.,1.)
	var chance:=RandomNumberGenerator.new()
	chance.seed=hash([dice,day])
	return clampi(roundi(limit*share*(1.+chance.randf_range(-.3,.3)*(1.-share))),1,limit)

static func heads(list:Array)->int:
	var n:=0
	for p in list:n+=p.members.filter(func(r):return r.where!="left").size()
	return n

func staying()->Array:return g.register.parties.values().filter(func(p):return p.status=="Here")
func due()->Array:
	var list:Array=g.register.parties.values().filter(func(p):return p.status=="Expected" and p.has("due"))
	list.sort_custom(func(a,b):return a.due<b.due)
	return list

func leaving(day:int)->int:
	return heads(staying().filter(func(p):return p.leaves<(day+1)*1440. and not p.members.any(func(r):return g.register.actor(r)==g.player)))

static func words(percent:int)->String:
	return "Closed to new guests" if percent<=0 else "Very quiet" if percent<=25 else "Quiet" if percent<=45 else "Ticking over" if percent<=65 else "Busy" if percent<=85 else "Packed"

# A hotel that has been open for a while: this many staying already, down from their rooms and
# getting on with their holidays. Parties are put near each other, and some have only just come.
func fill(n:int):
	var coming:=invite(n)
	while coming:show_in(coming.pop_front())

# Who that would be, on the books already. Their bodies are being got ready.
func invite(n:int)->Array:
	began=true
	busy=clampi(roundi(100.*n/maxi(1,limit)),1,100)
	var today:=floorf(g.minutes/1440.)
	var out:=[]
	for go in n*2:
		var room:=n-heads(staying())
		if room<=0:break
		var p:Dictionary=g.register.maker.party(design(),clampi(room,1,4))
		g.register.file(p)
		g.register.arrive(p)
		var been:=randi_range(0,maxi(0,p.nights-1))
		if been:p.arrived=(today-been)*1440.+randf_range(FIRST,LAST)
		p.leaves=(today-been+p.nights)*1440.+randf_range(540.,660.)
		out.append(p)
	g.register.touch()
	for p in out:Appearance.prepare(p.members.map(func(r):return r.appearance))
	return out

# Somewhere about the place, together.
func show_in(p:Dictionary):
	var first=null
	for r in p.members:first=show(r,first)

# One of them, near the first of their party. Gives back whoever that is.
func show(r:Dictionary,first=null):
	var by=null
	if first!=null:
		for i in 12:
			var q:Vector2=first.here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(.8,2.2)
			if g.spacing.walkable(g.world.routes,q) and g.available_ground(q) and g.spacing.vacant(g,q,[]) and not g.world.routes.walled(first.here,q):
				by=q
				break
	var who=g.behaviour.spawn("","","",by,r)
	g.register.touch()
	if who==null:
		r.where="upstairs"
		r.back=g.minutes+randf_range(5.,40.)
		return first
	who.cooldown=randf_range(0.,9.)
	# They were here before anybody was looking, so plenty of them are about to get on with something.
	if who.mind:who.mind.potter=g.minutes+randf_range(-6.,48.)
	return who if first==null else first

func tick(dt:float):
	wait-=dt
	if wait>0.:return
	wait=.5
	var day:=floori(g.minutes/1440.)
	var booked:=due()
	if busy<=0:
		for p in booked:g.register.cancel(p)
		return
	var need:=target(day)-(heads(staying())-leaving(day)+heads(booked))
	if need>0:book(day,need,booked)
	elif need<-3 and booked and booked[-1].due>g.minutes+30.:g.register.cancel(booked[-1])
	elif booked and booked[0].due<=g.minutes:receive(booked[0])

# Most people turn up in the afternoon. A few always leave it until tomorrow.
func book(day:int,need:int,booked:Array):
	var now:float=fposmod(g.minutes,1440.)
	var from:=maxf(FIRST,now+8.)
	var on:=day
	if from>LAST-60. or began and randf()<.12:
		on+=1
		from=FIRST+30.
	var at:=0.
	for i in 24:
		at=on*1440.+from+(LAST-from)*(randf()+randf())*.5
		# The first morning should not be an empty lobby.
		if not began or on==day and booked.size()<3 and i<6 and heads(staying())<need:at=g.minutes+randf_range(4.,10.)+booked.size()*22.
		if not booked.any(func(p):return absf(p.due-at)<GAP):break
	began=true
	var p:Dictionary=g.register.maker.party(design(),clampi(need,1,4))
	p.due=at
	g.register.file(p)

func receive(p:Dictionary):
	# Full is full. They wait in the taxi rank until somebody checks out.
	if heads(staying())+p.members.size()>limit:return
	var public:bool=not g.config.maps[g.map_id].get("staff_only",false)
	if not public or not g.delivery.has_stop(g):
		g.register.settle(p)
		return
	if g.delivery.dispatch(g,p):return
	# The porter is busy, off sick or asleep. After a while people manage by themselves.
	if g.minutes-p.due>25. or not g.delivery.staffed(g):g.delivery.drop(g,p)
