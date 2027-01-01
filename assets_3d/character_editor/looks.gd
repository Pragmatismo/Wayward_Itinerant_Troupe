extends RefCounted
## Small portable recipes. Art and fitted meshes stay in their own catalogues.
const Layers=preload("res://layers.gd")
const TAGS=["swimming","sleeping","relaxing","formal","working","wet-weather","sports"]
const DEFAULTS={
	"swimming":["swimsuit","bikini_top","bikini_bottom","briefs"],
	"sleeping":["nightshirt","pyjamas","cami","tank","tee","shorts","socks"],
	"relaxing":["shell_top","yoga_shell","yoga_shell_teal","yoga_shell_red","yoga_acid","yoga_jeans","batwing","puffball","leg_warmers","sweatband","aloha_open","aloha_buttoned","flip","clog","tennis","deck","cami","tank","crop","halter","bandeau","tee","shorts","yoga","socks","straw","cap","flat_cap","headscarf","gansey","sailor_cap","gob_hat","sailor_blouse","bell_bottoms","varsity","denim","tea_dress","blazer","boater","panama","yoga_flannels","yoga_tweed","pleats","swing","boots"],
	"formal":["power_suit","tee_plain","socks_plain","pleats","swing","boots","captain_cap","sailor_cap","sailor_blouse","bell_bottoms","tea_dress","ball_gown","morning_coat","blazer","civic_robe","cassock","topper","bowler","riding_hat","boater","panama","bicorne","grand_hat","fascinator","worn_tiara","yoga_morning","yoga_flannels","yoga_dress","deck"],
	"working":["guard_jumper","mascot_suit","mascot_head","visor","tee_polo","yoga_tailored","maid_dress","maid_cap","tee_plain","tee_stripe","tee_ringer","shorts_plain","yoga_plain","socks","cap","boots","wellies","tee_bib","yoga_oilskin","yoga_canvas","flat_cap","headscarf","gansey","oilskin","souwester","captain_cap","livery","waistcoat","yoga_dress"],
	"sports":["tank","crop","tee_plain","tee_ringer","tee_stripe","shorts","yoga_plain","yoga_panel","yoga_stripe","socks","tennis","cap"],
	"wet-weather":["tee","yoga","socks","wellies","cap","denim","oilskin","souwester"]
}
var file
var tags={}
var presets={}
var local={}

func read(base,folder):
	file=folder.path_join("outfits.json")
	presets=JSON.parse_string(Layers.text(base+"/clothing/outfits.json"))
	local={}
	tags={}
	if FileAccess.file_exists(file):
		var data=JSON.parse_string(FileAccess.get_file_as_string(file))
		if data is Dictionary and data.get("tags") is Dictionary and data.get("looks") is Dictionary:
			tags=data.tags
			local=data.looks
			presets.merge(local,true)

func write():
	var path=ProjectSettings.globalize_path(file)
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:return false
	var out=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not out:return false
	out.store_string(JSON.stringify({"tags":tags,"looks":local},"  "))
	out.flush()
	var ok=out.get_error()==OK
	out.close()
	return ok and DirAccess.rename_absolute(path+".tmp",path)==OK

func flags(id,family):
	if tags.has(id):return tags[id].duplicate()
	return TAGS.filter(func(k):return family in DEFAULTS[k] or id in DEFAULTS[k])

func resolve(title,items,attached,jewels):
	return resolve_recipe(presets.get(title,{}),items,attached,jewels)

func resolve_recipe(recipe,items,attached,jewels):
	var result={"base":{},"outer":{},"extras":{}}
	for slot in recipe.get("base",{}):
		var id=recipe.base[slot]
		if items.get(id,{}).get("slot")!=slot:return {}
		result.base[slot]=id
	if result.base.has("full") and (result.base.has("tops") or result.base.has("bottoms")):return {}
	for slot in recipe.get("outer",{}):
		var entry=recipe.outer[slot]
		if not entry is Array or entry.size()!=2 or not attached.has(entry[0]):return {}
		var item=attached[entry[0]]
		if item.slot!=slot or int(entry[1])<0 or int(entry[1])>=item.variants.size():return {}
		result.outer[slot]=[item,int(entry[1])]
	for slot in recipe.get("extras",{}):
		var item=jewels.get(recipe.extras[slot],{})
		if not item or item.slot!=slot.get_slice("_",0):return {}
		result.extras[slot]=item
	return result if recipe else {}

func jewellery(piece,folder):
	const J=preload("res://jewellery.gd")
	const Motion=preload("res://motion.gd")
	var item=piece.duplicate()
	var local=folder.path_join(piece.id+".json")
	if FileAccess.file_exists(local):
		var changes=JSON.parse_string(FileAccess.get_file_as_string(local))
		if changes is Dictionary:
			for key in J.CONTROLS:
				if Motion.number(changes.get(key)):
					item[key]=clampf(changes[key],J.CONTROLS[key][1],J.CONTROLS[key][2])
			for key in ["metal","accent"]:
				if changes.get(key) is String and changes[key].is_valid_html_color():
					item[key]=Color(changes[key]).to_html(false)
	return item
