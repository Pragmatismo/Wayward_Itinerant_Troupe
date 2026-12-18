extends RefCounted
## Compiled once per distinct group list on each floor. Most maps need no mask.
const Plan=preload("res://plan.gd")
var areas=[]
var preferred=[]
var local_items=[]
var blocked={}
var anchors=[]
var compiled=false
var forbidden=false

func build(world,groups,profile):
	for f in world.plan.features:
		if f.kind!="Region":continue
		var mode=Plan.permission(f,groups)
		if mode==2:continue
		var area={"mode":mode,"box":Plan.footprint(f),"points":Plan.points(f)}
		areas.append(area)
		if mode==0:forbidden=true
		if mode==3:preferred.append(area)
	if preferred.is_empty() and profile.has("anchors"):
		for o in world.objects.values():
			if o.f.get("model") in profile.anchors and allows(o.at):anchors.append(o.at)

func allows(at,passing=false):
	for area in areas:
		if area.mode>=(1 if passing else 2):continue
		if area.box.grow(.001).has_point(at) and Geometry2D.is_point_in_polygon(at,area.points):return false
	return true

func likes(at):
	for area in preferred:
		if area.box.has_point(at) and Geometry2D.is_point_in_polygon(at,area.points):return true
	for pt in anchors:
		if pt.distance_squared_to(at)<36:return true
	return false

func sample(tiles,prefer=true):
	if prefer and preferred:
		var area=preferred.pick_random()
		return area.box.position+area.box.size*Vector2(randf(),randf())
	if prefer and anchors:return anchors.pick_random()+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.,5.)
	return Vector2(Plan.cell_at(tiles.pick_random()))+Vector2(.5,.5) if tiles else Vector2.ZERO

func compile(routes):
	compiled=true
	for area in areas:
		if area.mode!=0:continue
		var grid=routes.grid
		var lo=Vector2i((area.box.position*routes.N).floor()).max(grid.region.position)
		var hi=Vector2i((area.box.end*routes.N).ceil()).min(grid.region.end)
		for y in range(lo.y,hi.y):
			for x in range(lo.x,hi.x):
				var cell=Vector2i(x,y)
				if not grid.is_point_solid(cell) and Geometry2D.is_point_in_polygon(grid.get_point_position(cell),area.points):
					blocked[cell]=true

func path(routes,start,end):
	var grid=routes.grid
	if not compiled:compile(routes)
	if blocked.has(end):return PackedVector2Array()
	# Synchronous A* query. Restore only cells that were originally walkable.
	for cell in blocked:grid.set_point_solid(cell)
	grid.set_point_solid(start,false)
	var result=grid.get_point_path(start,end,true)
	for cell in blocked:grid.set_point_solid(cell,false)
	return result
