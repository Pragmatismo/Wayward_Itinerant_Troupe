extends RefCounted
## Existing recipes remain available to the title screen.
var book=preload("res://looks.gd").new()

func apply_look(w,title):
	return apply_recipe(w,book.presets.get(title,{}))

func apply_recipe(w,recipe):
	var outer={}
	for item in w.attached.catalogue:outer[item.id]=item
	var resolver=preload("res://looks.gd").new()
	resolver.presets={"preview":recipe}
	var look=resolver.resolve("preview",w.clothing.garments.items,outer,w.catalogue)
	if not look:return false
	w.clothing.garments.worn=look.base
	w.attached.worn.clear()
	for slot in look.outer:
		w.attached.worn[slot]={"item":look.outer[slot][0],"variant":look.outer[slot][1]}
	w.worn=recipe.get("extras",{}).duplicate()
	w.draft={}
	w.change_body(w.people.selected)
	w.select_slot(w.selected)
	w.clothing.pick(w.clothing.selected)
	w.attached.pick(w.attached.selected)
	return true
