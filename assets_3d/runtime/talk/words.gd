extends RefCounted
## What every sticker is called, what sort of thing it is, and how somebody feels
## about it. The same person always feels the same way, so a grudge against
## trombones lasts the whole holiday. Edit stickers/words.json to change any of it.
const Lib=preload("res://brochure/activity_library.gd")
const Maker=preload("res://runtime/guests/maker.gd")
# Kinds that turn up when somebody just needs a thing to talk about.
const ODD=["animal","food","wear","gadget","trouble","character","travel","place","thing","show","body","tool","plant","home","sport","sky"]
static var all:={}
static var kinds:={}
static var doing:={}   # sticker -> the activities it stands for

static func read(base:String,again:=false):
	if all and not again:return
	all=Lib.load_json(base.path_join("stickers/words.json"))
	kinds={"spicy":[],"odd":[]}
	for id in all:
		var e:Dictionary=all[id]
		if not kinds.has(e.kind):kinds[e.kind]=[]
		kinds[e.kind].append(id)
		# A teapot is something to drink from and something round the house.
		for other in e.get("also",[]):
			if not kinds.has(other):kinds[other]=[]
			kinds[other].append(id)
		if e.get("spicy",false):kinds.spicy.append(id)
		if e.kind in ODD:kinds.odd.append(id)
	doing={}
	kinds.activity=[]
	for id in Lib.activities:
		var a:Dictionary=Lib.activities[id]
		if not a.get("icon","") or not Lib.is_need(id):continue
		if not doing.has(a.icon):doing[a.icon]=[]
		doing[a.icon].append(id)
		if a.icon not in kinds.activity:kinds.activity.append(a.icon)

static func name_of(id:String)->String:return all.get(id,{}).get("word",id)
static func icon(activity:String)->String:return Lib.activities.get(activity,{}).get("icon","compass")

# A gut feeling that never changes, from -1 to 1.
static func whim(r:Dictionary,id:String)->float:
	return (hash(str(r.get("id",""))+"/"+id)%2001)/1000.-1.

# -1 can't stand it, 0 no view, 1 adores it.
static func opinion(r:Dictionary,id:String)->float:
	var traits:Dictionary=r.get("traits",{})
	if doing.has(id):
		var best:=-1.
		for act in doing[id]:
			if act in r.get("hates",[]):return -1.
			if act in r.get("loves",[]):best=1.
			elif act==r.get("secret",""):best=maxf(best,.8)
			else:
				var a:Dictionary=Lib.activities[act]
				var lean:float=(Maker.fancy(a.need,a.branch,traits)-50.)/50. if traits.size()>=10 else 0.
				best=maxf(best,clampf(lean*.75+whim(r,act)*.35,-.8,.75))
		return best
	var e:Dictionary=all.get(id,{})
	var v:=whim(r,id)*.62
	var likes:Dictionary=e.get("likes",{})
	for key in likes:v+=likes[key]*.1*(traits.get(key,50)-50.)/50.
	return clampf(v,-1.,1.)
