extends RefCounted
## One sandbox-wide mix. Generate choices separately from the simulation RNG.
const Garment=preload("res://garment.gd")
const Outer=preload("res://outerwear_mesh.gd")
const Jewellery=preload("res://jewellery.gd")
const DEFAULTS={"swim":30,"suit":30,"bikini":60,"tee":100,"bottom":100,"yoga":25,"socks":30,
	"head":25,"body":15,"legs":15,"feet":20,"ears":25,"neck":25,"wrist":30,"ring":10,"ankle":10}
const PRESETS={
	"Mixed":{},
	"Pool":{"swim":100,"socks":0,"head":25,"body":0,"legs":0,"feet":0},
	"Casual":{"swim":0,"body":0,"legs":0,"feet":10},
	"Layers":{"swim":0,"socks":100,"head":90,"body":100,"legs":80,"feet":100}
}
var chances=DEFAULTS.duplicate()
var applied={}
var enabled=false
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
	for item in JSON.parse_string(FileAccess.get_file_as_string(base+"/clothing/attached.json")):
		if not outer_pool.has(item.slot):outer_pool[item.slot]=[]
		outer_pool[item.slot].append(item)
		attached_ids[item.id]=item
	for item in JSON.parse_string(FileAccess.get_file_as_string(base+"/clothing/jewellery.json")):
		if not jewels.has(item.slot):jewels[item.slot]=[]
		jewels[item.slot].append(item)
		jewel_ids[item.id]=item

func preset(key):
	chances=DEFAULTS.duplicate()
	chances.merge(PRESETS[key],true)

func roll(key):
	return rng.randi_range(1,100)<=applied[key]

func any_of(options):
	return options[rng.randi_range(0,options.size()-1)]

func fabric(family):
	var pool=garments[family]
	var weights=PackedFloat32Array()
	for item in pool:weights.append(item.frequency)
	return pool[rng.rand_weighted(weights)].id

func generate():
	var base={}
	if roll("swim"):
		if roll("suit"):base.full=fabric("swimsuit")
		elif roll("bikini"):
			base.tops=fabric("bikini_top")
			var match_id=base.tops.replace("bikini_top_","bikini_bottom_")
			base.bottoms=match_id if library.items.has(match_id) else fabric("bikini_bottom")
		else:base.bottoms=fabric("briefs")
	else:
		if roll("tee"):base.tops=fabric("tee")
		if roll("bottom"):base.bottoms=fabric("yoga" if roll("yoga") else "shorts")
	if roll("socks"):base.feet=fabric("socks")
	var outer={}
	for key in outer_pool:
		if roll(key):
			var item=any_of(outer_pool[key])
			outer[key]=[item,rng.randi_range(0,item.variants.size()-1)]
	var extras={}
	for key in ["ears","neck","wrist","ring","ankle"]:
		if not roll(key):continue
		var slot=key
		if key=="neck":slot=any_of(["high","low"])
		elif key!="ears":slot+=any_of(["_L","_R"])
		extras[slot]=any_of(jewels[slot.get_slice("_",0)])
	return {"base":base,"outer":outer,"extras":extras}

func randomise(game):
	load_items(game.base)
	enabled=true
	applied=chances.duplicate()
	pending=game.people.duplicate()
	pending.erase(game.player)
	dress(game.player)

func tick():
	# Spread expensive first-time mesh builds across rendered frames.
	var start=Time.get_ticks_usec()
	while pending:
		var actor=pending.pop_back()
		if is_instance_valid(actor) and not actor.is_queued_for_deletion():dress(actor)
		if Time.get_ticks_usec()-start>4500:break

func clear(game):
	enabled=false
	pending.clear()
	for p in game.people:
		if p.job and p.job.leader==p:p.job.saved_look={}
		undress(p)
		p.before_swim={}
		if p.mind:
			p.mind.look="None"
			p.mind.dry=0.

func undress(p):
	for layer in p.layers:layer.free()
	p.layers.clear()
	p.outfit={}
	var b=p.body
	if p.bare_meshes:
		b.detail_meshes=p.bare_meshes
		p.bare_meshes={}
		b.body_mesh.mesh=b.detail_meshes[b.active_detail]
	b.body_mesh.set_surface_override_material(0,null)

func dress(p,recipe={}):
	if not recipe and p.identity.get("role_look",{}):
		var fresh=p.identity.role_look
		if p.identity.personal:
			fresh=personal(p.identity.appearance)
			p.identity.everyday=fresh
		if p.before_swim:
			p.before_swim=fresh
			return
		if p.job and p.job.leader==p and p.job.saved_look:
			p.job.saved_look=fresh
			return
		recipe=fresh
	if p.mind and not recipe:
		p.mind.look="Sandbox roll"
	if not recipe:
		if p.before_swim:
			p.before_swim=generate()
			return
		if p.job and p.job.leader==p and p.job.saved_look:
			p.job.saved_look=generate()
			return
	undress(p)
	var b=p.body
	var design=p.identity.get("appearance",b.Appearance.preset(p.identity.model))
	var key=JSON.stringify(design).sha256_text()
	var look=recipe if recipe else generate()
	p.outfit=look
	if look.outer.has("head"):
		p.bare_meshes=b.detail_meshes
		if not tucked.has(key):
			var set_meshes={}
			for level in b.detail_meshes:
				set_meshes[level]=Outer.tuck_hair(b.detail_meshes[level],b.spec.scale)
			tucked[key]=set_meshes
		b.detail_meshes=tucked[key]
		b.body_mesh.mesh=b.detail_meshes[b.active_detail]
	if look.base:
		var paint=Garment.new()
		paint.items=library.items
		paint.textures=library.textures
		paint.worn=look.base
		paint.fit(b)
		paint.display()
	for slot in look.outer:
		var choice=look.outer[slot]
		var id=key+choice[0].id+str(choice[1])
		if not fitted.has(id):fitted[id]=Outer.new().make(b,design,choice[0],choice[1])
		var node=MeshInstance3D.new()
		node.mesh=fitted[id]
		node.skin=b.body_mesh.skin
		node.skeleton=NodePath("../..")
		b.body_mesh.add_child(node)
		p.layers.append(node)
	for slot in look.extras:
		accessory(p,design,key,slot,look.extras[slot])

func accessory(p,design,key,slot,item):
	var b=p.body
	var id=key+slot+JSON.stringify(item)
	if not fitted.has(id):
		var j=Jewellery.new()
		j.fit(b,design,surfaces.get(key))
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
	var selected=Rules.choose(pool,body.wardrobe,body.model)
	if swimming and not selected.has("full") and not selected.has("bottoms"):return {}
	return book.resolve_recipe(Rules.recipe(selected),library.items,attached_ids,jewel_ids)

var attached_ids={}
var jewel_ids={}

func reload_looks(base):
	load_items(base)
	var folder=library.folder.get_base_dir()
	book.read(base,folder)
	for piece in JSON.parse_string(FileAccess.get_file_as_string(base+"/clothing/jewellery.json")):
		jewel_ids[piece.id]=book.jewellery(piece,folder.path_join("jewellery"))

	catalogue=Rules.catalogue(library,attached_ids.values(),jewel_ids)

func named(title):
	return book.resolve(title,library.items,attached_ids,jewel_ids)

func suitable(tag):
	var choices={}
	for item in library.items.values():
		if item.frequency<=0 or tag not in book.flags(item.id,item.family):continue
		if not choices.has(item.slot):choices[item.slot]=[]
		choices[item.slot].append(item.id)
	var layer={}
	if choices.has("full") and (not choices.has("bottoms") or rng.randf()<.4):
		layer.full=any_of(choices.full)
	else:
		for slot in ["tops","bottoms","feet"]:
			if choices.has(slot) and (slot!="feet" or rng.randf()<.3):layer[slot]=any_of(choices[slot])
		if layer.get("bottoms","").begins_with("briefs_") and tag=="swimming":layer.erase("tops")
	if not layer.has("full") and (not layer.has("bottoms") or (not layer.has("tops") and tag!="swimming")):return {}
	var outer={}
	for slot in outer_pool:
		if rng.randf()>.17:continue
		var options=[]
		for item in outer_pool[slot]:
			for i in item.variants.size():
				if tag in book.flags(item.id+"/"+str(i),item.id):options.append([item,i])
		if options:outer[slot]=any_of(options)
	return {"base":layer,"outer":outer,"extras":{}}
