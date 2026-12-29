extends CanvasLayer
const MINT=Color("75e0c4")
const CREAM=Color("f4e7ca")
var g
var page=""
var drag=0.
var dirty=true
var panel=PanelContainer.new()
var list=VBoxContainer.new()
var status=Label.new()
var hint=Label.new()
var title=Label.new()
var scroll=ScrollContainer.new()
var outfit_status
var weather_picker
var flash_toggle
var time_slider
var readout
var service_revision=-1
var roster_labels={}
var countdowns=[]
var location_time=0.
var location=""
var last_job

func skin(color,radius=9):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(color)
	s.set_corner_radius_all(radius)
	s.content_margin_left=13
	s.content_margin_right=13
	s.content_margin_top=9
	s.content_margin_bottom=9
	return s

func label(text,color=Color.WHITE,parent=list):
	var l=Label.new()
	l.text=text
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

func row(parent=list):
	var h=HBoxContainer.new()
	h.add_theme_constant_override("separation",6)
	parent.add_child(h)
	return h

func button(text,cb,parent=list):
	var b=Button.new()
	b.text=text
	if parent==list:
		b.clip_text=true
		b.tooltip_text=text
	b.focus_mode=Control.FOCUS_NONE
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal",skin("264551",5))
	b.add_theme_stylebox_override("hover",skin("287967",5))
	b.add_theme_stylebox_override("pressed",skin("126556",5))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

var staff=preload("res://runtime/staff_monitor.gd").new()
var monitor=preload("res://runtime/guest_monitor.gd").new()

var appeal=preload("res://runtime/appeal_panel.gd").new()
var desk=preload("res://runtime/guests/desk.gd").new()
var talk_page=preload("res://runtime/talk/page.gd").new()
var pastime_page=preload("res://runtime/pastime_page.gd").new()
var animal_page=preload("res://runtime/animals/page.gd").new()
var pace:HBoxContainer

func setup(game):
	add_child(appeal)
	appeal.hide()
	add_child(monitor)
	monitor.setup(game)
	add_child(staff)
	staff.setup(game)
	g=game
	var top=HBoxContainer.new()
	add_child(top)
	top.position=Vector2(16,16)
	top.add_child(status)
	for entry in [["E   Interact","near"],["I   Bag","bag"],["Outfits","outfits"],["F2   Sandbox","tools"]]:
		button(entry[0],toggle.bind(entry[1]),top)
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.grow_vertical=Control.GROW_DIRECTION_BEGIN
	hint.offset_left=16
	hint.offset_top=-60
	hint.offset_bottom=-16
	for l in [status,hint]:
		l.add_theme_stylebox_override("normal",skin("10242fee"))
		l.add_theme_color_override("font_color",MINT)
		l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left=-395
	panel.offset_right=-16
	panel.offset_top=16
	panel.offset_bottom=-16
	panel.add_theme_stylebox_override("panel",skin("10242ff7"))
	var col=VBoxContainer.new()
	panel.add_child(col)
	var head=row(col)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size",21)
	title.add_theme_color_override("font_color",MINT)
	head.add_child(title)
	button("×",close,head).size_flags_horizontal=Control.SIZE_SHRINK_END
	add_child(game.usage.overlay)
	# Under the panels, so its numbers never cover them.
	move_child(game.usage.overlay,0)
	add_child(desk)
	desk.setup(game)
	speed_keys()
	col.add_child(scroll)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",7)
	close()

func close():
	appeal.stop()
	page=""
	panel.hide()

func show_page(id):
	if id!="appeal":appeal.stop()
	if staff.selected:staff.open([])
	if monitor.expanded:monitor.expand(-1)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if id=="near" and g.player.job:id="actions"
	page=id
	scroll.scroll_vertical=0
	panel.show()
	dirty=true

func toggle(id):
	if page==id:close()
	else:show_page(id)

func _process(_dt):
	if page=="people":
		for actor in roster_labels:
			if is_instance_valid(actor):roster_labels[actor].text=activity(actor)
	if page=="pastimes" and not dirty:
		traffic_timer-=_dt
		if traffic_timer<=0:
			traffic_timer=.7
			dirty=pastime_page.seen!=pastime_page.state(g)
	if page=="animals" and not dirty:
		traffic_timer-=_dt
		if traffic_timer<=0:
			traffic_timer=1.2
			dirty=animal_page.seen!=animal_page.state(g)
	if page in ["traffic","service"]:
		traffic_timer-=_dt
		if traffic_timer<=0:dirty=true
	var p=g.player
	var job=p.job
	if job!=last_job:
		if job and page not in ["outfits","appeal"]:show_page("actions")
		elif page=="actions":close()
		last_job=job
	if page=="environment" and is_instance_valid(time_slider):
		time_slider.set_value_no_signal(fposmod(g.minutes,1440.))
		readout.text=g.clock_text()+("   ·   Frozen" if not g.clock_rate or not g.speed else "   ·   %s×"%(g.clock_rate*(g.speed if g.linked else 1.)))
	for b in pace.get_children():b.modulate=Color.WHITE if is_equal_approx(b.get_meta("rate"),g.speed) else Color(1,1,1,.55)
	location_time-=_dt
	if location_time<=0:
		location_time=.2
		location=g.behaviour.place(p.here)
	status.text="%s   /   %s     •     %s     %s ×     |     %s"%[g.config.title,g.config.maps[g.map_id].name,p.identity.name+(" · "+p.role if p.role else ""),g.speed,g.clock_text()]
	if location:status.text+="   ·   "+location
	var text="%s   %s    ·    1–5 Views    ·    RMB Look    ·    Tab Switch    ·    Space Door"%[g.mode,g.VIEWS[g.mode]]
	if g.chosen:text+="    ·    T  "+g.chosen.identity.name
	if g.placing:text="Click to place "+g.placing.name+"    ·    Right-click / Esc to finish"
	elif g.watching:text="Following "+g.watching.identity.name+"    ·    "+activity(g.watching)+"    ·    Esc to stop"
	elif g.timer>0:text=g.message
	elif p.asleep:text="Fast asleep    ·    E  Wake up    ·    =  Speed up time    ·    −  Slow down"
	elif p.order:text=p.order.phase+" · "+p.order.rule.item+" · Esc to cancel"
	elif job:text="Esc  Leave    ·    "+job.obj.f.name+"    /    "+str(job.key if job.key else "Approach")
	elif p.swim.wet:text="Swimming    ·    E  Splash and play    ·    WASD  Steer    ·    Swim to the edge to climb out"
	elif p.swim.wading and not p.swim.phase:text="Wading    ·    E  Stomp and splash"
	elif p.swim.phase:text="Going for a swim    ·    Esc  Stop"
	elif p.action:text="Esc  Stop    ·    "+p.action.name
	elif g.mode in [2,3]:text="WASD Move    ·    Shift Run    ·    RMB Look    ·    M Lock mouse    ·    1–5 Views"
	elif g.mode==4:text="Click floor to walk or object to use    ·    Double-click a person to control    ·    1–5 Views"
	elif g.mode==5:text="WASD Pan    ·    R / F Elevation    ·    Ctrl-click Jump    ·    RMB Look    ·    1–5 Views"
	if not job and not p.order and not g.watching and not g.placing:
		for t in g.orders.tickets.values():
			if g.orders.can_serve(p,t):
				text="E   Serve "+t.buyer.identity.name+" · "+t.rule.item+" · "+str(ceili(t.left))+"s"
				break
	hint.text=text
	if page=="appeal" and appeal.visible:return
	if page=="service" and service_revision==g.orders.revision and traffic_timer>0:
		for pair in countdowns:
			if is_instance_valid(pair[0]):pair[0].text=order_text(pair[1])
		return
	if page=="roles" and is_instance_valid(report) and report.is_inside_tree() and inspecting==(g.chosen if g.chosen else g.player) and role_count==g.people.size() and duty_state==duty_key(inspecting):
		refresh_in-= _dt
		if refresh_in<=0:
			refresh_in=.25
			describe()
		return
	if page=="outfits" and is_instance_valid(outfit_status) and outfit_status.is_inside_tree():
		outfit_status.text=g.outfits.status()
		return
	if dirty and page and (page!="environment" or not is_instance_valid(time_slider) or not time_slider.is_inside_tree()):refresh()

func refresh():
	dirty=false
	service_revision=-1
	roster_labels.clear()
	countdowns.clear()
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var p=g.player
	match page:
		"appeal":appeal.open(self)
		"service":service_page()
		"near":
			title.text="Within reach"
			var options=g.close_by()
			if not options:label("Move closer to a door, lift, loose prop or interactive object.")
			for item in options:button(item[0],use_near.bind(item))
		"actions":
			var s=p.job
			if not s:
				close()
				return
			title.text=s.obj.f.name
			label(s.slot.capitalize()+"   /   "+(s.key.capitalize() if s.key else "Approaching"),CREAM)
			for role in s.actors:label(role.capitalize()+"    ·    "+s.actors[role].identity.name)
			if s.appointment:
				label(s.appointment.title)
				button("End appointment",s.cancel)
				return
			if s.ticket or s.purchase:
				label("Serving "+s.ticket.buyer.identity.name if s.ticket else "Collecting your order")
				button("Cancel",s.cancel)
				return
			var actions=s.options()
			for id in actions:
				var opt=actions[id]
				var b=button(opt[0]+("   ·   "+opt[1] if opt[1] else ""),s.choose.bind(id))
				b.disabled=not opt[1].is_empty()
				if s.repeatable(id) and not opt[1]:
					button("Loop "+opt[0]+" until stopped",s.choose.bind(id,INF))
			if s.repeat_left>0:button("Stop after this cycle",stop_loop.bind(s))
			button("Leave interaction",s.cancel)
		"lift":
			title.text="Lift"
			for id in g.config.maps:
				if id!=g.map_id:button(g.config.maps[id].name,travel.bind(id,true))
		"environment":environment()
		"outfits":outfits()
		"tools":tools()
		"project":project_page()
		"traffic":traffic()
		"talk":talk_page.open(self)
		"pastimes":pastime_page.open(self)
		"animals":animal_page.open(self)
		"people":people()
		"roles":roles()
		"places":places()
		"bag":inventory()
		"props":
			title.text="Give to "+p.identity.name
			var ids=g.Props.assets.keys()
			ids.sort()
			for id in ids:
				var kit=g.Props.assets[id]
				for v in kit.variants:
					button(kit.title+(" · "+v if v!="Default" else ""),supply.bind(id,v))
		"help":
			title.text="Controls"
			for t in ["1   Isometric    /    Shift to run","2   Third person    /    WASD to move","3   First person    /    Hold RMB to look","4   Click ground to walk or item to use","5   Free camera    /    WASD and R, F","Wheel zoom    /    Q, C turn camera    /    M lock mouse","Click a person to select. Right-click ground to send them or an object to have them use it. Double-click or T to take over.","Tab   Cycle people on this floor","E   Nearby actions or interaction menu","Space   Open or close door","I   Inventory     U   Use     G   Drop","Esc   Close panel, then cancel activity","Ctrl-click   Jump to point","P   Pause    /    F5   Reload map and clips"]:
				label(t)
			button("Back to sandbox",show_page.bind("tools"))

func use_near(item):
	close()
	if item not in g.close_by():return
	match item[1]:
		"menu":g.orders.request(g.player,item[2],item[3])
		"activity":g.activity(g.player,item[2][0],item[2][1])
		"shore":g.player.swim.leave(g.player)
		"stomp":g.player.swim.kick(g.player)
		"splash":g.player.swim.play(g.player)
		"swim":
			if not g.player.swim.start(g.player,item[2]):g.note("No path to the pool")
		"stop_swim":g.player.halt()
		"drive":g.buggy.enter(g,item[2])
		"park":g.buggy.leave(g)
		"lift":show_page("lift")
		"animal":g.animals.answer(g.player,item[2],item[3])
		"bed":g.rest.bed(g.player)
		"talk":
			if not g.talk.begin([g.player,item[2]]):g.note(item[2].identity.name+" is busy")
		"prop":g.pickup(item[2])
		"event_join":
			if not g.events.join(g.player,item[2]):g.note("No room left")
		"event_leave":item[2].drop(g.player,"")
		"object":g.use_object(g.player,item[2])
		"prepare":g.interact(g.player,item[2])
		"cancel_order":g.orders.cancel(item[2])
		"serve":g.orders.serve(g.player,item[2])
		"door":g.world.toggle(item[2],not item[2].open)

func travel(id,lift):
	if lift and g.player.here.distance_to(g.world.portals[g.config.lift])>2.4:
		g.note("Move back to the lift")
		close()
		return
	close()
	g.travel(id,lift)

func weather_control():
	weather_picker=OptionButton.new()
	weather_picker.focus_mode=Control.FOCUS_NONE
	for name in ["Sunny","Light rain","Steady rain","Heavy rain","Storm","Heavy storm","Cloudy","Sunny · soft breeze"]:weather_picker.add_item(name)
	weather_picker.select(g.sky_choice())
	weather_picker.item_selected.connect(g.set_weather)
	list.add_child(weather_picker)

func environment():
	title.text="Time, lighting & weather"
	readout=label(g.clock_text(),MINT)
	time_slider=HSlider.new()
	time_slider.max_value=1439
	time_slider.step=1
	time_slider.value=fposmod(g.minutes,1440.)
	time_slider.value_changed.connect(g.seek)
	list.add_child(time_slider)
	for presets in [[["Sunrise",6],["Noon",12],["Sunset",18]],[["Twilight",19],["Night",22],["Midnight",0]]]:
		var line=row()
		for item in presets:button(item[0],g.seek.bind(item[1]*60),line)
	label("WEATHER",MINT)
	weather_control()
	flash_toggle=CheckButton.new()
	flash_toggle.text="Lightning flashes in storms"
	flash_toggle.focus_mode=Control.FOCUS_NONE
	flash_toggle.button_pressed=g.flashes
	flash_toggle.toggled.connect(g.set_flashes)
	list.add_child(flash_toggle)
	label("CLOCK RATE · TIME OF DAY",MINT)
	var rates=row()
	for rate in [0,.5,1,2,4,8]:
		button("Ⅱ" if not rate else "%s×"%rate,set_clock_rate.bind(rate),rates)
	label("Real minutes per day at 1×",CREAM)
	var length=SpinBox.new()
	length.max_value=1440
	length.min_value=1
	length.value=g.day_length
	length.value_changed.connect(func(n):g.day_length=n)
	list.add_child(length)
	for entry in [["Link clock to simulation speed","linked"],["Studio lighting · fixed noon","studio"]]:
		var toggle=CheckButton.new()
		toggle.text=entry[0]
		toggle.focus_mode=Control.FOCUS_NONE
		toggle.button_pressed=g.get(entry[1])
		toggle.toggled.connect(clock_flag.bind(entry[1]))
		list.add_child(toggle)
	label("Pause the clock to hold the light while guests move. P pauses both. Fast-forwarding can trigger scheduled needs.")
	button("Back to sandbox",show_page.bind("tools"))

func clock_flag(on,id):
	g.set(id,on)
	g.update_light()

func set_clock_rate(rate):
	g.clock_rate=rate

# What is being played, and what else there is.
func project_page():
	button("‹ Sandbox",show_page.bind("tools"))
	title.text=str(g.config.title)
	label("PROJECT · "+g.project.get_file(),MINT)
	if g.config.get("notes",""):label(str(g.config.notes)).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label("Its own people · "+(", ".join(g.characters.docs.values().filter(func(d):return d.local).map(func(d):return d.doc.name)) if g.characters.docs.values().any(func(d):return d.local) else "none yet")).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label("SWITCH TO",MINT)
	for folder in g.Layers.projects():
		if folder!=g.project:button(folder.get_file(),g.get_parent().switch.bind(folder))

# Different versions of the same person.
func states_of(p):
	var id:String=g.register.of(p).get("person","")
	if not id or g.characters.states(id).size()<2:return
	label("STATE",MINT)
	for s in g.characters.states(id):
		var b=button(s if s else "Usual self",func():
			g.characters.change(id,s)
			g.note("Changing as soon as there is a moment")
			refresh())
		b.disabled=s==g.characters.state(id)

func tools():
	button("Spawn Taxi",g.delivery.dispatch.bind(g))
	button("Appeal overlays",show_page.bind("appeal"))
	button("Project · "+str(g.config.title),show_page.bind("project"))
	button("Hotel register",open_register)
	button("Hotel schedule",open_schedule)
	button("Reviews",open_reviews)
	button("What gets used",open_usage)
	button("Hide the usage map" if g.usage.overlay.on else "Usage on the map",func():
		g.usage.overlay.show_map(not g.usage.overlay.on)
		close())
	button("Holiday brochure",brochure)
	button("Traffic diagnostics",show_page.bind("traffic"))
	title.text="Sandbox"
	var bar=row()
	for entry in [["Roster","people"],["Places","places"],["Controls","help"]]:
		button(entry[0],show_page.bind(entry[1]),bar)
	if g.orders.rules:button("Customer service",show_page.bind("service"))
	if g.behaviour.data:button("Spawn & inspect",show_page.bind("roles"))
	button("Outfits",show_page.bind("outfits"))
	button("Conversations",show_page.bind("talk"))
	button("Pastimes",show_page.bind("pastimes"))
	button("Animals",show_page.bind("animals"))
	button("Time, lighting & weather",show_page.bind("environment"))
	button("Reset NPC behaviour",g.reset_npcs)
	label("CAMERA",MINT)
	for i in range(1,6):button(str(i)+"    "+g.VIEWS[i],g.set_view.bind(i))
	label("SIMULATION SPEED",MINT)
	bar=row()
	for rate in [0,.5,1,2,4,8]:button("Ⅱ" if not rate else str(rate)+"×",set_rate.bind(rate),bar)
	for entry in [["Show names","labels"],["Personal space","avoidance"],["Show walking paths","debug_paths"],["Hide walls in the way","cut"]]:
		var b=CheckButton.new()
		b.focus_mode=Control.FOCUS_NONE
		b.text=entry[0]
		b.button_pressed=g.get(entry[1])
		b.toggled.connect(flag.bind(entry[1]))
		list.add_child(b)
	button("Give a prop",show_page.bind("props"))
	button("Reload map and animations",g.reload_all)
	label("%d objects   ·   %d doors   ·   %d people\n%s detail   ·   %d FPS"%[g.world.objects.size(),g.world.doors.size(),g.local_cast().size(),g.player.body.active_detail,Engine.get_frames_per_second()],CREAM)

func open_register():
	close()
	desk.open_book()

func open_reviews():
	close()
	desk.open_reviews()

func open_usage(key:=""):
	close()
	desk.open_usage(key)

# Short enough for a label. Today is only the time.
func when(at:float)->String:
	var d:=floori(at/1440.)
	return ("" if d==floori(g.minutes/1440.) else "Day %d, "%(d+1))+"%02d:%02d"%[int(fposmod(at,1440.))/60,int(fposmod(at,1440.))%60]

func open_schedule():
	close()
	desk.open_schedule()

# The hotel waits while its brochure is read.
func brochure():
	close()
	var window=load("res://brochure/brochure.gd").new()
	add_child(window)
	get_tree().paused=true
	window.closed.connect(func():get_tree().paused=false)
	window.open(g.base,load("res://brochure/destination.gd").from_game("res://game.json"))

func flag(on,id):
	g.set(id,on)
	g.path_lines.visible=g.debug_paths

# Always in reach, beside the guest box. P, minus and equals do the same.
func speed_keys():
	pace=HBoxContainer.new()
	pace.add_theme_constant_override("separation",4)
	add_child(pace)
	move_child(pace,desk.get_index())
	pace.position=Vector2(282,66)
	for rate in [0,1,2,4,8]:
		var b=button("Ⅱ" if not rate else "%d×"%rate,set_rate.bind(float(rate)),pace)
		b.custom_minimum_size=Vector2(40,28)
		b.set_meta("rate",float(rate))
		b.tooltip_text="Pause · P" if not rate else "Simulation speed · − and ="

func set_rate(rate):
	g.speed=rate

func people():
	title.text="Roster"
	button("‹ Sandbox",show_page.bind("tools"))
	label("%d on floor   ·   %d interactions"%[g.local_cast().size(),g.sessions.size()],MINT)
	for p in g.local_cast():
		label(p.identity.name+(" · "+p.role if p.role else "")+(" · You" if p==g.player else ""),MINT)
		if p!=g.player:roster_labels[p]=label(activity(p))
		var r=row()
		if p!=g.player:
			button("Control",g.possess.bind(p),r)
			button("Select",select.bind(p),r)
			button("Bring here",bring.bind(p),r)
			button("Stop watching" if g.watching==p else "Follow camera",g.watch.bind(null if g.watching==p else p))
		if p.job:
			button("Leave "+p.job.obj.f.name,p.job.cancel)
		elif p!=g.player:
			r=row()
			button("Resume autonomy",g.reset_npcs.bind(p))
			for mode in ["Stay","Wander","Follow"]:button("Follow me" if mode=="Follow" else mode,order.bind(p,mode),r)
			r=row()
			button("+ Stop here",add_stop.bind(p),r)
			button("Patrol (%d)"%p.patrol.size(),order.bind(p,"Patrol"),r).disabled=p.patrol.size()<2
			button("Clear",clear_stops.bind(p),r)
	label("Add stops at your current position to make a patrol. Select a partner before using a two-person object.",CREAM)

func select(p):
	g.chosen=p
	close()

func add_stop(p):
	p.patrol.append(g.player.here)
	dirty=true

func clear_stops(p):
	p.patrol.clear()
	order(p,"Stay")

func order(p,mode):
	p.direct(mode,g.player if mode=="Follow" else null)
	dirty=true

func place(spec):
	g.begin_place(spec)
	close()

func bring(p):
	g.jump_to(g.player.here+Vector2.RIGHT,p)

func places():
	title.text="Jump to"
	for id in g.config.maps:button(g.config.maps[id].name,travel.bind(id,false))
	var pools=[]
	for lane in g.lanes:
		if lane.pool.id in pools:continue
		pools.append(lane.pool.id)
		button(lane.pool.name if lane.pool.has("beach") else lane.pool.name+" · Poolside",jump.bind(lane.deck))
	for id in g.world.portals:button(id.capitalize(),jump.bind(g.world.portals[id]))
	for o in g.active_objects:
		var d=g.graph_for(g.player,o)
		if not d:continue
		for slot in d.slots:
			var a=g.Session.anchor(o,d,slot,d.roles[0]).origin
			var q=Vector2(a.x,a.z)
			button("%s · %s  (%d, %d)"%[o.f.name,slot,q.x,q.y],jump.bind(q))
	for o in g.world.objects.values():
		if o.prop and g.Graph.resolve(g.player.styles,"prop",o.f.model):
			button(o.f.name+"  (%d, %d)"%[o.at.x,o.at.y],jump.bind(o.at))

func jump(q):
	g.jump_to(q)
	close()

func supply(id,v):
	g.player.receive(id,v)
	show_page("bag")

func inventory():
	var p=g.player
	title.text=p.identity.name+"  /  Bag"
	if p.job or p.action:
		label("Finish the activity before changing held items.")
		return
	button("+ Give a prop",show_page.bind("props"))
	for item in p.Handling.removable(p):button(item[1],take_off.bind(item[0]))
	for item in p.bag:
		var name=g.Props.assets[item.asset].title
		if item.variant!="Default":name+=" · "+item.variant
		button(("✓  " if is_same(item,p.held) else "")+name,equip.bind(item))
	if not p.held:return
	var bar=row()
	if p.held.asset=="plated_meal":
		button("Eat",eat_meal,bar)
	elif p.uses():
		for u in p.uses():button(u[1],use_prop.bind(u[0]),bar)
	else:button("Use",use_prop,bar)
	button("Stow",equip.bind({}),bar)
	button("Drop",g.drop,bar)
	for other in g.local_cast():
		if other!=p and other.here.distance_to(p.here)<3 and not other.job:
			button("Give to "+other.identity.name,give.bind(other))

func give(p):
	var h=g.player.held
	if h and p.here.distance_to(g.player.here)<3 and g.player.remove_held():
		p.receive(h.asset,h.variant,h.state)
	dirty=true

func take_off(key):
	close()
	g.player.Handling.take_off(g.player,key)

func use_prop(id:=""):
	close()
	g.player.use(id)

func equip(item):
	g.player.equip(item)
	dirty=true

func stop_loop(s):
	s.repeat_left=0.
	dirty=true

func outfits():
	title.text="Outfits"
	button("‹ Sandbox",show_page.bind("tools"))
	var mix=g.outfits
	label("VISIBLE LAYERS",MINT)
	for key in mix.layers:
		var toggle=CheckButton.new()
		toggle.text=key
		toggle.focus_mode=Control.FOCUS_NONE
		toggle.button_pressed=mix.layers[key]
		toggle.toggled.connect(func(on):mix.layers[key]=on;mix.render_all(g))
		list.add_child(toggle)
	label("DRESS EVERYONE FOR",MINT)
	var staff_toggle=CheckBox.new()
	staff_toggle.text="Include working staff"
	staff_toggle.button_pressed=mix.include_staff
	staff_toggle.toggled.connect(func(on):mix.include_staff=on;mix.apply_situation(g,mix.situation))
	list.add_child(staff_toggle)
	picker({"":"Automatic","swimming":"Swimming","sleeping":"Sleeping","relaxing":"Casual","formal":"Smart","wet-weather":"Rain","sports":"Sports"},mix.situation,func(id):mix.apply_situation(g,id))
	button("Reroll outfits",func():mix.apply_situation(g,mix.situation,true))
	outfit_status=label(mix.status(),MINT)
	label("Automatic restores normal outfits. People without a suitable outfit keep their clothes.")

var source_choice=""
var employment="guest"
var assignment=""
var job_id=""
var team_id=""
var inspecting
var report
var refresh_in=0.
var role_count=0
var duty_state=[]
func duty_key(p):
	return [p.mind.has("shift"),p.mind.has("pending_duty")] if p else []

func picker(values,current,callback):
	var field=OptionButton.new()
	field.fit_to_longest_item=false
	field.focus_mode=Control.FOCUS_NONE
	for key in values:
		field.add_item(values[key])
		if current==key:field.select(field.item_count-1)
	field.item_selected.connect(func(i):callback.call(values.keys()[i]))
	list.add_child(field)

func spawn_controls():
	var b=g.behaviour
	label("PERSON OR GROUP",MINT)
	var sources={}
	for key in b.sources:sources[key]=key
	if not sources:
		label("No Studio people available")
		return
	if not sources.has(source_choice):source_choice=b.default_group() if b.default_group() else sources.keys()[0]
	picker(sources,source_choice,func(key):
		source_choice=key
		refresh())
	label("EMPLOYMENT",MINT)
	picker({"guest":"Guest","team":"Staff · assigned","free":"Staff · unassigned"},employment,func(key):employment=key;assignment="";refresh())
	job_id=""
	team_id=""
	var choices={}
	if employment=="team":
		for name in g.world.plan.get("overlays",{}):
			var layer=g.world.plan.overlays[name]
			if layer.has("team_id") and g.shifts.definitions.has(layer.job):
				choices[layer.team_id]=name+" · "+g.shifts.definitions[layer.job].name
	elif employment=="free":
		for key in g.shifts.definitions:choices[key]=g.shifts.definitions[key].name
	if choices:
		if not choices.has(assignment):assignment=choices.keys()[0]
		picker(choices,assignment,func(key):assignment=key;refresh())
		if employment=="team":
			team_id=assignment
			for layer in g.world.plan.overlays.values():
				if layer.get("team_id")==assignment:job_id=layer.job
		else:job_id=assignment
	elif employment!="guest":
		label("No matching teams or jobs available.")
		return
	var bar=row()
	var unique=b.sources.get(source_choice,{}).get("kind")=="Unique"
	for n in ([1] if unique else [1,5,10]):
		button("+ "+str(n),func():b.enqueue(source_choice,n,job_id,team_id),bar)
	button("Place",func():place({"name":sources[source_choice],"spawn_args":[source_choice,job_id,team_id]}),bar)
	bar=row()
	button("Reload library",func():
		g.reload_people()
		g.outfits.outer_pool.clear()
		g.outfits.garments.clear()
		g.outfits.jewels.clear()
		g.outfits.attached_ids.clear()
		g.outfits.jewel_ids.clear()
		g.outfits.reload_looks(g.base)
		refresh(),bar)

var chain_id=""

func roles():
	title.text="Spawn & inspect"
	var b=g.behaviour
	inspecting=g.chosen
	role_count=g.people.size()
	button("‹ Sandbox",show_page.bind("tools"))
	var layers={"":"Map overlay · Off"}
	for id in g.World.Plan.layers(g.world.plan):layers[id]=id
	picker(layers,g.world.overlay_key,func(id):g.world.show_overlay(id))
	spawn_controls()
	var toggle=CheckBox.new()
	toggle.text="Try chains automatically"
	toggle.button_pressed=b.paths.automatic
	toggle.toggled.connect(func(v):b.paths.automatic=v)
	list.add_child(toggle)
	var bar
	var actors={}
	for p in g.local_cast():
		actors[p]=p.identity.name+"  ·  "+(p.role if p.mind else "Unassigned")
	if actors:
		label("INSPECT",MINT)
		if not actors.has(inspecting):
			inspecting=g.player
		picker(actors,inspecting,func(p):g.chosen=p;refresh())
		var bar2=row()
		button("Find",locate.bind(inspecting),bar2)
		if inspecting!=g.player:
			button("Follow camera",g.watch.bind(inspecting))
			button("Resume autonomy",g.reset_npcs.bind(inspecting))
			button("Control",g.possess.bind(inspecting),bar2)
			button("Resume" if inspecting.orders!="Explore" else "Stay",toggle_role.bind(inspecting),bar2)
		if inspecting.mind:
			states_of(inspecting)
			var actor=inspecting
			var caption=label("Rule following   %d%%"%roundi(actor.mind.rules))
			var slider=HSlider.new()
			slider.value=actor.mind.rules
			slider.focus_mode=Control.FOCUS_NONE
			slider.value_changed.connect(func(n):
				actor.mind.rules=n
				caption.text="Rule following   %d%%"%int(n))
			list.add_child(slider)
			if actor!=g.player and b.paths.library:
				label("TEST BEHAVIOUR",MINT)
				var options={}
				for id in b.paths.library:
					var entry=b.paths.library[id]
					options[id]=entry.need.capitalize()+" · "+entry.name
				if not options.has(chain_id):chain_id=options.keys()[0]
				picker(options,chain_id,func(key):chain_id=key)
				bar=row()
				button("Run",func():b.paths.run(b,actor,chain_id),bar)
				button("Stop after step",func():actor.mind.erase("flow"),bar)
			label("TEST A NEED",MINT)
			bar=row()
			for key in b.NEEDS:button(key.capitalize(),b.flag.bind(inspecting,key),bar)
		if inspecting.mind.has("employment"):
			var work=inspecting.mind.employment
			label(work.job.name+" · "+(work.area if work.area else "Unassigned"),MINT)
			if inspecting.mind.has("pending_duty"):
				button("Cancel duty change",toggle_duty.bind(inspecting))
			else:button("Go off duty" if inspecting.mind.has("shift") else "Go on duty",toggle_duty.bind(inspecting))
		if employment=="guest" or job_id:button("Apply employment",assign_role.bind(inspecting))
	duty_state=duty_key(inspecting)
	report=label("",CREAM)
	describe()

func toggle_duty(p):
	if not p.mind.erase("pending_duty"):g.shifts.duty(g,p,not p.mind.has("shift"))
	refresh()

func assign_role(p):
	if p.job or p.swim.phase or p.action or p.order or p.swim.wet:
		g.note("Finish the current activity first")
		return
	g.behaviour.assign(p,job_id,team_id)
	refresh()

func toggle_role(p):
	var mode="Stay" if p.orders=="Explore" else "Explore"
	if p.job:p.orders=mode
	else:p.direct(mode)
	refresh()

func locate(p):
	g.set_view(5)
	g.free_at=p.position

func describe():
	var p=inspecting
	var place=g.behaviour.place(p.here) if p else ""
	var where=p.identity.name+" is in "+place+"." if place else ""
	if not p or not p.mind:
		report.text=(where+"\n" if where else "")+"Choose employment above to give this person a wardrobe and daily needs. You can also add a new person with the + buttons."
		return
	var m=p.mind
	var lines=PackedStringArray()
	lines.append(p.identity.name+"  ·  "+m.spec.role)
	if p.identity.get("source",""):lines.append(p.identity.source)
	if m.get("traits"):
		var stats=[]
		for key in m.traits:stats.append(key.capitalize()+" "+str(int(m.traits[key])))
		lines.append("  ·  ".join(stats))
	if where:lines.append(where)
	for id in g.World.Plan.layers(g.world.plan):
		var strength=g.World.Plan.level(g.world.plan,id,p.here)
		if strength:
			var sign_text=("− " if strength<0 else "+ ") if id=="Crowd" else ""
			lines.append(id+"  "+sign_text+g.World.Plan.LEVELS[absi(strength)])
	lines.append("Mood %d / 100   ·   Energy %d%%"%[g.behaviour.mood(m),roundi(100*m.energy)])
	if m.service_until>g.behaviour.elapsed:
		lines.append("Good service +3" if m.service_mood>0 else "Long wait −3")
	lines.append("Groups  "+", ".join(m.spec.groups))
	lines.append("Wardrobe  "+("Swimming" if p.before_swim else m.look.capitalize()))
	for key in m.needs:
		lines.append("• "+key.capitalize()+"   %ds"%int(g.behaviour.elapsed-m.needs[key]))
	var current=p.orders
	if p.order:current=p.order.phase+" · "+p.order.rule.item
	elif p.job:current=p.job.obj.f.name+" · "+str(p.job.key if p.job.key else "approaching")
	elif p.swim.phase:current="Swim · "+p.swim.phase
	elif m.visit:current="Toilet break" if m.visit.need=="toilet" else "Eating"
	elif p.moving():current="Walking"
	elif g.player==p:current="Player control"
	lines.append("\nNOW   "+current)
	if g.pastimes.has(p):lines.append(g.pastimes.describe(p))
	lines.append(m.why)
	if p.stuck>=2.:lines.append("Blocked for %.1fs · "%p.stuck+("Passing crowd" if p.stuck>=11. else "Rerouting" if p.stuck>=8. else "Barging" if p.stuck>=5. else "Squeezing past"))
	if m.zone.likes(p.here):lines.append("In preferred area")
	lines.append("\nUP NEXT")
	if m.meal:lines.append("• Find a seat and eat")
	elif m.needs.has("hunger"):lines.append("• Find food and eat")
	if m.needs.has("thirst"):lines.append("• Find a drink")
	if m.needs.has("toilet"):lines.append("• Toilet break")
	for step in m.plan:lines.append("• "+step.label)
	if m.history:
		lines.append("\nRECENT")
		lines.append_array(PackedStringArray(m.history))
	report.text="\n".join(lines)

func eat_meal():
	var p=g.player
	if p.held.get("asset")!="plated_meal" or p.job or p.action:return
	p.remove_held()
	if p.mind:
		p.mind.meal=""
		g.behaviour.clear(p,"hunger")
	g.note("Finished meal")
	close()

func order_text(t):
	var state=t.phase if not t.server else t.phase+" · "+t.server.identity.name
	if t.phase=="Waiting":state+=" · %ds"%ceili(t.left)
	return t.buyer.identity.name+" · "+t.rule.item+"\n"+state

func service_page():
	title.text="Customer service"
	service_revision=g.orders.revision
	traffic_timer=.8
	button("‹ Sandbox",show_page.bind("tools"))
	if g.delivery.arrivals:
		label("ARRIVALS   ·   "+str(g.delivery.arrivals.size()),MINT)
		for i in range(g.delivery.arrivals.size()-1,-1,-1):
			var row=g.delivery.arrivals[i]
			label("%s   ·   Room %d   ·   ×%d"%[row.time,row.room,row.count])
	label("REQUEST LOG",MINT)
	var log_ids=g.orders.ledger.keys()
	log_ids.reverse()
	for id in log_ids.slice(0,6):
		var item=g.orders.ledger[id]
		label("#%d · %s ×%d · %s\n%s   %s"%[id,item.kind,item.count,item.state,item.requester,item.worker])
	label("OPEN ORDERS   ·   "+str(g.orders.tickets.size()),MINT)
	for t in g.orders.tickets.values():
		countdowns.append([label(order_text(t)),t])
		service_links(t.buyer)
	label("APPROACHING & QUEUED   ·   "+str(g.orders.incoming.size()),MINT)
	for t in g.orders.incoming.values():
		label(t.buyer.identity.name+" · "+t.phase+" · "+t.counter.f.name)
		service_links(t.buyer)
	label("OTHER NEEDS & VISITS",MINT)
	var count=0
	for p in g.local_cast():
		if not p.mind or p.order:continue
		var m=p.mind
		if not m.needs and not m.visit:continue
		var needs=[]
		for key in m.needs:needs.append("%s %ds"%[key.capitalize(),g.behaviour.elapsed-m.needs[key]])
		label(p.identity.name+"  ·  "+", ".join(needs)+"\n"+activity(p))
		service_links(p)
		count+=1
	if not count:label("Nobody else seeking service.")

func service_links(p):
	var bar=row()
	button("Find",locate.bind(p),bar)
	button("Inspect",inspect_traffic.bind(p),bar)

func activity(p):
	if p.asleep:return "Fast asleep"
	if p.chat and p.chat.people.size()>1:return "Talking to "+g.register.and_list(p.chat.others(p).map(func(q):return p.chat.recs[q].first))
	if p.orders=="Delivery" and p.mind.get("why") and not p.mind.has("shift"):return p.mind.why
	if p.order:return p.order.phase+" · "+p.order.rule.item
	if p.job:return p.job.obj.f.name+" · "+str(p.job.key if p.job.key else "Approaching")
	if p.action:return p.action.name
	if p.swim.phase:return "Swimming · "+p.swim.phase
	if p.orders!="Explore":return p.orders
	if p.moving():return "Walking · "+p.mind.get("why","Exploring")
	return p.mind.get("why","Walking" if p.moving() else "Idle")

var traffic_timer=0.

func traffic():
	title.text="Traffic diagnostics"
	traffic_timer=.8
	var f=g.behaviour.facilities
	var blocked=0
	var waiting=0
	var reserved=0
	var longest=0.
	var rows=[]
	for a in g.local_cast():
		var v=a.mind.get("visit",{})
		var reason=""
		if v.has("id"):
			reserved+=1
			reason=a.mind.why
		if a.order.get("phase")=="Queued":
			v=a.order
		if v.get("phase") in ["queue","Queued"]:
			waiting+=1
			var age=g.behaviour.elapsed-v.since
			longest=maxf(longest,age)
			reason="Queued %ds · "%age+(v.counter.f.name if v.has("counter") else v.need)
		if a.stuck>=2:
			blocked+=1
			reason="Blocked %ds · "%a.stuck+a.mind.get("why","Walking")
		if reason:rows.append([a,reason])
	label("%d blocked   ·   %d queued   ·   %d reserved"%[blocked,waiting,reserved],MINT)
	label("Longest current wait %.1fs\n%d failed routes   ·   %d reroutes   ·   %d rescues"%[longest,f.failures,f.reroutes,f.recoveries])
	button("Back to sandbox",show_page.bind("tools"))
	for entry in rows:button(entry[0].identity.name+" · "+entry[1],inspect_traffic.bind(entry[0]))

func inspect_traffic(a):
	if not is_instance_valid(a):return
	g.chosen=a
	locate(a)
	show_page("roles")
