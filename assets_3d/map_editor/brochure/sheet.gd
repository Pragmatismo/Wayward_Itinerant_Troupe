extends Control
## The printed page. Give it a survey report and a picture and it draws itself.
## It has no buttons, so it can also be a texture on a leaflet or a wall.
const Lib=preload("res://brochure/activity_library.gd")
const Art=preload("res://brochure/art.gd")
const PAGE=Vector2(1680,1188)
const INK=Color("23305c")
const CREAM=Color("fff6df")
const YELLOW=Color("ffd23a")
const FACILITIES={"toilets":"loo","showers":"shower","food":"pastry","vending":"can","seats":"plate","beds":"bed"}
var report:={}
var picture:Texture2D
var title:="Somewhere"
var slogan:=""
var hot:=[]

func _init():
	custom_minimum_size=PAGE
	size=PAGE
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func show_report(data:Dictionary,name:String,words:="",photo:Texture2D=null):
	report=data
	title=name
	slogan=words if words else suggest(data,name.hash())
	picture=photo
	queue_redraw()

# --- Words ------------------------------------------------------------------

static func pick(list:Array,number:int)->String:
	return list[posmod(number,list.size())] if list else ""

# The same destination always gets the same words until somebody asks for more.
static func suggest(data:Dictionary,number:int)->String:
	var needs:Array=Lib.ORDER.duplicate()
	needs.sort_custom(func(a,b):return data.needs[a].score>data.needs[b].score)
	var strong:=needs.filter(func(n):return data.needs[n].stars>=3).size()
	var kind:String="everything" if strong>=4 else ("nothing" if data.needs[needs[0]].stars<=1 else needs[0])
	return pick(Lib.tree.slogans[kind],number)

static func boast(need:String,row:Dictionary,number:int)->String:
	var level:String=["none","low","low","good","good","great"][row.stars]
	return pick(Lib.tree.needs[need][level],number)

# --- Drawing ----------------------------------------------------------------

func rounded(r:Rect2,fill:Color,radius:=24,edge:=0,edge_colour:=Color.WHITE,shadow:=0):
	var box:=StyleBoxFlat.new()
	box.bg_color=fill
	box.set_corner_radius_all(radius)
	box.set_border_width_all(edge)
	box.border_color=edge_colour
	box.shadow_size=shadow
	box.shadow_offset=Vector2(0,shadow*.6)
	box.shadow_color=Color(INK,.3)
	box.anti_aliasing_size=1.5
	draw_style_box(box,r)

func width_of(kind:String,text:String,points:int)->float:
	return Art.font(kind).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x

func fit(kind:String,text:String,points:int,room:float)->int:
	while points>10 and width_of(kind,text,points)>room:points-=1
	return points

func words(kind:String,text:String,at:Vector2,points:int,colour:Color,edge:=0,edge_colour:=INK):
	var f:=Art.font(kind)
	if edge:draw_string_outline(f,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,edge,edge_colour)
	draw_string(f,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,colour)

func centred(kind:String,text:String,x:float,y:float,points:int,colour:Color,edge:=0,edge_colour:=INK):
	words(kind,text,Vector2(x-width_of(kind,text,points)*.5,y),points,colour,edge,edge_colour)

# Balanced lines, so nothing is left with one lonely word.
func lines(kind:String,text:String,points:int,room:float)->Array:
	var result:=[]
	var total:=width_of(kind,text,points)
	var target:=total/ceilf(total/room)
	var line:=""
	for word in text.split(" "):
		var longer:String=word if line.is_empty() else line+" "+word
		if line and (width_of(kind,longer,points)>room or width_of(kind,line,points)>=target*.94):
			result.append(line)
			line=word
		else:line=longer
	result.append(line)
	return result

func paste(id:String,centre:Vector2,wide:float,turn:=0.,tint:=Color.WHITE):
	draw_set_transform(centre,deg_to_rad(turn))
	draw_texture_rect(Art.sticker(id),Rect2(-wide*.5,-wide*.5,wide,wide),false,tint)
	draw_set_transform(Vector2.ZERO)

func _draw():
	hot.clear()
	if report.is_empty():return
	backdrop()
	var tall:=322.
	for i in 6:
		var column:=i%2
		need_box(Lib.ORDER[i],Rect2(34 if column==0 else 1196,34+(i/2)*(tall+17),450,tall),i)
	centre_piece()
	footer()

func backdrop():
	draw_rect(Rect2(Vector2.ZERO,PAGE),Color("1fb6c1"))
	# Sunbeams from behind the picture.
	var middle:=Vector2(840,520)
	for i in 24:
		var a:=i*TAU/24
		draw_colored_polygon(PackedVector2Array([middle,middle+Vector2.from_angle(a)*1500,middle+Vector2.from_angle(a+TAU/48)*1500]),Color("35c4cb"))
	# A sandy shore along the bottom and a scatter of nineties confetti.
	var shore:=PackedVector2Array([Vector2(0,1188)])
	var foam:=PackedVector2Array()
	for x in range(0,1701,20):
		var y:=1046.+sin(x*.0125)*12.
		shore.append(Vector2(x,y))
		foam.append(Vector2(x,y))
	shore.append(Vector2(1700,1188))
	draw_colored_polygon(shore,Color("ffd98c"))
	draw_polyline(foam,Color.WHITE,9.,true)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1994
	for i in 34:
		var at:=Vector2(rng.randf_range(496,1184),rng.randf_range(16,1030))
		var colour:=Color(["ff6fb5","ffd23a","ffffff","ff8a1f","7d49c9"][i%5])
		var turn:=rng.randf_range(0,TAU)
		draw_set_transform(at,turn)
		match i%3:
			0:
				var curl:=PackedVector2Array()
				for k in 25:curl.append(Vector2(k*1.7-20,sin(k*.8)*6))
				draw_polyline(curl,colour,4.5,true)
			1:draw_polyline(PackedVector2Array([Vector2(0,-11),Vector2(11,9),Vector2(-11,9),Vector2(0,-11),Vector2(11,9)]),colour,4.,true)
			2:draw_circle(Vector2.ZERO,6.,colour,true,-1.,true)
	draw_set_transform(Vector2.ZERO)

func need_box(need:String,r:Rect2,index:int):
	var spec:Dictionary=Lib.tree.needs[need]
	var row:Dictionary=report.needs[need]
	var colour:=Color(spec.colour)
	rounded(r,colour,26,6,Color.WHITE,10)
	var heading:=Rect2(r.position+Vector2(6,6),Vector2(r.size.x-12,66))
	var strip:=StyleBoxFlat.new()
	strip.bg_color=colour.darkened(.2)
	strip.corner_radius_top_left=20
	strip.corner_radius_top_right=20
	draw_style_box(strip,heading)
	paste(spec.icon,r.position+Vector2(46,36),92,-8 if index%2 else 7)
	words("title",spec.title,r.position+Vector2(94,50),fit("title",spec.title,36,196),Color.WHITE)
	for i in 5:
		var at:=Vector2(r.end.x-130+i*26,r.position.y+39)
		if i<row.stars:paste("sun",at,31)
		else:draw_circle(at,6.5,Color(1,1,1,.35),true,-1.,true)
	hot.append([heading,"%s   %.1f out of 10"%[spec.title,row.score]])
	var text:=boast(need,row,title.hash()+index*7)
	if row.offers.is_empty():
		paste("palm",Vector2(r.get_center().x,r.position.y+140),118,4)
		var y:=r.position.y+236.
		for line in lines("script",text,25,r.size.x-52):
			centred("script",line,r.get_center().x,y,25,Color.WHITE)
			y+=37
		return
	# Two best branches shout. The stickers underneath show what is behind them.
	var shouts:=[]
	for offer in row.offers:
		var branch:String=spec.branches[Lib.activities[offer.id].branch].title
		if branch not in shouts:shouts.append(branch)
	var shout:="  ".join(shouts.slice(0,3))
	centred("title",shout,r.get_center().x,r.position.y+110,fit("title",shout,29,r.size.x-44),YELLOW,8,colour.darkened(.45))
	var shown:Array=row.offers.slice(0,5)
	var gap:=minf(104.,(r.size.x-30)/shown.size())
	var icon:=minf(92.,gap+4)
	for i in shown.size():
		var a:Dictionary=Lib.activities[shown[i].id]
		var x:=r.get_center().x+(i-(shown.size()-1)*.5)*gap
		paste(a.icon,Vector2(x,r.position.y+170),icon,[-5,4,-3,6,-4][i])
		# Long names take two lines and stay the same size as their neighbours.
		var rows:=lines("body",a.name,15,gap-6) if width_of("body",a.name,15)>gap-6 and " " in a.name else [a.name]
		var y:=r.position.y+(230. if rows.size()>1 else 235.)
		for line in rows:
			centred("body",line,x,y,15,Color.WHITE)
			y+=16
		hot.append([Rect2(x-gap*.5,r.position.y+120,gap,130),"%s   ·   best at %s   ·   %.1f out of 10   ·   %s"%[a.name,shown[i].place,shown[i].score,Lib.times_text(shown[i].id)]])
	var points:=fit("script",text,23,r.size.x-44)
	centred("script",text,r.get_center().x,r.end.y-25,points,Color.WHITE)

func centre_piece():
	var x:=840.
	var name:=title.to_upper()
	var points:=fit("title",name,104,650)
	centred("title",name,x+4,118,points,INK,26,INK)
	centred("title",name,x,112,points,YELLOW,22,Color.WHITE)
	centred("title",name,x,112,points,Color("ef3b4b"),0)
	# Ribbon
	var size_of:=fit("script",slogan,38,560)
	var half:=width_of("script",slogan,size_of)*.5+46
	for side in [-1,1]:
		draw_colored_polygon(PackedVector2Array([Vector2(x+side*(half-22),156),Vector2(x+side*(half+44),156),Vector2(x+side*(half+22),187),Vector2(x+side*(half+44),218),Vector2(x+side*(half-22),218)]),Color("b8398a"))
	rounded(Rect2(x-half,144,half*2,64),Color("e6489b"),12,0,Color.WHITE,5)
	centred("script",slogan,x,188,size_of,Color.WHITE)
	# Photograph
	var frame:=Rect2(508,234,664,560)
	rounded(frame,Color.WHITE,14,0,Color.WHITE,14)
	var inside:=frame.grow(-15)
	if picture:
		var from:=picture.get_size()
		var ratio:=inside.size.x/inside.size.y
		var part:=Vector2(minf(from.x,from.y*ratio),minf(from.y,from.x/ratio))
		draw_texture_rect_region(picture,inside,Rect2((from-part)*.5,part))
	else:
		draw_rect(inside,Color("86d6ff"))
		paste("palm",inside.get_center(),240)
	# Starburst with the best reason to come.
	var needs:Array=Lib.ORDER.duplicate()
	needs.sort_custom(func(a,b):return report.needs[a].score>report.needs[b].score)
	var kinds:=0
	for need in needs:kinds+=report.needs[need].offers.size()
	var burst:=Vector2(1108,286)
	var spikes:=PackedVector2Array()
	for i in 36:spikes.append(burst+Vector2.from_angle(i*TAU/36+.1)*(88. if i%2 else 74.))
	var drop:=PackedVector2Array()
	for p in spikes:drop.append(p+Vector2(3,6))
	draw_colored_polygon(drop,Color(INK,.3))
	draw_colored_polygon(spikes,Color("ef3b4b"))
	draw_set_transform(burst,deg_to_rad(10))
	centred("title",str(kinds),0,8,54,YELLOW)
	for i in 2:centred("title",["thing to do!","things to do!"][int(kinds!=1)] if i==0 else "",0,34,17,Color.WHITE)
	draw_set_transform(Vector2.ZERO)
	# Three highlights in the brochure's own words.
	var picks:=[]
	for need in needs:
		for offer in report.needs[need].offers.slice(0,1):
			if picks.size()<3 and Lib.activities[offer.id].get("sell",""):picks.append(offer)
	var y:=850.
	var card:=Rect2(508,812,664,210)
	rounded(card,CREAM,22,5,Color.WHITE,8)
	if picks.is_empty():
		for line in lines("script","So peaceful, we couldn't find a thing to write about.",32,560):
			centred("script",line,x,y+46,32,INK)
			y+=48
	for i in picks.size():
		var a:Dictionary=Lib.activities[picks[i].id]
		var mid:=card.position.y+card.size.y*(i+.5)/picks.size()
		paste(a.icon,Vector2(562,mid),66,[-6,5,-4][i])
		words("title",a.name,Vector2(610,mid-3),24,Color(Lib.tree.needs[a.need].colour).darkened(.12))
		words("body",a.sell,Vector2(610,mid+22),fit("body",a.sell,20,540),INK)

# "Open 7am to 11pm", then whatever differs, then the places that never shut.
func opening()->String:
	var times:={}
	var never:=[]
	for need in Lib.ORDER:
		for offer in report.needs[need].offers:
			var place:String=Lib.place_name(offer.id)
			var words:=Lib.times_text(offer.id)
			if words=="Always open":
				if place not in never:never.append(place)
				continue
			if not times.has(words):times[words]=[]
			if place not in times[words]:times[words].append(place)
	var usual:=""
	for words in times:
		if usual.is_empty() or times[words].size()>times[usual].size():usual=words
	var bits:=[usual] if usual else []
	for words in times:
		if words!=usual:bits.append("%s %s"%[times[words][0],words.trim_prefix("Open ")])
	bits=bits.slice(0,3)
	if never:bits.append("%s never close%s"%[" and ".join(never.slice(0,2)),"s" if never.size()==1 else ""])
	return "   ·   ".join(bits)

func footer():
	var open:=opening()
	if open:
		var strip:=Rect2(508,1032,664,38)
		rounded(strip,YELLOW,19,4,Color.WHITE,4)
		paste("clock",Vector2(strip.position.x+14,strip.get_center().y),58,-8)
		centred("body",open,strip.get_center().x+14,strip.get_center().y+7,fit("body",open,20,590),INK)
	var r:=Rect2(34,1080,1612,78)
	rounded(r,INK,38,5,Color.WHITE,8)
	var bits:=[]
	for id in FACILITIES:
		var n:int=report.basics.get(id,0)
		if n:bits.append([FACILITIES[id],"%d %s"%[n,Lib.activities[id].one if n==1 else Lib.activities[id].many]])
	var lead:="Plus" if bits else "Facilities:  none whatsoever.  Bring a bucket!"
	var points:=24
	var total:=0.
	while true:
		total=width_of("title",lead,points+3)
		for bit in bits:total+=width_of("body",bit[1],points)+78
		if total<r.size.x-50 or points<13:break
		points-=1
	var x:=r.get_center().x-total*.5
	words("title",lead,Vector2(x,r.get_center().y+9),points+3,YELLOW)
	x+=width_of("title",lead,points+3)+20
	for bit in bits:
		paste(bit[0],Vector2(x+24,r.get_center().y),54)
		words("body",bit[1],Vector2(x+54,r.get_center().y+8),points,Color.WHITE)
		x+=width_of("body",bit[1],points)+78

func _get_tooltip(at:Vector2)->String:
	for entry in hot:
		if entry[0].has_point(at):return entry[1]
	return ""
