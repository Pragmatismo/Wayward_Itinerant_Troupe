extends RefCounted
## Bending props: a whip's lash and a bow with its string.
## The kit part holds the shape at rest. A prop in a CAJ may add a "flex" track
## to move it. This is posed geometry, not a simulation, so it seeks and loops
## like every other track. The map editor's copy comes from tools/build.py --sync.
##
## lash  row [frame, x1,y1,z1, x2,y2,z2, ...]  points on the stage in metres,
##       starting where the lash leaves the handle
## bow   row [frame, draw, arrow]  draw 0-1 pulls the string to the right palm,
##       arrow 1 shows an arrow on the string
const SHAPES=["lash","bow"]
const REST=[[.13,0.],[.30,-.022],[.46,-.085],[.58,-.150],[.655,-.168],[.70,-.150]]
const DRAWN=[[.13,0.],[.29,-.045],[.43,-.150],[.53,-.250],[.585,-.305],[.625,-.315]]
const NOCK=Vector3(0,.022,-.166)
const SHELF=Vector3(.012,.022,.0)
const ARROW=.74

static func has(parts:Array)->bool:
	return parts.any(func(p):return p[0] in SHAPES)

static func part_of(kit:Dictionary,variant:String)->Array:
	for parts in kit.variants.get(variant,{}).values():
		for p in parts:
			if p[0] in SHAPES:return p
	return []

static func check(part:Array,rows,frames)->String:
	if part.is_empty():return "This prop does not bend."
	if not rows is Array or rows.is_empty():return "Expected flex keys."
	var width:int=3 if part[0]=="bow" else (rows[0].size() if rows[0] is Array else 0)
	if part[0]=="lash" and (width<10 or width>61 or (width-1)%3):return "A lash needs 3 to 20 points."
	var last=-1
	for r in rows:
		if not r is Array or r.size()!=width:return "Flex rows must have equal lengths."
		for v in r:
			if not (v is float or v is int) or not is_finite(v) or absf(v)>3600:return "Invalid flex value."
		if int(r[0])!=r[0] or r[0]<=last or r[0]>=frames:return "Flex frames must increase within the clip."
		if part[0]=="bow" and (r[1]<0 or r[1]>1 or r[2]<0 or r[2]>1):return "Bow values go from 0 to 1."
		last=int(r[0])
	return "" if rows[0][0]==0 else "A flex track starts at frame zero."

static func sample(rows:Array,frame:float)->Array:
	var i:=0
	while i<rows.size()-1 and rows[i+1][0]<=frame:i+=1
	var a:Array=rows[i]
	var b:Array=rows[mini(i+1,rows.size()-1)]
	var out:=a.duplicate()
	if b[0]>a[0]:
		var w:=clampf((frame-a[0])/(b[0]-a[0]),0.,1.)
		for k in range(1,a.size()):out[k]=lerpf(a[k],b[k],w)
	return out

static func paint(colour:String,rough:=.7)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(colour)
	m.roughness=rough
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

# Sweep an oval along a line. Sizes are half extents [across, through] per point.
static func tube(mesh:ArrayMesh,line:PackedVector3Array,sizes:Array,mat:Material,sides:=8,across:=Vector3.ZERO)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x:=across
	for i in line.size():
		var d:=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
		if d==Vector3.ZERO:d=Vector3.UP
		if across==Vector3.ZERO:
			# Carry the frame along so a curling lash never twists shut.
			x=x.slide(d)
			if x.length()<.01:x=d.cross(Vector3.UP if absf(d.y)<.9 else Vector3.RIGHT)
			x=x.normalized()
		var y:=d.cross(x).normalized()
		for k in sides:
			var a:=TAU*k/sides
			st.set_normal((x*cos(a)/sizes[i][0]+y*sin(a)/sizes[i][1]).normalized())
			st.add_vertex(line[i]+x*cos(a)*sizes[i][0]+y*sin(a)*sizes[i][1])
	for i in line.size()-1:
		for k in sides:
			var n:=(k+1)%sides
			for q in [[i,k],[i+1,k],[i+1,n],[i,k],[i+1,n],[i,n]]:st.add_index(q[0]*sides+q[1])
	st.set_material(mat)
	st.commit(mesh)

static func curve(points:Array,steps:int)->PackedVector3Array:
	var out:=PackedVector3Array()
	for i in points.size()-1:
		var a:Vector3=points[maxi(i-1,0)]
		var d:Vector3=points[mini(i+2,points.size()-1)]
		for k in steps:out.append(points[i].cubic_interpolate(points[i+1],a,d,float(k)/steps))
	out.append(points[-1])
	return out

static func lash(mesh:ArrayMesh,part:Array,points:Array)->void:
	var line:=curve(points,maxi(3,40/points.size()))
	var sizes:=[]
	var o:Dictionary=part[12]
	for i in line.size():
		var r:=lerpf(o.radius,o.tip,pow(float(i)/(line.size()-1),.8))
		sizes.append([r,r])
	tube(mesh,line,sizes,paint(part[1],.55),7)
	# A bright cracker finishes the thong.
	var n:=line.size()
	tube(mesh,line.slice(n-4),[[.004,.004],[.006,.006],[.006,.006],[.002,.002]],paint(o.get("cracker","f3ead0"),.9),6)

# The part's position is the middle of the grip. The string sits behind it, at -Z.
static func bow(mesh:ArrayMesh,part:Array,draw:float,nock:Vector3,arrow:bool)->void:
	var o:Dictionary=part[12]
	var grip:=Vector3(part[2],part[3],part[4])
	var limbs:=paint(part[1],.45)
	var tips:=[]
	for s in [1.,-1.]:
		var pts:=[]
		for i in REST.size():
			var q:=Vector2(REST[i][0],REST[i][1]).lerp(Vector2(DRAWN[i][0],DRAWN[i][1]),draw)
			pts.append(grip+Vector3(0,q.x*s,q.y))
		var line:=curve(pts,4)
		var sizes:=[]
		for i in line.size():
			var t:=float(i)/(line.size()-1)
			sizes.append([lerpf(.021,.008,t),lerpf(.010,.005,t)])
		tube(mesh,line,sizes,limbs,8,Vector3.RIGHT)
		tips.append(pts[-1])
	var cord:=paint(o.get("string","f3ead0"),.9)
	tube(mesh,PackedVector3Array([tips[0],nock,tips[1]]),[[.0022,.0022],[.0032,.0032],[.0022,.0022]],cord,5,Vector3.RIGHT)
	if arrow:
		var d:=(grip+SHELF-nock).normalized()
		add_arrow(mesh,nock,d,o)

static func add_arrow(mesh:ArrayMesh,at:Vector3,d:Vector3,o:Dictionary)->void:
	tube(mesh,PackedVector3Array([at,at+d*(ARROW-.05)]),[[.0045,.0045],[.0045,.0045]],paint(o.get("shaft","d9b98a")),6)
	tube(mesh,PackedVector3Array([at+d*(ARROW-.055),at+d*(ARROW-.035),at+d*ARROW]),[[.006,.006],[.0075,.0075],[.0008,.0008]],paint("8d979a",.35),6)
	var side:=d.cross(Vector3.UP).normalized()
	for i in 3:
		var out:=side.rotated(d,TAU*i/3.+PI/2.)
		var flat:=d.cross(out)
		tube(mesh,PackedVector3Array([at+d*.02+out*.013,at+d*.06+out*.017,at+d*.12+out*.006]),[[.013,.0009],[.013,.0009],[.004,.0009]],paint(o.get("fletch","e85c44") if i else "f3ead0",.9),6,out)

static func points_of(values:Array)->Array:
	var out:=[]
	for i in range(0,values.size()-2,3):out.append(Vector3(values[i],values[i+1],values[i+2]))
	return out

# The resting shape, for the map, the bag and the hand.
static func add(mesh:ArrayMesh,part:Array)->void:
	if part[0]=="bow":bow(mesh,part,0.,Vector3(part[2],part[3],part[4])+NOCK,false)
	else:lash(mesh,part,part[12].points.map(func(p):return Vector3(p[0],p[1],p[2])))

# Called after the prop itself has been placed for this frame.
static func pose(item:MeshInstance3D,rig:Skeleton3D,size:float,shift:Vector3,part:Array,rows:Array,frame:float)->void:
	var child:MeshInstance3D=item.get_node_or_null("Flex")
	if not child:
		child=MeshInstance3D.new()
		child.name="Flex"
		item.add_child(child)
	var row:=sample(rows,frame)
	var into:=item.transform.affine_inverse()
	var mesh:=ArrayMesh.new()
	if part[0]=="bow":
		var palm:Vector3=into*load("res://attachments.gd").socket(rig,"hand_R",size).origin
		# Fingers hook the string slightly ahead of the palm.
		var amount:=smoothstep(0.,.12,float(row[1]))
		# Shoulder heights differ between bodies. Keep the arrow close to level with the bow.
		palm.x=lerpf(palm.x,part[2]+SHELF.x,.6*amount)
		palm.y=lerpf(palm.y,part[3]+SHELF.y,.6*amount)
		var ready:=Vector3(part[2],part[3],part[4])+NOCK
		var nock:=ready.lerp(palm+Vector3(0,0,.02),amount)
		var pull:=clampf((ready.z-nock.z)/.50,0.,1.)
		bow(mesh,part,pull,nock,row[2]>.5)
	else:
		var points:=points_of(row.slice(1))
		var o=part[12].start
		var start:=item.transform*Vector3(o[0],o[1],o[2])
		var off:Vector3=start-(points[0]-shift)
		for i in points.size():
			# Taller and shorter hands move the root of the lash. The far end keeps its path.
			var p:Vector3=points[i]-shift+off*pow(1.-float(i)/(points.size()-1),1.6)
			p.y=maxf(p.y,.008-shift.y)
			points[i]=into*p
		lash(mesh,part,points)
	child.mesh=mesh

static func clear(item:MeshInstance3D)->void:
	var child:=item.get_node_or_null("Flex")
	if child:
		item.remove_child(child)
		child.queue_free()
