"""Original beauty room furniture and tools for Wayward and forks. Metres, +Z faces the room."""
import math
from kit_recipe import asset,part,parts,place,stem,turned

IVORY='eee5d5'
WHITE='f2f3ee'
STEEL='b4bcc0'
CHROME='cfd6d9'
DARK='2b333b'
GOLD='cba667'
OAK='b88a5a'
SAGE='9db59b'
JADE='21625f'
PINK='d88283'
SKIN='e2b08e'
WAX='e2a53a'
KIT='equipment/spa'
TAGS='indoor spa beauty salon treatment '
SIDES=(-1,1)


def pad(x,y,z,w,h,d,c,rough=None,pitch=0):
    part(x,y,z,w,h,d,c,'padded')
    if pitch:parts[-1].extend([rough or .72,0,pitch])
    elif rough is not None:parts[-1].append(rough)


def box(x,y,z,w,h,d,c,rough=None):
    part(x,y,z,w,h,d,c)
    if rough is not None:parts[-1].append(rough)


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')


def ball(x,y,z,d,c):
    part(x,y-d/2,z,d,d,d,c,'ball')


def tube(points,radius,colour):
    for a,b in zip(points,points[1:]):
        stem(a,b,radius,colour)
        ball(*b,radius*2,colour)


def curve(a,b,c,n=8):
    return [tuple((1-t)**2*p+2*t*(1-t)*q+t*t*r for p,q,r in zip(a,b,c)) for t in (i/n for i in range(n+1))]


def loft(rows,x=0,y=0,z=0,rough=.6,pitch=0,yaw=0,**k):
    parts.append(['loft',rows[0][5],x,y,z,1,1,1,yaw,rough,0,pitch,dict(rows=[[*[round(v,4) for v in r[:5]],r[5]] for r in rows],**k)])


def bowl(x,y,z,r,h,c,inside,fill=None,level=.6):
    """A small round dish, optionally holding something."""
    loft([[0,0,0,r*.5,r*.5,c],[h*.35,0,0,r*.82,r*.82,c],[h,0,0,r,r,c],[h,0,0,r*.9,r*.9,inside],[h*.4,0,0,r*.7,r*.7,inside],[h*.2,0,0,.001,.001,inside]],x,y,z,.35,n=20)
    if fill:disc(x,y+h*level-.002,z,r*1.55,.004,fill)


def star(x,z,reach,r=.028,n=5):
    for i in range(n):
        a=i*math.tau/n+.31
        dx,dz=reach*math.sin(a),reach*math.cos(a)
        stem((x,.09,z),(x+dx,r*2+.012,z+dz),.013,STEEL)
        stem((x+dx-.011,r,z+dz),(x+dx+.011,r,z+dz),r,DARK)


def stool(x,z,c,top=.50):
    star(x,z,.20)
    disc(x,.07,z,.05,top-.14,CHROME)
    disc(x,top-.075,z,.31,.02,CHROME)
    part(x,top-.06,z,.34,.055,.34,c,'round')
    part(x,top-.03,z,.335,.05,.335,c,'ball')


def bottle(x,y,z,c,h=.12,r=.026,cap=GOLD):
    disc(x,y,z,r*2,h,c)
    part(x,y+h-.018,z,r*2,.036,r*2,c,'ball')
    disc(x,y+h+.012,z,r*.95,.026,cap)
    disc(x,y+h*.3,z,r*2.04,h*.42,WHITE)


# ---- backwash basin
RIM=.93


def backwash(v,s):
    c,seam={'Black leather':('2d2d39','44444f'),'Rose leather':('b8777a','d09a9a'),'Cream leather':('e3d6bf','c9b894')}[v]
    # Reclining seat on a plinth, back towards the bowl and a pad for the calves.
    pad(0,0,.16,.46,.05,.56,DARK)
    pad(0,.05,.16,.34,.28,.40,STEEL)
    pad(0,.33,.17,.58,.05,.60,DARK)
    pad(0,.36,.19,.60,.115,.58,c)
    box(0,.41,.4815,.56,.006,.002,seam)
    pad(0,.425,-.115,.56,.37,.10,c,.6,-42)
    for x in (-.17,0,.17):
        stem((x,.655,-.093),(x,.650,-.098),.011,seam)
    pad(0,.285,.700,.46,.095,.34,c,.6,33)
    for a in SIDES:
        stem((a*.16,.25,.40),(a*.16,.27,.66),.014,STEEL)
        stem((a*.315,.36,.06),(a*.315,.60,.06),.014,CHROME)
        stem((a*.315,.36,.26),(a*.315,.60,.26),.014,CHROME)
        pad(a*.315,.60,.13,.085,.06,.34,c)
    # Porcelain bowl on its pedestal. The rim runs into a hollow bowl.
    z=-.475
    pad(0,0,z-.02,.36,.06,.34,DARK)
    loft([[.05,0,0,.135,.125,WHITE],[.45,0,0,.105,.100,WHITE],[.66,0,0,.125,.115,WHITE],[.74,0,0,.185,.165,WHITE],[.86,0,0,.243,.222,WHITE],[RIM-.008,0,0,.256,.238,WHITE],[RIM,0,0,.250,.232,WHITE],
        [RIM-.004,0,0,.230,.212,WHITE],[.86,0,0,.212,.194,'e4e9e7'],[.785,0,0,.150,.136,'dbe3e2'],[.768,0,0,.001,.001,'dbe3e2']],0,0,z,.18,n=40)
    disc(0,.769,z,.050,.004,STEEL)
    disc(0,.773,z,.022,.002,DARK)
    # Soft rest where the neck lies on the rim.
    for i in range(5):
        x=(i-2)*.038
        pad(x,RIM-.012-.010*(2-abs(i-2))/2,-.252+.004*(i-2)**2,.046,.026,.060,DARK)
    # Mixer, hose and the hand shower's holder at the back of the bowl.
    pad(0,RIM-.03,-.735,.30,.045,.085,WHITE,.2)
    for a in SIDES:
        disc(a*.085,RIM+.015,-.735,.040,.036,CHROME)
        disc(a*.085,RIM+.051,-.735,.024,.004,'c8473d' if a<0 else '4f80a7')
    disc(.0,RIM+.015,-.740,.034,.030,CHROME)
    tube(curve((.0,RIM+.045,-.740),(.02,RIM+.12,-.80),(.150,RIM+.030,-.785),8),.007,STEEL)
    stem((.150,RIM-.02,-.735),(.150,RIM+.020,-.745),.012,CHROME)
    box(-.24,.70,-.70,.02,.02,.09,STEEL)
    pad(-.300,.690,-.700,.13,.016,.20,WHITE)
    bottle(-.300,.706,-.755,JADE)
    bottle(-.325,.706,-.690,PINK)
    bottle(-.270,.706,-.650,GOLD,.09)
    # The shower lies in its holder until somebody picks it up.
    if s=='Ready':
        first=len(parts);spray_head(False);place(first,SPRAY_AT,SPRAY_TURN)


SPRAY_AT=(.150,RIM+.034,-.690)
SPRAY_TURN=turned(-18,180,0)


def spray_head(on):
    """Hand shower: handle along +Z, face and water towards -Y at the -Z end."""
    stem((0,0,.085),(0,.004,-.030),.0125,WHITE)
    stem((0,0,.105),(0,0,.085),.0095,CHROME)
    first=len(parts)
    disc(0,-.012,0,.060,.024,WHITE);disc(0,-.016,0,.050,.005,'8f999e')
    place(first,(0,0,-.050),turned(-12,0,0))
    if on:
        for i in range(9):
            a=i*math.tau/8
            x,z=(0,0) if i==8 else (.017*math.sin(a),.017*math.cos(a))
            stem((x,-.016,-.050+z),(x*1.7,-.115,-.066+z*1.7),.0016,'bfe6ef')


def foam(v,s):
    """Lather on the crown. The origin is the top of the head."""
    k=.62 if s=='Light' else 1.
    spots=[(0,.0,-.02,.105),(.055,-.022,.012,.082),(-.055,-.020,.008,.086),(.070,-.055,-.045,.078),(-.072,-.052,-.040,.080),(0,-.030,-.088,.094),(.042,-.050,-.095,.070),(-.045,-.055,-.092,.072),(.030,.002,.030,.060),(-.028,.006,.026,.056),(.012,.030,-.045,.050),(-.040,.014,-.050,.052)]
    for i,(x,y,z,d) in enumerate(spots if s!='Light' else spots[:8]):
        part(x,y-d*k/2-.012,z,d*k*1.15,d*k*.9,d*k*1.1,'fbfcfa' if i%3 else 'eef6f7','ball')


def turban(v,s):
    c,e={'White':('f3f1ea','dcd8cc'),'Sage':('c2d3bf','e3ebe0'),'Rose':('eec9c6','f8e6e3')}[v]
    loft([[-.128,0,-.006,.104,.116,e],[-.118,0,-.006,.112,.124,e],[-.112,0,-.006,.114,.126,c],[-.07,0,-.010,.120,.132,c],[-.02,0,-.018,.112,.128,c],[.022,0,-.034,.086,.106,c],[.052,0,-.058,.056,.078,c],[.066,0,-.082,.030,.046,c],[.070,0,-.095,.001,.001,c]],n=36,wave=[.022,7])
    first=len(parts)
    loft([[-.07,0,0,.022,.018,e],[-.02,0,0,.036,.026,c],[.03,0,0,.034,.026,c],[.06,0,0,.018,.014,c],[.066,0,0,.001,.001,c]],n=16,wave=[.06,5])
    place(first,(.018,.034,.066),turned(62,18,24))


# ---- treatment couch
TOP=.66


def trolley(x,z,w,d,top,c):
    for a in SIDES:
        for b in SIDES:
            px,pz=x+a*(w/2-.02),z+b*(d/2-.02)
            stem((px-.010,.026,pz),(px+.010,.026,pz),.026,DARK)
            disc(px,.05,pz,.018,top-.05,CHROME)
    for y in (.20,.46,top-.02):
        pad(x,y,z,w,.020,d,c)
        for b in SIDES:stem((x-w/2+.02,y+.05,z+b*(d/2-.02)),(x+w/2-.02,y+.05,z+b*(d/2-.02)),.0045,CHROME)


COVERS={'Ivory and sage':('e7ddcb','a9bfa7','f1ece0'),'Rose and cream':('d9a7a4','f0e6dc','c98d8b')}


def couch(v,s,facial=True):
    c,cloth,edge=COVERS[v]
    pad(0,0,.05,.52,.08,1.20,OAK)
    pad(0,.08,.05,.42,.38,.92,WHITE)
    for a in SIDES:
        for z in (-.24,.10,.42):
            pad(a*.212,.12,z,.012,.28,.30,IVORY);ball(a*.223,.32,z,.022,GOLD)
    pad(0,.46,.04,.56,.07,1.66,OAK)
    for z0,z1 in ((-.93,-.50),(-.49,.36),(.37,1.00)):
        pad(0,.52,(z0+z1)/2,.56 if z0>-.9 else .46,TOP-.52,z1-z0,c)
    pad(0,TOP,-.715,.34,.040,.23,cloth)
    if facial:
        # Steamer on its stand at the client's right shoulder.
        x,z=-.60,-.90
        star(x,z,.19)
        disc(x,.07,z,.045,.66,CHROME)
        pad(x,.73,z,.17,.19,.15,WHITE)
        disc(x,.92,z,.13,.10,'cfe3e4');disc(x,1.02,z,.09,.02,WHITE)
        part(x-.055,.80,z+.0755,.020,.020,.006,'58ef7c','bulb')
        tube([(x,1.03,z),(x,1.19,z),(x+.16,1.32,z+.03),(x+.38,1.33,z+.075)],.017,WHITE)
        stem((x+.38,1.33,z+.075),(x+.455,1.275,z+.105),.024,WHITE)
        # Tray of bowls, cucumber and rolled towels within the beautician's reach.
        tx,tz=.65,-1.02
        trolley(tx,tz,.42,.34,.76,WHITE)
        bowl(tx-.10,.76,tz+.05,.055,.045,'6f9c86','f1ece0','8fb07c')
        if s=='Ready':bowl(tx+.04,.76,tz+.08,.045,.030,WHITE,WHITE)
        for i in range(4):disc(tx+.04+.018*(i%2),.772+.004*i,tz+.08-.012*(i%3),.040,.004,'c9dea0');disc(tx+.04+.018*(i%2),.7755+.004*i,tz+.08-.012*(i%3),.034,.001,'e6efc9')
        for i in range(3):stem((tx-.17,.788,tz-.125+.054*i),(tx-.02,.788,tz-.125+.054*i),.026,cloth if i%2 else WHITE)
        for i,q in enumerate((JADE,PINK,GOLD)):bottle(tx+.055+.055*i,.76,tz-.12+.03*(i%2),q,.10,.022)
        for i in range(3):pad(tx,.48+.035*i,tz,.30,.033,.24,WHITE if i%2 else cloth)
        for i in range(3):bottle(tx-.12+.12*i,.22,tz,(SAGE,IVORY,PINK)[i],.13,.030)
        stool(0,-1.30,c)
    else:
        # Wax heater, strips and spatulas beside the shins.
        tx,tz=-.60,1.16
        trolley(tx,tz,.40,.36,.76,WHITE)
        disc(tx+.05,.76,tz+.03,.17,.085,WHITE);disc(tx+.05,.845,tz+.03,.15,.012,CHROME)
        bowl(tx+.05,.80,tz+.03,.068,.066,CHROME,'8f999e',WAX,.72)
        part(tx+.05,.785,tz+.117,.016,.016,.004,'ff7a3a','bulb')
        for i in range(5):pad(tx-.12,.76+.004*i,tz+.02,.085,.004,.20,'fbfaf4')
        for i in range(5):box(tx-.15+.016*i,.76,tz-.11,.011,.003,.14,'d9b683');parts[-1][8]=(i-2)*5
        bottle(tx+.12,.76,tz-.12,SAGE);bottle(tx+.06,.76,tz-.13,PINK,.09)
        for i in range(3):pad(tx,.48+.035*i,tz,.28,.033,.24,WHITE if i%2 else 'e8c4c0')
        stool(-.72,.66,c)
    long=1.00 if facial else .46
    z0,drop=-.44,.22
    cover=dict(lining=edge,band=edge,stripe=[0,0,0,.09],thick=.024,puff=0,foot=.12 if facial else .0,fold=[.70 if facial else .44,0,.16,0],arms=True)
    parts.append(['quilt',cloth,0,round(TOP+.024-(drop+.024)/2,5),round((z0+long)/2,5),.56,round(drop+.024,5),round(long-z0,5),0,.95,0,0,cover])


# ---- face and body treatments. Head props sit at the top of the head, as on the wardrobe.
HEAD=-.235


def clay(v,s):
    c={'Green clay':'bcd0a8','Rose clay':'ecc3bb','Charcoal':'7d858a'}[v]
    y=lambda q:q+HEAD
    rows=[[y(-.004),0,.050,.030,.040,c],[y(.004),0,.046,.050,.054,c],[y(.020),0,.044,.064,.062,c],[y(.045),0,.042,.076,.066,c],[y(.075),0,.040,.081,.070,c],[y(.100),0,.040,.082,.066,c],[y(.130),0,.038,.080,.068,c],[y(.155),0,.036,.072,.068,c],[y(.172),0,.034,.054,.062,c],[y(.180),0,.034,.030,.050,c]]
    # Half done it covers the chin and cheeks.
    loft(rows if s=='Finished' else rows[:5]+[[y(.080),0,.040,.060,.050,c]],n=36,rough=.85)


def cucumber(v,s):
    for a in (SIDES if s=='Both' else (1,)):
        first=len(parts)
        disc(0,0,0,.044,.0045,'7fa45a');disc(0,.0008,0,.040,.0045,'d7e6ac')
        for i in range(6):
            q=i*math.tau/6;pad(.010*math.cos(q),.0052,.010*math.sin(q),.0035,.0008,.007,'f2f3d4')
        place(first,(a*.035,.105+HEAD,.108),turned(86,a*16,0))


def hot_towel(v,s):
    if s=='Rolled':
        for i in range(1):
            stem((-.10,.028,0),(.10,.028,0),.028,WHITE)
            for a in SIDES:stem((a*.1005,.028,0),(a*.102,.028,0),.016,'dcd8cc')
        return
    # Wrapped round the face with the nose left clear.
    y=lambda q:q+HEAD
    for rows in ([[-.030,.040,.060,.075],[-.020,.040,.076,.086],[.012,.036,.090,.092],[.040,.034,.098,.094],[.046,.034,.090,.086]],[[.092,.030,.092,.086],[.098,.030,.102,.094],[.140,.026,.103,.092],[.178,.016,.092,.088],[.184,.016,.080,.078]]):
        loft([[y(a),0,b,w,d,'dcd8cc' if i in(0,len(rows)-1) else WHITE] for i,(a,b,w,d) in enumerate(rows)],n=32,rough=.95,wave=[.012,9])


def steam(v,s):
    k={'Small':.6,'Large':1.}[s]
    for x,y,z,d in ((0,0,0,.060),(.026,.022,.010,.046),(-.024,.018,-.012,.050),(.006,.044,.004,.040)):
        ball(x*k,y*k,z*k,d*k,'f4f8f8')


def tool_brush(c,bristle,wide=.014,head=.030):
    stem((0,.006,.005),(0,.006,.105),.0048,c)
    ball(0,.006,.105,.0098,c)
    stem((0,.006,.012),(0,.006,-.010),.0062,GOLD)
    loft([[-.004,0,0,.006,.005,bristle],[.010,0,0,wide,wide*.62,bristle],[head*.8,0,0,wide*.95,wide*.55,bristle],[head,0,0,wide*.55,wide*.3,bristle]],0,.006,-.010,.9,pitch=-90,n=16)


def lipstick(c):
    stem((0,.009,.030),(0,.009,-.002),.0088,DARK)
    stem((0,.009,-.002),(0,.009,-.016),.0074,GOLD)
    stem((0,.009,-.016),(0,.009,-.030),.0055,c)
    ball(0,.009,-.030,.0110,c)


def compact(v,s):
    disc(0,0,0,.072,.010,DARK);disc(0,.010,0,.058,.002,'ecc9ad');disc(0,.0105,.0,.060,.0006,GOLD)
    first=len(parts);disc(0,0,.036,.072,.007,DARK);disc(0,-.001,.036,.060,.002,'dcecef')
    place(first,(0,.010,-.036),turned(-105,180,0))


def spatula(v,s):
    box(0,.001,.02,.017,.0028,.155,'d9b683')
    if s=='Waxed':pad(0,.0025,-.052,.020,.007,.040,WAX,.2)


def strip(v,s):
    """A muslin strip along Z. Flat it follows a shin, pulled it curls over itself."""
    if s in('Flat','Wax only'):
        c,k=('fbfaf4',1.) if s=='Flat' else (WAX,.82)
        for i in range(5):
            a=(i-2)*22
            q=math.radians(a);pad(.050*math.sin(q),.050*math.cos(q)-.050,0,.022*k+.003,.003,.19*k,c);parts[-1].extend([.9 if s=='Flat' else .2,-a])
        return
    pts=[(0,0,.09),(0,.010,.03),(0,.045,-.012),(0,.090,-.020),(0,.125,.006)]
    for (x0,y0,z0),(x1,y1,z1) in zip(pts,pts[1:]):
        n=math.dist((y0,z0),(y1,z1));p=math.degrees(math.atan2(-(y1-y0),z1-z0))
        part(0,(y0+y1)/2-.0015,(z0+z1)/2,.085,.003,n+.004,'fbfaf4','padded');parts[-1].extend([.9,0,p])
        part(0,(y0+y1)/2-.0032,(z0+z1)/2,.068,.002,n*.9,WAX,'padded');parts[-1].extend([.3,0,p])


# ---- make-up station
def vanity(v,s):
    c,t,seat={'Ivory':(IVORY,'f7f3e9','cf9a97'),'Black and gold':('2a2c34','3a3d47','8c3f4d')}[v]
    for a in SIDES:
        pad(a*.41,0,-.20,.34,.04,.40,DARK)
        pad(a*.41,.04,-.20,.36,.68,.42,c)
        for i in range(3):
            pad(a*.41,.07+i*.215,.012,.32,.195,.018,t);ball(a*.41,.168+i*.215,.026,.026,GOLD)
    pad(0,.72,-.19,1.24,.040,.47,t,.3)
    box(0,.735,.0465,1.18,.008,.003,GOLD)
    # Mirror with a ring of bulbs, standing on the table.
    pad(0,.78,-.385,.98,.86,.045,c)
    box(0,.845,-.361,.80,.70,.004,'b9d0d6',.08)
    for x,w in ((-.18,.10),(-.05,.03)):parts.append(['box','dcebee',x,1.20,-.3585,w,.66,.001,0,.08,-24])
    spots=[(x,1.590) for x in (-.36,-.18,0,.18,.36)]+[(a*.445,y) for a in SIDES for y in (.90,1.06,1.22,1.38,1.54)]
    for x,y in spots:
        first=len(parts);disc(0,-.008,0,.044,.010,GOLD);place(first,(x,y,-.359),turned(90,0,0))
        part(x,y-.021,-.338,.042,.042,.042,'fff2cf' if s=='Lit' else 'd8dcd8','bulb' if s=='Lit' else 'ball')
    # Brushes, palettes and bottles left where they were last used.
    disc(-.46,.76,-.26,.075,.095,GOLD)
    for i in range(6):
        a=i*math.tau/6;x,z=-.46+.018*math.cos(a),-.26+.018*math.sin(a)
        stem((x,.80,z),(x*1.0+.012*math.cos(a),.93+.012*(i%3),z+.012*math.sin(a)),.0035,DARK if i%2 else PINK)
        ball(x+.012*math.cos(a),.94+.012*(i%3),z+.012*math.sin(a),.022,('5a4036','c79a7a','8a5a48')[i%3])
    pad(.36,.76,-.12,.23,.010,.13,DARK)
    for i in range(4):
        for j in range(2):disc(.285+.05*i,.770,-.15+.058*j,.038,.002,('e8b7a5','b45f57','8f6a86','d9b45c','6e8f8a','a3485a','e9d3bd','5d4b57')[i+4*j])
    for i,q in enumerate((PINK,JADE,GOLD,'8c3f4d')):bottle(.30+.075*i,.76,-.30,q,.085+.018*(i%2),.022)
    for i in range(4):disc(-.34+.026*i,.76,-.13+.012*(i%2),.018,.045+.010*(i%2),DARK);disc(-.34+.026*i,.805+.010*(i%2),-.13+.012*(i%2),.013,.010,('c0392f','d86f74','8d2440','e39a7c')[i])
    pad(.05,.76,-.27,.12,.075,.075,WHITE);pad(.05,.826,-.27,.05,.022,.03,'fbfbf7')
    # Swivel seat facing the mirror.
    star(0,.42,.23)
    disc(0,.07,.42,.055,.30,CHROME)
    pad(0,.365,.42,.42,.030,.42,DARK)
    pad(0,.385,.42,.46,.085,.45,seat)
    for a in SIDES:stem((a*.13,.38,.62),(a*.13,.62,.665),.012,GOLD)
    pad(0,.56,.665,.40,.24,.060,seat)


GRIP=lambda y,z:[0,y,z,0,180,-90]
asset('backwash_basin','Backwash basin',KIT,TAGS+'hair wash shampoo sink reclining chair hairdresser',backwash,variants=('Black leather','Rose leather','Cream leather'),states=('Ready','In use'))
asset('beauty_couch','Facial couch','furniture/tables',TAGS+'facial beautician bed steamer face mask couch',couch,variants=tuple(COVERS),states=('Ready','In use'))
asset('waxing_couch','Waxing couch','furniture/tables',TAGS+'waxing wax beautician bed legs couch',lambda v,s:couch(v,s,False),variants=tuple(reversed(COVERS)),states=('Ready','In use'))
asset('makeup_station','Make-up station','furniture/desks',TAGS+'makeup vanity dressing table mirror lights',vanity,variants=('Ivory','Black and gold'),states=('Lit','Off'))
PROP='props/personal'
asset('hand_shower','Salon hand shower',PROP,TAGS+'hose rinse water',lambda v,s:spray_head(s=='On'),states=('Off','On'),grip=[0,.001,.045,0,180,180])
asset('hair_foam','Shampoo lather',PROP,TAGS+'foam bubbles hair wash',foam,states=('Light','Thick'))
asset('hair_towel','Towel turban','props/linen',TAGS+'hair towel wrap',turban,variants=('White','Sage','Rose'))
asset('clay_mask','Clay face mask',PROP,TAGS+'facial mud mask',clay,variants=('Green clay','Rose clay','Charcoal'),states=('Finished','Started'))
asset('cucumber_slices','Cucumber slices',PROP,TAGS+'facial eyes',cucumber,states=('Both','One'))
asset('hot_towel','Hot towel','props/linen',TAGS+'facial face steam',hot_towel,states=('Rolled','On the face'),grip=[0,.028,0,0,0,0])
asset('steam_puff','Steam',PROP,TAGS+'vapour mist',steam,states=('Small','Large'))
asset('mask_brush','Face mask brush',PROP,TAGS+'facial brush',lambda v,s:tool_brush(OAK,'8fb07c' if s=='Loaded' else 'f1e6d2'),states=('Loaded','Clean'),grip=GRIP(.006,.050))
asset('powder_brush','Powder brush',PROP,TAGS+'makeup blusher brush',lambda v,s:tool_brush(DARK,'9a6a52',.020,.040),grip=GRIP(.006,.050))
asset('lipstick','Lipstick',PROP,TAGS+'makeup lips',lambda v,s:lipstick({'Red':'c0392f','Rose':'d86f74','Plum':'8d2440'}[v]),variants=('Red','Rose','Plum'),grip=GRIP(.009,.014))
asset('powder_compact','Powder compact',PROP,TAGS+'makeup mirror face powder',compact,grip=[0,.004,.010,0,0,0])
asset('wax_spatula','Wax spatula',PROP,TAGS+'waxing stick',spatula,states=('Waxed','Clean'),grip=GRIP(.0025,.055))
asset('wax_strip','Wax strip',PROP,TAGS+'waxing muslin',strip,states=('Flat','Pulled','Wax only'),grip=[0,.10,0,0,0,0])
