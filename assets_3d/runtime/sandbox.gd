extends Node3D
## The living world: a map, everybody on it and the clock they live by, played as one of them.
## Another game can extend this and be somebody else, or nobody. It replaces arrive(),
## _physics_process() and _unhandled_input(), and calls live() to keep everything going.
## player may be null. ui may be too.
const Layers=preload("res://layers.gd")
const World=preload("res://runtime/world.gd")
const Graph=preload("res://interactions.gd")
const Props=preload("res://prop_library.gd")
const Motion=preload("res://motion.gd")
const Gear=preload("res://runtime/pool_gear.gd")
var base
var config
var world
var map_id
var memory={}
var models={}
var mess=preload("res://runtime/mess.gd").new()
var maintenance=preload("res://runtime/maintenance.gd").new()
var shifts=preload("res://runtime/shifts.gd").new()
var speech=preload("res://runtime/speech.gd").new()
var bubbles=preload("res://runtime/talk/bubbles.gd").new()
var delivery=preload("res://runtime/delivery.gd").new()
var orders=preload("res://runtime/orders.gd").new()
var behaviour=preload("res://runtime/behaviour.gd").new()
var feelings=preload("res://runtime/feelings.gd").new()
var bookings=preload("res://runtime/guests/bookings.gd").new()
var reviews=preload("res://runtime/guests/reviews.gd").new()
var usage=preload("res://runtime/usage.gd").new()
var mischief=preload("res://runtime/mischief.gd").new()
var romance=preload("res://runtime/romance/romance.gd").new()
var tidy=preload("res://runtime/tidy.gd").new()
var airing=preload("res://runtime/airing.gd").new()
var downpour=preload("res://runtime/downpour.gd").new()
var puddles=null
var rounds=preload("res://runtime/rounds.gd").new()
var strings=preload("res://runtime/strings.gd").new()
var cinema=preload("res://runtime/cinema.gd").new()
var repairs=preload("res://runtime/repairs.gd").new()
var telly=preload("res://runtime/telly.gd").new()
var traffic=preload("res://runtime/traffic.gd").new()
var animals=preload("res://runtime/animals/animals.gd").new()
var afloat=preload("res://runtime/water/afloat.gd").new()
var shop=preload("res://runtime/shop.gd").new()
var kitchen=preload("res://runtime/kitchen.gd").new()
var characters=preload("res://runtime/characters.gd").new()
var project:=""   # the folder with game.json in it
var rest=preload("res://runtime/rest.gd").new()
var pastimes=preload("res://runtime/pastimes.gd").new()
var talk=preload("res://runtime/talk/talk.gd").new()
var planner=preload("res://runtime/guests/planner.gd").new()
var schedule=preload("res://runtime/schedule.gd").new()
var events=preload("res://runtime/events/events.gd").new()
var commute=preload("res://runtime/events/commute.gd").new()
var trips=preload("res://runtime/events/trips.gd").new()
var register=preload("res://runtime/guests/register.gd").new()
var outfits=preload("res://runtime/outfits.gd").new()
var clips={}
var graphs={}
var settled=false   # whether the people on the map have arrived

func start(folder,cfg):
	base=folder
	config=cfg
	project=Layers.project
	World.Cat.scan(base+"/library")
	for id in World.Cat.entries:
		var kit=World.Cat.entries[id]
		if kit.has("variants"):
			if kit.category.begins_with("props/"):
				Props.assets[id]=kit
				if kit.get("interactive",false):Graph.objects[id]=kit
			else:Graph.objects[id]=kit
		elif kit.get("placement")=="object" and kit.has("path"):
			Graph.objects[id]={"id":id,"model":kit.path,"variants":{"Default":{"Default":[]}}}
	Graph.root=base+"/animations"
	Graph.scan()
	add_child(cam)
	add_child(path_lines)
	feelings.g=self
	schedule.setup(self)
	rest.g=self
	register.setup(self)
	talk.setup(self)
	planner.setup(self)
	reviews.setup(self)
	mischief.setup(self)
	romance.setup(self)
	tidy.g=self
	airing.g=self
	downpour.g=self
	rounds.g=self
	strings.g=self
	cinema.g=self
	animals.setup(self)
	shop.setup(self)
	kitchen.setup(self)
	characters.setup(self)
	usage.setup(self)
	behaviour.setup(self)
	orders.setup(self)
	delivery.g=self
	commute.setup(self)
	trips.setup(self)
	events.setup(self)
	pastimes.setup(self)
	travel(cfg.start)
	if world:arrive()

# Who is playing, how they see it and what is on the screen.
func arrive():
	behaviour.spawn("","","",Vector2(spawn_point.x,spawn_point.z))
	possess(people[0])
	settle()
	set_view(1)
	ui=preload("res://runtime/hud.gd").new()
	add_child(ui)
	ui.add_child(speech)
	ui.add_child(bubbles)
	bubbles.setup(self)
	ui.setup(self)

# Everybody placed on the map turns up.
func settle():
	settled=true
	shifts.enter(self)

func clip(styles,section,id):
	var path=Graph.resolve(styles,section,id)
	if not path:return {}
	if not clips.has(path):
		var data=JSON.parse_string(Layers.text(path))
		var error=Graph.validate(data) if section=="object" else Motion.validate(data)
		if error:push_warning(path+" "+error)
		clips[path]=data if not error else {}
	return clips[path]

signal cue(event)
const Pawn=preload("res://runtime/pawn.gd")
const Session=preload("res://runtime/session.gd")
const VIEWS=["","Isometric","Third person","First person","Point & click","Free camera"]
var cam=Camera3D.new()
var spawn_point
var people=[]
func reload_people():
	behaviour.reload_sources()
	changed()

var crowd=false
var spacing=preload("res://runtime/personal_space.gd").new()
var avoidance=true:
	set(value):
		avoidance=value
		spacing.buckets.clear()
		spacing.refresh=0.
		for p in people:p.reset_space()
		debug_timer=0.
var planning_delay=0.
var massage_duration=24.
var player
var buggy=preload("res://runtime/buggy.gd").new()
var chosen
var sessions=[]
var ui
var message=""
var timer=0.
var speed=1.:
	set(value):
		if value>0.:last_speed=value
		speed=value
var last_speed=1.
# The world clock persists across travel. Seek previews time without ticking NPCs.
var minutes=9.*60.
var day_length=60.
var clock_rate=1.
var linked=true
var studio=false
var weather=0
var flashes=true

var fair_bonus=10
var breeze_offset=0.
var breeze_time=0.
func sky_choice():
	return weather if weather else (6 if fair_bonus==0 else (7 if fair_bonus==20 else 0))

func fair_sky():
	world.daylight.sky.set_shader_parameter("fair_style",0. if weather else float(fair_bonus-10)/10.)

func set_weather(index):
	fair_bonus=0 if index==6 else (20 if index==7 else 10)
	if index in [6,7]:index=0
	world.daylight.set_weather(index,flashes)
	if weather!=world.daylight.weather:
		for p in people:
			if p.mind:p.mind.plan.clear()
	weather=world.daylight.weather
	fair_sky()

func set_flashes(on):
	flashes=on
	world.daylight.set_weather(weather,flashes)

func _process(delta):
	if world and fair_bonus==20 and not weather:
		breeze_time+=delta
		if breeze_time>=.2:
			breeze_offset+=breeze_time*.034
			breeze_time=0.
			world.daylight.sky.set_shader_parameter("breeze_offset",breeze_offset)
	if behaviour.queue:behaviour.spawn.callv(behaviour.queue.pop_front())
	elif outfits.pending:outfits.tick()
	if weather>=3 and world:world.daylight.tick_weather(delta)
	if world:cinema.tick(delta)
	if world and (weather or puddles):
		if puddles==null:
			puddles=preload("res://runtime/puddles.gd").new()
			add_child(puddles)
			puddles.setup(self)
		puddles.tick(delta*speed,cam.global_position-cam.global_basis.z*6.)

func clock_text():
	return "Day %d  ·  %s"%[floori(minutes/1440.)+1,world.daylight.clock_text(minutes)]

func update_light():
	world.daylight.set_time(minutes/60.,"Indoor" if studio else "Time of day")

func seek(minute):
	minutes=floor(minutes/1440.)*1440.+clampf(minute,0.,1439.)
	update_light()

func advance_clock(dt):
	if speed<=0. or clock_rate<=0.:return
	minutes+=dt*24./day_length*clock_rate*(speed if linked else 1.)
	update_light()

var mode=1
var yaw=.65
var pitch=-.65
var zoom=15.
var free_at=Vector3.ZERO
var cut=true
var labels=true
var debug_paths=false
var queued_click=null
var placing=null
var watching
var ghost
var tint=StandardMaterial3D.new()

func watch(p):
	ui.close()
	if p and mode not in [1,2,4]:set_view(1)
	watching=p
	update_camera()

func reset_npcs(only=null):
	if not only or only==delivery.worker or only in delivery.guests:delivery.cancel()
	var cast=[only] if only else people
	if not only:
		behaviour.queue.clear()
		end_place()
		watching=null
		chosen=null
		queued_click=null
	for p in cast:
		if p==player:continue
		if p.chat:p.chat.leave(p)
		maintenance.cancel(p)
		if p.order:orders.cancel(p.order)
		if p.job:p.job.finish()
		p.action={}
		p.hand.visible=not p.held.is_empty()
		p.patrol.clear()
		p.direct("Explore")
		p.reset_space()
		p.cooldown=0.
		var m=p.mind
		if m:
			m.visit={}
			m.erase("return_table")
			m.erase("round")
			m.erase("table_order")
			m.plan.clear()
			m.avoid.clear()
			for key in ["flow","next_chain","last_item","last_pool","just_swam","tried_seat"]:m.erase(key)
			if m.has("shift"):
				m.shift.next=0.
				m.shift.task=""
			m.why="Choosing next activity"
		p.swim.clear()
		if p.floor_id==map_id and p.swim.immersed(p):p.swim.leave(p)
		elif p.before_swim:behaviour.change_back(p)
		if p.floor_id==map_id:p.animate(0.,0.)
	planning_delay=0.
	spacing.refresh=0.
	note("Autonomy restored" if only else "NPC plans reset")
	changed()

func begin_place(spec):
	if buggy.vehicle:
		note("Get out first")
		return
	watching=null
	if mode==3:set_view(1)
	placing=spec
	if ghost:return
	ghost=Node3D.new()
	add_child(ghost)
	ghost.hide()
	tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for part in [[0,1.65,.13,.27],[0,1.14,.205,.72],[-.27,1.1,.07,.66],[.27,1.1,.07,.66],[-.115,.45,.094,.89],[.115,.45,.094,.89]]:
		var piece=MeshInstance3D.new()
		var shape=CapsuleMesh.new()
		shape.radius=part[2]
		shape.height=part[3]
		piece.mesh=shape
		piece.position=Vector3(part[0],part[1],0)
		piece.material_override=tint
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(piece)

func end_place():
	placing=null
	if ghost:ghost.hide()

func preview_site(pos):
	var hit=pick_surface(pos,false)
	ghost.visible=not hit.is_empty()
	if not hit:return null
	var q=Vector2(hit.position.x,hit.position.z)
	var ok=spacing.walkable(world.routes,q) and available_ground(q) and spacing.vacant(self,q,[])
	ghost.position=world.ground(q)
	ghost.rotation.y=yaw
	tint.albedo_color=Color("65ffb39a") if ok else Color("ff60669a")
	return q if ok else null

var lanes=[]
var active_objects=[]
var animation_ids={}
var path_lines=MeshInstance3D.new()
var debug_timer=0.

func changed():
	if ui:ui.dirty=true

func note(msg):
	message=msg
	timer=3.

func local_cast():
	return people.filter(func(p):return p.floor_id==map_id)

# Another game may want only part of one.
func read_map(id)->Dictionary:return World.read_map(config.maps[id].path)

func travel(id,lift:=false):
	if buggy.vehicle and not buggy.leave(self,true):return false
	var info=config.maps[id]
	var doc=read_map(id)
	if not doc:
		note("Invalid map · "+info.file)
		return false
	delivery.leave_floor()
	if world:
		events.reset()
		trips.leave_floor()
		commute.leave_floor()
		animals.leave_floor()
		afloat.clear()
	romance.together.reset()
	romance.hands.reset()
	talk.floor_changed()
	orders.reset()
	for session in sessions.duplicate():session.finish()
	if ui:ui.close()
	end_place()
	watching=null
	queued_click=null
	spacing.buckets.clear()
	spacing.refresh=0.
	for actor in people:
		actor.reset_space()
		actor.work_gear=""
	maintenance.enter(self)
	repairs.enter(self)
	telly.enter(self)
	traffic.enter(self)
	if world:world.free()
	var same=id==map_id
	map_id=id
	world=World.new()
	add_child(world)
	if not memory.has(id):memory[id]={"states":{},"removed":{},"drops":{},"doors":{}}
	var at=Vector2(info.spawn[0],info.spawn[1])
	animation_ids.clear()
	for style in Layers.dirs(Graph.root):
		var path=Graph.root.path_join(style+"/object")
		if not Layers.has_dir(path):continue
		for file in Layers.files(path):
			if file.ends_with(".caj"):animation_ids[file.get_basename()]=true
	world.animated=animation_ids
	world.load_plan(doc,memory[id],at)
	mess.enter(self)
	lanes=preload("res://runtime/swimming.gd").lanes(world)
	update_light()
	world.daylight.set_first_person(mode==3)
	world.daylight.set_weather(weather,flashes)
	fair_sky()
	cam.environment=world.env
	cam.current=true
	if lift:at=world.portals.get(config.lift,at)
	spawn_point=world.ground(world.routes.safe(at))+Vector3.UP*.06
	active_objects.clear()
	delivery.desks.clear()
	for o in world.objects.values():
		if o.f.get("model")=="lobby_desk":delivery.desks.append(o)
		# Floor poses do not suit a pile on a shelf. That one can still be picked up.
		if o.prop and float(o.f.get("elevation",0.))>.25:continue
		if o.f.get("model","") in animation_ids and o.f.model in Graph.objects:
			if Graph.objects[o.f.model].has("model"):
				o.f.variant="Default"
				o.f.state="Default"
			active_objects.append(o)
	for p in people:
		p.halt()
		if p==player:
			p.floor_id=id
			p.action={}
			if not same or lift:
				p.patrol.clear()
				p.direct("Stay")
				p.position=spawn_point
				if avoidance:
					var site=spacing.nearby(self,p.here,p)
					if site!=p.here:p.position=world.ground(site)+Vector3.UP*.06
		elif p.orders=="Follow":p.direct("Stay")
		p.visible=p.floor_id==id
		p.collision_layer=2 if p.visible else 0
	chosen=null
	schedule.floor_changed()
	behaviour.floor_changed()
	romance.floor_changed()
	usage.floor_changed()
	shop.floor_changed()
	kitchen.floor_changed()
	pastimes.floor_changed()
	animals.floor_changed()
	afloat.enter(self)
	airing.enter()
	downpour.spots.clear()
	cinema.enter()
	if puddles:puddles.clear()
	commute.floor_changed()
	if settled:shifts.enter(self)
	free_at=spawn_point
	changed()
	return true

func spawn_actor(person,at):
	var p=Pawn.new()
	add_child(p)
	p.floor_id=map_id
	var site=world.routes.safe(at)
	if avoidance:
		site=spacing.nearby(self,site,p)
		spacing.refresh=0.
	p.position=world.ground(site)+Vector3.UP*.06
	if not p.setup(self,person.duplicate()):
		p.queue_free()
		return
	people.append(p)
	if not outfits.layers.Tattoos or outfits.situation:
		if not person.get("role_spawn",false):p.preview=outfits.preview_for(p)
		outfits.pending.append(p)
	if crowd:p.direct("Explore")
	chosen=p
	changed()
	return p

func possess(p):
	if p in delivery.guests or p==delivery.worker:return
	watching=null
	if buggy.vehicle and not buggy.leave(self,true):return
	if not p or p.floor_id!=map_id:return
	pastimes.stop(p)
	var old=player
	if old:
		old.body.body_mesh.show()
		if not old.job and not old.order:old.halt()
	player=p
	maintenance.cancel(p)
	if orders.incoming.has(p):orders.cancel(p.order)
	if p.mind and p.mind.visit:behaviour.cancel(p)
	# The first-person camera samples the head even if the clock is paused.
	player.present()
	if p.job and not p.job.ticket and not p.job.purchase and not p.job.appointment:p.job.automatic=false
	if not p.job and not p.order:p.halt()
	chosen=old if old!=p and old and old.visible else null
	free_at=p.position
	if mode in [2,3]:yaw=p.rotation.y+PI
	if ui and ui.page in ["near","lift","actions"]:ui.close()
	note("Controlling "+p.identity.name)
	changed()

func graph_for(p,o):
	var styles=p.styles if p else ["default"]
	var key=[styles,o.f.model,o.f.variant]
	if not graphs.has(key):
		var data=clip(styles,"object",o.f.model)
		if not data or not data.variants.get(o.f.variant,{}).get("enabled",true):graphs[key]={}
		else:
			var resolved=data.duplicate()
			resolved.slots=Graph.slots_for(data,o.f.variant)
			resolved.start_states={}
			graphs[key]=resolved
	return graphs[key]

func use_object(p,o):
	if orders.rules.has(o.f.model):return orders.offer(p,o)
	return interact(p,o)

# helpers fills the roles after the first in order, for scripted scenes.
func interact(p,o,point:="",auto:=false,ticket={},appointment={},helpers:=[]):
	if orders.tickets.has(o.f.id) and not is_same(orders.tickets[o.f.id],ticket):return false
	if not available_for_activity(p):return false
	var data=graph_for(p,o)
	if not data:
		note("No interaction for this variant")
		return false
	if not appointment and data.has("service_request") and orders.appointments.configured(data.service_request):
		return orders.appointments.request(p,o,data,point if point else data.slots.keys()[0],auto)
	var available=data.slots.keys()
	for s in sessions:
		if s.obj.node!=o.node:continue
		if data.occupancy=="exclusive" or s.doc.occupancy=="exclusive" or data.occupancy=="multiple":
			available.clear()
		else:available.erase(s.slot)
	if not available or (point and not available.has(point)):
		note("Already in use")
		return false
	if point:available=[point]
	else:
		var distance=func(id):return p.position.distance_squared_to(Session.anchor(o,data,id,data.roles[0]).origin)
		available.sort_custom(func(a,b):return distance.call(a)<distance.call(b))
	point=available[0]
	var approach=PackedVector2Array()
	if data.get("seat_entry",false):
		for candidate in available:
			approach=Session.seat_path(world.routes,p.here,o,data,candidate,p.staff_avoidance())
			if approach:
				point=candidate
				break
		if approach.is_empty():
			if not auto:note("No clear path to a free seat")
			return false
	var cast=[p]
	var spare=data.get("optional_roles",[])
	if appointment:cast.append(appointment.server)
	elif helpers:
		if helpers.size()>=data.roles.size() or helpers.any(func(a):return a==p or not available_for_activity(a)):
			note("Someone needed here is busy")
			return false
		cast.append_array(helpers)
	# People with an optional partner only bring one when somebody is selected.
	elif data.roles.size()>1 and (spare.size()<data.roles.size()-1 or (not auto and chosen and chosen!=p and available_for_activity(chosen))):
		var extras=local_cast().filter(func(a):return a!=p and available_for_activity(a))
		if auto:extras=extras.filter(func(a):return a!=player and a.orders=="Explore" and can_join(a,o.at))
		extras.sort_custom(func(a,b):return a.position.distance_to(o.node.position)<b.position.distance_to(o.node.position))
		if not auto and chosen in extras:
			extras.erase(chosen)
			extras.push_front(chosen)
		for i in range(1,data.roles.size()):
			if not extras and data.roles[i] in spare:break
			if not extras:
				if not auto:note("Need another free participant")
				return false
			cast.append(extras.pop_front())
	var session=Session.new()
	session.automatic=auto
	add_child(session)
	if not session.setup(self,o,data,point,cast,approach):return false
	session.ticket=ticket
	if appointment:
		session.appointment=appointment
		session.sequence=appointment.steps.duplicate()
		session.scripted=true
	sessions.append(session)
	changed()
	return true

func available_ground(at):
	return not world.terrain.pool_at(at) and world.terrain.zone(at)==0

func can_join(p,at):
	return not p.mind or (not p.mind.has("shift") and not events.has(p) and not commute.busy(p) and not trips.has(p) and not p.moving() and not p.mind.visit and not p.before_swim and not p.mind.meal and not p.mind.drink)

func available_for_activity(p):
	return (not p.chat or p.chat.moves.has(p) or p.chat.outing) and not p.order and not p.job and not p.action and not p.swim.phase and not world.terrain.pool_at(p.here) and world.terrain.zone(p.here)==0

func partner_for(p,auto):
	var partner=null
	for a in local_cast():
		if a==p or not available_for_activity(a):continue
		if auto and (a==player or a.orders!="Explore" or a.cooldown>0 or not can_join(a,p.here)):continue
		if not auto and a==chosen:return a
		var distance=p.here.distance_to(a.here)
		if distance<10 and (not partner or distance<p.here.distance_to(partner.here)):partner=a
	return partner

func clear_patch(tr,length,width,tolerance):
	for i in range(ceili(length/.2)+1):
		for x in [-width,0.,width]:
			var at=tr*Vector3(x,0,minf(length,i*.2))
			var q=Vector2(at.x,at.z)
			if world.routes.nearest(q,.16)==world.routes.INVALID or world.terrain.pool_at(q) or world.terrain.zone(q)>0 or absf(world.ground(q).y-tr.origin.y)>tolerance:return false
	return true

func activity(p,id,key,auto:=false):
	if auto and behaviour.facilities.clearance(p.here)>=2:return false
	if not available_for_activity(p) or id not in Graph.ACTIVITIES:return false
	var doc=clip(p.styles,"object",id)
	if not doc or not doc.actions.has(key) or doc.actions[key].from!=doc.start:return false
	var cast=[p]
	var tr=p.transform
	tr.origin=world.ground(p.here)
	if doc.roles.size()>1:
		var partner=partner_for(p,auto)
		if not partner:
			if not auto:note("Select a free partner or move closer to one")
			return false
		cast.append(partner)
		var dir=partner.here-p.here
		if dir:tr.basis=Basis(Vector3.UP,atan2(dir.x,dir.y))
	var towel=id=="activity_sunbathe"
	var length=2.3 if towel else (.94 if cast.size()>1 else .2)
	var space=false
	for angle in [0,PI/2,-PI/2,PI]:
		var candidate=tr.rotated_local(Vector3.UP,angle)
		# A flat 83 cm towel cannot follow a step or crest.
		if not clear_patch(candidate,length,.415 if towel else .28,.01 if towel else .15):continue
		if not avoidance or spacing.clear_patch(self,candidate,cast,length,doc.get("personal_space",{}).get("placement",.33)):
			tr=candidate
			space=true
			break
	if not space:
		if not auto:note("Find a little more clear ground")
		return false
	# The session is its own temporary stage, with no map edit or prop cost.
	var s=Session.new()
	add_child(s)
	s.transform=tr
	s.automatic=auto
	s.requested=key
	var item={"node":s,"f":{"variant":"Default","state":"Default","name":Graph.ACTIVITIES[id]}}
	if not s.setup(self,item,doc,"here",cast,[]):return false
	sessions.append(s)
	changed()
	return true

func close_by():
	if buggy.vehicle:return [["Park and get out · F","park",null]]
	var out=[]
	var cart=buggy.nearby(self)
	if cart:out.append(["Drive the "+buggy.KINDS[cart.f.model].name+" · F","drive",cart])
	if player.order:return [["Cancel order · "+player.order.rule.item,"cancel_order",player.order]]
	for t in orders.tickets.values():
		if orders.can_serve(player,t):
			out.append(["Serve "+t.buyer.identity.name+" · "+t.rule.item,"serve",t])
	if player.swim.immersed(player):
		out.append(["Splash and play","splash",null])
		if player.swim.exit_lane(player):out.append(["Swim to the edge","shore",null])
		return out
	if player.swim.phase:return [["Stop swimming route","stop_swim",null]]
	if world.terrain.zone(player.here)==1:
		out.append(["Stomp and splash","stomp",null])
		return out
	out.append_array(animals.offers(player))
	if config.has("lift") and world.portals.has(config.lift) and player.here.distance_to(world.portals[config.lift])<2.4:
		out.append(["Take lift","lift",null])
		if player.mind:out.append(["Go to bed","bed",null])
	var door=world.nearest_opening(player.here)
	if door:out.append([("Close " if door.open else "Open ")+("curtains" if door.has("curtain") else "window" if door.has("panes") else "door"),"door",door])
	for o in active_objects:
		if Gear.at(self,o) or buggy.KINDS.has(o.f.model):continue
		# On long fixtures the usable point can be well away from the pivot.
		var near=o.at.distance_to(player.here)<2.65
		if not near and maxf(o.f.width,o.f.depth)<4.:continue
		var data=graph_for(player,o)
		if not data:continue
		if near or data.slots.keys().any(func(point):
			return player.position.distance_to(Session.anchor(o,data,point,data.roles[0]).origin)<2.65
		):
			if orders.rules.has(o.f.model):
				if orders.tickets.has(o.f.id):continue
				if orders.provider(player,orders.rules[o.f.model]):
					out.append(["Prepare directly · "+o.f.name,"prepare",o])
				var verb="Order " if orders.wants_staff(player,o) else "Collect "
				for need in orders.rules[o.f.model].get("menu",{}):
					var option=orders.menu(o,need)
					if option:out.append(["Order "+option.item+" · "+o.f.name,"menu",o,need])
				out.append([verb+orders.rules[o.f.model].item+" · "+o.f.name,"object",o])
			else:out.append([o.f.name,"object",o])
	for o in world.objects.values():
		if o.prop and o.node.position.distance_to(player.position+Vector3.UP*.8)<1.85:
			out.append(["Pick up "+o.f.name,"prop",o])
	if talk.ready(player):
		for p in local_cast():
			if p!=player and p.here.distance_to(player.here)<2.6 and talk.ready(p) not in ["","queue"]:out.append(["Talk to "+register.of(p).first,"talk",p])
	for ev in events.live:
		if events.of(player)==ev:out.append(["Leave "+ev.title(),"event_leave",ev])
		elif not events.has(player) and ev.open() and ev.stand.at.distance_to(player.here)<14.:out.append(["Join in · "+ev.title(),"event_join",ev])
	var nearby=null
	for lane in lanes:
		if player.here.distance_to(lane.deck)<2.5 and (not nearby or player.here.distance_to(lane.deck)<player.here.distance_to(nearby.deck)):nearby=lane
	if nearby:out.append(["Go for a swim" if not nearby.has("gear") else "Use the "+nearby.gear.f.name.to_lower(),"swim",nearby])
	if available_for_activity(player):
		for id in Graph.ACTIVITIES:
			var doc=clip(player.styles,"object",id)
			if not doc:continue
			for key in doc.actions:
				var a=doc.actions[key]
				if a.from==doc.start:out.append([a.label,"activity",[id,key]])
	return out

func pickup(o):
	if not world.objects.has(o.f.id) or not o.prop or player.job:return
	if o.at.distance_to(player.here)>1.85:
		note("Move closer to pick up")
		return
	if Pawn.Handling.approach(player,o):return
	player.receive(o.f.model,o.f.variant,o.f.state)
	world.remove_prop(o)
	note("Picked up "+o.f.name)
	changed()

func drop():
	var h=player.held
	if not h or player.job or player.action:return
	var pos=player.position+player.basis.z*.65
	world.drop(h,world.ground(Vector2(pos.x,pos.z)))
	player.remove_held()
	changed()

func set_view(i):
	watching=null
	end_place()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	mode=i
	world.daylight.set_first_person(i==3)
	pitch=-.66 if mode in [1,4] else (-.16 if mode==3 else -.36)
	if mode in [2,3]:yaw=player.rotation.y+PI
	if mode==5:free_at=player.position
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL if i in [1,4] else Camera3D.PROJECTION_PERSPECTIVE
	cam.near=.045
	cam.far=350.
	update_camera()
	changed()

func update_camera():
	var eyes=player.body.rig.to_global(Pawn.Attach.joint(player.body.rig,"head").origin+Vector3.UP*.085)
	var focus=player.position+Vector3.UP
	if player.job or player.action:focus=eyes.lerp(player.position,.35)
	if buggy.vehicle:focus=buggy.vehicle.node.position+Vector3.UP
	if watching:focus=watching.position+Vector3.UP
	if mode==5:
		free_at=World.Plan.WorldData.confine(free_at,world.world_box)
		focus=free_at
	if mode==3 and (player.job or player.action):yaw=player.rotation.y+PI
	cam.rotation=Vector3(pitch,yaw,0)
	cam.size=zoom
	var length=40. if mode in [1,4] else (zoom*.28 if mode==2 else zoom)
	cam.position=eyes if mode==3 else focus+cam.basis.z*length
	player.body.body_mesh.visible=mode!=3
	world.daylight.set_focus(focus)
	world.cutaway(cam.position,focus,cut and mode in [1,2,4])

func _physics_process(dt):
	if not player:return
	advance_clock(dt)
	var keyboard=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W))).normalized()
	var move=keyboard.rotated(-yaw)
	if mode==5:
		free_at+=Vector3(move.x,int(Input.is_key_pressed(KEY_R))-int(Input.is_key_pressed(KEY_F)),move.y)*dt*zoom
	if queued_click:
		click(queued_click)
		queued_click=null
	live(dt,move,Input.is_key_pressed(KEY_SHIFT))
	update_camera()
	bubbles.tick(dt)
	if placing:
		if get_viewport().gui_get_hovered_control():ghost.hide()
		else:preview_site(get_viewport().get_mouse_position())
	appear(dt)
	debug_timer-=dt
	if debug_paths and debug_timer<=0:
		debug_timer=.16
		draw_paths()

# One step of everybody's day. move and run are for whoever is being played.
func live(dt,move:=Vector2.ZERO,run:=false):
	speech.tick(cam,dt*minf(speed,1.))
	if speed>0:
		delivery.tick(dt*speed)
		register.tick(dt*speed)
		feelings.tick()
		schedule.tick(dt*speed)
		rest.tick(dt*speed)
		bookings.tick(dt*speed)
		reviews.tick(dt*speed)
		usage.tick(dt*speed)
		shop.tick(dt*speed)
		kitchen.tick(dt*speed)
		repairs.tick(dt*speed)
		telly.tick(dt*speed)
		characters.tick(dt*speed)
		mischief.tick(dt*speed)
		talk.tick(dt*speed)
		talk.outings.tick(dt*speed)
		romance.tick(dt*speed)
		planner.tick(dt*speed)
		pastimes.tick(dt*speed)
		events.tick(dt*speed)
		commute.tick(dt*speed)
		trips.tick(dt*speed)
		traffic.watch(dt*speed)
		animals.tick(dt*speed)
		afloat.tick(dt*speed)
		strings.tick(dt)
		downpour.tick(dt*speed)
	var cast=local_cast()
	var ticks=ceili(speed)
	for i in ticks:
		var step_time=dt*speed/ticks
		world.tick(step_time)
		mess.tick(cast,step_time)
		maintenance.update()
		if buggy.vehicle:
			buggy.drive(self,step_time,int(Input.is_key_pressed(KEY_W))-int(Input.is_key_pressed(KEY_S)),int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),Input.is_key_pressed(KEY_SPACE))
		planning_delay-=step_time
		behaviour.elapsed+=step_time
		orders.tick(step_time)
		behaviour.facilities.tick(cast,step_time)
		if avoidance:spacing.tick(cast,step_time)
		# One person makes up their mind at a time: whoever has been waiting longest. When there
		# is a queue for it they get through it faster.
		var next=null
		var queue=0
		if planning_delay<=0:
			for p in cast:
				if p==player or p.cooldown>step_time or not p.visible or p.orders!="Explore" or p.order or p.job or p.action or p.swim.phase or p.moving() or p.mind.get("visit") or talk.holds(p) or commute.riding.has(p) or trips.carried.has(p):continue
				queue+=1
				if next==null or p.cooldown<next.cooldown:next=p
		for p in cast:
			if not p.visible or (buggy.vehicle and p==player) or commute.riding.has(p) or trips.carried.has(p):continue
			if p.mind:behaviour.update(p,step_time)
			elif p.before_swim and not p.job and (p==player or p.orders!="Explore"):behaviour.change_back(p)
			if p!=player and p.orders=="Explore" and not p.order and not p.job and not p.action and not p.swim.phase:
				p.cooldown-=step_time
				if p==next and p.cooldown<=0 and not p.moving() and not p.mind.get("visit") and not talk.holds(p):
					planning_delay=clampf(.7/queue,.02,.12)
					if p.mind:behaviour.decide(p)
					else:explore(p)
			var steer=p==player and mode in [1,2,3] and not p.asleep
			p.advance(step_time,move if steer else Vector2.ZERO,run,yaw+PI if steer and mode==3 else null)
		for s in sessions.duplicate():s.tick(step_time)

# Pose whoever the camera can see, once it is where it is going to be.
func appear(dt):
	var planes=cam.get_frustum()
	for p in local_cast():
		p.present(planes)
		p.blink(dt*speed)
		var show_label=labels and p!=player and not speech.lines.has(p)
		if p.label.visible!=show_label:p.label.visible=show_label
		var color=Color("ffd78c") if p==chosen else Color.WHITE
		if p.label.modulate!=color:p.label.modulate=color
	romance.finish()
	timer-=dt

func draw_paths():
	var mesh=ImmediateMesh.new()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test=true
	mat.vertex_color_use_as_albedo=true
	for p in local_cast():
		if avoidance:
			var tint=Color("f98157") if p.space.blocked else Color("66d6ff")
			ring(mesh,mat,p.space.center,p.position.y,p.space.radius,tint)
			if p.moving():ring(mesh,mat,p.path[-1],world.ground(p.path[-1]).y,.28,Color("ffcc66"))
			if p.swim.phase=="back":ring(mesh,mat,p.swim.lane.deck,p.swim.lane.pool.rim,.3,Color("ffcc66"))
		if not p.moving():continue
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,mat)
		mesh.surface_set_color(Color("ffcc66") if p==player else Color("49ffbc"))
		mesh.surface_add_vertex(p.position+Vector3.UP*.06)
		for i in range(p.step,p.path.size()):
			mesh.surface_add_vertex(world.ground(p.path[i])+Vector3.UP*.06)
		mesh.surface_end()
	path_lines.mesh=mesh

func ring(mesh,mat,at,y,r,tint):
	if r<=0:return
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,mat)
	mesh.surface_set_color(tint)
	for i in 21:
		var point=at+Vector2.RIGHT.rotated(i*TAU/20)*r
		mesh.surface_add_vertex(Vector3(point.x,y+.07,point.y))
	mesh.surface_end()

func jump_to(at,p=null):
	if not p:p=player
	if p.job:p.job.finish()
	p.action={}
	p.halt()
	var site=world.routes.safe(at)
	if avoidance:
		site=spacing.nearby(self,site,p)
		spacing.refresh=0.
	p.position=world.ground(site)+Vector3.UP*.06
	if p==player:free_at=p.position
	changed()

func pick_surface(pos,right):
	var origin=cam.project_ray_origin(pos)
	var dir=cam.project_ray_normal(pos)
	var space=get_world_3d().direct_space_state
	var ray=PhysicsRayQueryParameters3D.create(origin,origin+dir*350,15)
	var exclude=[player.get_rid()]
	if right and chosen:exclude.append(chosen.get_rid())
	for mesh in world.hidden:exclude.append(world.walls.find_key(mesh).get_rid())
	ray.exclude=exclude
	return space.intersect_ray(ray)

func click(request):
	if buggy.vehicle:return
	if placing:
		if request.right:
			end_place()
			return
		var at=preview_site(request.pos)
		if at==null:return
		var args=placing.spawn_args
		var unique=behaviour.sources.get(args[0],{}).get("kind")=="Unique"
		behaviour.spawn.callv(args+[at])
		if unique:end_place()
		return
	var hit=pick_surface(request.pos,request.right)
	# With the usage map up, a click on something opens its graph. People still come first.
	if usage.overlay.on and not request.right and not request.ctrl and not (hit and hit.collider in people):
		var key=usage.overlay.pointed(request.pos)
		if key:
			ui.open_usage(key)
			return
	if not hit:return
	var obj=hit.collider
	var to=Vector2(hit.position.x,hit.position.z)
	if request.ctrl:
		jump_to(to)
		return
	if not request.right and obj in people:
		chosen=obj
		if request.twice:possess(obj)
		elif obj.mind and register.of(obj):ui.desk.show_card(register.of(obj))
		elif obj.mind:ui.show_page("roles")
		else:note(obj.identity.name+" selected · T to control · right-click to send")
		changed()
		return
	var actor=chosen if request.right and chosen else player
	# An explicit mouse command takes priority over an AI reservation.
	if request.right and chosen and actor.job and actor.job.automatic:
		actor.job.finish()
		actor.direct("Stay")
	if actor.job or actor.action or actor.asleep:return
	if actor.order:orders.cancel(actor.order)
	if actor.mind and actor.mind.visit:behaviour.cancel(actor)
	if obj.has_meta("item"):
		var o=world.objects[obj.get_meta("item")]
		if buggy.KINDS.has(o.f.get("model","")) and actor==player:
			if not buggy.enter(self,o):note("Stand beside it and press F")
			return
		if o in active_objects and graph_for(actor,o):
			var way=Gear.at(self,o)
			if not way:use_object(actor,o)
			elif not actor.swim.start(actor,way):note("Someone is using that")
			return
		if o.prop and actor==player and player.here.distance_to(o.at)<1.85:
			pickup(o)
			return
	if obj.has_meta("door_frame"):
		for d in world.doors+world.openings:
			if d.frame==obj.get_meta("door_frame") and actor.here.distance_to(to)<2:
				world.toggle(d,not d.open)
				return
	if request.right and chosen:
		actor.direct("Stay")
	elif mode!=4:return
	if world.terrain.surf:
		var shore=world.terrain.surf.shore_at(to)
		if actor.swim.offshore(actor):
			actor.swim.leave(actor)
			return
		if shore:
			var nearest=null
			for lane in lanes:
				if lane.pool.get("beach")!=shore.side:continue
				if not nearest or to.distance_squared_to(lane.deck)<to.distance_squared_to(nearest.deck):nearest=lane
			if not nearest:note("No clear path to the beach")
			elif world.terrain.zone(to)==2:
				if not actor.swim.start(actor,nearest):note("Beach entry busy or unreachable")
			elif not actor.go(nearest.deck):note("No walking route")
			return
	if not actor.go(to):note("No walking route")

func reload_all():
	models.clear()
	reload_people()
	talk.reload()
	events.reload()
	pastimes.reload()
	clips.clear()
	graphs.clear()
	if travel(map_id):
		for p in people:p.refresh()
		note("Map and animation files reloaded")

func _unhandled_input(e):
	if ui and ui.staff.selected and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		ui.staff.open([])
		return
	if ui and ui.monitor.expanded and e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		ui.monitor.expand(-1)
		return
	if not player or not ui:return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F:
			ui.close()
			if buggy.vehicle:buggy.leave(self)
			elif not buggy.enter(self,buggy.nearby(self)):note("Stand beside something you can drive")
			return
		if buggy.vehicle and e.keycode in [KEY_SPACE,KEY_U,KEY_G,KEY_I,KEY_5]:return
		match e.keycode:
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
				ui.close()
				set_view(e.keycode-KEY_0)
			KEY_F2:ui.toggle("tools")
			KEY_F5:reload_all()
			KEY_TAB:
				var cast=local_cast()
				if cast.size()>1:possess(cast[(cast.find(player)+1)%cast.size()])
			KEY_T:
				if chosen:possess(chosen)
			KEY_SPACE:
				var d=world.nearest_opening(player.here)
				if d:world.toggle(d,not d.open)
			KEY_E when player.asleep:rest.shake(player)
			KEY_I,KEY_U,KEY_G,KEY_ESCAPE when player.asleep:pass
			KEY_E:
				if player.job:ui.toggle("actions")
				else:ui.toggle("near")
			KEY_I:ui.toggle("bag")
			KEY_U:player.use()
			KEY_G:drop()
			KEY_ESCAPE:
				if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
				elif placing:end_place()
				elif watching:watch(null)
				elif ui.page:ui.close()
				elif player.job:player.job.cancel()
				elif player.order:orders.cancel(player.order)
				else:
					player.halt()
					player.action={}
					chosen=null
			KEY_M:
				if mode in [2,3,5]:
					ui.close()
					Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
			KEY_P:speed=last_speed if not speed else 0.
			KEY_MINUS:speed=maxf(1.,last_speed*.5)
			KEY_EQUAL:speed=minf(8.,last_speed*2.)
			KEY_Q:yaw+=PI/4
			KEY_C:yaw-=PI/4
		return
	if placing and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT:
		if not e.pressed:end_place()
		return
	if e is InputEventMouseMotion and (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED):
		yaw-=e.relative.x*.006
		pitch=clampf(pitch-e.relative.y*.005,-1.51,.95 if mode==3 else -.06)
		ui.drag+=e.relative.length()
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom=clampf(zoom*(.89 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.12),3.,48.)
		elif e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:ui.drag=0
		elif (e.button_index==MOUSE_BUTTON_LEFT and e.pressed) or (e.button_index==MOUSE_BUTTON_RIGHT and not e.pressed and ui.drag<4 and chosen):
			queued_click={"pos":e.position,"right":e.button_index==MOUSE_BUTTON_RIGHT,"twice":e.double_click,"ctrl":e.ctrl_pressed}

func set_crowd(on):
	crowd=on
	# Cancel each group once so a second participant cannot skip its exit.
	if not on:
		for s in sessions.duplicate():
			if s.automatic and not s.leaving:s.cancel()
	for p in local_cast():
		if p==player and on:continue
		if on or p.orders=="Explore":
			var order="Explore" if on else "Stay"
			if p.job:p.orders=order
			else:p.direct(order)
	changed()

func add_crowd(count):
	if not crowd:set_crowd(true)
	var previous=chosen
	register.coming=count
	for i in count:behaviour.spawn()
	register.coming=0
	chosen=previous

func explore(p):
	p.cooldown=randf_range(1.,3.)
	if p.swim.phase:return
	if p.swim.immersed(p) or p.swim.offshore(p):
		p.swim.leave(p)
		return
	if world.terrain.zone(p.here)==1 and randf()<.35:
		p.swim.kick(p)
		p.cooldown=randf_range(2.,5.)
		return
	var chance=randf()
	var lane=behaviour.pool_choice(p,not p.before_swim.is_empty())
	if lane and p.swim.start(p,lane):
		behaviour.change_for_pool(p)
		return
	if chance<.25 and (not behaviour.exposed(p.here) or randf()<1./(1.+weather*2.)):
		var id=Graph.ACTIVITIES.keys().pick_random()
		if id=="activity_sunbathe" and (not behaviour.sunshine() or not behaviour.exposed(p.here)):id="activity_dance"
		if not behaviour.compatible.has(id):behaviour.change_back(p)
		var doc=clip(p.styles,"object",id)
		if doc:
			var keys=doc.actions.keys().filter(func(k):return doc.actions[k].from==doc.start)
			if keys and activity(p,id,keys.pick_random(),true):return
	var near=[]
	var far=[]
	var group=[]
	var busy={}
	for s in sessions:
		busy[s.obj.node]=busy.get(s.obj.node,0)+1 if s.doc.occupancy=="single" else INF
	var can_pair=people.any(func(a):return a!=p and a!=player and a.floor_id==map_id and a.orders=="Explore" and available_for_activity(a))
	for o in active_objects:
		if orders.mode(o)!="self" or orders.tickets.has(o.f.id):continue
		var data=graph_for(p,o)
		if not data or data.get("story",false) or busy.get(o.node,0)>=data.slots.size():continue
		# The graph already resolves style and variant. Cache only static
		# entry rules. Occupancy and partner availability remain live.
		var state=o.f.state
		if not data.start_states.has(state):
			data.start_states[state]=data.actions.keys().any(func(id):
				var a=Graph.beat(data,"actions",id,o.f.variant)
				return a.from==data.start and state not in a.get("excluded_states",[]) and a.get("state",state)==state)
		if not data.start_states[state]:continue
		if data.roles.size()-data.get("optional_roles",[]).size()>1:
			if not can_pair:continue
			group.append(o)
		if p.here.distance_to(o.at)<9:near.append(o)
		else:far.append(o)
	var roll=randf()
	var choices=near if near and (not far or roll<.36) else far
	if group and roll<.22:choices=group
	if choices and roll<.94:
		var best={}
		var score=-INF
		for i in 12:
			var candidate=choices.pick_random()
			var value=randf()*12.+behaviour.appeal(candidate)
			if p.before_swim and behaviour.compatible.has(candidate.f.model):value+=6.
			if value>score:
				score=value
				best=candidate
		if not behaviour.compatible.has(best.f.model):behaviour.change_back(p)
		if behaviour.data.get("services",{}).has(best.f.model):
			if orders.rules.has(best.f.model):
				if orders.request(p,best):return
			elif orders.approach(p,best):return
		elif interact(p,best,"",true):return
	behaviour.change_back(p)
	for i in 4:
		var at=p.here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(2,7)
		if weather and behaviour.exposed(at) and randf()<weather*.18:continue
		if p.go(at):break
