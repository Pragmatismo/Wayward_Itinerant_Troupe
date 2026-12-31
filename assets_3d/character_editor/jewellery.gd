extends RefCounted
## Each piece is one coloured mesh in the neutral axes of its joint.
## Measure the preview body once, then only move the rigid pieces during playback.
const Attach=preload("res://attachments.gd")
const Party=preload("res://partywear.gd")
const SLOTS={
	"ears":"Earrings", "face":"Face", "high":"High necklace", "low":"Low necklace",
	"wrist_L":"Left wrist", "wrist_R":"Right wrist", "ring_L":"Left ring",
	"ring_R":"Right ring", "ankle_L":"Left ankle", "ankle_R":"Right ankle"
}
const CONTROLS={
	"size":["Detail size",.65,1.5,"Thickness and ornament size. The band stays fitted."],
	"polish":["Polish",0.,1.,"Matte to polished"],
	"colour":["Colourfulness",0.,1.,"Muted to full colour"],
	"condition":["Condition",0.,1.,"Tarnished to new"],
	"style":["Style bias",-1.,1.,"−1 feminine   ·   0 neutral   ·   +1 masculine. A preference only."],
	"smartness":["Smartness",0.,1.,"Casual to formal. For future outfit selection."],
	"frequency":["Frequency",0.,1.,"Relative choice weight for future random selection."]
}
var pieces={}
var surface=TriangleMesh.new()
var rig:Skeleton3D
var unit:float
var hands:float
var shoulder:float
var tool:SurfaceTool
var part_origin:Vector3
var main:Color
var trim:Color
var width:float
static var shapes={}

func fit(stage,design,cached_surface=null):
	pieces.clear()
	rig=stage.rig
	unit=stage.spec.scale
	hands=design.get("hands",0.)*.14
	shoulder=.188 if stage.spec.id=="mara" else .212
	if cached_surface:surface=cached_surface
	else:surface.create_from_faces(stage.detail_meshes.high.get_faces())

func anchor(slot):
	match slot:
		"face":return ["head",Vector3(0,1.674,.092)]
		"ears":return ["head",Vector3(0,1.615,.012)]
		"high":return ["neck",Vector3(0,1.54,0)]
		"low":return ["chest",Vector3(0,1.43,.05)]
	var side=slot.right(1)
	var sign_x=1 if side=="L" else -1
	match slot.get_slice("_",0):
		"wrist":return ["forearm_"+side,Vector3(sign_x*(shoulder+.11),.921,.029)]
		"ring":return ["fingers_"+side,Vector3(sign_x*(shoulder+.119+.005*hands),.757-.133*hands,.042+.006*hands)]
		_:return ["shin_"+side,Vector3(.103*sign_x,.147,-.013)]

func focus(slot):
	var ref=anchor(slot)
	var rest=rig.get_bone_global_rest(rig.find_bone(ref[0])).origin
	return rig.to_global(Attach.joint(rig,ref[0])*(ref[1]*unit-rest))

func follow():
	for slot in pieces:
		var piece=pieces[slot]
		piece.transform=Attach.joint(rig,piece.get_meta("joint"))

func wear(slot,item):
	if pieces.has(slot):
		pieces[slot].free()
		pieces.erase(slot)
	if item.is_empty():return
	var ref=anchor(slot)
	part_origin=rig.get_bone_global_rest(rig.find_bone(ref[0])).origin/unit
	width=item.size
	main=tint(item.metal,item)
	trim=tint(item.accent,item)
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made:String=item.get("shape",item.id)
	match "party" if made in Party.PIECES else item.slot:
		"party":Party.pin(self,made)
		"face":spectacles(item.get("shape",item.id))
		"ears":earrings(item.get("shape",item.id))
		"high","low":necklace(item.get("shape",item.id),ref[1])
		"ring":ring(item.get("shape",item.id),ref[1])
		_:band(item.get("shape",item.id),ref[1])
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=lerpf(.9,.17,item.polish*item.condition)
	material.metallic=.25*item.polish
	material.cull_mode=BaseMaterial3D.CULL_BACK
	tool.set_material(material)
	var piece=MeshInstance3D.new()
	piece.mesh=tool.commit()
	piece.set_meta("joint",ref[0])
	piece.name=slot
	pieces[slot]=piece
	rig.add_child(piece)
	piece.transform=Attach.joint(rig,ref[0])
	tool=null

func tint(code,item):
	var c=Color(code)
	c.s*=item.colour
	return c.darkened(.38*(1.-item.condition)).srgb_to_linear()

func vertex(p,n,c):
	tool.set_normal(n)
	tool.set_color(c)
	tool.add_vertex((p-part_origin)*unit)

func solid(p,r,c,box=false,axes=Basis.IDENTITY):
	if not shapes.has(box):
		var mesh:PrimitiveMesh
		if box:
			mesh=BoxMesh.new()
			mesh.size=Vector3.ONE*2.
		else:
			mesh=SphereMesh.new()
			mesh.radius=1.
			mesh.height=2.
			mesh.radial_segments=10
			mesh.rings=5
		shapes[box]=mesh.get_mesh_arrays()
	var a=shapes[box]
	for i in a[Mesh.ARRAY_INDEX]:
		vertex(p+axes*(a[Mesh.ARRAY_VERTEX][i]*r),axes*(a[Mesh.ARRAY_NORMAL][i]/r).normalized(),c)

func bead(p,r,c):
	solid(p,Vector3.ONE*r,c)

func oval(p,x,z,count=40):
	var path=[]
	for i in count:
		var t=TAU*i/count
		path.append(p+x*sin(t)+z*cos(t))
	return path

# Sweep an elliptical cross section around a closed curve.
func tube(path,r,c,h=0.,axis=Vector3.UP):
	var rings=[]
	for i in path.size():
		var tangent=(path[(i+1)%path.size()]-path[i-1]).normalized()
		var outward=tangent.cross(axis).normalized()
		var up=outward.cross(tangent)
		var row=[]
		for j in 8:
			var a=TAU*j/8
			var offset=outward*r*cos(a)+up*(h if h else r)*sin(a)
			var normal=(outward*cos(a)/r+up*sin(a)/(h if h else r)).normalized()
			row.append([path[i]+offset,normal])
		rings.append(row)
	for i in rings.size():
		for j in 8:
			var a=rings[i-1][j-1]
			var b=rings[i][j-1]
			var c1=rings[i][j]
			var d=rings[i-1][j]
			for v in [a,c1,b,a,d,c1]:vertex(v[0],v[1],c)

func spectacles(id):
	var sun=id.begins_with("sun_")
	var pilot=id=="sun_aviator"
	var thick=id in ["sun_way","sun_cat","opt_square"]
	var radius=(.0038 if thick else .00165)*width
	var half=.035 if sun else .031
	var height=.031 if pilot else (.027 if sun or id=="opt_round" else .02)
	var bridge=Vector3(0,1.68,.122)
	solid(bridge,Vector3(.015,radius,.0025),main,true)
	if pilot:solid(bridge+Vector3.UP*.012,Vector3(.016,.0014,.002),main,true)
	for s in [-1,1]:
		var rim=[]
		var centre=Vector3(s*.038,1.672,.118)
		for i in 40:
			var a=i*TAU/40.
			var u=cos(a)
			var v=sin(a)
			if thick:
				u=signf(u)*pow(absf(u),.58)
				v=signf(v)*pow(absf(v),.58)
			var lift=.013*maxf(u,0.) if id=="sun_cat" else 0.
			if pilot:lift=-.008*maxf(u,0.)*maxf(-v,0.)
			rim.append(centre+Vector3(s*u*half,v*height+lift,-.011*u-.006*u*u))
		tube(rim,radius,main,0.,Vector3.BACK)
		# Leave corrective frames clear. Tint the inset lenses on sunglasses.
		if sun:
			for i in rim.size():
				var edge=trim.lightened(.16*maxf(0.,sin(TAU*i/40.)))
				for pt in [centre,rim[i],rim[i-1]] if s>0 else [centre,rim[i-1],rim[i]]:
					vertex(pt,Vector3.BACK,edge)
		var hinge=rim[0]
		var end=Vector3(s*.089,1.664,-.024)
		var direction=end-hinge
		var axes=Basis(Quaternion(Vector3.BACK,direction.normalized()))
		solid(hinge+direction*.5,Vector3(radius,.003*width,direction.length()*.5),main,true,axes)
		bead(hinge,.0035*width,trim if not sun else main)

func earrings(id):
	for side in [-1,1]:
		var p=Vector3(.101*side,1.634,.013)
		bead(p,.005*width,trim if id.ends_with("hoops") else main)
		if id=="studs":
			bead(p+Vector3.BACK*.004,.006*width,trim)
		elif id=="drops":
			var link=.013*width
			solid(p+Vector3.DOWN*link,Vector3(.002,link,.002),main)
			bead(p+Vector3.DOWN*link*2.,.005*width,main)
			solid(p+Vector3.DOWN*link*2.9,Vector3(.009,.015,.008)*width,trim)
		else:
			var r=(.022 if id=="large_hoops" else .011)*width
			var across=Vector3(.74,0,-.67*side)
			tube(oval(p+Vector3.DOWN*r,across*r,Vector3.UP*r),.0022*width,main,0.,across.cross(Vector3.UP))

func spaced(path,spacing):
	# Redistribute beads by arc length so the slopes have no gaps.
	var curve=Curve3D.new()
	curve.bake_interval=.001
	for pos in path:curve.add_point(pos)
	curve.add_point(path[0])
	var length=curve.get_baked_length()
	var count=maxi(8,roundi(length/spacing))
	var result=[]
	for i in count:result.append(curve.sample_baked(i*length/count))
	return result

func necklace(id,p):
	var high=id in ["velvet","cowrie","collar","choker","fine_chain"]
	var path=[]
	for i in 80:
		var a=TAU*i/80
		var front=maxf(0.,cos(a))
		var pos=Vector3((.065+.01*front)*sin(a),1.52-.125*front*front,.066*cos(a))
		if high:
			var dir=Vector3(sin(a),0,cos(a))
			var hit=surface.intersect_ray((p+dir*.082)*unit,-dir)
			var radius=p.distance_to(hit.position/unit) if hit else .06
			pos=p+dir*(clampf(radius,.054,.068)+.003)
		elif front>0.:
			# Curve around the shoulder before draping over the collarbones.
			pos.z=.07*sqrt(front)
			var hit=surface.intersect_ray(Vector3(pos.x,pos.y,.3)*unit,Vector3.FORWARD)
			if hit:pos.z=maxf(pos.z,hit.position.z/unit+.009)
		path.append(pos)
	if not high:
		for pass_no in 3:
			var filtered=[]
			for i in path.size():
				filtered.append((path[i-1]+2.*path[i]+path[(i+1)%path.size()])*.25)
			path=filtered
	var tip=path[0]
	match id:
		"velvet":
			tube(path,.003*width,main,.009*width)
			for s in [-1,1]:
				solid(tip+Vector3(.012*s,0,.005)*width,Vector3(.013,.007,.004)*width,main,false,Basis(Vector3.BACK,s*.34))
			bead(tip+Vector3.BACK*.009,.005*width,trim)
		"cowrie":
			tube(path,.002*width,main)
			for pos in spaced(path,.015*width):
				solid(pos,Vector3(.006,.01,.006)*width,trim)
				bead(pos+Vector3.DOWN*.01*width,.003*width,main)
		"collar":
			tube(path,.003*width,main,.008*width)
			tube(path,.004*width,trim,.002*width)
		"sunburst","crystal","tags":
			tube(path,.002*width,main)
			var center=tip+Vector3(0,-.019,.012)*width
			bead(tip+Vector3(0,-.005,.006)*width,.006*width,main)
			if id=="sunburst":
				solid(center,Vector3(.016,.016,.006)*width,trim)
				tube(oval(center,Vector3.RIGHT*.018*width,Vector3.UP*.018*width),.003*width,main,0.,Vector3.BACK)
				for i in 12:bead(center+Vector3(cos(i*PI/6),sin(i*PI/6),0)*.022*width,.003*width,main)
			elif id=="crystal":
				solid(center,Vector3(.013,.013,.006)*width,trim,true,Basis(Vector3.BACK,PI/4))
				bead(center+Vector3(0,-.024,0)*width,.005*width,main)
			else:
				for s in [-1,1]:
					solid(center+Vector3(s*.009,-.006,s*.003)*width,Vector3(.01,.019,.002)*width,trim if s>0 else main,true,Basis(Vector3.BACK,s*.33))
		"choker":
			tube(path,.003*width,main,.01*width)
			solid(tip,Vector3(.011,.011,.006)*width,trim)
		"fine_chain":
			tube(path,.0022*width,main)
			bead(tip,.004*width,trim)
		"pearls":
			tube(path,.002*width,main)
			for pos in spaced(path,.0136*width):bead(pos,.0068*width,trim)
		"curb_chain":
			tube(path,.005*width,main)
			for pos in spaced(path,.012*width):bead(pos,.006*width,trim)
		"pendant":
			tube(path,.0023*width,main)
			var face=tip+Vector3(0,-.021,.011)*width
			solid(tip+Vector3(0,-.006,.004)*width,Vector3(.004,.009,.005)*width,main)
			solid(face,Vector3(.017,.018,.006)*width,main)
			solid(face+Vector3.BACK*.005*width,Vector3(.012,.012,.005)*width,trim)

func ring(id,p):
	var path=oval(p,Vector3.RIGHT*.015*(1.+hands),Vector3.BACK*.0115*(1.+hands))
	tube(path,.003*width,main,.0035*width)
	if id=="band":
		tube(path,.0032*width,trim,.001*width)
	if id=="gem":
		var face=path[10 if p.x>0 else 30]
		bead(face,.006*width,main)
		bead(face+Vector3.RIGHT*signf(p.x)*.004,.005*width,trim)

func band(id,p):
	var path=[]
	for i in 32:
		var a=TAU*i/32
		var dir=Vector3(sin(a),0,cos(a))
		var hit=surface.intersect_ray((p+dir*.075)*unit,-dir)
		var radius=p.distance_to(hit.position/unit) if hit else .038
		path.append(p+dir*(clampf(radius,.022,.06)+.004))
	if id.ends_with("_watch"):
		tube(path,.0035*width,main,.013*width)
		watch(id,path[8 if p.x>0 else 24])
	elif id in ["beads","ankle_beads"]:
		tube(path,.0018*width,main)
		for i in range(0,32,2):bead(path[i],.007*width,trim if i%6==0 else main)
	elif id=="anklet":
		tube(path,.002*width,main)
		for i in [-2,0,2]:bead(path[i]+Vector3.DOWN*.004,.0048*width,trim)
	else:
		tube(path,.004*width,main,.007*width)
		for y in [-1,1]:
			var edge=[]
			for pos in path:edge.append(pos+Vector3.UP*.005*y*width)
			tube(edge,.0018*width,trim)

func watch(id,p):
	var out=Vector3.RIGHT*signf(p.x)
	var dial=Basis(Vector3.UP,PI*.5*signf(p.x))
	p+=out*.004*width
	var digital=id=="sport_watch"
	var rim=trim if id=="leather_watch" else main
	var face=Color("142432").srgb_to_linear() if id!="metal_watch" else trim
	solid(p,Vector3(.021,.022,.006)*width,rim,digital,dial)
	p+=out*.005*width
	solid(p,Vector3(.018,.018,.003)*width,face,digital,dial)
	p+=out*.003*width
	if digital:
		# Seven-segment 12:00 display.
		for i in 4:
			for j in 7:
				if not j in [[1,2],[0,1,6,4,3],[0,1,2,3,4,5],[0,1,2,3,4,5]][i]:continue
				var at=[Vector2(0,5),Vector2(2,2.5),Vector2(2,-2.5),Vector2(0,-5),Vector2(-2,-2.5),Vector2(-2,2.5),Vector2.ZERO][j]
				var pos=Vector3(at.x+(i-1.5)*7,at.y,0)*.001*width
				var size_mm=Vector3(2,.54,.5) if j in [0,3,6] else Vector3(.54,2,.5)
				solid(p+dial*pos,size_mm*.001*width,trim,true,dial)
		for y in [-1,1]:bead(p+Vector3.UP*.002*y*width,.0009*width,trim)
	else:
		for i in 12:
			var hand=dial*Basis(Vector3.BACK,TAU*i/12)
			solid(p+hand.y*.015*width,Vector3(.0008,.002,.0005)*width,rim,true,hand)
		for i in [2,10]:
			var hand=dial*Basis(Vector3.BACK,TAU*i/12)
			var length=.006 if i==2 else .004
			solid(p+hand.y*length*width,Vector3(.001,length,.0008)*width,rim,true,hand)
