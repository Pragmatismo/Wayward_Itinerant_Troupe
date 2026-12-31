extends Control
## One stage: what is on the list, and how long it is taking. The clock counts up from the first
## step and stops when the last thing on the list is home. What it takes home gets worn to the party.
const Saga=preload("res://saga.gd")
const Creature=preload("res://runtime/animals/creature.gd")
var g
var saga
var n:=0
var wants:=[]
var got:=[]              # ticked
var haul:=[]             # everything on the heap, in the order it came home
var seconds:=0.
var running:=false
var over:=-1.            # since the last of it
var clock:=Label.new()
var goal:=Label.new()
var rows:=[]
var flash:=0.

func setup(game):
	g=game
	saga=g.main.saga
	n=g.level.stage
	wants=saga.stages[n].wants
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var col:=VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	col.position=Vector2(26,18)
	col.add_theme_constant_override("separation",3)
	add_child(col)
	col.add_child(label(Label.new(),saga.stages[n].title,28,Color("ffd27a")))
	for w in wants:
		got.append(false)
		var l:=label(Label.new(),"□  "+w.name,23,Color("fff4d6"))
		rows.append(l)
		col.add_child(l)
	label(clock,"0:00.0",42,Color("fff4d6"))
	label(goal,"",19,Color("cfe0d4"))
	for row in [[clock,14.],[goal,66.]]:
		row[0].set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		row[0].offset_left=-330
		row[0].offset_right=-28
		row[0].offset_top=row[1]
		row[0].horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		add_child(row[0])
	g.screen.add_child(self)
	tell()

static func label(l:Label,text:String,big:int,ink:Color)->Label:
	l.text=text
	l.add_theme_font_size_override("font_size",big)
	l.add_theme_color_override("font_color",ink)
	l.add_theme_color_override("font_outline_color",Color("24352b"))
	l.add_theme_constant_override("outline_size",9)
	return l

# What it is still on for.
func tell():
	var m:String=saga.medal(n,seconds)
	if m:goal.text="%s until %s"%[m.capitalize(),Saga.about(saga.stages[n].medals[m])]
	else:goal.text="In your own time"

# Home with something. Is it on the list?
func banked(what:Dictionary):
	if over>=0.:return
	var kept:={}
	for key in ["asset","variant","state","mesh"]:if what.has(key):kept[key]=what[key]
	for i in wants.size():
		if got[i] or not Saga.suits(wants[i],what):continue
		got[i]=true
		kept.wanted=true
		rows[i].text="✔  "+wants[i].name
		rows[i].add_theme_color_override("font_color",Color("a8e08f"))
		flash=1.
		break
	haul.append(kept)
	if got.all(func(v):return v):
		over=0.
		running=false

# What there is to show for it: what was asked for, and then whatever there is still room for.
func outfit()->Array:
	var out:=[]
	var full:={}
	for first in [true,false]:
		for w in haul:
			if w.get("wanted",false)!=first:continue
			var way:Dictionary=Creature.way(w)
			if way.is_empty() or full.has(way.slot):continue
			full[way.slot]=true
			out.append(w)
	return out

func tick(dt:float,moving:bool):
	if over>=0.:
		over+=dt
		if over>1.7 and over-dt<=1.7:
			var best:bool=saga.record(n,seconds)
			g.main.party({"kind":"debrief","stage":n,"seconds":seconds,"wearing":outfit(),"record":best})
		return
	if moving:running=true
	if running:seconds+=dt
	clock.text=Saga.clock(seconds)
	tell()
	flash=maxf(0.,flash-dt*1.5)
	clock.modulate=Color.WHITE.lerp(Color("a8e08f"),flash)
