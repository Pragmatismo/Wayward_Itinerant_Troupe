extends RefCounted
## All participants share one viewport, one object origin and one frame clock.
const Stage=preload("res://stage.gd")
const Graph=preload("res://interactions.gd")
const Props=preload("res://prop_library.gd")
const Motion=preload("res://motion.gd")
var ui
var partners := {}
var models := {}
var fixture := Node3D.new()
var spray:MultiMeshInstance3D
var markers := Node3D.new()
var spawned := Node3D.new()
var parts := {}
var pivots := {}
var current := []
var clips := {}
var anchors := {}
var role := ""
var doc := {}
var variant := ""
var slot := ""

func setup(studio):
	ui=studio
	for node in [fixture,markers,spawned]:
		ui.stage.viewport.add_child(node)

func clear(node):
	for child in node.get_children():
		child.free()

func reset():
	for partner in partners.values():
		partner.origin.free()
		partner.free()
	partners.clear()
	for node in [fixture,markers,spawned]:
		clear(node)
	current=[]
	parts.clear()
	pivots.clear()
	ui.stage.origin.transform=Transform3D.IDENTITY

func model(state:String):
	var id := [doc.asset,variant,state]
	if current==id:
		return
	current=id
	clear(fixture)
	parts={"object":fixture}
	pivots={"object":Vector3.ZERO}
	var kit:Dictionary=Graph.objects[doc.asset]
	if kit.has("model"):
		var imported=ui.stage._read_model(kit.model)
		if imported:
			fixture.add_child(imported)
		return
	var recipe:Array=kit.variants[variant][state]
	var fixed := recipe.duplicate()
	for key in kit.get("moving_parts",{}):
		var desc:Dictionary=kit.moving_parts[key]
		var group := []
		for i in desc.indices:
			group.append(recipe[int(i)])
			fixed[int(i)]=null
		parts[key]=draw_group(kit,state,group)
		pivots[key]=vec(desc.pivot)
	draw_group(kit,state,fixed.filter(func(item):return item!=null))

func draw_group(kit,state,group):
	var item:=MeshInstance3D.new()
	if not group.is_empty():
		item.mesh=Props.build(kit,variant,state,group)
	fixture.add_child(item)
	return item

static func vec(x):
	return Vector3(x[0],x[1],x[2])

static func transform(row):
	return Transform3D(Basis(Vector3.UP,deg_to_rad(row[3])),vec(row))

func spawn(id,position):
	var kit=Props.assets[id]
	var v=kit.variants.keys()[0]
	var item:=MeshInstance3D.new()
	item.name=id
	item.set_meta("id",id)
	item.mesh=Props.mesh({"asset":id,"variant":v,"state":kit.variants[v].keys()[0]})
	item.position=vec(position)
	spawned.add_child(item,true)

func mark(t:Transform3D,color:Color):
	var marker:=MeshInstance3D.new()
	var shape:=CylinderMesh.new()
	shape.top_radius=.15
	shape.bottom_radius=.15
	shape.height=.01
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	shape.material=mat
	marker.mesh=shape
	markers.add_child(marker)
	marker.transform=t
	var pointer:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=Vector3(.035,.012,.17)
	box.material=mat
	pointer.mesh=box
	marker.add_child(pointer)
	pointer.position.z=.17

func prepare(kind,key):
	clips.clear()
	anchors.clear()
	clear(markers)
	var adjustment=transform(doc.variants.get(variant,{}).get("offset",[0,0,0,0]))
	for name in doc.roles:
		if not models.has(name):
			models[name]=doc.roles.find(name)%2
		if name!=role:
			if not partners.has(name):
				var extra:=Stage.new()
				ui.add_child(extra)
				extra.hide()
				extra.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
				extra.origin.reparent(ui.stage.viewport,false)
				extra.camera=ui.stage.camera
				partners[name]=extra
			var partner=partners[name]
			var design=ui.design_at(models[name])
			var id=design.model if design else ["mara","leo"][models[name]]
			if partner.get_meta("choice",-1)!=models[name]:
				partner.load_body(ui.library.path_join("characters/"+id+".json"),design)
				partner.set_meta("choice",models[name])
			clips[name]=Graph.clip(doc,kind,key,name,variant)
		anchors[name]=adjustment*transform(Graph.slots_for(doc,variant)[slot][name])
		mark(anchors[name],Color("52ddbc") if name==role else Color("ffb958"))

# Translation keys on the object stage are metres, regardless of body height.
func place(actor,who,motion,frame):
	var pos:=Motion.sample(motion,"root",frame)
	var move:=Vector3(pos[3],pos[4],pos[5])
	var delta:Vector3=move*(1.0-actor.spec.scale)
	# Keep the hips on the support when lowering onto a seat.
	delta.y+=.936*(1.0-actor.spec.scale)*maxf(clampf(-move.y/.24,0,1),clampf((Motion.sample(motion,"hips",frame)[0]-25)/55,0,1))
	actor.origin.transform=anchors[who].translated_local(delta)
	return delta

static func part_sample(rows:Array,t:float) -> Array:
	if rows.is_empty():
		return [0,0,0,0,0,0]
	var before=rows[0]
	for after in rows:
		if t<after[0]:
			if after==before:
				break
			var weight:float=(t-before[0])/(after[0]-before[0])
			var v: Array=[]
			for i in range(1,7):
				v.append(lerpf(before[i],after[i],weight))
			return v
		before=after
	return before.slice(1)

# A small, seekable shower spray. All drops share one draw call and
# the same animation clock as the actor, including pause and cancel.
func shower(b,t):
	var flow=b.get("spray",[])
	var on=flow and t>=flow[0] and t<=flow[1]
	if is_instance_valid(spray):spray.visible=on
	if not on:return
	if not is_instance_valid(spray):
		spray=MultiMeshInstance3D.new()
		var drop=BoxMesh.new()
		drop.size=Vector3(.003,.065,.003)
		var water=StandardMaterial3D.new()
		water.albedo_color=Color("a4deec")
		drop.material=water
		spray.multimesh=MultiMesh.new()
		spray.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		spray.multimesh.mesh=drop
		spray.multimesh.instance_count=48
		spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fixture.add_child(spray)
	spray.position=Vector3(flow[2],flow[3],flow[4])
	for i in 48:
		var fall=fposmod((t-flow[0])/12.+i*.618,1.)
		var r=(.046+.14*fall)*sqrt((i+1.)/48.)
		var at=Vector3(r*cos(i*2.4),-.039-1.66*fall,r*sin(i*2.4))
		spray.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,at))

func sample(b,t,state):
	model(state)
	shower(b,t)
	var shift=place(ui.stage,role,ui.clip,t)
	ui.stage.pose(ui.clip,t,shift)
	for name in partners:
		var actor=partners[name]
		var other_shift=place(actor,name,clips[name],t)
		actor.detail_mode=ui.stage.detail_mode
		actor.pose(clips[name],t,other_shift)
		if actor.detail_mode!="auto" and actor.active_detail!=actor.detail_mode:
			actor.set_detail(actor.detail_mode)
	for who in b.get("contacts",{}):
		contact(ui.stage if who==role else partners[who],b.contacts[who],t)
	for id in parts:
		var v:=part_sample(b.get("parts",{}).get(id,[]),t)
		var rot:=Basis.from_euler(Vector3(v[3],v[4],v[5])*PI/180)
		var p:Vector3=pivots[id]
		parts[id].transform=Transform3D(rot,p-rot*p+vec(v))

func contact(actor,tracks,t):
	for side in tracks:
		var keys=tracks[side]
		var lo=keys[0]
		var hi=keys[-1]
		for row in keys:
			if row[0]<=t:
				lo=row
			else:
				hi=row
				break
		var w=clampf((t-lo[0])/maxf(1,hi[0]-lo[0]),0,1)
		var amount=lerpf(lo[4],hi[4],w)
		if amount<=0:
			continue
		var point=vec(lo.slice(1)).lerp(vec(hi.slice(1)),w)
		var local=actor.rig.to_local(point)
		var shoulder=Stage.Attach.joint(actor.rig,"upper_arm_"+side).origin
		var direction=(local-shoulder).normalized()
		var rotation=Basis(Quaternion(Vector3.DOWN,direction))
		var goal=Transform3D(rotation,local-direction*.097*actor.spec.scale)
		Stage.Attach.reach(actor.rig,side,goal,amount)
