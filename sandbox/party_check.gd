extends RefCounted
## A garden party: that everybody has something to wear, that the trays go round, that tea counts as
## tea, and that a quartet with somebody missing is a trio.
## godot --headless --path sandbox --fixed-fps 60 -- --check --party
const Jobs=preload("res://job_library.gd")
const Party=preload("res://partywear.gd")
const Outer=preload("res://outerwear_mesh.gd")
const Handling=preload("res://runtime/handling.gd")
const STAFF:=["butler","footman","gardener","chauffeur","musician"]
const FUN:=["tea_on_the_lawn","croquet_match","lost_in_the_hedges","round_the_flower_show","a_few_words","a_waltz"]
var c
var g

func test(check):
	c=check
	g=c.g
	var expect:Callable=c.expect
	seed(9)
	# --- Clothes: every version of each goes on both bodies, and every hat comes off as something.
	var cloth:Dictionary=g.outfits.attached_ids
	var bad:=[]
	for id in Party.ALL:if not cloth.has(id):bad.append(id)
	var bodies:=[]
	for p in g.people:if not bodies.any(func(q):return q.identity.model==p.identity.model):bodies.append(p)
	for p in bodies:
		var look:Dictionary=p.identity.get("appearance",p.body.Appearance.preset(p.identity.model))
		for id in Party.ALL:
			for i in cloth.get(id,{"variants":[]}).variants.size():
				var made=Outer.new().make(p.body,look,cloth[id],i)
				if made==null or made.get_surface_count()==0 or not made.get_aabb().is_finite():bad.append("%s/%d"%[id,i])
	expect.call(bad.is_empty() and bodies.size()==2,"All of it goes on %s"%[bad])
	var head:Dictionary=Handling.rules(g.base).head
	for id in Party.HATS:
		for i in cloth[id].variants.size():
			var was:Dictionary=g.player.outfit
			g.player.outfit={"base":{},"outer":{"head":[cloth[id],i]},"extras":{}}
			var piece:Array=Handling.piece(g.player,head)
			g.player.outfit=was
			if not g.Props.assets.get(piece[0],{}).get("variants",{}).has(piece[1]):bad.append(piece)
	expect.call(bad.is_empty(),"Every hat comes off as a hat %s"%[bad])
	# --- Work and play: chains, scenes, clips and things are all there.
	var all:Dictionary=Jobs.scan(g.base+"/jobs")
	for id in STAFF:
		var job:Dictionary=Jobs.resolve(all,all[id])
		for key in job.tasks:
			if not job.tasks[key].enabled:continue
			var chain=g.behaviour.paths.library.get(key)
			if chain==null:
				bad.append(key)
				continue
			for n in chain.nodes.values():
				match n.op:
					"Act":for clip in n.arg.get_slice(" ",0).split("|"):if g.clip(["default"],"prop",clip).is_empty():bad.append(clip)
					"Use":
						for model in n.models.split(","):
							var doc:Dictionary=g.clip(job.styles+["default"],"object",model)
							for word in n.arg.split(","):for k in word.get_slice("*",0).split("|"):if not doc.get("actions",{}).has(k):bad.append(model+"/"+k)
					"Offer":if n.arg.get_slice_count(" ")<4 and not g.Props.assets.silver_tray.variants.has(n.arg.get_slice(" ",0)):bad.append(n.arg)
	expect.call(bad.is_empty(),"All five have what they need to do it with %s"%[bad])
	expect.call(FUN.all(func(id):return FileAccess.file_exists(g.base+"/pastimes/%s.json"%id)),"Six new ways to spend an afternoon")
	# --- Champagne.
	var at:=Vector2(0,0)
	for k in 80:
		var q:=Vector2(randf_range(-12,12),randf_range(-12,12))
		if g.spacing.walkable(g.world.routes,q) and g.available_ground(q) and [Vector2(2,0),Vector2(-2,0),Vector2(0,2)].all(func(d):return g.available_ground(q+d)):
			at=q
			break
	var staff=g.behaviour.spawn("","footman","",at+Vector2(0,2))
	var guests:=[]
	for i in 2:
		var who=g.behaviour.spawn("Group · Gentry","","",at+Vector2(i*2.4-1.2,0))
		if who:
			who.cooldown=INF
			who.mind.needs.clear()
			guests.append(who)
	expect.call(staff!=null and guests.size()==2 and guests.all(func(q):return q.outfit.outer.has("body")),"A footman, and two people dressed for it")
	for q in g.people:if q not in guests and q!=staff:g.rounds.offered[q]={"thirst":INF}
	g.behaviour.flag(guests[0],"thirst")
	g.maintenance.cancel(staff)
	staff.mind.erase("flow")
	var before:int=g.rounds.count.offered
	expect.call(g.behaviour.paths.run(g.behaviour,staff,"party_champagne"),"Off with the tray")
	expect.call(await c.wait_until(func():return staff.work_gear=="silver_tray" and staff.work_clip.props[0].variant=="Champagne",120),"Champagne on it")
	expect.call(await c.wait_until(func():return g.rounds.count.offered>=before+2,2400),"Both are offered some %s"%[g.rounds.count])
	expect.call(await c.wait_until(func():return staff.work_gear=="",1200),"And the tray goes back")
	g.rounds.offered.clear()
	# --- The end of the need, standing up at the table.
	guests[1].action={}
	g.behaviour.flag(guests[1],"hunger")
	expect.call("long_tea_table" in g.behaviour.data.eaten_there and g.behaviour.data.services.long_tea_table.hunger.all(func(k):return g.clip(["default"],"object","long_tea_table").actions.has(k)),"There is something to eat on the table")
	# --- Put down, something long lies down.
	for row in [["croquet_mallet",true],["lace_parasol",true],["champagne_flute",false]]:
		var kit:Dictionary=g.World.Cat.entries[row[0]]
		var v:String=kit.variants.keys()[0]
		var o=g.world.drop({"asset":row[0],"variant":v,"state":kit.variants[v].keys()[0]},g.world.ground(at))
		var low:=INF
		for corner in o.node.mesh.get_faces():low=minf(low,(o.node.transform*corner).y)
		expect.call(absf(o.node.basis.y.y)<.9 if row[1] else o.node.basis.y.y>.99,"A dropped %s %s"%[row[0],"lies down" if row[1] else "stands"])
		expect.call(absf(low-g.world.ground(at).y)<.02,"And not in the ground")
		g.world.remove_prop(o)
	# --- Music is whoever is playing.
	var seat:={"f":c.thing("quartet_seat","Cello",at)}
	expect.call(g.strings.TUNES.quartet_seat.values().all(func(k):return g.strings.stream(k)!=null),"All four parts are there")
	var long:Array=g.strings.TUNES.quartet_seat.values().map(func(k):return g.strings.stream(k).get_length())
	expect.call(long.max()-long.min()<.02,"And they are exactly as long as each other")
	expect.call(not g.strings.playing(seat),"Nobody at the cello, no cello")
	# --- And then it comes down.
	expect.call(g.World.Cat.entries.marquee.has("shelter") and g.World.Cat.entries.tiki_bar.has("shelter"),"A roof is a roof")
	var D=g.downpour
	var lawn:=Vector2.INF
	for i in 4000:
		var q:Vector2=at+Vector2.RIGHT.rotated(i*2.4)*sqrt(i)*1.1
		if D.open(q) and g.available_ground(q) and g.spacing.walkable(g.world.routes,q) and g.world.routes.route(q,D.cover(q),.5,0.):
			lawn=q
			break
	expect.call(lawn.is_finite(),"Somewhere out of doors")
	for q in guests:
		g.people.erase(q)
		q.queue_free()
	guests.clear()
	for i in 6:
		var q=g.behaviour.spawn("Group · Gentry","","",lawn+Vector2.RIGHT.rotated(i)*i*.5)
		if q:guests.append(q)
	g.set_weather(1)
	D.wait=0.
	D.tick(.1)
	expect.call(not D.raining,"Nobody runs from a shower")
	g.set_weather(5)
	D.wait=0.
	D.tick(.1)
	expect.call(D.raining,"They would from this")
	var out_:Array=guests.filter(func(q):return D.may(q) and D.open(q.here))
	expect.call(out_.size()>=3,"%d of them out in it"%out_.size())
	if out_:
		expect.call(await c.wait_until(func():return out_.all(func(q):return q.mind.has("rain") and not q.mind.rain.has("from")),400),"%d of them have noticed"%out_.size())
		for q in out_:
			if q.mind.rain.has("umbrella"):continue
			expect.call(not D.open(D.spots[q]) if D.spots.has(q) else true,"Somewhere dry to run to")
		expect.call(await c.wait_until(func():return out_.all(func(q):return q.mind.get("rain",{}).has("umbrella") or not D.open(q.here)),1500),"And there they all are")
	g.set_weather(0)
	D.wait=0.
	D.tick(.1)
	expect.call(D.spots.is_empty() and g.people.all(func(q):return not q.mind or not q.mind.has("rain")) and g.people.all(func(q):return not q.held or q.held.asset!="umbrella"),"And when it stops, nobody has an umbrella and nobody is hiding")
	print("INFO rain ",D.count)
	for q in guests+[staff]:g.people.erase(q)
	for q in guests+[staff]:q.queue_free()
	print("Party failures ",c.failed)
	c.get_tree().quit(1 if c.failed else 0)
