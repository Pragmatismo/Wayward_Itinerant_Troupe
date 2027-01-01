"""A shopping centre from about 1988: shop fronts, lit signs, the upstairs that never opened, a glass
roof, escalators going nowhere, and what stands about in the middle.

Fronts face +Z and the floor is y=0. A bay is 6 m wide. A shop front stands on the line where the shop
begins. Everything for upstairs is drawn at the height it goes, over the same line, so it all lines up
at an elevation of nought. Upstairs and the roof are overhead: only seen by somebody standing under it.
"""
import base64
import io
import json
import math
import random
from PIL import Image,ImageDraw,ImageFilter
from kit_recipe import asset,part,parts,place,root,stem,turned,walling
from harbour_houses import onto,shade,loose
from signs import font,plain,script

WHITE,CREAM,BRASS,DARK,STEEL='f2eee6','e9dfcc','cba667','2c2f36','a3aba8'
PEACH,MINT,LILAC,TEAL,CORAL='efc3a9','b6d8c8','c9bcdc','3d8f93','e2725f'
GLASS='d5e6e4'          # clear enough to see what is in the window
WOOD,LEAF='9a6b43',('3f6b35','4c7b3d','5a8a45','6b9a4f')
BAY,UP,OUT,BACK,EAVES=6.,4.2,1.4,-1.6,8.6
HALF=8.6                # from the middle of the roof to where it lands on the walls

def box(x,y,z,w,h,d,c,yaw=0):part(x,y,z,w,h,d,c,'box',yaw)
def drum(x,y,z,w,h,c,d=None):part(x,y,z,w,h,d or w,c,'round')
def ball(x,y,z,w,h,d,c):part(x,y-h/2,z,w,h,d,c,'ball')
def bulb(x,y,z,k=.07,c='fff0c8'):part(x,y-k/2,z,k,k,k,c,'bulb')
def tilted(first,at=(0,0,0),pitch=0,yaw=0,roll=0):place(first,at,turned(pitch,yaw,roll))
def ring(x,y,z,r,t,c,n=24):
    for i in range(n):a,b=math.tau*i/n,math.tau*(i+1)/n;stem((x+r*math.cos(a),y,z+r*math.sin(a)),(x+r*math.cos(b),y,z+r*math.sin(b)),t,c)

# ------------------------------------------------------------------ pictures
def titan(size):return font('titan-one-latin-400-normal.woff2',size)
class Sheet:
    """Several pictures on one, and where each of them is."""
    def __init__(s,w,h,back=(0,0,0,0)):s.im=Image.new('RGBA',(w,h),back);s.at={};s.x=s.y=s.tall=0
    def add(s,name,im):
        im=im.convert('RGBA')
        if s.x+im.width>s.im.width:s.x=0;s.y+=s.tall;s.tall=0
        assert s.y+im.height<=s.im.height,name
        s.im.paste(im,(s.x,s.y));W,H=s.im.size;s.at[name]=[s.x/W,s.y/H,im.width/W,im.height/H];s.x+=im.width;s.tall=max(s.tall,im.height)
    def code(s,flat=False):
        out=io.BytesIO()
        if flat:s.im.convert('RGB').save(out,'JPEG',quality=88,subsampling=0)
        else:s.im.quantize(200).save(out,'PNG',optimize=True) if False else s.im.save(out,'PNG',optimize=True)
        return base64.b64encode(out.getvalue()).decode()
def picture(x,y,z,w,h,rect,yaw=0,shape='print',pitch=0,rough=.7):
    parts.append([shape,'ffffff',round(x,4),round(y+h/2,4),round(z,4),w,h,.001,yaw,rough,0,pitch,'atlas',rect])
def fitted(d,text,f,wide,big):
    while f(big).getlength(text)>wide:big-=2
    return f(big)
def centred(d,x,y,text,f,ink,**k):d.text((x,y),text,font=f,fill=ink,anchor='mm',align='center',**k)
def glow(im,by=7):
    """Lit letters, and what they do to the air."""
    halo=im.filter(ImageFilter.GaussianBlur(by));a=halo.getchannel('A').point(lambda v:int(v*.75));halo.putalpha(a);halo.alpha_composite(im);return halo

# ------------------------------------------------------------------ shop fronts
TRIM={'Peach':(PEACH,BRASS),'Mint':(MINT,WHITE),'Lilac':(LILAC,BRASS),'Black and brass':('33343b',BRASS),'White':(WHITE,STEEL)}
def fascia(c,t):
    box(0,2.95,.02,BAY,1.0,.34,c);box(0,2.93,.10,BAY,.06,.26,t);box(0,3.91,.10,BAY,.05,.26,t)
    for x in (-BAY/2+.11,BAY/2-.11):box(x,0,.02,.22,3.95,.40,c);box(x,0,.02,.26,.22,.44,t);box(x,2.70,.02,.26,.10,.44,t)
def pane(x,w,sill=.42,c=WHITE,t=BRASS):
    """A window to put things in, with a shelf behind it."""
    box(x,0,0,w,sill,.26,c);box(x,sill,0,w+.02,.035,.32,t);box(x,sill+.035,0,w,2.88-sill,.02,GLASS)
    for i in range(1,max(1,round(w/1.3))):box(x-w/2+i*w/max(1,round(w/1.3)),sill,0,.03,2.9-sill,.05,t)
    box(x,sill-.02,-.42,w,.05,.66,shade(c,.95))
def front(v,s):
    c,t=TRIM[s];fascia(c,t)
    if v=='Window, door, window':
        for q in (-1,1):pane(q*1.99,1.58,c=c,t=t);box(q*1.17,0,0,.06,2.95,.10,t)
        for q in (-1,1):box(q*1.12,1.0,.10,.03,.30,.03,t)
    elif v=='All window':pane(0,5.56,c=c,t=t)
    elif v=='Wide open':
        for q in (-1,1):box(q*2.62,0,0,.10,2.95,.12,t)
        box(0,2.78,0,5.3,.17,.20,shade(c,.9))
    elif v=='Shutter down':
        for i in range(24):box(0,.02+i*.122,0,5.56,.112,.05+.018*(i%2),shade('b9bfc0',.96+.04*(i%2)))
        box(0,.0,.02,5.56,.07,.09,STEEL);box(0,.28,.05,.16,.10,.05,DARK)
    elif v=='To let':
        for i in range(5):box((i-2)*1.112,0,0,1.10,2.95,.05,shade('d9c7a2',.95+.05*(i%2)))
        picture(0,.55,.032,4.6,1.9,BOARDS.at['To let'])
BOARDS=Sheet(1024,420)
def to_let():
    im=Image.new('RGB',(1020,420),'#3d8f93');d=ImageDraw.Draw(im)
    for i in range(9):d.polygon([(i*140-60,420),(i*140+20,420),(i*140+260,0),(i*140+180,0)],fill='#46a0a3')
    centred(d,510,110,'A THRILLING NEW SHOP',titan(70),'#fff3d6');centred(d,510,200,'is coming here',script(64),'#ffd27a');centred(d,510,300,'Autumn 1986',titan(60),'#fff3d6');centred(d,510,372,'(or call Brian, 2nd floor, if you can get up there)',plain(30),'#fff3d6')
    return im
SHOPS={'Frock and Awe':('Frock & Awe',script,'ffb3c9','Ladies’ and gentlemen’s fashions'),'Rewind Video':('REWIND',titan,'7be0ff','Video club · be kind'),'The Lash Resort':('The Lash Resort',script,'ff9ecb','Hair · nails · second chances'),
 'Coin Purgatory':('COIN PURGATORY',titan,'ffd24a','Amusements'),'Vinyl Resting Place':('Vinyl Resting Place',titan,'b9a4ff','Records and tapes'),'Sunward Holidays':('Sunward Holidays',script,'ffcf6b','It rains here as well'),
 'Sole Trader':('Sole Trader',titan,'9ff0c0','Shoes, mostly in pairs'),'Food Court':('THE FEEDING GROUND',titan,'ff8f6b','Seven kinds of chips'),'Carat and Stick':('Carat & Stick',script,'f6e7b0','Jewellers'),'Paws for Thought':('Paws for Thought',titan,'a8e08f','Pets and their people'),
 'Conveniences':('Conveniences',script,'dff2ff','No standing about'),'Monkey Business':('MONKEY BUSINESS',titan,'ffd24a','Soft play for the under fives')}
SIGNS=Sheet(1024,1640)
def sign_art(name,f,ink,under):
    im=Image.new('RGBA',(1024,136));d=ImageDraw.Draw(im);k=fitted(d,name,f,900,84)
    centred(d,512,52,name,k,'#'+ink,stroke_width=1,stroke_fill='#'+ink);im=glow(im);d=ImageDraw.Draw(im);centred(d,512,118,under,plain(26),'#f6f0e2')
    return im
def sign(v,s):
    c=dict(Dark='26262f',Cream='efe6d4')[s];box(0,0,0,5.0,.72,.06,c);box(0,-.02,.0,5.06,.03,.10,BRASS);box(0,.71,.0,5.06,.03,.10,BRASS)
    picture(0,.02,.036,5.0,.664,SIGNS.at[v],shape='neon')

# ------------------------------------------------------------------ upstairs
LEVEL2=Sheet(1024,260)
def level_two():
    im=Image.new('RGB',(1020,260),'#efe3cf');d=ImageDraw.Draw(im);d.rectangle((0,0,1020,26),fill='#c9bcdc');d.rectangle((0,234,1020,260),fill='#efc3a9')
    centred(d,510,92,'LEVEL 2',titan(86),'#3d8f93');centred(d,510,176,'Opening Spring 1987',script(54),'#e2725f');return im
def rail(a,b,z,y=UP):
    long=b-a;n=max(1,round(long/1.0))
    for i in range(n+1):box(a+long*i/n,y,z,.05,1.0,.05,BRASS)
    for i in range(n):box(a+long*(i+.5)/n,y+.10,z,long/n-.10,.76,.016,GLASS)
    box((a+b)/2,y+.97,z,long+.04,.055,.09,BRASS)
def gallery(v,s):
    w=3. if v=='Half a bay' else BAY;deep=OUT-BACK;mid=(OUT+BACK)/2
    box(0,UP-.25,mid,w,.25,deep,CREAM);box(0,UP-.28,OUT-.02,w,.34,.08,BRASS);box(0,UP,mid,w,.012,deep-.1,'8fb0ad')
    for i in range(int(w/2)):
        x=(i+.5-w/4)*2;drum(x,UP-.27,.75,.20,.03,WHITE);bulb(x,UP-.275,.75,.12)
    if v!='Gap for a bridge':rail(-w/2,w/2,OUT-.07)
    else:
        for q in (-1,1):rail(*sorted((q*1.5,q*w/2)),OUT-.07)
    # The wall behind, and the back of it, which is the outside.
    walling(0,UP-.3,BACK-.12,w,EAVES-UP+.3,.24,'Running-bond brick');box(0,UP,BACK+.02,w,EAVES-UP,.06,WHITE);box(0,UP,BACK+.06,w,.16,.05,BRASS);box(0,EAVES-.20,BACK+.10,w,.20,.20,CREAM)
    if v=='Hoarding':
        for i in range(5):box((i-2)*1.16,UP+.16,BACK+.06,1.14,2.5,.04,shade('e5d3ae',.95+.05*(i%2)))
        picture(0,UP+.75,BACK+.084,4.9,1.25,LEVEL2.at['two'])
    elif v=='Shutters' or v=='Gap for a bridge':
        for q in (-1,1):
            for i in range(20):box(q*1.5,UP+.02+i*.125,BACK+.06,2.3,.115,.04+.016*(i%2),shade('b9bfc0',.95+.05*(i%2)))
            box(q*1.5,UP+2.52,BACK+.10,2.5,.34,.18,(PEACH,MINT)[q>0])
    elif v=='Empty windows':
        for q in (-1,1):
            box(q*1.5,UP+.3,BACK+.05,2.3,2.2,.04,'3a4348');parts[-1].append(.2);box(q*1.5,UP+.2,BACK+.07,2.4,.1,.12,BRASS)
            for i in range(3):stem((q*1.5-.9+i*.5,UP+.6,BACK+.075),(q*1.5-.3+i*.5,UP+2.1,BACK+.075),.03,'e9eef0')
def bridge(v,s):
    """Across from one side to the other, 14 m from shop to shop, which is z from -5.6 to 5.6."""
    L=2*(7.-OUT);box(0,UP-.30,0,3.,.30,L+.1,CREAM)
    for q in (-1,1):
        box(q*1.47,UP-.34,0,.10,.42,L+.1,BRASS);f=len(parts);rail(-L/2,L/2,0);onto(f,(q*1.44,0,0),90)
    box(0,UP,0,2.9,.012,L+.1,'8fb0ad')
    for i in range(5):drum(0,UP-.32,(i-2)*2.1,.20,.03,WHITE);bulb(0,UP-.325,(i-2)*2.1,.12)
    for z in (-2.,2.):
        for q in (-1,1):stem((q*1.35,UP-.30,z),(q*1.35,EAVES+.8,z),.022,BRASS)
def roof(v,s):
    """One bay of it, right across. The glass rings when it is run along."""
    flat=5.2;top=10.7
    for q in (-1,1):
        box(0,EAVES,q*(flat+HALF+.2)/2,BAY,.16,HALF+.2-flat,WHITE);box(0,EAVES+.16,q*(flat+HALF+.2)/2,BAY,.04,HALF+.2-flat,'8d9598');box(0,EAVES-.14,q*flat,BAY,.44,.22,CREAM)
        for x in (-2,0,2):drum(x,EAVES-.03,q*6.9,.26,.03,WHITE);bulb(x,EAVES-.035,q*6.9,.15)
        pitch=math.degrees(math.atan2(top-EAVES-.3,flat));long=math.hypot(top-EAVES-.3,flat)
        for i in range(4):
            if v=='One pane out' and q<0 and i==1:continue
            k=len(parts);box(0,0,0,1.44,.03,long,'9cbfc1');place(k,((i-1.5)*1.5,(top+EAVES+.3)/2,q*flat/2),turned(q*pitch))
        if v=='One pane out' and q<0:
            # Out, and on to the roof. Somebody has been meaning to see to it.
            k=len(parts);box(0,0,-long*.33,1.44,.03,long*.34,'9cbfc1');place(k,(-.75,(top+EAVES+.3)/2,q*flat/2),turned(q*pitch))
        for i in range(5):stem(((i-2)*1.5,EAVES+.3,q*flat),((i-2)*1.5,top,0),.035,WHITE)
        for t in (.33,.66):stem((-3,EAVES+.3+(top-EAVES-.3)*t,q*flat*(1-t)),(3,EAVES+.3+(top-EAVES-.3)*t,q*flat*(1-t)),.028,WHITE)
    stem((-3,top,0),(3,top,0),.06,WHITE)
    # A truss at one end of each, which is the other end of the next.
    stem((-3,EAVES-.1,-flat),(-3,EAVES-.1,flat),.05,TEAL);n=8
    for i in range(n):
        a=-flat+2*flat*i/n;b=a+flat/n;c=a+2*flat/n;h=lambda z:EAVES+.3+(top-EAVES-.3)*(1-abs(z)/flat)
        stem((-3,EAVES-.1,a),(-3,h(b)-.05,b),.026,TEAL);stem((-3,h(b)-.05,b),(-3,EAVES-.1,c),.026,TEAL)
def escalators(v,s):
    """Two side by side, up to Level 2, both switched off. 8 m along +X from the bottom at x=-4."""
    n=20;run=6.4;x0=-3.2
    for q in (-1,1):
        z=q*.78
        for i in range(n):
            h=UP*(i+1)/n;box(x0+run*(i+.5)/n,h-.62,z,run/n+.01,.62,.98,'6c7479');box(x0+run*(i+.5)/n,h-.012,z,run/n-.02,.014,.96,'3c4246')
            box(x0+run*i/n+.006,h-UP/n,z,.02,UP/n,.96,'c9a94a' if i%5==0 else '555c61')
        for x,y in ((-3.6,0),(3.6,UP)):box(x,y-.03,z,.82,.05,1.0,'8b9296')
        for e in (-1,1):
            zz=z+e*.56;ang=math.atan2(UP,run)
            k=len(parts);long=math.hypot(run,UP)+.3;box(0,0,0,long,.86,.05,GLASS);box(0,-.52,0,long+.2,.30,.14,STEEL);box(0,.45,0,long+.1,.08,.11,DARK);place(k,(0,UP/2+.45,zz),turned(0,0,math.degrees(ang)))
            for x,y in ((-3.6,0),(3.6,UP)):box(x,y,zz,1.0,.84,.05,GLASS);box(x,y+.84,zz,1.06,.08,.11,DARK);ball(x+(-.53 if y==0 else .53),y+.84,zz,.13,.20,.11,DARK)
    for i in range(6):box(x0+run*(i+.5)/6,0,0,run/6+.01,max(.02,UP*(i+.2)/6-.3),2.5,CREAM)
    box(3.1,0,0,.5,UP-.3,2.6,CREAM)
    # Out of order. So is the notice.
    for q in (-1,1):box(-4.3,0,q*.78,.05,1.0,.05,BRASS);
    box(-4.3,.45,0,.03,.42,1.7,'d8423a');k=len(parts);picture(0,.47,0,1.5,.38,LEVEL2.at['off']);onto(k,(-4.32,0,0),-90)
def out_of_order():
    im=Image.new('RGB',(1020,258),'#d8423a');d=ImageDraw.Draw(im);centred(d,510,92,'TEMPORARILY OUT OF SERVICE',titan(56),'#fff3d6');centred(d,510,180,'since March 1985',script(54),'#ffd9a8');return im

# ------------------------------------------------------------------ both ends
NAME=Sheet(1024,300)
def name_art():
    im=Image.new('RGBA',(1024,190));d=ImageDraw.Draw(im);centred(d,512,66,'The Halcyon Centre',script(92),'#ffe7b0',stroke_width=1,stroke_fill='#ffe7b0');im=glow(im,9);d=ImageDraw.Draw(im);centred(d,512,160,'TEN SHOPS · ONE LEVEL · AMPLE PARKING',plain(34),'#f6f0e2');return im
def way_in(v,s):
    """The end wall, 17.5 m across, with a way through the middle and glass above it."""
    W=17.5;gap=6.4
    for q in (-1,1):
        walling(q*(W+gap)/4,-.3,0,(W-gap)/2,EAVES+.5,.5,'Running-bond brick');box(q*(W+gap)/4,0,.28,(W-gap)/2,.30,.08,TEAL);box(q*(gap/2+.25),0,0,.5,3.5,.66,CREAM)
        for i in range(2):
            x=q*(gap/2+1.5+i*2.1);box(x,.5,.24,1.5,2.5,.08,DARK);box(x,.55,.26,1.42,2.4,.08,'5b7f86');parts[-1].append(.2)
    box(0,3.4,0,gap+1.,.5,.76,CREAM);box(0,3.9,0,gap,3.5,.05,'9cbfc1')
    for i in range(7):box((i-3)*gap/6,3.9,0,.06,3.5,.12,WHITE)
    for y in (5.05,6.2):box(0,y,0,gap,.06,.12,WHITE)
    walling(0,7.4,0,gap+.02,EAVES-7.2,.5,'Running-bond brick')
    # The gable, to fill in under the glass.
    k=len(parts);walling(0,EAVES+.2,0,10.6,2.1,.44,'Running-bond brick',shape='gable');del k
    box(0,EAVES+.15,0,W+.2,.16,.64,CREAM)
    # Over the door, outside.
    box(0,3.35,1.1,gap+1.6,.16,1.9,WHITE);box(0,3.22,2.03,gap+1.6,.42,.08,TEAL)
    for q in (-1,1):stem((q*3.5,0,1.9),(q*3.5,3.35,1.9),.07,BRASS)
    for i in range(5):bulb((i-2)*1.4,3.33,1.2,.13)
    box(0,4.35,.34,8.6,1.6,.10,'27313a');picture(0,4.37,.395,8.6,1.56,NAME.at['name'],shape='neon')
def tall(v,s):
    """A plain end wall, to go behind whatever is at that end."""
    walling(0,-.3,0,17.5,EAVES+.5,.4,'Running-bond brick');walling(0,EAVES+.2,0,10.6,2.1,.38,'Running-bond brick',shape='gable');box(0,EAVES+.15,0,17.7,.16,.56,CREAM);box(0,0,.22,17.5,.22,.06,BRASS)

# ------------------------------------------------------------------ what stands about
def leaves(x,y,z,w,h,n,seed,c=LEAF):
    rng=random.Random(seed)
    for i in range(n):
        a=i*2.4;t=1-2*(i+.5)/n;r=math.sqrt(1-t*t);part(x+w*.5*r*math.cos(a),y+h*.5*t-.3,z+w*.5*r*math.sin(a),w*.52,h*.42,w*.52,c[rng.randrange(4)],'crown')
def tub(r,h=.46,c=CREAM,seat=True):
    n=16
    for i in range(n):
        a=math.tau*(i+.5)/n;box(r*math.cos(a),0,r*math.sin(a),2*r*math.tan(math.pi/n)+.02,h,.14,c,90-math.degrees(a))
        if seat:box((r+.16)*math.cos(a),h-.05,(r+.16)*math.sin(a),2*(r+.32)*math.tan(math.pi/n),.07,.44,WOOD,90-math.degrees(a));box((r-.02)*math.cos(a),h-.14,(r-.02)*math.sin(a),2*r*math.tan(math.pi/n)+.06,.06,.22,BRASS,90-math.degrees(a))
    drum(0,.02,0,2*r-.05,h-.06,'4a3626')
    rng=random.Random(4)
    for i in range(round(26*r)):a=i*2.4;q=(r-.2)*math.sqrt((i+.5)/(26*r));part(q*math.cos(a),h-.04,q*math.sin(a),.34,.26,.34,LEAF[i%4],'crown')
def planter(v,s):
    if v=='Weeping fig':
        tub(1.15)
        for q in (-1,1):stem((q*.10,.4,0),(-q*.08,1.6,.05),.065,'8d8573');stem((-q*.08,1.6,.05),(q*.35,2.9,q*.2),.05,'8d8573')
        leaves(0,3.5,0,2.3,2.2,26,2)
        for i in range(16):a=i*math.tau/16;loose(1.02*math.cos(a),2.15+.2*(i%3),1.02*math.sin(a),.16,.9,.16,LEAF[i%4],shape='crown')
    elif v=='Palms':
        tub(1.15)
        for x,z,h,l in ((-.35,.1,3.9,.10),(.30,.30,3.1,-.12),(.15,-.40,4.6,.05)):
            stem((x,.3,z),(x+l,h,z),.075,'8b7355')
            for i in range(int(h/.34)):drum(x+l*i*.34/h,.45+i*.34,z,.175,.03,'75603f')
            for i in range(9):
                a=math.tau*i/9+h
                for j,(r,y) in enumerate(((.35,.22),(.85,.24),(1.3,-.02))):k=len(parts);box(0,0,0,.52,.018,.26-.06*j,LEAF[(i+j)%4]);parts[-1].extend([.9,0,0,'loose']);place(k,(x+l+r*math.cos(a),h+y,z+r*math.sin(a)),turned(0,-math.degrees(a),(18,-4,-34)[j]))
    elif v=='Ferns':
        tub(.85);leaves(0,.85,0,1.5,.8,18,7)
    else:
        # It was here before the mall was.
        tub(1.75);B='6f5b45';rng=random.Random(8)
        for i in range(9):a=math.tau*i/9;stem((.62*math.cos(a),.2,.62*math.sin(a)),(.26*math.cos(a+.5),2.5,.26*math.sin(a+.5)),.17,B if i%2 else shade(B,1.1))
        ends=[(1.9,4.9,.4),(-1.7,5.2,.9),(.4,5.6,-1.9),(-1.2,4.6,-1.4),(.9,5.2,1.8)]
        for x,y,z in ends:
            stem((x*.1,2.4,z*.1),(x*.55,y*.76,z*.55),.15,B);stem((x*.55,y*.76,z*.55),(x,y,z),.10,B);leaves(x,y+.5,z,2.0,1.5,12,round(x*10),LEAF)
            stem((x*.72,y*.86,z*.72),(x*.76,1.0+rng.random(),z*.76),.018,shade(B,.9));parts[-1].extend([0,'line'])
        stem((0,2.4,0),(0,6.0,0),.13,B);leaves(0,6.6,0,2.6,1.6,16,5,LEAF)
GUIDE=Sheet(700,900)
def guide_art():
    im=Image.new('RGB',(700,900),'#26313a');d=ImageDraw.Draw(im);centred(d,350,56,'You are here',script(62),'#ffe7b0');centred(d,350,112,'(as far as we know)',plain(26),'#b6d8c8')
    d.rounded_rectangle((40,150,660,470),18,fill='#efe3cf')
    for i in range(5):
        for j,y in enumerate((160,400)):d.rectangle((52+i*120,y,162+i*120,y+60),fill=['#efc3a9','#b6d8c8','#c9bcdc','#ffd27a','#9fc9d6'][(i+j*2)%5],outline='#8a7a62')
    d.ellipse((250,280,310,340),fill='#9fc9d6');d.rectangle((370,300,470,322),fill='#8a7a62');d.ellipse((84,294,112,322),fill='#e2725f')
    for i,(a,b) in enumerate((('1','Frock & Awe'),('2','Rewind Video'),('3','The Lash Resort'),('4','Coin Purgatory'),('5','Vinyl Resting Place'),('6','Sunward Holidays'),('7','The Feeding Ground'),('8','The Majestic: Screens 1 and 4'))):d.text((70,496+i*46),a,font=titan(30),fill='#ffd27a');d.text((120,498+i*46),b,font=plain(28),fill='#f6f0e2')
    d.text((70,866),'Level 2: coming soon',font=plain(22),fill='#8fa3a6');return im
def directory(v,s):
    box(0,0,0,1.05,.10,.42,BRASS)
    for q in (-1,1):box(q*.47,.10,0,.06,1.92,.10,BRASS);
    box(0,.42,0,.94,1.56,.12,DARK)
    for yaw in (0,180):k=len(parts);picture(0,.47,.063,.86,1.44*.98,GUIDE.at['guide']);onto(k,(0,0,0),yaw)
    box(0,1.99,0,1.06,.12,.22,TEAL);bulb(0,2.17,0,.16)
RIDES={'Elephant':'8fb0c9','Rocket':'e2725f','Duck':'f2c94c'}
def ride(v,s):
    c=RIDES[v];part(0,0,0,.95,.30,1.35,TEAL,'padded');box(0,.30,0,.86,.03,1.26,BRASS);drum(0,.32,0,.20,.22,STEEL);box(.52,0,.55,.24,1.0,.26,CREAM);box(.52,.62,.69,.16,.22,.02,DARK);box(.52,.50,.70,.04,.07,.02,BRASS)
    if v=='Elephant':
        part(0,.50,-.05,.62,.56,.90,c,'ball');part(0,.72,.46,.50,.50,.46,c,'ball')
        for q in (-1,1):part(q*.30,.72,.40,.10,.46,.38,shade(c,.9),'ball');ball(q*.13,1.05,.66,.06,.07,.04,DARK)
        for i in range(6):ball(0,.92-.10*i,.70+.05*math.sin(i*.8)+.03*i,.16-.012*i,.14,.16-.012*i,c)
        part(0,.98,-.10,.40,.12,.44,CORAL,'padded')
    elif v=='Rocket':
        k=len(parts);drum(0,-.7,0,.56,1.15,c);part(0,.45,0,.56,.46,.56,WHITE,'cone');place(k,(0,.88,.05),turned(90))
        for a in range(3):k=len(parts);box(0,0,0,.04,.34,.42,BRASS);place(k,(.34*math.cos(a*2.1+.5),.88+.34*math.sin(a*2.1+.5),-.50),turned(0,0,math.degrees(a*2.1+.5)-90))
        part(0,1.06,-.06,.38,.16,.44,DARK,'padded')
    else:
        part(0,.48,-.05,.64,.52,.98,c,'ball');part(0,.86,.36,.40,.42,.40,c,'ball');part(0,.98,.58,.20,.10,.22,CORAL,'ball');part(0,.70,-.52,.20,.24,.26,c,'ball');part(0,.94,-.10,.38,.10,.40,WHITE,'padded')
        for q in (-1,1):ball(q*.11,1.14,.53,.05,.06,.04,DARK)
    stem((-.2,1.12,.24),(.2,1.12,.24),.014,STEEL)
BOOTH=Sheet(512,256)
def booth_art():
    im=Image.new('RGB',(512,128),'#e2725f');d=ImageDraw.Draw(im);centred(d,256,46,'PHOTOS',titan(62),'#fff3d6');centred(d,256,100,'Four poses. Three usable',plain(26),'#fff3d6');return im
def booth(v,s):
    box(0,0,0,1.55,.08,.85,DARK)
    for x in (-.74,.10,.74):box(x,.08,0,.06,1.90,.80,CREAM)
    box(0,.08,-.40,1.5,1.90,.05,CREAM);box(0,1.96,0,1.58,.10,.88,CORAL);picture(0,2.06,.30,1.5,.375,BOOTH.at['booth']);box(0,2.06,.27,1.54,.40,.05,CORAL);box(.42,.08,.38,.60,1.90,.04,TEAL);box(.42,1.05,.405,.40,.52,.01,WHITE)
    for i in range(4):box(.42,1.08+i*.12,.412,.10,.10,.006,('c98f7a','8fb0c9','d9b36a','7f9f7a')[i])
    drum(-.34,.08,0,.05,.42,STEEL);drum(-.34,.50,0,.34,.06,DARK)
    for i in range(7):loose(-.68+i*.115,.72,.37+.018*(i%2),.12,1.22,.02,shade('7a2f45',.92+.10*(i%2)))
def gum(v,s):
    for i in range(3):
        x=(i-1)*.34;drum(x,0,0,.24,.03,DARK);drum(x,.03,0,.05,.62,STEEL);box(x,.62,0,.24,.24,.22,(CORAL,TEAL,'f2c94c')[i]);box(x,.68,.115,.07,.07,.02,STEEL);ball(x,1.02,0,.30,.32,.30,GLASS);drum(x,1.16,0,.16,.05,(CORAL,TEAL,'f2c94c')[i])
        for j in range(14):a=j*2.4;r=.09*math.sqrt((j+.5)/14);ball(x+r*math.cos(a),.93+.05*(j%3),r*math.sin(a),.05,.05,.05,('d8423a','f2c94c','3d8f93','f2eee6','5a8a45')[j%5])
def phones(v,s):
    for i in range(3):
        x=(i-1)*.78;box(x,0,-.20,.06,1.1,.06,STEEL);box(x,.95,-.16,.68,1.05,.05,'5a4a3c')
        for q in (-1,1):box(x+q*.34,.95,.03,.03,1.05,.42,GLASS)
        box(x,2.0,.02,.72,.14,.46,TEAL);box(x,1.18,-.08,.28,.46,.12,DARK);box(x+.05,1.34,-.015,.13,.15,.01,STEEL);box(x-.09,1.24,.00,.05,.24,.05,DARK);box(x,.98,-.02,.62,.03,.30,STEEL);box(x+.19,1.0,.0,.20,.07,.24,'f2c94c')
        for j in range(5):ball(x-.09+.012*math.sin(j),1.20-.05*j,.0,.018,.05,.018,STEEL)
CARTS={'Sunglasses':('Shades of Grey Area',LILAC),'Keys and heels':('Keys Cut, Heels Mended',MINT),'Watches':('Other Times',PEACH)}
CART=Sheet(512,256)
def cart(v,s):
    c=CARTS[v][1];box(0,.16,0,1.9,.70,1.05,WOOD);box(0,.86,0,2.0,.05,1.15,CREAM)
    for x in (-.7,.7):
        for z in (-.53,.53):k=len(parts);ring(0,0,0,.20,.022,BRASS,12);place(k,(x,.22,z),turned(90))
    for x in (-.95,.95):
        for z in (-.52,.52):drum(x,.9,z,.05,1.25,BRASS)
    for i in range(8):k=len(parts);box(0,0,0,.265,.03,.78,c if i%2 else WHITE);parts[-1].extend([.92,0,0,'canvas']);place(k,((i-3.5)*.265,2.32,.34),turned(20));k=len(parts);box(0,0,0,.265,.03,.78,c if i%2 else WHITE);parts[-1].extend([.92,0,0,'canvas']);place(k,((i-3.5)*.265,2.32,-.34),turned(-20))
    for yaw in (0,180):k=len(parts);picture(0,.32,.532,1.6,.40,CART.at[v]);onto(k,(0,0,0),yaw)
    few={'Full':4,'Low':2,'Empty':0}[s]
    if v=='Sunglasses':
        for i in range(3):
            x=(i-1)*.6;box(x,.91,0,.42,.78,.06,WHITE)
            for j in range(4):
                if (i+j)%4>=few:continue
                for z in (-.045,.045):
                    for q in (-1,1):ball(x+q*.075,1.04+j*.18,z,.12,.085,.03,('d8423a','3d8f93','2c2f36','f2c94c')[(i+j)%4])
    elif v=='Watches':
        box(0,.91,0,1.6,.26,.80,GLASS)
        for i in range(2*few):
            for z in (-.2,.2):drum((i-3.5)*.19,.93,z,.07,.03,(BRASS,STEEL)[i%2]);box((i-3.5)*.19,.935,z,.03,.012,.16,DARK)
    else:
        box(-.5,.91,-.3,.7,.9,.06,DARK)
        for i in range({4:18,2:8,0:0}[few]):box(-.75+(i%6)*.1,1.12+(i//6)*.24,-.26,.03,.13,.01,(BRASS,STEEL)[i%2])
        box(.45,.91,0,.40,.34,.40,STEEL);drum(.45,1.25,0,.12,.10,CORAL);box(.05,.91,.3,.30,.09,.12,'4a3626')

# ------------------------------------------------------------------ the shops
FILMS=(('The Cop Who\nKnew Too Little','e2725f','2b2130'),('Love, and\nOther Car Parks','efc3a9','7a2f45'),('It Came From the\nShallow End','3d8f93','eaf6c9'),('Two Weddings\nand a Coach','f2c94c','2c4a6b'),('Ninja\nAccountant','26262f','ffd24a'),('Ghost Ferry','4a5a7a','dff2ff'))
def poster_art(i,w=256,h=360):
    t,a,b=FILMS[i];im=Image.new('RGB',(w,h),'#'+a);d=ImageDraw.Draw(im);rng=random.Random(i);k=w/256
    for j in range(14):d.line((0,h*.55+j*12*k,w,h*.45+j*16*k),fill='#'+shade(a,.9),width=max(1,int(5*k)))
    if i==0:d.rectangle((90*k,150*k,166*k,300*k),fill='#'+b);d.ellipse((98*k,96*k,158*k,160*k),fill='#'+b);d.rectangle((84*k,92*k,172*k,108*k),fill='#'+b);d.polygon([(100*k,128*k),(124*k,128*k),(118*k,140*k)],fill='#fff3d6');d.polygon([(134*k,128*k),(158*k,128*k),(140*k,140*k)],fill='#fff3d6')
    elif i==1:
        for j in range(4):d.rectangle((20*k+j*58*k,200*k,66*k+j*58*k,290*k),outline='#fff3d6',width=int(4*k))
        d.ellipse((78*k,96*k,128*k,146*k),fill='#'+b);d.ellipse((120*k,96*k,170*k,146*k),fill='#'+b);d.polygon([(82*k,130*k),(166*k,130*k),(124*k,186*k)],fill='#'+b)
    elif i==2:
        d.rectangle((0,210*k,w,h),fill='#2b6f86')
        for j in range(6):d.arc((j*50*k-10*k,196*k,j*50*k+50*k,226*k),180,360,fill='#dff2ff',width=int(4*k))
        d.polygon([(100*k,214*k),(150*k,96*k),(176*k,214*k)],fill='#'+shade(b,.7));d.ellipse((138*k,140*k,152*k,154*k),fill='#26262f')
    elif i==3:d.rounded_rectangle((36*k,160*k,220*k,250*k),int(16*k),fill='#'+b);[d.rectangle((50*k+j*42*k,174*k,82*k+j*42*k,204*k),fill='#dff2ff') for j in range(4)];[d.ellipse((60*k+j*96*k,232*k,94*k+j*96*k,266*k),fill='#26262f') for j in range(2)]
    elif i==4:d.rectangle((70*k,110*k,186*k,290*k),fill='#f2eee6');[d.rectangle((84*k+(j%3)*34*k,170*k+(j//3)*28*k,108*k+(j%3)*34*k,190*k+(j//3)*28*k),fill='#'+b) for j in range(12)];d.rectangle((84*k,122*k,172*k,156*k),fill='#b6d8c8');d.line((20*k,300*k,236*k,90*k),fill='#a3aba8',width=int(8*k))
    else:d.polygon([(40*k,230*k),(216*k,230*k),(190*k,276*k),(66*k,276*k)],fill='#'+b);d.rectangle((90*k,170*k,166*k,230*k),fill='#'+b);d.ellipse((104*k,110*k,152*k,170*k),fill='#'+b);d.ellipse((114*k,128*k,124*k,142*k),fill='#'+a);d.ellipse((132*k,128*k,142*k,142*k),fill='#'+a)
    f=titan(int(30*k));centred(d,w/2,44*k,t,f,'#fff3d6',stroke_width=max(1,int(2*k)),stroke_fill='#'+shade(a,.5));centred(d,w/2,h-20*k,'Coming to a shelf near you' if i%2 else 'Based on a true car park',plain(int(13*k)),'#fff3d6');return im
TAPES=Sheet(1024,900)
def tapes():
    """Six posters, and three strips of spines."""
    for i in range(6):TAPES.add('film%d'%i,poster_art(i,256,360) if i<4 else poster_art(i,256,360))
def spines():
    rng=random.Random(12);im=Image.new('RGB',(1024,176),'#1c1e24');d=ImageDraw.Draw(im);x=0;f=plain(15)
    names=['Sleet II','Dawn of the Tuesday','Bad Knees','A Man and His Van','The Long Queue','Swamp Divorce','Hot Tub Inspector','Mother of the Year','Hands Off My Marrow','Passion Island 4','Aerobics for Dads','The Quiet Lodger','Fists of Custard','Return of the Nephew']
    while x<1020:
        w=rng.choice((26,28,30));c='#'+rng.choice(('c5303a','2f62a8','26282c','e5bd3c','3d8f93','7a2f45','efe3cf','5a8a45','c9bcdc'));d.rectangle((x+1,4,x+w-2,172),fill=c)
        t=Image.new('RGBA',(160,w-6));q=ImageDraw.Draw(t);n=rng.choice(names);ink='#26282c' if c in ('#efe3cf','#e5bd3c','#c9bcdc') else '#fff3d6';k=fitted(q,n,plain,140,15);q.text((8,(w-6)/2),n,font=k,fill=ink,anchor='lm');t=t.rotate(-90,expand=True);im.paste(t,(x+3,8),t);x+=w
    return im
def video_rack(v,s):
    """Wall: 2.4 m, against something. Island: the same on both sides and lower."""
    both=v=='Island';w=2.4;rows=4 if both else 5;h=rows*.33+.16
    box(0,0,0 if both else .16,w,.14,.62 if both else .34,DARK)
    for yaw in ((0,180) if both else (0,)):
        k=len(parts);z=.02 if both else 0
        box(0,0,z,w,h,.03,'4b3b57')
        for i in range(rows):
            y=.14+i*.33;box(0,y,z+.13,w,.025,.24,'6a5478')
            if s!='Empty':
                face=(i+(0 if both else 1))%3==0
                if face and s=='Full':
                    for j in range(7):box((j-3)*.33,y+.03,z+.12,.145,.235,.035,DARK);picture((j-3)*.33,y+.035,z+.140,.14,.225,TAPES.at['film%d'%((i*2+j)%6)])
                elif face:
                    for j in (0,3,4):box((j-3)*.33,y+.03,z+.12,.145,.235,.035,DARK);picture((j-3)*.33,y+.035,z+.140,.14,.225,TAPES.at['film%d'%((i*2+j)%6)])
                else:
                    a=w-.06 if s=='Full' else 1.2;box(-(w-.06-a)/2,y+.026,z+.10,a,.20,.13,'1c1e24');picture(-(w-.06-a)/2,y+.026,z+.167,a,.20,[TAPES.at['spines'][0],TAPES.at['spines'][1],TAPES.at['spines'][2]*a/2.34,TAPES.at['spines'][3]])
        onto(k,(0,0,0),yaw)
    for q in (-1,1):box(q*(w/2+.015),0,0 if both else .13,.04,h+.04,.62 if both else .32,'e2725f')
    box(0,h+.0,0 if both else .13,w+.08,.05,.64 if both else .34,'e2725f')
def tape(v,s):
    i=[t[0].replace('\n',' ') for t in FILMS].index(v);part(0,0,0,.110,.190,.028,DARK,'box');picture(0,.002,.0146,.106,.186,TAPES2.at['film%d'%i]);picture(0,.002,-.0146,.106,.186,TAPES2.at['film%d'%i],180)
TAPES2=Sheet(384,384)
def standee(v,s):
    """Cardboard, life size, and not very like him."""
    i=[t[0].replace('\n',' ') for t in FILMS].index(v);box(0,0,0,1.02,1.50,.012,CREAM);picture(0,.03,.008,1.0,1.44,TAPES.at['film%d'%i]);box(0,1.50,0,1.10,.26,.014,'e2725f');k=len(parts);box(0,0,0,.30,1.1,.01,'b79d72');place(k,(0,.52,-.20),turned(-18));box(0,0,.02,1.04,.10,.20,DARK)
def returns(v,s):
    box(0,0,0,.62,1.05,.46,TEAL);box(0,1.05,0,.66,.05,.50,DARK);box(0,.76,.235,.44,.07,.01,'111317');box(0,.42,.236,.50,.24,.004,CREAM);picture(0,.43,.240,.48,.22,RETURNS.at['r'])
RETURNS=Sheet(256,128)
def cloth_row(x0,x1,y,z,n,seed,long=.85):
    rng=random.Random(seed);C=('c9485b','2f6f86','e5bd3c','7a5a8c','efe3cf','3f6b57','e08a5f','26313a','c9bcdc')
    for i in range(n):x=x0+(x1-x0)*(i+.5)/n;c=C[rng.randrange(9)];l=long*rng.uniform(.8,1.05);loose(x,y-l-.06,z,.035,l,.44,c);loose(x,y-.14,z,.04,.10,.40,c);stem((x,y-.05,z),(x,y+.01,z),.006,STEEL)
def rails(v,s):
    n={'Full':1.,'Low':.4,'Empty':0}[s]
    if v=='Straight':
        for q in (-1,1):stem((q*.75,.05,0),(q*.75,1.5,0),.018,BRASS);stem((q*.75,.05,-.28),(q*.75,.05,.28),.018,BRASS)
        stem((-.78,1.5,0),(.78,1.5,0),.018,BRASS)
        if n:cloth_row(-.68,-.68+1.36*n,1.5,0,round(18*n),3)
    else:
        for i in range(4):a=math.tau*i/4+.4;stem((0,.05,0),(.42*math.cos(a),.03,.42*math.sin(a)),.018,BRASS)
        stem((0,.04,0),(0,1.34,0),.02,BRASS);ring(0,1.34,0,.48,.016,BRASS);k=0
        for i in range(4):a=math.tau*i/4;stem((0,1.34,0),(.48*math.cos(a),1.34,.48*math.sin(a)),.012,BRASS)
        rng=random.Random(5);C=('c9485b','2f6f86','e5bd3c','7a5a8c','efe3cf','3f6b57','e08a5f')
        for i in range(round(26*n)):a=math.tau*i/26;f=len(parts);l=rng.uniform(.7,.9);loose(0,-l-.05,0,.035,l,.40,C[rng.randrange(7)]);onto(f,(.48*math.cos(a),1.34,.48*math.sin(a)),-math.degrees(a))
def dummy(v,s):
    """A dressmaker's one, with no head and no opinions."""
    for i in range(3):a=math.tau*i/3+.5;stem((0,.10,0),(.26*math.cos(a),.02,.26*math.sin(a)),.016,WOOD)
    stem((0,.05,0),(0,.95,0),.020,WOOD)
    rows=lambda r,c:parts.append(['loft',c,0,0,0,1,1,1,0,.85,0,0,dict(rows=[[*q,c] for q in r],n=22,exact=True)])
    body=[[.92,0,0,.10,.08],[.94,0,0,.165,.115],[1.08,0,0,.150,.105],[1.18,0,0,.125,.090],[1.34,0,.01,.165,.120],[1.46,0,0,.175,.095],[1.54,0,0,.080,.060],[1.60,0,0,.060,.055],[1.61,0,0,.01,.01]]
    rows(body,'d9c3a5');ball(0,1.64,0,.07,.07,.07,WOOD);grow=lambda a,b,k:[[y,x,z,w*k+.008,d*k+.008] for y,x,z,w,d in body if a<=y<=b]
    if v=='Evening gown':rows([[.10,0,0,.42,.40],[.50,0,0,.29,.27],[.95,0,0,.185,.135]]+grow(1.0,1.40,1.05),'7a2f45');box(0,1.16,.0,.27,.05,.20,BRASS)
    elif v=='Suit and tie':rows([[.74,0,0,.20,.15]]+grow(.92,1.50,1.16),'34404f');box(0,1.16,.125,.07,.34,.02,'f2eee6');box(0,1.12,.140,.035,.36,.01,'c5303a')
    elif v=='Tracksuit':rows([[.86,0,0,.19,.14]]+grow(.92,1.50,1.20),'3d8f93');box(0,1.02,.145,.02,.48,.02,WHITE);[box(q*.17,1.30,.05,.06,.10,.14,'e2725f') for q in (-1,1)]
    else:rows([[.42,0,0,.30,.26],[.90,0,0,.21,.165]]+grow(1.0,1.50,1.22),'e5bd3c');box(0,1.14,0,.31,.04,.25,shade('e5bd3c',.8));[ball(0,.62+.2*i,.20-.03*i,.03,.03,.02,DARK) for i in range(4)]
def cubicle(v,s):
    c={'Peach':PEACH,'Mint':MINT}[v]
    for q in (-1,1):box(q*.56,0,0,.06,2.15,1.15,c)
    box(0,0,-.55,1.06,2.15,.05,c);box(0,.35,-.515,.50,1.45,.01,'dfeaec');parts[-1].append(.08);box(0,.42,-.40,.60,.05,.26,WOOD);stem((-.56,2.05,.52),(.56,2.05,.52),.014,BRASS)
    for i in range(8):loose(-.48+i*(.137 if s=='Shut' else .055),.25,.52+.02*(i%2),.14 if s=='Shut' else .06,1.78,.02,shade('7a2f45',.92+.1*(i%2)))
def counter_glass(v,s):
    box(0,0,0,1.8,.46,.55,WHITE);box(0,0,.285,1.8,.10,.02,BRASS);box(0,.46,0,1.78,.48,.53,GLASS);box(0,.94,0,1.84,.045,.59,GLASS);box(0,.70,0,1.72,.012,.44,GLASS)
    for x in (-.89,.89):
        for z in (-.26,.26):box(x,.46,z,.03,.50,.03,BRASS)
    if v=='Make-up':
        for y in (.47,.715):
            for i in range(11):drum((i-5)*.155,y,.10,.05,.02,('c5303a','d9587a','e08a5f','7a2f45')[i%4]);drum((i-5)*.155,y,-.06,.026,.07,BRASS);drum((i-5)*.155,y+.07,-.06,.022,.03,('c5303a','d9587a')[i%2])
        box(-.55,.985,0,.30,.34,.03,BRASS);box(-.55,1.0,.016,.26,.30,.01,'dfeaec')
    elif v=='Perfume':
        for y in (.47,.715):
            for i in range(9):part((i-4)*.19,y,.0,.085,.11,.05,('efc3a9','c9bcdc','b6d8c8','f2e0a8')[i%4],'padded');drum((i-4)*.19,y+.11,0,.03,.04,BRASS)
        for i in range(4):part(-.5+i*.34,.985,.05,.10,.15,.06,('c9bcdc','efc3a9','b6d8c8','f2e0a8')[i],'padded');ball(-.5+i*.34,1.17,.05,.05,.06,.05,BRASS)
    else:
        for y in (.47,.715):
            box(0,y,0,1.66,.03,.40,'2c2130')
            for i in range(9):drum((i-4)*.18,y+.03,.08,.05,.012,BRASS);ball((i-4)*.18,y+.055,.08,.022,.026,.022,('d8423a','dff2ff','5a8a45')[i%3]);drum((i-4)*.18,y+.03,-.08,.07,.014,(BRASS,STEEL)[i%2])

# ------------------------------------------------------------------ the pictures
SHOWING=Sheet(1024,520)
def showing_art():
    im=Image.new('RGB',(1024,250),'#fbf3dc');d=ImageDraw.Draw(im)
    for y in (66,142,218):d.line((0,y,1024,y),fill='#cdbf9f',width=3)
    for i,t in enumerate(('1  THE COP WHO KNEW TO LITTLE','4  GHOST FERY        LATE  LATE','NO  HOT  FOOD   NO  MONKYS')):centred(d,512,34+i*76,t,titan(50),'#26262f')
    return im
def majestic():
    im=Image.new('RGBA',(1024,250));d=ImageDraw.Draw(im);centred(d,512,112,'MAJESTIC',titan(190),'#ffd24a',stroke_width=2,stroke_fill='#e2725f');return glow(im,10)
def cinema_front(v,s):
    """The end of the mall, 17.5 m across, with a way through the middle and a canopy of bulbs."""
    W=17.5;gap=5.;R='7a2436'
    for q in (-1,1):
        box(q*(W+gap)/4,0,0,(W-gap)/2,EAVES,.40,R);box(q*(W+gap)/4,0,.22,(W-gap)/2,.26,.06,BRASS)
        for i in range(5):box(q*(gap/2+.5+i*1.25),.26,.21,.10,EAVES-.3,.06,BRASS)
        for i in range(2):x=q*(gap/2+1.75+i*2.5);box(x,.75,.22,1.16,1.66,.06,BRASS);box(x,.80,.245,1.06,1.56,.04,DARK);picture(x,.82,.268,1.04,1.5,SHOWPOSTERS[(q>0)*2+i]);bulb(x,2.52,.34,.10)
    box(0,3.1,0,gap+.02,EAVES-3.1,.40,R);walling(0,EAVES,0,10.6,2.1,.36,'Running-bond brick',shape='gable')
    # The canopy.
    box(0,3.1,1.05,gap+3.4,.95,1.8,R);box(0,3.06,1.05,gap+3.5,.07,1.9,BRASS);box(0,4.02,1.05,gap+3.5,.07,1.9,BRASS);picture(0,3.16,1.96,gap+2.9,.84,SHOWING.at['now'])
    n=26
    for i in range(n):
        x=(i-(n-1)/2)*(gap+3.3)/(n-1)
        for y in (3.10,4.06):bulb(x,y,2.0,.08,('fff0c8','ffd27a')[i%2])
    for i in range(6):
        for z in (.5,1.1,1.7):bulb((i-2.5)*1.3,3.05,z,.10)
    box(0,4.5,.5,8.2,2.1,.12,'2b1020');picture(0,4.55,.57,8.0,1.95,SHOWING.at['name'],shape='neon')
    for q in (-1,1):
        box(q*4.25,4.3,.55,.28,3.2,.34,BRASS);ball(q*4.25,7.66,.55,.40,.40,.40,'ffd24a')
        for i in range(12):bulb(q*4.25,4.45+i*.25,.74,.09,'ffd27a')
SHOWPOSTERS=[]
def screen(v,s):
    w,h={'Big':(9.,4.05),'Small':(4.,2.25)}[v];y={'Big':1.1,'Small':.9}[v];box(0,y-.14,-.06,w+.5,h+.28,.10,'15161a');box(0,y,-.005,w,h,.01,'e9ecec');R='7a2436'
    # Real curtains, as heavy as they look. They will take a monkey, all the way up to the rail.
    for q in (-1,1):
        for i in range(9):box(q*(w/2+.18+i*.11),0,.10+.05*(i%2),.12,y+h+.42,.06,shade(R,.88+.14*(i%2)))
    n=round(w/.5)
    for i in range(n):x=(i+.5-n/2)*(w+.2)/n;loose(x,y+h+.02-.12*(1-abs(2*(i+.5)/n-1)),.14,(w+.2)/n+.02,.42,.08,shade(R,.92+.1*(i%2)));loose(x,y+h+.0-.12*(1-abs(2*(i+.5)/n-1)),.19,(w+.2)/n,.04,.02,BRASS)
    box(0,y+h+.40,.03,w+2.3,.10,.32,BRASS);d=.6 if v=='Big' else 0
    # Where the floor slopes down to it, the front of the stage goes on down.
    box(0,-d,.35,w+2.2,y-.45+d,1.1,DARK);box(0,y-.45,.35,w+2.3,.05,1.2,WOOD)
def seats(v,s):
    """A row of four that tip up. They have been sat in."""
    c={'Claret':'7a2436','Navy':'2b3a5c'}[v]
    for i in range(5):box((i-2)*.58,0,0,.07,.60,.46,DARK);box((i-2)*.58,.60,.02,.085,.05,.44,WOOD)
    for i in range(4):x=(i-1.5)*.58;part(x,.36,.05,.48,.11,.44,c,'padded');k=len(parts);part(0,0,0,.49,.66,.11,c,'padded');place(k,(x,.42,-.20),turned(-9))
def popcorn(v,s):
    box(0,0,0,.78,.86,.60,CORAL);box(0,.86,0,.82,.04,.64,BRASS);box(0,.90,0,.76,.66,.58,GLASS);box(0,1.56,0,.84,.16,.66,CORAL);part(0,1.72,0,.72,.14,.54,BRASS,'padded');drum(0,1.26,0,.24,.16,STEEL);stem((0,1.42,0),(0,1.56,0),.012,STEEL);rng=random.Random(2)
    for i in range(70):ball(rng.uniform(-.32,.32),.93+.16*rng.random()**2,rng.uniform(-.23,.23),.075,.065,.07,('fff3cf','f6e3a6','fffaf0')[i%3])
    for i in range(3):k=len(parts);part(0,0,0,.14,.20,.14,WHITE,'round');box(0,.02,.071,.05,.16,.002,'c5303a');place(k,(-.26+i*.17,.90,.42),turned());
    box(0,.80,.42,.70,.10,.22,BRASS)
def rope(v,s):
    c={'Claret':'7a2436','Navy':'2b3a5c'}[v]
    for q in (-1,1):drum(q*.8,0,0,.32,.04,BRASS);drum(q*.8,.04,0,.05,.90,BRASS);ball(q*.8,.99,0,.10,.10,.10,BRASS)
    n=12;h=lambda t:.84-.26*4*t*(1-t)
    for i in range(n):stem((-.8+1.6*i/n,h(i/n),0),(-.8+1.6*(i+1)/n,h((i+1)/n),0),.020,c);parts[-1].extend([0,'line'])
def ticket(v,s):
    box(0,0,0,1.9,1.0,1.1,'7a2436');box(0,1.0,0,2.0,.06,1.25,BRASS);box(0,1.06,.50,1.86,1.1,.03,GLASS)
    for x in (-.93,.93):box(x,1.06,0,.06,1.10,1.06,BRASS)
    box(0,2.16,0,2.05,.34,1.25,'7a2436');picture(0,2.19,.632,1.9,.28,TICKETS.at['t']);drum(0,1.30,.52,.24,.02,DARK);box(-.5,1.06,.1,.36,.26,.30,CREAM);drum(.5,1.06,.1,.16,.10,CORAL)
    for i in range(9):bulb((i-4)*.23,2.56,.60,.07,'ffd27a')
TICKETS=Sheet(512,128)
def projector(v,s):
    box(0,0,0,.5,.9,.7,DARK);box(0,.9,0,.34,.42,.62,'4a5054');drum(0,1.32,0,.10,.04,STEEL)
    for z in (-.16,.24):k=len(parts);drum(0,-.03,0,.46,.05,STEEL);drum(0,-.035,0,.12,.07,DARK);place(k,(-.02,1.58,z),turned(0,0,90))
    k=len(parts);drum(0,0,0,.14,.26,STEEL);place(k,(0,1.12,.30),turned(90));bulb(0,1.14,.60,.10,'fffbe8')
FOODS={'Burgers':('Bun Intended','e2725f','fff3d6'),'Noodles':('Thai the Knot','3d8f93','ffe7b0'),'Chips':('The Chipping Forecast','2c4a6b','fff3d6'),'Ices':('Sundae Service','c9587a','fff3d6')}
FOOD=Sheet(1024,760)
def food_art(v):
    n,a,b=FOODS[v];im=Image.new('RGB',(1024,188),'#'+a);d=ImageDraw.Draw(im);d.rectangle((0,0,1024,12),fill='#'+b);d.rectangle((0,176,1024,188),fill='#'+b);centred(d,512,78,n,fitted(d,n,titan,820,92),'#'+b);centred(d,512,148,{'Burgers':'Flat out since 1979','Noodles':'Tangled while you wait','Chips':'Salt or vinegar. Later, both','Ices':'We forgive sprinkles'}[v],plain(30),'#'+b);return im
def food(v,s):
    # Room to walk up and down between the counter and the back of it. In and out at the sides.
    n,a,b=FOODS[v];w=3.6;box(0,0,.35,w,.92,.66,a);box(0,.92,.35,w+.08,.05,.76,CREAM);box(0,0,.69,w,.12,.02,DARK);box(0,0,-1.85,w,2.3,.10,WHITE);box(0,0,-1.60,w,.90,.42,STEEL);box(0,.97,.10,w*.52,.34,.34,GLASS)
    for q in (-1,1):box(q*(w/2-.05),.97,.35,.10,1.95,.34,a);box(q*(w/2-.05),0,-1.62,.10,2.9,.5,a)
    for i in range(3):box((i-1)*1.1,.90,-1.60,.80,.05,.34,DARK);drum((i-1)*1.1-.18,.95,-1.60,.24,.12 if i%2 else .05,STEEL);drum((i-1)*1.1+.18,.95,-1.60,.24,.05 if i%2 else .14,STEEL)
    box(0,1.95,-1.55,w*.8,.34,.50,STEEL)
    box(0,2.34,.28,w,.72,.14,a);picture(0,2.36,.354,w-.02,.66,FOOD.at[v]);box(0,3.0,-.75,w,.06,2.3,WHITE)
    for i in range(3):box((i-1)*1.15,2.36,-1.78,1.05,.56,.03,DARK);[box((i-1)*1.15-.2,2.44+j*.10,-1.76,.5,.035,.004,CREAM) for j in range(4)];box((i-1)*1.15+.33,2.50,-1.76,.22,.26,.004,(CORAL,'f2c94c',MINT)[i])
    for i in range(4):bulb((i-1.5)*.9,2.34,.1,.10)
    if v=='Ices':
        for i in range(6):drum(-.75+i*.3,.98,.10,.22,.10,STEEL);ball(-.75+i*.3,1.10,.10,.20,.12,.20,('efc3a9','f6e3a6','7a4a30','b6d8c8','d9587a','c9bcdc')[i])
    else:
        for i in range(5):drum(-.7+i*.35,.98,.10,.18,.05,CREAM);ball(-.7+i*.35,1.06,.10,.15,.10,.15,{'Burgers':'c98a4a','Noodles':'f2dc9a','Chips':'f0c65a'}[v])
    box(1.35,.97,.35,.36,.24,.34,CREAM);box(1.35,1.21,.28,.30,.14,.10,DARK)

def tiles():
    import numpy as np
    from garden_ground import tile,colour
    rng=np.random.default_rng(88);N=256
    def terrazzo(c,chips,border=None):
        im=Image.fromarray(np.clip(colour(c)+rng.normal(0,2.5,(N,N))[...,None],0,255).astype('uint8'));d=ImageDraw.Draw(im)
        for _ in range(520):
            a,b=(int(t) for t in rng.integers(0,N,2));r=int(rng.integers(2,7));k='#'+str(rng.choice(chips));p=[(a+r*math.cos(t+rng.random())*rng.uniform(.5,1),b+r*math.sin(t+rng.random())*rng.uniform(.5,1)) for t in (0,1.3,2.6,3.9,5.2)]
            for i in (-N,0,N):
                for j in (-N,0,N):d.polygon([(x+i,y+j) for x,y in p],fill=k)
        d.line((0,0,N,0),fill='#'+BRASS,width=2);d.line((0,0,0,N),fill='#'+BRASS,width=2)
        return np.asarray(im.filter(ImageFilter.GaussianBlur(.4)),dtype=float)
    tile('mall_terrazzo','Terrazzo · peach','tiles',terrazzo('ecdcc8',['e0a88c','c98f74','f7efe2','8fb0ad','b9a58c']),.35)
    tile('mall_terrazzo_dark','Terrazzo · sea green','tiles',terrazzo('5f8f8c',['3d6f72','8fc0b8','e9dfcc','2f5a5f','efc3a9']),.35)
    im=Image.new('RGB',(N,N),'#2a1b3d');d=ImageDraw.Draw(im)
    def dot(draw):
        for i in (-N,0,N):
            for j in (-N,0,N):draw(i,j)
    for x,y,c in ((40,50,'e2725f'),(180,30,'f2c94c'),(120,150,'3d8f93'),(220,190,'c9587a'),(50,210,'f2c94c')):
        dot(lambda i,j:d.line([(x+i+t*6,y+j+14*math.sin(t*.9)) for t in range(9)],fill='#'+c,width=6,joint='curve'))
    for x,y,c in ((110,70,'3d8f93'),(20,130,'c9bcdc'),(200,110,'e2725f'),(150,220,'c9bcdc'),(90,20,'f2c94c')):dot(lambda i,j:d.polygon([(x+i,y+j-11),(x+i+11,y+j+9),(x+i-11,y+j+9)],outline='#'+c,width=3))
    for x,y in ((70,110),(240,60),(170,180),(10,20),(110,240)):dot(lambda i,j:d.ellipse((x+i-5,y+j-5,x+i+5,y+j+5),fill='#dff2ff'))
    tile('carpet_cinema','Carpet · left over from a cinema','carpets',np.asarray(im.filter(ImageFilter.GaussianBlur(.5)),dtype=float)+rng.normal(0,7,(N,N))[...,None])

# Over everybody's heads, so only seen from underneath. See overhead in map_editor/daylight.gd.
OVER=('mall_gallery','mall_bridge','mall_roof')

def extra(key,folder,**k):
    f=root/folder/(key+'.kit');d=json.loads(f.read_text());d.update(k);f.write_text(json.dumps(d,separators=(',',':'))+'\n')

if __name__=='__main__':
    T='indoor mall shopping centre ';A='architecture/mall';M='equipment/mall';S='equipment/shops'
    BOARDS.add('To let',to_let());[SIGNS.add(k,sign_art(*v)) for k,v in SHOPS.items()];LEVEL2.im=Image.new('RGBA',(1024,520));LEVEL2.add('two',level_two());LEVEL2.y=260;LEVEL2.x=0;LEVEL2.tall=0;LEVEL2.add('off',out_of_order());LEVEL2.at={k:v for k,v in LEVEL2.at.items()}
    NAME.im=Image.new('RGBA',(1024,190));NAME.add('name',name_art());GUIDE.add('guide',guide_art());BOOTH.add('booth',booth_art())
    CART.im=Image.new('RGBA',(512,384))
    for k,(n,c) in CARTS.items():im=Image.new('RGB',(512,128),'#'+WOOD);d=ImageDraw.Draw(im);d.rounded_rectangle((6,6,506,122),14,outline='#ffe7b0',width=4);centred(d,256,64,n,fitted(d,n,script,460,54),'#ffe7b0');CART.add(k,im)
    TAPES.im=Image.new('RGBA',(1024,896));tapes();TAPES.add('spines',spines());[TAPES2.add('film%d'%i,poster_art(i,128,180)) for i in range(6)]
    im=Image.new('RGB',(256,118),'#e9dfcc');d=ImageDraw.Draw(im);centred(d,128,40,'RETURNS',titan(42),'#3d8f93');centred(d,128,86,'Rewound. We check',plain(20),'#3d8f93');RETURNS.add('r',im)
    SHOWING.add('now',showing_art());SHOWING.add('name',majestic());W,H=1024,900;SHOWING2=Sheet(W,896)
    SHOWING2.add('now',showing_art());SHOWING2.add('name',majestic());[SHOWING2.add('p%d'%i,poster_art(j,256,360)) for i,j in enumerate((0,5,2,3))];SHOWING.im,SHOWING.at=SHOWING2.im,SHOWING2.at;SHOWPOSTERS.extend(SHOWING.at['p%d'%i] for i in range(4))
    im=Image.new('RGB',(512,76),'#7a2436');centred(ImageDraw.Draw(im),256,38,'TICKETS',titan(54),'#ffd24a');TICKETS.add('t',im);[FOOD.add(k,food_art(k)) for k in FOODS]
    glass=[[q*1.99,0,1.58,.5,2.95] for q in (-1,1)]
    asset('mall_front','Shop front',A,T+'shop window door glass shutter hoarding',front,variants=('Window, door, window','All window','Wide open','Shutter down','To let'),states=tuple(TRIM),texture=BOARDS.code(),climb='rough')
    ends=[[q*2.89,0,.24,.4,3.9] for q in (-1,1)];extra('mall_front',A,walk_boxes={'Window, door, window':ends+glass,'All window':[[0,0,6.,.5,2.95]],'Wide open':ends,'Shutter down':[[0,0,6.,.3,2.95]],'To let':[[0,0,6.,.3,2.95]]})
    asset('mall_sign','Lit sign for a shop',A,T+'shop sign neon light lettering name',sign,variants=tuple(SHOPS),states=('Dark','Cream'),texture=SIGNS.code())
    asset('mall_gallery','Upstairs gallery',A,T+'balcony gallery level railing upper',gallery,variants=('Hoarding','Shutters','Empty windows','Gap for a bridge','Half a bay'),texture=LEVEL2.code(True),climb='rough')
    asset('mall_bridge','Bridge across the mall',A,T+'bridge balcony level railing upper',bridge,climb='rough')
    asset('mall_roof','Glass roof',A,T+'glass roof skylight atrium truss',roof,variants=('All there','One pane out'),climb='rough',shelter=[[0,0,6.,17.4,8.5]])
    asset('mall_escalators','Escalators',A,T+'escalator stairs moving broken',escalators,texture=LEVEL2.code(True),climb='rough',walk_boxes=[[0,0,8.6,2.8,2.6]])
    wide=17.5;asset('mall_entrance','Way in to the mall',A,T+'outdoor entrance doors front glass sign',way_in,texture=NAME.code(),climb='rough',walk_boxes=[[q*(wide+6.4)/4,0,(wide-6.4)/2,.6,3.5] for q in (-1,1)]+[[q*3.5,1.9,.2,.2,3.]for q in (-1,1)])
    asset('mall_end_wall','Plain end wall for a mall',A,T+'wall brick end gable',tall,climb='rough',walk_boxes=[[0,0,wide,.5,3.]])
    asset('mall_planter','Tree in a tub with a seat round it',M,T+'tree plant fig palm fern seat bench pot',planter,variants=('Weeping fig','Palms','Ferns','The old fig'),climb='easy')
    extra('mall_planter',M,walk_boxes={'Weeping fig':[[0,0,2.7,2.7,1.5]],'Palms':[[0,0,2.7,2.7,1.5]],'Ferns':[[0,0,2.1,2.1,1.5]],'The old fig':[[0,0,3.9,3.9,2.]]})
    asset('mall_directory','Map of the mall',M,T+'map directory guide sign',directory,texture=GUIDE.code(True),climb='rough')
    asset('kiddie_ride','Ride for twenty pence',M,T+'ride coin children elephant rocket duck toy',ride,variants=tuple(RIDES),climb='rough')
    asset('photo_booth','Photo booth',M,T+'photo booth curtain camera picture',booth,texture=BOOTH.code(True),climb='rough')
    asset('gum_machines','Bubblegum machines',M,T+'gum sweets coin machine',gum)
    asset('pay_phones','Pay phones',M,T+'phone telephone call box coin',phones,climb='rough')
    asset('mall_cart','Cart with a striped top',M,T+'kiosk cart stall barrow sunglasses keys watches canvas',cart,variants=tuple(CARTS),states=('Full','Low','Empty'),texture=CART.code(True),climb='rough')
    asset('video_rack','Shelves of videos',S,T+'video rental film tape vhs shelf shop',video_rack,variants=('Wall','Island'),states=('Full','Low','Empty'),texture=TAPES.code(True),climb='rough')
    asset('video_tape','Video','props/personal','indoor video film tape vhs rental media',tape,variants=tuple(t[0].replace('\n',' ') for t in FILMS),texture=TAPES2.code(True),grip=[0,.05,0,0,0,0])
    asset('film_standee','Cardboard film star',S,T+'video cinema film poster cardboard display',standee,variants=tuple(FILMS[i][0].replace('\n',' ') for i in (0,1,2,4)),texture=TAPES.code(True))
    asset('video_returns','Box for returning videos',S,T+'video rental returns box',returns,texture=RETURNS.code(True),climb='rough')
    asset('clothes_rail','Clothes rail',S,T+'clothes rail shop fashion dress garment',rails,variants=('Straight','Round'),states=('Full','Low','Empty'))
    asset('shop_dummy','Dressmaker’s dummy',S,T+'clothes mannequin dummy window fashion dress suit',dummy,variants=('Evening gown','Suit and tie','Tracksuit','Raincoat'))
    asset('fitting_room','Fitting room',S,T+'clothes changing cubicle curtain mirror',cubicle,variants=('Peach','Mint'),states=('Shut','Open'),climb='rough')
    asset('glass_counter','Glass counter',S,T+'beauty perfume cosmetics jewellery counter display',counter_glass,variants=('Make-up','Perfume','Rings and watches'),climb='rough')
    C='equipment/cinema';T='indoor cinema film movie '
    asset('cinema_front','Front of a cinema',A,T+'mall entrance canopy bulbs poster sign',cinema_front,texture=SHOWING.code(),climb='rough',walk_boxes=[[q*(wide+5.)/4,0,(wide-5.)/2,.6,3.] for q in (-1,1)])
    asset('cinema_screen','Cinema screen',C,T+'screen curtain stage picture video',screen,variants=('Big','Small'),climb='easy')
    extra('cinema_screen',C,film={'Big':[0,1.1,.012,9.,4.05],'Small':[0,.9,.012,4.,2.25]})
    asset('cinema_seats','Row of cinema seats',C,T+'seat chair row',seats,variants=('Claret','Navy'),climb='rough')
    asset('popcorn_machine','Popcorn machine',C,T+'popcorn food snack',popcorn,climb='rough')
    asset('queue_rope','Rope to queue behind',C,T+'mall rope post barrier queue',rope,variants=('Claret','Navy'))
    asset('ticket_booth','Ticket booth',C,T+'ticket booth kiosk till',ticket,texture=TICKETS.code(True),climb='rough')
    asset('film_projector','Film projector',C,T+'projector reel light machine',projector,climb='rough')
    asset('food_counter','Food counter',S,'indoor mall food court burger noodles chips ice cream counter cafe',food,variants=tuple(FOODS),texture=FOOD.code(True),climb='rough',walk_boxes=[[0,.35,3.7,.76,1.1],[0,-1.63,3.7,.55,2.9]])
    for k in OVER:extra(k,A,overhead=True)
    # Where a bird would sit, and which way is off it. See roosts in runtime/animals/company.gd.
    top=UP+1.025;extra('mall_gallery',A,roosts=[[round(q*(1.7+.3*i),2),top,OUT-.07,0,1.2] for q in (-1,1) for i in range(4)],decks={v:[[0,round((OUT+BACK)/2,2),3. if v=='Half a bay' else BAY,round(OUT-BACK,2),UP]] for v in ('Hoarding','Shutters','Empty windows','Gap for a bridge','Half a bay')})
    extra('mall_bridge',A,decks=[[0,0,2.8,round(2*(7.-OUT)+.1,2),UP]],roosts=[[q*1.44,top,round(-4.9+.7*i,2),q*1.2,0] for q in (-1,1) for i in range(15)])
    extra('mall_roof',A,roosts=[[-3,EAVES-.05,round(-4.5+.45*i,2),1.2,0] for i in range(21)])
    tiles()
