"""Clothes left about, laid out or put away: heaps, single garments, footwear,
accessories and the laundry bag. Original work for Wayward and forks."""
import base64
import math
import re
import zlib
from PIL import Image, ImageDraw
import numpy as np
from kit_recipe import asset, part, parts, place, root, stem, thumbnail, turned
import garment_art as art
import party_hats

FOLDER='props/clothing';TAGS='indoor clothes clothing laundry bedroom changing-room '
LEATHER='8a5230';BLACK='2a2830';CREAM='f5ecd6';RED='cf4440';TEAL='1f8582';NAVY='24385a';GOLD='f0b23f';STEEL='a3aba8';BRASS='cba667';WHITE='fbf7ec';GUM='c98d52';GREY='8d95a0';PINK='ef9bab'
SPAN=dict(wide=.710,long=.678,small=.322)
HEAPS={}
for k,v in re.findall(r'"(\w+)":"([^"]+)"',(root.parent/'character_editor/cloth_heaps.gd').read_text()):
    HEAPS[k]=np.cumsum(np.frombuffer(zlib.decompress(base64.b64decode(v)),'<i2').reshape(37,21,3).astype(float),0)/4000

def kind(name):
    w,l=art.size(name);return 'small' if w*l<.2 or max(w,l)<.5 else 'long' if l>w*1.35 else 'wide'

class Prints:
    """Pack garments into one picture and remember where each one is."""
    def __init__(s,names,ppm):
        ims=sorted(((art.art(n,ppm),n) for n in dict.fromkeys(names)),key=lambda q:-q[0].height);W=max(max(i.width for i,_ in ims),int(math.sqrt(sum((i.width+6)*(i.height+6) for i,_ in ims))*1.12));x=y=h=0;at=[]
        for im,n in ims:
            if x and x+im.width>W:x=0;y+=h+6;h=0
            at.append((im,n,x,y));x+=im.width+6;h=max(h,im.height)
        s.im=Image.new('RGBA',(W,y+h),(128,120,110,0));s.at={}
        for im,n,x,y in at:s.im.paste(im,(x,y));s.at[n]=[round(x/W,5),round(y/s.im.height,5),round(im.width/W,5),round(im.height/s.im.height,5)]
        s.png=art.encode(s.im,128 if len(ims)>2 else 64)

def cloth(name,rect,lie='flat',x=0,y=0,z=0,yaw=0,heap=None,scale=1,**k):
    w,l=art.size(name);o={'size':[round(w,3),round(l,3)],'cut':True,'heap':heap or kind(name)+'_a'}
    if rect!=[0,0,1,1]:o['rect']=rect
    if lie=='heap':
        o['lie']='heap';p=HEAPS[o['heap']];f=o['heap'].split('_')[0];q=scale*(math.sqrt(w*l)/SPAN[f] if f in SPAN else 1)
        if scale!=1:o['scale']=scale
        e=np.ptp(p,axis=(0,1))*q;dims=(e[0],e[1],e[2])
    else:
        fold=k.get('fold',0);crease=k.get('crease',0);o.update(k);dims=(w/(2 if crease else 1),.012+.007*(2**math.ceil(fold)*(2 if crease else 1)),l/2**math.ceil(fold))
    parts.append(['cloth','ffffff',round(x,4),round(y+dims[1]/2,4),round(z,4),*[round(float(v),4) for v in dims],yaw,.96,0,0,o])

def fold_up(name,rect,**k):
    """Shirts and dresses fold with the sleeves behind and the collar on top. Trousers fold leg to leg."""
    w,l=art.size(name)
    if kind(name)=='small':return cloth(name,rect,fold=1 if l>.3 else 0,crease=1,**k)
    if name in LEGS:return cloth(name,rect,fold=2 if l>.6 else 1,crease=1,**k)
    use=min(w,.40)/w;u,v,rw,rh=rect;cloth(name,rect,fold=2 if l>.85 else 1,**k);r=parts[-1];o=r[12]
    o['size']=[round(w*use,3),o['size'][1]];o['rect']=[round(u+rw*(1-use)/2,5),round(v+rh,5),round(rw*use,5),round(-rh,5)];r[5]=round(w*use,4)
LEGS={'Jeans','Chinos','Joggers','Shorts','Pyjama bottoms','Work trousers','Black jeans','Pale jeans','Denim shorts','Beach shorts','Striped pyjamas','White shorts','Olive chinos','Necktie','Scarf',*art.SWIM}

def picture(rows,im,rects=None):
    """Small angled view that understands cloth, lofts and the plain shapes."""
    faces=[];plain=[]
    ca,sa,cp,sp=math.cos(.5),math.sin(.5),math.cos(.75),math.sin(.75)
    def view(q):x=q[0]*ca-q[2]*sa;z=q[0]*sa+q[2]*ca;return (x,-(q[1]*cp-z*sp),z*cp+q[1]*sp)
    px=im.convert('RGBA').load() if im else None
    for r in rows:
        if r[0]=='cloth':
            o=r[12];w,l=o['size'];f=o['heap'].split('_')[0]
            if o.get('lie')=='heap':P=HEAPS[o['heap']]*o.get('scale',1)*(math.sqrt(w*l)/SPAN[f] if f in SPAN else 1)
            else:
                P=np.zeros((37,21,3));P[...,0]=np.linspace(-r[5]/2,r[5]/2,21);P[...,2]=np.linspace(-r[7]/2,r[7]/2,37)[:,None];P[...,1]=r[6]
            a=math.radians(r[8]);X=P[...,0]*math.cos(a)+P[...,2]*math.sin(a);Z=-P[...,0]*math.sin(a)+P[...,2]*math.cos(a);P=np.stack([X+r[2],P[...,1]+r[3]-r[6]/2,Z+r[4]],-1);R=o.get('rect',[0,0,1,1])
            for i in range(36):
                for j in range(20):
                    u=int((R[0]+R[2]*(j+.5)/20)*(im.width-1));v=int((R[1]+R[3]*(i+.5)/36)*(im.height-1));c=px[u,v]
                    if c[3]<128:continue
                    q=[P[i,j],P[i,j+1],P[i+1,j+1],P[i+1,j]];n=np.cross(q[1]-q[0],q[3]-q[0]);n/=np.linalg.norm(n)+1e-9;f=.62+.42*abs(n[1]*.8+n[0]*.4)
                    faces.append((q,tuple(min(255,int(k*f)) for k in c[:3])))
        elif r[0]=='loft':
            m=turned(r[11],0,0);y,t,p=(math.radians(v) for v in(r[8],r[10],r[11]))
            Ry=np.array([[math.cos(y),0,math.sin(y)],[0,1,0],[-math.sin(y),0,math.cos(y)]]);Rz=np.array([[math.cos(t),-math.sin(t),0],[math.sin(t),math.cos(t),0],[0,0,1]]);Rx=np.array([[1,0,0],[0,math.cos(p),-math.sin(p)],[0,math.sin(p),math.cos(p)]]);M=Ry@Rz@Rx
            g=[[M@np.array([q[1]+q[3]*math.sin(i*math.tau/20),q[0],q[2]+q[4]*math.cos(i*math.tau/20)])+np.array(r[2:5]) for i in range(20)] for q in r[12]['rows']]
            for a,b,q in zip(g,g[1:],r[12]['rows'][1:]):
                for i in range(20):
                    v=[a[i-1],a[i],b[i],b[i-1]];n=np.cross(v[1]-v[0],v[3]-v[0]);n/=np.linalg.norm(n)+1e-9;f=.66+.38*abs(n[1]*.7+n[0]*.5)
                    faces.append((v,tuple(min(255,int(int(q[5][k:k+2],16)*f)) for k in(0,2,4))))
        else:plain.append(r)
    for r in plain:
        a=[math.radians(v) for v in(r[8],r[10] if len(r)>10 else 0,r[11] if len(r)>11 else 0)]
        M=np.array([[math.cos(a[0]),0,math.sin(a[0])],[0,1,0],[-math.sin(a[0]),0,math.cos(a[0])]])@np.array([[math.cos(a[1]),-math.sin(a[1]),0],[math.sin(a[1]),math.cos(a[1]),0],[0,0,1]])@np.array([[1,0,0],[0,math.cos(a[2]),-math.sin(a[2])],[0,math.sin(a[2]),math.cos(a[2])]])
        c=[int(r[1][k:k+2],16) for k in(0,2,4)];H=np.array(r[5:8])/2;C=np.array(r[2:5])
        for ax in range(3):
            for s in(-1,1):
                e=[k for k in range(3) if k!=ax];v=[]
                for p,q in((-1,-1),(1,-1),(1,1),(-1,1)):
                    d=np.zeros(3);d[ax]=s;d[e[0]]=p*.92;d[e[1]]=q*.92;v.append(C+M@(d*H))
                f=.7+.35*abs((M[:,ax])[1]);faces.append((v,tuple(min(255,int(k*f)) for k in c)))
    V=[[view(p) for p in q] for q,_ in faces];xs=[p[0] for q in V for p in q];ys=[p[1] for q in V for p in q];k=150/max(max(xs)-min(xs),max(ys)-min(ys));cx,cy=(max(xs)+min(xs))/2,(max(ys)+min(ys))/2
    out=Image.new('RGBA',(160,160));d=ImageDraw.Draw(out)
    for q,(_,c) in sorted(zip(V,faces),key=lambda e:sum(p[2] for p in e[0])):d.polygon([(80+(p[0]-cx)*k,80+(p[1]-cy)*k) for p in q],fill=c+(255,))
    import io
    b=io.BytesIO();out.resize((40,40),Image.Resampling.LANCZOS).save(b,'PNG');return base64.b64encode(b.getvalue()).decode()

def kit(key,title,tags,make,variants,states,prints=None,folder=FOLDER,**k):
    icons={}
    for v in variants:
        parts.clear();make(v,states[0]);icons[v]=picture(list(parts),prints[v].im if prints else None)
    asset(key,title,folder,TAGS+tags,make,variants=tuple(variants),states=tuple(states),icon=icons,texture={v:prints[v].png for v in variants} if prints else None,**k)

# ------------------------------------------------------------------ heaps
PILES={
 'Mens casual':('Jeans Chinos',['Sunset T-shirt','Check shirt','Hoodie','Mint T-shirt'],['Boxer shorts','Navy boxers']),
 'Mens uniform':('Work trousers',['Housekeeping polo','Bellhop tunic','White shirt','Chef jacket'],['Navy boxers','Grey briefs']),
 'Mens underwear':(None,None,['Boxer shorts','Briefs','Navy boxers','White vest','Red briefs','Grey briefs']),
 'Womens casual':('Pale jeans|Summer dress',['Blouse','Pink T-shirt','Knitted jumper','Denim skirt'],['Knickers','Bra']),
 'Womens uniform':('Work trousers|Apron',['Housekeeping polo','White shirt','Bellhop tunic','Pleated skirt'],['White knickers','White bra']),
 'Womens underwear':(None,None,['Bra','Knickers','Plum knickers','Teal bra','White knickers','White bra']),
 'Mixed laundry':('Jeans|Evening dress',['Striped T-shirt','Tie-dye T-shirt','White shirt','Green jumper'],['Boxer shorts','Bra']),
 'Sportswear':('Joggers',['Sports top','White shorts','Navy T-shirt','Hoodie'],['Grey briefs','Red briefs']),
 'Nightwear':('Pyjama bottoms|Night dress',['Pyjama top','Lilac blouse','White T-shirt','Pyjama top'],['Knickers','Boxer shorts']),
 'Beachwear':('Summer dress',['Hawaiian shirt','Beach shorts','Vest','Shorts'],['Bikini bits','Swim briefs']),
 'Denim':('Jeans|Pale jeans|Black jeans',['Denim shirt','Denim shorts','Denim skirt','White T-shirt'],['Navy boxers','Briefs']),
 'Whites':('Striped pyjamas',['White shirt','White T-shirt','Chef jacket','White shorts'],['White knickers','White bra']),
 'Party clothes':('Evening dress|Black jeans',['Hawaiian shirt','Black T-shirt','Lilac blouse','Pleated skirt'],['Plum knickers','Red briefs']),
 'Winter woollies':('Scarf|Joggers',['Knitted jumper','Green jumper','Hoodie','Check shirt'],['Boxer shorts','Teal bra']),
}
def split(v):
    a=PILES[v][0]
    if a is None:return []
    return a.split('|') if '|' in a else ['Jeans','Chinos'] if a=='Jeans Chinos' else [a]
ORDER=dict(mix=['long','wide','wide','wide','small'],big=['long','wide','long','wide','wide','small','wide','small','small'],tiny=['small']*6)
def pile_prints(v):return Prints(split(v)+(PILES[v][1] or [])+PILES[v][2],165)
def pile(v,s):
    pr=PRINTS[v];pool=dict(long=split(v),wide=PILES[v][1] or [],small=PILES[v][2]);tiny=not pool['long'];count=dict(long=0,wide=0,small=0)
    def nxt(k):
        n=pool[k][count[k]%len(pool[k])];count[k]+=1;return n
    if s=='Folded':
        y=0
        for i,k in enumerate(['small']*6 if tiny else ['long','wide','wide','wide','small']):
            n=nxt(k);a=((i*37)%7-3)*.8;w,l=art.size(n);f=2 if k=='long' else 1
            if k=='small':fold_up(n,pr.at[n],x=(-.10 if tiny and i%2 else .10 if tiny else .02),y=y,yaw=a);y+=.020 if not tiny else (.022 if i%2 else 0)
            else:fold_up(n,pr.at[n],y=y,yaw=a);y+=parts[-1][6]+.004
        return
    m='tiny' if tiny else ('big' if s=='Big' else 'mix');reps=2 if tiny and s=='Big' else 1
    for r in range(reps):
        for i,k in enumerate(ORDER[m]):
            n=nxt(k);cloth(n,pr.at[n],'heap',heap=f'{m}_{i}',scale={'mix':.72,'big':.92,'tiny':.80}[m],y=.075*r,x=.05*r,yaw=70*r)

# ------------------------------------------------------------------ one garment
ARMS=dict(low='armful_pick_up',high='armful_pick_up_high')
GRAB=dict(low='clothes_pick_up',high='clothes_pick_up_high')
USES=[['clothes_inspect','Hold it up'],['clothes_fold','Fold it neatly'],['clothes_throw','Throw it down']]
def garment(v,s,pr=None):
    n=v;r=[0,0,1,1]
    if s=='Discarded':cloth(n,r,'heap',yaw=(hash_(n)%8)*40,heap=kind(n)+'_'+'ab'[hash_(n)%2])
    elif s=='Folded':fold_up(n,r)
    else:cloth(n,r,rumple=.22,heap=kind(n)+'_'+'ab'[hash_(n)%2])
def hash_(n):return sum(ord(c)*(i+3) for i,c in enumerate(n))

# ------------------------------------------------------------------ footwear, life size for the characters, toe towards +Z
def loft(rows,x=0,y=0,z=0,rough=.7,**k):
    q=[r[3] for r in rows];e=[r[4] for r in rows];lo,hi=rows[0][0],rows[-1][0]
    parts.append(['loft',rows[0][5],x,y,z,round(2*max(q),4),round(max(r[0] for r in rows)-min(r[0] for r in rows),4),round(2*max(e),4),0,rough,0,0,{'rows':[[*[round(v,4) for v in r[:5]],r[5]] for r in rows],**k}])

SHOES={'Trainers':(WHITE,RED,NAVY),'Canvas pumps':(TEAL,WHITE,CREAM),'Leather brogues':(LEATHER,'3b2a22','5b3522'),'Black lace-ups':(BLACK,'17161a',BLACK),'Lace-up boots':('965632','382d2c','f5c877'),'Deck shoes':(NAVY,WHITE,'985735'),
 'High heels':(RED,BLACK,RED),'Sandals':('b9743d','6b4526',GOLD),'Flip-flops':(TEAL,GOLD,'f8764f'),'Slippers':('b56a86',CREAM,PINK),'Work clogs':(WHITE,GREY,TEAL),'Wellingtons':('385846','1e3027','ccb467')}
def shoe(v,side=1):
    a,b,c=SHOES[v];base=[[0,0,.004,.045,.128,b],[.003,0,.004,.054,.140,b]]
    skew=lambda z:0
    def lace(n,y0,z0,dy,dz,w=.030):
        for i in range(n):part(0,y0+i*dy,z0-i*dz,w*2,.004,.007,WHITE if v!='Leather brogues' and v!='Black lace-ups' else '1f1b1a','padded',12*(-1)**i)
    dark='241f22'
    if v in('Trainers','Canvas pumps','Leather brogues','Black lace-ups','Deck shoes','Slippers','Work clogs','Lace-up boots','Wellingtons'):
        sole=.026 if v=='Trainers' else .016;W=.056;D=.144
        rows=base+[[sole,0,.004,W,D,b],[sole+.001,0,.004,W-.001,D-.001,c if v in('Trainers','Canvas pumps','Work clogs') else b],[sole+.006,0,.004,W-.002,D-.002,c if v=='Trainers' else a],[sole+.007,0,.004,W-.002,D-.003,a],[.045,0,.003,W-.004,D-.008,a],[.062,0,-.010,W-.007,D-.030,a]]
        if v in('Lace-up boots','Wellingtons'):
            tall=.20 if v=='Lace-up boots' else .30
            rows+=[[.080,0,-.035,.046,.085,a],[.100,0,-.055,.043,.062,a],[.13,0,-.060,.042,.056,a],[tall-.03,0,-.060,.047,.060,a],[tall-.028,0,-.060,.049,.062,c],[tall,0,-.060,.049,.062,c],[tall+.003,0,-.060,.043,.056,c],[tall-.02,0,-.060,.040,.052,dark],[.09,0,-.060,.030,.042,dark]]
        else:
            rows+=[[.076,0,-.034,W-.011,D-.058,a],[.086,0,-.046,.043,.076,a if v!='Slippers' else b],[.093,0,-.054,.040,.064,c],[.090,0,-.054,.034,.057,dark],[.045,0,-.050,.031,.055,dark],[.036,0,-.040,.002,.004,dark]]
        loft(rows,toe=.75)
        if v in('Trainers','Canvas pumps','Leather brogues','Black lace-ups','Deck shoes'):lace(4 if v!='Deck shoes' else 2,.074,.052,.0052,.017,.021)
        if v=='Lace-up boots':lace(3,.076,.044,.012,.017,.022);lace(4,.112,.0,.018,0,.020)
        if v=='Trainers':
            for s in(-1,1):
                f=len(parts);part(0,-.004,0,.003,.010,.075,b,'padded');place(f,(s*.0505,.052,.022),turned(-24,0,0))
        if v=='Canvas pumps':
            f=len(parts);part(0,0,0,.040,.012,.010,c,'padded');place(f,(0,.028,.143))
        if v=='Leather brogues':
            for i in range(7):t=math.radians(-60+i*20);part(.036*math.sin(t),.056-.004*abs(i-3)*.5,.085+.022*math.cos(t),.005,.004,.005,'d9a066','ball')
        if v=='Slippers':part(0,.060,.050,.045,.030,.045,WHITE,'ball')
        if v=='Work clogs':
            for i in range(3):
                for j in(-1,1):part(j*.020,.061-.004*i,.030+.028*i,.012,.008,.010,GREY,'ball')
    elif v=='High heels':
        rows=[[0,0,.075,.030,.055,b],[.004,0,.075,.040,.066,b],[.006,0,.074,.041,.067,a],[.030,0,.066,.038,.066,a],[.042,0,.052,.034,.055,a],[.044,0,.050,.029,.048,dark],[.022,0,.055,.024,.042,dark]];loft(rows,toe=.2)
        f=len(parts);part(0,-.004,0,.048,.008,.150,a,'padded');place(f,(0,.050,-.022),turned(26))
        loft([[.066,0,-.092,.026,.034,a],[.085,0,-.094,.031,.040,a],[.118,0,-.098,.030,.036,a],[.120,0,-.098,.026,.032,dark],[.090,0,-.092,.022,.030,dark]])
        stem((0,0,-.112),(0,.088,-.106),.0065,b)
    else:
        flop=v=='Flip-flops';loft(base+[[.012,0,.004,.056,.144,b],[.013,0,.004,.056,.144,c],[.018,0,.004,.056,.144,c],[.019,0,.004,.054,.141,a if not flop else c],[.024,0,.004,.053,.140,a if not flop else c],[.0245,0,.004,.001,.002,a if not flop else c]],toe=.55)
        if flop:
            for s in(-1,1):
                p=[(0,.026,.082),(s*.022,.048,.052),(s*.040,.044,.006),(s*.050,.022,-.034)]
                for q,r in zip(p,p[1:]):stem(q,r,.0052,a)
            part(0,.022,.082,.010,.012,.010,a,'ball')
        else:
            for z,h,w in((.070,.054,.012),(.030,.062,.014),(-.075,.060,.012)):
                for i in range(9):
                    t,u=math.pi*i/9,math.pi*(i+1)/9;f=len(parts);m=(t+u)/2;part(0,-.003,0,.024,.006,w*2,b);place(f,(.054*math.cos(m),.020+h*.72*math.sin(m),z),turned(0,0,math.degrees(math.atan2(h*.72*math.cos(m),-.054*math.sin(m)))))
            part(.040,.050,.030,.006,.020,.018,GOLD,'padded')
def shoes(v,s):
    if s in('Left shoe','Right shoe'):shoe(v);return
    tall=v in('Lace-up boots','Wellingtons');W=.054
    for i,(x,sgn) in enumerate(((.066,1),(-.066,-1))):
        f=len(parts);shoe(v,sgn)
        if s=='Tidy':place(f,(x,0,0),turned(0,2*sgn))
        elif i==0:place(f,(.10,0,-.03),turned(0,38))
        else:place(f,(-.10,W+.004,.05),[[sum(a*b for a,b in zip(r,c)) for c in zip(*turned(0,0,86))] for r in turned(0,-62)])

# ------------------------------------------------------------------ socks
def socks(v,s):
    n='sock '+v;pal=dict(Sports=(WHITE,RED),Black=(BLACK,'4a4958'),Stripy=(TEAL,GOLD),Argyle=('6d3a63',PINK),Spotty=(PINK,WHITE),Hotel=(CREAM,TEAL))[v]
    R=[0,0,1,1]
    if s=='Discarded':cloth(n,R,'heap',x=-.07,z=.02,heap='small_a',yaw=30,scale=1.3);cloth(n,R,'heap',x=.09,z=-.03,heap='small_b',yaw=130,scale=1.3)
    elif s=='Laid out':cloth(n,R,x=-.09,yaw=6,rumple=.15);cloth(n,R,x=.09,yaw=-5,rumple=.15)
    elif s=='Tidy':
        a,b=pal;loft([[.0,0,0,.030,.036,a],[.008,0,0,.047,.052,a],[.030,0,0,.054,.060,a],[.052,0,0,.048,.053,a],[.062,0,0,.034,.038,a],[.063,0,0,.037,.041,b],[.072,0,0,.036,.040,b],[.073,0,0,.028,.030,a],[.066,0,0,.010,.012,a]],wave=[.035,7],rough=.95)
        for i in range(3):stem((-.045+i*.004,.030+.008*i,.036-.030*i),(.045,.036+.008*i,.040-.030*i),.004,b)
    else:
        a,b=pal;loft([[-.006,0,.010,.030,.090,a],[.004,0,.010,.044,.112,a],[.035,0,.004,.045,.108,a],[.058,0,-.022,.041,.078,a],[.080,0,-.046,.038,.050,a],[.12,0,-.052,.037,.044,a],[.19,0,-.052,.041,.048,a],[.20,0,-.052,.043,.050,b],[.225,0,-.052,.043,.050,b],[.226,0,-.052,.038,.045,a],[.18,0,-.052,.034,.040,'3b3440']],toe=.4,rough=.95)

# ------------------------------------------------------------------ hats
HATS={'Sun hat':('e5b975','81432e'),'Panama':('f1e7cd',BLACK),'Baseball cap':(NAVY,RED),'Red cap':(RED,CREAM),'Beanie':(TEAL,GOLD),'Bucket hat':('6f7d45',CREAM),'Fedora':('5b4a42','2a2323'),'Top hat':('24222a',RED),
      # These are only worn at work. Colours are the uniforms'.
      "Chef's hat":('f7f6f0','dcdad0'),'Bellhop pillbox':('a41232','ffca4e'),'Housekeeping cap':('faf2da','22202c'),'Theatre cap':('4f9c97','bfe0da'),"Nurse's cap":('f7f7f2','24497a'),
      # By the sea.
      "Sailor's cap":('f4f3ec','1c2849'),"Sailor's white hat":('f6f5ee','dcdad0'),"Sou'wester":('efb92a','8a5a2a'),'Flat cap':('7a6248','5b4733'),'Headscarf':('b83a3c','f4e8d2'),"Captain's cap":('f5f4ee','191b22'),'Bicorne':('1b2240','d9ac3f'),'Boater':('ecd9a4','24385a')}
SEA=("Sailor's cap","Sailor's white hat","Sou'wester",'Flat cap','Headscarf',"Captain's cap",'Bicorne','Boater')
HATS.update(party_hats.HATS)
def hat_(v):
    if v in party_hats.HATS:return party_hats.make(v,loft)
    a,b=HATS[v];inner='4b3b33';ex=dict(rough=.9)
    if v in SEA:ex['exact']=True
    if v in('Sun hat','Panama','Fedora','Top hat'):
        R,H,T={'Sun hat':(.20,.105,.085),'Panama':(.158,.110,.088),'Fedora':(.155,.112,.082),'Top hat':(.160,.190,.105)}[v];w=.098;d=.112;k=R/.16
        lift=.012 if v!='Sun hat' else -.004
        loft([[.004,0,0,w,d,inner],[.0,0,0,R*.75,R*.80,a],[lift,0,0,R,R*1.06,a],[lift+.005,0,0,R,R*1.06,b if v=='Top hat' else a],[.008,0,0,R*.78,R*.82,a],[.010,0,0,w+.006,d+.006,a],[.011,0,0,w+.006,d+.006,b],[.036,0,0,w+.003,d+.003,b],[.037,0,0,w+.001,d+.001,a],[H*.72,0,0,T+.008,T+.018,a],[H*.96,0,0,T,T+.010,a],[H,0,0,T*.78,T*.86,a],[H-(.012 if v in('Panama','Fedora') else -.002),0,0,T*.30,T*.55,a],[H-(.014 if v in('Panama','Fedora') else -.002),0,0,.001,.002,a]],wave=[.018,3] if v=='Sun hat' else [0,0],**ex)
        if v=='Sun hat':part(w+.004,.014,.02,.012,.030,.040,b,'padded')
    elif v=="Chef's hat":
        loft([[.0,0,0,.094,.104,inner],[.0,0,0,.104,.115,a],[.052,0,-.002,.106,.117,a],[.054,0,-.002,.102,.113,b],[.056,0,-.002,.102,.113,a],[.084,.004,-.003,.115,.121,a],[.129,.006,-.004,.131,.138,a],[.163,.008,-.004,.135,.142,a],[.185,.009,-.004,.122,.128,a],[.197,.009,-.004,.090,.095,a],[.203,.009,-.004,.045,.047,a],[.204,.009,-.004,.001,.001,a]],wave=[.05,20],**ex)
    elif v=='Bellhop pillbox':
        loft([[.0,0,0,.100,.110,inner],[.0,0,0,.112,.122,'322239'],[.020,0,0,.113,.123,b],[.029,0,0,.113,.123,b],[.030,0,0,.112,.122,a],[.086,0,0,.109,.118,a],[.087,0,0,.109,.118,b],[.095,0,0,.108,.117,b],[.098,0,0,.103,.112,a],[.099,0,0,.001,.001,a]],**ex);part(0,.094,0,.018,.014,.018,b,'ball')
    elif v=='Housekeeping cap':
        loft([[.0,0,0,.092,.100,inner],[.0,0,0,.105,.107,b],[.020,0,0,.109,.110,b],[.026,0,0,.128,.129,a],[.046,0,0,.128,.129,a],[.053,0,0,.099,.101,a],[.078,0,0,.086,.086,a],[.105,0,0,.036,.036,a],[.109,0,0,.001,.001,a]],wave=[.05,18],**ex)
    elif v=='Theatre cap':
        loft([[.0,0,0,.094,.104,inner],[.0,0,0,.100,.110,b],[.021,0,0,.101,.111,b],[.023,0,0,.103,.113,a],[.054,0,-.002,.105,.116,a],[.090,0,-.005,.099,.110,a],[.119,0,-.011,.076,.086,a],[.133,0,-.014,.043,.052,a],[.138,0,-.016,.001,.001,a]],**ex)
        for q in(-1,1):f=len(parts);part(0,-.03,0,.014,.064,.004,b,'padded');place(f,(.022*q,.018,-.116),turned(18,0,14*q))
    elif v=="Nurse's cap":
        loft([[.0,0,0,.086,.092,inner],[.0,0,0,.092,.098,a],[.020,0,0,.095,.100,a],[.021,0,0,.0965,.1015,b],[.033,0,0,.098,.103,b],[.034,0,0,.0965,.1015,a],[.072,0,.004,.104,.108,a],[.074,0,.004,.100,.104,a],[.064,0,-.004,.060,.064,a],[.060,0,-.006,.001,.001,a]],**ex)
    elif v=="Sailor's cap":
        loft([[.0,0,0,.092,.102,inner],[.0,0,0,.104,.115,b],[.036,0,0,.104,.115,b],[.037,0,0,.102,.113,GOLD],[.041,0,0,.102,.113,GOLD],[.042,0,0,.100,.111,a],[.062,.004,0,.138,.146,a],[.074,.006,0,.143,.151,GOLD],[.079,.006,0,.142,.150,GOLD],[.084,.006,0,.136,.144,a],[.094,.004,0,.09,.096,a],[.097,.002,0,.001,.001,a]],**ex)
        for q in(-1,1):
            f=len(parts);part(0,-.120,0,.024,.124,.003,b);part(0,-.122,.0005,.024,.010,.003,GOLD);place(f,(.018*q,.024,-.117),turned(14,0,9*q))
        for i in range(5):t=(i-2)*.13;part(.1055*math.sin(t),.012,.1165*math.cos(t),.008,.012,.002,GOLD,'box',math.degrees(t))
    elif v=="Sailor's white hat":
        loft([[.0,0,0,.092,.102,inner],[.0,0,0,.110,.121,a],[.034,0,0,.121,.132,a],[.068,0,0,.126,.137,a],[.071,0,0,.124,.135,a],[.066,0,0,.117,.127,b],[.026,0,0,.108,.118,b],[.030,0,0,.106,.116,a],[.064,0,0,.103,.112,a],[.088,0,0,.080,.088,a],[.099,0,0,.040,.044,a],[.101,0,0,.001,.001,a]],wave=[.008,2],**ex)
        for y in(.022,.036,.050):
            k=.110+.0165*y/.068+.0012;loft([[y,0,0,k,k*1.09,b],[y+.0022,0,0,k+.0006,k*1.09+.0006,b]],wave=[.008,2],**ex)
    elif v=="Sou'wester":
        # The brim is short in front and long behind.
        loft([[.0,0,0,.094,.104,inner],[-.012,0,-.030,.142,.176,a],[-.010,0,-.032,.150,.186,a],[-.004,0,-.032,.150,.186,'d99c1a'],[.012,0,-.010,.116,.132,a],[.014,0,0,.107,.118,b],[.026,0,0,.107,.118,b],[.027,0,0,.106,.117,a],[.066,0,0,.097,.108,a],[.098,0,0,.070,.078,a],[.114,0,0,.034,.038,a],[.118,0,0,.001,.001,a]],rough=.45,exact=True)
        for i in range(6):t=i*math.tau/6;stem((.108*math.sin(t),.030,.119*math.cos(t)),(.074*math.sin(t),.097,.081*math.cos(t)),.0022,'d99c1a')
    elif v=='Flat cap':
        loft([[.0,0,0,.092,.102,inner],[.0,0,0,.100,.112,b],[.014,0,.002,.106,.120,a],[.036,0,.010,.120,.138,a],[.052,0,.012,.120,.138,a],[.070,0,.006,.100,.116,a],[.083,0,-.004,.060,.070,a],[.087,0,-.006,.001,.001,a]],**ex)
        f=len(parts);loft([[0,0,.0,.080,.050,b],[.003,0,.002,.090,.060,b],[.008,0,.002,.088,.058,b],[.009,0,0,.001,.001,b]],toe=.4,**ex);place(f,(0,.006,.104),turned(12))
        part(0,.084,-.006,.016,.006,.016,b,'ball')
        for q in(-1,1):
            for z in(-.05,0,.05):stem((q*.030,.070 if z else .080,z*1.3),(q*.092,.052,z*1.6),.0014,b)
    elif v=='Headscarf':
        loft([[.0,0,0,.092,.102,inner],[-.004,0,0,.104,.115,a],[.030,0,0,.108,.119,a],[.068,0,-.003,.098,.109,a],[.098,0,-.006,.070,.079,a],[.116,0,-.008,.034,.039,a],[.119,0,-.008,.001,.001,a]],**ex)
        for i in range(20):
            t=i*2.399;y=.008+.0052*i;k=.111*math.sqrt(max(.05,1-(max(0,y-.02)/.108)**2));part(k*math.sin(t),y-.007,k*1.10*math.cos(t)-.003,.014,.014,.014,b,'ball')
        part(0,-.014,-.122,.030,.026,.024,a,'ball')
        for q in(-1,1):f=len(parts);part(0,-.070,0,.034,.074,.006,a,'padded');place(f,(.012*q,.0,-.128),turned(18,0,24*q))
    elif v=="Captain's cap":
        loft([[.0,0,0,.092,.102,inner],[.0,0,0,.104,.115,b],[.042,0,0,.105,.116,b],[.043,0,0,.104,.115,GOLD],[.048,0,0,.104,.115,GOLD],[.049,0,0,.103,.114,a],[.070,0,.002,.132,.142,a],[.086,0,.006,.146,.154,a],[.091,0,.006,.147,.155,GOLD],[.096,0,.006,.146,.154,GOLD],[.102,0,.004,.130,.138,a],[.108,0,.002,.070,.076,a],[.109,0,.002,.001,.001,a]],**ex)
        f=len(parts);loft([[0,0,.0,.080,.050,b],[.003,0,.002,.094,.062,b],[.007,0,.002,.092,.060,b],[.008,0,0,.001,.001,b]],toe=.4,rough=.25,exact=True);place(f,(0,.004,.106),turned(20))
        for i in range(9):t=(i-4)*.19;part(.098*math.sin(t),-.0125+.012*(1-math.cos(t))*3,.012+.140*math.cos(t),.015,.007,.010,GOLD,'ball',math.degrees(t))
        for i in range(12):
            t=(i-5.5)*.19;u=(i-4.5)*.19
            if i<11:stem((.107*math.sin(t),.010,.118*math.cos(t)),(.107*math.sin(u),.010,.118*math.cos(u)),.003,GOLD)
        part(0,.016,.116,.040,.044,.012,GOLD,'ball');part(0,.028,.122,.018,.020,.010,b,'ball');part(0,.054,.118,.018,.016,.010,GOLD,'ball')
    elif v=='Bicorne':
        # Worn across, with more gold than any sea would ask for.
        loft([[.010,0,0,.090,.098,inner],[.0,0,0,.104,.112,a],[.004,0,0,.142,.112,a],[.022,0,0,.196,.088,a],[.040,0,0,.206,.066,a],[.075,0,0,.172,.052,a],[.110,0,0,.120,.040,a],[.135,0,0,.066,.026,a],[.143,0,0,.024,.012,a],[.145,0,0,.001,.001,a]],**ex)
        edge=[(-.206,.036),(-.196,.052),(-.172,.078),(-.120,.113),(-.066,.139),(0,.147),(.066,.139),(.120,.113),(.172,.078),(.196,.052),(.206,.036)]
        for p,q in zip(edge,edge[1:]):stem((p[0],p[1],0),(q[0],q[1],0),.0075,b)
        for q in(-1,1):part(q*.204,.022,0,.024,.024,.024,b,'ball')
        part(.052,.052,.060,.050,.050,.012,'f4f1e6','ball');part(.052,.062,.066,.030,.030,.010,'b3202c','ball');part(.052,.070,.071,.012,.012,.008,b,'ball')
        stem((.052,.100,.052),(.052,.050,.070),.005,b);stem((.052,.050,.070),(.040,.018,.086),.004,b)
        for i in range(5):f=len(parts);part(0,0,0,.018-.002*i,.040,.012,'f4f1e6','ball');place(f,(-.014*i-.01,.142+.010*i-.004*i*i,-.004),turned(0,0,30+12*i))
    elif v=='Boater':
        loft([[.004,0,0,.096,.106,inner],[.0,0,0,.150,.160,a],[.0,0,0,.166,.176,a],[.007,0,0,.166,.176,a],[.008,0,0,.106,.117,a],[.010,0,0,.107,.118,b],[.040,0,0,.106,.117,b],[.041,0,0,.104,.115,a],[.074,0,0,.103,.114,a],[.077,0,0,.100,.111,a],[.078,0,0,.001,.001,a]],**ex)
        for y,c in((.018,RED),(.030,RED)):loft([[y,0,0,.1085,.1195,c],[y+.004,0,0,.1085,.1195,c]],**ex)
    elif 'cap' in v:
        loft([[.0,0,0,.092,.104,inner],[.0,0,0,.100,.112,a],[.012,0,0,.101,.113,a],[.055,0,-.002,.094,.104,a],[.088,0,-.006,.070,.078,a],[.104,0,-.008,.038,.042,a],[.109,0,-.008,.001,.001,a]],**ex)
        f=len(parts);loft([[0,0,.0,.062,.060,b],[.003,0,.002,.078,.074,b],[.006,0,.002,.078,.074,a],[.009,0,0,.060,.058,a],[.009,0,0,.001,.001,a]],toe=.5,**ex);place(f,(0,.004,.112),turned(9))
        part(0,.107,-.008,.014,.007,.014,b,'ball')
        for i in range(4):
            t=math.radians(45+i*90);stem((.099*math.sin(t),.014,.110*math.cos(t)),(.066*math.sin(t),.090,-.006+.074*math.cos(t)),.0016,b)
        f=len(parts);part(0,-.013,0,.040,.026,.006,b,'padded');place(f,(0,.050,.104),turned(-10))
    elif v=='Beanie':
        loft([[.0,0,0,.092,.102,inner],[0,0,0,.104,.115,b],[.040,0,0,.106,.117,b],[.042,0,0,.098,.109,a],[.090,0,0,.092,.102,a],[.125,0,0,.066,.072,a],[.140,0,0,.030,.034,a],[.143,0,0,.001,.001,a]],wave=[.022,18],**ex);part(0,.130,0,.052,.050,.052,CREAM,'ball')
    else:
        loft([[.032,0,0,.094,.104,inner],[.0,0,0,.146,.156,a],[.004,0,0,.148,.158,b],[.010,0,0,.144,.154,a],[.040,0,0,.106,.116,a],[.043,0,0,.105,.115,b],[.049,0,0,.104,.114,b],[.052,0,0,.103,.113,a],[.110,0,0,.088,.098,a],[.116,0,0,.080,.090,a],[.117,0,0,.001,.001,a]],**ex)
def hat(v,s):
    f=len(parts);hat_(v)
    if s=='Discarded' and v in party_hats.HATS and v not in ('Bowler hat','Riding hat'):place(f,(0,.035,0),turned(10,35,-7))   # too much on top to lie on it
    elif s=='Discarded':
        top={'Top hat':.195,'Beanie':.17,"Chef's hat":.204,'Theatre cap':.138,'Bicorne':.15,'Boater':.08,"Sailor's cap":.10,"Sailor's white hat":.105,'Flat cap':.09,'Bowler hat':.14,'Riding hat':.145}.get(v,.115);place(f,(0,top*.94,0),[[sum(a*b for a,b in zip(r,c)) for c in zip(*turned(168,0,9))] for r in turned(0,35)])

# ------------------------------------------------------------------ belt
BELTS={'Brown leather':(LEATHER,BRASS),'Black leather':(BLACK,STEEL),'Canvas':('6f7d45',STEEL),'Woven stripe':(NAVY,GOLD),'Studded':(BLACK,STEEL),'White':(WHITE,GOLD)}
def strap(p,v,wide=.034,thick=.0045,flat=False):
    a,b=BELTS[v]
    for i,(q,r) in enumerate(zip(p,p[1:])):
        dx,dy,dz=(r[k]-q[k] for k in range(3));n=math.dist(q,r)
        if n<1e-5:continue
        f=len(parts);c=a
        if v=='Woven stripe' and i%2:c=RED
        part(0,-wide/2,0,thick,wide,n+.004,c,'box')
        if flat:turn=[[sum(x*y for x,y in zip(rr,cc)) for cc in zip(*turned(0,0,90))] for rr in turned(-math.degrees(math.asin(dy/n)),math.degrees(math.atan2(dx,dz)))]
        else:turn=turned(-math.degrees(math.asin(dy/n)),math.degrees(math.atan2(dx,dz)))
        if v=='Studded' and i%2==0:
            for s in(-1,1):part(s*thick*.6,-.005,0,.005,.010,.010,b,'ball')
        place(f,tuple((q[k]+r[k])/2 for k in range(3)),turn)
def buckle(at,turn,v):
    f=len(parts);b=BELTS[v][1]
    for y in(-.022,.022):part(0,y-.003,0,.006,.006,.046,b,'padded')
    for z in(-.021,.021):part(0,-.022,z,.006,.044,.006,b,'padded')
    part(.003,-.002,0,.004,.004,.040,b);place(f,at,turn)
def belt(v,s):
    y=.0175
    if s=='Tidy':
        p=[]
        for i in range(47):t=i*math.tau/14;r=.030+.0052*i*14/14*.30+.0;r=.028+.0021*i;p.append((r*math.cos(t),y,r*math.sin(t)))
        strap(p,v);q=p[-1];buckle((q[0]*1.03,.023,q[2]*1.03),turned(0,math.degrees(math.atan2(p[-1][0]-p[-2][0],p[-1][2]-p[-2][2]))),v)
    elif s=='Discarded':
        p=[]
        for i in range(43):t=i/42;p.append((-.36+.66*t+.05*math.sin(t*9),y+.0,.15*math.sin(t*7.5+.4)*(1-.3*t)))
        strap(p,v);buckle((p[0][0]-.012,.023,p[0][2]),turned(0,math.degrees(math.atan2(p[1][0]-p[0][0],p[1][2]-p[0][2]))),v)
    elif s=='Hanging':
        # Held by the buckle, just under the hand.
        p=[(0,.90-.88*i/36,.035*math.sin(i/36*3.4)) for i in range(37)];strap(p,v,flat=False);buckle((0,.915,0),turned(90),v)
    else:
        p=[(.176*math.sin(i*math.tau/36),y,.142*math.cos(i*math.tau/36)) for i in range(37)];strap(p,v);buckle((0,y,.147),turned(0,90),v)

# ------------------------------------------------------------------ wrist watch
WATCH={'Leather strap':(LEATHER,GOLD,CREAM),'Steel':(STEEL,STEEL,NAVY),'Sports':('f8764f',BLACK,'b9d8c4'),'Gold':(BRASS,GOLD,CREAM),'Diver':(BLACK,STEEL,'1c5f8c'),'Pastel':(PINK,WHITE,WHITE)}
def face(at,turn,v):
    a,b,c=WATCH[v];f=len(parts)
    part(0,0,0,.036,.009,.036,b,'round');parts[-1].append(.35);part(0,.009,0,.031,.0012,.031,c,'round')
    ink='f4f1e6' if v in('Steel','Diver') else '2a2830'
    for i in range(12):t=i*math.tau/12;part(.0132*math.sin(t),.0100,.0132*math.cos(t),.0016,.0006,.0032 if i%3==0 else .0016,ink,'box',math.degrees(t))
    part(.003,.0106,-.003,.0018,.0006,.0100,ink,'box',-45);part(.0045,.0108,.003,.0014,.0006,.0130,ink,'box',56);part(.0195,.0025,0,.005,.004,.005,b,'round');place(f,at,turn)
def watch(v,s):
    a,b,c=WATCH[v];links=v in('Steel','Gold')
    if s=='Tidy':
        face((0,.0015,0),turned(),v)
        for m in(-1,1):
            for i in range(9 if links else 1):
                if links:part(0,.001,m*(.0235+i*.0088),.0205-.0005*i,.0045,.0074,a if i%2 else b,'padded')
                else:part(0,.001,m*.058,.0195,.0036,.080,a,'padded')
        part(0,0,.099,.024,.006,.010,b,'padded')
        if not links:
            for i in range(4):part(0,.0040,-.060-i*.009,.004,.0008,.004,'2a2830','round')
    else:
        # A closed loop about the X axis, face at the top.
        f=len(parts);R=.0335;n=20
        for i in range(n):
            t=i*math.tau/n
            if abs((math.degrees(t)+180)%360-180)<28:continue
            g=len(parts);part(0,-.0018,0,.0195 if not links else .0205,.0036,R*math.tau/n+.001 if not links else R*math.tau/n-.0012,a if not links or i%2 else b,'padded');place(g,(0,R*math.cos(t),R*1.08*math.sin(t)),turned(math.degrees(t)))
        g=len(parts);part(0,-.003,0,.024,.006,.012,b,'padded');place(g,(0,-R,0));face((0,R-.004,0),turned(),v)
        if s=='Discarded':place(f,(0,.0125,0),[[sum(x*y for x,y in zip(r,q)) for q in zip(*turned(0,0,80))] for r in turned(0,35)])
        elif s!='Worn':place(f,(0,R+.006,0))

# ------------------------------------------------------------------ laundry bag
BAGS={'Hotel canvas':('ece2c8',TEAL),'Navy stripe':('e9edf0',NAVY),'Mesh red':(RED,CREAM),'Olive kitbag':('6f7d45','cba667')}
STUFF=['White shirt','Striped T-shirt','Jeans','Knickers']
def bag(v,s):
    a,b=BAGS[v];pr=PRINTS['bag'];band=lambda y0,y1:b
    def shell(rows,wave):loft([[y,x,z,w,d,c] for y,x,z,w,d,c in rows],wave=wave,rough=.95,n=44)
    inside='6b6257'
    if s=='Empty':
        # Slumped on itself, mouth open.
        shell([[0,0,0,.02,.02,a],[.004,0,0,.225,.205,a],[.03,0,0,.245,.225,a],[.055,.01,0,.215,.200,a],[.075,-.008,.004,.235,.215,b],[.095,-.004,.004,.222,.204,b],[.115,.006,0,.200,.186,a],[.135,.0,.0,.215,.200,a],[.165,.004,0,.190,.180,a],[.185,0,0,.200,.185,b],[.200,0,0,.198,.182,b],[.196,0,0,.180,.168,inside],[.10,0,0,.170,.158,inside],[.05,0,0,.10,.10,inside],[.045,0,0,.001,.001,inside]],[.045,6])
        rope=[(.200*math.cos(t*.42),.197+.004*math.sin(t*2),.186*math.sin(t*.42)) for t in range(16)]
    else:
        H,W={'Half full':(.40,.235),'Full':(.60,.262),'Tied':(.60,.262)}[s]
        rows=[[0,0,0,.02,.02,a],[.004,0,0,W*.80,W*.76,a],[H*.10,0,0,W*.96,W*.92,a],[H*.30,.004,0,W,W*.97,a],[H*.301,.004,0,W,W*.97,b],[H*.40,.004,0,W*1.01,W*.98,b],[H*.401,.004,0,W*1.01,W*.98,a],[H*.62,-.004,0,W*.97,W*.93,a]]
        if s=='Tied':
            rows+=[[H*.80,0,0,W*.84,W*.80,a],[H*.93,0,0,W*.52,W*.50,a],[H*1.0,0,0,.055,.053,a],[H*1.02,0,0,.045,.043,a],[H*1.06,0,0,.075,.070,a],[H*1.16,0,0,.115,.105,b],[H*1.17,0,0,.110,.100,inside],[H*1.05,0,0,.03,.03,inside]]
            shell(rows,[.055,9]);rope=[(.049*math.cos(t*.7),H*1.01+.002*t*.3,.047*math.sin(t*.7)) for t in range(19)]+[(.06,H*1.0,.06),(.075,H*.90,.10),(.080,H*.80,.155)]
        else:
            top=H*(.86 if s=='Full' else .98);rows+=[[top*.92,0,0,W*.90,W*.86,a],[top,0,0,W*.86,W*.82,b],[top+.035,0,0,W*.90,W*.86,b],[top+.032,0,0,W*.82,W*.78,inside],[top-.10,0,0,W*.80,W*.76,inside],[top-.12,0,0,.001,.001,inside]]
            shell(rows,[.030,8]);rope=[(W*.875*math.cos(t*.42),top+.022,W*.835*math.sin(t*.42)) for t in range(16)]
            pick=STUFF if s=='Full' else STUFF[:3]
            for i,n in enumerate(pick):cloth(n,pr.at[n],'heap',heap=('wide_a','wide_b','long_a','small_a')[i],scale=[.56,.52,.46,.9][i]*(1 if s=='Full' else .92),x=[-.05,.06,.0,.03][i],z=[.02,-.03,.05,.09][i],y=top-[.10,.07,.03,-.03][i]*(1 if s=='Full' else 1.6),yaw=i*70)
    for p,q in zip(rope,rope[1:]):stem(p,q,.0065,'f3ead0' if a!='ece2c8' else 'b98a52')
    e=rope[-1]
    if s!='Tied':stem(e,(e[0]*1.13,max(.012,e[1]-.13),e[2]*1.13+.02),.0065,'f3ead0' if a!='ece2c8' else 'b98a52')
    if s!='Empty':
        f=len(parts);part(0,-.045,0,.105,.09,.006,'f8f0dc','padded');part(0,-.026,.003,.066,.010,.002,b);part(0,.004,.003,.066,.010,.002,b);place(f,(0,{'Half full':.24}.get(s,.36),{'Half full':.236}.get(s,.262)),turned(0))

PRINTS={}
if __name__=='__main__':
    for v in PILES:PRINTS[v]=pile_prints(v)
    PRINTS['bag']=Prints(STUFF,210)
    kit('clothes_pile','Pile of clothes','heap dirty washing messy',pile,PILES,('Default','Big','Folded'),PRINTS,interactive=True,pick_up=ARMS,grip=[0,.12,0,90,0,0])
    one={v:Prints([v],270) for v in art.WEAR};kit('garment','Item of clothing','shirt trousers dress top underwear garment outfit',garment,art.WEAR,('Discarded','Laid out','Folded'),one,pick_up=GRAB,uses={v:USES for v in art.WEAR},grip=[0,.05,0,90,0,0])
    PRINTS.update({v:Prints([v],300) for v in art.SWIM})
    def swim(v,s):
        r=[0,0,1,1]
        if s=='Discarded':cloth(v,r,'heap')
        elif s=='Folded':fold_up(v,r)
        else:cloth(v,r,rumple=.24)
    kit('drying_swimwear','Swimwear laid out to dry','pool beach swimwear discarded swimsuit male female bikini shorts one-piece drying',swim,art.SWIM,('Default','Discarded','Folded'),PRINTS,pick_up=GRAB,uses={v:USES for v in art.SWIM},grip=[0,.05,0,90,0,0])
    sk={v:Prints(['sock '+v],320) for v in art.SOCKS}
    small=[['small_inspect','Take a good look'],['small_put_down','Put it down neatly'],['small_throw','Throw it down']]
    for key,title,tags,make,table,states,pr,h in(('shoes','Pair of shoes','footwear shoe trainers boots heels sandals',shoes,SHOES,('Tidy','Discarded','Left shoe','Right shoe'),None,.07),('socks','Pair of socks','footwear sock hosiery',socks,art.SOCKS,('Discarded','Tidy','Laid out','Worn'),sk,.05),
        ('hat','Hat','headwear cap beanie sunhat fedora sailor captain',hat,HATS,('Tidy','Discarded'),None,.09),('belt','Belt','accessory leather buckle strap',belt,BELTS,('Tidy','Discarded','Hanging','Worn'),None,.03),
        ('wrist_watch','Wrist watch','accessory jewellery time clock',watch,WATCH,('Tidy','Discarded','Closed','Worn'),None,.012)):
        kit(key,title,tags,make,table,states,pr,pick_up=dict(low='small_pick_up',high='small_pick_up_high'),uses={v:small for v in table},grip=[0,h,0,90,0,0])
    PRINTS2={v:PRINTS['bag'] for v in BAGS};kit('laundry_bag','Laundry bag','sack washing drawstring dirty hotel',bag,BAGS,('Empty','Half full','Full','Tied'),PRINTS2,interactive=True,pick_up=ARMS,grip=[0,.60,0,90,0,0])
