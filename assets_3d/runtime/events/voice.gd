extends "res://runtime/talk/chat.gd"
## The groupchat of an event. One person does most of the talking and anybody else in the
## room can chip in. It never holds on to anybody, so they are free to get on with it.
const Lines=4
var event
var said:=[]     # who has been talking lately, newest last

func begin(owner,ev):
	talk=owner
	g=talk.g
	event=ev
	began=g.minutes
	serial=talk.serial
	talk.serial+=1
	strangers=true   # So nobody drops in halfway.
	settled=true
	stage="event"

func setup(_owner,_cast:Array,_how:Dictionary):pass

func meet(p):
	if recs.has(p):return
	recs[p]=g.register.of(p)
	mode[p]="event"
	tally[recs[p].id]={"won":0,"rounds":0,"score":0.}

func leave(p):
	people.erase(p)
	said.erase(p)
	line_up=line_up.filter(func(l):return l.get("who")!=p)

# Queue something up. Nobody gabbles, so if there is a backlog the less important lines go.
func add(p,bits:Array,matters:=false):
	if bits.is_empty() or not is_instance_valid(p) or not talk.settings.values.on:return
	if line_up.size()>(6 if matters else 2):return
	meet(p)
	# The teacher talks over everybody.
	if matters and line_up.size()>1:line_up=line_up.filter(func(l):return l.matters)
	line_up.append({"who":p,"bits":bits,"matters":matters})

func tick(dt:float):
	clock+=dt
	wait-=dt
	left=1.
	if event==null or event.over:
		over=true
		if line_up.is_empty() and wait<=0.:
			talk.chats.erase(self)
			return
	if wait>0.:return
	if line_up:
		var l:Dictionary=line_up.pop_front()
		if is_instance_valid(l.who) and l.who.visible:say(l)

func say(l:Dictionary):
	said.erase(l.who)
	said.append(l.who)
	while said.size()>4:said.pop_front()
	people=said.duplicate()
	# Only whoever is on the page needs a line drawn to their head.
	var free:=COLOURS.filter(func(c):return c not in colours.values())
	for p in colours.keys():
		if p not in said:
			free.append(colours[p])
			colours.erase(p)
	if not colours.has(l.who):colours[l.who]=free[hash(recs[l.who].id)%free.size()] if free else COLOURS[0]
	if rows.is_empty() or rows[-1].who!=l.who:turn+=1
	rows.append({"who":l.who,"bits":l.bits,"at":clock,"turn":turn,"dice":0})
	if rows.size()>12:rows.pop_front()
	transcript.append("%s: %s"%[recs[l.who].first,spell(l.bits)])
	var size:=0.
	for bit in l.bits:
		size+=1.6 if bit is Dictionary else bit.length()*.12
		if bit is Dictionary:g.planner.heard(event.people.map(func(p):return g.register.of(p)),bit.s)
	wait=talk.settings.values.show*clampf(.62+size*.085,.7,1.7)*(.75 if line_up else 1.)
