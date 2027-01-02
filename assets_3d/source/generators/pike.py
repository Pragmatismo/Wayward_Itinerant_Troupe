"""The pike. A metre and a quarter of it, mostly mouth, and older than the jetty.

0 is the middle of it. It is seven joints in a row, so a bend starts at one end and goes out at the other.
runtime/animals/lurker.gd does the steering, and keeps it under the water until it has made up its mind.
"""
import json
import math
import sys
import numpy as np
from animal_kit import Animal,OUT,mix,noise,rgb,step
from animal_motion import Rig

SPINE=[('head',.30),('front',.14),('mid',-.06),('back',-.26),('stem',-.42),('tail',-.54)]
def body():
    a=Animal('pike');a.soft=.016;a.join=.03
    a.bone('root',None,0,0,.04);a.bone('front','root',0,0,.14);a.bone('head','front',0,.006,.27);a.bone('jaw','head',0,-.018,.33);a.bone('mid','root',0,0,-.06);a.bone('back','mid',0,0,-.26);a.bone('stem','back',0,.004,-.42);a.bone('tail','stem',0,.004,-.54)
    a.pair('fin','front',.045,-.055,.16,False)
    F=(.74,1.06,1)
    a.cone('front',(0,0,.26),(0,0,.06),.078,.100,k=.05,flat=F);a.cone('mid',(0,0,.06),(0,0,-.18),.100,.096,k=.05,flat=F);a.cone('back',(0,0,-.18),(0,.002,-.38),.096,.060,k=.05,flat=F);a.cone('stem',(0,.002,-.38),(0,.004,-.54),.060,.034,k=.04,flat=F)
    # A duck's bill, with teeth in.
    a.cone('head',(0,.010,.26),(0,.012,.44),.070,.040,tag='head',k=.04,flat=(.86,.80,1));a.ball('head',(0,.008,.50),(.040,.018,.070),tag='head',k=.04);a.both(a.ball,'head',(.034,.034,.335),(.016,.014,.030),tag='head',k=.02)
    a.cone('jaw',(0,-.030,.30),(0,-.022,.50),.044,.026,group='jaw',tag='jaw',k=.03,flat=(.95,.62,1));a.ball('jaw',(0,-.018,.535),(.030,.014,.034),group='jaw',tag='jaw',k=.03)
    a.cut((0,-.0095,.375),(0,-.0065,.62),.0075,.0085,flat=(7,1,1))
    for s in (1,-1):
        a.eye('head',np.array((s*.046,.040,.350)),.0155,(s*1,.25,.35),'eyes','round',size=.9)
        for i in range(8):
            z=.40+i*.021;x=.036-.0016*i;a.tube('head',(s*x,.000,z),(s*x*.92,-.022,z+.004),.0036,.0006,'teeth',5,shine=.5)
            if i%2==0:a.tube('jaw',(s*(x-.005),-.014,z+.008),(s*(x-.007),.014,z+.010),.0042,.0006,'teeth',5,shine=.5)
    def plate(bone,rows,c):
        """A fin. rows are the front and the back of it, root to tip."""
        p=[v for r in rows for v in r];f=[t for i in range(len(rows)-1) for t in ([2*i,2*i+1,2*i+2],[2*i+1,2*i+3,2*i+2])];n=np.cross(np.array(p[1])-p[0],np.array(p[2])-p[0]);n=n/np.linalg.norm(n);a.add(bone,p,[n]*len(p),Animal.facing(p,[n]*len(p),f),c,double=True)
    plate('back',[((0,.085,-.24),(0,.060,-.40)),((0,.140,-.29),(0,.110,-.44)),((0,.165,-.345),(0,.138,-.47))],'fins');plate('back',[((0,-.085,-.27),(0,-.055,-.41)),((0,-.130,-.32),(0,-.105,-.45)),((0,-.148,-.37),(0,-.128,-.475))],'fins')
    plate('tail',[((0,.030,-.52),(0,.004,-.56)),((0,.095,-.62),(0,.020,-.61)),((0,.145,-.735),(0,.088,-.690))],'fins');plate('tail',[((0,-.024,-.52),(0,.004,-.56)),((0,-.088,-.62),(0,-.012,-.61)),((0,-.138,-.735),(0,-.080,-.690))],'fins')
    for s,q in ((1,'L'),(-1,'R')):
        plate('fin_'+q,[((s*.050,-.052,.18),(s*.052,-.058,.135)),((s*.110,-.090,.150),(s*.098,-.088,.095)),((s*.142,-.108,.110),(s*.122,-.102,.070))],'fins');plate('mid',[((s*.040,-.085,-.06),(s*.040,-.085,-.11)),((s*.080,-.125,-.095),(s*.070,-.122,-.15))],'fins')
    def paint(p,n,tag,c):
        x,y,z=p.T;w=noise(p,30,3);up=step(-.070,.030,y+.012*w);o=mix(np.tile(rgb(c['belly']),(len(p),1)),rgb(c['side']),up);o=mix(o,rgb(c['back']),step(.028,.075,y+.012*w))
        # Pale spots in rows, which is how they come.
        row=np.round(y/.030);sp=np.hypot((((z+.016*(row%2))/.038)%1-.5)*.038/.010,(y/.030-row)*.030/.0062);o=mix(o,rgb(c['spot']),step(1.15,.75,sp+.25*noise(p,160,7))*step(-.062,-.045,y)*(z<.26)*.9)
        o=mix(o,rgb(c['back']),((tag=='head')&(y>.012))*.55);o[(tag=='jaw')&(y<-.022)]=rgb(c['belly']);o[(z>.37)&(np.abs(y+.008)<.0085)&(np.abs(n[:,1])>.55)]=rgb('d98a86');return o*(1+.05*noise(p,140,8)[:,None])
    a.save({'Old green':dict(back='39482a',side='66743a',spot='cfcf8c',belly='ece7c6',fins='a8683a',eyes='e6c23a',teeth='fbf8ea'),'Muddy':dict(back='463a28',side='7a6a44',spot='d8caa0',belly='eae0c6',fins='8a5a3a',eyes='e6b23a',teeth='fbf8ea')},paint,.0095,.020)

def moves():
    r=Rig('pike');T=math.tau
    def P(t=0,a=1.,jaw=0,move=(0,0,0),pitch=0,roll=0,fin=0,bow=0,gape=0):
        """t is how far through a wriggle, a how big a one. bow is all of it bent one way."""
        w=lambda i,k:k*a*math.sin(t*T-i*.95)+bow*(1,1.2,1.4,1.5,1.2)[i]
        q=dict(root=(pitch,-3*a*math.sin(t*T+.6),roll),front=(0,-4*a*math.sin(t*T+.5)-bow*.8,0),head=(-gape,-3*a*math.sin(t*T+.9)-bow*.6,0),jaw=(jaw,0,0),mid=(0,w(0,5),0),back=(0,w(1,9),0),stem=(0,w(2,14),0),tail=(0,w(3,20),0),fin_L=(0,0,fin+10*math.sin(t*T)),fin_R=(0,0,-fin+10*math.sin(t*T)))
        return r.start(q,move).snap()
    def cycle(name,frames,a,pace=0,n=8,**k):r.clip(name,frames,[(i*frames/n,P(i/n,a,**k)) for i in range(n)]+[(frames-1,P((frames-1)/frames,a,**k))],pace=pace)
    cycle('stand',96,.28,fin=14);cycle('walk',44,.8,.55);cycle('run',18,1.25,2.6)
    # Drawn up like a spring, and then not.
    r.clip('coil',14,[(0,P(0,.3)),(8,P(0,0,bow=26,jaw=8)),(13,P(0,0,bow=30,jaw=12))],loop=False)
    r.clip('snap',26,[(0,P(0,0,bow=28,jaw=14)),(3,P(0,0,bow=-10,jaw=52,gape=16,pitch=-16)),(7,P(.3,1.3,jaw=50,gape=16,pitch=-40,move=(0,.10,.05))),(9,P(.5,1.4,jaw=2,pitch=-46,move=(0,.14,.06))),(16,P(.1,1.6,jaw=6,pitch=-6,roll=40,move=(0,.08,0))),(25,P(0,.5,pitch=10))],loop=False)
    r.save()
def species():
    d={'name':'Pike','plural':'Pike','about':'Lives at the bottom of the deep part. Anything that splashes is probably lunch, and it has never been wrong enough to stop.','body':'pike','family':'fish','vary':6,'size':1.12,'walk':.38,'run':2.9,'jumps':.3,'nearest':9.,'indoors':False,'stroke':False,'nuisance':0,'habitat':[],'cross':'walk','group':[1,1],'visits':0,'stay':[30,90],'hours':[0,1440],'steals':[],'eats':[],'cute':4,'majestic':38,'scary':82,'timid':0,'friendly':0,'mischief':70,'tall':.5,
       'lurks':{'what':['macaque'],'deep':.9,'under':.62,'sees':17.,'notices':1.1,'quickens':1.5,'turns':2.6,'snaps':.95,'waits':7.,'full':13.,'shove':3.2,'up':7.4,'bumps':7.5,'nips':[16.,38.]},
       'habits':{'stand':20},'names':['The Bishop','Old Enoch','Her Majesty','Mister Teeth','The Rates'],'calls':{'hello':['…'],'happy':['…!'],'cross':['!'],'fed':['Glop.']},'fond':['It looked at me as if I was a STARTER.'],'shown_as':'a pike','sticker':'fish'}
    (OUT/'pike.json').write_text(json.dumps(d,ensure_ascii=False,indent='\t')+'\n')
if __name__=='__main__':
    species()
    if 'moves' not in sys.argv[1:]:body()
    moves()
