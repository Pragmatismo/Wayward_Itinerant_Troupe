"""What a farm puts out for visitors, and what they do with it: pick your own, a shop with nobody in it, and an easel
with the wrong end of a cow on it.

Everything faces +Z. The painter stands in front of the easel with her back to +Z, and the cow is behind it if there is
one. Run after farm.py, farm_motion.py and pastime_motion.py, and before pastimes.py.
"""
import math
import random
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,stem
from farm import BLUE,GREEN,LEAF,OAK,PALE,RED,STEEL,crown,tilted
from harbour_houses import CREAM,IRON,shade
from mall import Sheet,ball,box,centred,drum,extra,picture,titan
from signs import plain,script
from farm_motion import OBJ,STANDING,thing
from pose_kit import edge
from pastime_motion import P,STAND,at,clip,gone,prop,right
from shop_motion import HERE,START

CARD='c79f6c'
SIGN=Sheet(1024,824)
def board(key,w,h,lines,back,ink,edge_=None):
    im=Image.new('RGB',(w,h),back);d=ImageDraw.Draw(im);d.rectangle((5,5,w-6,h-6),outline=edge_ or ink,width=4)
    y=0;full=sum(abs(s) for _,s,_ in lines);room=(h-24-full)/(len(lines)+1)
    for t,size,f in lines:y+=room+size/2;centred(d,w/2,y+12,t,f(size),ink);y+=size/2
    SIGN.add(key,im)
def cow(key):
    """As far as she has got. It would not turn round."""
    im=Image.new('RGB',(330,260),'#dfe9ec');d=ImageDraw.Draw(im)
    for y in range(0,150,10):d.rectangle((0,y,330,y+10),fill=(176+y//4,208+y//6,226))
    d.rectangle((0,146,330,260),fill='#7fa656');[d.ellipse((x*47-30,132+(x%3)*5,x*47+40,170),fill='#6b9148') for x in range(8)]
    if key=='Front':
        d.ellipse((60,86,250,196),fill='#f4f0e6');d.ellipse((96,92,160,150),fill='#3a2c26');d.ellipse((170,110,236,172),fill='#3a2c26');[d.rectangle((x,170,x+17,234),fill='#efe9dc') for x in (84,116,190,222)]
        d.ellipse((222,60,302,142),fill='#f4f0e6');d.ellipse((240,110,300,150),fill='#e0a79c');[d.ellipse((x,84,x+9,95),fill='#241c18') for x in (244,276)];[d.ellipse((x,122,x+8,134),fill='#9a5a52') for x in (256,278)];d.ellipse((206,70,232,88),fill='#3a2c26');d.ellipse((296,70,322,88),fill='#3a2c26')
    elif key=='Back':
        d.ellipse((86,40,244,206),fill='#f4f0e6');d.ellipse((92,50,166,130),fill='#3a2c26');d.ellipse((176,110,240,190),fill='#3a2c26');[d.rectangle((x,176,x+34,240),fill='#efe9dc') for x in (104,192)];[d.rectangle((x,232,x+34,246),fill='#4a3a30') for x in (104,192)]
        d.line((166,52,170,160),fill='#cfc4b2',width=9);d.ellipse((156,156,186,192),fill='#3a2c26');d.ellipse((138,176,194,214),fill='#e8b3a8');[d.rectangle((x,206,x+8,220),fill='#d99a8e') for x in (146,160,176)]
    else:
        rng=random.Random(5)
        for i in range(26):x,y=rng.randrange(300),rng.randrange(220);d.rectangle((x,y,x+rng.randrange(14,90),y+rng.randrange(10,70)),fill=rng.choice(('#3a2c26','#f4f0e6','#c8432f','#7fa656','#d9a53c','#2f6ea0')))
        d.ellipse((130,90,170,130),fill='#f4f0e6');d.ellipse((144,104,158,118),fill='#241c18')
    SIGN.add(key,im)
def art():
    board('pick',330,300,[('PICK',64,titan),('YOUR OWN',52,titan),('Strawberries. Beans. Plums.',23,plain),('Please do not eat',25,script),('more than you weigh',25,script)],'#2f4f45','#f4ead0')
    board('shop',560,110,[('FARM SHOP',66,titan)],'#b23a2e','#f7ecd2')
    board('honest',250,150,[('HONESTY BOX',29,plain),('There is nobody here.',23,script),('Maud can see you.',23,script)],'#f4ead0','#3a2a20')
    board('prices',200,150,[('Eggs 40p',26,plain),('Jam 75p',26,plain),('Marrow: ask it',23,script)],'#33403b','#f4ead0')
    for k in ('Front','Back','Modern'):cow(k)

BERRY={'Strawberries':('d1322c',.030),'Raspberries':('b02850',.022),'Plums':('6a3a6a',.038)}
def punnet(v,s):
    """Card, with a wire handle that has never been any use to anybody."""
    c,r=BERRY[v];rng=random.Random(len(v))
    box(0,0,0,.150,.006,.110,CARD)
    for q in (-1,1):box(q*.074,0,0,.005,.055,.110,shade(CARD,.95));box(0,0,q*.054,.150,.055,.005,CARD)
    for i in range(20):
        a=i*2.4;t=math.sqrt((i+.5)/20);x,z=.060*t*math.cos(a),.042*t*math.sin(a);y=.046+.018*(1-t)+rng.uniform(0,.006);ball(x,y,z,r,r*1.1,r,shade(c,rng.uniform(.9,1.1)))
        if v=='Strawberries' and i%2==0:ball(x,y+r*.55,z,r*.6,r*.2,r*.6,LEAF[i%3])
def row(x,y,z,n,make,gap):
    for i in range(n):make(x+(i-(n-1)/2)*gap,y,z,i)
def tray(x,y,z,i):
    k=len(parts);punnet(tuple(BERRY)[i%3],'');[p.__setitem__(slice(2,5),[round(p[2]+x,4),round(p[3]+y,4),round(p[4]+z,4)]) for p in parts[k:]]
def picking(v,s):
    """A table, a great many punnets, and some scales that have been leant on."""
    for q in (-1,1):
        for z in (-.22,.22):stem((q*.62,0,z),(q*.58,.72,z*.9),.024,OAK)
    for i in range(4):box(0,.72,-.23+i*.153,1.42,.032,.148,shade(PALE,(1,.94)[i%2]))
    row(-.28,.752,.08,4,tray,.19);row(-.28,.752,-.12,4,lambda x,y,z,i:tray(x,y,z,i+1),.19)
    for i in range(6):k=.014*i;box(.24,.752+k,-.10,.150,.050 if i==0 else .012,.110,shade(CARD,1-.02*i))
    drum(.50,.752,.02,.20,.09,'c83a34');drum(.50,.842,.02,.05,.05,STEEL);drum(.50,.89,.02,.26,.022,'e9e5da');drum(.50,.79,.125,.0,.0,CREAM) if False else None
    box(.50,.768,.118,.11,.06,.006,CREAM)
    for q in (-1,1):box(-.28+q*.44,0,-.36,.07,2.02,.06,OAK)
    picture(-.28,1.14,-.322,.88,.80,SIGN.at['pick']);box(-.28,1.12,-.345,.94,.86,.04,OAK)
JAM=('b3282f','d98a2b','7a2f55','c8a63a')
def shop(v,s):
    """Everything on it was alive this morning, apart from the jam."""
    w=2.4
    for q in (-1,1):box(q*(w/2-.05),0,-.42,.09,2.30,.09,OAK);box(q*(w/2-.05),0,.42,.09,2.05,.09,OAK)
    for i in range(14):box(-w/2+.09+i*.171,.08,-.44,.165,2.05,.03,shade(GREEN,(.86,.92)[i%2]))
    for y,z,d in ((.78,.10,.72),(1.18,-.24,.34),(1.52,-.24,.34)):box(0,y,z,w-.10,.035,d,PALE)
    box(0,.10,.44,w-.06,.66,.03,shade(GREEN,.9));picture(-.55,.28,.458,.62,.36,SIGN.at['honest']);picture(.55,.26,.458,.50,.38,SIGN.at['prices'])
    # The roof, and a good deal of stripe.
    for i in range(12):
        k=len(parts);box(0,0,0,.2,.03,1.24,(RED,CREAM)[i%2]);tilted(k,(-w/2+.10+i*.2,2.24,.02),11);box(-w/2+.10+i*.2,1.99,.64,.2,.13,.02,(RED,CREAM)[i%2])
    picture(0,2.30,.50,1.50,.30,SIGN.at['shop'],pitch=-8);box(0,2.28,.47,1.56,.33,.03,OAK)
    def jar(x,y,z,i):drum(x,y,z,.075,.095,JAM[i%4]);drum(x,y+.095,z,.080,.02,('f4ead0','b23a2e')[i%2])
    row(-.55,1.215,-.24,9,jar,.115);row(-.55,1.555,-.24,9,lambda x,y,z,i:jar(x,y,z,i+2),.115)
    for i in range(3):
        for j in range(6):box(.42+i*.26,1.215,-.24,.24,.03,.26,CARD) if j==0 else None;ball(.34+i*.26+(j%3)*.07,1.26,-.30+(j//3)*.12,.05,.064,.05,('f1e3cf','d9a679')[j%2])
    for i in range(4):part(.30+i*.22,1.555,-.24,.17,.13,.17,('e07a2f','d9662a')[i%2],'ball')
    for i,(x,c) in enumerate(((-.95,'5f8f3e'),(-.68,'6f9a44'))):part(x,.815,.16,.20,.15,.42,c,'ball')
    row(-.10,.815,.20,3,tray,.19)
    for i in range(7):a=i*2.4;drum(.56+.05*math.cos(a),.815,.10+.05*math.sin(a),.012,.34,LEAF[i%3]);crown(.56+.09*math.cos(a),1.12+.02*(i%3),.10+.09*math.sin(a),.10,.09,.10,('e3b93a','d8608a','f4f2ea')[i%3],i*40)
    drum(.56,.815,.10,.17,.15,STEEL)
    # Where the money goes, in theory.
    box(.96,.815,.18,.24,.17,.18,BLUE);box(.96,.985,.18,.26,.02,.20,shade(BLUE,.8));box(.96,1.006,.18,.09,.002,.014,'1d1d1d');ball(.96,.90,.275,.035,.045,.02,IRON)
def easel(v,s):
    for q in (-1,1):stem((q*.40,0,.24),(q*.07,1.82,-.06),.017,OAK)
    stem((0,0,-.46),(0,1.76,-.07),.016,OAK);box(0,.84,.135,.80,.035,.07,shade(OAK,.9))
    k=len(parts);box(0,0,0,.70,.56,.022,'f6f3ea');picture(0,.02,.0125,.66,.52,SIGN.at[v]);tilted(k,(0,.875,.118),-9)
    box(0,1.44,-.005,.16,.05,.05,shade(OAK,.8))
    # A box of paints, a jar, and a hat's worth of rags.
    box(.52,0,.16,.36,.10,.24,shade(OAK,1.1));[box(.40+i*.04,.10,.16,.028,.012,.14,('c8432f','d9a53c','2f6ea0','7fa656','f4f0e6','3a2c26','e8b3a8')[i]) for i in range(7)]
    drum(.52,0,.38,.075,.11,'bcd6da');[stem((.52,.05,.38),(.50+.02*i,.24+.01*i,.37+.01*i),.004,OAK) for i in range(3)];part(-.50,0,.20,.20,.06,.16,'cfd6d8','padded')

def hands():
    """Out in the rows. The punnet stays in the left hand, and not everything gets as far as it."""
    box_=lambda f,x,y,z,v='Strawberries',rx=0:at(f,x,y,z,rx,0,0,0,1)
    GL=[.085,.02,0,0,0,90]
    low=lambda x,y=.20,z=.46,h=0:P({'R':(x,y,z),'L':(.24,.62,.34)},spine=46,crouch=.38,fwd=-.06,head=(-10,h,0),feet={'L':(.13,0,.14),'R':(-.14,0,-.16)},toes={'R':30})
    put=P({'R':(.10,.70,.36),'L':(.24,.62,.34)},spine=40,crouch=.34,fwd=-.06,head=(14,16,0),feet={'L':(.13,0,.14),'R':(-.14,0,-.16)},toes={'R':28})
    keys=[(18,low(-.16)),(24,low(-.16,.14))]
    for i in range(4):f=34+i*30;keys+=[(f,put),(f+12,low(-.22+.10*i,.20,.44+.04*(i%2),-10+8*i)),(f+18,low(-.22+.10*i,.14,.46+.04*(i%2),-10+8*i))]
    clip('pick_low','Pick something low down',190,keys+[(160,put),(172,P({'L':(.18,1.02,.26)},spine=-8,head=(-10,0,0)))],[prop('punnet',[box_(0,.16,.92,.24),box_(18,.17,.60,.36),box_(160,.17,.60,.36),box_(172,.12,1.0,.28),box_(189,.16,.92,.24)],L=GL)])
    up=lambda x,y=1.84,h=0:P({'R':(x,y,.24),'L':(.17,1.10,.28)},up=.05,toes={'L':22,'R':22},feet={'L':(.10,.05,.02),'R':(-.10,.05,-.04)},spine=-4,head=(-26,h,0))
    drop=P({'R':(.02,1.20,.32),'L':(.17,1.10,.28)},head=(16,8,0),spine=6)
    keys=[(16,up(-.10)),(24,up(-.10,1.70))]
    for i in range(3):f=36+i*36;keys+=[(f,drop),(f+14,up(-.20+.12*i,1.88,-12+12*i)),(f+22,up(-.20+.12*i,1.74,-12+12*i))]
    hi=lambda f:box_(f,.10,1.08,.30)
    clip('pick_high','Pick something just out of reach',170,keys+[(146,drop)],[prop('punnet',[box_(0,.16,.92,.24),hi(16),hi(146),box_(169,.16,.92,.24)],L=GL,variant='Plums')])
    # One for the box. One for quality control.
    look=lambda y:P({'R':(.02,1.10,.32),'L':(.17,1.02,.28)},head=(4,y,0),twist=y*.2)
    eat=lambda x=0:P({'R':(-.03,1.50,.19),'L':(.17,1.02,.28)},head=(x,0,0))
    chew=lambda i:P({'R':(-.15,1.10,.26),'L':(.17,1.02,.28)},head=(-4+4*(i%2),3*(-1)**i,0))
    berry=lambda f,x,y,z:at(f,x,y,z,0,0,0,1,0)
    clip('quality_control','See what one is like',140,[(12,look(0)),(24,look(52)),(40,look(-50)),(54,look(0)),(64,eat(2)),(74,eat(-10))]+[(86+i*8,chew(i)) for i in range(4)]+[(122,look(0))],
        [prop('punnet',[box_(0,.16,.92,.24),hi(12),hi(126),box_(139,.16,.92,.24)],L=GL),prop('strawberry',[berry(0,0,-9,0),berry(11,0,-9,0),berry(12,-.01,1.13,.36),berry(54,-.01,1.13,.36),[64,'mouth',0,-.01,.045,0,0,0,1,0],[74,'mouth',0,-.01,.035,0,0,0,1,0],gone(75)],R=[0,0,-.06,0,0,0])])
    big=lambda w,y=0,x=0:P({'L':(w,1.24,.34),'R':(-w,1.24,.34)},spine=-4,head=(-6+x,y,0))
    clip('would_you_look_at_that','Be impressed by the size of something',110,[(12,big(.10)),(26,big(.14,18)),(36,big(.22)),(50,big(.24,-20,8)),(62,big(.34,0,-6)),(84,big(.33,14,6))])
    # In it goes. Or something does.
    near=lambda x,y,**k:P({'R':(x,y,.46)},spine=10,**k)
    clip('be_honest','Put some money in a tin',150,[(16,P({'L':(.10,1.10,.22),'R':(-.06,1.10,.24)},head=(24,0,0),spine=4)),(44,P({'L':(.10,1.10,.22),'R':(-.03,1.12,.24)},head=(26,4,0),spine=4)),(56,P(head=(0,56,0),twist=10)),(74,P(head=(0,-54,0),twist=-10)),(90,near(-.10,1.18,head=(14,0,0))),(98,near(-.10,1.12,head=(16,0,0))),(104,near(-.10,1.20,head=(10,0,0))),(118,P({'L':(.06,1.16,.20),'R':(-.06,1.16,.20)},head=(-10,0,0),spine=-6)),(136,P({'L':(.06,1.12,.20),'R':(-.06,1.12,.20)},head=(-4,10,0),spine=-4))])

def painting():
    """One eye shut, mostly."""
    a={};N=STANDING
    hold=dict(L=(.24,1.08,.24))
    from pose_kit import stand
    def me(R=(-.16,1.06,.22),L=(.24,1.08,.24),spine=3,twist=0,head=(0,0,0),x=0,z=0,y=0,**k):return stand(x,z,y,hands={'L':L,'R':R},spine=spine,twist=twist,head=head,**k)
    pal=lambda keys:prop('painters_palette',[at(f,.22,1.09,.30,-64,18,0,0,1) for f in keys],L=[.03,.01,.05,90,0,0])
    def go(key,label,frames,keys,**k):
        q=edge(HERE,label,'standing','standing',frames,keys,start=START);b=prop('fine_brush',[right(f,0,0,0,28,0,24) for f in (0,frames-1)],R=[0,.06,0,0,0,0])
        q['props']={'guest':[pal((0,frames-1)),b]};a[key]={**q,**k}
    dab=lambda i,y=1.20:me(R=(-.10+.10*math.sin(i*1.9),y+.10*math.cos(i*1.3),.48),spine=6,head=(2,5*math.sin(i),0))
    peer=me(R=(-.26,1.02,.20),head=(-4,42,0),twist=14,spine=0)
    go('paint','Paint what is there',300,[(16,dab(0))]+[(22+i*7,dab(i)) for i in range(12)]+[(118,peer),(140,peer)]+[(156+i*7,dab(i+3)) for i in range(15)]+[(276,me(R=(-.26,1.02,.22),spine=-4,head=(-4,0,6)))],loop_start=22,loop_end=262,repeat_seconds=[16,50])
    thumb=lambda h:me(R=(-.05,1.52,.56),spine=-2,head=(h,-4,10))
    go('measure_it','Hold up a thumb at it',130,[(20,thumb(0)),(44,thumb(3)),(60,me(R=(-.05,1.44,.56),spine=-2,head=(2,-4,-10))),(84,thumb(0)),(100,thumb(4))])
    far=lambda h,y=0:me(R=(-.22,1.04,.20),z=-.20,spine=-8,head=(h,y,8))
    go('step_back','Stand back and look at it',170,[(18,me(z=-.10,R=(-.22,1.04,.20))),(34,far(-4)),(64,far(-2,10)),(84,far(-6,-12)),(104,far(4)),(122,far(-4)),(146,me(z=-.06,R=(-.20,1.04,.22)))])
    go('not_quite','Get it wrong',150,[(14,dab(0)),(22,dab(1)),(28,me(R=(-.24,1.24,.34),spine=-10,head=(-14,0,0))),(44,me(R=(-.10,1.20,.48),spine=10,head=(8,0,0))),(52,me(R=(-.02,1.22,.48),spine=10,head=(8,0,0))),(58,me(R=(-.12,1.20,.48),spine=10,head=(8,0,0))),(64,me(R=(.0,1.22,.48),spine=10,head=(8,0,0))),(84,me(R=(-.30,1.02,.16),spine=-4,head=(4,0,-14))),(118,me(R=(-.30,1.02,.16),spine=-4,head=(6,0,14)))])
    thing(OBJ,'cow_easel',{'front':[0,0,.72,180]},a,N)

def palette(v,s):
    for i in range(3):part(-.03+.03*i,0,.0,.16,.008,.19-.02*i,'b98a55','round')
    for i,c in enumerate(('c8432f','d9a53c','2f6ea0','7fa656','f4f0e6','3a2c26','e8b3a8')):a=-.6+i*.62;ball(.075*math.cos(a),.010,.078*math.sin(a),.028,.014,.026,c)
def fine_brush(v,s):
    stem((0,0,0),(0,.20,0),.004,OAK);stem((0,.20,0),(0,.225,0),.005,STEEL);stem((0,.225,0),(0,.25,0),.004,'c8432f')

if __name__=='__main__':
    art();L=SIGN.code(True);T='outdoor farm country ';E='equipment/farm'
    asset('punnet','Punnet','props/food','food fruit punnet strawberries picking snack',punnet,variants=tuple(BERRY))
    asset('painters_palette','Palette','props/farm','paint art palette',palette);asset('fine_brush','Paint brush','props/farm','paint art brush',fine_brush)
    asset('picking_stand','Pick your own',E,T+'sign table punnet strawberries fruit visitors',picking,climb='rough',texture=L)
    asset('farm_shop','Farm shop',E,T+'stall shop jam eggs honey honesty box visitors',shop,climb='rough',texture=L)
    asset('cow_easel','Easel, with a cow',E,T+'easel painting art picture cow visitors',easel,variants=('Back','Front','Modern'),climb='rough',texture=L)
    hands();painting()
