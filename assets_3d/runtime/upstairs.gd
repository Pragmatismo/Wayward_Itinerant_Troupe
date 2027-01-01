extends RefCounted
## Somewhere up in the air to walk about: galleries, landings, bridges. People's routes are all on
## the ground, so whoever belongs up here finds their way with this instead. What can be walked on
## is under decks in a model's kit: x, z, width, depth and how high it is. Any that meet at the same
## height are one place. Whatever is standing on them is walked round.
const Cat=preload("res://catalog.gd")
const STEP:=.25
const MARGIN:=.27        # as near as anybody goes to the edge
const MEET:=.06          # no more of a step than this from one to the next
var y:=0.
var wide:={}             # every bit of it
var cells:={}            # and where there is room to stand
var grid:=AStarGrid2D.new()

static func cell(q:Vector2)->Vector2i:return Vector2i((q/STEP).floor())
static func middle(c:Vector2i)->Vector2:return (Vector2(c)+Vector2.ONE*.5)*STEP

# Everything on the map to walk on up there: [the way out of it, half its size, how high].
static func decks(world)->Array:
	var out:=[]
	for o in world.objects.values():
		var rows=Cat.entries.get(o.f.get("model",""),{}).get("decks",[])
		if rows is Dictionary:rows=rows.get(o.f.get("variant",""),[])
		if rows.is_empty() or not is_instance_valid(o.node):continue
		for r in rows:out.append([o.node.global_transform*Transform3D(Basis(),Vector3(r[0],r[4],r[1])),Vector2(r[2],r[3])*.5])
	return out

# The one nearest to somewhere. False if there is no upstairs here.
func build(world,near:Vector2)->bool:
	var all:=decks(world)
	if all.is_empty():return false
	all.sort_custom(func(a,b):return Vector2(a[0].origin.x,a[0].origin.z).distance_squared_to(near)<Vector2(b[0].origin.x,b[0].origin.z).distance_squared_to(near))
	y=all[0][0].origin.y
	wide.clear()
	for d in all:
		if absf(d[0].origin.y-y)>MEET:continue
		var back:Transform3D=d[0].affine_inverse()
		var far:float=d[1].length()
		var mid:=Vector2(d[0].origin.x,d[0].origin.z)
		var low:=cell(mid-Vector2.ONE*far)
		var high:=cell(mid+Vector2.ONE*far)
		for x in range(low.x,high.x+1):
			for z in range(low.y,high.y+1):
				var q:=middle(Vector2i(x,z))
				var p:=back*Vector3(q.x,y,q.y)
				if absf(p.x)<=d[1].x+.01 and absf(p.z)<=d[1].y+.01:wide[Vector2i(x,z)]=true
	var full:=[]
	for o in world.objects.values():
		if not is_instance_valid(o.node) or not o.node is MeshInstance3D or absf(o.node.global_position.y-y)>MEET:continue
		full.append([o.node.global_transform.affine_inverse(),o.node.mesh.get_aabb().grow(MARGIN)])
	var room:={}
	for c in wide:
		var q:=middle(c)
		var ok:=true
		for i in 8:
			if not wide.has(cell(q+Vector2.RIGHT.rotated(i*TAU/8.)*MARGIN)):
				ok=false
				break
		if ok:
			for f in full:
				var p:Vector3=f[0]*Vector3(q.x,y+.3,q.y)
				if f[1].has_point(p):
					ok=false
					break
		if ok:room[c]=true
	if room.is_empty():return false
	# Only as much as can be walked to.
	var first=null
	var least:=INF
	for c in room:
		var far:=middle(c).distance_squared_to(near)
		if far<least:
			least=far
			first=c
	cells={first:true}
	var todo:=[first]
	var box:=Rect2i(first,Vector2i.ONE)
	while todo:
		var c:Vector2i=todo.pop_back()
		for by in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var n:Vector2i=c+by
			if cells.has(n) or not room.has(n):continue
			cells[n]=true
			todo.append(n)
			box=box.expand(n).expand(n+Vector2i.ONE)
	grid.region=box
	grid.cell_size=Vector2.ONE*STEP
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(box)
	for c in cells:grid.set_point_solid(c,false)
	return true

func has(q:Vector2)->bool:return cells.has(cell(q))
func at(q:Vector2)->Vector3:return Vector3(q.x,y,q.y)

# Is this up here? Along the rail counts, and so does being in the air above it.
func on(p:Vector3)->bool:
	if p.y<y-.35 or p.y>y+3.:return false
	var q:=Vector2(p.x,p.z)
	if wide.has(cell(q)):return true
	for i in 8:if wide.has(cell(q+Vector2.RIGHT.rotated(i*TAU/8.)*MARGIN)):return true
	return false

func safe(q:Vector2)->Vector2:
	if has(q):return q
	var best:=q
	var least:=INF
	for c in cells:
		var far:=middle(c).distance_squared_to(q)
		if far<least:
			least=far
			best=middle(c)
	return best

func clear(a:Vector2,b:Vector2)->bool:
	var n:=maxi(1,ceili(a.distance_to(b)/(STEP*.5)))
	for i in n+1:if not has(a.lerp(b,float(i)/n)):return false
	return true

func route(a:Vector2,b:Vector2)->PackedVector2Array:
	var out:=PackedVector2Array()
	if cells.is_empty():return out
	a=safe(a)
	b=safe(b)
	if clear(a,b):return PackedVector2Array([b])
	var way:=grid.get_id_path(cell(a),cell(b))
	if way.is_empty():return out
	# Only the corners.
	var from:=a
	for i in way.size():
		var q:=middle(way[i])
		if i+1<way.size() and clear(from,middle(way[i+1])):continue
		if q.distance_to(from)>.05:
			out.append(q)
			from=q
	out.append(b)
	return out

func anywhere()->Vector2:return middle(cells.keys().pick_random())
