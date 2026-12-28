extends RefCounted
## Diagnostic only. Cell centres sample the same shelter and painted layers as the sandbox.
const Layers=preload("res://layers.gd")
const Plan=preload("res://plan.gd")
const LAYERS=["Overall appeal","Beauty","Fun","Relaxation","Cleanliness","Weather","Population","Crowd effect","Staff areas"]
const WEATHER=[0,-10,-25,-45,-60,-80,0,0]
var radius=[2.5,3.5,5.,5.]
var strength=[4.,9.,18.,1.]
var g
var bounds:Rect2i
var config
var static_values=PackedVector3Array()
var shelter=PackedByteArray()
var levels=[]
var details={}
var walls={}
var dirt={}
var density={}
var marks=[]
var weights=Vector3.ONE
var tidy=1.
var social=1.
var weather=0.
var sunset=0.
var layer=0
var staff=false
var image:Image
var texture:ImageTexture
var plane:MeshInstance3D
var mat=StandardMaterial3D.new()
var ramp=Gradient.new()
var revision=-1
var last_view=[]
var beach={}

func point(i):
	return Vector2(bounds.position)+Vector2(i%bounds.size.x,floori(float(i)/bounds.size.x))+Vector2(.5,.5)

func index(q):
	var c=Vector2i(q.floor())-bounds.position
	return c.x+c.y*bounds.size.x if bounds.has_point(c+bounds.position) else -1

func init(game):
	g=game
	config=JSON.parse_string(Layers.text(g.base+"/appeal.json"))
	bounds=g.world.routes.cells
	if not bounds.has_area() or bounds.get_area()>150000:return false
	image=Image.create_empty(bounds.size.x,bounds.size.y,false,Image.FORMAT_RGBA8)
	texture=ImageTexture.create_from_image(image)
	ramp.offsets=PackedFloat32Array([0.,.21,.5,.71,1.])
	ramp.colors=PackedColorArray([Color("7527bb"),Color("fa4056"),Color("ffe676"),Color("7bdd78"),Color("00ae87")])
	mat.albedo_texture=texture
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.render_priority=15
	plane=MeshInstance3D.new()
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.material_override=mat
	g.world.add_child(plane)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	levels.clear()
	beach.clear()
	last_view.clear()
	shelter.resize(bounds.get_area())
	for i in bounds.get_area():
		var q=point(i)
		levels.append(g.behaviour.levels(q))
		var tile=g.world.plan.floor_tiles.get(Plan.cell_key(Vector2i(q.floor())),"")
		if tile.begins_with("beach_"):beach[i]=true
		if g.world.terrain.surf:
			for shore in g.world.terrain.surf.shores:
				if absf((q-shore.start).dot(shore.out))<6.:beach[i]=true
		shelter[i]=int(g.world.daylight.sheltered(g.world.ground(q)))
		for offset in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var corner=q.floor()+offset
			st.set_uv((corner-Vector2(bounds.position))/Vector2(bounds.size))
			st.add_vertex(g.world.ground(corner)+Vector3.UP*.055)
	plane.mesh=st.commit()
	walls.clear()
	for f in g.world.plan.features:
		if f.kind!="Wall":continue
		var ends=Plan.points(f)
		for j in range(1,ends.size()):
			var a=ends[j-1]
			var b=ends[j]
			var lo=((a.min(b)-Vector2.ONE*10)/10.).floor()
			var hi=((a.max(b)+Vector2.ONE*10)/10.).floor()
			for y in range(lo.y,hi.y+1):
				for x in range(lo.x,hi.x+1):
					var k=Vector2(x,y)
					if not walls.has(k):walls[k]=[]
					walls[k].append([a,b])
	build()
	return true

func spread(at,r,apply):
	var segments=walls.get((at/10.).floor(),[])
	var d=ceili(r)
	for y in range(-d,d+1):
		for x in range(-d,d+1):
			var q=at.floor()+Vector2(x+.5,y+.5)
			var falloff=1.-maxf(0.,q.distance_to(at)-.5)/r
			if falloff<=0.:continue
			var i=index(q)
			if i<0:continue
			var blocked=false
			for line in segments:
				if Geometry2D.segment_intersects_segment(at,q,line[0],line[1])!=null:
					blocked=true
					break
			if not blocked:apply.call(i,falloff)

func build():
	details.clear()
	static_values.resize(bounds.get_area())
	var assets={}
	for group in config.assets:
		for key in group.models.split(" "):assets[key]=Vector3(group.values[0],group.values[1],group.values[2])
	for i in bounds.get_area():
		var v=levels[i]
		static_values[i]=Vector3(v.y*7,v.z*7,0)
		if beach.has(i):static_values[i]+=Vector3(12,8,12)
	for o in g.world.objects.values():
		var id=o.f.get("model","")
		if not assets.has(id):continue
		var effect=assets[id]*strength[3]
		spread(o.at,radius[3],func(i,k):
			static_values[i]+=effect*k
			if not details.has(i):details[i]=[]
			details[i].append([o.f.name,effect*k]))
	revision=-1
	last_view.clear()

func stain(at,label,tier,multiplier=1.):
	marks.append([at,tier])
	spread(at,radius[tier],func(i,k):
		if not dirt.has(i):dirt[i]=[0.,[]]
		var value=-strength[tier]*k*multiplier
		dirt[i][0]+=value
		dirt[i][1].append([label,value]))

func update(person):
	var changed={}
	if revision!=g.mess.revision:
		for i in dirt:changed[i]=true
		revision=g.mess.revision
		dirt.clear()
		marks.clear()
		for m in g.mess.items.values():stain(m.at,m.kind,int(config.mess.get(m.kind,1)))
		for bin in g.mess.bins:
			if bin.fill_stage>=90:stain(bin.at,"Bin · %s%%"%bin.fill_stage,2 if bin.fill_stage>100 else 1,clampf(bin.fill_stage/150.,1.,4.))
		for i in dirt:changed[i]=true
	var previous=density
	density={}
	for p in g.local_cast():
		spread(p.here,4.,func(i,_k):density[i]=density.get(i,0)+1)
	for i in previous:
		if previous[i]!=density.get(i,0):changed[i]=true
	for i in density:
		if not previous.has(i):changed[i]=true
	var t=person.mind.get("traits",{}) if person else {}
	weights=Vector3(50+t.get("pleasant",50),50+t.get("fun",50),150-t.get("energy",50))*.01
	tidy=.5+t.get("tidiness",50)*.01
	social=.5+t.get("sociability",50)*.01
	var hour=fposmod(g.minutes/60.,24.)
	weather=WEATHER[g.weather] if g.weather else (g.fair_bonus if hour>=6 and hour<18 else 0)
	sunset=20.*maxf(0.,1.-minf(absf(hour-6.),absf(hour-18.)))
	var view=[weights,tidy,social,layer,staff,weather,sunset]
	if last_view==view and not changed:return
	for i in (changed.keys() if last_view==view else range(bounds.get_area())):
		var n=score(i)
		var c=ramp.sample(clampf(.5+n/120.,0.,1.))
		if layer==8 or (staff and levels[i].x):
			c=Color("ff203f")
			c.a=levels[i].x/3.
		image.set_pixel(i%bounds.size.x,floori(float(i)/bounds.size.x),c)
	last_view=view
	texture.update(image)

func scores(i):
	var v=static_values[i]
	var base=Vector3(tanh(v.x/60.),tanh(v.y/60.),tanh(v.z/60.))*60.*weights
	if not shelter[i]:base.x+=sunset*weights.x
	var clean=60.*tanh(dirt[i][0]/60.)*tidy if dirt.has(i) else 0.
	var sky=0. if shelter[i] else weather
	var count=density.get(i,0)
	var crowd=levels[i].w*mini(count,6)*1.5*social
	var common=clean+sky+crowd
	return [(base.x+base.y+base.z)/3.+common,base.x+common,base.y+common,base.z+common,clean,sky,count,crowd,levels[i].x]

func score(i):
	var v=scores(i)
	return v[6]*10.-40. if layer==6 else v[layer]

func describe(i):
	if i<0:return "Point at the ground to inspect a square."
	var s=scores(i)
	var shared=s[4]+s[5]+s[7]
	var text="%s   %.1f   ·   %s\n"%[LAYERS[layer],s[layer],"Inside" if shelter[i] else "Outside"]
	text+="Beauty %+.1f   Fun %+.1f   Rest %+.1f\n"%[s[1]-shared,s[2]-shared,s[3]-shared]
	text+="Mess %+.1f   Weather %+.1f   Crowd %+.1f\n"%[s[4],s[5],s[7]]
	text+="%d people nearby   ·   Staff level %d"%[s[6],s[8]]
	text+="\nPainted pleasant / fun   %d / %d"%[levels[i].y,levels[i].z]
	if beach.has(i):text+="\nBeach   +12 / +8 / +12"
	if not shelter[i] and sunset:text+="\nGolden hour   +%.1f beauty"%sunset
	for pair in dirt.get(i,[0,[]])[1]:text+="\n%s   %.1f"%pair
	for pair in details.get(i,[]):text+="\n%s   %+.1f / %+.1f / %+.1f"%[pair[0],pair[1].x,pair[1].y,pair[1].z]
	return text
