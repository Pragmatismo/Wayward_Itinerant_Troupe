"""Things people bring to lessons and events, and how they are held.
Juggling balls, bagpipes, a rolled yoga mat, a microphone and question cards.
Original work for Wayward and forks. Run from anywhere: python3 source/generators/lessons.py"""
import json
import math
from pathlib import Path
from kit_recipe import asset, part, parts, place, stem, turned

ROOT=Path(__file__).resolve().parents[2]
CLIPS=ROOT/'animations/default/prop'
WOOD='4a2c22'; IVORY='e8dcc0'; DARK='23272d'; STEEL='a7adac'

# --- Props -------------------------------------------------------------------

BALLS={'Red':('b23a34','e9c46a'),'Yellow':('e0a72e','7d3b36'),'Blue':('2c6e8f','e8dcc0')}
def ball(v='Red',s='Default'):
    a,b=BALLS[v]
    part(0,-.034,0,.068,.068,.068,a,'ball')
    # A stitched band round the middle and a patch at each pole.
    part(0,-.0085,0,.0692,.017,.0692,b,'round')
    for y in(-.0352,.0282):part(0,y,0,.026,.007,.026,b,'round')

def pipes(v='Red',s='Default'):
    """Worn on the chest: origin on the breastbone, +X towards the player's left arm."""
    cloth,line,fringe=dict(Red=('7e2430','d8b45a','2b4a3a'),Green=('28503f','c9a24a','7e2430'))[v]
    bx,by,bz=.215,-.115,-.02
    first=len(parts)
    part(0,-.115,0,.165,.235,.36,cloth,'ball')
    for z in(-.085,-.012,.062):
        r=math.sqrt(1-(z/.18)**2);part(0,-.004-.1175*r,z,.166*r,.235*r,.010,line,'ball')
    for y in(-.052,.028):
        r=math.sqrt(1-(y/.1175)**2);part(0,y-.004,0,.166*r,.008,.361*r,fringe,'ball')
    place(first,(bx,by,bz),turned(-14,-12,8))
    # Blowpipe to the lips, chanter down the front, three drones over the shoulder.
    def pipe(a,b,r,rings=()):
        stem(a,b,r,WOOD)
        for t,w in rings:
            p=[a[i]+(b[i]-a[i])*t for i in range(3)];q=[a[i]+(b[i]-a[i])*(t+w) for i in range(3)]
            stem(p,q,r*1.42,IVORY)
    pipe((bx-.03,by+.09,bz+.10),(.012,.222,.012),.0105,((.02,.09),(.80,.05)))
    pipe((bx-.07,by-.05,bz+.16),(.035,-.445,.215),.0125,((0,.07),(.95,.05)))
    for x,dx,h,back in((.02,.055,.79,-.20),(.045,.115,.58,-.17),(-.01,-.005,.56,-.19)):
        a=(bx+x*.6,by+.085,bz-.055);b=(bx+dx,by+h,bz+back)
        pipe(a,b,.0125,((0,.06),(.42,.05),(.90,.045)))
        m=[a[i]+(b[i]-a[i])*.93 for i in range(3)];stem(m,b,.022,WOOD)
    # A cord keeps the drones together.
    stem((bx+.035,by+.46,bz-.165),(bx+.095,by+.45,bz-.155),.006,line);stem((bx-.005,by+.45,bz-.165),(bx+.035,by+.46,bz-.165),.006,line)

MAT={'Teal':('477e86','89d9ca'),'Plum':('74486b','d9a9c6'),'Ochre':('a8742f','f0cf8c')}
def rolled(v='Teal',s='Default'):
    a,b=MAT[v]
    parts.append(['round',a,0,0,0,.125,.64,.125,0,.9,0,0])
    for y in(-.321,.321):
        for r in(.098,.066,.034):parts.append(['round',b if r in(.098,.034) else a,0,y+(.002-.0*r)*(1 if y>0 else -1)*(1+(.1-r)*12),0,r,.004,r,0,.9,0,0])
    for y in(-.17,.17):parts.append(['round',DARK,0,y,0,.1285,.016,.1285,0,.8,0,0])

def microphone(v='Default',s='Default'):
    parts.append(['round',DARK,0,.075,0,.030,.15,.030,0,.5,0,0]);parts.append(['round',STEEL,0,.152,0,.044,.010,.044,0,.3,0,0])
    part(0,.150,0,.050,.054,.050,'7d8482','ball');parts.append(['round',STEEL,0,.178,0,.0515,.004,.0515,0,.3,0,0])
    parts.append(['round','b23a34',0,.112,0,.0312,.010,.0312,0,.5,0,0])

def cards(v='Default',s='Default'):
    for i,(z,t) in enumerate(((0,-3),(.0022,2),(.0044,0))):
        part(.002*i,-.05,z,.150,.100,.0015,IVORY if i<2 else 'fbf5e6');parts[-1].extend([.8,t])
    for y in(.026,.010,-.006,-.022):part(.004-(.02 if y<-.01 else 0),y,.0054,.118-(.04 if y<-.01 else 0),.0035,.0006,'55606b')

if __name__=='__main__':
    asset('juggling_ball','Juggling ball','props/sports','juggling ball lesson show circus toy',ball,variants=tuple(BALLS),
        uses={'Red':[['juggle_one','One ball, hand to hand'],['juggle_drop','Drop it']]},grip=[0,0,0,0,0,0],pick_up='small')
    asset('bagpipes','Bagpipes','props/music','bagpipes music instrument pipes lesson loud',pipes,variants=('Red','Green'),
        uses={v:[['bagpipe_play','Play the bagpipes'],['bagpipe_squeak','Get a note out of it']] for v in('Red','Green')},grip=[.215,-.05,-.02,0,0,0],pick_up='armful')
    asset('yoga_mat_rolled','Rolled yoga mat','props/sports','yoga mat rolled exercise gym lesson',rolled,variants=tuple(MAT),grip=[0,0,-.05,0,0,0],pick_up='small')
    asset('microphone','Microphone','props/music','microphone stage quiz speech singing music',microphone,uses={'Default':[['mic_speak','Say a few words'],['mic_tap','Is this on?']]},grip=[0,.07,0,0,0,0],pick_up='small')
    asset('question_cards','Question cards','props/music','quiz cards questions paper stage',cards,grip=[0,-.03,0,0,0,0],pick_up='small')

# --- Moves -------------------------------------------------------------------

def save(name,title,frames,loop,tracks,props=()):
    def rnd(rows):return [[round(v,4) if isinstance(v,float) else v for v in r] for r in rows]
    data=dict(format='wayward-motion-1',rig='wayward_adult_v1',name=title,fps=24,frames=frames,loop=loop,tracks={k:rnd(v) for k,v in tracks.items()})
    if props:data['props']=[dict(p,keys=rnd(p['keys'])) for p in props]
    lines=['{']
    for k in('format','rig','name','fps','frames','loop'):lines.append('  %s: %s,'%(json.dumps(k),json.dumps(data[k])))
    lines.append('  "tracks": {');lines.append(',\n'.join('    %s: %s'%(json.dumps(k),json.dumps(v)) for k,v in data['tracks'].items()));lines.append('  }'+(',' if props else ''))
    if props:lines.append('  "props": [\n'+',\n'.join('    '+json.dumps(p) for p in data['props'])+'\n  ]')
    lines.append('}')
    (CLIPS/(name+'.caj')).write_text('\n'.join(lines)+'\n')

def held(kind,variant,keys,grip_r,grip_l=None):
    return dict(asset=kind,variant=variant,state='Default',grip_R=grip_r,grip_L=grip_l or grip_r,keys=keys)

STAND={'thigh_L':[[0,-5,0,-3]],'thigh_R':[[0,-5,0,3]],'shin_L':[[0,10,0,0]],'shin_R':[[0,10,0,0]],'foot_L':[[0,-5,6,3]],'foot_R':[[0,-5,-6,-3]]}
PALM_UP=dict(R=[0,-.052,0,0,0,-90],L=[0,-.052,0,0,0,90])

def cascade(count,beat=8,loops=1):
    """Throws alternate hands every beat. A ball is held for a bit over one beat and is in the
    air for the rest of three. Character left is +X. Returns prop keys for each ball."""
    cycle=beat*6;hold=beat*1.35;out=[]
    def spot(hand,t):
        # Catch on the outside, dip, throw from the inside.
        side=1 if hand=='L' else -1
        x=.27-.13*t;y=1.05-.075*math.sin(math.pi*t)
        return side*x,y,.335
    for n in range(count):
        rows=[]
        for f in range(0,cycle*loops,2):
            u=(f+n*beat*2)%cycle;leg=0 if u<beat*3 else 1;w=u-leg*beat*3
            hand='R' if leg==0 else 'L';other='L' if leg==0 else 'R'
            if w<=hold:
                x,y,z=spot(hand,w/hold)
                ease=min(1,(w+1.5)/2.5,(hold-w+1.5)/2.5)
                rows.append([f,'stage',x,y,z,0,0,0,ease if hand=='R' else 0,ease if hand=='L' else 0])
            else:
                a,b=spot(hand,1),spot(other,0);air=beat*3-hold;t=(w-hold)/air
                high=9.8*(air/24)**2/8
                rows.append([f,'stage',a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t+4*high*t*(1-t),.335+.05*math.sin(math.pi*t),0,0,0,0,0])
        out.append(rows)
    return cycle*loops,out

def juggling():
    arms={'upper_arm_R':[[0,-10,0,9]],'upper_arm_L':[[0,-10,0,-9]],'forearm_R':[[0,-78,8,0]],'forearm_L':[[0,-78,-8,0]]}
    for name,title,n,beat in(('juggle_one','One ball',1,9),('juggle_two','Two balls',2,9),('juggle_three','Three balls',3,8)):
        frames,balls=cascade(n,beat)
        sway=[[0,-10,0,0],[frames//4,-12,5,0],[frames//2,-10,0,0],[3*frames//4,-12,-5,0]]
        save(name,title,frames,True,dict(STAND,**arms,head=sway,chest=[[0,2,2,0],[frames//2,2,-2,0]],hips=[[0,0,0,0,.008,-.006,0],[frames//2,0,0,0,-.008,-.006,0]]),
            [held('juggling_ball',v,rows,PALM_UP['R'],PALM_UP['L']) for v,rows in zip(BALLS,balls)])
    # Up it goes, both hands close on nothing, and off it bounces.
    rows=[]
    for f in range(0,95,2):
        if f<14:rows.append([f,'stage',-.2,1.03-.08*math.sin(math.pi*f/14),.335,0,0,0,1,0])
        else:
            t=(f-14)/24;y=1.03+3.9*t-4.9*t*t;z=.335+.22*t
            if y<.034:
                # First bounce, second bounce, then a roll.
                land=(3.9+math.sqrt(3.9**2+4*4.9*.996))/9.8;s=t-land
                for v in(1.9,.95):
                    if s*9.8/2<=v:break
                    s-=v*2/9.8
                else:v=0
                y=.034+max(0,v*s-4.9*s*s)
            rows.append([f,'stage',-.2+.05*t,y,min(z+.10*t*t,1.45),f*9 % 360-180 if f%360 else 0,0,0,0,0])
    tr=dict(STAND);tr.update(head=[[0,-6,0,0],[18,-24,0,0],[34,-20,0,0],[46,24,0,0],[70,30,0,4],[94,14,0,0]],
        chest=[[0,2,0,0],[30,-4,0,0],[46,12,0,0],[74,9,0,0],[94,2,0,0]],
        upper_arm_R=[[0,-10,0,9],[26,-48,0,4],[34,-52,0,-4],[48,-16,0,10],[72,-6,0,14],[94,3,0,6]],upper_arm_L=[[0,-10,0,-9],[26,-48,0,-4],[34,-52,0,4],[48,-16,0,-10],[72,-6,0,-14],[94,3,0,-6]],
        forearm_R=[[0,-78,8,0],[26,-86,0,0],[34,-70,24,0],[48,-46,0,0],[72,-52,-30,0],[94,-10,0,0]],forearm_L=[[0,-78,-8,0],[26,-86,0,0],[34,-70,-24,0],[48,-46,0,0],[72,-52,30,0],[94,-10,0,0]])
    save('juggle_drop','Drop it',95,False,tr,[held('juggling_ball','Red',rows,PALM_UP['R'],PALM_UP['L'])])

def bagpipes():
    # Hands on the chanter, left above right, knuckles out.
    left=[.120,-.235,.165,-12,150,8];right=[.070,-.345,.190,-12,-150,-8]
    def worn(rows):return [held('bagpipes','Red',rows,right,left)]
    squeeze=[[0,-16,0,-26],[14,-18,0,-20],[28,-16,0,-26],[42,-18,0,-20]]
    body=dict(STAND);body.update(head=[[0,2,6,0],[28,-2,4,3]],chest=[[0,-3,-3,0],[28,-1,-4,0]],upper_arm_L=squeeze,forearm_L=[[0,-60,0,0]],upper_arm_R=[[0,-22,0,6]],forearm_R=[[0,-70,20,0]],
        hips=[[0,0,-2,0,.010,-.006,0],[28,0,-2,0,-.010,-.006,0]],foot_R=[[0,-5,-6,-3],[7,-24,-6,-3],[14,-5,-6,-3],[21,-24,-6,-3],[28,-5,-6,-3],[35,-24,-6,-3],[42,-5,-6,-3],[49,-24,-6,-3]])
    save('bagpipe_play','Play the bagpipes',56,True,body,worn([[0,'chest',0,0,0,0,0,0,1,1],[14,'chest',.004,.006,0,0,0,2,1,1],[28,'chest',0,0,0,0,0,0,1,1],[42,'chest',.004,.006,0,0,0,2,1,1]]))
    body=dict(STAND);body.update(head=[[0,2,6,0],[14,-14,4,0],[30,12,6,0],[44,18,8,0],[62,-8,-12,6],[80,8,14,-4],[95,2,6,0]],chest=[[0,-3,-3,0],[14,-11,-3,0],[30,10,-3,0],[44,15,-3,0],[62,0,0,0],[95,-3,-3,0]],
        upper_arm_L=[[0,-16,0,-26],[14,-14,0,-34],[30,-18,0,-14],[62,-16,0,-28],[95,-16,0,-26]],forearm_L=[[0,-60,0,0]],upper_arm_R=[[0,-22,0,6]],forearm_R=[[0,-70,20,0]])
    save('bagpipe_squeak','Get a note out of it',96,False,body,worn([[0,'chest',0,0,0,0,0,0,1,1],[30,'chest',0,0,0,4,0,5,1,1],[62,'chest',0,0,0,0,0,-3,1,1],[95,'chest',0,0,0,0,0,0,1,1]]))

def carrying():
    # The usual walk with a mat tucked under the right arm.
    walk=json.loads((ROOT/'animations/default/basic/walk.caj').read_text());tr={k:v for k,v in walk['tracks'].items() if k not in('upper_arm_R','forearm_R','hand_R')}
    tr.update(upper_arm_R=[[0,14,0,16],[12,10,0,16]],forearm_R=[[0,-72,16,0]],hand_R=[[0,0,0,0]])
    keys=[[0,'hip_R',-.085,.185,.03,82,8,0,0,0]]
    save('carry_yoga_mat','Carry a rolled mat',walk['frames'],True,tr,[held('yoga_mat_rolled','Teal',keys,[0,.10,-.062,0,0,0])])

def speaking():
    mic=[held('microphone','Default',[[0,'mouth',0,-.105,.085,-38,0,0,1,0],[60,'mouth',0,-.110,.090,-36,2,0,1,0]],[0,.055,0,0,20,0]),
        held('question_cards','Default',[[0,'chest',.135,-.135,.165,-38,-14,0,0,1],[60,'chest',.135,-.128,.17,-40,-14,0,0,1]],[0,-.03,0,0,0,0],[.055,-.055,.006,0,170,0])]
    body=dict(STAND);body.update(head=[[0,4,-4,0],[20,14,-8,0],[44,-2,4,0],[70,2,10,0],[96,-2,-10,0]],chest=[[0,1,-2,0],[60,1,3,0]],hips=[[0,0,0,0,.006,-.006,0],[60,0,0,0,-.006,-.006,0]],
        upper_arm_R=[[0,-34,0,8]],forearm_R=[[0,-110,-20,0]],upper_arm_L=[[0,-14,0,-8]],forearm_L=[[0,-82,14,0]])
    save('mic_speak','Say a few words',120,True,body,mic)
    tap=[held('microphone','Default',[[0,'chest',-.03,.02,.22,-10,0,0,1,0]],[0,.055,0,0,20,0])]
    body=dict(STAND);body.update(head=[[0,10,0,0],[20,16,4,0],[54,-4,0,0],[71,0,0,0]],chest=[[0,3,0,0]],upper_arm_R=[[0,-34,0,8]],forearm_R=[[0,-90,-20,0]],
        upper_arm_L=[[0,-20,0,-8],[8,-44,0,-2],[60,-44,0,-2],[71,4,0,-6]],forearm_L=[[0,-60,20,0],[8,-88,34,0]]+[[14+i*6,-88+(9 if i%2 else 0),34+(7 if i%2 else 0),0] for i in range(6)]+[[60,-80,30,0],[71,-10,0,0]])
    save('mic_tap','Is this on?',72,False,body,tap)

if __name__=='__main__':
    juggling();bagpipes();carrying();speaking()
