extends RefCounted
## Clip source triangles in tile space. Interpolate UVs and normals along
## cut edges so adjacent whole tiles and trimmed pieces use the same scale.
const Cat=preload("res://catalog.gd")
const Plan=preload("res://plan.gd")
var batches:={}

static func distance(p:Vector3,a:Vector2,edge:Vector2)->float:
	return edge.cross(Vector2(p.x,p.z)-a)

static func clip_face(face:Array,poly:PackedVector2Array)->Array:
	for i in poly.size():
		if face.is_empty():break
		var a:=poly[i-1]
		var edge:=poly[i]-a
		var out:=[]
		var last=face[-1]
		var d:=distance(last[0],a,edge)
		for v in face:
			var e:=distance(v[0],a,edge)
			if (d<0)!=(e<0):
				var t:=d/(d-e)
				out.append([last[0].lerp(v[0],t),last[1].lerp(v[1],t),last[2].lerp(v[2],t)])
			if e>=0:out.append(v)
			d=e
			last=v
		face=out
	return face

func append(cell:Vector2i,piece:Dictionary):
	if piece.id=="":return
	var model:=Cat.mesh(piece.id)
	if not model:return
	var poly:=Plan.points(piece)
	var rot:=Basis(Vector3.UP,-piece.turn*PI/2)
	var origin:=Vector3(cell.x,0,cell.y)
	for surface in model.get_surface_count():
		var mat:=model.surface_get_material(surface)
		var arrays:=model.surface_get_arrays(surface)
		var idx=arrays[Mesh.ARRAY_INDEX]
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals=arrays[Mesh.ARRAY_NORMAL]
		var uv=arrays[Mesh.ARRAY_TEX_UV]
		var points:=[]
		for i in verts.size():
			points.append([rot*verts[i]+Vector3(.5,0,.5),rot*normals[i] if normals!=null else Vector3.UP,
				uv[i] if uv!=null else Vector2.ZERO])
		for i in range(0,idx.size() if idx!=null else points.size(),3):
			var face:=[]
			for k in range(i,i+3):face.append(points[idx[k] if idx!=null else k])
			face=clip_face(face,poly)
			if face.size()<3:continue
			if not batches.has(mat):
				var builder:=SurfaceTool.new()
				builder.begin(Mesh.PRIMITIVE_TRIANGLES)
				builder.set_material(mat)
				batches[mat]=builder
			var st:SurfaceTool=batches[mat]
			for k in range(2,face.size()):
				for j in [0,k-1,k]:
					st.set_normal(face[j][1].normalized())
					st.set_uv(face[j][2])
					st.add_vertex(origin+face[j][0])

func build()->ArrayMesh:
	var mesh:=ArrayMesh.new()
	for st in batches.values():st.commit(mesh)
	return mesh
