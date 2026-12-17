"""Original metre-scale public washroom, housekeeping and laundry designs for Wayward."""
import base64
import io
import math
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, parts, stem, root

PORCELAIN='eeeae0'
SHADOW='c8d1c9'
STEEL='a3aba8'
CHROME='ced5d1'
INK='29363d'
GREY='63747b'
TEAL='227674'
PAPER='fff6dc'
YELLOW='ffca16'
WATER='95c7c4'
PLUMBING='architecture/plumbing'
TAGS='indoor hotel washroom restroom bathroom public toilet wc '


def pad(x,y,z,w,h,d,c):
    part(x,y,z,w,h,d,c,'padded')


def disc(x,y,z,w,h,d,c):
    part(x,y,z,w,h,d,c,'round')


def button(x,y,z,r,d,c):
    stem((x,y,z),(x,y,z+d),r,c)


def washer(v,s):
    for x in (-.24,.24):
        for z in (-.221,.221):
            disc(x,0,z,.066,.043,.066,INK)
    pad(0,.039,-.026,.596,.778,.546,PORCELAIN)
    pad(0,.816,-.019,.60,.034,.567,SHADOW)
    part(0,.688,.249,.588,.126,.025,CHROME)
    pad(-.187,.701,.266,.198,.097,.025,PORCELAIN)
    pad(-.187,.747,.28,.152,.025,.004,GREY)
    button(-.017,.753,.263,.045,.018,INK)
    button(-.017,.753,.281,.038,.017,STEEL)
    part(-.017,.766,.299,.005,.02,.002,INK)
    for i in range(11):
        a=(i-5)*.43
        button(-.017+.056*math.sin(a),.753+.056*math.cos(a),.262,.0027,.002,INK)
    pad(.162,.737,.263,.207,.061,.009,INK)
    for i in range(5):
        part(.085+i*.024,.759,.268,.014,.008,.005,'73d6ac')
    for i in range(4):
        pad(.084+i*.05,.704,.267,.03,.018,.014,TEAL if i==3 else GREY)
    for r,z,d,c in [(.243,.246,.021,SHADOW),(.223,.267,.041,STEEL),(.198,.308,.008,INK),
                    (.178,.316,.004,'365466'),(.161,.32,.003,'223945')]:
        button(0,.412,z,r,d,c)
    # Reflections and a recessed handle in the stainless door ring.
    for i in range(7):
        a=.29+i*.13
        b=a+.135
        stem((-.147*math.cos(a),.412+.147*math.sin(a),.324),
             (-.147*math.cos(b),.412+.147*math.sin(b),.324),.006,'6d8f9a')
    pad(.199,.357,.307,.032,.108,.023,GREY)
    for i in range(6):part(-.14,.071+i*.011,.248,.208,.005,.003,GREY)
    button(.202,.11,.248,.051,.004,SHADOW)
    button(.202,.11,.252,.044,.003,PORCELAIN)


def flush_valve(y,z):
    disc(0,y,z,.038,.257,.038,STEEL)
    disc(0,y+.197,z,.078,.091,.078,STEEL)
    disc(0,y+.275,z,.087,.022,.087,CHROME)
    button(0,y+.239,0,.027,z,STEEL)
    button(0,y+.239,0,.048,.012,CHROME)
    stem((.026,y+.246,z),(.129,y+.219,z),.013,STEEL)


def toilet(v,s):
    disc(0,0,-.033,.246,.045,.361,SHADOW)
    pad(0,.036,-.081,.233,.249,.318,PORCELAIN)
    part(0,.112,.067,.362,.285,.462,PORCELAIN,'ball')
    pad(0,.315,-.184,.367,.084,.245,PORCELAIN)
    disc(0,.353,.058,.384,.046,.493,PORCELAIN)
    disc(0,.399,.058,.36,.029,.469,INK)
    disc(0,.428,.062,.269,.002,.369,PORCELAIN)
    disc(0,.43,.062,.234,.001,.316,SHADOW)
    disc(0,.431,.077,.163,.001,.181,WATER)
    for sign in (-1,1):
        pad(.114*sign,.396,-.164,.054,.032,.058,STEEL)
        disc(.105*sign,.045,-.109,.02,.019,.02,STEEL)
    # Flushometer at the rear of a floor-centred object.
    first=len(parts)
    flush_valve(.399,.091)
    for row in parts[first:]:row[4]-=.307


def urinal(v,s):
    metal=v=='Metal'
    body=STEEL if metal else PORCELAIN
    inside=GREY if metal else SHADOW
    width=.408
    pad(0,.069,.043,width,.514,.086,body)
    pad(0,.158,.085,.331,.352,.039,inside)
    for sign in (-1,1):
        pad(sign*.18,.087,.1,.047,.476,.153,body)
    pad(0,.503,.096,width,.078,.18,body)
    part(0,0,.185,width,.147 if metal else .239,.341,body,'round' if metal else 'ball')
    disc(0,.147,.185,width,.036,.348,body)
    disc(0,.183,.185,.342,.002,.29,inside)
    disc(0,.185,.185,.083,.003,.083,STEEL)
    for i in range(5):disc(.012*(i-2),.188,.185,.005,.001,.046,INK)
    button(0,.466,.103,.024,.021,STEEL)
    disc(0,.579,.072,.03,.108,.03,STEEL)
    button(0,.683,0,.036,.101,STEEL)
    button(0,.683,.101,.024,.006,INK)
    button(0,.683,.107,.005,.002,'a6d6a0')


def dryer(v,s):
    pad(0,0,.025,.251,.287,.05,GREY)
    pad(0,.062,.099,.29,.263,.197,PORCELAIN)
    pad(0,.033,.119,.218,.064,.179,STEEL)
    pad(0,.022,.139,.172,.027,.113,INK)
    for i in range(6):part((i-2.5)*.023,.021,.141,.011,.003,.077,GREY)
    pad(0,.135,.198,.112,.028,.005,TEAL)
    for i in (-1,0,1):part(.021*i,.142,.201,.011,.014,.002,CHROME)
    button(0,.088,.208,.01,.004,'82cd86')


def towels(v,s):
    pad(0,.09,.024,.272,.341,.048,INK)
    pad(0,.106,.077,.306,.352,.147,PORCELAIN)
    pad(0,.155,.152,.036,.176,.006,GREY)
    pad(0,.166,.156,.023,.077,.004,'749da7')
    button(0,.389,.15,.009,.004,STEEL)
    part(0,.1,.107,.232,.011,.051,INK)
    part(0,0,.109,.209,.102,.004,PAPER)
    for i in range(5):part(.036*(i-2),.004,.112,.005,.095,.002,'e8dfcc')


def holder(v,s):
    pad(0,.044,.012,.168,.107,.024,STEEL)
    for sign in (-1,1):pad(.076*sign,.081,.056,.012,.029,.109,STEEL)
    stem((-.088,.096,.083),(.088,.096,.083),.014,INK)
    stem((-.062,.096,.083),(.062,.096,.083),.061,PAPER)
    for sign in (-1,1):stem((.062*sign,.096,.083),(.064*sign,.096,.083),.022,'b69165')
    part(0,0,.144,.122,.097,.002,PAPER)
    pad(0,.157,.084,.162,.014,.157,CHROME)


def sign_art():
    im=Image.new('RGB',(320,490),'#'+YELLOW)
    d=ImageDraw.Draw(im)
    d.rounded_rectangle((6,6,313,483),15,outline='#272721',width=6)
    for y,text,size in [(57,'CAUTION',54),(374,'WET',61),(439,'FLOOR',58)]:
        d.text((160,y),text,fill='#272721',font=ImageFont.truetype('DejaVuSans-Bold.ttf',size),anchor='mm')
    d.line([(160,104),(288,320),(32,320),(160,104)],'#272721',10,joint='curve')
    d.ellipse((128,176,158,206),fill='#272721')
    for path in [[(144,214),(173,262),(217,259),(247,292)],[(172,261),(141,285),(97,255)],
                 [(111,240),(153,227),(198,201)]]:
        d.line(path,'#272721',15,joint='curve')
    d.line([(80,301),(248,301)],'#272721',5)
    return im


def encode(im):
    buf=io.BytesIO()
    im.save(buf,format='PNG')
    return base64.b64encode(buf.getvalue()).decode()


def wet_floor(v,s):
    # Two sloping boards with a hand opening above the graphics.
    for side in (-1,1):
        def board(y,w,h,d,c,shape='box',out=0,x=0):
            z=side*(.167-y*math.tan(math.radians(14))+out)
            parts.append([shape,c,x,y,z,w,h,d,0 if side==1 else 180,.72,0,-14])
        board(.299,.302,.461,.021,YELLOW)
        board(.299,.272,.417,.001,'ffffff','print',.012)
        for sign in (-1,1):
            board(.324,.049,.651,.027,YELLOW,x=sign*.139)
            pad(sign*.139,0,side*.164,.055,.024,.044,INK)
        board(.609,.302,.043,.024,YELLOW)
    stem((-.166,.637,0),(.166,.637,0),.018,YELLOW)


asset('washing_machine','Washing machine','electronics/appliances','indoor laundry washer front loading washing machine utility',washer,
      moving_parts={'drawer':{'pivot':[-.187,.75,.26],'indices':[7,8]},
                    'selector':{'pivot':[-.017,.753,.28],'indices':[10,11]},
                    'start_button':{'pivot':[.234,.713,.267],'indices':[32]}})
asset('public_wc','Public toilet',PLUMBING,TAGS+'flush valve pan seat cubicle',toilet)
asset('wall_urinal','Urinal',PLUMBING,TAGS+'wall urinals metal porcelain',urinal,
      variants=('Porcelain','Metal'),placement='wall')
asset('hand_dryer','Hand dryer',PLUMBING,TAGS+'wall hand drier electric',dryer,placement='wall')
asset('towel_dispenser','Paper towel dispenser',PLUMBING,TAGS+'wall paper towels dispenser',towels,placement='wall')
asset('toilet_roll','Toilet paper holder',PLUMBING,TAGS+'wall paper roll holder',holder,placement='wall')
art=sign_art()
asset('wet_floor_board','Wet floor sign · freestanding','decor/signs','indoor hotel washroom wet floor caution sign warning yellow cleaning housekeeping',
      wet_floor,texture=encode(art),icon=encode(art.resize((30,46))))
