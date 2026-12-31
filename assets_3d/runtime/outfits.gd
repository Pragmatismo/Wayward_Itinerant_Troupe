extends RefCounted
## Wardrobe previews never replace the clothes saved for an interaction.
const Layers=preload("res://layers.gd")
const Garment=preload("res://garment.gd")
const Outer=preload("res://outerwear_mesh.gd")
const Jewellery=preload("res://jewellery.gd")
var layers={"Attached clothing":true,"Base layer":true,"Jewellery":true,"Tattoos":true}
var include_staff=false
var situation=""
var skipped=0
var pending=[]
var rng=RandomNumberGenerator.new()
var library=Garment.new()
var outer_pool={}
var jewels={}
var garments={}
var fitted={}
var surfaces={}
var tucked={}

func load_items(base):
	if outer_pool:return
	# Studio and Sunward have separate Godot user directories.
	library.folder=OS.get_data_dir().path_join("godot/app_userdata/Wayward · Character Studio/wardrobe/clothing")
	library.read_catalogue(base)
	for item in library.items.values():
		if item.frequency<=0:continue
		if not garments.has(item.family):garments[item.family]=[]
		garments[item.family].append(item)
	for item in JSON.parse_string(Layers.text(base+"/clothing/attached.json")):
		if not outer_pool.has(item.slot):outer_pool[item.slot]=[]
		outer_pool[item.slot].append(item)
		attached_ids[item.id]=item
	for item in JSON.parse_string(Layers.text(base+"/clothing/jewellery.json")):
		if not jewels.has(item.slot):jewels[item.slot]=[]
		jewels[item.slot].append(item)
		jewel_ids[item.id]=item

func any_of(options):
	return options[rng.randi_range(0,options.size()-1)]

func status():
	if pending:return "Updating %d more…" % pending.size()
	return "%d kept their outfit · no suitable match" % skipped if skipped else ""

func render_all(game):
	pending=game.people.duplicate()

func preview_for(p):
	if not situation or (not include_staff and p.mind and p.mind.has("shift")):return {}
	var body=p.identity.get("appearance",{})
	if not body.has("wardrobe"):return {}
	return filtered(body,situation)

func apply_situation(game,tag,reroll=false):
	situation=tag
	skipped=0
	for p in game.people:
		p.preview={}
		if not include_staff and p.mind and p.mind.has("shift"):continue
		var body=p.identity.get("appearance",{})
		if tag:
			p.preview=preview_for(p)
			if not p.preview:skipped+=1
		elif reroll:
			var fresh={}
			if p.mind and p.mind.has("shift"):
				fresh=p.identity.get("role_look",{})
				if p.mind.has("shift") and p.mind.shift.job.uniform:
					var chosen=Rules.choose(catalogue,p.mind.shift.job.uniform,p.identity.model)
					chosen=game.shifts.Jobs.outfit(p.identity.get("personal_items",{}),p.mind.shift.job.uniform,chosen)
					fresh=book.resolve_recipe(Rules.recipe(chosen),library.items,attached_ids,jewel_ids)
			elif body.has("wardrobe"):
				p.identity.personal_items=Rules.choose(catalogue,body.wardrobe,p.identity.model)
				fresh=game.shifts.resolve(game,p.identity.personal_items)
			else:fresh=p.identity.get("everyday",{})
			if fresh:
				if p.mind.has("shift"):p.mind.shift.uniform=fresh
				else:p.identity.everyday=fresh
				p.identity.role_look=fresh
				if p.before_swim:p.before_swim=fresh
				elif p.job and p.job.leader==p and p.job.saved_look:p.job.saved_look=fresh
				else:p.outfit=fresh
	render_all(game)

func filtered(body,tag):
	var pool={}
	for slot in catalogue:
		pool[slot]=catalogue[slot].filter(func(item):return tag in book.flags(item[2],item[0]))
	for attempt in 6:
		var selected=Rules.choose(pool,body.wardrobe,body.model)
		if not selected.has("full") and not selected.get("body","").begins_with("nightshirt/"):
			if not selected.has("bottoms") and not selected.has("legs"):continue
			if tag!="swimming" and not selected.has("tops") and not selected.has("body"):continue
		return book.resolve_recipe(Rules.recipe(selected),library.items,attached_ids,jewel_ids)
	return {}

# Something from the shop, for anybody who came without. Always the same for the same person.
func bought(tag,who,model):
	var pick=func(slot):
		var rack=catalogue.get(slot,[]).filter(func(item):return tag in book.flags(item[2],item[0]))
		return rack[absi(hash(str(who)+slot))%rack.size()][2] if rack else ""
	var selected={}
	if model=="leo":selected.bottoms=pick.call("bottoms")
	elif absi(hash(who))%2 and pick.call("full"):selected.full=pick.call("full")
	else:for slot in ["tops","bottoms"]:selected[slot]=pick.call(slot)
	if "" in selected.values():return {}
	return book.resolve_recipe(Rules.recipe(selected),library.items,attached_ids,jewel_ids)

func tick():
	# Spread expensive first-time mesh builds across rendered frames.
	var start=Time.get_ticks_usec()
	while pending:
		var actor=pending.pop_back()
		if is_instance_valid(actor) and not actor.is_queued_for_deletion():render(actor)
		if Time.get_ticks_usec()-start>4500:break

func undress(p):
	p.outfit={}
	render(p)

func dress(p,recipe):
	p.outfit=recipe
	render(p)

# The hat somebody has on, as a thing by itself: upright, on the ground, the size of the others.
var loose={}
func loose_hat(p):
	var choice=p.outfit.outer.head
	var b=p.body
	var design=p.identity.get("appearance",b.Appearance.preset(p.identity.model))
	var id=JSON.stringify(design).sha256_text()+choice[0].id+str(choice[1])
	if loose.has(id):return loose[id]
	var made=fitted[id] if fitted.has(id) else Outer.new().make(b,design,choice[0],choice[1])
	var unit:float=b.spec.scale
	var out:=ArrayMesh.new()
	for s in made.get_surface_count():
		var from=made.surface_get_arrays(s)
		var points:PackedVector3Array=from[Mesh.ARRAY_VERTEX]
		var order:PackedInt32Array=from[Mesh.ARRAY_INDEX] if from[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
		# A mask and ties stay where they are.
		var keep:=PackedInt32Array()
		for i in range(0,order.size(),3):
			if points[order[i]].y>1.69*unit and points[order[i+1]].y>1.69*unit and points[order[i+2]].y>1.69*unit:keep.append_array([order[i],order[i+1],order[i+2]])
		if keep.is_empty():continue
		var low:=INF
		for i in keep:low=minf(low,points[i].y)
		# Only the corners that are left, one after another.
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		var there:=PackedVector3Array()
		var way:=PackedVector3Array()
		var paint:=PackedColorArray()
		var uv:=PackedVector2Array()
		for i in keep:
			there.append((points[i]/unit-Vector3(0,low/unit,-.006))*.9)
			way.append(from[Mesh.ARRAY_NORMAL][i])
			if from[Mesh.ARRAY_COLOR]:paint.append(from[Mesh.ARRAY_COLOR][i])
			if from[Mesh.ARRAY_TEX_UV]:uv.append(from[Mesh.ARRAY_TEX_UV][i])
		a[Mesh.ARRAY_VERTEX]=there
		a[Mesh.ARRAY_NORMAL]=way
		if paint:a[Mesh.ARRAY_COLOR]=paint
		if uv:a[Mesh.ARRAY_TEX_UV]=uv
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		out.surface_set_material(out.get_surface_count()-1,made.surface_get_material(s))
	loose[id]=out
	return out

func render(p):
	for layer in p.layers:layer.free()
	p.layers.clear()
	var b=p.body
	if p.bare_meshes:
		b.detail_meshes=p.bare_meshes
		p.bare_meshes={}
		b.body_mesh.mesh=b.detail_meshes[b.active_detail]
	b.body_mesh.set_surface_override_material(0,null)

	if not layers.Tattoos:
		for i in b.body_mesh.mesh.get_surface_count():
			var skin=b.body_mesh.mesh.surface_get_material(i)
			if skin is ShaderMaterial and skin.shader==b.Appearance.SKIN:
				var copy=skin.duplicate()
				copy.set_shader_parameter("count",0)
				b.body_mesh.set_surface_override_material(i,copy)
	else:
		for i in range(1,b.body_mesh.mesh.get_surface_count()):b.body_mesh.set_surface_override_material(i,null)
	var look=p.preview if p.preview else p.outfit
	if not look:return
	var design=p.identity.get("appearance",b.Appearance.preset(p.identity.model))
	var key=JSON.stringify(design).sha256_text()
	if layers["Attached clothing"] and look.outer.has("head"):
		p.bare_meshes=b.detail_meshes
		if not tucked.has(key):
			var set_meshes={}
			for level in b.detail_meshes:
				set_meshes[level]=Outer.tuck_hair(b.detail_meshes[level],b.spec.scale)
			tucked[key]=set_meshes
		b.detail_meshes=tucked[key]
		b.body_mesh.mesh=b.detail_meshes[b.active_detail]
	if layers["Base layer"] and look.base:
		var paint=Garment.new()
		paint.items=library.items
		paint.textures=library.textures
		paint.worn=look.base
		paint.fit(b)
		paint.display()
		if not layers.Tattoos:b.body_mesh.get_surface_override_material(0).set_shader_parameter("count",0)
	for slot in look.outer if layers["Attached clothing"] else []:
		var choice=look.outer[slot]
		var id=key+choice[0].id+str(choice[1])
		if not fitted.has(id):fitted[id]=Outer.new().make(b,design,choice[0],choice[1])
		var node=MeshInstance3D.new()
		node.mesh=fitted[id]
		node.skin=b.body_mesh.skin
		node.skeleton=NodePath("../..")
		b.body_mesh.add_child(node)
		p.layers.append(node)
	for slot in look.extras if layers.Jewellery else []:
		accessory(p,design,key,slot,look.extras[slot])

func accessory(p,design,key,slot,item):
	var b=p.body
	var id=key+slot+JSON.stringify(item)
	if not fitted.has(id):
		var j=Jewellery.new()
		j.fit(b,design,surfaces.get(key,b.Appearance.skins.get(JSON.stringify(design))))
		surfaces[key]=j.surface
		j.wear(slot,item)
		var piece=j.pieces[slot]
		fitted[id]=[piece.mesh,piece.get_meta("joint")]
		piece.free()
	var attach=BoneAttachment3D.new()
	b.rig.add_child(attach)
	attach.bone_name=fitted[id][1]
	var node=MeshInstance3D.new()
	node.mesh=fitted[id][0]
	node.basis=b.rig.get_bone_global_rest(b.rig.find_bone(attach.bone_name)).basis.inverse()
	attach.add_child(node)
	p.layers.append(attach)
	attach.visible=b.body_mesh.visible

var book=preload("res://looks.gd").new()
const Rules=preload("res://wardrobe_rules.gd")
var catalogue={}

func personal(body,swimming=false):
	if not body.has("wardrobe"):return {}
	var pool=catalogue
	if swimming:
		pool={}
		for slot in ["tops","bottoms","full"]:
			pool[slot]=[]
			for item in catalogue[slot]:
				if "swimming" in book.flags(item[2],item[0]):pool[slot].append(item)
	var access=body.wardrobe
	if swimming:
		# Require a permitted suit when it is the only swimming option.
		access=access.duplicate(true)
		for key in pool:
			if not access.has(key):continue
			var rule=access[key]
			if Rules.probability_value(rule,key,"chance","",body.model)<=0:continue
			rule.chance=100
			rule.get("overrides",{}).get(body.model,{}).erase("chance")
	var selected=Rules.choose(pool,access,body.model)
	if swimming and not selected.has("full") and not selected.has("bottoms"):return {}
	return book.resolve_recipe(Rules.recipe(selected),library.items,attached_ids,jewel_ids)

var attached_ids={}
var jewel_ids={}

func reload_looks(base):
	load_items(base)
	var folder=library.folder.get_base_dir()
	book.read(base,folder)
	for piece in JSON.parse_string(Layers.text(base+"/clothing/jewellery.json")):
		jewel_ids[piece.id]=book.jewellery(piece,folder.path_join("jewellery"))

	catalogue=Rules.catalogue(library,attached_ids.values(),jewel_ids)

