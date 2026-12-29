extends RefCounted
const TRAITS={
	"energy":["Energy","Sedentary","Active"],
	"sociability":["Sociability","Solitary","Sociable"],
	"rules":["Rule obedience","Rebellious","Conscientious"],
	"patience":["Patience","Impatient","Patient"],
	"adventure":["Adventurousness","Familiar","Adventurous"],
	"tidiness":["Tidiness","Careless","Meticulous"],
	"spending":["Spending","Frugal","Extravagant"],
	"temper":["Temper","Calm","Quick-tempered"],
	"fun":["Fun","Avoid","Seek"],
	"pleasant":["Pleasant","Avoid","Seek"],
	"modesty":["Modesty","Brazen","Prudish"]}
const HAIR={"Match head":[],"Black":["181514","261e1a"],"Brown":["553325","724932","40281e"],
	"Blond":["d2ae71","e1c28c"],"Red":["a84e29","894328"],"Grey":["99958f","bbb7ae"]}
const WEIGHTS={"Match head":0,"Black":35,"Brown":40,"Blond":15,"Red":5,"Grey":5}

static func ranges(spec):
	var result={}
	for key in TRAITS:
		result[key]=[35,65] if key in ["fun","pleasant"] else [20,80]
	result.rules=[40,100]
	# Older groups know nothing about the newer traits.
	if spec.has("trait_ranges"):result.merge(spec.trait_ranges.duplicate(true),true)
	return result

static func roll(d,limits):
	var values=d.get("personality",{}).duplicate()
	for key in TRAITS:
		var pair=limits.get(key,[])
		values[key]=randi_range(pair[0],pair[1]) if pair else values.get(key,50)
	d.personality=values

static func shade(key):
	return HAIR[key].pick_random() if HAIR.get(key,[]) else ""
