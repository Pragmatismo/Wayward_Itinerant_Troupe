"""Flat textile drawings of clothes, cut to shape. Original work for Wayward and forks.

Each garment is drawn on a sheet of its real size. The sheet becomes a cloth in
the game, so the same drawing serves a heap, a folded pile and a held garment."""
import base64
import io
import math
import random
from PIL import Image, ImageDraw, ImageChops, ImageFilter

NAVY='#24385a';TEAL='#1f8582';RED='#cf4440';CREAM='#f5ecd6';GOLD='#f0b23f';INK='#2c2b38';DENIM='#44679a';WHITE='#fbf7ec';PINK='#ef9bab';OLIVE='#6f7d45';SAND='#cdb084';MINT='#8fd3bd';PLUM='#6d3a63';GREY='#8d95a0';SKY='#8cc0dd';RUST='#b8582f'


def shade(c,f):
    v=[int(c[i:i+2],16) for i in(1,3,5)];v=[max(0,min(255,int(x*f if f<=1 else x+(255-x)*(f-1)))) for x in v];return '#%02x%02x%02x'%tuple(v)

class Sheet:
    """Drawing in centimetres from the top left of a w by l centimetre cloth."""
    def __init__(s,w,l,ppm):
        s.k=ppm/100*3;s.w,s.l=w,l;s.size=(round(w*s.k),round(l*s.k));s.im=Image.new('RGB',s.size,'#888888');s.mask=Image.new('L',s.size,0);s.d=ImageDraw.Draw(s.im);s.m=ImageDraw.Draw(s.mask);s.ppm=ppm
    def p(s,pts):return [(x*s.k,y*s.k) for x,y in pts]
    def mir(s,pts):return pts+[(s.w-x,y) for x,y in reversed(pts)]
    def cut(s,pts,both=False):
        """Add to the outline. both mirrors a half drawn from the left."""
        s.m.polygon(s.p(s.mir(pts) if both else pts),fill=255)
    def hole(s,pts):s.m.polygon(s.p(pts),fill=0)
    def fill(s,c):s.d.rectangle((0,0,*s.size),fill=c)
    def poly(s,pts,c):s.d.polygon(s.p(pts),fill=c)
    def line(s,pts,c,w=.5):s.d.line(s.p(pts),fill=c,width=max(1,round(w*s.k)),joint='curve')
    def sym(s,pts,c,w=.5):s.line(pts,c,w);s.line([(s.w-x,y) for x,y in pts],c,w)
    def dot(s,x,y,r,c):s.d.ellipse((*s.p([(x-r,y-r)])[0],*s.p([(x+r,y+r)])[0]),fill=c)
    def rect(s,x,y,w,h,c):s.d.rectangle((x*s.k,y*s.k,(x+w)*s.k,(y+h)*s.k),fill=c)
    def stripes(s,c,step,w,y0=0,y1=None,off=0):
        y=y0+off
        while y<(y1 or s.l):s.rect(0,y,s.w,w,c);y+=step
    def bars(s,c,step,w,off=0):
        x=off
        while x<s.w:s.rect(x,0,w,s.l,c);x+=step
    def check(s,a,b,step=6):
        lay=s.im.copy();d=ImageDraw.Draw(lay);k=s.k
        for i in range(int(max(s.w,s.l)/step)+2):
            d.rectangle((i*step*k,0,(i*step+step*.45)*k,s.size[1]),fill=a)
        s.im.paste(Image.blend(s.im,lay,.55));lay=s.im.copy();d=ImageDraw.Draw(lay)
        for i in range(int(s.l/step)+2):d.rectangle((0,i*step*k,s.size[0],(i*step+step*.45)*k),fill=a)
        s.im.paste(Image.blend(s.im,lay,.55));s.d=ImageDraw.Draw(s.im)
        s.bars(b,step,.35,step*.72);s.stripes(b,step,.35,off=step*.72)
    def scatter(s,f,step,seed=3):
        r=random.Random(seed)
        for j in range(int(s.l/step)+2):
            for i in range(int(s.w/step)+2):f((i+.5*(j%2))*step+r.uniform(-.12,.12)*step,j*step+r.uniform(-.12,.12)*step,r)
    def flower(s,x,y,r,c,eye):
        for a in range(5):s.dot(x+r*.62*math.cos(a*math.tau/5),y+r*.62*math.sin(a*math.tau/5),r*.5,c)
        s.dot(x,y,r*.34,eye)
    def done(s,edge=None):
        """Darken the hems slightly so overlapping folds read from above."""
        g=s.mask.filter(ImageFilter.MinFilter(2*round(.45*s.k)//2*2+1));rim=ImageChops.subtract(s.mask,g)
        s.im.paste(Image.blend(s.im,Image.new('RGB',s.size,edge or '#2a2433'),.28),(0,0),rim)
        out=s.im.convert('RGBA');out.putalpha(s.mask);w,h=round(s.w*s.ppm/100),round(s.l*s.ppm/100)
        out=out.resize((w,h),Image.Resampling.LANCZOS)
        # Carry colour past the outline so the cut edge never shows grey.
        flat=s.im.resize((w,h),Image.Resampling.LANCZOS).convert('RGBA');flat.putalpha(out.getchannel('A'));return flat


def motif(s,kind,base,a,b):
    if kind=='stripe':s.stripes(a,7,3)
    elif kind=='breton':s.stripes(a,4,1.3,y0=14)
    elif kind=='bands':s.rect(0,22,s.w,7,a);s.rect(0,29,s.w,4,b)
    elif kind=='check':s.check(a,b)
    elif kind=='pin':s.bars(a,3.4,.5)
    elif kind=='spot':s.scatter(lambda x,y,r:s.dot(x,y,1.1,a),6)
    elif kind=='floral':s.scatter(lambda x,y,r:s.flower(x,y,2.6,a if r.random()<.7 else b,GOLD),8.5)
    elif kind=='palm':
        def leaf(x,y,r):
            q=r.uniform(0,6)
            for i in range(-3,4):
                t=q+i*.32;s.line([(x,y),(x+5*math.cos(t),y+5*math.sin(t))],a if i%2 else b,.9)
        s.scatter(leaf,12)
    elif kind=='tie':
        for i in range(14,0,-1):s.dot(s.w/2,30,i*2.6,(a,base,b)[i%3])
    elif kind=='star':
        def star(x,y,r):s.poly([(x+(1.5 if i%2==0 else .6)*math.cos(i*math.pi/5-1.57),y+(1.5 if i%2==0 else .6)*math.sin(i*math.pi/5-1.57)) for i in range(10)],a)
        s.scatter(star,8)
    elif kind=='argyle':
        for j in range(8):
            for i in range(9):
                x,y=i*10+(j%2)*5,j*7;s.poly([(x,y-6),(x+4.4,y),(x,y+6),(x-4.4,y)],a if (i+j)%2 else b)

def top(ppm,base,a=CREAM,b=GOLD,kind='',sleeve='short',neck='crew',front='',length=66):
    long=sleeve=='long';w=90 if long else(48 if sleeve=='none' else 68);s=Sheet(w,length+4,ppm);s.fill(base);motif(s,kind,base,a,b);c=w/2;L=length+3
    body=[(c-9,1),(c-20,5),(c-23,L*.45),(c-24,L)]
    if sleeve=='none':s.cut([(c-11,1),(c-17,2),(c-16,14),(c-22,24),(c-23,L)],True)
    else:s.cut([(c-9,1),(c-21,5),(c-24.5,L)],True)
    if sleeve=='short':
        s.cut([(c-20,4.5),(c-33.5,17),(c-26,26),(c-19,19)]);s.cut([(w-x,y) for x,y in[(c-20,4.5),(c-33.5,17),(c-26,26),(c-19,19)]]);s.sym([(c-33,18),(c-26.5,25)],shade(base,.72) if kind else a,1.1)
    if long:
        arm=[(c-20,4.5),(c-31,18),(c-44.5,56),(c-36,61),(c-22.5,28),(c-19,19)]
        s.cut(arm);s.cut([(w-x,y) for x,y in arm]);s.sym([(c-43.5,55),(c-36,59)],a if not kind else shade(base,.7),3)
    s.sym([(c-20,5),(c-21,22)],shade(base,.70),.5)
    if neck=='crew':s.hole([(c+7.5*math.cos(t*math.pi/12),1+6*math.sin(t*math.pi/12)) for t in range(13)]);s.line([(c+8.6*math.cos(t*math.pi/12),1+7.2*math.sin(t*math.pi/12)) for t in range(13)],a if not kind else shade(base,.7),1.4)
    if neck=='vee':s.hole([(c-8,0),(c,14),(c+8,0)]);s.line([(c-8.6,0),(c,15),(c+8.6,0)],a,1.4)
    if neck=='scoop':s.hole([(c+10*math.cos(t*math.pi/12),0+13*math.sin(t*math.pi/12)) for t in range(13)]);s.line([(c+10.8*math.cos(t*math.pi/12),14.2*math.sin(t*math.pi/12)) for t in range(13)],a,1.2)
    if neck in('collar','polo'):
        k=a if neck=='polo' else shade(base,1.25) if base not in(WHITE,CREAM) else shade(base,.88)
        s.poly([(c-10,0),(c,6),(c-7,14),(c-13,4)],k);s.poly([(c+10,0),(c,6),(c+7,14),(c+13,4)],k);s.hole([(c-6,0),(c,5),(c+6,0)])
        end=22 if neck=='polo' else L
        s.line([(c,6),(c,end)],shade(base,.72),2.6 if neck=='polo' else 2.2);s.line([(c-1.4,6),(c-1.4,end)],shade(base,.55),.35)
        for y in range(10,int(end),4 if neck=='polo' else 8):s.dot(c,y,.8,b if b!=base else INK)
    if front=='pocket':s.rect(c+6,20,9,10,shade(base,.86));s.rect(c+6,20,9,2,shade(base,.72))
    if front=='sun':
        s.dot(c,31,10,a);s.rect(c-11,31,22,11,base)
        for i in range(4):s.line([(c-10+i,32.5+i*2.6),(c+10-i,32.5+i*2.6)],b,1.1)
    if front=='anchor':
        s.line([(c,22),(c,40)],a,1.8);s.dot(c,21,2.2,a);s.dot(c,21,1,base);s.line([(c-5,27),(c+5,27)],a,1.5);s.line([(c+10*math.cos(t*math.pi/10),32+9*math.sin(t*math.pi/10)) for t in range(11)],a,1.8)
    if front=='hood':
        s.poly([(c-13,0),(c+13,0),(c+11,17),(c,22),(c-11,17)],shade(base,.82));s.hole([(c-6,0),(c+6,0),(c+4,6),(c-4,6)]);s.sym([(c-3,17),(c-4,33)],CREAM,.8);s.poly([(c-15,L*.58),(c+15,L*.58),(c+18,L*.84),(c-18,L*.84)],shade(base,.84))
    if front=='tunic':
        for y in range(12,int(L)-8,9):s.line([(c-13,y),(c,y+3),(c+13,y)],a,1.3);s.dot(c-13,y,1.5,a);s.dot(c+13,y,1.5,a)
    if front=='chef':
        for y in range(14,48,8):s.dot(c-7,y,1.2,a);s.dot(c+7,y,1.2,a)
        s.line([(c+10,6),(c+10,52)],shade(base,.8),.5)
    if front in('hood','rib') or long and neck=='crew':s.rect(0,L-5,w,5,shade(base,.78) if front!='rib' else a)
    s.line([(c-25,L-1.6),(c+25,L-1.6)],shade(base,.75),.4);return s.done()

def legs(ppm,base,a=CREAM,b=GOLD,kind='',length=100,style='',width=46):
    s=Sheet(width,length,ppm);s.fill(base);motif(s,kind,base,a,b);c=width/2;L=length-1;wide=length<60
    leg=(1 if wide else 4)
    s.cut([(c-18,1),(c-21.5,20),(leg,L),(c-(3 if wide else 6),L),(c,26 if not wide else 24)],True)
    s.rect(0,0,width,4.2 if style!='elastic' else 5,shade(base,.78))
    if style in('jeans','chino'):
        t=GOLD if style=='jeans' else shade(base,.7)
        s.sym([(c-19,6),(c-14,13),(c-9,5)],t,.5);s.line([(c,4),(c,19),(c-4,21)],t,.6);s.dot(c,2.4,1.1,GOLD)
        for x in(c-15,c-6,c+6,c+15):s.rect(x-.6,0,1.2,5,shade(base,.62))
        s.sym([(c-20,16),(leg+2.4,L)],t,.4);s.sym([(leg,L-2.5),(c-5,L-2.5)],t,.5)
        if style=='jeans':
            for x in(c-11,c+11):
                for r in range(6,0,-1):s.poly([(x-r*.8,50-r*3),(x+r*.8,50-r*3),(x+r*.8,50+r*3),(x-r*.8,50+r*3)],shade(base,1.05+.05*(6-r)))
    if style=='tailored':s.sym([(c-11,14),(c-10.5,L)],shade(base,1.25),.6);s.dot(c,2.4,.9,b)
    if style=='elastic':s.sym([(c-1.5,5),(c-3.5,17)],a,.8);s.sym([(leg,L-3),(c-5,L-3)],a if not kind else shade(base,.7),2.2)
    if style=='track':s.sym([(c-20.4,8),(leg+1.6,L)],a,1.6);s.sym([(c-18.6,8),(leg+3.6,L)],b,.7);s.sym([(c-1.5,5),(c-3.5,17)],a,.8)
    if style=='swim':
        s.rect(0,0,width,6,a);s.sym([(c-1.2,5),(c-4,15)],WHITE,.9);s.rect(0,L-7,width,2.4,b);s.rect(0,L-4,width,1.4,WHITE)
    s.line([(c,20),(c,26)],shade(base,.6),.5);return s.done()

def small(ppm,shape,base,a=CREAM,b=GOLD,kind=''):
    w,l=dict(briefs=(34,25),knickers=(33,22),bra=(42,20),boxers=(42,34),bikini=(44,60),suit=(42,70))[shape];s=Sheet(w,l,ppm);s.fill(base);motif(s,kind,base,a,b);c=w/2
    if shape in('briefs','knickers'):
        d=l-1;s.cut([(1,1),(2,8 if shape=='briefs' else 6),(c-5,d-2),(c-4.5,d)],True);s.rect(0,0,w,3.4 if shape=='briefs' else 2,a);s.sym([(2,8 if shape=='briefs' else 6),(c-5.5,d-2)],a,1)
        if shape=='briefs':s.line([(c+3,4),(c+4,12),(c,19)],shade(base,.75),.5)
        else:s.dot(c,2.4,1.2,b)
    if shape=='boxers':s.cut([(3,1),(1,l-2),(c-3,l-1),(c,16)],True);s.rect(0,0,w,4,a);s.line([(c,4),(c,16)],shade(base,.7),.5);s.dot(c+1,9,.8,b);s.sym([(1,l-3.4),(c-3,l-2.4)],a,.8)
    if shape=='bra':
        for m in(-1,1):
            s.cut([(c+m*1,10),(c+m*8,3.5),(c+m*14,8),(c+m*16,15),(c+m*9,19),(c+m*1.5,16)]);s.m.line(s.p([(c+m*9,4),(c+m*11,.5),(c+m*15,6)]),fill=255,width=round(1.1*s.k));s.cut([(c+m*14,10),(c+m*20.5,12),(c+m*20.5,15),(c+m*15,15)])
        s.sym([(c-1,10),(c-8,4),(c-14,8.6)],a,1);s.dot(c,12.6,1.1,b)
    if shape=='bikini':
        for m in(-1,1):
            x=c+m*9;s.cut([(x,8),(x-8,20),(x-5,23),(x+6,22.5),(x+8,20)]);s.m.line(s.p([(x,9),(x+m*1.5,1),(x+m*8,3)]),fill=255,width=round(1*s.k))
        s.m.line(s.p([(1,16),(6,20),(c,21.4),(w-6,20),(w-1,16)]),fill=255,width=round(1.1*s.k));s.cut([(4,36),(c,39),(w-4,36),(w-4,41),(c+7,49),(c+4,58),(c-4,58),(c-7,49),(4,41)]);s.line([(3,37),(c,40),(w-3,37)],a,1.6)
    if shape=='suit':
        s.cut([(8,2),(12,1),(c-5,13),(c-1,14)],True);s.cut([(8,2),(7,16),(4,22),(7,38),(3,52),(c-9,58),(c-5,68)],True);s.sym([(8,3),(7,16),(4.5,22)],a,.9);s.line([(12,2),(c-5,14),(c+5,14),(w-12,2)],a,.9)
    return s.done()

def frock(ppm,base,a=CREAM,b=GOLD,kind='',length=96,skirt=False,pleats=False):
    w=62 if not skirt else 54;s=Sheet(w,length,ppm);s.fill(base);motif(s,kind,base,a,b);c=w/2;L=length-1
    if skirt:s.cut([(c-16,1),(1,L-1),(c-10,L)],True);s.rect(0,0,w,3.6,a)
    else:s.cut([(c-12,1),(c-9,1),(c-7,11),(c,13)],True);s.cut([(c-12,1),(c-16,16),(c-14,36),(1,L-2),(c-12,L)],True);s.rect(0,35,w,3.4,a);s.sym([(c-9,1),(c-7,11),(c,13)],a,.9)
    if pleats:
        for i in range(-6,7):s.line([(c+i*2.4,4 if skirt else 38),(c+i*4.3,L)],shade(base,.68),.6)
    s.line([(0,L-4),(w,L-4)],a if not kind else shade(base,.7),1.4);return s.done()

def apron(ppm,base,a,b):
    s=Sheet(60,86,ppm);s.fill(base);s.cut([(18,8),(18,30),(5,38),(6,85)],True)
    for m in(1,-1):
        x=lambda v:30+m*(v-30);s.m.line(s.p([(x(18.5),9),(x(23),1),(30,1)]),fill=255,width=round(1.6*s.k));s.m.line(s.p([(x(6),39),(x(1),46)]),fill=255,width=round(1.4*s.k))
    s.rect(16,50,28,20,shade(base,.86));s.rect(16,50,28,2.4,a);s.line([(30,50),(30,70)],shade(base,.7),.4);s.rect(0,8,60,2,a);return s.done()

def ribbon(ppm,base,a,b,kind,shape):
    if shape=='tie':
        s=Sheet(12,130,ppm);s.fill(base);s.cut([(4,1),(3,50),(1,116),(6,126)],True)
        for i in range(-2,18):s.poly([(0,i*9),(12,i*9-9),(12,i*9-5),(0,i*9+4)],a);s.poly([(0,i*9+5),(12,i*9-4),(12,i*9-3),(0,i*9+6)],b)
    elif shape=='scarf':
        s=Sheet(26,130,ppm);s.fill(base);motif(s,kind,base,a,b);s.cut([(1,5),(25,5),(25,125),(1,125)])
        for i in range(12):
            for y in(1,125):s.rect(1.4+i*2,y,.9,4,a);s.cut([(1.4+i*2,y),(2.3+i*2,y),(2.3+i*2,y+4),(1.4+i*2,y+4)])
    else:
        s=Sheet(16,34,ppm);s.fill(base);motif(s,kind,base,a,b);s.cut([(3,1),(12,1),(12,20),(15,26),(14,32),(8,33),(3,24)]);s.rect(0,0,16,3.5,a);s.poly([(9,33),(16,24),(16,34)],a);s.poly([(2,19),(6,22),(4,27),(0,26)],a)
    return s.done()

def T(**k):return lambda q:top(q,**k)
def J(**k):return lambda q:legs(q,**k)
def S(shape,*a,**k):return lambda q:small(q,shape,*a,**k)
def D(**k):return lambda q:frock(q,**k)
WEAR={
 'Sunset T-shirt':T(base=NAVY,a=GOLD,b=RED,front='sun'),
 'Striped T-shirt':T(base=CREAM,a=TEAL,b=RED,kind='breton'),
 'Tie-dye T-shirt':T(base=SKY,a=PINK,b=GOLD,kind='tie'),
 'Vest':T(base=RED,a=CREAM,b=GOLD,kind='',sleeve='none',neck='scoop',front='anchor'),
 'Hawaiian shirt':T(base=TEAL,a=CREAM,b=RED,kind='floral',neck='collar'),
 'White shirt':T(base=WHITE,a=SKY,b=GREY,sleeve='long',neck='collar',front='pocket',length=70),
 'Check shirt':T(base=RUST,a=NAVY,b=GOLD,kind='check',sleeve='long',neck='collar',length=70),
 'Blouse':T(base='#f3d9d3',a=RED,b=PLUM,kind='spot',sleeve='long',neck='vee',length=60),
 'Hoodie':T(base=OLIVE,a=CREAM,b=GOLD,sleeve='long',neck='',front='hood'),
 'Knitted jumper':T(base=CREAM,a=RED,b=TEAL,kind='argyle',sleeve='long',front='rib',length=62),
 'Summer dress':D(base=GOLD,a=WHITE,b=RED,kind='floral'),
 'Evening dress':D(base=PLUM,a=GOLD,b=PINK,pleats=True,length=104),
 'Pleated skirt':D(base=NAVY,a=RED,b=CREAM,skirt=True,pleats=True,length=52),
 'Jeans':J(base=DENIM,style='jeans'),
 'Chinos':J(base=SAND,style='chino',b=INK),
 'Joggers':J(base=GREY,a=CREAM,b=RED,style='track',length=96),
 'Shorts':J(base=RED,a=CREAM,b=NAVY,style='chino',length=48,width=52),
 'Pyjama top':T(base=SKY,a=WHITE,b=NAVY,kind='star',sleeve='long',neck='collar',length=66),
 'Pyjama bottoms':J(base=SKY,a=WHITE,b=NAVY,kind='star',style='elastic',length=98),
 'Boxer shorts':S('boxers',WHITE,RED,NAVY,kind='check'),
 'Briefs':S('briefs',TEAL,CREAM),
 'Knickers':S('knickers',PINK,WHITE,RED,kind='spot'),
 'Bra':S('bra',PINK,WHITE,RED),
 'Housekeeping polo':T(base=TEAL,a=CREAM,b=GOLD,neck='polo'),
 'Bellhop tunic':T(base='#a41232',a=GOLD,b=GOLD,sleeve='long',neck='crew',front='tunic'),
 'Chef jacket':T(base=WHITE,a=INK,b=RED,sleeve='long',neck='collar',front='chef',length=70),
 'Work trousers':J(base=INK,a=GREY,b=GREY,style='tailored'),
 'Necktie':lambda q:ribbon(q,NAVY,RED,CREAM,'','tie'),
 'Scarf':lambda q:ribbon(q,RUST,CREAM,GOLD,'stripe','scarf'),
 'Apron':lambda q:apron(q,RED,CREAM,GOLD),
}
EXTRA={ # used only inside heaps
 'Navy T-shirt':T(base=NAVY,a=CREAM,b=GOLD,kind='bands'),'Mint T-shirt':T(base=MINT,a=WHITE,b=PLUM,front='pocket'),'Black T-shirt':T(base=INK,a=GREY,b=RED),'Pink T-shirt':T(base=PINK,a=WHITE,b=RED,kind='stripe'),
 'Sports top':T(base=RED,a=WHITE,b=NAVY,sleeve='none',neck='scoop',kind='bands'),'Black jeans':J(base='#3b3d4b',style='jeans'),'Pale jeans':J(base='#86a8c9',style='jeans'),
 'Denim shorts':J(base=DENIM,style='jeans',length=44,width=52),'Beach shorts':J(base=TEAL,a=NAVY,b=GOLD,kind='floral',style='swim',length=46,width=52),'White vest':T(base=WHITE,a=WHITE,b=GREY,sleeve='none',neck='scoop'),
 'Red briefs':S('briefs',RED,WHITE),'Navy boxers':S('boxers',NAVY,GOLD,CREAM,kind='spot'),'Grey briefs':S('briefs',GREY,INK),'White knickers':S('knickers',WHITE,SKY,PINK),'Plum knickers':S('knickers',PLUM,PINK,GOLD),'White bra':S('bra',WHITE,SKY,PINK),'Teal bra':S('bra',TEAL,MINT,GOLD),
 'Green jumper':T(base='#3d6b52',a=CREAM,b=RED,sleeve='long',front='rib',kind='bands',length=62),'Night dress':D(base='#c9b6df',a=WHITE,b=PLUM,kind='star'),'Striped pyjamas':J(base=WHITE,a=SKY,b=NAVY,kind='pin',style='elastic',length=98),
 'White shorts':J(base=WHITE,a=NAVY,b=RED,style='track',length=44,width=52),'Bikini bits':S('bikini',RED,GOLD,WHITE,kind='spot'),'Denim shirt':T(base=DENIM,a=CREAM,b=CREAM,sleeve='long',neck='collar',front='pocket',length=70),'Denim skirt':D(base='#5a80ad',a=NAVY,b=GOLD,skirt=True,length=46),
 'White T-shirt':T(base=WHITE,a=CREAM,b=GREY),'Olive chinos':J(base=OLIVE,style='chino'),'Lilac blouse':T(base='#c9b6df',a=WHITE,b=PLUM,kind='pin',sleeve='long',neck='collar',length=60),
}
SWIM={
 'Swim shorts':lambda q:legs(q,TEAL,NAVY,GOLD,'floral',46,'swim',52),'Bikini':S('bikini',RED,GOLD,WHITE,kind='spot'),'One-piece':S('suit',NAVY,RED,GOLD,kind='bands'),
 'Palm board shorts':lambda q:legs(q,NAVY,MINT,TEAL,'palm',58,'swim',52),'Striped trunks':lambda q:legs(q,WHITE,RED,NAVY,'stripe',40,'swim',52),
 'Swim briefs':S('briefs',NAVY,GOLD),'Leopard bikini':S('bikini','#d9a45a','#6b3b1f',INK,kind='spot'),'Lagoon bikini':S('bikini',TEAL,CREAM,GOLD,kind='palm'),'Striped one-piece':S('suit',WHITE,NAVY,RED,kind='breton'),'Hibiscus one-piece':S('suit',RED,CREAM,GOLD,kind='floral'),'Retro one-piece':S('suit',GOLD,WHITE,RED,kind='spot'),
}
SOCKS={n:(lambda q,b=b,a=a,c=c,k=k:ribbon(q,b,a,c,k,'sock')) for n,b,a,c,k in(('Sports',WHITE,RED,NAVY,''),('Black',INK,'#4a4958',GREY,''),('Stripy',TEAL,GOLD,CREAM,'stripe'),('Argyle',PLUM,PINK,GOLD,'argyle'),('Spotty',PINK,WHITE,RED,'spot'),('Hotel',CREAM,TEAL,GOLD,''))}
ALL={**EXTRA,**SWIM,**WEAR,**{'sock '+k:v for k,v in SOCKS.items()}}
_cache={}
def art(name,ppm):
    if (name,ppm) not in _cache:_cache[name,ppm]=ALL[name](ppm)
    return _cache[name,ppm]
def size(name):
    im=art(name,100);return im.width/100,im.height/100

def encode(im,colours=64):
    a=im.getchannel('A').point(lambda v:0 if v<24 else 255 if v>231 else v//24*24);im=im.copy();im.putalpha(255)
    q=im.convert('RGB').quantize(colours-1,dither=Image.Dither.NONE).convert('RGBA');q.putalpha(a)
    buf=io.BytesIO();q.save(buf,'PNG',optimize=True);return base64.b64encode(buf.getvalue()).decode()
