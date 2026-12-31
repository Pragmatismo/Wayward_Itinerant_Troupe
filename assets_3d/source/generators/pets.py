"""What a corgi has, and what a peacock leaves about.

Placing the bed, the perch or the nest on a map brings whoever lives there with it, in the coat its
variant is named after. Bowls say in `feeds` which animals can use them.
"""
import math
import random
from kit_recipe import asset,part,parts,place,turned,stem
from harbour_houses import onto,shade

GOLD,WOOD,DARK='c9a14a','7a5236','553723'
def ball(x,y,z,w,h,d,c,rough=.9):part(x,y-h/2,z,w,h,d,c,'ball');parts[-1].append(rough)
def drum(x,y,z,w,h,c,d=None,rough=.8):part(x,y,z,w,h,d or w,c,'round');parts[-1].append(rough)
def turn(rows,x=0,y=0,z=0,c=GOLD,n=20,rough=.6):parts.append(['loft',c,x,y,z,1,1,1,0,rough,0,0,dict(rows=[[a,0,0,b,b,c] for a,b in rows],n=n,exact=True)])

# ---- beds. A small sofa, since they are not to be on the big one.
TARTAN={'Red and white':('a83a3f','2f4a3c','e8cf8f'),'Sable':('2f5a4a','203f63','e2c07a'),'Tricolour':('2f4a78','a83a3f','f0e2b8'),'Fawn':('8d4a6a','e8d3b0','4f3a4a'),'Blue merle':('5a7391','ece4d0','a83a3f')}
W,D=.86,.62
def bed(v,s):
    c,a,b=TARTAN[v]
    for x in (-1,1):
        for z in (-1,1):turn([[0,.022],[.02,.030],[.05,.018],[.06,.030]],x*(W/2-.07),0,z*(D/2-.07),GOLD,10)
    part(0,.055,0,W,.05,D,DARK,'padded')
    # A buttoned back and two arms, and nothing at the front, because of the legs.
    part(0,.09,-D/2+.055,W,.25,.11,c,'padded')
    for x in (-1,1):part(x*(W/2-.055),.09,.0,.11,.17,D-.02,c,'padded');drum(x*(W/2-.055),.235,D/2-.005,.115,.012,GOLD);parts[-1][3]=.205;parts[-1].extend([0,90])
    for i in range(5):ball((i-2)*.15,.235,-D/2+.112,.024,.024,.012,GOLD,.4)
    part(0,.10,.045,W-.22,.075,D-.13,'f3ead6','padded')
    # The rug on it is the family tartan. One of the families.
    w,d=W-.25,D-.17
    part(0,.172,.045,w,.012,d,c)
    for i in range(3):part((i-1)*.19,.1845,.045,.075,.0015,d,a);part((i-1)*.19,.1865,.045,.012,.001,d,b)
    for i in range(3):part(0,.1845,.045+(i-1)*.15,w,.0012,.060,shade(a,1.12));part(0,.1868,.045+(i-1)*.15,w,.001,.010,b)
    for i in range(16):part((i-7.5)*w/16,.150,.045+d/2+.004,.010,.028,.006,b)
    # The crest.
    k=len(parts);part(0,0,0,.115,.125,.020,c,'padded');ball(0,.070,.013,.060,.070,.012,GOLD,.35)
    for x in (-1,0,1):ball(x*.024,.128-.006*abs(x),.012,.018,.026,.012,GOLD,.35)
    place(k,(0,.315,-D/2+.075),turned(-6))

BOWL={'Silver':('cfd3d6',.25),'China':('f7f2e6',.35),'Enamel':('4f83a8',.45)}
def bowl(v,s):
    c,r=BOWL[v];turn([[0,.112],[.010,.118],[.055,.098],[.066,.104],[.068,.092],[.030,.080],[.026,.01]],c=c,n=26,rough=r)
    turn([[.012,.1185],[.018,.1195],[.022,.1165]],c=GOLD if v!='Enamel' else 'f4f1e6',n=26)
    # A paw, so that nobody makes the mistake twice.
    k=len(parts);ball(0,0,0,.026,.020,.006,'4a3a34')
    for i in range(4):ball(-.0165+.011*i,.0165-.0035*abs(i-1.5),0,.0085,.0105,.006,'4a3a34')
    place(k,(0,.036,.1105),turned(-20))
    if s=='Water':drum(0,.046,0,.172,.004,'8fc3cf',rough=.08)
    if s=='Dinner':
        g=random.Random(2);drum(0,.030,0,.160,.018,'8a5a3a')
        for i in range(26):a=i*2.4;q=.066*math.sqrt((i+.5)/26);part(q*math.cos(a),.044+.012*(1-q/.066)+g.uniform(0,.006),q*math.sin(a),.026,.016,.022,g.choice(('9a5f3a','7c4a2e','b07a48','c98a52')),'crown')
        part(.02,.066,.01,.030,.006,.012,'5f8a4a','ball')

def roll(v,s):
    """Best eaten over somebody else's carpet."""
    n=9
    for i in range(n):
        t=(i-(n-1)/2)/n;ball(t*.112,.0225,0,.030,.040-.004*abs(t)*4,.046,'d79a4c' if i%2 else 'c98740',.55)
    drum(0,.021,0,.028,.118,'b0665a');parts[-1][3]=.021;parts[-1].extend([90,0])
    for x in (-1,1):ball(x*.0595,.021,0,.006,.026,.027,'c47a6c')
    for i in range(5):k=len(parts);part(0,0,0,.004,.0025,.030,'8f5526');place(k,((i-2)*.020,.0425,0),turned(0,24))
    for i in range(12):ball(-.045+.0082*i,.0425-.002*(i%2),.009*math.sin(i*2.1),.0035,.002,.0035,'f3e3b8')
def biscuit(v,s):
    c={'Plain':'d9a864','Charcoal':'4b4240','Mint':'a9c79a'}[v];part(0,0,0,.034,.010,.018,c,'padded')
    for x in (-1,1):
        for z in (-1,1):drum(x*.020,0,z*.0085,.0185,.010,c)
def bone(v,s):
    c='efe4c8';drum(0,.019,0,.026,.130,c);parts[-1][3]=.019;parts[-1].extend([90,0])
    for x in (-1,1):
        for z in (-1,1):ball(x*.072,.020,z*.015,.036,.038,.034,c)
    for i in range(6):ball(-.05+.02*i,.031,.004*(-1)**i,.006,.003,.010,'c9b88c')
def squeaky(v,s):
    """A rubber monkey. It says its own name when bitten, more or less."""
    c,f={'Brown':('9a6a44','f0c8a4'),'Pink':('e58aa6','fbe3d6')}[v]
    ball(0,.040,0,.056,.080,.048,c,.35);ball(0,.040,.012,.036,.054,.034,f,.35);ball(0,.100,.002,.060,.056,.052,c,.35);ball(0,.095,.018,.044,.038,.026,f,.35)
    for x in (-1,1):ball(x*.034,.104,0,.020,.022,.012,f,.35);ball(x*.010,.103,.031,.006,.008,.004,'2a2020',.2);stem((x*.024,.062,.004),(x*.040,.030,.014),.009,c);ball(x*.041,.026,.016,.016,.016,.016,f,.35);ball(x*.018,.008,.018,.024,.017,.034,c,.35)
    ball(0,.091,.032,.018,.0045,.004,'8f3f3a',.3)

FEATHER={'Blue':('3f8f55','7fb04e','c9a043','a5602f','21a9b5','1a2c8c','d8c47a'),'White':('f1ecdf','fbf8ef','ece4d0','e3d8bf','f7f2e4','cfc3a8','fffef9'),'Green':('4c9a48','a6b843','d8b23f','b06a2c','2bb0a0','20307c','e2cd6f'),'Bronze':('8a6a4c','b58d58','d5a860','8c4a3c','a77fd0','3d2468','e6cf9c')}
def feather(v,s):
    a,b,ring,bronze,teal,deep,quill=FEATHER[v];y=.006
    stem((0,y,-.36),(.012,y,.30),.0030,quill)
    for i in range(26):
        t=i/25;z=-.20+.50*t;w=.020+.030*math.sin(math.pi*min(1,t*.75+.12))
        for x in (-1,1):k=len(parts);part(0,0,0,.0045,.0016,w,a if i%2 else b);place(k,(x*(.004+w*.42)+.012*t,y,z+w*.30),turned(0,x*54))
    for i,(r,c,up) in enumerate(((.050,ring,0),(.041,b,0),(.033,bronze,0),(.0215,teal,.004),(.0125,deep,.009))):part(.012,y+.0012+.0010*i,.310+up,r*1.72,.0012,r*2,c,'round');parts[-1].append(.5)

COCK={'Blue':'1f55c4','White':'f4efe2','Green':'2f8f58','Bronze':'6a4a9a'}
def perch(v,s):
    """Somewhere to look down on everybody from. A peacock comes with it."""
    for x,z in ((-.36,-.26),(.36,-.26),(0,.38)):stem((x,0,z),(x*.10,1.34,z*.10),.030,WOOD)
    turn([[0,.06],[.03,.07],[.06,.05]],0,1.32,0,DARK,12)
    k=len(parts);drum(0,0,0,.075,1.30,'8a6444');place(k,(-.65,1.42,0),turned(0,0,-90))
    for x in (-1,1):ball(x*.665,1.42,0,.10,.10,.10,GOLD,.35)
    for y,r in ((.42,.27),(.86,.145)):
        q=[(-r*1.0,y,-r*.72),(r*1.0,y,-r*.72),(0,y,r*1.06)]
        for a,b in zip(q,q[1:]+q[:1]):stem(a,b,.014,DARK)
    # A dish for corn, and his name.
    turn([[0,.05],[.02,.10],[.045,.115],[.045,.105],[.022,.085],[.02,.01]],0,.885,0,GOLD,18);drum(0,.915,0,.17,.012,'e3bd5a')
    k=len(parts);part(0,0,0,.24,.10,.012,COCK[v],'padded');part(0,.012,.007,.21,.075,.002,GOLD);part(0,.018,.0085,.196,.063,.002,COCK[v]);place(k,(0,.60,.255),turned(-14))
def nest(v,s):
    r=random.Random(4)
    for i in range(70):
        a=i*2.399;q=.20+.09*r.random();t=a+1.4+r.uniform(-.35,.35);h=.015+.10*(i/70);k=r.uniform(.08,.15);x,z=q*math.cos(a),q*math.sin(a);stem((x-k*math.cos(t),h,z-k*math.sin(t)),(x+k*math.cos(t),h+r.uniform(-.01,.03),z+k*math.sin(t)),.006,r.choice(('c9ab6a','b3945a','d9c083','a08a5c')))
    drum(0,.0,0,.44,.05,'b99a5e')
    for x,z in ((-.05,.02),(.05,.045),(.01,-.06),(.09,-.03)):ball(x,.085,z,.056,.070,.064,'e9dcc0')

if __name__=='__main__':
    P='pet animal dog corgi ';F='props/food';T='props/pets'
    asset('corgi_bed','Corgi bed','furniture/beds',P+'bed sofa basket tartan crest posh indoor outdoor hotel',bed,variants=tuple(TARTAN),home={'species':'corgi','up':.186})
    asset('dog_bowl','Dog bowl',T,P+'bowl water dinner indoor outdoor',bowl,variants=tuple(BOWL),states=('Dinner','Water','Empty'),feeds={'Dinner':'eat','Water':'drink'})
    asset('sausage_roll','Sausage roll',F,'food snack pastry sausage buffet party picnic bakery',roll)
    asset('dog_biscuit','Dog biscuit',F,P+'biscuit treat food',biscuit,variants=('Plain','Charcoal','Mint'))
    asset('chewed_bone','Chewed bone',T,P+'bone toy chew',bone)
    asset('squeaky_monkey','Squeaky monkey',T,P+'toy squeaky rubber monkey chew',squeaky,variants=('Brown','Pink'))
    asset('peacock_feather','Peacock feather','props/souvenirs','feather peacock bird souvenir decoration garden party hat',feather,variants=tuple(FEATHER))
    B='outdoor garden bird peacock country house '
    asset('peacock_perch','Peacock perch','landscaping/structures',B+'perch stand',perch,variants=tuple(COCK),climb='rough',home={'species':'peacock'})
    asset('peahen_nest','Peahen nest','landscaping/structures',B+'nest eggs straw peahen',nest,variants=('Brown','White'),home={'species':'peahen'})
