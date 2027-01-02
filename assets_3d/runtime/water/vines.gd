extends RefCounted
## Anything that hangs from one end and swings: a vine, or a rope somebody has tied to a bough. vine in its
## kit is how long it is, by variant. Somebody holds on to it and says which way it points, and when they
## let go it goes on by itself for a while.
const Cat=preload("res://catalog.gd")
const HEAVY:=9.
var g
var list:=[]             # {"o","top","long","d" the way it points,"v","held"}

static func length(o)->float:
	var v=Cat.entries.get(o.f.get("model",""),{}).get("vine",0.)
	return float(v.get(o.f.get("variant",""),v.values()[0]) if v is Dictionary else v)

func enter(game):
	g=game
	list.clear()
	for o in g.world.objects.values():
		var long:=length(o)
		if long<=0. or not is_instance_valid(o.node):continue
		list.append({"o":o,"top":o.node.global_position,"long":long,"d":Vector3.DOWN,"v":Vector3.ZERO,"held":null,"turn":o.node.global_basis.orthonormalized()})

# [how far, which, how far down it], nearest first.
func near(at:Vector3,reach:float)->Array:
	var out:=[]
	for v in list:
		if v.top.distance_to(at)>v.long+reach:continue
		var q:=Geometry3D.get_closest_point_to_segment(at,v.top+v.d*.3,v.top+v.d*v.long)
		if q.distance_to(at)<=reach:out.append([q.distance_to(at),v,v.top.distance_to(q)])
	out.sort_custom(func(a,b):return a[0]<b[0])
	return out

func show(v:Dictionary):
	if not is_instance_valid(v.o.node):return
	var axis:=Vector3.DOWN.cross(v.d)
	var tip:=Basis(axis.normalized(),Vector3.DOWN.angle_to(v.d)) if axis.length()>.0005 else Basis()
	v.o.node.global_transform=Transform3D(tip*v.turn,v.top)

func tick(dt:float):
	for v in list:
		if v.held!=null:continue
		if v.v.length()<.01 and v.d.dot(Vector3.DOWN)>.99999:continue
		v.v+=(Vector3.DOWN-v.d*Vector3.DOWN.dot(v.d))*HEAVY/v.long*dt*1.4
		v.v*=exp(-dt*.55)
		v.d=(v.d+v.v*dt).normalized()
		v.v-=v.d*v.v.dot(v.d)
		show(v)

func point(v:Dictionary,d:Vector3,going:=Vector3.ZERO):
	v.d=d.normalized()
	v.v=going
	show(v)
