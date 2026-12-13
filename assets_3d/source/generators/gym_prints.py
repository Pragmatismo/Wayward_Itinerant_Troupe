"""Original retro sports prints for wall mounting. No external photographs."""
import base64
from io import BytesIO
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import part, asset

ink='#172746'
ivory='#fff3d3'
sun='#ffbe47'
red='#eb4c39'
sea='#128d92'
lime='#cdf170'


def encode(im):
    buf=BytesIO()
    im.save(buf,format='PNG',optimize=True)
    return base64.b64encode(buf.getvalue()).decode()


def text(d,y,label,size,colour,x=320):
    font=ImageFont.truetype('DejaVuSansCondensed-BoldOblique.ttf',size)
    d.text((x,y),label,fill=colour,font=font,anchor='mm')


def bar(d,x,y,w,c):
    d.rectangle((x-w,y-6,x+w,y+6),fill=c)
    for sign in (-1,1):
        for dx,h in ((0,57),(29,39)):
            p=x+(w-61+dx)*sign
            d.rounded_rectangle((p-12,y-h,p+12,y+h),5,c)


def sign(kind):
    im=Image.new('RGB',(840,300),ink)
    d=ImageDraw.Draw(im)
    d.polygon([(0,0),(339,0),(212,300),(0,300)],sea)
    d.ellipse((32,31,270,269),sun)
    bar(d,151,150,116,ink)
    if kind=='Entrance':
        text(d,127,'GYM',150,ivory,555)
        text(d,235,'FITNESS  CLUB',35,sun,556)
    else:
        text(d,98,'TRY THE GYM',64,ivory,553)
        text(d,170,'CARDIO + WEIGHTS',38,sun,552)
        text(d,230,'YOGA   •   STRETCH',29,ivory,552)
    return im


def poster(run):
    im=Image.new('RGB',(640,960),ivory)
    d=ImageDraw.Draw(im)
    def poly(c,*pts):d.polygon(pts,fill=c)
    def oval(c,x,y,r,h):d.ellipse((x-r,y-h,x+r,y+h),fill=c)
    sky,glow,accent=(red,sun,sea) if run else (ink,lime,red)
    d.rectangle((12,12,628,948),sky)
    oval(glow,320,422,271,271)
    for i in range(9):
        y=430+i*30
        d.rectangle((13,y,627,y+4+i*2),sky)
    poly(sea,(13,687),(627,516),(627,946),(13,946))
    poly(ink,(13,750),(627,648),(627,948),(13,948))
    text(d,74,'KEEP MOVING' if run else 'RISE STRONG',76,ivory)
    skin='#a04b39' if run else '#cb6747'
    light='#fa9757'
    if run:
        # Track athlete, bent elbows and a long airborne stride.
        poly(ink,(402,235),(330,204),(295,218),(209,202),(286,242),(327,244),(371,232))
        poly(skin,(357,331),(400,363),(475,386),(530,312),(521,296),(499,316),(464,347),(395,290))
        poly(skin,(250,456),(200,539),(78,504),(69,530),(210,594),(302,499))
        poly(ink,(87,500),(66,551),(42,580),(29,578),(44,511),(60,490))
        poly(ivory,(28,578),(51,493),(61,490),(39,578))
        poly(light,(291,482),(448,418),(485,432),(550,609),(517,622),(436,478),(359,534))
        poly(ink,(508,599),(546,593),(572,625),(609,636),(613,653),(529,650))
        poly(ivory,(528,645),(613,647),(615,656),(531,654))
        poly(skin,(352,302),(388,255),(417,278),(381,334))
        poly(light,(385,216),(439,217),(449,252),(460,267),(449,270),(436,299),(405,290),(382,257))
        poly(ink,(371,255),(363,222),(384,195),(426,190),(451,209),(449,225),(411,232),(395,265))
        poly(ink,(422,239),(455,236),(445,253),(425,254))
        poly(sea,(252,419),(320,311),(371,286),(408,331),(381,370),(330,440))
        poly(ivory,(260,409),(350,356),(338,374),(255,423))
        poly(ink,(254,395),(330,423),(365,428),(399,511),(348,546),(301,506),(254,552),(209,505))
        poly(ivory,(247,411),(326,438),(315,447),(240,421))
        poly(light,(345,302),(318,301),(210,315),(155,400),(166,427),(187,417),(191,395),(231,351),(325,352),(354,331))
        poly(skin,(221,340),(334,328),(353,317),(342,345),(231,352),(181,404))
    else:
        # Overhead press, wrists aligned with the grip.
        bar(d,320,221,292,ink)
        for signum in (-1,1):
            def mirrored(c,*pts):poly(c,*[(320+signum*x,y) for x,y in pts])
            mirrored(skin,(50,396),(115,337),(142,213),(175,213),(163,365),(107,453),(60,465))
            mirrored(light,(112,351),(142,242),(152,242),(140,362),(97,405))
            oval(skin,320+156*signum,217,20,21)
            mirrored(ink,(137,251),(171,253),(170,278),(131,274))
            mirrored(skin,(12,564),(102,556),(156,726),(83,727))
            mirrored(ink,(0,512),(95,520),(132,644),(40,664),(0,599))
        d.rectangle((288,343,352,406),skin)
        poly(light,(271,297),(366,297),(358,359),(337,383),(306,383),(277,355))
        poly(ink,(270,333),(262,288),(281,266),(349,266),(375,282),(366,335),(351,300),(289,299))
        poly(ink,(282,342),(314,357),(352,348),(339,386),(303,386))
        poly(accent,(237,383),(284,369),(320,408),(357,369),(403,383),(423,444),(394,538),(244,538),(217,444))
        poly(ink,(232,486),(406,433),(401,467),(238,517))
        poly(ivory,(236,512),(401,464),(399,475),(238,525))
    text(d,801,'ONE MORE STEP' if run else 'ONE MORE REP',65,ivory)
    text(d,891,'S U N W A R D    /    F I T N E S S',26,glow)
    return im


def publish(key,title,art,width,height,tags):
    def build(v,s):
        part(0,0,.009,width,height,.018,'253448')
        part(0,.009,.019,width-.018,height-.018,.001,'ffffff','print')
    icons={}
    for name,image in art.items():
        icon=image.copy()
        icon.thumbnail((40,40),Image.Resampling.LANCZOS)
        icons[name]=encode(icon)
    asset(key,title,'decor/signs','indoor wall hotel gym fitness sports '+tags,build,
          variants=tuple(art),placement='wall',icon=icons,
          texture={v+'|Default':encode(im) for v,im in art.items()})


publish('gym_sign','Gym sign',{k:sign(k) for k in ('Entrance','Advertisement')},
        .84,.30,'sign entrance advertising hours')
prints={'Runner':poster(True),'Lifter':poster(False)}
publish('gym_poster','Gym poster',prints,.48,.72,'motivation motivational athlete poster runner weights')
publish('gym_poster_large','Large gym poster',prints,.96,1.44,'large motivation motivational athlete poster runner weights')
