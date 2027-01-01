"""Two things everybody must have this Saturday: shoulders, and a rubber monkey that squeaks.

The pictures are shared by posters, banners and boards, here and in mall_fittings.py. A board says which
way with an arrow. The two stands are for outside the shop, or in the window, with some to help yourself
to on the front. Their real ones are put there by the game.
"""
import json
import math
import random
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,place,root,stem,turned
from harbour_houses import shade
from signs import plain,script
from mall import BRASS,CREAM,DARK,STEEL,Sheet,ball,box,bulb,centred,drum,fitted,picture,tilted,titan

HOT,INK,GOLD,MINT,TEAL='ff4f93','241a3a','ffd23e','8fe3cf','1f8f9c'
SHOPS={'Shoulders':'FROCK & AWE','He squeaks':'PAWS FOR THOUGHT'}
def confetti(d,w,h,seed,cs,n=26,clear=None):
    """It was 1988. There was nothing anybody could do."""
    rng=random.Random(seed)
    for j in range(n):
        x,y=rng.randint(-8,w-16),rng.randint(-8,h-16);c='#'+cs[j%len(cs)];k=w/256
        if clear and clear[0]-20*k<x<clear[2] and clear[1]-20*k<y<clear[3]:continue
        if j%4==0:d.polygon([(x,y),(x+28*k,y+8*k),(x+6*k,y+30*k)],fill=c)
        elif j%4==1:d.line([(x+i*9*k,y+(9*k if i%2 else 0)) for i in range(6)],fill=c,width=round(4*k))
        elif j%4==2:d.ellipse((x,y,x+17*k,y+17*k),outline=c,width=round(4*k))
        else:d.rectangle((x,y,x+20*k,y+6*k),fill=c)
def lady(d,x,y,k):
    """She started the day an ordinary shape."""
    p=lambda *q:[(x+a*k,y+b*k) for a,b in q]
    d.polygon(p((-112,10),(-96,-16),(-30,-6),(30,-6),(96,-16),(112,10),(74,34),(38,122),(-38,122),(-74,34)),fill='#'+HOT);d.polygon(p((-112,10),(-96,-16),(-60,-10),(-70,28)),fill='#ff86b4');d.polygon(p((112,10),(96,-16),(60,-10),(70,28)),fill='#d92f74')
    d.polygon(p((-22,-6),(22,-6),(0,52)),fill='#fbf3e4');d.polygon(p((-9,-6),(9,-6),(4,40),(0,52),(-4,40)),fill='#'+TEAL);[d.ellipse((x+(-5)*k,y+(66+i*20)*k,x+5*k,y+(76+i*20)*k),fill='#'+GOLD) for i in range(3)]
    for i in range(13):a=i*.52;d.ellipse((x+(30*math.cos(a)-20)*k,y+(-52+30*math.sin(a)-20)*k,x+(30*math.cos(a)+20)*k,y+(-52+30*math.sin(a)+20)*k),fill='#e0a03a' if i%2 else '#f2b94a')
    d.rectangle((x-9*k,y-24*k,x+9*k,y-2*k),fill='#e9b892');d.ellipse((x-22*k,y-76*k,x+22*k,y-18*k),fill='#f3c7a4')
    for q in (-1,1):d.ellipse((x+(q*9-4)*k,y-54*k,x+(q*9+4)*k,y-47*k),fill='#'+INK);d.line((x+(q*9-7)*k,y-58*k,x+(q*9+7)*k,y-60*k),fill='#'+TEAL,width=round(4*k));d.polygon(p((q*24,-38),(q*32,-20),(q*18,-20)),fill='#'+GOLD)
    d.chord((x-9*k,y-40*k,x+9*k,y-27*k),0,180,fill='#c8303f')
def toy(d,x,y,k,c='c98a55',f='f8dcc0'):
    """It knows what it is for."""
    e=lambda cx,cy,rx,ry,col:d.ellipse((x+(cx-rx)*k,y+(cy-ry)*k,x+(cx+rx)*k,y+(cy+ry)*k),fill='#'+col)
    for q in (-1,1):e(q*56,-40,20,22,c);e(q*56,-40,12,14,f);d.line((x+q*34*k,y+36*k,x+q*66*k,y+(4 if q>0 else 66)*k),fill='#'+c,width=round(20*k));e(q*68,0 if q>0 else 70,13,13,f);e(q*26,106,24,14,c)
    e(0,58,42,50,c);e(0,62,27,34,f);e(0,-34,54,50,c);e(0,-22,40,34,f)
    for q in (-1,1):e(q*17,-36,7,9,INK);e(q*17+2,-39,2.4,3,'ffffff')
    e(0,-18,6,4,'8a5a40');d.chord((x-22*k,y-24*k,x+22*k,y+8*k),10,170,fill='#c8303f')
def noise(d,x,y,k,c):
    for a in (-32,0,32):
        t=math.radians(a);d.line((x+18*k*math.cos(t),y+18*k*math.sin(t),x+46*k*math.cos(t),y+46*k*math.sin(t)),fill=c,width=round(6*k))
def burst(d,x,y,r,c,n=14):d.polygon([(x+(r if i%2 else r*.76)*math.cos(i*math.pi/n),y+(r if i%2 else r*.76)*math.sin(i*math.pi/n)) for i in range(2*n)],fill=c)

def poster(key,w=256,h=360):
    """Upright, for a frame or a board."""
    k=w/256;back,ink=((GOLD,INK) if key=='Shoulders' else (MINT,INK));im=Image.new('RGB',(w,h),'#'+back);d=ImageDraw.Draw(im)
    confetti(d,w,h,7 if key=='Shoulders' else 11,('ff9a5a','fff3d6',TEAL) if key=='Shoulders' else ('ffffff',HOT,GOLD),34)
    if key=='Shoulders':
        burst(d,128*k,188*k,118*k,'#fff3d6');lady(d,128*k,186*k,.92*k);t='SHOULDERS!';u='Bigger. Nobody asked'
    else:
        burst(d,128*k,186*k,114*k,'#fff3d6');toy(d,128*k,180*k,.92*k);noise(d,202*k,140*k,.8*k,'#'+HOT);t='HE SQUEAKS!';u='So would you'
    d.rectangle((0,0,w,66*k),fill='#'+ink);centred(d,w/2,35*k,t,fitted(d,t,titan,round(232*k),round(44*k)),'#'+(GOLD if key=='Shoulders' else MINT))
    d.rectangle((0,h-62*k,w,h),fill='#'+HOT);centred(d,w/2,h-43*k,u,fitted(d,u,plain,round(228*k),round(23*k)),'#fff3d6');s='at '+SHOPS[key];centred(d,w/2,h-18*k,s,fitted(d,s,titan,round(232*k),round(24*k)),'#ffffff')
    return im
def banner(key):
    """Long, for hanging off a gallery."""
    im=Image.new('RGB',(250,700),'#'+(GOLD if key=='Shoulders' else MINT));d=ImageDraw.Draw(im);confetti(d,250,700,19,('ff9a5a','fff3d6',TEAL) if key=='Shoulders' else ('ffffff',HOT,GOLD),54)
    burst(d,125,330,122,'#fff3d6');(lady if key=='Shoulders' else toy)(d,125,328,.94)
    d.rectangle((0,40,250,170),fill='#'+INK);t='BIG\nSHOULDERS' if key=='Shoulders' else 'HE\nSQUEAKS!';size=60
    while max(titan(size).getlength(l) for l in t.split('\n'))>226:size-=2
    d.multiline_text((125,105),t,font=titan(size),fill='#'+(GOLD if key=='Shoulders' else MINT),anchor='mm',align='center',spacing=6)
    d.rectangle((0,506,250,640),fill='#'+HOT);centred(d,125,540,'only at',script(34),'#fff3d6');s=SHOPS[key].replace(' FOR ',' FOR\n').replace(' & ',' &\n');size=44
    while max(titan(size).getlength(l) for l in s.split('\n'))>220:size-=2
    d.multiline_text((125,592),s,font=titan(size),fill='#ffffff',anchor='mm',align='center',spacing=2)
    return im

# ------------------------------------------------------------------ boards
BOARD=Sheet(1536,1024,(36,26,58,255))
WAY={'Left':'THIS WAY','Right':'THIS WAY','Here':'IN HERE'}
def boards():
    for key in SHOPS:
        for s in WAY:
            im=Image.new('RGB',(320,500),'#'+INK);im.paste(poster(key,304,404),(8,8));d=ImageDraw.Draw(im);d.rectangle((8,416,312,492),fill='#fff3d6');c='#'+HOT
            if s=='Here':centred(d,160,454,WAY[s],titan(44),c)
            else:
                q=-1 if s=='Left' else 1;x=160+q*104;d.polygon([(x+q*36,454),(x,422),(x,441),(x-q*40,441),(x-q*40,467),(x,467),(x,486)],fill=c);centred(d,160-q*44,454,WAY[s],fitted(d,WAY[s],titan,186,38),c)
            BOARD.add(key+s,im)
def board(v,s):
    """Folded in the middle, and the same on both sides of it, apart from the arrow, which still points the same way."""
    other={'Left':'Right','Right':'Left','Here':'Here'}[s]
    for yaw,side in ((0,s),(180,other)):
        k=len(parts);box(0,0,0,.80,1.24,.028,INK);picture(0,.025,.0155,.762,1.19,BOARD.at[v+side]);place(k,(0,.0,.0),turned(-9));place(k,(0,0,.20),turned());place(k,(0,0,0),turned(0,yaw))
    box(0,1.205,0,.80,.05,.07,BRASS);[box(q*.36,.16,0,.02,.02,.36,BRASS) for q in (-1,1)]

# ------------------------------------------------------------------ stands
def bigger(first,k,at=(0,0,0),yaw=0):
    for p in parts[first:]:p[2:8]=[v*k for v in p[2:8]]
    place(first,at,turned(0,yaw))
def kit(path,v):return json.loads(json.dumps(next(iter(json.loads((root/(path+'.kit')).read_text())['variants'][v].values()))))
CARD=Sheet(1024,256,(255,243,214,255))
def cards():
    for key,a,b,c in (('pads','SHOULDERS','One size. Large','ff4f93'),('toys','SQUEEZE ME','No, harder. There','1f8f9c')):
        im=Image.new('RGB',(512,256),'#'+INK);d=ImageDraw.Draw(im);d.rectangle((10,10,501,245),fill='#'+c);confetti(d,512,256,4,(GOLD,'ffffff',shade(c,.8)),16);d.rectangle((26,62,486,214),fill='#'+c);centred(d,256,112,a,fitted(d,a,titan,440,76),'#fff3d6');centred(d,256,184,b,fitted(d,b,plain,420,38),'#fff3d6');CARD.add(key,im)
def dummy(v,s):
    """Somebody with no head and a very great deal of everything just below it."""
    drum(0,0,0,1.50,.10,INK);drum(0,.10,0,1.42,.02,GOLD);drum(0,.12,0,1.06,.24,HOT);drum(0,.36,0,1.10,.02,GOLD)
    for i in range(20):a=i*math.tau/20;bulb(.55*math.cos(a),.245,.55*math.sin(a),.05)
    stem((0,.38,0),(0,.98,0),.030,STEEL);c={'Gold':GOLD,'Pink':HOT}[v]
    part(0,.86,0,.34,.16,.24,c,'padded');part(0,.96,0,.40,.20,.27,c,'padded');part(0,1.10,0,.52,.24,.30,c,'padded');part(0,1.27,0,.72,.18,.32,c,'padded');drum(0,1.42,0,.13,.10,CREAM);ball(0,1.53,0,.15,.05,.15,BRASS)
    for q in (-1,1):
        k=len(parts);part(0,0,0,.56,.20,.40,shade(c,1.1),'padded');part(0,.17,0,.44,.08,.32,shade(c,1.2),'padded');place(k,(q*.43,1.30,0),turned(0,0,q*13));k=len(parts);part(0,0,0,.17,.52,.20,shade(c,.94),'padded');place(k,(q*.60,.82,0),turned(0,0,q*5))
        k=len(parts);box(0,0,0,.05,.30,.012,'fbf3e4');place(k,(q*.05,1.12,.155),turned(-4,0,q*20))
        for i in range(7):k=len(parts);part(0,-.16,0,.014,.17,.014,GOLD if v=='Pink' else 'fff3d6','round');place(k,(q*(.24+.07*i),1.325+.225*(.07*i-.19),.190),turned())
    for i in range(3):ball(0,1.00+i*.09,.155,.035,.035,.02,INK)
    k=len(parts);picture(0,0,0,.92,.46,CARD.at['pads']);place(k,(0,.02,0),turned());k2=len(parts);box(0,0,-.012,.96,.50,.02,INK);place(k2,(0,.0,0),turned());place(k,(0,1.72,.02),turned());stem((-.30,1.45,-.06),(-.30,1.74,0),.010,STEEL);stem((.30,1.45,-.06),(.30,1.74,0),.010,STEEL)
    # Three low ones round the front for the real thing.
    for x,z in ((-.50,.62),(0,.78),(.50,.62)):drum(x,0,z,.44,.42,(TEAL,GOLD,TEAL)[x==0],.34);drum(x,.42,z,.47,.02,INK,.37)
def squeakers(v,s):
    """Tiers of them, all looking at you, and a big one on top who started it."""
    drum(0,0,0,1.10,.10,INK);drum(0,.10,0,1.04,.02,HOT);drum(0,.12,0,.90,.50,MINT);drum(0,.62,0,.98,.02,GOLD);drum(0,.64,0,.58,.26,HOT);drum(0,.90,0,.66,.02,GOLD);drum(0,.92,0,.30,.14,MINT);drum(0,1.06,0,.42,.02,GOLD)
    for i in range(16):a=i*math.tau/16;bulb(.465*math.cos(a),.36,.465*math.sin(a),.045)
    for n,r,y,o in ((13,.40,.64,.0),(8,.25,.92,.3)):
        for i in range(n):
            a=i*math.tau/n+o
            if n==13 and math.sin(a)>.80:continue      # the real ones go here
            k=len(parts);parts.extend(kit('props/pets/squeaky_monkey',('Brown','Pink')[i%2]));bigger(k,1.35,(r*math.cos(a),y,r*math.sin(a)),90-math.degrees(a))
    k=len(parts);parts.extend(kit('props/pets/squeaky_monkey','Pink' if v=='Pink' else 'Brown'));bigger(k,5.2,(0,1.07,0))
    for q in (-1,1):
        for j in range(3):a=math.radians(-28+28*j);stem((q*(.24+.02),1.62+.10*math.sin(a),.0),(q*(.24+.14*math.cos(a)),1.62+.20*math.sin(a),0),.011,HOT)
    k=len(parts);picture(0,0,0,.70,.35,CARD.at['toys']);box(0,-.02,-.012,.74,.39,.02,INK);place(k,(0,.14,.545),turned(-8))

if __name__=='__main__':
    boards();cards();T='indoor mall 1980s shop advert '
    asset('advert_board','Advert on a board','decor/signs',T+'sign board a-frame poster arrow',board,variants=tuple(SHOPS),states=tuple(WAY),texture=BOARD.code(True),climb='rough')
    asset('shoulder_stand','Stand of shoulders','equipment/shops',T+'shoulder pads dummy display fashion',dummy,variants=('Gold','Pink'),texture=CARD.code(True),climb='rough')
    asset('squeaky_stand','Stand of squeaky monkeys','equipment/shops',T+'pet toy monkey display',squeakers,variants=('Brown','Pink'),texture=CARD.code(True),climb='rough')
