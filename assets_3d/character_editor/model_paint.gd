extends RefCounted
## Pick the posed surface, then recover the same neutral coordinates used by
## fabric.gdshader. Build the triangle index once per pose, only on demand.
const Garments=preload("res://garment.gd")
var garment=null
var length_factor=1.
var stage
var canvas
var mesh=TriangleMesh.new()
var faces=PackedVector3Array()
var neutral=PackedVector3Array()
var blocked=PackedByteArray()
var dirty=true
var active=false
var prior=Vector2.ZERO
var last={}
var family=""
var shoulder=0.

func setup(view,plan):
	stage=view
	canvas=plan
	stage.gui_input.connect(input)

func invalidate():
	dirty=true
	stop()

func stop():
	if active:canvas.drawing=false
	active=false
	last={}

func rebuild():
	var skin=stage.body_mesh.skin
	var matrices=[]
	for i in skin.get_bind_count():
		matrices.append(stage.rig.get_bone_global_pose(skin.get_bind_bone(i))*skin.get_bind_pose(i))
	var body=garment.mesh if garment else stage.body_mesh.mesh
	faces.clear()
	neutral.clear()
	blocked.clear()
	for surface in body.get_surface_count():
		if garment and surface>0:continue # Rigid uniform accessories have no fabric UVs.
		var a=body.surface_get_arrays(surface)
		var positions=a[Mesh.ARRAY_VERTEX]
		var weights=a[Mesh.ARRAY_WEIGHTS]
		var joints=a[Mesh.ARRAY_BONES]
		var idx=a[Mesh.ARRAY_INDEX]
		var uv=a[Mesh.ARRAY_TEX_UV]
		var xy=a[Mesh.ARRAY_TEX_UV2]
		var rest=PackedVector3Array()
		rest.resize(positions.size())
		for i in positions.size():
			var p=positions[i]
			var point=Vector3.ZERO
			for j in range(i*4,i*4+4):
				if weights[j]>0.:point+=(matrices[joints[j]]*p)*weights[j]
			positions[i]=point
			if garment:rest[i]=Vector3(uv[i].x,uv[i].y,0)
			elif surface==0:rest[i]=Vector3(xy[i].x,xy[i].y,uv[i].x)
		for i in idx:
			faces.append(positions[i])
			neutral.append(rest[i])
		for i in range(0,idx.size(),3):
			blocked.append(int(surface!=0 or uv[idx[i]].y<0.))
	mesh.create_from_faces(faces)
	shoulder=.188 if stage.spec.id=="mara" else .212
	dirty=false

func pick(screen):
	if dirty:rebuild()
	var cam=stage.camera
	var inverse=stage.rig.global_transform.affine_inverse()
	var hit=mesh.intersect_ray(inverse*cam.project_ray_origin(screen),inverse.basis*cam.project_ray_normal(screen))
	if not hit or blocked[hit.face_index]:return {}
	var i=hit.face_index*3
	var w=Geometry3D.get_triangle_barycentric_coords(hit.position,faces[i],faces[i+1],faces[i+2])
	var p=neutral[i]*w.x+neutral[i+1]*w.y+neutral[i+2]*w.z
	if garment:
		var at=Vector2i(p.x*1024,p.y*512)
		var hit_panel=canvas.atlas_hit(at)
		if hit_panel:hit_panel.p=p
		return hit_panel
	return project(p)

# Keep this projection paired with pattern_point() in fabric.gdshader.
func project(p):
	var x=absf(p.x)
	var anchor=1000. if family=="socks" else (320. if family in ["shorts","yoga"] else 0.)
	var y=floori(anchor+((1.53-p.y)*660.-anchor)/length_factor)-Garments.ROWS[family][0]
	if y<0 or y>=canvas.image.get_height():return {}
	var z=p.z
	var col=256.
	var arm=p.y>.65 and x>shoulder-.017+clampf(1.31-p.y,0.,.44)*.148
	if arm:
		if family not in ["tee","pyjamas","crop"]:return {}
		var axis=shoulder+clampf((1.445-p.y)*.23,0.,.119)
		z-=clampf((1.15-p.y)*.16,-.006,.052)
		col+=signf(p.x)*(201.+54.*atan2(x-axis,maxf(.0001,absf(z)))*.63662)
	else:
		z+=.02*smoothstep(.01,.28,p.y)*(1.-smoothstep(.3,.49,p.y))
		var angle=atan2(x*.74,maxf(.0001,absf(z)))*.63662
		angle=lerpf(angle,clampf(x/(shoulder-.017),0.,1.),smoothstep(1.345,1.475,p.y))
		var leg=atan2(x-.098,maxf(.0001,absf(z)))*.63662
		col+=signf(p.x)*lerpf(73.+72.*leg,145.*angle,smoothstep(.833,.945,p.y))
	return {"side":int(z<0.),"at":Vector2i(floori(1024.-col if z<0. else col),y),"p":p,"arm":arm}

func input(event):
	if not family:return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		stop()
		if not event.pressed:return
		last=pick(event.position)
		if not last:return
		canvas.side=last.side
		canvas.press(last.at,canvas.tool in ["Brush","Eraser"])
		active=canvas.drawing
		prior=event.position
	elif active and event is InputEventMouseMotion:
		if not event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			stop()
			return
		if canvas.tool in ["Brush","Eraser"]:
			# Sample between motion events. Do not join across empty space,
			# a sleeve seam or the gap between limbs.
			var steps=clampi(ceili(prior.distance_to(event.position)/3.),1,128)
			for i in range(1,steps+1):
				var hit=pick(prior.lerp(event.position,float(i)/steps))
				if hit:
					canvas.side=hit.side
					if not last or last.side!=hit.side or last.arm!=hit.arm or last.p.distance_to(hit.p)>.06 or last.at.distance_to(hit.at)>45:
						canvas.previous=hit.at
					canvas.drag(hit.at,false)
				last=hit
			canvas.refresh()
		else:
			var hit=pick(event.position)
			if hit and hit.side==canvas.side:canvas.drag(hit.at)
		prior=event.position
