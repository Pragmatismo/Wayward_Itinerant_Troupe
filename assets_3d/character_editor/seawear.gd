extends RefCounted
## What people wear by the sea: sailors' rig, oilskins, jerseys, and what goes on the head with them.
## Shapes only. outerwear_mesh.gd hands itself in as m, and does the binding, the cloth and the sleeves.
const HATS=["sailor_cap","gob_hat","souwester","flat_cap","headscarf","captain_cap"]
const TOPS=["sailor_blouse","gansey","oilskin"]
const ALL=["sailor_cap","gob_hat","souwester","flat_cap","headscarf","captain_cap","sailor_blouse","gansey","oilskin","bell_bottoms"]

# Where each shell goes on the sheet somebody can paint.
static func strip(shape:String,section:int)->Array:
	if shape in HATS:return [0,section%8*64,64]
	if shape=="bell_bottoms":return [section%2,0,512]
	return [[0,0,512],[1,0,150],[1,150,150]][section] if section<3 else [1,300+(section-3)%26*8,8]

static func hex(c:String)->Color:return Color(c)

static func make(m,variant:int):
	match m.shape:
		"sailor_cap":sailor_cap(m)
		"gob_hat":gob_hat(m)
		"souwester":souwester(m)
		"flat_cap":flat_cap(m)
		"headscarf":headscarf(m)
		"captain_cap":captain_cap(m)
		"bell_bottoms":bells(m)
		_:top(m,variant)

# --- Heads ------------------------------------------------------------------

# Round and flat, a little too big, with the name of a ship on the band and two ribbons behind.
static func sailor_cap(m):
	m.ellipse([[1.706,0,-.006,.112,.123,m.contrast],[1.708,0,-.006,.115,.126,m.contrast],[1.746,0,-.006,.115,.126,m.contrast],[1.747,0,-.006,.113,.124,m.trim],[1.751,0,-.006,.113,.124,m.trim]],48)
	m.shell([[1.734,.114,m.main],[1.764,.134,m.main],[1.784,.152,m.main],[1.794,.153,m.trim],[1.798,.152,m.trim],[1.803,.147,m.main],[1.822,.115,m.main],[1.838,.055,m.main],[1.841,.0001,m.main]],56,func(t,r):
		var a=TAU*t
		# Worn at a slant.
		return Vector3(r[1]*sin(a),r[0]+.10*r[1]*sin(a+.5),r[1]*1.05*cos(a)-.010))
	for s in [-1,1]:
		m.shell([[0.,m.contrast],[.3,m.contrast],[.6,m.contrast],[.93,m.contrast],[1.,m.trim]],3,func(t,e):
			return Vector3(s*(.014+.030*e[0])+(t-.5)*.022,1.728-.155*e[0],-.134-.030*sin(e[0]*2.4)),false)
	for i in 5:
		var a=(i-2)*.13
		m.shell([[1.720,m.trim],[1.734,m.trim]],2,func(t,e):
			var b=a+(t-.5)*.07
			return Vector3(.1165*sin(b),e[0],.1275*cos(b)-.006),false)

# The other kind: white cotton with the brim turned all the way up.
static func gob_hat(m):
	m.shell([[1.712,.112,m.main],[1.716,.124,m.main],[1.750,.131,m.main],[1.784,.135,m.main],[1.788,.134,m.trim],[1.788,.129,m.trim],[1.782,.126,m.contrast],[1.742,.121,m.contrast]],56,func(t,r):
		var a=TAU*t
		return Vector3(r[1]*sin(a),r[0]+.006*cos(a*2.),r[1]*1.09*cos(a)-.008))
	m.ellipse([[1.730,0,-.008,.112,.123,m.main],[1.778,0,-.010,.108,.118,m.main],[1.804,0,-.012,.092,.100,m.main],[1.818,0,-.012,.060,.066,m.main],[1.822,0,-.012,.0001,.0001,m.main]],40)
	for y in [1.735,1.750,1.765]:
		m.shell([[y,m.contrast],[y+.0022,m.contrast]],56,func(t,r):
			var a=TAU*t
			var out=lerpf(.1285,.1345,(r[0]-1.716)/.07)
			return Vector3(out*sin(a),r[0]+.006*cos(a*2.),out*1.09*cos(a)-.008))

# Short in front, long behind, so that the rain goes down somebody else's neck.
static func souwester(m):
	m.shell([[1.708,1.,m.main],[1.712,1.,m.trim],[1.719,1.,m.trim],[1.722,.95,m.main],[1.727,.12,m.main],[1.731,0.,m.main]],56,func(t,r):
		var a=TAU*t
		var back=.5-.5*cos(a)
		var reach=lerpf(.060,.135,pow(back,1.4))*r[1]
		var drop=lerpf(-.012,.105,pow(back,1.2))*r[1]+.020*absf(sin(a))*r[1]
		return Vector3(sin(a)*(.113+reach*.62),r[0]-drop,-.006+cos(a)*(.124+reach)))
	m.shell([[1.716,1.,m.main],[1.746,1.,m.main],[1.788,.93,m.main],[1.820,.72,m.main],[1.840,.42,m.main],[1.848,.0001,m.main]],56,func(t,r):
		var a=TAU*t
		var seam=1.+.022*absf(cos(a*3.))
		return Vector3(.113*r[1]*seam*sin(a),r[0],.124*r[1]*seam*cos(a)-.007))
	m.ellipse([[1.722,0,-.006,.115,.126,m.contrast],[1.734,0,-.006,.115,.126,m.contrast]],48)
	# Tied under the chin.
	for s in [-1,1]:
		m.shell([[0.,m.contrast],[1.,m.contrast]],10,func(t,e):
			var at=Vector3(s*.110,1.700,.012).lerp(Vector3(s*.010,1.520,.074),t)+Vector3(s*.012*sin(t*PI),0,.010*sin(t*PI))
			return at+Vector3(0,0,(e[0]-.5)*.011),false)

# Tweed, pulled down in front.
static func flat_cap(m):
	m.shell([[1.722,0.,m.contrast],[1.717,1.,m.contrast],[1.722,1.,m.contrast],[1.728,.9,m.main],[1.732,0.,m.main]],40,func(t,r):
		var a=TAU*t
		var reach=r[1]*pow(maxf(0.,cos(a)),1.4)
		return Vector3(sin(a)*(.112+.010*reach),r[0]-.022*reach,-.006+cos(a)*(.122+.052*reach)))
	m.shell([[1.712,1.,m.contrast],[1.728,1.03,m.main],[1.748,1.15,m.main],[1.772,1.20,m.main],[1.800,1.10,m.main],[1.826,.80,m.main],[1.842,.40,m.main],[1.846,.0001,m.main]],56,func(t,r):
		var a=TAU*t
		var ahead=maxf(0.,cos(a))
		var lift=smoothstep(1.735,1.80,r[0])
		return Vector3(.112*r[1]*sin(a),r[0]-.026*lift*ahead*r[1]+.006*lift*(1.-ahead),.122*r[1]*cos(a)-.006+.024*lift*ahead*minf(1.,r[1])))
	m.ellipse([[1.838,0,.004,.010,.010,m.trim],[1.848,0,.004,.008,.008,m.trim],[1.850,0,.004,.0001,.0001,m.trim]],12)

# A square of cotton, folded across and knotted at the nape.
static func headscarf(m):
	m.shell([[1.690,1.,m.contrast],[1.700,1.03,m.contrast],[1.702,1.04,m.main],[1.735,1.06,m.main],[1.775,1.02,m.main],[1.808,.84,m.main],[1.832,.54,m.main],[1.842,.0001,m.main]],56,func(t,r):
		var a=TAU*t
		var back=.5-.5*cos(a)
		var low=1.-smoothstep(1.69,1.79,r[0])
		var gather=.0035*cos(a*14.)*back*low
		return Vector3((.113*r[1]+gather)*sin(a),r[0]+.030*low*(1.-back)-.060*low*back,(.124*r[1]+gather)*cos(a)-.010-.012*back*low))
	for i in 14:
		# Spots.
		var a=i*2.399
		var y=1.735+.0055*i
		var k=sqrt(maxf(.05,1.-pow((y-1.715)/.135,2.)))
		var c=Vector3(.121*k*sin(a),y,.133*k*cos(a)-.012)
		m.ellipse([[c.y-.008,c.x,c.z,.0001,.0001,m.trim],[c.y,c.x,c.z,.008,.008,m.trim],[c.y+.008,c.x,c.z,.0001,.0001,m.trim]],8)
	m.ellipse([[1.628,0,-.150,.0001,.0001,m.main],[1.636,0,-.150,.016,.012,m.main],[1.652,0,-.150,.016,.012,m.main],[1.660,0,-.150,.0001,.0001,m.main]],12)
	for s in [-1,1]:
		m.shell([[0.,m.main],[.5,m.main],[1.,m.contrast]],4,func(t,e):return Vector3(s*(.006+.040*e[0])+(t-.5)*.040*(.35+e[0]),1.642-.085*e[0],-.156-.012*e[0]),false)

# White top, black band, and as much gold on the peak as the peak will take.
static func captain_cap(m):
	var gold=m.trim
	m.shell([[1.716,0.,m.contrast],[1.711,1.,m.contrast],[1.716,1.,m.contrast],[1.722,.9,m.contrast],[1.726,0.,m.contrast]],40,func(t,r):
		var a=TAU*t
		var reach=r[1]*pow(maxf(0.,cos(a)),1.6)
		return Vector3(sin(a)*(.112+.012*reach),r[0]-.034*reach,-.006+cos(a)*(.122+.058*reach)))
	m.ellipse([[1.708,0,-.006,.113,.124,m.contrast],[1.752,0,-.006,.115,.126,m.contrast],[1.753,0,-.006,.114,.125,gold],[1.757,0,-.006,.114,.125,gold]],48)
	m.shell([[1.757,1.,m.main],[1.774,1.18,m.main],[1.794,1.34,m.main],[1.800,1.35,gold],[1.804,1.34,gold],[1.810,1.28,m.main],[1.828,.9,m.main],[1.842,.45,m.main],[1.845,.0001,m.main]],56,func(t,r):
		var a=TAU*t
		var up=smoothstep(1.757,1.80,r[0])
		return Vector3(.113*r[1]*sin(a),r[0]+.026*up*cos(a)*minf(1.,r[1]),.121*r[1]*cos(a)-.008))
	# Oak leaves on the peak, a cord above it, and the badge.
	for i in 9:
		var a=(i-4)*.17
		var c=Vector3(.120*sin(a),1.702+.013*(1.-cos(a)*.9),cos(a)*.158-.004)
		m.ellipse([[c.y-.004,c.x,c.z,.0001,.0001,gold],[c.y,c.x,c.z,.0085,.0065,gold],[c.y+.004,c.x,c.z,.0001,.0001,gold]],8)
	m.shell([[1.719,gold],[1.727,gold]],24,func(t,e):
		var a=lerpf(-1.25,1.25,t)
		return Vector3(.117*sin(a),e[0],.129*cos(a)-.006),false)
	m.ellipse([[1.732,0,.122,.0001,.0001,gold],[1.738,0,.122,.017,.006,gold],[1.754,0,.122,.022,.008,gold],[1.770,0,.123,.013,.007,gold],[1.779,0,.123,.0001,.0001,gold]],16)
	m.ellipse([[1.742,0,.129,.0001,.0001,m.contrast],[1.752,0,.129,.009,.004,m.contrast],[1.762,0,.129,.0001,.0001,m.contrast]],10)

# --- Legs -------------------------------------------------------------------

# From the knee down, over whatever trousers are painted on above it.
static func bells(m):
	m.part="flare"
	var calf=maxf(1.,1.+m.design.build*.10+m.design.muscle*.06)
	for s in [-1,1]:
		m.side=s
		var rows=[[.050,.099,.140,.026,m.main.darkened(.12)],[.056,.102,.146,.026,m.main],[.105,.101,.139,.018,m.main],[.20,.097,.121,.002,m.main],
			[.30,.091,.106,-.012,m.main],[.40,.082,.092,-.018,m.main],[.49,.072,.080,-.014,m.main],[.56,.064,.070,-.008,m.main],[.60,.052,.056,-.004,m.main]]
		m.shell(rows,36,func(t,r):
			var a=TAU*t
			var fold=.004*cos(a*5.)*(1.-smoothstep(.06,.34,r[0]))
			var x=(r[1]*calf+fold)*sin(a)
			# Room for the other one.
			if x*s<0.:x=-s*minf(absf(x),.096)
			return Vector3(.103*s+x,r[0],r[3]+(r[2]*calf+fold)*cos(a)))

# --- Tops -------------------------------------------------------------------

static func top(m,variant:int):
	var shape:String=m.shape
	var coat:bool=shape=="oilskin"
	var rig:bool=shape=="sailor_blouse"
	var white:=hex("f6f5ee")
	var w=m.hip_width()+(.030 if coat else .012)
	var depth=.196+.029*maxf(0.,m.design.butt)+.017*maxf(0.,m.design.build)+(.016 if coat else 0.)
	var front=.174 if m.design.model=="mara" else .150
	var hem:=.58 if coat else .895 if rig else .925
	var ease:=.014 if coat else .006 if rig else .002
	var rows=[]
	var edge:Color=m.main.darkened(.16) if not coat else m.contrast
	if coat:
		for q in [[hem,1.],[hem+.012,.98],[hem+.014,.98],[lerpf(hem,.96,.35),.72],[lerpf(hem,.96,.68),.40],[.94,.08]]:
			rows.append([q[0],w+.044*q[1],depth+.040*q[1],depth+.046*q[1],0.,edge if q[0]==hem else m.main])
	else:
		for q in [[hem,edge],[hem+.024,edge],[hem+.026,m.main],[.955,m.main]]:rows.append([q[0],w,depth,depth+.004,0.,q[1]])
	rows.append_array([[.984,w-.004,.176+ease,.186+ease,0.,m.main],[1.05,.190+ease,.152+ease,.162+ease,0.,m.main],[1.127,.184+ease,.141+ease,.146+ease,0.,m.main],
		[1.216,.185+ease,.150+ease,.147+ease,0.,m.main],[1.27,.190+ease*.4,front+.005,.148,0.,m.main],[1.325,m.shoulder+.006,front+.007,.147,0.,m.main]])
	if rig:
		rows.append_array([[1.366,m.shoulder+.007,front+.001,.144,.09,m.main],[1.407,m.shoulder+.017,.138,.134,.26,m.main],[1.457,m.shoulder+.026,.116,.112,.46,m.main],
			[1.486,.175,.101,.094,.60,m.main],[1.512,.116,.083,.082,.74,m.main],[1.526,.089,.076,.076,.86,m.main]])
	else:
		rows.append_array([[1.366,m.shoulder+.007,front+.001,.144,0.,m.main],[1.407,m.shoulder+.017,.138,.134,0.,m.main],[1.457,m.shoulder+.026,.116,.112,0.,m.main],
			[1.488,.174,.101,.095,0.,m.main],[1.512,.114,.084,.083,0.,m.main]])
		if coat:rows.append_array([[1.522,.096,.084,.084,0.,m.contrast],[1.556,.092,.086,.080,.10,m.contrast]])
		else:rows.append_array([[1.524,.088,.077,.077,0.,edge],[1.552,.083,.074,.073,0.,edge],[1.562,.084,.075,.074,0.,m.main],[1.566,.078,.069,.068,0.,m.main]])
	var around=func(r,a):
		if r[0]>=.984:return m.torso(r,a)
		var fold=.005*cos(a*8.+.7)*(1.-smoothstep(hem,.95,r[0])) if coat else 0.
		return Vector3((r[1]+fold)*m.rounded(sin(a)),r[0],((r[2] if cos(a)>0 else r[3])+fold)*m.rounded(cos(a))-.009)
	m.shell(rows,64,func(t,r):return around.call(r,lerpf(r[4],TAU-r[4],t)),false)
	var kept:Color=m.trim
	m.trim=white if rig else edge
	m.long_sleeves(m.main,m.contrast if rig or coat else edge)
	m.trim=kept
	m.part="body"
	var row_at=func(y):
		var i=0
		while i<rows.size()-2 and rows[i+1][0]<y:i+=1
		var u=clampf((y-rows[i][0])/maxf(.0001,rows[i+1][0]-rows[i][0]),0.,1.)
		return [y,lerpf(rows[i][1],rows[i+1][1],u),lerpf(rows[i][2],rows[i+1][2],u),lerpf(rows[i][3],rows[i+1][3],u),lerpf(rows[i][4],rows[i+1][4],u)]
	var on=func(y,a,out):return around.call(row_at.call(y),a)+Vector3(sin(a),0,cos(a))*out
	var patch=func(y0,y1,a0,a1,out,c,n=8):
		var list=[]
		var steps=maxi(2,ceili((y1-y0)/.03)+1)
		for i in steps:list.append([lerpf(y0,y1,float(i)/(steps-1)),c])
		m.shell(list,n,func(t,e):return on.call(e[0],lerpf(a0,a1,t),out),false)
	var button=func(y,a,out,size,c):
		var p=on.call(y,a,out)
		m.ellipse([[p.y-size,p.x,p.z,.0001,.0001,c],[p.y-size*.6,p.x,p.z,size,size*.5,c],[p.y+size*.6,p.x,p.z,size,size*.5,c],[p.y+size,p.x,p.z,.0001,.0001,c]],10)
	if rig:
		# The square collar: down the back, over the shoulders and into a point at the front.
		patch.call(1.262,1.522,PI-.92,PI+.92,.013,m.contrast,28)
		for q in [[1.272,1.277],[1.285,1.290],[1.298,1.303]]:patch.call(q[0],q[1],PI-.885,PI+.885,.0155,white,28)
		for s in [-1,1]:
			for a in [.885,.850,.815]:patch.call(1.272+(.885-a)*.36,1.47,PI+s*(a-.012),PI+s*(a+.010),.0155,white,2)
			patch.call(1.452,1.524,s*.50,s*(PI-.90),.013,m.contrast,20)
			var list=[]
			for i in 11:list.append([lerpf(1.338,1.524,i/10.),m.contrast])
			m.shell(list,8,func(t,e):
				var r=row_at.call(e[0])
				return m.torso(r,s*(r[4]-.03+t*(.07+.42*smoothstep(1.34,1.46,e[0]))))+Vector3(0,0,.011+.004*sin(t*PI)),false)
			for k in [.80,.92]:
				var line=[]
				for i in 9:line.append([lerpf(1.350,1.462,i/8.),white])
				m.shell(line,2,func(t,e):
					var r=row_at.call(e[0])
					return m.torso(r,s*(r[4]-.03+(k+.05*(t-.5))*(.07+.42*smoothstep(1.34,1.46,e[0]))))+Vector3(0,0,.0165),false)
			# Neckerchief, knotted, with two ends.
			m.shell([[0.,m.trim],[.4,m.trim],[.8,m.trim],[1.,m.trim]],5,func(t,e):
				var y=1.338-.150*e[0]
				var p=on.call(y,s*(.05+.10*e[0]),.020+.010*sin(e[0]*PI))
				return p+Vector3((t-.5)*(.022+.034*e[0]),.010*s*(t-.5)*e[0],0),false)
		var knot=on.call(1.345,0.,.020)
		m.ellipse([[1.322,0,knot.z,.0001,.0001,m.trim],[1.330,0,knot.z,.020,.013,m.trim],[1.352,0,knot.z,.022,.014,m.trim],[1.362,0,knot.z,.0001,.0001,m.trim]],14)
	elif coat:
		# A flap over the fastenings, clips down it, two big pockets and a loop to hang it up by.
		patch.call(hem+.015,1.506,-.10,.13,.007,m.main.darkened(.05),4)
		for i in 6:
			var y=.70+i*.145
			patch.call(y-.011,y+.011,-.07,.10,.014,m.trim,3)
			button.call(y,.015,.018,.008,m.trim.darkened(.3))
		for s in [-1,1]:
			patch.call(.735,.885,.52*s,1.05*s,.008,m.main.darkened(.04))
			patch.call(.862,.905,.50*s,1.07*s,.012,m.main.darkened(.10))
			button.call(.876,.785*s,.015,.007,m.trim)
			patch.call(1.392,1.402,.35*s,1.2*s,.005,m.main.darkened(.12),10)
	else:
		# A pattern across the chest, every village its own.
		patch.call(1.268,1.274,-PI,PI,.004,edge,56)
		patch.call(1.400,1.406,-PI,PI,.004,edge,56)
		for i in 26:
			var a=TAU*i/26.
			for s in [-1,1]:
				m.shell([[1.280,edge],[1.337,edge],[1.394,edge]],2,func(t,e):
					var u=(e[0]-1.28)/.114
					return on.call(e[0],a+s*(.10-absf(u-.5)*.20)+(t-.5)*.022,.004),false)
