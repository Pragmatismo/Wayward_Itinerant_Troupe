extends RefCounted
## All participants share one viewport, one object origin and one frame clock.
const Stage=preload("res://stage.gd")
const Graph=preload("res://interactions.gd")
const Props=preload("res://prop_library.gd")
const Motion=preload("res://motion.gd")
const Bedding=preload("res://bedding.gd")
const Mud=preload("res://mud.gd")
var ui
var partners := {}
var models := {}
var fixture := Node3D.new()
var spray:MultiMeshInstance3D
var markers := Node3D.new()
var spawned := Node3D.new()
var parts := {}
var pivots := {}
var screen:StandardMaterial3D
var first_uv:Vector3
var duvet:ShaderMaterial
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
	if ui.stage.body_mesh:Mud.coat(ui.stage.body_mesh,[],0,"")

func model(state:String):
	var id := [doc.asset,variant,state]
	if current==id:
		return
	current=id
	screen=null
	duvet=null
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
	var fixed_item=draw_group(kit,state,fixed.filter(func(item):return item!=null))
	var fixed_mesh=fixed_item.mesh
	duvet=Bedding.find(fixed_mesh)
	# A raised duvet reaches outside the bounds of the made bed.
	if duvet:fixed_item.extra_cull_margin=.8
	if fixed_mesh:
		for i in fixed_mesh.get_surface_count():
			var mat=fixed_mesh.surface_get_material(i)
			if mat is StandardMaterial3D and mat.has_meta("cell"):
				screen=mat
				first_uv=mat.uv1_offset

# Screen cells are local to this fixture. Seeking or looping a pose also
# seeks the display, without a video player or a separate render viewport.
func display(b,t):
	if not screen:return
	var index=0
	var keys=b.get("screen",[])
	for i in keys.size():
		var a=keys[i]
		if t<a[0]:break
		index=int(a[1])
		if i+1<keys.size() and t<keys[i+1][0]:
			var end=keys[i+1]
			index=floori(lerpf(a[1],end[1],(t-a[0])/(end[0]-a[0])))
	var cell=screen.get_meta("cell")
	var columns=maxi(1,roundi(1./cell.x))
	screen.uv1_offset=first_uv+Vector3(index%columns,floorf(float(index)/columns),0)*cell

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

# Fold the duvet and rest it on the pose just applied. Call after placing
# the actor so both sizes of body are covered.
func cover(actor,b,t):
	if duvet:Bedding.cover(duvet,b.get("bedding",[]),t,actor.rig,fixture.global_transform.affine_inverse()*actor.rig.global_transform,actor.spec.scale)

# The mud somebody is wearing. The colour comes from the mud in the bath.
func smear(actor,who,b,t):
	var rows=b.get("mud",{}).get(who,[])
	if rows or actor.body_mesh.has_meta("mud"):Mud.coat(actor.body_mesh,rows,t,Mud.colour(Graph.objects[doc.asset],variant))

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
	display(b,t)
	shower(b,t)
	var shift=place(ui.stage,role,ui.clip,t)
	ui.stage.pose(ui.clip,t,shift)
	if b.has("desk_prop") or is_instance_valid(desk_item):desk_pose(ui.stage,b,t)
	for name in partners:
		var actor=partners[name]
		var other_shift=place(actor,name,clips[name],t)
		actor.detail_mode=ui.stage.detail_mode
		actor.pose(clips[name],t,other_shift)
		if actor.detail_mode!="auto" and actor.active_detail!=actor.detail_mode:
			actor.set_detail(actor.detail_mode)
	for who in b.get("contacts",{}):
		contact(ui.stage if who==role else partners[who],b.contacts[who],t)
	cover(ui.stage,b,t)
	smear(ui.stage,role,b,t)
	for name in partners:smear(partners[name],name,b,t)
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

# The grips and animated paper share a coordinate system relative to the
# sitter's hips. This works on other chair heights and on the floor too.
var desk_item
var moving_part
var cable=[]

func piece(parent,at,size,colour):
	var n=MeshInstance3D.new()
	n.mesh=BoxMesh.new()
	n.mesh.size=size
	n.material_override=StandardMaterial3D.new()
	n.material_override.albedo_color=Color(colour)
	n.position=at
	parent.add_child(n)
	return n

func make_item(id):
	desk_item=Node3D.new()
	desk_item.name=id
	spawned.add_child(desk_item)
	cable.clear()
	match id:
		"magazine":
			for i in [-1,1]:
				var page=piece(desk_item,Vector3(i*.084,0,0),Vector3(.167,.23,.009),"f7eedc")
				piece(page,Vector3(0,.04,-.006),Vector3(.14,.092,.003),"328b92" if i<0 else "eb994d")
				for j in 5:piece(page,Vector3(0,-.026-j*.014,-.006),Vector3(.133,.005,.002),"43515c")
				piece(page,Vector3(0,0,.006),Vector3(.16,.22,.003),"216082" if i<0 else "ce4f4a")
				piece(page,Vector3(0,.075,.009),Vector3(.13,.018,.002),"fff2a8")
			moving_part=Node3D.new()
			desk_item.add_child(moving_part)
			piece(moving_part,Vector3(-.08,0,-.01),Vector3(.16,.224,.002),"fff8e0")
		"solitaire":
			for i in 6:
				var card=piece(desk_item,Vector3(.077-i*.032,.021-absf(i-2.5)*.009,-i*.002),Vector3(.063,.093,.002),"ffefce")
				card.rotation.z=(i-2.5)*.15
				piece(card,Vector3(0,0,.002),Vector3(.054,.084,.001),"932e43")
				piece(card,Vector3(.015,.028,-.002),Vector3(.012,.012,.001),"cc2335" if i%2 else "20243a").rotation.z=.78
				if i==5:moving_part=card
		"telephone":
			piece(desk_item,Vector3.ZERO,Vector3(.045,.175,.042),"283143")
			for i in [-1,1]:
				piece(desk_item,Vector3(.017,i*.082,0),Vector3(.073,.058,.066),"192531")
			for i in 10:cable.append(piece(desk_item,Vector3.ZERO,Vector3(.006,.006,.01),"151d23"))
		"nails":
			piece(desk_item,Vector3.ZERO,Vector3(.128,.016,.008),"f29baa")
		"notes":
			piece(desk_item,Vector3.ZERO,Vector3(.215,.015,.265),"e7d1a3")
			for i in 8:piece(desk_item,Vector3(0,.008,-.08+i*.021),Vector3(.18,.001,.002),"847365")
			moving_part=piece(desk_item,Vector3.ZERO,Vector3(.009,.124,.009),"12466a")
			moving_part.rotation.z=.36

func desk_pose(actor,b,t):
	var id=b.get("desk_prop","")
	if is_instance_valid(desk_item) and desk_item.name!=id:desk_item.free()
	if not id:return
	if not is_instance_valid(desk_item):make_item(id)
	var size=actor.spec.scale
	var hips=Stage.Attach.joint(actor.rig,"hips").origin
	var face=Basis(Vector3.UP,Stage.Attach.joint(actor.rig,"root").basis.get_euler().y)
	var start=b.get("loop_start",b.frames*.12)
	var stop_at=b.get("loop_end",b.frames*.88)
	var lift=(smoothstep(0.,start,t) if start>0 else 1.)*(1.-smoothstep(stop_at,b.frames-1.,t) if stop_at<b.frames-1 else 1.)
	var u=clampf((t-start)/(stop_at-start),0.,1.)
	var turn=smoothstep(.47,.78,u)
	var wave=sin(TAU*u)
	var pos=Vector3(0,.23,.32)
	var tilt=Vector3.ZERO
	var left=Vector3(.124,-.067,0)
	var right=Vector3(-.124,-.067,0)
	match id:
		"magazine":
			pos.y=.35+wave*.009
			tilt.x=.37
			moving_part.rotation.y=-PI*turn
			moving_part.visible=turn>.001 and turn<.999
			right=right.lerp(moving_part.transform*Vector3(-.125,-.032,-.012),sin(PI*turn))
			left.x+=.022*sin(PI*turn)
		"solitaire":
			tilt.x=.39
			left=Vector3(.052,-.02,0)
			var deal=sin(PI*turn)
			moving_part.position=Vector3(-.083-.095*deal,.13*deal,-.01+.12*deal)
			right=moving_part.position+Vector3(-.014,-.025,0)
		"telephone":
			pos=face.inverse()*(Stage.Attach.joint(actor.rig,"head").origin-hips)/size+Vector3(-.119,.045,.065)
			tilt.x=-.44
			right=Vector3(-.026,0,0)
			var previous=Vector3(0,-.105,0)
			for i in cable.size():
				var a=(i+1.)/cable.size()
				var end=Vector3(-.065*a,-.105-.38*a-.15*sin(PI*a),.31*a)
				var line=end-previous
				cable[i].transform=Transform3D(Basis(Quaternion(Vector3.BACK,line.normalized())).scaled_local(Vector3(1,1,line.length()*102)),(end+previous)*.5)
				previous=end
		"nails":
			pos=Vector3(.025*sin(TAU*7*u),.33,.288)
			left=Vector3(.05-pos.x,-.01,0)
			right=Vector3(-.045,0,0)
		"notes":
			pos.y=.17
			tilt.x=-.23
			moving_part.position=Vector3(.05*wave,.07,.044*sin(TAU*3*u))
			left=Vector3(.093,.01,0)
			right=moving_part.position
	# Follow a sitter who has turned away from the approach, as in bed.
	var local=Transform3D(face*Basis.from_euler(tilt),hips+face*Vector3(0,.107,.22).lerp(pos,lift)*size)
	desk_item.global_transform=actor.rig.global_transform*local.scaled_local(Vector3.ONE*size*maxf(.001,minf(1.,lift*4.)))
	desk_item.visible=lift>.01
	for side in ["R"] if id=="telephone" else ["L","R"]:
		var point=desk_item.global_transform*(right if side=="R" else left)
		var target=actor.rig.to_local(point)
		var shoulder=Stage.Attach.joint(actor.rig,"upper_arm_"+side).origin
		var wrist=Basis(Quaternion(Vector3.DOWN,(target-shoulder).normalized()))
		var grip=Stage.Attach.palm(side,size).origin
		Stage.Attach.reach(actor.rig,side,Transform3D(wrist,target-wrist*grip),lift)
