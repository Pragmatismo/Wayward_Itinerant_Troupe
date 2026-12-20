"""Original housekeeping recipes and motion tracks for reuse in Wayward and forks."""
from kit_recipe import asset, part, stem
from pathlib import Path
import random, math, json

root = Path(__file__).resolve().parents[2]
ink, teal, sun, steel, milk = '202733','137f85','ffb641','b8cccc','f5f0d8'

def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')

def litter(v,s):
    if v=='Dirty plate':
        disc(0,0,0,.26,.014,milk)
        disc(0,.014,0,.22,.004,'c6d7d0')
        for x,z,c in [(-.04,.02,'c34028'),(.025,.04,'79a143'),(.04,-.04,'e29d31')]:
            part(x,.018,z,.068,.012,.038,c,'ball',34)
        part(-.02,.022,-.05,.145,.006,.012,steel,'box',20)
    elif v in ['Pint','Wine']:
        disc(0,0,0,.071,.008,'aec6c9')
        if v=='Wine':disc(0,.008,0,.012,.073,steel)
        y=.081 if v=='Wine' else .008
        for i in range(5):
            d=.065+.004*i if v=='Pint' else .074+.016*math.sin(i)
            disc(0,y,0,d,.028 if v=='Pint' else .018,['9e7c68','78a4af','94b4ba','acc5c6','e1f8ef'][i])
            y+=.028 if v=='Pint' else .018
        disc(0,y,0,d-.011,.002,'44646b')
    elif v=='Can':
        for y,d,h,c in [(0,.061,.006,steel),(.006,.065,.1,'d03830'),(.039,.067,.019,milk),(.106,.061,.006,steel),(.112,.023,.002,ink)]:
            disc(0,y,0,d,h,c)
    elif v=='Wrapper':
        for i in range(-3,4):
            part(.021*i,.003,0,.024,.006+.004*(i%2),.071 if abs(i)<3 else .088,[sun,'b22658',milk,'d0375d'][abs(i)],'box',i*5)
    elif v=='Newspaper':
        part(0,0,0,.275,.011,.183,'e8dec2','box',8)
        part(0,.011,-.056,.23,.002,.031,'374958','box',8)
        for i in range(6):part(.005,.011,.016*i,.23,.002,.007,'817969','box',8)
    elif v=='Footprints':
        for i in range(3):
            for z,l in [(0,.112),(.122,.062)]:
                part((i%2-.5)*.16,.003,(i-1)*.27+z,.088,.004,l,'73523b','ball',(-1)**i*12)
    else:
        r=random.Random(61)
        for i in range(11):
            d=r.uniform(.034,.12) if v=='Spill' else r.uniform(.02,.056)
            part(r.uniform(-.135,.135),.002,r.uniform(-.094,.094),d,.006 if v=='Spill' else .023,d*.76,
                 r.choice(['c07036','ab5023','e59845'] if v=='Spill' else ['b65d31','a1ab40','e0b549']),'ball')

asset('leftovers','Discarded items','props/mess','litter used waste',litter,
      ['Pint','Wine','Dirty plate','Wrapper','Can','Newspaper','Footprints','Spill','Food'])

def heap(v,s):
    r=random.Random(29)
    for i in range(28):
        h=i/28
        a=i*2.4
        d=.133*(1-h)
        part(math.cos(a)*d,h*.17,math.sin(a)*d,.11,.075,.092,
             r.choice([milk,sun,teal,'ad4631','63545d',steel]),'padded',i*27)

def bag(v,s):
    part(0,0,0,.327,.404,.296,ink,'ball')
    for i in range(7):
        a=i*math.tau/7
        part(.096*math.sin(a),.067,.096*math.cos(a),.121,.355,.119,'303949','ball')
    disc(0,.378,0,.079,.042,sun)
    for x in [-.027,.027]:part(x,.416,0,.064,.06,.062,ink,'padded')

def mop(v,s):
    part(0,.006,0,.31,.035,.14,teal,'padded')
    for i in range(-9,10):part(.016*i,.001,0,.014,.021,.166,milk,'box',i)
    disc(0,.033,0,.026,1.23,steel)
    disc(0,1.18,0,.035,.135,teal)

def duster(v,s):
    disc(0,0,0,.023,.27,'ae7647')
    for i in range(6):
        a=i*math.tau/6
        part(.036*math.sin(a),.22,.036*math.cos(a),.067,.24,.067,[milk,'8b7772',ink][i%3],'ball')

def tray(v,s):
    part(0,0,0,.46,.024,.315,teal,'padded')
    for i in range(3):disc(-.084,.024+i*.017,0,.237,.017,milk)
    for z in [-.068,.068]:
        disc(.119,.024,z,.071,.129,'91b7bf')
        disc(.119,.153,z,.074,.006,'e0f4f4')
        disc(.119,.159,z,.062,.002,'546776')

def cart(v,s):
    for x in [-.196,.196]:
        for z in [-.32,.32]:
            part(x,0,z,.057,.118,.115,ink,'padded')
            disc(x,.084,z,.029,.814,steel)
        stem((x,.856,-.31),(x,.98,-.485),.016,steel)
    stem((-.208,.98,-.485),(.208,.98,-.485),.025,teal)
    for y in [.117,.52,.851]:part(0,y,0,.48,.056,.729,teal,'padded')
    for y in [.18,.24,.3,.36,.42]:part(0,y,-.14,.361,.056,.273,milk if y<.34 else '73bebe','padded')
    for i in range(4):part(0,.576+i*.06,0,.37,.058,.51,'d1e8e2' if i%2 else milk,'padded')
    part(0,.233,.408,.425,.495,.282,ink,'padded')
    part(0,.71,.405,.446,.052,.302,sun,'padded')
    for x in [-.11,.11]:
        disc(x,.907,.08,.19,.178,teal if x<0 else sun)
        disc(x,1.085,.08,.165,.003,'343946')
    disc(.12,1.085,.088,.023,.48,steel)
    disc(.12,1.48,.088,.034,.104,teal)

for key,title,recipe in [('waste_heap','Overflowing rubbish',heap),('black_bag','Black rubbish bag',bag),
        ('floor_mop','String mop',mop),('feather_duster','Feather duster',duster),
        ('dirty_tray','Used crockery tray',tray),('cleaning_cart','Housekeeping trolley',cart)]:
    asset(key,title,'props/mess' if key=='waste_heap' else 'props/housekeeping','housekeeping cleaning',recipe)

def prop(key,points,right,left):
    return dict(asset=key,variant='Default',state='Default',grip_R=right+[70,0,0],grip_L=left+[70,0,0],
                keys=[[t,'stage',x,y,z,pitch,0,0,int(right[1]>0),int(left[1]>0)] for t,x,y,z,pitch in points])

def write(key,name,tracks,props,walking=False):
    data=dict(format='wayward-motion-1',rig='wayward_adult_v1',name=name,fps=24,frames=24 if walking else 60,
              loop=walking,tracks=tracks,props=props)
    folder=root/'animations/default/prop'
    (folder/(key+'.caj')).write_text(json.dumps(data,indent=None)+'\n')

def sack(y):
    return prop('black_bag',[(0,.34,.48,.09,0),(26,.34,y,.25,0),(59,.34,.48,.09,0)],[0,0,0],[0,.429,0])

for key,angle,drop in [('pick_litter',60,.255),('clear_surface',24,.035),('empty_bin',38,.09),('clear_high',-4,0),('wash_tray',14,0),('mop_spill',19,0)]:
    def track(a):return [[0,0,0,0],[18,a,0,0],[36,a,0,0],[59,0,0,0]]
    tracks=dict(spine=track(angle*.66),chest=track(angle*.34),head=track(9))
    if drop:
        tracks['hips']=[[t,0,0,0,0,-drop*w,-drop*w*.63] for t,w in [(0,0),(18,1),(36,1),(59,0)]]
        for side in ['L','R']:
            tracks['thigh_'+side]=track(-drop*188)
            tracks['shin_'+side]=track(drop*326)
            tracks['foot_'+side]=track(-drop*138)
    if key=='mop_spill':
        props=[prop('floor_mop',[(t,x,.002,z,-14) for t,x,z in [(0,-.17,.41),(14,-.11,.75),(25,.04,.38),(38,.065,.69),(51,-.05,.4),(59,-.17,.41)]],
                    [0,1.035,0],[0,1.245,0])]
    elif key=='wash_tray':
        props=[prop('dirty_tray',[(0,0,.94,.35,0),(25,0,1.025,.465,0),(40,0,.96,.443,15),(59,0,.94,.35,0)],[-.19,.024,0],[.19,.024,0])]
    else:
        tracks['upper_arm_R']=[[0,0,0,0],[20,-38 if drop else -115,0,2],[31,-46 if drop else -120,0,3],[48,-31,-18,12],[59,0,0,0]]
        tracks['forearm_R']=[[0,-5,0,0],[30,-12,0,0],[45,-77,0,0],[59,-5,0,0]]
        props=[sack(.48-drop)]
    write(key,key.replace('_',' ').title(),tracks,props)
walk=json.loads((root/'animations/default/basic/walk.caj').read_text())['tracks']
for key,hands in [('cleaning_cart',[[-.18,.98,-.485],[.18,.98,-.485]]),('dirty_tray',[[-.19,.024,0],[.19,.024,0]]),
                  ('black_bag',[[0,0,0],[0,.43,0]]),('floor_mop',[[0,.87,0],[0,0,0]])]:
    x,y,z={'cleaning_cart':(0,0,.885),'dirty_tray':(0,.96,.35),'black_bag':(.34,.48,.094),'floor_mop':(-.35,.098,.2)}[key]
    write('carry_'+key,'Walk with '+key.replace('_',' '),walk,[prop(key,[(0,x,y,z,0)],*hands)],True)

# Servers use the same reach with a tray in the left hand instead of a sack.
for key in ['pick_litter','clear_high','clear_surface']:
    data=json.loads((root/f'animations/default/prop/{key}.caj').read_text())
    tool=prop('dirty_tray',[(0,.32,.91,.295,0),(27,.34,.665 if key=='pick_litter' else .91,.32,0),
                            (59,.32,.91,.295,0)],[0,0,0],[0,.024,0])
    write('tray_'+key,'Tray · '+data['name'],data['tracks'],[tool])
