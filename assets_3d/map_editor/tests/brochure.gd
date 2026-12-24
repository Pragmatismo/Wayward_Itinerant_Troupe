extends SceneTree
## godot --headless --path assets_3d/map_editor -s tests/brochure.gd
const Cat=preload("res://catalog.gd")
const Plan=preload("res://plan.gd")
const Lib=preload("res://brochure/activity_library.gd")
const Art=preload("res://brochure/art.gd")
const Survey=preload("res://brochure/survey.gd")
const Destination=preload("res://brochure/destination.gd")
var bad:=0
func check(ok:bool,what:String):
	print("OK " if ok else "FAIL ",what)
	if not ok:bad+=1
func _initialize():run.call_deferred()

func thing(model:String,at:Vector2)->Dictionary:
	return {"id":Plan.uid(),"kind":"Object","name":model,"model":model,"variant":"","state":"","points":[[at.x,at.y]],"width":1.,"depth":1.,"height":1.,"rotation":0.,"elevation":0.,"notes":""}
func wall(a:Vector2,b:Vector2,doors:=[])->Dictionary:
	return {"id":Plan.uid(),"kind":"Wall","name":"Wall","points":[[a.x,a.y],[b.x,b.y]],"width":.2,"height":2.65,"inserts":doors,"faces":{},"notes":""}
# A lawn at -8 to 8 with one 6 m room in the middle.
func room(contents:Array,door:bool)->Dictionary:
	var doc:=Plan.blank()
	for x in range(-8,8):
		for y in range(-8,8):doc.floor_tiles["%d,%d"%[x,y]]="lawn_spring"
	doc.features=[wall(Vector2(-3,-3),Vector2(3,-3),[{"id":"d","asset":"Oak passage","u":3.,"y":0.,"side":"A","open":false,"flip":false}] if door else []),wall(Vector2(3,-3),Vector2(3,3)),wall(Vector2(3,3),Vector2(-3,3)),wall(Vector2(-3,3),Vector2(-3,-3))]
	for i in contents.size():doc.features.append(thing(contents[i],Vector2(-2+i%4,-1+i/4)))
	return doc
func read(doc:Dictionary)->Dictionary:return Survey.new().hotel([{"name":"Test","doc":doc}])

func run():
	var base:=ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	Cat.read_library()
	Lib.read(base,true)
	Art.base=base
	var special:=["@pool","@sea"]
	check(Lib.objects.keys().all(func(k):return Cat.entries.has(k) or k in special),"Every label names a real object")
	check(Lib.objects.values().all(func(row):return row.values().all(func(p):return p.part in ["active","passive","ancillary"] and p.strength>0 and p.strength<=10)),"Every label has a part and a strength")
	var icons:={}
	for id in Lib.activities:
		var a:Dictionary=Lib.activities[id]
		if a.icon:icons[a.icon]=true
		if Lib.is_need(id):
			check(Lib.tree.needs[a.need].branches.has(a.branch) and a.icon and a.sell,"%s has a branch, sticker and selling line"%id)
			check(a.get("also",{}).keys().all(func(n):return n in Lib.ORDER and n!=a.need),"%s gives known extra benefits"%id)
	for need in Lib.ORDER:icons[Lib.tree.needs[need].icon]=true
	check(icons.keys().all(func(k):return Art.sticker(k).get_width()>100),"Every sticker loads")
	for kind in ["title","script","body"]:check(Art.font(kind).get_string_size("Sunward",HORIZONTAL_ALIGNMENT_LEFT,-1,40).x>60,kind+" lettering loads")

	var open:=read(room(["arcade_jim","toilet","fruit_machine"],true))
	check(open.needs.excitement.offers.size()==2 and open.basics.toilets==1,"Finds games and a toilet through a door")
	var shut:=read(room(["arcade_jim","toilet","fruit_machine"],false))
	check(shut.needs.excitement.stars==0 and shut.basics.toilets==0 and shut.problems.any(func(p):return "no way in" in p),"Leaves out a room with no door and says so")
	var staff:=room(["arcade_jim"],true)
	staff.overlays={"Staff":{"floor_tiles":{"-2,-1":"3"}}}
	check(read(staff).needs.excitement.stars==0,"Leaves out staff areas")
	var spa:=room(["massage_couch"],true)
	check(read(spa).needs.wellness.offers.is_empty(),"No massage without a therapist")
	spa.overlays={"Massage zone":{"floor_tiles":{"-2,-1":"3"},"job":"massage_therapist","team_id":"t"}}
	check(read(spa).needs.wellness.offers.size()==1,"A painted zone brings the therapist")
	check(Lib.job_fits("cleaner_classic","cleaner") and not Lib.job_fits("bartender","cleaner"),"Job families")
	# Two great machines in a bare room lose to a varied, pretty arcade.
	var bare:=read(room(["arcade_jim","arcade_redline"],true))
	var rich:=read(room(["fruit_machine","coin_pusher","pool_table_large","jukebox","air_hockey","dance_speaker","potted_fan_palm","picture_frame"],true))
	check(rich.places[0].needs.excitement.score>bare.places[0].needs.excitement.score,"Variety and setting beat one star attraction  %.1f > %.1f"%[rich.places[0].needs.excitement.score,bare.places[0].needs.excitement.score])
	var one:=read(room(["arcade_jim"],true))
	var many:=read(room(["arcade_jim","arcade_jim","arcade_jim","arcade_jim","arcade_jim","arcade_jim"],true))
	check(is_equal_approx(one.places[0].needs.excitement.score,many.places[0].needs.excitement.score),"Copies of one machine are not variety")
	check(read(room([],true)).needs.values().all(func(n):return n.stars==0),"An empty map is not a crash")
	check(read(Plan.blank()).places.is_empty(),"A blank map is not a crash")
	# The real hotel.
	var hotel=Destination.from_game(base.path_join("../minigames/Sunward/game.json"))
	check(hotel.floors.size()==2,"Sunward has two floors")
	var all:Dictionary=hotel.report(-1)
	check(Lib.ORDER.all(func(n):return all.needs[n].stars>=1),"Sunward offers something for every need")
	check(all.basics.toilets<hotel.report(0).basics.toilets+hotel.report(1).basics.toilets,"Staff floors stay out of the hotel brochure")
	print("Brochure failures ",bad)
	quit(bad)
