"""Small things off a farm, most of them worth taking: a milk pail, a horseshoe, eggs, a pie, a cowbell, a hay rake.
And a rug with a picnic on it, for four to sit round."""
import json
import math
import random
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,place,root,stem,turned
from harbour_houses import shade
from mall import Sheet,ball,box,drum,picture,tilted

PALE,OAK,STEEL,STRAW,RED,BLUE='b39468','7a5a3a','b9c4c6','d9b25a','b23a2e','2f6ea0'
RUG=Sheet(1024,512)
def hoop(r,y,c,t=.006,up=.16,z=0):
    """A bucket handle, standing up."""
    for i in range(8):a,b=math.pi*i/8,math.pi*(i+1)/8;stem((r*math.cos(a),y+up*math.sin(a),z),(r*math.cos(b),y+up*math.sin(b),z),t,c)
def pail(v,s):
    drum(0,0,0,.20,.03,shade(STEEL,.86));part(0,.02,0,.25,.22,.25,STEEL,'round');drum(0,.235,0,.27,.014,shade(STEEL,1.1))
    if s=='Milk':drum(0,.238,0,.245,.012,'fbf8ef')
    else:drum(0,.238,0,.245,.011,shade(STEEL,.6))
    hoop(.125,.235,shade(STEEL,.7))
def feed(v,s):
    drum(0,0,0,.24,.20,'3d6b4a');drum(0,.20,0,.26,.012,shade('3d6b4a',1.2));drum(0,.205,0,.235,.012,'d9b46a');ball(0,.215,0,.18,.05,.18,'cfa658');hoop(.12,.21,'2b2c30')
def rake(v,s):
    """The same length as a broom, and in the same hands."""
    drum(0,0,0,.030,1.30,PALE);drum(0,.02,0,.036,.05,RED)
    if s=='Hay rake' or v=='Hay rake':
        box(0,1.29,0,.52,.045,.04,OAK)
        for i in range(9):stem((-.24+i*.06,1.31,0),(-.24+i*.06,1.315,.11),.008,PALE)
        for q in (-1,1):stem((q*.15,1.30,0),(0,1.06,0),.008,PALE)
    else:
        drum(0,1.22,0,.042,.12,STEEL);stem((-.10,1.36,0),(.10,1.36,0),.012,STEEL);[stem((0,1.33,0),(q*.10,1.36,0),.012,STEEL) for q in (-1,1)]
        for x in (-.10,0,.10):stem((x,1.36,0),(x*.95,1.52,.03),.009,STEEL);stem((x*.95,1.52,.03),(x*.9,1.66,.015),.007,STEEL)
def shoe(v,s):
    c={'Iron':'6f767a','Lucky':'d9ac3f'}[v]
    for i in range(12):
        a,b=[math.radians(-38+256*(i+j)/12) for j in (0,1)];p=lambda t:(.062*math.cos(t),.012,.075*math.sin(t));stem(p(a),p(b),.012,c)
        if i%2:x,_,z=p(a);box(x,.018,z,.010,.010,.010,shade(c,.5))
def eggs(v,s):
    drum(0,0,0,.20,.03,OAK)
    for i in range(3):
        for j in range(14):a=j*math.tau/14;r=.10+.014*i;ball(r*math.cos(a+.2*i),.045+i*.035,r*math.sin(a+.2*i),.052,.034,.052,(PALE,shade(PALE,1.12))[(i+j)%2])
    drum(0,.02,0,.20,.08,'8a6a3c');rng=random.Random(3)
    for i in range(9):a=i*2.4;r=.085*math.sqrt(i/9);ball(r*math.cos(a),.135+.02*(1-i/9),r*math.sin(a),.050,.062,.050,('f1e3cf','d9a679','fbf7ec')[i%3])
    for i in range(10):a,b=math.pi*i/10,math.pi*(i+1)/10;stem((.12*math.cos(a),.11+.19*math.sin(a),0),(.12*math.cos(b),.11+.19*math.sin(b),0),.010,PALE)
def pie(v,s):
    c='d9a04e';drum(0,0,0,.20,.035,'e9e4d6');drum(0,.03,0,.235,.02,'f4f0e4');drum(0,.045,0,.215,.03,c);ball(0,.075,0,.20,.055,.20,shade(c,1.08))
    for i in range(16):a=i*math.tau/16;ball(.103*math.cos(a),.07,.103*math.sin(a),.040,.030,.040,shade(c,.92))
    for a in (0,60,120):k=len(parts);box(0,.0,0,.045,.006,.014,'7a3a20');tilted(k,(.03*math.cos(math.radians(a*2)),.101,.03*math.sin(math.radians(a*2))),0,a)
def jam(v,s):
    c={'Strawberry':'b3283a','Honey':'e0a12c'}[v];drum(0,0,0,.075,.085,c);parts[-1].append(.15);drum(0,.085,0,.066,.016,'e9e4d6');part(0,.096,0,.092,.016,.092,RED if v=='Strawberry' else 'f4ead0','padded');box(0,.022,.0375,.045,.04,.003,'f8f2e2')
def bell(v,s):
    [part(0,i*.02,0,.125-.007*i,.021,.095-.006*i,'d9a640','round') for i in range(6)];drum(0,.12,0,.05,.02,'b9862c')
    drum(0,-.015,0,.025,.03,'5a4636');[box(0,.14,q*.0,.13,.03,.02,'8a3b2c') for q in (0,)];hoop(.06,.15,'8a3b2c',.010,.10)
def carrots(v,s):
    for i in range(6):
        x=(i-2.5)*.026;k=len(parts);part(0,0,0,.030,.17,.030,('e07a2e','ef8b3a')[i%2],'cone');tilted(k,(x,.02+.012*(i%2),.06),90,(i-2.5)*5)
        for j in range(3):stem((x*.6,.022,-.03),(x*1.6+(j-1)*.025,.04+.02*j,-.17),.004,'5d8f48')
    box(0,.008,-.035,.10,.035,.02,'c9b08a')
def brush(v,s):
    part(0,.03,0,.10,.035,.20,OAK,'padded');box(0,0,0,.085,.035,.18,'e5d6b0');part(0,.05,0,.11,.012,.07,RED,'padded')
def hamper(v,s):
    c='b98a4e'
    for i in range(6):box(0,i*.036,0,.46+.008*(i%2),.035,.30+.008*(i%2),shade(c,1+.08*(i%2)))
    k=len(parts);box(0,0,-.155,.48,.03,.32,shade(c,1.1));[box(x,.03,-.155,.02,.006,.32,'7a3a24') for x in (-.14,.14)]
    if s=='Shut':tilted(k,(0,.216,.155))
    else:tilted(k,(0,.216,-.150),-104 if False else 76);box(0,.20,0,.42,.012,.26,'f4ead0');[ball(-.14+.09*i,.235,.02*(-1)**i,.08,.07,.08,('c83a2e','7fa04a','c83a2e','d9b25a')[i]) for i in range(4)];drum(.14,.10,-.06,.07,.24,'2f5a3c');drum(.14,.34,-.06,.03,.07,'2f5a3c')
    for x in (-.14,.14):box(x,.09,.153,.022,.10,.006,'7a3a24')
    for i in range(8):a,b=math.pi*i/8,math.pi*(i+1)/8;stem((.07*math.cos(a),.13+.05*math.sin(a),.160),(.07*math.cos(b),.13+.05*math.sin(b),.160),.008,'7a3a24')

CLOTHS=('Red gingham','Blue gingham','Tartan')
def rug(v,s):
    """Two metres and a bit each way. What there is to eat is in the middle, and the edges are for sitting on."""
    c={'Red gingham':'c9564a','Blue gingham':'5b82b5','Tartan':'2f5a4c'}[v]
    part(0,0,0,2.5,.022,2.5,shade(c,.9),'padded');k=len(parts);picture(0,-1.23,0,2.46,2.46,RUG.at[v]);tilted(k,(0,.0235,0),-90)
    if s=='Bare':return
    plate=lambda x,z:(drum(x,.022,z,.20,.012,'f4f0e4'),drum(x,.031,z,.15,.006,'e6dfcf'))
    for x,z in ((.62,.42),(-.62,.42),(.62,-.42),(-.62,-.42)):plate(x,z)
    plate(0,.05);box(0,.03,.05,0,0,0,'f4f0e4');parts.pop()
    for i in range(4):
        for j in range(2):k=len(parts);part(-.05,0,-.03,.10,.022,.07,'f0d9a8','box');part(-.05,.022,-.03,.096,.012,.068,('7fa656','d98a80')[j],'box');part(-.05,.034,-.03,.10,.022,.07,'f0d9a8','box');tilted(k,(.02+.03*(i%2),.037+.052*j,.06+.02*i-.03),0,i*84)
    k=len(parts);pie('','');place(k,(-.30,.022,-.10),turned(0,20))
    k=len(parts);hamper('','Open');place(k,(.05,.022,-.52),turned(0,8))
    k=len(parts);jam('Strawberry','');place(k,(.32,.022,.18))
    drum(.34,.022,-.14,.085,.26,RED);drum(.34,.28,-.14,.075,.05,'e9e4d6')
    for x,z in ((.46,.12),(-.45,.20),(-.40,-.34)):drum(x,.022,z,.075,.065,'f4f0e4');drum(x,.083,z,.066,.004,'8a5a34')
    for i,(x,z) in enumerate(((-.12,.30),(-.05,.34),(-.14,.36))):ball(x,.06,z,.078,.074,.078,('c83a2e','c83a2e','9ab04a')[i])
def cloths():
    for v in CLOTHS:
        im=Image.new('RGB',(340,340),'#f6f1e4');d=ImageDraw.Draw(im,'RGBA')
        if v!='Tartan':
            c=(190,52,44) if v[0]=='R' else (52,98,164);n=17;w=340//n
            for i in range(0,n,2):d.rectangle((i*w,0,i*w+w-1,339),fill=(*c,118));d.rectangle((0,i*w,339,i*w+w-1),fill=(*c,118))
        else:
            d.rectangle((0,0,339,339),fill=(38,84,70,255))
            for o,w,c in ((20,26,(18,34,58,150)),(64,10,(178,44,42,190)),(78,4,(236,206,110,220))):
                for i in range(4):d.rectangle((i*85+o,0,i*85+o+w,339),fill=c);d.rectangle((0,i*85+o,339,i*85+o+w),fill=c)
        d.rectangle((2,2,337,337),outline=(246,241,228,255),width=5);RUG.add(v,im)

BIKES={'Bottle and claret':('Bottle','Claret'),'Powder and bottle':('Powder','Bottle'),'Claret':('Claret',)}
def leant(v,s):
    """Borrowed from town_bicycle, and propped up against whatever is behind it, which is -Z."""
    kit=json.loads((root/'vehicles/bicycles/town_bicycle.kit').read_text())['variants']
    for i,c in enumerate(BIKES[v]):
        k=len(parts);parts.extend(json.loads(json.dumps(next(iter(kit[c].values())))));box_=[min(r[2] for r in parts[k:]),max(r[2] for r in parts[k:]),min(r[4] for r in parts[k:]),max(r[4] for r in parts[k:])]
        if box_[3]-box_[2]>box_[1]-box_[0]:tilted(k,(0,0,0),0,90)
        tilted(k,(-.10+.34*i,0,-.10+.24*i),-15 if not i else -19,-3+8*i)

if __name__=='__main__':
    cloths();F='props/farm';T='outdoor farm '
    asset('milk_pail','Milk pail',F,T+'dairy milk bucket',pail,states=('Milk','Empty'),grip=[0,.395,0,0,90,0]);asset('feed_bucket','Bucket of feed',F,T+'feed bucket corn',feed,grip=[0,.37,0,0,90,0])
    asset('hay_rake','Hay rake',F,T+'rake hay tool',lambda v,s:rake('Hay rake',s),grip=[0,.5,0,0,0,0]);asset('pitchfork','Pitchfork',F,T+'fork hay tool',lambda v,s:rake('Pitchfork',s),grip=[0,.5,0,0,0,0])
    asset('horseshoe','Horseshoe',F,T+'horse lucky shoe',shoe,variants=('Iron','Lucky'));asset('egg_basket','Basket of eggs',F,T+'food eggs basket',eggs);asset('pork_pie','Pork pie','props/food','food snack picnic pie',pie)
    asset('jam_jar','Jar',F.replace('farm','food'),'food snack jam honey picnic',jam,variants=('Strawberry','Honey'));asset('cow_bell','Cowbell',F,T+'bell cow',bell);asset('carrots','Bunch of carrots','props/food','food vegetable carrot snack',carrots)
    asset('dandy_brush','Dandy brush',F,T+'horse brush groom',brush);asset('picnic_hamper','Picnic hamper',F,'outdoor picnic basket hamper food',hamper,states=('Shut','Open'))
    asset('picnic_blanket','Picnic on a rug','furniture/tables','outdoor picnic blanket rug meadow food',rug,variants=CLOTHS,states=('Lunch','Bare'),texture=RUG.code(True),climb='rough')
    asset('leant_bicycles','Bicycles, leant up','vehicles/bicycles','outdoor bicycle bike leaning picnic',leant,variants=tuple(BIKES),climb='rough')
