extends SubViewportContainer
## A fixed studio view makes silhouette, scale and orientation visible before placement.
const Cat=preload("res://catalog.gd")
var stage:=SubViewport.new()
var camera:=Camera3D.new()
var specimen:=MeshInstance3D.new()

func _ready():
	stretch=true
	custom_minimum_size=Vector2(180,128)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	stage.own_world_3d=true
	stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
	stage.add_child(camera)
	stage.add_child(specimen)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.current=true
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("#24353c")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color.WHITE
	environment.ambient_light_energy=.6
	camera.environment=environment
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-44,-34,0)
	sun.light_energy=.85
	stage.add_child(sun)

func display(id: String):
	var model:=Cat.mesh(id)
	specimen.mesh=model
	if not model:return
	var aabb:=model.get_aabb()
	var centre:=aabb.get_center()
	var extent:=maxf(.1,aabb.size.length())
	camera.size=extent*1.12
	camera.position=centre+Vector3(.85,.7,1.45).normalized()*extent*2
	camera.look_at(centre)
	stage.render_target_update_mode=SubViewport.UPDATE_ONCE
