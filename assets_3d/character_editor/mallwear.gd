extends RefCounted
## What people wear to a shopping centre in about 1988: shoulders, shell suits, batwings and leg
## warmers, and a chicken. Shapes only, like partywear.gd, whose Piece does the tailoring.
const Party=preload("res://partywear.gd")
const HATS=["visor","sweatband","mascot_head"]
const GOWNS=["power_suit"]
const ALL=["visor","sweatband","mascot_head","power_suit","shell_top","batwing","guard_jumper","mascot_suit","puffball","leg_warmers"]
# Patterned all over, so they need a sheet to be patterned on.
const PRINTED=["shell_top","batwing"]
const LONG=["power_suit","mascot_suit","batwing"]

static func strip(shape:String,section:int)->Array:return [0,section%8*64,64] if shape in HATS else Party.strip(shape,section)

static func make(m,variant:int):
	match m.shape:
		"visor":visor(m)
		"sweatband":sweatband(m)
		"mascot_head":mascot_head(m)
		"power_suit":power_suit(m,variant)
		"shell_top":shell_top(m,variant)
		"batwing":batwing(m,variant)
		"guard_jumper":guard_jumper(m)
		"mascot_suit":mascot_suit(m)
		"puffball":puffball(m)
		"leg_warmers":leg_warmers(m)

static func paint(m,svg:String):
	if m.sheet==null:return
	var layer:=Image.new()
	if layer.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="512">'+svg+"</svg>")==OK:
		layer.convert(Image.FORMAT_RGBA8)
		m.sheet.blend_rect(layer,Rect2i(0,0,1024,512),Vector2i.ZERO)

static func ink(c:Color)->String:return "#"+c.to_html(false)

# --- Heads -------------------------------------------------------------------

# A peak and nothing behind it, for serving chips in.
static func visor(m):
	m.shell([[1.716,0.,m.contrast],[1.711,1.,m.contrast],[1.716,1.,m.main],[1.722,.9,m.main],[1.727,0.,m.main]],40,func(t:float,r:Array):
		var a:=TAU*t
		var reach:float=r[1]*pow(maxf(0.,cos(a)),1.3)
		return Vector3(sin(a)*(.113+.020*reach),r[0]-.020*reach,-.006+cos(a)*(.123+.094*reach)))
	m.ellipse([[1.706,0,-.006,.113,.124,m.main],[1.714,0,-.006,.115,.126,m.main],[1.752,0,-.006,.114,.125,m.main],[1.756,0,-.006,.112,.123,m.trim],[1.752,0,-.006,.110,.121,m.trim]],48)
	Party.blob(m,Vector3(0,1.733,.121),Vector3(.030,.014,.005),m.trim,Basis.IDENTITY,14)

static func sweatband(m):
	m.shell([[1.700,.113,m.contrast],[1.705,.119,m.main],[1.716,.121,m.main],[1.718,.1212,m.contrast],[1.730,.1212,m.contrast],[1.732,.121,m.main],[1.744,.118,m.main],[1.748,.112,m.contrast]],48,func(t:float,r:Array):
		var a:=TAU*t
		return Vector3(r[1]*sin(a),r[0],r[1]*1.085*cos(a)-.006))

# Whoever is in there can see out of the beak, and only downwards.
static func mascot_head(m):
	var skin:Color=m.main
	m.shell([[1.470,.150,skin],[1.500,.176,skin],[1.560,.198,skin],[1.660,.214,skin],[1.760,.208,skin],[1.840,.172,skin],[1.890,.112,skin],[1.908,.040,skin],[1.911,.0001,skin]],40,func(t:float,r:Array):
		var a:=TAU*t
		var fluff:=.006*sin(a*11.+r[0]*90.)*(1.-smoothstep(1.80,1.90,r[0]))
		return Vector3((r[1]+fluff)*sin(a),r[0],(r[1]+fluff)*cos(a)*.98+.004))
	# A comb, a beak, and a look of permanent good news.
	for i in 5:Party.blob(m,Vector3(0,1.912-.011*absf(i-1.7)*absf(i-1.7),.092-.050*i),Vector3(.022,.040-.004*absf(i-1.7),.032),m.trim,Basis.IDENTITY,10)
	m.shell([[0.,1.,m.contrast],[.35,.82,m.contrast],[.7,.48,m.contrast],[.95,.16,m.contrast],[1.,.0001,m.contrast]],18,func(t:float,r:Array):
		return Vector3(.070*r[1]*sin(TAU*t),1.642+.034*r[1]*cos(TAU*t)-.030*r[0]*r[0],.196+.150*r[0]))
	m.shell([[0.,1.,m.contrast.darkened(.12)],[.4,.80,m.contrast.darkened(.12)],[.8,.34,m.contrast.darkened(.12)],[1.,.0001,m.contrast.darkened(.12)]],16,func(t:float,r:Array):
		return Vector3(.056*r[1]*sin(TAU*t),1.596+.020*r[1]*cos(TAU*t)-.020*r[0],.190+.088*r[0]))
	for s in [-1,1]:
		var at:=Vector3(s*.082,1.752,.172)
		var turn:=Basis(Vector3.UP,s*.42)
		Party.blob(m,at,Vector3(.048,.060,.026),Color("fbf8ef"),turn,16)
		Party.blob(m,at+turn*Vector3(-s*.008,-.006,.021),Vector3(.021,.029,.010),Color("17161a"),turn,12)
		Party.blob(m,at+turn*Vector3(s*.002,.010,.030),Vector3(.007,.009,.004),Color("fbf8ef"),turn,8)
		Party.blob(m,at+turn*Vector3(0,.066,.006),Vector3(.046,.011,.016),skin.darkened(.22),turn*Basis(Vector3.BACK,-s*.22),10)
		Party.blob(m,Vector3(s*.026,1.548,.196),Vector3(.018,.038,.014),m.trim,Basis.IDENTITY,10)

# --- Bodies ------------------------------------------------------------------

# A jacket that arrives before she does, a belt, and a skirt to the knee.
static func power_suit(m,variant:int):
	var p:=Party.Piece.new()
	p.m=m
	Party.skirts(m,p,.545,-.018,.004,.010)
	for r in p.rows:r[5]=m.main.darkened(.04)
	# The peplum, over the top of the skirt.
	var top:=Party.Piece.new()
	top.m=m
	top.hem=.90
	top.folds=.006
	top.pleats=7.
	var w:float=m.hip_width()
	var depth:float=.196+.029*maxf(0.,m.design.butt)+.017*maxf(0.,m.design.build)
	top.rows=[[.885,w+.046,depth+.040,depth+.046,.03,m.main],[.93,w+.030,depth+.022,depth+.026,.03,m.main]]
	top.rows.append_array(Party.shoulders(m,.006,.03,.62))
	top.rows.append_array([[1.526,.094,.080,.080,.60,m.main]])
	p.body(56)
	m.part="body"
	top.body(64)
	m.long_sleeves(m.main,m.main.darkened(.10))
	# Half a cushion in each.
	for s in [-1,1]:
		m.side=s
		m.shell([[1.372,.066,m.main],[1.420,.082,m.main],[1.468,.088,m.main],[1.505,.078,m.main],[1.528,.050,m.main],[1.536,.014,m.main]],24,func(t:float,r:Array):
			var a:float=TAU*t
			return Vector3(s*(m.shoulder+.030-.050*smoothstep(1.47,1.54,r[0]))+r[1]*1.12*sin(a),r[0]+.012*s*sin(a)*smoothstep(1.43,1.53,r[0]),r[1]*cos(a)-.004))
	m.part="body"
	var v:=Party.Piece.new()
	v.m=m
	v.rows=Party.shoulders(m,-.001,0.,.0)
	for r in v.rows:r[5]=m.trim
	v.rows.append_array([[1.520,.089,.076,.076,0.,m.trim]])
	m.shell(v.rows.slice(2),18,func(t:float,r:Array):return v.at(r,lerpf(-.72,.72,t)),false)
	top.lapels(1.190,1.505,.56,m.contrast)
	top.patch(1.060,1.120,-PI,PI,.012,m.contrast,56)
	top.patch(1.052,1.128,-.16,.16,.019,Color("e6c25a"),6)
	top.patch(1.068,1.112,-.10,.10,.022,m.contrast,4)
	for i in 2:top.button(1.155+i*.045,.10,.010,.010,Color("e6c25a"))
	for s in [-1,1]:top.patch(.975,1.002,.55*s,1.05*s,.009,m.main.darkened(.14))
	if variant==3:for i in 5:top.button(1.34+.022*(i%2),.50+.07*i,.012,.005,m.trim)

static func loose(m,hem:float,out:float)->Party.Piece:
	var p:=Party.Piece.new()
	p.m=m
	var w:float=m.hip_width()
	var depth:float=.194+.029*maxf(0.,m.design.butt)+.017*maxf(0.,m.design.build)
	p.hem=hem
	p.rows=[[hem-.040,w+.004,depth-.002,depth,0.,m.contrast],[hem-.004,w+.006,depth,depth+.002,0.,m.contrast],[hem,w+.012,depth+.006,depth+.008,0.,m.main],[hem+.030,w+.026+out,depth+.020+out*.6,depth+.022+out*.6,0.,m.main]]
	return p

# It rustles. It can be heard from the car park.
static func shell_top(m,variant:int):
	var p:=loose(m,.905,.004)
	var more:=Party.shoulders(m,.024,0.,.0)
	more[1][1]+=.014
	p.rows.append_array(more)
	p.rows.append_array([[1.524,.098,.085,.085,0.,m.trim],[1.566,.094,.083,.082,0.,m.trim],[1.570,.088,.078,.077,0.,m.contrast]])
	p.body(64)
	m.long_sleeves(m.main,m.contrast,.030)
	m.part="body"
	# One flash after another, in colours that did not know each other.
	var a:=ink(m.contrast)
	var b:=ink(m.trim)
	var s:=""
	match variant%3:
		0:
			for i in 3:s+='<path d="M0 %d L64 %d L128 %d L192 %d L256 %d L320 %d L384 %d L448 %d L512 %d" fill="none" stroke="%s" stroke-width="%d"/>'%[190+i*34,150+i*34,190+i*34,150+i*34,190+i*34,150+i*34,190+i*34,150+i*34,190+i*34,[b,a,b][i],[24,12,7][i]]
			s+='<rect x="512" y="40" width="512" height="44" fill="%s"/><rect x="512" y="190" width="512" height="44" fill="%s"/><rect x="512" y="88" width="512" height="9" fill="%s"/><rect x="512" y="238" width="512" height="9" fill="%s"/>'%[b,b,a,a]
		1:s+='<path d="M0 60 H512 V150 L384 210 L256 150 L128 210 L0 150 Z" fill="%s"/><path d="M0 158 L128 218 L256 158 L384 218 L512 158 V178 L384 238 L256 178 L128 238 L0 178 Z" fill="%s"/><rect x="512" y="0" width="512" height="66" fill="%s"/><rect x="512" y="150" width="512" height="66" fill="%s"/>'%[a,b,a,a]
		_:
			for i in 9:s+='<path d="M%d 60 L%d 400 H%d L%d 60 Z" fill="%s"/>'%[i*57,i*57+70,i*57+92,i*57+22,[a,b][i%2]]
			s+='<rect x="512" y="60" width="512" height="26" fill="%s"/><rect x="512" y="210" width="512" height="26" fill="%s"/>'%[a,a]
	paint(m,s)
	# The zip, done up as far as it will go.
	p.patch(.91,1.555,-.022,.022,.004,Color("e9ecec"),3)
	Party.blob(m,p.on(1.548,0.,.014),Vector3(.005,.012,.004),Color("c9ced2"),Basis.IDENTITY,6)

# A jumper with room in it for somebody else.
static func batwing(m,variant:int):
	var p:=loose(m,.840,.016)
	p.rows.append_array([[.984,.250,.205,.210,0.,m.main],[1.08,.262,.190,.196,0.,m.main],[1.20,.282,.182,.182,0.,m.main],[1.30,.300,.172,.168,0.,m.main],[1.38,.292,.152,.146,0.,m.main],[1.44,.262,.124,.118,0.,m.main],[1.486,.196,.104,.098,0.,m.main],[1.512,.128,.088,.086,0.,m.contrast],[1.545,.116,.086,.084,0.,m.contrast]])
	m.shell(p.rows,64,func(t:float,r:Array):
		var a:=TAU*t
		return Vector3(r[1]*m.rounded(sin(a)),r[0],(r[2] if cos(a)>0. else r[3])*m.rounded(cos(a))-.009),false)
	m.long_sleeves(m.main,m.contrast,.020)
	m.part="body"
	var a:=ink(m.contrast)
	var b:=ink(m.trim)
	var s:=""
	match variant%4:
		0:
			for i in 26:
				var x:=(i*97)%500
				var y:=110+(i*61)%300
				s+=['<path d="M%d %dl26 8l-20 18z" fill="%s"/>'%[x,y,a],'<circle cx="%d" cy="%d" r="11" fill="%s"/>'%[x,y,b],'<path d="M%d %dl9 -10l9 10l9 -10l9 10" fill="none" stroke="%s" stroke-width="5"/>'%[x,y,a]][i%3]
		1:
			for y in range(120,420,46):s+='<rect x="0" y="%d" width="512" height="17" fill="%s"/><rect x="0" y="%d" width="512" height="5" fill="%s"/>'%[y,a,y+23,b]
			for y in range(10,290,46):s+='<rect x="512" y="%d" width="512" height="17" fill="%s"/>'%[y,a]
		2:
			for x in range(0,512,64):
				for y in range(110,430,64):s+='<path d="M%d %dl32 32l-32 32l-32 -32z" fill="%s"/><path d="M%d %dl14 14l-14 14l-14 -14z" fill="%s"/>'%[x+32,y,a,x+32,y+18,b]
		_:
			# A panda. Nobody has ever found out why.
			for q in [[128,1.],[384,.9]]:
				var x:float=q[0]
				s+='<g transform="translate(%.0f 255) scale(%.2f)"><circle r="54" fill="%s"/><circle cx="-42" cy="-42" r="20" fill="%s"/><circle cx="42" cy="-42" r="20" fill="%s"/><ellipse cx="-20" cy="-6" rx="14" ry="18" fill="%s"/><ellipse cx="20" cy="-6" rx="14" ry="18" fill="%s"/><ellipse cy="20" rx="10" ry="7" fill="%s"/></g>'%[x,q[1],b,a,a,a,a,a]
	paint(m,s)

# Navy, with everything a policeman has that can be bought from a catalogue.
static func guard_jumper(m):
	var p:=loose(m,.905,.0)
	p.rows[0][5]=m.main.darkened(.15)
	p.rows[1][5]=m.main.darkened(.15)
	p.rows.append_array(Party.shoulders(m,.012,0.,.0))
	var shirt:=Color("dfe6ee")
	p.rows[-1][4]=.0
	p.rows.append_array([[1.518,.094,.080,.080,0.,m.main],[1.521,.089,.076,.076,0.,shirt],[1.556,.084,.075,.074,0.,shirt]])
	p.body(64)
	m.long_sleeves(m.main,m.main.darkened(.15),.020)
	m.part="body"
	# Patches where he does not lean, and where he does.
	for s in [-1,1]:
		p.patch(1.395,1.478,s*.95,s*2.1,.008,m.contrast)
		p.patch(1.350,1.362,s*.50,s*.86,.006,m.main.darkened(.25),5)
		p.patch(1.285,1.352,s*.52,s*.84,.006,m.main.darkened(.10),6)
		m.shell([[-1.,m.contrast],[1.,m.contrast]],8,func(t:float,e:Array):
			var x:=lerpf(.100,m.shoulder+.022,t)
			return Vector3(s*x,1.524-.058*smoothstep(.09,.245,x),.026*e[0]-.004),false)
		Party.blob(m,Vector3(s*.118,1.524,-.004),Vector3.ONE*.007,m.trim,Basis.IDENTITY,7)
	# A tie that clips on, so that nobody can take hold of it.
	m.shell([[1.395,.016,Color("1b1d26")],[1.46,.019,Color("1b1d26")],[1.498,.013,Color("1b1d26")],[1.505,.018,Color("1b1d26")],[1.522,.020,Color("1b1d26")]],6,func(t:float,r:Array):
		var q:=p.on(minf(1.51,r[0]),0.,.008)
		return Vector3((t-.5)*2.*r[1],r[0],q.z+.005*sin(t*PI)),false)
	var at:=p.on(1.322,.66,.016)
	for i in 6:Party.leaf(m,at,at+Vector3(.026*sin(TAU*i/6.),.026*cos(TAU*i/6.),.002),.017,m.trim,Vector3(0,0,1))
	Party.blob(m,at+Vector3(0,0,.004),Vector3(.011,.011,.004),Color("2c3f7a"),Basis.IDENTITY,10)
	p.patch(1.356,1.378,.48,.90,.008,Color("f4f2ea"),6)
	# A belt with a torch, a radio and a great many keys, two of which fit something.
	p.patch(.952,.992,-PI,PI,.014,Color("201f24"),56)
	p.patch(.948,.996,-.12,.12,.020,m.trim,5)
	Party.blob(m,p.on(.935,1.35,.040),Vector3(.018,.062,.018),Color("201f24"),Basis.IDENTITY,10)
	Party.blob(m,p.on(.985,-1.30,.040),Vector3(.022,.050,.018),Color("2b2b31"),Basis.IDENTITY,8)
	m.cord([p.on(1.030,-1.30,.044),p.on(1.090,-1.28,.044)],.004,Color("2b2b31"),5)
	for i in 5:Party.leaf(m,p.on(.950,-.72,.030),p.on(.890-.010*(i%2),-.80+.05*i,.036),.010,Color("c9b06a"),Vector3(0,0,1))

# Feathers to the knee, a tail, and it was this or the burger.
static func mascot_suit(m):
	var p:=Party.Piece.new()
	p.m=m
	p.folds=.010
	p.pleats=14.
	p.hem=.66
	var w:float=m.hip_width()
	p.rows=[[.600,w-.010,.170,.190,0.,m.main],[.640,w+.050,.235,.250,0.,m.main],[.76,w+.092,.290,.310,0.,m.main],[.90,w+.098,.302,.318,0.,m.main],[1.06,w+.080,.285,.290,0.,m.main],[1.20,w+.060,.250,.246,0.,m.main],[1.32,w+.040,.215,.205,0.,m.main],[1.42,w+.020,.170,.160,0.,m.main],[1.49,.170,.130,.126,0.,m.main],[1.53,.130,.115,.112,0.,m.main]]
	m.shell(p.rows,64,func(t:float,r:Array):
		var a:=TAU*t
		var f:=.009*sin(a*12.+r[0]*60.)
		return Vector3((r[1]+f)*sin(a),r[0],((r[2] if cos(a)>0. else r[3])+f)*cos(a)-.009),false)
	# A pale front with a number on it, because there used to be a team.
	m.shell([[.72,.10,m.contrast.lightened(.55)],[.86,.16,m.contrast.lightened(.55)],[1.04,.17,m.contrast.lightened(.55)],[1.20,.14,m.contrast.lightened(.55)],[1.30,.06,m.contrast.lightened(.55)]],12,func(t:float,r:Array):
		var q:=p.row(r[0])
		var x:float=(t-.5)*2.*r[1]
		return Vector3(x,r[0],q[2]*sqrt(maxf(.05,1.-pow(x/q[1],2.)))+.006),false)
	for i in 5:Party.plume(m,Vector3((i-2)*.030,.930,-.300),Vector3((i-2)*.030,.150,-.110),Vector3((i-2)*.040,.030,-.080),.038,m.main.darkened(.06*(i%2)),m.trim,8)
	m.long_sleeves(m.main,m.contrast)
	# Wings, in so far as they are.
	for s in [-1,1]:
		m.side=s
		for i in 8:
			var y:=1.395-.052*i
			var c:float=lerpf(.100,.004,smoothstep(.98,1.42,y))
			var from:=Vector3(s*(m.shoulder+c+.050),y,-.01)
			Party.leaf(m,from,from+Vector3(s*(.070-.002*i),-.085,-.020),.046,m.main if i%2 else m.main.darkened(.07),Vector3(s,.2,0))
	m.part="body"

# --- Legs --------------------------------------------------------------------

# It is meant to do that.
static func puffball(m):
	var w:float=m.hip_width()
	var depth:float=.192+.029*maxf(0.,m.design.butt)+.017*maxf(0.,m.design.build)
	var rows:=[[.655,-.030,m.main.darkened(.18)],[.640,.030,m.main],[.668,.098,m.main],[.730,.128,m.main],[.810,.112,m.main],[.890,.060,m.main],[.955,.018,m.main],[.985,.008,m.contrast],[1.015,.006,m.contrast]]
	m.shell(rows,72,func(t:float,r:Array):
		var a:=TAU*t
		var gather:=(.010+.006*sin(a*5.))*cos(a*19.)*smoothstep(.0,.05,r[1])
		return Vector3((w+r[1]+gather)*m.rounded(sin(a)),r[0],(depth+r[1]+gather)*m.rounded(cos(a))-.009))
	Party.ribbon_bow(m,Vector3(.11,.985,depth*.78+.02),.070,m.trim,Basis(Vector3.UP,.5),1.)

# There is no reason to believe that her legs were cold.
static func leg_warmers(m):
	m.part="flare"
	for s in [-1,1]:
		m.side=s
		var x:float=.098*s
		var calf:float=maxf(1.,1.+m.design.build*.12+m.design.muscle*.08)
		var rows:=[]
		for i in 23:
			var u:=i/22.
			var y:=lerpf(.085,.455,u)
			var r:float=(lerpf(.056,.074,smoothstep(0.,.62,u))-.010*smoothstep(.7,1.,u))*calf+.014*absf(sin(u*PI*5.5))*(1.-u*.5)
			rows.append([y,r,m.contrast if i<2 or i>20 or int(i/2)%5==3 else m.main])
		m.shell(rows,26,func(t:float,r:Array):
			var a:=TAU*t
			return Vector3(x+r[1]*sin(a)*1.02,r[0]+.010*sin(a*2.+r[0]*30.),-.014+r[1]*1.14*cos(a)))
