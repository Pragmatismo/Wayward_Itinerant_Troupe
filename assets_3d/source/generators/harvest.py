"""The end of the summer: something to chew, something enormous, and somewhere for monkeys to sit at a barn dance.

The bales, the beam and the churns say where a monkey sits on them, hangs off them or plays them, as
everything in party.py does. They go round a party board with their fronts to +Z.
"""
import json
import math
import random
from kit_recipe import asset,part,parts,place,root,stem,turned
from harbour_houses import shade
from mall import ball,box,drum
from party import lantern,rope

STRAW,DEEP,TWINE,OAK,PALE,STEEL,GREEN='d9b25a','b88d3c','8a6a3c','7a5a3a','b39468','b9c4c6','5d8f48'
def bale(x,y,z,yaw=0,w=.78,h=.34,d=.40,c=STRAW,seed=1):
    """A bale, with a good deal of it trying to leave."""
    rng=random.Random(seed);f=len(parts);part(0,0,0,w,h,d,c,'padded');parts[-1].append(.95)
    for q in (-.24,.24):
        for a,b in (((q*w/.78*.9,-.004,0),(.016,h+.010,d+.012)),):box(a[0],a[1],a[2],b[0],b[1],b[2],TWINE)
    for i in range(26):
        u,v=rng.uniform(-.48,.48)*w,rng.uniform(.02,.98)*h;s=rng.choice((-1,1));k=rng.uniform(.03,.075)
        if i%3:stem((u,v,s*d*.485),(u+rng.uniform(-.04,.04),v+rng.uniform(-.03,.03),s*(d*.485+k*.45)),.0032,rng.choice((STRAW,DEEP,'e8cb7c')))
        else:stem((u,h*.97,rng.uniform(-.45,.45)*d),(u+rng.uniform(-.05,.05),h+k*.5,rng.uniform(-.45,.45)*d),.0032,rng.choice((STRAW,'e8cb7c')))
    place(f,(x,y,z),turned(0,yaw,0))
SEATS=[[-.42,.355,.02],[.40,.355,.05],[0,.70,-.36]]
def bales(v,s):
    bale(-.42,0,0,4,seed=2);bale(.42,0,.02,-7,seed=3);bale(-.44,0,-.42,-3,seed=4);bale(.40,0,-.42,5,seed=5);bale(0,.345,-.38,2,seed=6)
    if v=='With a quilt':
        for i in range(7):
            for j in range(4):box(-.66+i*.075,.346+.001*((i+j)%2),-.13+j*.085,.073,.008,.083,('b23a2e','f4ead0','2f6ea0','d9a53c')[(i+j*2)%4])
def churn(x,z,h,r,c=STEEL):
    """Upside down, which is where the noise is."""
    f=len(parts);drum(0,0,0,r*1.25,h*.16,shade(c,.8));drum(0,h*.14,0,r*1.5,h*.08,shade(c,.9));part(0,h*.20,0,2*r,h*.78,2*r,c,'round')
    for q in (.30,.62,.94):drum(0,h*q,0,2*r+.010,.010,shade(c,.72))
    drum(0,h*.975,0,2*r-.01,.008,shade(c,1.1));place(f,(x,0,z),turned())
def churns(v,s):churn(-.085,.150,.185,.075);churn(.085,.150,.172,.083,'c98a4a' if v=='One of them copper' else STEEL);churn(-.27,.08,.30,.10,shade(STEEL,.92))
BEAM=dict(hang=[[-.74,1.60,.0],[0,1.60,.0],[.74,1.60,.0]])
def beam(v,s):
    """Out of a barn, and not missed yet. Three abreast."""
    for q in (-1,1):
        box(q*1.18,0,0,.13,1.78,.13,OAK);box(q*1.18,0,0,.20,.07,.44,shade(OAK,.85))
        stem((q*1.16,1.30,0),(q*.84,1.60,0),.030,shade(OAK,1.1));stem((q*1.18,.44,.0),(q*1.18,.04,.20),.026,shade(OAK,.9));stem((q*1.18,.44,0),(q*1.18,.04,-.20),.026,shade(OAK,.9))
    box(0,1.585,0,2.62,.10,.10,shade(OAK,1.06))
    for i in range(9):x=-1.08+i*.27;k=.055+.02*(i%3);[stem((x+q*.02,1.66,.05),(x+q*.05,1.60-k*1.4,.07),.006,(STRAW,'e8cb7c',DEEP)[(i+q)%3]) for q in (-1,0,1)]
    for i,x in enumerate((-1.18,1.18)):lantern(x,2.00,.0,('f6a545','ee6f5c')[i],.95);stem((x,1.78,0),(x,2.04,0),.010,'3a2b20')
def sheaf(x,z,h=.92,seed=1,lean=0,yaw=0):
    rng=random.Random(seed);f=len(parts)
    for i in range(34):
        a=i*2.4;r=.105*math.sqrt(i/34);R=r*2.0;c=rng.choice((STRAW,'e3c36c',DEEP));top=h*rng.uniform(.88,1.)
        stem((r*1.5*math.cos(a),0,r*1.5*math.sin(a)),(r*.62*math.cos(a),h*.48,r*.62*math.sin(a)),.0058,c);stem((r*.62*math.cos(a),h*.48,r*.62*math.sin(a)),(R*math.cos(a),top,R*math.sin(a)),.0052,c)
        k=len(parts);part(0,0,0,.026,.115,.022,'e0b04a' if i%2 else 'cf9a3a','ball');place(k,(R*math.cos(a),top-.01,R*math.sin(a)),turned(18*math.sin(a),0,-18*math.cos(a)))
    drum(0,h*.455,0,.155,.05,TWINE);place(f,(x,0,z),turned(lean,yaw,0))
def marrow_at(x,y,z,long,fat,yaw=0,c='4f8a45',roll=0):
    """Striped, and a source of pride."""
    f=len(parts);n=9
    for i in range(n):
        t=(i+.5)/n*2-1;r=fat*(1-abs(t)**3.2)**.5*(1+.10*t);part(t*long/2,-r,0,long/n*1.55,2*r,2*r,c if i%2 else shade(c,1.05),'ball')
    for k in range(8):
        a=k*math.tau/8
        for i in range(8):
            t0,t1=[-0.90+1.8*(i+j)/8 for j in (0,1)];p=[]
            for t in (t0,t1):r=fat*1.005*(1-abs(t)**3.2)**.5*(1+.10*t);p.append((t*long/2,r*math.cos(a+.1*math.sin(t*5)),r*math.sin(a+.1*math.sin(t*5))))
            stem(*p,fat*.085,'d6dc92' if k%2 else '86b05c')
    stem((-long/2+.01,0,0),(-long/2-.045,.018,.006),.011,'8a8f4a');place(f,(x,y+fat,z),turned(0,yaw,roll))
def marrow(v,s):
    marrow_at(0,0,0,.50,.088)
    # First. Again.
    c={'First':'b3283a','Second':'2f5f9e'}[v];x,y,z=.07,.088,.090
    for i in range(12):a=i*math.tau/12;ball(x+.026*math.cos(a),y+.026*math.sin(a)-.008,z-.002,.020,.020,.010,c)
    ball(x,y-.016,z+.002,.036,.036,.010,'f4ead0')
    for q in (-1,1):stem((x+q*.006,y-.02,z-.002),(x+q*.020,y-.085,z-.012),.007,shade(c,.85))
def stalk(v,s):
    """One straw, and something on the end of it to waggle."""
    pts=[(0,.006,-.10),(0,.008,.02),(0,.022,.11)]
    for a,b in zip(pts,pts[1:]):stem(a,b,.0042,STRAW)
    for i in range(7):
        f=len(parts);part(0,0,0,.013,.030,.011,('e0b04a','d09c3a')[i%2],'ball');place(f,((-1)**i*.005,.022+i*.004,.105+i*.011),turned(62,0,(-1)**i*-16))
    for i in range(5):stem((0,.040,.16+i*.004),((i-2)*.012,.070,.215),.0013,'e8cb7c')
def crook(v,s):
    stem((0,0,0),(0,1.12,0),.013,OAK);R=.075;pts=[(R-R*math.cos(a),1.12+R*math.sin(a),0) for a in [math.pi*1.25*i/12 for i in range(13)]]
    for a,b in zip(pts,pts[1:]):stem(a,b,.012,'d8c9a4');
    x,y,z=pts[-1];ball(x-.006,y+.002,z,.030,.030,.030,'d8c9a4');drum(0,1.06,0,.034,.07,'d9a640');drum(0,0,0,.032,.03,'5b5f66')
def display(v,s):
    """Everything there was, on the same table, for about an hour."""
    sheaf(-.42,-.10,.95,1,-4,20);sheaf(.44,-.12,.90,2,-3,70);sheaf(.05,-.28,1.02,3,-6,0)
    bale(0,0,.10,2,.84,.30,.40,seed=9);marrow_at(-.14,.30,.14,.46,.080,8);marrow_at(.20,.30,.02,.34,.062,-20,'d9a53c')
    for i,(x,z,c) in enumerate(((.28,.20,'c8402f'),(.20,.24,'d9a53c'),(-.34,.02,'c8402f'),(.35,.13,'7fae4a'))):ball(x,.335,z,.072,.068,.072,c);stem((x,.365,z),(x+.006,.385,z),.003,TWINE)
    for i,(x,z,c) in enumerate(((-.58,.30,'e07a2e'),(.60,.28,'e8943c'),(-.34,.42,'d9a53c'))):
        r=(.15,.13,.09)[i]
        for k in range(8):a=k*math.tau/8;ball(x+r*.45*math.cos(a),r*.72,z+r*.45*math.sin(a),r*1.1,r*1.44,r*1.1,shade(c,.94+.06*(k%2)))
        stem((x,r*1.3,z),(x+.015,r*1.3+.07,z),.014,GREEN)

if __name__=='__main__':
    F='decor/party';T='harvest barn dance farm straw '
    asset('bale_seats','Bales to sit on',F,T+'hay bale seat bench party',bales,variants=('Plain','With a quilt'),climb='easy')
    asset('barn_beam','Beam to swing from',F,T+'beam oak party swing lantern',beam,climb='rough');asset('churn_drums','Churns to drum on',F,T+'milk churn drum music band',churns,variants=('Steel','One of them copper'))
    asset('harvest_display','Harvest display','equipment/farm',T+'outdoor wheat sheaf pumpkin marrow apple festival',display,climb='rough')
    asset('prize_marrow','Prize marrow','props/food','food vegetable marrow prize farm show harvest',marrow,variants=('First','Second'));asset('straw_stalk','Straw to chew','props/farm','farm straw hay wheat chew',stalk);asset('shepherds_crook','Shepherd’s crook','props/farm','farm shepherd crook stick staff',crook)
    for key,troupe in (('bale_seats',dict(seat=SEATS)),('barn_beam',BEAM),('churn_drums',dict(drum=[[0,0,0]]))):
        f=root/F/(key+'.kit');d=json.loads(f.read_text());d['troupe']=troupe;f.write_text(json.dumps(d,separators=(',',':'))+'\n')
