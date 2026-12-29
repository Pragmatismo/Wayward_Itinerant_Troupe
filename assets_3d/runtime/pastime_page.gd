extends RefCounted
## The Pastimes page of the F2 panel: what is going on where, who is at it, and somebody to send.
const Art=preload("res://brochure/art.gd")
const Lib=preload("res://brochure/activity_library.gd")
var seen:=""

# What the page says, so that it is only drawn again when that changes.
func state(g)->String:
	var out:String=str(g.map_id)+(g.chosen.identity.name if g.chosen else "")
	for party in g.pastimes.parties:
		out+=party.def.id+party.site.name
		for p in party.people:out+=p.identity.name+g.pastimes.of(p).get("stage","")
	return out

func open(ui):
	var g=ui.g
	var P=g.pastimes
	seen=state(g)
	ui.title.text="Pastimes"
	ui.button("‹ Sandbox",ui.show_page.bind("tools"))
	var busy:int=P.parties.reduce(func(n,party):return n+party.people.size(),0)
	ui.label("Nobody is at anything just now. They pick something when they have a gap, or have it in the planner." if not busy else "%d %s at something."%[busy,"person is" if busy==1 else "people are"],ui.CREAM)
	# --- Send somebody.
	var who=g.chosen if g.chosen and g.chosen!=g.player and g.chosen.mind else null
	var here:Array=P.sites.keys()
	here.sort_custom(func(a,b):return P.defs[a].name.naturalnocasecmp_to(P.defs[b].name)<0)
	if who:
		var line=ui.row()
		var pick:=OptionButton.new()
		pick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		pick.fit_to_longest_item=false
		pick.focus_mode=Control.FOCUS_NONE
		for id in here:pick.add_item(P.defs[id].name)
		line.add_child(pick)
		ui.button("Send "+who.identity.name.get_slice(" ",0),func():
			if here and not P.send(who,here[pick.selected]):g.note(who.identity.name+" cannot just now")
			ui.dirty=true,line).size_flags_horizontal=Control.SIZE_SHRINK_END
		if P.has(who):ui.button("Call %s away from %s"%[who.identity.name.get_slice(" ",0),P.of(who).party.def.name.to_lower()],func():
			P.stop(who)
			ui.dirty=true)
	else:ui.label("Click somebody to choose what they do next.")
	# --- What there is on this floor.
	for id in here:
		var d:Dictionary=P.defs[id]
		var line=ui.row()
		var icon:=TextureRect.new()
		icon.texture=Art.sticker(d.icon,64)
		icon.custom_minimum_size=Vector2(30,30)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		line.add_child(icon)
		var places:Array=P.sites[id]
		var names:Array=[]
		for s in places:if s.name!=d.name and s.name not in names:names.append(s.name)
		ui.label(d.name+(" · "+", ".join(names.slice(0,3)) if names else "")+("  ✓ painted" if places[0].key else ""),ui.MINT,line).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		for party in P.parties:
			if party.def.id!=id:continue
			var row=ui.row()
			var text=ui.label("%s\n%s"%[g.register.and_list(party.people.map(func(p):return p.identity.name)),P.describe(party.people[0]).get_slice("  ·  ",1)],ui.CREAM,row)
			text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			ui.button("Find",ui.locate.bind(party.people[0]),row).size_flags_horizontal=Control.SIZE_SHRINK_END
	var without:Array=P.defs.keys().filter(func(id):return not P.sites.has(id)).map(func(id):return P.defs[id].name)
	if without:ui.label("Nowhere on this floor for: "+", ".join(without))
	ui.label("Without a tick it happens wherever the right things are. Paint an area in the map editor under Overlays to decide for yourself. Change what people do there in Character Studio under Pastimes.")
