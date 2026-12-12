"""Metre-scale furniture recipes. Positions are X, base height, Z (+Z faces room)."""
import json
import base64
import io
import math
from PIL import Image, ImageDraw
from pathlib import Path
from itertools import product
root=Path(__file__).resolve().parents[2]/'library'
oak='aa784e'; dark='383c40'; metal='a3aba8'; paper='e9dfc5'; teal='587d80'; red='af6959'; gold='cba667'
parts=[]
def part(x,y,z,w,h,d,c,shape='box',yaw=0):
    parts.append([shape,c,*[round(n,5) for n in (x,y+h/2,z,w,h,d,yaw)]])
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
def thumbnail(recipe):
    """Orthographic icon of the default state, using the same authored primitives."""
    faces=[]
    for shape,c,x,y,z,w,h,d,yaw,*_ in recipe:
        a=math.radians(yaw)
        def point(i,j,k):
            xx=x+i*w*math.cos(a)+k*d*math.sin(a)
            zz=z-i*w*math.sin(a)+k*d*math.cos(a)
            yy=y+j*h
            return (xx*.84-zz*.54,-yy*.9+(xx*.54+zz*.84)*.43,xx*.54+zz*.84+yy*.48)
        if shape in ['box','padded']:
            rings=[[point(i,j,k) for i,k in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]] for j in [-.5,.5]]
        else:
            rings=[]
            for level in (range(7) if shape=='ball' else [0,6]):
                angle=math.pi*level/6
                radius=.5*math.sin(angle) if shape=='ball' else .5
                rings.append([point(radius*math.cos(i*math.tau/12),-.5*math.cos(angle),radius*math.sin(i*math.tau/12)) for i in range(12)])
        rgb=bytes.fromhex(c)
        def face(vertices,light):
            faces.append((sum(v[2] for v in vertices)/len(vertices),vertices,tuple(min(255,int(n*light)) for n in rgb)))
        face(rings[-1],1.10)
        for bottom,top in zip(rings,rings[1:]):
            for i in range(len(top)):
                face([bottom[i-1],bottom[i],top[i],top[i-1]],.76+.17*math.cos(i*math.tau/len(top)))
    pts=[p for _,poly,_ in faces for p in poly]
    xs,ys=zip(*[(p[0],p[1]) for p in pts])
    scale=112/max(max(xs)-min(xs),max(ys)-min(ys))
    image=Image.new('RGBA',(128,128))
    draw=ImageDraw.Draw(image)
    for _,poly,col in sorted(faces,key=lambda f:f[0]):
        draw.polygon([(64+(x-(max(xs)+min(xs))/2)*scale,64+(y-(max(ys)+min(ys))/2)*scale) for x,y,_ in poly],fill=col)
    out=io.BytesIO()
    image.resize((40,40),Image.Resampling.LANCZOS).save(out,format='PNG')
    return base64.b64encode(out.getvalue()).decode()

def asset(key,title,category,tags,make,variants=('Default',),states=('Default',),placement='object'):
    folder=root/category
    folder.mkdir(parents=True,exist_ok=True)
    data=dict(id=key,title=title,category=category,tags=tags.split(),placement=placement,variants={})
    for variant in variants:
        data['variants'][variant]={}
        for state in states:
            parts.clear()
            make(variant,state)
            data['variants'][variant][state]=parts.copy()
    data['icons']={v:thumbnail(next(iter(states.values()))) for v,states in data['variants'].items()}
    (folder/(key+'.kit')).write_text(json.dumps(data,separators=(',',':'))+'\n')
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
asset('wardrobe','Wardrobe','furniture/storage','indoor bedroom staff-quarters clothes',wardrobe,states=('Closed tidy','Open tidy','Open messy','Closed messy'))
def night(v,s):
    c={'Wood':oak,'Black laminate':dark,'Glass and metal':'9cbfc1'}[v]
    legs(.39,.32,.49,metal if v=='Glass and metal' else c)
    part(0,.49,0,.46,.025,.40,c)
    part(0,.10,0,.42,.023,.35,c)
    if v!='Glass and metal':
        part(0,.32,0,.43,.16,.36,c)
        part(0,.38,.19,.11,.018,.022,metal)
asset('bedside','Bedside cabinet','furniture/storage','indoor bedroom nightstand',night,('Wood','Black laminate','Glass and metal'))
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
    else:
        w,d,h=.74,1.6,.47
    part(0,h-.12,0,w-.05,.055,d-.05,ceramic)
    for sign in [-1,1]:
        part(sign*(w/2-.025),h-(h if key=='bathtub' else .13),0,.05,h if key=='bathtub' else .13,d,ceramic)
        part(0,h-(h if key=='bathtub' else .13),sign*(d/2-.027),w-.09,h if key=='bathtub' else .13,.055,ceramic)
    part(0,h-.064,-d*.2,.037,.003,.037,metal,'round')
    if key!='toilet':
        part(0,h,-d/2+.03,.034,.12,.034,metal,'round')
        part(0,h+.10,-d/2+.075,.035,.025,.12,metal)
        for x in [-.09,.09]:part(x,h,-d/2+.03,.038,.028,.038,metal,'round')
for key in ['sink','toilet','bathtub']:
    asset(key,key.title(),'architecture/plumbing','indoor bathroom plumbing',lambda v,s,k=key:plumbing(v,s,k))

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
