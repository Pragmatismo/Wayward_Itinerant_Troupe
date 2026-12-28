extends RefCounted
## Reads people/voices/talk.txt and hands out exchanges that suit the moment.
## The file explains itself at the top.
const Layers=preload("res://layers.gd")
const ROWS=[["strangers","known","friends","couple","family","staff"],["seated","standing"],
	["view","garden","bar","pool","hottub","fair","games","queue"],["sunny","rain","hot"],["morning","evening","late"]]
var kinds:={}
var loose:={}      # kinds that are plain lists rather than exchanges
var problems:=[]
var about:=[]      # heard anywhere in the hotel lately
var alternatives:=RegEx.create_from_string("\\(([^()]*\\|[^()]*)\\)")
var slots:=RegEx.create_from_string("\\[([^\\]]+)\\]")
var speech:=RegEx.create_from_string("^([+\\-~.?]*)([A-F]):\\s*(.*)$")
var notes:=RegEx.create_from_string("^([+\\-~.?]*)note(?: ([A-F]))?:\\s*(.*)$")

func _init(path:=""):
	if path:read(path)

# More can be read on top, such as love.txt.
func read(path:String):parse(Layers.text(path))

# whose is for lines that belong to one person.
func parse(script:String,whose:=""):
	var kind:=""
	var beat:={}
	var number:=0
	for raw in script.split("\n"):
		number+=1
		var line:=raw.strip_edges()
		if line.begins_with(";"):continue
		if line.begins_with("#"):
			kind=line.substr(1).strip_edges()
			kinds[kind]=[]
			beat={}
			continue
		if not line:
			beat={}
			continue
		if not kind:continue
		if beat.is_empty() and not kind.begins_with("write "):
			beat={"id":"%s:%s%d"%[kind,whose+":" if whose else "",number],"when":[],"judge":["vibe"],"lines":[],"notes":[],"slots":{}}
			kinds[kind].append(beat)
		if kind=="so" or kind.begins_with("write "):
			if not loose.has(kind):loose[kind]=[]
			loose[kind].append(line)
			continue
		if line.begins_with("when:"):
			beat.when=conditions(line.substr(5))
			continue
		if line.begins_with("judge:"):
			beat.judge=Array(line.substr(6).strip_edges().split(" ",false))
			continue
		var said:=speech.search(line)
		var note:=notes.search(line)
		if said:beat.lines.append({"marks":said.get_string(1),"who":said.get_string(2),"text":said.get_string(3)})
		elif note:beat.notes.append({"marks":note.get_string(1),"who":note.get_string(2) if note.get_string(2) else "A","text":note.get_string(3)})
		else:problems.append("line %d: %s"%[number,line])
		for m in slots.search_all(line):
			var bits:PackedStringArray=m.get_string(1).split(":")
			if bits[0].is_valid_int() and (bits.size()>1 or not beat.slots.has(bits[0])):beat.slots[bits[0]]=bits[1] if bits.size()>1 else ""
	for k in kinds:
		for b in kinds[k]:
			for word in b.judge:
				if word.is_valid_int() and not b.slots.has(word):problems.append("%s judges [%s], which nobody says"%[b.id,word])
	for k in kinds.keys():
		kinds[k]=kinds[k].filter(func(b):return not b.lines.is_empty())
		if kinds[k].is_empty():kinds.erase(k)

# Words from one row are either-or. Everything else has to be true.
func conditions(words:String)->Array:
	var out:=[]
	var rows:={}
	for word in words.split(" ",false):
		if word.begins_with("!"):
			out.append({"not":word.substr(1)})
			continue
		var row:=-1
		for i in ROWS.size():
			if word in ROWS[i]:row=i
		if row<0:out.append({"any":[word]})
		elif rows.has(row):rows[row].any.append(word)
		else:
			rows[row]={"any":[word]}
			out.append(rows[row])
	return out

static func suits(beat:Dictionary,tags:Dictionary)->bool:
	for c in beat.when:
		if c.has("not"):
			if tags.has(c.not):return false
		elif not c.any.any(func(w):return tags.has(w)):return false
	return true

# Something that fits, that nobody here has heard for a while. Exact fits come up more.
func pick(kind:String,tags:Dictionary,heard:Array,must:="")->Dictionary:
	var choices:Array=kinds.get(kind,[]).filter(func(b):return suits(b,tags))
	if choices.is_empty():return {}
	if must:
		var exact:=choices.filter(func(b):return b.when.any(func(c):return must in c.get("any",[])))
		if exact:choices=exact
	var fresh:=choices.filter(func(b):return b.id not in heard)
	if fresh:choices=fresh
	# Nor should the whole hotel be saying the same thing at once.
	var rare:=choices.filter(func(b):return b.id not in about)
	if rare and randf()<.85:choices=rare
	var total:=0.
	for b in choices:total+=weight(b)
	var at:=randf()*total
	for b in choices:
		at-=weight(b)
		if at<=0.:
			about.append(b.id)
			if about.size()>70:about.pop_front()
			return b
	return choices[-1]

static func weight(b:Dictionary)->float:return 1.+minf(3.,b.when.size())*.5

func has(kind:String,tags:Dictionary)->bool:return kinds.get(kind,[]).any(func(b):return suits(b,tags))

# (one|two|three)
func choose(text:String)->String:
	for i in 20:
		var m:=alternatives.search(text)
		if not m:break
		text=text.left(m.get_start())+Array(m.get_string(1).split("|")).pick_random()+text.substr(m.get_end())
	while text.contains("  "):text=text.replace("  "," ")
	return text.strip_edges()
