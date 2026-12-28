"""Everything on the surface of a Wayward adult that is not a colour somebody chose.

Six pictures come out of this, all drawn here from scratch, and skin.gdshader mixes them with
each person's own skin, hair, eyes and age.

  tile.png            a 12 cm square that repeats: pores, the fine lattice between them, mottling
  age.png             lines on the face, from none to a long and interesting life
  face_<body>_form    bumps and hollows on the face
  face_<body>_paint   brow hairs, lips, dark edges and where the blood shows
  body_<body>_form    collarbones, knees, spine and so on, front beside back, one side only

Bumps are kept as slopes, not heights. 128 is level and 255 is a slope of SLOPE.
Faces use the portrait's own millimetres: x across from the nose, y up from the chin.
Bodies use millimetres on the resting body. Needs numpy, scipy and Pillow.
"""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

OUT=Path(__file__).resolve().parents[2]/'characters/skin'
SLOPE=.9
exp,sin,cos,pi=np.exp,np.sin,np.cos,np.pi

def smooth(t):
    t=np.clip(t,0,1);return t*t*(3-2*t)
def bump(x,y,cx,cy,w,h):return exp(-(((x-cx)/w)**2+((y-cy)/h)**2))

def stroke(X,Y,points,width,taper=True,fall=2.):
    """How close each place is to a line through the points, 1 on it and 0 well away."""
    out=np.zeros_like(X);P=np.array(points,float)
    seg=np.linalg.norm(np.diff(P,axis=0),axis=1);total=seg.sum();run=0
    for (a,b),l in zip(zip(P[:-1],P[1:]),seg):
        d=b-a;t=np.clip(((X-a[0])*d[0]+(Y-a[1])*d[1])/(l*l),0,1)
        far=np.hypot(X-a[0]-t*d[0],Y-a[1]-t*d[1]);s=(run+t*l)/total
        w=np.sqrt(np.clip(4*s*(1-s),0,1)) if taper else 1.
        out=np.maximum(out,w*exp(-(far/width)**fall));run+=l
    return out

def curve(points,n=24):
    """A smooth line through a few points."""
    from scipy.interpolate import CubicSpline
    P=np.array(points,float)
    if len(P)<3:return P
    t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]
    return CubicSpline(t,P)(np.linspace(0,t[-1],n))

def slopes(h,mm):
    """Height in millimetres to two slopes. Rows run downwards and y runs up."""
    gy,gx=np.gradient(h,mm);return gx,-gy
def byte(v):return np.clip(np.round(v*255),0,255).astype(np.uint8)
def signed(v):return np.clip(np.round(128+v/SLOPE*127),1,255).astype(np.uint8)
def save(name,*channels):
    Image.fromarray(np.dstack(channels)).save(OUT/(name+'.png'),compress_level=9)
    print(name,channels[0].shape)

# ------------------------------------------------------------------ the repeating square
def wrapped(n,rng,low,high):
    """Smooth noise that meets itself at the edges, with details between two sizes in millimetres."""
    f=np.fft.fftfreq(n)[:,None]**2+np.fft.fftfreq(n)[None,:]**2
    r=np.sqrt(f)*n/120.            # cycles per millimetre
    keep=exp(-(r*low)**2)*(1-exp(-(r*high)**2))
    v=np.fft.ifft2(np.fft.fft2(rng.standard_normal((n,n)))*keep).real
    return v/v.std()

def tile(n=1024):
    rng=np.random.default_rng(41);mm=120./n
    y,x=np.mgrid[0:n,0:n]*mm
    # The lattice: plates of skin with grooves between, stretched one way like the real thing.
    count=5200;pts=rng.random((count,2))*120.
    for _ in range(2):
        # Shuffle them apart so none are slivers.
        t=cKDTree(pts,boxsize=120.);d,i=t.query(pts,k=5)
        push=np.zeros_like(pts)
        for k in range(1,5):
            v=pts-pts[i[:,k]];v-=120*np.round(v/120);push+=v/np.maximum(d[:,k:k+1],.1)*np.maximum(0,1.7-d[:,k:k+1])
        pts=(pts+.3*push)%120
    wob=wrapped(n,rng,1.2,5.)*.22,wrapped(n,rng,1.2,5.)*.22
    q=np.stack([(x+wob[0])%120,(y+wob[1])%120],-1).reshape(-1,2)
    d,_=cKDTree(pts,boxsize=120.).query(q,k=3)
    f1,f2,f3=(d[:,k].reshape(n,n) for k in range(3))
    groove=exp(-((f2-f1)/.20)**2)
    corner=exp(-((f3-f1)/.24)**2)     # where three plates meet there is often a pore
    pore=corner*smooth((wrapped(n,rng,2.,9.)+.9)/1.6)
    h=-.050*groove-.115*pore+.030*(1-smooth(f1/1.))+.012*wrapped(n,rng,.25,1.)
    gx,gy=slopes(np.tile(h,(3,3)),mm);gx,gy=gx[n:2*n,n:2*n],gy[n:2*n,n:2*n]
    dark=np.clip(.45*groove+.9*pore,0,1)
    mottle=.5+.15*wrapped(n,rng,2.2,9.)+.13*wrapped(n,rng,7.,40.)
    save('tile',signed(gx),signed(gy),byte(mottle),byte(dark))

# ------------------------------------------------------------------ faces
W=296.;H=252.
def face_grid(n):
    j,i=np.mgrid[0:n,0:n];return W*((i+.5)/n-.5),240-H*(j+.5)/n
def face_slopes(h,n):
    # The picture is wider than it is tall, so work out each way separately.
    gy,gx=np.gradient(h);return gx*n/W,-gy*n/H

def brows(mara,n):
    """A few hundred hairs, each drawn, sweeping up at the nose and outwards at the temple."""
    k=2;S=n*k;im=Image.new('L',(S,S),0);d=ImageDraw.Draw(im);rng=np.random.default_rng(7 if mara else 9)
    px=lambda x,y:((x/W+.5)*S,(240-y)/H*S)
    for side in (-1,1):
        count=330 if mara else 400
        for _ in range(count):
            b=rng.uniform(-1.,1.0);b=np.sign(b)*abs(b)**1.05
            line=127+(3.0 if mara else 2.1)*cos(2.35*(b+.12))-2.5*b**3+(.9 if side>0 else 0)
            thick=(.35+(2.7 if mara else 3.7)*np.sqrt(max(0,1-b*b)))*(1-.45*b)
            v=rng.normal(0,.46);v=np.clip(v,-1,1)
            a=36+25*b;y=line+v*thick
            # Upwards by the nose, along in the middle, a little down at the end, and always in to the line.
            ang=np.interp(b,[-1,-.75,-.3,.4,1],[78,60,28,4,-22])-v*24+rng.normal(0,8)
            length=rng.uniform(4.6,8.2)*np.interp(b,[-1,-.6,.6,1],[.75,1,1,.62])
            t=np.linspace(0,1,7);bend=np.radians(ang-t*np.interp(b,[-1,.2,1],[22,10,12]))
            xs=a+np.r_[0,np.cumsum(cos(bend[1:]))]*length/6;ys=y+np.r_[0,np.cumsum(sin(bend[1:]))]*length/6
            tone=int(rng.uniform(120,255));wide=rng.uniform(.30,.58)
            for m in range(6):
                p,q=px(side*xs[m],ys[m]),px(side*xs[m+1],ys[m+1])
                w=max(1,wide*(1-.13*m)*S/W);d.line([p,q],fill=tone,width=int(round(w)))
    hairs=np.asarray(im.resize((n,n),Image.LANCZOS),float)/255
    X,Y=face_grid(n);a=np.abs(X);b=(a-36)/25
    line=127+(3.0 if mara else 2.1)*cos(2.35*(b+.12))-2.5*b**3+(X>0)*.9
    thick=(.35+(2.7 if mara else 3.7)*np.sqrt(np.clip(1-b*b,0,1)))*(1-.45*b)
    under=smooth((1-np.abs(b))*5)*exp(-((Y-line)/(thick*1.05+.6))**2)
    return np.clip(hairs*.95+.42*under,0,1)

def mouth(X,Y,mara):
    a=np.abs(X);width=26. if mara else 27.;v=a/width;arc=np.clip(1-v*v,0,1)
    edge=Y-(37+v*v*(4.2+np.sign(X)*.7))
    top=(5.2 if mara else 4.1)*arc*(1+.26*exp(-((v-.31)/.23)**2)-.22*exp(-(v/.14)**2))
    bottom=-(6.2 if mara else 5.2)*arc**.85
    return a,v,edge,top,bottom

def face(name,n=1024):
    mara=name=='mara';X,Y=face_grid(n);a,v,edge,top,bottom=mouth(X,Y,mara);rng=np.random.default_rng(3)
    lips=smooth((top-edge)*.55+.5)*smooth((edge-bottom)*.5+.5)*smooth((1.0-v)*9)
    seam=smooth((1.02-v)*9)*exp(-((edge-.4*cos(8*v))/(.75))**2)
    ey=105. if mara else 104.
    # ---- form, in millimetres
    h=np.zeros((n,n))
    h+=1.5*lips*np.where(edge>0,1-np.clip(edge/np.maximum(top,.4),0,1)**2,1.35*(1-np.clip(edge/np.minimum(bottom,-.4),0,1)**2))
    h-=1.5*seam
    crease=gaussian_filter(rng.standard_normal((n,n)),(9,1.3));crease/=crease.std()
    h+=.10*crease*lips
    h+=.75*exp(-((edge-top-1.)/1.1)**2)*smooth((.86-v)*6)             # the rim of the top lip
    h+=(-.95*exp(-(X/2.3)**2)+.6*exp(-((a-4.4)/1.7)**2))*smooth((Y-47)/4)*smooth((61-Y)/4)
    h-=1.25*bump(a,Y,0,27.5,17,3.2)                                   # under the bottom lip
    h-=1.1*bump(a,Y,width_of(mara)+2.2,41,2.8,3.8)                    # corners
    wing=curve([(5.5,62),(10,62.2),(13.8,65.5),(14.6,70.5),(12.4,75.5),(9.4,78)])
    h-=1.15*stroke(a,Y,wing,1.35);h+=1.2*bump(a,Y,10.,69,4.2,5.)      # nostrils' wings
    h-=1.9*bump(a,Y,7.4,64.6,2.9,1.7)
    h+=.9*bump(a,Y,0,72,6.,5.);h-=.35*exp(-(X/1.2)**2)*bump(a,Y,0,70,9,4)
    h+=.55*stroke(a,Y,[(4.,80),(4.6,100),(6,112)],2.6)                # sides of the bridge
    fold=curve([(14.5,75),(20,66),(25.5,56),(30,45)]);h-=.42*stroke(a,Y,fold,2.6)
    u=(a-36)/20;arch=np.clip(1-u*u,0,1);lid=ey+1.+(9.7 if mara else 8.1)*arch
    h-=.75*exp(-((Y-lid-5.0*arch-.3)/1.0)**2)*smooth((1.04-np.abs(u))*7)  # crease of the eyelid
    h+=.55*exp(-((Y-lid-2.3*arch)/1.7)**2)*smooth((1.0-np.abs(u))*7)
    low=ey-1.-(7.1 if mara else 6.4)*arch
    h+=.40*exp(-((Y-low+2.2)/1.7)**2)*smooth((.92-np.abs(u))*5)
    h-=.42*stroke(a,Y,curve([(17,99),(24,92.5),(34,89.5),(44,91.5)]),2.0) # hollow under the eye
    h+=.6*exp(-((Y-133)/7)**2)*bump(a,Y,33,133,26,8)
    h-=.5*bump(a,Y,0,121,7,9);h+=.35*bump(a,Y,0,16,8,7);h-=.22*exp(-(X/1.4)**2)*bump(a,Y,0,14,6,6)
    gx,gy=face_slopes(h,n)
    # ---- where light does not get to
    hollow=np.clip((gaussian_filter(h,7)-h)*.55,0,.6)
    dark=hollow+.55*bump(a,Y,7.6,65.,3.3,1.5)+.26*bump(a,Y,0,61.5,13,4.5)+.20*bump(a,Y,0,28.5,14,3.2)
    dark+=.34*bump(a,Y,width_of(mara)+.8,41.4,2.6,2.2)+.13*bump(a,Y,19,107,7,9)+.15*bump(a,Y,33,121,20,5.5)+.10*bump(a,Y,82,66,20,42)
    dark+=.20*exp(-((Y-lid-5.*arch)/.95)**2)*smooth((1.02-np.abs(u))*7)
    ink=np.clip(.92*seam*smooth((1-v)*7)+.35*bump(a,Y,width_of(mara)-.6,41.2,2.2,1.4)+.95*smooth((1.6-np.hypot((a-7.5)*.50,(Y-65.2-.10*(a-7.5))*1.05))/.9),0,1)
    # ---- blood near the surface
    blood=.40*bump(a,Y,54,79,25,17)+.40*bump(a,Y,0,71,11,9)+.26*bump(a,Y,11,66,6,6)+.22*bump(a,Y,0,15,14,9)
    blood+=.34*exp(-((Y-lid-1.5)/4.)**2)*smooth((1.1-np.abs(u))*4)+.30*exp(-((Y-low+1.5)/3.4)**2)*smooth((1.1-np.abs(u))*4)+.34*bump(a,Y,17,103,4,4)
    blood+=.18*bump(a,Y,0,150,44,20)+.16*bump(a,Y,0,40,34,12)
    save('face_%s_form'%name,signed(gx),signed(gy),byte(dark))
    save('face_%s_paint'%name,byte(brows(mara,n)),byte(lips),byte(ink),byte(blood))

def width_of(mara):return 26. if mara else 27.

def age(n=1024):
    X,Y=face_grid(n);a=np.abs(X);rng=np.random.default_rng(17);h=np.zeros((n,n));side=np.sign(X)
    def line(points,width,depth,mirror=True):
        nonlocal h
        x=a if mirror else X
        s=stroke(x,Y,curve(points),width);h-=depth*s;h+=depth*.34*stroke(x,Y,curve([(p[0],p[1]-width*2.1) for p in points]),width*1.5)
    # Forehead. Never quite level and never quite finished.
    for k,y in enumerate((141,149.5,158.5,168,177)):
        w=[40,50,53,47,36][k];xs=np.linspace(-w,w,9)
        line([(x,y+2.6*cos(x/24)+1.1*sin(x/9+k*2.1)) for x in xs],.95,[.62,.95,1.0,.8,.5][k],False)
    line([(6.5,117),(7.6,124),(6.8,133)],1.1,.95);line([(12.,120),(12.6,127)],.8,.35)
    # Crow's feet.
    for ang,l,d in ((38,15,.55),(22,19,.8),(5,21,.95),(-12,20,.8),(-28,17,.6)):
        t=np.radians(ang);line([(58+1.5*cos(t),103.5+1.5*sin(t)),(58+l*.55*cos(t),103.5+l*.55*sin(t)-.6),(58+l*cos(t),103.5+l*sin(t)-2.2)],.75,d)
    # Bags, two deep.
    line([(17.5,98),(25,90.5),(36,87.5),(47,91),(54,97)],1.2,1.0);line([(22,89),(33,83.5),(45,85.5)],.95,.45)
    h+=.65*bump(a,Y,35,92.5,14,3.2)
    # Nose to mouth, mouth to chin.
    line([(15,76),(20.5,67),(26.5,56),(32.5,44),(34,37)],1.75,1.9);line([(29.5,37),(31.5,29),(30.5,20)],1.3,1.0)
    line([(38.5,58),(42.5,47),(42,35)],1.1,.42)
    line([(-13,26.5),(0,24.6),(13,26.5)],1.2,.55,False)
    for x in np.r_[np.linspace(-21,21,13)]:line([(x,45.5+rng.uniform(-1,1)),(x*1.05+rng.uniform(-.5,.5),50),(x*1.09,54+rng.uniform(-1.5,2))],.48,.40,False)
    # Fine crossed lines on the cheeks and beside the eyes.
    where=np.clip(bump(a,Y,64,74,26,34)+.8*bump(a,Y,46,86,20,8)+.4*bump(a,Y,0,20,30,14),0,1)
    for way in (28,-34,64):
        t=np.radians(way);U=(X*side*cos(t)+Y*sin(t));f=gaussian_filter(rng.standard_normal((n,n)),2.2);f/=f.std()
        h-=.085*where*np.clip(sin(U*1.75+1.1*gaussian_filter(rng.standard_normal((n,n)),14)*50)+.2*f-.45,0,1)*1.6
    gx,gy=face_slopes(gaussian_filter(h,.7),n)
    dark=np.clip((gaussian_filter(h,6)-h)*.62,0,1)
    # Where a beard comes through.
    beard=smooth((66+.0042*a*a-Y)/20)*smooth((a-15)/22)+smooth((58-Y)/7)*smooth((Y-43)/5)*smooth((36-a)/9)*smooth((a-1)/5)+smooth((33-Y)/10)
    _,v,edge,top,bottom=mouth(X,Y,False)
    beard=np.clip(beard,0,1)*smooth((103-a)/16)*(1-smooth((top-edge+1.)*.7)*smooth((edge-bottom+1.)*.7)*smooth((1.05-v)*9))
    save('age',signed(gx),signed(gy),byte(dark),byte(beard))

# ------------------------------------------------------------------ bodies
def body(name,nx=512,ny=1024):
    mara=name=='mara';x,y=np.meshgrid((np.arange(nx)+.5)/nx*480,1920-(np.arange(ny)+.5)/ny*1920)
    ax=lambda q:(188 if mara else 212)+(1440-q)*.23          # middle of the arm at each height
    soft=.75 if mara else 1.
    B=lambda cx,cy,w,h:bump(x,y,cx,cy,w,h)
    L=lambda pts,w,**k:stroke(x,y,curve(pts),w,**k)
    out=[]
    for back in (False,True):
        h=np.zeros_like(x);dark=np.zeros_like(x);blood=np.zeros_like(x)
        # Elbows, wrists, shoulders and knees show their bones either way round.
        blood+=.5*B(100,500,34,36)+.35*B(103,96,34,16)+.45*B(ax(1150),1150,30,26)+.3*B(ax(1420),1430,44,34)+.35*(y<28)
        if not back:
            h+=3.6*L([(17,1470),(62,1475),(112,1488),(160,1487)],8.);h-=3.4*B(66,1499,30,11);h-=4.2*B(0,1476,11,10)
            h+=2.6*L([(13,1484),(27,1520),(44,1562),(55,1592)],8.5)
            h-=(1.1 if mara else 2.2)*L([(0,1452),(0,1290)],9.)
            h-=1.7*soft*L([(0,1262),(0,1010)],7.);h-=1.35*soft*L([(60,1240),(67,1150),(58,1030)],11)
            for q in ((1132,1184,1232) if not mara else (1180,)):h-=(1.15 if not mara else .4)*L([(6,q),(30,q+2),(56,q+7)],7.)
            h-=1.6*soft*L([(64,1268),(88,1236),(112,1190)],13);h-=1.4*soft*L([(128,1035),(98,980),(66,935)],12)
            h-=5.2*B(0,1093,5.5,8.5);dark+=.85*B(0,1093,4.2,6.5);h+=.9*B(0,1104,10,4)
            h+=2.6*B(100,501,22,26);h-=2.4*(B(71,493,9,26)+B(130,493,9,26));h-=1.4*L([(82,472),(100,466),(118,472)],6);h+=1.5*B(100,455,11,13)
            h+=2.2*soft*(B(76,556,15,32)+B(127,568,14,36));h-=1.2*soft*L([(108,800),(112,690),(104,585)],10)
            h+=1.7*L([(94,438),(93,300),(97,170)],8);h-=1.0*L([(107,420),(108,300)],9)
            h+=3.2*(B(76,98,10,11)+B(131,92,10,11))
            for k in range(-2,3):h+=.8*L([(103+k*4,112),(103+k*10,84),(103+k*13,58)],2.6)
            h-=1.3*L([(ax(1150)-30,1143),(ax(1150),1150),(ax(1150)+30,1158)],3.2);dark+=.12*L([(ax(1150)-26,1144),(ax(1150)+26,1157)],3)
            h+=1.9*soft*B(ax(1285)-6,1285,20,62);h-=1.5*soft*L([(ax(1390)-46,1470),(ax(1390)-42,1400),(ax(1330)-26,1335)],9)
            h-=.7*L([(ax(894)-24,893),(ax(894)+24,896)],1.7);h-=.5*L([(ax(900)-22,900),(ax(900)+22,902)],1.5);dark+=.14*L([(ax(894)-22,893),(ax(894)+22,896)],1.6)
            h+=.9*(L([(ax(900)-5,1000),(ax(900)-5,905)],2.4)+L([(ax(900)+5,985),(ax(900)+4,905)],2.2))
            blood+=.30*B(0,1440,70,46)+.22*B(0,1540,40,40)
            for q in (1534,1552):h-=.5*L([(4,q),(30,q+3),(50,q+9)],1.8)
            for k in range(6):h-=.35*L([(82+k*1.5,486+k*9),(100,484+k*9.5),(118-k*1.5,486+k*9)],2.)
        else:
            h-=3.4*soft*L([(0,1470),(0,1250),(0,1040)],12);h+=1.7*soft*L([(32,1270),(34,1150),(30,1050)],17)
            for k in range(9):h+=.55*B(0,1240-k*22,5,6)
            h+=2.4*B(0,1497,9,8)
            h+=2.5*soft*L([(60,1432),(66,1370),(84,1312)],11);h-=1.9*soft*L([(47,1430),(52,1370),(70,1300)],11);h-=1.3*soft*L([(84,1300),(118,1296),(146,1330)],11)
            h+=1.7*soft*L([(72,1440),(120,1452),(168,1462)],10)
            h-=2.7*B(38,1034,8,9);dark+=.10*B(38,1034,8,9)
            h+=3.0*B(ax(1152),1152,13,15)
            for k in range(5):h-=.75*L([(ax(1150)-15,1146+k*7),(ax(1150),1143+k*7.4),(ax(1150)+15,1146+k*7)],1.9)
            h-=1.5*soft*L([(ax(1330)-2,1350),(ax(1240),1262),(ax(1200)+4,1200)],10)
            h-=1.2*L([(74,498),(100,504),(126,498)],6.);h-=2.2*B(100,503,13,34);dark+=.08*L([(76,498),(124,498)],6.)
            h-=1.9*soft*L([(101,440),(100,370),(103,305)],8);h-=1.4*soft*L([(66,300),(84,272),(103,292),(120,262),(138,286)],9)
            h-=2.*(L([(87,215),(89,110)],6)+L([(118,215),(116,110)],6))
            h+=3.*(B(76,96,9,11)+B(131,92,9,11))
            for k in range(4):h-=.4*L([(88,70+k*7),(103,68+k*7),(118,70+k*7)],1.8)
            blood+=.5*B(103,28,30,28)+.2*B(0,1500,50,30)
        hy,hx=np.gradient(h);hx*=nx/480;hy*=-ny/1920
        hollow=np.clip((gaussian_filter(h,(6,10))-h)*.085,0,.35)
        out.append([hx,hy,np.clip(dark+hollow,0,1),np.clip(blood,0,1)])
    f,b=out;both=[np.concatenate([p,q],1) for p,q in zip(f,b)]
    save('body_%s_form'%name,signed(both[0]),signed(both[1]),byte(both[2]),byte(both[3]))

if __name__=='__main__':
    OUT.mkdir(parents=True,exist_ok=True)
    tile();age()
    for name in ('mara','leo'):face(name);body(name)
