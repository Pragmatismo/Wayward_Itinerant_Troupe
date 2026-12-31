"""The bodies of the animals: a cat, a herring gull, a pelican and a small macaque. Motions are in animal_motion.py."""
import math
import sys
import numpy as np
from animal_kit import Animal,mix,noise,rgb,step

def lerp(a,b,t):return [x+(y-x)*t for x,y in zip(a,b)]

# ------------------------------------------------------------------ four legs
def cat():
    a=Animal('cat')
    a.bone('root',None,0,0,0);a.bone('hips','root',0,.222,-.120);a.bone('spine','hips',0,.228,-.045);a.bone('chest','spine',0,.226,.050)
    a.bone('neck','chest',0,.248,.135);a.bone('head','neck',0,.305,.190);a.bone('jaw','head',0,.303,.215);a.pair('ear','head',.032,.358,.196,False)
    a.pair('arm','chest',.034,.205,.112,False);a.pair('fore','arm',.037,.122,.090);a.pair('paw','fore',.034,.036,.106)
    a.pair('thigh','hips',.036,.205,-.120,False);a.pair('shin','thigh',.043,.124,-.082);a.pair('hock','shin',.038,.078,-.166);a.pair('toe','hock',.038,.020,-.146)
    T=[-.176,-.236,-.296,-.356,-.412,-.462]
    for i in range(5):a.bone('tail%d'%(i+1),'tail%d'%i if i else 'hips',0,.246-.004*i,T[i])
    a.cone('hips',(0,.222,-.128),(0,.216,-.050),.053,.054,k=.03);a.cone('spine',(0,.212,-.050),(0,.208,.045),.055,.056,k=.03);a.cone('chest',(0,.208,.050),(0,.216,.122),.057,.050,k=.03)
    a.cone('chest',(0,.236,.095),(0,.262,.150),.043,.040,k=.03);a.cone('neck',(0,.258,.145),(0,.300,.186),.040,.040,k=.03)
    a.ball('head',(0,.328,.203),(.053,.045,.050),tag='head',k=.018);a.both(a.ball,'head',(.024,.313,.226),(.028,.025,.025),tag='head',k=.016)
    a.both(a.ball,'head',(.0125,.3055,.2495),(.0155,.0125,.0135),tag='muzzle',k=.010);a.ball('head',(0,.322,.240),(.013,.013,.019),tag='head',k=.012);a.ball('jaw',(0,.2945,.2435),(.0125,.0085,.012),tag='muzzle',k=.008)
    a.both(a.cone,'ear',(.030,.352,.196),(.042,.400,.190),.0215,.0045,flat=(1,1,.52),group='ear',k=.008)
    for s in (1,-1):a.cut((s*.0315,.357,.2095),(s*.0415,.391,.2015),.0125,.0025,flat=(1,1,.62))
    # legs
    a.both(a.cone,'arm',(.034,.212,.108),(.037,.128,.092),.034,.0205,group='fore',k=.02);a.both(a.cone,'fore',(.037,.124,.091),(.034,.042,.106),.0205,.0135,group='fore',k=.014)
    a.both(a.ball,'paw',(.034,.0165,.119),(.0175,.0150,.0225),group='fore',tag='paw',k=.012)
    for x in (-.0095,-.0032,.0032,.0095):a.both(a.ball,'paw',(.034+x,.0115,.1385-abs(x)*.45),.0062,group='fore',tag='paw',k=.004)
    a.both(a.cone,'thigh',(.032,.206,-.118),(.041,.136,-.092),.047,.030,group='hind',k=.02);a.both(a.cone,'shin',(.042,.130,-.090),(.038,.082,-.160),.027,.0135,group='hind',k=.016)
    a.both(a.cone,'hock',(.038,.078,-.164),(.038,.026,-.147),.0130,.0120,group='hind',k=.012);a.both(a.ball,'toe',(.038,.0145,-.130),(.0168,.0135,.0245),group='hind',tag='paw',k=.012)
    for x in (-.009,-.003,.003,.009):a.both(a.ball,'toe',(.038+x,.0110,-.1085-abs(x)*.45),.0060,group='hind',tag='paw',k=.004)
    for i in range(5):a.cone('tail%d'%(i+1),(0,.246-.004*i,T[i]+.004),(0,.242-.004*i,T[i+1]),.0150-.0008*i,.0142-.0008*i,group='tail',k=.012)
    # face
    for s in (1,-1):a.eye('head',np.array((s*.0232,.3330,.2435)),.0112,(s*.42,.05,1),'eyes','slit',size=.86)
    a.tube('head',(0,.3155,.2590),(0,.3115,.2640),.0062,.0034,'nose',8,(1,.8),.35)
    for s in (1,-1):
        for i in range(4):
            q=np.array((s*.017,.3045-.0035*i,.254));e=q+np.array((s*.052,.012-.009*i,.004-.006*i));a.tube('head',q,e,.00055,.00025,'f3efe6',3,cap=False);a.extras[-1]['fine']=True
    def paint(p,n,tag,c):
        x,y,z=p.T;base,dark,pale=rgb(c['base']),rgb(c['dark']),rgb(c['pale']);w=noise(p,55,3);o=np.tile(base,(len(p),1));head=np.isin(tag,('head','muzzle','ear'))
        leg=np.isin(tag,('fore','hind','paw'));tail=tag=='tail';kind=c['kind']
        if kind in('tabby','calico','plain'):
            o=mix(o,pale,step(.35,-.75,n[:,1]+.25*w)*(~leg&~tail)*.8)
        if kind=='tabby':
            wave=np.sin((z+.020*np.abs(x)/.05+.010*w)*165)
            stripe=step(.15,.75,wave)*step(-.35,.25,n[:,1]+.1*w)*(~head)*(~leg)*(~tail)
            stripe=np.maximum(stripe,step(.0085,.004,np.abs(x))*(n[:,1]>.3)*(~head))
            stripe=np.maximum(stripe,step(.2,.8,np.sin((y+.006*w)*190))*leg*(y>.045)*.85);stripe=np.maximum(stripe,step(.0,.6,np.sin(z*128+1))*tail)
            crown=head*step(.340,.350,y);stripe=np.maximum(stripe,crown*step(.25,.8,np.cos(np.abs(x)*330)));stripe=np.maximum(stripe,head*(np.abs(x)>.030)*step(.3,.8,np.sin((y-.2*z)*330))*(y<.335)*.7)
            o=mix(o,dark,stripe*.85)
        if kind=='calico':
            v=noise(p,26,11);u=noise(p,24,5);o=mix(o,rgb(c['dark']),step(.10,.20,v));o=mix(o,rgb(c['patch']),step(.12,.22,u)*(v<.12))
        if 'socks' in c:
            white=rgb(c['socks']);bib=(z>.085)*step(.55,.25,n[:,1]*.9+(.5-n[:,2])*.4+.12*w)*(y<.300)*(~leg);o=mix(o,white,bib);o=mix(o,white,step(.052,.040,y+.004*w)*leg)
            o=mix(o,white,np.isin(tag,('muzzle',))*1.);blaze=(tag=='head')*step(.012,.007,np.abs(x)-.10*np.maximum(.330-y,0)*3)*(z>.225);o=mix(o,white,blaze*1.)
            o=mix(o,white,tail*step(-.425,-.440,z))
        o=mix(o,pale,(tag=='muzzle')*.7*(kind=='tabby'));o=mix(o,rgb('d99a94'),(tag=='ear')*step(.25,.6,n[:,2])*(z>.196)*.55)
        return o*(1+.045*noise(p,210,8)[:,None])
    a.save({'Brown tabby':dict(kind='tabby',base='b89c78',dark='5c4835',pale='e6d6ba',eyes='a9bd4f',nose='b5706a',socks='f4eee2'),
        'Ginger':dict(kind='tabby',base='dda566',dark='bd7a41',pale='f5dfba',eyes='d7a33a',nose='d98d84'),
        'Black':dict(kind='plain',base='38353c',dark='27252b',pale='46434b',eyes='d9c04a',nose='2c2629'),
        'Black and white':dict(kind='plain',base='38353b',dark='27252b',pale='423f46',eyes='8fbf5a',nose='d9958f',socks='f7f3ea'),
        'Tortoiseshell and white':dict(kind='calico',base='f6f1e6',dark='2e292a',patch='d8a062',pale='fbf8f1',eyes='b3bd55',nose='d9958f'),
        'Grey':dict(kind='plain',base='8a9099',dark='5f656e',pale='a3a9b0',eyes='d7b448',nose='6d6a72')},paint,.0058,.0115)

# ------------------------------------------------------------------ feathers
def gull():
    a=Animal('gull')
    a.bone('root',None,0,0,0);a.bone('body','root',0,.185,-.01);a.bone('neck','body',0,.225,.095);a.bone('head','neck',0,.300,.128);a.bone('beak','head',0,.300,.165);a.bone('tail','body',0,.192,-.140)
    a.pair('thigh','body',.036,.150,.0,False);a.pair('shank','thigh',.036,.088,-.012);a.pair('foot','shank',.036,.012,.0)
    a.pair('fold','body',.050,.215,.060,False);a.pair('wing','body',.045,.222,.045,False);a.pair('wrist','wing',.200,.222,.060);a.pair('tip','wrist',.385,.222,.035)
    a.cone('body',(0,.188,.050),(0,.182,-.055),.071,.062,k=.04);a.cone('body',(0,.183,-.060),(0,.193,-.150),.052,.020,k=.04);a.ball('body',(0,.176,.050),(.066,.068,.062),k=.04)
    a.cone('neck',(0,.215,.075),(0,.285,.118),.049,.036,k=.04);a.ball('head',(0,.312,.134),(.036,.035,.042),tag='head',k=.03);a.ball('head',(0,.303,.160),(.022,.021,.026),tag='head',k=.018)
    a.both(a.cone,'thigh',(.034,.150,.002),(.036,.100,-.010),.024,.011,group='thigh',k=.02)
    # Folded wings lie along the back, tips crossed over the tail.
    a.both(a.cone,'fold',(.056,.212,.062),(.056,.200,-.060),.030,.033,group='fold',flat=(.50,1.25,1),k=.02);a.both(a.cone,'fold',(.055,.198,-.060),(.018,.203,-.215),.031,.008,group='fold',flat=(.50,1.0,1),k=.02)
    for s in (1,-1):
        S='L' if s>0 else 'R'
        a.eye('head',np.array((s*.0268,.3185,.1490)),.0072,(s*1,.05,.45),'eyes','round',size=.92)
        # Webbed feet.
        a.tube('shank_'+S,(s*.036,.100,-.012),(s*.036,.012,.0),.0050,.0046,'legs',7);f=np.array((s*.036,.006,.0));toes=[f+np.array(v) for v in ((-.026,-.002,.044),(0,-.002,.054),(.026,-.002,.044))]
        for t in toes:a.tube('foot_'+S,f,t,.0044,.0024,'legs',5)
        a.tube('foot_'+S,f,f+np.array((0,.001,-.016)),.0034,.0018,'legs',5);a.add('foot_'+S,[f,*toes],[(0,1,0)]*4,[[0,1,2],[0,2,3]],'web',double=True)
        # The spread wing, a bent sheet of feathers with a top and an underneath.
        U,V=26,7;p=[];top=[];under=[];bones={k:[] for k in ('wing_'+S,'wrist_'+S,'tip_'+S)}
        grey,white,black=rgb('aab4bd'),rgb('fbfbf7'),rgb('1d1f22')
        for i in range(U+1):
            u=i/U;x=.040+.560*u;lead=.075+.030*math.sin(min(1,u/.36)*math.pi/2)-.150*max(0,u-.40)**1.35*2.1;chord=(.150-.018*u)*(1 if u<.55 else 1-.86*((u-.55)/.45)**1.8)
            trail=.010*abs(math.sin(u*math.pi*13))*(u>.05)
            for j in range(V+1):
                v=j/V;p.append((s*x,.222+.012*math.sin(math.pi*v)*(1-.7*u)-.006*v,lead-chord*v-(trail if j==V else 0)))
                c=grey if v<.86 else white
                if u>.70:c=black if (u+v*.10)>.76 else grey*.8+black*.2
                if u>.93 and v<.8 or .845<u<.885 and .15<v<.6:c=white if u<.985 else black
                top.append(c);under.append(white*.93 if u<.80 else black*1.4)
                k=np.clip((x-.170)/.06,0,1);m=np.clip((x-.355)/.06,0,1);bones['wing_'+S].append(1-k);bones['wrist_'+S].append(k*(1-m));bones['tip_'+S].append(k*m)
        q=lambda i,j:i*(V+1)+j;f=[t for i in range(U) for j in range(V) for t in ([q(i,j),q(i+1,j),q(i,j+1)],[q(i+1,j),q(i+1,j+1),q(i,j+1)])]
        p=np.array(p);bones={k:np.array(v) for k,v in bones.items()}
        for lift,normal,c in ((.0028,(0,1,0),top),(-.0028,(0,-1,0),under)):
            P=p+np.array((0,1,0))*lift*np.sin(np.linspace(0,1,V+1)*math.pi).reshape(1,-1).repeat(U+1,0).reshape(-1,1);N=[normal]*len(p);a.add(bones,P,N,Animal.facing(P,N,f),np.array(c))
    # Tail fan.
    U=8;p=[(0,.194,-.120)]+[(.062*math.sin(t),.194,-.128-.105*math.cos(t)) for t in np.linspace(-.62,.62,U+1)];a.add('tail',p,[(0,1,0)]*len(p),Animal.facing(p,[(0,1,0)]*len(p),[[0,i+1,i+2] for i in range(U)]),'fbfbf7',double=True)
    a.tube('head',(0,.3075,.176),(0,.3065,.212),.0105,.0075,'bill',10,(.72,1),.3);a.tube('head',(0,.3065,.212),(0,.2985,.226),.0075,.0026,'bill',10,(.72,1),.3)
    a.tube('beak',(0,.2990,.172),(0,.2965,.206),.0078,.0055,'bill',8,(.72,1),.3);a.tube('beak',(0,.2965,.204),(0,.2965,.215),.0058,.0024,'spot',8,(.72,1),.3)
    def paint(p,n,tag,c):
        x,y,z=p.T;o=np.tile(rgb(c['body']),(len(p),1));f=tag=='fold';o[f]=rgb(c['back']);o=mix(o,rgb(c['back']),(tag=='body')*step(.55,.8,n[:,1])*(z<.055)*(z>-.12))
        o=mix(o,rgb('fbfbf7'),f*step(-.095,-.105,z)*(y<.200)*1.);tips=f*step(-.120,-.130,z);o=mix(o,rgb(c['tips']),tips);o=mix(o,rgb('fbfbf7'),f*(z<-.13)*step(.75,.95,np.sin(z*210)))
        if 'speck' in c:o=mix(o,rgb(c['speck']),step(.05,.45,noise(p,120,4))*(.75 if True else 0))
        return o*(1+.02*noise(p,170,8)[:,None])
    a.save({'Herring gull':dict(body='fbfaf6',back='aab4bd',tips='1d1f22',bill='f2c23c',spot='d8402c',legs='e9a59a',web='eab4a8',eyes='f0dc7a'),
        'Black-headed gull':dict(body='fbfaf6',back='b9c2ca',tips='202226',bill='a5342a',spot='a5342a',legs='a5342a',web='b04a3e',eyes='2a1c18'),
        'Young gull':dict(body='d9cfc0',back='a3927d',tips='2c2622',bill='4a4142',spot='2f292a',legs='d3a69a',web='d9b3a8',eyes='2a2320',speck='8c7a66')},paint,.0062,.0125)

def pelican():
    """Mostly bill. The same joints as the gull, and one more for the pouch."""
    a=Animal('pelican')
    a.bone('root',None,0,0,0);a.bone('body','root',0,.42,-.02);a.bone('neck','body',0,.52,.20);a.bone('head','neck',0,.86,.21);a.bone('beak','head',0,.852,.275);a.bone('pouch','beak',0,.838,.36);a.bone('tail','body',0,.44,-.31)
    a.pair('thigh','body',.082,.34,.0,False);a.pair('shank','thigh',.082,.19,-.022);a.pair('foot','shank',.082,.022,.0)
    a.pair('fold','body',.115,.50,.12,False);a.pair('wing','body',.10,.505,.10,False);a.pair('wrist','wing',.46,.505,.135);a.pair('tip','wrist',.86,.505,.07)
    a.cone('body',(0,.425,.10),(0,.415,-.14),.152,.136,k=.08);a.cone('body',(0,.415,-.14),(0,.445,-.33),.112,.040,k=.08);a.ball('body',(0,.395,.10),(.142,.150,.132),k=.08)
    a.cone('neck',(0,.47,.17),(0,.61,.262),.092,.060,k=.07);a.cone('neck',(0,.61,.262),(0,.745,.205),.058,.048,k=.05);a.cone('neck',(0,.745,.205),(0,.85,.210),.048,.044,k=.05)
    a.ball('head',(0,.880,.232),(.054,.052,.074),tag='head',k=.05);a.ball('head',(0,.866,.292),(.036,.036,.042),tag='head',k=.03)
    a.both(a.cone,'thigh',(.078,.34,.004),(.082,.215,-.018),.052,.024,group='thigh',k=.04)
    a.both(a.cone,'fold',(.128,.49,.13),(.130,.46,-.12),.064,.072,group='fold',flat=(.46,1.25,1),k=.04);a.both(a.cone,'fold',(.128,.46,-.12),(.040,.465,-.43),.068,.016,group='fold',flat=(.46,1.0,1),k=.04)
    for i in range(7):t=(i-3)*.13;a.tube('head',(.012*(i-3),.900,.180),(.018*(i-3),.880-.012*abs(i-3),.105),.010,.003,'crest',5)
    for s in (1,-1):
        S='L' if s>0 else 'R'
        a.eye('head',np.array((s*.0415,.886,.262)),.0115,(s*1,.05,.35),'eyes','round',size=.92)
        a.tube('shank_'+S,(s*.082,.215,-.020),(s*.082,.022,.0),.0125,.0110,'legs',8);f=np.array((s*.082,.010,.0));toes=[f+np.array(v) for v in ((-.060,-.004,.095),(0,-.004,.125),(.060,-.004,.095))]
        for t in toes:a.tube('foot_'+S,f,t,.0105,.0050,'legs',6)
        a.tube('foot_'+S,f,f+np.array((0,.002,-.040)),.0085,.0040,'legs',5);a.add('foot_'+S,[f,*toes],[(0,1,0)]*4,[[0,1,2],[0,2,3]],'web',double=True)
        U,V=30,8;p=[];which=[[],[]];light=[[],[]];bones={k:[] for k in ('wing_'+S,'wrist_'+S,'tip_'+S)}
        for i in range(U+1):
            u=i/U;x=.092+1.13*u;lead=.155+.055*math.sin(min(1,u/.33)*math.pi/2)-.27*max(0,u-.42)**1.4*1.6;chord=(.345-.05*u)*(1 if u<.60 else 1-.72*((u-.60)/.40)**1.9)
            for j in range(V+1):
                v=j/V;finger=.055*abs(math.sin(u*math.pi*(9 if u<.7 else 15)))*(u>.06)*(1 if u<.7 else 1.9)*(j==V)
                p.append((s*x,.505+.026*math.sin(math.pi*v)*(1-.7*u)-.012*v,lead-chord*v-finger))
                dark=v>.52 and u>.03 or u>.66 and v>.16 or u>.88
                which[0].append(2 if dark else 0 if v<.30 else 1);light[0].append(1 if not dark else 1+.3*math.sin(u*90)**2);which[1].append(2 if v>.58 or u>.86 else 1);light[1].append(.94)
                k=np.clip((x-.40)/.13,0,1);m=np.clip((x-.79)/.13,0,1);bones['wing_'+S].append(1-k);bones['wrist_'+S].append(k*(1-m));bones['tip_'+S].append(k*m)
        q=lambda i,j:i*(V+1)+j;f=[t for i in range(U) for j in range(V) for t in ([q(i,j),q(i+1,j),q(i,j+1)],[q(i+1,j),q(i+1,j+1),q(i,j+1)])]
        p=np.array(p);bones={k:np.array(v) for k,v in bones.items()}
        for side,(lift,normal) in enumerate(((.006,(0,1,0)),(-.006,(0,-1,0)))):
            P=p+np.array((0,1,0))*lift*np.sin(np.linspace(0,1,V+1)*math.pi).reshape(1,-1).repeat(U+1,0).reshape(-1,1);N=[normal]*len(p)
            a.add(bones,P,N,Animal.facing(P,N,f),dict(names=['back','body','tips'],which=np.array(which[side]),light=np.array(light[side])))
    U=8;p=[(0,.448,-.27)]+[(.120*math.sin(t),.448,-.29-.15*math.cos(t)) for t in np.linspace(-.72,.72,U+1)];a.add('tail',p,[(0,1,0)]*len(p),Animal.facing(p,[(0,1,0)]*len(p),[[0,i+1,i+2] for i in range(U)]),'body',double=True)
    # A lid, and a bag under it.
    a.tube('head',(0,.872,.300),(0,.856,.500),.034,.024,'bill',12,(1,.46),.25);a.tube('head',(0,.856,.500),(0,.850,.655),.024,.019,'bill',12,(1,.42),.25);a.tube('head',(0,.850,.655),(0,.824,.690),.015,.006,'hook',9,(1,.7),.3)
    for s in (1,-1):a.tube('beak',(s*.027,.846,.300),(s*.011,.834,.655),.0065,.0050,'bill',7,(1,1),.25)
    U,V=14,10;p=[];n=[]
    for i in range(U+1):
        u=i/U;z=.285+.375*u;w=.030*(1-u)+.010*u;deep=.012+.070*math.sin(math.pi*min(1,u*1.05)**.62)
        for j in range(V+1):
            t=math.pi*j/V;p.append((w*math.cos(t),.846-.012*u-deep*math.sin(t),z));n.append((math.cos(t),-math.sin(t)-.2,0))
    q=lambda i,j:i*(V+1)+j;f=[t for i in range(U) for j in range(V) for t in ([q(i,j),q(i+1,j),q(i,j+1)],[q(i+1,j),q(i+1,j+1),q(i,j+1)])]
    a.add('pouch',p,n,Animal.facing(p,n,f),'pouch',double=True,shine=.2)
    def paint(p,n,tag,c):
        x,y,z=p.T;o=np.tile(rgb(c['body']),(len(p),1));f=tag=='fold';o[f]=rgb(c['back']);o=mix(o,rgb(c['tips']),f*step(-.10,-.16,z)*step(.475,.445,y-.0*z))
        o=mix(o,rgb(c['tips']),f*step(-.27,-.30,z));o=mix(o,rgb(c['crown']),(y>.70)*step(.70,.80,y)*(tag!='fold'))
        o=mix(o,rgb(c['skin']),(tag=='head')*step(.250,.275,z)*step(.045,.030,np.abs(y-.880)))
        o=mix(o,rgb(c['chest']),(tag=='body')*step(.12,.20,z)*.45)
        return o*(1+.02*noise(p,80,8)[:,None])
    a.save({'White':dict(body='faf6f0',back='fbf8f3',tips='24252b',crown='fdf3ea',chest='f6e3b8',skin='f0b48f',bill='e9c169',hook='c8483c',pouch='f3a53c',crest='fbf3e6',legs='e88f56',web='ee9d66',eyes='7a2c1c'),
        'Dalmatian':dict(body='dfe2e4',back='cfd5da',tips='4a4e57',crown='e9ebec',chest='ece2c8',skin='e3b6a0',bill='8f8b84',hook='d98a3a',pouch='e2552e',crest='f1f1ee',legs='55585e',web='62666c',eyes='e8dfb8'),
        'Brown':dict(body='7d7266',back='8d8478',tips='332e2c',crown='f3e6bd',chest='5d4a3e',skin='5f5a57',bill='b8a58a',hook='d98a3a',pouch='6d4a3a',crest='7a3f26',legs='2f2d30',web='3a383c',eyes='cfe3ea')},paint,.0135,.027)

# ------------------------------------------------------------------ a macaque
def monkey():
    a=Animal('macaque')
    a.bone('root',None,0,0,0);a.bone('hips','root',0,.262,-.115);a.bone('spine','hips',0,.270,-.040);a.bone('chest','spine',0,.275,.045);a.bone('neck','chest',0,.300,.115);a.bone('head','neck',0,.345,.150);a.bone('jaw','head',0,.352,.180);a.pair('ear','head',.055,.378,.150,False)
    a.pair('arm','chest',.052,.272,.085,False);a.pair('fore','arm',.062,.160,.070);a.pair('hand','fore',.058,.040,.085)
    a.pair('thigh','hips',.045,.245,-.115,False);a.pair('shin','thigh',.060,.145,-.075);a.pair('foot','shin',.055,.038,-.130)
    T=[-.165,-.235,-.305,-.375,-.440,-.500]
    for i in range(5):a.bone('tail%d'%(i+1),'tail%d'%i if i else 'hips',0,.275,T[i])
    a.cone('hips',(0,.258,-.118),(0,.258,-.045),.056,.057,k=.03);a.cone('spine',(0,.255,-.045),(0,.258,.040),.059,.062,k=.03);a.cone('chest',(0,.262,.040),(0,.280,.100),.064,.052,k=.03);a.cone('neck',(0,.290,.105),(0,.345,.145),.044,.044,k=.03)
    a.ball('head',(0,.385,.152),(.060,.056,.057),tag='head',k=.02);a.ball('head',(0,.398,.140),(.056,.050,.050),tag='head',k=.02);a.both(a.ball,'head',(.034,.362,.170),(.028,.026,.026),tag='head',k=.018)
    # A bare face: heart shaped, with a soft brow and a small muzzle.
    a.ball('head',(0,.362,.196),(.027,.021,.026),tag='face',k=.014);a.both(a.ball,'head',(.020,.385,.188),(.022,.020,.016),tag='face',k=.012);a.both(a.ball,'head',(.019,.4035,.190),(.019,.0085,.013),tag='face',k=.010);a.ball('head',(0,.376,.203),(.0095,.013,.012),tag='face',k=.010);a.ball('jaw',(0,.3435,.194),(.020,.0105,.021),tag='face',k=.009)
    a.both(a.ball,'ear',(.0635,.380,.150),(.013,.023,.019),group='ear',k=.01)
    for s in (1,-1):a.cut((s*.071,.386,.159),(s*.070,.372,.158),.0085,.0075,k=.005)
    a.both(a.cone,'arm',(.050,.270,.084),(.062,.166,.071),.036,.0225,group='arm',k=.02);a.both(a.cone,'fore',(.062,.162,.071),(.058,.048,.084),.0225,.0145,group='arm',k=.015)
    a.both(a.ball,'hand',(.058,.020,.096),(.0165,.0110,.0205),group='arm',tag='palm',k=.010)
    for i,x in enumerate((-.0115,-.0038,.0038,.0115)):a.both(a.cone,'hand',(.058+x*.9,.0150,.106),(.058+x*1.15,.0085,.131-abs(x)*.6),.0058,.0047,group='arm',tag='palm',k=.004)
    a.both(a.cone,'hand',(.045,.018,.092),(.033,.0100,.106),.0056,.0046,group='arm',tag='palm',k=.005)
    a.both(a.cone,'thigh',(.042,.240,-.112),(.060,.152,-.080),.050,.032,group='leg',k=.02);a.both(a.cone,'shin',(.060,.148,-.079),(.055,.045,-.128),.029,.0155,group='leg',k=.016)
    a.both(a.cone,'foot',(.055,.022,-.136),(.055,.014,-.088),.0145,.0130,group='leg',tag='palm',k=.012)
    for i,x in enumerate((-.0105,-.0035,.0035,.0105)):a.both(a.cone,'foot',(.055+x,.0130,-.088),(.055+x*1.15,.0085,-.062-abs(x)*.6),.0058,.0048,group='leg',tag='palm',k=.004)
    a.both(a.cone,'foot',(.044,.015,-.112),(.030,.0095,-.096),.0060,.0050,group='leg',tag='palm',k=.005)
    for i in range(5):a.cone('tail%d'%(i+1),(0,.275,T[i]+.004),(0,.275,T[i+1]),.0145-.0012*i,.0135-.0012*i,group='tail',k=.012)
    for s in (1,-1):
        a.eye('head',np.array((s*.0215,.3885,.1965)),.0128,(s*.24,.0,1),'eyes','round',size=1.04,white='2a1c14');a.tube('head',(s*.0042,.3735,.2135),(s*.0050,.3720,.2160),.0018,.0012,'3b2420',5)
    a.tube('head',(-.011,.3555,.2145),(.011,.3555,.2145),.0011,.0011,'8a4f48',5)
    def paint(p,n,tag,c):
        x,y,z=p.T;w=noise(p,60,3);o=np.tile(rgb(c['fur']),(len(p),1));body=np.isin(tag,('body','arm','leg','tail'))
        o=mix(o,rgb(c['belly']),step(.10,-.70,n[:,1]+.2*w)*(tag=='body'));o=mix(o,rgb(c['back']),step(.2,.9,n[:,1]+.15*w)*body);inner=np.sign(x)*n[:,0]<-.3;o=mix(o,rgb(c['belly']),(np.isin(tag,('arm','leg'))&inner)*.8)
        o=mix(o,rgb(c['back']),(tag=='tail')*step(.1,.7,n[:,1]));head=tag=='head';o=mix(o,rgb(c['crown']),head*step(.396,.436,y+.006*w));o=mix(o,rgb(c['belly']),head*step(.372,.355,y)*(z>.12)*.9)
        face=tag=='face';o[face]=rgb(c['face']);o=mix(o,rgb(c['blush']),face*step(.030,.006,np.hypot(np.abs(x)-.024,y-.368))*.30);o=mix(o,rgb(c['fur']),face*step(.408,.413,y));o[tag=='palm']=rgb(c['palm']);e=tag=='ear';o[e]=rgb(c['face'])*.94;o=mix(o,rgb(c['fur']),e*step(.152,.143,z))
        return o*(1+.05*noise(p,230,8)[:,None]*(~face)[:,None])
    a.save({'Brown':dict(fur='b3936c',back='977853',belly='e6d8bf',crown='85663f',face='f0cbb8',blush='e8a596',palm='6b4c40',eyes='8a5a2c'),
        'Golden':dict(fur='d4ae74',back='bd935a',belly='f2e6cb',crown='a67b42',face='f4d2c0',blush='eaa99a',palm='7a5a4a',eyes='94632e'),
        'Grey':dict(fur='a39d94',back='87817a',belly='dcd6cb',crown='6d6761',face='ebc6b5',blush='dea092',palm='574943',eyes='7c5230')},paint,.0060,.0120)

if __name__=='__main__':
    want=sys.argv[1:]
    for f in (cat,gull,pelican,monkey):
        if not want or f.__name__ in want:f()
