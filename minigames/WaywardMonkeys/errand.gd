extends Control
## One stage: what is on the list, and how long it is taking. The clock counts up from the first
## step and stops when it gets back to the tree with the last thing on the list. A box is ticked in
## gold while it has one on, and in green once one is safe on the heap. What it gets home, it wears.
const Saga=preload("res://saga.gd")
const Creature=preload("res://runtime/animals/creature.gd")
var g
var saga
var n:=0
var wants:=[]
var got:=[]              # home
var on:=[]               # it has one on it now
var haul:=[]             # everything on the heap, in the order it came home
var seconds:=0.
var running:=false
var over:=-1.            # since the last of it
var clock:=Label.new()
var goal:=Label.new()
var rows:=[]
var shout:=Label.new()   # that is the lot
var said:=0.
var wait:=0.
var flash:=0.
var lost:=0.             # how long it has been without getting anything
var asked:=-1
const LOST:=70.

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
		on.append(false)
		var r:=Row.new()
		label(r,w.name,23,Color("fff4d6"))
		rows.append(r)
		col.add_child(r)
	label(shout,"That's the lot!  Back to the party!",38,Color("ffd27a"))
	shout.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	shout.offset_left=-500
	shout.offset_right=500
	shout.offset_top=112
	shout.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	shout.modulate.a=0.
	add_child(shout)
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

# One line of the list, with a box in front of it.
class Row extends Label:
	const DONE:=Color("a8e08f")
	const HAS:=Color("ffcf4a")
	var state:=0             # 1 is on it, 2 is home
	var pop:=0.
	func _init():
		var room:=StyleBoxEmpty.new()
		room.content_margin_left=36
		add_theme_stylebox_override("normal",room)
	func put(to:int):
		if to==state:return
		if to>state:pop=1.
		state=to
		add_theme_color_override("font_color",[Color("fff4d6"),HAS,DONE][state])
		queue_redraw()
	func _process(dt):
		if pop<=0.:return
		pop=maxf(0.,pop-dt*2.5)
		queue_redraw()
	func _draw():
		var at:=Vector2(13,size.y*.5+1)
		var dark:=Color("24352b")
		var ink:Color=[Color("fff4d6"),HAS,DONE][state]
		draw_rect(Rect2(at-Vector2.ONE*11.,Vector2.ONE*22.),dark,false,7.)
		draw_rect(Rect2(at-Vector2.ONE*11.,Vector2.ONE*22.),ink,false,3.)
		if state==0:return
		var tick:=PackedVector2Array([Vector2(-7,-1),Vector2(-1,7),Vector2(13,-13)])
		for i in tick.size():tick[i]=at+tick[i]*(1.+pop*.7)
		draw_polyline(tick,dark,10.,true)
		draw_polyline(tick,ink,5.,true)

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
		lost=0.
		kept.wanted=true
		flash=1.
		break
	haul.append(kept)
	if got.all(func(v):return v):finished()
	else:look()

func finished():
	over=0.
	running=false
	look()

# What it has on that is on the list. Things taken back off the heap were never away.
func look():
	var loose:Array=g.monkey.loot.holding().filter(func(w):return not w.get("stash",false))
	for i in wants.size():
		on[i]=false
		if got[i]:continue
		for w in loose:
			if not Saga.suits(wants[i],w):continue
			on[i]=true
			loose.erase(w)
			break
	for i in rows.size():rows[i].put(2 if got[i] or over>=0. else 1 if on[i] else 0)

# Is that still on the list?
func after(what:Dictionary)->bool:
	for i in wants.size():if not got[i] and not on[i] and Saga.suits(wants[i],what):return true
	return false

# Everything is either home or on it.
func ready_to_go()->bool:
	if over>=0.:return false
	for i in wants.size():if not got[i] and not on[i]:return false
	return true

# Back at the tree in all of it. No time to put anything down.
func home_in_style():
	for w in g.monkey.loot.holding():if not w.get("stash",false):banked(w)
	if over<0.:finished()

# A good while, and nothing to show for it. Somebody tells it where things are, one at a time.
func nudge(dt:float):
	if running:lost+=dt
	if lost<LOST or not g.menu:return
	lost=LOST*.4
	for k in wants.size():
		var i:=(asked+1+k)%wants.size()
		if got[i] or on[i] or not wants[i].has("where"):continue
		asked=i
		g.menu.tell("where%d"%i,"%s:  %s"%[wants[i].name.trim_suffix("."),wants[i].where],7.,9)
		return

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
		shout.modulate.a=move_toward(shout.modulate.a,0.,dt*3.)
		if over>1.7 and over-dt<=1.7:
			var best:bool=saga.record(n,seconds)
			g.main.party({"kind":"debrief","stage":n,"seconds":seconds,"wearing":outfit(),"record":best})
		return
	wait-=dt
	if wait<=0.:
		wait=.08
		var before:=ready_to_go()
		look()
		if ready_to_go() and not before:said=4.5
	said-=dt
	shout.modulate.a=move_toward(shout.modulate.a,1. if said>0. and ready_to_go() else 0.,dt*3.)
	if moving:running=true
	nudge(dt)
	if running:seconds+=dt
	clock.text=Saga.clock(seconds)
	tell()
	flash=maxf(0.,flash-dt*1.5)
	clock.modulate=Color.WHITE.lerp(Color("a8e08f"),flash)
