"""Original Sunward bar furniture and billiards equipment for Wayward and forks."""
import math
from kit_recipe import asset, part, parts, stem

WOOD='75422d'
OAK='ad6641'
DARK='452f28'
BRASS='cba667'
STEEL='a3aba8'
BLACK='20262b'
IVORY='f2e5c6'
RED='a63239'
TEAL='166562'
SIDES=(-1,1)
TAGS='hotel indoor bar pub lounge '
FABRICS={'Claret':RED,'Peacock':TEAL}


def pad(x,y,z,w,h,d,c):
    part(x,y,z,w,h,d,c,'padded')


def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')


def stool(v,s):
    for y,d,h,c in [(0,.415,.024,BLACK),(.024,.402,.021,BRASS),(.045,.173,.038,DARK),
                    (.083,.078,.571,BRASS),(.636,.205,.04,DARK),(.676,.402,.046,WOOD),
                    (.722,.417,.012,BRASS),(.734,.411,.074,FABRICS[v]),(.808,.39,.009,FABRICS[v])]:
        disc(0,y,0,d,h,c)
    for i in range(16):
        a=i*math.tau/16
        b=a+math.tau/16
        stem((.181*math.cos(a),.278,.181*math.sin(a)),(.181*math.cos(b),.278,.181*math.sin(b)),.013,BRASS)
        if i%4==0:stem((0,.278,0),(.181*math.cos(a),.278,.181*math.sin(a)),.012,BRASS)
        part(.206*math.cos(a),.75,.206*math.sin(a),.012,.012,.012,BRASS,'ball')


def chair(v,s):
    c=FABRICS[v]
    for x in (-.212,.212):
        for z in (-.203,.203):
            pad(x,0,z,.048,.408,.048,WOOD)
            part(x,.012,z,.049,.031,.049,BRASS)
        stem((x,.39,-.203),(x,.922,-.285),.026,WOOD)
    pad(0,.359,0,.491,.061,.487,WOOD)
    pad(0,.414,0,.502,.078,.488,c)
    pad(0,.454,0,.506,.009,.49,'d7ac78')
    pad(0,.514,-.253,.443,.351,.091,c)
    pad(0,.855,-.286,.505,.07,.077,WOOD)
    for x in (-.113,0,.113):
        for y in (.613,.747):stem((x,y,-.211),(x,y,-.201),.009,BRASS)


def table(v,s):
    if v=='Rectangle for six':
        for x in (-.807,.807):
            for z in (-.344,.344):
                pad(x,0,z,.086,.687,.086,WOOD)
                part(x,.032,z,.088,.046,.088,BRASS)
        for y,w,h,d,c in [(.64,1.82,.088,.82,WOOD),(.728,1.96,.009,.91,BRASS),(.737,1.98,.038,.93,OAK)]:
            pad(0,y,0,w,h,d,c)
        for side in SIDES:
            part(0,.775,side*.419,1.89,.001,.008,WOOD)
            part(side*.941,.775,0,.008,.001,.838,WOOD)
            if s=='Bare':continue
            for x in (-.636,0,.636):
                first=len(parts)
                chair(s,s)
                for r in parts[first:]:
                    r[2]=x+side*r[2]
                    r[4]=side*(r[4]-.704)
                    if side<0:r[8]+=180
        return
    seats=2 if v=='Round for two' else 4
    disc(0,0,0,.501,.04,DARK)
    disc(0,.04,0,.461,.024,BRASS)
    disc(0,.064,0,.191,.581,WOOD)
    for y in (.094,.584):disc(0,y,0,.219,.028,BRASS)
    disc(0,.645,0,.375,.043,DARK)
    if seats==2:
        for y,d,h,c in [(.688,.811,.041,WOOD),(.729,.828,.009,BRASS),(.738,.841,.034,OAK),
                        (.772,.797,.002,WOOD),(.774,.771,.001,OAK)]:
            disc(0,y,0,d,h,c)
    else:
        pad(0,.688,0,.84,.04,.84,WOOD)
        pad(0,.728,0,.934,.009,.934,BRASS)
        pad(0,.737,0,.947,.038,.947,OAK)
        for sign in SIDES:
            part(sign*.426,.775,0,.008,.001,.858,WOOD)
            part(0,.775,sign*.426,.858,.001,.008,WOOD)
    if s=='Bare':return
    for i in range(seats):
        a=i*math.tau/seats
        first=len(parts)
        chair(s,s)
        for r in parts[first:]:
            x,z=r[2],r[4]-(.645 if seats==2 else .71)
            r[2]=round(x*math.cos(a)+z*math.sin(a),5)
            r[4]=round(z*math.cos(a)-x*math.sin(a),5)
            r[8]+=math.degrees(a)


def counter(v,s):
    part(0,0,0,2,.113,.592,DARK)
    part(0,.113,.073,2,.867,.415,WOOD)
    for sign in SIDES:
        part(.968*sign,.108,-.136,.062,.881,.342,WOOD)
    for y in (.321,.665):part(0,y,-.215,1.89,.035,.161,WOOD)
    for j in range(4):
        x=(j-1.5)*.5
        pad(x,.199,.284,.439,.692,.03,DARK)
        pad(x,.227,.303,.396,.634,.019,OAK)
        part(x,.252,.315,.351,.587,.01,WOOD)
        stem((x,.172,.281),(x,.172,.447),.017,BRASS)
    stem((-.999,.172,.447),(.999,.172,.447),.023,BRASS)
    part(0,.961,0,2,.055,.734,DARK)
    part(0,1.016,0,2,.016,.747,BRASS)
    part(0,1.032,0,2,.043,.765,OAK)
    if v=='Plain':return
    pad(0,1.075,-.13,.852,.017,.231,STEEL)
    for i in range(20):part((i-9.5)*.04,1.092,-.13,.011,.002,.189,BLACK)
    for x in (-.354,.354):
        disc(x,1.075,.054,.117,.036,BRASS)
        disc(x,1.111,.054,.067,.268,BRASS)
    stem((-.418,1.374,.054),(.418,1.374,.054),.046,BRASS)
    for i,c in enumerate([TEAL,RED,'254a73',DARK]):
        x=(i-1.5)*.19
        stem((x,1.374,.054),(x,1.374,-.123),.021,STEEL)
        disc(x,1.286,-.123,.027,.102,STEEL)
        disc(x,1.38,-.102,.023,.118,BRASS)
        pad(x,1.466,-.102,.039,.112,.043,BLACK)
        for z,r,col in [(.093,.072,BRASS),(.104,.063,c),(.116,.046,IVORY),(.127,.026,c)]:
            stem((x,1.419,z),(x,1.419,z+.012),r,col)


def optics(v,s):
    pad(0,.107,.023,1.24,.613,.046,DARK)
    for y in (.145,.649):part(0,y,.051,1.203,.036,.017,BRASS)
    for i,(colour,label) in enumerate([('386844',IVORY),('a65424',BLACK),('528990',IVORY),
                                        ('502128',RED),('b6772d',TEAL),('2b4c48','d0904c')]):
        x=(i-2.5)*.194
        part(x,.125,.102,.038,.033,.18,STEEL)
        part(x,.609,.109,.034,.033,.165,STEEL)
        disc(x,0,.173,.018,.058,STEEL)
        disc(x,.058,.173,.067,.016,BLACK)
        disc(x,.074,.173,.057,.079,'9cbfc1')
        disc(x,.153,.173,.077,.039,STEEL)
        stem((x,.059,.169),(x,.051,.234),.008,STEEL)
        disc(x,.19,.173,.038,.114,colour)
        part(x,.263,.173,.11,.088,.11,colour,'ball')
        disc(x,.303,.173,.11,.312,colour)
        disc(x,.366,.173,.112,.157,label)
        for y in (.369,.509):disc(x,y,.173,.114,.008,BRASS)
        stem((x,.453,.228),(x,.453,.232),.031,colour)
        part(x,.402,.231,.066,.007,.003,BRASS)


def pool(v,s):
    for x in (-.838,.838):
        for z in (-.392,.392):
            pad(x,0,z,.151,.54,.151,WOOD)
            part(x,.038,z,.153,.044,.153,BRASS)
    pad(0,.487,0,2.093,.219,1.109,WOOD)
    part(0,.664,0,2.104,.014,1.117,BRASS)
    part(0,.706,0,2.104,.053,1.112,'137357')
    for side in SIDES:
        pad(0,.739,side*.531,2.086,.058,.109,OAK)
        pad(0,.756,side*.47,1.96,.039,.038,'105b48')
        pad(side*.992,.739,0,.112,.058,1.042,OAK)
        pad(side*.931,.756,0,.039,.039,.894,'105b48')
        for j in (-3,-2,-1,1,2,3):disc(j*.239,.797,side*.522,.016,.002,IVORY)
        for i in (-1,0,1):
            disc(.934*i,.795,.468*side,.107,.006,BRASS)
            disc(.934*i,.801,.468*side,.093,.003,BLACK)
    pad(0,.525,.561,.422,.102,.028,BLACK)
    if s=='Ready':
        for i in range(5):
            for j in range(i+1):
                col=BLACK if (i,j)==(2,1) else [RED,'f2c640'][(i*(i+1)//2+j)%2]
                part(.368+i*.046,.759,(j-i/2)*.053,.052,.052,.052,col,'ball')
        part(-.549,.759,0,.052,.052,.052,IVORY,'ball')
        part(.41,.797,-.525,.026,.024,.026,'4577ad')


def cue(v,s):
    for a,b,r,c in [(-.731,-.709,.016,BLACK),(-.709,-.36,.015,DARK),(-.36,-.33,.014,BRASS),
                    (-.33,-.183,.013,WOOD),(-.183,.232,.011,'d6a569'),(.232,.706,.008,'e8c998'),
                    (.706,.724,.007,IVORY),(.724,.731,.007,'5882a2')]:
        stem((a,.016,0),(b,.016,0),r,c)


asset('bar_stool','Bar stool','furniture/seating',TAGS+'seat padded brass',stool,variants=tuple(FABRICS))
asset('bar_chair','Cushioned bar chair','furniture/seating',TAGS+'wood comfortable upholstery seat',chair,variants=tuple(FABRICS))
asset('bar_table','Wooden bar table','furniture/tables',TAGS+'wood chairs seating',table,
      variants=('Round for two','Square for four','Rectangle for six'),states=('Claret','Peacock','Bare'))
asset('bar_counter','Bar counter','furniture/desks',TAGS+'beer pumps draft draught taps',counter,variants=('Beer pumps','Plain'))
asset('bar_optics','Bar optics','equipment/bar',TAGS+'wall bottles spirits measures dispenser',optics,placement='wall',
      moving_parts={'lever':{'pivot':[.097,.059,.169],'indices':[54]}})
asset('pool_table','Pool table, small','equipment/games',TAGS+'billiards snooker balls',pool,states=('Ready','Clear'))
asset('pool_cue','Pool cue','props/sports',TAGS+'billiards snooker cue',cue)

def large_pool(v,s):
    pool(v,s)
    for r in parts:
        if r[0]=='ball':
            # Keep the rack tight around its apex with full-size 57 mm balls.
            r[2]=.368*1.30+(r[2]-.368)*.057/.053 if r[2]>0 else r[2]*1.30
            r[4]*=.057/.053
            r[5]=r[6]=r[7]=.057
            r[3]=.759+.057/2
        else:
            r[2]*=1.30
            r[4]*=1.30
            r[5]*=1.30
            r[7]*=1.30


def corner(v,s):
    # Rear countertop corners meet at the centre of curvature.
    pivot=-.3825
    for y,h,r,c in [(0,.113,.6785,DARK),(.113,.848,.663,WOOD),
                    (.199,.692,.6815,DARK),(.227,.634,.695,OAK),(.252,.587,.7025,WOOD),
                    (.961,.055,.7495,DARK),(1.016,.016,.756,BRASS),(1.032,.043,.765,OAK)]:
        part(pivot,y,pivot,r,h,r,c,'quarter')
    def point(i,r):
        a=i*math.pi/48
        return (pivot+math.cos(a)*r,.172,pivot+math.sin(a)*r)
    for i in range(24):
        stem(point(i,.8295),point(i+1,.8295),.023,BRASS)
    for i in (4,20):
        stem(point(i,.662),point(i,.8295),.017,BRASS)


asset('bar_corner','Bar counter · curved corner','furniture/desks',TAGS+'join curved corner quadrant',corner)
asset('pool_table_large','Pool table','equipment/games',TAGS+'large billiards snooker balls',large_pool,states=('Ready','Clear'))


def measure(v,s):
    disc(0,0,0,.07,.012,'bdd9d7')
    disc(0,.012,0,.069,.074,'a5cacd')
    if s=='Filled':
        disc(0,.012,0,.071,.044,'b45a24')
        disc(0,.054,0,.072,.004,'e3a542')
    disc(0,.086,0,.073,.005,'d6edec')
    for side in SIDES:
        part(.021*side,.015,.027,.004,.062,.004,'d6edec')


asset('spirit_measure','Measure of spirits','props/food',TAGS+'drink tumbler glass amber',measure,
      states=('Filled','Empty'))
