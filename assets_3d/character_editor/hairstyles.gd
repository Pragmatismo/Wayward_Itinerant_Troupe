extends RefCounted
## Neutral metres, head-bound like the authored locks. Original is frame specific.
const STYLES=["Original","Shaved","Crop","Side sweep","Bob","High ponytail","Curls",
	"Long ponytail","Pigtails","Spiky","Salon bun","Salon waves","French twist"]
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

# Separate crown and hanging sides. The fringe stops above the brows while
# the outer shell clears the ears all the way down to the jaw.
func shaped_cut(steps,waves):
	var rows=2*steps
	rings(maxi(36,4*steps),rows+1,func(a,row):
		var t=maxf(0.,(row*(rows+1)-1.)/rows)
		var front=1.-smoothstep(.64,.96,absf(wrapf(a,-PI,PI)))
		var hem=lerpf(1.566-.012*cos(a),1.721+.004*cos(4.*a),front)
		if waves:hem+=lerpf(-.023+.012*sin(7*a),.022,front)
		var u=minf(1.,t*2.)
		var b=lerpf(.30,PI/2,maxf(0.,t*2.-1.))
		var ry=lerpf(hem,1.739,u)+.126*(sin(b)-sin(.30))
		var wave=cos(17.*a+.65*sin(4.*t))
		var r=cos(b)+(.066*sin(PI*u)+.063*(1.-u))*(1.-front)+.008*wave*cos(b)
		var p=Vector3(.118*sin(a)*r,ry,.136*cos(a)*r-.008)
		var n=Vector3(sin(a)*cos(b),sin(b)*smoothstep(.34,.55,t)-.28*(1.-u),cos(a)*cos(b))
		if waves:
			var phase=11.*a+1.1*sin(14.*t)+2.*t
			var ripple=sin(phase)
			var weight=(1.-front)*cos(b)
			var volume=.017+.008*ripple+.009*sin(15.*t)
			p+=Vector3(sin(a),0.,cos(a))*volume*weight
			p.x+=.009*cos(t*14.)*weight
			n+=Vector3(-cos(a)*cos(phase),-.43*cos(t*15.),sin(a)*cos(phase))*.55*weight
			wave=ripple*1.65
		if row==0.:return [Vector3(.68*p.x,p.y+.009,.68*p.z),Vector3.DOWN,.44]
		return [p,n,.74+.28*t+.089*wave+.052*sin(31.*a-3.*t)])

# A tapered curved hank built from tip to root, with ridges following its length.
func tail(root,tip,bow,width,steps,tint):
	rings(maxi(9,steps),steps+2,func(a,t):
		var center=tip.lerp(root,t)+4.*t*(1.-t)*bow
		var tangent=(root-tip+4.*(1.-2.*t)*bow).normalized()
		var side=tangent.cross(Vector3.BACK).normalized()
		var radial=side*sin(a)+side.cross(tangent)*cos(a)
		var wave=cos(6.*a-3.*t)
		var r=width*pow(maxf(0.,sin(PI*t)),.52)*(.68+.59*t)*(1.+.055*wave)
		return [center+r*radial,radial+tangent*(t-.5)*.64,tint*(.84+.12*wave+.1*t)])

func spike(root,axis,width,steps):
	var dir=axis.normalized()
	var side=dir.cross(Vector3.BACK).normalized()
	rings(maxi(6,steps/2),4,func(a,t):
		var outward=side*sin(a)+side.cross(dir)*cos(a)
		var p=root+axis*t+Vector3(.006,0,-.014)*t*t
		return [p+outward*width*(1.-t*t),outward+dir*t,.71+.45*t+.07*sin(3*a)])

func cap(steps,style):
	var fullness=.005 if style in ["Crop","Spiky"] else .012
	var radius=Vector3(.097,.114,.115)+Vector3.ONE*fullness
	rings(steps*4,steps+1,func(a,row):
		# Turn the lower rim back into the scalp, including under the fringe.
		var inner=row==0.
		var t=maxf(0.,(row*(steps+1)-1.)/steps)
		var edge=-.24+.68*cos(a)+.074*cos(2*a)
		if style=="Side sweep":edge+=.15*sin(2*a)
		var b=lerpf(edge,PI/2,t)
		var n=Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
		var wave=cos(a*18+t*6)
		var p=Vector3(0,1.694,-.007)+radius*n*(1.+.009*wave)
		if inner:
			p=Vector3(p.x*.76,p.y+.005,p.z*.74)
			return [p,Vector3.DOWN,.54]
		return [p,n/radius,.75+.28*t+.088*wave])

func append(mesh,style,head,scale_m,level):
	if style=="Shaved" or head<0:return
	var steps={"high":20,"medium":12,"low":6}[level]
	if style in ["Bob","Salon waves"]:shaped_cut(steps,style=="Salon waves")
	else:cap(steps,style)
	match style:
		"Long ponytail":
			lock(Vector3(0,1.742,-.126),Vector3(.04,.038,.042),Vector3.ZERO,steps,.67)
			for i in [-1,0,1]:
				tail(Vector3(0,1.777,-.126),Vector3(.019*i,1.345+.028*abs(i),-.169+.012*i),Vector3(.025*i,.016,-.048),.034,steps,.95+.08*i)
		"Pigtails":
			for i in [-1,1]:
				var root=Vector3(.096*i,1.716,-.063)
				lock(root,Vector3(.032,.033,.037),Vector3.ZERO,steps,.68)
				for j in [-1,1]:
					tail(root+Vector3(0,.022,0),Vector3((.129+.012*j)*i,1.493+.014*j,-.096),Vector3(.039*i,.018,.017*j),.029,steps,1.+.08*j)
		"Spiky":
			for j in 3:
				var count=[14,10,6][j]
				for i in count:
					var a=TAU*(i+j*.5)/count
					var angle=.34+.4*j+.19*cos(a)
					var dir=Vector3(sin(a)*cos(angle),sin(angle),cos(a)*cos(angle))
					var root=Vector3(0,1.694,-.007)+dir*Vector3(.091,.108,.104)
					var lift=.036+.009*cos(i*5+j)
					spike(root,dir*lift+Vector3(.009*sin(i),.018,-.006),.024,steps)
			spike(Vector3(0,1.80,0),Vector3(.01,.064,-.017),.032,steps)
		"Salon bun":
			lock(Vector3(0,1.796,-.069),Vector3(.071,.053,.061),Vector3.ZERO,steps,.73)
			for i in 8:
				var a=TAU*i/8
				lock(Vector3(.043*sin(a),1.835,-.07+.04*cos(a)),Vector3(.028,.044,.034),Vector3(.36,a,.38),steps,.92+.1*cos(3*a))
			for i in [-1,1]:
				tail(Vector3(.083*i,1.76,.038),Vector3(.084*i,1.613,.061),Vector3(.013*i,0,.008),.011,steps,.93)
		"Salon waves":
			for i in 4:
				lock(Vector3(-.019,1.75+i*.013,.092-i*.016),Vector3(.091,.021,.031),Vector3(0,-.17,.26),steps,.86+.065*i)
			lock(Vector3(.074,1.744,.069),Vector3(.036,.052,.035),Vector3(-.04,0,.52),steps,1.06)
		"French twist":
			lock(Vector3(0,1.706,-.119),Vector3(.059,.102,.054),Vector3(.1,0,-.24),steps,.78)
			for i in 6:
				lock(Vector3(.011,1.65+.025*i,-.122),Vector3(.057,.028,.044),Vector3(-.38,.23,.53),steps,.94+.08*cos(2.*i))
			for i in 4:
				lock(Vector3(.015,1.754+i*.012,.089-.016*i),Vector3(.087,.023,.034),Vector3(0,.18,-.18),steps,.94+.056*i)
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
