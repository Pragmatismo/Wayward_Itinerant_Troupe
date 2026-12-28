extends RefCounted
## Turns facts about somebody into a page about them. The words live in
## people/voices/<name>.txt. A new voice is one new text file.
const Layers=preload("res://layers.gd")
var lists:={}
var used:={}
var recent:=[]

func _init(path:=""):
	if path:read(path)

func read(path:String):
	var into:Array=[]
	for raw in Layers.text(path).split("\n"):
		var line:=raw.strip_edges()
		if line.is_empty() or line.begins_with(";"):continue
		if line.begins_with("# "):
			var id:=line.substr(2).strip_edges()
			if not lists.has(id):lists[id]=[]
			into=lists[id]
			continue
		var need:=PackedStringArray()
		var bar:=line.find(" | ")
		if bar>0 and bar<40:
			need=line.left(bar).replace(" ","").split(",")
			line=line.substr(bar+3)
		into.append({"need":need,"text":line})

static func tags(r:Dictionary)->Array:
	var t:=[r.kind,r.status]
	if r.status in ["divorced","widowed"]:t.append("single")
	if r.status=="married_away":t.append("married")
	if r.age>=62:t.append("old")
	if r.age>=38:t.append("grown")
	if r.age<34:t.append("young")
	if r.says=="she":t.append("woman")
	if r.says=="he":t.append("man")
	return t

# The least heard line that fits, so a full hotel does not repeat itself.
const ECHO=["mum","dad","conservatory","sister","uncle","dog","my ex","wedding","van","sofa","shoes","towel","telephone","brother","coach","married","divorced","biscuit","fruit machine","caravan","dancing","dance floor","jukebox","yoga","telly","garden"]
func pick(id:String,r:Dictionary,fresh:=[],extra:=[])->Dictionary:
	var said:=" ".join(fresh).to_lower()
	var able:=tags(r)+extra
	var best:=[]
	var least:=INF
	for i in lists.get(id,[]).size():
		var line:Dictionary=lists[id][i]
		if Array(line.need).any(func(n):return n not in able):continue
		if line.text in fresh:continue
		# Lines written for exactly this sort of person come up a little sooner.
		var heard:float=used.get(id+str(i),0)-(.5 if line.need else 0.)
		if line.text in recent:heard+=1.2
		for w in ECHO:
			if w in said and w in line.text.to_lower():heard+=1.5
		if heard<least-.01:
			least=heard
			best=[]
		if heard<=least+.01:best.append(i)
	if best.is_empty():return {}
	var chosen:int=best.pick_random()
	used[id+str(chosen)]=used.get(id+str(chosen),0)+1
	return lists[id][chosen]

func has(id:String)->bool:return lists.has(id)

# Each part of the story remembers what it is about, for the words that light up.
func tell(r:Dictionary,about:Dictionary)->Array:
	var story:=[]
	var add:=func(id:String,topic:String)->bool:
		var line:=pick(id,r,story.map(func(s):return s.raw))
		if line.is_empty():return false
		story.append({"raw":line.text,"text":fill(line.text,r,about),"about":topic,"list":id})
		return true
	add.call("open","")
	var opened:String=story[0].raw if story else ""
	# What has to be said, then as much of the rest as there is tape for.
	var must:=[]
	for i in r.loud.size():
		var side:String="high" if r.traits[r.loud[i]]>=50 else "low"
		var together:=[["trait/%s/%s"%[r.loud[i],side],r.loud[i]]]
		if i==0 and r.twist:together.append(["twist/%s/%s"%[r.twist,"high" if r.traits[r.twist]>=50 else "low"],r.twist])
		must.append(together)
	must.append([["love/"+r.loves[0],"love"]])
	var maybe:={}
	if not "{job}" in opened:maybe["job/"+r.job_lines]=[3.2,"job"]
	maybe["past/"+r.past]=[1.6,"past"]
	maybe["plain"]=[1.7,""]
	maybe["star"]=[.22,"star"]
	if not "{other}" in opened:maybe["status/"+r.bond_line]=[3.,"status"]
	if r.kind=="guest":maybe["reason/"+r.reason]=[1.9 if r.get("leads",true) else .5,"reason"]
	if r.loves.size()>1:maybe["love/"+r.loves[1]]=[.7,"love"]
	if r.hates:maybe["hate/"+r.hates[0]]=[1.1,"hate"]
	if r.secret:maybe["secret"]=[.5,"secret"]
	var early:=[]
	var late:=[]
	for n in maxi(1,[5,6,6,7,7,8].pick_random()-must.size()):
		var total:=0.
		for id in maybe:total+=maybe[id][0]
		var at:=randf()*total
		for id in maybe:
			at-=maybe[id][0]
			if at>0.:continue
			var topic:String=maybe[id][1]
			if topic in ["job","past"]:early.append([[id,topic]])
			elif topic in ["status","reason","secret"]:late.append([[id,topic]])
			else:must.append([[id,topic]])
			maybe.erase(id)
			break
	for part in [early,must,late]:part.shuffle()
	# Mostly work first and love life last. Sometimes it all comes out in any order.
	var order:=early+must+late
	if randf()<.22:order.shuffle()
	elif randf()<.3 and late:order=late+early+must
	for together in order:
		for row in together:
			if not add.call(row[0],row[1]):break
	if randf()<.8:add.call("close","")
	recent=(recent+story.map(func(s):return s.raw)).slice(-90)
	return story

func fill(text:String,r:Dictionary,about:Dictionary)->String:
	var all:=about.duplicate()
	all.merge({"first":r.first,"name":r.name,"age":str(r.age),"home":r.home})
	if "{activity}" in text:all.activity=lists["noun/"+r.secret][0].text
	var result:=text.format(all)
	for i in result.length()-2:
		if result[i] in ".!?" and result[i+1]==" ":result[i+2]=result[i+2].to_upper()
	return result

static func plain(story:Array)->String:
	return " ".join(story.map(func(s):return s.text.replace("*","")))
