"""Original modular treatment furniture for Wayward and forks. All dimensions in metres."""
import math
from kit_recipe import asset,part,parts,stem

IVORY='eee5d5'
WHITE='e5eeea'
SEA='77b7af'
JADE='21625f'
METAL='a3aba8'
DARK='293039'
GOLD='cba667'
WOOD='985e3e'
SIDES=(-1,1)
SPA='indoor spa health beauty salon '
CLINIC=SPA+'medical treatment hospital hygienic clinic '
KIT='equipment/spa'


def pad(x,y,z,w,h,d,c):
    part(x,y,z,w,h,d,c,'padded')


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')


def wheels(w,d):
    for a in SIDES:
        for b in SIDES:
            x,z=a*w,b*d
            stem((x-.022,.045,z),(x+.022,.045,z),.045,DARK)
            stem((x-.024,.045,z),(x+.024,.045,z),.019,METAL)
            disc(x,.064,z,.033,.068,METAL)


def foot_bath(c):
    """An open tub with room for both feet on its floor, and the technician's stool."""
    part(0,.17,.738,.50,.06,.36,DARK)
    pad(0,.215,.738,.53,.05,.395,WHITE)
    for a in SIDES:pad(a*.25,.225,.738,.036,.185,.40,WHITE)
    pad(0,.225,.556,.50,.165,.03,WHITE)
    pad(0,.225,.925,.50,.185,.03,WHITE)
    part(0,.325,.7405,.468,.004,.341,'9fd0d2')
    parts[-1].append(.08)
    for a in SIDES:
        for z in (.63,.72,.81):disc(a*.2305,.29,z,.013,.013,METAL)
        stem((a*.268,.24,.60),(a*.197,.21,.48),.016,METAL)
    # Tap and hand shower on the technician's left corner.
    disc(-.205,.41,.925,.036,.085,METAL)
    stem((-.205,.488,.925),(-.205,.488,.845),.011,METAL)
    disc(-.205,.468,.845,.02,.022,METAL)
    disc(.205,.41,.925,.03,.05,METAL)
    part(.205,.452,.925,.03,.03,.03,METAL,'ball')
    # A small padded rest for the foot being worked on.
    stem((0,.40,.925),(0,.44,.885),.014,METAL)
    pad(0,.436,.868,.13,.036,.095,c)
    stool(0,1.44,c)


def stool(x,z,c,seat=.40):
    for i in range(5):
        a=i*math.tau/5+.3
        dx,dz=.19*math.sin(a),.19*math.cos(a)
        stem((x,.085,z),(x+dx,.066,z+dz),.014,METAL)
        part(x+dx,0,z+dz,.052,.052,.052,DARK,'ball')
    disc(x,.07,z,.06,seat-.15,METAL)
    disc(x,seat-.09,z,.12,.025,DARK)
    disc(x,seat-.066,z,.33,.02,METAL)
    part(x,seat-.05,z,.35,.055,.35,c,'round')
    part(x,seat-.02,z,.345,.05,.345,c,'ball')


def chair(v,s):
    pedi=v=='Pedicure'
    c='774438' if pedi else '2d2d39'
    disc(0,0,0,.61,.035,DARK)
    disc(0,.035,0,.587,.033,METAL)
    disc(0,.068,0,.192,.239,DARK)
    disc(0,.307,0,.129,.134,METAL)
    pad(0,.435,0,.617,.062,.57,METAL)
    pad(0,.497,0,.613,.132,.57,c)
    pad(0,.534,-.295,.637,.576,.154,c)
    parts[-1].extend([.64,0,-9])
    for x in (-.17,0,.17):
        for y in (.741,.912):
            stem((x,y,-.25),(x,y,-.215-(y-.817)*.158),.011,GOLD)
    pad(0,1.074,-.337,.393,.161,.172,c)
    for a in SIDES:
        # Shorter arms leave room to turn in over the foot bath.
        for z in ((-.18,.07) if pedi else (-.162,.168)):disc(a*.315,.482,z,.033,.228,METAL)
        pad(a*.315,.701,-.066 if pedi else 0,.102,.093,.381 if pedi else .513,c)
        stem((a*.197,.449,.204),(a*.197,.211,.511),.018,METAL)
    if not pedi:pad(0,.179,.534,.54,.052,.175,DARK)
    if pedi:
        pad(0,.302,.381,.501,.133,.312,c)
        foot_bath(c)
    else:
        for i in range(7):part((i-3)*.065,.231,.534,.013,.004,.126,METAL)


def dryer(v,s):
    """A tall variant stands over its own chair, with the bell at brow height."""
    first=len(parts)
    for i in range(5):
        a=i*math.tau/5
        x,z=.299*math.cos(a),.299*math.sin(a)
        stem((0,.11,0),(x,.087,z),.028,METAL)
        part(x,0,z,.096,.096,.096,DARK,'ball')
    disc(0,.07,0,.108,.731,IVORY)
    disc(0,.801,0,.073,.061,DARK)
    disc(0,.862,0,.042,.637,METAL)
    for a in SIDES:
        stem((0,1.43,0),(a*.275,1.511,.081),.021,METAL)
        stem((a*.275,1.511,.081),(a*.275,1.511,.334),.021,METAL)
        stem((a*.226,1.511,.334),(a*.29,1.511,.334),.059,DARK)
    part(0,1.443,.334,.528,.392,.529,IVORY,'ball')
    disc(0,1.452,.334,.524,.179,IVORY)
    disc(0,1.426,.334,.532,.029,'b58165')
    # Open bell with a rolled rim, leaving room for a seated head.
    for i in range(32):
        a=i*math.tau/32
        x,z=math.sin(a),math.cos(a)
        part(.248*x,1.261,.334+.248*z,.05,.166,.015,'9cbfc1','box',math.degrees(a))
        part(.248*x,1.246,.334+.248*z,.052,.019,.024,DARK,'box',math.degrees(a))
        part(.26*x,1.548,.334+.26*z,.018,.058,.008,DARK,'box',math.degrees(a))
    pad(0,1.366,.041,.239,.171,.134,IVORY)
    for x in (-.053,.053):stem((x,1.446,-.017),(x,1.446,-.049),.036,DARK)
    if v!='With chair':return
    # Raise everything above the lower tube and slide the pole up to meet it.
    for row in parts[first:]:
        if row[3]>.79:row[3]=round(row[3]+.05,5)
    disc(0,.79,0,.060,.07,DARK)
    c='2d2d39'
    for a in SIDES:
        for z in (.17,.60):
            stem((a*.27,.0,z),(a*.27,.62 if z<.5 else .58,z),.014,METAL)
        stem((a*.27,.02,.17),(a*.27,.02,.60),.014,METAL)
        pad(a*.27,.585,.385,.070,.050,.44,c)
    pad(0,.32,.385,.50,.05,.46,DARK)
    pad(0,.35,.385,.52,.12,.48,c)
    pad(0,.48,.125,.50,.40,.085,c);parts[-1].extend([.64,0,-7])
    for x in (-.15,0,.15):stem((x,.68,.176),(x,.68,.166),.011,GOLD)


def massage(v,s):
    for x in (-.69,.69):
        for a in SIDES:
            part(x,0,a*.269,.074,.683,.067,WOOD)
        part(x,.156,0,.074,.059,.572,WOOD)
    for i in range(5):part(0,.215,(i-2)*.12,1.44,.034,.107,'c48655')
    for i in range(3):stem((-.32,.322,i*.144-.144),(.12,.322,i*.144-.144),.071,IVORY)
    pad(0,.658,0,1.87,.061,.722,WOOD)
    pad(0,.719,0,1.91,.119,.748,IVORY)
    pad(.536,.838,0,.423,.016,.751,SEA)
    for a in SIDES:
        part(.536,.712,.377*a,.423,.14,.009,SEA)
        stem((-.86,.69,a*.112),(-1.109,.69,a*.112),.019,METAL)
        pad(-1.069,.719,.133*a,.261,.115,.107,IVORY)
    pad(-1.204,.719,0,.087,.115,.305,IVORY)


def exam(v,s):
    wheels(.676,.269)
    pad(0,.122,0,1.55,.097,.63,WHITE)
    for a in SIDES:
        part(a*.49,.219,0,.16,.401,.386,METAL)
        part(a*.49,.219,0,.18,.224,.404,WHITE)
        part(0,.573,.322*a,1.87,.092,.044,WHITE)
        stem((-.37,.686,a*.36),(.45,.686,a*.36),.019,METAL)
    part(0,.591,0,1.87,.071,.674,WHITE)
    pad(.324,.662,0,1.224,.12,.677,SEA)
    angle=24 if s=='Raised' else 0
    a=math.radians(angle)
    for dist,w,h,d,c,lift in [(.325,.64,.117,.677,SEA,0),(.511,.193,.081,.499,WHITE,.096)]:
        x=-.3-dist*math.cos(a)+lift*math.sin(a)
        y=.722+dist*math.sin(a)+lift*math.cos(a)
        pad(x,y-h/2,0,w,h,d,c)
        parts[-1].extend([.73,-angle])
    stem((.803,.807,-.34),(.803,.807,.34),.068,WHITE)
    part(.374,.782,0,.834,.004,.499,WHITE)


def curtain(v,s):
    blue=v=='Blue medical plastic'
    c1,c2=('6baee0','4686bb') if blue else ('f0e3ca','d6c6ac')
    wheels(.821,.187)
    for a in SIDES:
        part(a*.821,.118,0,.053,.047,.434,METAL)
        disc(a*.821,.142,0,.036,1.804,METAL)
    stem((-.843,1.932,0),(.843,1.932,0),.019,METAL)
    spacing=.025 if s=='Drawn back' else .097
    for i in range(16):
        x=-.782+(i+.5)*spacing
        disc(x,1.848,0,.013,.091,WHITE)
        for a in SIDES:
            w=math.hypot(spacing*.5,.058)
            yaw=math.degrees(math.atan2(.058,spacing*.5))*a
            for y,h,c in [(.215,1.652,c1 if a>0 else c2),(.214,.037,JADE if blue else WOOD),(1.806,.06,WHITE)]:
                part(x+a*spacing*.25,y,0,w,h,.009 if h>1 else .012,c,'box',yaw)


def bottle(x,y,z,c):
    disc(x,y,z,.069,.143,c)
    disc(x,y+.043,z,.071,.057,WHITE)
    disc(x,y+.143,z,.037,.035,JADE)
    part(x+.013,y+.178,z,.055,.011,.014,JADE)


def trolley(v,s):
    wheels(.314,.203)
    for a in SIDES:
        for b in SIDES:disc(.314*a,.107,.203*b,.027,.854,METAL)
        stem((a*.314,.958,-.212),(a*.314,.958,.212),.016,METAL)
    for y in (.149,.487,.843):
        pad(0,y,0,.662,.04,.433,METAL)
        part(0,y+.04,-.208,.64,.039,.013,WHITE)
    for j in range(3):
        pad(.127,.189+.063*j,0,.291,.063,.26,WHITE)
        bottle(-.201,.883,(j-1)*.118,[SEA,WHITE,'af6b39'][j])
    for i in range(4):
        part((i-1.5)*.144,.527,0,.126,.094,.199,WHITE)
        part((i-1.5)*.144,.558,.102,.126,.032,.009,SEA)
    pad(.11,.883,0,.281,.029,.312,WHITE)
    for i in range(3):stem((.041+i*.066,.919,-.098),(.041+i*.066,.919,.098),.007,METAL)


def wash(v,s):
    part(0,0,0,1.14,.11,.504,DARK)
    part(0,.11,0,1.203,.728,.55,SEA)
    for a in SIDES:
        pad(a*.295,.128,.282,.573,.687,.033,WHITE)
        part(a*.056,.664,.31,.016,.126,.033,METAL)
    pad(0,.838,0,1.249,.075,.639,METAL)
    part(0,.913,-.297,1.216,.466,.036,WHITE)
    pad(0,.913,.023,.62,.033,.381,WHITE)
    pad(0,.946,.023,.54,.006,.299,'809da4')
    disc(0,.952,.022,.061,.005,METAL)
    disc(0,.913,-.214,.037,.257,METAL)
    stem((0,1.154,-.214),(0,1.154,-.017),.016,METAL)
    disc(0,1.108,-.017,.032,.055,METAL)
    for a in SIDES:
        bottle(.434*a,.913,-.104,JADE)
        disc(.097*a,.913,-.215,.051,.066,METAL)
    pad(.447,1.136,-.213,.244,.202,.119,SEA)
    part(.447,1.069,-.174,.152,.083,.007,WHITE)


def cabinet(v,s):
    part(0,0,0,.861,.101,.411,DARK)
    part(0,.101,-.196,.932,1.753,.037,WHITE)
    for a in SIDES:part(.452*a,.101,0,.031,1.75,.435,WHITE)
    for y in (.101,.699,.975,1.252,1.53,1.827):part(0,y,0,.906,.028,.432,WHITE)
    for j in range(4):
        for i in range(7):
            x=(i-3)*.115
            y=.727+j*.277
            c=[SEA,'ae6737',WHITE,'526d90'][int((i+j)%4)]
            if (j+i)%3:bottle(x,y,.048,c)
            else:
                part(x,y,.042,.098,.174,.151,WHITE)
                part(x,y+.043,.119,.098,.048,.006,c)
    for a in SIDES:
        x=a*.218
        pad(x,.115,.222,.432,.578,.043,SEA)
        part(x,.721,.218,.411,1.092,.009,'9cbfc1')
        for b in SIDES:part(x+b*.199,.721,.221,.025,1.1,.027,WHITE)
        for y in (.57,1.136):part(a*.052,y,.253,.016,.119,.035,METAL)


asset('salon_chair','Leather salon chair','furniture/seating',SPA+'hairdresser hair stylist pedicure',chair,variants=('Hairdresser','Pedicure'))
asset('hood_dryer','Hood hair dryer',KIT,SPA+'overhead drier hairdresser 1990s chair',dryer,variants=('Default','With chair'))
asset('massage_couch','Massage table','furniture/tables',SPA+'massage therapy couch',massage)
asset('exam_bed','Examination bed','furniture/beds',CLINIC+'exam table bed',exam,states=('Flat','Raised'))
asset('privacy_screen','Divider curtain',KIT,CLINIC+'privacy screen cotton blue plastic',curtain,variants=('Cotton','Blue medical plastic'),states=('Closed','Drawn back'))
asset('instrument_cart','Instrument trolley',KIT,CLINIC+'sterile supplies towels tray tools',trolley)
asset('hygiene_station','Handwashing station','architecture/plumbing',CLINIC+'sink hygiene soap towels wash',wash)
asset('medicine_cabinet','Medicine cabinet','furniture/storage',CLINIC+'glass pharmacy storage',cabinet)


def stone(x,y,z,w,h,d,shape='padded'):
    part(x,y,z,w,h,d,'e5ded2',shape)
    parts[-1].extend([.26,0,0,'marble'])


def pillar(v,s):
    stone(0,0,0,.586,.117,.586)
    stone(0,2.533,0,.586,.117,.586)
    for y,d,h in [(.117,.529,.061),(.178,.471,.041),(2.431,.471,.041),(2.472,.529,.061)]:
        stone(0,y,0,d,h,d,'round')
    stone(0,.219,0,.389,2.212,.389,'round')
    for y in (.222,.286,2.35,2.415):disc(0,y,0,.404,.015,GOLD)


def reception(v,s):
    part(0,0,0,2,.112,.65,JADE)
    stone(0,.112,.246,2.058,.949,.158)
    for a in SIDES:
        stone(.947*a,.112,-.084,.164,.949,.531)
        part(.899*a,.12,.332,.021,.91,.014,GOLD)
    for y in (.144,.994):part(0,y,.332,1.813,.016,.014,GOLD)
    part(0,.732,-.126,1.77,.053,.61,WOOD)
    stone(0,1.061,.152,2.137,.069,.444)
    part(0,1.045,.158,2.099,.016,.42,GOLD)
    for j in range(3):
        for a in SIDES:
            part(.041*a,.425+j*.068,.346,.215,.068,.026,JADE,'padded',a*34)
    disc(.636,1.13,.16,.15,.028,DARK)
    part(.636,1.144,.16,.118,.095,.118,GOLD,'ball')
    disc(.636,1.236,.16,.03,.016,METAL)


asset('marble_pillar','Marble pillar','architecture/columns',SPA+'marble column lobby roman',pillar)
asset('spa_desk','Marble reception desk','furniture/desks',SPA+'marble reception lobby bell',reception)


def vinyl():
    """Fine fleck flooring with no perimeter bevel for continuous treatment rooms."""
    import base64
    import io
    import random
    from PIL import Image, ImageDraw
    rng=random.Random(3081)
    image=Image.new('RGB',(256,256),'#a9bfbd')
    pen=ImageDraw.Draw(image)
    for i in range(3400):
        x,z=rng.randrange(256),rng.randrange(256)
        colour=rng.choice(['#92acab','#d4dcce','#87a5a7','#c0cfce','#afc9bf'])
        pen.line((x,z,x+rng.choice([-1,0,1]),z+rng.randrange(3)),colour,1+i%2)
    buf=io.BytesIO()
    image.save(buf,format='JPEG',quality=88)
    def floor(v,s):
        part(0,-.1,0,1,.099,1,'a9bfbd')
        part(0,-.001,0,1,.001,1,'ffffff','floor_print')
        parts[-1].append(.52)
    asset('spa_vinyl','Spa · Speckled clinical vinyl','terrain/tiles',CLINIC+'floor vinyl',
          floor,placement='surface',texture=base64.b64encode(buf.getvalue()).decode())


vinyl()
