extends RefCounted
const Plan=preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
static var faces:={}
static var trees:={}
static var lifted:=false   # can anything overhead be got hold of just now?
static func support(doc:Dictionary, carried:Dictionary, at:Vector2,ceiling:=INF)->float:
	var highest:=preload("res://landscape.gd").support(doc,at)
	for f in doc.features:
		if f.kind=="Wall":
			var hit=shelf_hit(f,Vector3(at.x,minf(f.height+.001,ceiling),at.y),Vector3.DOWN)
			if hit!=null:highest=maxf(highest,hit.y)
			continue
		if f.kind!="Object" or f.id==carried.id or not Plan.footprint(f).has_point(at):continue
		if f.width*f.depth<carried.width*carried.depth:continue
		var top:float=f.get("elevation",0)+f.height+1
		var hit=surface_hit(f,Vector3(at.x,top,at.y),Vector3.DOWN,true)
		if hit!=null and hit.y<=ceiling:highest=maxf(highest,hit.y)
	return highest

# Shared by the camera picker and vertical support query so both use the same geometry.
static func surface_hit(f:Dictionary,start:Vector3,direction:Vector3,furnishing:=false)->Variant:
	if not lifted and Cat.overhead(f):return null
	var centre:=Plan.points(f)[0]
	var origin:=Vector3(centre.x,f.get("elevation",0),centre.y)
	var bounds:=AABB(Vector3(-f.width/2,0,-f.depth/2),Vector3(f.width,f.height,f.depth))
	var offset:=start-origin
	if bounds.grow(.0001).intersects_ray(offset,direction)==null:return null
	var model_id:=Cat.appearance(f)
	if not faces.has(model_id):
		var mesh:=Cat.mesh(model_id)
		if mesh==null:
			var hit=bounds.intersects_ray(offset,direction)
			return null if hit==null else origin+hit
		faces[model_id]=mesh.get_faces()
	var angle:=deg_to_rad(f.get("rotation",0))
	var local:=offset.rotated(Vector3.UP,-angle)
	var ray:=direction.rotated(Vector3.UP,-angle)
	var vertices:PackedVector3Array=faces[model_id]
	# Aim through the canopy while furnishing, but keep the roof selectable.
	var under_roof:bool=furnishing and Cat.entries.get(f.get("model",""),{}).has("walk_boxes")
	var distance:=INF
	if not under_roof:
		if not trees.has(model_id):trees[model_id]=Cat.mesh(model_id).generate_triangle_mesh()
		if trees[model_id]:
			var near:Dictionary=trees[model_id].intersect_ray(local,ray)
			return null if near.is_empty() else start+direction*local.distance_to(near.position)
	for i in range(0,vertices.size(),3):
		var hit=Geometry3D.ray_intersects_triangle(local,ray,vertices[i],vertices[i+1],vertices[i+2])
		if hit!=null and (not under_roof or hit.y<=1.85):distance=minf(distance,local.distance_to(hit))
	return null if is_inf(distance) else start+direction*distance

# Use the top faces of the authored Shelf boards in their mounted coordinate frame.
static var boards:Array[AABB]=[]
static func shelf_hit(wall:Dictionary,start:Vector3,ray:Vector3)->Variant:
	var nearest:=INF
	for fitting in wall.inserts:
		if fitting.asset!="Empty bookshelf":continue
		if boards.is_empty():
			var model:=preload("res://wall_kit/empty_bookshelf.tscn").instantiate()
			for part in model.get_children():
				if str(part.name).begins_with("Shelf"):
					boards.append(part.transform*part.get_aabb())
			model.free()
		var ends:=Plan.points(wall)
		var axis:=ends[0].direction_to(ends[1])
		var sign_side:=1 if fitting.side=="A" else -1
		var front:=Vector2(-axis.y,axis.x)*sign_side
		var origin:Vector2=ends[0]+axis*fitting.u+front*wall.width*.5
		for board in boards:
			var t:float=(fitting.y+board.end.y-start.y)/ray.y
			if t<0 or t>=nearest:continue
			var hit:=start+ray*t
			var offset:=Vector2(hit.x,hit.z)-origin
			var x:=offset.dot(axis)*sign_side
			var z:=offset.dot(front)
			if x>=board.position.x and x<=board.end.x and z>=board.position.z and z<=board.end.z:nearest=t
	return null if is_inf(nearest) else start+ray*nearest

# Each straight is 2 m long with a .765 m worktop. Its back corner is the arc centre.
static func bar_joint(doc:Dictionary,f:Dictionary,aim:Vector2)->bool:
	var model:String=f.get("model","")
	if model not in ["bar_corner","bar_counter"]:return false
	var reach:=1.0+.765/2
	var nearest:=.45
	var joint:={}
	for other in doc.features:
		if other.id==f.id or other.get("model") not in ["bar_counter","bar_corner"]:continue
		var yaw:float=other.get("rotation",0)
		var origin:Vector2=Plan.points(other)[0]
		var sockets:=[]
		if other.model=="bar_corner":
			if model=="bar_counter":sockets=[[Vector2(-reach,0),0],[Vector2(0,-reach),90]]
		elif model=="bar_corner":
			sockets=[[Vector2(reach,0),0],[Vector2(-reach,0),-90]]
		else:
			sockets=[[Vector2(reach,-reach),90],[Vector2(-reach,-reach),-90],[Vector2(2,0),0],[Vector2(-2,0),0]]
		for socket in sockets:
			var target:Vector2=origin+socket[0].rotated(-deg_to_rad(yaw))
			if aim.distance_to(target)<nearest:
				nearest=aim.distance_to(target)
				joint={"point":target,"yaw":yaw+socket[1],"base":other.get("elevation",0)}
	if joint.is_empty():return false
	f.points=Plan.point_array([joint.point])
	f.elevation=joint.base
	Cat.set_rotation(f,joint.yaw)
	return true

# Steps, ladders and boards belong to the edge of a pool: turn them to face the
# water and stand them on the rim. Hold Alt to place one anywhere.
const POOL_GEAR=["pool_steps","diving_board"]
static func pool_edge(doc:Dictionary,f:Dictionary,aim:Vector2)->bool:
	if f.get("model","") not in POOL_GEAR:return false
	var nearest:=1.6
	var found:={}
	for pool in doc.features:
		if pool.kind!="Pool":continue
		var poly:=PackedVector2Array(Plan.points(pool))
		for i in poly.size():
			var a:=poly[i-1]
			var b:=poly[i]
			var length:=a.distance_to(b)
			if length<.8:continue
			var axis:=a.direction_to(b)
			# Keep the rails and treads clear of the corners.
			var half:=minf(length*.5,.95 if f.get("variant")=="Tiled steps" else .45)
			var q:=a+axis*clampf((aim-a).dot(axis),half,length-half)
			if aim.distance_to(q)>=nearest:continue
			var n:=axis.orthogonal()
			if not Geometry2D.is_point_in_polygon(q+n*.1,poly):n=-n
			nearest=aim.distance_to(q)
			found={"point":q,"yaw":rad_to_deg(atan2(n.x,n.y)),"rim":pool.rim}
	if found.is_empty():return false
	f.points=Plan.point_array([found.point])
	f.elevation=found.rim
	Cat.set_rotation(f,found.yaw)
	return true
