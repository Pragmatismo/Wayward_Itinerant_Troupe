extends Control
## Completed work, grouped by team and job on the active map.
const LANES=["Reactive","Routine","Idle"]
const LABELS=["Requests","Routine","Idle"]
const COLORS=[Color("ff9670"),Color("57e6bb"),Color("b5a0ff")]
const MILK=Color("fff5da")
const SOFT=Color("b8d3de")
const INK=Color("11253a")
const PLOT=Rect2(44,101,600,151)
var game
var rows={}
var selected=[]
var hours=[]
var today={}
var offset=0
var scroll=0
var delay=0.
var cursor=Vector2(-1,-1)
var styles={}

func setup(g):
	game=g
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func():
		cursor=Vector2(-1,-1)
		queue_redraw())
	sample()

func _process(dt):
	delay-=dt
	if delay<=0:
		delay=.4
		sample()

func add_count(counts,event):
	var lane=counts[event.lane]
	lane[event.title]=lane.get(event.title,0)+1

func empty_counts():
	return {"Reactive":{},"Routine":{},"Idle":{}}

func sample():
	game.shifts.sync_time(game.minutes)
	rows.clear()
	for p in game.local_cast():
		if not p.mind or not p.mind.has("shift"):continue
		var key=game.shifts.team_key(p)
		if not rows.has(key):
			var area=p.mind.get("shift",{}).get("area","")
			rows[key]={"name":area if area else p.role,"role":p.role,"n":0,"counts":empty_counts()}
		rows[key].n+=1
	if selected and not rows.has(selected):
		open([])
		return
	visible=not game.ui.monitor.expanded and not rows.is_empty()
	if not visible:return
	offset=clampi(offset,0,maxi(0,rows.size()-5))
	if selected:
		today=empty_counts()
		hours.clear()
		for i in 24:hours.append(empty_counts())
	var start=floori(game.minutes/1440.)*1440
	for event in game.shifts.events:
		if not rows.has(event.team):continue
		if event.time>game.minutes-300.:add_count(rows[event.team].counts,event)
		if selected==event.team and event.time>=start:
			add_count(today,event)
			add_count(hours[int((event.time-start)/60)],event)
	position=Vector2(16,72 if selected else 232)
	size=Vector2(674,416) if selected else Vector2(248,89+49*mini(5,rows.size()))
	queue_redraw()

func open(key):
	selected=key
	cursor=Vector2(-1,-1)
	scroll=0
	game.ui.monitor.visible=not selected
	if selected:game.ui.close()
	sample()

func row_at(pt):
	var i=floori((pt.y-55)/49.)
	return rows.keys()[offset+i] if i>=0 and i<5 and offset+i<rows.size() else []

func _gui_input(e):
	if e is InputEventMouseMotion:
		cursor=e.position
		queue_redraw()
	if not e is InputEventMouseButton or not e.pressed:return
	accept_event()
	if e.button_index==MOUSE_BUTTON_LEFT:
		if selected:
			if e.position.y<52 and e.position.x>610:open([])
		else:
			var key=row_at(e.position)
			if key:open(key)
	if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		var delta=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
		if selected:scroll=clampi(scroll+delta,0,maxi(0,entries(today).size()-8))
		else:offset=clampi(offset+delta,0,maxi(0,rows.size()-5))
		queue_redraw()

func entries(counts):
	var result=[]
	for i in 3:
		for title in counts[LANES[i]]:
			result.append([i,title,counts[LANES[i]][title]])
	return result

func total(counts):
	var n=0
	for lane in counts.values():
		for value in lane.values():n+=value
	return n

func _get_tooltip(pt):
	var lines=[]
	var counts
	if selected:
		if not PLOT.has_point(pt):return ""
		var h=int((pt.x-PLOT.position.x)/25)
		lines.append("%02d:00 – %02d:00"%[h,h+1])
		counts=hours[h]
	else:
		var key=row_at(pt)
		if not key:return ""
		var row=rows[key]
		lines.append("%s · %s × %d"%[row.name,row.role,row.n])
		lines.append("Last 5 game hours")
		counts=row.counts
	for entry in entries(counts):
		lines.append("%s   ·   %s × %d"%[LABELS[entry[0]],entry[1],entry[2]])
	if not total(counts):lines.append("No completed activities")
	if not selected:lines.append("Click for today’s breakdown")
	return "\n".join(lines)

func pill(rect,c,r=8):
	var key=[c,r]
	if not styles.has(key):
		var style=StyleBoxFlat.new()
		style.bg_color=c
		style.set_corner_radius_all(r)
		styles[key]=style
	draw_style_box(styles[key],rect)

func word(x,y,t,px=14,c=MILK,width=-1):
	draw_string(get_theme_default_font(),Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_LEFT,width,px,c)

func stack(rect,counts,scale,vertical=false):
	var n=0
	for i in 3:
		var end=n
		for v in counts[LANES[i]].values():end+=v
		if end==n:continue
		var a=round(n*scale)
		var b=round(end*scale)
		if vertical:draw_rect(Rect2(rect.position.x,rect.end.y-b,rect.size.x,b-a),COLORS[i])
		else:draw_rect(Rect2(rect.position.x+a,rect.position.y,b-a,rect.size.y),COLORS[i])
		n=end

func _draw():
	if not rows:return
	pill(Rect2(0,4,size.x,size.y-4),Color("091926d9"),19)
	pill(Rect2(0,0,size.x,size.y-5),Color("19384df8"),19)
	if selected:
		chart()
		return
	var full=game.mess.bins.filter(func(o):return is_instance_valid(o.node) and o.fill_stage>=90).size()
	word(15,size.y-16,"Loose mess  %d     Full bins  %d"%[game.mess.items.size(),full],13,SOFT)
	word(15,24,"STAFF",16)
	word(82,24,"Last 5h",13,SOFT)
	if rows.size()>5:word(158,24,"%d–%d / %d"%[offset+1,offset+5,rows.size()],12)
	for i in 3:
		var x=[16,106,185][i]
		draw_circle(Vector2(x,43),4,COLORS[i])
		word(x+9,47,LABELS[i],12)
	for i in mini(5,rows.size()):
		var key=rows.keys()[offset+i]
		var row=rows[key]
		var y=55+49*i
		if row_at(cursor)==key:pill(Rect2(6,y,236,48),Color("29516b"))
		if row.role.to_lower() in row.name.to_lower():word(15,y+17,row.name,14,MILK,181)
		else:
			word(15,y+17,row.name,13,MILK,102)
			word(119,y+17,row.role,12,SOFT,79)
		var n=total(row.counts)
		word(201,y+17,n,14,SOFT)
		pill(Rect2(13,y+23,222,20),INK)
		stack(Rect2(17,y+26,214,14),row.counts,214./maxi(n,1))

func chart():
	var row=rows[selected]
	word(20,31,row.name,21,MILK,410)
	word(450,30,"Day %d   ·   %d done"%[floori(game.minutes/1440.)+1,total(today)],15,SOFT)
	word(628,33,"×",25)
	word(20,54,"%s × %d   ·   Completed activities per hour"%[row.role,row.n],14,SOFT)
	for i in 3:
		var x=26+210*i
		draw_circle(Vector2(x,78),6,COLORS[i])
		var n=0
		for v in today[LANES[i]].values():n+=v
		word(x+13,83,LABELS[i]+"   "+str(n),15,COLORS[i])
	var peak=2
	for counts in hours:peak=maxi(peak,total(counts))
	peak+=peak%2
	pill(PLOT,INK)
	for i in 3:
		var y=PLOT.end.y-i*PLOT.size.y/2
		draw_line(Vector2(44,y),Vector2(644,y),Color("395367"))
		word(9,y+5,int(i*peak/2),12,SOFT)
	for h in 24:
		var x=44+h*25
		if h%3==0:word(x,271,"%02d:00"%h,12,SOFT)
		var col=Rect2(x,101,25,151)
		if col.has_point(cursor):draw_rect(col,Color("34516b"))
		stack(col.grow_individual(-3,0,-3,0),hours[h],151./peak,true)
	var now=44+fposmod(game.minutes,1440.)/2.4
	draw_line(Vector2(now,97),Vector2(now,254),MILK,1.5)
	var items=entries(today)
	word(20,298,"Today’s tasks"+("    ·    Scroll for more" if items.size()>8 else ""),15)
	if not items:word(20,334,"Waiting for the first completed activity",14,SOFT)
	scroll=mini(scroll,maxi(0,items.size()-8))
	for i in mini(8,items.size()-scroll):
		var entry=items[i+scroll]
		var x=24+321*(i%2)
		var y=322+22*floori(i/2.)
		draw_circle(Vector2(x,y-5),4,COLORS[entry[0]])
		word(x+12,y,entry[1],14,MILK,252)
		word(x+269,y,entry[2],14,COLORS[entry[0]])
