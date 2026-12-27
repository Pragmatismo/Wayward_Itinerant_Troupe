"""Original hanging and wall signs for the Sunward grounds. Pillow, fontTools and brotli.

Lettering uses the hotel's own fonts from assets_3d/fonts (Open Font Licence).
"""
import base64
import io
import math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter,ImageFont
from fontTools.ttLib import TTFont
from kit_recipe import asset,part,parts,stem

FONTS=Path(__file__).resolve().parents[2]/'fonts'
GOLD,STEEL='cba667','a3aba8'


def font(name,size):
    data=io.BytesIO()
    f=TTFont(FONTS/name);f.flavor=None;f.save(data);data.seek(0)
    return ImageFont.truetype(data,size)


def script(size):return font('pacifico-latin-400-normal.woff2',size)
def plain(size):return font('nunito-latin-800-normal.woff2',size)


def encoded(im):
    out=io.BytesIO();im.save(out,'PNG',optimize=True)
    return base64.b64encode(out.getvalue()).decode()


def lotus(d,x,y,r,colours):
    """An open lotus, back petals first."""
    for ring,(n,l,w,c) in enumerate(((5,1.0,.34,colours[0]),(4,.86,.32,colours[1]),(3,.74,.30,colours[2]))):
        for i in range(n):
            a=math.radians(-90+(i-(n-1)/2)*(136/(n-.2)))
            pts=[]
            for k in range(25):
                t=k/24
                side=1 if k<13 else -1
                u=(k/12 if k<13 else (24-k)/12)
                q=math.sin(math.pi*min(1,u*.92+.04))**.9*w*r*side*.5
                pts.append((x+math.cos(a)*u*l*r-math.sin(a)*q,y+math.sin(a)*u*l*r+math.cos(a)*q))
            d.polygon(pts,fill=c)
    d.arc((x-r*.92,y-r*.12,x+r*.92,y+r*.30),12,168,fill=colours[2],width=max(3,int(r*.035)))


SPA={'Marble and gold':dict(back='#efe9df',ink='#8a6428',petal=('#d9b873','#e9cf96','#b98a3d')),
     'Sea glass':dict(back='#2d7f86',ink='#fbf5e4',petal=('#8fd0cb','#c4ebe3','#fbf5e4')),
     'Cedar':dict(back='#9a6339',ink='#fff0d2',petal=('#e9b98a','#f7d8b4','#fff0d2'))}


def spa_art(v):
    s=SPA[v]
    im=Image.new('RGB',(1200,420),s['back']);d=ImageDraw.Draw(im)
    if v=='Marble and gold':
        # Two soft veins, blurred into the stone.
        vein=Image.new('L',im.size,0);p=ImageDraw.Draw(vein)
        for k,(y,a) in enumerate(((110,60),(300,45),(210,30))):
            p.line([(x,y+a*math.sin(x/170+k*2)+18*math.sin(x/47+k)) for x in range(-20,1240,12)],fill=70,width=7-k)
        im.paste('#b9ab98',(0,0),vein.filter(ImageFilter.GaussianBlur(5)))
    elif v=='Cedar':
        for y in range(0,420,3):
            t=.5+.5*math.sin(y*.21+2.2*math.sin(y*.031))
            d.line([(0,y),(1200,y+4)],fill=tuple(int(a+(b-a)*t) for a,b in zip((138,86,48),(166,109,64))),width=3)
        for y in (140,280):d.line([(0,y),(1200,y)],fill='#6d4323',width=4)
    d=ImageDraw.Draw(im)
    d.rounded_rectangle((22,22,1177,397),26,outline=s['ink'],width=5)
    lotus(d,262,262,150,s['petal'])
    f=script(178)
    d.text((742,150),'Spa',font=f,fill=s['ink'],anchor='mm')
    d.text((742,350),'BREATHE   SOAK   REPEAT',font=plain(37),fill=s['ink'],anchor='mm')
    return im


def spa(v,s):
    w,h=1.20,.42
    body={'Marble and gold':'e4dccd','Sea glass':'24666c','Cedar':'7d4e2b'}[v]
    part(0,0,.022,w,h,.030,body,'padded')
    part(0,.010,.0385,w-.02,h-.02,.001,'ffffff','print')
    for x in (-.55,.55):
        for y in (.045,.375):
            part(x,y-.012,.034,.024,.024,.018,GOLD,'round');parts[-1].extend([.35,0,90])


def person(d,x,y,h,c,skirt=False):
    r=h*.115
    d.ellipse((x-r,y,x+r,y+2*r),fill=c)
    t=y+2.3*r
    if skirt:
        d.polygon([(x-h*.10,t),(x+h*.10,t),(x+h*.21,t+h*.42),(x-h*.21,t+h*.42)],fill=c)
        for k in (-1,1):d.rounded_rectangle((x+k*h*.065-h*.036,t+h*.40,x+k*h*.065+h*.036,y+h),h*.03,fill=c)
    else:
        d.rounded_rectangle((x-h*.145,t,x+h*.145,t+h*.40),h*.06,fill=c)
        for k in (-1,1):d.rounded_rectangle((x+k*h*.075-h*.062,t+h*.30,x+k*h*.075+h*.062,y+h),h*.035,fill=c)


WAYS=('Left','Right','Straight on')
TINTS={'Cream':('#f6edd8','#33595c','#c9824f'),'Leaf green':('#4f7a62','#fbf4e0','#f2c879')}


def toilet_art(v):
    way,tint=v.split(' · ')
    back,ink,warm=TINTS[tint]
    im=Image.new('RGB',(1040,300),back);d=ImageDraw.Draw(im)
    d.rounded_rectangle((16,16,1023,283),40,outline=ink,width=4)
    # The arrow is a loose brush curl, so it suggests rather than orders.
    flip=way=='Left'
    ax=150 if flip else 890
    if way=='Straight on':
        pts=[(ax+16*math.sin(t*math.pi*1.3),236-172*t) for t in [k/30 for k in range(31)]]
        head=[(ax-46,112),(pts[-1][0],58),(ax+30,120)]
    else:
        k=-1 if flip else 1
        pts=[(ax+k*(-86+172*t),158-26*math.sin(t*math.pi)+14*t) for t in [j/30 for j in range(31)]]
        end=pts[-1];head=[(end[0]-k*52,end[1]-50),end,(end[0]-k*58,end[1]+40)]
    for run,w in ((pts,17),(head,17)):
        d.line(run,fill=warm,width=w,joint='curve')
        for p in (run[0],run[-1]):d.ellipse((p[0]-w/2,p[1]-w/2,p[0]+w/2,p[1]+w/2),fill=warm)
    cx=610 if flip else 430
    d.text((cx+(40 if flip else -20),142),'Toilets',font=script(122),fill=ink,anchor='mm')
    px=914 if flip else 700
    if way=='Straight on':px=712
    person(d,px-34,76,150,ink);person(d,px+42,76,150,ink,True)
    return im


def toilet(v,s):
    w,h=.78,.225
    edge={'Cream':'b98a5c','Leaf green':'38594a'}[v.split(' · ')[1]]
    part(0,0,.014,w,h,.022,edge,'padded')
    part(0,.006,.0262,w-.012,h-.012,.001,'ffffff','print')
    for x in (-.345,.345):
        part(x,h/2-.008,.024,.016,.016,.010,GOLD,'round');parts[-1].extend([.35,0,90])


art={v:spa_art(v) for v in SPA}
asset('spa_sign','Spa sign','decor/signs','indoor outdoor wall sign spa wellness lotus',spa,variants=tuple(SPA),placement='wall',
      texture={v+'|Default':encoded(i) for v,i in art.items()},icon={v:encoded(i.resize((120,42),Image.Resampling.LANCZOS)) for v,i in art.items()})
ways=tuple(w+' · '+t for t in TINTS for w in WAYS)
art={v:toilet_art(v) for v in ways}
asset('toilet_sign','Toilets this way','decor/signs','indoor outdoor wall sign toilets wc washroom direction arrow left right',toilet,variants=ways,placement='wall',
      texture={v+'|Default':encoded(i) for v,i in art.items()},icon={v:encoded(i.resize((120,35),Image.Resampling.LANCZOS)) for v,i in art.items()})
