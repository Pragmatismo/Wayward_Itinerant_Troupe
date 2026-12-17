"""Original Wayward arcade recipes. Run with Pillow and DejaVu Sans installed."""
from kit_recipe import part as box, parts, asset, stem
import base64, io, math, random
from PIL import Image, ImageDraw, ImageFont

INK='161930'
GOLD='ebb951'
WHITE='f8edcb'
STEEL='a3aba8'
RED='f0445b'
BLUE='28c7dc'
GLASS='9cbfc1'
moving={}
styles=[
    ('ruby_rush','Ruby Rush','841849','ff7970','CHERRY'),
    ('lucky_tide','Lucky Tide','125474','4ae2cf','PEARL'),
    ('citrus_club','Citrus Club','37532d','ffbe32','LEMON')]


def effect(name):
    parts[-1].extend([.5,0,0,name])


def mark(name,start,pivot=(0,0,0)):
    moving[name]=dict(indices=list(range(start,len(parts))),pivot=pivot)


def disc(x,y,z,w,h,c):
    box(x,y,z,w,h,w,c,'round')


def png(im):
    buf=io.BytesIO()
    im.save(buf,'PNG',optimize=True)
    return base64.b64encode(buf.getvalue()).decode()


def artwork(title,c,edge,symbol):
    im=Image.new('RGB',(480,400),'#'+c)
    d=ImageDraw.Draw(im)
    for i in range(16):
        d.polygon([(240,190)]+[(240+450*math.cos(a*.19635),190+450*math.sin(a*.19635)) for a in [2*i,2*i+1]],'#'+INK)
    def text(y,s,size,color=WHITE):
        d.text((240,y),s,font=ImageFont.truetype('DejaVuSans-Bold.ttf',size),anchor='mm',fill='#'+color,stroke_width=4,stroke_fill='#301c39')
    d.rounded_rectangle((6,6,474,394),26,outline='#'+edge,width=9)
    text(56,title.upper(),50,edge)
    for x in (100,240,380):
        d.rounded_rectangle((x-61,116,x+61,250),16,'#fff3c3','#c08d38',6)
        if symbol=='CHERRY':
            for a in [-23,23]:
                d.line((x+a,200,x+10,142),fill='#295439',width=7)
                d.ellipse((x+a-25,174,x+a+25,225),'#e92454','#8b1549',4)
                d.ellipse((x+a-17,182,x+a-6,193),'#fff0aa')
        elif symbol=='PEARL':
            d.polygon([(x-49,161),(x-27,139),(x+27,139),(x+49,161),(x,229)],'#0d9cae')
            d.polygon([(x-25,162),(x,140),(x+25,162),(x,216)],'#82fedd')
        elif symbol=='LEMON':
            d.ellipse((x-43,163,x+43,222),'#ffce26','#da8128',5)
            d.ellipse((x-15,139,x+33,165),'#498e42')
        else:
            d.ellipse((x-43,140,x+43,226),'#ebae25','#ac5e2c',7)
            d.ellipse((x-31,152,x+31,214),outline='#fff398',width=4)
    text(298,'★  20    50    100  ★',33)
    text(354,'BONUS  •  '+symbol,27,edge)
    return im


def frame(c,edge,style):
    box(0,0,0,.68,.09,.6,INK)
    box(0,.09,0,.73,.77,.61,c,'padded')
    box(0,.15,.31,.62,.65,.025,INK)
    box(0,.21,.33,.38,.14,.04,STEEL)
    box(0,.24,.354,.32,.09,.014,INK)
    box(0,.215,.365,.39,.035,.078,GOLD)
    for i in range(7):box(0,.59+i*.022,.33,.33,.01,.018,c)
    box(0,.84,.01,.78,.095,.78,INK,'padded')
    box(0,.915,.01,.77,.018,.76,edge)
    box(0,.933,-.09,.76,.87,.52,c,'padded')
    for s in [-1,1]:
        box(.362*s,.95,.175,.044,.84,.065,GOLD if style==0 else edge)
        box(.338*s,.15,.314,.018,.65,.023,edge)
    box(0,1.79,-.076,.81,.077,.61,INK,'padded')
    if style==0:
        for i in range(3):box(0,1.86+i*.05,-.07,.68-i*.16,.05,.45,[c,GOLD,c][i])
    if style==1:
        for s in [-1,1]:
            for i in range(3):box(s*(.39+.018*i),.92+.09*i,-.08,.022,.89,.49,[edge,INK,c][i])
    if style==2:
        box(0,1.85,-.08,.56,.22,.36,c,'padded')
        for i in range(5):box(.098*(i-2),1.91,.112,.085,.085,.048,edge,'bulb')


def slots(v,s):
    frame(c,edge,index)
    box(0,1.293,.186,.612,.389,.01,WHITE,'print')
    for i in range(28):
        a=i*math.tau/28
        x=.326*max(-1,min(1,1.34*math.cos(a)))
        y=1.406+.33*max(-1,min(1,1.34*math.sin(a)))
        box(x,y-.019,.214,.039,.039,.032,edge if i%2 else WHITE,'bulb')
        effect('chase')
    for i in range(3):
        x=(i-1)*.19
        box(x,1.133,.197,.171,.146,.018,INK)
        start=len(parts)
        for j in range(4):
            col=[RED,BLUE,GOLD,'76cb56'][(j+index)%4]
            a=j*math.pi/2
            box(x,1.188+.038*math.sin(a),.222+.038*math.cos(a),.121,.036,.036,col,'ball')
            if j==0:
                box(x+.011,1.218,.26,.044,.014,.016,'71d242','padded')
        mark('reel'+str(i),start,(x,1.206,.222))
        box(x,.93,.292,.155,.024,.105,INK,'padded')
        start=len(parts)
        box(x,.953,.292,.132,.028,.082,[BLUE,GOLD,RED][i],'padded')
        mark('key'+str(i),start)
    box(.248,.99,.185,.084,.063,.026,STEEL)
    box(.248,1.015,.2,.06,.009,.01,INK)


def pusher(v,s):
    frame('23376a',GOLD,0)
    box(0,1.53,.186,.61,.245,.01,WHITE,'print')
    for x in [-.32,.32]:
        box(x,.934,.267,.035,.58,.217,GOLD)
        box(x,1.47,.321,.044,.049,.049,RED,'bulb')
    box(0,.947,.378,.62,.54,.006,GLASS)
    box(0,.94,.278,.61,.084,.206,INK)
    box(0,1.035,.234,.6,.045,.112,STEEL)
    effect('slide')
    rng=random.Random(222)
    for row in range(5):
        for i in range(13):
            disc((i-6)*.044+rng.uniform(-.004,.004),1.08 if row<2 else 1.024,.201+row*.036,.041,.007,rng.choice([GOLD,WHITE,STEEL]))
            if row<2:effect('slide')
    for i in range(13):
        box((i-6)*.046,1.15+(i%2)*.079,.243,.014,.014,.123,GOLD,'padded')
    box(.15,1.47,.389,.134,.055,.043,STEEL)
    box(.15,1.495,.413,.093,.008,.008,INK)
    start=len(parts)
    disc(.15,1.483,.36,.04,.007,GOLD)
    mark('token',start)
    start=len(parts)
    for x in [-.031,.013,.054]:disc(x,1.033,.351,.038,.007,GOLD)
    mark('prize',start)


def hockey(v,s):
    for x in [-.41,.41]:
        for z in [-.77,.77]:
            box(x,0,z,.178,.055,.204,STEEL)
            box(x,.055,z,.154,.53,.165,INK)
            box(x,.12,z,.165,.042,.175,RED if z>0 else BLUE)
    box(0,.52,0,1.17,.235,2.15,INK,'padded')
    box(0,.751,0,1.1,.029,2.06,'b8ecee')
    for side in [-1,1]:
        col=RED if side>0 else BLUE
        box(.56*side,.725,0,.067,.125,2.18,INK)
        box(.56*side,.85,0,.07,.008,2.18,col)
        box(.589*side,.611,0,.018,.046,2.03,col)
        box(0,.594,side*1.081,.38,.086,.022,STEEL)
        box(0,.605,side*1.096,.34,.062,.019,INK)
        for i in [-1,1]:box(i*.355,.756,side*1.043,.365,.102,.089,col,'padded')
        box(0,.78,.73*side,1.05,.002,.01,col)
        for i in range(6):box(.557*side,.86,.055*(i-3),.054,.022,.035,WHITE,'padded')
    box(0,.78,0,1.05,.002,.013,RED)
    for i in range(32):
        a=i*math.tau/32
        box(.214*math.sin(a),.78,.214*math.cos(a),.044,.002,.012,RED,'box',math.degrees(a))
    for x in range(-8,9):
        for z in range(-15,16):
            if (x+z)%2==0:box(x*.06,.78,z*.06,.005,.001,.005,'588996')
    for side,name in [(1,'red'),(-1,'blue')]:
        start=len(parts)
        x,z=.18*side,.855*side
        col=RED if side>0 else BLUE
        disc(x,.782,z,.143,.024,col)
        disc(x,.806,z,.052,.082,INK)
        disc(x,.88,z,.065,.019,col)
        mark(name,start)
    start=len(parts)
    disc(0,.783,0,.082,.02,INK)
    disc(0,.803,0,.056,.002,GOLD)
    mark('puck',start)


for index,(key,title,c,edge,symbol) in enumerate(styles+[('coin_pusher','Gold Drop','23376a',GOLD,'COINS')]):
    moving.clear()
    im=artwork(title,c,edge,symbol)
    machine='Coin pusher' if index==3 else 'Fruit machine'
    asset(key,machine+' · '+title,'equipment/games','arcade games '+('coins penny falls pusher' if index==3 else 'fruit slot buttons jackpot'),pusher if index==3 else slots,texture=png(im),icon=png(im.resize((48,40))),moving_parts=moving)
moving.clear()
asset('air_hockey','Air hockey table','equipment/games','sports arcade games air hockey puck',hockey,moving_parts=moving)
