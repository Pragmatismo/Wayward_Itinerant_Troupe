extends SceneTree
## Areas for everyday things, jobs and pastimes, and which pieces each has a use for.
const Plan=preload("res://plan.gd")
var fails:=0
func expect(ok,what):
	if ok:print("OK  ",what)
	else:
		fails+=1
		printerr("ERROR ",what)
func _initialize():run.call_deferred()
func run():
	var app=load("res://planner.tscn").instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	app.set_tool("Overlays")
	await process_frame
	var b=app.board
	var o=b.overlays
	var G=o.guide
	expect(o.key=="Staff" and o.kind=="Everyday" and G.pastimes.size()>=15,"Starts with staff areas and knows the pastimes")
	for f in [["dartboard","Pub green",Vector2(2,2)],["jukebox","",Vector2(4,2)],["sun_lounger","Teak slats",Vector2(12,2)],["flowerbed_square","",Vector2(14,6)]]:
		var x=Plan.feature("Object",PackedVector2Array([f[2]]))
		var kit=G.Cat.entries[f[0]]
		x.merge({"model":f[0],"variant":f[1] if f[1] else kit.variants.keys()[0],"state":kit.variants.values()[0].keys()[0],"name":kit.title},true)
		b.doc.features.append(x)
	b.edited.emit()
	# --- A pastime, painted and not.
	o.choose(app,"Pastime","night_at_the_bar")
	expect(o.kind=="Pastime" and o.key=="A night at the bar" and not b.doc.get("overlays",{}).has(o.key),"Nothing in the plan until it is painted")
	var s=G.survey(app,o.key,"Pastime","night_at_the_bar")
	expect(s.inside.keys().has("dartboard") and s.inside.keys().has("jukebox") and not s.inside.has("sun_lounger") and "Play darts" in s.can,"Knows what suits a night at the bar %s"%[s.inside])
	o.mode="Rectangle"
	o.strength=3
	o.begin(b,Vector2(.5,.5))
	o.drag(Vector2(5.5,4.5))
	o.release(b,Vector2(5.5,4.5))
	await process_frame
	expect(b.doc.overlays["A night at the bar"].pastime=="night_at_the_bar" and Plan.valid(b.doc),"Painting makes the area")
	expect(G.marks.size()==2 and G.marks.all(func(m):return m.level==3),"Both ringed as in it")
	o.choose(app,"Pastime","pool_time")
	s=G.survey(app,o.key,"Pastime","pool_time")
	expect(s.inside.has("sun_lounger") and not s.painted,"Unpainted looks at the whole map")
	# --- Two gardens, one pastime.
	for i in 2:
		o.choose(app,"Pastime","floral_beauty",true)
		o.begin(b,Vector2(20+i*10,.5))
		o.release(b,Vector2(24+i*10,4.5))
		await process_frame
	expect(G.areas(b.doc,"Pastime","floral_beauty").size()==2,"Two areas for the same pastime %s"%[G.areas(b.doc,"Pastime","floral_beauty")])
	o.rename(app,"Butterfly garden")
	expect(o.key=="Butterfly garden" and b.doc.overlays["Butterfly garden"].pastime=="floral_beauty","Renamed")
	app.undo()
	await process_frame
	expect(not b.doc.overlays.has("Butterfly garden"),"Undone")
	app.redo()
	await process_frame
	o.select_layer(app,"Butterfly garden")
	expect(o.kind=="Pastime","Found again by name")
	o.remove(app)
	expect(not b.doc.overlays.has("Butterfly garden") and o.key=="Staff","Removed")
	# --- A job.
	o.choose(app,"Job","bartender")
	var fits=G.fittings(app,"Job","bartender")
	expect(fits.has("bar_counter") and fits.has("back_bar") and not fits.has("sun_lounger"),"A bartender needs a bar")
	o.begin(b,Vector2(.5,10.5))
	o.release(b,Vector2(3.5,12.5))
	await process_frame
	var zone=G.areas(b.doc,"Job","bartender")
	expect(zone.size()==1 and b.doc.overlays[zone[0]].team_id and Plan.valid(b.doc),"A job area with nobody in it yet")
	# --- Somewhere for monkeys.
	o.choose(app,"Animal","macaque")
	expect(o.kind=="Animal" and o.key=="Macaques" and not b.doc.overlays.has("Macaques"),"An area for an animal, not painted yet")
	o.making.animals=5
	o.begin(b,Vector2(30.5,10.5))
	o.release(b,Vector2(36.5,16.5))
	await process_frame
	expect(b.doc.overlays.has("Macaques") and b.doc.overlays.Macaques.animal=="macaque" and b.doc.overlays.Macaques.animals==5 and Plan.valid(JSON.parse_string(JSON.stringify(b.doc))),"Painted, with five of them")
	var wrong=b.doc.duplicate(true)
	wrong.overlays.Macaques.animals=90
	expect(not Plan.valid(wrong),"Ninety is too many")
	for v in [[{"visitors":{"gull":{"often":"often","edges":[0,2]}}},true],[{"visitors":{"gull":{"often":"daily"}}},false],[{"visitors":{"gull":{"edges":[7]}}},false]]:
		wrong=b.doc.duplicate(true)
		wrong.animals=v[0]
		expect(Plan.valid(JSON.parse_string(JSON.stringify(wrong)))==v[1],"Visitors %s"%[v[0]])
	# --- And who calls in from outside.
	var E=b.edges
	E.enable(b,true)
	b.doc.world.edges[3].landscape="Forest"
	E.refresh(app)
	var find=func(tip):
		for c in E.panel.find_children("*","Button",true,false):if c.tooltip_text==tip:return c
		return null
	var south=find.call("Macaques come in from the south")
	expect(south!=null and south.button_pressed,"Monkeys come from the forest without being told")
	find.call("Macaques come in from the west").pressed.emit()
	expect(b.doc.animals.visitors.macaque.edges==[0,3] and Plan.valid(JSON.parse_string(JSON.stringify(b.doc))),"And the west as well, if asked")
	E.refresh(app)
	find.call("Macaques come in from the west").pressed.emit()
	expect(not b.doc.has("animals"),"Nothing kept that would have happened anyway")
	# --- Your own, and Private.
	o.custom(app,"Ghosts seen")
	expect(o.kind=="My own" and o.key=="Ghosts seen","My own layer")
	o.select_layer(app,"Private")
	o.begin(b,Vector2(.5,20.5))
	o.release(b,Vector2(1.5,21.5))
	expect(o.kind=="Everyday" and Plan.level(b.doc,"Private",Vector2(1,21))==3 and Plan.valid(b.doc),"Somewhere to get changed")
	var bad=b.doc.duplicate(true)
	bad.overlays.Private.pastime="beach_time"
	expect(not Plan.valid(bad),"Everyday areas are not for pastimes")
	for id in G.pastimes:expect(G.fittings(app,"Pastime",id).size()>0,"%s · %d kinds of thing"%[id,G.fittings(app,"Pastime",id).size()])
	for id in app.roster.jobs:G.fittings(app,"Job",id)
	print("Overlays failures ",fails)
	quit(fails)
