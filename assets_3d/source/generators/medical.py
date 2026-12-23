"""Original clinic and operating theatre equipment for Wayward and forks. Metres, +Z faces the room."""
import base64
import io
import math
from PIL import Image,ImageDraw,ImageFont
from kit_recipe import asset,part,parts,place,stem,turned

WHITE='eef2f0'
CREAM='e6e4da'
STEEL='b4bcc0'
CHROME='cfd6d9'
DARK='2b333b'
RUBBER='3b4248'
SEA='77b7af'
JADE='21625f'
TEAL='3f8f93'
SCRUB='4f9c97'
DRAPE='5fa9a6'
YELLOW='f0c531'
RED='c8473d'
BLUE='4f80a7'
GLASS='c9dfe3'
KIT='equipment/medical'
PROP='props/medical'
TAGS='indoor spa medical treatment hospital clinic surgery theatre doctor nurse '
SIDES=(-1,1)


def pad(x,y,z,w,h,d,c,rough=None):
    part(x,y,z,w,h,d,c,'padded')
    if rough is not None:parts[-1].append(rough)


def box(x,y,z,w,h,d,c,rough=None):
    part(x,y,z,w,h,d,c)
    if rough is not None:parts[-1].append(rough)


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')


def ball(x,y,z,d,c):
    part(x,y-d/2,z,d,d,d,c,'ball')


def tube(points,radius,colour):
    for a,b in zip(points,points[1:]):
        stem(a,b,radius,colour)
        ball(*b,radius*2,colour)


def curve(a,b,c,n=8):
    """Points along a hanging line from a to c, pulled towards b."""
    return [tuple((1-t)**2*p+2*t*(1-t)*q+t*t*r for p,q,r in zip(a,b,c)) for t in (i/n for i in range(n+1))]


def castors(w,d,r=.045):
    for a in SIDES:
        for b in SIDES:
            x,z=a*w,b*d
            stem((x-.014,r,z),(x+.014,r,z),r,DARK)
            stem((x-.016,r,z),(x+.016,r,z),r*.42,STEEL)
            disc(x,r*1.5,z,.032,r*1.2,STEEL)


def star(x,z,reach,r=.032,n=5,y=.095):
    for i in range(n):
        a=i*math.tau/n+.31
        dx,dz=reach*math.sin(a),reach*math.cos(a)
        stem((x,y,z),(x+dx,r*2+.012,z+dz),.013,STEEL)
        stem((x+dx-.011,r,z+dz),(x+dx+.011,r,z+dz),r,DARK)


# ---- instruments. Handles lie along Z with the working end towards -Z.
def scalpel():
    pad(0,.001,.012,.0095,.005,.118,CHROME,.3)
    for i in range(5):box(0,.0058,.030+i*.009,.0085,.0006,.003,'8f999e')
    box(0,.0026,-.057,.0045,.002,.022,STEEL,.3)
    box(.0008,.0028,-.076,.0082,.0011,.027,'dfe6e8',.2)
    parts.append(['box','dfe6e8',-.0002,.00335,-.0915,.0062,.0011,.0095,38,.2])


def jaws(length,colour=CHROME,spread=5,ring=.0115,needle=False):
    """Ring-handled clamp: forceps or a needle holder."""
    for s in SIDES:
        first=len(parts)
        stem((-.0022*s,.0045,0),(-.0012*s,.0045,-length*.36),.0026,colour)
        stem((.0022*s,.0045,0),(.0135*s,.0045,length*.52),.0024,colour)
        c=lambda q:((.0135+ring*.55)*s+ring*math.cos(q),.0045,length*.52+ring*.7+ring*math.sin(q))
        for j in range(12):stem(c(j*math.tau/12),c((j+1)*math.tau/12),.0022,colour)
        place(first,(0,0,0),turned(0,spread*s,0))
    disc(0,.0016,0,.0085,.0058,STEEL)
    if needle:
        g=lambda q:(.011*math.cos(q),.0045,-length*.36-.004-.011*math.sin(q))
        for j in range(8):stem(g(math.pi*j/8),g(math.pi*(j+1)/8),.0008,'eef3f4')


def syringe(filled):
    first=len(parts)
    stem((0,.009,-.035),(0,.009,.035),.0075,GLASS)
    if filled:stem((0,.009,-.034),(0,.009,.012),.0062,'a7d5d2')
    stem((0,.009,.012 if filled else -.028),(0,.009,.016 if filled else -.024),.0066,RUBBER)
    stem((0,.009,.016 if filled else -.024),(0,.009,.066 if filled else .044),.0024,WHITE)
    z=.066 if filled else .044
    stem((0,.009,z),(0,.009,z+.002),.0085,WHITE)
    pad(0,.0075,.036,.030,.003,.004,WHITE)
    stem((0,.009,-.035),(0,.009,-.042),.003,WHITE)
    stem((0,.009,-.042),(0,.009,-.072),.0006,STEEL)
    for i in range(6):box(0,.0164,-.026+i*.009,.006 if i%2 else .009,.0004,.0008,DARK)


def mask():
    """Anaesthetic mask, rim at +Z towards the face, hose fitting at -Z."""
    parts.append(['loft','bcd3d6',0,0,0,1,1,1,0,.3,0,90,dict(n=28,toe=.2,rows=[
        [-.026,0,.004,.047,.058,'59656b'],[-.012,0,.004,.050,.061,'6b787e'],[-.006,0,.004,.044,.054,GLASS],[.012,0,.002,.036,.043,GLASS],[.030,0,0,.022,.026,'b7ced2'],[.038,0,0,.014,.014,WHITE]])])
    stem((0,0,-.036),(0,0,-.062),.0135,WHITE)
    stem((0,0,-.058),(0,0,-.066),.016,TEAL)


def stethoscope(v):
    """Coiled on its side for a pocket, table or hand."""
    c={'Black':RUBBER,'Navy':'2f4266','Burgundy':'7d2b3d'}[v]
    ring=lambda q:(.062*math.sin(q),.007,.062*math.cos(q)-.02)
    pts=[ring(.35+i*(math.tau-.9)/18) for i in range(19)]
    tube(pts,.0045,c)
    end=pts[-1]
    tube([end,(-.012,.008,.066),(-.004,.008,.094)],.0045,c)
    for s in SIDES:
        tube([(-.004,.008,.094),(-.004+.024*s,.008,.118),(-.004+.034*s,.008,.150),(-.004+.022*s,.008,.176)],.0026,CHROME)
        ball(-.004+.020*s,.008,.180,.011,RUBBER)
    x,_,z=pts[0]
    stem((x,.007,z),(x+.012,.008,z+.022),.004,CHROME)
    disc(x+.016,.001,z+.036,.040,.010,CHROME)
    disc(x+.016,.011,z+.036,.034,.002,WHITE)


def chart(v,s):
    pad(0,0,0,.235,.005,.325,{'Oak':'a8794c','Steel':STEEL}[v])
    box(0,.005,.006,.212,.0022,.285,'f7f6f0')
    pad(0,.006,-.140,.105,.012,.026,STEEL)
    stem((-.028,.016,-.132),(.028,.016,-.132),.004,CHROME)
    box(0,.0073,-.104,.19,.0004,.012,TEAL)
    for i in range(9):box(-.020+.012*(i%3),.0073,-.080+i*.012,.14-.024*(i%3),.0004,.0022,'8c969b')
    trace=[(-.09,0),(-.06,0),(-.05,-.006),(-.04,0),(-.03,.004),(-.022,-.028),(-.013,.010),(-.004,0),(.012,-.008),(.026,0),(.056,0),(.064,-.026),(.072,.008),(.09,0)]
    for (x0,z0),(x1,z1) in zip(trace,trace[1:]):stem((x0,.0074,.078+z0),(x1,.0074,.078+z1),.0009,RED)
    stem((.098,.010,-.09),(.098,.010,.045),.0038,BLUE)


def dish(v,s):
    """Kidney dish, its hollow side towards +Z."""
    n=18
    for level,(k,y,h,c) in enumerate(((1.,.004,.038,CHROME),)):
        for i in range(n):
            def p(t):
                a=t*math.tau/n
                r=.112 if math.sin(a)<0 else .112-.040*math.sin(a)**2
                return (r*math.cos(a),(.058*math.sin(a) if math.sin(a)<0 else .030*math.sin(a))-.004*math.cos(2*a))
            (x0,z0),(x1,z1)=p(i),p(i+1)
            yaw=math.degrees(math.atan2(-(z1-z0),x1-x0))
            box((x0+x1)/2,y,(z0+z1)/2,math.dist((x0,z0),(x1,z1))+.004,h,.003,c,.3)
            parts[-1][8]=round(yaw,3)
            stem((x0,y+h,z0),(x1,y+h,z1),.0026,CHROME)
    for x,w,d,z in ((0,.142,.062,-.016),(-.080,.044,.030,-.006),(.080,.044,.030,-.006)):pad(x,.001,z,w,.004,d,STEEL,.35)
    if s=='Swabs':
        for i,(x,z) in enumerate(((-.05,-.018),(-.008,-.024),(.036,-.014),(.012,-.006),(-.030,-.004))):ball(x,.018+.004*(i%2),z,.028,'fbfbf7')


# ---- the operating table. The patient lies on their back with the head at -Z.
TOP=.80
TRAY=(.33,1.075,.60)


def lay(first,x,y,z,yaw):place(first,(x,y,z),turned(0,yaw,0))


def tray_set(x,y,z,w=.40,d=.30,taken=(),yaw=0):
    """A lipped tray lined with cloth, with everything for a small operation."""
    f0=len(parts)
    pad(0,0,0,w,.012,d,CHROME,.3)
    for s in SIDES:
        stem((-w/2+.01,.016,s*(d/2-.004)),(w/2-.01,.016,s*(d/2-.004)),.005,CHROME)
        stem((s*(w/2-.004),.016,-d/2+.01),(s*(w/2-.004),.016,d/2-.01),.005,CHROME)
    box(0,.012,0,w-.03,.003,d-.03,DRAPE)
    y0=.0155
    for name,px,pz,make in (('scalpel',.13,.01,scalpel),('forceps',.075,.0,lambda:jaws(.15)),('needle_holder',.02,.0,lambda:jaws(.14,needle=True))):
        if name in taken:continue
        f=len(parts);make();lay(f,px,y0,pz,0)
    for i in range(2):
        f=len(parts);jaws(.12,spread=3);lay(f,-.035-i*.034,y0,.012,0)
    for i in range(3):pad(-.135,y0+i*.008,-.055,.075,.008,.075,'fbfbf7')
    for i in range(3):ball(-.150+.026*i,y0+.012,.050+.012*(i%2),.024,'fbfbf7')
    place(f0,(x,y,z),turned(0,yaw,0))


def theatre_table(v,s):
    # Weighted base, telescopic column and side rails.
    pad(0,.035,.06,.46,.10,1.02,WHITE)
    box(0,.03,.06,.48,.03,1.04,RUBBER)
    castors(.19,.0,.036)
    for z in (-.40,.52):
        for a in SIDES:disc(a*.19,0,z,.05,.036,DARK)
    pad(0,.13,.06,.30,.16,.40,STEEL)
    for i in range(5):pad(0,.28+i*.066,.06,.27-.012*i,.062,.36-.012*i,RUBBER)
    pad(0,.60,.06,.40,.075,.62,STEEL)
    for a in SIDES:
        box(a*.262,.688,.05,.012,.030,1.70,CHROME,.3)
        for z in (-.62,-.10,.42,.82):box(a*.245,.692,z,.030,.022,.030,STEEL)
        stem((a*.10,.10,-.44),(a*.10,.075,-.55),.012,STEEL)
        pad(a*.10,.055,-.58,.075,.026,.085,RUBBER)
    # Jointed top: head, back, seat and legs, each with its own cushion.
    for z0,z1 in ((-.945,-.585),(-.575,.02),(.03,.50),(.51,1.03)):
        w=.42 if z0<-.9 else .50
        box(0,.675,(z0+z1)/2,w,.028,z1-z0-.01,CHROME,.35)
        pad(0,.703,(z0+z1)/2,w+.02,TOP-.703,z1-z0,'31474f')
    pad(0,TOP,-.74,.30,.042,.22,'e9efec')
    # Post, arm and tray over the patient's legs on the assistant's side.
    x,y,z=TRAY
    box(.285,.66,z+.17,.05,.08,.06,STEEL)
    stem((.315,.62,z+.17),(.315,y-.035,z+.17),.014,CHROME)
    disc(.315,.80,z+.17,.044,.05,RUBBER)
    tube([(.315,y-.03,z+.17),(.315,y-.012,z+.10)],.012,CHROME)
    taken={'Ready':(),'In use':('scalpel','forceps','needle_holder')}[s]
    tray_set(x,y-.012,z,taken=taken,yaw=90)
    # A hook at the head for the anaesthetic mask and its hose.
    stem((-.262,.70,-.86),(-.30,.70,-.86),.010,STEEL)
    stem((-.30,.60,-.86),(-.30,.93,-.86),.010,CHROME)
    stem((-.30,.93,-.86),(-.30,.93,-.90),.008,CHROME)
    disc(-.30,.905,-.90,.022,.05,RUBBER)
    cover=dict(lining='8cc4c0',band='e6efec',stripe=[0,0,0,0],thick=.010,puff=0,foot=.20,fold=[1.06,0,.16,0],arms=True,
        site=[-.075,.385,.150,.120],inside='c78f63')
    z0,z1,drop=-.42,1.03,.30
    parts.append(['quilt',DRAPE,0,round(TOP+.010-(drop+.010)/2,5),round((z0+z1)/2,5),.54,round(drop+.010,5),round(z1-z0,5),0,.93,0,0,cover])
    if s=='Ready':
        f=len(parts);mask();place(f,MASK_AT,MASK_TURN)


# Where the mask hangs, shared with the animation.
MASK_AT=(-.30,.865,-.90)
MASK_TURN=turned(90,0,0)


# ---- patient monitor on its trolley
CELL=(256,176)
try:FONT=lambda n:ImageFont.truetype('DejaVuSans-Bold.ttf',n)
except OSError:FONT=lambda n:ImageFont.load_default(n)


def beat(t):
    """One heartbeat of an ECG lead, t from 0 to 1."""
    g=lambda c,w,h:h*math.exp(-((t-c)/w)**2)
    return g(.18,.030,.13)-g(.285,.010,.12)+g(.31,.012,1.)-g(.337,.012,.26)+g(.52,.050,.24)


def screen(kind):
    """Eight pictures of one sweep. The pen restarts from the left on every loop."""
    S=3
    sheet=Image.new('RGB',(CELL[0]*4,CELL[1]*2))
    rate={'On':(2,'72','118/76','98'),'Racing':(4,'148','92/54','93'),'Flatline':(0,'0','--/--','--')}[kind]
    beats,pulse,pressure,oxygen=rate
    for n in range(8):
        im=Image.new('RGB',(CELL[0]*S,CELL[1]*S),'#0a1216');d=ImageDraw.Draw(im)
        for x in range(0,188,12):d.line([(x*S,0),(x*S,CELL[1]*S)],fill='#10242a',width=S)
        for y in range(0,176,12):d.line([(0,y*S),(188*S,y*S)],fill='#10242a',width=S)
        pen=(n+1)/8
        def trace(y,h,f,c):
            for part_ in ((0,pen),(min(1,pen+.05),1.)):
                pts=[(4+180*u,y-h*f(u)) for u in (part_[0]+(part_[1]-part_[0])*i/160 for i in range(161))]
                if part_[1]-part_[0]>.01:d.line([(x*S,q*S) for x,q in pts],fill=c,width=int(2.2*S),joint='curve')
            d.ellipse([(2+180*pen)*S,(y-h*f(pen)-3)*S,(8+180*pen)*S,(y-h*f(pen)+3)*S],fill='#ffffff')
        trace(66,44,lambda u:beat(u*beats%1) if beats else .012*math.sin(u*31),'#58ef7c')
        trace(116,26,lambda u:max(0,math.sin((u*beats%1)*math.pi*1.25))**1.4 if beats else .01*math.sin(u*23),'#55c8f5')
        trace(158,18,lambda u:.5+.5*math.sin(u*math.tau-1.2) if beats else .02,'#f3df62')
        d.rectangle([190*S,0,CELL[0]*S,CELL[1]*S],fill='#0d181d')
        T=lambda x,y,t,s,c:d.text((x*S,y*S),t,font=FONT(s*S),fill=c)
        alarm=kind!='On' and n%4<2
        if alarm:d.rectangle([190*S,0,CELL[0]*S,58*S],fill='#b32620')
        T(195,5,'HR',9,'#ffffff' if alarm else '#58ef7c');T(195,18,pulse,24,'#ffffff' if alarm else '#58ef7c')
        T(195,63,'NIBP',8,'#d6dde0');T(195,75,pressure,12,'#d6dde0')
        T(195,97,'SpO2',8,'#55c8f5');T(195,108,oxygen,20,'#55c8f5')
        T(195,138,'RESP',8,'#f3df62');T(195,149,{'On':'14','Racing':'26','Flatline':'0'}[kind],18,'#f3df62')
        sheet.paste(im.resize(CELL,Image.Resampling.LANCZOS),(n%4*CELL[0],n//4*CELL[1]))
    out=io.BytesIO()
    sheet.save(out,'JPEG',quality=72)
    return base64.b64encode(out.getvalue()).decode()


def monitor(v,s):
    castors(.215,.19)
    for a in SIDES:
        pad(a*.215,.085,0,.045,.035,.44,CREAM)
        for b in SIDES:disc(a*.215,.11,b*.17,.024,.80,CHROME)
        stem((a*.215,.955,-.17),(a*.215,.955,.17),.012,CHROME)
        for b in SIDES:stem((a*.215,.905,b*.17),(a*.215,.955,b*.17),.012,CHROME)
    for y in (.145,.46,.865):
        pad(0,y,0,.47,.028,.40,CREAM)
        stem((-.21,y+.036,.195),(.21,y+.036,.195),.006,CHROME)
    # Monitor, tilted a little towards the bedside.
    f=len(parts)
    pad(0,0,0,.40,.30,.24,CREAM,.45)
    pad(0,.028,.118,.375,.262,.016,'39454c',.5)
    if s=='Off':box(-.022,.066,.1262,.300,.208,.002,'141b1f',.15)
    else:parts.append(['broadcast','0a1216',-.022,.170,.1275,.300,.208,.001,0,.5,0,0,dict(cells=[4,2],rate=8.)])
    for i in range(5):pad(.158,.088+i*.036,.1265,.026,.018,.008,[SEA,WHITE,WHITE,YELLOW,RED][i])
    disc(-.150,.038,.128,.012,.006,DARK)
    part(-.120,.040,.1262,.008,.008,.004,'58ef7c' if s=='On' else ('ef4a3f' if s!='Off' else '4a5358'),'bulb')
    pad(0,.295,-.02,.17,.022,.05,CREAM)
    for a in SIDES:stem((a*.07,.29,-.02),(a*.07,.325,-.02),.008,DARK)
    stem((-.07,.325,-.02),(.07,.325,-.02),.010,DARK)
    if s in('Racing','Flatline'):part(0,.317,.06,.07,.026,.045,'ef4a3f','bulb')
    else:pad(0,.300,.06,.07,.022,.045,'7a3b37')
    place(f,(0,.893,-.03))
    # Defibrillator with its two paddles, then paper and gel below.
    pad(0,.488,-.01,.39,.185,.30,'d8dcd4',.5)
    pad(-.075,.515,.145,.20,.125,.014,'39454c')
    box(-.075,.535,.153,.165,.085,.002,'20343a',.2)
    for i in range(3):disc(.105+.036*i,.640,.10,.022,.034,[YELLOW,WHITE,RED][i])
    for a in SIDES:
        pad(a*.095,.673,-.01,.090,.022,.100,DARK)
        pad(a*.095,.693,-.01,.034,.040,.095,DARK)
        disc(a*.095,.732,.024,.014,.005,RED)
        for q in range(1):tube(curve((a*.095,.705,-.055),(a*.20,.62,-.21),(a*.12,.54,-.165)),.005,RUBBER)
    pad(-.10,.173,.02,.20,.09,.26,WHITE)
    box(-.10,.200,.1505,.16,.035,.002,SEA)
    for i in range(3):disc(.055+i*.056,.173,.06,.046,.125,[BLUE,WHITE,'e8a54f'][i]);disc(.055+i*.056,.298,.06,.024,.020,DARK)
    # Leads loop down to a hook, with coloured electrode clips.
    for i,c in enumerate((RED,YELLOW,'5a9e53',WHITE)):
        tube(curve((-.170,.965+.012*i,.09-.02*i),(-.36-.02*i,.50+.05*i,.10),(-.232,.80,.03+.035*i),10),.0035,RUBBER)
        ball(-.232,.795,.03+.035*i,.016,c)
    disc(-.236,.80,.08,.020,.02,CHROME)


# ---- drip stand
def drip(v,s):
    star(0,0,.27)
    disc(0,.07,0,.075,.05,STEEL)
    disc(0,.10,0,.030,1.05,CHROME)
    disc(0,1.13,0,.046,.055,RUBBER)
    stem((.018,1.157,0),(.05,1.157,0),.007,RUBBER)
    disc(0,1.15,0,.020,.86,CHROME)
    for a in SIDES:
        tube([(0,2.0,0),(a*.10,2.0,0),(a*.125,1.975,0),(a*.150,1.985,0),(a*.155,2.005,0)],.006,CHROME)
    c,label={'Saline':(GLASS,TEAL),'Glucose':('ecdfae','d08a2e'),'Blood':('8d2027',RED)}[v]
    x=.125
    level={'Full':1.,'Half':.5,'Empty':.06}[s]
    stem((x,1.972,0),(x,1.945,0),.004,CHROME)
    bag=[[.0,.018,.012],[.02,.055,.022],[.05,.062,.030],[.12,.062,.030],[.17,.061,.024],[.21,.056,.014],[.235,.030,.008]]
    top=.19*level
    def tint(y):return c if y<=top else 'edf4f4'
    rows=[]
    for y,w,d in bag:
        rows.append([1.715+y,x,0,w,d,tint(y)])
    if level<1:rows=[r for r in rows if r[0]-1.715<=top]+[[1.715+top,x,0,.0618,.027,c],[1.717+top,x,0,.0618,.026,'edf4f4']]+[r for r in rows if r[0]-1.715>top]
    parts.append(['loft',c,0,0,0,1,1,1,0,.25,0,0,dict(rows=[[round(q,5) if not isinstance(q,str) else q for q in r] for r in rows],n=24)])
    box(x,1.785,.0305,.075,.070,.002,'f7f7f2')
    box(x,1.838,.032,.066,.010,.001,label)
    for i in range(3):box(x-.006*i,1.823-i*.011,.032,.054-.012*i,.003,.001,'87949a')
    # Chamber, tube, roller clamp and the coil waiting on its clip.
    disc(x,1.690,0,.010,.027,WHITE)
    disc(x,1.625,0,.022,.066,'e2eeef')
    disc(x,1.627,0,.018,.022*(1 if level>.1 else .3),c)
    tube(curve((x,1.627,0),(x+.02,1.35,.02),(x+.01,1.255,.012),6),.0028,'dfeaeb')
    pad(x+.010,1.200,.012,.020,.055,.016,WHITE)
    stem((x+.001,1.232,.022),(x+.019,1.232,.022),.007,BLUE)
    tube(curve((x+.010,1.205,.012),(x+.16,.62,.03),(.035,1.03,.03),14),.0028,'dfeaeb')
    pad(.028,1.022,.022,.03,.018,.026,TEAL)
    stem((.035,1.03,.03),(.035,.985,.038),.0035,'e8a54f')


# ---- mobile theatre light. The dish hangs over +Z.
def light(v,s):
    pad(0,.05,-.10,.50,.05,.13,WHITE)
    for a in SIDES:
        pad(a*.21,.05,.10,.07,.045,.50,WHITE)
        for z in (-.13,.31):
            stem((a*.21-.014,.032,z),(a*.21+.014,.032,z),.032,DARK)
    pad(0,.09,-.10,.17,.22,.13,WHITE)
    pad(0,.22,-.033,.06,.05,.006,SEA)
    disc(0,.30,-.10,.044,1.62,CHROME)
    disc(0,1.36,-.10,.06,.06,RUBBER)
    # Switch box at hand height, on the side away from the table.
    pad(0,1.10,-.140,.075,.13,.05,WHITE)
    box(0,1.14,-.1665,.026,.044,.004,DARK)
    part(0,1.145 if s!='On' else 1.162,-.1695,.018,.017,.004,'ffd95e' if s=='On' else '6b757a','bulb' if s=='On' else 'box')
    part(.024,1.205,-.166,.008,.008,.004,'58ef7c' if s=='On' else 'c8473d','bulb')
    disc(0,1.90,-.10,.075,.10,WHITE)
    tube([(0,1.955,-.10),(0,2.12,.32),(0,2.10,.62)],.018,WHITE)
    ball(0,2.12,.32,.062,STEEL)
    disc(0,1.99,.62,.040,.11,STEEL)
    f=len(parts)
    disc(0,.030,0,.20,.05,WHITE)
    parts.append(['loft',WHITE,0,0,0,1,1,1,0,.4,0,0,dict(n=40,rows=[[-.034,0,0,.292,.292,'d5dcdb'],[-.026,0,0,.300,.300,WHITE],[0,0,0,.296,.296,WHITE],[.024,0,0,.24,.24,WHITE],[.040,0,0,.11,.11,WHITE]])])
    lit=s=='On'
    for i in range(7):
        a=i*math.tau/6
        x,z=(0,0) if i==6 else (.172*math.sin(a),.172*math.cos(a))
        disc(x,-.041,z,.142,.010,CHROME)
        part(x,-.047,z,.122,.012,.122,'fff6d8' if lit else 'aebcc0','bulb' if lit else 'round')
    stem((0,-.045,0),(0,-.150,0),.013,RUBBER)
    ball(0,-.155,0,.034,'5f6b71')
    place(f,(0,1.965,.62),turned(0,0,0))


# ---- anaesthetic machine
def gases(v,s):
    castors(.28,.22,.055)
    pad(0,.11,0,.64,.05,.52,CREAM)
    for a in SIDES:pad(a*.30,.16,-.17,.045,1.16,.10,CREAM)
    pad(0,.16,-.20,.60,.86,.05,'d5d8d0')
    for i in range(3):
        pad(.075,.18+i*.155,.04,.42,.145,.40,WHITE)
        pad(.075,.255+i*.155,.243,.16,.018,.014,STEEL)
    pad(0,.655,.02,.66,.035,.50,CHROME,.35)
    # Flowmeters, vaporisers and gauges on the upper bridge.
    pad(0,1.03,-.16,.64,.32,.12,WHITE)
    for i,c in enumerate(('3f9b60','4f80a7','3a4248')):
        x=-.235+i*.062
        box(x,1.085,-.097,.022,.20,.008,'dcebec',.15)
        box(x,1.085,-.092,.007,.20,.002,c)
        ball(x,1.14+.045*i,-.090,.013,'e2574a')
        disc(x,1.045,-.078,.026,.022,c)
    for i,c in enumerate(('7a4d99','e3a035')):
        x=.03+i*.105
        disc(x,.86,-.10,.080,.12,WHITE);disc(x,.98,-.10,.084,.045,c);disc(x,1.025,-.10,.030,.014,DARK)
    for i in range(2):
        f=len(parts);disc(0,0,0,.085,.014,CHROME);disc(0,.014,0,.074,.002,'f7f7f2')
        box(0,.0165,-.012,.003,.001,.030,RED);place(f,(.195 if i else .10,1.225,-.099),turned(90,0,0))
    pad(0,1.35,-.13,.66,.03,.22,CREAM)
    # Bellows under a clear dome.
    disc(-.215,.69,.08,.19,.02,DARK)
    for i in range(6):disc(-.215,.71+i*.026,.08,.128 if i%2 else .146,.026,RUBBER)
    for i in range(12):
        a=i*math.tau/12
        box(-.215+.082*math.sin(a),.71,.08+.082*math.cos(a),.006,.20,.003,'dcebec',.15);parts[-1][8]=round(math.degrees(a),3)
    disc(-.215,.91,.08,.176,.012,GLASS)
    # Corrugated hoses to a wye piece, parked on the arm.
    for k,x0 in enumerate((.10,.17)):
        pts=curve((x0,.70,.20),(.48+.06*k,.60,.34),(.345,1.06,.13+.03*k),16)
        for i,(a,b) in enumerate(zip(pts,pts[1:])):stem(a,b,.0155 if i%2 else .0125,'8fb4bb')
        disc(x0,.69,.20,.04,.03,DARK)
    stem((.322,1.08,-.10),(.345,1.08,.16),.010,CHROME)
    ball(.345,1.07,.155,.045,WHITE)
    # Oxygen and nitrous oxide cylinders on the back.
    for a,c in ((-1,'3b8f5a'),(1,'3f6fae')):
        disc(a*.13,.17,-.305,.115,.60,c)
        part(a*.13,.715,-.305,.115,.11,.115,c,'ball')
        disc(a*.13,.82,-.305,.030,.06,CHROME)
        pad(a*.13,.862,-.305,.075,.018,.020,DARK)
        box(a*.13,.50,-.262,.124,.022,.10,STEEL)


def cylinder(v,s):
    c={'Oxygen':'3b8f5a','Nitrous oxide':'3f6fae'}[v]
    for a in SIDES:stem((a*.10,.075,-.055),(a*.13,.075,-.055),.075,DARK);stem((a*.098,.075,-.055),(a*.134,.075,-.055),.030,STEEL)
    pad(0,.03,.02,.22,.018,.17,STEEL)
    disc(0,.048,.02,.170,.80,c)
    part(0,.765,.02,.170,.17,.170,c,'ball')
    disc(0,.70,.02,.1715,.05,WHITE)
    disc(0,.925,.02,.034,.055,CHROME)
    pad(0,.965,.02,.085,.020,.024,DARK)
    f=len(parts);disc(0,0,0,.058,.016,CHROME);disc(0,.016,0,.048,.002,WHITE);box(0,.018,-.008,.003,.001,.020,RED);place(f,(0,.95,.045),turned(90,0,0))
    for a in SIDES:tube([(a*.095,.06,-.075),(a*.095,1.02,-.075),(a*.095,1.10,-.13)],.011,STEEL)
    stem((-.095,1.10,-.13),(.095,1.10,-.13),.014,RUBBER)
    for y in (.28,.62):
        for a in SIDES:box(a*.088,y,-.02,.010,.03,.12,STEEL)
        box(0,y,.108,.12,.03,.006,STEEL)
    tube(curve((.020,.945,.03),(.20,.80,.12),(.100,.56,.075),9),.006,'cfe3e4')


def mayo(v,s):
    pad(0,.045,-.17,.46,.028,.045,CHROME,.35)
    for a in SIDES:
        pad(a*.20,.045,.02,.042,.028,.40,CHROME,.35)
        for z in (-.17,.20):stem((a*.20-.012,.024,z),(a*.20+.012,.024,z),.024,DARK)
    disc(0,.07,-.17,.036,.80,CHROME)
    disc(0,.52,-.17,.052,.05,RUBBER)
    tube([(0,.86,-.17),(0,.90,-.13),(0,.90,.05)],.014,CHROME)
    y=.905
    if s=='Laid out':tray_set(0,y,.02,.56,.38)
    else:
        pad(0,y,.02,.56,.012,.38,CHROME,.3)
        for q in SIDES:
            stem((-.27,y+.016,.02+q*.186),(.27,y+.016,.02+q*.186),.005,CHROME)
            stem((q*.276,y+.016,-.16),(q*.276,y+.016,.20),.005,CHROME)
        if s=='Covered':
            pad(0,y+.010,.02,.57,.030,.39,DRAPE)
            for a in SIDES:
                box(a*.287,y-.11,.02,.006,.135,.385,DRAPE);box(0,y-.11,.02+a*.196,.565,.135,.006,DRAPE)


def stool(v,s):
    c={'Black':DARK,'Sea green':SCRUB}[v]
    star(0,0,.235)
    disc(0,.07,0,.055,.34,CHROME)
    disc(0,.385,0,.12,.03,DARK)
    disc(0,.41,0,.33,.02,CHROME)
    part(0,.425,0,.36,.055,.36,c,'round')
    part(0,.455,0,.352,.05,.352,c,'ball')
    ring=[(.17*math.sin(i*math.tau/20),.21,.17*math.cos(i*math.tau/20)) for i in range(21)]
    for a,b in zip(ring,ring[1:]):stem(a,b,.008,CHROME)
    for i in range(3):
        a=i*math.tau/3;stem((0,.21,0),(.17*math.sin(a),.21,.17*math.cos(a)),.006,CHROME)


def bin_(v,s):
    c,lid={'Clinical':(YELLOW,'e0b11f'),'General':(WHITE,'cfd8d5')}[v]
    pad(0,.012,0,.34,.52,.31,c)
    box(0,0,0,.33,.02,.30,DARK)
    first=len(parts)
    pad(0,0,.155,.352,.045,.322,lid)
    place(first,(0,.532,-.155),turned(-68 if s=='Open' else 0,0,0))
    if s=='Open':pad(0,.50,0,.29,.022,.26,'33383c')
    pad(0,.02,.175,.12,.018,.055,STEEL)
    box(0,.27,.156,.15,.15,.002,'f7f5e6' if v=='Clinical' else SEA)
    if v=='Clinical':
        # Three open rings around a dot.
        for k in range(3):
            q=k*math.tau/3+math.pi/2
            cx,cy=.026*math.cos(q),.345+.026*math.sin(q)
            for i in range(10):
                a0,a1=q-2.4+i*.48,q-2.4+(i+1)*.48
                stem((cx+.024*math.cos(a0),cy+.024*math.sin(a0),.158),(cx+.024*math.cos(a1),cy+.024*math.sin(a1),.158),.0045,DARK)
        stem((0,.345,.156),(0,.345,.160),.009,DARK)
    else:
        for i in range(3):box(0,.31+i*.026,.158,.09,.008,.001,WHITE)


def sharps(v,s):
    pad(0,0,0,.150,.165,.115,YELLOW)
    pad(0,.160,0,.158,.030,.122,RED)
    disc(0,.188,0,.070,.012,RED);disc(0,.199,0,.050,.002,DARK)
    tube([(-.055,.185,0),(-.045,.232,0),(.045,.232,0),(.055,.185,0)],.005,RED)
    box(0,.055,.058,.095,.070,.002,'f7f5e6')
    for i in range(3):box(0,.070+i*.016,.0595,.070-.012*i,.004,.001,DARK)


def dispenser(v,s):
    """Gloves in three sizes, masks and caps in a wall rack."""
    box(0,0,.006,.86,.36,.012,CHROME,.4)
    for i,(c,l) in enumerate(((SEA,'S'),(BLUE,'M'),('8f79b5','L'))):
        x=-.29+i*.20
        pad(x,.03,.062,.180,.115,.098,WHITE);box(x,.045,.112,.150,.022,.002,c)
        pad(x,.090,.1105,.075,.032,.004,DARK)
        pad(x,.078,.122,.052,.040,.020,'8fb7dd')
        pad(x+.012,.062,.124,.018,.034,.014,'8fb7dd')
    for i,c in enumerate((SCRUB,'a9cfe6')):
        x=-.21+i*.32
        pad(x,.20,.062,.27,.115,.098,WHITE);box(x,.215,.112,.23,.022,.002,c)
        pad(x,.257,.1105,.13,.034,.004,DARK);pad(x,.236,.120,.10,.036,.020,c)
    disc(.355,.045,.060,.080,.20,GLASS);disc(.355,.048,.060,.070,.14,TEAL)
    pad(.355,.245,.065,.10,.045,.10,WHITE);pad(.355,.235,.122,.045,.022,.040,STEEL)


def radiograph():
    im=Image.new('RGB',(512,384),'#0c1622');d=ImageDraw.Draw(im,'RGBA')
    from PIL import ImageFilter
    # Two films: a front view of the ribs and a hand.
    def glow(shape,w):
        layer=Image.new('L',im.size,0);e=ImageDraw.Draw(layer);shape(e);layer=layer.filter(ImageFilter.GaussianBlur(w));im.paste(Image.new('RGB',im.size,'#bfe0ee'),(0,0),layer)
    def chest(e):
        e.rectangle([124,28,142,356],fill=170)
        for y in range(34,352,20):e.rectangle([118,y,148,y+12],fill=205)
        for i in range(9):
            for s in SIDES:
                w=62+min(i,5)*7
                pts=[(133+s*w*math.sin(t*.314),54+i*28+30*(1-math.cos(t*.314))-10*t/5) for t in range(9)]
                e.line(pts,fill=128,width=7,joint='curve')
        for s in SIDES:e.line([(133,46),(133+s*46,34),(133+s*88,52)],fill=200,width=9,joint='curve')
        e.ellipse([128,170,196,262],fill=92)
    def hand(e):
        for k,(x,y,a,l) in enumerate(((318,240,-52,40),(344,196,-14,58),(372,186,-2,66),(400,192,9,60),(424,212,20,46))):
            a=math.radians(a)
            for j,(q,w) in enumerate(((0,11),(.52,10),(.84,8))):
                if k==0 and j==2:continue
                p0=(x+math.sin(a)*l*q*1.9,y-math.cos(a)*l*q*1.9);r=l*(.9 if j==0 else .52 if j==1 else .34)
                e.line([p0,(p0[0]+math.sin(a)*r,p0[1]-math.cos(a)*r)],fill=196,width=w)
            e.line([(x-math.sin(a)*8,y+math.cos(a)*8),(372+(x-372)*.42,282)],fill=180,width=11)
        for i in range(7):e.ellipse([336+i%4*20,276+i//4*17,354+i%4*20,292+i//4*17],fill=190)
        e.line([(356,314),(352,384)],fill=190,width=20);e.line([(388,314),(392,384)],fill=190,width=17)
    glow(chest,2.2);glow(hand,1.6)
    d.rectangle([252,0,262,384],fill='#f3fbfb')
    d.rectangle([0,0,511,383],outline='#f3fbfb',width=5)
    d.text((16,12),'R',font=FONT(22),fill='#eaf6fa');d.text((276,12),'L',font=FONT(22),fill='#eaf6fa')
    out=io.BytesIO();im.save(out,'JPEG',quality=86);return base64.b64encode(out.getvalue()).decode()


def viewer(v,s):
    pad(0,0,.030,.72,.52,.060,CREAM,.5)
    if s=='On':
        parts.append(['broadcast','bfe0ee',0,.270,.0615,.640,.430,.001,0,.5,0,0,dict(cells=[1,1],rate=1.)])
    else:box(0,.055,.059,.64,.43,.004,'c3cecf',.3)
    for x in (-.24,-.08,.08,.24):pad(x,.478,.064,.05,.018,.014,CHROME)
    disc(.32,.012,.062,.016,.012,'58ef7c' if s=='On' else DARK)


asset('operating_table','Operating table',KIT,TAGS+'operating theatre table bed surgeon patient drape',theatre_table,states=('Ready','In use'))
asset('patient_monitor','Patient monitor trolley',KIT,TAGS+'ecg ekg heart monitor defibrillator trolley cart screen',monitor,
      states=('On','Racing','Flatline','Off'),texture={'Default|'+k:screen(k) for k in ('On','Racing','Flatline')})
asset('saline_drip','Drip stand',KIT,TAGS+'saline iv intravenous drip bag infusion stand',drip,variants=('Saline','Glucose','Blood'),states=('Full','Half','Empty'))
asset('surgical_light','Theatre light',KIT,TAGS+'surgical operating lamp light',light,states=('On','Off'))
asset('anaesthetic_machine','Anaesthetic machine',KIT,TAGS+'anaesthesia anesthesia gas ventilator oxygen',gases)
asset('gas_cylinder','Gas cylinder trolley',KIT,TAGS+'oxygen nitrous bottle tank',cylinder,variants=('Oxygen','Nitrous oxide'))
asset('mayo_stand','Instrument stand',KIT,TAGS+'mayo stand tray surgical instruments',mayo,states=('Laid out','Covered','Empty'))
asset('clinic_stool','Clinic stool',KIT,TAGS+'stool seat swivel surgeon',stool,variants=('Black','Sea green'))
asset('clinical_bin','Clinical waste bin',KIT,TAGS+'bin waste rubbish pedal',bin_,variants=('Clinical','General'),states=('Closed','Open'))
asset('glove_dispenser','Glove and mask dispenser',KIT,TAGS+'gloves masks caps soap wall dispenser',dispenser,placement='wall')
asset('xray_viewer','X-ray viewer',KIT,TAGS+'xray x-ray radiograph lightbox wall',viewer,states=('On','Off'),placement='wall',texture={'Default|On':radiograph()})

PEN=lambda y,z:[0,y,z,0,180,-90]
SMALL=dict(placement='object')
asset('scalpel','Scalpel',PROP,TAGS+'knife blade instrument',lambda v,s:scalpel(),grip=PEN(.0035,.035))
asset('forceps','Forceps',PROP,TAGS+'clamp artery instrument',lambda v,s:jaws(.15),grip=PEN(.0045,.070))
asset('needle_holder','Needle holder',PROP,TAGS+'suture stitches needle instrument',lambda v,s:jaws(.14,needle=True),grip=PEN(.0045,.066))
asset('syringe','Syringe',PROP,TAGS+'injection needle',lambda v,s:syringe(s=='Filled'),states=('Filled','Empty'),grip=PEN(.009,.030))
asset('anaesthetic_mask','Anaesthetic mask',PROP,TAGS+'anaesthesia oxygen gas mask',lambda v,s:mask(),grip=[0,0,-.045,0,0,0])
asset('stethoscope','Stethoscope',PROP,TAGS+'heart listen',lambda v,s:stethoscope(v),variants=('Black','Navy','Burgundy'),grip=[0,.007,.02,0,180,-90])
asset('patient_chart','Patient chart',PROP,TAGS+'clipboard notes record',chart,variants=('Oak','Steel'),grip=[-.105,.004,.04,0,0,0])
asset('kidney_dish','Kidney dish',PROP,TAGS+'bowl swabs steel',dish,states=('Empty','Swabs'),grip=[-.108,.020,-.006,0,0,0])
asset('sharps_box','Sharps box',PROP,TAGS+'needles disposal container',sharps,grip=[0,.232,0,0,90,0])


# ---- check-ups on the examination bed
def hammer():
    stem((0,.012,-.040),(0,.012,.115),.0042,CHROME)
    stem((0,.012,.115),(0,.012,.150),.0075,RUBBER)
    first=len(parts)
    parts.append(['loft','c8473d',0,0,0,1,1,1,0,.7,0,90,dict(n=3,rows=[[-.010,0,0,.026,.026,'c8473d'],[.010,0,0,.026,.026,'c8473d']])])
    place(first,(0,.012,-.052),turned(0,60,90))


def torch(v,s):
    stem((0,.008,.055),(0,.008,-.045),.0068,STEEL)
    stem((0,.008,-.045),(0,.008,-.058),.0082,CHROME)
    part(0,.004,-.060,.0095,.008,.004,'fff6d8','bulb')
    pad(0,.0135,.020,.004,.003,.040,CHROME);disc(0,.0145,-.018,.006,.003,DARK)


def thermometer(v,s):
    stem((0,.004,.050),(0,.004,-.040),.0036,'e6f1f2')
    stem((0,.004,-.040),(0,.004,-.056),.0026,'c9d1d5')
    stem((0,.0052,.010),(0,.0052,-.044),.0011,RED)
    for i in range(7):box(0,.0076,-.028+i*.009,.005,.0004,.0008,DARK)


def cuff(v,s):
    """Blood pressure cuff round an arm along Y, with its hose falling away."""
    c='3f5f86';k=1. if s=='Loose' else 1.22
    parts.append(['loft',c,0,0,0,1,1,1,0,.85,0,0,dict(n=24,rows=[[-.060,0,0,.052,.056,'2f4866'],[-.054,0,0,.055*k,.059*k,c],[0,0,0,.057*k,.061*k,c],[.054,0,0,.055*k,.059*k,c],[.060,0,0,.052,.056,'2f4866']])])
    pad(.0,-.020,.062*k,.045,.045,.004,WHITE)


def bulb(v,s):
    k=.72 if s=='Squeezed' else 1.
    parts.append(['loft',RUBBER,0,0,0,1,1,1,0,.7,0,90,dict(n=18,rows=[[-.034,0,0,.006,.006,RUBBER],[-.024,0,0,.020*k,.020*k,RUBBER],[0,0,0,.025*k,.025*k,RUBBER],[.024,0,0,.018*k,.018*k,RUBBER],[.034,0,0,.007,.007,CHROME],[.046,0,0,.007,.007,CHROME]])])
    tube(curve((0,0,.046),(.02,-.01,.10),(.05,.02,.13),6),.004,RUBBER)
    first=len(parts);disc(0,0,0,.052,.012,CHROME);disc(0,.012,0,.044,.002,WHITE);box(0,.0142,-.007,.002,.001,.018,RED);place(first,(.062,.030,.140),turned(60,20,0))


def roll(v,s):
    disc(0,0,0,.052,.055,'f7f5ec');disc(0,.0545,0,.044,.002,'e6e2d4');disc(0,.0555,0,.012,.002,'d2ccba')
    pad(.026,.002,.028,.004,.051,.060,'f7f5ec')


def dressing(v,s):
    """Bandage round a wrist or ankle. Y runs along the limb."""
    n={'Started':2,'Finished':5}[s]
    for i in range(n):
        y=-.040+i*.021
        parts.append(['loft','f7f5ec',0,0,0,1,1,1,0,.95,i%2*5-2.5,0,dict(n=20,rows=[[y-.013,0,0,.038,.040,'e6e2d4'],[y-.010,0,0,.041,.043,'f7f5ec'],[y+.010,0,0,.042,.044,'f7f5ec'],[y+.014,0,0,.039,.041,'e6e2d4']])])
    if s=='Finished':pad(0,.010,.044,.020,.026,.003,'e8c26a')


CHECK=TAGS+'check-up examination clinic '
asset('reflex_hammer','Reflex hammer',PROP,CHECK+'knee',lambda v,s:hammer(),grip=PEN(.012,.095))
asset('pen_torch','Pen torch',PROP,CHECK+'light eyes throat',torch,grip=PEN(.008,.025))
asset('thermometer','Thermometer',PROP,CHECK+'temperature fever',thermometer,grip=PEN(.004,.034))
asset('pressure_cuff','Blood pressure cuff',PROP,CHECK+'arm',cuff,states=('Loose','Pumped'))
asset('pressure_bulb','Blood pressure bulb and gauge',PROP,CHECK+'pump',bulb,states=('Full','Squeezed'),grip=[0,0,0,0,180,-90])
asset('bandage_roll','Bandage roll',PROP,CHECK+'dressing first aid',roll,grip=[0,.028,0,0,0,0])
asset('bandage','Bandage on a limb',PROP,CHECK+'dressing first aid wrist ankle',dressing,states=('Started','Finished'))
