"""Original gym, pool and laundry furniture for Wayward and its forks. Dimensions in metres."""
import math
from kit_recipe import asset, part as box, parts, stem

iron='374551'
rubber='232938'
metal='a3aba8'
aqua='209994'
coral='e85c44'
cream='f3ecda'
wood='ae673b'
honey='d59957'
navy='22466a'
mint='89d9ca'
sides=(-1,1)
gym='indoor hotel gym fitness sports '
equipment='equipment/gym'


def pad(*args):
    box(*args,'padded')


def beam(x,y,z,w,h,d,c,angle,shape='box'):
    # Local X follows the depth of the seat, rising towards the back.
    parts.append([shape,c,x,y,z,d,h,w,90,.73,angle])


def feet(width,depth,h):
    for x in sides:
        for z in sides:
            pad(x*width,0,z*depth,.084,h,.104,rubber)


def treadmill(v,s):
    feet(.347,.8,.07)
    pad(0,.058,0,.84,.112,1.92,iron)
    box(0,.17,.11,.617,.012,1.62,rubber)
    for i in range(21):
        box(0,.182,.9-i*.077,.59,.002,.004,'363941')
    pad(0,.167,-.824,.82,.129,.31,navy)
    for sign in sides:
        x=sign*.363
        pad(x,.166,.114,.106,.04,1.666,metal)
        box(x,.206,.114,.042,.003,1.60,rubber)
        box(x,.209,.84,.044,.002,.058,coral)
        stem((x,.19,-.58),(x,1.18,-.8),.039,iron)
        stem((x,1.06,-.78),(x,1.06,-.16),.029,metal)
        stem((x,1.06,-.52),(x,1.06,-.16),.033,rubber)
    pad(0,1.11,-.783,.817,.305,.117,iron)
    pad(0,1.18,-.718,.39,.173,.023,rubber)
    for i in range(14):
        box((i-6.5)*.023,1.2,-.705,.016,.02+.009*(i%6),.004,mint)
    for sign in sides:
        for i in range(3):
            pad(.276*sign,1.18+.05*i,-.719,.094,.026,.023,cream if i else aqua)
    pad(0,1.09,-.702,.69,.05,.165,rubber)
    box(0,1.14,-.645,.069,.024,.069,coral,'round')


def bench(v,s):
    feet(.227,.515,.047)
    for z in sides:
        box(0,.035,z*.515,.495,.056,.079,iron)
        box(0,.09,z*.515,.077,.279,.078,metal)
        box(0,.178,z*.515,.082,.055,.085,coral)
    box(0,.299,0,.085,.075,1.21,iron)
    for z,length in ((-.21,.87),(.448,.402)):
        pad(0,.365,z,.325,.024,length,coral)
        pad(0,.383,z,.331,.083,length,rubber)
    for x in sides:
        stem((.222*x,.09,-.515),(.222*x,1.09,-.515),.023,iron)
        stem((.222*x,1.07,-.52),(.222*x,1.07,-.421),.021,metal)
        stem((.222*x,1.07,-.427),(.222*x,1.13,-.427),.016,metal)
    stem((-.739,1.105,-.466),(.739,1.105,-.466),.016,metal)
    for sign in sides:
        for pos,r,col in ((.506,.158,navy),(.561,.121,rubber),(.606,.053,coral)):
            stem((sign*pos,1.105,-.466),(sign*(pos+.043),1.105,-.466),r,col)


weights={'2 kg':(.055,aqua),'5 kg':(.077,coral),'10 kg':(.096,navy)}


def dumbbell(v,x,y,z):
    r,c=weights[v]
    stem((x-.11,y,z),(x+.11,y,z),.016,metal)
    for sign in sides:
        for start,end,radius,col in ((.071,.129,r,rubber),(.096,.108,r+.001,c),
                                     (.129,.134,r*.61,c),(.134,.137,.016,metal)):
            stem((x+sign*start,y,z),(x+sign*end,y,z),radius,col)


def rack(v,s):
    for sign in sides:
        x=sign*.696
        pad(x,0,0,.095,.066,.62,rubber)
        stem((x,.04,.224),(x,.894,-.204),.033,iron)
        stem((x,.04,-.24),(x,.819,-.165),.029,metal)
    for row,v in enumerate(reversed(weights)):
        h=.21+row*.297
        z=.14-row*.144
        box(0,h-.051,z,1.42,.051,.237,iron)
        for side in sides:
            box(0,h-.006,z+side*.112,1.418,.024,.011,metal)
        for i in range(4):
            dumbbell(v,(i-1.5)*.335,h+weights[v][0]+.001,z)


def mat(v,s):
    pad(0,0,0,.64,.012,1.82,'477e86')
    for sign in sides:
        box(.298*sign,.012,0,.007,.001,1.778,mint)
        for i in range(3):
            box(0,.012,sign*(.753+i*.028),.562,.001,.011,mint)
    box(0,.0121,0,.094,.001,.094,mint,"box",45)


def ball(v,s):
    box(0,0,0,.655,.655,.655,'7860ae','ball')
    for i in range(-4,5):
        y=.057*i
        d=2*math.sqrt(.3275**2-y*y)+.004
        box(0,.324+y,0,d,.007,d,'9985ce','round')
    box(0,.654,0,.024,.003,.024,cream,'round')


def rebounder(v,s):
    for i in range(6):
        a=i*math.pi/3
        x,z=.441*math.cos(a),.441*math.sin(a)
        box(x,0,z,.06,.056,.06,rubber,'round')
        box(x,.055,z,.046,.141,.046,metal,'round')
    for y,d,h,c in ((.188,1.032,.06,aqua),(.248,.857,.003,mint),(.251,.826,.003,rubber),
                     (.254,.444,.001,coral),(.255,.426,.001,rubber)):
        box(0,y,0,d,h,d,c,'round')


asset('treadmill','Treadmill',equipment,gym+'running cardio machine',treadmill)
asset('weight_bench','Weight bench with barbell',equipment,gym+'weights lifting press',bench,
      moving_parts={'barbell':{'pivot':[0,1.105,-.466],'indices':list(range(21,28))}})
asset('dumbbell_rack','Dumbbell rack',equipment,gym+'weights dumbbells lifting storage',rack,
      moving_parts={'left_weight':{'pivot':[-.1675,.86,-.148],'indices':list(range(96,105))},
                    'right_weight':{'pivot':[.1675,.86,-.148],'indices':list(range(105,114))}})
asset('dumbbell','Dumbbell','props/sports',gym+'weights dumbbells lifting',
      lambda v,s:dumbbell(v,0,weights[v][0]+.001,0),variants=tuple(weights))
asset('yoga_mat','Yoga mat',equipment,gym+'exercise stretching',mat)
asset('yoga_ball','Yoga ball',equipment,gym+'exercise balance pilates',ball)
asset('mini_trampoline','Small trampoline',equipment,gym+'rebounder jumping cardio',rebounder)


def folded(x,y,z,c=cream):
    for i in range(3):
        pad(x,y+.022*i,z,.34-i*.004,.023,.246,c)
    for sign in sides:
        box(x+.124*sign,y+.067,z,.014,.001,.227,aqua)


def roll(x,y,z,c=cream):
    for offset,r,col in ((-.16,.076,c),(.161,.056,'c8c8b9'),(.164,.049,c),(.167,.022,'d4d2bd')):
        stem((x,y,z+offset),(x,y,z+(.161 if offset<0 else offset+.003)),r,col)
    for sign in sides:
        stem((x,y,z+.117*sign),(x,y,z+.131*sign),.077,aqua)


def rumpled(x,y,z):
    for i,(dx,dz,h,a) in enumerate([(-.084,.02,.052,-23),(.082,-.016,.063,29),
                                    (-.007,-.037,.082,-51),(.05,.059,.045,18)]):
        box(x+dx,y,z+dz,.21,h,.138,[cream,'ddd9c8','f3efdc','e7e5d7'][i],'padded',a)
    box(x+.105,y+.032,z+.076,.018,.012,.12,aqua,'padded',18)


TOWELS={'Bath':(.70,1.35),'Beach':(.86,1.80),'Beach sunburst':(.86,1.80),'Beach palms':(.86,1.80)}
def towel_print(v):
    """Woven or printed face, 1 cm per three pixels. Long axis runs down the image."""
    import base64,io
    from PIL import Image,ImageDraw
    w,h=128,288;S=4
    hexes=lambda c:tuple(int(c[i:i+2],16) for i in (0,2,4))
    im=Image.new('RGB',(w*S,h*S),hexes(cream));d=ImageDraw.Draw(im)
    def band(y0,y1,c):d.rectangle([0,y0*S,w*S,y1*S],fill=hexes(c))
    if v=='Bath':
        for y in (26,h-40):band(y,y+14,aqua);band(y+5,y+7,cream)
        for y in (20,h-22):band(y,y+2,aqua)
    elif v=='Beach':
        for i in range(9):band(16+i*30,16+i*30+15,coral if i%2 else aqua)
    elif v=='Beach sunburst':
        band(0,h,'1f8f92');cx,cy=w*S/2,h*S*.40
        for i in range(24):
            a=i*math.tau/24
            p=[(cx,cy)]+[(cx+900*math.cos(a+k),cy+900*math.sin(a+k)) for k in (-.065,.065)]
            d.polygon(p,fill=hexes('f3b95b' if i%2 else 'f3ecda'))
        for r,c in ((44,'f3ecda'),(38,'f3b95b'),(27,coral)):d.ellipse([cx-r*S,cy-r*S,cx+r*S,cy+r*S],fill=hexes(c))
        for y in (0,h-14):band(y,y+14,'e85c44');band(y+(16 if y==0 else -5),y+(19 if y==0 else -2),cream)
    else:
        for i,c in enumerate(('f7cf7a','f5b066','ee8c5d','e46f5c','b95570')):band(i*36,i*36+37,c)
        d.ellipse([34*S,84*S,94*S,144*S],fill=hexes('fbe6a6'))
        band(150,h,'257f8b')
        for i in range(8):band(158+i*17,161+i*17,'48a3a6')
        for bx,top,lean in ((30,104,10),(98,128,-12)):
            trunk=[((bx+lean*(t/12)**2),240-(240-top)*t/12) for t in range(13)]
            d.line([(x*S,y*S) for x,y in trunk],fill=hexes('27424a'),width=5*S,joint='curve')
            x0,y0=trunk[-1]
            for k in range(7):
                a=math.radians(-200+k*36);pts=[]
                for t in range(9):
                    r=t/8*33;pts.append(((x0+r*math.cos(a))*S,(y0+r*math.sin(a)*.7+(t/8)**2*17)*S))
                back=[(x,y+5*S*math.sin(math.pi*n/8)) for n,(x,y) in enumerate(pts)]
                d.polygon(pts+back[::-1],fill=hexes('27424a'))
        d.ellipse([-20*S,232*S,w*S+20*S,(h+50)*S],fill=hexes('f3dba6'))
    im=im.resize((w,h),Image.Resampling.LANCZOS)
    out=io.BytesIO();im.save(out,'PNG');return base64.b64encode(out.getvalue()).decode()

def towel(v,s):
    if v=='Rolled':roll(0,.077,0)
    if v=='Folded':folded(0,0,0)
    if v=='Crumpled':rumpled(0,0,0)
    if v=='Beach' and s=='Default':
        pad(0,0,0,.83,.01,1.84,cream)
        for i in range(9):
            box(0,.01,(i-4)*.20,.821,.001,.098,coral if i%2 else aqua)
        for sign in sides:
            for i in range(27):
                box((i-13)*.03,.002,.935*sign,.011,.005,.042,cream)
    elif v in TOWELS:
        w,l=TOWELS[v];neat=s=='Folded'
        colour={'Bath':cream,'Beach':aqua,'Beach sunburst':'f3b95b','Beach palms':'ee8c5d'}[v]
        box(0,0,0,w/2 if neat else w,.062 if neat else .012,l/4 if neat else l,colour,'cloth')
        parts[-1]+=[.96,0,0,dict(size=[w,l],fold=2 if neat else 0,crease=1 if neat else 0,rumple=0 if neat else .12)]


def hamper(v,s):
    pad(0,0,0,.5,.046,.42,wood)
    for sign in sides:
        pad(sign*.234,.04,0,.032,.595,.42,honey)
        pad(0,.04,sign*.194,.462,.595,.032,'c88a54')
        for i in range(15):
            y=.062+.037*i
            box(0,y,sign*.21,.49,.008,.006,wood)
            box(sign*.25,y,0,.006,.008,.407,wood)
        for i in range(7):
            box(.068*(i-3),.046,sign*.214,.018,.572,.006,honey)
        pad(0,.585,sign*.198,.521,.08,.047,cream)
        pad(sign*.238,.585,0,.047,.08,.388,cream)
        pad(sign*.266,.508,0,.021,.039,.167,iron)
    if s=='Full':
        pad(0,.045,0,.436,.552,.351,'728aa3')
        for i in sides:
            pad(.098*i,.594,0,.226,.109,.33,coral if i<0 else mint)
        rumpled(0,.677,0)


def trolley(v,s):
    for sign in sides:
        x=sign*.404
        for z in (-.206,.206):
            stem((x-.023,.057,z),(x+.023,.057,z),.057,rubber)
            stem((x-.026,.057,z),(x+.026,.057,z),.024,metal)
            box(x,.073,z,.042,.902,.043,metal,'round')
        stem((x,.962,-.21),(x,.962,.21),.023,metal)
        stem((x,.962,-.123),(x,.962,.123),.026,iron)
    for level in range(3):
        y=.146+.317*level
        pad(0,y,0,.848,.042,.454,aqua)
        box(0,y+.04,-.214,.82,.063,.021,metal)
        if level==2:
            for i in range(5):roll((i-2)*.154,y+.119,0)
            for i in range(4):roll((i-1.5)*.154,y+.252,0,mint)
        else:
            for sign in sides:
                for j in range(4 if sign<0 else 3):
                    folded(sign*.188,y+.042+j*.068,.052,cream if j%3 else 'b7dfdd')


asset('laundry_hamper','Laundry hamper','props/containers',gym+'laundry clothes towels wicker basket dirty bathroom',
      hamper,states=('Empty','Full'))
asset('towel_trolley','Towel trolley','furniture/storage',gym+'towels cart spa pool laundry',trolley)
towel_states=lambda v:('Default','Folded') if v in TOWELS else ('Default',)
asset('towel','Towel','props/linen',gym+'outdoor spa pool beach towels laundry bathroom',towel,
      variants=('Rolled','Folded','Crumpled','Beach','Bath','Beach sunburst','Beach palms'),states=towel_states,
      texture={v+'|'+s:towel_print(v) for v in TOWELS for s in ('Default','Folded')},
      uses={v:[['dry_off_beach','Dry off'],['fold_beach_towel','Fold towel']]+([['towel','Lay out and recline']] if v=='Beach' else []) if v.startswith('Beach')
            else [['dry_off_bath','Dry off'],['fold_bath_towel','Fold towel']] for v in ('Rolled','Folded','Crumpled','Beach','Bath','Beach sunburst','Beach palms')})


def stereo(v,s):
    # Matching speakers, tuner, equaliser, cassette deck and amplifier.
    for sign in sides:
        x=.357*sign
        pad(x,0,0,.234,.449,.263,'633b30')
        box(x,.012,.133,.217,.425,.012,iron)
        for y,r in ((.147,.096),(.344,.055)):
            for i,(ratio,col) in enumerate(((1,metal),(.93,rubber),(.72,'485360'),(.35,rubber))):
                stem((x,y,.139+i*.005),(x,y,.144+i*.005),r*ratio,col)
    for i in range(3):
        pad(0,i*.127,0,.46,.126,.306,iron)
        box(0,i*.127+.008,.154,.451,.111,.008,metal)
    for sign in sides:
        stem((.159*sign,.064,.159),(.159*sign,.064,.182),.045,iron)
        pad(.105*sign,.16,.16,.187,.076,.013,rubber)
        for j in sides:
            stem((.105*sign+.035*j,.201,.167),(.105*sign+.035*j,.201,.172),.016,cream)
    box(0,.281,.16,.367,.079,.009,rubber)
    for i in range(22):
        box((i-10.5)*.015,.29,.166,.01,.013+.008*(i*3%7),.003,mint if i<17 else coral)
    for i in range(7):
        box((i-3)*.023,.044,.161,.018,.032,.021,coral if i==0 else iron)


asset('hifi_system','Hi-fi with speakers','electronics/media',gym+'hi-fi hifi stereo music cassette speakers audio',stereo)


def weave(width,base,z,rows,back):
    for i in range(rows):
        y=base+i*.027
        if back:
            box(0,y,z,width,.025,.032,honey if i%2 else 'bf8050')
        else:
            box(0,base,z+.027*i,width,.025,.025,honey if i%2 else 'bf8050')
    for i in range(-6,7):
        if back:
            box(i*width/14,base,z+.017,.012,.027*rows,.009,'956036')
        else:
            box(i*width/14,base+.024,z+.027*(rows-1)/2,.012,.006,rows*.027,'956036')


def rod(x,y,z,w,h,d,c):
    box(x,y,z,w,h,d,c,'round')


def gilt(v):
    # Gold and ivory, for sitting on in a hat.
    g='cfa650'
    for sign in sides:
        x=.255*sign
        for z in sides:
            rod(x,0,.215*z,.034,.96 if z<0 else .62,.034,g)
            for y in ((.18,.80) if z<0 else (.18,)):
                box(x,y,.215*z,.044,.020,.044,g)
        pad(x,.612,0,.046,.034,.48,g)
        pad(x,.385,0,.030,.050,.44,g)
        pad(0,.385,.215*sign,.50,.050,.030,g)
    pad(0,.425,.006,.50,.085,.44,'f3ead6')
    pad(0,.93,-.215,.56,.045,.036,g)
    pad(0,.60,-.215,.50,.028,.026,g)
    for i in range(7):
        box((i-3)*.066,.50,-.215,.016,.44,.016,g)


def chair(v,s):
    if v=='Gilt':
        return gilt(v)
    wicker=v=='Rattan'
    c='865331' if wicker else wood
    for sign in sides:
        x=.263*sign
        for z in sides:
            pad(x,0,.227*z,.044,.88 if z<0 else .63,.048,c)
        pad(x,.604,0,.063,.049,.535,c)
        pad(x,.365,0,.049,.065,.49,c)
        pad(0,.363,.225*sign,.504,.066,.045,c)
    if wicker:
        weave(.49,.42,-.215,17,False)
        weave(.49,.45,-.227,15,True)
        pad(0,.849,-.227,.57,.045,.056,c)
        pad(0,.449,.019,.493,.067,.449,cream)
    else:
        for i in range(7):
            pad(0,.427,.07*(i-3),.503,.035,.059,honey)
        for i in range(4):
            pad(0,.494+i*.103,-.227,.493,.078,.035,honey)


def lounger(v,s):
    teak=v=='Teak slats'
    resort=v=='Resort cushion'
    c=wood if teak else iron if resort else cream
    angle=39 if teak else 31 if resort else 45
    a=math.radians(angle)
    def back(dist,offset,w,h,length,col):
        beam(0,.331+dist*math.sin(a)+offset*math.cos(a),
             -.227-dist*math.cos(a)+offset*math.sin(a),w,h,length,col,angle,'padded')
    for sign in sides:
        x=.343*sign
        pad(x,.247,0,.049,.079,1.86,c)
        for z in (-.781,.717):
            pad(x,0,z,.054,.26,.069,c)
        pad(0,.25,sign*.83,.689,.054,.055,c)
        stem((x,.3,-.81),(x,.331+.52*math.sin(a),-.227-.52*math.cos(a)),.018,c)
        beam(x,.331+.4*math.sin(a),-.227-.4*math.cos(a),.047,.057,.8,c,angle,'padded')
        if resort:
            for z in (-.145,.315):
                box(x,.321,z,.043,.159,.045,c)
            pad(x,.476,.083,.071,.04,.59,wood)
    if teak:
        for i in range(14):
            pad(0,.32,.886-i*.082,.66,.033,.071,honey if i%3 else 'c88349')
        for i in range(10):
            back(.04+i*.08,0,.663,.033,.07,honey if i%3 else 'c88349')
    elif resort:
        pad(0,.309,.363,.658,.106,1.135,'e5d3af')
        for i in range(4):
            back(.117+.195*i,.051,.65,.105,.194,cream)
        back(.662,.139,.492,.087,.152,coral)
    else:
        for i in range(9):
            x=(i-4)*.073
            col=aqua if i%2==0 else cream
            box(x,.312,.351,.073,.022,1.157,col)
            beam(x,.331+.4*math.sin(a),-.227-.4*math.cos(a),.073,.022,.8,col,angle)


asset('outdoor_chair','Outdoor chair','furniture/seating','outdoor garden pool patio chair rattan wood terrace',
      chair,variants=('Rattan','Wood','Gilt'))
asset('sun_lounger','Sun lounger','furniture/seating','outdoor garden pool sun beach lounger sunbed deckchair',
      lounger,variants=('Striped sling','Teak slats','Resort cushion'))
