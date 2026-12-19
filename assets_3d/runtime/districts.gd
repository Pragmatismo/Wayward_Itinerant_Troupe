extends RefCounted
## Shared role preferences. A workplace is still useful without any paint.
const Plan=preload("res://plan.gd")
var local_items=[]
var anchors=[]
var staff=false

func build(world,groups,profile):
	staff=Plan.grants("staff",groups)
	if profile.has("anchors"):
		for o in world.objects.values():
			if o.f.get("model") in profile.anchors:anchors.append(o.at)

func likes(at):
	for pt in anchors:
		if pt.distance_squared_to(at)<36:return true
	return false

func sample(tiles,prefer=true):
	if prefer and anchors:return anchors.pick_random()+Vector2.RIGHT.rotated(randf()*TAU)*randf_range(1.,5.)
	return Vector2(Plan.cell_at(tiles.pick_random()))+Vector2(.5,.5) if tiles else Vector2.ZERO
