"""Guest-room electricals and linen care: reading lamps, wall TV, remote, ironing board."""
import base64, io, math
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, parts, stem

OAK='aa784e'; WALNUT='7c573e'; DARK='383c40'; METAL='a3aba8'; GOLD='cba667'; PAPER='e9dfc5'
LINEN='f1eadb'; TEAL='587d80'; DEEP='334d57'; RED='af6959'; GLOW='fff0c4'

def soft(x,y,z,w,h,d,c,yaw=0,rough=.9,tilt=0,pitch=0):
    part(x,y,z,w,h,d,c,'padded',yaw);parts[-1]+=[rough,tilt,pitch]
def rgb(c): return tuple(int(c[i:i+2],16) for i in (0,2,4))

# ---- reading lamps. The switch is the first shape in every design.
def lamp(v,s):
    on=s=='On'
    if v=='Linen shade':
        part(0,.012,.058,.018,.012,.018,GOLD,'round')
        part(0,0,0,.150,.016,.150,WALNUT,'round')
        part(0,.012,0,.128,.128,.128,TEAL,'ball')
        part(0,.128,0,.040,.020,.040,GOLD,'round');part(0,.140,0,.016,.085,.016,GOLD,'round')
        shade=GLOW if on else 'e6dabd'
        # A gently tapered drum built from close rings.
        for i in range(8):
            r=.232-.0085*i;part(0,.208+i*.020,0,r,.0215,r,shade,'round');parts[-1].append(.95)
        for y,r in ((.206,.236),(.365,.175)):part(0,y,0,r,.006,r,GOLD,'round')
        part(0,.369,0,.150,.010,.150,'fff6da' if on else 'b9ab8c','bulb' if on else 'ball')
        part(0,.196,0,.185,.024,.185,'fff6da' if on else 'cfc1a2','bulb' if on else 'ball')
    elif v=='Brass reading arm':
        part(0,.018,.052,.022,.014,.022,DARK,'round')
        part(0,0,0,.156,.020,.156,GOLD,'round');part(0,.018,0,.060,.016,.060,GOLD,'ball')
        stem((0,.02,0),(-.055,.235,-.030),.007,GOLD)
        part(-.055,.224,-.030,.026,.026,.026,GOLD,'ball')
        stem((-.055,.236,-.030),(.045,.372,.030),.007,GOLD)
        part(.045,.360,.030,.028,.028,.028,GOLD,'ball')
        # Enamelled head angled down over a book.
        parts.append(['round',DEEP,.066,.350,.058,.060,.050,.060,-35,.35,0,38])
        parts.append(['cone',DEEP,.090,.322,.092,.150,.105,.150,-35,.35,0,38])
        parts.append(['bulb' if on else 'ball','fff3cf' if on else 'd9d2bd',.115,.291,.127,.112,.040,.112,-35,.4,0,38])
    else:
        part(.0,.030,.066,.018,.018,.012,DARK,'ball')
        part(0,0,0,.140,.050,.140,OAK,'round');part(0,.048,0,.070,.022,.070,GOLD,'round')
        part(0,.060,0,.215,.215,.215,'fff0c8' if on else 'ece6d6','bulb' if on else 'ball')
        if not on:parts[-1].append(.25)
asset('reading_lamp','Reading lamp','electronics/lighting','indoor hotel bedroom bedside table light lamp reading',lamp,
      ('Linen shade','Brass reading arm','Glass globe'),('Off','On'),moving_parts={'switch':dict(pivot=[0,.02,.055],indices=[0])})

# ---- wall television. Origin at the bottom centre of the screen, wall at z=0.
CHANNELS=('News','Film','Weather','Sport')
CELL=(320,180)
def font(size,bold=True):
    return ImageFont.truetype('DejaVuSans-Bold.ttf' if bold else 'DejaVuSans.ttf',size)
def picture(name,n):
    """One of four frames. All presenters, places and results are invented."""
    w,h=CELL;S=2;im=Image.new('RGB',(w*S,h*S));d=ImageDraw.Draw(im)
    def R(x0,y0,x1,y1,c,r=0):d.rounded_rectangle([x0*S,y0*S,x1*S,y1*S],r*S,fill=rgb(c))
    def O(x,y,a,b,c):d.ellipse([(x-a)*S,(y-b)*S,(x+a)*S,(y+b)*S],fill=rgb(c))
    def P(pts,c):d.polygon([(x*S,y*S) for x,y in pts],fill=rgb(c))
    def T(x,y,t,size,c,anchor='lm'):d.text((x*S,y*S),t,fill=rgb(c),font=font(size*S),anchor=anchor)
    if name=='News':
        R(0,0,w,h,'1d4a63')
        for i in range(7):R(i*50-14,0,i*50+4,h,'245a75')
        R(186,22,304,98,'f3dba6',4);O(245,58+(n%2)*2,20,20,'e85c44');R(186,74,304,98,'209994',0)
        bob=n%2
        P([(62,140),(74,96+bob),(116,96+bob),(128,140)],'af6959');R(88,84+bob,102,102+bob,'d9a184')
        O(95,72+bob,17,20,'d9a184');P([(77,70+bob),(80,50+bob),(95,45+bob),(111,50+bob),(113,70+bob),(106,60+bob),(84,60+bob)],'4b3a30')
        R(90,81+bob,100,(83 if n in(0,2) else 86)+bob,'8d4a3d',1)
        R(20,132,170,150,'c99257',3);R(0,148,w,h,'f1eadb');R(0,148,92,h,'e85c44')
        T(8,164,'ISLAND',13,'f1eadb');T(100,164,('FERRY BACK ON TIME','PIER LIGHTS RETURN','LEMON HARVEST BEGINS','GULL STEALS PASTY')[n],11,'1d4a63')
    elif name=='Film':
        for i,c in enumerate(('2b2f55','4b3b68','85506f','c96b63','f0a062')):R(0,i*22,w,i*22+23,c)
        O(222,104,26,26,'fbe0a0');R(0,108,w,h,'223a55')
        for i in range(9):R(180+(i*13+n*7)%80,112+i*6,214+(i*13+n*7)%80,114+i*6,'e9b77d')
        x=70+n*14;P([(x-34,116),(x+38,116),(x+26,130),(x-24,130)],'1a1d2e');P([(x,112),(x,62),(x+30,108)],'f1eadb');P([(x-3,112),(x-3,72),(x-24,108)],'d9cdb2')
        R(0,0,w,16,'0b0c12');R(0,h-16,w,h,'0b0c12')
    elif name=='Weather':
        R(0,0,w,h,'6bb3c9');P([(40,120),(62,72),(112,48),(168,60),(206,96),(188,138),(120,152),(66,146)],'8fba61')
        P([(70,112),(96,78),(134,80),(150,110),(110,128)],'a7c96a')
        for x,y,k in ((88,78,0),(152,96,1),(112,126,0)):
            if k==0:
                for i in range(8):
                    a=i*math.pi/4+n*.2;P([(x+18*math.cos(a),y+18*math.sin(a)),(x+11*math.cos(a+.3),y+11*math.sin(a+.3)),(x+11*math.cos(a-.3),y+11*math.sin(a-.3))],'f3b95b')
                O(x,y,10,10,'f7cf7a')
            else:
                o=n*2;O(x-8+o,y,11,8,'f4f6f5');O(x+4+o,y-5,12,10,'f4f6f5');O(x+14+o,y+1,10,7,'f4f6f5')
        R(222,18,308,152,'1d4a63',5)
        for i,(day,t) in enumerate((('TUE','24°'),('WED','26°'),('THU','23°'),('FRI','25°'))):
            if i==n:R(226,24+i*32,304,52+i*32,'209994',3)
            T(232,38+i*32,day,11,'f1eadb');T(300,38+i*32,t,13,'f7cf7a','rm')
    else:
        R(0,0,w,h,'5f9a4c')
        for i in range(0,8,2):R(i*40,0,i*40+40,h,'6aa656')
        d.line([(160*S,24*S),(160*S,h*S)],fill=rgb('f1eadb'),width=2*S);d.ellipse([130*S,72*S,190*S,132*S],outline=rgb('f1eadb'),width=2*S)
        for i,(x,y,c) in enumerate(((72,70,'e85c44'),(118,128,'e85c44'),(208,64,'f7cf7a'),(236,120,'f7cf7a'),(176,96,'e85c44'))):
            x+=(n*9 if c=='e85c44' else -n*6);y+=((i+n)%2)*4
            O(x+3,y+20,9,3,'4c7f3c');R(x-5,y,x+5,y+13,c,2);O(x,y-6,5,6,'c98a66' if i%2 else '8a5a40');R(x-5,y+12,x-1,y+20,'f1eadb');R(x+1,y+12,x+5,y+20,'f1eadb')
        O(150+n*22,112-n*8,4,4,'ffffff');R(8,6,166,24,'1d4a63',3);T(14,15,'BAY 1',11,'f1eadb');T(72,15,'1 PORT',11,'f7cf7a');T(160,15,str(61+n)+"'",10,'f1eadb','rm')
    return im.resize(CELL,Image.Resampling.LANCZOS)
def sheet(name):
    im=Image.new('RGB',(CELL[0]*2,CELL[1]*2))
    for n in range(4):im.paste(picture(name,n),(n%2*CELL[0],n//2*CELL[1]))
    out=io.BytesIO();im.save(out,'JPEG',quality=82);return base64.b64encode(out.getvalue()).decode()
def tv(v,s):
    case={'Black':'23272b','Oak surround':'2b2a28'}[v]
    # Wall plate, tilting arm and slim body.
    part(0,.20,.008,.26,.24,.016,METAL);part(0,.27,.028,.10,.10,.030,DARK)
    soft(0,.010,.052,1.10,.640,.034,case,rough=.35)
    if v=='Oak surround':
        for y in (0,.638):part(0,y,.054,1.14,.022,.050,OAK)
        for x in (-.559,.559):part(x,.022,.054,.022,.616,.050,OAK)
    part(.47,.018,.0705,.012,.005,.003,'8fba61' if s!='Off' else 'e85c44','bulb')
    part(-.44,.016,.0695,.090,.008,.002,METAL)
    if s=='Off':
        part(0,.040,.068,1.064,.592,.004,'14181c');parts[-1].append(.12)
        parts.append(['box','242b31',-.23,.34,.0704,.16,.54,.0006,0,.1,-18])
    else:parts.append(['broadcast','8fb8c0',0,.336,.0708,1.064,.592,.001,0,.5,0,0,dict(cells=[2,2],rate=1.25)])
asset('hotel_tv','Wall television','electronics/media','indoor hotel bedroom lounge tv television screen wall media channel',tv,
      ('Black','Oak surround'),('Off',)+CHANNELS,placement='wall',
      texture={v+'|'+s:t for s,t in ((s,sheet(s)) for s in CHANNELS) for v in ('Black','Oak surround')})

# ---- the portable set in the staff room. Origin under the middle of its feet.
def crt(v,s):
    rubber,grey,graphite,charcoal='2a2c2e','8f8a80','4a4f52','303538'
    for x in (-.165,.165):part(x,0,-.015,.064,.016,.240,rubber,'padded')
    # The tube behind, the deep front, and the surround the glass sits in.
    soft(0,.014,-.036,.409,.321,.302,grey,rough=.7)
    soft(0,.018,.087,.463,.356,.178,graphite,rough=.6)
    soft(-.026,.058,.172,.358,.279,.025,charcoal,rough=.6)
    for i in range(11):part(-.142+i*.027,.332,-.09,.013,.002,.072,charcoal)
    # Loudspeaker, two knobs and the button with its light.
    for i in range(12):part(.184,.144+i*.011,.176,.050,.004,.005,charcoal)
    for y in (.232,.216):part(.184,y+.075,.180,.020,.020,.014,grey,'ball')
    part(.184,.048,.179,.033,.012,.008,rubber,'padded')
    part(.150,.047,.178,.007,.007,.006,'8fba61' if s!='Off' else 'e85c44','bulb')
    # Rabbit ears.
    part(0,.317,-.136,.097,.037,.061,charcoal,'ball')
    for k in (-1,1):
        stem((k*.018,.338,-.136),(k*.116,.472,-.153),.004,METAL)
        stem((k*.116,.472,-.153),(k*.174,.548,-.163),.002,METAL)
    if s=='Off':
        soft(-.026,.076,.180,.332,.243,.014,'191d20',rough=.10)
        parts.append(['box','2c3439',-.085,.215,.1875,.040,.150,.0006,0,.1,-20])
    else:
        soft(-.026,.076,.180,.332,.243,.012,'191d20',rough=.2)
        parts.append(['broadcast','8fb8c0',-.026,.1975,.1872,.312,.226,.001,0,.5,0,0,dict(cells=[2,2],rate=1.25)])
asset('staff_crt','Portable CRT television','electronics/office','indoor hotel staff-room lounge tv television screen media channel retro',crt,
      ('Default',),('Off',)+CHANNELS,texture={'Default|'+s:sheet(s) for s in CHANNELS})

# ---- remote. Points along +Z and lies flat on its back.
def remote(v,s):
    body,key={'Black':('23272b','8d9696'),'Hotel white':('e9e5da','587d80')}[v]
    soft(0,0,0,.046,.017,.172,body,rough=.45)
    part(0,.016,.068,.010,.003,.010,'e85c44','round')
    part(0,.016,.036,.030,.003,.030,key,'round');part(0,.018,.036,.013,.003,.013,body,'round')
    for i in range(3):
        for j in range(4):part((i-1)*.0125,.0162,.004-j*.0135,.0085,.0025,.0075,key)
    for x in (-.0125,.0125):part(x,.0162,-.062,.0085,.003,.020,key,'padded')
    part(0,.007,.0865,.020,.008,.003,'5a1f2a')
asset('tv_remote','TV remote','props/personal','indoor hotel bedroom tv television remote control portable electronics',remote,('Black','Hotel white'),
      uses={v:[['tv_remote','Flick through channels']] for v in ('Black','Hotel white')})

# ---- ironing board. Long axis on Z, nose at -Z. Work from the -X side.
BOARD=.86
def outline(z):
    """Half width along the board, tapering to a rounded nose."""
    if z>-.30:return .180
    t=min(1,(-.30-z)/.38);return .180*math.sqrt(max(.03,1-t**2.4))
LEGS={'legs_a':(.42,-.36),'legs_b':(-.42,.36)}
def rotate(rows,pivot,pitch,move=(0,0,0)):
    """Apply a part track offset to a baked recipe, turning about X."""
    a=math.radians(pitch);c,s=math.cos(a),math.sin(a)
    for r in rows:
        r+=[.76,0,0][len(r)-9:]
        y,z=r[3]-pivot[1],r[4]-pivot[2]
        r[3]=round(pivot[1]+y*c-z*s+move[1],5);r[4]=round(pivot[2]+y*s+z*c+move[2],5);r[2]=round(r[2]+move[0],5)
        if abs(r[8])<1e-6:r[11]=round(r[11]+pitch,4)
        else:
            # Stems along the leg carry yaw and tilt. Rebuild their lean.
            y0=math.radians(r[8]);t=math.radians(r[10])
            up=(-math.sin(t)*math.cos(y0),math.cos(t),math.sin(t)*math.sin(y0))
            up=(up[0],up[1]*c-up[2]*s,up[1]*s+up[2]*c)
            r[10]=round(-math.degrees(math.acos(max(-1,min(1,up[1])))),4);r[8]=round(math.degrees(math.atan2(-up[2],up[0])),4)
# How the legs and the whole board move between the two states.
FOLD_LEG={'legs_a':(47.1,(0,0,.02)),'legs_b':(-47.1,(0,0,-.20))}
UPRIGHT=(84,(0,.555,-.86))
def board(v,s):
    cover,trim={'Marina stripe':('e6e1d2','7d9e9a'),'Terracotta dots':('ebd7b6','b87768')}[v]
    rows={}
    for name,(top,foot) in LEGS.items():
        first=len(parts);w=.135 if name=='legs_a' else .105
        for x in (-w,w):stem((x,BOARD-.035,top),(x*1.25,.022,foot),.011,METAL)
        parts.append(['round',METAL,0,.022,foot,.022,w*2.5+.10,.022,0,.36,-90])
        for x in (-w*1.25-.05,w*1.25+.05):parts.append(['round',DARK,x,.022,foot,.034,.034,.034,0,.7,-90])
        rows[name]=range(first,len(parts))
    # Iron, resting on its heel at the right-hand end.
    first=len(parts)
    x,z=.02,.46;y=BOARD+.020
    soft(x,y+.012,z,.112,.018,.205,'d5dad8',rough=.3)
    for i in range(5):part(x,y+.006,z-.050-i*.022,.112*(1-(i/5)**2),.022,.026,'d5dad8')
    soft(x,y+.028,z+.012,.098,.044,.170,TEAL,rough=.4);soft(x,y+.028,z-.075,.060,.034,.060,TEAL,rough=.4)
    for dz in (-.045,.080):soft(x,y+.066,z+dz,.026,.052,.026,DEEP)
    soft(x,y+.110,z+.018,.030,.026,.165,DEEP);part(x,y+.134,z-.020,.016,.006,.022,RED,'ball')
    part(x,y+.074,z+.100,.018,.018,.030,DARK,'ball')
    rows['iron']=range(first,len(parts))
    # Rails, padded cover and heel rest.
    for x in (-.10,.10):part(x,BOARD-.040,-.04,.018,.018,1.02,METAL)
    n=22
    for i in range(n):
        z0=-.68+1.02*i/n;z1=z0+1.02/n;h=max(outline(z0),outline(z1))
        part(0,BOARD-.022,(z0+z1)/2,h*2-.006,.014,z1-z0+.002,METAL)
        part(0,BOARD-.008,(z0+z1)/2,h*2,.026,z1-z0+.001,trim if v=='Marina stripe' and i%2 else cover);parts[-1].append(.95)
    if v=='Terracotta dots':
        for i in range(9):
            z=-.58+i*.105
            for x in ((-.11,0,.11) if i%2 else (-.06,.06)):
                if abs(x)<outline(z)-.03:part(x,BOARD+.0175,z,.028,.0015,.028,trim,'round')
    for x in (-.075,.025,.115):part(x,BOARD-.018,.455,.010,.010,.24,METAL)
    for z in (.36,.57):part(.02,BOARD-.018,z,.22,.010,.010,METAL)
    soft(.02,BOARD-.002,.475,.17,.014,.21,'c8804f')
    if s=='Folded':
        for name,(pitch,move) in FOLD_LEG.items():rotate([parts[i] for i in rows[name]],(0,BOARD-.035,LEGS[name][0]),pitch,move)
        rotate(parts,(0,0,0),*UPRIGHT)
def groups():
    return {'legs_a':dict(pivot=[0,BOARD-.035,.42],indices=list(range(0,5))),'legs_b':dict(pivot=[0,BOARD-.035,-.42],indices=list(range(5,10))),
            'iron':dict(pivot=[.02,BOARD+.03,.46],indices=list(range(10,23)))}
asset('ironing_board','Ironing board','equipment/housekeeping','indoor hotel bedroom laundry iron ironing linen housekeeping clothes',board,
      ('Marina stripe','Terracotta dots'),('Unfolded','Folded'),moving_parts=groups())

# ---- something to iron
def pillowcase(v,s):
    neat=s=='Folded'
    part(0,0,0,.19 if neat else .38,.055 if neat else .010,.185 if neat else .74,LINEN,'cloth')
    parts[-1]+=[.96,0,0,dict(size=[.38,.74],fold=2 if neat else 0,crease=1 if neat else 0,rumple=0 if neat else .10)]
def linen_print(trim):
    im=Image.new('RGB',(96,152),rgb('f6f2e8'));d=ImageDraw.Draw(im)
    for x,w in ((12,3),(18,1)):
        d.rectangle([x,x,95-x,151-x],outline=rgb(trim),width=w)
    out=io.BytesIO();im.save(out,'PNG');return base64.b64encode(out.getvalue()).decode()
TRIMS={'Teal trim':TEAL,'Rose trim':RED}
asset('pillowcase','Pillowcase','props/linen','indoor hotel bedroom laundry linen bedding pillow clothes',pillowcase,tuple(TRIMS),('Laid out','Folded'),
      texture={v+'|'+s:linen_print(c) for v,c in TRIMS.items() for s in ('Laid out','Folded')})
