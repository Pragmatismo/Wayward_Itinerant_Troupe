"""A riding crop, and a lady who knows how to use one: out from under her arm, swished at whatever is in reach, and
tapped against her own boot when nothing is. And what she does the rest of the time.

crop_ clips go with the net_ ones in catch_net.py, one for one, for somebody with a shorter reach and only one
hand on it. Run after pastime_motion.py and catch_net.py.
"""
import json
import math
from kit_recipe import asset,part,parts,place,stem,turned
from pastime_motion import HIPS,P,ROOT,STAND,at,clip,prop
from catch_net import WIDE,degrees,frame,unit

LONG=.66;HOLD=.05         # the end of it, and where the hand goes
LEATHER,DARK,SILVER='3a2a24','211a1c','c9ced2'
def crop(v,s):
    c={'Brown':LEATHER,'Black':DARK}[v]
    part(0,-.012,0,.030,.020,.030,SILVER,'ball');part(0,0,0,.024,.13,.024,c,'round')
    for i in range(5):part(0,.012+i*.022,0,.0262,.006,.0262,SILVER if i==4 else '5a4038','round')
    part(0,.13,0,.013,.24,.013,c,'round');part(0,.36,0,.010,.24,.010,c,'round')
    part(0,.585,0,.016,.022,.016,SILVER,'round');f=len(parts);part(0,0,0,.034,.085,.006,'8a5a3a','padded');place(f,(0,.60,0),turned(0,0,0))
    for i in range(8):a,b=i*math.tau/8,(i+1)*math.tau/8;stem((.030*math.sin(a),-.045+.040*math.cos(a),0),(.030*math.sin(b),-.045+.040*math.cos(b),0),.0035,c)

def held(rows):
    """rows of (frame, right hand, which way it points). Turned a little at a time between two of them."""
    out=[];grip=[0,0]
    def add(f,h,way):
        y=unit(way);mouth=(0,-y[2],y[1]) if abs(y[0])<.9 else (0,0,1);x,y,z=frame(y,mouth);o=[q-HOLD*n for q,n in zip(h,y)]
        reach=[p-s for p,s in zip(h,(-.19,1.36,.02))];a=math.atan2(sum(p*q for p,q in zip(reach,x)),sum(p*q for p,q in zip(reach,z)));grip[0]+=math.sin(a);grip[1]+=math.cos(a)
        out.append(at(f,*[round(q,4) for q in o],*[round(q,2) for q in degrees(x,y,z)],r=1,l=0))
    for i,a in enumerate(rows):
        add(*a)
        if i+1==len(rows):break
        b=rows[i+1]
        for f in range(a[0]+2,b[0]-1,2):t=(f-a[0])/(b[0]-a[0]);add(f,[u+(v-u)*t for u,v in zip(a[1],b[1])],[u+(v-u)*t for u,v in zip(unit(a[2]),unit(b[2]))])
    return prop('riding_crop',out,R=[0,HOLD,0,0,round(math.degrees(math.atan2(*grip)),1),0],variant='Brown')

# Up by her ear, with the other hand on her hip. The feet are a fencer's.
UPR=((-.30,1.50,.10),(-.05,.80,-.60));HIP_L={'L':(.21,1.0,-.02)};FENCE={'L':(.12,0,.22),'R':(-.14,0,-.16)}
def ready(f):return (f,*UPR)
def poised(**k):return P(HIP_L,**{**dict(crouch=.05,spine=-2,twist=-10,head=(-2,8,0),feet=FENCE),**k})

def about():
    fling=P({'L':(.40,1.42,.20)},up=.04,spine=-8,head=(-12,0,0),feet={'L':(.14,.05,.03),'R':(-.14,.05,.03)},toes={'L':16,'R':16})
    clip('crop_out','Draw a riding crop',36,[(0,STAND),(4,fling),(9,P({'L':(.22,1.16,.20)},spine=2,head=(0,0,0))),(16,P({'L':(.16,1.20,.22)},twist=14,head=(4,10,0),spine=4)),(22,poised(spine=-6)),(28,poised()),(35,poised())],
        [held([(0,(-.02,1.16,.16),(.80,.05,-.60)),(9,(-.02,1.18,.18),(.80,.05,-.60)),(16,(.02,1.20,.20),(.84,.04,-.50)),(22,(-.34,1.40,.34),(-.50,.60,.60)),(26,(-.34,1.52,.14),(-.20,.90,-.30)),ready(35)])])
    for key,name,base,hand,way,sway,body in (('crop_run','Run with a crop','run',(-.30,1.42,.10),(-.06,.82,-.55),.03,dict(spine=12,head=(-10,0,0))),('crop_walk','Stride with a crop','walk',(-.24,1.06,.22),(-.10,.86,.48),.012,dict(spine=-2,head=(-4,0,0)))):
        d=json.loads((ROOT/'animations/default/basic'/(base+'.caj')).read_text());n=d['frames'];tracks={j:r for j,r in d['tracks'].items() if j in ('root','hips') or j[:4] in ('thig','shin','foot','toe_') or j.endswith('arm_L') or j=='hand_L'};top=P(**body)
        for j in ('spine','chest','head'):tracks[j]=[[0,*top[j]]]
        rows=[(round(k*n/4),(hand[0]+sway*math.sin(k*math.pi/2),hand[1]+sway*math.cos(k*math.pi),hand[2]),(way[0]+sway*3*math.sin(k*math.pi/2),way[1],way[2])) for k in range(4)]
        (ROOT/'animations/default/prop'/(key+'.caj')).write_text(json.dumps({**d,'name':name,'loop':True,'tracks':tracks,'props':[held(rows)]})+'\n')
    clip('crop_ready','En garde, with a crop',48,[(0,poised()),(12,poised(sway=.03,head=(-2,4,0))),(24,poised(crouch=.07)),(36,poised(sway=-.03,head=(-2,12,0))),(47,poised())],[held([ready(0),(12,(-.28,1.48,.12),(.02,.84,-.52)),ready(24),(36,(-.33,1.48,.10),(-.12,.80,-.58)),ready(47)])],loop=True)

def swishes():
    # Down and across, from her shoulder to the grass, at anything about as high as a boot.
    low=dict(crouch=.30,spine=30,twist=16,head=(-10,-6,0),feet={'L':(.13,0,.46),'R':(-.14,0,-.26)},toes={'R':26},fwd=.10)
    clip('crop_low','Swish at something low',34,[(0,poised()),(4,poised(twist=-26,spine=-6,head=(0,20,0))),(8,P(HIP_L,**{**low,'twist':-4})),(11,P(HIP_L,**low)),(16,P(HIP_L,**{**low,'twist':24})),(33,poised())],
        [held([ready(0),(4,(-.44,1.54,-.06),(-.30,.62,-.72)),(7,(-.40,1.10,.44),(-.40,.20,.90)),(9,(-.20,.78,.62),(-.12,-.52,.86)),(11,(.06,.76,.60),(.60,-.50,.60)),(14,(.28,.94,.34),(.92,.05,.10)),(20,(.26,1.10,.30),(.80,.56,-.10)),ready(33)])],hits=[7,13])
    clip('crop_across','Swish at something',32,[(0,poised()),(4,poised(twist=-32,spine=-4,head=(0,26,0))),(8,P(HIP_L,spine=8,twist=0,head=(-2,0,0),feet={'L':(.13,0,.38),'R':(-.14,0,-.22)},toes={'R':20},crouch=.12,fwd=.06)),(12,P(HIP_L,spine=10,twist=28,head=(-2,-22,0),feet={'L':(.13,0,.38),'R':(-.14,0,-.22)},toes={'R':20},crouch=.12,fwd=.06)),(18,P(HIP_L,spine=6,twist=30,head=(-2,-24,0),feet=FENCE,crouch=.08)),(31,poised())],
        [held([ready(0),(4,(-.52,1.30,-.10),(-.72,.36,-.58)),(7,(-.38,1.16,.44),(-.56,.06,.82)),(9,(-.06,1.14,.60),(.06,-.04,1)),(11,(.20,1.16,.48),(.76,.0,.62)),(15,(.32,1.24,.22),(.90,.24,-.34)),(21,(.28,1.30,.22),(.70,.66,-.20)),ready(31)])],hits=[6,12])
    clip('crop_high','Swish at something overhead',34,[(0,poised()),(5,poised(crouch=.14,spine=-4,head=(-20,0,0))),(9,P(HIP_L,up=.05,spine=-6,head=(-26,0,0),feet={'L':(.12,.07,.12),'R':(-.12,.06,-.10)},toes={'L':28,'R':30})),(13,P(HIP_L,up=.03,spine=2,head=(-24,-8,0),feet={'L':(.12,.05,.12),'R':(-.12,.04,-.10)},toes={'L':20,'R':24},twist=14)),(33,poised())],
        [held([ready(0),(5,(-.42,1.44,-.06),(-.40,.50,-.74)),(8,(-.34,1.84,.18),(-.50,.80,.30)),(10,(-.10,1.92,.34),(.0,.84,.54)),(12,(.10,1.84,.34),(.60,.66,.44)),(16,(.26,1.60,.26),(.86,.40,.0)),ready(33)])],hits=[7,13])
    clip('crop_feet','Swish round her own boots',34,[(0,poised()),(4,P(HIP_L,spine=24,twist=-14,head=(24,0,0),feet=WIDE,crouch=.08)),(9,P(HIP_L,spine=30,twist=8,head=(26,0,0),feet=WIDE,crouch=.10)),(14,P(HIP_L,spine=30,twist=-10,head=(26,0,0),feet=WIDE,crouch=.10)),(19,P(HIP_L,spine=26,twist=14,head=(26,0,0),feet=WIDE,crouch=.10)),(33,poised())],
        [held([ready(0),(4,(-.40,.98,.30),(-.50,-.80,.30)),(9,(.02,.92,.44),(.36,-.88,.30)),(14,(-.34,.94,.36),(-.40,-.86,.30)),(19,(.06,.98,.42),(.50,-.80,.30)),(25,(.0,1.26,.34),(.40,.84,.20)),ready(33)])],hits=[3,20])

def afterwards():
    # It has to go somewhere, and that was her shin.
    ow=lambda i:P({'L':(.13,.60,.20)},feet={'L':(.10,.36+.01*(i%2),.14),'R':(-.085,.05*(i%2),0)},toes={'L':-6},spine=26,head=(20,0,8*(-1)**i),crouch=.04)
    clip('crop_ow','Catch yourself on the boot',76,[(0,poised()),(6,P(HIP_L,spine=10,head=(20,10,0),feet=FENCE)),(10,P({'L':(.30,1.30,.20)},spine=-8,head=(-16,0,0),feet=FENCE)),(16,ow(0)),(22,ow(1)),(28,ow(2)),(34,ow(3)),(40,ow(4)),(50,P({'L':(.19,1.0,.10)},spine=4,head=(-6,-16,0))),(62,P(HIP_L,spine=-6,head=(-8,14,0))),(75,poised())],
        [held([ready(0),(4,(-.30,1.12,.36),(-.20,-.20,.96)),(7,(-.18,.92,.30),(.30,-.94,.10)),(12,(-.34,1.16,.20),(-.60,.40,.50)),(44,(-.36,1.14,.20),(-.60,.50,.40)),(56,(-.26,1.12,.26),(-.10,.90,.30)),ready(75)])])
    point=lambda i:(-.20+.02*(i%2),1.34+.05*(i%2),.52)
    clip('crop_point','Point it at somebody',86,[(0,poised())]+[(10+i*7,P(HIP_L,spine=6+3*(i%2),head=(2+5*(i%2),(-6,6)[i%2],0),feet=FENCE)) for i in range(8)]+[(68,P(HIP_L,spine=-4,head=(-8,0,0))),(85,poised())],[held([ready(0)]+[(10+i*7,point(i),(.06,.10+.16*(i%2),1)) for i in range(8)]+[(70,(-.26,1.10,.24),(.0,.94,.24)),ready(85)])])
    # Never mind it. She can wait. Tap. Tap. Tap.
    tap=lambda i:P(HIP_L,spine=-4,head=(-24,0,(3,-3)[(i//3)%2]),feet={'L':(.13,0,.10),'R':(-.13,0,0)})
    clip('crop_wait','Wait, tapping a boot',84,[(0,poised(head=(-24,0,0)))]+[(10+i*6,tap(i)) for i in range(11)]+[(83,poised(head=(-24,0,0)))],[held([ready(0)]+[(10+i*6,(-.32,.94,.10),(.18+.30*(i%2)*-1,-.94,.16)) for i in range(11)]+[ready(83)])])
    shade=lambda y:P({},tips={'L':(.05,1.72,.13,50)},head=(4,y,0),spine=2,twist=y*.3)
    clip('crop_search','Look about with a crop',112,[(0,poised()),(12,shade(34)),(30,shade(42)),(44,shade(-36)),(62,shade(-44)),(76,P(HIP_L,spine=34,head=(-10,20,0),crouch=.10)),(90,P(HIP_L,spine=34,head=(-10,-20,0),crouch=.10)),(111,poised())],
        [held([ready(0),(12,(-.26,1.04,.22),(-.10,.90,.36)),(66,(-.26,1.04,.22),(-.10,.90,.36)),(76,(-.22,.84,.46),(-.20,-.50,.84)),(83,(-.10,.84,.50),(.20,-.50,.84)),(90,(-.22,.84,.46),(-.20,-.50,.84)),ready(111)])])
    clip('crop_away','Tuck a crop under your arm',50,[(0,poised()),(12,P({'L':(.18,1.22,.20)},head=(4,10,0),spine=0)),(22,P({'L':(.16,1.14,.20)},head=(2,6,0),spine=-2)),(32,P(tips={'L':(.02,1.44,.15,40)},head=(-8,0,6),spine=-4)),(49,STAND)],
        [held([ready(0),(12,(-.06,1.26,.30),(.70,.20,-.30)),(22,(-.02,1.17,.18),(.82,.05,-.56)),(40,(-.03,1.16,.16),(.82,.05,-.56)),(49,(-.02,1.16,.16),(.80,.05,-.60))])])

def idling():
    """When there is no monkey about."""
    tap=lambda i:P(HIP_L,spine=-4,head=(0,(0,14,20,10,-8,-16,-10,0)[i%8],0),feet={'L':(.13,0,.10),'R':(-.13,0,0)})
    low=lambda i:((-.32,.94,.10),(.18-.30*(i%2),-.94,.16))
    clip('tap_your_boot','Tap a boot with a crop',150,[(12+i*8,tap(i)) for i in range(15)],[held([(0,(-.22,.92,.14),(.10,-.96,.10))]+[(12+i*8,*low(i)) for i in range(15)]+[(149,(-.22,.92,.14),(.10,-.96,.10))])])
    tug=lambda s,i:P({'L':(.10,1.12+.02*(i%2),.30),'R':(-.06,1.14-.02*(i%2),.31)} if s>0 else {'L':(.06,1.14-.02*(i%2),.31),'R':(-.10,1.12+.02*(i%2),.30)},head=(16,6*s,0),spine=4)
    clip('pull_on_gloves','Pull on a pair of gloves',130,[(14+i*7,tug(1,i)) for i in range(6)]+[(62+i*7,tug(-1,i)) for i in range(6)]+[(112,P({'L':(.14,1.30,.30),'R':(-.14,1.30,.30)},head=(-4,0,0),spine=-5))])
    # A riding lesson, for nobody in particular. Up, down, up, down.
    rise=lambda i:P({'L':(.07,1.04+.05*(i%2),.30),'R':(-.07,1.04+.05*(i%2),.30)},crouch=.20-.13*(i%2),spine=6,head=(-4,0,0),feet={'L':(.24,0,.02),'R':(-.24,0,.02)},chest=-6)
    clip('rising_trot','Practise a rising trot',132,[(12,rise(0))]+[(18+i*6,rise(i+1)) for i in range(16)]+[(120,P(HIPS,spine=-5,head=(-8,0,0)))])

if __name__=='__main__':
    asset('riding_crop','Riding crop','props/farm','outdoor farm horse riding crop whip',crop,variants=('Brown','Black'),grip=[0,HOLD,0,0,0,0])
    about();swishes();afterwards();idling()
