extends RefCounted
## The Animals page of the F2 panel: who is about, how they get on with people, and calling one in.
const Art=preload("res://brochure/art.gd")
const FROM=["west","north","east","south"]
var seen:=""
var held:=false          # the slider, in the middle of being moved

func state(g)->String:
	if held:return seen
	var out:=str(g.map_id)+str(g.animals.calls.size())
	for a in g.animals.list:out+=a.id+doing(a)
	return out

static func doing(a)->String:
	if a.chaser!=null:return "Being seen off by "+a.chaser.identity.name
	if a.going:return "On the way home"
	if a.now.get("scared",false) or a.alarm>.4:return "Keeping out of the way"
	if not a.holding().is_empty():return "Has got hold of something"
	if a.now.get("dance",false):return "Dancing"
	match a.now.get("do",""):
		"fly":return "On the wing"
		"climb":return "Climbing"
	if a.global_position.y-a.g.world.ground(a.here).y>.28:return "Up on something"
	return {"sleep":"Asleep","lie":"Lying down","sit":"Sitting","groom":"Washing","preen":"Preening","eat":"Eating","peck":"Pecking about","rub":"Being friendly","beg":"After something","scratch":"Having a scratch","look_out":"Keeping a look out","sniff":"Sniffing about","wag":"Pleased about something","play":"Playing","hello":"Saying hello","jump_up":"Saying hello","flop":"On its back","sulk":"Feeling sorry for itself","chew":"Has something to chew","dig":"Digging","bark":"Barking","bay":"Barking up at something","howl":"Howling","spin":"After its own tail","track":"On the trail of something","drink":"Having a drink","roost":"Up on its perch","fan":"Showing off","fan_open":"Showing off","fan_rattle":"Showing off","fan_turn":"Showing off","fan_bow":"Showing off","fan_call":"Showing off, loudly","call":"Making a noise","admire":"Mildly impressed","fuss":"In a flap","walk":"Having a wander","trot":"Having a wander","run":"In a hurry"}.get(a.body.clip,"Looking about")

func open(ui):
	var g=ui.g
	var A=g.animals
	seen=state(g)
	ui.title.text="Animals"
	ui.button("‹ Sandbox",ui.show_page.bind("tools"))
	ui.label("%d about on this floor."%A.list.size() if A.list else "Nothing on this floor with more than two legs, or fewer.",ui.CREAM)
	for a in A.list:
		var row=ui.row()
		icon(row,a.def.sticker)
		var kind:String="lives here" if a.home.has("id") else "lives in "+a.home.area if a.home.has("area") else "visiting"
		var text=ui.label("%s · %s\n%s"%[a.title if a.title else a.def.name,kind,doing(a)],ui.CREAM,row)
		text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		ui.button("Find",ui.locate.bind(a),row).size_flags_horizontal=Control.SIZE_SHRINK_END
	for c in A.calls:ui.label("%s sent for about %s."%[c.worker.identity.name if is_instance_valid(c.worker) else "Maintenance has been",c.who.name_() if is_instance_valid(c.who) else "it"],ui.MINT)
	# --- Who might come.
	for id in A.species:
		var d:Dictionary=A.species[id]
		var from:Array=A.edges(id) if A.outside() else []
		var row=ui.row()
		icon(row,d.sticker)
		var often:String=A.wishes(id).get("often","sometimes")
		ui.label("%s · %s"%[d.plural,"never call in here" if from.is_empty() or often=="never" else "%s, from the %s"%[often," and ".join(from.map(func(i):return FROM[i]))]],ui.MINT,row).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var call_in=ui.button("Call in",func():
			if A.visit(id).is_empty():g.note("They cannot get in")
			ui.dirty=true,row)
		call_in.size_flags_horizontal=Control.SIZE_SHRINK_END
		call_in.disabled=from.is_empty()
	slide(ui,"dance",func(v):return "Dancing monkeys    %s"%("never" if v<=0. else "%d%%"%roundi(v*100.) if v<1. else "all of them, all the time"))
	slide(ui,"music",func(v):return "String quartets    %s"%("off" if v<=0. else "%d%%"%roundi(v*100.)))
	slide(ui,"films",func(v):return "Cinemas    %s"%("off" if v<=0. else "%d%%"%roundi(v*100.)))
	slide(ui,"animals",func(v):return "Barking and screaming    %s"%("off" if v<=0. else "%d%%"%roundi(v*100.)))
	var n:Dictionary=A.count
	if n.visits+n.stolen+n.stroked+n.fed>0:ui.label("So far: %d visits, %d strokes, %d things fed to them, %d photographs, %d things made off with and %d seen off by maintenance."%[n.visits,n.stroked,n.fed,n.photos,n.stolen+n.snatched,n.chased])
	ui.label("Sit still and they get used to you. Get up quickly and most of them will be off. A cat basket brings its own cat, a corgi bed a corgi, and a perch a peacock. Areas for animals are under Overlays in the map editor, and visitors are at the end of the World tab.")

# How often a monkey with nothing to do dances instead, and how loud they all are.
func slide(ui,key:String,words:Callable):
	var s=ui.g.talk.settings
	var line=ui.label("",ui.MINT)
	var bar:=HSlider.new()
	bar.max_value=1.
	bar.step=.01
	bar.value=s.values[key]
	bar.focus_mode=Control.FOCUS_NONE
	bar.custom_minimum_size.y=22
	bar.mouse_filter=Control.MOUSE_FILTER_PASS
	bar.scrollable=false
	line.text=words.call(bar.value)
	bar.value_changed.connect(func(v):
		line.text=words.call(v)
		s.values[key]=v)
	bar.drag_started.connect(func():held=true)
	bar.drag_ended.connect(func(_moved):
		held=false
		s.put(key,bar.value))
	ui.list.add_child(bar)

static func icon(row,id:String):
	var t:=TextureRect.new()
	t.texture=Art.sticker(id,64)
	t.custom_minimum_size=Vector2(30,30)
	t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(t)
