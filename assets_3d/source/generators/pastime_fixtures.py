"""Four things to put out for people to enjoy: a dartboard, a test-your-strength machine, an ice cream
tricycle and a candyfloss cart, with what is done at each. Run after pastime_scenes.py.
"""
import math
from PIL import Image,ImageDraw
import carnival
from carnival import CREAM,DARK,GOLD,OAK,PINE,RED,TEAL,disc,encode,kit,picture,post,words
from kit_recipe import part,parts,place,stem,turned
from pastime_motion import HIPS,P,STAND,at,gone,left,prop,right
from pastime_scenes import Scene

STEEL,IRON,BLUE,WHITE,PINK,BLACK='b9c2c4','3a4144','2f7fb8','fbf6ea','f7a8cc','23282c'


# ------------------------------------------------------------------ darts
BOARD=(1.73,.226)                                  # the bull is 1.73 up, and this far across to the double
def dart_art():
    s=1024;im=Image.new('RGBA',(s,512),(0,0,0,0));d=ImageDraw.Draw(im);d.rectangle((0,0,511,511),fill='#20352b')
    c=256;R=214;order=[20,1,18,4,13,6,10,15,2,17,3,19,7,16,8,11,14,9,12,5]
    d.ellipse((c-250,c-250,c+250,c+250),fill='#15181a')
    ring=lambda r,colours:[d.pieslice((c-r,c-r,c+r,c+r),i*18-99,i*18-81,fill=colours[i%2]) for i in range(20)]
    ring(R,('#c93a35','#2f8a57'));ring(R-13,('#15181a','#efe2bf'));ring(130,('#c93a35','#2f8a57'));ring(117,('#15181a','#efe2bf'))
    d.ellipse((c-22,c-22,c+22,c+22),fill='#2f8a57');d.ellipse((c-10,c-10,c+10,c+10),fill='#c93a35')
    for i in range(20):
        a=math.radians(i*18-81);d.line((c+22*math.cos(a),c+22*math.sin(a),c+R*math.cos(a),c+R*math.sin(a)),fill='#9aa3a3',width=2)
    for r in (22,117,130,R-13,R):d.ellipse((c-r,c-r,c+r,c+r),outline='#9aa3a3',width=2)
    for i,n in enumerate(order):
        a=math.radians(i*18-90);words(d,(c+232*math.cos(a),c+232*math.sin(a)),str(n),24,'#f8f0dc')
    d.rectangle((512,0,1023,511),fill='#2b3331')
    for x,head,score in ((640,'HOME',('501','441','397','340','281')),(896,'AWAY',('501','498','497','471','470'))):
        words(d,(x,46),head,40,'#f8f0dc');d.line((x-90,76,x+90,76),fill='#dcd8c8',width=3)
        for i,t in enumerate(score):
            words(d,(x,122+i*62),t,40,'#dcd8c8')
            if i<4:d.line((x-52,124+i*62,x+52,120+i*62),fill='#dcd8c8',width=4)
    d.line((768,20,768,430),fill='#dcd8c8',width=3);words(d,(768,474),'NO SPITTING ON YOUR HANDS',22,'#c9b26a');return im

def dartboard(v,s):
    c={'Pub green':'2c5a45','Dark wood':'5a3a28'}[v];y,r=BOARD
    for x in (-1,1):part(x*.50,0,-.09,.09,2.18,.06,c);part(x*.50,0,.02,.09,.06,.52,c,'padded')
    part(0,1.24,-.10,1.0,.98,.03,'20352b');part(0,2.20,-.09,1.14,.07,.10,c,'padded');part(0,1.19,-.06,1.09,.05,.14,c,'padded')
    disc(0,y,-.055,.262,.055,'15181a');picture('print',0,y-.256,-.024,.512,.512,[0,0,.5,1])
    for x in (-1,1):picture('print',x*.375,1.40,-.080,.19,.66,[.5 if x<0 else .75,0,.25,1])
    # A ledge with a few spares and a chalk.
    part(0,1.02,-.02,.70,.03,.16,c,'padded')
    for i in range(3):stem((-.20+i*.05,1.075,-.04),(-.20+i*.05,1.075,.06),.004,(RED,BLUE,GOLD)[i])
    part(.18,1.05,.0,.07,.014,.014,WHITE)
    part(0,.10,-.09,.95,.05,.05,c)
    part(0,0,2.30,.86,.012,.05,WHITE)                # the oche

def walked(f0,a,b,back=False,**k):
    """Steps from one Z to another, looking where they are going."""
    n=max(2,round(abs(b-a)/.34));out=[]
    for i in range(n+1):
        t=i/n;z=a+(b-a)*t;s=(-1)**i;w=.17*(0 if i in (0,n) else 1);d=-1 if back else 1
        feet={'L':(.095*d,.0,z+w*s),'R':(-.095*d,.0,z-w*s)}
        p=P(yaw=180 if back else 0,feet={q:(.095*g,0,w*s*g) for q,g in (('L',1),('R',-1))},arms={'L':(18*s,5,-16),'R':(-18*s,5,-16)},**k)
        p['root'][5]+=z;out.append((f0+i*8,p))
    return out
def shifted(p,z):p['root'][5]+=z;return p

def darts():
    Z=2.24;y=BOARD[0]                              # the face of the board, from the person throwing
    ready=P({'R':(-.14,1.22,.26),'L':(.12,1.06,.24)},head=(2,0,0),feet={'L':(.10,0,-.12),'R':(-.08,0,.14)},twist=8)
    spare=dict(L=[0,0,0,0,0,40])
    def dart(rows,**k):return prop('dart',rows,R=[0,-.004,-.01,0,0,0],L=[0,-.02,-.01,-40,0,0],**k)
    fan=lambda f,i:left(f,0,0,0,0,(i-1)*14,0)
    WELL=((.012,.008),(-.030,.052),(.024,.118));WILD=((-.21,.10),(.13,-.19),None)
    def stuck(f,q,i):return at(f,q[0],y+q[1],Z-.075,-6+3*i,180,0)
    def held_nodes(marks):return [dart([stuck(0,q,i)] if q else [at(0,.24,.02,Z-.36,0,120)],variant='Red' if i%2==0 else 'Blue') for i,q in enumerate(marks)]
    s=Scene('dartboard','Dartboard',{'standing':STAND,'ready':ready,'won':P(HIPS,head=(-2,0,0)),'lost':P(arms={'L':(6,2,-4),'R':(6,2,-4)},spine=8,head=(12,0,0))})
    s.d['slots']={'front':{'guest':[0,0,2.30,180]}};s.d['occupancy']='single'
    nodes=s.d['nodes'];nodes['ready']['props']={'guest':[dart([fan(0,i)],variant='Red' if i%2==0 else 'Blue') for i in range(3)]}
    nodes['won']['props']={'guest':held_nodes(WELL)};nodes['lost']['props']={'guest':held_nodes(WILD)}
    away=lambda i:gone(0)
    pick=walked(6,0,1.50)+[(48,shifted(P({'R':(-.10,1.06,.50),'L':(.12,1.06,.40)},spine=10,head=(16,0,0)),1.50)),(58,shifted(P({'R':(-.06,1.08,.50),'L':(.12,1.06,.40)},spine=10,head=(16,0,0)),1.50))]
    rest=walked(68,1.50,0,back=True)
    s.act('take_darts','Pick up the darts','standing','ready',126,pick+rest+[(116,P(yaw=20,head=(0,0,0)))],[dart([gone(0),gone(52),fan(53,i),fan(125,i)],variant='Red' if i%2==0 else 'Blue') for i in range(3)])
    s.act('put_back','Put the darts back','ready','standing',126,pick+rest+[(116,P(yaw=20))],[dart([fan(0,i),fan(54,i),gone(55)],variant='Red' if i%2==0 else 'Blue') for i in range(3)])
    aim=P({'R':(-.13,1.50,.24),'L':(.12,1.06,.24)},head=(0,0,2),feet={'L':(.10,.02,-.12),'R':(-.08,0,.14)},twist=8,spine=4,fwd=.03)
    cock=P({'R':(-.13,1.50,.12),'L':(.12,1.06,.24)},head=(0,0,2),feet={'L':(.10,.02,-.12),'R':(-.08,0,.14)},twist=8,spine=4,fwd=.03)
    let=P({'R':(-.10,1.50,.52),'L':(.12,1.06,.20)},head=(0,0,0),feet={'L':(.10,.05,-.14),'R':(-.08,0,.14)},twist=4,spine=8,fwd=.06)
    def game(key,label,to,marks,after):
        keys=[];rows=[[fan(0,i)] for i in range(3)]
        for i,q in enumerate(marks):
            f=14+i*44;keys+=[(f,P({'R':(.02,1.14,.26),'L':(.10,1.10,.26)},head=(18,0,0),feet={'L':(.10,0,-.12),'R':(-.08,0,.14)},twist=8)),(f+12,aim),(f+18,cock),(f+22,aim),(f+27,cock),(f+30,let),(f+38,P({'R':(-.14,1.36,.34),'L':(.12,1.06,.24)},head=(0,6*(i-1),6 if not q else 0),feet={'L':(.10,0,-.12),'R':(-.08,0,.14)}))]
            rows[i]+=[fan(f,i),right(f+1),right(f+29),at(f+30,-.09,1.62,.66,-4,180)]
            t=q or (.30,-.02);rows[i]+=[at(f+33,(-.09+t[0])/2,1.72,1.40,-2,180),stuck(f+36,t,i)]
            if not q:rows[i]+=[at(f+37,.30,1.68,Z-.16,40,160),at(f+44,.29,.9,Z-.34,150,80),at(f+49,.26,.04,Z-.40,0,20),at(f+53,.25,.12,Z-.38,40,80),at(f+58,.24,.02,Z-.36,0,120)]
        n=14+3*44
        s.act(key,label,'ready',to,n+len(after)*14+10,keys+[(n+6+j*14,p) for j,p in enumerate(after)],[dart(r,variant='Red' if i%2==0 else 'Blue') for i,r in enumerate(rows)])
    cheer=P({'L':(.34,1.80,.10),'R':(-.34,1.80,.10)},up=.05,spine=-6,head=(-8,0,0),toes={'L':18,'R':18});duck=P({'L':(.20,1.24,.22),'R':(-.20,1.24,.22)},crouch=.08,spine=12)
    game('throw_well','Three good darts','won',WELL,[duck,cheer,duck,P(HIPS,spine=-5,head=(-6,10,0))])
    game('throw_wild','Three terrible darts','lost',WILD,[P(tips={'L':(.09,1.66,.02,72),'R':(-.09,1.66,.02,72)},spine=4,head=(6,0,0)),P(tips={'L':(.09,1.62,.08,72),'R':(-.09,1.62,.08,72)},spine=12,head=(18,0,0)),P(arms={'L':(6,2,-4),'R':(6,2,-4)},spine=10,head=(18,0,0))])
    for a,marks in (('won',WELL),('lost',WILD)):
        def fetch(i,q):
            f=52+i*12
            return [stuck(0,q,i) if q else at(0,.24,.02,Z-.36,0,120),stuck(f,q,i) if q else at(f,.24,.02,Z-.36,0,120),fan(f+4,i),fan(171,i)]
        near=1.52;grab=[]
        for i,q in enumerate(marks):
            f=52+i*12
            grab.append((f,shifted(P({'R':(q[0]-.02,y+q[1]-.02,Z-near-.16),'L':(.12,1.10,.26)},spine=4,head=(-4,0,0)) if q else P({'R':(.18,.12,.36),'L':(.14,.60,.10)},spine=50,crouch=.30,head=(0,0,0)),near)))
            grab.append((f+6,shifted(P({'R':(-.0,1.20,.28),'L':(.12,1.10,.26)},head=(8,0,0)) if q else P({'R':(.0,1.0,.30),'L':(.12,1.0,.26)},spine=20,crouch=.10,head=(8,0,0)),near)))
        s.act('fetch_from_'+a,'Fetch the darts',a,'ready',172,walked(4,0,near)+grab+walked(100,near,0,back=True)+[(150,P(yaw=20))],[dart(fetch(i,q),variant='Red' if i%2==0 else 'Blue') for i,q in enumerate(marks)])
    s.act('take_a_bow','Take a bow','won','won',80,[(14,P({'L':(.44,1.34,.20),'R':(-.44,1.34,.20)},head=(-4,0,0))),(34,P({'L':(.30,.90,.10),'R':(-.06,1.02,.26)},spine=48,head=(10,0,0))),(48,P({'L':(.30,.90,.10),'R':(-.06,1.02,.26)},spine=48,head=(10,0,0)))],nodes['won']['props']['guest'])
    s.act('blame_the_darts','Blame the darts','lost','lost',110,[(16,P({'R':(-.24,1.42,.52)},head=(0,-6,0))),(30,P({'R':(-.24,1.36,.54)},head=(0,-6,8))),(44,P({'L':(.34,1.20,.28),'R':(-.34,1.20,.28)},head=(2,30,0))),(66,P({'L':(.36,1.26,.26),'R':(-.36,1.26,.26)},head=(2,-30,8))),(88,P(HIPS,head=(4,0,-8)))],nodes['lost']['props']['guest'])
    s.save()


# ------------------------------------------------------------------ test your strength
RUNGS=['LIMP','NEARLY','FIRM','IMPRESSIVE','STEADY ON!']
TOP=3.02
def striker_art():
    im=Image.new('RGBA',(1024,1024),(0,0,0,0));d=ImageDraw.Draw(im)
    d.rectangle((0,0,255,1023),fill='#f8f0dc')
    tone=['#8fa9a4','#6fae6a','#f3b43a','#ef7d63','#c93a35']
    for i,t in enumerate(RUNGS):
        y=1023-(i+1)*204;d.rectangle((0,y,255,y+203),fill=tone[i])
        one=Image.new('RGBA',(200,90),(0,0,0,0));words(ImageDraw.Draw(one),(100,45),t,30,'#ffffff',190,stroke=2)
        im.alpha_composite(one,(28,y+58));d.line((0,y,255,y),fill='#fff8e4',width=8)
        for k in range(1,5):d.line((0,y+k*40,24,y+k*40),fill='#fff8e4',width=4);d.line((231,y+k*40,255,y+k*40),fill='#fff8e4',width=4)
    d.rectangle((256,0,1023,383),fill='#c93a35');d.rectangle((270,14,1009,369),outline='#f3b43a',width=10)
    words(d,(640,120),'TEST YOUR',86,'#fff8e4',700,stroke=4);words(d,(640,250),'STRENGTH',112,'#f3b43a',700,stroke=5)
    d.rectangle((256,384,1023,639),fill='#17706c');words(d,(640,470),'HIT IT LIKE YOU MEAN IT',50,'#fff8e4',720);words(d,(640,560),'NO GRUNTING BEFORE NOON',38,'#f3b43a',720)
    return im
def striker(v,s):
    a,b={'Red':(RED,GOLD),'Teal':(TEAL,CREAM)}[v]
    part(0,0,-.02,.95,.10,1.05,DARK,'padded');part(0,.10,-.30,.56,.42,.36,a,'padded');part(0,.52,-.30,.60,.04,.40,b,'padded')
    part(0,.10,-.42,.40,TOP-.10,.10,a);part(-.20,.52,-.40,.05,TOP-.50,.16,b);part(.20,.52,-.40,.05,TOP-.50,.16,b)
    picture('print',0,.60,-.366,.27,2.28,[0,0,.25,1]);part(0,.56,-.350,.018,2.36,.012,STEEL)
    part(0,TOP,-.36,.52,.05,.20,b,'padded');part(0,TOP-.08,-.30,.17,.06,.17,GOLD,'ball');part(0,TOP-.05,-.30,.035,.06,.035,IRON,'round')
    part(0,TOP+.05,-.42,1.02,.52,.05,DARK,'padded');picture('print',0,TOP+.08,-.392,.96,.46,[.25,0,.75,.375]);picture('print',0,.17,-.118,.50,.26,[.25,.375,.75,.25])
    for i in range(9):
        for y in (TOP+.07,TOP+.55):parts.append(['bulb','ffe9a8' if i%2 else 'ff9d5c',round((i-4)*.118,4),y,-.385,.04,.04,.04,0])
    # The bit they hit, on a short see-saw.
    part(0,.10,.25,.09,.07,.30,OAK);part(0,.16,.27,.27,.07,.27,IRON,'round');part(0,.22,.27,.24,.035,.24,b,'round')
    first=len(parts);part(0,-.035,0,.20,.07,.05,WHITE,'padded');part(0,-.02,.028,.10,.04,.01,IRON);place(first,(0,.60,-.325));carnival.group('puck',first,(0,.60,-.325))
    first=len(parts);mallet();place(first,(.42,.055,-.30),turned(0,20,-6));carnival.group('mallet',first,(.42,.055,-.30))
def mallet():
    """Upright on its head, handle up."""
    first=len(parts);part(0,-.15,0,.17,.30,.17,OAK,'round');place(first,(0,.085,0),turned(90))
    for z in (-.12,.12):
        first=len(parts);part(0,-.014,0,.178,.028,.178,IRON,'round');place(first,(0,.085,z),turned(90))
    stem((0,.085,0),(0,.98,0),.017,PINE);part(0,.90,0,.045,.09,.045,RED,'round')

def strength():
    """The pad is .27 in front of the middle, and .88 in front of whoever is swinging."""
    Z=1.15;hold=dict(R=[0,.58,0,0,0,0],L=[0,.84,0,0,0,0]);M=lambda f,x,y,z,rx,rz=0,r=1,l=1:at(f,x,y,z,rx,0,rz,r,l)
    # Head down in front of them, handle up.
    down=lambda f:M(f,0,.08,.44,-12)
    rest=P({'R':(-.05,.80,.30),'L':(.05,1.0,.26)},spine=10,head=(4,0,0),feet={'L':(.16,0,.10),'R':(-.16,0,-.10)})
    s=Scene('high_striker','Test your strength',{'standing':STAND,'ready':rest})
    s.d['slots']={'front':{'guest':[0,0,Z,180]}};s.d['occupancy']='single'
    stay=[[0,0,-4,0,0,0,0]]
    s.d['nodes']['ready'].update(props={'guest':[prop('striker_mallet',[down(0)],**hold)]},parts={'mallet':stay})
    lift=[(16,P(yaw=30,head=(10,0,0))),(34,P({'R':(-.05,.80,.62),'L':(.05,.60,.66)},spine=30,yaw=-24,crouch=.10,head=(0,0,0))),(48,P({'R':(-.05,.90,.44),'L':(.05,1.0,.42)},spine=14,yaw=-10,head=(6,0,0)))]
    A=(-.42,.055,Z+.30)
    s.act('take_mallet','Pick up the mallet','standing','ready',72,lift,[prop('striker_mallet',[at(0,*A,0,200,6,0,0),at(30,*A,0,200,6,0,0),at(36,A[0]*.9,.10,A[2]-.1,-10,190,4,1,1),at(52,-.12,.16,.62,-14,180,0,1,1),down(66),down(71)],**hold)],parts={'mallet':[[0,0,-4,0,0,0,0],[71,0,-4,0,0,0,0]]})
    s.act('put_mallet','Put the mallet back','ready','standing',72,[(71-f,p) for f,p in reversed(lift)],[prop('striker_mallet',[down(0),down(5),at(19,-.12,.16,.62,-14,180,0,1,1),at(35,A[0]*.9,.10,A[2]-.1,-10,190,4,1,1),at(41,*A,0,200,6,0,0),at(71,*A,0,200,6,0,0)],**hold)],parts={'mallet':[[0,0,-4,0,0,0,0],[71,0,-4,0,0,0,0]]})
    stance={'L':(.20,0,.16),'R':(-.20,0,-.14)}
    def swing(key,label,power,after):
        """power 0 to 1. The puck gets that far up and comes back."""
        high=1.62+.30*power
        up=P({'R':(-.05,high,-.02),'L':(.05,high-.10,-.02)},spine=-8-10*power,fwd=-.04,head=(-10,0,0),feet=stance,up=.02*power,toes={'L':14*power,'R':18*power})
        mid=P({'R':(-.05,1.30,.46),'L':(.05,1.24,.36)},spine=16,crouch=.06,feet=stance,head=(6,0,0))
        hit=P({'R':(-.05,.74,.46),'L':(.05,.86,.34)},spine=38+8*power,crouch=.10+.10*power,fwd=-.02,feet=stance,head=(-4,0,0))
        keys=[(14,P({'R':(-.05,.94,.34),'L':(.05,1.02,.22)},spine=16,crouch=.08,feet=stance,head=(6,0,0))),(34,up),(40,up),(46,mid),(50,hit),(58,hit)]
        # Mallet rows give its foot, which is the head end, so the handle runs back to the hands.
        rows=[down(0),M(14,0,.30,.86,-46),M(24,0,1.60,.92,-120),M(34,0,high+.44,-.36,-218),M(40,0,high+.42,-.42,-222),M(46,0,1.90,.62,-140),M(50,0,.32,.90,-60),M(58,0,.33,.90,-60),M(76,0,.14,.60,-24),down(90)]
        top=round(.10+(TOP-.20-.60-.02)*power,3);t=7+round(12*power)
        puck=[[0,0,0,0,0,0,0],[50,0,0,0,0,0,0]]+[[50+round(t*i/4),0,round(top*(1-(1-i/4)**2),3),0,0,0,0] for i in range(1,5)]+[[50+t+round(t*1.3*i/4),0,round(top*(1-(i/4)**2),3),0,0,0,0] for i in range(1,5)]
        n=90+len(after)*15+14
        s.act(key,label,'ready','ready',n,keys+[(92+i*15,p) for i,p in enumerate(after)],[prop('striker_mallet',rows+[down(n-1)],**hold)],parts={'mallet':[[0,0,-4,0,0,0,0],[n-1,0,-4,0,0,0,0]],'puck':puck+[[n-1,0,0,0,0,0,0]]},
            **({'events':[{'frame':50+t,'type':'sound','id':'bell'}]} if power==1 else {}))
    one=lambda **k:P({'L':(.05,1.0,.26),**k.pop('hands',{})},**k)
    swing('swing_feeble','A feeble tap',.16,[one(tips={'R':(-.03,1.60,.11,58)},spine=10,head=(16,0,0)),one(tips={'R':(-.03,1.60,.11,58)},spine=8,head=(14,20,0))])
    swing('swing_fair','A fair whack',.56,[one(hands={'R':(-.30,1.20,.26)},head=(-10,0,6)),one(hands={'R':(-.30,1.26,.24)},head=(0,20,-6))])
    swing('ring_the_bell','Ring the bell',1,[one(hands={'R':(-.26,1.90,.06)},up=.08,spine=-8,head=(-16,0,0),toes={'L':24,'R':24}),one(hands={'R':(-.20,1.30,.22)},crouch=.08,spine=10),one(hands={'R':(-.26,1.90,.06)},up=.06,spine=-8,head=(-14,0,0),toes={'L':22,'R':22}),one(arms={'R':(-8,84,-112,-62)},head=(0,-26,0))])
    s.act('spit_on_hands','Spit on your hands','ready','ready',96,[(14,P({'R':(-.05,1.30,.24),'L':(.05,1.30,.24)},spine=8,head=(16,0,0))),(24,P({'R':(-.03,1.30,.26),'L':(.03,1.28,.26)},spine=10,head=(22,0,0)))]+[(34+i*7,P({'R':(-.03,1.20+.04*(i%2),.28),'L':(.03,1.24-.04*(i%2),.28)},spine=8,head=(8,0,0))) for i in range(5)]+[(76,P({'R':(-.24,1.10,.22),'L':(.24,1.10,.22)},spine=2,head=(-14,0,0)))],
        [prop('striker_mallet',[down(0),at(8,.30,.08,.52,-14,0,0,0,0),at(82,.30,.08,.52,-14,0,0,0,0),down(94),down(95)],**hold)],parts={'mallet':[[0,0,-4,0,0,0,0],[95,0,-4,0,0,0,0]]})
    s.save()


# ------------------------------------------------------------------ something sweet
def cart_art():
    im=Image.new('RGBA',(1024,512),(0,0,0,0));d=ImageDraw.Draw(im)
    for y,ground,ink,a,b in ((0,'#fbf6ea','#17706c','ICES','EVERY LICK LOCALLY MADE'),(256,'#f7a8cc','#7b2350','CANDYFLOSS','LIGHTER THAN IT LOOKS')):
        d.rectangle((0,y,1023,y+255),fill=ground);d.rectangle((12,y+12,1011,y+243),outline=ink,width=8);words(d,(512,y+104),a,116,ink,900);words(d,(512,y+204),b,40,ink,900)
    return im
def wheel(x,z,r,c):
    disc(x,r,z,r,.045,BLACK,turned(0,0,90));disc(x,r,z,r-.045,.05,c,turned(0,0,90));disc(x,r,z,.05,.07,STEEL,turned(0,0,90))
def carriage(c,trim,sign):
    for x in (-.46,.46):wheel(x,.10,.29,CREAM)
    part(0,.30,.06,.80,.62,.58,c,'padded');part(0,.88,.06,.90,.05,.68,trim,'padded');part(0,.34,.352,.76,.03,.01,trim)
    picture('print',0,.46,.356,.72,.36,sign)
    for x in (-.40,.40):stem((x,.92,-.18),(x,2.0,-.18),.013,WHITE);stem((x,.92,.32),(x,1.94,.32),.013,WHITE)
    n=10
    for i in range(n):
        x=(i-(n-1)/2)*1.06/n;q=c if i%2 else WHITE;part(x,2.0,.07,1.06/n,.025,.84,q);part(x,1.86,.485,1.06/n,.15,.014,q,'padded');part(x,1.86,-.345,1.06/n,.15,.014,q,'padded')
    # An honesty box. People are very nearly honest.
    part(-.30,.93,.26,.13,.12,.10,RED,'padded');part(-.30,1.05,.26,.06,.004,.012,BLACK);part(-.30,.97,.312,.09,.045,.004,CREAM)
def ice_cart(v,s):
    c,t={'Mint':('8fd3b4',CREAM),'Strawberry':('f59ab0',WHITE)}[v];carriage(c,t,[0,0,1,.5])
    # The back half of a tricycle.
    stem((0,.50,-.22),(0,.34,-.86),.022,c);stem((0,.34,-.86),(0,.78,-.62),.020,c);part(0,.80,-.62,.17,.06,.26,DARK,'padded');wheel(0,-.86,.29,CREAM)
    stem((0,.92,-.24),(0,1.04,-.30),.016,STEEL);stem((-.26,1.04,-.34),(.26,1.04,-.34),.014,STEEL)
    for x,k in ((-.02,'fdf3d6'),(.13,'f59ab0'),(.28,'a5e0c0')):part(x,.925,.02,.13,.03,.13,STEEL,'round');part(x,.93,.02,.112,.045,.112,k,'ball')
    for i in range(7):part(-.29,.93+i*.045,-.02,.030+.0,.11,.030,'d9a05b','round') if i==0 else part(-.29,1.0+i*.030,-.02,.062,.032,.062,'d9a05b' if i%2 else 'c98d48','round')
    part(.32,.93,.24,.05,.16,.05,RED,'round');part(.32,1.09,.24,.018,.04,.018,WHITE,'round')
def floss_cart(v,s):
    c,t={'Pink':('e56aa0',WHITE),'Blue':('6fb0de',WHITE)}[v];carriage(c,t,[0,.5,1,.5])
    stem((-.40,.62,-.24),(-.40,.80,-.62),.016,STEEL);stem((.40,.62,-.24),(.40,.80,-.62),.016,STEEL);stem((-.40,.80,-.62),(.40,.80,-.62),.018,DARK);part(0,0,-.16,.07,.32,.07,IRON)
    part(.10,.93,.04,.46,.13,.46,STEEL,'round');part(.10,1.05,.04,.42,.012,.42,'8d979a','round');part(.10,1.0,.04,.11,.12,.11,IRON,'round');part(.10,1.03,.04,.36,.06,.36,'fbc9df','ball')
    for i in range(4):
        x=-.36+i*.24;stem((x,1.55,-.20),(x,1.80,-.20),.005,WHITE);k=('f7a8cc','9fd0f2')[i%2]
        part(x,1.66,-.20,.15,.17,.13,k,'ball');part(x+.02,1.74,-.19,.12,.12,.11,'fbc9df' if i%2==0 else 'c8e6fa','ball')
    part(0,1.53,-.20,.82,.02,.05,WHITE)

def treats():
    def make(key,title,item,label,variant,dip,extra):
        """dip is where the good stuff is, from the person."""
        s=Scene(key,title,{'standing':STAND});s.d['slots']={'front':{'guest':[0,0,.86,180]}};s.d['occupancy']='single'
        x,y,z=dip;coin=[(12,P({'R':(-.20,.94,.06)},head=(20,-20,0))),(28,P({'R':(.27,1.16,.50),'L':(.16,1.0,.24)},spine=8,head=(20,20,0))),(36,P({'R':(.27,1.19,.50),'L':(.16,1.0,.24)},spine=8,head=(20,20,0)))]
        work=[(54+i*9,P({'L':(x+.10*math.cos(i*1.6),y+.06,z+.08*math.sin(i*1.6)),'R':(x-.08+.04*math.sin(i*2),y+.12,z-.06)},spine=14+3*(i%2),head=(18,0,0))) for i in range(7)]
        s.act('treat',label,'standing','standing',156,coin+work+[(126,P({'R':(-.08,1.30,.32)},head=(6,0,0),spine=-2)),(140,P({'R':(-.10,1.30,.28)},head=(4,0,10),spine=-3))],
            [prop('arcade_coin',[gone(0),gone(11),right(12),right(34),at(38,.30,1.0,.60),gone(39)],R=[0,.0,0,0,0,0]),prop(item,[gone(0),gone(70),right(71),right(155)],R=extra,variant=variant)])
        s.act('cannot_decide','Take ages to decide','standing','standing',130,[(18,P({'L':(.10,.92,-.14),'R':(-.10,.92,-.14)},spine=24,head=(4,-20,0))),(44,P({'L':(.10,.92,-.14),'R':(-.10,.92,-.14)},spine=26,head=(4,20,0))),(66,P(tips={'R':(-.02,1.475,.125),'L':(-.10,1.20,.19,24)},head=(6,-14,8))),(90,P(tips={'R':(-.02,1.475,.125),'L':(-.10,1.20,.19,24)},head=(6,14,-6))),(110,P({'R':(-.10,1.20,.50)},spine=8,head=(10,0,0)))])
        s.save()
    make('ice_cream_cart','Ice cream tricycle','ice_cream','Help yourself to an ice cream','Strawberry',(-.10,.98,.78),[0,.055,0,0,0,0])
    make('candyfloss_cart','Candyfloss cart','candyfloss','Spin some candyfloss','Pink',(-.10,1.05,.80),[0,.07,0,0,0,0])


if __name__=='__main__':
    kit('dartboard','Dartboard','indoor bar pub darts board cricket chalk oche',dartboard,folder='equipment/games',variants=('Pub green','Dark wood'),texture=encode(dart_art()),walk_boxes=[[0,-.04,1.12,.30,2.2]])
    carnival.MOVES.clear();parts.clear();striker('Red','Default');moves=dict(carnival.MOVES)
    kit('high_striker','Test your strength','strength hammer mallet bell tower striker',striker,variants=('Red','Teal'),texture=encode(striker_art()),moving_parts=moves)
    def loose(v,s):mallet()
    from kit_recipe import asset
    asset('striker_mallet','Big mallet','props/sports',carnival.TAGS+'hammer mallet wood',loose,grip=[0,.58,0,0,0,0])
    kit('ice_cream_cart','Ice cream tricycle','beach ices cornet dessert treat cart trolley food',ice_cart,variants=('Mint','Strawberry'),texture=encode(cart_art()))
    kit('candyfloss_cart','Candyfloss cart','sweet cotton candy treat cart trolley food',floss_cart,variants=('Pink','Blue'),texture=encode(cart_art()))
    darts();strength();treats()
