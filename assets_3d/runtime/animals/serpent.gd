extends "res://runtime/animals/creature.gd"
## The body of a snake. Its joints lie along wherever its head has been, over steps and round trunks
## alike, so it goes round a corner instead of swinging round it and a coil is only the way in.
## A clip has one track, front: how high the head is, how far drawn back, how far to one side, its nod,
## the tongue and the jaw. source/generators/snake.py makes both.
const WEAVE:=.075        # metres from side to side as it goes
const WAVE:=.62          # and how long one of those is
const FRONT:=.78         # as much of it as it can lift
const STEP:=.022
const LEAP:=1.1          # further than this at once, and it has been put there
var trail:=PackedVector3Array()   # oldest first
var tilt:=PackedVector3Array()    # which way was up, for each
var up:=Vector3.UP       # which way is up where the head is. A trunk has another idea
var gone_:=0.            # metres, for where it is in its weave
var weave:=0.
var last:=Vector3.INF
var joints:=PackedInt32Array()
var thick_:=PackedFloat32Array()
var gap:=.1
var neck:=.05
var front:=PackedFloat32Array([0,0,0,0,0,0])
var eased:=PackedFloat32Array([0,0,0,0,0,0])

func setup(id:String,dress:String)->bool:
	if not super(id,dress):return false
	var i:=0
	while rig.find_bone("b%d"%i)>=0:
		joints.append(rig.find_bone("b%d"%i))
		thick_.append(rig.get_bone_rest(joints[i]).origin.y)
		i+=1
	neck=-rig.get_bone_rest(joints[0]).origin.z
	gap=rig.get_bone_rest(joints[0]).origin.z-rig.get_bone_rest(joints[1]).origin.z
	# It may be anywhere within its own length of where its head is.
	skin.custom_aabb=AABB(Vector3.ONE*-3.2,Vector3.ONE*6.4)
	return true

func long()->float:return (neck+gap*(joints.size()-1))*size()
func size()->float:return global_basis.get_scale().x

# Curled up here already.
func coil(at:Vector3,wide:=.34,turns:=2.5):
	trail.clear()
	tilt.clear()
	for p in spiral(at,wide,turns):put_down(p)
	last=at

# The way in, from the outside. Each turn lies just inside the one before.
static func spiral(at:Vector3,wide:=.34,turns:=2.5,from:=0.)->PackedVector3Array:
	var out:=PackedVector3Array()
	var n:=int(turns*22)
	for i in n+1:
		var t:=float(i)/n
		var a:=from+t*turns*TAU
		var r:=lerpf(wide,.07,t)
		out.append(at+Vector3(sin(a)*r,0,cos(a)*r))
	return out

func put_down(p:Vector3):
	trail.append(p)
	tilt.append(up)

# Straight out behind it.
func lay():
	trail.clear()
	tilt.clear()
	var back:=-global_basis.z.normalized()
	for i in range(int(long()/.1)+2,-1,-1):put_down(global_position+back*i*.1)
	last=global_position

func play(id:String,speed:=1.,ease_:=.18,again:=false):
	rate=speed
	if id==clip and not again or not moves(kind).has(id):return
	eased=front.duplicate()
	blend=0. if clip else 1.
	over=maxf(.01,ease_)
	clip=id
	clock=0.
	ended=false

func advance(dt:float,draw:=true):
	var set_:=moves(kind)
	if not set_.has(clip):return
	var c:Dictionary=set_[clip]
	clock+=dt*24.*rate
	if c.get("loop",false):clock=fposmod(clock,c.frames)
	elif clock>=c.frames-1:
		clock=c.frames-1
		ended=true
	blend=minf(1.,blend+dt/over)
	look=look.lerp(gaze,minf(1.,dt*5.))
	var v:=sample(c.tracks.front,clock,c.frames,c.get("loop",false))
	var w:=blend*blend*(3.-2.*blend)
	for i in 6:front[i]=lerpf(eased[i],v[i],w)
	if not is_inside_tree():return
	follow(dt)
	if draw:draw_()

# Remembers where it has been, and that it did not go straight.
func follow(dt:float):
	var at:=global_position
	if not last.is_finite() or trail.is_empty():lay()
	elif last.distance_to(at)>LEAP:
		lay()
	var by:=last.distance_to(at)
	last=at
	gone_+=by
	weave=move_toward(weave,1. if by>.0005 and up.y>.7 else 0.,dt*1.5)
	var side:=global_basis.x.normalized()
	var p:=at+side*sin(gone_*TAU/WAVE)*WEAVE*weave*size()
	if trail[-1].distance_to(p)>STEP and by>.0005:put_down(p)
	# No more of it than it is long.
	var most:=int(long()/STEP)+40
	if trail.size()>most*2:
		trail=trail.slice(trail.size()-most)
		tilt=tilt.slice(tilt.size()-most)

func draw_():
	var s:=size()
	var n:=joints.size()
	# Along where it has been, from the head back.
	var flat:=PackedVector3Array()
	var ups:=PackedVector3Array()
	var i:=trail.size()-1
	var from:=trail[i]
	var left:=0.
	var want:=0.
	for k in n+1:
		# The head is the first of them.
		while i>0 and left+from.distance_to(trail[i-1])<want:
			left+=from.distance_to(trail[i-1])
			i-=1
			from=trail[i]
		var q:=from
		if i>0:q=from.move_toward(trail[i-1],want-left)
		else:
			# Out of trail. The rest lies straight.
			var back:=(trail[0]-trail[mini(3,trail.size()-1)]).normalized() if trail.size()>3 else -global_basis.z.normalized()
			q=trail[0]+back*(want-left)
		flat.append(q)
		ups.append(tilt[i])
		want+=(neck if k==0 else gap)*s
	for k in n+1:flat[k]+=ups[k]*(thick_[maxi(0,k-1)]*.92)*s
	# The front of it can be held up, and drawn back.
	var lift:=front[0]*s
	var bend:=deg_to_rad(front[1])
	var m:=0
	while m<n and neck+gap*(m-1)<FRONT:m+=1
	var held_:=flat.duplicate()
	if (lift>.002 or absf(bend)>.02) and up.y>.5:
		var along:=func(k:int)->float:return (0. if k==0 else neck+gap*(k-1))/FRONT
		for k in range(m-1,-1,-1):
			var far:float=(neck if k==0 else gap)*s
			var rise:float=clampf(lift*(smoothstep(0.,1.,1.-along.call(k))-smoothstep(0.,1.,1.-along.call(k+1))),-far*.96,far*.96)
			var way_:Vector3=flat[k]-flat[k+1]
			way_.y=0.
			way_=way_.normalized() if way_.length()>.001 else global_basis.z.normalized()
			# As it comes up it faces whatever it is looking at.
			way_=way_.slerp(Vector3(global_basis.z.x,0,global_basis.z.z).normalized(),clampf((1.-along.call(k))*lift*2.4,0.,.95)) if way_.dot(global_basis.z)>-.98 else way_
			way_=way_.rotated(Vector3.UP,bend*sin(along.call(k)*TAU)*1.4)
			held_[k]=held_[k+1]+way_*sqrt(far*far-rise*rise)+Vector3.UP*(rise+flat[k].y-flat[k+1].y)
		held_[0]+=global_basis.x.normalized()*front[2]*s
	var inv:=rig.global_transform.affine_inverse()
	for k in n:
		var z:Vector3=held_[k]-held_[mini(n,k+2)]
		place(joints[k],inv,held_[k+1],z,ups[k+1])
	# The head looks where it is going, or at whoever it is looking at.
	var ahead:Vector3=held_[0]-held_[1]
	if up.y>.7:ahead=ahead.normalized().slerp(global_basis.z.normalized(),.75 if lift>.05 else .45) if ahead.normalized().dot(global_basis.z.normalized())>-.95 else ahead
	var b:=rig.find_bone("head")
	place(b,inv,held_[0],ahead,ups[0])
	rig.set_bone_pose_rotation(b,rig.get_bone_pose_rotation(b)*Quaternion.from_euler(Vector3(deg_to_rad(front[3])-look.y,look.x*.9,0)))
	rig.set_bone_pose_rotation(rig.find_bone("jaw"),Quaternion(Vector3.RIGHT,deg_to_rad(front[5])))
	rig.set_bone_pose_scale(rig.find_bone("tongue"),Vector3(1,1,1) if front[4]>.15 else Vector3.ONE*.001)
	var t:=rig.find_bone("tongue")
	rig.set_bone_pose_position(t,rig.get_bone_rest(t).origin-Vector3(0,0,.036*(1.-clampf(front[4]*1.6,0.,1.))))

func place(b:int,inv:Transform3D,at:Vector3,z:Vector3,y:Vector3):
	z=z.normalized() if z.length()>.0001 else global_basis.z.normalized()
	var x:=y.cross(z)
	if x.length()<.05:x=global_basis.x
	x=x.normalized()
	rig.set_bone_pose_position(b,inv*at)
	rig.set_bone_pose_rotation(b,(inv.basis.orthonormalized()*Basis(x,z.cross(x),z)).get_rotation_quaternion())
