extends RefCounted
const Plan=preload("res://plan.gd")
const Cat=preload("res://catalog.gd")
static var faces:={}
static func support(doc:Dictionary, carried:Dictionary, at:Vector2)->float:
	var highest:=0.0
	for f in doc.features:
		if f.kind!="Object" or f.id==carried.id or not Plan.footprint(f).has_point(at):continue
		if f.width*f.depth<carried.width*carried.depth:continue
		var base:float=f.get("elevation",0)
		var model_id:String=f.get("model","")
		var mesh:=Cat.mesh(model_id)
		if mesh==null:
			highest=maxf(highest,base+f.height)
			continue
		if not faces.has(model_id):faces[model_id]=mesh.get_faces()
		var vertices:PackedVector3Array=faces[model_id]
		var delta:=at-Plan.points(f)[0]
		var local:=Vector3(delta.x,f.height+1,delta.y).rotated(Vector3.UP,-deg_to_rad(f.get("rotation",0)))
		for i in range(0,vertices.size(),3):
			var hit=Geometry3D.ray_intersects_triangle(local,Vector3.DOWN,vertices[i],vertices[i+1],vertices[i+2])
			if hit!=null:highest=maxf(highest,base+hit.y)
	return highest
