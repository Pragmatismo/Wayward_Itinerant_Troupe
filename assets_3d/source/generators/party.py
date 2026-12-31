"""For a party after dark: a sign board, lanterns, torches, drums, somewhere to sit and something to drink.

Everything stands on the ground with its front to +Z. A part drawn as a bulb gives out light at
the monkeys' party. The board says where its writing goes and where somebody can sit on top of it.
"""
import json
import math
from kit_recipe import asset,part,parts,place,root,stem,turned

WOOD=('b08a5e','a27b50','bd986c','977247');BARK,DARK,CREAM,GOLD='6f5136','3a2b20','f4ead2','cba667'
ROPE='d8c39a';LEAF=('4f8a45','3f7538','68a052')
def ball(x,y,z,w,h,d,c,yaw=0,kind='ball'):part(x,y-h/2,z,w,h,d,c,kind,yaw)
def leaf(at,long,wide,c,pitch,yaw,roll=0):
    first=len(parts);part(0,0,0,wide,long,.012,c,'leaf');place(first,at,turned(pitch,yaw,roll))
def flower(x,y,z,r,c,face=0):
    first=len(parts)
    for i in range(5):
        a=i*math.tau/5;ball(r*.62*math.cos(a),r*.62*math.sin(a),0,r*.95,r*.95,r*.30,c)
    ball(0,0,r*.16,r*.55,r*.55,r*.4,'f3c24a');place(first,(x,y,z),turned(face))
def rope(a,b,sag,r,c=ROPE,n=10):
    pts=[]
    for i in range(n+1):
        t=i/n;pts.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t-sag*4*t*(1-t),a[2]+(b[2]-a[2])*t))
    for p,q in zip(pts,pts[1:]):stem(p,q,r,c)
    return pts


# ------------------------------------------------------------------ the board
FACE=dict(at=[0,.80,.052],size=[1.74,.86],seat=[0,1.315,.0])
def board(v,s):
    """Planks somebody found on the beach, and one good thick log along the top."""
    for x in (-.93,.93):
        stem((x*1.03,0,.02),(x,1.30,0),.052,BARK);ball(x,1.31,0,.125,.075,.125,'8a6848')
        for y in (.44,1.12):
            for k in range(4):part(x*(1-.004*k),y+k*.017,.0,.128,.015,.128,ROPE,'round')
    y=.355;tall=(.17,.19,.16,.19,.175)
    for i,h in enumerate(tall):
        w=(1.90,1.96,1.88,1.98,1.91)[i];part((.012,-.02,.015,.0,-.012)[i],y,.030,w,h-.010,.034,WOOD[i%4],'padded')
        for x in (-.86,.86):ball(x,y+h*.5,.050,.018,.018,.010,DARK)
        y+=h
    # The writing goes on slate, so that it can be read from across a dance floor.
    part(0,FACE['at'][1]-FACE['size'][1]/2-.035,.040,FACE['size'][0]+.07,FACE['size'][1]+.07,.012,'2f2a26' if v=='Slate' else 'e9d9b4','padded')
    part(0,FACE['at'][1]-FACE['size'][1]/2,.046,FACE['size'][0],FACE['size'][1],.006,'26332f' if v=='Slate' else 'f3e7c9','padded')
    # Sat on by a better class of monkey.
    first=len(parts);part(0,-1.04,0,.105,2.08,.105,'8a6848','round');place(first,(0,1.268,0),turned(0,0,90))
    for x in (-1.04,1.04):
        first=len(parts);part(0,-.004,0,.098,.008,.098,'d2b083','round');place(first,(x,1.268,0),turned(0,0,90))
    for i in range(9):
        x=-.88+i*.22
        if abs(x)>.30:leaf((x,1.275,.050),.20,.085,LEAF[i%3],150,0,(i%2*2-1)*28);leaf((x+.05,1.275,.052),.17,.075,LEAF[(i+1)%3],158,0,(i%2*2-1)*-34)
    for x,c,r in ((-.80,'e8597a',.050),(-.60,'f49a3f',.042),(-.44,'fbf3e4',.036),(.44,'f49a3f',.040),(.62,'e8597a',.048),(.82,'fbf3e4',.042)):flower(x,1.262,.075,r,c,-8)


# ------------------------------------------------------------------ light
SHADES={'Paper lanterns':('f6a545','ee6f5c','f7d774','e85d8a','fbe9c4'),'Sea glass':('63c6c0','8fd8a6','f4e7b8','5aa9d6','b7e3dc'),'Fairy lights':('ffd98a',)*5}
def lantern(x,y,z,c,big=1.):
    r=.125*big;ball(x,y-r*1.05,z,r*1.9,r*1.75,r*1.9,c,0,'bulb')
    for h,w in ((-.18,.62),(-1.96,.56)):part(x,y+r*h-.008*big,z,r*w*1.5,.020*big,r*w*1.5,'4a3524','round')
    for t in (-.55,-1.05,-1.55):
        k=math.sqrt(max(0,1-((t+1.05)/.92)**2));part(x,y+r*t-.002,z,r*1.94*k+.004,.0045,r*1.94*k+.004,'b5703a' if c!='fbe9c4' else 'c9a878','round')
    stem((x,y,z),(x,y+.05*big,z),.004,DARK);stem((x,y-r*2.05,z),(x,y-r*2.8,z),.006*big,c)
def lights(v,s):
    n=5 if v!='Fairy lights' else 15;a,b=(-2.,2.28,0),(2.,2.28,0)
    if s=='On poles':
        for x in (-2,2):
            stem((x*1.02,0,0),(x,2.34,0),.028,'c9a96a');ball(x,2.36,0,.075,.055,.075,'a88746')
            for y in (.5,1.0,1.5,2.0):part(x*(1+.02*(1-y/2.34)),y,0,.066,.016,.066,'a88746','round')
    pts=rope(a,b,.42,.0055,'4a3f35',20)
    for i in range(n):
        t=(i+.5)/n;x=a[0]+(b[0]-a[0])*t;y=a[1]-.42*4*t*(1-t)
        if n==5:lantern(x,y-.04,0,SHADES[v][i],(1,1.2,.95,1.15,1.05)[i])
        else:ball(x,y-.035,0,.044,.058,.044,'ffe2a0',0,'bulb');part(x,y-.012,0,.022,.020,.022,DARK,'round')

def one_lantern(v,s):
    c=SHADES[v][{'Paper lanterns':0,'Sea glass':0}[v]]
    if s=='Hanging':lantern(0,.36,0,c,1.2)
    else:
        # On a crook in the ground.
        stem((0,0,0),(0,1.05,0),.014,DARK);pts=[(0,1.05,0)]+[(.13-.13*math.cos(q),1.05+.13*math.sin(q),0) for q in [math.pi*i/8 for i in range(1,8)]]
        for p,q in zip(pts,pts[1:]):stem(p,q,.012,DARK)
        lantern(.245,1.02,0,c,1.05)

def torch(v,s):
    h={'Tall':1.65,'Short':.85}[v];stem((0,0,0),(0,h,0),.024,'c9a96a')
    for i in range(int(h/.28)):part(0,.2+i*.28,0,.058,.014,.058,'a88746','round')
    first=len(parts);part(0,0,0,.15,.20,.15,'8a6a3c','cone');place(first,(0,h+.12,0),turned(180))
    for i in range(3):part(0,h-.02+i*.045,0,.085+.030*i,.012,.085+.030*i,ROPE,'round')
    part(0,h+.118,0,.142,.016,.142,DARK,'round')
    if s=='Lit':
        for x,y,z,w,t,c in ((0,.215,0,.115,.20,'f7842c'),(.018,.245,.010,.070,.20,'ffb545'),(-.016,.205,-.006,.075,.15,'ffb545'),(0,.195,.012,.050,.11,'fff0b0')):ball(x,h+y,z,w,t,w,c,0,'bulb')


# ------------------------------------------------------------------ a band, and somewhere to sit
def drums(v,s):
    """Half a coconut each, with something stretched over it. Made for somebody forty centimetres high."""
    a,b={'Coconut':('6f4a2c','8b6038'),'Painted':('c0483f','2f8f8c')}[v]
    for x,r,h,c in ((-.076,.066,.185,a),(.080,.078,.175,b)):
        for i in range(6):
            t=i/5;w=2*r*(.70+.30*math.sin(math.pi*(.18+.62*t)));part(x,h*t*.86,.145,w,h*.175,w,c if v=='Coconut' or i%2 else CREAM,'round')
        part(x,h-.018,.145,2*r+.012,.018,2*r+.012,ROPE,'round');part(x,h-.002,.145,2*r-.004,.006,2*r-.004,CREAM,'round')
    part(0,.075,.145,.060,.050,.050,BARK,'padded')

def log(v,s):
    wide={'Long':1.30,'Short':.62}[v];first=len(parts);part(0,-wide/2,0,.205,wide,.195,BARK,'round');place(first,(0,.100,0),turned(0,0,90))
    for k in range(5):
        first=len(parts);part(0,-wide*.42+.02*k,0,.022,wide*(.70-.06*k),.010,('5c432c','806042')[k%2],'padded');a=math.radians(-60+k*32);place(first,(.02*(k-2),.100+.099*math.cos(a),.095*math.sin(a)),turned(math.degrees(a)-90+90*0,0,90))
    for x in (-1,1):
        for r,c in ((.196,'d2b083'),(.140,'bd9763'),(.080,'d2b083')):first=len(parts);part(0,-.002,0,r,.004,r*.95,c,'round');place(first,(x*(wide/2+.002+.002*(.2-r)*10),.100,0),turned(0,0,90))
    stem((wide*.24,.15,-.03),(wide*.30,.27,-.09),.020,BARK);leaf((wide*.30,.26,-.09),.10,.05,LEAF[0],-20,30);leaf((wide*.31,.25,-.08),.09,.045,LEAF[2],30,80)

def mat(v,s):
    """Rush, plaited round and round from the middle by somebody with time on their hands."""
    r={'Large':1.45,'Small':.75}[v];n=int(r/.082);c=('d9bf84','c7a767','d9bf84','b5564a','d9bf84','c7a767','2f8f8c')
    for i in range(n,0,-1):q=r*i/n;part(0,.001*(n-i)*.35,0,2*q,.008,2*q,c[(n-i)%len(c)],'round');parts[-1].append(.95)

def punch(v,s):
    c={'Pineapple':('f3c24a','e8597a'),'Hibiscus':('e8597a','fbf3e4'),'Lagoon':('49b3b8','f49a3f')}[v]
    for i in range(5):t=i/4;w=.112*math.sin(math.pi*(.20+.44*t));part(0,.090*t*.9,0,w,.022,w,'6f4a2c' if i%2 else '7d5634','round')
    part(0,.088,0,.106,.010,.106,CREAM,'round');part(0,.094,0,.090,.004,.090,c[0],'round')
    stem((.018,.075,.0),(.042,.165,.010),.0042,'ee6f5c');stem((.042,.165,.010),(.064,.172,.014),.0042,'ee6f5c')
    stem((-.024,.080,.006),(-.040,.160,.010),.0022,'c9a96a')
    first=len(parts);part(0,0,0,.086,.030,.086,c[1],'cone');part(0,.001,0,.088,.002,.088,CREAM,'round');place(first,(-.039,.150,.010),turned(0,0,10))
    flower(.030,.108,.034,.018,c[1],-50)


# ------------------------------------------------------------------ a bough to swing from
BOUGH=dict(hang=[[-.62,1.46,.20],[.66,1.62,.16]],seat=[[.10,1.70,.10]])
def bough(v,s):
    """Bent by the wind into exactly the shape a monkey would have asked for."""
    c={'Driftwood':'8f7a62','Mangrove':'6f5136'}[v]
    def limb(pts,r0,r1):
        n=len(pts)-1
        for i,(p,q) in enumerate(zip(pts,pts[1:])):
            r=r0+(r1-r0)*(i+.5)/n;stem(p,q,r,c);ball(*q,2*r*1.02,2*r*1.02,2*r*1.02,c)
    for a in (20,95,170,250,320):
        a=math.radians(a);limb([(0,.16,0),(.16*math.cos(a),.07,.16*math.sin(a)),(.32*math.cos(a+.3),.0,.32*math.sin(a+.3))],.060,.022)
    limb([(0,.05,0),(-.05,.42,-.02),(.04,.85,.02),(-.02,1.25,.03),(.05,1.62,.06)],.125,.075)
    limb([(-.02,1.25,.03),(-.22,1.42,.10),(-.48,1.485,.17),(-.80,1.50,.22),(-1.08,1.60,.24)],.062,.024)
    limb([(.05,1.62,.06),(.30,1.66,.10),(.62,1.645,.16),(.92,1.70,.18),(1.16,1.84,.18)],.060,.022)
    limb([(.05,1.62,.06),(.0,1.92,.02),(-.12,2.20,-.06)],.060,.026)
    greens=('4f8a45','5d9a4c','3f7538','6fa956')
    for (x,y,z),n,r in (((-1.02,1.80,.18),6,.21),((1.14,2.02,.14),7,.24),((-.12,2.38,-.08),9,.30),((-.50,1.84,.06),4,.17),((.52,2.02,.02),5,.19)):
        for i in range(n):
            a=i*2.4;q=r*(.25+.75*((i*5)%n)/n);k=r*(.95-.25*((i*3)%4)/3)
            ball(x+q*math.cos(a),y+r*.42*math.sin(i*1.9),z+q*.8*math.sin(a),k*1.35,k*.95,k*1.25,greens[i%4],i*40,'crown')
    flower(-.94,1.74,.38,.045,'fbf3e4',0);flower(1.02,1.98,.38,.045,'e8597a',0);flower(.06,2.30,.25,.05,'f49a3f',0);flower(-.40,1.80,.25,.036,'e8597a',0)


# ------------------------------------------------------------------ evening dress, for somebody with a small neck
def bow(v,s):
    c,d={'Black':('23252b','3a3d46'),'Burgundy':('8c2338','6d1a2b'),'Gold':('d9a93a','b5862a'),'Spotted':('2f8f8c','257371')}[v]
    for x in (-1,1):
        first=len(parts);part(0,0,0,.032,.046,.016,c,'cone');place(first,(x*.026,.024,0),turned(0,0,x*90));ball(x*.036,.024,0,.022,.044,.018,c)
        if v=='Spotted':
            for y in (.012,.026,.038):ball(x*.034,y,.009,.006,.006,.003,'f4ead2')
    ball(0,.024,.003,.018,.021,.021,d)
def monocle(v,s):
    n=14
    for i in range(n):
        a,b=i*math.tau/n,(i+1)*math.tau/n;stem((.021*math.cos(a),.003,.021*math.sin(a)),(.021*math.cos(b),.003,.021*math.sin(b)),.0022,GOLD)
    part(0,.002,0,.040,.002,.040,'dfeef2','round')
    pts=[(.021+.010*i,.002,.012*math.sin(i*.9)) for i in range(8)]
    for p,q in zip(pts,pts[1:]):stem(p,q,.0013,GOLD)
def cape(v,s):
    c={'Crimson':'a3203a','Midnight':'28315a','Emerald':'1f6b50'}[v]
    for i,(w,d) in enumerate(((.30,.24),(.29,.23),(.285,.225))):part(0,.022*i,.004*i,w,.024,d,c,'padded')
def crown(v,s):
    a,b={'Hibiscus':('e8597a','f49a3f'),'Daisy':('fbf3e4','f7d774')}[v];n=9
    for i in range(18):
        q,p=i*math.tau/18,(i+1)*math.tau/18;stem((.064*math.sin(q),.010,.066*math.cos(q)-.008),(.064*math.sin(p),.010,.066*math.cos(p)-.008),.0045,'4f8a45')
    for i in range(n):
        q=i*math.tau/n;first=len(parts);flower(0,0,0,.0165 if i%2 else .021,a if i%2==0 else b);place(first,(.068*math.sin(q),.013,.070*math.cos(q)-.008),turned(0,math.degrees(q)))
    for i in range(n):q=(i+.5)*math.tau/n;leaf((.070*math.sin(q),.012,.072*math.cos(q)-.008),.030,.016,LEAF[i%3],70,math.degrees(q))


if __name__=='__main__':
    F='decor/party';T='party evening beach celebration lights outdoor '
    asset('party_board','Party sign board',F,T+'sign board notice slate driftwood',board,variants=('Slate','Parchment'))
    asset('lantern_string','String of lanterns',F,T+'lantern lamp string festoon hanging paper',lights,variants=tuple(SHADES),states=('On poles','Just the line'))
    asset('party_lantern','Paper lantern',F,T+'lantern lamp paper hanging',one_lantern,variants=('Paper lanterns','Sea glass'),states=('On a crook','Hanging'))
    asset('party_torch','Bamboo torch',F,T+'torch flame fire tiki bamboo',torch,variants=('Tall','Short'),states=('Lit','Out'))
    asset('coconut_drums','Coconut drums',F,T+'music drum bongo coconut band instrument',drums,variants=('Coconut','Painted'))
    asset('party_log','Log to sit on',F,T+'log seat bench wood driftwood',log,variants=('Long','Short'))
    asset('dance_mat','Rush mat',F,T+'mat rug dance floor woven rush',mat,variants=('Large','Small'))
    asset('party_bough','Bough to swing from',F,T+'tree branch bough climb swing driftwood',bough,variants=('Mangrove','Driftwood'))
    C='props/clothing';E='clothing evening formal party accessory '
    asset('bow_tie','Bow tie',C,E+'bow tie neck',bow,variants=('Black','Burgundy','Gold','Spotted'))
    asset('monocle','Monocle',C,E+'monocle eyeglass glasses lens valuable',monocle)
    asset('opera_cape','Opera cape',C,E+'cape cloak cloth opera',cape,variants=('Crimson','Midnight','Emerald'))
    asset('flower_crown','Flower crown',C,E+'flowers crown garland headwear hat',crown,variants=('Hibiscus','Daisy'))
    asset('coconut_punch','Coconut punch','props/food','drink drinks cocktail coconut party beach straw umbrella',punch,variants=('Pineapple','Hibiscus','Lagoon'))
    # Where a monkey sits, hangs on or plays, for anybody who has some to put there.
    for key,extra in {'party_board':dict(board={k:FACE[k] for k in('at','size')},troupe=dict(seat=[FACE['seat']])),'party_bough':dict(troupe=BOUGH),'party_log':dict(troupe=dict(seat=[[-.36,.198,.01],[.36,.198,.01]])),'coconut_drums':dict(troupe=dict(drum=[[0,0,0]]))}.items():
        f=root/F/(key+'.kit');d=json.loads(f.read_text());d.update(extra);f.write_text(json.dumps(d,separators=(',',':'))+'\n')
