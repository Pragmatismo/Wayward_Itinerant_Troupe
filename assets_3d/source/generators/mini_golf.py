"""Original resort mini-golf props and standalone scenic holes. Tee faces +Z."""
import base64
import io
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, stem

TAGS='outdoor mini-golf minigolf golf sports putt '
COURSE='equipment/mini_golf'
WHITE='f8f5e4'
TEAL='176762'
MINT='4fb6a3'
OAK='ad6641'
DARK='453029'
METAL='a3aba8'
RED='d94138'
GOLD='f6b838'
TURF='429451'
SIDES=(-1,1)


def encode(im):
    buf=io.BytesIO()
    im.save(buf,'PNG',optimize=True)
    return base64.b64encode(buf.getvalue()).decode()


def badge():
    im=Image.new('RGB',(720,240),'#154843')
    d=ImageDraw.Draw(im)
    d.rounded_rectangle((5,5,714,234),22,outline='#ffc64a',width=7)
    d.ellipse((28,145,202,207),'#62b65d')
    d.ellipse((76,167,143,183),'#153837')
    d.line((109,175,109,36),'#fff4cd',6)
    d.polygon([(112,35),(198,68),(112,98)],'#fc5543')
    d.ellipse((45,134,83,172),'#fef8dc')
    for y,t,n,c in [(64,'MINI GOLF',78,'#ffce50'),(163,'CLUBS  +  BALLS',47,'#faf0cf')]:
        d.text((452,y),t,font=ImageFont.truetype('DejaVuSans-Bold.ttf',n),anchor='mm',fill=c)
    return im


def putter(x,y,z,grip):
    part(x,y+.019,z,.018,.731,.018,METAL,'round')
    part(x,y+.713,z,.032,.223,.032,grip,'round')
    for a in (.725,.9):part(x,y+a,z,.033,.009,.033,WHITE,'round')
    part(x+.037,y+.019,z,.117,.014,.044,METAL,'padded')
    part(x+.037,y,z,.121,.02,.043,grip,'padded')


def ball(x,y,z,c):
    part(x,y,z,.043,.043,.043,c,'ball')


def sign(v,s):
    for j in SIDES:
        part(j*.466,0,0,.123,.052,.549,DARK,'padded')
        part(j*.466,.052,0,.078,1.353,.078,OAK)
        part(j*.466,1.405,0,.096,.057,.096,GOLD,'padded')
        part(0,.891,j*.064,1.185,.395,.001,WHITE,'print',0 if j>0 else 180)
    part(0,.84,0,1.28,.498,.124,OAK,'padded')
    part(0,.438,0,1.02,.1,.076,OAK)


def booth(v,s):
    part(0,0,0,2.25,.096,1.51,DARK)
    part(0,.096,-.717,2.17,2.23,.061,TEAL)
    for j in SIDES:
        for k in SIDES:
            part(1.066*j,.084,.68*k,.115,2.255,.115,WHITE)
        part(1.066*j,.09,0,.076,.868,1.31,TEAL)
        part(1.066*j,.943,0,.155,.06,1.388,OAK)
    for i in range(17):
        part((i-8)*.122,.096,.635,.12,.872,.082,MINT if i%2 else TEAL)
    part(0,.964,.601,2.31,.076,.42,OAK,'padded')
    for j in SIDES:
        part(0,1.165+j*.226,-.52,1.94,.046,.281,OAK)
    for i in range(11):
        x=(i-5)*.155
        putter(x-.055,.096,-.299,(RED,GOLD,MINT)[i%3])
    for y in (.192,.774):part(0,y,-.235,1.91,.054,.065,WHITE)
    for j in range(4):
        x=(j-1.5)*.394
        for y in (.962,1.414):
            part(x,y,-.488,.356,.084,.18,WHITE,'padded')
            for k in range(7):
                ball(x+(k-3)*.046,y+.084,-.422,(RED,GOLD,WHITE,MINT)[j])
                ball(x+(k-3)*.046,y+.084,-.472,(RED,GOLD,WHITE,MINT)[j])
    part(0,2.3,0,2.52,.133,1.827,TEAL)
    for i in range(15):
        x=(i-7)*.166
        c=WHITE if i%2 else RED
        part(x,2.429,0,.166,.043,1.81,c)
        part(x,2.157,.919,.166,.25,.049,c,'padded')
    part(0,1.918,.862,1.392,.492,.069,OAK)
    part(0,1.946,.899,1.32,.44,.001,WHITE,'print')
    for x in (-.877,-.719,-.561):
        putter(x,0,.78,RED)
    part(-.674,.697,.752,.498,.042,.143,WHITE)


def rail(x,z,w,d):
    part(x,.082,z,w,.107,d,OAK)
    part(x,.189,z,w,.015,d,IVORY)


IVORY='e7cea0'
holes=('01 · Straight','02 · Slalom','03 · Twin tunnels','04 · Dogleg','05 · Island green')


def hole(v,s):
    n=holes.index(v)+1
    # The two fairway halves meet at z=0. Only edge off the exposed shoulders.
    offset=.59 if n==4 else 0
    for j in SIDES:
        x=-offset*j
        part(x,0,j*1.5,1.9,.08,3,DARK)
        part(x,.08,j*1.5,1.9,.023,3,TURF)
        rail(x,j*2.959,1.9,.082)
        for side in SIDES:rail(x+side*.909,j*1.459,.082,2.918)
        if offset:rail(-j*.95,j*.041,2*offset,.082)
    part(-offset,.103,2.32,.57,.008,.37,'276442')
    part(-offset,.111,2.32,.091,.004,.091,WHITE,'round')
    part(offset,.103,-2.3,.159,.006,.159,WHITE,'round')
    part(offset,.109,-2.3,.121,.002,.121,'122e25','round')
    part(offset,.11,-2.3,.022,.883,.022,WHITE,'round')
    part(offset+.156,.778,-2.3,.303,.208,.012,RED)
    for i in range(n):
        part(offset+.156+(i-(n-1)/2)*.046,.845,-2.3,.024,.079,.015,WHITE)
    if n==2:
        for i in range(3):
            rail((1 if i%2 else -1)*.46,1.19-i*1.19,.841,.128)
    elif n==3:
        for x in (-.732,0,.732):
            part(x,.103,0,.2,.361,.651,TEAL)
            part(x,.107,0,.217,.073,.662,IVORY)
        part(0,.464,0,1.69,.077,.702,IVORY)
        for i in range(9):
            part((i-4)*.188,.541,0,.188,.069,.694,RED if i%2 else IVORY)
    elif n==5:
        for j in SIDES:
            part(j*.568,.103,0,.68,.009,1.59,'379eba')
            for k in range(5):
                part(j*(.491+.133*(k%2)),.112,(k-2)*.29,.32,.002,.018,'9bdddc')
            rail(j*.272,0,.077,1.656)
        for i in range(14):part(0,.103,(i-6.5)*.112,.465,.012,.106,'c68c56')


art=badge()
asset('golf_kiosk','Mini-golf hire booth',COURSE,TAGS+'kiosk clubs balls counter rental',booth,texture=encode(art))
asset('golf_sign','Mini-golf sign',COURSE,TAGS+'freestanding sign',sign,texture=encode(art),icon=encode(art.resize((96,32))))
asset('golf_hole','Mini-golf hole',COURSE,TAGS+'course green pitch hole lane',hole,variants=holes)
asset('golf_putter','Golf putter','props/sports',TAGS+'putter club',lambda v,s:putter(-.037,0,0,TEAL))
asset('golf_ball','Golf ball','props/sports',TAGS+'ball',lambda v,s:ball(0,0,0,dict(White=WHITE,Red=RED,Yellow=GOLD)[v]),
      variants=('White','Red','Yellow'))
