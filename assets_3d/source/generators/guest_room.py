"""Compact hotel fridges and an original folded island newspaper."""
import base64
import io
from PIL import Image, ImageDraw, ImageFont
from kit_recipe import asset, part, parts, thumbnail

STEEL='a3aba8'
BLACK='2c3337'
CREAM='eae9df'


def fridge(style,state):
    minibar=style=='Glass minibar'
    shell=BLACK if minibar else CREAM
    height=.625 if minibar else .81
    part(0,0,0,.451,.055,.422,BLACK)
    part(0,.055,-.205,.49,height-.055,.064,shell)
    for sign in [-1,1]:
        part(sign*.229,.055,0,.032,height-.055,.466,shell)
    part(0,height-.029,0,.468,.029,.46,shell)
    part(0,.055,0,.464,.073,.462,shell)
    for i in range(10):
        part((i-4.5)*.038,.077,.233,.025,.033,.005,'495458')
    # Both variants use the same six door indices.
    if minibar:
        part(0,.13,.232,.438,.472,.009,'9cbfc1')
        for side in [-1,1]:
            part(side*.229,.119,.24,.032,.505,.033,BLACK)
            part(0,.121 if side<0 else .595,.24,.434,.029,.033,BLACK)
        part(.216,.282,.268,.019,.21,.046,STEEL,'padded')
    else:
        part(0,.119,.238,.487,.683,.017,'596166')
        part(0,.124,.261,.49,.476,.054,CREAM,'padded')
        part(0,.609,.261,.49,.201,.054,CREAM,'padded')
        for y in [.533,.643]:
            part(.106,y,.3,.196,.026,.039,STEEL,'padded')
        part(-.158,.737,.29,.095,.026,.007,'759a9c','padded')
    # Leave space for the animated can at the front of the upper shelf.
    part(0,.128,-.168,.429,height-.162,.012,'c4d7d5')
    for y in [.128,.348]:
        part(0,y,.021,.435,.017,.39,STEEL)
        for i in range(4):
            if i==2 and y>.2:continue
            x=(i-1.5)*.096
            colour=['a6372c','4a896b','d99933','427391'][i]
            part(x,y+.017,.092,.073,.14,.073,colour,'round')
            part(x,y+.061,.092,.074,.051,.074,'ede2ca','round')
            if y<.2:
                part(x,y+.157,.092,.034,.044,.034,colour,'round')
                part(x,y+.201,.092,.037,.011,.037,STEEL,'round')
            else:
                part(x,y+.157,.092,.073,.006,.073,STEEL,'round')
    if not minibar:part(0,.595,.02,.445,.018,.408,CREAM)


def fridge_icon(style):
    parts.clear()
    fridge(style,'Default')
    return thumbnail([p for p in parts if p[1]!='9cbfc1'])


asset('small_fridge','Small fridge','electronics/appliances',
      'hotel indoor bedroom mini-bar refrigerator drinks white',fridge,
      variants=('Glass minibar','Classic white'),icon={'Glass minibar':fridge_icon('Glass minibar')},
      moving_parts={'door':{'pivot':[-.245,0,.24],'indices':list(range(16,22))}})


def newspaper(v,s):
    for i in range(4):
        part(0,i*.002,0,.297,.002,.398,'c3bfb2' if i%2 else 'e2ddc9','box',.27*i)
    part(0,.008,0,.296,.001,.396,'ffffff','floor_print')


def edition():
    image=Image.new('RGB',(600,800),'#e5e1cf')
    draw=ImageDraw.Draw(image)
    ink='#293b41'
    def line(y,title,size,face='Sans-Bold'):
        draw.text((300,y),title,fill=ink,anchor='mm',font=ImageFont.truetype('DejaVu'+face+'.ttf',size))
    line(54,'The Island Post',59,'Serif-Bold')
    draw.rectangle((20,96,580,101),fill=ink)
    line(119,'MORNING EDITION       •       LOCAL NEWS       •       30p',16)
    draw.line((20,134,580,134),fill=ink,width=3)
    line(181,'REGATTA RETURNS',47)
    draw.rectangle((22,226,391,473),fill='#91b2b9')
    draw.ellipse((295,244,359,308),fill='#f2cd7e')
    draw.polygon([(22,390),(130,331),(202,362),(391,317),(391,400),(22,400)],fill='#557778')
    draw.rectangle((22,390,391,473),fill='#48788d')
    for x,y,r in [(75,440,31),(204,423,81),(336,455,41)]:
        draw.polygon([(x-r,y),(x+r,y),(x+.6*r,y+.2*r),(x-.7*r,y+.2*r)],fill=ink)
        draw.polygon([(x,y-1.9*r),(x,y-6),(x-.79*r,y-6)],fill='#f9ebca')
        draw.polygon([(x+5,y-1.6*r),(x+5,y-6),(x+.72*r,y-6)],fill='#bf6645')
    for col in range(3):
        x=22+191*col
        for i in range(21 if col<2 else 41):
            y=762-13*i
            draw.line((x,y,x+(122 if i%7==0 else 174),y),fill='#586362',width=4)
    out=io.BytesIO()
    image.save(out,format='PNG')
    return base64.b64encode(out.getvalue()).decode()


asset('island_newspaper','Newspaper · The Island Post','props/personal',
      'indoor hotel newspaper news paper lobby reading',newspaper,texture=edition())
