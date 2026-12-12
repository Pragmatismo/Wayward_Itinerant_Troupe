extends RefCounted
const Plan=preload("res://plan.gd")
const Cat=preload("res://catalog.gd")

static func finishes(f:Dictionary)->Array:
	if f.has("finishes"):return f.finishes
	var p:=Plan.points(f)
	var ids:=[]
	ids.resize(clampi(roundi(p[0].distance_to(p[1])),1,4096))
	ids.fill(f.get("wall_type","blank"))
	return ids

static func pieces(f:Dictionary)->Array:
	var ids:=finishes(f)
	var p:=Plan.points(f)
	var result:=[]
	for i in ids.size():
		var part:=f.duplicate()
		part.wall_type=ids[i]
		var spec:Dictionary=Cat.entries.get(ids[i],{})
		if ids[i]!=f.get("wall_type","blank") and spec.has("dimensions_m"):
			part.height=spec.dimensions_m[1]
			part.width=spec.dimensions_m[2]
		part.points=Plan.point_array([p[0].lerp(p[1],float(i)/ids.size()),p[0].lerp(p[1],float(i+1)/ids.size())])
		result.append(part)
	return result

## Earlier planners appended each metre of a stroke in drawing order.
static func upgrade(doc:Dictionary):
	var result:=[]
	for f in doc.features:
		if f.kind!="Wall" or f.has("finishes"):
			result.append(f)
			continue
		var ids:=finishes(f)
		var p:=Plan.points(f)
		if not result.is_empty():
			var prev:Dictionary=result.back()
			if prev.kind=="Wall" and prev.get("_legacy",false) and prev.name==f.name and prev.notes==f.notes and prev.height==f.height and prev.width==f.width:
				var q:=Plan.points(prev)
				if q[1].distance_to(p[0])<.0001 and (q[1]-q[0]).normalized().dot((p[1]-p[0]).normalized())>.99999:
					prev.points[1]=f.points[1]
					prev.finishes.append_array(ids)
					continue
		f.finishes=ids
		f._legacy=true
		result.append(f)
	for f in result:f.erase("_legacy")
	doc.features=result
