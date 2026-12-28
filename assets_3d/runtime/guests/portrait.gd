extends Node
## Takes one passport photo of each person, dressed, in whatever they turned up in.
## It borrows the running scene. Only the sitter is on the layer this camera sees.
const LAYER=1<<19
var g
var view:=SubViewport.new()
var lens:=Camera3D.new()
var busy:=false
var wait:=1.

func setup(game):
	g=game
	view.size=Vector2i(264,300)
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(view)
	view.add_child(lens)
	lens.cull_mask=LAYER
	lens.fov=25
	lens.near=.05
	lens.far=6
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff4e4")
	env.ambient_light_energy=.75
	lens.environment=env

func _process(dt):
	wait-=dt
	if busy or wait>0. or DisplayServer.get_name()=="headless":return
	wait=.6
	for id in g.register.actors:
		var r:Dictionary=g.register.records.get(id,{})
		var p=g.register.actor(r)
		if p and not r.has("photo") and ready_for(p):
			take(p,r)
			return

func ready_for(p)->bool:
	if not p.is_visible_in_tree() or not p.outfit or p in g.outfits.pending or p.before_swim or p.swim.phase or p.action:return false
	# Sitting at a desk is fine. Lying down, or changed for something, is not.
	if p.job and p.job.saved_look:return false
	var rig=p.body.rig
	return (rig.global_basis*rig.get_bone_global_pose(rig.find_bone("head")).basis).y.normalized().y>.85

func take(p,r:Dictionary):
	busy=true
	view.world_3d=g.get_world_3d()
	p.present()
	var detail:String=p.body.detail_mode
	p.body.set_detail("high")
	var sitters:=[]
	for mesh in p.body.origin.find_children("*","GeometryInstance3D",true,false):
		if mesh is Label3D:continue
		sitters.append([mesh,mesh.layers])
		mesh.layers|=LAYER
	var rig=p.body.rig
	var head:Vector3=rig.to_global(rig.get_bone_global_pose(rig.find_bone("head")).origin)
	var out:Vector3=p.global_basis.z.normalized().rotated(Vector3.UP,.26)
	lens.environment.background_color=Color.from_hsv(float(hash(r.id)%100)/100.,.22,.92)
	lens.look_at_from_position(head+out*1.45+Vector3.UP*.08,head+Vector3.UP*.045)
	# Nobody likes the one where they blinked.
	p.body.body_mesh.set_instance_shader_parameter("shut",-1.)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	for pair in sitters:
		if is_instance_valid(pair[0]):pair[0].layers=pair[1]
	if is_instance_valid(p):
		p.body.set_detail(detail)
		p.body.body_mesh.set_instance_shader_parameter("shut",p.lids)
	var image:=view.get_texture().get_image()
	if image:
		r.photo=ImageTexture.create_from_image(image)
		g.register.touch()
	busy=false
