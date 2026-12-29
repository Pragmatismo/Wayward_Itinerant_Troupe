extends RefCounted
## The unique people of a project: who they are, what they say, who they know and which
## version of themselves they are being. Everything comes from their one file, in the
## project's people folder or the library's characters/collection.
##
## Two things can be put in game.json:
##   "states": {"purpala": "Pink hair"}                     how somebody starts
##   "changes": [{"person": "purpala", "state": "Pink hair", "day": 2, "time": "9:00"}]
## or call change("purpala","Pink hair") from anywhere.
const People=preload("res://people_library.gd")
const Book=preload("res://runtime/talk/phrasebook.gd")
const TWO_WAY=["friend","wife","husband","spouse","partner","sibling","cousin","colleague","neighbour","ex","rival"]
var g
var docs:={}
var now:={}
var books:={}
var waiting:=[]   # records that have not had a moment to change yet
var plans:=[]
var wait:=0.

func setup(game):
	g=game
	for id in g.config.get("states",{}):now[id]=str(g.config.states[id])
	for c in g.config.get("changes",[]):
		if not c is Dictionary or not c.get("person"):continue
		var clock:PackedStringArray=str(c.get("time","0:00")).split(":")
		plans.append({"at":(maxf(1.,float(c.get("day",1)))-1.)*1440.+float(clock[0])*60.+(float(clock[1]) if clock.size()>1 else 0.),"id":str(c.person),"state":str(c.get("state",""))})
	reload()

func reload():
	docs=People.uniques(g.base)
	books.clear()

func has(id:String)->bool:return docs.has(id)
func states(id:String)->Array:return [""]+docs[id].doc.get("states",{}).keys() if has(id) else []

# The one they are in, or would be in if they walked in now.
func state(id:String,start=null)->String:
	var s:String=str(now.get(id,start if start!=null and str(start) else docs[id].doc.get("state","")))
	return s if s in states(id) else ""

func body(id:String,start=null)->Dictionary:
	if not has(id):return {}
	var s:=state(id,start)
	var out:Dictionary=People.as_state(docs[id].doc,s)
	if not People.A.valid(out):
		push_warning("%s · %s cannot be used. Showing their usual self."%[id,s])
		out=People.as_state(docs[id].doc)
		s=""
	out.person=id
	out.as=s
	return out

# --- People on the map ------------------------------------------------------

static func link(record:Dictionary)->String:
	return str(record.get("source","")).trim_prefix("unique/") if record.get("linked",false) and str(record.get("source","")).begins_with("unique/") else ""

# What the map says about somebody, brought up to date with their file.
func record(r:Dictionary)->Dictionary:
	var id:=link(r)
	if not has(id):return r
	var out:=r.duplicate()
	out.appearance=body(id,r.get("state"))
	if not r.get("renamed",false):out.name=out.appearance.name
	if out.appearance.get("wardrobe",{}) and People.look(out.appearance)!=r.get("look",""):
		out.personal=People.clothes(g.outfits.Rules,g.outfits.catalogue,out.appearance,id)
		out.erase("wear")
	return out

# --- Who they are -----------------------------------------------------------

# Called once somebody has a record. Brings their own words and introduces them to their own.
func know(r:Dictionary,b:Dictionary):
	if not b.get("person") or not has(b.person):return
	r.person=b.person
	var mine:Dictionary=b.get("links",{})
	for them in g.register.records.values():
		if them==r or not them.get("person") or not g.talk.tie(r,them.id).is_empty():continue
		var theirs:Dictionary=docs.get(them.person,{}).get("doc",{}).get("links",{})
		if not mine.has(them.person) and not theirs.has(r.person):continue
		var a:Dictionary=mine.get(them.person,{})
		var z:Dictionary=theirs.get(r.person,{})
		var bond:=float(a.get("bond",z.get("bond",70)))
		g.register.Maker.link(r,them,word(a,z),word(z,a),bond)
		# How well they get on is up to whoever wrote it.
		g.talk.tie(r,them.id).bond=clampi(roundi(bond),0,99)
		g.talk.tie(them,r.id).bond=clampi(roundi(float(z.get("bond",bond))),0,99)

# If only one of them says what they are, the other is the same or just a friend.
static func word(a:Dictionary,z:Dictionary)->String:
	if a.get("says"):return a.says
	var back:String=z.get("says","friend")
	if back in TWO_WAY:return {"wife":"spouse","husband":"spouse"}.get(back,back)
	return {"sister":"sibling","brother":"sibling","mum":"child","dad":"child","parent":"child","daughter":"parent","son":"parent","child":"parent","girlfriend":"partner","boyfriend":"partner"}.get(back,"friend")

# Something only they would say. Empty if they have nothing for this.
func line(r:Dictionary,kind:String,tags:Dictionary,heard:Array,must:String)->Dictionary:
	if not r.get("person") or not has(r.person):return {}
	var key:String=r.person+"/"+state(r.person)
	if not books.has(key):
		var book=Book.new()
		book.parse(str(People.as_state(docs[r.person].doc,state(r.person)).get("lines","")),r.person)
		for p in book.problems:push_warning("%s's lines, %s"%[r.person,p])
		books[key]=book
	var own=books[key]
	if own.has(kind,tags) and randf()<.7:return own.pick(kind,tags,heard,must)
	if own.has("anything",tags) and kind in ["aside","musing","rate","headlines","versus"] and randf()<.4:return own.pick("anything",tags,heard,"")
	return {}

# --- Changing ---------------------------------------------------------------

func change(id:String,to:="")->bool:
	if not has(id) or to not in states(id):return false
	if state(id)==to and now.has(id):return true
	now[id]=to
	for r in g.register.records.values():
		if r.get("person")==id and r not in waiting:waiting.append(r)
	return true

func dress(identity:Dictionary,id:String):
	identity.appearance=body(id)
	identity.personal_items=People.clothes(g.outfits.Rules,g.outfits.catalogue,identity.appearance,id)
	identity.erase("everyday")

func tick(dt:float):
	wait-=dt
	if wait>0.:return
	wait=.5
	for c in plans.duplicate():
		if g.minutes>=c.at:
			plans.erase(c)
			if not change(c.id,c.state):g.note("No such change · %s · %s"%[c.id,c.state])
	for r in waiting.duplicate():if turn(r):waiting.erase(r)

# They go out of the room as one and come back as the other. Nobody is changed mid-sentence.
func turn(r:Dictionary)->bool:
	var id:String=r.person
	var p=g.register.actor(r)
	var what:="Changed · "+(state(id) if state(id) else "back to normal")
	if not p:
		if r.where=="left":return true
		if r.has("saved"):dress(r.saved.identity,id)
		g.register.renew(r,body(id),what)
		return true
	if p==g.player or p.floor_id!=g.map_id or p.job or p.order or p.action or p.asleep or p.chat or p.swim.phase or p.swim.wet or p.mind.visit or p.before_swim or p in g.delivery.guests or g.romance.has(p) or g.events.has(p) or g.trips.has(p) or g.commute.busy(p):return false
	var at:Vector2=p.here
	var turned:float=p.rotation.y
	var keep:=[g.chosen==p,g.watching==p,g.ui and g.ui.inspecting==p]
	g.maintenance.cancel(p)
	g.register.pack(p)
	g.register.take_out(p)
	dress(r.saved.identity,id)
	g.register.renew(r,body(id),what)
	if r.saved.has("work"):g.register.return_to_work(r,what,at)
	else:g.register.come_down(r,at)
	p=g.register.actor(r)
	if not p:return true
	p.rotation.y=turned
	if keep[0]:g.chosen=p
	if keep[1]:g.watching=p
	if keep[2]:g.ui.inspecting=p
	return true
