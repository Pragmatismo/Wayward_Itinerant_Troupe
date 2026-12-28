extends RefCounted
## The Conversations page of the sandbox menu. Every change shows straight away.
const SLIDERS=[
	["HOW IT LOOKS",[
		["quiet","How solid when not selected",.0,1.,.05,"%d%%",100.],
		["lit","How solid when selected",.3,1.,.05,"%d%%",100.],
		["size","Size",.7,1.8,.05,"%d%%",100.],
		["lines","Messages shown in a groupchat",1.,6.,1.,"%d",1.],
		["linger","Fade away after a silence of",1.,30.,.5,"%.1fs",1.]]],
	["TIMING",[
		["show","Each message lasts about",.6,6.,.1,"%.1fs",1.],
		["gap","Pause before somebody answers",0.,3.,.1,"%.1fs",1.],
		["fast","Speeds up with the game, at most",1.,8.,.5,"%.1f×",1.]]],
	["HOW MUCH THEY TALK",[
		["chatty","Chattiness",0.,4.,.1,"%d%%",100.],
		["curious","Stopping to watch other people",0.,4.,.1,"%d%%",100.],
		["plans","Planning ahead in the filofax",0.,2.,.1,"%d%%",100.],
		["length","Length of conversations",.3,3.,.1,"%d%%",100.],
		["most","Most conversations at once",1.,24.,1.,"%d",1.],
		["spice","Sauciness",0.,2.5,.1,"%d%%",100.]]],
	["LOVE",[
		["romance","Romance",0.,2.,.1,"%d%%",100.]]],
	["BEHAVING THEMSELVES",[
		["naughty","Naughtiness",0.,2.,.1,"%d%%",100.]]]]
var ui
var g

func open(hud):
	ui=hud
	g=ui.g
	var s=g.talk.settings
	ui.title.text="Conversations"
	ui.button("‹ Sandbox",ui.show_page.bind("tools"))
	var bar=ui.row()
	for entry in [["Groupchat","group"],["Separate bubbles","each"]]:
		var b=ui.button(entry[0],func():
			s.put("style",entry[1])
			ui.dirty=true,bar)
		b.modulate=Color.WHITE if s.values.style==entry[1] else Color(1,1,1,.5)
	for entry in [["People talk to each other","on"],["Shrink to a sticker when far away","shrink"],["Show the dice","dice"]]:
		var b=CheckButton.new()
		b.focus_mode=Control.FOCUS_NONE
		b.text=entry[0]
		b.button_pressed=s.values[entry[1]]
		b.toggled.connect(func(on):s.put(entry[1],on))
		ui.list.add_child(b)
	for part in SLIDERS:
		ui.label(part[0],ui.MINT)
		for row in part[1]:slider(row)
	ui.label("TRY IT",ui.MINT)
	bar=ui.row()
	ui.button("Start one near here",start.bind(""),bar)
	ui.button("Decide something",start.bind("decide"),bar)
	ui.button("Bring back hidden ones",func():
		for c in g.talk.chats:c.dismissed=false)
	ui.button("Read the script file again",func():
		g.talk.reload()
		g.planner.reload()
		g.note("Read talk.txt again. %d problems"%g.talk.book.problems.size() if g.talk.book.problems else "Read talk.txt again"))
	couples()
	ui.button("Put everything back to normal",func():
		s.usual()
		ui.dirty=true)
	ui.label("Click a conversation, or anybody in it, to bring it forward. Right-click to wave it away. Selecting one of the people brings it back.",ui.CREAM)
	if g.talk.recent:
		ui.label("JUST NOW",ui.MINT)
		for c in g.talk.recent.slice(0,6):
			var b=ui.button(g.register.and_list(c.names)+"   ·   "+g.schedule.Lib.clock(c.at),func():pass)
			b.pressed.connect(reveal.bind(b,c))

# Who is in love, and a nudge if you would like to watch.
func couples():
	var pairs:Array=g.romance.pairs.filter(func(w):return is_instance_valid(w.a) and is_instance_valid(w.b))
	ui.label("IN LOVE HERE",ui.MINT)
	if pairs.is_empty():
		ui.label("Nobody downstairs just now.",ui.CREAM)
		return
	pairs.sort_custom(func(x,y):return g.romance.heart(x)>g.romance.heart(y))
	for w in pairs.slice(0,12):
		var o:Dictionary=g.romance.of(w.a)
		ui.label(g.romance.describe(w)+(" · "+w.a.mind.why.to_lower() if o else ""),ui.CREAM)
		var bar=ui.row()
		ui.button("Find",func():
			if is_instance_valid(w.a):g.ui.locate(w.a),bar)
		var b=ui.button("Time together",func():
			for p in [w.a,w.b]:
				if is_instance_valid(p) and p.job and p.job.automatic and not g.romance.has(p):p.job.cancel()
			if g.romance.together.begin(w,w.a):g.watch(w.a)
			else:g.note("Nowhere for them to go just now")
			ui.dirty=true,bar)
		b.disabled=not o.is_empty() or not g.romance.together.can(w.a) or not g.romance.together.can(w.b)

func reveal(b,c:Dictionary):
	var next=b.get_index()+1
	if ui.list.get_child_count()>next and ui.list.get_child(next).has_meta("words"):
		ui.list.get_child(next).queue_free()
		return
	var words=ui.label("\n".join(c.lines),ui.CREAM)
	words.set_meta("words",true)
	ui.list.move_child(words,next)

func slider(row:Array):
	var s=g.talk.settings
	var line=ui.label("",Color.WHITE)
	var bar:=HSlider.new()
	bar.min_value=row[2]
	bar.max_value=row[3]
	bar.step=row[4]
	bar.value=s.values[row[0]]
	bar.focus_mode=Control.FOCUS_NONE
	bar.custom_minimum_size.y=22
	bar.mouse_filter=Control.MOUSE_FILTER_PASS
	bar.scrollable=false
	var show:=func(v):line.text="%s    %s"%[row[1],row[5]%(roundi(v*row[6]) if "%d" in row[5] else v)]
	show.call(bar.value)
	bar.value_changed.connect(func(v):
		show.call(v)
		s.values[row[0]]=v)
	bar.drag_ended.connect(func(_moved):s.put(row[0],bar.value))
	ui.list.add_child(bar)

# The two nearest people who are free, or whoever is selected and their neighbour.
func start(kind:String):
	var focus:Vector2=g.chosen.here if g.chosen else g.player.here
	var free:Array=g.local_cast().filter(func(p):return p!=g.player and g.talk.ready(p) not in ["","queue"])
	free.sort_custom(func(a,b):return a.here.distance_squared_to(focus)<b.here.distance_squared_to(focus))
	var best:=[]
	var gap:=INF
	for a in free.slice(0,14):
		for b in free:
			if a==b or kind=="decide" and not (g.talk.can_plan(a) and g.talk.can_plan(b)):continue
			var d:float=a.here.distance_to(b.here)
			if d<4. and d+a.here.distance_to(focus)*.15<gap:
				gap=d+a.here.distance_to(focus)*.15
				best=[a,b]
	var c=g.talk.begin(best,kind) if best else null
	if not c:return g.note("Nobody free is standing or sitting close enough together just now")
	g.bubbles.select(c)
	g.watch(best[0])
