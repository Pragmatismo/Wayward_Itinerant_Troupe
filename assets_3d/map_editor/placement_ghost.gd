extends "res://model_card.gd"
## Composite the complete model once, so even a door inside an uncut wall is visible.
const Plan=preload("res://plan.gd")
var detail:=1
var photos
var fitting:Node3D
var key:=""

func _ready():
	super()
	custom_minimum_size=Vector2.ZERO
	stage.transparent_bg=true
	camera.environment.background_mode=Environment.BG_CLEAR_COLOR
	hide()

func clear():
	hide()
	if fitting:
		fitting.free()
		fitting=null
	specimen.mesh=null
	key=""

func align_view(board,view,valid:=true):
	if view.visible and view.scene:
		var source:Camera3D=view.scene.camera
		camera.transform=source.transform
		camera.size=source.size
		camera.far=source.far
	else:
		camera.size=maxf(.01,size.y/board.zoom)
		camera.rotation_degrees=Vector3(-90,0,0)
		camera.position=Vector3(board.centre.x,100,board.centre.y)
	modulate=Color(1,1,1,.64) if valid else Color(1,.22,.22,.8)
	show()
	stage.render_target_update_mode=SubViewport.UPDATE_ONCE

func show_object(board,view):
	var f:Dictionary=board.ghost
	if f.is_empty():
		clear()
		return
	var at:=Plan.points(f)[0]
	if f.kind=="Person":
		if key!=f.id:
			clear()
			fitting=board.roster.figure(f.id)
			if fitting:
				stage.add_child(fitting)
				key=f.id
		if fitting:
			fitting.position=Vector3(at.x,preload("res://landscape.gd").height(board.doc.get("heights",{}),at),at.y)
			fitting.rotation_degrees.y=f.rotation
			align_view(board,view)
			return
	var appearance:=Cat.appearance(f)
	var model_key:=appearance if f.has("model") else str([f.width,f.height,f.depth])
	if key!=model_key:
		specimen.mesh=Cat.mesh(appearance)
		if not specimen.mesh:
			var box:=BoxMesh.new()
			box.size=Vector3(f.width,f.height,f.depth)
			specimen.mesh=box
		key=model_key
	specimen.position=Vector3(at.x,f.get("elevation",0),at.y)
	if not f.has("model"):specimen.position.y+=f.height*.5
	specimen.rotation_degrees.y=f.get("rotation",0)
	align_view(board,view)

func show_fitting(board,view,wall:Dictionary,valid:bool):
	var it:Dictionary=board.fitting_preview
	if not fitting:
		photos=board.photos
		fitting=Plan.Walls.fitting_model(self,wall,it)
		stage.add_child(fitting)
	fitting.transform=Plan.Walls.fitting_transform(wall,it)
	align_view(board,view,valid)
