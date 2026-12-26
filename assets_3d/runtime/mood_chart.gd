extends RefCounted
## The fourth page of guest watch. The averages through the day on top, then a dot for
## every guest underneath, so anybody having a much better or worse time stands out.
const NAMES={"mood":"Mood","energy":"Energy","enjoy":"Enjoyment"}
const COLOURS={"mood":Color("1fae7c"),"energy":Color("d98a1a"),"enjoy":Color("a07bf0")}
const HEIGHT=536.
const OVER=Rect2(54,111,414,152)
const CROWD=Rect2(20,318,634,166)
const DOT=6.5
const ODD=3       # how many to name at either end
var m             # the guest watch panel
var showing:="mood"
var everyone:=[]
var dots:=[]
var middle:=0.

# Everybody staying, wherever they are. People upstairs keep the mood they went up in.
func gather(g)->Dictionary:
	everyone.clear()
	for r in g.register.records.values():
		if r.kind!="guest" or r.where not in ["here","upstairs","asleep","out"]:continue
		var p=g.register.actor(r)
		if p==g.player:continue
		var mind:Dictionary=p.mind if p else r.get("saved",{}).get("mind",{})
		if not mind.has("mood"):continue
		everyone.append({"r":r,"mood":float(g.behaviour.mood(mind)) if p else clampf(mind.mood,0.,100.),"energy":mind.energy*100.,"enjoy":mind.get("enjoying",.5)*100.,"here":p!=null and p.floor_id==g.map_id and not p.asleep})
	var feel:={}
	for id in NAMES:
		if everyone.is_empty():break
		var all:=everyone.map(func(e):return e[id])
		var sum:=0.
		for v in all:sum+=v
		feel[id]=[sum/all.size(),all.min(),all.max()]
	settle()
	return feel

# Dots that would overlap budge up or down, like people on a bench.
func settle():
	dots.clear()
	var sum:=0.
	var square:=0.
	for e in everyone:
		sum+=e[showing]
		square+=e[showing]*e[showing]
	var n:=maxi(1,everyone.size())
	middle=sum/n
	var spread:=sqrt(maxf(0.,square/n-middle*middle))
	var line:=everyone.duplicate()
	line.sort_custom(func(a,b):return a[showing]<b[showing] or a[showing]==b[showing] and a.r.id<b.r.id)
	for e in line:
		var x:=x_of(e[showing])
		var at:=Vector2(x,CROWD.position.y+92)
		for i in 9:
			var off:=(i+1)/2*(DOT*2.+1.)*(1 if i%2 else -1)
			at.y=CROWD.position.y+92+off
			if not dots.any(func(d):return d.at.distance_squared_to(at)<pow(DOT*2.+.5,2)):break
		dots.append({"e":e,"at":at,"odd":false})
	if line.size()<5:return
	var far:=maxf(11.,spread*1.55)
	for d in dots.slice(0,ODD):d.odd=middle-d.e[showing]>far
	for d in dots.slice(-ODD):d.odd=d.odd or d.e[showing]-middle>far

static func x_of(value:float)->float:return CROWD.position.x+16.+value*.01*(CROWD.size.x-32.)

func under(at:Vector2)->Dictionary:
	for d in dots:
		if d.at.distance_to(at)<DOT+3.:return d
	return {}

func click(at:Vector2)->bool:
	if at.x>=480 and at.y>=110 and at.y<242:
		showing=NAMES.keys()[clampi(int((at.y-110)/44),0,2)]
		settle()
		return true
	var d:=under(at)
	if d:m.game.ui.desk.show_card(d.e.r)
	return not d.is_empty()

func draw(end:float,span:float):
	var focus:Dictionary=m.latest
	m.pill(OVER,m.INK)
	for i in 5:
		var y:=OVER.end.y-i*OVER.size.y/4
		m.draw_line(Vector2(54,y),Vector2(468,y),Color("2a475f"))
		m.word(18,y+5,i*25,13,m.SOFT)
		var minute:=posmod(roundi(end-span+i*span/4),1440)
		m.word(33+i*103.5,OVER.end.y+20,"%02d:%02d"%[minute/60,minute%60],13,m.SOFT)
	var samples:Array=m.history.filter(func(s):return s.time>=end-span and s.get("feel",{}))
	if m.latest.get("feel",{}):samples.append(m.latest)
	if OVER.has_point(m.cursor) and samples:
		var t:float=end-(OVER.end.x-m.cursor.x)*span/OVER.size.x
		focus=samples[0]
		for s in samples:
			if absf(t-s.time)<absf(t-focus.time):focus=s
	var place:=func(time:float,value:float)->Vector2:return Vector2(OVER.end.x-(end-time)*OVER.size.x/span,OVER.end.y-value*.01*OVER.size.y)
	# From the lowest guest to the highest.
	for i in samples.size()-1:
		var a:Dictionary=samples[i]
		var b:Dictionary=samples[i+1]
		if b.time-a.time<.001:continue
		var shape:=PackedVector2Array([place.call(a.time,a.feel[showing][2]),place.call(b.time,b.feel[showing][2]),place.call(b.time,b.feel[showing][1]),place.call(a.time,a.feel[showing][1])])
		if shape[0].distance_to(shape[3])>.5 and shape[1].distance_to(shape[2])>.5 and shape[1].x-shape[0].x>.05:m.draw_colored_polygon(shape,Color(COLOURS[showing],.17))
	var i:=0
	for id in NAMES:
		var y:=110+i*44
		i+=1
		m.pill(Rect2(483,y,171,40),Color("29516b") if id==showing else m.INK)
		if id==showing:m.pill(Rect2(483,y+6,4,28),COLOURS[id],2)
		m.draw_circle(Vector2(499,y+20),5,COLOURS[id],true,-1,true)
		m.word(511,y+25,NAMES[id],14)
		if focus.get("feel",{}):m.word(615,y+27,roundi(focus.feel[id][0]),19)
		var points:=PackedVector2Array()
		for s in samples:points.append(place.call(s.time,s.feel[id][0]))
		if points.size()>1:m.draw_polyline(points,COLOURS[id],2.5 if id==showing else 1.8,true)
		if focus.get("feel",{}):
			m.draw_circle(place.call(focus.time,focus.feel[id][0]),6,m.INK,true,-1,true)
			m.draw_circle(place.call(focus.time,focus.feel[id][0]),4,COLOURS[id],true,-1,true)
	var minute_focus:=posmod(floori(focus.time),1440)
	m.word(487,262,"Average at %02d:%02d"%[minute_focus/60,minute_focus%60],13,m.SOFT)
	m.word(487,281,"Shading: lowest to highest",12,m.SOFT)
	crowd()

func crowd():
	m.word(20,309,"Everybody's %s now"%NAMES[showing].to_lower(),15)
	m.pill(CROWD,m.INK)
	for i in 5:
		var x:=x_of(i*25.)
		m.draw_line(Vector2(x,CROWD.position.y+8),Vector2(x,CROWD.end.y-8),Color("2a475f"))
		m.word(x-m.font.get_string_size(str(i*25),HORIZONTAL_ALIGNMENT_LEFT,-1,13).x*.5,CROWD.end.y+16,i*25,13,m.SOFT)
	if dots.is_empty():return m.word(40,CROWD.position.y+88,"Nobody staying yet",15,m.SOFT)
	var x:=x_of(middle)
	for y in range(int(CROWD.position.y)+8,int(CROWD.end.y)-8,9):m.draw_line(Vector2(x,y),Vector2(x,y+5),m.MILK,1.5,true)
	m.word(x+6,CROWD.end.y-8,"average %d"%roundi(middle),12)
	var colour:Color=COLOURS[showing]
	for d in dots:
		m.draw_circle(d.at,DOT+1.5,m.MILK if d.odd else m.INK,true,-1,true)
		if d.e.here:m.draw_circle(d.at,DOT,colour,true,-1,true)
		else:
			m.draw_circle(d.at,DOT,m.INK,true,-1,true)
			m.draw_arc(d.at,DOT-1.,0,TAU,20,colour,2.,true)
	# Whoever stands out gets their name put up.
	var row:Array[int]=[0,0]
	for d in dots:
		if not d.odd:continue
		var high:=int(d.e[showing]>middle)
		var words:="%s %d"%[d.e.r.first,roundi(d.e[showing])]
		var wide:float=m.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
		var y:float=CROWD.position.y+17+row[high]*16
		row[high]+=1
		var left:=clampf(d.at.x-wide*.5,CROWD.position.x+8,CROWD.end.x-wide-8)
		m.draw_line(Vector2(d.at.x,y+4),Vector2(d.at.x,d.at.y-DOT-2),Color(m.SOFT,.55),1.,true)
		m.word(left,y,words,13)
	var seen:=under(m.cursor)
	if seen:tip(seen)

func tip(d:Dictionary):
	var r:Dictionary=d.e.r
	var g=m.game
	var p=g.register.actor(r)
	var doing:String=g.ui.activity(p).replace("_"," ") if p else {"upstairs":"Upstairs in the room","asleep":"Asleep upstairs","out":"Out for the day"}.get(r.where,"")
	var lines:=[r.name,"%s %d   ·   %s"%[NAMES[showing],roundi(d.e[showing]),"would give %d out of 5"%roundi(g.reviews.opinion(r))],doing]
	var wide:=0.
	for i in 3:wide=maxf(wide,m.font.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,14 if i==0 else 12).x)
	var at:=Vector2(clampf(d.at.x-wide*.5-10,CROWD.position.x,CROWD.end.x-wide-20),d.at.y+14 if d.at.y<CROWD.position.y+90 else d.at.y-74)
	m.pill(Rect2(at-Vector2.ONE*2,Vector2(wide+24,64)),m.SOFT,9)
	m.pill(Rect2(at,Vector2(wide+20,60)),Color("0d1d2e"),8)
	m.word(at.x+10,at.y+19,lines[0],14)
	m.word(at.x+10,at.y+36,lines[1],12,m.SOFT)
	m.word(at.x+10,at.y+52,lines[2],12,m.SOFT)
