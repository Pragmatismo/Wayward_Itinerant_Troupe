"""Paws for Thought: what a pet shop keeps its stock in. Placing one on a map brings whoever lives in it.

Every kit with a door says so in `keeps`: the species, where each of them sits, the names of the two
states, where the latch is and where they come out. runtime/animals/cages.gd does the rest.
"""
import json
import math
import random
from kit_recipe import asset,part,parts,root,stem
from mall import Sheet,box,drum,ball,bulb,tilted,ring,picture,fitted,centred,titan
from harbour_houses import shade
from PIL import Image,ImageDraw
from signs import script,plain

BRASS,WOOD,DARK,WHITE,STRAW,GLASS,STEEL='cba667','a9774a','4a3527','f4efe4','dcc07a','d5e6e4','a3aba8'
LABELS=Sheet(1024,512,(255,255,255,255))
def label(name,w,h,text,sub='',back='fff6dc',ink='3d2b22'):
    im=Image.new('RGB',(w,h),'#'+back);d=ImageDraw.Draw(im);d.rectangle((3,3,w-4,h-4),outline='#'+ink,width=3);centred(d,w/2,h*(.36 if sub else .5),text,fitted(d,text,titan,w-34,int(h*.46)),'#'+ink)
    if sub:centred(d,w/2,h*.74,sub,fitted(d,sub,plain,w-30,int(h*.24)),'#'+ink)
    LABELS.add(name,im)
def tins():
    im=Image.new('RGB',(512,128),'#ffffff');d=ImageDraw.Draw(im)
    for i,(t,c,k) in enumerate((('WOOF','c8423a','fff3d8'),('Purr','4a6fa5','fff3d8'),('SEED','e0a93a','3d2b22'),('FLAKE','3f9a8f','fff3d8'))):d.rectangle((i*128,0,i*128+127,127),fill='#'+c);d.ellipse((i*128+22,16,i*128+106,100),fill='#'+shade(c,1.25));centred(d,i*128+64,62,t,fitted(d,t,titan,112,40),'#'+k)
    LABELS.add('tins',im)

def door(w,h,bars,c,hinge,wide,sides=1):
    """A little gate, hung at hinge, turned this far open."""
    k=len(parts)
    for x in (0,w):stem((x*sides,0,0),(x*sides,h,0),.006,c)
    for y in (0,h):stem((0,y,0),(w*sides,y,0),.006,c)
    for i in range(1,bars):stem((w*i/bars*sides,0,0),(w*i/bars*sides,h,0),.0032,c)
    tilted(k,hinge,0,-wide*sides)

def dome(v,s):
    """One parrot, in something a duchess might have had."""
    for i in range(3):a=i*math.tau/3+.5;stem((0,.22,0),(.25*math.cos(a),.02,.25*math.sin(a)),.016,BRASS);ball(.25*math.cos(a),.025,.25*math.sin(a),.05,.05,.05,BRASS)
    stem((0,.2,0),(0,1.0,0),.018,BRASS);ball(0,.55,0,.07,.07,.07,BRASS);drum(0,1.0,0,.74,.045,BRASS);drum(0,1.045,0,.68,.008,'e9dcc0')
    R,H=.34,.58;n=22
    for i in range(n):
        a=(i+.5)*math.tau/n
        if abs(((a-math.pi/2+math.pi)%math.tau)-math.pi)<.42:
            stem((R*math.cos(a),1.05+.44,R*math.sin(a)),(R*math.cos(a),1.05+H,R*math.sin(a)),.0045,BRASS)
        else:stem((R*math.cos(a),1.05,R*math.sin(a)),(R*math.cos(a),1.05+H,R*math.sin(a)),.0045,BRASS)
        p=[(R*math.cos(t)*math.cos(a),1.05+H+.30*math.sin(t),R*math.cos(t)*math.sin(a)) for t in (0,.5,1.0,1.45)]
        for q,r in zip(p,p[1:]):stem(q,r,.0045,BRASS)
    for y in (1.05+.44,1.05+H):ring(0,y,0,R,.007,BRASS,22)
    ball(0,1.95,0,.07,.07,.07,BRASS);ring(0,2.02,0,.035,.006,BRASS,10)
    w=2*R*math.sin(.42);door(w,.43,6,BRASS,(-w/2,1.055,R*math.cos(.42)),118 if s=='Open' else 0)
    k=len(parts);drum(0,0,0,.030,.60,WOOD);tilted(k,(-.30,1.26,0),0,0,-90)
    for x in (-1,1):drum(x*.22,1.262,.10,.085,.04,WHITE);drum(x*.22,1.302,.10,.07,.004,STRAW if x<0 else '9fc4cf')
    drum(.16,1.053,-.14,.02,.06,'c8423a');picture(0,1.0035,.372,.28,.045,LABELS.at['parrot'])

def flight(v,s):
    W,D,Y,H=1.24,.52,.78,.92
    box(0,.06,0,W,Y-.10,D,'5f8f9a');box(0,0,0,W-.08,.06,D-.08,DARK);box(0,Y-.04,0,W+.06,.04,D+.05,WHITE)
    for x in (-1,1):box(x*W/4,.12,D/2+.006,W/2-.06,Y-.24,.014,'74a6b1');ball(x*.05,.44,D/2+.022,.03,.03,.03,BRASS)
    box(0,Y,0,W,.05,D,STEEL);box(0,Y+.05,0,W-.02,.01,D-.02,'e9dcc0')
    x0,z0=W/2,D/2;top=Y+H
    for x in (-1,1):
        for z in (-1,1):stem((x*x0,Y,z*z0),(x*x0,top,z*z0),.011,WHITE)
    for y in (Y+.05,Y+.46,top):
        for z in (-1,1):stem((-x0,y,z*z0),(x0,y,z*z0),.007,WHITE)
        for x in (-1,1):stem((x*x0,y,-z0),(x*x0,y,z0),.007,WHITE)
    n=26
    for i in range(1,n):
        x=-x0+W*i/n;gap=abs(x)<.155
        stem((x,Y+.46 if gap else Y+.05,z0),(x,top,z0),.0028,WHITE);stem((x,Y+.05,-z0),(x,top,-z0),.0028,WHITE);stem((x,top,-z0),(x,top,z0),.0028,WHITE)
    for i in range(1,11):
        for x in (-1,1):z=-z0+D*i/11;stem((x*x0,Y+.05,z),(x*x0,top,z),.0028,WHITE)
    door(.31,.40,6,WHITE,(-.155,Y+.055,z0),112 if s=='Open' else 0)
    for y,z in ((Y+.36,-.10),(Y+.60,.08)):k=len(parts);drum(0,0,0,.020,W,WOOD);tilted(k,(-x0,y,z),0,0,-90)
    for x in (-.42,.42):drum(x,Y+.06,.12,.09,.035,'e2725f')
    for x in (-1,1):stem((.30+x*.06,Y+.44,-.02),(.30+x*.02,top,-.02),.003,BRASS)
    k=len(parts);drum(0,0,0,.014,.13,'e2725f');tilted(k,(.235,Y+.44,-.02),0,0,-90)
    drum(-.34,Y+.16,-.16,.07,.09,'f2d24a');box(-.34,Y+.25,-.16,.05,.012,.05,STEEL);picture(0,Y-.135,D/2+.030,.46,.075,LABELS.at['budgie'])

def hutch(v,s):
    W,D=1.34,.62;r=random.Random(5);box(0,.12,0,W,.04,D,WOOD);box(0,.64,0,W,.035,D,WOOD);box(0,.16,-D/2+.012,W,1.02,.024,WOOD)
    for x in (-1,1):
        box(x*(W/2-.012),.16,0,.024,1.02,D,shade(WOOD,.94))
        for z in (-1,1):box(x*(W/2-.03),0,z*(D/2-.03),.05,1.18,.05,DARK)
    k=len(parts);box(0,0,0,W+.16,.035,D+.20,'4f7a5a');tilted(k,(0,1.20,0),7)
    for y in (.155,.675):
        drum(0,0,0,.001,.001,STRAW)
        for i in range(46):a=r.uniform(0,6.28);x,z=r.uniform(-W/2+.08,W/2-.08),r.uniform(-D/2+.06,D/2-.05);l=r.uniform(.05,.10);stem((x-l*math.cos(a),y+.006+r.uniform(0,.02),z-l*math.sin(a)),(x+l*math.cos(a),y+.010+r.uniform(0,.02),z+l*math.sin(a)),.0032,r.choice((STRAW,'c9a95e','ecd795')))
    def front_(x,y,w,h,wide,side):
        k=len(parts)
        for q in (0,w):box(q*side,0,0,.035,h,.022,WOOD)
        for q in (0,h-.035):box(w/2*side,q,0,w,.035,.022,WOOD)
        for i in range(1,13):stem((w*i/13*side,.03,0),(w*i/13*side,h-.03,0),.0020,'cfd4d2')
        for i in range(1,9):stem((0,h*i/9,0),(w*side,h*i/9,0),.0020,'cfd4d2')
        ball((w-.05)*side,h/2,.02,.03,.03,.03,BRASS);tilted(k,(x,y,D/2),0,-wide*side)
    far=104 if s=='Open' else 0
    front_(-W/2+.03,.165,W-.06,.465,far,1)
    box(.36,.68,D/2-.005,.60,.49,.022,shade(WOOD,1.06));front_(-W/2+.03,.68,.68,.49,far,1)
    for x,c in ((.30,'e2725f'),(-.45,'4a6fa5')):drum(x,.16,.16,.13,.045,c);drum(x,.205,.16,.11,.004,'7fae5f' if x>0 else '9fc4cf')
    for i in range(3):k=len(parts);part(0,0,0,.035,.13,.035,'e8823a','cone');tilted(k,(.24+.05*i,.20,.10-.03*i),0,20*i,80)
    picture(.36,.88,D/2+.010,.44,.11,LABELS.at['rabbit'])

def pen(v,s):
    """Two of them, and everybody who has ever said they were only looking."""
    W,D,H=1.50,1.06,.50;c='e8dcc2' if v=='Puppies' else 'c9bcdc'
    box(0,.005,0,W,.015,D,'f4efe2')
    def panel(a,b,skip=False):
        n=int(math.dist(a,b)/.085);
        for y in (.07,H-.06):
            m=((a[0]+b[0])/2,(a[1]+b[1])/2);box(m[0],y,m[1],math.dist(a,b),.045,.018,c,math.degrees(math.atan2(-(b[1]-a[1]),b[0]-a[0])))
        for i in range(n+1):t=i/n;box(a[0]+(b[0]-a[0])*t,0,a[1]+(b[1]-a[1])*t,.045,H+.02*(i%2),.022,c,math.degrees(math.atan2(-(b[1]-a[1]),b[0]-a[0])))
    x,z=W/2,D/2;panel((-x,-z),(x,-z));panel((-x,-z),(-x,z));panel((x,-z),(x,z));panel((-x,z),(-.26,z));panel((.26,z),(x,z))
    k=len(parts)
    for i in range(7):box(.03+i*.077,0,0,.045,H+.02*(i%2),.022,shade(c,.93))
    for y in (.07,H-.06):box(.26,y,0,.52,.045,.018,shade(c,.93))
    tilted(k,(-.26,0,z),0,-108 if s=='Open' else 0)
    for q in (-1,1):ball(q*x,H+.09,z,.08,.08,.08,BRASS);ball(q*x,H+.09,-z,.08,.08,.08,BRASS)
    drum(-.42,.02,-.22,.58,.10,'8a5f86' if v!='Puppies' else 'a83a3f');drum(-.42,.08,-.22,.46,.045,WHITE)
    drum(.50,.02,-.30,.19,.05,STEEL);drum(.50,.07,-.30,.16,.004,'8a5a3a')
    ball(.16,.055,.22,.075,.075,.075,'c9d84e' if v=='Puppies' else 'e2725f')
    if v=='Kittens':drum(.48,.02,.16,.30,.03,WOOD);drum(.48,.05,.16,.10,.42,'d9c7a0');drum(.48,.47,.16,.28,.03,'8a5f86')
    picture(.50,.16,z+.014,.38,.19,LABELS.at['pup' if v=='Puppies' else 'kit'])

def tank(v,s):
    W,D,Y,H=1.62,.72,.66,.66
    box(0,.05,0,W-.02,Y-.05,D-.02,DARK);box(0,0,0,W-.10,.05,D-.10,'2a211c')
    for x in (-1,1):box(x*W/4,.10,D/2,W/2-.05,Y-.17,.014,shade(DARK,1.25));ball(x*.05,.36,D/2+.016,.025,.025,.025,BRASS)
    box(0,Y,0,W,.04,D,'2c2f36');box(0,Y+.04,0,W-.03,.035,D-.03,'d9b87c')
    box(0,Y+.04,-D/2+.010,W-.02,H-.06,.012,'5f6a4a')
    for z,t in ((D/2-.008,0),):box(0,Y+.04,z,W-.02,H-.06,.010,GLASS)
    for x in (-1,1):box(x*(W/2-.008),Y+.04,0,.010,H-.06,D-.02,GLASS)
    for x in (-1,1):
        for z in (-1,1):box(x*(W/2-.010),Y,z*(D/2-.010),.022,H,.022,'2c2f36')
    for z in (-1,1):box(0,Y+H-.02,z*(D/2-.010),W,.03,.022,'2c2f36')
    for x in (-1,1):box(x*(W/2-.010),Y+H-.02,0,.022,.03,D,'2c2f36')
    k=len(parts);box(0,0,D/2,W-.01,.016,D-.01,'3d4149')
    for i in range(9):box((i-4)*.17,.016,D/2,.05,.004,D*.6,'23262c')
    tilted(k,(0,Y+H+.012,-D/2),-72 if s=='Open' else 0)
    stem((.50,Y+.08,-.20),(.64,Y+.50,-.24),.030,'8a6444');stem((.60,Y+.36,-.23),(.36,Y+.50,-.26),.020,'8a6444')
    for x,z,q in ((-.56,-.16,.17),(-.40,-.24,.11),(.30,-.25,.10)):ball(x,Y+.075+q*.3,z,q*1.3,q*.8,q,'8f8a80')
    drum(-.58,Y+.075,.16,.20,.035,'7d766c');drum(-.58,Y+.106,.16,.16,.004,'8fc3cf')
    drum(.52,Y+H-.12,.04,.15,.10,'e2725f');bulb(.52,Y+H-.14,.04,.07,'ff9a5a')
    picture(0,Y-.30,D/2+.018,.62,.20,LABELS.at['snake'])

def table(v,s):
    W,D,Y=1.30,.78,.46
    for x in (-1,1):
        for z in (-1,1):box(x*(W/2-.05),0,z*(D/2-.05),.06,Y,.06,WOOD)
    box(0,Y-.03,0,W,.03,D,WOOD);box(0,Y,0,W-.04,.03,D-.04,'8a6a48')
    for z in (-1,1):box(0,Y-.03,z*(D/2-.012),W,.17,.024,shade(WOOD,1.06))if z<0 or s=='Shut' else [box(q*(W/2+.20)/2,Y-.03,z*(D/2-.012),W/2-.20,.17,.024,shade(WOOD,1.06)) for q in (-1,1)]
    for x in (-1,1):box(x*(W/2-.012),Y-.03,0,.024,.17,D,shade(WOOD,1.06))
    if s=='Open':
        k=len(parts);box(0,0,.33,.36,.018,.66,shade(WOOD,.9))
        for i in range(6):box(0,.018,.06+i*.11,.34,.010,.015,DARK)
        tilted(k,(0,Y+.012,D/2-.01),41)
    drum(-.44,Y+.03,-.18,.20,.02,'8f8a80');drum(-.44,Y+.05,-.18,.17,.004,'8fc3cf')
    for x,z in ((.40,-.20),(.47,-.10),(.34,-.09)):part(x,Y+.03,z,.10,.03,.08,'7fae5f','crown')
    k=len(parts);part(0,0,0,.34,.17,.26,'6d5038','padded');tilted(k,(-.10,Y+.03,-.24));box(-.10,Y+.03,-.108,.17,.095,.01,'1f1712');picture(0,Y-.02,D/2+.014,.40,.10,LABELS.at['tortoise'])

def fish(v,s):
    """Six tanks. Nobody has ever been seen to buy one."""
    r=random.Random(3);W=1.86;box(0,0,-.10,W,2.06,.05,DARK)
    for x in (-1,1):box(x*(W/2-.02),0,.08,.04,2.06,.42,DARK)
    for y in (.06,.72,1.38,2.02):box(0,y,.08,W,.04,.42,DARK)
    for row in range(3):
        for col in range(2):
            x,y=(col-.5)*.90,.10+row*.66;w,h,d=.84,.50,.36;box(x,y,.06,w,.045,d,'c9b07c' if (row+col)%2 else 'e8e0d0');box(x,y+.045,-.105+.03,w,h-.045,.008,('2f6f8f','2f8f8a','3a5f9a')[row]);box(x,y,.06+d/2,w,h,.006,GLASS);box(x,y+h-.03,.06,w,.005,d,'bfe3ea')
            for i in range(3):
                a=x+r.uniform(-.34,.34);k=r.uniform(.14,.34);c=r.choice(('3f8a4a','6fae4f','a04a6a'))
                for j in range(3):stem((a+.015*j,y+.045,-.02),(a+.03*(j-1),y+.045+k,-.02+.02*j),.006,c)
            part(x+r.uniform(-.25,.25),y+.045,.02,.15,.13,.12,'b9a58a','padded')
            for i in range(9 if row!=1 else 4):
                big=.030 if row!=1 else .075;c=r.choice(((('f28a2e','f7c23a'),('e2483a','f2e6d8'),('f4f1e8','e2483a')),(('3a62c8','f2d03a'),('f2d03a','2a2d3a'),('e88ab0','f6d9e4')),(('35c3d8','e2483a'),('7ad8e8','c83a5a'),('f2e25a','3a8ad8')))[row])
                fx,fy,fz=x+r.uniform(-.34,.34),y+.14+r.uniform(0,.28),.02+r.uniform(0,.16);m=r.choice((-1,1));ball(fx,fy,fz,big*1.5,big*.85,big*.45,c[0]);ball(fx-m*big*.15,fy,fz,big*.35,big*.88,big*.47,c[1]);part(fx-m*big*.95,fy-big*.4,fz,big*.6,big*.8,.004,c[1],'padded');ball(fx+m*big*.50,fy+big*.10,fz+big*.19,big*.14,big*.14,big*.08,'1a1a1e')
            for i in range(5):ball(x+.36+.008*(i%2),y+.10+i*.075,.10,.013,.013,.013,'e8f6fa')
    picture(0,2.065,.291,.80,.10,LABELS.at['fish']);box(0,2.06,.28,.84,.11,.02,WHITE)

def shelves(v,s):
    r=random.Random(7);W=1.50;box(0,0,-.16,W,2.0,.03,WHITE)
    for x in (-1,1):box(x*(W/2-.015),0,0,.03,2.0,.35,WHITE)
    for y in (.08,.58,1.02,1.46,1.96):box(0,y,0,W-.03,.03,.34,WHITE)
    for i in range(4):
        x=-.53+i*.355;c=('c8423a','4a6fa5','e0a93a','3f9a8f')[i];part(x,.11,0,.30,.40,.22,c,'padded');picture(x,.22,.112,.20,.16,[LABELS.at['tins'][0]+LABELS.at['tins'][2]*i/4,LABELS.at['tins'][1],LABELS.at['tins'][2]/4,LABELS.at['tins'][3]])
    for i in range(20):
        k=(i//3)%4;x=-.66+i*.0695;t=LABELS.at['tins'];c=('c8423a','4a6fa5','e0a93a','3f9a8f')[k];drum(x,.61,.10,.062,.085,STEEL);drum(x,.615,.10,.064,.072,c);drum(x,.696,.10,.062,.085,STEEL);drum(x,.70,.10,.064,.072,c)
    for i in range(6):x=-.58+i*.23;drum(x,1.05,.04,.15,.05+.02*(i%2),('e2725f','4a6fa5','7fae5f','c9a14a','8a5f86','f4efe4')[i])
    for i in range(7):k=len(parts);ring(0,0,0,.055,.008,('c8423a','3f9a8f','2c2f36','c9a14a')[i%4],12);tilted(k,(-.60+i*.20,1.56,.13),90)
    for i in range(5):ball(-.56+i*.27,2.05,.0,.10,.10,.10,('c9d84e','e2725f','4a6fa5','f2d24a','e88ab0')[i])

if __name__=='__main__':
    label('parrot',360,58,'DO NOT TEACH HIM ANYTHING','', 'f4ead0');label('budgie',420,68,'BUDGIES. ONE IS NEVER ENOUGH','','fff6dc');label('rabbit',360,90,'RABBITS','There were two on Monday','fff6dc');label('pup',300,150,'PUPPIES','Yes, you may look','fff6dc','7a2f34');label('kit',300,150,'KITTENS','They have chosen already','f2ecf8','5a3f66')
    label('snake',500,160,'PLEASE DO NOT TAP THE GLASS','He remembers','20242a','f2d24a');label('tortoise',380,95,'FAST ONES £2 EXTRA','','e9f2dc','35502f');label('fish',500,64,'FISH. NO REFUNDS','','dcf0f2','1f4a5a');tins()
    P='pet animal shop mall ';T='equipment/pets'
    def extra(key,**k):
        f=root/T/(key+'.kit');d=json.loads(f.read_text());d.update(k);f.write_text(json.dumps(d,separators=(',',':'))+'\n')
    two=('Shut','Open');tex=LABELS.code(True)
    PAR=('Scarlet macaw','Blue and gold macaw','Hyacinth macaw','African grey','Green amazon');SNK=('Reticulated python','Green tree python','Milk snake','Albino python','Carpet python')
    asset('parrot_cage','Parrot cage',T,P+'bird parrot macaw cage brass stand',dome,variants=PAR,states=two,texture=tex,climb='rough')
    extra('parrot_cage',keeps={v:dict(species='parrot',coats=[v],spots=[[0,1.275,0,0]],states=two,latch=[0,2.05,.05],out=[0,.85],does=['roost','roost','preen','talk','bob','dangle','flap','eat','sleep']) for v in PAR})
    asset('budgie_cage','Budgie cage',T,P+'bird budgie cage aviary',flight,states=two,texture=tex,climb='rough')
    extra('budgie_cage',keeps=dict(species='budgie',spots=[[-.44,1.15,-.10,10],[-.16,1.15,-.10,-20],[.14,1.15,-.10,15],[-.30,1.39,.08,-10],[0,1.39,.08,20],[.40,1.39,.08,-15],[.30,1.23,-.02,0]],states=two,latch=[0,1.72,.2],out=[0,.9],does=['roost','roost','preen','call','bob','sleep','flap']))
    asset('rabbit_hutch','Rabbit hutch',T,P+'rabbit hutch wood straw garden outdoor',hutch,states=two,texture=tex,climb='rough')
    extra('rabbit_hutch',keeps=dict(species='rabbit',spots=[[-.34,.165,.02,20],[.16,.165,-.10,-30],[-.30,.685,.0,40]],states=two,latch=[.5,1.27,.2],out=[0,1.0],does=['stand','lie','groom','sniff','eat','sleep','sit']))
    asset('pet_pen','Pen for puppies or kittens',T,P+'dog cat puppy kitten pen corgi',pen,variants=('Puppies','Kittens'),states=two,texture=tex,climb='rough')
    extra('pet_pen',keeps={'Puppies':dict(species='corgi',calm=True,size=.58,spots=[[-.42,.10,-.20,30],[.22,.02,.02,-10]],states=two,latch=[0,.5,.5],out=[0,1.1],does=['sit','play','wag','sleep','bark','stand','scratch','hello']),'Kittens':dict(species='cat',calm=True,size=.56,spots=[[-.42,.10,-.20,30],[.14,.02,-.06,-20],[.48,.50,.16,0]],states=two,latch=[0,.5,.5],out=[0,1.1],does=['sit','groom','sleep','lie','stand','wiggle'])})
    asset('snake_tank','Snake in a glass tank',T,P+'snake python reptile tank vivarium glass',tank,variants=SNK,states=two,texture=tex,climb='rough')
    extra('snake_tank',keeps={v:dict(species='snake',coats=[v],spots=[[-.04,.735,.0,0]],states=two,latch=[0,1.34,.1],out=[0,.9],does=['sit','sit','sleep','look_out','taste']) for v in SNK})
    asset('tortoise_table','Tortoise table',T,P+'tortoise table tray',table,states=two,texture=tex,climb='rough')
    extra('tortoise_table',keeps=dict(species='tortoise',spots=[[.16,.49,.10,40],[-.42,.49,.14,-70]],states=two,latch=[0,.66,.3],out=[0,1.25],does=['stand','sit','lie','eat','sniff','sleep']))
    asset('fish_tanks','Wall of fish tanks',T,P+'fish aquarium tank goldfish tropical wall',fish,texture=tex,climb='rough')
    asset('pet_shelves','Shelves for a pet shop',T,P+'food tin collar toy shelf',shelves,texture=tex,climb='rough')
