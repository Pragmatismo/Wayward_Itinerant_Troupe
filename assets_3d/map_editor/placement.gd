extends RefCounted
const Plan=preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
static var faces:={}
static func support(doc:Dictionary, carried:Dictionary, at:Vector2)->float:
	var highest:=0.0
	for f in doc.features:
		if f.kind!="Object" or f.id==carried.id or not Plan.footprint(f).has_point(at):continue
		if f.width*f.depth<carried.width*carried.depth:continue
		var top:float=f.get("elevation",0)+f.height+1
		var hit=surface_hit(f,Vector3(at.x,top,at.y),Vector3.DOWN)
		if hit!=null:highest=maxf(highest,hit.y)
	return highest

# Shared by the camera picker and vertical support query so both use the same geometry.
static func surface_hit(f:Dictionary,start:Vector3,direction:Vector3)->Variant:
	var centre:=Plan.points(f)[0]
	var origin:=Vector3(centre.x,f.get("elevation",0),centre.y)
	var bounds:=AABB(Vector3(-f.width/2,0,-f.depth/2),Vector3(f.width,f.height,f.depth))
	var offset:=start-origin
	if bounds.grow(.0001).intersects_ray(offset,direction)==null:return null
	var model_id:String=f.get("model","")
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
	var distance:=INF
	for i in range(0,vertices.size(),3):
		var hit=Geometry3D.ray_intersects_triangle(local,ray,vertices[i],vertices[i+1],vertices[i+2])
		if hit!=null:distance=minf(distance,local.distance_to(hit))
	return null if is_inf(distance) else start+direction*distance
