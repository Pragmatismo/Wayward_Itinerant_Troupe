extends RefCounted
## Smooth shapes stacked from ovals, for shoes, hats and bags. The map editor's
## copy comes from tools/build.py --sync.
## Options at index 12: rows [height, x, z, half width, half depth, colour] from
## the bottom up, and optionally
##   n      points around, 28 by default
##   toe    0-1 squares off the front (+Z), for shoes
##   corner squares the whole outline. 2 is an oval, 4 a soft rectangle
##   wave   [depth, count] of soft gathers round the shape
##   exact  true shows the colours as written. Older kits were balanced by eye without it
##   bow    0-1 draws the front (+Z) to a point and squares the back, for boats
##   open   true leaves the ends uncapped and shows the inside
static func add(mesh:ArrayMesh,p:Array)->void:
	var o:Dictionary=p[12]
	var n:int=o.get("n",28)
	var toe:float=o.get("toe",0.)
	var corner:float=2./o.get("corner",2.)
	var bow:float=o.get("bow",0.)
	var wave:Array=o.get("wave",[0.,0])
	var basis:=Basis(Vector3.UP,deg_to_rad(p[8]))*Basis(Vector3.BACK,deg_to_rad(p[10] if p.size()>10 else 0.))*Basis(Vector3.RIGHT,deg_to_rad(p[11] if p.size()>11 else 0.))
	var at:=Vector3(p[2],p[3],p[4])
	var grid:=[]
	for r in o.rows:
		var ring:=PackedVector3Array()
		for i in n+1:
			var a:=TAU*i/n
			var c:=cos(a)
			var s:=sin(a)
			var k:=corner*(1.-toe*.36*smoothstep(0.,.7,c))
			var kz:=k
			if bow>0.:
				k=lerpf(k,1.3,bow) if c>0. else k
				kz=lerpf(kz,1.,bow) if c>0. else kz
			var ripple:float=1.+wave[0]*cos(a*wave[1]+r[0]*9.)
			ring.append(Vector3(r[1]+r[3]*ripple*signf(s)*pow(absf(s),k),r[0],r[2]+r[4]*ripple*signf(c)*pow(absf(c),kz)))
		grid.append(ring)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in grid.size():
		for i in n+1:
			var prev:=n-1 if i==0 else i-1
			var next:=1 if i==n else i+1
			var around:Vector3=grid[j][next]-grid[j][prev]
			var rise:Vector3=grid[mini(j+1,grid.size()-1)][i]-grid[maxi(j-1,0)][i]
			var normal:=around.cross(rise)
			if normal.length_squared()<1e-12:normal=Vector3.UP if j>grid.size()/2 else Vector3.DOWN
			st.set_normal((basis*normal).normalized())
			st.set_color(Color(o.rows[j][5]) if o.get("exact",false) else Color(o.rows[j][5]).srgb_to_linear())
			st.add_vertex(at+basis*grid[j][i])
	for j in grid.size()-1:
		for i in n:
			var k:=j*(n+1)+i
			for v in [k,k+n+1,k+1,k+1,k+n+1,k+n+2]:st.add_index(v)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=o.get("exact",false)
	mat.roughness=p[9] if p.size()>9 else .8
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	st.commit(mesh)
