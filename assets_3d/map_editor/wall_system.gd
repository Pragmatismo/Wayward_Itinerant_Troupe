extends RefCounted

const Catalog=preload("res://wall_kit/catalog.gd")
const Curtains=preload("res://wall_kit/curtains.gd")
const Windows=preload("res://wall_kit/windows.gd")
const Shutter=preload("res://wall_kit/shutter.gd")
const Boundaries=preload("res://wall_kit/boundaries.gd")
const HEIGHTS=Catalog.HEIGHTS
const STYLES=Catalog.STYLES
const ITEMS=Catalog.ITEMS
const GROUPS=Catalog.GROUPS
const shader=preload("res://wall_kit/finish.gdshader")
static var materials:={}
static func pts(f:Dictionary)->PackedVector2Array:
	return [Vector2(f.points[0][0],f.points[0][1]),Vector2(f.points[1][0],f.points[1][1])]
static func init_wall(f:Dictionary):
	f.faces={"A":{"base":"Unfinished","blocks":{}},"B":{"base":"Unfinished","blocks":{}}}
	f.inserts=[]
static func finish(f:Dictionary,side:String,u:float)->String:
	if f.has("boundary"):return f.finish
	var key:=str(floori(maxf(0,u)))
	for part in f.faces[side].get("parts",{}).get(key,[]):
		if u-int(key)<=part[1]:return part[2]
	return f.faces[side].blocks.get(key,f.faces[side].base)

# The run of one face between the walls that join it, around a point along it.
static func stretch(f:Dictionary,side:String,u:float,features:Array)->Vector2:
	var p:=pts(f)
	var run:=Vector2(0,p[0].distance_to(p[1]))
	for join in joints(f,features):
		if behind(p,side,join[0]):continue
		var along:=p[0].distance_to(join[1])
		if along<=u:run.x=maxf(run.x,along)
		else:run.y=minf(run.y,along)
	return run

# Whole metres are blocks. One that is only partly covered is kept as pieces: from, to, finish.
static func paint(f:Dictionary,side:String,style:String,from:float,to:float):
	var p:=pts(f)
	if to>=p[0].distance_to(p[1])-.0001:to=ceilf(to-.0001)
	var face:Dictionary=f.faces[side]
	for n in range(floori(from+.0001),ceili(to-.0001)):
		var key:=str(n)
		var a:=snappedf(clampf(from-n,0,1),.0001)
		var b:=snappedf(clampf(to-n,0,1),.0001)
		var pieces:=[]
		for old in face.get("parts",{}).get(key,[[0.,1.,face.blocks.get(key,face.base)]]):
			if old[0]<a:pieces.append([old[0],minf(old[1],a),old[2]])
			if old[1]>b:pieces.append([maxf(old[0],b),old[1],old[2]])
		pieces.append([a,b,style])
		pieces.sort_custom(func(x,y):return x[0]<y[0])
		var joined:=[]
		for piece in pieces:
			if joined and joined[-1][2]==piece[2]:joined[-1][1]=piece[1]
			else:joined.append(piece)
		if face.has("parts"):
			face.parts.erase(key)
			if face.parts.is_empty():face.erase("parts")
		face.blocks.erase(key)
		if joined.size()>1:
			if not face.has("parts"):face.parts={}
			face.parts[key]=joined
		elif joined[0][2]!=face.base:face.blocks[key]=joined[0][2]
static func material(style:String,is_face:bool)->Material:
	var key:=style+str(is_face)
	if not materials.has(key) and style in Catalog.FINISHES.Hedge:
		materials[key]=Boundaries.hedge(style,is_face)
	if not materials.has(key):
		var m:=ShaderMaterial.new()
		m.shader=shader
		var spec:Array=STYLES.get(style,STYLES.Unfinished)
		m.set_shader_parameter("pattern",spec[2])
		m.set_shader_parameter("base",Color(spec[0]))
		m.set_shader_parameter("accent",Color(spec[1]))
		m.set_shader_parameter("face",is_face)
		materials[key]=m
	return materials[key]

static func joints(f:Dictionary,features:Array)->Array:
	var p:=pts(f)
	var out:=[]
	for other in features:
		if other.kind!="Wall" or other.id==f.id:continue
		var q:=pts(other)
		var hit=Geometry2D.segment_intersects_segment(p[0],p[1],q[0],q[1])
		if hit==null:
			for v in p:
				if v.distance_to(Geometry2D.get_closest_point_to_segment(v,q[0],q[1]))<.001:hit=v
		if hit!=null:out.append([other,hit])
	return out

static func sync_move(doc:Dictionary,f:Dictionary,from:PackedVector2Array,to:PackedVector2Array)->bool:
	# Endpoints at a shared node follow it. Branches anchored mid-run keep their fraction along the host.
	var edits:=[]
	for other in doc.features:
		if other.kind!="Wall" or other.id==f.id:continue
		var q:=pts(other)
		var moved:=false
		for i in 2:
			var on:=Geometry2D.get_closest_point_to_segment(q[i],from[0],from[1])
			if on.distance_to(q[i])<.001:
				q[i]=to[0].lerp(to[1],from[0].distance_to(on)/from[0].distance_to(from[1]))
				moved=true
		if moved:
			if q[0].distance_to(q[1])<.02:return false
			edits.append([other,q])
	var old:={}
	for edit in edits+[[f,to]]:
		var wall:Dictionary=edit[0]
		old[wall.id]=wall.points
		var q:PackedVector2Array=edit[1]
		wall.points=[[q[0].x,q[0].y],[q[1].x,q[1].y]]
	if layout_conflict(doc.features,old.keys())!="":
		for wall in doc.features:
			if old.has(wall.id):wall.points=old[wall.id]
		return false
	return true

static func spans_overlap(a:Dictionary,b:Dictionary)->bool:
	var p:=pts(a)
	var q:=pts(b)
	var axis:=p[0].direction_to(p[1])
	if absf(axis.cross(q[0]-p[0]))>.001 or absf(axis.cross(q[1]-p[0]))>.001:return false
	var u:=axis.dot(q[0]-p[0])
	var v:=axis.dot(q[1]-p[0])
	return minf(p[0].distance_to(p[1]),maxf(u,v))-maxf(0,minf(u,v))>.001

static func layout_conflict(features:Array,changed:Array)->String:
	for f in features:
		if f.kind!="Wall":continue
		if f.id in changed:
			for other in features:
				if other.kind=="Wall" and other.id!=f.id and spans_overlap(f,other):return "Walls overlap"
		for it in f.inserts:
			var reason:=valid_insert(f,it,features)
			if reason!="":return it.asset+" · "+reason
	return ""

static func dimensions(it:Dictionary)->Array:
	var spec:Array=ITEMS[it.asset]
	if spec.size()>4 and spec[4].has(it.get("variant","")):
		var size:Array=spec[4][it.variant]
		return [spec[0],size[0],size[1],spec[3]]
	return spec

static func fitting_appearance(it:Dictionary)->String:
	var model:String=ITEMS[it.asset][0]
	return preload("res://catalog.gd").appearance({
		"model":model,"variant":it.get("variant",""),"state":it.get("state","")})

# Does another wall stay clear of this face? Then it cannot be in the way of anything hung there.
static func behind(p:PackedVector2Array,side:String,other:Dictionary)->bool:
	var out:=p[0].direction_to(p[1]).orthogonal()*(-1. if side=="A" else 1.)
	for v in pts(other):if out.dot(v-p[0])>.001:return false
	return true

static func valid_insert(f:Dictionary,it:Dictionary,others:Array)->String:
	if f.get("cubicle",false):
		if it.asset!="Cubicle door" and it.asset not in GROUPS["Wall items"]:return "Choose a cubicle door or a mounted item"
		if it.y<Catalog.ITEMS["Cubicle door"][3]:return "Below the bottom of the divider"
	elif it.asset=="Cubicle door":return "Place this door on a cubicle divider"
	if f.get("boundary") in ["Hedge","Picket fence","Timber screen"]:return "This boundary cannot take fittings"
	if f.get("boundary")=="Chain-link":
		if it.asset!="Chain-link gate":return "Use a chain-link gate on fencing"
		if f.height<2.1 or it.y!=0:return "The gate needs a fence at least 2.1 m tall and a base of zero"
	elif it.asset=="Chain-link gate":return "Place the gate on a chain-link fence"
	var spec:Array=dimensions(it)
	var left:float=it.u-spec[1]/2
	var right:float=it.u+spec[1]/2
	var p:=pts(f)
	if left<0 or right>p[0].distance_to(p[1])+.0001 or it.y<0 or it.y+spec[2]>f.height+.0001:return "Outside wall bounds"
	for join in joints(f,others):
		if it.asset in GROUPS["Wall items"] and behind(p,it.side,join[0]):continue
		var along:=p[0].distance_to(join[1])
		if along>=left-join[0].width/2 and along<=right+join[0].width/2:return "Too close to a junction"
	for other in f.inserts:
		if other.id==it.id:continue
		if it.asset in GROUPS["Wall items"] and other.asset in GROUPS["Wall items"] and it.side!=other.side:continue
		var dim:Array=dimensions(other)
		if absf(other.u-it.u)<(spec[1]+dim[1])/2-.0001 and it.y<other.y+dim[2]-.0001 and it.y+spec[2]>other.y+.0001:return "Overlaps another fitting"
	return ""

static func footprint(f:Dictionary,h:float,neighbors:Array)->PackedVector2Array:
	var p:=pts(f)
	var dir:=p[0].direction_to(p[1])
	var n:=Vector2(-dir.y,dir.x)
	var points:=PackedVector2Array()
	for pair in [[0,1],[1,1],[1,-1],[0,-1]]:
		var end:int=pair[0]
		var side:int=pair[1]
		var corner:Vector2=p[end]+n*f.width*.5*side
		var inward:=dir if end==0 else -dir
		var turn_sign:=side if end==0 else -side
		var nearest_angle:=TAU
		var rays:=0
		var original_corner:=corner
		for join in neighbors:
			var other:Dictionary=join[0]
			if other.get("cubicle",false) and h<Catalog.ITEMS["Cubicle door"][3]:continue
			if other.height<=h or p[end].distance_to(join[1])>.001:continue
			var q:=pts(other)
			var which:=0 if q[0].distance_to(p[end])<.001 else 1
			if q[which].distance_to(p[end])>.001:continue
			var ray:=q[which].direction_to(q[1-which])
			var angle:=fposmod(inward.angle_to(ray)*turn_sign,TAU)
			rays+=1
			if angle>=nearest_angle:continue
			nearest_angle=angle
			var normal:=Vector2(-ray.y,ray.x)*(-turn_sign)
			var vertex=Geometry2D.line_intersects_line(original_corner,dir,p[end]+normal*other.width*.5,ray)
			corner=vertex if vertex!=null and vertex.distance_to(p[end])<4*maxf(other.width,f.width) else original_corner
		points.append(corner)
		if rays>1 and ((end==1 and side==1) or (end==0 and side==-1)):points.append(p[end])
	return points

static func interval(a:Vector2,b:Vector2,lo:float,hi:float,radius:float)->PackedVector2Array:
	var d:=a.direction_to(b)
	var n:=Vector2(-d.y,d.x)*radius
	return [a+d*lo+n,a+d*hi+n,a+d*hi-n,a+d*lo-n]

static func triangle(batches:Dictionary,style:String,face:bool,a:Vector3,b:Vector3,c:Vector3,normal:Vector3,origin:Vector2,dir:Vector2):
	var mat:=material(style,face)
	if not batches.has(mat):
		var builder:=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		builder.set_material(mat)
		batches[mat]=builder
	var st:SurfaceTool=batches[mat]
	var vertices:=[a,b,c] if (b-a).cross(c-a).dot(normal)<0 else [a,c,b]
	for v:Vector3 in vertices:
		var xy:=Vector2(v.x,v.z)
		st.set_normal(normal)
		st.set_uv(Vector2((xy-origin).dot(dir),v.y) if face else xy)
		st.add_vertex(v)

static func prism(batches:Dictionary,poly:PackedVector2Array,bottom:float,top:float,origin:Vector2,dir:Vector2,front:String,back:String):
	var tris:=Geometry2D.triangulate_polygon(poly)
	if tris.is_empty():return
	var winding:=1.0 if Geometry2D.is_polygon_clockwise(poly) else -1.0
	for i in range(0,tris.size(),3):
		for y in [bottom,top]:
			var v:=[]
			for k in 3:v.append(Vector3(poly[tris[i+k]].x,y,poly[tris[i+k]].y))
			triangle(batches,front,false,v[0],v[1],v[2],Vector3.UP if y==top else Vector3.DOWN,origin,dir)
	for i in poly.size():
		var a:=poly[i]
		var b:=poly[(i+1)%poly.size()]
		var n:Vector2=Vector2(-(b-a).y,(b-a).x).normalized()*winding
		var normal:=Vector3(n.x,0,n.y)
		var style:=front if dir.cross(n)>0 else back
		var v:=Vector3(a.x,bottom,a.y)
		var w:=Vector3(b.x,bottom,b.y)
		var rise:=Vector3.UP*(top-bottom)
		triangle(batches,style,true,v,w,w+rise,normal,origin,dir)
		triangle(batches,style,true,v,w+rise,v+rise,normal,origin,dir)

static func render(view,f:Dictionary,features:Array):
	var p:=pts(f)
	var dir:=p[0].direction_to(p[1])
	var length:=p[0].distance_to(p[1])
	if f.get("boundary")=="Chain-link":
		Boundaries.fence(view,f,p)
		return
	if f.get("boundary")=="Picket fence":
		Boundaries.pickets(view,f,p)
		return
	if f.get("boundary")=="Timber screen":
		Boundaries.screen(view,f,p)
		return
	if f.get("boundary")=="Hedge":Boundaries.foliage(view,f,p)
	var neighbors:=joints(f,features).filter(func(j):return j[0].get("boundary") not in ["Chain-link","Picket fence","Timber screen"])
	var xs:=[0.,length]
	var ys:=[0.,f.height]
	var raised:bool=f.get("cubicle",false)
	var gap:float=Catalog.ITEMS["Cubicle door"][3]
	if raised:
		ys.append(gap)
		Boundaries.cubicle_supports(view,f,p)
	for side in ["A","B"]:
		for key in f.faces[side].blocks:
			for x in [float(key),float(key)+1]:
				if x>0 and x<length and not xs.has(x):xs.append(x)
		var parts:Dictionary=f.faces[side].get("parts",{})
		for key in parts:
			for x in [float(key)]+parts[key].map(func(part):return float(key)+part[1]):
				if x>0 and x<length and not xs.has(x):xs.append(x)
	for join in neighbors:
		if join[0].get("cubicle",false) and f.height>gap and not ys.has(gap):ys.append(gap)
		var h:float=join[0].height
		if h>0 and h<f.height and not ys.has(h):ys.append(h)
	var holes:=[]
	for it in f.inserts:
		if valid_insert(f,it,features)!="":continue
		var dim:Array=dimensions(it)
		if it.asset in GROUPS["Wall items"] and not view.show_wall_items:continue
		if it.asset not in GROUPS["Wall items"]:
			var r:=Rect2(it.u-dim[1]/2,it.y,dim[1],dim[2])
			holes.append(r)
			for x in [r.position.x,r.end.x]:
				if not xs.has(x):xs.append(x)
			for y in [r.position.y,r.end.y]:
				if not ys.has(y):ys.append(y)
		render_insert(view,f,it)
	xs.sort()
	ys.sort()
	var batches:={}
	for j in range(ys.size()-1):
		var mid:float=(ys[j]+ys[j+1])/2
		if raised and mid<gap:continue
		var outline:=footprint(f,mid,neighbors)
		var domains:=[outline]
		for join in neighbors:
			var other:Dictionary=join[0]
			if other.height<=mid or (other.get("cubicle",false) and mid<gap):continue
			var q:=pts(other)
			var own_end:=minf(p[0].distance_to(join[1]),p[1].distance_to(join[1]))<.001
			var other_end:=minf(q[0].distance_to(join[1]),q[1].distance_to(join[1]))<.001
			if other_end or (not own_end and f.id<other.id):continue
			var cut:=interval(q[0],q[1],0,q[0].distance_to(q[1]),other.width/2)
			var remain:=[]
			for polygon in domains:remain.append_array(Geometry2D.clip_polygons(polygon,cut))
			domains=remain
		for i in range(xs.size()-1):
			var u:float=(xs[i]+xs[i+1])/2
			var skip:=false
			for hole in holes:
				if hole.has_point(Vector2(u,mid)):skip=true
			if skip:continue
			var span:=interval(p[0],p[1],xs[i]-(10*f.width if i==0 else 0),xs[i+1]+(10*f.width if i==xs.size()-2 else 0),f.width*10)
			for polygon in domains:
				for piece in Geometry2D.intersect_polygons(polygon,span):
					prism(batches,piece,ys[j],ys[j+1],p[0],dir,finish(f,"A",u),finish(f,"B",u))
	var mesh:=ArrayMesh.new()
	for builder in batches.values():builder.commit(mesh)
	if mesh.get_surface_count()>0:
		view.instance_mesh(mesh,Vector3.ZERO,Vector3.ONE)
		if view.editing:return
		var body:=StaticBody3D.new()
		var col:=CollisionShape3D.new()
		var shape:=mesh.create_trimesh_shape()
		shape.backface_collision=true
		col.shape=shape
		body.add_child(col)
		view.add_child(body)

# The box uses the fitting's local axes. Positive Z projects out of the host face.
static var mounted_boxes:={}
static func fitting_box(f:Dictionary,it:Dictionary)->AABB:
	var dim:Array=dimensions(it)
	if it.asset not in GROUPS["Wall items"]:
		return AABB(Vector3(-dim[1]/2,0,-f.width*.55),Vector3(dim[1],dim[2],f.width*1.1))
	var asset:String="hooks_clothes" if it.asset=="Coat hooks" and it.get("occupied",false) else dim[0]
	var library=preload("res://catalog.gd")
	if library.entries.get(asset,{}).has("variants"):
		return library.mesh(fitting_appearance(it)).get_aabb()
	if not mounted_boxes.has(asset):
		var node:Node3D=load("res://wall_kit/"+asset+".tscn").instantiate()
		var box:=AABB()
		for child in node.get_children():
			if child is MeshInstance3D:
				var part:AABB=child.transform*child.get_aabb()
				box=part if not box.has_volume() else box.merge(part)
		node.free()
		mounted_boxes[asset]=box
	return mounted_boxes[asset]

static func fitting_transform(f:Dictionary,it:Dictionary)->Transform3D:
	var p:=pts(f)
	var dir:=p[0].direction_to(p[1])
	var n:=Vector2(-dir.y,dir.x)
	var mounted:bool=it.asset in GROUPS["Wall items"]
	var at:Vector2=p[0]+dir*it.u
	var side:float=1 if it.side=="A" else -1
	if mounted:at+=n*f.width*.5*side
	return Transform3D(Basis(Vector3.UP,-dir.angle()+(PI if side<0 else 0.)),Vector3(at.x,it.y,at.y))

static func fitting_model(view,f:Dictionary,it:Dictionary)->Node3D:
	var dim:Array=dimensions(it)
	var mounted:bool=it.asset in GROUPS["Wall items"]
	var scene:String="hooks_clothes" if it.asset=="Coat hooks" and it.get("occupied",false) else dim[0]
	var node:Node3D
	var library=preload("res://catalog.gd")
	if it.asset in Catalog.SHUTTERS:node=Shutter.build(dim)
	elif it.asset in Catalog.CURTAINS:node=Curtains.build(f,it,dim)
	elif scene=="cubicle_door":node=Boundaries.cubicle_door()
	elif library.entries.get(scene,{}).has("variants"):
		var fixture:=MeshInstance3D.new()
		var appearance:=fitting_appearance(it)
		fixture.mesh=library.mesh(appearance)
		if mounted:fixture.set_meta("mounted_kit",appearance)
		if scene=="dance_lights" and appearance.ends_with("|On") and view.detail==2:
			for i in 3:
				var light:=OmniLight3D.new()
				light.light_color=Color(["ff4969","58ffb8","6467ff"][i])
				light.position=Vector3((i-1)*.47,-.13,.48)
				light.light_energy=.64
				light.omni_range=1.65
				fixture.add_child(light)
		if scene=="picture_frame" and it.has("photo"):view.photos.apply(fixture,it.photo)
		node=fixture
	else:node=load("res://wall_kit/"+scene+".tscn").instantiate()
	node.transform=fitting_transform(f,it)
	node.set_meta("fitting_id",it.id)
	if not mounted:
		for frame in node.get_children():
			if frame is MeshInstance3D:
				frame.position.z*=f.width/.2
				frame.scale.z=f.width/.2
	if it.asset in Catalog.OPENING:Windows.pose(node,float(it.open),it.get("reverse_swing",false))
	return node

static func render_insert(view,f:Dictionary,it:Dictionary):
	var node:=fitting_model(view,f,it)
	var dim:=dimensions(it)
	var mounted:bool=it.asset in GROUPS["Wall items"]
	view.add_child(node)
	if it.asset in GROUPS.Doors:
		view.register_door(node,it,dim)
	if it.asset in Catalog.CURTAINS and not view.editing:
		view.openings.append(Curtains.register(node,it,dim))
	if it.asset in Catalog.OPENING and not view.editing:
		view.openings.append(Windows.register(node,it,dim))
		view.pose_door(view.openings[-1],float(it.open))
	if mounted:
		var depth:=.27 if it.asset=="Empty bookshelf" else (.13 if it.asset=="Coat hooks" else .035)
		if node is MeshInstance3D:
			var bounds:AABB=node.get_aabb()
			view.collision(bounds.size,node.to_global(bounds.get_center()),node.rotation.y)
		else:view.collision(Vector3(dim[1],dim[2],depth),node.to_global(Vector3(0,dim[2]/2,depth/2)),node.rotation.y)
	else:
		for part in node.get_children():
			if part is MeshInstance3D:
				var tr:Transform3D=part.global_transform
				view.collision(part.mesh.size*tr.basis.get_scale().abs(),tr.origin,node.rotation.y)
