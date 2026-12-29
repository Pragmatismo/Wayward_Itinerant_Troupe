"""Food and drink in people's hands: carrying it level, handing half of it over, having it
standing up together, and putting what is left in the bin.

activity_sharing is for two people facing each other. carry_* and hold_* replace the walk and
the wait of anybody with a plate, a pint or a can. They have a prop for each hand, and the
second only shows when there are two to carry. throw_away works with whatever is in the hand.
"""
import json
import math
from pose_kit import HIP,ROOT,node,pair,pair_edge,pose,stand,tracks,write

def read(path):return json.loads((ROOT/'animations/default'/path).read_text())
def first(asset):
    kit=json.loads(next(ROOT.glob('library/props/**/%s.kit'%asset)).read_text())
    v=list(kit['variants'])[0]
    return v,list(kit['variants'][v])[0]

# How the right hand takes hold of each, in the item's own metres. The left is its mirror image.
GRIP={'plated_meal':[-.115,.012,-.03,70,0,0],'beer_pint':[-.036,.075,0,75,0,0],'drink_can':[-.034,.055,0,75,0,0],'snack':[-.02,.05,0,75,0,0],'island_beer':[-.034,.09,0,75,0,0],'island_spirits':[-.036,.1,0,75,0,0]}
FULL=list(GRIP)
def flip(g):return [-g[0],g[1],g[2],g[3],-g[4],-g[5]]
def item(asset,keys):
    v,s=first(asset)
    return {'asset':asset,'variant':v,'state':s,'grip_R':GRIP[asset],'grip_L':flip(GRIP[asset]),'keys':keys}
def at(f,x,y,z,right=1,left=0,pitch=0):return [f,'stage',x,y,z,pitch,0,0,right,left]
AWAY=[0,-9,0,0,0,0,0,0]
def away(f):return [f,'stage',*AWAY]

# In front of them and to the side, clear of the hips.
HELD={'plated_meal':(.17,.98,.33),'beer_pint':(.19,.95,.30),'drink_can':(.17,.98,.29),'snack':(.16,.97,.29),'island_beer':(.17,.95,.30),'island_spirits':(.17,.94,.30)}

def carrying():
    for asset in ('plated_meal','beer_pint','drink_can'):
        x,y,z=HELD[asset]
        for key,base in (('carry_','walk'),('hold_','idle')):
            d=read('basic/%s.caj'%base)
            d['name']={'carry_':'Walk with ','hold_':'Wait with '}[key]+asset.replace('_',' ')
            d['props']=[item(asset,[at(0,-x,y,z)]),item(asset,[at(0,x,y,z,0,1)])]
            (ROOT/('animations/default/prop/%s%s.caj'%(key,asset))).write_text(json.dumps(d)+'\n')

GAP=.94
S=([0,0,0,0],[0,0,GAP,180])
def person(side,right=None,left=None,**k):
    """right and left are where each hand is, to their own left, up and forward."""
    z=0 if side=='a' else GAP;s=1 if side=='a' else -1
    h={n:(p[0]*s,p[1],z+p[2]*s) for n,p in (('R',right),('L',left)) if p}
    return pose([0,HIP-.012,z],0 if side=='a' else 180,feet={'L':(.095*s,0,z),'R':(-.095*s,0,z)},hands=h or None,**k)

def sharing():
    start=(stand(0,0,0),stand(0,GAP,180))
    nodes={'standing':pair(S,[(0,*start)],frames=96)}
    A={}
    for asset in FULL:
        x,y,z=HELD[asset]
        near=(-x,y-.04,z-.09);give=(-.05,y+.02,.40);take=(.02,y+.02,.40)
        keys=[(14,person('a',near,(x,y-.04,z-.09),head=(4,0,0)),person('b',None,head=(6,0,0))),
              (30,person('a',give,(x,y-.04,z-.09),head=(9,0,0),spine=4),person('b',take,head=(12,0,0),spine=3)),
              (38,person('a',give,(x,y-.04,z-.09),head=(3,0,0),spine=4),person('b',take,head=(3,0,0),spine=3)),
              (54,person('a',None,(x,y-.04,z-.09),head=(1,0,4)),person('b',near,head=(2,0,-4))),
              (70,person('a',None,(x,y-.04,z-.09),head=(2,0,0)),person('b',near,head=(6,0,2)))]
        mid=(0,y+.06,GAP/2)
        first_=[at(0,-x,y,z),at(14,-x,y+.02,z),at(30,*mid),at(37,*mid),away(38)]
        second=[away(0),away(37),at(38,*mid),at(54,-x,y,z),at(72,-x,y,z)]
        A['pass_'+asset]=pair_edge(S,'Here you are','standing','standing',73,keys,start,
            props={'guest':[item(asset,first_),item(asset,[at(0,x,y,z,0,1),at(72,x,y,z,0,1)])],'partner':[item(asset,second)]})
    # A mouthful each, turn about, and a word in between. The way to the mouth is the one
    # everybody uses for a pint or a biscuit, so it fits any height.
    pint=read('prop/beer_pint.caj')['props'][0];sip=read('object/bar_table.caj')['actions']['sip']['props']['guest'][0]
    bottle=read('prop/beer_bottle.caj')['props'][0]
    bite=read('object/restaurant_chair.caj')['actions']['eat']['props']['guest'][0]
    label={'plated_meal':'Eat standing up','snack':'Share a snack','drink_can':'Have a drink','beer_pint':'Have a pint','island_beer':'Have a beer','island_spirits':'Share a bottle'}
    for asset in FULL:
        x,y,z=HELD[asset]
        source={'beer_pint':pint,'drink_can':pint,'snack':bite,'island_beer':bottle,'island_spirits':bottle}.get(asset)
        shorter={'drink_can':.035,'island_spirits':-.06}.get(asset,0)
        def path(shift):
            """Held in front until it is their turn, twice over."""
            if not source:return [at(0,-.02,y,z),at(239,-.02,y,z)]
            # A can is shorter than a glass, so it goes up a little further.
            keys=[[r[0],r[1],r[2],r[3]+shorter*math.cos(math.radians(r[5])),r[4]+shorter*math.sin(math.radians(r[5])),*r[5:8],1,0] for r in source['keys']]
            if asset=='snack':keys[0][2:5]=keys[-1][2:5]=[-.20,-.46,.20]
            rest=keys[0];rows=[[0,*rest[1:]]]
            for i in range(2):rows+=[[12+shift+i*96+r[0],*r[1:]] for r in keys]
            return rows+[[239,*rest[1:]]]
        def body(side,shift):
            lean=3 if side=='a' else -3
            out=[]
            for i in range(2):
                f=12+shift+i*96
                if source:
                    nod=-10 if asset!='snack' else 8
                    out+=[(f,person(side,None,head=(5,0,lean))),(f+30,person(side,None,head=(nod,0,0))),(f+48,person(side,None,head=(nod,0,0))),(f+76,person(side,None,head=(2,0,-lean)))]
                else:
                    fork=(-.08,y+.06,z-.10);up=(-.01,1.40,.17);low=(-x,y+.05,z)
                    out+=[(f,person(side,low,fork,head=(9,0,lean))),(f+24,person(side,low,up,head=(8,0,0))),(f+36,person(side,low,up,head=(7,0,0))),(f+60,person(side,low,fork,head=(2,0,-lean)))]
            return out
        # Each keeps their own time.
        roles={}
        for who,slot,keys,s in (('guest',S[0],body('a',0),start[0]),('partner',S[1],body('b',46),start[1])):
            t=tracks(slot,[(0,s)]+keys)
            roles[who]={j:[r for r in rows if r[0]>0] for j,rows in t.items()}
        def held(shift):
            one=item(asset,path(shift))
            if source:
                v=sip if asset in ('beer_pint','drink_can') else source
                one['grip_R']=list(v['grip_R']);one['grip_L']=list(v['grip_L'])
                if asset=='drink_can':one['grip_R'][1]-=.02
            return [one]
        A['have_'+asset]={'label':label[asset],'from':'standing','to':'standing','frames':240,'roles':roles,'repeat_seconds':[9,22],'loop_start':10,'loop_end':230,
            'props':{'guest':held(0),'partner':held(46)}}
    return {'format':'wayward-interaction-1','asset':'activity_sharing','roles':['guest','partner'],'slots':{'here':{'guest':S[0],'partner':S[1]}},'occupancy':'exclusive','start':'standing','story':True,'variants':{},
        'personal_space':{'radius':.42},'nodes':nodes,'actions':A}

def binned():
    """Over the bin, let go, and dust off the fingers."""
    keys=[(0,stand(0,0,0)),(12,person('a',(-.12,1.02,.30),head=(10,0,0),spine=4)),(22,person('a',(-.03,1.00,.48),head=(18,0,0),spine=9)),(30,person('a',(-.03,1.02,.47),head=(18,0,0),spine=8)),(42,person('a',(-.10,.98,.26),(.10,.98,.26),head=(6,0,0))),(56,stand(0,0,0))]
    t=node([0,0,0,0],keys)['roles']['guest']
    t.pop('root',None)
    v,s=first('plated_meal')
    prop={'asset':'plated_meal','variant':v,'state':s,'grip_R':GRIP['plated_meal'],'grip_L':flip(GRIP['plated_meal']),'as_held':True,'own_grip':True,
        'keys':[at(0,-.17,.98,.33),at(12,-.10,1.05,.40),at(20,.02,1.02,.58),at(23,.02,1.0,.60),at(24,.02,1.0,.60,0),[30,'stage',.02,.62,.62,-60,0,0,0,0],away(31),away(59)]}
    d={'format':'wayward-motion-1','rig':'wayward_adult_v1','name':'Put it in the bin','fps':24,'frames':60,'loop':False,'tracks':t,'props':[prop]}
    (ROOT/'animations/default/prop/throw_away.caj').write_text(json.dumps(d)+'\n')

if __name__=='__main__':
    carrying();binned()
    d=sharing();write('animations/default/object/activity_sharing.caj',d)
