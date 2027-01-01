"""A snake, and how it holds itself.

The body is a row of joints that are not hung from one another, because runtime/animals/serpent.gd lays
them along wherever the head has been. So a clip has no joints in it, only what the front of it is doing:
how high the head is, how far it is drawn back into an S, and what the tongue and the jaw are up to.
"""
import json
import math
import sys
import numpy as np
from animal_kit import Animal,OUT,mix,noise,rgb,step

LONG=2.30                     # from behind the head to the tip of the tail
N=23                          # joints
GAP=LONG/(N-1)
NECK=-.052                    # where the first one is
def thick(u):
    """How big round it is, this share of the way along."""
    return (.0225+.030*min(1,u/.34)**.9)*(1 if u<.45 else 1-.93*((u-.45)/.55)**1.55)
def net(u,f,w,c):
    """Diamonds down the back, each with a light middle, in a dark net with white in the corners."""
    a=np.abs(((u/.205)%1)*2-1);b=np.abs(f)/1.9;d=a+b-1;o=np.tile(rgb(c['base']),(len(u),1));o=mix(o,rgb(c['light']),step(-.28,-.46,d));o=mix(o,rgb(c['gold']),step(.20,.05,np.abs(d)+.06*w));o=mix(o,rgb(c['dark']),step(.145,.085,np.abs(d)+.05*w))
    o=mix(o,rgb(c['spot']),step(.22,.12,np.hypot(a-.04,(b-1.06)*1.1)));return o
def bands(u,f,w,c):
    t=((u+.004*w)/.20)%1;o=np.tile(rgb(c['base']),(len(u),1));o=mix(o,rgb(c['dark']),step(.50,.52,t));o=mix(o,rgb(c['light']),step(.64,.66,t)*step(.86,.84,t));return o
def leaf(u,f,w,c):
    o=np.tile(rgb(c['base']),(len(u),1));o=mix(o,rgb(c['light']),step(1.7,2.3,np.abs(f)+.2*w));dash=step(.35,.6,np.sin(u*62)+.5*w)*step(.30,.16,np.abs(f));return mix(o,rgb(c['spot']),dash)
def rug(u,f,w,c):
    o=np.tile(rgb(c['base']),(len(u),1));k=np.sin(u*36+.8*np.sin(u*11))*np.cos(f*1.5)+.55*w;return mix(o,rgb(c['dark']),np.maximum(step(.10,.28,k),step(.12,.0,np.abs(k+.35))))

def body():
    a=Animal('snake')
    a.bone('head',None,0,.030,0);a.bone('jaw','head',0,.024,.012);a.bone('tongue','head',0,.0235,.050)
    z=[NECK-GAP*i for i in range(N)];r=[thick(i/(N-1)) for i in range(N)]
    for i in range(N):a.bone('b%d'%i,None,0,r[i],z[i])
    # A flat, broad head, widest at the back where the cheeks are.
    a.ball('head',(0,.032,-.018),(.036,.020,.036),tag='head',k=.02);a.both(a.ball,'head',(.020,.030,-.012),(.022,.017,.030),tag='head',k=.016);a.ball('head',(0,.0315,.026),(.0235,.0145,.036),tag='head',k=.02);a.ball('head',(0,.031,-.046),(.025,.019,.030),tag='head',k=.02)
    a.both(a.ball,'head',(.017,.040,.016),(.009,.007,.015),tag='brow',k=.010);a.ball('jaw',(0,.0205,.018),(.0215,.0085,.040),tag='jaw',k=.012)
    for s in (1,-1):
        a.eye('head',np.array((s*.0225,.0365,.022)),.0078,(s*1,.10,.55),'eyes','slit',size=1.0);a.tube('head',(s*.008,.036,.0565),(s*.0095,.0365,.0600),.0022,.0014,'pit',6)
    a.tube('tongue',(0,.0235,.050),(0,.0225,.084),.0021,.0016,'tongue',5)
    for s in (1,-1):a.tube('tongue',(0,.0225,.083),(s*.0075,.0245,.104),.0015,.0006,'tongue',5)
    # The rest of it is one long loft, with its colours worked out on the skin.
    K,M=190,20;p=[];n=[];U=[];F=[];w={'b%d'%i:[] for i in range(N)}
    for i in range(K+1):
        u=i/K;at=NECK+.020-(LONG+.020)*u;q=thick(u);j=np.clip((NECK-at)/GAP,0,N-1.0001);b=int(j);t=j-b
        for k in range(M):
            f=(k/M)*math.tau-math.pi;y=math.cos(f)*(1 if math.cos(f)>0 else .84);x=math.sin(f)*1.04
            p.append((x*q,thick(max(0,min(1,(NECK-at)/LONG)))+y*q,at));n.append((x,y,0));U.append(u*LONG);F.append(f)
            for m in range(N):w['b%d'%m].append((1-t) if m==b else t if m==b+1 else 0)
    f=[t for i in range(K) for k in range(M) for t in ([i*M+k,i*M+(k+1)%M,(i+1)*M+k],[i*M+(k+1)%M,(i+1)*M+(k+1)%M,(i+1)*M+k])]
    p=np.array(p);U=np.array(U);F=np.array(F);soft=noise(p,70,5);fine=np.sin(U*820)*np.cos(F*M*1.0)
    def skin(c):
        o=globals()[c['kind']](U,F,soft,c);o=mix(o,rgb(c['belly']),step(2.25,2.62,np.abs(F)));return o*(1+.045*fine[:,None])
    a.add({k:np.array(v) for k,v in w.items()},p,n,Animal.facing(p,n,f),skin,shine=.42)
    def paint(p,n,tag,c):
        x,y,z=p.T;w=noise(p,110,3);o=np.tile(rgb(c['head']),(len(p),1));o=mix(o,rgb(c['belly']),step(.0285,.0235,y));o[tag=='jaw']=rgb(c['belly']);o=mix(o,rgb(c['mark']),step(.0042,.0022,np.abs(x))*(y>.036)*(tag!='jaw'));o=mix(o,rgb(c['mark']),step(.0035,.0018,np.abs(y-.0335-.10*(z-.022)))*(np.abs(x)>.012)*(z<.030)*(tag!='jaw'));return o*(1+.05*w[:,None])
    a.save({'Reticulated python':dict(kind='net',base='a9803f',light='c9a765',gold='e0b73f',dark='241c17',spot='f2ead6',belly='efe2bd',head='c89a48',mark='2a211a',eyes='e88a2a',pit='2a1e16',tongue='2b2630'),
        'Green tree python':dict(kind='leaf',base='4fae43',light='d9d84e',spot='f4f4e4',belly='eaea84',head='54b548',mark='3d9238',eyes='e9dc8a',pit='2c5a28',tongue='22242a'),
        'Milk snake':dict(kind='bands',base='cf3b2a',dark='1f1b1d',light='f5ead2',belly='f3e3c6',head='c9382a',mark='1f1b1d',eyes='c9482e',pit='1f1b1d',tongue='c8332a'),
        'Albino python':dict(kind='net',base='f7eed9',light='fbf6ea',gold='f6dc76',dark='f0bd4a',spot='fffdf6',belly='fffaf0',head='f8e6a8',mark='f0bd4a',eyes='d6424a',pit='d79a8c',tongue='ef8f96'),
        'Carpet python':dict(kind='rug',base='d8c04a',dark='262319',belly='f0e6b0',head='cdb646',mark='262319',eyes='e2c46a',pit='262319',tongue='2a2a34')},paint,.0036,.0075)

def motion():
    clips={}
    def clip(name,frames,keys,loop=True,**extra):
        """keys: (frame, head up in metres, drawn back in degrees, side to side in metres, nod, tongue 0 to 1, jaw in degrees)"""
        clips[name]=dict(frames=frames,loop=loop,**extra,tracks={'front':[[f,*[round(v,3) for v in k]] for f,*k in keys]})
    def licks(frames,at,make):
        """Out, two waggles and in, at each of these frames."""
        rows={0:0,frames-1:0}
        for f in at:rows.update({f:0,f+2:1,f+4:.6,f+6:1,f+8:.6,f+10:1,f+13:0})
        return [(f,*make(f),rows[f],0) for f in sorted(rows)]
    T=math.tau
    clip('stand',168,licks(168,(20,70,118),lambda f:(.060+.008*math.sin(f/168*T),10,.014*math.sin(f/168*T*2),4)))
    clip('walk',60,licks(60,(18,),lambda f:(.022,0,0,0)),pace=.5);clip('run',36,licks(36,(8,),lambda f:(.030,0,0,-2)),pace=1.0)
    clip('lie',200,licks(200,(30,140),lambda f:(.004,0,0,2)));clip('sleep',200,[(0,0,0,0,6,0,0),(100,.002,0,0,6,0,0)])
    clip('sit',216,licks(216,(24,88,150),lambda f:(.085+.012*math.sin(f/216*T*2),16,.020*math.sin(f/216*T),8)))
    clip('taste',96,licks(96,(6,26,46,68),lambda f:(.110+.020*math.sin(f/96*T),12,.030*math.sin(f/96*T*2),10)))
    clip('look_out',144,licks(144,(14,54,100),lambda f:(.300+.016*math.sin(f/144*T*2),26,.036*math.sin(f/144*T),12)))
    clip('hiss',40,[(0,.33,46,-.02,2,0,22),(8,.35,50,.0,0,0,46),(20,.34,52,.022,0,0,38),(30,.35,48,0,2,0,48)],says=[2])
    clip('rear',16,[(0,.20,20,0,6,0,0),(8,.34,46,0,0,0,18),(15,.34,62,0,-4,0,34)],loop=False,says=[3])
    clip('strike',12,[(0,.33,62,0,-4,0,40),(3,.26,20,0,-10,0,76),(7,.12,0,0,-6,0,70),(11,.06,0,0,0,0,8)],loop=False)
    # Round something. It only ever wanted to be warm.
    clip('hug',90,licks(90,(8,30,52,70),lambda f:(.0,0,.012*math.sin(f/90*T*2),14)))
    clip('eat',60,[(0,.04,6,0,20,0,0),(12,.04,6,0,20,0,42),(20,.05,8,.006,8,0,60),(30,.05,8,-.006,8,0,34),(40,.06,8,0,-10,0,6)]);clip('leap',16,[(0,.06,8,0,0,0,0),(15,.06,8,0,0,0,0)],loop=False)
    (OUT/'motions'/'snake.json').write_text(json.dumps(clips)+'\n');print('snake',len(clips),'clips')

if __name__=='__main__':
    if 'moves' not in sys.argv:body()
    motion()
