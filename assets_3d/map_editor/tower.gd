extends RefCounted
## The floors above. Draw a shape on the map and the hotel goes up from the roof there. Nobody can
## go up it. It is a few flat walls with windows painted on, seen only in first person and by
## whoever else sees ceilings, because from above it would be in the way.
const Plan=preload("res://plan.gd")
const Shade=preload("res://tower.gdshader")
const STOREY:=3.         # metres
const BAY:=3.3           # about this much wall to a window
const PROUD:=.12         # stands out from the walls it was drawn along, to meet their outside
const EDGE:=.9           # the parapet
const FLOORS:=8
const MOST:=60
const LOOKS:={
	"Limestone, balconies":{"wall":"b5a78c","trim":"efe6d2","cloth":"3f7f86","blocks":true,"balconies":true},
	"White, balconies":{"wall":"e9e4d8","trim":"fbf8f0","cloth":"d98a5b","blocks":false,"balconies":true},
	"Sunset pink":{"wall":"dfa08c","trim":"fbeedd","cloth":"4f8f8c","blocks":false,"balconies":true},
	"Sea green":{"wall":"8fb5a6","trim":"f4efe0","cloth":"c9785c","blocks":false,"balconies":true},
	"Limestone, windows":{"wall":"b5a78c","trim":"e4d9c2","cloth":"8c3f3a","blocks":true,"balconies":false},
	"Red brick, windows":{"wall":"a05a43","trim":"ede0c8","cloth":"e2c98f","blocks":true,"balconies":false}}
var node:=Node3D.new()
var paints:=[]           # the materials, for the weather and the time of day

static func look(f:Dictionary)->Dictionary:return LOOKS.get(f.get("look",""),LOOKS.values()[0])
static func high(f:Dictionary)->float:return float(f.get("floors",FLOORS))*STOREY+EDGE

# under says how high the roof is at a place, or nothing if there is none.
func build(doc:Dictionary,under:Callable):
	for f in doc.get("features",[]):
		if f.kind=="Tower":add(f,under)

func add(f:Dictionary,under:Callable):
	var p:=Plan.points(f)
	if Geometry2D.is_polygon_clockwise(p):p.reverse()
	var base:=0.
	var box:=Plan.footprint(f)
	for i in 12:
		for j in 12:
			var q:=box.position+box.size*Vector2(i+.5,j+.5)/12.
			if Geometry2D.is_point_in_polygon(q,p):base=maxf(base,under.call(q))
	if base<=0.:base=Plan.Walls.HEIGHTS.Full
	var wide:=Geometry2D.offset_polygon(p,PROUD,Geometry2D.JOIN_MITER)
	if wide.size()==1:p=wide[0]
	if Geometry2D.is_polygon_clockwise(p):p.reverse()
	var floors:=clampi(int(f.get("floors",FLOORS)),1,MOST)
	var top:=base+floors*STOREY
	var inner:=Geometry2D.offset_polygon(p,-.25,Geometry2D.JOIN_MITER)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in p.size():
		var a:=p[i]
		var b:=p[(i+1)%p.size()]
		var bays:=maxi(1,roundi(a.distance_to(b)/BAY))
		# Too short for a window.
		var bare:bool=a.distance_to(b)<1.6
		face(st,a,b,base,top,bays,floors,3. if bare else 0.,i)
		face(st,a,b,top,top+EDGE,1,1,1.,i)
	if inner.size()==1:
		var q:PackedVector2Array=inner[0]
		if Geometry2D.is_polygon_clockwise(q):q.reverse()
		for i in q.size():face(st,q[(i+1)%q.size()],q[i],top,top+EDGE,1,1,1.,i)
		lid(st,p,top+EDGE,1.,q)
		lid(st,q,top+.02,2.)
	else:lid(st,p,top+EDGE,2.)
	house(st,p,top)
	var paint:=ShaderMaterial.new()
	paint.shader=Shade
	# After the daylight has gone over everything else, and before any glass.
	paint.render_priority=-90
	var kind:=look(f)
	for key in kind:paint.set_shader_parameter(key,Color(kind[key]) if kind[key] is String else kind[key])
	st.set_material(paint)
	paints.append(paint)
	var mesh:=MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta("tower",f.id)
	node.add_child(mesh)

# Seen from the right of a to b, which is the outside.
static func face(st:SurfaceTool,a:Vector2,b:Vector2,low:float,top:float,across:float,up:float,sort:float,salt:int):
	var out:=Vector3(b.y-a.y,0,a.x-b.x).normalized()
	for q in [[0,0],[1,1],[0,1],[0,0],[1,0],[1,1]]:
		var v:=a.lerp(b,q[0])
		st.set_normal(out)
		st.set_uv(Vector2(q[0]*across,q[1]*up))
		st.set_uv2(Vector2(sort,salt))
		st.add_vertex(Vector3(v.x,top if q[1] else low,v.y))

# Flat, facing up, with a hole in it if asked.
static func lid(st:SurfaceTool,p:PackedVector2Array,y:float,sort:float,hole:=PackedVector2Array()):
	var pieces:=[p]
	if hole:
		pieces=[]
		if hole.size()==p.size():
			# A strip between each pair of corners.
			for i in p.size():
				var j:=(i+1)%p.size()
				var near:=0
				for k in hole.size():if hole[k].distance_to(p[i])<hole[near].distance_to(p[i]):near=k
				pieces.append(PackedVector2Array([p[i],p[j],hole[(near+1)%hole.size()],hole[near]]))
	for piece in pieces:
		var order:=Geometry2D.triangulate_polygon(piece)
		for t in range(0,order.size(),3):
			var tri:=[piece[order[t]],piece[order[t+1]],piece[order[t+2]]]
			if (tri[1]-tri[0]).cross(tri[2]-tri[0])<0.:tri.reverse()
			for v in tri:
				st.set_normal(Vector3.UP)
				st.set_uv(v)
				st.set_uv2(Vector2(sort,0))
				st.add_vertex(Vector3(v.x,y,v.y))

# The top of the lift.
static func house(st:SurfaceTool,p:PackedVector2Array,top:float):
	var site:=Plan.label_site(p)
	if site.z<2.6:return
	var half:=Vector2(minf(2.6,site.z*.5),minf(1.9,site.z*.4))
	var c:=Vector2(site.x,site.y)
	var q:=PackedVector2Array([c-half,c+Vector2(half.x,-half.y),c+half,c+Vector2(-half.x,half.y)])
	if Geometry2D.is_polygon_clockwise(q):q.reverse()
	for i in 4:face(st,q[i],q[(i+1)%4],top,top+2.7,1,1,3.,i)
	lid(st,q,top+2.7,1.)

# How many rooms have the light on, by the hour: none by day, most in the evening, few by midnight.
static func evening(hour:float)->float:
	var h:=hour if hour>=12. else hour+24.
	return clampf(smoothstep(17.,20.,h)*lerpf(.72,.05,smoothstep(21.5,25.,h))*(1.-smoothstep(29.,31.5,h))+.22*smoothstep(29.5,30.5,h)*(1.-smoothstep(31.,32.,h)),0.,1.)
