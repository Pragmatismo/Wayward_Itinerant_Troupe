"""Everything that happens in the hotel shop: looking along the shelves, picking things up,
trying them on, paying, and the assistant on the till, at the boxes and at the shelves.

Written in the place of whoever is doing it: X is to their left, Y is up and Z is ahead of
them, in metres from where they stand. Sizes match gift_shop.py, sunward_stores.py,
shop_drinks.py and kitchen.py.
"""
import json
import math
from pose_kit import HIP,ROOT,edge,node,pose,stand,tracks,write

FORMAT='wayward-interaction-1'
HERE=[0,0,0,0]
def read(path):return json.loads((ROOT/'animations'/path).read_text())
def kit(asset):return json.loads(next((ROOT/'library').glob('**/%s.kit'%asset)).read_text())


# --- Holding things ----------------------------------------------------------
# How each kind of thing sits in the hand, and where it is held on the way to the till.
# turn is how it faces its owner. grip is for the right hand once it is turned that way.
HOLD={
    'bottle':dict(at=(-.17,.96,.30),turn=(0,180,0),grip=[.038,.10,0,75,180,0]),
    'small':dict(at=(-.16,.99,.30),turn=(0,180,0),grip=[.036,.065,0,75,180,0]),
    'card':dict(at=(-.12,1.04,.29),turn=(38,180,0),grip=[.082,.0,.012,108,180,0]),
    'shades':dict(at=(-.12,1.02,.30),turn=(0,180,0),grip=[.074,.03,-.03,70,180,0]),
    'fold':dict(at=(0,1.0,.31),turn=(0,180,0),grip=[.15,.02,.05,70,180,0],two=True),
    'ball':dict(at=(0,.93,.36),turn=(0,180,0),grip=[.158,.16,0,72,180,0],two=True),
}
SAMPLE={'bottle':('island_spirits',"Captain's Regret dark rum",'Default'),'small':('sun_lotion','Default','Default'),
        'card':('island_postcard','Default','Default'),'shades':('beach_shades','Red','Default'),
        'fold':('drying_swimwear','Swim shorts','Folded'),'ball':('beach_ball','Default','Default')}
def other(g):return [-g[0],g[1],g[2],g[3],-g[4],-g[5]]
def thing(kind,keys,goods=None,grip=None):
    a,v,s=goods or SAMPLE[kind];g=grip or HOLD[kind]['grip']
    return dict(asset=a,variant=v,state=s,grip_R=g,grip_L=other(g),keys=[[f,where,*[round(n,4) for n in p],*[(n+180)%360-180 for n in t],r,l] for f,where,p,t,r,l in keys])
def key(kind,f,p,turn=None,right=1,left=None):
    h=HOLD[kind]
    return (f,'stage',p,turn or h['turn'],right,(right if h.get('two') else 0) if left is None else left)
AWAY=(0,-9,0)
def gone(f):return (f,'stage',AWAY,(0,0,0),0,0)


def carrying():
    """The walk and the wait with a hand full of shopping."""
    def save(name,title,props):
        for prefix,base in (('carry_','walk'),('hold_','idle')):
            d=read('default/basic/%s.caj'%base)
            d['name']={'carry_':'Walk with ','hold_':'Wait with '}[prefix]+title
            d['props']=props(prefix,d['frames'])
            (ROOT/('animations/default/prop/%s%s.caj'%(prefix,name))).write_text(json.dumps(d)+'\n')
    for kind,h in HOLD.items():
        save('shop_'+kind,{'bottle':'a bottle','small':'something small','card':'a postcard','shades':'sunglasses','fold':'folded clothes','ball':'a beach ball'}[kind],
             lambda prefix,n:[thing(kind,[key(kind,0,h['at'])])])
    def bag(prefix,n):
        # Hanging from the handles, swinging a little out of step with the arm.
        keys=[(f,'stage',(-.25,.315,.03+(.07*math.cos(2*math.pi*f/n) if prefix=='carry_' else 0)),(round(-7*math.cos(2*math.pi*f/n),1) if prefix=='carry_' else 0,90,0),1,0) for f in range(0,n,3)]
        return [thing('bag',keys,('gift_bag','Default','Default'),BAG)]
    save('gift_bag','a shopping bag',bag)
BAG=[0,.43,0,20,-90,0]


# --- At a shelf --------------------------------------------------------------
# Chin on knuckles, elbow in the other palm.
PONDER={'R':(-14,-10,-136,22),'L':(-14,-6,-84,58)}
def me(R=None,L=None,x=0,z=0,down=0,**k):
    """Standing here with the feet where they are. x and z lean the hips, down bends the knees."""
    h={s:p for s,p in (('R',R),('L',L)) if p}
    return pose([x,HIP-.012-down,z],0,feet={'L':(.095,0,0),'R':(-.095,0,0)},hands=h or None,**k)
START=stand(0,0,0)
def act(label,frames,keys,props=None,**extra):
    out=edge(HERE,label,'standing','standing',frames,keys,start=START)
    if props:out['props']={'guest':props}
    return {**out,**extra}
def loop(label,keys,a,b,frames,seconds,**extra):
    """The first and last keys inside the marks are the same pose."""
    return {**act(label,frames,keys,**extra),'loop_start':a,'loop_end':b,'repeat_seconds':seconds}


def browse(y,z,wide=.45):
    """Along one shelf and back with a finger, then a think about it."""
    far=(-wide*.48,y+.02,z-.16);near=(wide*.40,y+.02,z-.16)
    lean=max(4,min(20,(1.30-y)*26))
    look=me(head=(10,18,0),spine=lean*.6,x=.02)
    return loop('Look along the shelf',[
        (10,me(spine=lean*.4,head=(8,8,0))),(24,look),
        (42,me(R=near,spine=lean,head=(12,12,0),twist=6,z=.03)),
        (62,me(R=far,spine=lean,head=(12,-22,0),twist=-6,z=.03,x=-.03)),
        (76,me(R=(far[0]*.8,y+.10,z-.24),spine=lean*.8,head=(10,-16,0),x=-.03)),
        (96,me(arms=PONDER,spine=2,head=(6,-12,5),x=-.03)),
        (124,me(arms=PONDER,spine=1,head=(2,14,-5),x=-.01)),
        (142,me(R=(-.12,1.20,.24),L=(.12,1.0,.22),spine=lean*.4,head=(8,20,0),x=.01)),
        (160,look),(170,me(spine=2,head=(5,8,0)))],24,160,181,[7,16])


def low(y,z):
    """Down on their haunches for the bottom shelf, one hand on a knee."""
    def down(R=None,head=(0,0,0),x=0,s=20):
        return pose([x,.47,-.13],0,feet={'L':(.13,0,.07),'R':(-.12,.02,-.10)},hands={'L':(.17,.50,.24),'R':R or (-.15,.52,.21)},spine=s,head=head,toes={'R':28})
    look=down(head=(8,14,0))
    return loop('Look at the bottom shelf',[
        (16,me(down=.20,z=-.06,spine=20,head=(14,0,0))),(30,down(head=(12,0,0))),(36,look),
        (56,down(R=(.10,y+.12,z-.15),head=(16,8,0),s=26)),(78,down(R=(-.20,y+.12,z-.15),head=(16,-16,0),s=26)),
        (100,down(head=(4,-20,4))),(124,down(R=(-.10,.64,.20),head=(6,4,-6))),(144,look),
        (156,down(head=(-4,0,0))),(170,me(down=.20,z=-.06,spine=20,head=(4,0,0)))],36,144,186,[8,15])


def grab(kind,p,turn=None):
    """Reaching for it: the lean, and the hand on the way there. p is where it stands."""
    lean=max(6,min(26,(1.34-p[1])*30))
    out=[(12,me(spine=lean*.7,head=(12,-p[0]*30 if p[0] else 0,0),z=.04)),(20,me(spine=lean,head=(12,0,0),z=.06))]
    if HOLD[kind].get('two'):
        out=[(12,me(R=(p[0]-.2,p[1]+.18,p[2]-.22),L=(p[0]+.2,p[1]+.18,p[2]-.22),spine=lean*.7,head=(12,0,0),z=.04)),(20,me(spine=lean,head=(14,0,0),z=.07))]
    return out


EYE={'bottle':((-.05,1.16,.31),(-14,180,0)),'small':((-.05,1.20,.30),(-14,180,0)),'card':((-.03,1.24,.33),(62,180,0)),
     'shades':((-.04,1.22,.31),(-10,180,0)),'fold':((0,1.08,.33),(30,180,0)),'ball':((0,1.06,.36),(0,180,0))}
def pick(kind,p,shelf=None,goods=None):
    """Prop keys from the shelf to in front of the face, by frame 42."""
    at=shelf or HOLD[kind]['turn'];up,turn=EYE[kind]
    return [key(kind,0,p,at,0),key(kind,13,p,at,0),key(kind,21,p,at,1),key(kind,26,(p[0],p[1]+.035,p[2]-.03),at,1),
            key(kind,34,((p[0]+up[0])/2,(p[1]+up[1])/2+.05,(p[2]+up[2])/2-.03),tuple((a+b)/2 for a,b in zip(at,turn))),key(kind,42,up,turn)]
def take(kind,p,shelf=None,goods=None,gives=None):
    """That one, please."""
    h=HOLD[kind];up,turn=EYE[kind]
    props=[thing(kind,pick(kind,p,shelf)+[key(kind,58,up,turn),key(kind,76,h['at']),key(kind,84,h['at'])],goods)]
    body=grab(kind,p)+[(34,me(spine=5,head=(12,0,0))),(44,me(spine=2,head=(15,0,3))),(60,me(spine=1,head=(13,0,-3))),(72,me(spine=0,head=(2,0,0)))]
    return act('Take one',85,body,props,gives=[(goods or SAMPLE[kind])[0]],excluded_states=['Empty'],asks=True)
def inspect(kind,p,shelf=None,goods=None):
    """Up to the light, round the back for the small print, and home again."""
    up,turn=EYE[kind];x,y,z=up
    back=[key(kind,132,(p[0],p[1]+.04,p[2]-.03),shelf),key(kind,139,p,shelf),key(kind,146,p,shelf,0),key(kind,168,p,shelf,0)]
    if kind=='ball':
        # A squeeze, and up it goes.
        mid=[key(kind,52,(0,1.04,.33),turn),key(kind,58,(0,1.02,.31),turn),key(kind,64,(0,1.05,.35),turn),key(kind,72,(0,.96,.36),turn),key(kind,77,(0,1.22,.37),turn),
             key(kind,79,(0,1.34,.37),(20,180,0),0),key(kind,86,(0,1.55,.37),(80,180,0),0),key(kind,93,(0,1.34,.37),(140,180,0),0),key(kind,95,(0,1.24,.37),(160,180,0),1),
             key(kind,101,(0,.98,.36),(180,180,0)),key(kind,112,up,(180,180,0))]
        look=[(44,me(head=(12,0,0))),(58,me(head=(14,0,5))),(72,me(down=.05,head=(8,0,0))),(80,me(head=(-14,0,0))),(88,me(head=(-20,0,0))),(100,me(down=.05,head=(6,0,0))),(114,me(head=(4,0,-4)))]
        back=[key(kind,132,(p[0],p[1]+.04,p[2]-.03),(180,180,0)),key(kind,139,p,(180,180,0)),key(kind,146,p,(180,180,0),0),key(kind,168,p,(180,180,0),0)]
        label='Try the bounce'
    elif kind in ('bottle','small'):
        round_=lambda a,t:(turn[0],180+a,t)
        mid=[key(kind,56,(x,y+.02,z),round_(8,4)),key(kind,72,(x+.01,y+.01,z-.02),round_(100,0)),key(kind,80,(x+.02,y,z-.02),round_(165,-4)),key(kind,100,(x+.02,y+.015,z-.03),round_(175,3)),key(kind,114,(x,y,z),round_(20,0))]
        look=[(44,me(L=(.12,1.08,.26),head=(13,-3,3),spine=2)),(62,me(L=(.10,1.10,.28),head=(16,-3,-3),spine=3)),(82,me(L=(.06,1.14,.28),head=(18,-3,5),spine=5)),(102,me(L=(.06,1.13,.28),head=(17,-3,0),spine=5)),(116,me(head=(4,0,0),spine=2))]
        label='Read the label'
    else:
        mid=[key(kind,60,(x+.01,y+.02,z-.01),(turn[0]+6,180,3)),key(kind,84,(x-.01,y+.01,z+.03),(turn[0]-8,180,-3)),key(kind,112,(x,y,z),turn)]
        look=[(44,me(L=(.10,1.06,.26),head=(13,0,3),spine=2)),(66,me(L=(.10,1.06,.26),head=(15,0,-4),spine=3)),(90,me(L=(.10,1.06,.26),head=(13,0,5),spine=1)),(114,me(head=(4,0,0)))]
        label={'card':'Read a postcard','shades':'Look at a pair','fold':'Feel the material'}[kind]
    # The nearest hand does the putting back.
    lean=max(6,min(26,(1.34-p[1])*30))
    body=grab(kind,p)+[(34,me(spine=6,head=(12,0,0)))]+look+[(130,me(spine=lean,head=(13,0,0),z=.06)),(142,me(spine=lean*.9,head=(10,0,0),z=.05)),(156,me(spine=3,head=(4,0,0)))]
    return act(label,169,body,[thing(kind,pick(kind,p,shelf)+mid+back,goods)],excluded_states=['Empty'])


def try_on(p):
    """The glasses come off the rack, go round, and on. Then the mirror that is not there."""
    kind='shades';side=[-.076,.012,-.035,-20,0,0]
    first=pick(kind,p)+[key(kind,50,(0,1.30,.27),(0,180,0),1,0),key(kind,55,(0,1.33,.26),(0,95,0),1,0),gone(56)]
    last=[gone(0),gone(55),(56,'stage',(0,1.33,.26),(0,85,0),1,1),(60,'stage',(0,1.36,.25),(0,10,0),1,1),(61,'mouth',(0,-.12,.15),(0,0,0),1,1),(70,'mouth',(0,.045,.07),(0,0,0),1,1),(75,'mouth',ON,(0,0,0),1,1),(80,'mouth',ON,(0,0,0),0,0),
          (143,'mouth',ON,(0,0,0),0,0),(148,'mouth',ON,(0,0,0),1,1),(154,'mouth',(0,.045,.07),(0,0,0),1,1),(162,'mouth',(0,-.12,.15),(0,0,0),1,1),(163,'stage',(0,1.36,.25),(0,10,0),1,1),(167,'stage',(0,1.33,.26),(0,85,0),1,1),gone(168)]
    back=[gone(0),gone(167),key(kind,168,(0,1.33,.26),(0,95,0),1,0),key(kind,174,(-.04,1.28,.28),(0,180,0),1,0),key(kind,190,(p[0],p[1]+.03,p[2]-.03)),key(kind,197,p),key(kind,204,p,None,0),key(kind,222,p,None,0)]
    lean=max(6,min(20,(1.34-p[1])*26))
    body=grab(kind,p)+[(34,me(spine=5,head=(12,0,0))),(46,me(L=(.10,1.24,.22),head=(14,0,0))),(62,me(head=(8,0,0))),(74,me(head=(0,0,0))),
        # Adjust, left profile, right profile, hands on hips.
        (84,me(R=(-.12,1.50,.13),L=(.12,1.50,.13),head=(-4,0,0))),(96,me(R=(-.24,1.06,.02),L=(.24,1.06,.02),head=(-6,34,-4),twist=10,x=.02)),(112,me(R=(-.24,1.06,.02),L=(.24,1.06,.02),head=(-6,30,-4),twist=10,x=.02)),
        (124,me(R=(-.24,1.06,.02),L=(.24,1.06,.02),head=(-6,-34,4),twist=-10,x=-.02)),(136,me(R=(-.24,1.06,.02),L=(.24,1.06,.02),head=(-8,-30,4),twist=-10,x=-.02)),
        (146,me(R=(-.10,1.50,.15),L=(.10,1.50,.15),head=(0,0,0))),(162,me(head=(6,0,0))),(176,me(spine=3,head=(12,0,0))),(188,me(spine=lean,head=(12,0,0),z=.05)),(200,me(spine=lean,head=(9,0,0),z=.05)),(212,me(spine=2,head=(4,0,0)))]
    return act('Try on some sunglasses',223,body,[thing(kind,first),thing(kind,last,grip=side),thing(kind,back)],excluded_states=['Empty'])
ON=(0,.048,.012)


def restock(kind,p,shelf=None,goods=None):
    """On to the shelf, then square up the rest of the row and step back to admire it."""
    h=HOLD[kind];lean=max(6,min(28,(1.34-p[1])*30))
    props=[thing(kind,[key(kind,0,h['at']),key(kind,8,h['at']),key(kind,24,(p[0]*.6,max(p[1]+.09,h['at'][1]*.4+p[1]*.6),p[2]-.12),shelf),key(kind,32,(p[0],p[1]+.02,p[2]),shelf),key(kind,37,p,shelf),key(kind,44,p,shelf,0),key(kind,119,p,shelf,0)],goods)]
    x,y,z=p;reach=z-.15;t=y+.10
    body=[(10,me(spine=3,head=(6,0,0))),(26,me(spine=lean,head=(13,0,0),z=.06)),(40,me(spine=lean,head=(13,0,0),z=.07)),
        (52,me(R=(x-.16,t,reach),L=(x+.18,t,reach),spine=lean,head=(12,10,0),z=.05)),(62,me(R=(x-.10,t,reach+.02),L=(x+.11,t,reach+.02),spine=lean,head=(12,6,0),z=.05)),
        (72,me(R=(x-.24,t,reach),L=(x+.04,t,reach),spine=lean,head=(12,-12,0),z=.05,x=-.03)),(82,me(R=(x-.19,t,reach+.02),L=(x-.02,t,reach+.02),spine=lean,head=(12,-14,0),z=.05,x=-.03)),
        (98,me(R=(-.24,1.05,.03),L=(.24,1.05,.03),spine=-3,head=(4,6,4),z=-.03)),(110,me(spine=-1,head=(2,0,-3)))]
    return act('Put it on the shelf',120,body,props,consumes=[(goods or SAMPLE[kind])[0]])


def fixture(asset,width,front,kinds,variants=None,extra=None,high=1.0,bottom=None,gap=.44,deep=.10,own=None):
    """Two people side by side at anything wide enough. kinds: {variant: (kind, place, how it stands, goods)}."""
    z=round(front+gap,3);reach=z-(front-deep)
    xs=(.31,-.31) if width>1.1 else (0,)
    slots={('left','right')[i] if len(xs)>1 else 'front':{'guest':[x,0,z,180]} for i,x in enumerate(xs)}
    head=dict(format=FORMAT,asset=asset,roles=['guest'],slots=slots,occupancy='single',start='standing')
    first=list(kinds)[0]
    def goods(v,shop):
        kind,p,shelf,what=kinds[v]
        if shop:return {'restock':restock(kind,p,shelf,what)}
        return {**({'inspect':inspect(kind,p,shelf,what)} if kind!='fold' or not own else {}),'take':take(kind,p,shelf,what)}
    base={'browse':browse(high,front-0+gap) if not own else own['browse']}
    if bottom:base['look_low']=low(bottom,front+gap)
    for k in (own or {}):
        if k!='browse':base[k]=own[k]
    for k,a in (extra or {}).items():base[k]=a
    for shop in (False,True):
        nodes={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(2,3,0),spine=1))],96)}
        d={**head,'variants':{v:{'actions':goods(v,shop)} for v in kinds if v!=first},'nodes':nodes,'actions':{**({} if shop else base),**goods(first,shop)}}
        write('animations/%s/object/%s.caj'%('shop_service' if shop else 'default',asset),d)


# --- Clothes rails -----------------------------------------------------------
def flick(bar,z):
    """Along the hangers one at a time, with a pause at anything loud."""
    y=bar-.13;reach=z-.13
    def at(hand,head,R=None,**k):return me(R=R or (hand,y,reach),L=(hand+.24,y-.02,reach+.01),head=head,spine=5,**k)
    first=at(.02,(6,10,0),x=.02)
    keys=[(12,me(R=(.0,1.30,.30),L=(.2,1.30,.30),spine=3,head=(4,8,0))),(24,first)]
    f=24
    for i,x in enumerate((-.06,-.14,-.22)):
        keys+=[(f+10,at(x+.10,(8,4-i*7,0),(x-.02,y,reach),x=-.01*i)),(f+18,at(x+.08,(9,4-i*7,0),(x+.09,y,reach),x=-.01*i)),(f+26,at(x+.08,(10,2-i*7,4-i*4),(x+.02,y-.05,reach-.06),x=-.01*i))]
        f+=30
    # Feel a hem.
    keys+=[(122,me(R=(-.10,1.02,reach-.02),L=(-.02,1.04,reach),spine=9,head=(20,-4,0),x=-.02)),(136,me(R=(-.11,.99,reach-.04),L=(-.01,1.02,reach-.03),spine=9,head=(22,-4,4),x=-.02)),
           (156,first),(168,me(R=(-.05,1.2,.24),spine=2,head=(4,4,0)))]
    return loop('Go through the rail',keys,24,156,181,[8,18])
def hold_up(goods):
    """Off the rail and up against the light, as anybody does with a shirt."""
    c=read('default/prop/clothes_inspect.caj');lead=22
    t={j:[[r[0]+lead,*r[1:]] for r in rows] for j,rows in c['tracks'].items()}
    reach=tracks(HERE,[(0,START),(10,me(R=(-.05,1.36,.42),L=(.05,1.36,.42),spine=6,head=(8,0,0))),(16,me(R=(-.05,1.33,.40),L=(.05,1.33,.40),spine=6,head=(8,0,0)))])
    out={}
    for j in set(t)|set(reach):
        rows=[r for r in reach.get(j,[]) if 0<r[0]<=16]+t.get(j,[])
        if j=='root':rows=[r for r in reach[j] if r[0]>0]+[[lead,0,0,0,0,0,0]]
        out[j]=[r for r in rows if 0<r[0]<c['frames']+lead-1]
    p=json.loads(json.dumps(c['props'][0]));p.pop('as_held');p['asset'],p['variant'],p['state']=goods
    w=p['cloth'];first,last=w[0][1:],w[-1][1:]
    away=lambda r:[r[0],0,-9,0,*r[4:]]           # nothing in the hand until it reaches the rail
    p['cloth']=[[0,*away(first)],[15,*away(first)],[16,*first]]+[[r[0]+lead,*r[1:]] for r in w[1:-1]]+[[c['frames']+lead-9,*last],[c['frames']+lead-8,*away(last)],[c['frames']+lead-1,*away(last)]]
    p['keys']=[[0,'stage',0,0,0,0,0,0,0,0]]
    return {'label':'Hold one up','from':'standing','to':'standing','frames':c['frames']+lead,'roles':{'guest':out},'props':{'guest':[p]},'excluded_states':['Empty']}
def off_the_rail(goods,z):
    h=HOLD['fold']
    keys=[gone(0),gone(23),key('fold',24,(0,1.12,z-.10),(20,180,0)),key('fold',38,(0,1.10,.36),(20,180,0)),key('fold',54,(0,1.10,.36),(34,180,0)),key('fold',72,h['at']),key('fold',84,h['at'])]
    body=[(10,me(R=(-.08,1.36,z-.14),L=(.08,1.36,z-.14),spine=6,head=(6,0,0))),(20,me(R=(-.12,1.20,z-.14),L=(.12,1.20,z-.14),spine=8,head=(12,0,0),z=.04)),(40,me(spine=3,head=(14,0,0))),(56,me(spine=2,head=(16,0,4))),(72,me(head=(3,0,0)))]
    return act('Take one',85,body,[thing('fold',keys,goods)],gives=[goods[0]],excluded_states=['Empty'],asks=True)
def on_the_rail(goods,z):
    h=HOLD['fold']
    keys=[key('fold',0,h['at']),key('fold',10,h['at']),key('fold',24,(0,1.10,z-.20),(20,180,0)),key('fold',32,(0,1.12,z-.08),(30,180,0)),gone(33)]
    y=1.42;r=z-.13
    body=[(10,me(spine=3,head=(8,0,0))),(30,me(spine=9,head=(12,0,0),z=.05)),(42,me(R=(-.10,y,r),L=(.10,y,r),spine=5,head=(2,0,0))),(54,me(R=(-.22,y,r),L=(.20,y,r),spine=5,head=(3,-10,0))),(66,me(R=(-.10,y,r),L=(.24,y,r),spine=5,head=(3,14,0))),
          (80,me(R=(-.06,1.05,r),L=(.06,1.05,r),spine=8,head=(16,0,0))),(98,me(R=(-.24,1.05,.03),L=(.24,1.05,.03),spine=-3,head=(4,0,4),z=-.03)),(110,me(spine=-1,head=(2,0,-3)))]
    return act('Hang it up',120,body,[thing('fold',keys,goods)],consumes=[goods[0]])
def clothes(asset,bar,stock,half=.42):
    z=.60
    first=list(stock)[0]
    for shop in (False,True):
        def goods(v):
            what=stock[v];folded=(what[0],what[1],'Folded')
            return {'restock':on_the_rail(folded,z)} if shop else {'hold_up':hold_up(what),'take':off_the_rail(folded,z)}
        d=dict(format=FORMAT,asset=asset,roles=['guest'],slots={'left':{'guest':[half,0,z,180]},'right':{'guest':[-half,0,z,180]}},occupancy='single',start='standing',
            variants={v:{'actions':goods(v)} for v in stock if v!=first},nodes={'standing':node(HERE,[(0,START),(48,stand(0,0,0,head=(2,3,0),spine=1))],96)},
            actions={**({} if shop else {'browse':flick(bar,z)}),**goods(first)})
        write('animations/%s/object/%s.caj'%('shop_service' if shop else 'default',asset),d)


# --- The beer chiller --------------------------------------------------------
def cold():
    """The door is hinged on their left. Right hand on the handle, left hand to hold it open."""
    front,hinge,handle=.262,-.332,(.297,.90,.318)
    sx,sz=.24,1.02
    spot=lambda x,y,z:(sx-x,y,sz-z)            # object metres to theirs
    def door(a):
        r=math.radians(a);dx,dz=handle[0]-hinge,handle[2]-front
        return (hinge+dx*math.cos(r)-dz*math.sin(r),handle[1],front+dx*math.sin(r)+dz*math.cos(r))
    def swing(shut):return [[0,0,0,0,0,0,0]]+[[f,0,0,0,0,-a,0] for f,a in ((17,0),(24,16),(32,52),(40,88),(46,104),(shut,104),(shut+8,84),(shut+18,40),(shut+26,8),(shut+30,0))]
    p=spot(.10,.902,.178);step=.14
    near=lambda **k:pose([k.pop('x',0),HIP-.012,k.pop('z',step)],k.pop('yaw',0),feet={'L':(.095,0,step),'R':(-.095,0,step)},hands={s:v for s,v in (('R',k.pop('R',None)),('L',k.pop('L',None))) if v} or None,**k)
    def hand(a,off=.05):
        q=spot(*door(a));return (q[0],q[1],q[2]-off)
    rim=lambda a:spot(*(lambda d:(d[0],1.10,d[2]))(door(a)))
    reach=[(12,me(R=hand(0),spine=12,head=(8,0,0),z=.05)),(17,me(R=hand(0),spine=14,head=(8,0,0),z=.06)),(24,me(R=hand(16),spine=8,head=(8,4,0),z=0)),(32,me(R=hand(52),spine=2,head=(10,8,0),z=-.05,x=-.03)),
           (40,me(R=(.12,.98,.24),L=rim(88),spine=0,head=(10,12,0),z=-.05,x=-.03)),(50,near(L=rim(104),spine=8,head=(12,4,0)))]
    hold=[(62,near(L=rim(104),spine=19,head=(12,0,0),z=step+.06))]
    def close(f):
        return [(f,near(L=rim(104),spine=4,head=(8,8,0))),(f+8,me(L=rim(84),spine=2,head=(6,14,0))),(f+18,me(L=(lambda q:(q[0],q[1],q[2]-.03))(rim(40)),spine=6,head=(6,10,0),z=.02)),(f+27,me(L=(.06,1.10,.60),spine=11,head=(6,4,0),z=.05)),(f+36,me(spine=2,head=(2,0,0)))]
    h=HOLD['bottle'];up,turn=(-.06,1.14,.31+step),(-14,180,0)
    fetch=[key('bottle',0,p,None,0),key('bottle',54,p,None,0),key('bottle',62,p,None,1),key('bottle',67,(p[0],p[1]+.03,p[2]-.03)),key('bottle',78,up,turn)]
    beer=('island_beer','Sandy Bottom lager','Default')
    grip=[.033,.085,0,75,180,0]
    got=fetch+[key('bottle',92,up,turn),key('bottle',112,h['at']),key('bottle',140,h['at'])]
    takes=act('Take a cold one',141,reach+hold+[(78,near(L=rim(104),spine=4,head=(15,0,0))),(92,near(L=rim(104),spine=2,head=(14,0,4)))]+close(100),[thing('bottle',got,beer,grip)],gives=['island_beer'],excluded_states=['Empty'],asks=True,parts={'door':swing(100)})
    round_=lambda a:(turn[0],180+a,0)
    looks=act('Read the label',213,reach+hold+[(78,near(L=rim(104),spine=4,head=(15,0,0))),(108,near(L=rim(104),spine=4,head=(17,0,5))),(134,near(L=rim(104),spine=3,head=(14,0,-4))),(150,near(L=rim(104),spine=19,head=(12,0,0),z=step+.06)),(160,near(L=rim(104),spine=15,head=(10,0,0),z=step+.04))]+close(170),
        [thing('bottle',fetch+[key('bottle',96,up,round_(20)),key('bottle',112,up,round_(170)),key('bottle',126,up,round_(170)),key('bottle',138,up,round_(10)),key('bottle',147,(p[0],p[1]+.03,p[2]-.03)),key('bottle',152,p),key('bottle',159,p,None,0),key('bottle',212,p,None,0)],beer,grip)],excluded_states=['Empty'],parts={'door':swing(170)})
    glass=sz-front-.06
    # Nose nearly on the glass, with a hand up against the reflections.
    peer=loop('Peer through the glass',[(12,me(spine=6,head=(6,0,0),z=.05)),(24,me(R=(-.13,1.46,.33),spine=15,head=(6,10,0),z=.10)),(48,me(R=(-.13,1.42,.34),spine=18,head=(14,4,0),z=.10)),(72,me(R=(-.15,1.36,.34),spine=24,head=(18,-12,0),z=.10,down=.04)),
        (96,me(R=(-.02,1.08,glass-.13),spine=20,head=(14,-8,0),z=.10)),(112,me(R=(.10,1.08,glass-.13),spine=20,head=(14,6,0),z=.10)),(136,me(R=(-.13,1.46,.33),spine=15,head=(6,10,0),z=.10)),(150,me(spine=5,head=(4,0,0),z=.03))],24,136,165,[7,14])
    stand_=node(HERE,[(0,START),(48,stand(0,0,0,head=(2,3,0),spine=1))],96)
    head=dict(format=FORMAT,asset='beer_chiller',roles=['guest'],slots={'front':{'guest':[sx,0,sz,180]}},occupancy='single',start='standing',variants={},nodes={'standing':stand_})
    write('animations/default/object/beer_chiller.caj',{**head,'actions':{'browse':peer,'inspect':looks,'take':takes}})
    back=[key('bottle',0,h['at']),key('bottle',14,h['at']),key('bottle',50,(-.17,1.0,.30+step)),key('bottle',60,(p[0],p[1]+.03,p[2]-.03)),key('bottle',66,p),key('bottle',73,p,None,0),key('bottle',170,p,None,0)]
    # Left hand on the handle this time. The other one is full.
    r2=[(12,me(L=hand(0),spine=12,head=(8,0,0),z=.05)),(17,me(L=hand(0),spine=14,head=(8,0,0),z=.06)),(24,me(L=hand(16),spine=8,head=(8,4,0))),(32,me(L=hand(52),spine=2,head=(10,8,0),z=-.05,x=-.03)),(40,me(L=rim(88),spine=0,head=(10,12,0),z=-.05,x=-.03)),(50,near(L=rim(104),spine=8,head=(12,4,0)))]
    t=p[1]+.10;zz=p[2]-.12
    r2+=[(62,near(L=rim(104),spine=19,head=(12,0,0),z=step+.06)),(80,near(L=rim(104),R=(-.16,t,zz),spine=19,head=(12,-6,0),z=step+.06)),(92,near(L=rim(104),R=(-.05,t,zz+.02),spine=19,head=(12,4,0),z=step+.06)),(104,near(L=rim(104),R=(.06,t,zz),spine=19,head=(12,8,0),z=step+.06)),(118,near(L=rim(104),R=(.0,t,zz+.02),spine=17,head=(12,0,0),z=step+.05))]+close(130)
    write('animations/shop_service/object/beer_chiller.caj',{**head,'actions':{'restock':act('Fill up the chiller',171,r2,[thing('bottle',back,beer,grip)],consumes=['island_beer'],parts={'door':swing(130)})}})


# --- Boxes in the stores -----------------------------------------------------
def boxes():
    """Middle shelf. Lift a flap, have a rummage, and come out with something."""
    y,front,z=1.02,.19,.70
    lip=z-front                                  # the front of the box, from here
    def rummage(kind):
        h=HOLD[kind];two=h.get('two');inside=(0,y+.10,lip+.12)
        keys=[gone(0),gone(57),key(kind,58,inside,None,0),key(kind,66,inside),key(kind,76,(0,y+.16,lip-.16)),key(kind,84,EYE[kind][0],EYE[kind][1]),key(kind,98,EYE[kind][0],EYE[kind][1]),key(kind,112,h['at']),key(kind,119,h['at'])]
        a=(-.10,y+.24,lip-.13);b=(.13,y+.24,lip-.13)
        body=[(12,me(R=(-.12,1.10,.30),L=(.14,1.16,.32),spine=6,head=(4,12,0))),(22,me(R=a,L=b,spine=11,head=(10,0,0),z=.04)),(32,me(R=(-.06,y+.20,lip-.02),L=(.15,y+.32,lip-.14),spine=15,head=(14,0,0),z=.07)),
              (42,me(R=(.03,y+.15,lip+.01),L=(.15,y+.31,lip-.14),spine=17,head=(15,6,0),z=.08)),(52,me(R=(-.08,y+.13,lip+.02),L=(.15,y+.31,lip-.14),spine=17,head=(15,-6,0),z=.08)),(64,me(L=None if two else (.15,y+.31,lip-.14),spine=17,head=(15,0,0),z=.08)),
              (80,me(spine=4,head=(12,0,0))),(98,me(spine=1,head=(15,0,3))),(112,me(head=(2,0,0)))]
        return act('Take something from a box',120,body,[thing(kind,keys)],gives=[SAMPLE[kind][0]],asks=True)
    d=dict(format=FORMAT,asset='kitchen_rack',roles=['guest'],slots={'front':{'guest':[0,0,z,180]}},occupancy='single',start='standing',story=True,
        variants={'Wide':{'enabled':False},'Narrow':{'enabled':False}},nodes={'standing':node(HERE,START)},actions={'take_'+k:rummage(k) for k in HOLD})
    write('animations/default/object/kitchen_rack.caj',d)


# --- The till ----------------------------------------------------------------
# Object metres. Customers are at +Z and the assistant, on the stool, at -Z.
TOP=1.007
STOOL=(.12,-.84)
FRONT=.75                    # where the customer stands
PUT=(-.02,TOP,.10)           # where they put it down
BAGGED=(-.20,TOP,-.02)
NEAR=(-.20,TOP,.16)
def till_goods(kind,f):
    """The shopping as it crosses the counter: (place, how it is turned towards the customer)."""
    h=HOLD[kind];flat={'card':(0,180,0)}.get(kind,(0,180,0))
    return h,flat
def paying():
    c=lambda p:(-p[0],p[1],FRONT-p[2])           # object metres to the customer's own
    actions={}
    def body(large):
        reach=c(PUT);card=(-.30,1.13,.44)
        k=[(10,me(spine=3,head=(6,0,0))),(22,me(spine=16,head=(12,0,0),z=.07)),(28,me(spine=16,head=(12,0,0),z=.07)),(42,me(spine=2,head=(4,-6,0))),
           (60,me(R=(-.18,.96,.24),spine=1,head=(5,-14,0))),(78,me(R=(-.16,1.0,.26),L=(.02,1.0,.26),spine=2,head=(16,-4,0))),          # find the purse
           (92,me(R=card,spine=9,head=(8,-14,0),z=.04)),(104,me(R=(card[0],card[1]-.03,card[2]+.03),spine=10,head=(8,-14,0),z=.05)),(114,me(R=(-.16,1.02,.28),spine=2,head=(6,-6,0)))]
        if large:return k+[(134,me(spine=14,head=(12,0,0),z=.06)),(146,me(spine=14,head=(12,0,0),z=.06)),(164,me(spine=1,head=(2,0,0))),(178,me(spine=3,head=(10,0,0)))]
        return k+[(140,me(spine=12,head=(12,0,0),z=.05)),(150,me(spine=13,head=(12,0,0),z=.06)),(166,me(spine=1,head=(4,0,0))),(178,me(spine=3,head=(9,0,3))),(186,me(head=(0,0,0)))]
    for kind,h in HOLD.items():
        two=h.get('two');flat=(0,180,0)
        put=c(PUT);mine=c((.10,TOP,-.16));up=c((.24,1.17,-.22));over=c((BAGGED[0],1.40,BAGGED[2]));into=c((BAGGED[0],TOP+.02,BAGGED[2]))
        side=(80,180,0) if kind=='fold' else (75,180,0) if kind=='card' else flat
        keys=[key(kind,0,h['at']),key(kind,8,h['at']),key(kind,20,(put[0],put[1]+.05,put[2]),flat),key(kind,25,put,flat),key(kind,32,put,flat,0)]
        s=dict(right=0,left=0)
        if kind=='ball':
            # Rolled over to the assistant and back. It does not go in a bag. Nothing would.
            m=c((.02,TOP,-.10))
            keys+=[key(kind,42,put,flat,**s),key(kind,56,m,(-95,180,0),**s),key(kind,112,m,(-95,180,0),**s),key(kind,126,put,flat,**s),key(kind,136,put,flat,0),key(kind,144,put,flat,1),key(kind,150,(put[0],put[1]+.05,put[2]-.04),flat),key(kind,166,h['at']),key(kind,191,h['at'])]
            props=[thing(kind,keys)]
        else:
            keys+=[key(kind,42,put,flat,**s),key(kind,54,mine,flat,**s),key(kind,62,up,(0,150,0),**s),key(kind,72,up,(0,210,0),**s),key(kind,80,mine,flat,**s),key(kind,106,mine,flat,**s),key(kind,114,over,side,**s),key(kind,121,over,side,**s),key(kind,128,into,side,**s),key(kind,136,into,side,**s)]
            low_=c((BAGGED[0],.52,-.50));there=c((*BAGGED[:1],TOP,BAGGED[2]));near=c(NEAR)
            home=(-.25,.315,.03)
            t=(0,0,0)
            bag=[(0,'stage',low_,t,0,0),(84,'stage',low_,t,0,0),(92,'stage',(low_[0],TOP+.05,low_[2]),t,0,0),(100,'stage',there,t,0,0),(132,'stage',there,t,0,0),(142,'stage',near,t,0,0),(144,'stage',near,t,0,0),(151,'stage',near,t,1,0),
                 (156,'stage',(near[0]-.02,near[1]+.06,near[2]-.05),t,1,0),(168,'stage',(-.27,.55,.20),(0,45,0),1,0),(178,'stage',home,(0,90,0),1,0),(191,'stage',home,(0,90,0),1,0)]
            # Whatever is inside goes along with it.
            rel=[(a-b) for a,b in zip(into,there)]
            for f,_,q,r,_a,_b in bag:
                if f>=142:
                    a=math.radians(r[1]);keys.append(key(kind,f,(q[0]+rel[0]*math.cos(a)+rel[2]*math.sin(a),q[1]+rel[1],q[2]-rel[0]*math.sin(a)+rel[2]*math.cos(a)),(side[0],180+r[1],0),**s))
            props=[thing(kind,keys),thing('bag',bag,('gift_bag','Default','Default'),BAG0)]
        actions['pay_'+kind]=act('Pay for it',192,body(kind=='ball'),props,asks=True)
    d=dict(format=FORMAT,asset='shop_counter',roles=['guest'],slots={'front':{'guest':[0,0,FRONT,180]}},occupancy='single',start='standing',story=True,
        variants={'Bare':{'enabled':False}},nodes={'standing':node(HERE,START)},actions=actions)
    write('animations/default/object/shop_counter.caj',d)
BAG0=[0,.43,0,20,0,0]


def minding():
    """The assistant, up on the stool. Steps in from the end of the counter furthest from the till."""
    slot=[-.34,0,-.88,0];sx,sz=STOOL;up=.838
    ring={'L':(sx+.11,.345,sz+.13),'R':(sx-.11,.345,sz+.13)}
    KNEE={'L':(sx+.12,.93,sz+.30),'R':(sx-.12,.93,sz+.30)}
    def sit(R=None,L=None,x=0,z=0,feet=None,**k):
        return pose([sx+x,up,sz-.02+z],k.pop('yaw',0),feet=feet or ring,hands={'R':R or KNEE['R'],'L':L or KNEE['L']},**k)
    start=stand(slot[0],slot[2],0)
    floor={'L':(sx+.02,0,sz+.05),'R':(sx-.24,0,sz+.04)}
    on=[(10,stand(-.27,-.86,10,head=(10,20,0),hands={'L':(-.02,1.03,-.40),'R':(-.36,1.02,-.40)},spine=6)),(20,pose([-.10,.90,-.82],6,feet={'R':(-.26,0,-.82),'L':(.08,.16,-.70)},hands={'L':(.10,1.03,-.42),'R':(-.28,1.03,-.42)},spine=10,head=(12,0,0))),
        (32,pose([.06,.93,-.84],2,feet={'R':(-.20,.06,-.76),'L':ring['L']},hands={'L':(.24,1.03,-.42),'R':(-.12,1.03,-.42)},spine=10,head=(8,0,0))),(42,sit(R=(-.06,1.03,-.42),L=(.30,1.03,-.42),spine=6,head=(4,0,0)))]
    rest=sit(R=(-.06,1.035,-.41),L=(.27,1.035,-.41),spine=7,head=(2,0,0))
    base=[(0,rest),(30,sit(R=(-.06,1.035,-.41),L=(.27,1.035,-.41),spine=8,head=(2,14,2))),(62,sit(R=(-.06,1.035,-.41),L=(.27,1.035,-.41),spine=7,head=(4,-12,-2)))]
    def seated(label,frames,keys,**extra):return edge(slot,label,'seated','seated',frames,keys,start=rest,**extra)
    key_=lambda i,j:(.478+(i-3.5)*.042,1.007+.153+.045,-.006-.044*j-.10)
    # Matches the customer, frame for frame.
    P=lambda x,y,z:(x,y,z)
    def serve(large):
        lay=lambda x:(x,1.04,-.41)
        k=[(16,sit(R=lay(-.06),L=lay(.27),spine=6,head=(-2,0,0))),(30,sit(R=lay(-.04),L=lay(.27),spine=10,head=(8,0,0)))]
        pull=[(41,sit(R=P(-.05,1.09,-.03),L=lay(.27),spine=31,z=.06,head=(-4,0,0))),(54,sit(R=P(.03,1.09,-.28),L=lay(.27),spine=13,head=(10,0,0)))]
        if large:
            k+=[(41,sit(R=P(-.17,1.15,-.05),L=P(.15,1.15,-.05),spine=31,z=.06,head=(-4,0,0))),(56,sit(R=P(-.16,1.15,-.22),L=P(.18,1.15,-.22),spine=14,head=(10,0,0)))]
        else:k+=pull+[(62,sit(R=P(.17,1.25,-.36),L=P(.28,1.10,-.36),spine=8,head=(9,8,0))),(72,sit(R=P(.17,1.25,-.36),L=P(.28,1.10,-.36),spine=8,head=(9,10,0))),(80,sit(R=P(.03,1.09,-.28),spine=10,head=(9,10,0)))]
        s=66 if large else 82
        # Ring it up. There is always one key that needs asking twice.
        k+=[(s,sit(R=lay(-.02),L=(lambda q:(q[0],q[1]+.05,q[2]))(key_(3,1)),spine=9,head=(12,22,0),twist=8)),(s+4,sit(R=lay(-.02),L=key_(3,1),spine=9,head=(13,22,0),twist=8)),(s+8,sit(R=lay(-.02),L=(lambda q:(q[0],q[1]+.04,q[2]))(key_(5,2)),spine=9,head=(13,22,0),twist=8))]
        if large:k+=[(s+12,sit(R=lay(-.02),L=key_(5,2),spine=9,head=(13,22,0),twist=8)),(s+22,sit(R=lay(-.02),L=(.44,1.22,-.10),spine=11,head=(4,10,0),twist=6)),(s+36,sit(R=lay(-.02),L=(.44,1.20,-.08),spine=11,head=(6,10,0),twist=6)),(112,sit(R=P(-.16,1.15,-.22),L=P(.18,1.15,-.22),spine=14,head=(8,0,0))),(126,sit(R=P(-.15,1.15,-.04),L=P(.15,1.15,-.04),spine=30,z=.05,head=(-6,0,0)))]
        else:
            k+=[(94,sit(R=P(-.20,.92,-.52),L=P(.42,1.20,-.12),spine=16,head=(14,-6,0),x=-.02)),(101,sit(R=P(-.17,1.34,-.17),L=P(.36,1.12,-.24),spine=15,head=(8,-6,0))),
                (108,sit(R=P(.03,1.10,-.27),L=P(-.02,1.34,-.20),spine=13,head=(12,0,0))),(116,sit(R=P(-.19,1.50,-.17),L=P(-.05,1.33,-.20),spine=12,head=(4,-6,0))),(127,sit(R=P(-.19,1.33,-.17),L=P(-.05,1.33,-.20),spine=15,head=(14,-6,0))),
                (134,sit(R=P(-.21,1.24,-.12),L=P(-.08,1.24,-.12),spine=20,z=.03,head=(4,-4,0))),(142,sit(R=P(-.21,1.24,.04),L=P(-.08,1.24,.04),spine=33,z=.06,head=(-6,-2,0)))]
        k+=[(156,sit(R=lay(-.06),L=lay(.27),spine=8,head=(-3,-4,3))),(168,sit(R=P(-.14,1.36,-.42),L=lay(.27),spine=3,head=(-2,-4,-4))),(174,sit(R=P(-.22,1.38,-.42),L=lay(.27),spine=3,head=(-3,-6,-4))),(180,sit(R=P(-.14,1.36,-.42),L=lay(.27),spine=3,head=(-2,-6,-3)))]
        return seated('Serve somebody',192,k)
    # Chin on hand, watching the door. It has been that sort of morning.
    lean=lambda **k:sit(R=(-.10,1.035,-.38),arms={'L':(-44,-8,-124,20)},spine=17,z=-.03,**k)
    dream=seated('Lean on the counter',193,[(14,sit(R=(-.10,1.035,-.38),L=(.26,1.12,-.46),spine=13,z=-.02,head=(6,0,0))),(28,lean(head=(8,6,-7))),(64,lean(head=(6,14,-7))),(100,lean(head=(12,-4,-6))),(136,lean(head=(16,0,-8))),(160,lean(head=(8,6,-7))),(176,sit(R=(-.08,1.035,-.40),L=(.26,1.10,-.44),spine=10,head=(2,0,0)))],loop_start=28,loop_end=160,staff_idle=True)
    # A quick polish with a cloth that has been there longer than they have.
    wipe=[(0,-.30,-.30),(16,-.20,-.22),(30,.14,-.16),(44,-.34,-.10),(58,.10,-.20),(72,-.36,-.16),(86,.12,-.10),(100,-.20,-.22),(120,-.30,-.30)]
    cloth=dict(asset='service_cloth',variant='Cleaning cloth',state='Default',grip_R=[-.035,.025,0,75,0,0],grip_L=[.035,.025,0,75,0,0],
        keys=[[f,'stage',round(x-slot[0],4),TOP+.002,round(z-slot[2],4),0,0,0,int(0<f<120),0] for f,x,z in wipe])
    polish=seated('Wipe the counter',121,[(f,sit(L=(.30,1.035,-.40),spine=22 if 16<=f<=100 else 14,z=.03,head=(12,x*-40,0))) for f,x,z in wipe[1:-1]],loop_start=16,loop_end=100,staff_idle=True)
    polish['props']={'guest':[cloth]}
    desk=read('default/object/staff_chair.caj')['actions']
    borrowed={}
    for name,label in (('magazine','Read a magazine'),('nails','File nails'),('stretch','Stretch shoulders'),('watch','Mind the shop'),('notes','Do the stock book'),('conversation','Have a word'),('solitaire','Play patience'),('telephone','Take a call')):
        a=json.loads(json.dumps(desk[name]));a['label']=label;borrowed[name]=a
    off=[(8,on[3][1]),(18,on[2][1]),(30,on[1][1]),(40,on[0][1])]
    d=dict(format=FORMAT,asset='shop_counter',roles=['guest'],slots={'stool':{'guest':slot}},occupancy='single',start='standing',variants={'Bare':{'enabled':False}},
        nodes={'standing':node(slot,start),'seated':node(slot,base,96)},
        actions={'sit':edge(slot,'Get up on the stool','standing','seated',52,on,start=start),'stand':edge(slot,'Get down','seated','standing',52,off,start=rest),
                 'serve':serve(False),'serve_large':serve(True),'lean':dream,'polish':polish,**borrowed})
    write('animations/shop_service/object/shop_counter.caj',d)


# --- The shutter -------------------------------------------------------------
def shutters():
    """Arms up, take hold, and all the way down to the floor. Or the other way about."""
    top=(1.92,.26)
    def grip(y,ahead,**k):return me(R=(-.24,y,ahead),L=(.24,y,ahead),**k)
    down=[(0,START),(12,grip(1.80,.24,head=(-22,0,0),spine=-4)),(20,grip(*top,head=(-26,0,0),spine=-5)),(26,grip(*top,head=(-24,0,0),spine=-5)),(38,grip(1.42,.34,head=(4,0,0),spine=4)),(50,grip(.86,.36,down=.10,spine=20,head=(8,0,0),z=-.04)),
          (62,grip(.34,.38,down=.34,spine=44,head=(2,0,0),z=-.14)),(70,grip(.24,.38,down=.38,spine=48,head=(0,0,0),z=-.16)),(82,grip(.62,.30,down=.16,spine=26,head=(4,0,0),z=-.07)),
          (96,me(R=(-.10,1.02,.24),L=(.10,1.02,.24),head=(8,0,0),spine=2)),(102,me(R=(-.04,1.04,.24),L=(.12,1.02,.24),head=(8,0,0),spine=2)),(108,me(R=(-.12,1.02,.24),L=(.06,1.04,.24),head=(6,0,0),spine=2)),(120,START)]
    up=[(0,START),(12,grip(.62,.32,down=.16,spine=28,head=(6,0,0),z=-.07)),(22,grip(.24,.38,down=.38,spine=48,head=(0,0,0),z=-.16)),(28,grip(.24,.38,down=.37,spine=47,head=(0,0,0),z=-.16)),(40,grip(.86,.36,down=.08,spine=18,head=(6,0,0),z=-.04)),
        (52,grip(1.42,.33,head=(-6,0,0),spine=2)),(62,grip(*top,head=(-26,0,0),spine=-6)),(70,grip(1.95,.27,head=(-28,0,0),spine=-6)),(84,grip(1.20,.28,head=(-8,0,0))),(100,START)]
    for name,title,keys in (('shutter_down','Pull down the shutter',down),('shutter_up','Send up the shutter',up)):
        t=node(HERE,keys)['roles']['guest']
        d={'format':'wayward-motion-1','rig':'wayward_adult_v1','name':title,'fps':24,'frames':keys[-1][0]+1,'loop':False,'tracks':t}
        (ROOT/('animations/default/prop/%s.caj'%name)).write_text(json.dumps(d)+'\n')


if __name__=='__main__':
    (ROOT/'animations/shop_service/object').mkdir(parents=True,exist_ok=True)
    carrying();shutters();boxes();paying();minding();cold()
    g=.44
    S=lambda x,y,front,deep=.10:(x,y,round(g+deep,3))           # something on a shelf, that far behind its edge
    up=(0,180,0)
    fixture('shop_shelves',1.2,.23,{'Beach balls':('ball',S(0,.917,.23,.20),up,None),'Sun care':('small',S(-.04,.917,.23),up,('sun_lotion','Default','Default')),
        'Trinkets':('small',S(-.08,1.303,.23,.14),up,('palm_souvenir','Default','Default')),'Swimwear':('fold',S(0,1.09,.23,.19),up,('drying_swimwear','Swim shorts','Folded'))},high=.95,bottom=.145)
    fixture('shop_snacks',1.36,.24,{'Snacks':('small',S(-.08,1.155,.24,.13),up,('snack','Chocolate bar','Default'))},high=1.17,bottom=.21)
    fixture('shop_chiller',1.36,.37,{'Refrigerated':('small',S(-.08,1.155,.37,.12),up,('drink_can','Default','Default'))},high=1.17,bottom=.21)
    fixture('spirits_display',.58,.20,{'Default':('bottle',S(-.10,1.201,.20,.09),up,None)},high=1.22,bottom=.46)
    fixture('gift_display',.58,.17,{'Postcards':('card',(0,1.32,.50),(90,180,0),None),'Sunglasses':('shades',(0,1.30,.46),up,None)},high=1.20)
    d=read('default/object/gift_display.caj');d['variants']['Sunglasses']['actions']['inspect']=try_on((0,1.30,.46));write('animations/default/object/gift_display.caj',d)
    clothes('holiday_shirts',1.557,{'Holiday shirts':('garment','Hawaiian shirt','Discarded'),'Swim shorts':('drying_swimwear','Swim shorts','Default'),'Bikini':('drying_swimwear','Bikini','Default'),'One-piece':('drying_swimwear','One-piece','Default')})
    clothes('assorted_clothes',1.62,{'Default':('garment','Summer dress','Discarded')},.38)
