extends RefCounted
## Walkable cell centres in plan space. Leave doorways open to the planner.
const Plan=preload("res://plan.gd")
const N=5
const R=.20
const INVALID=Vector2i(2147483647,2147483647)
var grid:=AStarGrid2D.new()
# The same ground for somebody breathing in. Only asked when the ordinary grid has
# no way through. Walls, deep water and tall furniture are as solid as ever, but
# people may brush along a wall, step over a chair and cut the corner of a table.
var squeeze:=AStarGrid2D.new()
const BRUSH=.05
const CUT=.3
var walls:=[]
var cells:=Rect2i()
var playable:=Rect2()
var swim_cells:={}
var staff_cells:={}
var staff_runs:=[]
var plan:Dictionary
const Terrain=preload("res://landscape.gd")

func build(doc,obstacles):
	plan=doc
	staff_cells=doc.get("overlays",{}).get("Staff",{}).get("floor_tiles",{})
	staff_runs.clear()
	var tiles={}
	swim_cells.clear()
	var water=doc.get("natural_water",{})
	for key in water:
		var cell=Plan.cell_at(key)
		for y in range(-1,2):
			for x in range(-1,2):tiles[cell+Vector2i(x,y)]=true
	if tiles:
		cells=Rect2i(tiles.keys()[0],Vector2i.ONE)
		for cell in tiles:cells=cells.merge(Rect2i(cell,Vector2i.ONE))
	for key in doc.floor_tiles:
		var cell=Plan.cell_at(key)
		tiles[cell]=true
		cells=Rect2i(cell,Vector2i.ONE) if tiles.size()==1 else cells.merge(Rect2i(cell,Vector2i.ONE))
	# Include the unpainted base on both sides of a door. Apply walls,
	# obstacles and door clearance to these tiles just like painted floor.
	for f in doc.features:
		var sites=[]
		if f.kind=="Wall":
			var ends=Plan.points(f)
			for it in f.inserts:
				if it.asset in Plan.Walls.GROUPS.Doors:
					sites.append(ends[0]+ends[0].direction_to(ends[1])*it.u)
		elif f.kind in ["Portal","Object"]:sites.append(Plan.points(f)[0])
		var pad=3 if f.kind=="Portal" else (2 if f.kind=="Wall" else 1)
		for site in sites:
			var c=Vector2i(site.floor())
			for y in range(-pad,pad+1):
				for x in range(-pad,pad+1):
					var cell=c+Vector2i(x,y)
					tiles[cell]=true
					cells=cells.merge(Rect2i(cell,Vector2i.ONE))
	playable=Plan.bounds(doc) if Plan.WorldData.active(doc) else Rect2()
	if playable.has_area():cells=Rect2i(playable)
	if not cells.has_area() or cells.get_area()>150000:return
	grid.region=Rect2i(cells.position*N,cells.size*N)
	grid.cell_size=Vector2.ONE/N
	grid.offset=grid.cell_size*.5
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	walls.clear()
	squeeze.region=grid.region
	squeeze.cell_size=grid.cell_size
	squeeze.offset=grid.offset
	squeeze.diagonal_mode=grid.diagonal_mode
	squeeze.default_estimate_heuristic=grid.default_estimate_heuristic
	squeeze.update()
	if playable.has_area():
		# Keep the outermost path cells clear of the physical boundary.
		for x in [grid.region.position.x,grid.region.end.x-1]:
			for a in [grid,squeeze]:a.fill_solid_region(Rect2i(x,grid.region.position.y,1,grid.region.size.y),true)
		for y in [grid.region.position.y,grid.region.end.y-1]:
			for a in [grid,squeeze]:a.fill_solid_region(Rect2i(grid.region.position.x,y,grid.region.size.x,1),true)
	else:
		for a in [grid,squeeze]:
			a.fill_solid_region(grid.region,true)
			for cell in tiles:a.fill_solid_region(Rect2i(cell*N,Vector2i(N,N)),false)
	for f in doc.features:
		if f.kind=="Wall":
			var p=Plan.points(f)
			var dir=p[0].direction_to(p[1])
			var start=0.
			var gaps=[]
			for it in f.inserts:
				if it.asset in Plan.Walls.GROUPS.Doors:
					var half=Plan.Walls.dimensions(it)[1]*.5-.055
					gaps.append(Vector2(it.u-half,it.u+half))
			gaps.sort()
			for gap in gaps:
				segment(p[0]+start*dir,p[0]+gap.x*dir,f.width)
				walls.append([p[0]+start*dir,p[0]+gap.x*dir])
				start=gap.y
			segment(p[0]+start*dir,p[1],f.width)
			walls.append([p[0]+start*dir,p[1]])
		elif f.kind=="Pool":
			var p=Plan.points(f)
			var bounds=Rect2(p[0],Vector2.ZERO)
			for i in p.size():
				bounds=bounds.expand(p[i])
				segment(p[i-1],p[i],.1)
			block(bounds,func(q):return 2 if Geometry2D.is_point_in_polygon(q,p) else 0)
	for o in obstacles:
		var half=o.size*.5
		var r=Vector2.ONE*(half.length()+R)
		block(Rect2(o.center-r,2*r),func(q):
			var edge=(q-o.center).rotated(o.yaw).abs()-half
			if edge.max(Vector2.ZERO).length_squared()>=R*R:return 0
			# 1 can be squeezed past at a price. 2 cannot.
			return 1 if maxf(edge.x,edge.y)>(0. if o.get("tall",false) else -CUT) else 2,o.has("swing"))

	# Reuse the existing walking grid. Preserve obstacles in the water too.
	var heights=doc.get("heights",{})
	for key in water:
		var base=Plan.cell_at(key)*N
		for y in N:
			for x in N:
				var cell=base+Vector2i(x,y)
				if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):continue
				var d=water[key]-Terrain.height(heights,grid.get_point_position(cell))
				match Terrain.band(d):
					1:grid.set_point_weight_scale(cell,maxf(2.,grid.get_point_weight_scale(cell)))
					2:
						grid.set_point_solid(cell)
						squeeze.set_point_solid(cell)
						swim_cells[cell]=water[key]

# A shutter that has been pulled down and locked. Nobody plans a way through it until
# it goes up again.
var locks:={}
func lock(id,a,b,on:bool):
	if on==locks.has(id):return
	if not on:
		for row in locks[id]:
			grid.set_point_solid(row[0],row[1])
			squeeze.set_point_solid(row[0],row[2])
		locks.erase(id)
		return
	var kept=[]
	for c in cells_by(a,b,.24):
		kept.append([c,grid.is_point_solid(c),squeeze.is_point_solid(c)])
		grid.set_point_solid(c)
		squeeze.set_point_solid(c)
	locks[id]=kept

# Every path cell within reach of a line.
func cells_by(a,b,reach)->Array:
	var out=[]
	var box=Rect2(a,b-a).abs().grow(reach)
	var from=Vector2i((box.position*N).floor()).max(grid.region.position)
	var to=Vector2i((box.end*N).ceil()).min(grid.region.end)
	for y in range(from.y,to.y):
		for x in range(from.x,to.x):
			var c=Vector2i(x,y)
			var q=grid.get_point_position(c)
			if Geometry2D.get_closest_point_to_segment(q,a,b).distance_to(q)<=reach:out.append(c)
	return out

func segment(a,b,width):
	var r=width*.5+R
	var hard=width*.5+BRUSH
	block(Rect2(a,b-a).abs().grow(r),func(q):
		var d=Geometry2D.get_closest_point_to_segment(q,a,b).distance_squared_to(q)
		return 2 if d<hard*hard else 1 if d<r*r else 0)

func block(box,test,swing:=false):
	var a=Vector2i((box.position*N).floor()).max(grid.region.position)
	var b=Vector2i((box.end*N).ceil()).min(grid.region.end)
	for y in range(a.y,b.y):
		for x in range(a.x,b.x):
			var c=Vector2i(x,y)
			var level=test.call(grid.get_point_position(c))
			if level:
				if swing:
					grid.set_point_weight_scale(c,25.)
					squeeze.set_point_weight_scale(c,25.)
					continue
				grid.set_point_solid(c)
				if level==2:squeeze.set_point_solid(c)
				else:squeeze.set_point_weight_scale(c,9.)

func nearest(p,radius:=2.0):
	var c=Vector2i((p*N).floor())
	var best=INVALID
	var d=radius*radius
	for i in range(ceili(radius*N)+1):
		for x in range(-i,i+1):
			for y in range(-i,i+1):
				if maxi(absi(x),absi(y))!=i:continue
				var at=c+Vector2i(x,y)
				if not grid.is_in_boundsv(at) or grid.is_point_solid(at):continue
				var dist=grid.get_point_position(at).distance_squared_to(p)
				if dist<d:
					best=at
					d=dist
		if best!=INVALID and i*i>d*N*N:break
	return best

# Cache horizontal runs of equal paint and original cost, including split
# cells, shallows and swinging doors. Apply only for a guest's detour search.
func compile_staff():
	var rows={}
	var parts=plan.overlays.Staff.get("floor_parts",{})
	for key in staff_cells:
		var tile=Plan.cell_at(key)
		if not rows.has(tile.y):rows[tile.y]=[]
		rows[tile.y].append(tile.x)
	for z in rows:
		rows[z].sort()
		for y in N:
			var last=[]
			for x in rows[z]:
				var tile=Vector2i(x,z)
				var key=Plan.cell_key(tile)
				var paint=int(staff_cells[key])
				for i in N:
					var c=tile*N+Vector2i(i,y)
					if not grid.is_in_boundsv(c):continue
					var strength=Plan.level(plan,"Staff",grid.get_point_position(c)) if parts.has(key) else paint
					var cost=grid.get_point_weight_scale(c)
					if last and last[0].end.x==c.x and last[1]==strength and last[2]==cost:
						last[0].size.x+=1
					else:
						last=[Rect2i(c,Vector2i.ONE),strength,cost]
						if strength:staff_runs.append(last)

func route(a,b,radius:=1.25,avoidance:=0.0)->PackedVector2Array:
	if playable.has_area() and not playable.has_point(b):return []
	var start=nearest(a)
	if start==INVALID:return []
	var end=nearest(b,radius)
	if end==INVALID:return tight(start,b,radius)
	# Tight furniture can leave an isolated cell at the exact slot.
	# Accept a reachable neighbour only within the requested tolerance.
	var points=grid.get_point_path(start,end,true)
	if avoidance>0 and staff_cells:
		for q in points:
			if not Plan.level(plan,"Staff",q):continue
			if not staff_runs:compile_staff()
			for run in staff_runs:grid.fill_weight_scale_region(run[0],run[2]+run[1]*avoidance*2.)
			points=grid.get_point_path(start,end,true)
			for run in staff_runs:grid.fill_weight_scale_region(run[0],run[2])
			break
	if points.is_empty() or points[-1].distance_to(b)>radius:return tight(start,b,radius)
	return points

# Breathe in. Pay as little as possible for it, and only go as near as asked.
func tight(start,b,radius)->PackedVector2Array:
	var c=Vector2i((b*N).floor())
	var best=INVALID
	var near=radius*radius
	var reach=ceili(radius*N)
	for y in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var at=c+Vector2i(x,y)
			if not squeeze.is_in_boundsv(at) or squeeze.is_point_solid(at):continue
			var d=squeeze.get_point_position(at).distance_squared_to(b)
			if d<near:
				near=d
				best=at
	if best==INVALID:return []
	var points=squeeze.get_point_path(start,best,true)
	if points.is_empty() or points[-1].distance_to(b)>radius:return []
	return points

# Is there a wall between two places? Doorways do not count.
func walled(a,b)->bool:
	return walls.any(func(w):return Geometry2D.segment_intersects_segment(a,b,w[0],w[1])!=null)

# How to reach something that is used from one particular spot. When that spot is
# in a wall or on the far side of one, stand at the nearest free edge of the thing
# instead, in the same room as it. The animation makes up the difference.
func approach(from,spot,center,avoidance:=0.0)->PackedVector2Array:
	var cut=walled(center,spot)
	if not cut:
		var path=route(from,spot,.85,avoidance)
		if path and not walled(path[-1],center):return path
	var out:=[]
	var far=center.distance_to(spot)
	for ring in [far,far-.3,far+.35]:
		if ring<.3:continue
		for i in 24:
			var q=center+Vector2.from_angle(TAU*i/24)*ring
			if q.distance_to(spot)<2.4 and not walled(center,q):out.append(q)
	out.sort_custom(func(p,q):return p.distance_squared_to(spot)<q.distance_squared_to(spot))
	for easy in [true,false]:
		for q in out:
			if (nearest(q,.22)!=INVALID)!=easy:continue
			var path=route(from,q,.3,avoidance)
			if path:return path
	return route(from,spot,.85,avoidance)

func safe(p):
	if playable.has_area():p=p.clamp(playable.position+Vector2.ONE*.4,playable.end-Vector2.ONE*.4)
	var c=nearest(p,4.)
	return p if c==INVALID else grid.get_point_position(c)
