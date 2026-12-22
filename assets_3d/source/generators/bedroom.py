"""Metre-scale furniture recipes. Positions are X, base height, Z (+Z faces room)."""
import math
from itertools import product
from kit_recipe import asset, part, parts
oak='aa784e'; dark='383c40'; metal='a3aba8'; paper='e9dfc5'; teal='587d80'; red='af6959'; gold='cba667'


def legs(w,d,h,c):
    for x,z in product([-.5,.5],repeat=2):part(x*w,0,z*d,.032,h,.032,c,'round')
def book(x,y,z,w,h,d,c):
    part(x,y,z,w,h,d,paper)
    for v in [0,h]:part(x,y+v,z,w+.004,.003,d+.004,c)
    part(x-w/2,y,z,.006,h,d,c)
def junk(y,z=0):
    book(-.10,y,z,.17,.04,.12,teal)
    part(.10,y,z,.07,.18,.07,red,'round')
    part(.1,y+.18,z,.035,.027,.035,paper,'round')
def wardrobe(v,s):
    for x in [-.56,.56]:part(x,0,0,.035,1.94,.54,oak)
    for y in [0,.31,1.65,1.91]:part(0,y,0,1.12,.03,.54,oak)
    part(0,0,-.25,1.12,1.94,.025,'7c573e')
    for i in range(6):
        x=-.40+i*.15
        part(x,1.47,0,.012,.16,.015,metal)
        part(x,.81-(.22 if 'messy' in s and i%2 else 0),0,.105,.68,.27,[teal,red,paper,dark][i%4],'ball',i*8)
    for i in range(3):book(.1+i*.07,.35+.038*i,.03,.32,.036,.24,[red,teal,dark][i])
    for sign in [-1,1]:
        opened=s.startswith('Open')
        x=sign*(.55 if opened else .28);z=.54 if opened else .28
        part(x,.02,z,.55,1.88,.028,oak,'box',90 if opened else 0)
        part(x+sign*(.027 if opened else -.20),.93,z+(.20 if opened else .026),.024,.14,.025,gold)
asset('wardrobe','Wardrobe','furniture/storage','indoor bedroom staff-quarters clothes',wardrobe,states=('Closed tidy','Open tidy','Open messy','Closed messy'),
      moving_parts={'left_door':dict(pivot=[-0.545,0,0.275],indices=[31,32]),
                    'right_door':dict(pivot=[0.545,0,0.275],indices=[33,34])})
def night(v,s):
    """One drawer over an open shelf. The top stays at 515 mm, level with the beds."""
    honey='c99257';walnut='7c573e';cream='f1eadb';deep='334d57'
    body,face,knob,top={'Wood':(oak,honey,metal,oak),'Black laminate':(dark,'4a4f54',metal,dark),
        'Glass and metal':(metal,'9cbfc1',metal,'9cbfc1'),'Honey oak':(oak,honey,oak,honey),
        'Walnut':(walnut,oak,gold,walnut),'Upholstered':(deep,teal,gold,cream)}[v]
    out=.215 if s=='Open' else 0
    # The drawer and its contents come first and move together.
    part(0,.345,.176+out,.392,.128,.022,face,'padded' if v=='Upholstered' else 'box')
    if v in ('Walnut','Upholstered','Honey oak'):part(0,.396,.195+out,.030,.030,.024,knob,'ball')
    else:part(0,.402,.194+out,.12,.014,.018,knob)
    part(0,.352,0+out,.372,.010,.330,paper)
    for x in (-.183,.183):part(x,.352,out,.010,.085,.330,paper)
    part(0,.352,-.162+out,.372,.085,.010,paper)
    part(-.07,.362,.03+out,.15,.022,.21,red);part(.10,.362,.05+out,.10,.014,.15,teal)
    # Case, shelf and legs.
    glass=v=='Glass and metal'
    if glass:
        legs(.41,.34,.49,metal)
        for z in (-.17,.17):part(0,.478,z,.41,.014,.014,metal)
        for x in (-.205,.205):part(x,.340,0,.012,.012,.34,metal)
    else:
        for x in (-.208,.208):part(x,.10,-.004,.022,.392,.352,body)
        part(0,.10,-.172,.40,.392,.014,body)
        part(0,.476,0,.40,.014,.34,body)
        part(0,.328,0,.40,.014,.34,body)
        for x,z in product((-.185,.185),(-.145,.145)):
            part(x,0,z,.038,.10,.038,knob if v=='Upholstered' else body,'round')
    part(0,.10,0,.42,.020,.345,'9cbfc1' if glass else body)
    if v=='Upholstered':
        part(0,.488,0,.448,.027,.388,cream,'padded');parts[-1]+=[.3,0,0,'marble']
        part(0,.482,0,.440,.008,.380,gold)
    else:
        part(0,.490,0,.46,.025,.40,top)
        if not glass:part(0,.483,0,.445,.008,.385,body)
asset('bedside','Bedside cabinet','furniture/storage','indoor bedroom nightstand hotel drawer bedside unit',night,
      ('Wood','Black laminate','Glass and metal','Honey oak','Walnut','Upholstered'),('Default','Open'),
      moving_parts={'drawer':dict(pivot=[0,.40,0],indices=list(range(8)))})
def pile(v,s):
    cut=v.startswith('Mens');style=v.split()[-1]
    for i in range(4):
        w={'casual':.32,'uniform':.28,'underwear':.16}[style]*(1 if cut else .86)
        c=({'casual':[teal,red,dark],'uniform':[dark,teal,paper],'underwear':[paper,red,teal]}[style])[i%3]
        part(.024*(i%2),i*.025,0,w,.045,w*.73,c,'ball',i*25)
        part(-w*.27,i*.025+.018,.028,w*.45,.024,w*.36,c,'ball',-25)
    if style=='uniform':
        for sign in [-1,1]:
            part(sign*.026,.116,-.055,.046,.012,.035,paper,'box',sign*27)
        part(.05,.113,.018,.043,.008,.045,teal)
        for i in range(3):part(0,.118,-.026+i*.023,.008,.003,.008,gold,'round')
    elif style=='underwear':
        part(0,.106,-.031,.136,.013,.019,dark)
        for sign in [-1,1]:part(sign*.040,.105,.018,.059,.011,.014,paper,'box',sign*30)
    else:
        part(.01,.113,-.009,.19,.013,.065,teal,'ball',13)
        part(.071,.120,.003,.046,.009,.042,red,'box',13)
asset('clothes_pile','Pile of clothes','props/clothing','indoor laundry bedroom',pile,[a+' '+b for a,b in product(['Mens','Womens'],['casual','uniform','underwear'])])
def bin(v,s):
    for i in range(20):
        import math
        a=i*math.tau/20
        part(.13*math.sin(a),0,.13*math.cos(a),.006 if v=="Wire mesh" else .022,.31,.007,metal if v=='Wire mesh' else oak,'box',i*18)
    part(0,0,0,.26,.014,.26,dark,'round')
    for y in ([.012,.06,.11,.16,.21,.26,.29] if v=="Wire mesh" else [i*.021+.01 for i in range(14)]):
        for i in range(20):
            a=i*math.tau/20
            part(.133*math.sin(a),y,.133*math.cos(a),.043,.007 if v=='Wire mesh' else .014,.009,metal if v=='Wire mesh' else gold,'box',i*18)
    if s=='Full':
        part(0,.014,0,.246,.25,.246,paper,'round')
        for i in range(7):part(.076*math.sin(i),.237+.010*(i%3),.075*math.cos(i),.11,.09,.095,[paper,teal,gold][i%3],'ball',i*22)
asset('wastebasket','Waste bin','furniture/storage','indoor wastebasket trash rubbish',bin,('Wire mesh','Wicker'),('Empty','Full'))
def crate(v,s,plastic=False):
    c=teal if plastic else 'bc955d'
    part(0,0,0,.49,.02,.35,c)
    for sign in [-1,1]:
        part(sign*.24,0,0,.012,.24,.35,c)
        part(0,0,sign*.17,.49,.24,.012,c)
        if not plastic and s!="Closed":part(sign*.28,.23,0,.09,.012,.34,gold)
        else:part(0,.22,sign*.176,.50,.026,.023,dark)
    if s=='Closed':
        part(0,.24,0,.50,.018,.36,c)
        part(0,.258,0,.044,.002,.36,gold if not plastic else dark)
    elif s=='Open full':
        part(0,.02,0,.46,.16,.32,paper)
        for i in range(12):
            part(-.171+(i%4)*.115,.172,-.098+(i//4)*.098,.129,.056+.009*(i%3),.115,[paper,gold,'dbccb1'][i%3],'ball',i*19)
asset('moving_box','Unpacked cardboard box','props/containers','indoor storage moving junk',crate,states=('Open full','Open empty','Closed'))
asset('plastic_tote','Plastic tote','props/containers','storage plastic junk',lambda v,s:crate(v,s,True),states=('Open full','Open empty','Closed'))
def shelves(v,s):
    legs(.77,.32,1.48,dark)
    for y in [.08,.53,.99,1.45]:
        part(0,y,0,.84,.043,.40,teal)
        if s=='Cluttered':junk(y+.043)
asset('plastic_shelves','Freestanding plastic shelves','furniture/storage','indoor shelving utility',shelves,states=('Clear','Cluttered'))
def file(v,s):
    part(0,0,-.20,.40,.64,.04,teal)
    for sign in [-1,1]:part(sign*.19,0,0,.023,.64,.44,teal)
    part(0,.62,0,.40,.025,.44,teal)
    for i in range(2):
        z=.2+(.23 if i and s=='Open' else 0)
        part(0,.025+.30*i,z,.36,.28,.025,teal)
        part(0,.18+.30*i,z+.022,.10,.025,.035,metal)
        if i and s=='Open':
            part(0,.33,.24,.35,.03,.36,dark)
            for j in range(9):part(0,.35,.1+j*.033,.33,.23+(j%3)*.018,.025,[paper,gold][j%2])
asset('filing_cabinet','Two-drawer filing cabinet','furniture/storage','indoor office filing papers',file,states=('Closed','Open'))
def small(v,s,key):
    if key in ['book','magazine']:
        h=.034 if key=='book' else .005
        book(0,0,0,.16,h,.23,red if key=='book' else teal)
        for i in range(3):part(-.014,h+.003,-.066+i*.016,.096-i*.015,.001,.007,paper)
    elif key=='camera':
        part(0,0,0,.135,.078,.049,dark)
        part(-.026,.078,0,.039,.012,.032,metal)
        part(.014,.017,.033,.062,.047,.034,metal,'ball')
        part(.014,.022,.05,.044,.038,.01,'334d57','ball')
    elif key=='water_bottle':
        for y,w,h,c in [(0,.072,.19,'99bbba'),(.065,.073,.068,teal),(.19,.05,.024,'99bbba'),(.214,.033,.026,dark)]:part(0,y,0,w,h,w,c,'round')
    elif key=='walkman':
        part(0,0,0,.078,.027,.116,'536c87')
        part(0,.027,0,.058,.002,.056,dark)
        for x in [-.016,.016]:part(x,.029,0,.018,.002,.018,paper,'round')
        for i in range(4):part(-.027+i*.016,.018,.060,.012,.01,.009,metal)
    else:
        for sign in [-1,1]:
            if key=='headphones':
                part(sign*.075,0,0,.044,.043,.063,dark,'ball')
                part(sign*.079,.021,-.053,.014,.016,.11,metal)
            else:
                part(sign*.035,0,0,.065,.012,.042,'334952','ball')
                part(sign*.064,.006,-.045,.005,.006,.09,oak)
        part(0,.021 if key=='headphones' else .006,-.103 if key=='headphones' else 0,.16 if key=='headphones' else .025,.012,.012,dark)
for key in ['magazine','book','walkman','headphones','sunglasses','water_bottle','camera']:
    asset(key,key.replace('_',' ').title(),'electronics/personal' if key in ['camera','walkman','headphones'] else 'props/personal','bedroom portable '+('electronics' if key in ['walkman','camera','headphones'] else 'personal'),lambda v,s,k=key:small(v,s,k))
def carpet(v,s,c,accent):
    part(0,-.1,0,1,.099,1,c)
    for i in range(12):
        part(0,-.001,-.48+i/12,1,.001,.012,accent)
        if c==teal:part(-.48+i/12,-.001,0,.01,.001,1,accent)
for key,c,a in [('harbour_plaid',teal,'789491'),('rust_pinstripe',red,'d19a77')]:
    asset(key,key.replace('_',' ').title(),'terrain/carpets','indoor carpet',lambda v,s:carpet(v,s,c,a),placement='surface')

def plumbing(v,s,key):
    ceramic='eee8d5'
    if key=='sink':
        part(0,0,0,.22,.77,.23,ceramic,'ball')
        w,d,h=.56,.42,.78
    elif key=='toilet':
        part(0,0,0,.29,.28,.38,ceramic,'ball')
        part(0,.36,-.24,.38,.38,.17,ceramic)
        part(.1,.742,-.24,.05,.008,.026,metal)
        part(0,.18,.018,.37,.166,.49,ceramic,'ball')
        for i in range(28):
            a=i*math.tau/28
            part(.171*math.sin(a),.334,.018+.221*math.cos(a),.071,.033,.045,ceramic,'ball',i*360/28)
        return
    part(0,h-.12,0,w-.05,.055,d-.05,ceramic)
    for sign in [-1,1]:
        part(sign*(w/2-.025),h-.13,0,.05,.13,d,ceramic)
        part(0,h-.13,sign*(d/2-.027),w-.09,.13,.055,ceramic)
    part(0,h-.064,-d*.2,.037,.003,.037,metal,'round')
    if key!='toilet':
        part(0,h,-d/2+.03,.034,.12,.034,metal,'round')
        part(0,h+.10,-d/2+.075,.035,.025,.12,metal)
        for x in [-.09,.09]:part(x,h,-d/2+.03,.038,.028,.038,metal,'round')
for key in ['sink','toilet']:
    asset(key,key.title(),'architecture/plumbing','indoor bathroom plumbing',lambda v,s,k=key:plumbing(v,s,k))

# Roll-top bath. Taps at -Z, sloping back at +Z, 740 x 1600 mm with a 470 mm rim.
# Each ring is (half width, tap end, back end, height). Panels bridge two rings.
BATH_OUTER=[(.300,-.70,.70,.055),(.334,-.752,.752,.25),(.340,-.768,.768,.446)]
BATH_INNER=[(.185,-.50,.44,.112),(.250,-.592,.585,.172),(.282,-.630,.668,.330),(.300,-.648,.742,.456)]
BATH_WATER=.365
BATH_FOAM=34

def oval_steps(count,power=2.7):
    """Shared angles for every ring, packed closer around the curved ends."""
    a,b=.30,.72
    fine=[]
    for i in range(1441):
        t=i*math.tau/1440
        c,s=math.cos(t),math.sin(t)
        fine.append((a*math.copysign(abs(c)**(2/power),c),b*math.copysign(abs(s)**(2/power),s)))
    total=[0];heading=None
    for p,q in zip(fine,fine[1:]):
        course=math.atan2(q[1]-p[1],q[0]-p[0])
        turn=0 if heading is None else abs((course-heading+math.pi)%math.tau-math.pi)
        heading=course
        total.append(total[-1]+math.dist(p,q)/3.6+turn/math.tau*1.5)
    steps=[];j=0
    for i in range(count):
        while total[j+1]<total[-1]*i/count:j+=1
        steps.append(j*math.tau/1440)
    return steps
OVAL=oval_steps(40)

def oval(ring,power=2.7):
    a,back,front,y=ring
    points=[]
    for t in OVAL:
        c,s=math.cos(t),math.sin(t)
        points.append((a*math.copysign(abs(c)**(2/power),c),y,(front+back)/2+(front-back)/2*math.copysign(abs(s)**(2/power),s)))
    return points

def aligned(shape,colour,centre,along,up,size,rough):
    """Place a primitive with local Y on up and local X as close to along as possible."""
    unit=lambda v:[n/math.hypot(*v) for n in v]
    up=unit(up)
    dot=sum(a*b for a,b in zip(along,up))
    x=unit([a-dot*b for a,b in zip(along,up)])
    side=x[0]*up[2]-x[2]*up[0]
    parts.append([shape,colour,*[round(n,4) for n in (*centre,*size)],
                  round(math.degrees(math.atan2(-x[2],x[0])),2),rough,
                  round(math.degrees(math.asin(max(-1,min(1,x[1])))),2),
                  round(math.degrees(math.atan2(side,up[1])),2)])

def shell(low,high,colour,thick,rough,only=lambda i:True):
    a,b=oval(low),oval(high)
    count=len(a)
    for i in range(count):
        if not only(i):continue
        j=(i+1)%count
        corners=[a[i],a[j],b[j],b[i]]
        centre=[sum(p[k] for p in corners)/4 for k in range(3)]
        along=[a[j][k]-a[i][k]+b[j][k]-b[i][k] for k in range(3)]
        up=[b[i][k]+b[j][k]-a[i][k]-a[j][k] for k in range(3)]
        # Rings may be offset lengthways. Square the panel to its own edge.
        lean=sum(p*q for p,q in zip(up,along))/sum(p*p for p in along)
        up=[p-lean*q for p,q in zip(up,along)]
        width=max(math.dist(a[i],a[j]),math.dist(b[i],b[j]))
        aligned('box',colour,centre,along,up,(width+.003,math.hypot(*up)/2+.004,thick),rough)

def bathtub(v,s):
    enamel='eee8d5'
    dirty=s.startswith('Dirty')
    bubbles=s.endswith('bubbles')
    full=bubbles or s.endswith('full')
    # Moving pieces come first and keep the same indices in every state.
    # Anything absent from this state is a speck inside the hollow shell.
    if full:
        part(0,BATH_WATER,.02,.612,.004,1.375,'a39d83' if dirty else '9cbfc1','round')
        parts[-1].append(.22)
    else:part(0,.075,0,.001,.001,.001,enamel)
    part(0,.09,-.688,.017,.35,.017,'9cbfc1','round')
    for x in [-.105,.105]:
        part(x,.535,-.705,.024,.026,.024,metal,'round')
        for turn in [0,90]:part(x,.545,-.705,.078,.013,.013,metal,'padded',turn+20)
        part(x,.560,-.705,.021,.006,.021,'b65349' if x<0 else '437f9b','round')
    plug=(0,.113,-.40) if full else (.19,.472,-.700)
    part(*plug,.052,.012,.052,'383c40','round')
    part(plug[0],plug[1]+.012,plug[2],.011,.020,.011,metal,'round')
    for i in range(BATH_FOAM):
        if not bubbles:
            part(0,.075,0,.001,.001,.001,enamel)
            continue
        # A sunflower spiral covers the water evenly without a visible grid.
        t=math.sqrt((i+.5)/BATH_FOAM)
        a=i*2.39996
        x,z=.232*t*math.cos(a),.02+.585*t*math.sin(a)
        size=(.24 if i%3 else .29)*(1-.28*t)
        rise=[.115,.150,.095,.135,.105][i%5]*(.55 if dirty else 1)
        if dirty and i%3==1:size*=.35
        part(x,BATH_WATER-rise*.60,z,size,rise,size*1.12,('d8d2bd','cbc5ae')[i%2] if dirty else ('f5f8f8','e8f1f4','fbfcfa')[i%3],'ball',i*47%180)
        parts[-1].append(.5)

    # Feet, enamelled shell, overflow and waste.
    for x,z in product([-1,1],repeat=2):
        part(x*.232,.0,z*.565,.066,.050,.066,metal,'ball')
        part(x*.236,.034,z*.572,.052,.10,.052,metal,'ball')
        part(x*.248,.095,z*.592,.074,.070,.074,metal,'ball')
    for low,high in zip(BATH_OUTER,BATH_OUTER[1:]):shell(low,high,enamel,.014,.30)
    for low,high in zip(BATH_INNER,BATH_INNER[1:]):shell(low,high,'f4f0e2',.012,.24)
    part(0,.050,0,.585,.030,1.38,enamel,'round')
    part(0,.092,-.03,.43,.022,1.06,'f4f0e2','round');parts[-1].append(.24)
    shell((.340,-.768,.768,.455),BATH_INNER[-1],enamel,.016,.28)
    rim=oval((.342,-.772,.772,.442))
    for a,b in zip(rim,rim[1:]+rim[:1]):
        aligned('round',enamel,[(p+q)/2 for p,q in zip(a,b)],(b[2]-a[2],0,a[0]-b[0]),[q-p for p,q in zip(a,b)],(.056,math.dist(a,b)+.004,.056),.28)
        parts.append(['ball',enamel,*[round(n,4) for n in a],.056,.056,.056,0,.28])
    part(0,.110,-.40,.066,.004,.066,metal,'round')
    if not full:part(0,.112,-.40,.038,.003,.038,'383c40','round')
    aligned('round',metal,(0,.405,-.637),(1,0,0),(0,-.14,1),(.074,.012,.074),.36)
    aligned('round',metal,(0,.405,-.630),(1,0,0),(0,-.14,1),(.026,.012,.026),.36)

    # Exposed bath filler, 125 mm above the rim.
    part(0,.462,-.705,.064,.010,.064,metal,'round')
    part(0,.470,-.705,.032,.082,.032,metal,'round')
    part(0,.540,-.705,.040,.030,.040,metal,'ball')
    aligned('round',metal,(0,.547,-.645),(1,0,0),(0,.05,1),(.027,.125,.027),.36)
    part(0,.532,-.583,.034,.032,.034,metal,'ball')
    part(0,.505,-.583,.027,.040,.027,metal,'round')
    for x in [-.105,.105]:
        part(x,.462,-.705,.048,.010,.048,metal,'round')
        part(x,.470,-.705,.028,.070,.028,metal,'round')
    aligned('round',metal,(0,.500,-.705),(0,0,-1),(1,0,0),(.022,.21,.022),.36)

    if dirty:
        # Tide line, runs down the enamel, loose hairs and a tidemark in the base.
        for level,colour,high in [(.352,'b39d70',.013),(.338,'cbbb95',.010),(.300,'d6cab0',.006)]:
            f=(level-.330)/.126 if level>.33 else (level-.172)/.158
            low,top=(BATH_INNER[2],BATH_INNER[3]) if level>.33 else (BATH_INNER[1],BATH_INNER[2])
            ring=[low[k]+(top[k]-low[k])*f for k in range(3)]
            ring=(ring[0]-.0075,ring[1]+.0075,ring[2]-.0075)
            shell((*ring,level),(*ring,level+high),colour,.004,.85,only=lambda i,k=level:(i*7+int(k*1000))%9 or k>.35)
        if not full:
            for i in range(9):
                a=i*2.4;r=math.sqrt((i+.5)/9)
                part(.13*r*math.cos(a),.1141,-.06+.36*r*math.sin(a),.05+.03*(i%4),.0006+.0002*i,.08+.04*(i%3),('d9cdb0','e2d9c2','cfc09c')[i%3],'round',i*53)
            for i in range(5):
                part(-.07+.035*i,.1165,-.33+.045*(i%3),.052,.0015,.0015,'4b3a30','box',25+i*41)
        elif not bubbles:
            # Scum gathering on the cold water.
            for i in range(7):
                a=.6+i*2.4;r=math.sqrt((i+.5)/7)
                part(.20*r*math.cos(a),BATH_WATER+.0042,.02+.50*r*math.sin(a),.05+.03*(i%3),.0008,.09+.03*(i%4),('c3bea6','b7b196')[i%2],'round',i*67)
asset('bathtub','Bathtub','architecture/plumbing','indoor bathroom plumbing bath wash relax bubbles',bathtub,
      states=('Default','Clean full','Clean bubbles','Dirty empty','Dirty full','Dirty bubbles'),
      moving_parts={'water':dict(pivot=[0,BATH_WATER,.02],indices=[0,*range(12,12+BATH_FOAM)]),
                    'stream':dict(pivot=[0,.265,-.688],indices=[1]),
                    'hot_tap':dict(pivot=[-.105,.55,-.705],indices=[2,3,4,5]),
                    'plug':dict(pivot=[0,.12,-.40],indices=[10,11])})

def sponge(v,s):
    part(0,0,0,.125,.046,.082,'e0b44f','padded');parts[-1].append(.95)
    part(0,.040,0,.121,.012,.078,'587d80','padded');parts[-1].append(.95)
    for i in range(14):
        a=i*2.4;r=math.sqrt((i+.5)/14)
        part(.052*r*math.cos(a),.0515,.031*r*math.sin(a),.007+.003*(i%3),.0016,.006,'476a6d','ball')
    for side in [-1,1]:
        for i in range(5):part(-.044+i*.022,.013+.011*(i%2),side*.0405,.009,.007,.0025,'b88d36','ball')
asset('bath_sponge','Bath sponge','props/personal','indoor bathroom bath toiletries sponge wash portable personal',sponge)

# Upholstery recipes use the same +Z front and floor pivot as the desks and bed.
def seating(key, title, seats, pitch, arm, style, palette, tags):
    frame, fabric, welt, faded = palette
    inner = seats * pitch
    width = inner + 2 * arm

    def build(variant, state):
        worn = variant == 'Tatty and worn'
        cover = faded if worn else fabric
        leather = style == 'club'
        def pad(x, y, z, w, h, d, colour, yaw=0):
            part(x,y,z,w,h,d,colour,'padded',yaw)
            parts[-1].append(.45 if leather else .91)

        # Feet, underside and front apron.
        for side, end in product([-1,1], repeat=2):
            part(side*(width/2-.09),0,end*.32,.08,.17,.09,frame)
        part(0,.14,0,width-.08,.18,.79,frame)
        pad(0,.19,.014,inner+.04,.13,.81,cover)
        for side in [-1,1]:
            x = side*(inner+arm)/2
            if style in ['slatted','reader']:
                for end in [-1,1]:
                    part(x,.16,end*.31,.055,.45,.064,frame)
                part(x,.59,0,arm,.049,.79,frame)
                if style=='slatted':
                    for k in range(4):
                        part(x,.27,-.21+k*.14,.028,.32,.036,frame)
            elif style=='club':
                pad(x,.17,0,arm,.44,.83,cover)
                pad(x,.52,.01,arm+.042,.178,.86,cover)
                for k in range(5):
                    part(x,.23+k*.061,.421,.016,.016,.01,gold,'ball')
            else:
                pad(x,.17,0,arm,.42 if style=='modular' else .50,.85,cover)
        high={'slatted':.78,'scallop':.85,'modular':.76,'club':.85,'reader':1.02}[style]
        pad(0,.32,-.315,width-.07,high-.32,.19,cover)
        for i in range(seats):
            x=(i-(seats-1)/2)*pitch
            sag=.026 if worn and i==0 else 0
            z=.095+(.024 if sag else 0)
            y=.322
            height=.132-sag
            pad(x,y,z,pitch-.014,height,.62,cover,1.8 if sag else 0)
            part(x,y+.036,z+.306,pitch-.060,.009,.009,welt)
            if style=='scallop':
                for j in range(4):
                    pad(x+(j-1.5)*pitch/4,.412,-.215,pitch/4-.006,.46-.018*abs(j-1.5),.17,cover)
            else:
                pad(x,.413,-.217,pitch-.023,high-.394,.185,cover,-3 if sag else 0)
                if style=='club':
                    for dx in [-.13,0,.13]:
                        part(x+dx,.66,-.121,.024,.026,.012,welt,'ball')
                if style=='reader':
                    for side in [-1,1]:
                        pad(side*(pitch/2-.04),.72,-.15,.113,.28,.28,cover)
            if worn and i==0:
                # Sewn repair on the flat cushion top, with contrasting thread.
                patch_x=x-.10
                part(patch_x,y+height,.115,.144,.003,.091,welt,'box',-5)
                for j in range(5):
                    part(patch_x-.052+j*.025,y+height+.003,.115+.03,.012,.002,.003,paper,'box',-12)
                for j in range(3):
                    part(x+.073+j*.025,.25+j*.009,.422,.040,.007,.006,frame,'box')
        if style=='modular':
            for i in range(1,seats):part(-inner/2+i*pitch,.15,.408,.012,.154,.009,frame)
        if worn:
            part(-width/2+.09,.065,.365,.054,.015,.006,oak)

    asset(key,title,'furniture/seating','indoor lounge seating '+tags,build,
          ('Smart' if seats==1 else 'Clean','Tatty and worn'))

seating('sofa_slatted','Slatted teak sofa · two seats',2,.65,.11,'slatted',
        ('926741','618580','adc0a3','829088'),'sofa couch loveseat wood fabric two-seater')
seating('sofa_scallop','Scallop-back loveseat · two seats',2,.62,.16,'scallop',
        ('593e36','b66a5d','d5a385','aa8175'),'sofa couch loveseat two-seater fabric')
seating('sofa_modular','Low modular sofa · three seats',3,.68,.17,'modular',
        ('403c3a','577089','8ba1ac','78818a'),'sofa couch three-seater fabric')
seating('armchair_club','Leather club armchair',1,.57,.17,'club',
        ('513a30','89523a','ba8260','9b745b'),'armchair chair leather club')
seating('armchair_reader','Wingback reading armchair',1,.57,.09,'reader',
        ('98774f','788450','c2ad79','929575'),'armchair chair fabric wingback')
