extends Control
## Floor-local guest counts. Needs overlap, primary activities do not.
const TITLES=["Needs","Fun","Pace"]
const HEADINGS=["Outstanding needs","Enjoying themselves","Waiting & walking","Mood & energy"]
const GROUPS=[["Hunger","Thirst","Toilet","Hygiene","Rest"],["Entertainment","Relaxation","Socialising","Exercise"],["Waiting","Walking","Idle"]]
const PALETTE=[["ff914d","49d4ff","ffdc59","ff81a8","b9a5ff"],["bb98ff","47e1ae","ff80ba","9de754"],["ffbf46","64cfff","acb8d1"]]
const INK=Color("11253a")
const MILK=Color("fff5da")
const SOFT=Color("b8d3de")
const SMALL=Vector2(248,196)
const LARGE=Vector2(674,398)
const PLOT=Rect2(54,111,414,203)
const REST=["activity_sunbathe","activity_towels","massage_couch","mud_bath","salon_chair","backwash_basin","hood_dryer","makeup_station","beauty_couch","waxing_couch","garden_bench","court_bench","sitting_shed","sun_lounger","tree_hammock","armchair_club","armchair_reader","garden_chair","outdoor_chair","picnic_table","sofa_modular","sofa_scallop","sofa_slatted","staff_chair","bar_stool","bar_chair","restaurant_chair","bar_table"]
const SPORT=["golf_hole","golf_kiosk","tennis_net","mini_trampoline","weight_bench","treadmill","dumbbell_rack","yoga_mat"]
const CARE=["sink","hand_dryer","shower_single","shower_double","shower_head","hygiene_station","towel_trolley","wardrobe","bar_counter","beach_kitchen","fish_fryer","cutlery_station","washup_sink","washing_machine","four_hob_range"]
var game
var expanded=false
var tab=0
var hidden_lines={}
var history=[]
var latest={}
var floor_id=""
var delay=0.
var cursor=Vector2(-1,-1)
var font
var boxes={}
var moods=preload("res://runtime/mood_chart.gd").new()

func setup(g):
	game=g
	moods.m=self
	position=Vector2(16,72)
	size=SMALL
	font=FontVariation.new()
	font.base_font=get_theme_default_font()
	font.variation_embolden=.6
	mouse_exited.connect(func():
		cursor=Vector2(-1,-1)
		queue_redraw())
	sample()

func activity(p):
	if p.swim.waiting or p.order.get("phase","") in ["Waiting","Queued"]:return "Waiting"
	if p.moving() or p.velocity.length_squared()>.025 and not p.swim.phase:return "Walking"
	if p.swim.phase in ["in","out","back","climb","play"] or p.swim.wet and not p.swim.wading:return "Exercise"
	if p.asleep:return "Relaxation"
	if p.job:
		if p.job.phase=="approach":return "Waiting"
		var id=p.job.doc.asset
		if p.job.key in ["eat","dine","drink","sip"] or id in CARE or game.behaviour.data.get("services",{}).has(id):return "Other"
		if id in ["activity_social","activity_romance","activity_sharing"] or p.job.key in ["chat","talk"]:return "Socialising"
		if id in SPORT:return "Exercise"
		if id in REST:return "Relaxation"
		return "Entertainment"
	if p.order:return "Waiting"
	var visit=p.mind.get("visit",{})
	if visit:return "Waiting" if visit.get("phase","")=="queue" else "Other"
	if p.action:return "Other"
	if p.mind.get("flow") and p.mind.flow.goal=="Wait":return "Waiting"
	return "Idle"

func sample():
	if floor_id!=game.map_id:
		history.clear()
		floor_id=game.map_id
	var s={"total":0,"counts":[0,0,0],"ages":{},"time":game.minutes}
	for group in GROUPS:
		for key in group:s[key]=0
	for p in game.local_cast():
		if p==game.player or (p.mind and p.mind.has("shift")):continue
		s.total+=1
		var needs=p.mind.get("needs",{})
		if p.mind.get("tired",INF)<=game.minutes or p.asleep:
			needs=needs.duplicate()
			needs.rest=game.behaviour.elapsed
		var affected=false
		for key in GROUPS[0]:
			var id=key.to_lower()
			if not needs.has(id):continue
			affected=true
			s[key]+=1
			s.ages[key]=maxf(s.ages.get(key,0.),game.behaviour.elapsed-needs[id])
		if affected:s.counts[0]+=1
		var doing=activity(p)
		if doing!="Other":
			s[doing]+=1
			s.counts[1 if doing in GROUPS[1] else 2]+=1
	# Everyone staying, including those in their rooms or on another floor.
	s.staying=s.total
	for r in game.register.records.values():
		var p=game.register.actor(r)
		if r.kind=="guest" and p!=game.player and (r.where in ["upstairs","asleep","out"] or p and p.floor_id!=game.map_id):s.staying+=1
	s.feel=moods.gather(game)
	if latest and s.time<latest.time:history.clear()
	latest=s
	# A manual clock jump is not simulated history.
	if history and (s.time<history.back().time or s.time-history.back().time>10.):history.clear()
	if not history or s.time-history.back().time>=1.:
		history.append(s)
		if history.size()>1441:history.pop_front()
	queue_redraw()

func _process(dt):
	delay-=dt
	if delay<=0:
		delay=.35
		sample()

func expand(index):
	expanded=index>=0
	if game.ui.staff.game:game.ui.staff.visible=not expanded and not game.ui.staff.rows.is_empty()
	tab=maxi(index,0)
	fit()
	# The speed keys would sit on top of it.
	if game.ui.pace:game.ui.pace.position.x=702 if expanded else 282
	cursor=Vector2(-1,-1)
	queue_redraw()

func fit():
	size=(Vector2(LARGE.x,moods.HEIGHT) if tab==3 else LARGE) if expanded else SMALL

func _gui_input(e):
	if e is InputEventMouseMotion:
		cursor=e.position
		queue_redraw()
	if not e is InputEventMouseButton or not e.pressed:return
	accept_event()
	if e.button_index!=MOUSE_BUTTON_LEFT:return
	var pt=e.position
	if not expanded:
		if pt.y>148 and pt.x>188:game.ui.open_reviews()
		elif e.double_click:
			game.ui.close()
			expand(clampi(int((pt.y-35)/36),0,3))
	elif pt.y<48 and pt.x>616:expand(-1)
	elif pt.y>=52 and pt.y<90:
		tab=clampi(int((pt.x-18)/160),0,3)
		fit()
	elif tab==3:moods.click(pt)
	elif pt.x>=480 and pt.y>=110:
		var i=int((pt.y-110)/44)
		if i<GROUPS[tab].size():
			var key=GROUPS[tab][i]
			hidden_lines[key]=not hidden_lines.get(key,false)
	queue_redraw()

func _get_tooltip(pt):
	if expanded:return ""
	var i=clampi(int((pt.y-35)/36),0,3)
	if i==3:
		if pt.x>188:return "What guests have said about the hotel.\nClick to read the reviews"
		return "Averages for everybody staying, out of 100.\nEnjoyment is how much they like what they are doing now.\nDouble-click to see everybody"
	var lines=PackedStringArray([HEADINGS[i]])
	for k in GROUPS[i]:
		var age="   ·   oldest %ds"%latest.ages[k] if latest.ages.has(k) else ""
		lines.append("%s   %d%s"%[k,latest[k],age])
	if i==0:lines.append("Dot = waiting 60+ simulation seconds")
	lines.append("Double-click for history")
	return "\n".join(lines)

func pill(rect,c,r=10):
	var key=[c,r]
	if not boxes.has(key):
		var box=StyleBoxFlat.new()
		box.bg_color=c
		box.set_corner_radius_all(r)
		boxes[key]=box
	draw_style_box(boxes[key],rect)

func word(x,y,t,px=15,c=MILK):
	draw_string(font,Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func face(center,i):
	var col=Color(["ff965d","65efbb","73ccff"][i])
	draw_circle(center,12,INK,true,-1,true)
	draw_circle(center,10.5,col,true,-1,true)
	for side in [-1,1]:draw_circle(center+Vector2(4*side,-2),1.5,INK,true,-1,true)
	if i==0:draw_circle(center+Vector2(0,4),2.4,INK,true,-1,true)
	elif i==1:draw_arc(center,6,.44,2.7,15,INK,2,true)
	else:draw_line(center+Vector2(-3,4),center+Vector2(3,4),INK,2,true)

func _draw():
	if not latest:return
	pill(Rect2(0,4,size.x,size.y-4),Color("091926d9"),20)
	pill(Rect2(0,0,size.x,size.y-5),Color("19384df8"),19)
	if expanded:
		chart()
		return
	var staying="%d Guest%s"%[latest.staying,"" if latest.staying==1 else "s"]
	word(15,25,staying,16)
	word(22+font.get_string_size(staying,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x,25,"%d here"%latest.total,14,Color("77f3cc"))
	for i in 3:
		var y=52+i*36
		if abs(cursor.y-y)<18:pill(Rect2(6,y-16,236,32),Color("29516b"))
		face(Vector2(24,y),i)
		word(41,y+5,TITLES[i],14)
		pill(Rect2(99,y-10,98,20),INK)
		var amount=latest.counts[i]
		var full=94.*amount/maxi(latest.total,1)
		var sum=0
		for k in GROUPS[i]:sum+=latest[k]
		var x=101.
		for j in GROUPS[i].size():
			var k=GROUPS[i][j]
			if not latest[k]:continue
			var w=full*latest[k]/sum
			var color=Color(PALETTE[i][j])
			pill(Rect2(x,y-8,w,16),color,mini(7,int(w*.5)))
			if w>7:draw_line(Vector2(x+3,y-4),Vector2(x+w-3,y-4),color.lightened(.42),2,true)
			if i==0 and latest.ages[k]>=60 and w>=5:
				draw_circle(Vector2(x+w*.5,y),3,INK)
				draw_circle(Vector2(x+w*.5,y),2,MILK)
			x+=w
		word(204,y+6,amount,16)
	draw_line(Vector2(14,149),Vector2(234,149),Color("365169"),1)
	if cursor.y>148:pill(Rect2(188,152,54,36) if cursor.x>188 else Rect2(6,152,180,36),Color("29516b"))
	var x_at=14
	for id in moods.NAMES:
		draw_circle(Vector2(x_at+4,176),4,moods.COLOURS[id],true,-1,true)
		word(x_at,165,moods.NAMES[id],11,SOFT)
		word(x_at+12,181,roundi(latest.feel[id][0]) if latest.feel else "–",15)
		x_at+=[54,58,0][moods.NAMES.keys().find(id)]
	var stars=game.reviews.rating()
	word(196,165,"Reviews",11,SOFT)
	star(Vector2(202,176),6)
	word(212,181,"%.1f"%stars if stars else "–",15)
	var points=PackedVector2Array([Vector2(194,24),Vector2(204,15),Vector2(215,20),Vector2(230,10)])
	draw_polyline(points,SOFT,2,true)
	for pt in points:draw_circle(pt,2.5,MILK)

func star(at,r,c=Color("ffbf46")):
	var shape=PackedVector2Array()
	for i in 10:shape.append(at+Vector2.UP.rotated(i*TAU/10)*(r if i%2==0 else r*.45))
	draw_colored_polygon(shape,c)

func chart():
	word(20,33,"Guest watch",22)
	word(195,31,"%d guests   ·   %s"%[latest.staying if tab==3 else latest.total,game.clock_text()],15,SOFT)
	pill(Rect2(623,10,35,34),Color("df6363"))
	word(632,35,"×",24)
	for i in 4:
		pill(Rect2(18+i*160,52,154,37),Color("82ebce") if tab==i else INK)
		word(27+i*160,75,HEADINGS[i],13,INK if tab==i else MILK)
	var end=latest.time
	var span=clampf(end-history[0].time,60,1440)
	if tab==3:
		moods.draw(end,span)
		word(20,522,"Hollow dots are upstairs, asleep or out.   ·   Click a dot for their card, or a name above to switch",12,SOFT)
		return
	var peak=4
	for s in history:
		for k in GROUPS[tab]:peak=maxi(peak,s[k])
	peak=ceili(peak/4.)*4
	pill(PLOT,INK)
	for i in 5:
		var y=PLOT.end.y-i*PLOT.size.y/4
		draw_line(Vector2(54,y),Vector2(468,y),Color("365169"))
		word(15,y+5,int(peak*i/4),13,SOFT)
		var minute=posmod(roundi(end-span+i*span/4),1440)
		word(33+i*103.5,336,"%02d:%02d"%[minute/60,minute%60],13,SOFT)
	var focus=latest
	if PLOT.has_point(cursor):
		var t=end-(PLOT.end.x-cursor.x)*span/PLOT.size.x
		for s in history:
			if absf(t-s.time)<absf(t-focus.time):focus=s
		var x=468-(end-focus.time)*414/span
		draw_line(Vector2(x,111),Vector2(x,314),MILK,1)
	var samples=history.duplicate()
	samples.append(latest)
	for j in GROUPS[tab].size():
		var k=GROUPS[tab][j]
		var y=110+j*44
		var on=not hidden_lines.get(k,false)
		var c=Color(PALETTE[tab][j]) if on else Color("668092")
		pill(Rect2(483,y,178,40),INK)
		draw_circle(Vector2(495,y+20),5,c)
		word(506,y+25,k,14,c)
		word(628,y+25,focus[k],14,c)
		if not on:continue
		var points=PackedVector2Array()
		for s in samples:
			if s.time<end-span:continue
			points.append(Vector2(468-(end-s.time)*414/span,314.-203.*s[k]/peak))
		if points.size()>1:draw_polyline(points,c,2.5,true)
		draw_circle(Vector2(468-(end-focus.time)*414/span,314.-203.*focus[k]/peak),4,c,true,-1,true)
	var minute_focus=posmod(floori(focus.time),1440)
	word(487,304,"At %02d:%02d   ·   %d guests"%[minute_focus/60,minute_focus%60,focus.total],14)
	word(487,330,"Click a colour to toggle",13,SOFT)
	word(20,363,["Each guest counts once in Needs and can have several needs.","Leisure activities only. Eating and personal care are separate.","Guests in queues, on the move or between activities."][tab],14)
	word(20,383,"Hover to inspect   ·   "+("Collecting history…" if history.size()<2 else "Guest counts by hotel time   ·   Current floor"),13,SOFT)
