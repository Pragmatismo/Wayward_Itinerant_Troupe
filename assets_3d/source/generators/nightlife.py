"""Original hotel dance equipment and soil-ready geraniums for Wayward and forks."""
import math
from kit_recipe import asset,part,stem

STEEL='a3aba8'
BLACK='191924'
SLATE='383a49'
INK='0d0e16'
LABELS=['e55451','f1bb4a','45bbb4','b481ba','f5e6c9']
TAGS='indoor dance nightclub disco DJ music audio vinyl records '


def decks(v,s):
    part(0,0,0,1.87,.095,.864,INK)
    part(0,.095,0,1.94,.826,.914,BLACK)
    for i in range(21):
        part((i-10)*.09,.122,.465,.047,.76,.025,SLATE,'padded')
    for y,c in [(.108,'bb48b2'),(.878,'46dcdd')]:
        part(0,y,.484,1.926,.016,.012,c,'lamp')
    part(0,.916,0,2,.072,1,SLATE,'padded')
    for side in (-1,1):
        x=.612*side
        part(x,.988,0,.674,.069,.619,STEEL,'padded')
        part(x,1.057,0,.651,.012,.598,BLACK)
        for y,r,c in [(1.069,.465,STEEL),(1.083,.443,INK),(1.094,.341,SLATE),
                      (1.095,.333,INK),(1.096,.126,LABELS[1+side]),(1.097,.013,STEEL)]:
            part(x,y,0,r,.014 if y<1.09 else .001,r,c,'round')
        part(x,1.098,0,.009,.012,.009,STEEL,'round')
        part(x+.251,1.069,.219,.072,.076,.072,STEEL,'round')
        stem((x+.251,1.139,.219),(x+.203,1.139,-.061),.009,STEEL)
        stem((x+.203,1.139,-.061),(x+.146,1.117,-.112),.009,STEEL)
        part(x+.145,1.099,-.113,.031,.024,.043,LABELS[0])
        part(x-.268,1.069,-.222,.046,.016,.046,'ff8050','lamp')
        part(x-.271,1.069,.061,.015,.005,.27,SLATE)
        part(x-.271,1.074,.054,.047,.016,.026,STEEL)
    part(0,.988,0,.484,.083,.733,INK,'padded')
    for i in range(6):
        x=(i-2.5)*.073
        for k in range(4):
            part(x,1.071,.272-k*.062,.031,.033,.031,SLATE,'round')
            part(x,1.104,.272-k*.062,.013,.003,.024,LABELS[k])
        part(x,1.071,-.098,.011,.004,.219,STEEL)
        part(x,1.075,-.169+(i*3%7)*.024,.046,.033,.024,SLATE)
        for k in range(3+i%3):
            part(x,1.071,.025+k*.011,.027,.003,.007,'ff824b' if k>3 else '56dfa5','lamp')
    part(0,1.071,-.281,.286,.006,.012,STEEL)
    part(-.06,1.077,-.281,.026,.022,.055,BLACK)


def crate(v,s):
    part(0,0,0,.39,.021,.447,'71432e')
    for side in (-1,1):
        for y in (.022,.104,.186):
            part(side*.185,y,0,.02,.071,.447,'ac6b44')
            part(0,y,.215*side,.36,.071,.018,'985339')
        for sign in (-1,1):
            part(side*.181,0,sign*.211,.035,.265,.034,'613924')
    for i in range(23):
        z=.186-i*.017
        x=.005*math.sin(i)
        y=.021+(i%4)*.003
        part(x,y,z,.319,.32,.016,LABELS[i%5] if i%3 else BLACK)
        part(x,y+.32,z,.29,.003,.013,INK)
    for r,c in [(.114,INK),(.086,SLATE),(.081,INK),(.036,LABELS[1])]:
        stem((0,.208,.194),(0,.208,.195+(.12-r)*.034),r,c)
    part(0,.198,.225,.14,.04,.004,'e4d6ba')


def geraniums(v,s):
    for i in range(4):
        for j in range(2):
            x,z=(i-1.5)*.245,(j-.5)*.246
            h=.279+.04*math.sin(i*4+j)
            part(x,0,z,.012,h,.012,'486335','round')
            for k in range(8):
                a=k*2.4+i
                dx,dz=.067*math.cos(a),.067*math.sin(a)
                y=.077+.014*k
                stem((x,y-.045,z),(x+dx,y,z+dz),.004,'49733d')
                part(x+dx,y-.019,z+dz,.111,.056,.103,['346139','519036','629644'][k%3],'crown')
            for side in (-1,1):
                u=x+.049*side
                top=h+.035*side
                stem((x,.141,z),(u,top,z),.005,'427039')
                part(u,top-.036,z,.118,.087,.105,'bc2537','crown')
                for k in range(6):
                    a=k*math.pi/3
                    part(u+.041*math.cos(a),top,z+.041*math.sin(a),.051,.053,.049,
                         ['ed3837','fc604c','dc263c'][k%3],'crown')
                part(u,top+.029,z,.069,.047,.069,'ff5045','crown')


asset('dj_console','DJ table with twin decks','electronics/audio',TAGS+'turntable mixer',decks)
asset('vinyl_crate','Open box of records','electronics/media',TAGS+'crate LP sleeves box',crate)
asset('geraniums','Geraniums · 1 × 0.5 m','landscaping/flowerbeds','outdoor garden flower geranium borderless soil red',geraniums)
