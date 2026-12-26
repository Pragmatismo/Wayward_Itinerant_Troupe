extends RefCounted
## A wooden jetty out from a Beach or Ocean edge. The edge says whether there is one and
## how far along it is. `x` is across it, `d` is how far out from the edge.
const W=preload("res://world_data.gd")
const Kit=preload("res://kit_mesh.gd")
const OUT=[Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]
const WET=["Beach","Ocean"]
const HALF=1.05          # half the width of the walkway
const HEAD=Vector2(3.1,2.2) # half the width of the end, and how deep it is
const LAND=1.8           # how far it reaches in over the sand
const TOP=.46            # deck above the sand, once clear of the beach
const TIMBER=["7d5c35","8a6840","73532f","83623a"]

static func able(e:Dictionary)->bool:return e.get("landscape","") in WET
static func on(e:Dictionary)->bool:return able(e) and e.get("jetty",false)
static func reach(e:Dictionary)->float:return 13. if e.landscape=="Beach" else 9.
static func place(e:Dictionary,length:float)->float:return clampf(e.get("jetty_at",length*.5),minf(length*.5,3.5),maxf(length*.5,length-3.5))

# Every jetty on a map, as {side, foot, out, along, long, base}.
static func all(doc:Dictionary)->Array:
	var list:=[]
	if not W.active(doc):return list
	var r:=W.box(doc.world)
	for i in 4:
		var e:Dictionary=doc.world.edges[i]
		if not on(e):continue
		var foot:=W.point(r,i,place(e,W.length(r,i)))
		var cell:=Vector2i((foot-OUT[i]*.6).floor())
		list.append({"side":i,"foot":foot,"out":OUT[i],"along":Vector2(-OUT[i].y,OUT[i].x),"long":reach(e),"base":float(doc.get("heights",{}).get("%d,%d"%[cell.x,cell.y],0.))})
	return list

static func height(j:Dictionary,d:float)->float:
	return j.base+.03+(TOP-.03)*smoothstep(-LAND,4.,d)

# Is this point on the boards?
static func under(j:Dictionary,p:Vector2)->bool:
	var q:Vector2=p-j.foot
	var d:float=q.dot(j.out)
	var x:float=absf(q.dot(j.along))
	return d>=-LAND and d<=j.long and (x<=HALF or d>=j.long-HEAD.y and x<=HEAD.x)

static func at(j:Dictionary,d:float,x:=0.)->Vector3:
	var p:Vector2=j.foot+j.out*d+j.along*x
	return Vector3(p.x,height(j,d),p.y)

static func beam(parts:Array,c:String,x:float,y:float,z:float,w:float,h:float,d:float):parts.append(["box",c,x,y,z,w,h,d,0,.88])
static func post(parts:Array,c:String,x:float,low:float,high:float,z:float,r:=.09):parts.append(["round",c,x,(low+high)*.5,z,r*2.,high-low,r*2.,0,.9])

# Drawn with +X along the edge and -Z out to sea, like the rest of the scenery.
static func build(view,j:Dictionary):
	var parts:=[]
	var long:float=j.long
	var n:=ceili((long+LAND)/.27)
	for i in n:
		var d:=-LAND+(i+.5)*(long+LAND)/n
		var wide:=HEAD.x if d>long-HEAD.y else HALF
		var odd:float=[0.,.03,-.02,.015,-.03][i%5]
		beam(parts,TIMBER[(i*7+i/3)%4],odd,height(j,d)-.03,-d,wide*2.+absf(odd),.05,.235)
	# Stringers underneath and pairs of piles down to the sea bed.
	for s in [-1.,1.]:
		beam(parts,"5c4327",s*(HALF-.18),j.base+TOP-.16,-(long+3.4)*.5,.12,.17,long-3.4)
		beam(parts,"5c4327",0,j.base+TOP-.16,-(long-HEAD.y*.5)-s*(HEAD.y*.5-.2),HEAD.x*2.-.3,.17,.12)
	for i in 5:
		var d:=2.4+i*(long-HEAD.y-3.)/4.
		for s in [-1.,1.]:
			var y:=height(j,d)
			post(parts,"5c4327",s*(HALF+.04),-3.2,y+(.86 if i%2==0 else .16),-d)
			if i%2==0:post(parts,"d9cda9",s*(HALF+.04),y+.80,y+.89,-d,.098)
	for x in [-HEAD.x+.1,-1.05,1.05,HEAD.x-.1]:
		for d in [long-.1,long-HEAD.y+.1]:
			if absf(x)<2. and d<long-1.:continue
			post(parts,"5c4327",x,-3.4,j.base+TOP+(.62 if absf(x)>2. else .24),-d,.105)
	# Slack rope between the tall posts.
	for s in [-1.,1.]:
		for i in [0,2]:
			var a:float=2.4+i*(long-HEAD.y-3.)/4.
			var b:float=2.4+(i+2)*(long-HEAD.y-3.)/4.
			var last:=Vector3.ZERO
			for k in 9:
				var t:=k/8.
				var d:=lerpf(a,b,t)
				var q:=Vector3(s*(HALF+.04),height(j,d)+.72-.26*sin(PI*t),-d)
				if k:
					var gap:=q-last
					parts.append(["round","b98a4d",(q.x+last.x)*.5,(q.y+last.y)*.5,(q.z+last.z)*.5,.034,gap.length()+.01,.034,0,.95,0,-rad_to_deg(atan2(gap.z,gap.y))*-1.])
				last=q
	var y:float=j.base+TOP
	# Bollards, a bench, a lamp, a ring for throwing and a box nobody opens.
	for x in [-2.3,2.3]:
		post(parts,"23272d",x,y,y+.26,-(long-.28),.085)
		parts.append(["round","23272d",x,y+.27,-(long-.28),.26,.06,.26,0,.6])
	for x in [-2.75,-1.55]:beam(parts,"5c4327",x,y+.20,-(long-HEAD.y+.42),.08,.40,.36)
	for d in [.30,.44,.58]:beam(parts,"8a6840",-2.15,y+.42,-(long-HEAD.y+d),1.55,.04,.115)
	post(parts,"27344f",HEAD.x-.22,y,y+2.55,-(long-HEAD.y+.25),.045)
	beam(parts,"27344f",HEAD.x-.42,y+2.52,-(long-HEAD.y+.25),.46,.045,.045)
	parts.append(["lamp","f3e6b8",HEAD.x-.60,y+2.38,-(long-HEAD.y+.25),.15,.20,.15,0,.3])
	parts.append(["box","27344f",HEAD.x-.60,y+2.50,-(long-HEAD.y+.25),.22,.03,.22,0,.5])
	beam(parts,"a3272c",1.72,y+.20,-(long-HEAD.y+.30),.62,.40,.40)
	beam(parts,"d9cda9",1.72,y+.415,-(long-HEAD.y+.30),.66,.04,.44)
	# The notice at the landward end.
	for x in [-.42,.42]:post(parts,"5c4327",HALF+.62+x,j.base,j.base+1.62,LAND-.35,.04)
	beam(parts,"27344f",HALF+.62,j.base+1.22,LAND-.35,1.06,.66,.05)
	beam(parts,"d9cda9",HALF+.62,j.base+1.22,LAND-.315,.98,.58,.02)
	var node:=MeshInstance3D.new()
	node.name="Jetty"
	node.mesh=Kit.build(parts)
	node.position=Vector3(j.foot.x,0,j.foot.y)
	node.basis=Basis(Vector3(-j.out.y,0,j.out.x),Vector3.UP,Vector3(-j.out.x,0,-j.out.y))
	view.add_child(node)
	for line in [["DAY TRIPS",.13,64,"a3272c"],["Please wait here.\nNot there.",-.11,30,"27344f"]]:
		var sign_:=Label3D.new()
		sign_.text=line[0]
		sign_.font_size=line[2]
		sign_.pixel_size=.0030
		sign_.outline_size=0
		sign_.modulate=Color(line[3])
		sign_.position=Vector3(HALF+.62,j.base+1.22+line[1],LAND-.30)
		node.add_child(sign_)
	solid(view,node,j)

# Something to stand on, and something for swimmers to go round.
static func solid(view,node:Node3D,j:Dictionary):
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long:float=j.long
	var rows:=[-LAND-.4,-LAND,-.8,.4,1.6,2.8,4.,long-HEAD.y]
	for i in range(1,rows.size()):quad(st,j,HALF,rows[i-1],rows[i])
	quad(st,j,HEAD.x,long-HEAD.y,long)
	view.terrain.collide(node,st.commit())
	for box in [[HALF-.1,2.6,long-HEAD.y],[HEAD.x-.1,long-HEAD.y,long]]:
		var body:=StaticBody3D.new()
		body.collision_layer=3
		var shape:=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(box[0]*2.,3.4,box[2]-box[1])
		shape.position=Vector3(0,j.base+TOP-.22-1.7,-(box[1]+box[2])*.5)
		body.add_child(shape)
		node.add_child(body)

static func quad(st:SurfaceTool,j:Dictionary,wide:float,a:float,b:float):
	var ya:float=height(j,a) if a>=-LAND else j.base-.05
	var yb:float=height(j,b)
	for v in [Vector3(-wide,ya,-a),Vector3(-wide,yb,-b),Vector3(wide,yb,-b),Vector3(-wide,ya,-a),Vector3(wide,yb,-b),Vector3(wide,ya,-a)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)

# Where a fence or wall would otherwise shut it off.
static func fences(view,j:Dictionary,yaw:float):
	for x in [-HEAD.x-.05,HEAD.x+.05]:
		var p:Vector2=j.foot+j.along*x+j.out*(j.long-HEAD.y*.5)
		view.collision(Vector3(.1,20,HEAD.y),Vector3(p.x,0,p.y),yaw)
	for x in [-1.,1.]:
		var p:Vector2=j.foot+j.along*x*(HALF+.05)+j.out*(j.long-HEAD.y)*.5
		view.collision(Vector3(.1,20,j.long-HEAD.y),Vector3(p.x,0,p.y),yaw)
		p=j.foot+j.along*x*(HALF+HEAD.x)*.5+j.out*(j.long-HEAD.y)
		view.collision(Vector3(HEAD.x-HALF,20,.1),Vector3(p.x,0,p.y),yaw)
	var end:Vector2=j.foot+j.out*(j.long+.05)
	view.collision(Vector3(HEAD.x*2.,20,.1),Vector3(end.x,0,end.y),yaw)
