"""What people bring to a river, and what was there already. Run after river.py.

The chair, the angler's pitch and the tent go on the bank with their fronts, +Z, to the water. The shopping
trolley goes on the bottom, and somebody lives in it. The tray floats, like everything in river.py.
"""
import json
import math
import random
from kit_recipe import asset,part,parts,place,root,stem,turned
from harbour_houses import shade
from mall import ball,box,drum,tilted
from river import BARK,DARK,GREENS,PALE,ROPE,STEEL,arc,extra,kind,torus

WHITE,RED,OAK='f4f2ea','d8392f','7a5a3a'
def chair(v,s):
    """Six feet up, so as to be able to disapprove of all of it at once. The seat is 1.62 off the ground."""
    c={'White':WHITE,'Weathered':'b9a88a'}[v]
    for q in (-1,1):
        stem((q*.44,0,.46),(q*.33,1.60,.20),.040,c);stem((q*.44,0,-.52),(q*.33,2.30,-.30),.040,c)
        stem((q*.415,.42,.39),(q*.415,.42,-.47),.024,shade(c,.94));stem((q*.37,1.06,.29),(q*.38,1.06,-.42),.024,shade(c,.94));stem((q*.34,1.86,.18),(q*.33,1.86,-.26),.030,c);stem((q*.33,1.60,.20),(q*.34,1.86,.18),.026,c)
    for i,y in enumerate((.30,.62,.94,1.24)):t=y/1.60;box(0,y,.46-.26*t+.05,.80-.20*t,.035,.11,shade(c,(1,.95)[i%2]))
    box(0,1.58,-.04,.70,.05,.56,c)
    for i in range(4):f=len(parts);box(0,0,0,.66,.13,.03,shade(c,(1,.96)[i%2]));place(f,(0,1.72+i*.155,-.315-.010*i),turned(-6,0,0))
    # His ring, his towel, and what he is not supposed to have up there.
    f=len(parts);torus(.235,.062,0,(RED,WHITE),20,5);place(f,(-.45,1.16,.0),turned(0,0,90))
    f=len(parts);box(0,0,0,.30,.42,.012,'3f8fd0');box(0,.10,.007,.30,.05,.002,WHITE);box(0,.26,.007,.30,.05,.002,WHITE);place(f,(.40,1.40,-.08),turned(0,90,0))
    box(.0,2.30,-.335,.52,.17,.03,RED);f=len(parts);[box(-.17+i*.085,2.345,-.318,.055,.075,.004,WHITE) for i in range(5)]
    drum(.27,1.63,.10,.065,.11,'c98a44');drum(.27,1.735,.10,.050,.03,WHITE)
def life_ring(v,s):
    """For emergencies, of which there has been one. It was the post."""
    box(0,-.2,0,.11,1.75,.11,WHITE);box(0,1.50,0,.16,.05,.16,RED);box(0,.56,.065,.62,.86,.025,RED);box(0,.60,.080,.54,.78,.008,shade(RED,.86))
    f=len(parts);torus(.235,.062,0,(WHITE,RED),24,6);place(f,(0,1.00,.145),turned(90));
    for i in range(4):a=math.pi/4+i*math.pi/2;ball(.30*math.cos(a),1.00+.30*math.sin(a),.15,.035,.035,.035,ROPE)
    arc([(.30*math.cos(t)*(1.03-.10*abs(math.sin(2*t))),1.00+.30*math.sin(t)*(1.03-.10*abs(math.sin(2*t))),.155) for t in [i*math.tau/24 for i in range(25)]],.010,ROPE)
    for i in range(6):a=i*1.05;stem((.10*math.cos(a),.66+.035*math.sin(a),.12),(.10*math.cos(a+1.05),.66+.035*math.sin(a+1.05),.125),.011,ROPE)
def cool_box(v,s):
    c={'Blue':'2f7fc0','Red':'c83a34'}[v]
    part(0,0,0,.52,.30,.32,c,'padded');box(0,.285,0,.49,.02,.29,WHITE);
    if s=='Shut':part(0,.30,0,.54,.07,.34,WHITE,'padded')
    else:
        f=len(parts);part(0,0,0,.54,.07,.34,WHITE,'padded');place(f,(0,.34,-.19),turned(-74));rng=random.Random(4);box(0,.27,0,.45,.02,.26,'cfe6ee')
        for i in range(16):f=len(parts);box(0,0,0,.040,.034,.040,'eef7f8');place(f,(rng.uniform(-.19,.19),.285,rng.uniform(-.10,.10)),turned(rng.uniform(0,80),rng.uniform(0,80),0))
        for i,(x,z,k) in enumerate(((-.15,.03,'5d8f48'),(-.05,-.05,'5d8f48'),(.06,.05,'c98a44'),(.16,-.02,'d8392f'))):drum(x,.24,z,.062,.14,k);drum(x,.375,z,.030,.06,k);drum(x,.43,z,.034,.012,'d9b25a')
    for q in (-1,1):arc([(q*.265,.22,-.10),(q*.300,.16,-.06),(q*.300,.16,.06),(q*.265,.22,.10)],.013,WHITE)
STRIPES={'Sea stripe':('2f8fa8',WHITE),'Peppermint':('5aa67c',WHITE),'Deckchair':('e07a3a','fbf0d4')}
def tent(v,s):
    """For getting changed in. It has a zip, a small window, and no secrets. The roof is stretched tight."""
    a,b=STRIPES[v];W=1.45;H=1.95;n=8
    for x in (-1,1):
        for z in (-1,1):drum(x*(W/2-.02),0,z*(W/2-.02),.040,H,PALE)
    for side in range(4):
        for i in range(n):
            u=-W/2+(i+.5)*W/n
            if side==0 and abs(u)<.30:continue
            x,z,w,d={0:(u,W/2,W/n*1.01,.018),1:(u,-W/2,W/n*1.01,.018),2:(W/2,u,.018,W/n*1.01),3:(-W/2,u,.018,W/n*1.01)}[side];box(x,.05,z,w,H-.07,d,(a,b)[i%2])
    # One flap tied back, and somebody's towel over the top of it.
    for i in range(3):box(.33+.035*i,.06,W/2+.03+.020*(i%2),.045,1.75,.03,(a,b)[i%2])
    drum(.37,.98,W/2+.05,.12,.03,ROPE);box(0,1.76,W/2,.66,.16,.02,a)
    f0=len(parts)
    for side in range(4):
        f=len(parts)
        for i in range(n):
            u0,u1=-.5+i/n,-.5+(i+1)/n;h=(W/2+.10)/math.cos(math.radians(36));m=(u0+u1)/2;long=h*(1-abs(m)*1.25)
            if long>.06:box(m*(W+.2)*.98,0,-long/2,(W+.2)/n,.016,long,(a,b)[i%2])
        place(f,(0,0,0),turned(36,0,0))
        place(f,(0,H-.02,W/2+.10),turned());place(f,(0,0,0),turned(0,side*90,0))
    kind('canvas',f0);ball(0,H+.60,0,.09,.09,.09,'d9b25a');stem((0,H+.5,0),(0,H+.95,0),.012,PALE);f=len(parts)
    for i in range(4):box(.06+i*.07,H+.80-.010*i,0,.07,.14-.028*i,.008,(RED,WHITE)[i%2])
    kind('loose',f)
    for i in range(7):x=-.45+.15*i;box(x,.006,-.1,.14,.022,1.1,shade(PALE,(1,.92)[i%2]))
    f=len(parts);box(0,0,0,.34,.60,.02,'f2c43d');[box(0,.08+i*.16,.011,.34,.05,.002,'e07a3a') for i in range(3)];place(f,(-.45,1.22,W/2+.02),turned())
def pitch(v,s):
    """Folding stool, rod, flask, and every sort of maggot. He has been here since it was dark. +Z is the water."""
    c={'Olive':'5b6a44','Navy':'34465e'}[v]
    for q in (-1,1):stem((q*.19,0,.17),(q*.19,.42,-.17),.014,STEEL);stem((q*.19,0,-.17),(q*.19,.42,.17),.014,STEEL)
    for z in (-.17,.17):stem((-.19,.42,z),(.19,.42,z),.014,STEEL);stem((-.19,.01,z),(.19,.01,z),.012,STEEL)
    for i in range(5):box(-.152+i*.076,.415,0,.077,.018,.36,shade(c,(1,.93)[i%2]))
    # The rod, on two rests, pointing at where it thinks they are.
    for z,y in ((.55,.52),(1.10,.62)):stem((.34,-.1,z),(.34,y,z),.010,STEEL);stem((.34,y,z),(.305,y+.06,z),.008,STEEL);stem((.34,y,z),(.375,y+.06,z),.008,STEEL)
    pts=[(.34,.50,.20),(.34,.56,.55),(.34,.66,1.10),(.34,.86,2.1),(.34,1.02,2.9),(.34,1.05,3.5)];arc(pts,.014,'3a2b20',.004)
    for i in range(3):drum(.34,.505+.02*i,.24+.10*i,.040,.02,'c9a877')
    f=len(parts);drum(0,0,0,.085,.04,'2b2c30');drum(0,.04,0,.05,.02,STEEL);place(f,(.36,.49,.44),turned(0,0,-90));stem((.42,.49,.44),(.47,.45,.44),.006,STEEL)
    f=len(parts);stem((.34,1.05,3.5),(.36,-.35,4.1),.0022,'e8eef0');ball(.36,-.33,4.1,.045,.06,.045,RED);ball(.36,-.30,4.1,.030,.05,.030,WHITE);kind('loose',f)
    # Where it all goes, and where the fish would.
    box(-.56,0,-.02,.42,.24,.30,shade(c,.8));box(-.56,.24,-.02,.44,.03,.32,c);box(-.56,.20,.135,.07,.05,.014,'d9b25a');f=len(parts);box(0,0,0,.42,.03,.30,c);place(f,(-.56,.27,-.17),turned(-68,0,0))
    for i,(x,z,k) in enumerate(((-.68,-.02,'e9c9a0'),(-.56,-.04,'e2a0a0'),(-.45,.0,'f0d86a'))):drum(x,.265,z,.085,.035,WHITE);[ball(x+.022*math.cos(j*2.4)*math.sqrt(j/9)*1.4,.302,z+.022*math.sin(j*2.4)*math.sqrt(j/9)*1.4,.012,.010,.022,k) for j in range(9)]
    for i in range(5):t=i/4;torus_=.16-.02*t;f=len(parts);torus(torus_,.006,0,('3f6b4a',),14);place(f,(-.30,.12-.16*t,.95+.32*i),turned(78,0,0))
    for i in range(10):a=i*math.tau/10;stem((-.30+.16*math.cos(a),.12+.16*math.sin(a),.95),(-.30+.14*math.cos(a),-.04+.14*math.sin(a),2.23),.003,'4f7f5a')
    drum(.34,0,-.30,.085,.26,'b23a2e');drum(.34,.26,-.30,.075,.05,WHITE);drum(.18,0,-.34,.07,.07,WHITE)
    # One umbrella, green, leaning into weather that is not there yet.
    f=len(parts);stem((0,0,0),(0,2.30,0),.014,STEEL)
    part(0,1.95,0,2.15,.38,2.15,c,'cone');part(0,1.935,0,2.16,.018,2.16,shade(c,.8),'round')
    for i in range(8):a=i*math.tau/8;stem((0,2.33,0),(1.075*math.cos(a),1.955,1.075*math.sin(a)),.008,shade(c,1.2))
    place(f,(-.10,0,-.55),turned(9,0,0))
def trolley(v,s):
    """It went in on a Saturday. Lies on the bottom, on its side, with weed on it, and is now a desirable property."""
    f=len(parts);c='9aa3a2'
    for y,w,d in ((.0,.40,.66),(.17,.46,.76),(.34,.52,.86)):
        for q in (-1,1):stem((q*w/2,.45+y,-d/2),(q*w/2,.45+y,d/2),.010,c);stem((-w/2,.45+y,q*d/2),(w/2,.45+y,q*d/2),.010,c)
    for i in range(9):
        t=i/8-.5
        for q in (-1,1):stem((q*.20,.45,t*.66),(q*.26,.79,t*.86),.006,c)
        if i%2==0:
            for q in (-1,1):stem((t*.40,.45,q*.33),(t*.52,.79,q*.43),.006,c)
        stem((-.20,.45,t*.66),(.20,.45,t*.66),.006,c)
    stem((-.27,.86,-.46),(.27,.86,-.46),.018,'d8392f')
    for x in (-1,1):
        stem((x*.20,.45,-.33),(x*.22,.10,-.30),.012,c);stem((x*.20,.45,.30),(x*.20,.10,.30),.012,c)
        for z in (-.30,.30):g=len(parts);drum(0,0,0,.11,.03,'2b2c30');place(g,(x*.20,.06,z),turned(0,0,90))
    place(f,(-.45,.22,0),turned(8,20,-82))
    rng=random.Random(9)
    for i in range(34):x,z=rng.uniform(-.7,.8),rng.uniform(-.6,.6);h=rng.uniform(.25,.75);stem((x,-.05,z),(x+.12,h*.6,z+.05),.010,GREENS[i%3]);stem((x+.12,h*.6,z+.05),(x+.30,h,z+.02),.007,GREENS[1+i%3])
    for i in range(7):ball(rng.uniform(-.8,.8),.02,rng.uniform(-.6,.6),rng.uniform(.14,.34),.14,rng.uniform(.14,.30),('7f7c72','8f8c82','6f6c62')[i%3])
    # Somebody's boot, and a bicycle bell.
    f=len(parts);box(0,0,0,.09,.06,.26,'3a2b20');drum(0,.05,-.07,.10,.20,'3a2b20',.11);place(f,(.62,.04,.35),turned(0,40,70))
def piles(v,s):
    """What is left of the old jetty. Flat on the top, which has been noticed."""
    for i,(x,z,h,r) in enumerate(((0,0,2.3,.13),(.34,.10,1.55,.12),(.10,.36,.85,.12))):
        drum(x,-2.2,z,2*r,2.2+h,shade(OAK,(1,.9,1.08)[i]));drum(x,h-.02,z,2*r+.02,.035,shade(PALE,(1.02,.92,1)[i]));drum(x,-.02,z,2*r+.012,.34,'5f7048')
        for k in range(3):a=i*2+k*2.1;ball(x+r*math.cos(a),.06+.07*k,z+r*math.sin(a),.07,.05,.07,('6f8f4a','84a05a')[k%2])
    box(.17,1.10,.05,.50,.10,.06,shade(OAK,.85),-16);drum(0,1.72,0,.29,.035,'5a5f62');drum(0,1.60,0,.29,.035,'5a5f62')
    for i in range(5):a=i*1.3;stem((.13*math.cos(a),1.64+.01*i,.13*math.sin(a)),(.14*math.cos(a+1.3),1.66+.01*i,.14*math.sin(a+1.3)),.016,ROPE)
def drinks(v,s):
    """It comes round. There is a hole for each of them and an umbrella for the look of the thing."""
    torus(.42,.13,.055,('f2c43d','3fb6a4') if v=='Pineapple' else ('ee7fa8',WHITE),24,3);drum(0,-.02,0,.66,.11,shade(WHITE,.96));drum(0,.085,0,.62,.006,'cfe9ee')
    for i,c in enumerate(('5d8f48','c98a44','ee6a4a','5d8f48','e9b23c')):
        a=i*math.tau/5;x,z=.20*math.cos(a),.20*math.sin(a)
        if i%2==0:drum(x,.085,z,.060,.15,c);drum(x,.235,z,.028,.07,c)
        else:drum(x,.085,z,.075,.11,'eaf6f4');drum(x,.090,z,.066,.085,c);stem((x,.12,z),(x+.03,.27,z+.01),.005,WHITE)
    stem((0,.08,0),(.02,.62,0),.008,PALE);f=len(parts);part(0,0,0,.42,.13,.42,'ee6a4a','cone');[box(0,.01,0,.424-.0,.010,.03,WHITE,i*45) for i in range(4)];place(f,(.02,.56,0),turned(0,0,-6))

if __name__=='__main__':
    T='outdoor river water swimming ';L='landscaping/riverside';W='equipment/river'
    asset('lifeguard_chair','Lifeguard’s chair',W,T+'seat high ladder lifeguard whistle pool beach',chair,variants=('White','Weathered'),climb='easy',walk_boxes=[[0,-.02,.95,1.1,1.6]])
    asset('life_ring','Life ring on a post',W,T+'lifebuoy safety rescue sign pool beach',life_ring,climb='rough',walk_boxes=[[0,0,.5,.3,1.5]])
    asset('cool_box','Cool box','props/food',T+'picnic ice drinks beer cooler beach',cool_box,variants=('Blue','Red'),states=('Open','Shut'),climb='rough')
    asset('changing_tent','Changing tent',W,T+'tent canvas bounce stripe changing beach',tent,variants=tuple(STRIPES),climb='rough',walk_boxes=[[0,-.72,1.5,.1,1.9],[-.72,0,.1,1.5,1.9],[.72,0,.1,1.5,1.9]],shelter=[[0,0,1.5,1.5,1.9]])
    asset('angling_pitch','Somebody’s fishing things',W,T+'angler fishing rod stool maggots keepnet umbrella tackle',pitch,variants=('Olive','Navy'),climb='rough',walk_boxes=[[0,-.05,.5,.5,.45],[-.56,-.02,.5,.45,.4],[.34,.8,.1,1.1,.6]])
    asset('sunken_trolley','Shopping trolley, at the bottom',L,T+'pike fish lair weed trolley sunken',trolley,home={'species':'pike','coat':'Old green'})
    asset('old_piles','What is left of a jetty',L,T+'post pile wood jetty perch nest',piles,climb='easy')
    asset('drinks_ring','Drinks, floating',W,T+'float inflatable bar tray drinks cocktail beer',drinks,variants=('Pineapple','Flamingo'),climb='rough',walk_boxes=[]);extra('drinks_ring',W,floats=dict(how='tray',wide=1.15,seats=[],solid=[[.52,.14,.10],[0,.30,0,.10,.5,.10]],bounce=.9,heavy=.9))
