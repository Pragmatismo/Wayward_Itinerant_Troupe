extends RefCounted
## Finds out what a map offers its guests. Reads only the map document, so the
## editor, the sandbox and any game get the same answer without building a world.
##
##   Lib.read(base)
##   var report=Survey.new().hotel([{"name":"Ground floor","doc":doc}])
const Plan=preload("res://plan.gd")
const Lib=preload("res://brochure/activity_library.gd")
const STEP=.25
const BLOCK=4
const LINK=9.
const NEAR=6.

var doc:Dictionary
var origin:Vector2
var wide:=0
var high:=0
var walls:=PackedByteArray()
var rooms:=PackedInt32Array()
var outdoors:={}
var open_rooms:={}
var items:=[]

# --- Public -----------------------------------------------------------------

# floors: [{name, doc, staff_only?}]. Staff floors are skipped unless alone.
func hotel(floors:Array)->Dictionary:
	var out:={"floors":[],"places":[],"basics":{},"problems":[],"needs":{}}
	for id in Lib.activities:
		if Lib.activities[id].need=="basics":out.basics[id]=0
	var guest_floors:=floors.filter(func(f):return not f.get("staff_only",false))
	for f in (floors if guest_floors.is_empty() or floors.size()==1 else guest_floors):
		var one:=survey(f.doc,f.name)
		out.floors.append(f.name)
		out.places.append_array(one.places)
		for id in one.basics:out.basics[id]+=one.basics[id]
		for text in one.problems:out.problems.append((f.name+": " if floors.size()>1 else "")+text)
	rate(out)
	return out

func survey(map:Dictionary,title:="")->Dictionary:
	doc=map
	var out:={"places":[],"basics":{},"problems":[]}
	collect()
	ground()
	for it in items:locate(it)
	for id in Lib.activities:
		if Lib.activities[id].need=="basics":out.basics[id]=0
	var usable:=[]
	var trouble:={}
	for it in items:
		if it.staff:continue
		if not it.reach:
			if it.parts.keys().any(func(id):return Lib.activities[id].need!="work" and it.parts[id].part=="active"):
				tally(trouble,"unreachable",title_of(it.model),it.where)
			continue
		usable.append(it)
		for id in it.parts:
			if Lib.activities[id].need=="basics" and it.parts[id].part=="active":out.basics[id]+=1
	for set_of in group(usable):
		var place:=judge(set_of,usable,trouble)
		if not place.is_empty():
			place.floor=title
			out.places.append(place)
	names(out)
	explain(out,trouble)
	return out

# --- What is on the map -----------------------------------------------------

func collect():
	items=[]
	for f in doc.features:
		match f.kind:
			"Object":note(f.model,Plan.points(f)[0],f)
			"Pool":
				if f.get("filled",true):
					var p:=Plan.points(f)
					note("@pool",Rect2(p[0],Vector2.ZERO).expand(p[2] if p.size()>2 else p[1]).get_center(),f,Plan.area(p))
			"Wall":
				var ends:=Plan.points(f)
				var along:=ends[0].direction_to(ends[1])
				for it in f.get("inserts",[]):
					var side:=along.orthogonal()*(-1. if it.get("side","A")=="A" else 1.)
					note(Plan.Walls.ITEMS[it.asset][0],ends[0]+along*it.u+side*(f.width*.5+.35),it)
	# Finishes and water are gathered into blocks so a beach is a few items.
	var blocks:={}
	for key in doc.get("floor_tiles",{}):
		var id:String=doc.floor_tiles[key]
		if Lib.objects.has(id):pile(blocks,id,Plan.cell_at(key))
	for key in doc.get("natural_water",{}):pile(blocks,"@sea",Plan.cell_at(key))
	for key in blocks:
		var b:Dictionary=blocks[key]
		note(b.id,b.sum/b.n+Vector2(.5,.5),{},b.n)

func pile(blocks:Dictionary,id:String,cell:Vector2i):
	var key:=[id,floori(cell.x/float(BLOCK)),floori(cell.y/float(BLOCK))]
	if not blocks.has(key):blocks[key]={"id":id,"sum":Vector2.ZERO,"n":0}
	blocks[key].sum+=Vector2(cell)
	blocks[key].n+=1

func note(model:String,at:Vector2,f:Dictionary,size:=0.):
	if Lib.objects.has(model):
		var it:={"model":model,"at":at,"f":f,"size":size,"parts":Lib.objects[model]}
		# A chiller with no shop round it is somewhere to get a drink, not a gift shop.
		if Lib.shelf(model) and f.get("service_mode","")!="staffed" and Lib.edible(model,f.get("variant","")) and not staffed(it,"shop_assistant"):
			it.parts={"vending":{"part":"active","strength":4.}}
		items.append(it)

# --- Where guests can get to ------------------------------------------------

func cell_index(at:Vector2)->int:
	var c:=Vector2i(((at-origin)/STEP).floor())
	return c.x+c.y*wide if c.x>=0 and c.y>=0 and c.x<wide and c.y<high else -1

# Walls split the ground into rooms. Doors join them up again.
func ground():
	var box:=Plan.content_bounds(doc).grow(2.)
	origin=box.position
	wide=ceili(box.size.x/STEP)
	high=ceili(box.size.y/STEP)
	walls=PackedByteArray()
	walls.resize(wide*high)
	rooms=PackedInt32Array()
	rooms.resize(wide*high)
	outdoors={}
	open_rooms={}
	var doorways:=[]
	for f in doc.features:
		if f.kind!="Wall":continue
		var p:=Plan.points(f)
		var length:=p[0].distance_to(p[1])
		var dir:=p[0].direction_to(p[1])
		var reach:float=f.width*.5+STEP*.55
		var area:=Rect2(p[0],Vector2.ZERO).expand(p[1]).grow(reach)
		var lo:=Vector2i(((area.position-origin)/STEP).floor()).max(Vector2i.ZERO)
		var hi:=Vector2i(((area.end-origin)/STEP).ceil()).min(Vector2i(wide-1,high-1))
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var q:=origin+(Vector2(x,y)+Vector2(.5,.5))*STEP-p[0]
				var u:=q.dot(dir)
				if absf(q.cross(dir))<=reach and u>=-reach and u<=length+reach:walls[x+y*wide]=1
		for it in f.get("inserts",[]):
			if it.asset in Plan.Walls.GROUPS.Doors:
				var at:Vector2=p[0]+dir*it.u
				doorways.append([at+dir.orthogonal()*(reach+STEP),at-dir.orthogonal()*(reach+STEP)])
	var count:=0
	for start in walls.size():
		if walls[start] or rooms[start]:continue
		count+=1
		rooms[start]=count
		var stack:=PackedInt32Array([start])
		while stack:
			var i:=stack[-1]
			stack.resize(stack.size()-1)
			var x:=i%wide
			if x==0 or x==wide-1 or i<wide or i>=wide*(high-1):outdoors[count]=true
			if x>0 and not walls[i-1] and not rooms[i-1]:
				rooms[i-1]=count
				stack.append(i-1)
			if x<wide-1 and not walls[i+1] and not rooms[i+1]:
				rooms[i+1]=count
				stack.append(i+1)
			if i>=wide and not walls[i-wide] and not rooms[i-wide]:
				rooms[i-wide]=count
				stack.append(i-wide)
			if i<wide*(high-1) and not walls[i+wide] and not rooms[i+wide]:
				rooms[i+wide]=count
				stack.append(i+wide)
	var links:={}
	for pair in doorways:
		var a:=room_at(pair[0])
		var b:=room_at(pair[1])
		if not links.has(a):links[a]=[]
		if not links.has(b):links[b]=[]
		links[a].append(b)
		links[b].append(a)
	# Guests arrive from outside or through a lift or stairs.
	var pending:=[]
	for f in doc.features:
		if f.kind=="Portal":pending.append(room_at(Plan.points(f)[0]))
	if pending.is_empty() or not Plan.taxi_points(doc).is_empty():pending.append_array(outdoors.keys())
	while pending:
		var room=pending.pop_back()
		if room==0 or open_rooms.has(room):continue
		open_rooms[room]=true
		pending.append_array(links.get(room,[]))

func room_at(at:Vector2)->int:
	for ring in 5:
		for dy in range(-ring,ring+1):
			for dx in range(-ring,ring+1):
				if maxi(absi(dx),absi(dy))!=ring:continue
				var i:=cell_index(at+Vector2(dx,dy)*STEP)
				if i>=0 and rooms[i]:return rooms[i]
	return 0

func locate(it:Dictionary):
	it.room=room_at(it.at)
	it.outside=outdoors.has(it.room)
	it.reach=open_rooms.has(it.room)
	it.staff=Plan.level(doc,"Staff",it.at)>0
	var areas:=Plan.regions_at(doc.features,it.at)
	it.region=areas[0].id if areas else ""
	it.where=areas[0].name if areas else ""

# --- Gathering things into places -------------------------------------------

func group(usable:Array)->Array:
	var sets:={}
	var loose:={}
	for it in usable:
		if it.region:
			if not sets.has(it.region):sets[it.region]=[]
			sets[it.region].append(it)
			continue
		var kinds:={}
		for id in it.parts:
			var a:Dictionary=Lib.activities[id]
			if not Lib.is_need(id):continue
			# Flowers and the like gather by themselves. Active things share a room.
			if a.has("enough"):
				if it.parts[id].part=="passive":kinds[id]=true
			elif it.parts[id].part=="active":kinds[a.need+"/"+a.branch if it.outside else "room"]=true
		for kind in kinds:
			var key:="%d %s"%[it.room,kind]
			if not loose.has(key):loose[key]=[]
			loose[key].append(it)
	var result:=sets.values()
	# A stretch of sea is one place, however many kinds of fun it offers.
	var owner:={}
	for key in loose:
		for clump in clumps(loose[key]):
			var into=null
			for it in clump:
				if owner.has(it):into=owner[it]
			if into==null:
				into=[]
				result.append(into)
			for it in clump:
				if not owner.has(it):
					owner[it]=into
					into.append(it)
	return result

func clumps(set_of:Array)->Array:
	var cells:={}
	for it in set_of:
		var c:=Vector2i((it.at/LINK).floor())
		if not cells.has(c):cells[c]=[]
		cells[c].append(it)
	var result:=[]
	for first in set_of:
		var clump:=[]
		var pending:=[first]
		while pending:
			var it=pending.pop_back()
			var c:=Vector2i((it.at/LINK).floor())
			for y in range(-1,2):
				for x in range(-1,2):
					var near:Array=cells.get(c+Vector2i(x,y),[])
					for i in range(near.size()-1,-1,-1):
						if near[i].at.distance_to(it.at)<=LINK:
							pending.append(near[i])
							clump.append(near[i])
							near.remove_at(i)
		if clump:result.append(clump)
	return result

# --- Scoring ----------------------------------------------------------------

static func full(sum:float,scale:float)->float:return 10.*(1.-exp(-sum/scale))
# The second flower bed helps. The twentieth hardly does.
static func copies(n:float)->float:return minf(1.8,1.+.15*(n-1.))

static func total(best:float,average:float,variety:float,setting:float,w:Dictionary)->float:
	return w.best*best+w.average*average+w.variety*variety+w.setting*setting

func judge(set_of:Array,usable:Array,trouble:Dictionary)->Dictionary:
	var found:={}
	for it in set_of:
		for id in it.parts:
			if not Lib.is_need(id):continue
			var a:Dictionary=Lib.activities[id]
			var part:String=it.parts[id].part
			if not found.has(id):found[id]={"active":{},"passive":{},"ancillary":{},"count":0,"things":0,"size":{}}
			if part=="active" and a.has("staff") and it.f.get("service_mode","")!="self" and not staffed(it,a.staff):
				tally(trouble,"unstaffed",a.name,it.where,a.staff)
				continue
			var row:Dictionary=found[id]
			if not row[part].has(it.model):row[part][it.model]=0
			row[part][it.model]+=1
			row.size[it.model]=row.size.get(it.model,0.)+it.size
			if part==("passive" if a.has("enough") else "active"):
				row.count+=1
				if it.size==0. or it.model=="@pool":row.things+=1
	var offers:={}
	var weight:={}
	for id in found:
		var a:Dictionary=Lib.activities[id]
		var row:Dictionary=found[id]
		var part:="passive" if a.has("enough") else "active"
		if row[part].is_empty():continue
		if row.count<a.get("enough",{}).get(part,1):continue
		if a.get("story",false):continue
		if not a.get("ready",true):
			tally(trouble,"waiting",a.name,set_of[0].where,a.waiting)
			continue
		var best:=0.
		var sum:=0.
		for model in row[part]:
			var s:float=Lib.objects[model][id].strength
			# A strip of sand is not a beach.
			if row.size[model]>0.:s*=clampf(row.size[model]/40.,.3,1.)
			best=maxf(best,s)
			sum+=s*copies(row[part][model])
		if part=="passive":best=full(sum,12.)
		var help:=0.
		for model in row.ancillary:help+=Lib.objects[model][id].strength
		offers[id]={"strength":minf(10.,best+minf(1.5,help*.2)),"count":row.count,"things":row.things,"models":row[part].keys()}
		weight[id]=offers[id].strength*sqrt(row.count)
	if offers.is_empty():return {}
	var place:={"name":set_of[0].where,"named":set_of[0].where!="","offers":offers,"outside":set_of[0].outside,"needs":{},"at":Vector2.ZERO}
	for it in set_of:place.at+=it.at/set_of.size()
	var ranked:=weight.keys()
	ranked.sort_custom(func(x,y):return weight[x]>weight[y])
	place.main=ranked[0]
	place.setting=setting(set_of,usable)
	for need in Lib.ORDER:
		var values:=[]
		var models:={}
		for id in offers:
			var a:Dictionary=Lib.activities[id]
			var share:float=1. if a.need==need else a.get("also",{}).get(need,0.)
			if share<.2:continue
			values.append(offers[id].strength*share)
			for model in offers[id].models:models[model]=maxf(models.get(model,0.),share)
		if values.is_empty():continue
		var average:=0.
		for v in values:average+=v/values.size()
		var different:=0.
		for v in models.values():different+=v
		var variety:=full(different,8.)
		place.needs[need]={"best":values.max(),"average":average,"variety":variety,"score":total(values.max(),average,variety,place.setting,Lib.tree.scoring)}
	return place

func setting(set_of:Array,usable:Array)->float:
	var seen:={}
	var chosen:={}
	for it in set_of:chosen[it]=true
	var sites:=set_of.map(func(it):return it.at)
	for it in usable:
		if charm(it.model)==0.:continue
		var close:bool=chosen.has(it) if it.region else false
		if not close and it.room==set_of[0].room:
			for at in sites:
				if at.distance_squared_to(it.at)<NEAR*NEAR:
					close=true
					break
		if close:seen[it.model]=seen.get(it.model,0)+1
	var sum:=3.
	for model in seen:
		sum+=charm(model)*copies(seen[model])
	var painted:=0.
	for at in sites:painted+=(Plan.level(doc,"Pleasant",at)*4.+Plan.level(doc,"Fun",at)*2.)/sites.size()
	return full(sum+painted,20.)

# What an object adds to its surroundings. Boilers and mops add nothing.
static func charm(model:String)->float:
	var s:=0.
	for id in Lib.objects[model]:
		var p:Dictionary=Lib.objects[model][id]
		if p.part!="active" and Lib.is_need(id) and not Lib.activities[id].get("story",false):s=maxf(s,p.strength)
	return s

func staffed(it:Dictionary,wanted:String)->bool:
	for key in doc.get("overlays",{}):
		if Lib.job_fits(doc.overlays[key].get("job",""),wanted) and Plan.level(doc,key,it.at)>0:return true
	return false

# The whole destination, judged by the same four questions.
func rate(out:Dictionary):
	for need in Lib.ORDER:
		var best:=0.
		var homes:=[]
		var offers:={}
		var surroundings:=0.
		for place in out.places:
			if not place.needs.has(need):continue
			best=maxf(best,place.needs[need].score)
			var here:=false
			for id in place.offers:
				if Lib.activities[id].need!=need:continue
				here=true
				if not offers.has(id):offers[id]={"id":id,"score":0.,"count":0,"place":""}
				offers[id].count+=place.offers[id].count
				var value:float=place.offers[id].strength*.7+place.setting*.3
				if value>offers[id].score:
					offers[id].score=value
					offers[id].place=place.name
			if here:
				homes.append(place.needs[need].score)
				surroundings=maxf(surroundings,place.setting)
		var average:=0.
		for v in homes:average+=v/homes.size()
		var score:=total(best,average,full(offers.size(),2.5),surroundings,Lib.tree.scoring.destination) if homes else best*.35
		var list:=offers.values()
		list.sort_custom(func(a,b):return a.score>b.score)
		out.needs[need]={"score":score,"stars":clampi(roundi((score-2.5)/1.5),1 if homes else 0,5),"offers":list}

# --- Words for the designer -------------------------------------------------

func title_of(model:String)->String:
	return {"@pool":"Swimming pool","@sea":"Sea"}.get(model,preload("res://catalog.gd").entries.get(model,{}).get("title",model.capitalize()))

func tally(trouble:Dictionary,kind:String,what:String,where:String,detail:=""):
	var key:=[kind,what,where,detail]
	if kind=="waiting":key[2]=""
	if not trouble.has(key):trouble[key]={"n":0,"where":[]}
	trouble[key].n+=1
	if where and where not in trouble[key].where:trouble[key].where.append(where)

func names(out:Dictionary):
	var used:={}
	for place in out.places:
		if not place.name:place.name=Lib.place_name(place.main)
		place.name=place.name.strip_edges()
		place.name=place.name[0].to_upper()+place.name.substr(1)
		used[place.name]=used.get(place.name,0)+1
		if used[place.name]>1:place.name+=" %d"%used[place.name]

func explain(out:Dictionary,trouble:Dictionary):
	for key in trouble:
		var where:String=" in "+", ".join(trouble[key].where) if trouble[key].where else ""
		var many:String=" × %d"%trouble[key].n if trouble[key].n>1 else ""
		match key[0]:
			"unreachable":out.problems.append("%s%s%s: guests have no way in"%[key[1],many,where])
			"unstaffed":out.problems.append("%s%s%s: needs a painted zone for a %s"%[key[1],many,where,key[3].replace("_"," ")])
			"waiting":out.problems.append("%s%s: the setting is there, but it still needs %s"%[key[1],where,key[3]])
	for name in doc.get("overlays",{}):
		var layer:Dictionary=doc.overlays[name]
		if not layer.get("team_id",""):continue
		if layer.floor_tiles.is_empty() and layer.get("floor_parts",{}).is_empty():out.problems.append("%s: nothing is painted yet"%name)
		elif not doc.get("people",{}).values().any(func(p):return p.get("team","")==layer.team_id):out.problems.append("%s: nobody works here yet"%name)
	var unnamed:=[]
	for place in out.places:
		if not place.named and place.offers.size()>1:unnamed.append(place.name)
	if unnamed:out.problems.append("Worth naming with the Region tool: "+", ".join(unnamed))
	for id in out.basics:
		if out.basics[id]==0 and id in ["toilets","food","seats"]:out.problems.append("No %s for guests"%Lib.activities[id].many)
