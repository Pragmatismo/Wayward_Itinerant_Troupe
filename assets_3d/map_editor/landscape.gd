extends RefCounted
## Sparse one-metre lattice. Every cell runs its diagonal from NW to SE.
const Plan=preload("res://plan.gd")
const Cut=preload("res://floor_cut.gd")
const Surf=preload("res://surf.gd")
const Jetty=preload("res://jetty.gd")
var surf:Surf
var heights:Dictionary
var water:Dictionary
var water_material:ShaderMaterial
var water_surfaces:Array[ShaderMaterial]=[]

# Sparse surface levels. Use the same triangle interpolation as the floor mesh.
static func depth_at(levels_map:Dictionary,h:Dictionary,p:Vector2)->float:
	if levels_map.is_empty():return 0.
	var key:=Plan.cell_key(Vector2i(p.floor()))
	if not levels_map.has(key):return 0.
	return maxf(0.,levels_map[key]-height(h,p))

static func band(depth:float)->int:
	if depth<.1-0.000001:return 0
	return 1 if depth<=.75+0.000001 else 2

func water_level(p:Vector2):
	if jetties and jetty_at(p):return null
	if surf and surf.shore_at(p):return surf.level(p)
	return water.get(Plan.cell_key(Vector2i(p.floor())))

func depth(p:Vector2)->float:
	if jetties and jetty_at(p):return 0.
	if surf:
		var sea:=surf.depth(p)
		if sea>0.:return sea
	var d:=depth_at(water,heights,p)
	if d>0 and not pools.is_empty() and not pool_at(p).is_empty():return 0.
	return d

func zone(p:Vector2)->int:
	return band(depth(p))

var pools:Array=[]
var jetties:Array=[]

# The jetty somebody is standing on, if they are.
func jetty_at(p:Vector2)->Dictionary:
	for j in jetties:
		if Jetty.under(j,p):return j
	return {}

var cells:={}
var surface:=SurfaceTool.new()
var levels:={}

static func height(h:Dictionary,p:Vector2)->float:
	var c:=Vector2i(p.floor())
	var t:=p-Vector2(c)
	var a:float=h.get(Plan.cell_key(c),0)
	var d:float=h.get(Plan.cell_key(c+Vector2i.ONE),0)
	if t.x>t.y:
		return a*(1-t.x)+float(h.get(Plan.cell_key(c+Vector2i.RIGHT),0))*(t.x-t.y)+d*t.y
	return a*(1-t.y)+float(h.get(Plan.cell_key(c+Vector2i.DOWN),0))*(t.y-t.x)+d*t.x

static func support(doc:Dictionary,p:Vector2)->float:
	for f in doc.features:
		if f.kind=="Pool" and Geometry2D.is_point_in_polygon(p,Plan.points(f)):return f.rim-f.basin_depth
	return height(doc.get("heights",{}),p)

static func overlaps(doc:Dictionary,p:PackedVector2Array,ignore:="")->bool:
	for f in doc.features:
		if f.kind=="Pool" and f.id!=ignore and not Geometry2D.intersect_polygons(p,Plan.points(f)).is_empty():return true
	return false

func _init(doc:Dictionary):
	heights=doc.get("heights",{})
	water=doc.get("natural_water",{})
	jetties=Jetty.all(doc)
	for key in heights:
		var c:=Plan.cell_at(key)
		for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			cells[c-offset]=[]
	# The last corners are on the edge of the world, and there is only scenery past that.
	if Plan.WorldData.active(doc):
		var box:=Plan.WorldData.box(doc.world)
		for c in cells.keys():if not box.has_point(Vector2(c)+Vector2(.5,.5)):cells.erase(c)
	for f in doc.features:
		if f.kind!="Pool":continue
		var p:=Plan.points(f)
		pools.append({"feature":f,"polygon":p})
		for poly in Geometry2D.decompose_polygon_in_convex(p):
			if Geometry2D.is_polygon_clockwise(poly):poly.reverse()
			var box:=Rect2(poly[0],Vector2.ZERO)
			for v in poly:box=box.expand(v)
			for y in range(floori(box.position.y),ceili(box.end.y)):
				for x in range(floori(box.position.x),ceili(box.end.x)):
					var c:=Vector2i(x,y)
					if not cells.has(c):cells[c]=[]
					cells[c].append(poly)

func pool_at(p:Vector2)->Dictionary:
	for pool in pools:
		if Geometry2D.is_point_in_polygon(p,pool.polygon):return pool.feature
	return {}

# Each outside fragment is convex, including when a whole pool fits inside one tile.
func fragments(c:Vector2i)->Array:
	var pieces:=[PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE]),PackedVector2Array([Vector2.ZERO,Vector2.ONE,Vector2.DOWN])]
	for pool in cells.get(c,[]):
		var kept:=[]
		for poly in pieces:
			var inside:PackedVector2Array=poly
			for i in pool.size():
				var a:Vector2=pool[i-1]-Vector2(c)
				var edge:Vector2=pool[i]-pool[i-1]
				var normal:=Vector2(-edge.y,edge.x).normalized()
				var outside:=Cut.clip(inside,a,-normal)
				if outside.size()>=3 and Plan.area(outside)>.000001:kept.append(outside)
				inside=Cut.clip(inside,a,normal)
				if inside.size()<3 or Plan.area(inside)<.000001:break
		pieces=kept
	return pieces

func point(p:Vector2)->Vector3:
	return Vector3(p.x,height(heights,p),p.y)

func triangle(a:Vector3,b:Vector3,c:Vector3):
	var n:=(c-a).cross(b-a).normalized()
	if n.y<0:
		triangle(a,c,b)
		return
	surface.set_normal(n)
	for v in [a,b,c]:
		surface.set_uv(Vector2(v.x,v.z))
		surface.add_vertex(v)

func flat(x:float,z:float,right:float,end:float):
	if right<=x or end<=z:return
	var a:=Vector3(x,0,z)
	var b:=Vector3(right,0,end)
	triangle(a,Vector3(right,0,z),b)
	triangle(a,b,Vector3(x,0,end))

func ground(view,bounds:Rect2,cut,doc:Dictionary):
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:={}
	for c in cells:
		if not rows.has(c.y):rows[c.y]=[]
		rows[c.y].append(c.x)
		var key:=Plan.cell_key(c)
		var pieces:Array=doc.get("floor_parts",{}).get(key,[])
		if pieces.is_empty() and doc.floor_tiles.has(key):
			pieces=[{"id":doc.floor_tiles[key],"turn":doc.get("floor_turns",{}).get(key,0)}]
		# Level terraces can still share one instanced floor mesh per material.
		if cells[c].is_empty() and doc.floor_tiles.has(key) and not doc.get("floor_parts",{}).has(key):
			var level:float=heights.get(key,0)
			if level==heights.get(Plan.cell_key(c+Vector2i.RIGHT),0) and level==heights.get(Plan.cell_key(c+Vector2i.DOWN),0) and level==heights.get(Plan.cell_key(c+Vector2i.ONE),0):
				levels[key]=level
				pieces=[]
		for poly in fragments(c):
			for i in range(2,poly.size()):
				triangle(point(Vector2(c)+poly[0]),point(Vector2(c)+poly[i-1]),point(Vector2(c)+poly[i]))
			for piece in pieces:
				var patch:PackedVector2Array=poly
				if piece.has("points"):
					var clip:=Plan.points(piece)
					for i in clip.size():
						var e:=clip[i]-clip[i-1]
						patch=Cut.clip(patch,clip[i-1],Vector2(-e.y,e.x))
						if patch.size()<3:break
				if patch.size()>=3 and Plan.area(patch)>.000001:cut.append(c,piece,self,patch)
	# Long flat spans share two triangles, even on sparsely painted maps.
	var zs:=rows.keys()
	zs.sort()
	var last:=bounds.position.y
	for z in zs:
		flat(bounds.position.x,last,bounds.end.x,z)
		rows[z].sort()
		var x:=bounds.position.x
		for start in rows[z]:
			flat(x,z,start,z+1)
			x=start+1
		flat(x,z,bounds.end.x,z+1)
		last=z+1
	flat(bounds.position.x,last,bounds.end.x,bounds.end.y)
	var mesh:=surface.commit()
	var mat:=StandardMaterial3D.new()
	if Plan.WorldData.active(doc):
		mat.albedo_texture=preload("res://catalog.gd").tile_texture(Plan.WorldData.GROUND[doc.world.ground])
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	else:mat.albedo_color=Color("596a68")
	mesh.surface_set_material(0,mat)
	view.instance_mesh(mesh,Vector3.DOWN*.006,Vector3.ONE,0)
	collide(view,mesh)

static func collide(view,mesh:Mesh):
	var body:=StaticBody3D.new()
	body.collision_layer=3
	var shape:=CollisionShape3D.new()
	shape.shape=mesh.create_trimesh_shape()
	shape.shape.backface_collision=true
	body.add_child(shape)
	view.add_child(body)

# Batch all painted cells. Interpolated depth clips dry land at the exact shoreline.
func shoreline(view):
	if water.is_empty():return
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wrote:=false
	for key in water:
		var c:=Plan.cell_at(key)
		var level:float=water[key]
		for poly in fragments(c):
			for i in range(2,poly.size()):
				for j in [0,i-1,i]:
					var p:Vector2=Vector2(c)+poly[j]
					st.set_normal(Vector3.UP)
					st.set_uv(p)
					st.set_uv2(Vector2(level-height(heights,p),0))
					st.add_vertex(Vector3(p.x,level,p.y))
					wrote=true
	if not wrote:return
	water_material=ShaderMaterial.new()
	water_material.shader=preload("res://water.gdshader")
	water_material.set_shader_parameter("natural",true)
	water_surfaces.append(water_material)
	st.set_material(water_material)
	view.instance_mesh(st.commit(),Vector3.ZERO,Vector3.ONE,0)
	var node=view.get_child(-1)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func basins(view):
	shoreline(view)
	for pool in pools:
		var f:Dictionary=pool.feature
		var poly:PackedVector2Array=pool.polygon
		var bottom:float=f.rim-f.basin_depth
		var top:float=f.rim
		var water:=top-.1
		var floor_mesh:=SurfaceTool.new()
		var liquid:=SurfaceTool.new()
		for st in [floor_mesh,liquid]:st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ids:=Geometry2D.triangulate_polygon(poly)
		for i in range(0,ids.size(),3):
			var order:=[ids[i],ids[i+1],ids[i+2]]
			if (poly[order[1]]-poly[order[0]]).cross(poly[order[2]]-poly[order[0]])<0:order.reverse()
			for j in order:
				for st in [floor_mesh,liquid]:
					st.set_normal(Vector3.UP)
					st.set_uv(poly[j])
					st.add_vertex(Vector3(poly[j].x,bottom if st==floor_mesh else water,poly[j].y))
		for i in poly.size():
			var a:=poly[i-1]
			var b:=poly[i]
			var length:=a.distance_to(b)
			var direction:=a.direction_to(b)
			var normal:=Vector3(-direction.y,0,direction.x)
			# Extend the outside down to meet banks, even for a raised pool.
			var base:=minf(bottom,-.12)
			if not heights.is_empty():
				for j in range(ceili(length*2)+1):
					base=minf(base,height(heights,a.lerp(b,minf(1,j*.5/length)))-.12)
			for uv in [Vector2(0,base),Vector2(length,base),Vector2(length,top),Vector2(0,base),Vector2(length,top),Vector2(0,top)]:
				var p:Vector2=a+direction*uv.x
				floor_mesh.set_normal(normal)
				floor_mesh.set_uv(uv)
				floor_mesh.add_vertex(Vector3(p.x,uv.y,p.y))
			var trim:=BoxMesh.new()
			trim.size=Vector3(length+.04,.058,.16)
			var mid:=(a+b)*.5
			var cap=view.solid(trim,Vector3(mid.x,top-.024,mid.y),Color("d9c99f"),view)
			cap.rotation.y=-direction.angle()
		var lining:=ShaderMaterial.new()
		lining.shader=preload("res://basin.gdshader")
		floor_mesh.set_material(lining)
		var shell:=floor_mesh.commit()
		view.instance_mesh(shell,Vector3.ZERO,Vector3.ONE,0)
		collide(view,shell)
		if f.filled:
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://water.gdshader")
			water_surfaces.append(mat)
			mat.set_shader_parameter("current",Vector2(f.flow[0],f.flow[1]))
			liquid.set_material(mat)
			view.instance_mesh(liquid.commit(),Vector3.ZERO,Vector3.ONE,0)
