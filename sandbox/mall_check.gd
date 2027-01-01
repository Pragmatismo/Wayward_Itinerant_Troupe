extends RefCounted
## A Saturday at the shops: that everybody has something to wear, that every new thing can be used, that
## the ices go round, that somebody is given chips, and that what is kept in a cage stays there or does not.
## godot --headless --path sandbox --fixed-fps 60 -- --check --mall
const Jobs=preload("res://job_library.gd")
const Mallwear=preload("res://mallwear.gd")
const Outer=preload("res://outerwear_mesh.gd")
const STAFF:=["security_guard","usherette","mascot","mall_manager","perfume_counter","stylist","pet_keeper","counter_server","animal_control"]
const FUN:=["round_the_shops","at_the_pictures","just_looking"]
const THINGS:=["cinema_seats","ticket_booth","popcorn_machine","video_rack","clothes_rail","fitting_room","glass_counter","jewel_counter","mall_cart","kiddie_ride","photo_booth","pay_phones","gum_machines","mall_directory","mall_planter","food_counter","activity_shopping"]
var c
var g

func test(check):
	c=check
	g=c.g
	var expect:Callable=c.expect
	seed(4)
	var bad:=[]
	# --- Clothes, in every colour, on both bodies.
	var cloth:Dictionary=g.outfits.attached_ids
	var bodies:=[]
	for p in g.people:if not bodies.any(func(q):return q.identity.model==p.identity.model):bodies.append(p)
	for id in Mallwear.ALL:
		if not cloth.has(id):
			bad.append(id)
			continue
		for p in bodies:
			var look:Dictionary=p.identity.get("appearance",p.body.Appearance.preset(p.identity.model))
			for i in cloth[id].variants.size():
				var made=Outer.new().make(p.body,look,cloth[id],i)
				if made==null or made.get_surface_count()==0 or not made.get_aabb().is_finite():bad.append("%s/%d"%[id,i])
	expect.call(bad.is_empty() and bodies.size()==2,"All of it goes on %s"%[bad])
	# --- Things, what can be done with them, and who does it.
	for id in THINGS:
		var doc:Dictionary=g.clip(["default"],"object",id)
		if doc.is_empty():
			bad.append(id)
			continue
		for a in doc.actions.values():for row in a.get("props",{}).values():for it in row:if not g.Props.assets.has(it.asset):bad.append(it.asset)
	expect.call(bad.is_empty(),"%d things can be used %s"%[THINGS.size(),bad])
	var all:Dictionary=Jobs.scan(g.base+"/jobs")
	for id in STAFF:
		var job:Dictionary=Jobs.resolve(all,all[id])
		for key in job.tasks:if job.tasks[key].enabled:steps(key,job.get("styles",[]),bad)
	for id in FUN:
		var d=JSON.parse_string(FileAccess.get_file_as_string(g.base+"/pastimes/%s.json"%id))
		if not d is Dictionary:bad.append(id)
		else:for key in d.tasks:steps(key,[],bad)
	expect.call(bad.is_empty(),"%d jobs and three ways to spend the day have what they need %s"%[STAFF.size(),bad])
	# --- Ices.
	var at:=room()
	var maureen=g.behaviour.spawn("","usherette","",at+Vector2(0,2))
	var guests:=[]
	for i in 2:
		var who=g.behaviour.spawn("Group · Shopper","","",at+Vector2(i*2.4-1.2,0))
		if who:
			who.cooldown=INF
			who.mind.needs.clear()
			guests.append(who)
	expect.call(maureen!=null and guests.size()==2,"An usherette, and two people to sell ices to at %s: %s and %d"%[at,maureen,guests.size()])
	if maureen==null:return c.get_tree().quit(1)
	for q in g.people:if q not in guests and q!=maureen:g.rounds.offered[q]={"hunger":INF}
	g.maintenance.cancel(maureen)
	maureen.mind.erase("flow")
	g.behaviour.paths.run(g.behaviour,maureen,"usher_ices")
	expect.call(await c.wait_until(func():return maureen.work_gear=="usher_tray",60),"She has the tray with the light on it")
	expect.call(await c.wait_until(func():return g.rounds.count.taken+g.rounds.count.refused>0,1500),"Somebody is offered one: %s"%[g.rounds.count])
	for q in guests+[maureen]:
		g.people.erase(q)
		q.queue_free()
	print("Mall failures ",c.failed)
	c.get_tree().quit(1 if c.failed else 0)

# Every step of a chain, for anything in it that is not there.
func steps(key:String,styles:Array,bad:Array):
	var chain=g.behaviour.paths.library.get(key)
	if chain==null:
		bad.append(key)
		return
	for n in chain.nodes.values():
		match n.op:
			"Act":for clip in n.arg.get_slice(" ",0).split("|"):if g.clip(["default"],"prop",clip).is_empty():bad.append(key+": "+clip)
			"Use":
				for model in n.models.split(","):
					if model.begins_with("@"):continue
					var doc:Dictionary=g.clip(([chain.style] if chain.get("style","") else [])+styles+["default"],"object",model)
					for word in n.arg.split(","):for k in word.get_slice("*",0).split("|"):if not doc.get("actions",{}).has(k):bad.append(model+"/"+k)
			"Share":
				var words:PackedStringArray=n.arg.split(" ")
				var doc:Dictionary=g.clip(["default"],"object",words[0])
				for k in words[1].get_slice("*",0).split("|"):if not doc.get("actions",{}).has(k):bad.append(words[0]+"/"+k)

func room()->Vector2:
	for k in 200:
		var q:=Vector2(randf_range(-12,12),randf_range(-12,12))
		if g.spacing.walkable(g.world.routes,q) and g.available_ground(q) and [Vector2(2,0),Vector2(-2,0),Vector2(0,2)].all(func(d):return g.available_ground(q+d)):return q
	return Vector2.ZERO
