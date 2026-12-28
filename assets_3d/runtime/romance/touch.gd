extends RefCounted
## Two bodies meeting properly, whatever their heights. The clips get people nearly
## there. These close the last few centimetres: lips to lips, hand in hand.
const Attach=preload("res://attachments.gd")

static func head(p)->Transform3D:return p.body.rig.global_transform*Attach.joint(p.body.rig,"head")

static func mouth(p)->Vector3:
	var size:float=p.body.spec.scale
	return head(p)*(Vector3(0,.014,.110)*size)

static func cheek(p,toward:Vector3)->Vector3:
	var h:=head(p)
	var side:=1. if (h.affine_inverse()*toward).x>0. else -1.
	return h*(Vector3(.066*side,.030,.060)*p.body.spec.scale)

# How far into the kiss this frame is, from the beat's own keys.
static func amount(rows:Array,frame:float)->float:
	if rows.is_empty() or frame<=rows[0][0]:return 0.
	for i in range(1,rows.size()):
		if frame<=rows[i][0]:return lerpf(rows[i-1][1],rows[i][1],(frame-rows[i-1][0])/maxf(1.,rows[i][0]-rows[i-1][0]))
	return rows[-1][1]

# Call once straight after both have been posed. The shorter one goes up on their toes.
static func meet(a,b,how:String,w:float):
	if w<=0.:return
	var from:=mouth(a)
	var to:=mouth(b) if how=="lips" else cheek(b,from)
	var gap:=to-from
	gap-=gap.normalized()*.004
	if gap.length()>.42:return
	var up:=clampf(gap.y,-.11,.11)*w
	(a if up>0. else b).body.origin.global_position.y+=absf(up)
	# The rest of the way down is for the tall one, who bends until they get there.
	if absf(gap.y)>.11:
		var short:=absf(gap.y)*(1.-w)
		var tall=b if up>0. else a
		var sum:=0.
		for i in 4:
			from=mouth(a)
			to=mouth(b) if how=="lips" else cheek(b,from)
			gap=to-from
			var more:=clampf((gap.y*signf(up)-short)*4.2,-sum,.85-sum)
			if absf(more)<.01:break
			stoop(tall,more)
			sum+=more
		from=mouth(a)
		to=mouth(b) if how=="lips" else cheek(b,from)
		gap=to-from
	var flat:=Vector3(gap.x,0,gap.z)*w*.5
	a.body.origin.global_position+=flat
	b.body.origin.global_position-=flat

# Bend from the waist, in radians.
static func stoop(p,by:float):
	var rig=p.body.rig
	var i:int=rig.find_bone("spine")
	var parent:Basis=rig.get_bone_global_pose(rig.get_bone_parent(i)).basis.orthonormalized()
	var across:Vector3=Attach.joint(rig,"spine").basis.x
	rig.set_bone_pose_rotation(i,(parent.inverse()*Basis(across,by)*parent*Basis(rig.get_bone_pose_rotation(i))).get_rotation_quaternion())

# Both reach for the same point, with w from 0 to 1. side is the hand each one uses.
static func join(a,side_a:String,b,side_b:String,w:float,low:=.0):
	if w<=0.:return
	var sa:Vector3=a.body.rig.global_transform*Attach.joint(a.body.rig,"upper_arm_"+side_a).origin
	var sb:Vector3=b.body.rig.global_transform*Attach.joint(b.body.rig,"upper_arm_"+side_b).origin
	var gap:=Vector2(sa.x-sb.x,sa.z-sb.z).length()
	var drop:=sqrt(maxf(.01,.235-gap*gap*.25))-low
	var at:Vector3=(sa+sb)*.5
	at.y=minf(sa.y,sb.y)-drop
	hand(a,side_a,at+(sa-at).normalized()*.012,w)
	hand(b,side_b,at+(sb-at).normalized()*.012,w)

static func hand(p,side:String,point:Vector3,w:float):
	var rig=p.body.rig
	var local:Vector3=rig.global_transform.affine_inverse()*point
	var shoulder:Vector3=Attach.joint(rig,"upper_arm_"+side).origin
	var way:=(local-shoulder).normalized()
	var goal:=Transform3D(Basis(Quaternion(Vector3.DOWN,way)),local-way*.085*p.body.spec.scale)
	Attach.reach(rig,side,goal,w)
	Attach.curl(rig,side,w*.55)
