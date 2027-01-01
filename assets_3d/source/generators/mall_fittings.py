"""What makes a unit into a shop: lights in the ceiling, things up the walls, posters, neon, and a clock
and banners for the middle. All of it goes on any map. Run on its own; mall.py has the shops."""
import math
import random
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,place,stem,turned
from harbour_houses import shade
from mall_adverts import banner as hanging,poster
from mall import Sheet,box,drum,ball,bulb,ring,picture,fitted,centred,glow,titan,poster_art,FILMS,BRASS,STEEL,DARK,WHITE,CREAM,PEACH,MINT,LILAC,CORAL,LEAF,WOOD,extra
from signs import plain,script

# ------------------------------------------------------------------ overhead. 0 is the bottom of it.
def light(v,s):
    if v=='Panels':
        for x in (-1.35,0,1.35):
            box(x,.07,0,1.22,.05,.62,STEEL);part(x,.045,0,1.14,.03,.54,'fff6e2','bulb')
            for i in range(1,6):box(x-.57+.19*i,.03,0,.012,.045,.54,WHITE)
            for i in range(1,3):box(x,.03,-.27+.18*i,1.14,.045,.012,WHITE)
    elif v=='Spots on a track':
        box(0,.28,0,2.6,.03,.05,DARK)
        for x in (-1.2,1.2):box(x,.31,0,.03,.10,.03,DARK)
        for i in range(5):
            x=-1.1+.55*i;k=len(parts);drum(0,0,0,.10,.16,DARK);part(0,-.025,0,.085,.03,.085,'fff0c8','bulb');place(k,(x,.12,0),turned(18*(-1)**i,0,0));box(x,.24,0,.02,.06,.02,DARK)
    else:
        c=dict(zip(('Pink tube','Blue tube'),('ff7fb8','6fd3ff')))[v]
        box(0,.05,0,2.4,.05,.08,DARK);part(0,.02,0,2.3,.035,.035,c,'bulb')
def sconce(v,s):
    """A fan of brass with a light behind it. 0 is the middle of its back."""
    for i in range(7):
        a=(i-3)*18;k=len(parts);box(0,.02,0,.075-.004*abs(i-3),.40-.02*abs(i-3),.012,BRASS if i%2==0 else shade(BRASS,.8));place(k,(0,-.12,.05+.004*(i%2)),turned(0,0,-a))
    drum(0,-.20,.06,.16,.10,BRASS,.12);bulb(0,.02,.035,.16,'ffb36a')
def way_out(v,s):
    box(0,0,0,.62,.24,.08,'20242a');picture(0,.01,.042,.60,.22,NEON.at['EXIT'],shape='neon')

# ------------------------------------------------------------------ up the walls
COLOURS=('e2725f','f2c94c','3d8f93','5b3fa8','f6f2e8','d85a8a','7fae5f','2c4a6b','f08a2a','b6d8c8')
def jumpers(v,s):
    w,h=2.4,2.1;rng=random.Random(2);box(0,0,-.02,w,h,.04,CREAM)
    for i in range(5):box(-w/2+.03+i*(w-.06)/4,0,.17,.03,h,.36,WHITE)
    for j in range(6):box(0,j*(h-.03)/5,.17,w,.03,.36,WHITE)
    for c in range(4):
        for r in range(5):
            x=-w/2+.33+c*.585;y=.03+r*(h-.03)/5
            if r==4 and c%2:
                for q in (-1,1):ball(x+q*.13,y+.08,.18,.20,.14,.22,COLOURS[(c+q)%10]);part(x+q*.13,y,.18,.28,.02,.30,COLOURS[(c+q)%10],'round')
                continue
            if rng.random()<.12:continue
            n=rng.choice((3,4,5));tone=rng.randrange(10)
            for k in range(n):part(x+rng.uniform(-.012,.012),y+.058*k,.18,.43,.054,.29,COLOURS[(tone+k*(r%3))%10],'padded')
def shoe(x,y,z,c,sole='f4efe4',yaw=0,heel=0,boot=False):
    k=len(parts);tip=0 if not heel else 14
    f=len(parts);box(0,0,.0,.085,.018,.25,sole);part(0,.016,.065,.088,.060,.125,c,'padded');part(0,.016,-.065,.080,.080 if not boot else .24,.105,c,'padded');place(f,(0,.07*heel,0),turned(tip))
    if heel:box(0,0,-.095,.022,.085,.022,c)
    place(k,(x,y,z),turned(0,yaw))
def shoes(v,s):
    w,h=2.4,2.1;rng=random.Random(5);box(0,0,-.02,w,h,.04,'3f6f78');box(0,h-.24,.02,w,.24,.05,CREAM);picture(0,h-.225,.047,1.9,.21,ADS.at['shoes'])
    for r in range(5):
        y=.10+r*.345;k=len(parts);box(0,0,0,w-.1,.022,.26,WHITE);place(k,(0,y,.14),turned(10))
        for i in range(8):
            x=-w/2+.22+i*.28;kind=(r+i//3)%4;c=COLOURS[rng.randrange(10)] if kind!=1 else ('26242c','7a3b2a','7a2436')[i%3]
            shoe(x,y+.030,.14,c,yaw=18 if r%2 else -18,heel=1 if kind==2 else 0,boot=kind==3,sole='f4efe4' if kind in (0,2) else '3a2a20')
def records(v,s):
    w,h=2.4,2.2;box(0,0,-.02,w,h,.04,'2b2530')
    for r in range(5):
        y=.06+r*.42;box(0,y,.03,w-.06,.02,.09,WOOD);box(0,y+.02,.072,w-.06,.02,.008,WOOD)
        for c in range(6):
            i=(r*5+c*7+r*c)%12;k=len(parts);box(0,0,-.003,.345,.345,.006,'f6f2e8');picture(0,0,.0012,.34,.34,COVERS.at[i]);place(k,(-w/2+.235+c*.386,y+.022,.022),turned(-4))
def hear(v,s):
    """Headphones, and somewhere to lean while you pretend to know it."""
    drum(0,0,0,.46,.04,DARK);drum(0,.04,0,.07,.94,STEEL);k=len(parts);box(0,0,0,.50,.06,.36,WOOD);box(0,.06,-.02,.34,.03,.22,DARK);picture(0,.0,.181,.48,.06,NEON.at['LISTEN'],shape='print');place(k,(0,.98,0),turned(12))
    for q in (-1,1):box(q*.20,1.04,.13,.04,.02,.04,CORAL)
    stem((0,1.05,-.17),(0,1.62,-.17),.014,STEEL);stem((0,1.60,-.17),(0,1.60,-.05),.012,STEEL)
    for i in range(10):a,b=math.pi*i/10,math.pi*(i+1)/10;stem((.085*math.cos(a),1.50+.095*math.sin(a),-.05),(.085*math.cos(b),1.50+.095*math.sin(b),-.05),.008,DARK)
    for q in (-1,1):ball(q*.085,1.48,-.05,.045,.09,.085,CORAL)
# ------------------------------------------------------------------ paper and neon
COVERS=Sheet(640,480,(20,20,24,255))
def covers():
    T=(('THE BEIGE\nNOTES','d9c7a2','5a4634'),('FOG 11','b8c4c8','2c3a44'),('Synthia','5b3fa8','ff9ecb'),('TROUSERS\nOF TIME','e2725f','fff3d6'),('Live at the\nGarden Centre','5a8a45','f6e7b0'),('NEIL','26272c','ffd24a'),
       ('Hot Buttered\nGary','f2c94c','7a2436'),('Songs for a\nWet Tuesday','2c4a6b','b9e4ff'),('BRASS BAND\nON ICE','dff2ff','c5303a'),('Moog in\nthe Fog','7be0ff','3a1a5a'),('Eighteen\nWaltzes','7a2436','f0d9a0'),('Her Name\nWas Pam','f6c6d2','a83a24'))
    for i,(t,a,b) in enumerate(T):
        rng=random.Random(i);im=Image.new('RGB',(160,160),'#'+a);d=ImageDraw.Draw(im);k='#'+b;m=i%6
        if m==0:[d.line((0,70+j*12,160,90+j*12),fill='#'+shade(a,.85),width=5) for j in range(8)];d.ellipse((96,88,148,140),fill=k)
        elif m==1:[d.ellipse((rng.randint(-20,120),80+j*9,rng.randint(130,220),100+j*9),fill='#'+shade(a,1.05-.03*j)) for j in range(9)]
        elif m==2:[d.polygon([(80,150),(80+130*math.cos(j*.5),150-130*math.sin(j*.5)),(80+130*math.cos(j*.5+.25),150-130*math.sin(j*.5+.25))],fill=k) for j in range(7)]
        elif m==3:d.polygon([(40,70),(120,70),(130,155),(92,155),(80,95),(68,155),(30,155)],fill=k)
        elif m==4:[d.ellipse((20*j,80+14*(j%3),20*j+26,106+14*(j%3)),fill=k) for j in range(7)]
        else:d.ellipse((50,74,110,142),fill=k);d.rectangle((54,98,74,108),fill='#'+a);d.rectangle((84,98,104,108),fill='#'+a);d.line((74,102,84,102),fill='#'+a,width=3)
        f=(titan if t.isupper() else script);size=34
        while max(f(size).getlength(l) for l in t.split('\n'))>146:size-=2
        d.multiline_text((80,38),t,font=f(size),fill=k,anchor='mm',align='center',spacing=0,stroke_width=4,stroke_fill='#'+a);COVERS.add(i,im)
NEON=Sheet(1024,760)
def neons():
    for key,t,f,c,under in (('Be kind, rewind','be kind, rewind',script,'7be0ff',''),('Game over','GAME OVER',titan,'ff5fa8','insert coin'),('Big hair','big hair',script,'ff9ecb','it is the only kind'),('Records','RECORDS',titan,'b9a4ff',''),('New in','new in!',script,'ffb36a',''),('Hot food','HOT FOOD',titan,'ff8f6b','warm at the very least')):
        im=Image.new('RGBA',(500,190));d=ImageDraw.Draw(im);k=fitted(d,t,f,430,92 if not under or f is titan else 80);y=70 if under and f is script else 84;centred(d,250,y,t,k,'#'+shade(c,.9),stroke_width=7,stroke_fill='#'+c+'ff');centred(d,250,y,t,k,'#fffaf4')
        if under:centred(d,250,168,under,plain(28),'#'+c)
        NEON.add(key,glow(im,9))
    im=Image.new('RGBA',(300,110),'#0d3a2a');centred(ImageDraw.Draw(im),150,56,'WAY OUT',titan(58),'#8effc0');NEON.add('EXIT',im)
    im=Image.new('RGBA',(480,60),'#26272c');centred(ImageDraw.Draw(im),240,31,'Listen before you buy. Or just listen.',plain(25),'#f6f2e8');NEON.add('LISTEN',im)
def neon(v,s):
    w,h=2.9,1.102;picture(0,0,.05,w,h,NEON.at[v],shape='neon')
    for q in (-1,1):stem((q*.7,.62,0),(q*.7,.62,.045),.014,STEEL)
ADVERTS=('Shoulders','He squeaks')
ADS=Sheet(1280,1120,(240,232,214,255))
WORDS={'Trousers':('TROUSERS','Now in both legs','3d8f93','ffd27a'),'Big perm':('THE BIG PERM','It opens doors. Sideways ones','d85a8a','fff3d6'),'A tortoise':('A TORTOISE IS FOR LIFE','Possibly yours','7fae5f','2b3a20'),'Eat here':('EAT HERE','There is nowhere else','e2725f','fff3d6')}
def ads():
    for i in range(6):ADS.add(FILMS[i][0].replace('\n',' '),poster_art(i) if poster_art(i).size==(256,360) else poster_art(i).resize((256,360)))
    for key,(t,u,a,b) in WORDS.items():
        im=Image.new('RGB',(256,360),'#'+a);d=ImageDraw.Draw(im);rng=random.Random(len(t))
        for j in range(16):
            x,y=rng.randint(0,256),rng.randint(90,300);c='#'+(b if j%3 else shade(a,1.25))
            if j%3==0:d.polygon([(x,y),(x+26,y+8),(x+6,y+28)],fill=c)
            elif j%3==1:d.line([(x+k*8,y+(8 if k%2 else 0)) for k in range(6)],fill=c,width=4)
            else:d.ellipse((x,y,x+16,y+16),outline=c,width=4)
        d.rectangle((26,104,230,262),fill='#'+a);k='#'+b
        if key=='Trousers':
            for q,c in ((0,k),(70,'#'+shade(b,.8))):d.polygon([(60+q,112),(118+q,112),(126+q,256),(98+q,256),(89+q,160),(80+q,256),(52+q,256)],fill=c)
        elif key=='Big perm':
            [d.ellipse((128+62*math.cos(j*.42)-30,168+52*math.sin(j*.42)-30,128+62*math.cos(j*.42)+30,168+52*math.sin(j*.42)+30),fill=k) for j in range(15)];d.ellipse((96,140,160,226),fill='#f0c7a4');d.arc((114,186,142,210),20,160,fill='#7a2436',width=4);[d.ellipse((108+32*q,168,116+32*q,176),fill='#26272c') for q in (0,1)]
        elif key=='A tortoise':
            d.pieslice((62,130,194,270),180,360,fill=k);[d.line((90+j*26,142+6*abs(j-1),84+j*29,200),fill='#'+a,width=4) for j in range(4)];d.ellipse((186,168,224,200),fill=k);d.ellipse((208,176,213,181),fill='#'+a);[d.rectangle((80+j*70,198,104+j*70,222),fill=k) for j in (0,1)]
        else:
            d.polygon([(70,190),(186,190),(168,250),(88,250)],fill=k);[d.line((84+j*13,188,78+j*15,124+8*(j%3)),fill='#ffd24a',width=8) for j in range(8)]
        centred(d,128,52,t if len(t)<14 else 'A TORTOISE\nIS FOR LIFE',titan(36 if len(t)<12 else 32),k);centred(d,128,318,u,fitted(d,u,plain,228,26),k);ADS.add(key,im)
    for key in ADVERTS:ADS.add(key,poster(key))
    im=Image.new('RGB',(760,84),'#f6f2e8');centred(ImageDraw.Draw(im),380,42,'Every one of these has a friend out the back',plain(34),'#3f6f78');ADS.add('shoes',im)
def framed(v,s):
    box(0,0,.008,.80,1.12,.016,DARK)
    for q in (-1,1):box(q*.40,0,.018,.035,1.12,.036,BRASS);box(0,(0,1.085)[q>0],.018,.83,.035,.036,BRASS)
    picture(0,.03,.019,.745,1.055,ADS.at[v])
# ------------------------------------------------------------------ for the middle
BAN=Sheet(1536,720)
def banners():
    for i,(key,a,b,c,t) in enumerate((('Saturday','efc3a9','3d8f93','e2725f','IT’S\nSATURDAY'),('Sale','3d8f93','ffd27a','efc3a9','SALE\nOF SORTS'),('Spring','c9bcdc','e2725f','3d8f93','SPRING\nIS COMING'),('Lost','f6e7b0','7a2436','3d8f93','LOST?\nSO ARE WE'))):
        im=Image.new('RGB',(250,700),'#'+a);d=ImageDraw.Draw(im);rng=random.Random(i+3)
        for j in range(20):
            x,y=rng.randint(0,240),rng.choice((rng.randint(0,210),rng.randint(440,690)));q='#'+(b,c,shade(a,.88))[j%3]
            if j%4==0:d.polygon([(x,y),(x+46,y+14),(x+10,y+48)],fill=q)
            elif j%4==1:d.line([(x+k*13,y+(14 if k%2 else 0)) for k in range(7)],fill=q,width=7)
            elif j%4==2:d.ellipse((x,y,x+30,y+30),outline=q,width=7)
            else:d.rectangle((x,y,x+30,y+30),fill=q)
        d.rectangle((0,236,250,420),fill='#'+b);f=titan(52)
        size=52
        while max(titan(size).getlength(l) for l in t.split('\n'))>226:size-=2
        d.multiline_text((125,328),t,font=titan(size),fill='#'+a,anchor='mm',align='center',spacing=6);BAN.add(key,im)
    for key in ADVERTS:BAN.add(key,hanging(key))
def banner(v,s):
    """Hung from something. 0 is the bottom of it."""
    for yaw in (0,180):k=len(parts);picture(0,0,.008,1.15,3.22,BAN.at[v]);place(k,(0,0,0),turned(0,yaw))
    box(0,0,0,1.13,3.22,.010,CREAM);box(0,-.02,0,1.22,.04,.04,BRASS);box(0,3.20,0,1.22,.04,.04,BRASS)
    for q in (-1,1):stem((q*.55,3.22,0),(q*.30,3.85,0),.006,STEEL)
CLOCK=Sheet(256,256)
def face():
    im=Image.new('RGB',(256,256),'#f6f2e8');d=ImageDraw.Draw(im);d.ellipse((6,6,249,249),outline='#cba667',width=8)
    for i in range(12):a=i*math.tau/12;d.line((128+96*math.sin(a),128-96*math.cos(a),128+112*math.sin(a),128-112*math.cos(a)),fill='#26272c',width=9 if i%3==0 else 4)
    for a,l,w in ((math.tau*(2+50/60)/12,62,11),(math.tau*50/60,92,7)):d.line((128,128,128+l*math.sin(a),128-l*math.cos(a)),fill='#26272c',width=w)
    d.ellipse((118,118,138,138),fill='#e2725f');centred(d,128,176,'about',script(30),'#3d8f93');CLOCK.add('face',im)
def clock(v,s):
    """Where everybody says they will meet. There is a seat's worth of step round the bottom of it."""
    n=8
    for r,h,c in ((.78,.16,CREAM),(.62,.36,MINT)):
        for i in range(n):a=math.tau*(i+.5)/n;box(r*.5*math.cos(a),0,r*.5*math.sin(a),2*r*math.tan(math.pi/n),h,r,c,90-math.degrees(a))
    drum(0,.36,0,.34,.20,BRASS);drum(0,.5,0,.17,2.35,'2f6d70');drum(0,1.5,0,.23,.07,BRASS);drum(0,2.78,0,.30,.08,BRASS)
    box(0,2.86,0,.86,.86,.86,'2f6d70');box(0,2.83,0,.94,.06,.94,BRASS);box(0,3.70,0,.94,.06,.94,BRASS);part(0,3.76,0,.84,.34,.84,'2f6d70','cone');ball(0,4.16,0,.13,.13,.13,BRASS)
    for yaw in (0,90,180,270):k=len(parts);picture(0,2.92,.434,.74,.74,CLOCK.at['face']);place(k,(0,0,0),turned(0,yaw))
    for yaw in (45,135,225,315):a=math.radians(yaw);stem((.07*math.cos(a),2.45,.07*math.sin(a)),(.36*math.cos(a),2.84,.36*math.sin(a)),.016,BRASS);bulb(.50*math.cos(a),2.60,.50*math.sin(a),.15);stem((.09*math.cos(a),2.55,.09*math.sin(a)),(.46*math.cos(a),2.55,.46*math.sin(a)),.012,BRASS)
def trough(v,s):
    """Between one lot of tables and the next."""
    box(0,0,0,2.4,.62,.44,CREAM);box(0,.06,0,2.42,.05,.46,CORAL);box(0,.60,0,2.44,.05,.48,BRASS);rng=random.Random(4)
    for i in range(22):x=-1.1+i*.105;part(x,.60,rng.uniform(-.10,.10),.30,.22+.34*rng.random(),.30,LEAF[i%4],'crown')
    for i in range(3):stem((-.8+.8*i,.6,0),(-.8+.8*i+.05,1.35,0),.014,'8d8573');part(-.75+.8*i,1.2,0,.48,.42,.40,LEAF[(i+1)%4],'crown')

if __name__=='__main__':
    covers();neons();ads();banners();face();S='equipment/shops';T='indoor mall shop ';D='decor/signs'
    asset('ceiling_light','Lights for a shop ceiling','equipment/lighting',T+'light lamp strip fluorescent spotlight neon tube ceiling',light,variants=('Panels','Spots on a track','Pink tube','Blue tube'))
    asset('wall_sconce','Brass fan with a light behind it','equipment/lighting','indoor cinema theatre light lamp deco wall',sconce)
    asset('way_out_sign','Way out sign',D,'indoor cinema exit sign light',way_out,texture=NEON.code())
    asset('jumper_wall','Wall of jumpers',S,T+'clothes fashion folded shelf knitwear hats',jumpers,climb='rough')
    asset('shoe_wall','Wall of shoes',S,T+'shoes boots heels trainers shelf fashion',shoes,texture=ADS.code(True),climb='rough')
    asset('record_wall','Wall of records',S,T+'music records vinyl albums covers shelf',records,texture=COVERS.code(True),climb='rough')
    asset('listening_post','Listening post',S,T+'music records headphones',hear,texture=NEON.code())
    asset('neon_sign','Neon',D,T+'neon sign light words',neon,variants=('Be kind, rewind','Game over','Big hair','Records','New in','Hot food'),texture=NEON.code())
    asset('shop_poster','Poster in a frame',D,T+'poster picture film advert frame cinema',framed,variants=tuple(f[0].replace('\n',' ') for f in FILMS)+tuple(WORDS)+ADVERTS,texture=ADS.code(True))
    asset('mall_banner','Banner to hang up',D,T+'banner hanging sale flag',banner,variants=('Saturday','Sale','Spring','Lost')+ADVERTS,texture=BAN.code(True),climb='easy');extra('mall_banner',D,overhead=True)
    asset('mall_clock','Clock to meet under','equipment/mall','indoor outdoor mall clock post meeting square',clock,texture=CLOCK.code(True),climb='rough',walk_boxes=[[0,0,1.6,1.6,2.]])
    asset('planting_trough','Trough of plants','decor/plants',T+'plant divider planter food court',trough)
