extends Control
## What is written on the sign board: a drawing the board has on its front. Letters are painted one
## by one, none of them quite straight, by somebody holding the brush in their foot.
const SIZE:=Vector2(1218,602)
const CHALK:=Color("f7f1df")
const FADED:=Color("b9c7ba")
const GOLDEN:=Color("f8cf62")
const METAL:={"diamond":Color("bfeaf6"),"gold":Color("f5c242"),"silver":Color("cfd6dc"),"bronze":Color("cf8a4a"),"":Color("8a9a8f")}
var words:={}            # title, small, rows [[text,ticked]], foot, medal, time
var shown:=0.            # 0 to 1, how much of it has been painted
var font:Font

func _init():
	font=ThemeDB.fallback_font
	custom_minimum_size=SIZE
	size=SIZE

# How tall each line of a list of this many is, and how far down one of them has its middle.
static func tall(many:int)->float:return minf(118.,344./maxf(1.,many))
static func line_at(i:int,many:int)->float:return 196.+(344.-tall(many)*many)*.42+tall(many)*(i+.5)

func write(what:Dictionary,at_once:=false):
	words=what
	shown=1. if at_once else 0.
	queue_redraw()

func tick(dt:float):
	if shown>=1.:return
	shown=minf(1.,shown+dt*1.8)
	queue_redraw()

func wide(text:String,big:int)->float:
	var w:=0.
	for c in text:w+=font.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,big).x*.97
	return w

func paint(text:String,x:float,y:float,big:int,ink:Color,middle:=true,wobble:=1.):
	# Smaller, if it will not go on.
	while wide(text,big)>SIZE.x-90. and big>16:big-=2
	if middle:x-=wide(text,big)*.5
	var n:=int(ceilf(text.length()*shown))
	for i in n:
		var c:=text[i]
		var r:=float(hash(text+str(i))%1000)/1000.-.5
		var q:=float(hash(str(i)+text)%1000)/1000.-.5
		var w:=font.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,big).x
		draw_set_transform(Vector2(x+w*.5,y+q*big*.10*wobble),r*.16*wobble,Vector2.ONE*(1.+q*.10*wobble))
		draw_char_outline(font,Vector2(-w*.5,0),c,big,maxi(2,big/16),Color(ink,.9))
		draw_char(font,Vector2(-w*.5,0),c,big,ink)
		x+=w*.97
	draw_set_transform(Vector2.ZERO)

func rule(y:float,ink:Color,long:=.62):
	var w:=SIZE.x*long*shown
	var points:=PackedVector2Array()
	for i in 25:points.append(Vector2(SIZE.x*.5-w*.5+w*i/24.,y+sin(i*1.7)*2.2))
	draw_polyline(points,Color(ink,.75),4.,true)

func star(at:Vector2,r:float,ink:Color,turn:=0.):
	var p:=PackedVector2Array()
	for i in 10:p.append(at+Vector2.UP.rotated(turn+i*TAU/10.)*(r if i%2==0 else r*.46))
	draw_colored_polygon(p,ink)

func coin(at:Vector2,r:float,kind:String):
	var c:Color=METAL[kind]
	for k in [-1,1]:draw_colored_polygon(PackedVector2Array([at+Vector2(k*r*.15,-r*.6),at+Vector2(k*r*.75,-r*1.75),at+Vector2(k*r*1.25,-r*1.55),at+Vector2(k*r*.65,-r*.3)]),Color("c8485f") if k<0 else Color("a93650"))
	draw_circle(at,r*1.06,c.darkened(.35),true,-1.,true)
	draw_circle(at,r,c,true,-1.,true)
	draw_arc(at,r*.80,0,TAU,48,c.darkened(.22),r*.06,true)
	if kind=="diamond":
		var g:=PackedVector2Array([Vector2(-.46,-.12),Vector2(-.26,-.36),Vector2(.26,-.36),Vector2(.46,-.12),Vector2(0,.46)])
		for i in g.size():g[i]=at+g[i]*r
		draw_colored_polygon(g,Color("ffffff"))
		for q in [[1,.0],[2,.0],[0,.0],[3,.0]]:draw_line(g[q[0]],at+Vector2(0,r*.46) if q[0] in [0,3] else at+Vector2(-.12 if q[0]==1 else .12,-.12)*r,c.darkened(.4),2.5,true)
		draw_line(g[0],g[3],c.darkened(.4),2.5,true)
	else:star(at,r*.55,c.lightened(.5))
	draw_arc(at,r*.90,-2.6,-1.4,16,Color(1,1,1,.6),r*.07,true)

func _draw():
	var x:=SIZE.x*.5
	if words.is_empty():return
	if words.has("medal"):
		paint(words.title,x,104.,72,GOLDEN)
		coin(Vector2(210,356),104.*minf(1.,shown*1.4),words.medal)
		paint(words.medal.to_upper() if words.medal else "TURNED UP",x+130.,268.,78,METAL[words.medal])
		paint(words.time,x+130.,392.,104,CHALK,true,.5)
		paint(words.small,x+130.,470.,42,GOLDEN if words.get("record",false) else FADED,true,.4)
		paint(words.foot,x,566.,40,FADED,true,.4)
		return
	var rows:Array=words.get("rows",[])
	paint(words.get("title",""),x,96. if rows else 270. if words.get("small","") else 330.,82 if rows else 104,GOLDEN)
	if words.has("small"):paint(words.small,x,160. if rows else 392.,42 if rows else 62,FADED,true,.4)
	if rows:
		rule(190.,FADED)
		var high:=tall(rows.size())
		for i in rows.size():
			var y:=line_at(i,rows.size())+high*.20
			var at:=Vector2(268.,line_at(i,rows.size()))
			draw_rect(Rect2(at-Vector2.ONE*17.,Vector2.ONE*34.),Color(CHALK,shown),false,4.,true)
			paint(rows[i],316.,y,int(high*.58),CHALK,false,.8)
	if words.get("foot",""):paint(words.foot,x,576.,38,FADED,true,.4)
