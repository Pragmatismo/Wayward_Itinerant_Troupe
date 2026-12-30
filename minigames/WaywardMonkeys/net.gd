extends MeshInstance3D
## The bag on the end of a catching net. The pole and hoop are the catch_net model, drawn by
## whoever is holding it. This hangs off the hoop, trails behind when it is swung, and bulges when
## there is something in it.
const DEEP:=[0.,.10,.10,.10,.10,.09,.08]       # from one round of cord to the next
const WIDE:=[.268,.268,.262,.245,.205,.14,.035]
const FULL:=[.268,.262,.255,.262,.258,.20,.04]
const ROUND:=16
const MIDDLE:=1.57       # of the hoop, up the pole
const CORD:=Color("efe6cf")
static var knots:StandardMaterial3D
var g
var points:=[]           # down the middle of the bag, in the world
var was:=[]
var full:=0.             # 0 to 1
var hoop:=Transform3D()
var made:=ArrayMesh.new()
var out:=PackedInt32Array()

static func cord()->StandardMaterial3D:
	if knots:return knots
	# Two diagonals and a knot where they cross.
	var n:=64
	var im:=Image.create(n,n,false,Image.FORMAT_RGBA8)
	for x in n:
		for y in n:
			var u:=float(x)/n
			var v:=float(y)/n
			var d:=minf(absf(u-v),absf(u+v-1.))
			var on:=d<.055 or Vector2(u-.5,v-.5).length()<.10 or Vector2(minf(u,1.-u),minf(v,1.-v)).length()<.10
			im.set_pixel(x,y,Color(CORD.darkened(.22 if d>.03 else 0.),1. if on else 0.))
	im.generate_mipmaps()
	knots=StandardMaterial3D.new()
	knots.albedo_texture=ImageTexture.create_from_image(im)
	knots.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	knots.alpha_scissor_threshold=.3
	knots.cull_mode=BaseMaterial3D.CULL_DISABLED
	knots.roughness=.9
	return knots

func setup(game):
	g=game
	top_level=true
	mesh=made
	material_override=cord()
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for j in DEEP.size()-1:
		for i in ROUND:
			var a:=j*(ROUND+1)+i
			out.append_array([a,a+1,a+ROUND+1,a+1,a+ROUND+2,a+ROUND+1])

func toe()->Vector3:return points[-1] if points else hoop.origin
# Where something in it would be sitting.
func inside()->Vector3:return points[3].lerp(points[4],.4) if points else hoop.origin

# pole is where the model of it is, in the world.
func follow(pole:Transform3D,dt:float):
	hoop=Transform3D(pole.basis.orthonormalized(),pole*Vector3(0,MIDDLE,0))
	var back:=-hoop.basis.z
	if points.is_empty() or points[0].distance_to(hoop.origin)>2.:
		points.clear()
		for j in DEEP.size():points.append(hoop.origin+back*(j*.1))
		was=points.duplicate()
	var floor_:float=g.world.ground(Vector2(hoop.origin.x,hoop.origin.z)).y+.015
	for step in 2:
		var t:=dt*.5
		points[0]=hoop.origin
		points[1]=hoop.origin+back*DEEP[1]
		for j in range(2,points.size()):
			var v:Vector3=(points[j]-was[j])*pow(.02 if full<.5 else .002,t)
			was[j]=points[j]
			points[j]+=v+Vector3.DOWN*(9.+full*16.)*t*t
			var by:Vector3=points[j]-points[j-1]
			points[j]=points[j-1]+(by.normalized() if by.length()>.001 else back)*DEEP[j]
			points[j].y=maxf(points[j].y,floor_+minf(.08,hoop.origin.y-floor_)*(1. if j<points.size()-1 else .2))
	draw()

func draw():
	var v:=PackedVector3Array()
	var n:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var x:=hoop.basis.x
	var along:=0.
	for j in points.size():
		var way:Vector3=(points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]) if j else -hoop.basis.z
		way=way.normalized() if way.length()>.001 else -hoop.basis.z
		x=(x-way*x.dot(way)).normalized()
		var y:=way.cross(x)
		var r:float=lerpf(WIDE[j]*(1. if j<2 else .93),FULL[j]*1.04,full)
		along+=DEEP[j]
		for i in ROUND+1:
			var a:=i*TAU/ROUND
			var to:=x*cos(a)+y*sin(a)
			v.append(points[j]+to*r)
			n.append(to)
			uv.append(Vector2(float(i)/ROUND*12.,along*7.5))
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=out
	made.clear_surfaces()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
