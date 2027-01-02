extends CharacterBody3D
const Attach=preload("res://attachments.gd")
const Props=preload("res://prop_library.gd")
const Plan=preload("res://plan.gd")
const Handling=preload("res://runtime/handling.gd")
var fetching={}
# Reuse the studio's body loader and pose/attachment code without its preview UI.
class Body extends "res://stage.gd":
	# Cache the unmodified glTF scenes for this sandbox. Skin bind poses
	# are scaled by Appearance.apply, so even the first copy needs its own.
	var models:Dictionary
	func _read_model(path:String)->Node3D:
		var scene:Node3D
		if models.has(path):
			scene=models[path].instantiate()
		else:
			scene=super._read_model(path)
			if not scene:return null
			var packed:=PackedScene.new()
			if packed.pack(scene)==OK:models[path]=packed
		for mesh in scene.find_children("*","MeshInstance3D",true,false):
			if mesh.skin:mesh.skin=mesh.skin.duplicate()
		return scene

	func _ready():
		viewport.free()
		camera.free()
		add_child(overlay)
		hide()

const Space=preload("res://runtime/personal_space.gd")
const Lips=preload("res://runtime/romance/touch.gd")
var space=Space.State.new()
var swim=preload("res://runtime/swimming.gd").new()
var body=Body.new()
var outfit={}
var preview={}
var before_swim={}
var layers=[]
var bare_meshes={}
var game
var identity
var floor_id
var squeezing:=false
var order={}
var mind={}
var role=""
var styles=[]
var job
# Something a game has put in charge of them. It needs drive(pawn,seconds), which is true for as
# long as it is moving and posing them itself.
var driver=null
var cooldown=0.
var orders="Stay"
var target
var patrol=[]
var stop=0
var wait=0.
var stuck=0.
var progress_step=-1
var best_distance=INF
var safe_point=null
var passing_leaf=null
var leaf_time=0.
var safe_floor=""
var path=PackedVector2Array()
var step=0
var bag=[]
var held={}
var hand=MeshInstance3D.new()
var action={}
# Set while asleep in a chair, on the floor or, for the player, in bed.
var asleep={}
# The conversation they are in, and whatever their hands are doing about it.
var chat=null
# How far their head is turned to look at somebody, in radians.
var look:=0.
# Walking pace beside other people. 1 is their own.
var stride:=1.
var gesture={}:
	set(value):
		gesture=value
		gesture_clock=0.
var gesture_clock=0.
var clock=0.
var work_clip={}
var work_still={}
var work_gear="":
	set(value):
		if work_gear==value:return
		work_gear=value
		work_clip=game.clip(styles,"prop","carry_"+value) if value else {}
		work_still=game.clip(styles,"prop","hold_"+value) if value else {}
var gait=""
var motions={}
var pending_pose
var settled_at:=Vector3.INF
var settled_revision:=-1
var label=Label3D.new()
var here:Vector2:
	get:return Vector2(position.x,position.z)

func setup(owner_game,person):
	game=owner_game
	identity=person
	styles=[person.style]
	add_child(body)
	add_child(body.origin)
	body.camera=game.cam
	body.models=game.models
	var err=body.load_body(game.base+"/characters/"+person.model+".json",person.get("appearance",body.Appearance.preset(person.model)))
	if err:
		push_error(err)
		return false
	body.body_mesh.visibility_changed.connect(func():
		for layer in layers:
			if layer is BoneAttachment3D:layer.visible=body.body_mesh.visible)
	body.origin.add_child(hand)
	body.binding=body.Motion.Binding.new(body.rig)
	label.text=identity.name
	label.position.y=2
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=.0028
	label.font_size=42
	add_child(label)
	collision_layer=2
	collision_mask=5
	floor_snap_length=.22
	var col=CollisionShape3D.new()
	col.shape=CapsuleShape3D.new()
	col.shape.radius=.19
	col.shape.height=1.76*body.spec.scale
	col.position.y=col.shape.height*.5+.005
	add_child(col)
	refresh()
	animate(0.,0.)
	return true

func refresh():
	for key in ["idle","walk","run","wade","stomp","swim","splash","tread"]:motions[key]=game.clip(styles,"basic",key)

func stock():
	var items={}
	for p in bag:items[p.asset]=items.get(p.asset,0)+1
	return items

func receive(id,variant:="",state:=""):
	if not Props.assets.has(id):return
	var kit=Props.assets[id]
	if not variant:variant=kit.variants.keys()[0]
	if not state:state=kit.variants[variant].keys()[0]
	var item=Attach.create([kit.title,id,variant,state])
	bag.append(item)
	equip(item)

func equip(p):
	held=p
	hand.mesh=null
	load_up()
	if not p:return
	var kit=Props.assets[p.asset]
	if p.state=="Discarded" and not kit.get("interactive",false):
		var Cloth=load("res://cloth.gd")
		var part=Cloth.part_of(kit,p.variant)
		if part and part[12].get("cut",false):
			hand.mesh=Cloth.bundle(part,Props.picture(kit,p.variant,p.state))
			return
	hand.mesh=Props.mesh(p)

# Plates and glasses are held level in front, one in each hand if there are two.
const CARRY={"plated_meal":"plated_meal","dining_plate":"plated_meal","beer_pint":"beer_pint","drink_can":"drink_can","gift_bag":"gift_bag",
	"island_spirits":"shop_bottle","island_beer":"shop_bottle","wine_bottle":"shop_bottle","champagne_bottle":"shop_bottle","sun_lotion":"shop_small","palm_souvenir":"shop_small","snack":"shop_small",
	"island_postcard":"shop_card","beach_shades":"shop_shades","beach_ball":"shop_ball","groceries":"groceries",
	"fish_parcel":"shop_small","lobster":"shop_small","vegetable":"shop_small","cheese":"shop_small","pottery":"shop_small","posy":"shop_small","apple":"shop_small","punnet":"shop_small","jam_jar":"shop_small","pork_pie":"shop_small","orange":"shop_small","banana":"shop_small","grapes":"shop_small","baguette":"shop_bottle","walking_lantern":"shop_bottle",
	"lace_parasol":"lace_parasol","umbrella":"lace_parasol","champagne_flute":"champagne_flute","teacup":"teacup","silver_tray":"silver_tray","party_cake":"party_cake","croquet_mallet":"croquet_mallet"}
# Clothes lie across both arms once somebody has folded them.
static func carry_kind(item)->String:
	if item.get("state","")=="Folded" and item.get("asset","") in ["garment","drying_swimwear"]:return "shop_fold"
	return CARRY.get(item.get("asset",""),"")

var carrying={}
func load_up():
	carrying={}
	var kind=carry_kind(held)
	if not kind:return
	var others=bag.filter(func(p):return p.asset==held.asset and not is_same(p,held))
	for key in ["walk","idle"]:
		var clip=game.clip(styles,"prop",("carry_" if key=="walk" else "hold_")+kind)
		if not clip:
			carrying={}
			return
		clip=clip.duplicate()
		clip.props=clip.props.duplicate(true)
		if others.is_empty():clip.props.resize(1)
		for i in clip.props.size():
			var what=held if i==0 else others[0]
			clip.props[i].asset=what.asset
			clip.props[i].variant=what.variant
			clip.props[i].state=what.state
		carrying[key]=clip

func remove_held():
	for i in bag.size():
		if is_same(bag[i],held):
			bag.remove_at(i)
			equip({})
			return true
	return false

func take(id):
	for p in bag:
		if p.asset==id:
			bag.erase(p)
			if is_same(held,p):equip({})
			else:load_up()
			return true
	return false

# A kit may list several clips for each variant as uses: [[clip, label], ...].
func uses():
	return Props.assets.get(held.get("asset",""),{}).get("uses",{}).get(held.get("variant",""),[])

func use(id:=""):
	if order or job or action or swim.immersed(self) or game.world.terrain.zone(here)>0 or not held:return
	# The shortcut keeps an item's own clip, or starts the first listed use.
	var listed=uses()
	if not id and listed:id=held.asset if listed.any(func(u):return u[0]==held.asset) else listed[0][0]
	var clip=game.clip(styles,"prop",id if id else held.asset)
	if not clip and not id:clip=game.shop.sip(self,held)
	if not clip:
		game.note("No action for this prop yet")
		return
	if id:
		# Keep the design in hand. Rolled and folded hotel towels open as a bath towel.
		clip=clip.duplicate(true)
		Handling.fit(clip,held)
		var kit=Props.assets[held.asset]
		for p in clip.get("props",[]):
			if p.asset!=held.asset:continue
			if not p.has("cloth") or load("res://cloth.gd").part_of(kit,held.variant):p.variant=held.variant
	for p in clip.get("props",[]):
		if not id and p.asset==held.asset and p.variant!=held.variant:
			game.note("Needs "+p.variant+" "+p.asset.capitalize())
			return
		if not stock().has(p.asset):
			game.note("Needs "+p.asset.capitalize())
			return
	halt()
	action=clip
	clock=0.

# Eyes shut for sleep, sunbathing, a massage and a proper kiss. Everybody blinks by themselves.
const DROWSY=["lying","resting","face_down","reclining","dozing","lying_back","lying_back_other"]
var lids=0.
func blink(dt):
	var want=0.
	if asleep:want=1.
	elif job and job.phase!="approach":
		if job.key in DROWSY or job.phase=="nodes" and job.doc.asset in ["massage_couch","beauty_couch"] and job.key!=job.doc.start:want=1.
		elif job.beat.has("kiss") and job.beat.get("meet","")=="lips" and Lips.amount(job.beat.kiss,job.frame)>.35:want=1.
	if want==lids:return
	lids=move_toward(lids,want,dt*(5. if want>lids else 3.))
	body.body_mesh.set_instance_shader_parameter("shut",lids)

# Delay only ordinary locomotion until the final camera transform is known.
# Interaction poses must stay live for contacts and personal space.
func present(planes:Array[Plane]=[]):
	if not pending_pose:return
	var center:=global_position+Vector3.UP
	for plane in planes:
		if plane.distance_to(center)>3.:return
	body.pose(pending_pose,clock)
	pending_pose=null
	if held:hand.transform=Attach.base(body.rig,held,"hand_R",body.spec.scale)

func animate(dt,speed):
	if fetching and not moving() and not action and not job:Handling.reach(self)
	pending_pose=null
	var water=swim.gait(self,dt,speed)
	if water:
		action={}
		# Match both body sizes to the surface while keeping the collider upright.
		var terrain=game.world.terrain
		var surface=terrain.water_level(here)
		if not terrain.pool_at(here).is_empty():surface=terrain.pool_at(here).rim-.1
		body.origin.position.y=surface-position.y-1.22*body.spec.scale
	else:body.origin.position.y=0.
	if action:
		clock+=dt*action.fps
		if clock<action.frames:
			hand.hide()
			body.pose(action,clock)
			return
		if (action.get("drinks",false) or held.get("asset") in ["beer_pint","beer_bottle"]) and action.get("props",[]) and action.props[0].asset==held.get("asset"):
			if mind and action.get("drinks",false):
				mind.drink=held.asset
				mind.sip={"asset":held.asset,"variant":held.variant}
			remove_held()
			if mind:game.behaviour.drank(self)
		var done=action
		action={}
		Handling.settle(self,done)
		game.changed()
		gait=""
	var key="run" if speed>2.3 else ("walk" if speed>.09 else "idle")
	if water:key=water
	elif swim.wading:key="stomp" if swim.stomp>0 else ("wade" if speed>.09 else "idle")
	if key!=gait:
		gait=key
		clock=0.
	if gesture and gait=="idle" and not water and not carrying:
		gesture_clock+=dt*24.
		if gesture_clock<gesture.frames or gesture.get("loop",false):
			body.pose(gesture,fmod(gesture_clock,gesture.frames))
			hand.visible=not work_gear and not held.is_empty() and not gesture.has("props")
			if held:hand.transform=Attach.base(body.rig,held,"hand_R",body.spec.scale)
			return
		gesture={}
	var c=motions[gait]
	if work_clip and gait in ["walk","idle"]:
		c=work_clip
		if gait=="idle" and c:
			if work_still:
				clock=fmod(clock+dt*work_still.fps,work_still.frames)
				body.pose(work_still,clock)
			else:body.pose(c,0.)
			hand.hide()
			return
	elif carrying.has(gait):c=carrying[gait]
	if not c:return
	var rate=1. if water or key in ["idle","wade","stomp"] else clampf(speed/((3.8 if key=="run" else 1.55)*body.spec.scale),.45,1.6)
	clock=fmod(clock+dt*c.fps*rate,c.frames)
	var defer_pose=dt>0 and self!=game.player and not c.has("props") and body.items.is_empty()
	if defer_pose:pending_pose=c
	else:body.pose(c,clock)
	if key=="stomp":swim.droplets(self,clock)
	elif swim.spray or key=="splash":swim.droplets(self,clock if key=="splash" else -1.)
	hand.visible=not water and not work_gear and not held.is_empty() and not carrying.has(gait)
	if held and not defer_pose:hand.transform=Attach.base(body.rig,held,"hand_R",body.spec.scale)

func reset_space():
	if space.recoil>0:
		body.origin.position.x=0
		body.origin.position.z=0
		body.origin.rotation.z=0
	space=Space.State.new()

func halt():
	fetching={}
	if passing_leaf!=null:release_leaf()
	settled_at=Vector3.INF
	if space.recoil>0:reset_space()
	else:space.reset()
	swim.clear()
	path.clear()
	step=0
	progress_step=-1
	best_distance=INF
	stuck=0.
	velocity=Vector3.ZERO

func moving():
	return step<path.size()

func staff_avoidance():
	if not mind or orders!="Explore" or self==game.player or mind.zone.staff:return 0.
	return mind.rules*.01

func go(p,radius:=1.25,exact:=false):
	halt()
	path=game.world.routes.route(here,p,radius,staff_avoidance())
	if game.avoidance and path and not exact and not game.spacing.vacant(game,path[-1],[self]):
		var alternative=game.spacing.nearby(game,path[-1],self)
		if alternative==path[-1]:path.clear()
		else:path=game.world.routes.route(here,alternative,.18,staff_avoidance())
	return moving()

func approach(spot,center):
	halt()
	path=game.world.routes.approach(here,spot,center,staff_avoidance())
	return moving()

# Edge past whatever is in the way. The route has already kept clear of walls.
func edge_through(dt):
	if not moving() or swim.phase or action:
		squeezing=false
		return false
	while moving() and here.distance_to(path[step])<.06:step+=1
	if not moving():
		squeezing=false
		return true
	var routes=game.world.routes
	if not game.spacing.walkable(routes,path[step]):squeezing=true
	elif squeezing and game.spacing.walkable(routes,here):squeezing=false
	if not squeezing:return false
	var q=here.move_toward(path[step],.85*dt)
	var way=q-here
	if way:rotation.y=lerp_angle(rotation.y,atan2(way.x,way.y),minf(1.,dt*9))
	position=game.world.ground(q)+Vector3.UP*.01
	velocity=Vector3.ZERO
	settled_at=Vector3.INF
	stuck=0.
	progress_step=step
	best_distance=q.distance_to(path[step])
	animate(dt,.85)
	return true

func direct(mode,who=null):
	if mode!="Explore":work_gear=""
	halt()
	orders=mode
	target=who
	wait=0.
	stop=0

func think(dt):
	wait-=dt
	if wait>0:return
	if orders=="Follow" and is_instance_valid(target) and target!=self:
		wait=.7
		if here.distance_to(target.here)>1.55:go(target.here)
		else:halt()
	elif not moving():
		wait=randf_range(.6,2.4)
		if orders=="Wander":
			for i in 4:
				if go(here+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(2,9)):break
		if orders=="Patrol" and patrol.size()>1:
			go(patrol[stop%patrol.size()])
			stop+=1

func advance(dt,input,run,look):
	if passing_leaf!=null:
		leaf_time-=dt
		if leaf_time<=0 or self==game.player or not moving():release_leaf()
	if job and job.phase!="approach":return
	if driver!=null and driver.drive(self,dt):return
	if swim.gear and swim.carried(self,dt):return
	if swim.dip and swim.phase=="play" and swim.dip.drive(dt):return
	if game.romance.hands.led(self):
		if not moving():
			game.romance.hands.walk(self,dt)
			return
		game.romance.hands.part(self)
	if not input and game.traffic.dodge(self,dt):return
	if not input and edge_through(dt):return
	if swim.phase and not input:
		input=swim.steer(self,dt)
		run=false
	elif input and not job:
		if path or swim.phase:halt()
		action={}
	elif not action and not job and self!=game.player and not swim.wet:
		think(dt)
	var v=input*(3.8 if run else 1.55)
	var pace=1.
	if moving():
		if game.avoidance and space.detour>0:game.spacing.rejoin(self)
		while moving() and here.distance_to(path[step])<.09:step+=1
		if moving():
			var dist=path[step]-here
			# Somebody walking with them may have dropped behind.
			pace=game.romance.hands.pace(self) if game.romance.hands.links else 1.
			v=dist.limit_length(1.55*stride*pace*dt)/dt if pace>0. else Vector2.ZERO
			game.world.open_route(here,path,step)
	if game.avoidance and not action:
		v=game.spacing.steer(self,v,dt)
	if look!=null and not job and not action and not swim.phase:rotation.y=look
	elif pace==0.:
		var other=game.romance.hands.company(self)
		if other:rotation.y=lerp_angle(rotation.y,atan2(other.here.x-here.x,other.here.y-here.y),minf(1.,dt*5))
	elif v:rotation.y=lerp_angle(rotation.y,atan2(v.x,v.y),minf(1.,dt*14))
	var pool=game.world.terrain.pool_at(here)
	var vy=velocity.y-18*dt
	if pool and pool.filled:
		var climbing=v and Plan.inner_distance(Plan.points(pool),here)<.48 and not game.world.terrain.pool_at(here+v.normalized()*.6)
		if climbing and game.avoidance and not game.spacing.vacant(game,here+v.normalized()*.65,[self],.36):
			# Remain buoyant while waiting for a safe landing.
			climbing=false
			v=Vector2.ZERO
			if swim.phase=="back":swim.reroute(self,true)
		if climbing:
			position.y=pool.rim+.17
			vy=1.
		elif position.y<pool.rim-.1:
			v=v*.52+Vector2(pool.flow[0],pool.flow[1])
			if pool.basin_depth>1.38 and position.y<pool.rim-1.15:
				vy=clampf((pool.rim-1.32-position.y)*6,-1.8,3)
	elif not pool:
		var terrain=game.world.terrain
		var zone=terrain.zone(here)
		if zone==1:
			v=v.limit_length(.94)
		elif zone==2:
			v=v.limit_length(1.04)
			if terrain.surf:v+=terrain.surf.drift(here)
			var level=terrain.water_level(here)
			vy=clampf((level-minf(terrain.depth(here),1.22)-position.y)*7,-2.,3.)
	var last=here
	# Stationary NPCs on a flat, static floor have already resolved gravity.
	# Steering still runs. Wake on any motion, relocation or moving door.
	var resting=not v and not velocity and self!=game.player and not pool and not swim.wet and not swim.wading
	if not resting or position!=settled_at or settled_revision!=game.world.door_revision:
		var before=position
		velocity=Vector3(v.x,vy,v.y)
		move_and_slide()
		settled_at=Vector3.INF
		if resting and position==before and not velocity and is_on_floor() and get_floor_normal().y==1.:
			settled_at=position
			settled_revision=game.world.door_revision
	if position.y< -5 and velocity.y< -26:position=game.spawn_point
	var speed=last.distance_to(here)/dt
	if pace==0.:stuck=0.
	elif moving() and self!=game.player and not swim.phase:
		track_progress(dt)
	elif moving() or swim.phase in ["out","back"]:
		stuck=stuck+dt if speed<.1 and space.blocked==0 and not swim.waiting else 0.
		if stuck>1.5:
			halt()
			game.note(identity.name+" · route obstructed")
	else:stuck=0.
	animate(dt,speed)
	if game.avoidance and space.cooldown>0:game.spacing.react(self,dt)

# Distances along a route count. Local recoil and side steps don't buy time.
func track_progress(dt):
	var dist=here.distance_to(path[step])
	if step>progress_step or dist<best_distance-.07:
		progress_step=step
		best_distance=dist
		stuck=0.
		if game.spacing.walkable(game.world.routes,here) and game.available_ground(here) and game.behaviour.facilities.clearance(here)<2:
			safe_point=here
			safe_floor=floor_id
		return
	var old=stuck
	stuck+=dt
	if stuck>2. and not passing_leaf:pass_open_leaf()
	if old<5. and stuck>=5. or old<8. and stuck>=8.:
		if game.avoidance:
			space.burst=.52
			game.spacing.shove(self,here.direction_to(path[step]))
		if stuck>=8.:
			var alternative=game.world.routes.route(here,path[-1],.25,staff_avoidance())
			if alternative:
				game.behaviour.facilities.reroutes+=1
				path=alternative
				step=0
				progress_step=0
				while step+1<path.size() and here.distance_to(path[step])<.09:step+=1
				progress_step=step
				best_distance=here.distance_to(path[step])
	if stuck>=14.:recover_route()

func safe_landing(q):
	if not game.spacing.walkable(game.world.routes,q) or not game.available_ground(q):return false
	if game.behaviour.facilities.clearance(q)>=2 or not game.spacing.vacant(game,q,[self]):return false
	var tr=global_transform
	tr.origin=game.world.ground(q)+Vector3.UP*.06
	return not test_move(tr,Vector3.ZERO,null,.001,true)

func recover_route():
	if self==game.player:return
	var traffic=game.behaviour.facilities
	var routes=game.world.routes
	var landing=null
	# Jump over a short obstruction only along the connected walking grid.
	for ring in [.8,1.4,2.2,3.]:
		for i in 12:
			var q=here+Vector2.RIGHT.rotated(i*TAU/12)*ring
			if not safe_landing(q):continue
			var detour=routes.route(here,q,.2)
			if detour and detour.size()<32:
				landing=q
				break
		if landing!=null:break
	if landing==null and safe_floor==floor_id and safe_point!=null and safe_landing(safe_point):
		landing=safe_point
	if order:game.orders.cancel(order)
	if job:job.finish()
	if mind:
		if mind.visit.has("id"):mind.avoid[mind.visit.id]=game.behaviour.elapsed+15.
		game.behaviour.cancel(self)
		mind.why="Blocked route · replanning"
	halt()
	if landing!=null:
		position=game.world.ground(landing)+Vector3.UP*.06
		traffic.recoveries+=1
	traffic.failures+=1
	cooldown=.5
	game.note(identity.name+" · blocked route, replanning")

# A swung panel can trap a walker against a jamb even on a valid route.
# Briefly let this NPC squeeze past that single leaf. Walls stay solid.
func pass_open_leaf():
	for i in get_slide_collision_count():
		var body=get_slide_collision(i).get_collider()
		if not body or not body.has_meta("door_frame"):continue
		for d in game.world.door_cells.get(game.world.door_cell(here),[]):
			if d.frame!=body.get_meta("door_frame"):continue
			if d.get("locked",false):return
			if not d.open:
				game.world.toggle(d,true)
				d.auto_close=1.2
				return
			if d.amount<.95:return
			passing_leaf=body
			add_collision_exception_with(body)
			leaf_time=1.1
			return

func release_leaf():
	if is_instance_valid(passing_leaf):remove_collision_exception_with(passing_leaf)
	passing_leaf=null
