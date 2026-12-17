extends RefCounted
## Neutral metres, head-bound like the authored locks. Original is frame specific.
const STYLES=["Original","Shaved","Crop","Side sweep","Bob","High ponytail","Curls"]
var points=PackedVector3Array()
var normals=PackedVector3Array()
var shade=PackedVector2Array()
var indices=PackedInt32Array()

# Remove only triangles belonging to separate hair islands. Preserve vertex
# numbering on the underlying body so tattoo picking can use the original rest mesh.
static func replace_hair(arrays):
	var uv=arrays[Mesh.ARRAY_TEX_UV]
	var ids=arrays[Mesh.ARRAY_INDEX]
	var kept=PackedInt32Array()
	var head=-1
	for i in range(0,ids.size(),3):
		if uv[ids[i]].y<0:
			head=arrays[Mesh.ARRAY_BONES][ids[i]*4]
			continue
		kept.append(ids[i])
		kept.append(ids[i+1])
		kept.append(ids[i+2])
	arrays[Mesh.ARRAY_INDEX]=kept
	return head

func rings(columns,rows,sample):
	var start=points.size()
	for j in rows+1:
		for i in columns:
			var a=TAU*i/columns
			var t=float(j)/rows
			var v=sample.call(a,t)
			points.append(v[0])
			normals.append(v[1].normalized())
			shade.append(Vector2(0,-v[2]))
			if j==0:continue
			var k=start+(j-1)*columns+i
			var n=start+(j-1)*columns+(i+1)%columns
			indices.append_array(PackedInt32Array([k,k+columns,n,n,k+columns,n+columns]))

func lock(center,radii,rot,steps,tint=1.):
	var frame=Basis.from_euler(rot)
	rings(steps,maxi(4,steps/2),func(a,t):
		var b=(t-.5)*PI
		var n=Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
		return [center+frame*(n*radii),frame*(n/radii),tint*(.79+.28*t+.085*cos(5*a+2*t))])

func append(mesh,style,head,scale_m,level):
	if style=="Shaved" or head<0:return
	var steps={"high":20,"medium":12,"low":6}[level]
	var fullness=.005 if style=="Crop" else .012
	var radius=Vector3(.097,.114,.115)+Vector3.ONE*fullness
	rings(steps*4,steps+1,func(a,row):
		# Turn the lower rim back into the scalp, including under the fringe.
		var inner=row==0.
		var t=maxf(0.,(row*(steps+1)-1.)/steps)
		var edge=-.24+.68*cos(a)+.074*cos(2*a)
		if style=="Side sweep":edge+=.15*sin(2*a)
		if style=="Bob":edge-=.13
		var b=lerpf(edge,PI/2,t)
		var n=Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
		var wave=cos(a*18+t*6)
		var p=Vector3(0,1.694,-.007)+radius*n*(1.+.009*wave)
		if style=="Bob":
			var fringe=smoothstep(.46,1.2,absf(wrapf(a,-PI,PI)))*(1.-t)
			p.y-=.137*fringe
			p.x+=.025*fringe*sin(a)
			p.z-=.041*fringe
		if inner:
			p=Vector3(p.x*.76,p.y+.005,p.z*.74)
			return [p,Vector3.DOWN,.54]
		return [p,n/radius,.75+.28*t+.088*wave])
	match style:
		"Side sweep":
			for i in 6:
				lock(Vector3(-.014,1.747+i*.009,.09-i*.006),Vector3(.09,.022,.024),Vector3(0,-.1,.36),steps,.86+.044*i)
			lock(Vector3(.071,1.739,.056),Vector3(.023,.064,.035),Vector3(.25,.15,.37),steps)
		"High ponytail":
			lock(Vector3(0,1.768,-.115),Vector3(.047,.046,.053),Vector3.ZERO,steps,.76)
			for i in [-1,0,1]:
				lock(Vector3(.024*i,1.683,-.16),Vector3(.029,.12,.046),Vector3(.27,0,.14*i),steps)
		"Curls":
			for j in 3:
				var count=[15,12,7][j]
				for i in count:
					var a=TAU*(i+.41*j)/count
					var r=[.091,.07,.038][j]
					var pos=Vector3(r*sin(a),1.706+.044*j+.036*cos(a),r*cos(a)-.008)
					lock(pos,Vector3(.035,.043,.037),Vector3(0,a,.35*sin(i)),maxi(5,steps/2),.96+.1*sin(4*a))
			lock(Vector3(0,1.82,-.02),Vector3(.06,.042,.068),Vector3.ZERO,steps)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var bones=PackedInt32Array()
	var weights=PackedFloat32Array()
	bones.resize(points.size()*4)
	weights.resize(points.size()*4)
	for i in points.size():
		points[i]*=scale_m
		bones[i*4]=head
		weights[i*4]=1.
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=shade
	arrays[Mesh.ARRAY_BONES]=bones
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	arrays[Mesh.ARRAY_INDEX]=indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(mesh.get_surface_count()-1,mesh.surface_get_material(0))
