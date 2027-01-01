"""The flat roof over a row of shops, and what has been left up there: skylights, machinery that hums,
letters that light up, and everything that has grown since. And the maintenance shed, where there is a party.

Roof sections stand where a shop front does, and are drawn at the height they belong, over a ceiling at 3.9 m.
Everything else here has the roof at 0. Put it at an elevation of 3.96. Run on its own."""
import json
import math
import random
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,place,root,stem,turned
from harbour_houses import loose,onto,shade,walling
from mall import Sheet,box,drum,ball,bulb,picture,fitted,centred,titan,glow,tilted,extra,BRASS,STEEL,DARK,WHITE,CREAM,PEACH,MINT,LILAC,CORAL,TEAL,LEAF,WOOD,GLASS,BACK,BAY
from signs import plain,script

ROOF=3.96;FELT='5f666b';RUST='8a5a42';IVY=('3f6d38','4b7d40','35602f','5d8f48')
TOP=BACK-.24             # where the wall of the floor above begins
END=-10.2                # and the outside of the building
HOLE=(.5,-8.5)           # the middle of a skylight, which is a metre across
def crown(x,y,z,w,h=None,d=None,c=None,yaw=0):part(x,y,z,w,h or w*.82,d or w,c or IVY[0],'crown',yaw)
def bushy(x,y,z,w,h,n,seed,cs=IVY,flowers=()):
    rng=random.Random(seed)
    for i in range(n):
        t=(i+.5)/n;a=i*2.4;r=w*.5*math.sqrt(rng.random())*(1-.35*t);s=rng.uniform(.34,.52)*w*.62
        crown(x+r*math.cos(a),y+t*(h-s*.6),z+r*math.sin(a),s,s*.84,s,cs[i%len(cs)],rng.uniform(0,90))
        if flowers and i%2:crown(x+r*1.12*math.cos(a),y+t*(h-s*.6)+s*.42,z+r*1.12*math.sin(a),s*.34,s*.30,s*.34,flowers[i//2%len(flowers)])

# ------------------------------------------------------------------ the roof itself
def bay(v,s):
    hole=v=='With a skylight';y=ROOF-.05
    def slab(x0,x1,z0,z1):box((x0+x1)/2,y,(z0+z1)/2,x1-x0,.05,z1-z0,FELT)
    if not hole:slab(-3,3,END,TOP)
    else:
        hx,hz=HOLE;slab(-3,hx-.5,END,TOP);slab(hx+.5,3,END,TOP);slab(hx-.5,hx+.5,END,hz-.5);slab(hx-.5,hx+.5,hz+.5,TOP)
    # Felt, in strips, with tar where it has been seen to.
    for i in range(7):
        z=TOP-.3-i*1.15
        if hole and abs(z-HOLE[1])<.62:
            for a,b in ((-3,HOLE[0]-.62),(HOLE[0]+.62,3)):box((a+b)/2,ROOF,z,b-a,.006,.07,shade(FELT,.82))
        else:box(0,ROOF,z,6.,.006,.07,shade(FELT,.82))
    rng=random.Random(len(v))
    for i in range(3):box(rng.uniform(-2.3,-.8),ROOF+.002,rng.uniform(END+1.2,TOP-1),rng.uniform(.5,1.1),.006,rng.uniform(.4,.8),shade(FELT,rng.choice((.72,1.14))),rng.uniform(0,40))
    box(0,y-.10,END,6.,.46,.24,CREAM);box(0,y+.36,END,6.02,.06,.34,'d8cfbd');box(0,ROOF,TOP-.05,6.,.22,.10,'8d9598')
    if v=='Gone to seed':
        for i in range(16):
            x=rng.uniform(-2.9,2.9);z=rng.choice((END+.28,END+.34,TOP-.22,rng.uniform(END+.5,TOP-.5)));crown(x,ROOF-.05,z,rng.uniform(.18,.42),rng.uniform(.10,.20),None,('5a8a45','6b9a4f','7f9a55')[i%3])
    if hole:
        hx,hz=HOLE
        for q in (-1,1):box(hx+q*.56,ROOF-.14,hz,.12,.36,1.24,WHITE);box(hx,ROOF-.14,hz+q*.56,1.0,.36,.12,WHITE)
        # Propped open since the summer before last.
        k=len(parts);box(0,0,0,1.20,.05,.07,WHITE);box(0,0,-1.13,1.20,.05,.07,WHITE)
        for q in (-1,1):box(q*.565,0,-.565,.07,.05,1.16,WHITE)
        box(0,.01,-.565,1.08,.02,1.08,GLASS);tilted(k,(hx,ROOF+.24,hz+.60),68)
        stem((hx+.50,ROOF+.22,hz-.1),(hx+.50,ROOF+.78,hz+.36),.014,STEEL)

def plant(v,s):
    if v=='Air conditioning':
        box(0,0,0,2.1,.14,1.3,DARK);box(0,.14,0,2.0,1.0,1.2,'b9c2c3');box(0,1.14,0,2.04,.05,1.24,'9aa5a6')
        for q in (-1,1):
            drum(q*.48,1.19,0,.84,.10,'9aa5a6');drum(q*.48,1.27,0,.74,.03,DARK)
            for i in range(4):k=len(parts);box(0,0,0,.34,.012,.10,'6f7c7d');tilted(k,(q*.48,1.29,0),0,i*90);[row.__setitem__(2,row[2]) for row in parts[k:]]
            for i in range(9):box(-.86+i*.085+(q>0)*1.02,.28,.606,.05,.72,.01,'7f8b8c')
        box(0,.5,.62,.22,.16,.02,'f2c94c')
    elif v=='Duct':
        box(0,.34,0,3.0,.52,.56,'b9c2c3')
        for x in (-1.45,-.5,.5,1.45):box(x,.32,0,.05,.56,.60,'9aa5a6')
        for x in (-1.1,1.1):box(x,0,0,.10,.34,.50,DARK)
        k=len(parts);box(0,0,0,.56,.90,.56,'b9c2c3');box(0,.86,0,.62,.06,.62,'9aa5a6');box(0,.30,.285,.42,.40,.02,DARK);place(k,(1.5,.34,0),turned())
    elif v=='Cowls':
        for x,h in ((-.45,.62),(.1,.86),(.55,.50)):drum(x,0,0,.24,h,'9aa5a6');drum(x,h-.02,0,.42,.05,'b9c2c3');ball(x,h+.10,0,.44,.26,.44,'b9c2c3')
    else:
        drum(0,0,0,.5,.08,DARK);stem((0,0,0),(0,.95,0),.035,STEEL);k=len(parts)
        for i in range(5):drum(0,.02*i*i*.35,0,.36+.18*i,.03,'d9dfe0')
        stem((0,.02,0),(0,.62,0),.012,STEEL);ball(0,.64,0,.09,.12,.09,CORAL);tilted(k,(0,1.0,.05),58)

def weeds(v,s):
    """Nobody planted any of this."""
    if v=='Buddleia':
        for i in range(7):a=i*.9;stem((0,0,0),(.42*math.cos(a),.9+.1*(i%3),.42*math.sin(a)),.018,'7a6650')
        bushy(0,.35,0,1.15,1.05,16,4,flowers=('7d5aa8','9a78c4'))
        for i in range(7):k=len(parts);part(0,0,0,.09,.34,.09,('7d5aa8','9a78c4')[i%2],'cone');a=i*.9;place(k,(.50*math.cos(a),1.22+.12*(i%3),.50*math.sin(a)),turned(40,90-math.degrees(a)))
    elif v=='Brambles':bushy(0,0,0,1.7,.72,20,8);[ball(.66*math.cos(i*1.7),.30+.06*(i%5),.66*math.sin(i*1.7),.05,.05,.05,('4a2340','8a2f3f')[i%2]) for i in range(16)]
    elif v=='In tyres':
        for x,z,h in ((-.38,0,2),(.38,.08,1),(.02,-.62,1)):
            for i in range(h):drum(x,i*.18,z,.62,.17,'2b2c30');drum(x,i*.18+.165,z,.40,.01,'4a3626')
            bushy(x,h*.18-.04,z,.66,.62,8,int(x*10)+5,flowers=(('e2725f','f2c94c'),('e58aa6','f7e4e0'),('f2c94c','ef8f2b'))[h-1 if x else 2])
    elif v=='In a bath':
        part(0,.10,0,1.5,.52,.72,WHITE,'padded');box(0,.60,0,1.30,.03,.54,'4a3626');[ball(a*.6,.05,b*.24,.14,.14,.14,BRASS) for a in (-1,1) for b in (-1,1)];bushy(-.3,.5,0,.72,.66,10,3,flowers=('58a0c8','7fb8d8'));bushy(.36,.5,.02,.60,.92,10,6,flowers=('e58aa6','d9587a'))
        for i in range(3):stem((.68,.66+i*.05,.1),(.72,.92,.1),.02,BRASS)
    else:
        # A tree, out of a gutter. It has its own ideas.
        k=len(parts);stem((0,0,0),(.12,.8,.05),.06,'6a5236');stem((.12,.8,.05),(-.05,1.7,-.05),.045,'6a5236');stem((.10,.9,.05),(.62,1.6,.2),.03,'6a5236');stem((0,1.3,0),(-.56,1.9,.1),.028,'6a5236')
        bushy(-.05,1.55,-.05,1.5,1.1,18,12);bushy(.62,1.35,.2,.8,.6,7,2);bushy(-.56,1.7,.1,.8,.6,7,9)

LET=Sheet(1024,200)
def letters(v,s):
    """High up on a scaffold, to be read from the road and from anywhere else. The Y has never come on."""
    h=3.5
    for i in range(7):
        x=-3+i*1.0
        for z in (-.55,.55):stem((x,0,z),(x,h+1.4,z*.08),.026,STEEL)
        if i<6:stem((x,.3,-.50),(x+1,h*.6,-.24),.014,STEEL);stem((x,.3,.50),(x+1,h*.6,.24),.014,STEEL)
    for y in (.9,1.9,2.9):
        for z in (-1,1):box(0,y,z*(.55-.12*y),6.1,.04,.04,STEEL)
    box(0,h,0,7.0,1.45,.08,'1b1a22')
    for q in (0,180):k=len(parts);picture(0,h+.06,.05,6.8,1.33,LET.at['halcyon'],shape='neon');place(k,(0,0,0),turned(0,q))
    for y in (h-.02,h+1.43):
        box(0,y,.0,7.06,.05,.14,BRASS)
        for i in range(15):
            for q in (-1,1):bulb(-3.36+i*.48,y+.025,q*.08,.05,'ffd27a')
def lettering():
    im=Image.new('RGBA',(1020,196));d=ImageDraw.Draw(im);x=26
    f=titan(150)
    for ch in 'HALCYON':
        c='#ff8a72' if ch!='Y' else '#5a4a52';d.text((x,8),ch,font=f,fill=c);x+=d.textlength(ch,font=f)+ (968-sum(d.textlength(q,font=f) for q in 'HALCYON'))/6
    LET.add('halcyon',glow(im))

def ivy(v,s):
    """Up a wall, over the top and a little way along. A ladder, to some."""
    w={'Three metres':3.,'Two metres':2.}[v];h=4.5;rng=random.Random(5+round(w))
    for i in range(round(w*2.5)):
        x=(i+.5)/(w*2.5)*w-w/2;stem((x,0,.03),(x+rng.uniform(-.3,.3),h*.5,.05),.025,'6a5236');stem((x,h*.4,.05),(x+rng.uniform(-.4,.4),h-.1,.05),.020,'6a5236')
    part(0,0,.02,w*.9,h-.15,.04,'2f5230');n=round(w*30)
    for i in range(n):
        y=(i+.5)/n*h;x=rng.uniform(-w/2,w/2)*(1-.28*(y/h-.4)**2);r=rng.uniform(.30,.52);crown(x,y-r*.45,.10+rng.uniform(0,.08),r*1.1,r,.26,rng.choice(IVY),rng.uniform(0,90))
    for i in range(round(w*5)):x=rng.uniform(-w/2,w/2);crown(x,h-.28+rng.uniform(0,.12),-rng.uniform(.1,.9),.46,.26,.46,rng.choice(IVY))

# ------------------------------------------------------------------ the shed
SHED=Sheet(512,300)
def notices():
    im=Image.new('RGB',(240,150),'#f2c94c');d=ImageDraw.Draw(im);d.rectangle((5,5,234,144),outline='#26272c',width=5)
    centred(d,120,38,'DANGER',titan(40),'#26272c');centred(d,120,82,'Maintenance only',plain(22),'#26272c');centred(d,120,116,'(it’s the floor)',plain(20),'#26272c');SHED.add('danger',im)
    im=Image.new('RGB',(250,120),'#2b2540');d=ImageDraw.Draw(im);d.rectangle((4,4,245,115),outline='#ff8ab0',width=3);centred(d,125,40,'MEMBERS ONLY',titan(28),'#ffd27a');centred(d,125,82,'Bananas left at door',script(28),'#ff8ab0');SHED.add('members',im)
TIN='7d8f8a'
def mirror_ball(x,y,z,r,top):
    stem((x,y+r,z),(x,top,z),.010,STEEL);ball(x,y,z,r*2,r*2,r*2,'aebfc8');parts[-1].append(.12)
    for j in range(11):
        b=math.pi*(j+1)/12-math.pi/2;n=max(5,round(25*math.cos(b)))
        for i in range(n):
            a=math.tau*(i+.5*(j%2))/n;k=len(parts);box(0,-.030,0,.064,.060,.008,('f4fbff','cfe3ee','ffe9c4','f2c4dc')[(i*3+j)%4]);parts[-1].append(.08);place(k,(x+r*math.cos(b)*math.sin(a),y+r*math.sin(b),z+r*math.cos(b)*math.cos(a)),turned(-math.degrees(b),math.degrees(a)))
def shed(v,s):
    """The front is +Z, and there is room before it for seventeen monkeys and a board."""
    z0,z1,w,h=-3.7,-2.0,4.3,2.25
    box(0,-.02,(z0+z1)/2,w,.05,z1-z0+.3,'6b6258')
    # Three walls of tin over timber, and doors that no longer shut.
    for i in range(18):
        x=-w/2+(i+.5)*w/18;box(x,0,z0,w/18+.004,h,.05+.03*(i%2),shade(TIN,.92+.08*(i%2)))
    for q in (-1,1):
        for i in range(7):z=z0+(i+.5)*(z1-z0)/7;box(q*w/2,0,z,.05+.03*(i%2),h,(z1-z0)/7+.004,shade(TIN,.92+.08*(i%2)))
        for i in range(4):x=q*(w/2-.13-i*.235);box(x,0,z1,.24,h,.05+.03*(i%2),shade(TIN,.92+.08*(i%2)))
        box(q*(w/2),0,z1,.10,h,.10,WOOD);box(q*1.18,0,z1,.09,h-.1,.09,WOOD)
        k=len(parts)
        for i in range(4):box((i+.5)*.27*-q,.04,0,.265,h-.28,.035,shade('a8563f',.94+.05*(i%2)))
        for y in (.35,1.5):box(.54*-q,y,.03,1.06,.11,.03,shade('a8563f',.8))
        onto(k,(q*1.16,0,z1+.03),-q*-112)
    box(0,h-.14,z1,w,.14,.10,WOOD)
    k=len(parts)
    for i in range(20):box(-w/2-.25+(i+.5)*(w+.5)/20,0,0,(w+.5)/20+.004,.03+.02*(i%2),2.35,shade(RUST if i in (3,4,11,16) else TIN,.94+.10*(i%2)))
    tilted(k,(0,h+.10,(z0+z1)/2+.05),8)
    picture(-.0,1.0,z0+.06,0.01,0.01,SHED.at['danger'])
    k=len(parts);picture(0,0,0,.46,.29,SHED.at['danger']);tilted(k,(-1.62,1.28,z1+.06),0)
    k=len(parts);picture(0,0,0,.56,.27,SHED.at['members']);tilted(k,(1.64,1.34,z1+.06),0)
    # What it was for: dials, a boiler, and a great many pipes.
    box(-1.45,0,z0+.35,.8,1.25,.5,'5f7d74');[drum(0,0,0,.16,.02,WHITE) for _ in ()]
    for i in range(3):k=len(parts);drum(0,0,0,.17,.03,WHITE);drum(0,.03,0,.03,.01,DARK);place(k,(-1.68+i*.23,1.0,z0+.60),turned(90))
    drum(1.45,0,z0+.45,.72,1.5,'b0654a');[drum(1.45,y,z0+.45,.75,.05,BRASS) for y in (.2,.75,1.3)];drum(1.45,1.5,z0+.45,.5,.12,'b0654a');stem((1.45,1.6,z0+.45),(1.45,h+.9,z0+.45),.09,'9aa5a6');drum(1.45,h+.85,z0+.45,.34,.05,'9aa5a6')
    for i in range(7):
        x=-.9+i*.3;bulb(x,h-.34-.05*math.sin(i*1.05),z1-.25,.06,('ff8a72','ffd27a','7fd8d0','f2a0c8')[i%4])
    mirror_ball(0,1.55,-2.75,.30,h+.05)
    for q in (-1,1):box(q*.62,h-.18,-3.5,.10,.10,.14,DARK);bulb(q*.62,h-.20,-3.40,.09,('ff8ab0','7fd8d0')[q>0])
    # Scaffolding with the washing line gone, which leaves something to hang off.
    for q in (-1,1):
        for x,z in ((q*2.35,-1.0),(q*4.05,-1.0),(q*4.05,-3.4)):stem((x,0,z),(x,2.75,z),.030,STEEL);drum(x,0,z,.16,.02,STEEL)
        for a,b in (((2.35,1.60,-1.0),(4.05,1.60,-1.0)),((2.35,2.66,-1.0),(4.05,2.66,-1.0)),((4.05,2.66,-1.0),(4.05,2.66,-3.4)),((4.05,1.10,-1.0),(4.05,1.10,-3.4))):stem((q*a[0],a[1],a[2]),(q*b[0],b[1],b[2]),.026,STEEL)
        stem((q*2.35,2.66,-1.0),(q*2.2,2.40,-2.0),.026,STEEL)
        # Something to sit on that hums.
        box(q*3.45,0,-2.55,.95,.66,.75,'b9c2c3');box(q*3.45,.62,-2.55,.99,.05,.79,'9aa5a6');[box(q*3.45-.36+i*.12,.14,-2.17,.06,.40,.01,'7f8b8c') for i in range(7)]
        for i in range(5):t=(i+.5)/5;bulb(q*(2.35+1.7*t),2.52-.12*math.sin(math.pi*t),-.97,.055,('ffd27a','ff8a72','7fd8d0')[i%3])
    # And everything that has grown over it.
    rng=random.Random(21)
    for i in range(70):
        x=rng.uniform(-w/2-.3,w/2+.3);z=rng.uniform(z0-.1,z1+.35);r=rng.uniform(.28,.5)
        if abs(x)<1.0 and z>z1:continue
        crown(x,h+.02+(z1-z)*.0-.14*(z-z0)*.2,z,r*1.2,r*.6,r,rng.choice(IVY),rng.uniform(0,90))
    for q in (-1,1):
        for i in range(26):y=rng.uniform(0,h);r=rng.uniform(.24,.42);crown(q*(w/2+.04+rng.uniform(0,.08)),y,rng.uniform(z0,z1+.1),r,r,r,rng.choice(IVY),rng.uniform(0,90))
        for i in range(10):y=h-rng.uniform(.1,1.5)*rng.random();r=rng.uniform(.18,.32);crown(q*rng.uniform(1.25,w/2),y,z1+.10,r,r,.18,rng.choice(IVY),rng.uniform(0,90))
        bushy(q*2.75,0,-3.35,.9,.8,9,30+q,flowers=('7d5aa8','9a78c4'));bushy(q*4.3,0,-.6,.6,.45,6,40+q)

if __name__=='__main__':
    lettering();notices();T='outdoor mall roof ';A='architecture/mall';M='equipment/mall'
    asset('shop_roof','Flat roof over a shop',A,T+'flat felt parapet skylight',bay,variants=('Plain','With a skylight','Gone to seed'),climb='rough')
    asset('roof_machinery','Roof machinery',M,T+'air conditioning duct vent cowl satellite dish',plant,variants=('Air conditioning','Duct','Cowls','Satellite dish'),climb='rough')
    asset('roof_weeds','Growing on a roof',M,T+'garden overgrown bush buddleia brambles tree planter bath tyres',weeds,variants=('Buddleia','Brambles','In tyres','In a bath','A small tree'),climb='easy')
    asset('roof_letters','Roof sign',M,T+'sign letters neon halcyon',letters,texture=LET.code(True),climb='rough')
    asset('wall_ivy','Ivy over a wall','landscaping/shrubs','outdoor ivy creeper climbing plant wall roof overgrown',ivy,variants=('Three metres','Two metres'),climb='easy')
    asset('party_shed','Maintenance shed with a party in it','decor/party',T+'party evening shed overgrown ivy mirror ball disco',shed,texture=SHED.code(True),climb='rough')
    extra('shop_roof',A,overhead=True,decks=[[0,round((TOP+END)/2,2),6.,round(TOP-END-.5,2),ROOF]]);extra('roof_machinery',M,overhead=True);extra('roof_weeds',M,overhead=True);extra('roof_letters',M,overhead=True)
    extra('party_shed','decor/party',overhead=True,troupe=dict(hang=[[q*x,1.60,-.97] for q in (-1,1) for x in (2.75,3.45)],seat=[[q*3.45,.67,-2.5] for q in (-1,1)]))
