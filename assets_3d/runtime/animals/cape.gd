extends MeshInstance3D
## A bit of cloth tied round a small neck. It hangs down the back, streams out behind at a run
## and does not go through whoever has it on.
const ROWS:=8
const COLS:=6
const LONG:=.30
const NARROW:=.075       # at the neck
const WIDE:=.25          # and at the hem
var points:=PackedVector3Array()
var was:=PackedVector3Array()
var made:=ArrayMesh.new()
var index:=PackedInt32Array()
var across:=[]           # how wide each row is

func setup(cloth:Material):
	top_level=true
	mesh=made
	material_override=cloth
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for r in ROWS:across.append(lerpf(NARROW,WIDE,smoothstep(0.,.55,float(r)/(ROWS-1))))
	for r in ROWS-1:
		for c in COLS-1:
			var a:=r*COLS+c
			index.append_array([a,a+COLS,a+1,a+1,a+COLS,a+COLS+1])

# neck is where it is tied, facing the way they are. spine is a line down the middle of their back.
func follow(neck:Transform3D,spine:Array,ground:float,dt:float):
	var x:=neck.basis.x.normalized()
	var back:=-neck.basis.z.normalized()
	var fresh:=points.is_empty() or points[0].distance_to(neck.origin)>1.
	if fresh:
		points.resize(ROWS*COLS)
		for r in ROWS:for c in COLS:points[r*COLS+c]=neck.origin+x*(float(c)/(COLS-1)-.5)*across[r]+(back*.8+Vector3.DOWN*.35)*r*LONG/(ROWS-1)
		was=points.duplicate()
	var t:=clampf(dt,.004,.034)
	for i in range(COLS,points.size()):
		var v:Vector3=(points[i]-was[i])*pow(.10,t)
		was[i]=points[i]
		points[i]+=v+Vector3.DOWN*7.*t*t
	for c in COLS:points[c]=neck.origin+x*(float(c)/(COLS-1)-.5)*across[0]
	for go in 4:
		for r in range(1,ROWS):
			for c in COLS:
				var i:=r*COLS+c
				pull(i-COLS,i,LONG/(ROWS-1),r==1)
				if c:pull(i-1,i,across[r]/(COLS-1),false)
		for r in range(1,ROWS):
			for c in COLS:
				var i:=r*COLS+c
				var q:=Geometry3D.get_closest_point_to_segment(points[i],spine[0],spine[1])
				var off:=points[i]-q
				if off.length()<.082:points[i]=q+(off.normalized() if off.length()>.001 else Vector3.UP)*.082
				points[i].y=maxf(points[i].y,ground+.012)
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	for r in ROWS:
		for c in COLS:
			var i:=r*COLS+c
			var along:=points[mini(r+1,ROWS-1)*COLS+c]-points[maxi(r-1,0)*COLS+c]
			var side:=points[r*COLS+mini(c+1,COLS-1)]-points[r*COLS+maxi(c-1,0)]
			normals.append(side.cross(along).normalized()*-1.)
			uv.append(Vector2(float(c)/(COLS-1),float(r)/(ROWS-1)))
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=index
	made.clear_surfaces()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)

func pull(a:int,b:int,want:float,fixed:bool):
	var by:=points[b]-points[a]
	var far:=by.length()
	if far<.0001:return
	var fix:=by*(1.-want/far)
	if fixed:points[b]-=fix
	else:
		points[a]+=fix*.5
		points[b]-=fix*.5
