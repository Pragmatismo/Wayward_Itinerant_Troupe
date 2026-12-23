"""Carnival range games: archery and axe throwing, with targets, signs and barriers.
Original work for Wayward and forks. Lanes run along Z with the thrower at +Z."""
import base64
import io
import math
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, parts, place, stem, thumbnail, turned
from tools import FLAT, euler

FAIR='equipment/carnival'
TAGS='outdoor carnival fairground funfair game '
CREAM='f8f0dc'; RED='c93a35'; TEAL='17706c'; GOLD='f3b43a'; OAK='a8693f'; DARK='4a3029'; PINE='c99a62'; STEEL='a3aba8'; IRON='384347'; STRAW='d9b45c'; STRAW2='c79c45'; TURF='4c8f52'
FONT='DejaVuSans-Bold.ttf'


def encode(im):
    im=im.quantize(128,method=Image.Quantize.FASTOCTREE) if im.mode=='RGBA' else im.quantize(96)
    buf=io.BytesIO();im.save(buf,'PNG',optimize=True);return base64.b64encode(buf.getvalue()).decode()

def words(d,xy,text,size,fill,width=None,anchor='mm',stroke=None):
    f=ImageFont.truetype(FONT,size)
    while width and d.textlength(text,font=f)>width:size-=2;f=ImageFont.truetype(FONT,size)
    d.text(xy,text,font=f,fill=fill,anchor=anchor,**(dict(stroke_width=max(2,size//14),stroke_fill=stroke) if stroke else {}))

def rays(d,box,a,b,n=22):
    x0,y0,x1,y1=box;cx,cy=(x0+x1)/2,y1+20;r=x1-x0
    for i in range(n):
        p,q=math.pi+math.pi*i/n,math.pi+math.pi*(i+1)/n
        d.polygon([(cx,cy),(cx+r*math.cos(p),cy+r*math.sin(p)),(cx+r*math.cos(q),cy+r*math.sin(q))],fill=a if i%2 else b)

def rings(d,x,y,r):
    for i,c in enumerate(('#f8f0dc','#2a2f36','#3f86b8','#c93a35','#f3b43a')):
        q=r*(1-i*.2);d.ellipse((x-q,y-q,x+q,y+q),fill=c,outline='#f8f0dc' if c=='#2a2f36' else None)

def axe_art(d,x,y,s,flip=1):
    p=lambda pts:[(x+flip*a*s,y+b*s) for a,b in pts]
    d.line(p([(-.32,.52),(.10,-.46)]),fill='#a8693f',width=max(3,int(.10*s)))
    d.polygon(p([(.02,-.48),(.20,-.40),(.52,-.36),(.44,.12),(.06,-.16),(-.08,-.22)]),fill='#c4ccca')
    d.polygon(p([(.52,-.36),(.60,-.40),(.50,.16),(.44,.12)]),fill='#ffffff')

BOARD=dict(Archery=('ARCHERY','THREE ARROWS A TURN'),**{'Axe throwing':('AXE THROWING','THREE AXES A TURN'),'Carnival games':('CARNIVAL','GAMES FOR ALL'),'Big top':('BIG TOP','THE RINGMASTER AWAITS')})
def marquee(kind,w=1024,h=288):
    im=Image.new('RGB',(w,h),'#7d1f26');d=ImageDraw.Draw(im)
    rays(d,(0,0,w,h),'#b52e31','#93262b')
    d.rounded_rectangle((10,10,w-11,h-11),30,outline='#f3b43a',width=9);d.rounded_rectangle((26,26,w-27,h-27),20,outline='#f8f0dc',width=3)
    head,sub=BOARD[kind]
    words(d,(w/2,h*.40),head,128,'#fff3cf',w-(330 if kind!='Carnival games' else 300),stroke='#4a1218')
    d.rounded_rectangle((w*.27,h*.66,w*.73,h*.86),18,fill='#17706c');words(d,(w/2,h*.76),sub,38,'#fff3cf',w*.42)
    for x,f in((92,1),(w-92,-1)):
        if kind=='Archery':rings(d,x,h/2,58)
        elif kind=='Axe throwing':axe_art(d,x,h/2,92,f)
        elif kind=='Big top':
            d.polygon([(x-60,h/2+48),(x-60,h/2-4),(x,h/2-62),(x+60,h/2-4),(x+60,h/2+48)],fill='#f8f0dc')
            for i in(-1,1):d.polygon([(x+i*40,h/2+48),(x+i*40,h/2-6),(x,h/2-62),(x+i*14,h/2-6),(x+i*14,h/2+48)],fill='#17706c')
        else:
            for i in range(10):
                a=i*math.tau/10;b=a+math.tau/20
                d.polygon([(x+62*math.cos(a),h/2+62*math.sin(a)),(x+28*math.cos(b),h/2+28*math.sin(b)),(x,h/2),(x+28*math.cos(a-math.tau/20),h/2+28*math.sin(a-math.tau/20))],fill='#f3b43a')
    return im

def netting(w,h,step,colour,wide=3):
    im=Image.new('RGBA',(w,h),(0,0,0,0));d=ImageDraw.Draw(im)
    for x in range(-h,w+h,step):
        d.line((x,0,x+h,h),fill=colour,width=wide);d.line((x,h,x+h,0),fill=colour,width=wide)
    d.rectangle((0,0,w-1,h-1),outline=colour,width=wide+3);return im

def lane_art(kind):
    im=Image.new('RGBA',(1024,576),(0,0,0,0))
    im.paste(marquee(kind),(0,0));im.paste(netting(1024,288,24,(244,236,214,255) if kind=='Archery' else (62,70,72,255),2),(0,288));return im
SIGN=[0,0,1,.5];NET=[0,.5,1,.5]

def picture(shape,x,y,z,w,h,rect=None,yaw=0,rough=.8):
    row=[shape,'ffffff',round(x,4),round(y+h/2,4),round(z,4),w,h,.001,yaw,rough,0,0]
    if rect:row+=['atlas',rect]
    parts.append(row)

def kit(key,title,tags,make,folder=FAIR,**k):
    """Icons are drawn from the solid pieces with prints shown as boards."""
    icons={}
    for v in k.get('variants',('Default',)):
        parts.clear();make(v,k.get('states',('Default',))[0])
        rows=[(['box',CREAM if r[0]=='print' else r[1]]+r[2:12]) if r[0] in('print','lamp','bulb') else r for r in parts if r[0] not in('net','lash','bow')]
        icons[v]=thumbnail(rows)
    asset(key,title,folder,TAGS+tags,make,icon=icons,**k)

def post(x,z,h,c=OAK,w=.075,cap=GOLD):
    part(x,0,z,w+.05,.05,w+.05,DARK,'padded');part(x,.05,z,w,h-.05,w,c)
    if cap:part(x,h,z,w+.02,.045,w+.02,cap,'padded')

def disc(x,y,z,r,t,c,turn=None):
    first=len(parts);part(0,-t/2,0,2*r,t,2*r,c,'round');parts[-1].append(.85);place(first,(x,y,z),turn or turned(90))

FACE=(CREAM,'2a2f36','3f86b8',RED,GOLD)
def face(x,y,z,r,tilt=0,step=.004):
    t=turned(tilt)
    for i,c in enumerate(FACE):
        q=r*(1-i*.2);o=(i+1)*step;m=turned(90+tilt);disc(x+t[0][2]*o,y+t[1][2]*o,z+t[2][2]*o,q,step,c,m)

def boss(x,y,z,r,tilt=0):
    """Coiled straw boss with a paper face."""
    m=turned(90+tilt);t=turned(tilt)
    for i in range(3):
        o=-.03-i*.045;disc(x+t[0][2]*o,y+t[1][2]*o,z+t[2][2]*o,r*(1.12-.03*i),.044,STRAW if i%2==0 else STRAW2,m)
    face(x,y,z,r,tilt)

def easel(x,y,z,r):
    for s in(-1,1):stem((x+s*(r*.95),0,z+.10),(x+s*.09,y+r+.22,z-.10),.024,OAK)
    stem((x,0,z-.75),(x,y+r+.16,z-.12),.024,OAK)
    part(x,y-r-.14,z-.06,2*r+.10,.05,.10,DARK)

def arrow(at,d,fletch=RED):
    """An arrow with its nock at the given point, pointing along d."""
    n=math.sqrt(sum(v*v for v in d));d=[v/n for v in d]
    p=lambda s:tuple(at[i]+d[i]*s for i in range(3))
    stem(p(0),p(.69),.0045,'d9b98a');stem(p(.685),p(.74),.0065,'8d979a')
    for k,c in((0,CREAM),(1,fletch)):
        first=len(parts)
        part(0,-.045,0,.030 if k else .001,.09,.001 if k else .030,c);parts[-1].append(.9)
        # Turn +Y onto the arrow.
        pitch=math.degrees(math.atan2(d[2],d[1]));roll=-math.degrees(math.asin(max(-1,min(1,d[0]))))
        place(first,p(.065),turned(pitch,0,roll))

def bowrest(at,turn,limb):
    """A bow drawn with fixed pieces for the rack, matching the bending prop."""
    first=len(parts);riser(limb)
    pts=[(.13,0),(.30,-.022),(.46,-.085),(.58,-.150),(.655,-.168),(.70,-.150)]
    for s in(-1,1):
        for (a,b),(c,e) in zip(pts,pts[1:]):stem((0,a*s,b),(0,c*s,e),.012,limb)
    stem((0,-.70,-.150),(0,.70,-.150),.002,CREAM);place(first,at,turn)

def riser(limb):
    part(0,-.055,0,.030,.11,.042,'5b3226','padded')
    for s in(-1,1):
        part(0,s*.095-.045,-.002,.026,.09,.036,PINE,'padded');part(0,s*.135-.012,-.004,.034,.024,.030,limb,'padded')
    part(.016,.012,.004,.016,.006,.022,CREAM)

def axe(edge='c9d0ce',grip=RED):
    """In the hand: handle along +Y, blade towards +Z."""
    part(0,0,0,.022,.36,.030,PINE,'padded');parts[-1].append(.6)
    part(0,0,0,.026,.014,.036,DARK,'padded');part(0,.02,0,.0245,.12,.033,grip,'padded')
    part(0,.300,-.004,.034,.064,.052,IRON,'padded')
    for (z,w,h,y) in((.034,.024,.062,.332),(.058,.018,.080,.328),(.080,.012,.100,.322)):part(0,y-h/2,z,w,h,.028,IRON)
    part(0,.262,.098,.006,.120,.014,edge);parts[-1].append(.25)

# ---- where every shot lands, in lane axes: arrows by tip, axes by blade
ARCH=dict(z=-2.42,y=1.28,r=.46);AXEW=dict(z=-1.62,y=1.36,r=.42)
def polar(c,q,a):return (c['r']*q*math.cos(math.radians(a)),c['y']+c['r']*q*math.sin(math.radians(a)))
ARROWS=[polar(ARCH,.62,205),polar(ARCH,.36,40),polar(ARCH,.05,100)]
AXES=[polar(AXEW,.70,160),polar(AXEW,.46,-20),polar(AXEW,.06,60)]
BARREL=(.62,2.30);STUMP=(.60,1.28);BLOCK=.70
RACK=(.62,.98,1.80)                                   # grip of the bow hanging nearest the archer
AIMDIP=(-.02,-.035,-1)
def stuck_arrow(i):
    x,y=ARROWS[i];n=math.sqrt(sum(v*v for v in AIMDIP));d=[v/n for v in AIMDIP];s=.74-.14
    return (x-d[0]*s,y-d[1]*s,ARCH['z']-d[2]*s),d
def barrel_arrow(i):
    a=math.pi+(i-1)*.85;lean=(.10*math.cos(a),1,.10*math.sin(a));x,z=BARREL
    return (x+.17*math.cos(a),1.16,z+.17*math.sin(a)),(-lean[0],-1,-lean[2])
AXE_IN=turned(22,180)                                # handle low and towards the thrower
def stuck_axe(i):
    x,y=AXES[i];tip=(0,.322,.118)
    return tuple([x,y,AXEW['z']][k]-sum(AXE_IN[k][j]*tip[j] for j in range(3)) for k in range(3))
AXE_REST=[turned(128,150+i*52) for i in range(3)]
def stump_axe(i):
    """Blade bitten into the top of the stump, handle leaning out."""
    m=AXE_REST[i];x,z=STUMP;tip=(0,.300,.095);a=i*2.1+.6
    return tuple([x+.07*math.cos(a),BLOCK+.004,z+.07*math.sin(a)][k]-sum(m[k][j]*tip[j] for j in range(3)) for k in range(3)),m

THROWN={'Default':0,'One arrow':1,'Two arrows':2,'Three arrows':3,'One axe':1,'Two axes':2,'Three axes':3}
MOVES={}
def group(name,first,pivot=(0,0,0)):MOVES[name]={'pivot':[round(v,4) for v in pivot],'indices':list(range(first,len(parts)))}

def frontage(w,z0,z1,kind,net_h,line):
    L=z0-z1;mid=(z0+z1)/2
    part(0,0,mid,w-.16,.018,L,TURF if kind=='Archery' else 'b98b5a')
    if kind!='Archery':
        for i in range(int(L/.18)):part(0,.018,z1+.09+i*.18,w-.17,.004,.012,'9a6f45')
    for x in(-1,1):part(x*(w/2-.11),.018,mid,.05,.012,L,CREAM)
    for i in range(12):part((i-5.5)*(w-.16)/12,.018,line,(w-.16)/12,.010,.12,RED if i%2 else CREAM)
    # Side screens: a low rail near the player, higher towards the target.
    n=3
    for x in(-1,1):
        X=x*w/2
        for i in range(n+1):
            z=z0-.06-(L-.12)*i/n;h=net_h[min(i,n-1)] if i==0 else net_h[i-1];post(X,z,h+.02)
        for i in range(n):
            a,b=z0-.06-(L-.12)*i/n,z0-.06-(L-.12)*(i+1)/n;m=(a+b)/2;h=net_h[i]
            part(X,.10,m,.035,.06,a-b,OAK);part(X,h-.07,m,.045,.07,a-b,RED if i%2 else CREAM)
            picture('net',X,.15,m,round(a-b-.04,3),round(h-.21,3),NET,90)

def header(w,z,y,kind,h=.52):
    part(0,y-.05,z-.045,w+.06,h+.10,.05,DARK,'padded');picture('print',0,y,z-.018,w-.06,h,SIGN)
    n=13
    for i in range(n):
        for q in(y-.03,y+h+.03):
            c='ffe9a8' if i%2 else 'ff9d5c';parts.append(['bulb',c,round((i-(n-1)/2)*(w)/(n-1),4),round(q,4),z,.042,.042,.042,0])

def awning(w,z,y,d=.42):
    n=11
    for i in range(n):
        x=(i-(n-1)/2)*w/n;c=RED if i%2 else CREAM
        first=len(parts);part(0,-.01,0,w/n,.02,d,c);place(first,(x,y,z+d/2-.03),turned(16))
        part(x,y-.20,z+d-.05,w/n,.15,.018,c,'padded')

def archery_lane(v,s):
    w=2.24;limb=TEAL if v=='Teal' else RED
    frontage(w,2.72,-2.86,'Archery',(.82,1.10,1.55),1.96)
    zb=-2.80
    for x in(-1,1):post(x*(w/2),zb,3.10,w=.095)
    for i in range(12):part((i-5.5)*w/12,.05,zb,w/12,2.05,.025,CREAM if i%2 else TEAL)
    header(w,zb+.06,2.50,'Archery');awning(w+.16,zb+.02,2.36)
    for i,(x,y) in enumerate([(-.62,0),(0,0),(.62,0),(-.31,.30),(.31,.30)]):bale(x,y+.018,zb+.20 if y else zb+.24,.60,.30,.30)
    easel(0,ARCH['y'],ARCH['z']+.0,ARCH['r']);boss(0,ARCH['y'],ARCH['z'],ARCH['r'])
    # Rack and arrow barrel, on the archer's right.
    X=RACK[0]+.13
    for z in(RACK[2]-.34,RACK[2]+.10):part(X,.018,z,.05,1.05,.05,OAK);part(X-.02,.018,z,.26,.04,.09,DARK)
    part(X,1.03,RACK[2]-.12,.05,.05,.50,OAK)
    for z in(RACK[2]-.20,RACK[2]):part(X-.07,RACK[1]+.058,z+.03,.15,.018,.018,'cba667')
    bx,bz=BARREL
    part(bx,.018,bz,.32,.62,.32,OAK,'round')
    for y in(.09,.33,.56):part(bx,y,bz,.335,.035,.335,IRON,'round')
    part(bx,.63,bz,.28,.012,.28,DARK,'round')
    for i in range(3):
        a=-.9+i*.9;arrow((bx+.08*math.cos(a),1.13,bz+.08*math.sin(a)),(-.05*math.cos(a),-1,-.05*math.sin(a)),TEAL)
    bowrest((RACK[0],RACK[1],RACK[2]-.20),turned(0,180),GOLD)
    f=len(parts);bowrest(RACK,turned(0,180),limb);group('bow',f)
    for i in range(3):
        f=len(parts);arrow(*(stuck_arrow(i) if i<THROWN[s] else barrel_arrow(i)),limb);group('arrow_'+'abc'[i],f)

def axe_lane(v,s):
    w=2.14;back=-1.92
    frontage(w,1.74,back-.06,'Axe throwing',(.82,1.35,1.95),.98)
    for x in(-1,1):post(x*w/2,back,3.10,w=.095)
    for i in range(12):part((i-5.5)*w/12,.05,back,w/12-.006,2.05,.05,PINE if i%2 else 'b98650')
    header(w,back+.06,2.50,'Axe throwing');awning(w+.16,back+.02,2.36)
    x,z=STUMP
    part(x,.018,z,.40,BLOCK-.034,.40,'7b5238','round');part(x,BLOCK-.016,z,.37,.014,.37,'d9b27c','round')
    for r in(.26,.15,.05):part(x,BLOCK-.002,z,r,.0015,r,'b98650' if r!=.15 else 'e3c08c','round')
    for i in range(3):
        f=len(parts);axe(grip=(RED,TEAL,GOLD)[i])
        if i<THROWN[s]:place(f,stuck_axe(i),AXE_IN)
        else:place(f,*stump_axe(i))
        group('axe_'+'abc'[i],f)
    timber(v,AXEW['y'],AXEW['z'])          # last, as the boards differ in number

def timber(v,y,z):
    """Chopped planks or a sawn log round, carrying a painted target."""
    if v=='Log round':
        disc(0,y,z-.09,.56,.18,'7b5238');disc(0,y,z-.008,.525,.02,'dcb680')
        for i in range(5):
            r=AXEW['r']*(1-i*.2);disc(0,y,z+.001+i*.0016,r,.003,(RED,'e9cb98',RED,'e9cb98',GOLD)[i])
        for a in(20,140,260):
            c,q=math.cos(math.radians(a)),math.sin(math.radians(a));stem((c*.44,y+q*.44,z+.003),(c*.535,y+q*.535,z+.003),.004,DARK)
    else:
        for i in range(6):part((i-2.5)*.196,y-.60,z-.05,.190,1.20,.05,(PINE,'d6aa72','c08e57')[i%3])
        for q in(-.52,.44):part(0,y+q,z-.085,1.20,.09,.035,DARK)
        for i in range(5):
            r=AXEW['r']*(1-i*.2);disc(0,y,z+.001+i*.0016,r,.003,('2a2f36',CREAM,'3f86b8',CREAM,RED)[i])
        for x in(-1,1):disc(x*.47,y+.47,z+.002,.075,.004,GOLD);disc(x*.47,y+.47,z+.004,.035,.004,RED)
    for x in(-1,1):part(x*.40,.018,z-.14,.09,y-.40,.09,OAK)

def bale(x,y,z,w=.90,h=.36,d=.42,yaw=0):
    first=len(parts);part(0,0,0,w,h,d,STRAW,'padded');parts[-1].append(.95)
    for q in(-.24,.24):part(q*w,-.003,0,.014,h+.006,d+.006,'8a4a30')
    n=7
    for i in range(n):
        a=(i*37%n-(n-1)/2)*w/(n+1);part(a,h*(.2+.09*(i%5)),d/2,.10,.010,.006,STRAW2)
        part(-a,h*(.25+.09*(i%4)),-d/2,.10,.010,.006,'ecd08a')
    place(first,(x,y,z),turned(0,yaw))

def archery_target(v,s):
    if v=='Wide butt':
        for i in range(4):bale(0,i*.36,0,1.30,.36,.40)
        face(0,.80,.206,.44)
    else:boss(0,1.18,0,.46,-8);easel(0,1.18,-.02,.46)
    if s=='With arrows':
        z=.62 if v!='Wide butt' else .80
        for i,(x,y) in enumerate(((-.20,1.04),(.12,1.33),(.02,1.20))):
            if v=='Wide butt':y-=.38
            arrow((x+.01,y+.03,z-.06*i),(-.01,-.03,-1),(RED,TEAL,GOLD)[i])

def axe_target(v,s):
    timber(v,1.36,.10)
    for x in(-1,1):part(x*.40,0,-.04,.10,.06,.62,DARK,'padded');stem((x*.40,.05,-.30),(x*.40,.86,-.06),.028,OAK)
    if s=='With axe':
        f=len(parts);axe();tip=(0,.322,.118);at=(.05,1.41,.10)
        place(f,tuple(at[k]-sum(AXE_IN[k][j]*tip[j] for j in range(3)) for k in range(3)),AXE_IN)

def sign(v,s):
    w=1.86
    for x in(-1,1):
        part(x*.90,0,0,.16,.06,.56,DARK,'padded');part(x*.90,.05,0,.085,2.28,.085,OAK);part(x*.90,2.33,0,.115,.07,.115,GOLD,'padded')
    part(0,1.60,0,w,.62,.07,DARK,'padded')
    for z,yaw in((.037,0),(-.037,180)):picture('print',0,1.65,z,1.74,.52,None,yaw)
    n=11
    for i in range(n):
        for y in(1.625,2.195):
            for z in(-.040,.040):parts.append(['bulb','ffe9a8' if i%2 else 'ff9d5c',round((i-(n-1)/2)*.166,4),y,z,.036,.036,.036,0])
    part(0,.98,0,1.74,.06,.05,OAK)
    for i in range(9):part((i-4)*.19,.72-.055*(1-abs(i-4)/4),0,.185,.27,.012,RED if i%2 else CREAM,'padded')

NOTE={'Range rules':('RANGE RULES',['One player at a time','Wait for the all clear','Collect together','Sensible shoes please'],'#17706c'),
 'Stay behind the line':('STAY BEHIND','THE LINE','#c93a35'),'Axes flying':('STAND CLEAR','AXES IN FLIGHT','#c93a35'),
 'Range open':('RANGE OPEN','STEP RIGHT UP!','#2f8a4e'),'Range closed':('RANGE CLOSED','BACK SOON','#384347')}
def notice_art(v):
    im=Image.new('RGB',(480,672),'#f8f0dc');d=ImageDraw.Draw(im);head,body,c=NOTE[v]
    d.rounded_rectangle((12,12,467,659),26,outline=c,width=10);d.rounded_rectangle((30,30,449,170),16,fill=c);words(d,(240,100),head,60,'#fff3cf',390)
    if isinstance(body,list):
        for i,t in enumerate(body):
            y=236+i*102;d.ellipse((46,y-24,94,y+24),fill='#f3b43a');words(d,(70,y),str(i+1),30,'#4a1218');words(d,(112,y),t,32,'#33272a',330,'lm')
    else:
        words(d,(240,602),body,52,c,400)
        if v=='Stay behind the line':
            for i in range(9):d.polygon([(40+i*46,500),(66+i*46,500),(46+i*46,540),(20+i*46,540)],fill='#c93a35')
            for x in(170,310):
                d.rounded_rectangle((x-32,300,x+32,440),30,fill='#33272a');d.rounded_rectangle((x-26,452,x+26,486),16,fill='#33272a')
        elif v=='Axes flying':
            d.polygon([(240,196),(410,520),(70,520)],fill='#f3b43a',outline='#33272a');axe_art(d,240,420,130)
        elif v=='Range open':rings(d,240,370,150)
        else:
            rings(d,240,370,150);d.line((120,250,360,490),fill='#c93a35',width=34);d.line((360,250,120,490),fill='#c93a35',width=34)
    return im
def notice(v,s):
    for yaw in(0,180):
        first=len(parts)
        part(0,.10,0,.56,.86,.022,OAK)
        for x in(-.24,.24):part(x,0,0,.05,.98,.030,DARK)
        picture('print',0,.17,.0165,.50,.70)
        place(first,(0,0,.20),turned(-11));place(first,(0,0,0),turned(0,yaw))
    part(0,.94,0,.54,.03,.05,DARK)

def crowd(v,s):
    c={'Steel':STEEL,'Red':RED,'Teal':TEAL}[v];w=2.0
    for x in(-1,1):
        stem((x*(w/2-.03),.03,0),(x*(w/2-.03),1.08,0),.019,c);stem((x*(w/2-.22),.03,-.30),(x*(w/2-.22),.03,.30),.017,c);stem((x*(w/2-.22),.03,0),(x*(w/2-.22),.20,0),.017,c)
    for y in(.19,1.08):stem((-w/2+.03,y,0),(w/2-.03,y,0),.019,c)
    for i in range(15):stem(((i-7)*.125,.19,0),((i-7)*.125,1.08,0),.008,c)
    part(0,.58,0,.86,.26,.016,CREAM,'padded');
    for i in range(6):
        for z in(-.0095,.0095):
            f=len(parts);part(0,-.10,0,.06,.20,.002,RED);place(f,((i-2.5)*.135,.71,z),turned(0,0,-28))

def screen(v,s):
    w=2.0;h=2.10 if v!='Low rail' else 1.05
    for x in(-1,1):post(x*w/2,0,h+.05);part(x*w/2,0,0,.10,.05,.70,DARK,'padded')
    part(0,.12,0,w,.07,.05,OAK);part(0,h-.06,0,w,.07,.05,RED)
    if v=='Plank wall':
        for i in range(10):part((i-4.5)*.195,.19,0,.188,h-.25,.035,PINE if i%2 else 'b98650')
        for z in(-.021,.021):part(0,h*.5,z,w-.09,.09,.02,OAK)
    else:
        picture('net',0,.19,0,w-.08,round(h-.26,3))
        if h>1.5:part(0,1.02,0,w,.05,.04,OAK)

def bales(v,s):
    if v=='Single':bale(0,0,0)
    elif v=='Stack':
        bale(-.46,0,0);bale(.46,0,0);bale(0,.355,.02,yaw=4)
    else:
        for r in range(3):
            for i in range(2):bale((i-.5)*.92+(.0 if r%2 else .0),r*.355,0,yaw=(r*5+i*3)%5-2)

if __name__=='__main__':
    for make,args in((archery_lane,('archery_lane','Archery range','archery bow arrow shooting target lane',('Teal','Scarlet'),('Default','One arrow','Two arrows','Three arrows'),'Archery')),
                     (axe_lane,('axe_lane','Axe-throwing range','axe hatchet throwing target lane',('Planks','Log round'),('Default','One axe','Two axes','Three axes'),'Axe throwing'))):
        key,title,tags,vs,st,kind=args;MOVES.clear();parts.clear();make(vs[0],st[0])
        kit(key,title,tags,make,variants=vs,states=st,moving_parts=dict(MOVES),texture=encode(lane_art(kind)))
    kit('archery_target','Archery target','archery straw boss bullseye butt',archery_target,variants=('Straw boss','Wide butt'),states=('Default','With arrows'))
    kit('axe_target','Axe target','axe log wood bullseye',axe_target,variants=('Log round','Planks'),states=('Default','With axe'))
    kit('carnival_sign','Carnival sign','marquee signage banner lights',sign,variants=tuple(BOARD),texture={v+'|Default':encode(marquee(v)) for v in BOARD})
    kit('range_notice','Range notice board','sign signage safety warning rules a-board',notice,variants=tuple(NOTE),texture={v+'|Default':encode(notice_art(v)) for v in NOTE})
    kit('crowd_barrier','Crowd barrier','barrier fence queue safety railing',crowd,variants=('Steel','Red','Teal'))
    kit('range_screen','Range safety screen','barrier net netting fence protective safety',screen,variants=('Netting','Low rail','Plank wall'),texture=encode(netting(1024,1024,32,(244,236,214,255),3)))
    kit('hay_bales','Hay bales','straw bale backstop barrier farm',bales,variants=('Single','Stack','Wall'))
    def bow(v,s):
        riser(TEAL if v=='Teal' else RED);place(0,(0,.70,0))
        parts.append(['bow',TEAL if v=='Teal' else RED,0,.70,0,.045,1.4,.2,0,.45,0,0,{'string':CREAM,'fletch':TEAL if v=='Teal' else RED}])
    def icon_bow(v):
        parts.clear();bowrest((0,.7,0),turned(0,60),TEAL if v=='Teal' else RED);return thumbnail(parts)
    asset('archery_bow','Recurve bow','props/sports',TAGS+'archery bow recurve',bow,variants=('Teal','Scarlet'),icon={v:icon_bow(v) for v in('Teal','Scarlet')},grip=[0,.70,0,0,0,0])
    asset('arrow','Arrow','props/sports',TAGS+'archery arrow',lambda v,s:arrow((0,.018,0),(0,0,1),TEAL if v=='Teal' else RED),variants=('Teal','Scarlet'),grip=[0,.018,.05,0,0,0])
    def held_axe(v,s):
        axe(grip={'Red':RED,'Teal':TEAL,'Gold':GOLD}[v]);place(0,(0,.017,0),FLAT)
    asset('throwing_axe','Throwing axe','props/sports',TAGS+'axe hatchet throwing',held_axe,variants=('Red','Teal','Gold'),grip=[0,.017,-.07]+euler(FLAT))
