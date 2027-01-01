"""What people have in their hands at a shopping centre: popcorn, a ticket, a telephone, scent, bubblegum,
a strip of four photographs, and what security, the usherette and the chicken carry about with them."""
import json
import math
import random
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,place,root,stem,thumbnail,turned
from mall import Sheet,box,drum,ball,tilted,ring,picture,fitted,centred,titan
from harbour_houses import shade
from signs import plain,script

ART=Sheet(512,512,(255,255,255,255));STEEL,DARK,BRASS,WHITE,RED='a3aba8','26272c','cba667','f6f2e8','c5303a'
def art():
    im=Image.new('RGB',(256,104),'#f2c94c');d=ImageDraw.Draw(im);d.rectangle((6,6,249,97),outline='#7a2436',width=3);centred(d,128,34,'ADMIT ONE',titan(34),'#7a2436');centred(d,128,72,'and no more than one',plain(18),'#7a2436');ART.add('ticket',im)
    im=Image.new('RGB',(64,232),'#f4efe4');d=ImageDraw.Draw(im)
    for i,c in enumerate(('#8fb0c9','#c9a98f','#9fb98f','#b99fc0')):
        y=6+i*56;d.rectangle((6,y,57,y+50),fill=c);d.ellipse((20,y+10,44,y+38),fill='#e0b08c');d.pieslice((18,y+6,46,y+34),180,360,fill='#5a3a28');d.ellipse((26,y+22,29,y+25),fill='#222');d.ellipse((35,y+22,38,y+25),fill='#222')
        if i==1:d.ellipse((29,y+28,36,y+36),fill='#7a2a2a')
        elif i==2:d.line((27,y+33,37,y+29),fill='#7a2a2a',width=2);d.line((6,y,57,y+50),fill='#ffffff')
        else:d.arc((26,y+24,38,y+35),20,160,fill='#7a2a2a',width=2)
    ART.add('strip',im)
    im=Image.new('RGB',(180,232),'#f7cf3a');d=ImageDraw.Draw(im);centred(d,90,44,'CLUCKLES',fitted(d,'CLUCKLES',titan,164,40),'#c5303a');d.ellipse((48,72,132,156),fill='#fff6d8');d.ellipse((72,100,84,116),fill='#222');d.ellipse((98,100,110,116),fill='#222');d.polygon([(80,122),(102,122),(91,138)],fill='#f08a2a');centred(d,90,182,'2 for 1 on',plain(24),'#3d2b22');centred(d,90,210,'everything but eggs',plain(16),'#3d2b22');ART.add('leaflet',im)
def popcorn(v,s):
    r={'Small':.046,'Bucket':.072}[v];h=r*2.3;n=14
    parts.append(['loft',WHITE,0,0,0,1,1,1,0,.9,0,0,dict(rows=[[0,0,0,r*.72,r*.72,WHITE],[h,0,0,r,r,WHITE],[h+.003,0,0,r*.97,r*.97,WHITE],[h*.8,0,0,r*.9,r*.9,'f3e3a8']],n=n*2,exact=True)])
    for i in range(n):a=math.tau*i/n;stem((r*.68*math.cos(a),.002,r*.68*math.sin(a)),(r*.955*math.cos(a),h-.002,r*.955*math.sin(a)),r*.085,RED)
    if s=='Empty':return
    g=random.Random(3)
    for i in range(46):a=i*2.4;q=r*.92*math.sqrt((i+.5)/46);ball(q*math.cos(a),h+.008+.020*(1-(q/r)**2)+g.uniform(0,.006),q*math.sin(a),.019,.017,.018,g.choice(('fff3cf','f6e3a6','fffaf0')))
def flat(w,h,name):
    def make(v,s):box(0,-.001,0,w,.0016,h,WHITE);parts.append(['print','ffffff',0,.0012,0,w,h,.001,0,.7,0,-90,'atlas',ART.at[name]])
    return make
def phone(v,s):
    k=len(parts);part(0,0,0,.038,.215,.030,DARK,'padded');ball(0,.018,.016,.050,.056,.046,DARK);ball(0,.198,.016,.050,.056,.046,DARK)
def scent(v,s):
    c={'Regret':'c9a0d8','Ambition':'f2c27a','No, You':'9fd0c4'}[v];part(0,0,0,.060,.075,.028,c,'padded');parts[-1].append(.15);box(0,.075,0,.022,.012,.016,BRASS);drum(0,.087,0,.020,.020,BRASS);ball(0,.097,.013,.006,.006,.006,DARK)
def gum(v,s):ball(0,0,0,.062,.060,.062,'f28fb0');parts[-1].append(.2);ball(-.012,.014,.020,.014,.012,.008,'fde3ec')
def torch(v,s):
    k=len(parts);drum(0,0,0,.036,.170,DARK);drum(0,.170,0,.050,.050,DARK);drum(0,.220,0,.054,.008,STEEL);drum(0,.2285,0,.046,.002,'fff6cf' if s=='On' else 'd5e6e4');tilted(k,(0,0,-.09),90);box(0,.018,-.01,.014,.006,.030,RED)
    if s=='On':
        for i in range(4):part(0,0,0,.001,.001,.001,'fff6cf')
def radio(v,s):part(0,0,0,.060,.150,.032,DARK,'padded');stem((.018,.145,0),(.020,.285,0),.005,DARK);box(0,.085,.017,.042,.045,.002,'4a4d55');box(0,.040,.017,.030,.012,.003,RED);drum(-.016,.150,0,.014,.012,STEEL)
def tray(v,s):
    """Round the neck on a strap, with a light on it, so that you know what you are getting."""
    box(0,0,0,.46,.012,.30,'7a2436')
    for x in (-1,1):box(x*.226,.012,0,.010,.055,.30,'7a2436');box(x*.226,.067,0,.014,.006,.30,BRASS)
    for z in (-1,1):box(0,.012,z*.146,.46,.055,.010,'7a2436');box(0,.067,z*.146,.46,.006,.014,BRASS)
    g=random.Random(1)
    for i in range(12 if s=='Full' else 4):x,z=-.17+.068*(i%6),-.06+.11*(i//6);drum(x,.013,z,.050,.046,WHITE);drum(x,.022,z,.0515,.020,('e2725f','7fae5f','c9a14a')[i%3]);drum(x,.059,z,.052,.004,STEEL)
    for i in range(5):k=len(parts);part(0,0,0,.030,.11,.030,'d9a864','cone');tilted(k,(.19,.02+.02*i,-.05+.02*i),180)
    drum(-.19,.073,.12,.030,.014,DARK);drum(-.19,.087,.12,.024,.006,'fff6cf')
    for x in (-1,1):stem((x*.20,.070,-.13),(x*.105,.44,-.26),.008,BRASS)

# --- From the food court. In a box, with a stick in it, or in a glass taller than the person eating it.
PLATES=('Noodles in a box','Knickerbocker glory','Burger in a box')
def plate_of(v):
    y=.022
    if v=='Knickerbocker glory':
        for i,(c,w) in enumerate((('e04a5a',.050),('fff3dc',.056),('f2c94c',.062),('f6c6d2',.068),('fff3dc',.074))):drum(0,y+.008+.030*i,0,w,.030,c)
        for i in range(3):a=i*2.1;ball(.018*math.cos(a),y+.172,.018*math.sin(a),.052,.048,.052,('fbe9c8','f6b9c8','8a5a3c')[i])
        ball(0,y+.204,0,.040,.034,.040,'fffdf6');ball(0,y+.226,0,.018,.018,.018,RED);k=len(parts);box(0,0,0,.030,.070,.005,'d9a864');tilted(k,(.022,y+.190,0),0);stem((-.014,y+.16,.01),(-.045,y+.27,.03),.0035,STEEL)
    elif v=='Noodles in a box':
        k=len(parts);box(0,0,0,.100,.085,.100,WHITE);parts[-1][1]='f6f2e8';box(0,.020,.0505,.055,.040,.002,RED);place(k,(0,y,0),turned(18))
        for i in range(14):a=i*2.4;r=.036*math.sqrt(i/14);ball(r*math.cos(a),y+.088+.006*(i%3),r*math.sin(a),.040,.016,.020,('f2dc9a','e8c877')[i%2])
        for i in range(5):ball(.03*math.cos(i*1.9),y+.100,.03*math.sin(i*1.9),.016,.010,.016,('7fae5f','e2725f','f08a2a')[i%3])
        for q in (0,1):stem((.006+.012*q,y+.07,0),(-.060+.018*q,y+.215,.045),.0032,'8a5a3c')
    else:
        k=len(parts);box(0,0,0,.125,.030,.125,'e2725f');box(0,.030,-.066,.125,.110,.006,'e2725f');place(k,(-.022,y,0),turned(0))
        x=-.022;drum(x,y+.018,0,.096,.024,'c98a4a');drum(x,y+.040,0,.108,.007,'7fae5f');drum(x,y+.046,0,.100,.018,'5a3422');box(x,y+.063,0,.098,.005,.098,'f5b92a',45);ball(x,y+.082,0,.104,.052,.104,'c98a4a')
        for i in range(7):ball(x+.032*math.cos(i*.9),y+.104,.032*math.sin(i*.9),.007,.004,.007,'fff3dc')
        for i in range(8):k=len(parts);box(0,0,0,.011,.060,.011,'f0c65a');tilted(k,(.072+.012*(i%3),y+.002,-.030+.018*(i//3)),8*(-1)**i)

if __name__=='__main__':
    art();T='indoor mall cinema shop ';P='props/personal';tex=ART.code(True)
    asset('popcorn_tub','Popcorn','props/food',T+'popcorn food snack film',popcorn,variants=('Small','Bucket'),states=('Full','Empty'),grip=[0,.06,0,0,0,0])
    asset('film_ticket','Ticket for the pictures',P,T+'ticket film',flat(.090,.0365,'ticket'),texture=tex)
    asset('photo_strip','Strip of four photographs',P,T+'photo picture booth souvenir',flat(.034,.123,'strip'),texture=tex)
    asset('chicken_leaflet','Leaflet about a chicken',P,T+'leaflet paper advert',flat(.105,.135,'leaflet'),texture=tex)
    asset('phone_handset','Telephone receiver',P,T+'phone telephone handset',phone)
    asset('scent_bottle','Bottle of scent',P,T+'perfume scent beauty bottle gift',scent,variants=('Regret','Ambition','No, You'))
    asset('bubblegum','Bubble',P,T+'gum sweet bubble',gum)
    asset('big_torch','Torch','props/tools',T+'torch light security',torch,states=('Off','On'))
    asset('walkie_talkie','Walkie-talkie','props/tools',T+'radio security',radio)
    asset('usher_tray','Tray of ices','props/food',T+'tray ice cream usherette',tray,states=('Full','Nearly gone'))
    path=root/'props/food/plated_meal.kit';kit=json.loads(path.read_text())
    for v in PLATES:
        parts.clear();plate_of(v);kit['variants'][v]={'Default':json.loads(json.dumps(parts))};kit['icons'][v]=thumbnail(parts)
    path.write_text(json.dumps(kit,separators=(',',':'))+'\n')
