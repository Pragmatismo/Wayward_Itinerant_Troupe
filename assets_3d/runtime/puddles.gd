extends MultiMeshInstance3D
## Puddles. They come up in the same places every time, wherever the ground is out in the open and
## level, and they take a good deal longer to go than they did to come.
const EACH:=3.1          # one to a square this big, in metres
const SOME:=.42          # and not in all of them
const SIDE:=9            # squares each way from whoever is looking
const FILL:=26.          # seconds of heavy rain until they are full
const DRY:=150.
var g
var wet:=0.
var shown:=-1.
var centre:=Vector2i(9999,9999)
var known:={}            # square -> [where, how big, turned, seed], or nothing if there is none

func setup(game):
	g=game
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad:=PlaneMesh.new()
	quad.size=Vector2(2,2)
	var m:=ShaderMaterial.new()
	m.shader=preload("res://runtime/puddles.gdshader")
	quad.material=m
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.mesh=quad
	multimesh.instance_count=(SIDE*2+1)*(SIDE*2+1)
	multimesh.visible_instance_count=0
	hide()

func clear():
	known.clear()
	centre=Vector2i(9999,9999)

func spot(c:Vector2i)->Array:
	if known.has(c):return known[c]
	var n:=absi(hash(c))
	var out:=[]
	if float(n%1000)/1000.<SOME:
		var q:=(Vector2(c)+Vector2(float(n/1000%100),float(n/100000%100))*.01)*EACH
		var big:=lerpf(.35,1.05,float(n/7%100)*.01)
		var y:float=g.world.ground(q).y
		var ok:bool=g.downpour.open(q) and g.behaviour.facilities.clearance(q)<9 and g.available_ground(q)
		for i in 8:
			if not ok:break
			var by:Vector2=q+Vector2.RIGHT.rotated(TAU*i/8)*big*.8
			ok=absf(g.world.ground(by).y-y)<.012 and g.downpour.open(by)
		if ok:out=[Vector3(q.x,y+.014,q.y),big,float(n%628)*.01,float(n/13%100)*.01]
	known[c]=out
	return out

func tick(dt:float,looking:Vector3):
	var rain:float=[0.,.25,.6,1.,1.,1.][clampi(g.weather,0,5)]
	wet=clampf(wet+dt*(rain/FILL if rain>0. else -1./DRY),0.,minf(1.,.35+rain) if rain>0. else 1.)
	visible=wet>.02
	if not visible:
		shown=-1.
		return
	multimesh.mesh.material.set_shader_parameter("rain",rain)
	var c:=Vector2i((Vector2(looking.x,looking.z)/EACH).round())
	if c==centre and absf(wet-shown)<.012:return
	centre=c
	shown=wet
	var n:=0
	for x in range(-SIDE,SIDE+1):
		for y in range(-SIDE,SIDE+1):
			if x*x+y*y>SIDE*SIDE:continue
			var s:=spot(c+Vector2i(x,y))
			if s.is_empty():continue
			multimesh.set_instance_transform(n,Transform3D(Basis(Vector3.UP,s[2]).scaled(Vector3(s[1],1.,s[1]*.78)),s[0]))
			multimesh.set_instance_custom_data(n,Color(smoothstep(0.,1.,wet)*lerpf(.75,1.,s[3]),s[3],0,0))
			n+=1
	multimesh.visible_instance_count=n
