extends RefCounted
## What people wear to a garden party: hats that need two chairs, frocks, tails, blazers, robes and
## livery. Shapes only. outerwear_mesh.gd hands itself in as m, and does the binding, cloth and sleeves.
const HATS=["grand_hat","fascinator","worn_tiara","boater","panama","bowler","bicorne","riding_hat"]
# Below the hips these hang from both thighs, and below the knee from both shins, so that a lap is a lap.
const GOWNS=["tea_dress","ball_gown","cassock","civic_robe"]
const ALL=["grand_hat","fascinator","worn_tiara","boater","panama","bowler","bicorne","riding_hat","tea_dress","ball_gown","cassock","civic_robe","morning_coat","blazer","livery","waistcoat"]
# These are patterned all over, so they always need a sheet to be patterned on.
const PRINTED=["tea_dress","blazer"]

static func strip(shape:String,section:int)->Array:
	if shape in HATS:return [0,section%8*64,64]
	return [[0,0,512],[1,0,150],[1,150,150]][section] if section<3 else [1,300+(section-3)%26*8,8]

static func hex(c:String)->Color:return Color(c)

static func make(m,variant:int):
	match m.shape:
		"grand_hat":grand_hat(m,variant)
		"fascinator":fascinator(m,variant)
		"worn_tiara":tiara(m)
		"boater":boater(m)
		"panama":panama(m)
		"bowler":bowler(m)
		"bicorne":bicorne(m)
		"riding_hat":riding_hat(m)
		"tea_dress":tea_dress(m,variant)
		"ball_gown":ball_gown(m)
		"cassock":cassock(m)
		"civic_robe":civic_robe(m)
		"morning_coat":morning_coat(m,variant)
		"blazer":blazer(m,variant)
		"livery":livery(m)
		"waistcoat":waistcoat(m)

# --- Small things ------------------------------------------------------------

static func blob(m,at:Vector3,size:Vector3,c:Color,turn:=Basis.IDENTITY,n:=9):
	m.shell([[-1.,.0,c],[-.7,.71,c],[0.,1.,c],[.7,.71,c],[1.,.0,c]],n,func(t:float,r:Array):
		return at+turn*Vector3(size.x*maxf(.001,r[1])*sin(TAU*t),size.y*r[0],size.z*maxf(.001,r[1])*cos(TAU*t)))

# A flower as somebody would make one out of silk.
static func rose(m,at:Vector3,size:float,c:Color,out:Vector3,middle=null):
	var up:=out.normalized()
	var side:=up.cross(Vector3.FORWARD if absf(up.z)<.9 else Vector3.RIGHT).normalized()
	var turn:=Basis(side,up,side.cross(up))
	for i in 5:
		var a:=TAU*i/5.
		blob(m,at+turn*Vector3(sin(a)*size*.62,0,cos(a)*size*.62),Vector3(size*.52,size*.34,size*.52),c.darkened(.05*(i%2)),turn,7)
	blob(m,at+up*size*.22,Vector3(size*.46,size*.42,size*.46),middle if middle is Color else c.darkened(.16),turn,7)

static func leaf(m,at:Vector3,to:Vector3,wide:float,c:Color,up:=Vector3.UP):
	var across:=(to-at).cross(up).normalized()*wide
	m.shell([[0.,.05,c],[.35,1.,c],[.7,.8,c],[1.,.02,c]],3,func(t:float,r:Array):
		return at.lerp(to,r[0])+across*(t-.5)*r[1]+up*(.12*wide*sin(PI*r[0])-absf(t-.5)*wide*.3*r[1]),false)

# Something plumed. It leaves going one way and changes its mind. bend is where the tip droops to.
static func plume(m,at:Vector3,way:Vector3,bend:Vector3,wide:float,c:Color,tip=null,n:=11):
	var end:Color=tip if tip is Color else c
	var rows:=[]
	for i in n+1:
		var u:=float(i)/n
		rows.append([u,(.22+.78*pow(sin(PI*minf(1.,u*.62+.14)),.8))*(1.-pow(u,7.)*.72),c.lerp(end,u*u)])
	var across:=way.cross(bend).normalized()
	if across.length()<.1:across=way.cross(Vector3.UP).normalized()
	# A flat vane, and another across it, so that there is some of it from every side.
	for k in 2:
		m.shell(rows,4,func(t:float,r:Array):
			var mid:Vector3=at+way*r[0]+bend*r[0]*r[0]
			var along:Vector3=(way+bend*2.*r[0]).normalized()
			var flat:=across if k==0 else along.cross(across).normalized()
			var edge:float=(t-.5)*2.
			return mid+flat*edge*wide*r[1]*(1. if k==0 else .62)-along*absf(edge)*wide*.45*r[1]+Vector3(0,-.18*wide*absf(edge),0),false)

static func ribbon_bow(m,at:Vector3,size:float,c:Color,turn:=Basis.IDENTITY,tails:=1.):
	for s in [-1,1]:
		m.shell([[-1.,c],[-.4,c.lightened(.05)],[.4,c.lightened(.05)],[1.,c]],7,func(t:float,e:Array):
			return at+turn*Vector3(s*(.06+.94*t)*size,(.12+.42*sin(t*PI*.62))*size*e[0]+.10*size*t,.30*size*sin(t*PI)*(1.-e[0]*e[0])),false)
		if tails>0.:
			m.shell([[0.,c],[.5,c],[1.,c.darkened(.06)]],3,func(t:float,e:Array):
				return at+turn*Vector3(s*(.10+.34*e[0])*size+(t-.5)*.34*size*(.6+.5*e[0]),-1.35*tails*size*e[0]-.10*size*absf(t-.5),.10*size*sin(e[0]*PI)),false)
	blob(m,at+turn*Vector3(0,0,.10*size),Vector3(.15,.19,.15)*size,c.darkened(.08),turn,8)

# A round brim and a crown, tipped over one eye. Returns how to get from hat to head.
static func brim(m,reach:float,droop:float,waves:float,crown:float,under:Color,tilt:=Basis.IDENTITY)->Callable:
	var on:=func(p:Vector3)->Vector3:return Vector3(0,1.710,-.010)+tilt*p
	m.shell([[-.002,0.,under],[-.008,.10,under],[-.008,1.,under],[-.004,1.02,m.contrast],[.002,1.,m.main],[.007,.10,m.main],[.009,0.,m.main]],72,func(t:float,r:Array):
		var a:=TAU*t
		var far:float=lerpf(.108,reach,r[1])
		var hang:float=(droop*(.35+.65*absf(sin(a)))+waves*sin(a*3.+.8))*r[1]*r[1]
		return on.call(Vector3(far*sin(a),r[0]-hang,far*1.04*cos(a))))
	m.shell([[0.,.114,m.main],[crown*.5,.112,m.main],[crown*.82,.104,m.main],[crown,.080,m.main],[crown*1.06,.0001,m.main]],44,func(t:float,r:Array):
		var a:=TAU*t
		return on.call(Vector3(r[1]*sin(a),r[0],r[1]*1.09*cos(a))))
	return on

static func band(m,on:Callable,y0:float,y1:float,r:float,c:Color):
	m.shell([[y0,c],[lerpf(y0,y1,.5),c.lightened(.04)],[y1,c]],44,func(t:float,e:Array):
		var a:=TAU*t
		return on.call(Vector3(r*sin(a),e[0],r*1.09*cos(a))))

# --- Heads -------------------------------------------------------------------

# The person behind sees nothing, and has come to accept it.
static func grand_hat(m,variant:int):
	var lean:=Basis(Vector3.BACK,-.13)*Basis(Vector3.RIGHT,-.05)
	match variant:
		0:
			# Roses, in season and out of it.
			var on:=brim(m,.315,.030,.012,.122,m.main.darkened(.10),lean)
			band(m,on,.004,.034,.1165,m.contrast)
			for i in 13:
				var a:=-1.15+i*.36
				var r:=.150+.030*(i%2)
				var c:Color=[m.trim,m.trim.lightened(.28),Color("f6e3da")][i%3]
				rose(m,on.call(Vector3(r*sin(a),.026+.022*(i%3),r*cos(a))),.036+.008*(i%3),c,lean*Vector3(sin(a)*.8,1.,cos(a)*.8))
			for i in 9:
				var a:=-1.3+i*.52
				leaf(m,on.call(Vector3(.17*sin(a),.022,.17*cos(a))),on.call(Vector3(.245*sin(a+.12),.034,.245*cos(a+.12))),.052,Color("5f7f4c"),lean*Vector3.UP)
		1:
			# Three ostriches went without.
			var on:=brim(m,.300,.018,.020,.126,m.contrast,lean)
			band(m,on,.004,.050,.1165,m.trim)
			for i in 5:
				var a:=[-.5,.05,.6,-1.0,1.1][i] as float
				var from:Vector3=on.call(Vector3(.105,.055,.03))
				plume(m,from,lean*Vector3(.05*sin(a)-.03,.20-.018*i,.10*cos(a)*(1. if i<3 else -1.)),lean*Vector3(-.20-.03*i,-.09-.02*i,(-.20 if i<3 else .05)),.060,[m.main.lightened(.25),m.contrast,m.trim.lightened(.45),m.contrast.lightened(.2),m.main][i],Color("fff8ee"))
			blob(m,on.call(Vector3(.116,.040,.03)),Vector3(.016,.030,.026),Color("e3b84f"),lean,10)
			blob(m,on.call(Vector3(.126,.040,.03)),Vector3(.010,.018,.015),Color("a9cfe8"),lean,10)
		2:
			# First prize, preserves and produce.
			var on:=brim(m,.300,.022,.010,.116,m.main.darkened(.12),lean)
			band(m,on,.004,.032,.1165,m.contrast)
			for q in [[.0,.105,.03,.040,"d3453b"],[.075,.095,.01,.038,"e8a13a"],[-.075,.098,.02,.037,"8fae3c"],[.03,.092,-.07,.038,"c23a3a"],[-.045,.095,-.06,.036,"e7b741"],[.0,.155,-.015,.036,"e8a13a"],[.12,.040,.06,.034,"d3453b"],[-.125,.040,.05,.034,"d3453b"]]:
				var at:Vector3=on.call(Vector3(q[0],q[1]+(.034 if q[1]>.08 else .0),q[2]))
				blob(m,at,Vector3(q[3],q[3]*.94,q[3]),Color(q[4]),lean,10)
				blob(m,at+lean*Vector3(0,q[3]*.95,0),Vector3(.003,.010,.003),Color("5a4330"),lean,5)
			# A pineapple, because one was available.
			var top:Vector3=on.call(Vector3(-.01,.246,-.015))
			blob(m,top,Vector3(.034,.052,.034),Color("d39a34"),lean,10)
			for i in 9:
				var a:=TAU*i/9.*2.1
				leaf(m,top+lean*Vector3(0,.044,0),top+lean*Vector3(.034*sin(a),.105-.004*i,.034*cos(a)),.018,Color("5f8a45"),lean*Vector3(sin(a),.4,cos(a)))
			for s in [-1,1]:
				for i in 11:blob(m,on.call(Vector3(s*(.150+.010*(i%3)),.050-.010*(i/3),.02-.012*i+.010*(i%2))),Vector3.ONE*.0145,Color("6d3b6b") if s>0 else Color("9db64a"),lean,7)
			for i in 6:
				var a:=.2+i*1.02
				leaf(m,on.call(Vector3(.14*sin(a),.028,.14*cos(a))),on.call(Vector3(.225*sin(a),.026,.225*cos(a))),.060,Color("6a8f4b"),lean*Vector3.UP)
		3:
			# A dish, worn on edge, with a bow as big as the head under it.
			var steep:=Basis(Vector3.BACK,-.42)*Basis(Vector3.RIGHT,-.16)
			var on:=brim(m,.290,-.030,.0,.108,m.contrast,steep)
			ribbon_bow(m,on.call(Vector3(.03,.135,.02)),.150,m.contrast,steep*Basis(Vector3.RIGHT,-.7),.0)
			for i in 9:
				var a:=TAU*i/9.
				blob(m,on.call(Vector3(.25*sin(a),.012,.26*cos(a))),Vector3.ONE*.011,m.trim,steep,7)
		_:
			# Butterflies on wires. They nod when she does not.
			var on:=brim(m,.305,.034,.008,.122,m.main.lightened(.10),lean)
			band(m,on,.004,.036,.1165,m.trim)
			ribbon_bow(m,on.call(Vector3(-.02,.030,-.128)),.080,m.trim,Basis(Vector3.UP,PI)*lean,1.5)
			for i in 9:
				var a:=TAU*i/9.+.3
				var high:=.10+.045*((i*2)%3)
				var from:Vector3=on.call(Vector3(.12*sin(a),.03,.12*cos(a)))
				var to:Vector3=on.call(Vector3((.16+.02*(i%2))*sin(a),high,.18*cos(a)))
				m.cord([from,from.lerp(to,.5)+Vector3.UP*.02,to],.0016,Color("4b4a52"),4)
				var c:Color=[Color("f0a83c"),Color("5a8fc9"),Color("e06a7d"),Color("f4ead0")][i%4]
				var turn:=Basis(Vector3.UP,a*1.7)
				for s in [-1,1]:
					m.shell([[0.,c.darkened(.25)],[.5,c],[1.,c.darkened(.35)]],4,func(t:float,e:Array):
						return to+turn*Vector3(s*(.004+.036*t),.018*t+.012*sin(t*PI),(e[0]-.45)*.050*(.35+t)),false)
				blob(m,to,Vector3(.0035,.0035,.017),Color("3a3038"),turn,5)

# Hardly a hat. More of a remark.
static func fascinator(m,variant:int):
	var at:=Vector3(.052,1.822,.040)
	var tilt:=Basis(Vector3.BACK,-.55)*Basis(Vector3.RIGHT,.28)
	m.shell([[-.004,.95,m.main],[.0,1.,m.main],[.006,.98,m.main],[.012,.7,m.main],[.015,.0001,m.main]],28,func(t:float,r:Array):
		return at+tilt*Vector3(.056*r[1]*sin(TAU*t),r[0],.056*r[1]*cos(TAU*t)))
	match variant:
		0:
			for i in 8:
				var a:=-1.2+i*.33
				plume(m,at+tilt*Vector3(0,.010,0),tilt*Vector3(.05*sin(a),.13+.015*(i%3),.08*cos(a)),tilt*Vector3(.10*sin(a),-.02,-.10+.05*(i%2)),.024,m.main.lerp(m.contrast,float(i%3)/2.),m.trim,8)
			rose(m,at+tilt*Vector3(0,.022,0),.036,m.contrast,tilt*Vector3.UP,m.trim)
		1:
			# A net to look through, and one long quill to clear a space.
			for i in 7:
				m.cord([at+tilt*Vector3(-.03+.01*i,0,.03),Vector3(-.085+.030*i,1.755,.118-.010*absf(i-3.)),Vector3(-.080+.027*i,1.690,.128-.010*absf(i-3.))],.0012,m.main,4)
			for k in 4:
				var y:=1.772-.024*k
				var line:=[]
				for i in 9:line.append(Vector3(-.088+.022*i,y+.004*(i%2),.120-.0065*absf(i-4.)))
				m.cord(line,.0012,m.main,4)
			plume(m,at+tilt*Vector3(0,.010,0),Vector3(.20,.17,-.10),Vector3(.06,.10,-.20),.017,m.main,m.contrast,12)
			rose(m,at+tilt*Vector3(0,.018,0),.034,m.trim,tilt*Vector3.UP)
		2:
			# It is not known what it represents. She has been asked.
			for i in 5:
				var turn:=tilt*Basis(Vector3.UP,i*.7)*Basis(Vector3.BACK,.5+i*.12)
				var loop:=[]
				for k in 17:
					var a:=TAU*k/16.
					loop.append(at+tilt*Vector3(0,.055,0)+turn*Vector3(.070*sin(a),.0,.095*cos(a)))
				m.cord(loop,.0052,[m.main,m.contrast,m.trim][i%3],6)
			for i in 5:blob(m,at+tilt*Vector3(.05*sin(i*2.4),.05+.02*i,.05*cos(i*2.4)),Vector3.ONE*(.014+.003*(i%2)),m.trim,tilt,9)
		_:
			# Most of a pheasant, looking surprised.
			var body:=at+tilt*Vector3(0,.040,0)
			var turn:=Basis(Vector3.UP,.5)
			blob(m,body,Vector3(.030,.030,.062),m.main,turn,11)
			blob(m,body+turn*Vector3(0,.040,.050),Vector3(.013,.030,.013),m.contrast,turn*Basis(Vector3.RIGHT,.3),9)
			blob(m,body+turn*Vector3(0,.072,.062),Vector3(.017,.017,.020),m.contrast,turn,10)
			blob(m,body+turn*Vector3(0,.069,.086),Vector3(.005,.004,.010),Color("e2c56a"),turn,6)
			for s in [-1,1]:
				blob(m,body+turn*Vector3(s*.013,.076,.068),Vector3(.008,.009,.008),m.trim,turn,8)
				blob(m,body+turn*Vector3(s*.019,.077,.071),Vector3(.0025,.003,.003),Color("191512"),turn,5)
				leaf(m,body+turn*Vector3(s*.022,.012,.03),body+turn*Vector3(s*.070,.045,-.055),.052,m.main.darkened(.18),turn*Vector3(s*.6,1,0))
			for i in 5:plume(m,body+turn*Vector3(0,.006,-.05),turn*Vector3(.05*(i-2.),.07,-.16),turn*Vector3(.03*(i-2.),-.02,-.14),.011,m.main.darkened(.1),m.contrast,8)

# On loan from the bank, who have asked for it back.
static func tiara(m):
	var on:=func(a:float,up:float,out:=0.)->Vector3:
		return Vector3((.112+out)*sin(a),1.792+up-.030*absf(sin(a)),.030+(.082+out)*cos(a)-.30*up)
	m.shell([[0.,m.main],[.006,m.main],[.012,m.main]],36,func(t:float,e:Array):return on.call(lerpf(-1.65,1.65,t),e[0],.002),false)
	for i in 13:
		var a:=(i-6)*.225
		var tall:=.066*(1.-absf(i-6.)*.095) if i%2==0 else .036*(1.-absf(i-6.)*.075)
		m.cord([on.call(a-.085,.010),on.call(a-.02,tall*.7),on.call(a,tall)],.0028,m.main,5)
		m.cord([on.call(a+.085,.010),on.call(a+.02,tall*.7),on.call(a,tall)],.0028,m.main,5)
		blob(m,on.call(a,tall+.006,.001),Vector3(.0066,.0085,.0066) if i%2==0 else Vector3.ONE*.0045,m.contrast,Basis.IDENTITY,8)
		if i%2==0:blob(m,on.call(a,tall*.42,.003),Vector3(.0070,.0110,.0045),m.trim if i==6 or i%4==2 else m.contrast,Basis(Vector3.UP,a),9)
		blob(m,on.call(a,.006,.004),Vector3.ONE*.0038,m.contrast,Basis.IDENTITY,6)
	blob(m,on.call(0.,.036,.005),Vector3(.0125,.0165,.0065),m.trim,Basis.IDENTITY,14)

static func boater(m):
	m.shell([[1.722,0.,m.main.darkened(.12)],[1.720,1.,m.main.darkened(.08)],[1.723,1.015,m.main],[1.728,1.,m.main],[1.729,0.,m.main]],56,func(t:float,r:Array):
		var a:=TAU*t
		return Vector3(lerpf(.108,.176,r[1])*sin(a),r[0]+.018*sin(a),lerpf(.116,.186,r[1])*cos(a)-.006))
	m.shell([[1.726,.1125,m.contrast],[1.736,.1125,m.contrast],[1.737,.1125,m.trim],[1.749,.1125,m.trim],[1.750,.1125,m.contrast],[1.760,.1125,m.contrast],[1.761,.1105,m.main],[1.797,.1095,m.main],[1.801,.106,m.main],[1.802,.0001,m.main]],48,func(t:float,r:Array):
		var a:=TAU*t
		return Vector3(r[1]*sin(a),r[0]+.018*sin(a)*r[1]/.11*.62,r[1]*1.08*cos(a)-.006))
	ribbon_bow(m,Vector3(-.118,1.735,-.006),.030,m.contrast,Basis(Vector3.UP,-PI/2),.4)

static func panama(m):
	m.shell([[1.716,0.,m.main.darkened(.10)],[1.713,1.,m.main.darkened(.06)],[1.716,1.012,m.main],[1.720,1.,m.main],[1.723,0.,m.main]],56,func(t:float,r:Array):
		var a:=TAU*t
		return Vector3(lerpf(.108,.170,r[1])*sin(a),r[0]+(.016*absf(sin(a))-.020*maxf(0.,cos(a)))*r[1]*r[1],lerpf(.118,.186,r[1])*cos(a)-.006))
	m.ellipse([[1.720,0,-.006,.1125,.123,m.contrast],[1.752,0,-.006,.1105,.121,m.contrast],[1.753,0,-.006,.109,.120,m.main]],48)
	m.shell([[1.753,1.,m.main],[1.800,.96,m.main],[1.826,.86,m.main],[1.838,.62,m.main],[1.826,.28,m.main],[1.822,.0001,m.main]],48,func(t:float,r:Array):
		var a:=TAU*t
		var pinch:=.018*maxf(0.,cos(a))*smoothstep(1.76,1.83,r[0])*absf(sin(a*1.))*2.
		return Vector3((.109*r[1]-pinch*r[1])*sin(a),r[0]-.012*maxf(0.,-cos(a))*r[1],.120*r[1]*cos(a)-.006))

static func bowler(m):
	m.shell([[1.714,0.,m.main],[1.712,.9,m.main],[1.718,1.,m.trim],[1.724,1.,m.trim],[1.724,.9,m.main],[1.720,0.,m.main]],56,func(t:float,r:Array):
		var a:=TAU*t
		return Vector3(lerpf(.108,.155,r[1])*sin(a),r[0]+.026*pow(absf(sin(a)),3.)*r[1]-.008*absf(cos(a))*r[1],lerpf(.118,.174,r[1])*cos(a)-.006))
	m.ellipse([[1.718,0,-.006,.1125,.123,m.contrast],[1.746,0,-.006,.1125,.123,m.contrast],[1.747,0,-.006,.1115,.122,m.main],[1.785,0,-.006,.110,.120,m.main],[1.815,0,-.006,.098,.107,m.main],[1.838,0,-.006,.070,.077,m.main],[1.848,0,-.006,.036,.040,m.main],[1.850,0,-.006,.0001,.0001,m.main]],48)

# Velvet, over something a good deal harder. The ribbon at the back is so that you can tell.
static func riding_hat(m):
	m.shell([[1.722,0.,m.contrast],[1.716,1.,m.contrast],[1.723,1.,m.contrast],[1.730,.9,m.main],[1.736,0.,m.main]],44,func(t:float,r:Array):
		var a:=TAU*t
		var out:float=r[1]*pow(maxf(0.,cos(a)),1.2)
		return Vector3(sin(a)*(.114+.004*out),r[0]-.014*out,-.006+cos(a)*(.124+.050*out)))
	m.ellipse([[1.708,0,-.006,.1135,.1245,m.contrast],[1.714,0,-.006,.1165,.1275,m.main],[1.740,0,-.006,.1185,.1290,m.main],[1.775,0,-.006,.1165,.1260,m.main],[1.808,0,-.006,.1040,.1130,m.main],[1.834,0,-.006,.0790,.0860,m.main],[1.850,0,-.006,.0430,.0470,m.main],[1.855,0,-.006,.0001,.0001,m.main]],48)
	# Four seams, and the button they meet at.
	for i in 4:
		var a:=TAU*(i+.5)/4.
		m.cord([[1.716,.1175,.1285],[1.745,.1195,.1300],[1.778,.1170,.1265],[1.810,.1030,.1120],[1.836,.0770,.0840],[1.855,.0100,.0110]].map(func(r):return Vector3(r[1]*sin(a),r[0],r[2]*cos(a)-.006)),.0016,m.contrast,4)
	blob(m,Vector3(0,1.858,-.006),Vector3(.011,.006,.011),m.contrast)
	for s in [-1,1]:blob(m,Vector3(s*.018,1.722,-.136),Vector3(.020,.010,.007),m.trim,Basis(Vector3.BACK,s*.25))
	blob(m,Vector3(0,1.722,-.140),Vector3(.007,.008,.007),m.trim)
	for s in [-1,1]:m.cord([Vector3(s*.004,1.720,-.138),Vector3(s*.014,1.690,-.143),Vector3(s*.018,1.664,-.140)],.0055,m.trim,4)

# Worn across, with more gold than any council could justify.
static func bicorne(m):
	var gold:Color=m.contrast
	m.ellipse([[1.712,0,-.006,.112,.124,m.main],[1.770,0,-.006,.112,.122,m.main],[1.812,0,-.006,.100,.110,m.main],[1.838,0,-.006,.066,.074,m.main],[1.850,0,-.006,.0001,.0001,m.main]],40)
	m.shell([[1.712,.110,.122,m.main],[1.716,.150,.124,m.main],[1.734,.204,.100,m.main],[1.752,.214,.076,m.main],[1.790,.178,.060,m.main],[1.828,.120,.046,m.main],[1.856,.062,.030,m.main],[1.866,.0001,.0001,m.main]],56,func(t:float,r:Array):
		return Vector3(r[1]*sin(TAU*t),r[0],r[2]*cos(TAU*t)-.004))
	var edge:=[Vector3(-.214,1.750,0)]
	for q in [[-.200,1.768],[-.176,1.793],[-.120,1.831],[-.064,1.859],[0,1.869],[.064,1.859],[.120,1.831],[.176,1.793],[.200,1.768],[.214,1.750]]:edge.append(Vector3(q[0],q[1],0))
	m.cord(edge,.0068,gold,6)
	for s in [-1,1]:blob(m,Vector3(s*.212,1.738,0),Vector3(.012,.014,.012),gold)
	blob(m,Vector3(.058,1.790,.062),Vector3(.030,.030,.008),m.trim,Basis.IDENTITY,14)
	blob(m,Vector3(.058,1.790,.069),Vector3(.016,.016,.007),gold,Basis.IDENTITY,12)
	m.cord([Vector3(.058,1.795,.072),Vector3(.050,1.755,.090),Vector3(.045,1.732,.104)],.005,gold,5)
	for i in 6:blob(m,Vector3(-.036*i+.07,1.872+.006*sin(i*1.3),-.006),Vector3(.030,.016,.020),m.trim,Basis.IDENTITY,8)

# --- Bodies ------------------------------------------------------------------

# A piece of tailoring: rows of cross-sections, and things resting on them.
class Piece:
	var m
	var rows:=[]
	var hem:=1.
	var folds:=0.
	var pleats:=9.
	func at(r:Array,a:float)->Vector3:
		if r[0]>=.984:return m.torso(r,a)
		var fold:=folds*cos(a*pleats+.7)*(1.-smoothstep(hem,.95,r[0]))
		return Vector3((r[1]+fold)*m.rounded(sin(a)),r[0],((r[2] if cos(a)>0. else r[3])+fold)*m.rounded(cos(a))-.009)
	func row(y:float)->Array:
		var i:=0
		while i<rows.size()-2 and rows[i+1][0]<y:i+=1
		var u:=clampf((y-rows[i][0])/maxf(.0001,rows[i+1][0]-rows[i][0]),0.,1.)
		return [y,lerpf(rows[i][1],rows[i+1][1],u),lerpf(rows[i][2],rows[i+1][2],u),lerpf(rows[i][3],rows[i+1][3],u),lerpf(rows[i][4],rows[i+1][4],u)]
	func on(y:float,a:float,out:float)->Vector3:return at(row(y),a)+Vector3(sin(a),0,cos(a))*out
	func body(n:=64):m.shell(rows,n,func(t:float,r:Array):return at(r,lerpf(r[4],TAU-r[4],t)),false)
	func patch(y0:float,y1:float,a0:float,a1:float,out:float,c:Color,n:=8):
		var list:=[]
		var steps:=maxi(2,ceili((y1-y0)/.03)+1)
		for i in steps:list.append([lerpf(y0,y1,float(i)/(steps-1)),c])
		m.shell(list,n,func(t:float,e:Array):return on(e[0],lerpf(a0,a1,t),out),false)
	func button(y:float,a:float,out:float,size:float,c:Color):
		var p:=on(y,a,out)
		m.ellipse([[p.y-size,p.x,p.z,.0001,.0001,c],[p.y-size*.6,p.x,p.z,size,size*.5,c],[p.y+size*.6,p.x,p.z,size,size*.5,c],[p.y+size,p.x,p.z,.0001,.0001,c]],10)
	# Turned back from the edges of the opening, from one height to another.
	func lapels(y0:float,y1:float,wide:float,c:Color,edge=null):
		for s in [-1,1]:
			var list:=[]
			for i in 10:list.append([lerpf(y0,y1,i/9.),c])
			m.shell(list,8,func(t:float,e:Array):
				var r:=row(e[0])
				var u:=inverse_lerp(y0,y1,e[0])
				var w:=.05+wide*smoothstep(0.,.72,u)*(1.-.75*smoothstep(.76,1.,u))
				return m.torso(r,(r[4]-.02+w*t)*s)+Vector3(0,0,.007+.007*sin(t*PI)),false)
			if edge is Color:
				m.shell(list.map(func(e):return [e[0],edge]),2,func(t:float,e:Array):
					var r:=row(e[0])
					var u:=inverse_lerp(y0,y1,e[0])
					var w:=.05+wide*smoothstep(0.,.72,u)*(1.-.75*smoothstep(.76,1.,u))
					return m.torso(r,(r[4]-.02+w+.03*(t-.5))*s)+Vector3(0,0,.010),false)

static func shoulders(m,ease_:float,gap:float,opens:float)->Array:
	var front:float=.176 if m.design.model=="mara" else .152
	var w:float=m.hip_width()
	return [[.984,w-.004+ease_*.4,.176+ease_,.186+ease_,gap,m.main],[1.05,.188+ease_,.150+ease_,.160+ease_,gap,m.main],[1.127,.182+ease_,.139+ease_,.144+ease_,gap,m.main],
		[1.216,.184+ease_*.8,.148+ease_*.7,.146+ease_,gap,m.main],[1.27,.189+ease_*.4,front+.004+ease_*.4,.147+ease_*.4,gap+opens*.05,m.main],[1.325,m.shoulder+.005,front+.006+ease_*.3,.146+ease_*.3,gap+opens*.14,m.main],
		[1.366,m.shoulder+.006,front+ease_*.3,.143+ease_*.3,gap+opens*.28,m.main],[1.407,m.shoulder+.016,.137+ease_*.2,.133+ease_*.2,gap+opens*.44,m.main],[1.457,m.shoulder+.025,.115,.111,gap+opens*.66,m.main],
		[1.486,.174,.100,.093,gap+opens*.80,m.main],[1.512,.115,.082,.081,gap+opens*.94,m.main]]

static func skirts(m,p:Piece,hem:float,wide:float,front:float,back:float,gap:=0.,edge=null):
	var w:float=m.hip_width()+.014
	var depth:float=.196+.029*maxf(0.,m.design.butt)+.017*maxf(0.,m.design.build)
	p.hem=hem
	for i in 9:
		var u:=1.-i/8.
		var y:=lerpf(hem,.945,i/8.)
		var k:=pow(u,.85)
		p.rows.append([y,w+wide*k,depth+front*k,depth+.006+back*k,gap,edge if edge is Color and i<2 else m.main])
		if i==1 and edge is Color:p.rows.append([y+.002,w+wide*k,depth+front*k,depth+.006+back*k,gap,m.main])

# Something with sprigs on it, to the calf, and a sash.
static func tea_dress(m,variant:int):
	var p:=Piece.new()
	p.m=m
	p.folds=.012
	p.pleats=11.
	skirts(m,p,.40,.105,.115,.125,0.,m.contrast)
	p.rows.append_array(shoulders(m,.0,0.,.0))
	p.rows.append_array([[1.522,.092,.077,.077,0.,m.contrast],[1.531,.089,.075,.075,0.,m.contrast]])
	p.body(80)
	# Sleeves to the elbow, that go out a little at the end.
	m.short_sleeves(1.235,.016)
	m.part="body"
	print_flowers(m,variant)
	p.patch(1.060,1.135,-PI,PI,.008,m.trim,56)
	ribbon_bow(m,p.on(1.090,PI,.020),.105,m.trim,Basis(Vector3.UP,PI),1.7)
	# A soft collar with two points.
	for s in [-1,1]:
		m.shell([[1.470,m.contrast],[1.495,m.contrast],[1.527,m.contrast]],10,func(t:float,e:Array):
			var r:=p.row(e[0])
			return m.torso(r,s*lerpf(.02,1.9,t))+Vector3(sin(s*lerpf(.02,1.9,t)),0,cos(lerpf(.02,1.9,t)))*(.007+.004*(1.-inverse_lerp(1.47,1.527,e[0]))),false)
	for i in 4:p.button(1.17+i*.074,0.,.004,.007,m.trim)

# Two sizes of flower and some leaves, everywhere but the hem and the sash.
static func print_flowers(m,variant:int):
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="512">'
	var ink:String="#"+m.contrast.to_html(false)
	var second:String="#"+m.trim.to_html(false)
	var green:=["#6f8f58","#7f9c62","#88a05a","#5f8a6a","#7a9a68","#6f8f58"][variant%6] as String
	var n:=0
	for y in range(14,500,27):
		for x in range(10+int(y/27)%2*19,1024,38):
			if x>=506 and y>286:continue
			if x<512 and y>466:continue
			n+=1
			var a:=(n*67)%360
			if variant==4:
				svg+='<circle cx="%d" cy="%d" r="%d" fill="%s"/>'%[x,y,5+n%3,[ink,second][n%2]]
				continue
			svg+='<g transform="translate(%d %d) rotate(%d) scale(%.2f)">'%[x+(n*13)%7-3,y+(n*29)%9-4,a,.8+.35*(n%3)]
			svg+='<path d="M0 0q9 -5 14 2q-8 4 -14 -2M0 0q-10 1 -13 8q8 0 13 -8" fill="%s"/>'%green
			var c:String=[ink,second,ink][n%3]
			for k in 5:svg+='<circle cx="%.1f" cy="%.1f" r="3.4" fill="%s"/>'%[4.2*sin(TAU*k/5.),4.2*cos(TAU*k/5.),c]
			svg+='<circle r="2.4" fill="#f7e6a8"/></g>'
	var layer:=Image.new()
	if m.sheet and layer.load_svg_from_string(svg+"</svg>")==OK:
		layer.convert(Image.FORMAT_RGBA8)
		m.sheet.blend_rect(layer,Rect2i(0,0,1024,512),Vector2i.ZERO)

# To the ground, and some way along it. A sash, an order, and a great deal of front.
static func ball_gown(m):
	var p:=Piece.new()
	p.m=m
	p.folds=.020
	p.pleats=13.
	skirts(m,p,.035,.215,.190,.330,0.,m.contrast)
	p.rows.append_array(shoulders(m,.0,0.,.0).slice(0,9))
	p.rows.append_array([[1.484,.172,.099,.093,0.,m.contrast],[1.497,.146,.090,.087,0.,m.contrast],[1.503,.128,.085,.083,0.,m.contrast]])
	p.body(96)
	m.long_sleeves(m.main,m.contrast)
	# Sleeves with a head of steam up.
	for s in [-1,1]:
		m.side=s
		m.shell([[1.300,.070,m.contrast],[1.312,.088,m.main],[1.352,.112,m.main],[1.408,.120,m.main],[1.456,.104,m.main],[1.492,.070,m.main],[1.508,.030,m.main]],26,func(t:float,r:Array):
			var a:float=TAU*t
			var fold:=.005*cos(a*9.)
			return Vector3(s*(m.shoulder+.022-.02*smoothstep(1.40,1.51,r[0]))+(r[1]+fold)*sin(a),r[0],(r[1]+fold)*cos(a)-.004))
	m.part="body"
	# Lace round the neck, and a waist where there was thought to be none.
	p.patch(1.082,1.122,-PI,PI,.007,m.contrast,56)
	for i in 30:
		var a:=TAU*i/30.
		blob(m,p.on(1.484,a,.006),Vector3(.013,.011,.008),m.contrast.lightened(.12),Basis(Vector3.UP,a),6)
	# Swags of gold round the skirt, with a rosette where they meet.
	for i in 8:
		var a:=TAU*(i+.5)/8.
		var b:=a+TAU/8.
		var list:=[]
		for k in 9:
			var u:=k/8.
			list.append(p.on(.60-.115*sin(u*PI),lerpf(a,b,u),.016))
		m.cord(list,.0085,m.contrast,6)
		rose(m,p.on(.60,a,.018),.024,m.trim,Vector3(sin(a),.1,cos(a)))
	# The sash of an order that has only one other member.
	m.shell([[0.,m.trim],[.5,m.trim],[1.,m.trim]],26,func(t:float,e:Array):
		var y:=lerpf(1.478,1.095,t)
		var a:=lerpf(-1.05,1.15,t)
		return p.on(y+(e[0]-.5)*.050,a+(e[0]-.5)*.10,.011),false)
	var star:=p.on(1.17,.62,.022)
	for i in 8:
		var a:=TAU*i/8.
		leaf(m,star,star+Vector3(.036*sin(a),.036*cos(a),.002),.016,hex("e6c25a"),Vector3(0,0,1))
	blob(m,star+Vector3(0,0,.006),Vector3(.012,.012,.006),hex("f4f2ea"),Basis.IDENTITY,12)

# Thirty-three buttons, one of them lost at a christening.
static func cassock(m):
	var p:=Piece.new()
	p.m=m
	p.folds=.008
	skirts(m,p,.10,.055,.060,.075)
	p.rows.append_array(shoulders(m,.006,0.,.0))
	p.rows.append_array([[1.522,.090,.076,.076,0.,m.main],[1.524,.088,.075,.075,0.,m.contrast],[1.552,.083,.074,.073,0.,m.contrast],[1.554,.078,.070,.069,0.,m.contrast]])
	p.body()
	m.long_sleeves(m.main,m.main.lightened(.04))
	m.part="body"
	for i in 24:p.button(.30+i*.050,0.,.005,.0062,m.main.lightened(.22))
	p.patch(1.055,1.120,-PI,PI,.009,m.trim,56)
	for k in 2:p.patch(.66-.05*k,1.070,.42+.17*k,.55+.17*k,.017,m.trim,4)

# Scarlet, fur, lace and a very strong idea of himself.
static func civic_robe(m):
	var fur:Color=m.contrast
	var p:=Piece.new()
	p.m=m
	p.folds=.012
	skirts(m,p,.20,.070,.070,.100,.32)
	p.rows.append_array(shoulders(m,.020,.32,.30))
	p.body()
	# Best trousers underneath, a dark waistcoat, and a fall of lace.
	m.long_sleeves(m.main,fur)
	m.part="body"
	var under:=Piece.new()
	under.m=m
	under.rows=shoulders(m,.004,0.,.0)
	for r in under.rows:r[5]=m.trim
	under.rows.append_array([[1.524,.088,.075,.075,0.,fur],[1.556,.083,.074,.073,0.,fur]])
	m.shell(under.rows,28,func(t:float,r:Array):return under.at(r,lerpf(-1.0,1.0,t)),false)
	for i in 5:
		m.shell([[0.,fur],[.6,fur.darkened(.05)],[1.,fur]],12,func(t:float,e:Array):
			var y:float=1.520-.045*i-.055*e[0]
			var wide:float=(.030+.012*i)*(.55+.6*e[0])
			return Vector3((t-.5)*2.*wide,y,.112+.012*i-.006*absf(i-3.)+.007*cos(t*PI*7.)*e[0]+.010*e[0]),false)
	# Fur down both edges, round the hem and over the shoulders, with little black tails in it.
	for s in [-1,1]:
		var list:=[]
		for i in 26:list.append([lerpf(.205,1.500,i/25.),fur])
		m.shell(list,8,func(t:float,e:Array):
			var r:=p.row(e[0])
			return p.at(r,s*(r[4]-.03+.30*t))+Vector3(sin(s*r[4]),0,cos(r[4]))*(.006+.016*sin(t*PI)),false)
		for i in 13:
			var y:=.27+i*.094
			var r:=p.row(y)
			var a:float=s*(r[4]+.06+.10*(i%2))
			blob(m,p.at(r,a)+Vector3(sin(a),0,cos(a))*.021,Vector3(.004,.013,.004),hex("26232a"),Basis.IDENTITY,5)
	p.patch(.200,.270,.32,TAU-.32,.014,fur,64)
	for i in 18:blob(m,p.on(.235+.014*(i%2),.5+i*(TAU-1.)/17.,.018),Vector3(.005,.013,.005),hex("26232a"),Basis.IDENTITY,5)
	# Wide enough to go over the tops of both arms. half is how wide, by height.
	var half:=func(y:float)->float:
		var list:=[[1.30,.350],[1.36,.345],[1.41,.330],[1.46,.296],[1.495,.225],[1.525,.112]]
		for i in 5:if y<list[i+1][0]:return lerpf(list[i][1],list[i+1][1],inverse_lerp(list[i][0],list[i+1][0],y))
		return .112
	var fall:=func(y:float,a:float,out:float)->Vector3:
		var r:=p.row(minf(1.512,y))
		return Vector3(half.call(y)*signf(sin(a))*pow(absf(sin(a)),.8),y,m.torso([y,.15,r[2],r[3]],a).z)+Vector3(sin(a),0,cos(a))*out
	var cape:=[]
	for q in [[1.300,.020],[1.306,.030],[1.36,.030],[1.41,.028],[1.46,.026],[1.495,.022],[1.522,.014]]:cape.append([q[0],q[1],fur])
	m.shell(cape,60,func(t:float,e:Array):return fall.call(e[0],lerpf(.42,TAU-.42,t),e[1]),false)
	for i in 14:
		var a:=.62+i*(TAU-1.24)/13.
		blob(m,fall.call(1.345+.045*(i%2),a,.032),Vector3(.005,.014,.005),hex("26232a"),Basis.IDENTITY,5)
	# Sleeves a small child could be kept in.
	for s in [-1,1]:
		m.side=s
		m.part="sleeve"
		m.shell([[.985,.098,.118,fur],[1.030,.098,.118,fur],[1.032,.092,.110,m.main],[1.10,.084,.102,m.main],[1.20,.080,.098,m.main],[1.32,.084,.098,m.main],[1.42,.090,.100,m.main]],28,func(t:float,r:Array):
			var a:=TAU*t
			var c:float=lerpf(.100,.004,smoothstep(.98,1.42,r[0]))
			return Vector3(s*(m.shoulder+c)+r[1]*sin(a)*(1. if s*sin(a)>0. else .72),r[0]-.03*maxf(0.,-cos(a))*(1.-smoothstep(1.,1.2,r[0])),r[2]*cos(a)+.012))
	m.part="body"

# Cut away in front, two tails behind, a waistcoat, and a flower that is fresh.
static func morning_coat(m,variant:int):
	var butler:=variant>=2
	var silk:Color=m.main.lightened(.10)
	var white:=hex("f4f2ea")
	var p:=Piece.new()
	p.m=m
	p.rows=shoulders(m,.006,.34,.52)
	p.rows[0][4]=.80
	p.rows[1][4]=.56
	p.rows[2][4]=.40
	p.rows.append_array([[1.528,.088,.075,.075,1.0,m.main],[1.544,.085,.074,.074,1.0,m.main]])
	p.body(56)
	var v:=Piece.new()
	v.m=m
	v.rows=shoulders(m,.0,0.,.0)
	# Shirt and collar, then the waistcoat over them.
	for r in v.rows:r[5]=white
	v.rows.append_array([[1.522,.088,.075,.075,0.,white],[1.560,.083,.074,.073,0.,white]])
	m.shell(v.rows.slice(2),20,func(t:float,r:Array):return v.at(r,lerpf(-.80,.80,t)),false)
	for s in [-1,1]:
		var list:=[]
		for i in 10:list.append([lerpf(.995,1.400,i/9.),m.contrast])
		m.shell(list,12,func(t:float,e:Array):
			var open:=.40*smoothstep(1.24,1.40,e[0])
			var q:=v.at(v.row(e[0]),s*lerpf(open,.84,t))+Vector3(0,0,.004)
			q.y-=.030*(1.-smoothstep(.995,1.07,e[0]))*A_band(t,.12,.3)
			return q,false)
	for i in 4:v.button(1.045+i*.055,.0,.008,.0065,m.contrast.darkened(.35))
	m.long_sleeves(m.main,m.main.darkened(.12))
	m.part="body"
	tails(m,.46,m.main)
	p.lapels(1.150,1.505,.46,silk)
	if butler:
		for s in [-1,1]:
			m.shell([[-1.,m.trim],[-.5,m.trim],[.5,m.trim],[1.,m.trim]],8,func(t:float,e:Array):
				return Vector3(s*(.004+.048*t),1.502+(.008+.018*t)*e[0],.094+.006*sin(t*PI)*(1.-e[0]*e[0])),false)
		blob(m,Vector3(0,1.502,.100),Vector3(.009,.010,.006),m.trim)
	else:
		# A cravat with a pin, and what was nicest in the glasshouse this morning.
		m.shell([[1.330,.020,m.trim],[1.40,.034,m.trim],[1.47,.030,m.trim],[1.500,.018,m.trim],[1.512,.020,m.trim],[1.526,.026,m.trim]],10,func(t:float,r:Array):
			var q:=v.on(minf(1.51,r[0]),0.,.010)
			return Vector3((t-.5)*2.*r[1],r[0],q.z+.010*sin(t*PI)),false)
		blob(m,v.on(1.45,0.,.024),Vector3.ONE*.006,hex("f1e6d0"),Basis.IDENTITY,8)
		var at:=p.on(1.372,.78,.026)
		leaf(m,at,at+Vector3(.004,-.044,.004),.018,hex("5f7f4c"),Vector3(0,0,1))
		rose(m,at,.021,hex("f3ede0") if variant==1 else hex("c8384a"),Vector3(.4,.2,1.))

static func A_band(x:float,at:float,wide:float)->float:return maxf(0.,1.-absf(x-at)/wide)

static func tails(m,hem:float,c:Color):
	var w:float=m.hip_width()
	var depth:float=.196+.030*maxf(0.,m.design.butt)+.016*maxf(0.,m.design.build)
	for s in [-1,1]:
		var list:=[]
		for q in [[0.,.06,1.05],[.16,.05,1.28],[.36,.04,1.52],[.56,.03,1.76],[.76,.02,2.02],[.90,.01,2.26],[1.,.0,2.40]]:list.append([lerpf(hem,1.02,q[0]),q[1],q[2],c])
		m.shell(list,16,func(t:float,r:Array):
			var a:=PI-lerpf(r[1],r[2],t)
			var drop:=1.-smoothstep(hem+.05,1.0,r[0])
			var q:Vector3
			if r[0]>=.984:q=m.torso([r[0],.198,.158,.174],a)
			else:q=Vector3((w+.014+.018*drop)*m.rounded(sin(a)),r[0],-.010+(depth+.012+.045*drop)*m.rounded(cos(a)))
			q.y+=.10*t*t*(1.-smoothstep(hem,hem+.30,r[0]))
			return Vector3(q.x*s,q.y,q.z-.004),false)
	for s in [-1,1]:
		var at:Vector3=m.torso([1.035,.198,.158,.176],PI-.16*s)
		blob(m,at+Vector3(0,0,-.008),Vector3(.009,.009,.004),c.lightened(.25),Basis.IDENTITY,8)

# For rowing in, or for having once known somebody who rowed.
static func blazer(m,variant:int):
	var white:=hex("f4f2ea")
	var p:=Piece.new()
	p.m=m
	var w:float=m.hip_width()
	var depth:float=.194+.029*maxf(0.,m.design.butt)+.017*maxf(0.,m.design.build)
	p.hem=.835
	p.rows=[[.835,w+.018,depth+.012,depth+.016,.20,m.main],[.90,w+.012,depth+.004,depth+.008,.12,m.main]]
	p.rows.append_array(shoulders(m,.006,.05,.88))
	p.rows[2][4]=.06
	p.rows.append_array([[1.528,.090,.077,.077,.92,m.main],[1.548,.086,.075,.075,.92,m.main]])
	p.body(56)
	m.long_sleeves(m.main,m.main)
	m.part="body"
	pattern(m,variant)
	var v:=Piece.new()
	v.m=m
	v.rows=shoulders(m,-.003,0.,.0)
	for r in v.rows:r[5]=white
	v.rows.append_array([[1.522,.088,.075,.075,0.,white],[1.558,.083,.074,.073,0.,white]])
	m.shell(v.rows.slice(1),20,func(t:float,r:Array):return v.at(r,lerpf(-.80,.80,t)),false)
	# The tie, of a school that has closed.
	m.shell([[1.235,.026,m.trim],[1.262,.032,m.trim],[1.40,.024,m.trim],[1.490,.014,m.trim],[1.500,.020,m.trim],[1.522,.022,m.trim]],8,func(t:float,r:Array):
		var q:=v.on(minf(1.51,r[0]),0.,.009)
		return Vector3((t-.5)*2.*r[1],r[0],q.z+.006*sin(t*PI)),false)
	p.lapels(1.175,1.505,.42,m.main if variant in [0] else m.main.lightened(.06),m.contrast if variant in [0,2] else null)
	for i in 2:p.button(1.075+i*.075,.0,.010,.0095,hex("d8b45c") if variant in [0,2] else m.main.darkened(.35))
	for s in [-1,1]:p.patch(.905,.945,.52*s,.98*s,.007,m.main.darkened(.10) if variant else m.contrast)
	p.patch(1.318,1.330,.52,.84,.007,m.main.darkened(.12) if variant else m.contrast)
	if variant in [0,2]:p.patch(1.255,1.312,.58,.78,.009,m.trim,5)
	else:p.patch(1.326,1.356,.56,.80,.010,hex("f4f2ea") if variant!=1 else m.trim,5)

static func pattern(m,variant:int):
	if m.sheet==null:return
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="512">'
	var ink:String="#"+m.contrast.to_html(false)
	match variant:
		0:
			for x in range(8,512,30):svg+='<rect x="%d" y="0" width="15" height="512" fill="%s"/>'%[x,ink]
			for x in range(512+16,1024,64):svg+='<rect x="%d" y="0" width="32" height="300" fill="%s"/>'%[x,ink]
		3:
			for x in range(4,1024,26):svg+='<rect x="%d" y="0" width="3" height="%d" fill="%s" opacity=".55"/>'%[x,512 if x<510 else 300,ink]
			for y in range(6,512,26):svg+='<rect x="0" y="%d" width="%d" height="3" fill="%s" opacity=".55"/>'%[y,1024 if y<296 else 512,ink]
		4:
			for x in range(4,1024,15):svg+='<rect x="%d" y="0" width="1.4" height="%d" fill="%s" opacity=".6"/>'%[x,512 if x<510 else 300,ink]
	var layer:=Image.new()
	if layer.load_svg_from_string(svg+"</svg>")==OK:
		layer.convert(Image.FORMAT_RGBA8)
		m.sheet.blend_rect(layer,Rect2i(0,0,1024,512),Vector2i.ZERO)

# Buttoned to the chin, twice. For driving, carrying things in, and having been a colonel.
static func livery(m):
	var gold:Color=m.contrast
	var p:=Piece.new()
	p.m=m
	p.folds=.004
	skirts(m,p,.735,.028,.026,.036)
	p.rows.append_array(shoulders(m,.008,0.,.0))
	p.rows.append_array([[1.520,.094,.081,.081,0.,m.trim],[1.556,.088,.078,.077,0.,m.trim],[1.558,.088,.078,.077,0.,gold],[1.563,.086,.076,.075,0.,gold]])
	p.body()
	m.long_sleeves(m.main,m.trim,.045)
	m.part="body"
	for i in 5:
		for s in [-1,1]:p.button(1.075+i*.074,s*(.30+.022*i),.006,.0095,gold)
	p.patch(.750,1.480,.335,.352,.004,m.main.darkened(.18),2)
	p.patch(1.030,1.066,-PI,PI,.010,m.trim,56)
	p.patch(1.026,1.070,-.12,.12,.015,gold,5)
	for s in [-1,1]:
		p.patch(.900,.935,.50*s,1.02*s,.008,m.main.darkened(.09))
		var sx:float=s*(m.shoulder+.004)
		m.shell([[-1.,gold],[-.8,m.trim],[.8,m.trim],[1.,gold]],8,func(t:float,e:Array):
			var x:=lerpf(.105,m.shoulder+.030,t)
			return Vector3(s*x,1.520-.058*smoothstep(.09,.245,x)-.030*absf(e[0])*absf(e[0]),.034*e[0]-.004)+Vector3(0,.004,0),false)
		blob(m,Vector3(sx*.62,1.516,-.004),Vector3.ONE*.007,gold,Basis.IDENTITY,7)

# Shirt-sleeves and a waistcoat, for anybody with something to be getting on with.
static func waistcoat(m):
	var white:=hex("f2efe4")
	var p:=Piece.new()
	p.m=m
	p.rows=shoulders(m,.004,0.,.0)
	for r in p.rows:r[5]=white
	p.rows.append_array([[1.522,.088,.075,.075,0.,white],[1.554,.083,.074,.073,0.,white]])
	p.body()
	m.long_sleeves(white,white.darkened(.05))
	m.part="body"
	var back:Color=m.main.darkened(.20)
	var list:=[]
	for i in 14:list.append([lerpf(.965,1.485,i/13.),back])
	m.shell(list,28,func(t:float,e:Array):return p.on(maxf(.984,e[0]),lerpf(1.12,TAU-1.12,t),.008)+Vector3(0,minf(0.,e[0]-.984),0),false)
	for s in [-1,1]:
		m.shell(list.map(func(e):return [e[0],m.main]),14,func(t:float,e:Array):
			var open:=.62*smoothstep(1.25,1.48,e[0])
			var q:=p.on(maxf(.984,e[0]),s*lerpf(open,1.14,t),.010)
			q.y+=minf(0.,e[0]-.984)-.026*(1.-smoothstep(.97,1.05,e[0]))*A_band(t,.12,.3)
			return q,false)
		p.patch(1.075,1.086,s*.42,s*.78,.013,m.main.darkened(.18),5)
	for i in 5:p.button(1.025+i*.052,.0,.015,.007,m.contrast)
	# A necktie put on in the dark.
	m.shell([[1.270,.014,m.trim],[1.40,.020,m.trim],[1.490,.013,m.trim],[1.500,.019,m.trim],[1.520,.020,m.trim]],6,func(t:float,r:Array):
		var q:=p.on(minf(1.51,r[0]),0.,.008)
		return Vector3((t-.5)*2.*r[1],r[0],q.z+.005*sin(t*PI)),false)
	# A watch chain, whether or not there is a watch.
	var chain:=[]
	for i in 9:chain.append(p.on(1.085-.022*sin(PI*i/8.),lerpf(-.52,.02,i/8.),.019))
	m.cord(chain,.0028,m.contrast,5)

# --- Round the neck and in the eye -------------------------------------------

# Worn over whatever else is on. j is jewellery.gd, which measures the body and makes the shapes.
const PIECES=["mayoral_chain","fox_fur","rosette","medals","monocle","moustache"]

static func pin(j,id:String):
	match id:
		"mayoral_chain":chain_of_office(j)
		"fox_fur":fox(j)
		"rosette":rosette(j)
		"medals":medals(j)
		"monocle":monocle(j)
		"moustache":moustache(j)

# Somewhere on the front of the chest, over a coat.
static func breast(j,x:float,y:float,out:float)->Vector3:
	var hit:Dictionary=j.surface.intersect_ray(Vector3(x,y,.4)*j.unit,Vector3.FORWARD)
	return Vector3(x,y,(hit.position.z/j.unit if hit else .11)+out)

# All the way round over both shoulders and down to the waistcoat, lying on whatever is there.
static func over_shoulders(j,low:float,wide:float,out:float,n:=80)->Array:
	var path:=[]
	for i in n:
		var a:=TAU*i/n
		var f:=maxf(0.,cos(a))
		var b:=maxf(0.,-cos(a))
		var q:=Vector3(wide*sin(a)*(1.-.30*f*f),1.492-(1.492-low)*pow(f,1.6)-.040*b,0)
		var way:=1. if cos(a)>=0. else -1.
		var hit:Dictionary=j.surface.intersect_ray(Vector3(q.x,q.y,.4*way)*j.unit,Vector3(0,0,-way))
		q.z=(hit.position.z/j.unit if hit else 0.)+way*out*smoothstep(0.,.35,absf(cos(a)))
		if absf(cos(a))<.35:
			var top:Dictionary=j.surface.intersect_ray(Vector3(q.x,1.62,q.z*.5)*j.unit,Vector3.DOWN)
			if top:q.y=lerpf(q.y,top.position.y/j.unit+out*.75,1.-absf(cos(a))/.35)
		path.append(q)
	for pass_no in 4:
		var soft:=[]
		for i in n:soft.append((path[i-1]+2.*path[i]+path[(i+1)%n])*.25)
		path=soft
	return path

# He leans back to balance it.
static func chain_of_office(j):
	var w:float=j.width
	for ring in [[1.225,.168,.050],[1.290,.128,.052]]:
		var path:=over_shoulders(j,ring[0],ring[1],ring[2])
		j.tube(path,.0035*w,j.main)
		var links:Array=j.spaced(path,.036*w)
		for i in links.size():
			var at:Vector3=links[i]
			var out:=Vector3(at.x*.9,.25,at.z).normalized()
			var turn:=Basis(Quaternion(Vector3.BACK,out))
			j.solid(at+out*.004,Vector3(.0145,.0165,.0050)*w,j.main,i%2==0,turn)
			if i%2==0:
				j.solid(at+out*.009,Vector3(.0095,.0110,.0035)*w,j.trim,false,turn)
				j.bead(at+out*.013,.0035*w,j.main)
			else:
				for s in [-1,1]:j.solid(at+turn*Vector3(s*.012,0,.006),Vector3(.007,.010,.005)*w,j.main,false,turn)
		if ring[0]>1.25:continue
		# The badge: the town arms, which are a herring and a gate.
		var tip:Vector3=path[0]+Vector3(0,-.062,.010)
		j.solid(tip+Vector3(0,.052,-.002),Vector3(.010,.014,.008)*w,j.main)
		j.solid(tip,Vector3(.050,.050,.009)*w,j.main)
		j.solid(tip+Vector3(0,0,.006),Vector3(.036,.036,.006)*w,j.trim)
		for i in 12:
			var a:=TAU*i/12.
			j.bead(tip+Vector3(sin(a),cos(a),0)*.050*w+Vector3(0,0,.003),.0085*w,j.main)
		j.solid(tip+Vector3(0,.002,.012),Vector3(.022,.0075,.004)*w,j.main)
		j.solid(tip+Vector3(-.023,.002,.012),Vector3(.006,.012,.003)*w,j.main)
		for s in [-1,0,1]:j.solid(tip+Vector3(s*.010,-.018,.012),Vector3(.0022,.008,.003)*w,j.main,true)
		# A crown on top of it, in case.
		for i in 5:j.solid(tip+Vector3((i-2)*.012,.066-.003*absf(i-2.),.004),Vector3(.0045,.011,.004)*w,j.main)

# It has its own tail in its mouth and is looking at whoever is behind her.
static func fox(j):
	var w:float=j.width
	var path:=over_shoulders(j,1.395,.170,.036,48)
	var pale:Color=j.trim
	for i in path.size():
		var a:=TAU*i/path.size()
		if cos(a)>.72:continue
		var at:Vector3=path[i]
		var fat:=.034+.006*sin(i*.8)
		var along:Vector3=(path[(i+1)%path.size()]-path[i-1]).normalized()
		j.solid(at,Vector3(fat,fat*.86,.026)*w,j.main.darkened(.08*(i%3)),false,Basis(Quaternion(Vector3.BACK,along)))
	# The brush, hanging down one side of the front.
	var from:=breast(j,.105,1.400,.040)
	for i in 9:
		var u:=i/8.
		var at:=breast(j,.105+.012*sin(u*3.),1.415-.215*u,.040)
		j.solid(at,Vector3(.024+.016*sin(PI*minf(1.,u*1.15)),.024,.022)*w,j.main.darkened(.06*(i%2)) if u<.72 else pale)
	# And the head on the other, chin on her collarbone.
	var neck:=breast(j,-.100,1.405,.050)
	var turn:=Basis(Vector3.UP,-.55)*Basis(Vector3.RIGHT,.30)
	j.solid(neck,Vector3(.034,.031,.036)*w,j.main,false,turn)
	j.solid(neck+turn*Vector3(0,-.010,.034),Vector3(.017,.014,.032)*w,j.main.lightened(.06),false,turn)
	j.solid(neck+turn*Vector3(0,-.019,.030),Vector3(.015,.009,.028)*w,pale,false,turn)
	j.solid(neck+turn*Vector3(0,-.006,.066),Vector3(.006,.005,.005)*w,Color("1d1816"),false,turn)
	for s in [-1,1]:
		j.solid(neck+turn*Vector3(s*.021,.030,-.006),Vector3(.010,.020,.006)*w,j.main.darkened(.35),false,turn*Basis(Vector3.BACK,-s*.3))
		j.solid(neck+turn*Vector3(s*.014,.010,.028),Vector3(.0058,.0062,.0050)*w,Color("f3b63a"),false,turn)
		j.solid(neck+turn*Vector3(s*.0145,.010,.0325),Vector3(.0022,.0042,.0018)*w,Color("120e0c"),false,turn)
		j.solid(neck+turn*Vector3(s*.030,-.042,.004),Vector3(.009,.030,.009)*w,j.main.darkened(.45),false,turn)

static func rosette(j):
	var w:float=j.width
	var at:=breast(j,.088,1.335,.050)
	for i in 14:
		var a:=TAU*i/14.
		j.solid(at+Vector3(sin(a),cos(a),0)*.027*w,Vector3(.0088,.0088,.0040)*w,j.main if i%2 else j.main.lightened(.12))
	j.solid(at+Vector3(0,0,.003),Vector3(.021,.021,.0045)*w,j.trim)
	j.solid(at+Vector3(0,0,.006),Vector3(.011,.011,.0035)*w,j.main)
	for s in [-1,1]:j.solid(at+Vector3(s*.011,-.052,-.002),Vector3(.0085,.032,.0018)*w,j.main,true,Basis(Vector3.BACK,s*.20))

static func medals(j):
	var w:float=j.width
	var ribbons:=[["2f4a8a","d8c25a"],["a83238","f2ece0"],["3f7a52","d9853b"],["6b4a86","d8d8de"]]
	for i in 4:
		var at:=breast(j,.060+.0235*i,1.345-.002*i,.046)
		var c:=Color(ribbons[i][0]).srgb_to_linear()
		j.solid(at,Vector3(.0100,.019,.0020)*w,c,true)
		j.solid(at+Vector3(0,0,.0012),Vector3(.0030,.019,.0015)*w,Color(ribbons[i][1]).srgb_to_linear(),true)
		var disc:=at+Vector3(0,-.034,.002)
		if i%2==0:
			j.solid(disc,Vector3(.0125,.0125,.0032)*w,j.main)
			j.solid(disc+Vector3(0,0,.002),Vector3(.0080,.0080,.0025)*w,j.trim)
		else:
			for k in 3:j.solid(disc,Vector3(.0135,.0038,.0030)*w,j.main,true,Basis(Vector3.BACK,k*PI/3.))
	j.solid(breast(j,.095,1.366,.047),Vector3(.050,.0028,.0024)*w,j.main,true)

# It stays in by surprise.
static func monocle(j):
	var centre:=Vector3(.038,1.672,.119)
	j.tube(j.oval(centre,Vector3.RIGHT*.0265,Vector3.UP*.0265,32),.0024*j.width,j.main,0.,Vector3.BACK)
	# Only the glint: whoever it is can still be seen in there.
	j.solid(centre+Vector3(-.010,.011,.001),Vector3(.0075,.0022,.0006),j.trim,false,Basis(Vector3.BACK,.8))
	var path:=[]
	for i in 12:
		var u:=i/11.
		path.append(Vector3(.064+.030*u,1.668-.200*u,.112-.030*sin(u*PI)*1.+.02*u))
	for i in 11:j.bead(path[i],.0022*j.width,j.main)

# It is his own. He has the receipt.
static func moustache(j):
	for s in [-1,1]:
		for i in 8:
			var u:=i/7.
			j.solid(Vector3(s*(.006+.052*u),1.6335-.010*sin(u*PI)+.018*u*u,.123-.026*u*u),Vector3(.011*(1.-.62*u)+.002,.0088*(1.-.55*u)+.0015,.0080*(1.-.5*u)),j.main.darkened(.06*(i%2)))
