extends RefCounted
## Towels and small linen that follow hands, a body or a surface.
## A kit part "cloth" supplies size and folds for a resting piece. A prop in a
## CAJ may add a cloth track to move it. This is posed geometry, not a physics
## simulation, so it seeks and loops like every other track. The map editor's
## copy comes from tools/build.py --sync.
const ROWS=36
const COLS=20
const Heaps=preload("res://cloth_heaps.gd")
const MODES=["stage","hands","back","hand_R","hand_L","arm_L","head","neck","wrap","heap"]
const LAYER=.007

# Track row: [frame, mode, x, y, z, rx, ry, rz, open, fold, crease, rumple]
static func check(rows,frames)->String:
	if not rows is Array or rows.is_empty():return "Expected cloth keys."
	var last=-1
	for r in rows:
		if not r is Array or r.size()!=12 or not r[1] in MODES:return "Invalid cloth key."
		for i in 12:
			if i!=1 and not (r[i] is float or r[i] is int):return "Invalid cloth value."
		if int(r[0])!=r[0] or r[0]<=last or r[0]>=frames:return "Cloth frames must increase within the clip."
		if r[8]<0 or r[8]>1 or r[9]<0 or r[9]>2 or r[10]<0 or r[10]>1 or r[11]<0:return "Cloth folds are out of range."
		last=int(r[0])
	return "" if rows[0][0]==0 else "A cloth track starts at frame zero."

# Fold a strip in half, then half again. Returns distance along and height.
static func folded(t:float,length:float,fold:float)->Vector2:
	var p:=Vector2(t*length,0)
	var a:=clampf(fold,0,1)
	if t>.5:
		var d:=(t-.5)*length
		p=Vector2(.5*length+d*cos(PI*a),d*sin(PI*a)+LAYER*a)
	var b:=clampf(fold-1.,0,1)
	if b>0 and p.x>.25*length:
		var d:=p.x-.25*length
		p=Vector2(.25*length+d*cos(PI*b)-p.y*sin(PI*b),d*sin(PI*b)+p.y*cos(PI*b)+3.*LAYER*b)
	return p

static func sheet(origin:Vector3,along:Vector3,wide:Vector3,up:Vector3,length:float,fold:float)->Array:
	var c:=PackedVector3Array()
	var x:=PackedVector3Array()
	for i in ROWS+1:
		var p:=folded(float(i)/ROWS,length,fold)
		c.append(origin+along*p.x+up*p.y)
		x.append(wide)
	return [c,x]

# Follow a polyline with spare length hanging straight down at both ends.
static func strip(points:Array,wides:Array,length:float,tail:Vector3,share:=.5)->Array:
	var total:=0.
	for i in points.size()-1:total+=points[i].distance_to(points[i+1])
	var spare:=maxf(0.,length-total)
	var stretch:=minf(1.,length/maxf(total,.001))
	var c:=PackedVector3Array()
	var x:=PackedVector3Array()
	for i in ROWS+1:
		var s:=length*i/ROWS-spare*share
		if s<=0:
			c.append(points[0]+tail*-s)
			x.append(wides[0])
			continue
		s/=stretch
		var k:=0
		while k<points.size()-2 and s>points[k].distance_to(points[k+1]):
			s-=points[k].distance_to(points[k+1])
			k+=1
		var span:float=points[k].distance_to(points[k+1])
		if s>span:
			c.append(points[-1]+tail*(s-span))
			x.append(wides[-1])
		else:
			var w:=s/maxf(span,.0001)
			var a:Vector3=points[maxi(k-1,0)]
			var d:Vector3=points[mini(k+2,points.size()-1)]
			c.append(points[k].cubic_interpolate(points[k+1],a,d,w))
			x.append(wides[k].lerp(wides[k+1],smoothstep(0.,1.,w)))
	return [c,x]

static func palm(rig:Skeleton3D,side:String,size:float)->Vector3:
	return load("res://attachments.gd").socket(rig,"hand_"+side,size).origin

static func arrange(rig:Skeleton3D,size:float,shift:Vector3,row:Array,dims:Vector2)->Array:
	var Attach=load("res://attachments.gd")
	var v:=Vector3(row[2],row[3],row[4])
	var turn:=Basis.from_euler(Vector3(row[5],row[6],row[7])*PI/180.)
	var half:float=dims.x*.5
	var open:float=row[8]
	var fold:float=row[9]
	var crease:float=row[10]
	match row[1]:
		"stage":return sheet(v-shift,turn.z,turn.x*half*open,turn.y,dims.y,fold)
		"hands":
			var a:=palm(rig,"L",size)
			var b:=palm(rig,"R",size)
			var wide:=a-b
			var x:=wide.normalized()
			# Level cloth reaches away from the body, upright cloth hangs.
			var ahead:=x.cross(Vector3.UP).normalized()
			var down:=(Vector3.DOWN*cos(deg_to_rad(row[5]))+ahead*sin(deg_to_rad(row[5]))).normalized()
			# Hands close together bunch the cloth rather than shrinking it.
			var spread:=minf(half,wide.length()*.5*(1.+crease))
			if open<1.:spread=maxf(spread,half*open)
			return sheet((a+b)*.5+v*size,down,x*spread,x.cross(down)*-1.,dims.y,fold)
		"back":
			var chest:Transform3D=Attach.joint(rig,"chest")
			var hips:Transform3D=Attach.joint(rig,"hips")
			var at:=hips.origin.lerp(chest.origin,row[3])+chest.basis*Vector3(v.x,0,v.z)*size
			var b:=chest.basis.orthonormalized()
			var up:=b.y*half*open
			var pts:=[palm(rig,"L",size)]
			for q in [[.185,.03],[.165,-.06],[.095,-.128],[0,-.145],[-.095,-.128],[-.165,-.06],[-.185,.03]]:
				pts.append(at+b*Vector3(q[0],0,q[1])*size)
			pts.append(palm(rig,"R",size))
			var wides:=[up*.35]
			for i in 7:wides.append(up)
			wides.append(up*.35)
			return strip(pts,wides,dims.y,Vector3.DOWN)
		"hand_R","hand_L":
			var hand:=palm(rig,row[1].right(1),size)+v*size
			var chest:Transform3D=Attach.joint(rig,"chest")
			var x:=chest.basis.x.slide(Vector3.UP).normalized()
			var n:=x.cross(Vector3.UP)
			var pts:=[hand-n*.045+Vector3.DOWN*.05,hand-n*.04+Vector3.UP*.005,hand+Vector3.UP*.03,hand+n*.04+Vector3.UP*.005,hand+n*.045+Vector3.DOWN*.05]
			var w:=x*half*open
			# Gather the length so the tails clear the floor.
			return strip(pts,[w,w,w,w,w],minf(dims.y,.72*size),Vector3.DOWN)
		"arm_L":
			var a:Vector3=Attach.joint(rig,"forearm_L").origin
			var b:Vector3=Attach.joint(rig,"hand_L").origin
			var x:=(a-b).normalized()
			var n:=x.cross(Vector3.UP).normalized()
			var mid:=a.lerp(b,.62)+v*size
			var layers:=sheet(Vector3.ZERO,Vector3.BACK,Vector3.ZERO,Vector3.UP,dims.y,fold)
			var c:=PackedVector3Array()
			var wide:=PackedVector3Array()
			var span:=dims.y*(1. if fold<=0 else lerpf(1.,.5,minf(fold,1.))*lerpf(1.,.5,maxf(0.,fold-1.)))
			for i in ROWS+1:
				# Wrap the folded packet over the forearm.
				var s:float=layers[0][i].z-span*.5
				var r:float=.045*size+layers[0][i].y
				var angle:=clampf(s/r,-PI*.5,PI*.5)
				c.append(mid+n*sin(angle)*r+Vector3.UP*(cos(angle)*r-maxf(0.,absf(s)-r*PI*.5)))
				wide.append(x*half*open)
			return [c,wide]
		"head":
			var h:Transform3D=Attach.joint(rig,"head")
			var b:=h.basis.orthonormalized()
			var w:=b.z*half*open
			var pts:=[]
			var wides:=[]
			for q in [[.135,-.03,.0],[.122,.08,.0],[.085,.185,-.005],[0,.232,-.01],[-.085,.185,-.005],[-.122,.08,.0],[-.135,-.03,.0]]:
				pts.append(h.origin+b*(Vector3(q[0],q[1],q[2])+v)*size)
				wides.append(w)
			return strip(pts,wides,minf(dims.y,1.05*size),Vector3.DOWN,.5+row[5]/180.)
		"neck":
			var n:Transform3D=Attach.joint(rig,"neck")
			var b:Basis=Attach.joint(rig,"chest").basis.orthonormalized()
			var pts:=[]
			var wides:=[]
			for q in [[.115,-.30,.160,1,0,0],[.118,-.13,.152,1,0,0],[.112,-.020,.080,.9,-.3,.2],[.088,.012,-.025,.7,-.5,-.5],[0,.005,-.095,0,-.8,-.6],[-.088,.012,-.025,-.7,-.5,-.5],[-.112,-.020,.080,-.9,-.3,.2],[-.118,-.13,.152,-1,0,0],[-.115,-.30,.160,-1,0,0]]:
				pts.append(n.origin+b*(Vector3(q[0],q[1],q[2])+v)*size)
				wides.append(b*Vector3(q[3],q[4],q[5]).normalized()*half*open*(1. if absf(q[3])>.95 else .72))
			return strip(pts,wides,minf(dims.y,1.35*size),-b.y)
		"wrap":
			var hips:Transform3D=Attach.joint(rig,"hips")
			var chest:Transform3D=Attach.joint(rig,"chest")
			var at:=hips.origin.lerp(chest.origin,row[3])
			var b:=chest.basis.slerp(hips.basis,.5).orthonormalized()
			var c:=PackedVector3Array()
			var x:=PackedVector3Array()
			var round_:=1.08*size
			for i in ROWS+1:
				var t:=float(i)/ROWS
				var angle:=PI+(t-.5)*TAU*dims.y/round_
				# The outer end overlaps in front. It lies slightly proud.
				var r:=1.+.10*t
				c.append(at+b*Vector3(sin(angle)*(.186*size+.012)*r,0,cos(angle)*(.150*size+.012)*r))
				x.append(b.y*half*open)
			return [c,x]
	return []

static func build(c:PackedVector3Array,x:PackedVector3Array,width:float,crease:float,rumple:float,pleat:=true,rect:=[],back:=false)->Array:
	return surface(drape(c,x,width,crease,rumple,pleat),rect,back)

static func drape(c:PackedVector3Array,x:PackedVector3Array,width:float,crease:float,rumple:float,pleat:=true)->PackedVector3Array:
	var points:=PackedVector3Array()
	for i in ROWS+1:
		var tangent:=c[mini(i+1,ROWS)]-c[maxi(i-1,0)]
		var n:=tangent.cross(x[i]).normalized()
		var spread:=x[i].length()
		var gather:=clampf(1.-2.*spread/width,0.,.85) if pleat else 0.
		var t:=float(i)/ROWS
		for j in COLS+1:
			var s:=2.*j/COLS-1.
			var p:=c[i]
			if crease>0 and s<0:
				p+=x[i]*s*cos(PI*crease)-n*s*spread*sin(PI*crease)+n*LAYER*(4. if crease>.98 else 4.*crease)
			else:p+=x[i]*s
			p-=x[i]*.5*crease
			p+=n*(gather*.014*sin(s*13.+t*4.)+rumple*.018*(1.5+sin(s*5.+t*9.)*sin(t*17.+s*3.)+.5*sin(s*11.-t*13.)))
			points.append(p)
	return points

# rect picks one garment out of a shared print, as [left, top, width, height].
# Clothes get a separate back, so either side shades and catches shadow cleanly.
static func surface(points:PackedVector3Array,rect:=[],back:=false)->Array:
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var ids:=PackedInt32Array()
	for i in ROWS+1:
		for j in COLS+1:
			var at:=Vector2(float(j)/COLS,float(i)/ROWS)
			uv.append(Vector2(rect[0],rect[1])+at*Vector2(rect[2],rect[3]) if rect else at)
			if i<ROWS and j<COLS:
				var k:=i*(COLS+1)+j
				ids.append_array([k,k+1,k+COLS+1,k+1,k+COLS+2,k+COLS+1])
	for i in ROWS+1:
		for j in COLS+1:
			var a:=points[mini(i+1,ROWS)*(COLS+1)+j]-points[maxi(i-1,0)*(COLS+1)+j]
			var b:=points[i*(COLS+1)+mini(j+1,COLS)]-points[i*(COLS+1)+maxi(j-1,0)]
			normals.append(a.cross(b).normalized())
	if back:
		var count:=points.size()
		points=points.duplicate()
		points.append_array(points.duplicate())
		uv.append_array(uv.duplicate())
		for i in count:normals.append(-normals[i])
		for i in range(0,ids.size(),3):ids.append_array([ids[i]+count,ids[i+2]+count,ids[i+1]+count])
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=ids
	return arrays

static func material(p:Array,texture:Texture2D)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.96
	mat.metallic_specular=.15
	if p[12].get("cut",false):
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold=.5
		mat.cull_mode=BaseMaterial3D.CULL_BACK
	if texture:mat.albedo_texture=texture
	else:mat.albedo_color=Color(p[1])
	return mat

# A resting piece. Its kit box is the finished footprint after folding.
static func add(mesh:ArrayMesh,p:Array,texture:Texture2D):
	var o:Dictionary=p[12]
	var size:=Vector2(o.size[0],o.size[1])
	var fold:float=o.get("fold",0)
	var yaw:=Basis(Vector3.UP,deg_to_rad(p[8]))
	if o.get("lie","")=="heap":
		var heap:=dropped(o)
		var base:=Vector3(p[2],p[3]-p[6]*.5,p[4])
		for i in heap.size():heap[i]=base+yaw*heap[i]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface(heap,o.get("rect",[]),o.get("cut",false)))
		mesh.surface_set_material(mesh.get_surface_count()-1,material(p,texture))
		return
	var span:float=size.y*[1.,.5,.25][int(ceil(fold))]
	var start:=Vector3(p[2],p[3]-p[6]*.5+.004,p[4])-yaw.z*span*.5
	var rows:=sheet(start,yaw.z,yaw.x*size.x*.5,Vector3.UP,size.y,fold)
	# On a hanger or a line, facing +Z.
	if o.get("lie","")=="hung":rows=sheet(Vector3(p[2],p[3]+size.y*.5,p[4]),Vector3.DOWN,yaw.x*size.x*.5,yaw.z,size.y,0.)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,build(rows[0],rows[1],size.x,o.get("crease",0),o.get("rumple",0),false,o.get("rect",[]),o.get("cut",false)))
	mesh.surface_set_material(mesh.get_surface_count()-1,material(p,texture))

# A garment let go in a heap, sized to match its flat shape.
static func dropped(o:Dictionary)->PackedVector3Array:
	var id:String=o.get("heap","wide_a")
	var span:float={"wide":.710,"long":.678,"small":.322}.get(id.get_slice("_",0),0.)
	var scale:float=o.get("scale",1.)*(sqrt(o.size[0]*o.size[1])/span if span else 1.)
	var out:=Heaps.points(id).duplicate()
	for i in out.size():out[i]*=scale
	return out

# Clothes carried in the hand hang over it instead of keeping their floor shape.
static func bundle(part:Array,texture:Texture2D)->ArrayMesh:
	var o:Dictionary=part[12]
	var w:=Vector3.RIGHT*minf(.13,o.size[0]*.25)
	var at:=Vector3(0,.05,0)
	var pts:=[at+Vector3(0,-.05,-.045),at+Vector3(0,.005,-.04),at+Vector3(0,.03,0),at+Vector3(0,.005,.04),at+Vector3(0,-.05,.045)]
	var lines:=strip(pts,[w,w,w,w,w],minf(o.size[1],.72),Vector3.DOWN)
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,build(lines[0],lines[1],o.size[0],0.,.5,true,o.get("rect",[]),true))
	mesh.surface_set_material(0,material(part,texture))
	return mesh

# One finished shape for a track row, before blending.
static func shape(rig:Skeleton3D,size:float,shift:Vector3,row:Array,part:Array)->PackedVector3Array:
	var o:Dictionary=part[12]
	var dims:=Vector2(o.size[0],o.size[1])
	if row[1]=="heap":
		var turn:=Basis.from_euler(Vector3(row[5],row[6],row[7])*PI/180.)*Basis(Vector3.UP,deg_to_rad(part[8]))
		var out:=dropped(o)
		for i in out.size():out[i]=Vector3(row[2],row[3],row[4])-shift+turn*(out[i]*row[8])
		return out
	var lines:=arrange(rig,size,shift,row,dims)
	keep_above(lines,shift)
	return drape(lines[0],lines[1],dims.x,row[10],row[11])

# Long cloth pools on the floor instead of passing through it.
static func keep_above(lines:Array,shift:Vector3)->void:
	for i in ROWS+1:
		lines[0][i].y+=maxf(0.,.012-shift.y-lines[0][i].y+absf(lines[1][i].y))

static func part_of(asset:Dictionary,variant:String)->Array:
	for parts in asset.variants[variant].values():
		for p in parts:
			if p[0]=="cloth":return p
	return []

# Pose one held piece. Neighbouring modes blend point by point.
static func pose(item:MeshInstance3D,rig:Skeleton3D,size:float,shift:Vector3,prop:Dictionary,frame:float,texture:Callable):
	var rows:Array=prop.cloth
	var a:Array=rows[0]
	var b:Array=a
	for r in rows:
		if r[0]<=frame:
			a=r
			b=r
		else:
			b=r
			break
	var w:=smoothstep(0.,1.,clampf((frame-a[0])/maxf(1.,b[0]-a[0]),0.,1.))
	var part:Array=item.get_meta("cloth_part",[])
	var key:String=prop.asset+"|"+prop.variant
	if item.get_meta("cloth_key","")!=key:
		part=part_of(load("res://prop_library.gd").assets[prop.asset],prop.variant)
		item.set_meta("cloth_key",key)
		item.set_meta("cloth_part",part)
		item.set_meta("cloth_look",material(part,texture.call()))
		item.mesh=ArrayMesh.new()
		item.extra_cull_margin=.3
	var dims:=Vector2(part[12].size[0],part[12].size[1])
	if a[1]=="heap" or b[1]=="heap":
		# A heap is not a strip, so blend the finished points. Flights run at an even pace.
		if a[1]==b[1]:w=clampf((frame-a[0])/maxf(1.,b[0]-a[0]),0.,1.)
		var points:=shape(rig,size,shift,a,part)
		if w>0:
			var next:=shape(rig,size,shift,b,part)
			for i in points.size():points[i]=points[i].lerp(next[i],w)
		item.transform=Transform3D.IDENTITY
		item.mesh.clear_surfaces()
		item.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface(points,part[12].get("rect",[]),part[12].get("cut",false)))
		item.mesh.surface_set_material(0,item.get_meta("cloth_look"))
		return
	var first:=arrange(rig,size,shift,a,dims)
	var values:=[a[10],a[11]]
	if w>0:
		var second:=arrange(rig,size,shift,b,dims)
		for i in ROWS+1:
			first[0][i]=first[0][i].lerp(second[0][i],w)
			first[1][i]=first[1][i].lerp(second[1][i],w)
		values=[lerpf(a[10],b[10],w),lerpf(a[11],b[11],w)]
	keep_above(first,shift)
	item.transform=Transform3D.IDENTITY
	item.mesh.clear_surfaces()
	item.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,build(first[0],first[1],dims.x,values[0],values[1],true,part[12].get("rect",[]),part[12].get("cut",false)))
	item.mesh.surface_set_material(0,item.get_meta("cloth_look"))
