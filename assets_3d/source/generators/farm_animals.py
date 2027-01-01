"""A horse, a cow, a sheep and a collie, and how they move.

The first three are big enough to sit on. Their joints have the cat's names, but the front knee goes
the other way, the neck is in two pieces so that it can reach the grass, and the tail hangs.
"""
import math
import sys
import numpy as np
from animal_kit import Animal,mix,noise,rgb,step
from animal_motion import Four,S,gait,stride,turn

T=math.tau
def patches(p,s,seed,at,edge=.10,size=None):
    """Where the big spots are, 0 to 1."""
    return step(at-edge,at+edge,noise(p if size is None else p*np.array(size),s,seed))

def legs(a,front,back,hoof,toes='hoof',cloven=False):
    """Hooves on the ends of everything. front and back are where the fetlocks are."""
    for bone,(x,y,z) in (('paw',front),('toe',back)):
        for s,m in (('L',1),('R',-1)):
            if not cloven:a.tube(bone+'_'+s,(x*m,hoof[0]*1.25,z+hoof[1]*.62),(x*m,.004,z+hoof[1]*.95),hoof[1]*.86,hoof[1]*1.12,toes,12,(1,1.06),.35)
            else:
                for d in (-1,1):a.tube(bone+'_'+s,(x*m+d*hoof[1]*.42,hoof[0]*1.2,z+hoof[1]*.55),(x*m+d*hoof[1]*.5,.003,z+hoof[1]*.95),hoof[1]*.52,hoof[1]*.62,toes,9,(1,1.5),.35)

def face(a,nostril,mouth,r):
    for s in (1,-1):
        x,y,z=nostril;a.tube('head',(s*x,y,z),(s*(x+r*.45),y+r*.1,z+r*.25),r*.72,r*.50,'nose',8,(.7,1),.1)
        q=[(s*p[0],p[1],p[2]) for p in mouth]
        for u,v in zip(q,q[1:]):a.tube('head',u,v,r*.16,r*.16,'nose',4,cap=False)

# --------------------------------------------------------------------------------------------- a horse
def horse():
    a=Animal('horse');a.soft=.022;a.join=.07
    a.bone('root',None,0,0,0);a.bone('hips','root',0,1.14,-.50);a.bone('spine','hips',0,1.16,-.12);a.bone('chest','spine',0,1.14,.26)
    a.bone('neck','chest',0,1.18,.46);a.bone('crest','neck',0,1.46,.68);a.bone('head','crest',0,1.76,.86);a.bone('jaw','head',0,1.66,.95);a.pair('ear','head',.058,1.865,.855,False)
    a.pair('arm','chest',.155,.92,.40,False);a.pair('fore','arm',.160,.50,.42);a.pair('paw','fore',.160,.13,.42)
    a.pair('thigh','hips',.150,1.00,-.52,False);a.pair('shin','thigh',.172,.76,-.41);a.pair('hock','shin',.170,.50,-.64);a.pair('toe','hock',.168,.13,-.59)
    Q=[(1.27,-.785),(1.17,-.895),(1.01,-.945),(.85,-.965),(.69,-.970),(.50,-.965)]
    for i in range(5):a.bone('tail%d'%(i+1),'tail%d'%i if i else 'hips',0,*Q[i])
    # A barrel with a good deal of hay in it.
    f=(.90,1,1)
    a.cone('hips',(0,1.085,-.50),(0,1.060,-.12),.300,.318,k=.12,flat=f);a.cone('spine',(0,1.060,-.12),(0,1.070,.24),.318,.300,k=.12,flat=f);a.cone('chest',(0,1.070,.24),(0,1.100,.44),.300,.245,k=.12,flat=f)
    a.both(a.ball,'hips',(.115,1.10,-.62),(.160,.225,.205),tag='body',k=.12);a.ball('chest',(0,1.00,.54),(.185,.205,.150),k=.12);a.ball('chest',(0,1.30,.30),(.095,.105,.20),k=.12)
    a.cone('neck',(0,1.15,.42),(0,1.47,.690),.225,.160,tag='neck',flat=(.66,1,1),k=.11);a.cone('crest',(0,1.45,.675),(0,1.745,.870),.160,.118,tag='neck',flat=(.68,1,1),k=.10)
    a.ball('head',(0,1.755,.925),(.092,.112,.118),tag='head',k=.06);a.both(a.ball,'head',(.044,1.665,.935),(.048,.098,.088),tag='head',k=.05)
    a.cone('head',(0,1.735,.965),(0,1.480,1.195),.094,.066,tag='face',flat=(.86,1,1),k=.05);a.ball('head',(0,1.455,1.212),(.074,.066,.070),tag='muzzle',k=.05)
    a.cone('jaw',(0,1.600,1.000),(0,1.418,1.160),.048,.041,tag='muzzle',k=.035)
    a.both(a.cone,'ear',(.057,1.850,.860),(.078,1.985,.875),.036,.009,flat=(1,1,.62),group='ear',k=.02)
    for s in (1,-1):a.cut((s*.0610,1.875,.892),(s*.0770,1.955,.890),.020,.006,flat=(1,1,.6),k=.008)
    L=dict(group='fore',k=.05);a.both(a.cone,'arm',(.140,.98,.40),(.160,.52,.42),.130,.064,**L);a.both(a.ball,'fore',(.160,.495,.425),(.062,.075,.064),**L);a.both(a.cone,'fore',(.160,.49,.42),(.160,.15,.42),.053,.044,**L)
    a.both(a.ball,'paw',(.160,.125,.420),(.055,.052,.058),tag='sock',**L);a.both(a.cone,'paw',(.160,.120,.420),(.160,.060,.446),.050,.060,tag='sock',**L);a.both(a.cone,'paw',(.160,.150,.392),(.160,.056,.392),.036,.055,tag='sock',**L)
    L=dict(group='hind',k=.06);a.both(a.cone,'thigh',(.120,1.06,-.56),(.168,.75,-.44),.205,.108,**L);a.both(a.cone,'shin',(.170,.76,-.43),(.170,.50,-.635),.100,.057,**L);a.both(a.cone,'hock',(.170,.52,-.650),(.168,.15,-.592),.056,.045,**L)
    a.both(a.ball,'toe',(.168,.125,-.590),(.056,.052,.058),tag='sock',**L);a.both(a.cone,'toe',(.168,.120,-.590),(.168,.060,-.564),.050,.060,tag='sock',**L);a.both(a.cone,'toe',(.168,.150,-.620),(.168,.056,-.620),.036,.055,tag='sock',**L)
    legs(a,(.160,.13,.400),(.168,.13,-.610),(.058,.062))
    # Mane, all to one side, and a fringe.
    for i in range(11):
        t=i/10;b='neck' if t<.45 else 'crest';o=np.array((0,1.335+.50*t,.34+.49*t+.035*math.sin(t*3.1)));n=np.array((0,.70,-.72));top=o+n*.055
        a.cone(b,top,top+np.array((.105+.02*(i%2),-.150-.030*((i*7)%3),-.030)),.050,.022,group='mane',tag='mane',flat=(.72,1,1),k=.035)
    a.cone('head',(0,1.900,.845),(.014,1.765,1.030),.040,.014,group='mane',tag='mane',k=.03);a.ball('head',(0,1.885,.830),(.040,.036,.060),group='mane',tag='mane',k=.04)
    R=(.052,.070,.082,.080,.064,.022)
    for i in range(5):a.cone('tail%d'%(i+1),(0,*Q[i]),(0,*Q[i+1]),R[i],R[i+1],group='tail',k=.05)
    for s in (1,-1):a.eye('head',np.array((s*.0800,1.742,.992)),.0290,(s*1,.06,.62),'eyes','round',size=.95)
    face(a,(.036,1.474,1.262),[(.006,1.412,1.262),(.040,1.405,1.232),(.058,1.425,1.180)],.020)
    def paint(p,n,tag,c):
        x,y,z=p.T;w=noise(p,11,3);o=np.tile(rgb(c['base']),(len(p),1));is_=lambda *t:np.isin(tag,t);leg=is_('fore','hind','sock');hair=is_('mane','tail')
        if 'dapple' in c:o=mix(o,rgb(c['dapple']),step(.05,.55,noise(p,26,8))*step(.55,.95,y)*.8);o=mix(o,rgb(c['base']),is_('head','face','muzzle')*1.)
        o=mix(o,o*.82,step(1.02,.80,y)*(~leg)*.7)
        if 'points' in c:o=mix(o,rgb(c['points']),leg*step(.66,.46,y+.03*w));o=mix(o,rgb(c['points']),is_('ear')*step(1.90,1.96,y)*.8)
        if 'patch' in c:
            k=patches(p+np.array((.3,0,.1)),4.6,c.get('seed',5),.10,.05);o=mix(o,rgb(c['patch']),k*(~is_('head','face','muzzle','ear')));o=mix(o,rgb(c['patch']),leg*step(.62,.54,y+.02*w))
        o=mix(o,rgb(c['mouth']),is_('muzzle')*step(1.53,1.45,y+.01*w)*.85)
        white=rgb(c.get('white','f6f1e6'))
        if c.get('blaze',0):o=mix(o,white,is_('head','face','muzzle')*step(c['blaze']+.008,c['blaze']-.006,np.abs(x)+.06*np.maximum(y-1.72,0)+.004*w)*step(.94,.98,z+.25*(y-1.6))*step(1.84,1.80,y))
        if c.get('socks',0):o=mix(o,white,(leg)*step(c['socks']+.03,c['socks']-.02,y+.02*w))
        m=rgb(c['mane'])*(1+.16*noise(p*np.array((3,1,1)),40,2)[:,None]);o=np.where(hair[:,None],m,o)
        return o*(1+.035*noise(p,60,8)[:,None])
    k=dict(eyes='2a1710',nose='2b2224',hoof='4a3d38')
    a.save({'Bay':dict(base='95572e',points='2c2120',mane='2a1f1e',mouth='4b3029',blaze=.026,socks=.20,**k),
        'Chestnut':dict(base='b5632f',mane='e9c98b',mouth='a8705a',blaze=.046,socks=.44,**{**k,'hoof':'b79a78'}),
        'Grey':dict(base='d9d8d5',dapple='a9adb3',mane='f2efe8',mouth='5d5b60',**k),
        'Piebald':dict(base='5a3a2a',patch='f3ecdf',mane='efe5d4',mouth='d9a796',blaze=.060,socks=.52,**{**k,'hoof':'b79a78'}),
        'Palomino':dict(base='dfac5c',mane='fbf2dc',mouth='9a7156',blaze=.030,socks=.34,**k)},paint,.019,.040)

# --------------------------------------------------------------------------------------------- a cow
def cow():
    a=Animal('cow');a.soft=.022;a.join=.07
    a.bone('root',None,0,0,0);a.bone('hips','root',0,1.08,-.58);a.bone('spine','hips',0,1.08,-.14);a.bone('chest','spine',0,1.06,.30)
    a.bone('neck','chest',0,1.10,.58);a.bone('crest','neck',0,1.20,.80);a.bone('head','crest',0,1.30,1.03);a.bone('jaw','head',0,1.16,1.11);a.pair('ear','head',.100,1.325,1.035,False)
    a.pair('arm','chest',.180,.80,.44,False);a.pair('fore','arm',.180,.44,.455);a.pair('paw','fore',.178,.12,.45)
    a.pair('thigh','hips',.170,.92,-.58,False);a.pair('shin','thigh',.195,.68,-.47);a.pair('hock','shin',.190,.45,-.70);a.pair('toe','hock',.186,.12,-.66)
    Q=[(1.28,-.880),(1.12,-.945),(.92,-.965),(.74,-.970),(.60,-.970),(.42,-.965)]
    for i in range(5):a.bone('tail%d'%(i+1),'tail%d'%i if i else 'hips',0,*Q[i])
    # A sofa. The back is as good as flat.
    f=(.94,1,1)
    a.cone('hips',(0,.985,-.60),(0,.935,-.14),.330,.370,k=.14,flat=f);a.cone('spine',(0,.935,-.14),(0,.960,.30),.370,.335,k=.14,flat=f);a.cone('chest',(0,.960,.30),(0,.985,.52),.335,.250,k=.14,flat=f)
    a.both(a.ball,'hips',(.155,1.180,-.66),(.105,.095,.130),tag='body',k=.12);a.both(a.ball,'hips',(.13,1.00,-.76),(.140,.215,.145),tag='body',k=.12);a.ball('hips',(0,1.20,-.82),(.075,.075,.085),k=.10);a.ball('chest',(0,1.20,.34),(.120,.110,.22),k=.12);a.ball('chest',(0,.80,.58),(.120,.150,.120),k=.12)
    a.ball('hips',(0,.610,-.46),(.195,.165,.190),tag='udder',k=.05)
    for x in (-1,1):
        for z in (-1,1):a.cone('hips',(x*.082,.490,-.46+z*.075),(x*.092,.400,-.46+z*.080),.027,.019,tag='udder',k=.02)
    a.cone('neck',(0,1.03,.52),(0,1.165,.815),.215,.165,tag='neck',flat=(.72,1,1),k=.11);a.cone('crest',(0,1.165,.800),(0,1.265,1.000),.165,.125,tag='neck',flat=(.76,1,1),k=.10);a.ball('neck',(0,.90,.66),(.045,.120,.110),tag='neck',k=.10)
    a.ball('head',(0,1.290,1.060),(.120,.108,.110),tag='head',k=.06);a.ball('head',(0,1.385,1.035),(.070,.040,.055),tag='poll',k=.05)
    a.cone('head',(0,1.265,1.090),(0,1.020,1.240),.112,.088,tag='face',flat=(.96,1,1),k=.06);a.ball('head',(0,.985,1.255),(.102,.072,.082),tag='muzzle',k=.05);a.cone('jaw',(0,1.120,1.095),(0,.950,1.210),.060,.058,tag='muzzle',k=.04)
    a.both(a.cone,'ear',(.105,1.325,1.035),(.270,1.300,1.015),.030,.022,flat=(1,1.5,.62),group='ear',k=.025)
    for s in (1,-1):a.cut((s*.150,1.318,1.058),(s*.245,1.303,1.038),.022,.014,flat=(1,1.4,.6),k=.01)
    L=dict(group='fore',k=.05);a.both(a.cone,'arm',(.165,.88,.44),(.180,.46,.455),.130,.068,**L);a.both(a.ball,'fore',(.180,.440,.460),(.066,.072,.066),**L);a.both(a.cone,'fore',(.180,.44,.455),(.178,.13,.45),.056,.047,**L);a.both(a.ball,'paw',(.178,.105,.455),(.060,.058,.064),**L)
    L=dict(group='hind',k=.06);a.both(a.cone,'thigh',(.145,1.00,-.64),(.190,.68,-.50),.190,.110,**L);a.both(a.cone,'shin',(.192,.69,-.49),(.190,.45,-.695),.100,.060,**L);a.both(a.cone,'hock',(.190,.47,-.705),(.186,.13,-.662),.060,.049,**L);a.both(a.ball,'toe',(.186,.105,-.655),(.060,.058,.064),**L)
    legs(a,(.178,.12,.435),(.186,.12,-.675),(.056,.066),cloven=True)
    R=(.046,.030,.024,.022,.046,.050)
    for i in range(5):a.cone('tail%d'%(i+1),(0,*Q[i]),(0,*Q[i+1]),R[i],R[i+1] if i<4 else .018,group='tail',tag='tuft' if i>=4 else 'tail',k=.03)
    # Horns like handlebars, ear tags, and a bell on a strap.
    for s in (1,-1):
        h=[(s*.085,1.385,1.035),(s*.150,1.415,1.045),(s*.190,1.465,1.060),(s*.190,1.520,1.070)];r=(.028,.023,.017,.006)
        for i in range(3):a.tube('head',h[i],h[i+1],r[i],r[i+1],'horn',9,cap=i==2,shine=.4)
        a.tube('ear_L' if s>0 else 'ear_R',(s*.222,1.272,1.054),(s*.222,1.212,1.060),.021,.021,'tag',4,(1,.20),.2)
        a.eye('head',np.array((s*.1060,1.272,1.132)),.0320,(s*1,.06,.72),'eyes','round',size=.95)
    N=22;p=[];n=[]
    for i in range(N):
        t=i/N*T;c=np.array((.158*math.cos(t),1.075+.212*math.sin(t)*.92,.742-.212*math.sin(t)*.42))
        for d in (-1,1):p.append(c+np.array((0,.42,.90))*d*.024);n.append((math.cos(t),math.sin(t),0))
    a.add({'neck':.6,'crest':.4},p,n,Animal.facing(p,n,[q for i in range(N) for u in [(i*2,i*2+1,((i+1)%N)*2)] for q in (list(u),[i*2+1,((i+1)%N)*2+1,((i+1)%N)*2])]),'strap',double=True,shine=.1)
    a.tube({'neck':.6,'crest':.4},(0,.880,.838),(0,.755,.852),.040,.068,'bell',12,(1,.72),.8);a.tube({'neck':.6,'crest':.4},(0,.762,.852),(0,.732,.854),.020,.024,'strap',8,shine=.5)
    face(a,(.048,1.002,1.322),[(.008,.935,1.312),(.055,.925,1.285),(.084,.945,1.230)],.024)
    def paint(p,n,tag,c):
        x,y,z=p.T;w=noise(p,11,3);is_=lambda *t:np.isin(tag,t);o=np.tile(rgb(c['base']),(len(p),1));leg=is_('fore','hind')
        if 'patch' in c:
            k=patches(p,6.0,c.get('seed',2),.06,.045);o=mix(o,rgb(c['patch']),k*(~is_('head','face','muzzle','ear','poll')));o=mix(o,rgb(c['base']),leg*step(.56,.48,y+.03*w));o=mix(o,rgb(c['base']),step(.72,.62,y)*(~leg))
            o=mix(o,rgb(c['patch']),is_('head','face','ear','poll')*1.);o=mix(o,rgb(c['base']),is_('head','face','poll')*step(.046,.034,np.abs(x)-.10*np.maximum(1.18-y,0)+.006*w)*step(1.05,1.08,z))
        else:
            o=mix(o,rgb(c['dark']),step(1.0,.75,y+.05*w)*.35);o=mix(o,rgb(c['dark']),leg*step(.55,.30,y)*.7);o=mix(o,rgb(c['dark']),is_('head','ear')*.35);o=mix(o,rgb(c['pale']),is_('muzzle')*step(1.07,1.03,y))
        o=mix(o,rgb(c['mouth']),is_('muzzle')*step(1.035,1.000,y+.008*w));o=mix(o,rgb(c['pink']),is_('udder')*step(.66,.60,y));o=mix(o,rgb(c['tuft']),is_('tuft')*1.);o=mix(o,rgb(c['pink']),is_('ear')*step(.3,.7,n[:,2])*step(.13,.16,np.abs(x))*.45)
        return o*(1+.035*noise(p,60,8)[:,None])
    k=dict(eyes='2a1710',nose='3a2a2c',hoof='4a3d38',horn='e9dcc0',tag='f2c230',strap='8a3b2c',bell='d9a640',pink='eab3a4')
    a.save({'Black and white':dict(base='f6f2ea',patch='2c2a2f',mouth='e3a79b',tuft='f6f2ea',seed=2,**k),'Brown and white':dict(base='f6efe2',patch='9a5330',mouth='e8b2a2',tuft='f6efe2',seed=7,**k),
        'Jersey':dict(base='c88d54',dark='6b4630',pale='f0dfc2',mouth='51403e',tuft='4a3226',**k),'Chocolate':dict(base='6e4631',dark='3f2a22',pale='d8bfa2',mouth='4a3835',tuft='3a2620',**k)},paint,.020,.042)

# --------------------------------------------------------------------------------------------- a sheep
def sheep():
    a=Animal('sheep');a.soft=.014;a.join=.035
    a.bone('root',None,0,0,0);a.bone('hips','root',0,.58,-.24);a.bone('spine','hips',0,.58,-.06);a.bone('chest','spine',0,.57,.14)
    a.bone('neck','chest',0,.60,.25);a.bone('crest','neck',0,.71,.36);a.bone('head','crest',0,.80,.43);a.bone('jaw','head',0,.755,.48);a.pair('ear','head',.060,.825,.430,False)
    a.pair('arm','chest',.100,.42,.18,False);a.pair('fore','arm',.100,.235,.19);a.pair('paw','fore',.100,.070,.185)
    a.pair('thigh','hips',.105,.47,-.24,False);a.pair('shin','thigh',.110,.36,-.19);a.pair('hock','shin',.108,.235,-.295);a.pair('toe','hock',.106,.070,-.275)
    Q=[(.66,-.44),(.60,-.475),(.54,-.485),(.49,-.490),(.44,-.490),(.40,-.490)]
    for i in range(5):a.bone('tail%d'%(i+1),'tail%d'%i if i else 'hips',0,*Q[i])
    # A cloud that somebody has put legs on. Curls all over it, none of them the same.
    a.ball('hips',(0,.585,-.20),(.225,.215,.235),tag='wool',k=.06);a.ball('spine',(0,.585,-.02),(.240,.225,.24),tag='wool',k=.06);a.ball('chest',(0,.590,.16),(.215,.210,.205),tag='wool',k=.06);a.ball('neck',(0,.690,.290),(.130,.135,.120),tag='wool',k=.05)
    rng=np.random.default_rng(4)
    for i in range(150):
        u=(i+.5)/150;y=1-2*u;q=math.sqrt(1-y*y);t=i*2.39996;d=np.array((q*math.cos(t),y,q*math.sin(t)));c=np.array((0,.585,-.02))+d*np.array((.235,.222,.415))
        if c[1]<.40 or c[2]>.33 and c[1]<.60:continue
        a.ball('hips' if c[2]<-.15 else 'spine' if c[2]<.08 else 'chest',c,np.full(3,rng.uniform(.036,.052)),tag='wool',k=.018)
    a.ball('head',(0,.825,.435),(.060,.062,.068),tag='head',k=.03);a.cone('head',(0,.815,.455),(0,.715,.560),.058,.040,tag='face',flat=(.90,1,1),k=.03);a.ball('head',(0,.706,.566),(.043,.036,.038),tag='face',k=.025);a.cone('jaw',(0,.755,.475),(0,.692,.545),.030,.026,tag='face',k=.02)
    for x,y,z in ((0,.895,.425),(.040,.885,.410),(-.040,.885,.410),(0,.885,.465),(.028,.905,.395),(-.028,.905,.395)):a.ball('head',(x,y,z),.036,tag='wool',k=.014)
    a.both(a.cone,'ear',(.058,.825,.425),(.150,.795,.415),.017,.012,flat=(1,1.5,.6),group='ear',k=.015)
    L=dict(group='fore',k=.03);a.both(a.cone,'arm',(.095,.45,.18),(.100,.24,.19),.062,.030,**L);a.both(a.cone,'fore',(.100,.24,.19),(.100,.075,.185),.030,.024,**L);a.both(a.ball,'paw',(.100,.062,.188),(.030,.030,.033),**L)
    L=dict(group='hind',k=.03);a.both(a.cone,'thigh',(.095,.50,-.26),(.110,.36,-.20),.090,.048,**L);a.both(a.cone,'shin',(.110,.365,-.195),(.108,.235,-.292),.044,.029,**L);a.both(a.cone,'hock',(.108,.240,-.295),(.106,.075,-.275),.029,.024,**L);a.both(a.ball,'toe',(.106,.062,-.272),(.030,.030,.033),**L)
    legs(a,(.100,.070,.180),(.106,.070,-.280),(.034,.034),cloven=True)
    R=(.052,.056,.052,.046,.036,.020)
    for i in range(5):a.cone('tail%d'%(i+1),(0,*Q[i]),(0,*Q[i+1]),R[i],R[i+1],group='tail',tag='wool',k=.02)
    for s in (1,-1):a.eye('head',np.array((s*.0540,.815,.478)),.0170,(s*1,.05,.72),'eyes','bar',size=.95)
    face(a,(.018,.716,.598),[(.003,.688,.596),(.022,.684,.582),(.034,.694,.556)],.010)
    def paint(p,n,tag,c):
        y=p[:,1];wool=np.isin(tag,('wool',));o=np.where(wool[:,None],rgb(c['wool']),rgb(c['face']));o=mix(o,o*.80,wool*step(.56,.40,y));o=o*(1+.06*noise(p,55,5)[:,None]*wool[:,None])
        if 'mark' in c:o=mix(o,rgb(c['mark']),wool*step(.075,.055,np.linalg.norm((p-np.array((0,.80,-.24)))*np.array((.9,.5,1)),axis=1)+.006*noise(p,40,2))*.75)
        return o
    k=dict(nose='17141a',hoof='2a2528',eyes='c99a3c')
    a.save({'Black face':dict(wool='f3ead8',face='2b272b',mark='d9534a',**k),'White face':dict(wool='f7f0e2',face='f0dfcc',mark='4a7fc0',**{**k,'nose':'5a4240'}),'Black sheep':dict(wool='4b4146',face='2a2529',**k)},paint,.0105,.021)

# --------------------------------------------------------------------------------------------- a collie
def collie():
    a=Animal('collie');a.soft=.010;a.join=.030
    a.bone('root',None,0,0,0);a.bone('hips','root',0,.435,-.235);a.bone('spine','hips',0,.440,-.06);a.bone('chest','spine',0,.440,.115)
    a.bone('neck','chest',0,.490,.220);a.bone('head','neck',0,.620,.315);a.bone('jaw','head',0,.598,.375);a.bone('tongue','jaw',0,.586,.440);a.pair('ear','head',.052,.700,.300,False)
    a.pair('arm','chest',.075,.355,.185,False);a.pair('fore','arm',.078,.215,.155);a.pair('paw','fore',.075,.040,.185)
    a.pair('thigh','hips',.078,.385,-.235,False);a.pair('shin','thigh',.084,.250,-.170);a.pair('hock','shin',.078,.135,-.300);a.pair('toe','hock',.076,.026,-.270)
    Q=[(.465,-.315),(.405,-.380),(.335,-.420),(.265,-.440),(.205,-.462),(.160,-.500)]
    for i in range(5):a.bone('tail%d'%(i+1),'tail%d'%i if i else 'hips',0,*Q[i])
    a.cone('hips',(0,.400,-.230),(0,.392,-.05),.104,.112,k=.05);a.cone('spine',(0,.392,-.05),(0,.392,.11),.112,.126,k=.05);a.cone('chest',(0,.392,.11),(0,.405,.20),.126,.112,k=.05)
    a.ball('chest',(0,.370,.245),(.088,.125,.070),tag='bib',k=.05);a.ball('chest',(0,.300,.130),(.070,.060,.130),tag='belly',k=.05);a.both(a.ball,'hips',(.050,.365,-.270),(.062,.095,.066),tag='pants',k=.04)
    a.cone('neck',(0,.455,.200),(0,.590,.290),.112,.082,tag='ruff',k=.05)
    a.ball('head',(0,.640,.330),(.078,.066,.078),tag='head',k=.03);a.both(a.ball,'head',(.036,.610,.350),(.038,.038,.044),tag='cheek',k=.03);a.cone('head',(0,.614,.372),(0,.598,.482),.044,.026,tag='muzzle',flat=(.92,.95,1),k=.03);a.cone('jaw',(0,.588,.380),(0,.578,.460),.024,.016,tag='muzzle',k=.014)
    # Ears that stand up and then think better of it.
    a.both(a.cone,'ear',(.050,.690,.305),(.070,.752,.300),.032,.020,flat=(1,1,.5),group='ear',k=.014);a.both(a.cone,'ear',(.070,.750,.302),(.082,.728,.350),.020,.009,flat=(1,1,.7),group='ear',k=.014)
    L=dict(group='fore',k=.03);a.both(a.cone,'arm',(.072,.365,.180),(.078,.220,.158),.056,.032,**L);a.both(a.cone,'fore',(.078,.218,.157),(.075,.050,.182),.031,.022,**L);a.both(a.ball,'paw',(.075,.021,.198),(.027,.021,.036),**L)
    L=dict(group='hind',k=.03);a.both(a.cone,'thigh',(.070,.385,-.240),(.084,.260,-.180),.072,.044,**L);a.both(a.cone,'shin',(.084,.255,-.175),(.078,.138,-.294),.040,.024,**L);a.both(a.cone,'hock',(.078,.140,-.298),(.076,.034,-.272),.023,.020,**L);a.both(a.ball,'toe',(.076,.020,-.250),(.026,.020,.036),**L)
    R=(.034,.046,.052,.050,.040,.012)
    for i in range(5):a.cone('tail%d'%(i+1),(0,*Q[i]),(0,*Q[i+1]),R[i],R[i+1],group='tail',k=.025)
    for s in (1,-1):a.eye('head',np.array((s*.0400,.650,.390)),.0185,(s*.45,.05,1),'eyes' if s>0 else 'odd','round',size=.95)
    a.tube('head',(0,.606,.498),(0,.600,.514),.0170,.0125,'nose',10,(1.1,.84),.6)
    for s in (1,-1):
        q=[(s*.0005,.586,.506),(s*.010,.580,.494),(s*.021,.582,.460),(s*.030,.590,.415)]
        for u,v in zip(q,q[1:]):a.tube('head',u,v,.0018,.0018,'nose',4,cap=False)
    U,V=7,4;p=[]
    for i in range(U+1):
        u=i/U;w=.0155*(1-.25*u)*(1 if u<.8 else math.sqrt(max(.05,1-((u-.8)/.2)**2)))
        for j in range(V+1):v=2*j/V-1;p.append((w*v,.586-.055*max(0,u-.35)**1.35+.0026*abs(v),.420+.085*math.sin(min(1,u*1.15)*math.pi/2)))
    f=[t for i in range(U) for j in range(V) for q in [lambda i,j:i*(V+1)+j] for t in ([q(i,j),q(i+1,j),q(i,j+1)],[q(i+1,j),q(i+1,j+1),q(i,j+1)])]
    a.add('tongue',p,[(0,1,0)]*len(p),Animal.facing(p,[(0,1,0)]*len(p),f),'tongue',double=True,shine=.35)
    def paint(p,n,tag,c):
        x,y,z=p.T;w=noise(p,30,3);is_=lambda *t:np.isin(tag,t);o=np.tile(rgb(c['base']),(len(p),1));white=rgb('fbf7ee');leg=is_('fore','hind')
        if 'patch' in c:o=mix(o,rgb(c['patch']),step(.12,.30,noise(p,22,12)))
        if 'tan' in c:o=mix(o,rgb(c['tan']),is_('cheek')*step(.620,.600,y));o=mix(o,rgb(c['tan']),step(.018,.012,np.hypot(np.abs(x)-.034,y-.685))*(z>.34));o=mix(o,rgb(c['tan']),leg*step(.26,.20,y))
        ring=is_('ruff','bib','body','chest')*step(.125,.150,z+.22*(y-.45)+.006*w)*step(.590,.570,y+.25*(z-.28));o=mix(o,white,ring);o=mix(o,white,is_('belly')*1.);o=mix(o,white,(~leg&is_('body','pants'))*step(.315,.290,y+.01*w))
        o=mix(o,white,leg*step(c.get('sock',.17),c.get('sock',.17)-.03,y+.01*w));o=mix(o,white,is_('tail')*step(.215,.185,y+.01*w));o=mix(o,white,is_('muzzle')*1.);o=mix(o,white,is_('head','cheek')*step(.022,.013,np.abs(x)-.20*np.maximum(.640-y,0)+.004*w)*step(.33,.36,z))
        return o*(1+.05*noise(p,110,8)[:,None])
    k=dict(nose='1c181b',tongue='ec8d92')
    a.save({'Black and white':dict(base='26242a',eyes='5a3216',odd='5a3216',**k),'Tricolour':dict(base='2b2629',tan='b8713c',eyes='4a2a14',odd='4a2a14',**k),'Red and white':dict(base='9a5530',eyes='a9793a',odd='a9793a',sock=.20,**k),
        'Blue merle':dict(base='8f96a3',patch='3c3d47',tan='b8804f',eyes='6b4320',odd='7fb0dc',**k)},paint,.0092,.0185)

# --------------------------------------------------------------------------------------------- how they go
class Hoofed(Four):
    """Knees that bend forwards, a neck in two pieces and a tail that hangs."""
    hang=1.
    def pose(self,move=(0,0,0),hips=0,spine=0,chest=0,neck=0,crest=None,head=(0,0,0),ears=0,prick=0,tail=(0,)*5,sway=(0,)*5,feet=None,jaw=0,roll=0,yaw=0,bend=0,turn_=0,fold=None):
        """turn_ is the whole neck going round. neck is how far down it is, and crest the top half if that is different."""
        t={'root':(0,yaw,roll),'hips':(hips,-bend,0),'spine':(spine,bend,0),'chest':(chest,bend,0),'neck':(neck,turn_*.5,0),'crest':(neck*.8 if crest is None else crest,turn_*.5,0),'head':head,'jaw':(jaw,0,0)}
        for s,k in S:t['ear_'+s]=(-prick*.7,-ears*k,ears*k*.35)
        for i in range(5):t['tail%d'%(i+1)]=(-tail[i],sway[i]*.25,sway[i])
        self.start(t,move);feet=feet or {}
        for s,k in S:
            x,y,z,*e=(*feet.get('F'+s,(0,0,0)),0)[:4];self.limb('arm_'+s,'fore_'+s,'paw_'+s,self.at['paw_'+s]+np.array((x*k,y,z)),(k*.08,0,1));self.level('paw_'+s,e[0] if e else 0,yaw)
            x,y,z,*e=(*feet.get('B'+s,(0,0,0)),0)[:5];toe=self.at['toe_'+s]+np.array((x*k,y,z));lift=e[0] if e else 0
            # The cannon bone leans by itself, if a fifth number says how far. It leans more before the leg
            # runs out, because one that is quite straight has a knee that snaps.
            lean=e[1] if len(e)>1 else lift;far=.975*sum(np.linalg.norm(self.at[q+s]-self.at[w+s]) for q,w in (('thigh_','shin_'),('shin_','hock_')))
            reach=lambda v:toe+turn(v)@(self.at['hock_'+s]-self.at['toe_'+s])-self.P['thigh_'+s];way=-.5 if reach(lean)[2]>0 else .5;size=lambda v:np.linalg.norm(reach(v))
            while size(lean)>far and size(lean+way)<size(lean):lean+=way
            self.limb('thigh_'+s,'shin_'+s,'hock_'+s,toe+turn(lean)@(self.at['hock_'+s]-self.at['toe_'+s]),(k*.25,0,1));self.aim('hock_'+s,'toe_'+s,toe-self.P['hock_'+s]);self.level('toe_'+s,lift*.9,yaw)
        return self.snap()
    def down(self,z,bow):
        """How far the neck has to go for the mouth to be on the grass, found by trying. z is how steeply
        the face points down when it gets there, over and above how it is carried."""
        best=None;tip=lambda n:n*1.16+bow['hips']+bow['spine']+bow['chest']
        for n in range(20,92):
            self.pose(neck=n,crest=n*.16,**bow,head=(z-tip(n),0,0));y=(self.P['head']+self.R['head']@self.chin)[1]
            if best is None or abs(y-.03)<best[0]:best=(abs(y-.03),n)
        print(self.key,'neck down',best[1],'misses by',round(best[0],3));return best[1],z-tip(best[1])

def hock(t,duty,a):
    """How far the hoof tips, and how far the cannon bone above it leans."""
    at=np.arange(240)/240;up=1-duty;out=[]
    for row in ([(0,0),(duty*.72,0),(duty,20),(duty+up*.35,44),(duty+up*.8,8),(1,0)],[(0,-22*a),(duty*.5,2),(duty,26*a),(duty+up*.3,30+14*a),(duty+up*.68,6),(1,-22*a)]):
        v=np.interp(at,*zip(*row));w=np.hanning(25);w/=w.sum();v=np.convolve(np.concatenate([v[-12:],v,v[:12]]),w,'valid');out.append(float(np.interp(t%1,np.append(at,1),np.append(v,v[0]))))
    return out

def swish(t,a,lag=.8):return [a*math.sin(t*T-i*lag)*(.35+.28*i) for i in range(5)]

def beast(key,k,chin,legs_,walk,trot,canter,graze_head,calls,bow):
    """k is how big it is beside the horse. walk, trot and canter: how long a stride, and how many frames."""
    r=Hoofed(key);r.chin=np.array(chin,float);P=r.pose;low,graze_head=r.down(graze_head,bow);out=legs_
    gate=lambda *v:dict(zip(('BL','FL','BR','FR'),v))
    def go(name,frames,phases,long,lift,duty,body):
        keys=[];n=24
        for i in range(n):
            t=i/n;feet={}
            # Behind, the foot lands ahead of the hock and leaves the ground after it, and folds on the way through.
            for f,p in phases.items():
                z,y,u=stride(t+p,long,lift,duty);tip=hock(t+p,duty,min(1.3,long/(.9*k)))
                feet[f]=(-.01*k,y,z,u*58) if f[0]=='F' else (-.01*k,y+.16*k*math.sin(math.radians(tip[0])),z+long*.06,*tip)
            keys.append((round(i*frames/n,2),P(feet=feet,**body(t))))
        r.clip(name,frames,keys,pace=long/(duty*frames/24))
    # Standing about. One hip drops, then the other, and the tail does the rest.
    r.clip('stand',192,[(i*16,P(move=(.012*k*math.sin(i*T/12),-.004*k,0),roll=1.2*math.sin(i*T/12),head=(2*math.sin(i*T/6),5*math.sin(i*T/12),2*math.sin(i*T/12+1)),ears=(0,14,0,0,-10,0,18,0,0,0,10,0)[i],sway=swish(i/4,13 if i%6<4 else 3))) for i in range(12)])
    r.clip('look_out',110,[(0,P(neck=-12,head=(8,0,0),prick=6)),(26,P(neck=-14,head=(8,26,0),turn_=34,prick=8)),(60,P(neck=-14,head=(8,24,3),turn_=32,prick=8)),(84,P(neck=-12,head=(8,-24,0),turn_=-34,prick=8))])
    go('walk',walk[1],gate(0,.25,.5,.75),walk[0],.08*k,.64,lambda t:dict(move=(.012*k*math.sin(t*T),-.030*k+.010*k*math.cos(t*T*2),0),roll=1.6*math.sin(t*T),bend=2*math.sin(t*T),neck=5+4*math.cos(t*T*2),head=(-3-3*math.cos(t*T*2),0,0),ears=4*math.sin(t*T*2),sway=swish(t,7)))
    go('trot',trot[1],gate(0,.5,.5,0),trot[0],.16*k,.48,lambda t:dict(move=(0,.012*k+.030*k*math.cos(t*T*2),0),neck=-4+2*math.cos(t*T*2),head=(4,0,0),prick=6,tail=(22,8,2,0,0),sway=swish(t,6)))
    go('run',canter[1],{'BL':0,'BR':.16,'FL':.20,'FR':.44},canter[0],.20*k,.36,lambda t:dict(move=(0,.03*k+.055*k*math.sin(t*T+.9),0),hips=9*math.cos(t*T+.4),spine=-7*math.cos(t*T+.4),chest=-4*math.cos(t*T+.4),neck=8+9*math.cos(t*T+.2),head=(-2-4*math.cos(t*T),0,0),ears=-14,tail=(46,8,-6,-10,-6),sway=swish(t,5)))
    # Lunch. It goes on most of the day.
    # Further apart the lower it goes, or one of them has to kneel.
    spread={'FL':(0,0,.20*k),'FR':(0,0,-(.12+.016*(bow['hips']+bow['spine']+bow['chest']))*k)}
    def munch(i,y=0,t=0,**o):return P(**{**dict(**bow,neck=low+1.5*math.sin(i*2.1),crest=low*.16,turn_=y,head=(graze_head+(0,5,-2,4)[i%4],0,(0,5,0,-5)[i%4]),jaw=(2,11)[i%2],feet=spread,sway=swish(t,13),ears=(0,0,16,0)[i%4]),**o})
    r.clip('graze',160,[(i*8,munch(i,(0,0,0,6,12,16,18,18,18,14,6,0,-8,-14,-16,-16,-16,-12,-8,-4)[i],i/5)) for i in range(20)])
    r.clip('eat',48,[(i*6,munch(i,0,i/8)) for i in range(8)])
    r.clip('sniff',60,[(i*7.5,P(**bow,neck=low*.8+4*math.sin(i*T/4),crest=low*.12,turn_=10*math.sin(i*T/8),head=(graze_head,0,0),prick=8,feet=spread,sway=swish(i/8,8))) for i in range(8)])
    r.clip('drink',60,[(i*7.5,P(**bow,neck=low*.86,crest=low*.12,head=(graze_head+2*(i%2),0,0),jaw=4*(i%2),feet=spread,sway=swish(i/8,8))) for i in range(8)])
    # Asleep on its feet, with one of them off duty.
    doze=lambda b,**o:P(**{**dict(move=(.02*k,-.02*k,0),roll=-2,hips=1,neck=26+b,head=(8+b,0,0),ears=34,feet={'BR':(0,.03*k,.09*k,30)},sway=swish(b*.2,4)),**o})
    r.clip('sleep',150,[(0,doze(0)),(75,doze(3)),(120,doze(1,ears=20)),(126,doze(1,ears=38))]);r.clip('doze',150,[(0,doze(-8)),(60,doze(-5,sway=swish(.3,16))),(75,doze(-5,sway=swish(.8,16))),(110,doze(-8,ears=10))])
    # Lying down with everything tucked under it.
    sunk=lambda i,**o:P(**{**dict(move=(0,-(out-.02*k)*1.,0),neck=-4,head=(4+2*(i%2),0,0),jaw=(1,9)[i%2],feet={'FL':(-.02*k,.10*k,-.18*k,86),'FR':(-.02*k,.10*k,-.18*k,86),'BL':(.10*k,.08*k,.30*k,70),'BR':(.02*k,.08*k,.30*k,70)},tail=(20,-10,-20,-20,-10),sway=(0,10,20,20,10),ears=(0,0,18,0)[i%4]),**o})
    r.clip('lie',128,[(i*8,sunk(i,turn_=(0,0,0,0,10,20,20,20,20,10,0,0,-10,-14,-14,-8)[i])) for i in range(16)]);r.clip('sit',64,[(i*8,sunk(i)) for i in range(8)])
    wet=lambda i,a:P(move=(0,-.01*k,0),roll=a*.35*math.sin(i*T/4),neck=18,head=(6,0,a*math.sin(i*T/4)),ears=30*math.sin(i*T/4+1),sway=swish(i/4,20))
    r.clip('shake',40,[(0,P())]+[(6+i*2,wet(i,16)) for i in range(13)]+[(39,P())],loop=False)
    r.clip('scratch',60,[(0,P(neck=6))]+[(14+i*3,P(move=(0,-.02*k,-.02*k),neck=34,turn_=74,bend=8,head=(20+6*(i%2),16,0),jaw=5*(i%2),sway=swish(i/8,12))) for i in range(11)]+[(58,P(neck=6))])
    r.clip('stamp',34,[(0,P()),(6,P(feet={'FL':(0,.14*k,.05*k,40)},neck=6,ears=20)),(10,P(feet={'FL':(0,0,.02*k)},neck=-2,head=(6,0,0),ears=20)),(18,P(sway=swish(.3,26))),(33,P())],loop=False)
    r.clip('leap',26,[(0,P()),(6,P(move=(0,-.08*k,-.03*k),hips=6,chest=-6,neck=-4)),(12,P(move=(0,.12*k,.05*k),hips=-14,neck=-4,feet={'FL':(0,.34*k,.16*k,70),'FR':(0,.34*k,.16*k,70),'BL':(0,0,-.12*k,40),'BR':(0,0,-.12*k,40)},tail=(40,10,0,0,0))),(18,P(move=(0,.10*k,.04*k),hips=10,neck=6,feet={'FL':(0,.04*k,.16*k),'FR':(0,.04*k,.16*k),'BL':(0,.30*k,0,60),'BR':(0,.30*k,0,60)},tail=(40,10,0,0,0))),(25,P())],loop=False)
    # Something to say.
    r.clip('call',64,[(0,P()),(10,P(**{**calls,'jaw':4})),(16,P(**calls)),(40,P(**{**calls,'jaw':calls['jaw']*.8})),(50,P(**{**calls,'jaw':2})),(63,P())],loop=False,says=[12])
    r.clip('sulk',150,[(0,doze(-4,feet=None,ears=40)),(75,doze(0,feet=None,ears=44))])
    return r,P,low

def moves():
    hips=lambda up:dict(neck=-14-up,head=(-16-up,0,0),jaw=17,prick=-10,ears=10)
    # ---- the horse
    r,P,low=beast('horse',1.,(0,-.36,.40),.56,(.92,30),(1.30,18),(1.95,14),36,dict(neck=-16,head=(-22,0,0),jaw=16,prick=8),dict(move=(0,-.05,.03),hips=3,spine=2,chest=9))
    # Something is sitting on its head. Down, and then very suddenly not down. release is when that is.
    # Whoever is on its head slides down to the end of its nose, and there is a moment when it looks
    # at them. lands is when they get there and release is when they leave.
    tip=lambda n,h,**k:P(**{**dict(neck=n,crest=n*.7,head=(h,0,0),ears=-26,prick=-16),**k})
    r.clip('toss',62,[(0,P(neck=2,head=(2,0,0),ears=-10)),(7,tip(14,2)),(12,tip(16,-7)),(18,tip(15,-9,ears=20,prick=10)),(24,tip(16,-7,ears=-20,jaw=6)),(28,tip(15,-9,ears=-34,jaw=2)),(32,tip(25,2,move=(0,-.03,-.02),ears=-38)),
        (35,tip(4,-14,move=(0,.0,.01),ears=-30)),(38,tip(-16,-34,move=(0,.02,-.02),ears=-20,jaw=12,feet={'FL':(0,.05,.03,20),'FR':(0,.03,.03,20)},tail=(26,0,0,0,0))),(44,P(neck=-10,head=(-12,0,12),ears=0,jaw=8,sway=swish(.3,20))),(49,P(neck=-2,head=(4,0,-14),ears=30)),(54,P(neck=2,head=(6,0,8),ears=-30)),(61,P())],loop=False,lands=14,release=36)
    # Over a door, with nothing to eat that it has not already eaten.
    r.clip('nosey',150,[(0,P()),(16,P(neck=8,head=(-6,0,0),turn_=18,prick=10)),(34,P(neck=10,head=(-8,8,6),turn_=34,prick=12,jaw=4)),(44,P(neck=10,head=(-8,8,-4),turn_=34,prick=12,jaw=9)),(54,P(neck=10,head=(-6,8,5),turn_=32,prick=12,jaw=4)),(78,P(neck=6,head=(2,0,0),turn_=-10,ears=16)),(96,P(neck=10,head=(-8,-8,-6),turn_=-34,prick=12,jaw=5)),(108,P(neck=10,head=(-6,-8,4),turn_=-34,prick=12,jaw=10)),(130,P(neck=3,head=(4,0,0),turn_=-6,ears=20)),(149,P())],loop=False)
    r.clip('munch',112,[(i*7,P(neck=5+1.5*math.sin(i*T/8),head=(4+2*(i%2),3*math.sin(i*T/16),(0,5,0,-5)[i%4]),jaw=(2,12,6,3)[i%4],ears=(0,0,18,0,0,0,-8,0)[i%8],sway=swish(i/8,10 if i<9 else 3))) for i in range(16)])
    r.clip('snort',36,[(0,P()),(8,P(neck=10,head=(14,0,0),jaw=3)),(12,P(neck=4,head=(4,0,5),jaw=8)),(16,P(neck=10,head=(12,0,-5),jaw=3)),(20,P(neck=5,head=(5,0,4),jaw=8)),(35,P())],loop=False,says=[9])
    r.clip('paw',40,[(i*5,P(move=(0,-.01,-.01),neck=10+4*math.sin(i*T/4),head=(10,0,0),feet={'FL':(0,.10+.10*math.sin(i*T/4),.14*math.cos(i*T/4),30+24*math.sin(i*T/4))},sway=swish(i/8,16))) for i in range(8)])
    # Nobody is riding it, and it would like that to be known.
    buck=lambda a,**o:P(**{**dict(move=(0,.10*a,0),hips=22*a,chest=-4*a,neck=34*a,head=(10,0,0),ears=-30,feet={'BL':(0,.50*a,-.40*a,-50*a),'BR':(0,.46*a,-.36*a,-50*a)},tail=(60*a,10,0,0,0)),**o})
    r.clip('buck',48,[(0,P()),(6,P(move=(0,-.06,-.03),hips=-4,neck=14,ears=-24)),(13,buck(1)),(20,P(move=(0,-.03,0),neck=-10,ears=-24)),(26,P(move=(0,-.05,0),neck=16,ears=-24)),(32,buck(.8)),(40,P(neck=-8)),(47,P())],loop=False)
    r.save()
    # ---- the cow. Nothing has ever been so urgent that it could not be chewed first
    r,P,low=beast('cow',.94,(0,-.34,.24),.50,(.78,36),(1.05,22),(1.45,17),26,dict(neck=-20,head=(-30,0,0),jaw=19,ears=12),dict(move=(0,-.03,.02),hips=3,spine=3,chest=17))
    r.clip('chew',120,[(i*7.5,P(move=(.008*math.sin(i*T/16),0,0),head=(3,4*math.sin(i*T/16),(0,4,0,-4)[i%4]),jaw=(2,11,6,3)[i%4],ears=(0,0,0,0,26,-6,20,0)[i%8],sway=swish(i/8,14 if i<9 else 4))) for i in range(16)])
    r.clip('toss',34,[(0,P(neck=4)),(8,P(neck=16,head=(18,0,0),ears=30)),(14,P(neck=-6,head=(-10,0,12),ears=-20)),(20,P(neck=-2,head=(-2,0,-14),ears=30)),(33,P())],loop=False)
    r.clip('lick',44,[(i*5.5,P(neck=4,turn_=12*math.sin(i*T/8),head=(-10-10*(i%2),0,8*math.sin(i*T/8)),jaw=4+12*(i%2),ears=8)) for i in range(8)])
    r.save()
    # ---- the sheep
    r,P,low=beast('sheep',.46,(0,-.105,.145),.27,(.34,22),(.50,13),(.78,10),34,dict(neck=-16,head=(-18,0,0),jaw=17,ears=10),dict(move=(0,-.035,.0),hips=9,spine=7,chest=9))
    # All four feet at once, for no reason.
    hop=lambda y,**o:P(**{**dict(move=(0,y,0),feet={f:(0,y*.9,0,30 if y else 0) for f in ('FL','FR','BL','BR')}),**o})
    r.clip('boing',30,[(0,P(move=(0,-.05,0),neck=6)),(5,hop(.16,hips=-8,neck=-10)),(11,P(move=(0,-.05,0),neck=6)),(17,hop(.20,hips=10,neck=4,ears=20)),(24,P(move=(0,-.05,0),neck=8)),(29,P())],loop=False)
    r.clip('squash',16,[(0,P()),(3,P(move=(0,-.13,0),neck=-6,ears=30,head=(-8,0,0))),(8,P(move=(0,.02,0),ears=-10)),(15,P())],loop=False)
    r.save()
    dog()

class Dog(Four):
    lolling=0
    def start(self,turns,move=(0,0,0),sizes=None):
        turns=dict(turns);turns['tongue']=(-14+34*min(1,self.lolling),0,0);return super().start(turns,move,{**(sizes or {}),'tongue':max(.001,self.lolling)})
    def pose(self,tongue=0,tail=(0,)*5,sway=(0,)*5,**k):
        # The tail hangs from the root, so swinging it is the other way round from a cat's.
        self.lolling=tongue;return super().pose(tail=tail,sway=sway,**k)

def dog():
    r=Dog('collie');P=r.pose;hung=(4,0,0,0,0);up=(44,8,4,2,0);low=(-16,-8,-4,4,10);flag=(66,10,2,0,0)
    fast=lambda t,a=20,n=1:[a*math.sin(t*T*n-i*.5)*(.7+.15*i) for i in range(5)];W=gate=dict(BL=0,FL=.25,BR=.5,FR=.75)
    r.clip('stand',96,[(i*6,P(move=(0,-.002+.002*math.sin(i*T/8),0),head=(-2+2*math.sin(i*T/8),9*math.sin(i*T/16+1),0),ears=3*(i%8==3),tail=hung,sway=fast(i/8,6,2),tongue=.9,jaw=9+3*(i%2))) for i in range(16)])
    gait(r,'walk',16,W,.26,.045,.60,lambda t:dict(move=(.006*math.sin(t*T),-.005+.005*math.cos(t*T*2),0),bend=4*math.sin(t*T),neck=8+2*math.cos(t*T*2),head=(-6,0,0),tail=hung,sway=fast(t,8),tongue=.8,jaw=8))
    gait(r,'trot',11,{'BL':0,'FR':.02,'BR':.5,'FL':.52},.36,.060,.46,lambda t:dict(move=(0,.006+.014*math.cos(t*T*2),0),neck=10,head=(-8,0,0),ears=8+8*math.cos(t*T*2),tail=(12,4,0,0,0),sway=fast(t,8),tongue=1,jaw=12))
    run=lambda f,n,l,h:gait(r,f,n,{'BL':0,'BR':.07,'FL':.50,'FR':.59},l,.080,.29,lambda t:dict(move=(0,-.010+h*math.sin(t*T+.6),.015*math.cos(t*T)),hips=20*math.cos(t*T+.3),spine=-26*math.cos(t*T+.3),chest=-10*math.cos(t*T+.3),neck=20+12*math.cos(t*T),head=(-14,0,0),ears=24+14*math.sin(t*T-.4),tail=(30,6,2,0,0),sway=(0,)*5,tongue=1.1,jaw=16))
    run('run',10,.64,.040);run('dash',8,.80,.046)
    seat=dict(move=(0,-.172,-.030),hips=-46,spine=6,chest=6,feet={'FL':(-.006,0,-.055),'FR':(-.006,0,-.055),'BL':(.020,0,.090,0),'BR':(.020,0,.090,0)},hock=56,neck=14)
    def sit(y=0,x=0,z=0,t=0,**k):return P(**{**seat,'head':(18+x,y,z),'tail':(60,10,0,0,0),'sway':fast(t,16),'tongue':.9,'jaw':10,**k})
    shut=dict(tongue=0,jaw=0)
    r.clip('sit',168,[(0,sit()),(20,sit(-24,-4,0,.25)),(50,sit(-20,-4,0,.5)),(58,sit(0,-4,18,.25,ears=-6,**shut)),(84,sit(0,-4,20,0,ears=-6,**shut)),(96,sit(22,-2,0,.25)),(140,sit(18,0,0,.75))])
    # Flat to the grass, and staring. This is most of what they do for a living.
    clap=lambda b=0,y=0,**k:P(**{**dict(move=(0,-.235+b*.004,.0),hips=3,spine=2,chest=2,neck=30,head=(-26,y,0),ears=-8,hock=18,feet={'FL':(.006,.008,.120,0),'FR':(.006,.008,.120,0),'BL':(.060,0,.150,0),'BR':(.060,0,.150,0)},splay=1.6,tail=(38,16,8,4,0),sway=(0,)*5),**k})
    r.clip('eye',90,[(0,clap()),(40,clap(1)),(46,clap(1,sway=(0,0,4,8,14))),(54,clap(0,sway=(0,0,-4,-8,-14))),(62,clap())])
    r.clip('lie',150,[(0,clap(0,0,neck=6,head=(-4,0,0),tongue=.9,jaw=10)),(30,clap(1,-22,neck=6,head=(-4,-22,0),tongue=.9,jaw=12)),(80,clap(0,16,neck=6,head=(-4,16,0),tongue=.9,jaw=9)),(120,clap(1,4,neck=8,head=(-2,4,0)))])
    chin=lambda b=0,y=0,**k:clap(b,y,**{**dict(neck=52,head=(-40,y,0),ears=20),**k})
    r.clip('sleep',120,[(0,chin(0,14)),(60,chin(2,14)),(66,chin(2,14,ears=30)),(70,chin(2,14))]);r.clip('sulk',150,[(0,chin(0,-8)),(50,chin(1,-10,ears=30)),(70,chin(0,12,ears=12)),(120,chin(1,10,ears=26))])
    r.clip('stalk',26,[(i*3.25,P(move=(0,-.085,0),chest=3,neck=34,head=(-28,0,0),ears=-8,feet={f:(0,*(lambda z,y,u:(y,z,u*36))(*stride(i/8+p,.20,.040,.66))) for f,p in W.items()},tail=low)) for i in range(8)],pace=.20/(.66*26/24))
    woof=lambda j,b,e:P(move=(0,.004+b*.026,-.010*b),chest=-5*b,neck=-2-5*b,head=(-6-7*b,0,0),jaw=j,ears=e,tail=flag,sway=fast(b*.5,12),feet={'FL':(0,.026*b,.02*b),'FR':(0,.026*b,.02*b)})
    r.clip('bark',34,[(0,woof(0,0,-4)),(3,woof(32,1,16)),(6,woof(6,.1,0)),(9,woof(32,1,16)),(12,woof(4,0,-4)),(20,woof(0,0,-6)),(23,woof(36,1.2,18)),(27,woof(6,.1,0))],says=[2,8,22])
    r.clip('bay',44,[(i*5.5,P(move=(0,.040+.006*(i%2),-.090),hips=-52,spine=-4,chest=4,neck=10,head=(0-8*(i%2),5*math.sin(i*T/8),0),jaw=32*(i%2),ears=4+12*(i%2),feet={'FL':(-.006,.420,-.020,10),'FR':(-.006,.420+.020*(i%2),-.020,10),'BL':(.008,0,.060),'BR':(.008,0,.060)},tail=(40,8,0,0,0),sway=fast(i/8,14,2))) for i in range(8)],says=[5,16,27,38])
    glee=lambda i,**k:dict(bend=12*math.sin(i*T/4),hips=-3,yaw=4*math.sin(i*T/4),tail=(50,8,2,0,0),sway=fast(i/4,30),**k)
    r.clip('wag',24,[(i*3,P(**glee(i,move=(.014*math.sin(i*T/4),0,0),head=(-10,-10*math.sin(i*T/4),6*math.sin(i*T/4)),ears=16,tongue=1,jaw=16))) for i in range(8)])
    r.clip('rub',36,[(i*4.5,P(**glee(i,move=(.016*math.sin(i*T/4),-.006,0),neck=-4,head=(-18,8*math.sin(i*T/8),16*math.sin(i*T/8)),ears=26,tongue=1,jaw=12))) for i in range(8)])
    # Over it goes, with everything in the air, for anybody who might like to do something about it.
    def belly(i):
        k=math.sin(i*T/8);t={'root':(0,0,172+8*k),'hips':(8,8*k,0),'spine':(6,-9*k,0),'chest':(0,-8*k,0),'neck':(-10,0,0),'head':(-22,16*k,10*k),'jaw':(18,0,0)}
        for j in range(5):t['tail%d'%(j+1)]=((-24 if j==0 else -6),[18,20,22,20,16][j]*math.sin(i*T/4-j*.5),0)
        for s,m in S:t['arm_'+s]=(-30+12*k*m,0,-12*m);t['fore_'+s]=(-58+20*k*m,0,0);t['paw_'+s]=(74,0,0);t['thigh_'+s]=(-40-16*k*m,0,18*m);t['shin_'+s]=(36+14*k*m,0,0);t['hock_'+s]=(-22,0,0);t['ear_'+s]=(-10,-18*m,-24*m)
        r.lolling=1.1;r.start(t,(.014*k,.555,0));return r.snap()
    r.clip('flop',40,[(i*5,belly(i)) for i in range(8)])
    r.clip('hello',30,[(i*3.75,P(**glee(i,move=(0,.060*abs(math.sin(i*T/8)),-.020),chest=-6,neck=-8,head=(-12,0,8*math.sin(i*T/4)),ears=10+18*(i%2),tongue=1,jaw=16,feet={'FL':(0,.13*abs(math.sin(i*T/8)),.05,34*abs(math.sin(i*T/8))),'FR':(0,.10*abs(math.sin(i*T/8)),.05,34*abs(math.sin(i*T/8)))}))) for i in range(8)])
    bow=lambda i,j=12:P(move=(.016*math.sin(i*T/4),-.050,-.060),hips=26,spine=8,chest=-6,neck=-20,head=(-10,0,8*math.sin(i*T/4)),bend=8*math.sin(i*T/4),feet={'FL':(.014,0,.150),'FR':(.014,0,.150)},tail=flag,sway=fast(i/4,26),tongue=.9,jaw=j)
    r.clip('play',48,[(i*3,bow(i)) for i in range(16)])
    nose=lambda t:dict(chest=12,neck=62+4*math.sin(t*T*2),head=(-6,16*math.sin(t*T),0),ears=6*math.sin(t*T*2),tail=(14,4,0,0,0))
    r.clip('sniff',44,[(i*5.5,P(move=(0,-.030,.020),**nose(i/8),sway=fast(i/8,14,2))) for i in range(8)])
    gait(r,'track',13,W,.27,.045,.58,lambda t:dict(move=(.006*math.sin(t*T),-.030,.015),bend=5*math.sin(t*T),sway=fast(t,16),**nose(t)))
    r.clip('eat',32,[(i*4,P(move=(0,-.034,0),chest=14,hips=-3,neck=66,head=(-4+7*(i%2),0,0),jaw=16*(i%2),ears=6*(i%2),tail=hung,sway=fast(i/8,14,2))) for i in range(8)]);r.clip('drink',28,[(i*3.5,P(move=(0,-.034,0),chest=14,neck=64,head=(-4,0,0),jaw=12,tail=hung,tongue=.5+.8*(i%2))) for i in range(8)])
    it=lambda i:P(**{**seat,'feet':{**seat['feet'],'BR':(.090,.330+.040*(i%2),.240+.020*(i%2),40)}},roll=8,bend=-10,head=(10,-20,-28),ears=10+20*(i%2),tail=(60,6,0,0,0),jaw=8,tongue=.8)
    r.clip('scratch',60,[(0,sit())]+[(8+i*2,it(i)) for i in range(18)]+[(50,sit(0,0,-6))])
    r.clip('stretch',72,[(0,P(tail=hung)),(24,P(move=(0,-.060,-.080),hips=22,spine=8,chest=-5,neck=-22,head=(-10,0,0),feet={'FL':(0,0,.140),'FR':(0,0,.140)},tail=up,ears=20)),(44,P(move=(0,-.064,-.086),hips=24,spine=8,chest=-5,neck=-26,head=(-14,0,0),feet={'FL':(0,0,.150),'FR':(0,0,.150)},tail=up,ears=26,jaw=30,tongue=1)),(70,P(tail=hung))],loop=False)
    wet=lambda i:P(move=(0,-.006,0),roll=14*math.sin(i*T/2+.4),bend=5*math.sin(i*T/2),neck=8,head=(0,0,30*math.sin(i*T/2)),ears=14+30*(i%2),tail=up,sway=fast(i/2,30),jaw=8,tongue=.9)
    r.clip('shake',34,[(0,P(tail=hung))]+[(4+i*1.5,wet(i)) for i in range(16)]+[(33,P(tail=hung))],loop=False)
    r.clip('leap',20,[(0,P(tail=hung)),(4,P(move=(0,-.090,-.025),hips=-8,chest=8,neck=-8,tail=low)),(9,P(move=(0,.050,.03),hips=-14,spine=-6,neck=10,jaw=12,tongue=1,feet={'FL':(0,.10,.12,40),'FR':(0,.10,.12,40),'BL':(0,.02,-.14,70),'BR':(0,.02,-.14,70)},tail=up)),(14,P(move=(0,.030,.02),hips=10,feet={'FL':(0,0,.08),'FR':(0,0,.08),'BL':(0,.05,.03,40),'BR':(0,.05,.03,40)},tail=up)),(19,P(tail=hung))],loop=False)
    r.clip('jump_up',26,[(i*3.25,P(move=(.010*math.sin(i*T/4),.046+.024*abs(math.sin(i*T/8)),-.080),hips=-54,bend=8*math.sin(i*T/4),neck=14,head=(4,0,10*math.sin(i*T/4)),jaw=18,tongue=1.1,ears=12+16*(i%2),feet={'FL':(-.006,.400+.04*(i%2),.010,0),'FR':(-.006,.440-.04*(i%2),.010,0),'BL':(.008,0,.055),'BR':(.008,0,.055)},tail=(44,8,0,0,0),sway=fast(i/4,28))) for i in range(8)])
    # Teeth first, and very fast. It does not bite, it only nearly does.
    r.clip('nip',16,[(0,P(move=(0,-.060,-.040),neck=24,head=(-20,0,0),tail=up)),(4,P(move=(0,-.020,.080),hips=-6,neck=40,head=(-22,0,0),jaw=26,ears=30,feet={'FL':(0,.03,.14,20),'FR':(0,.03,.14,20)},tail=up)),(7,P(move=(0,-.020,.090),neck=40,head=(-20,0,0),jaw=2,ears=30,feet={'FL':(0,0,.14),'FR':(0,0,.14)},tail=up)),(15,P(tail=hung))],loop=False)
    r.save()

if __name__=='__main__':
    todo=[horse,cow,sheep,collie];names=[v for v in sys.argv[1:] if v!='moves']
    if 'moves' not in sys.argv:
        for f in todo:
            if not names or f.__name__ in names:f()
    moves()
