"""Original garden rooms and furnishings, front +Z. Dimensions in metres."""
import math
import random
from kit_recipe import asset, part, parts, stem, leaf

wood, teak, cream, pine, blue, gold = '784332','b87640','fff0cd','265a4b','318788','e7ae43'
sides=(-1,1)
plants=('244b39','326b40','549145','82a84c')
tags='outdoor garden butterfly resort '
structures='landscaping/structures'


def canopy(x,y,z,w,h,d,c):
    part(x,y-h/2,z,w,h,d,c,'crown')


def bloom(x,y,z,c):
    for i in range(5):
        a=i*math.tau/5
        canopy(x+.047*math.cos(a),y+.043*math.sin(a),z,.078,.076,.052,c)
    canopy(x,y,z+.028,.052,.052,.035,gold)


def vine(x,y,z,t):
    canopy(x,y,z,.35,.28,.34,plants[t%3])
    canopy(x+.06,y+.08,z+.09,.23,.21,.26,plants[2+t%2])
    if t%2==0:bloom(x,y,z+.18,('ef6066','f8cfc2','da4381')[t%3])


def posts(x,z,colour):
    for i in sides:
        for j in sides:
            part(i*x,0,j*z,.14,2.3,.14,colour)
            part(i*x,0,j*z,.19,.19,.19,wood)
            part(i*x,2.1,j*z,.19,.065,.19,teak)
            stem((i*x,1.84,j*z),(i*(x-.4),2.26,j*z),.042,colour)


def post_boxes(x,z):
    return [[i*x,j*z,.2,.2,2.3] for i in sides for j in sides]


def pergola(v,s):
    lush=v=='Wisteria'
    color=cream if lush else wood
    posts(1.5,1.35,color)
    for j in sides:
        part(0,2.18,j*1.35,3.56,.16,.14,color)
        for i in sides:
            stem((1.5*i,1.84,j*1.35),(1.5*i,2.33,j*.89),.046,color)
    for k in range(-6,7):
        part(k*.26,2.34,0,.1,.145,3.27,color)
        if lush:
            for j in sides:
                x=k*.26
                canopy(x,2.49,j*1.4,.61,.32,.73,plants[1+k%3])
                for m in range(3):
                    canopy(x+.06*j,2.39-m*.104-.07*(k%3),j*1.6,.16-.041*m,.165,.17-.04*m,
                           ('8054a1','ac82c9','dcb6e5')[m])
    if lush:
        for j in sides:
            for k in range(8):vine(j*1.51,.27+k*.275,-1.35,k)


def arch(v,s):
    roses=v=='Climbing roses'
    c=pine if roses else cream
    for i in sides:
        for j in sides:
            part(.92*i,0,j*.31,.098,2.01,.098,c)
            part(.92*i,0,j*.31,.17,.18,.17,teak)
        for k in range(7):
            part(.92*i,.25+k*.26,0,.064,.04,.64,c)
        if roses:
            for k in range(8):vine(.92*i,.23+k*.245,.31,k)
    for n in range(17):
        a=n*math.pi/16
        x,y=.92*math.cos(a),2+.67*math.sin(a)
        if n%2==0:part(x,y,0,.084,.074,.88,c)
        if roses:vine(x,y+.07,.32,n)
        if n:
            for j in sides:stem((px,py,.31*j),(x,y,.31*j),.057,c)
        px,py=x,y


def bench(v,s):
    c=pine if v=='Park green' else teak
    for i in sides:
        for j in sides:
            part(.77*i,0,.2*j,.079,.426,.078,c)
        part(.77*i,.36,0,.085,.066,.54,c)
        part(.77*i,.415,-.234,.073,.58,.068,c)
        part(.77*i,.425,.19,.053,.21,.053,c)
        part(.77*i,.63,0,.092,.048,.54,teak,'padded')
        part(.77*i,.98,-.234,.094,.092,.094,gold,'ball')
    for n in range(5):part(0,.426,.105*(n-2),1.72,.035,.097,teak,'padded')
    for n in range(15):
        part(.097*(n-7),.485,-.236,.062,.399-.07*math.cos(n*.45),.04,c)
    part(0,.887,-.23,1.68,.081,.065,c,'padded')
    part(0,.466,-.23,1.68,.065,.065,c)


def shed(v,s):
    c=blue if v=='Lagoon' else 'a4504a'
    posts(1.1,.77,cream)
    for i in range(-8,9):part(.125*i,0,-.778,.121,2.27,.064,c)
    for j in sides:
        part(0,2.16,.77*j,2.46,.152,.14,cream)
        for i in range(-5,6):part(1.1*j,0,.126*i,.064,.927,.12,c)
        part(1.1*j,.927,0,.125,.068,1.5,cream)
        for i in range(-3,4):part(1.1*j,1,.184*i,.045,1.26,.041,cream)
        for k in range(5):
            part(j*(.12+k*.26),2.73-.128*k,0,.327,.075,1.99,('576766','445456')[k%2])
            parts[-1].extend([.8,-26*j])
        stem((1.32*j,2.175,.993),(0,2.84,.993),.053,cream)
    part(0,2.79,0,.143,.11,2.06,c)
    part(0,2.3,.94,.083,.5,.064,cream)
    for i in sides:
        for n in range(4):vine(i*1.09,2.22-n*.22,.825,n)
    bench('Park green',s)


def bar(v,s):
    posts(1.38,.97,wood)
    for j in sides:
        part(0,2.2,j*.97,3.18,.16,.16,teak)
        for n in range(5):
            part(0,2.29+n*.153,j*(1.17-.244*n),3.43-.206*n,.094,.356,
                 ('c29043','e2b25c')[n%2])
            parts[-1].extend([.8,0,32*j])
        for n in range(45):
            part(.075*(n-22),2.12+.03*(n%4),1.28*j,.072,.215,.073,('c79850','edc266','af783e')[n%3])
    for i in sides:
        for k in range(5):
            part(i*(1.58-.097*k),2.29+k*.153,0,.363,.103,2.37-.48*k,('c29043','e2b25c')[k%2])
            parts[-1].extend([.8,-53*i])
        part(i*1.38,2.2,0,.16,.16,2.22,teak)
    part(0,2.98,0,2.63,.11,.26,wood)
    for n in range(35):
        part(.076*(n-17),0,.925,.081,1,.081,(teak,'d3a151','e0b563')[n%3],'round')
    for y in (.08,.79):part(0,y,.97,2.75,.075,.055,pine)
    part(0,1,.89,3.04,.096,.62,wood,'padded')
    part(0,1.04,1.198,3,.025,.012,gold)
    # Open rear and sides. The rack occupies only the back left.
    for n in range(13):part(-1.29+n*.115,0,-.98,.112,2.2,.067,pine)
    for level in range(3):
        y=.88+.39*level
        part(-.6,y,-.86,1.52,.043,.28,teak)
        for n in range(9):
            x=-1.23+n*.156
            c=('a3cd92','dd9344','6ab9c3','905240')[(n+level)%4]
            part(x,y+.043,-.82,.092,.196,.092,c,'round')
            part(x,y+.239,-.82,.044,.095,.044,c,'round')
            part(x,y+.095,-.82,.094,.073,.094,cream,'round')
    for n in range(9):
        x=(n-4)*.31
        part(x,1.998+.009*n%0.04,.966,.121,.18,.121,(gold,'ec6655','82cac2')[n%3],'ball')
        stem((x,2.13,.966),(x,2.23,.966),.009,wood)
    part(-1,1.096,.91,.38,.096,.31,blue,'round')
    for n in range(6):canopy(-1+.099*math.sin(n),1.207,.91+.099*math.cos(n),.11,.116,.11,('f79133','a4bf44')[n%2])
    for j in sides:
        for n in range(3):vine(1.38*j,2.285-.214*n,1.05,n)


def table(v,s):
    mosaic=v=='Mosaic cafe'
    part(0,0,0,.54,.064,.54,pine,'round')
    part(0,.064,0,.125,.62,.125,pine,'round')
    for y in (.11,.574):part(0,y,0,.171,.055,.171,gold,'round')
    if mosaic:
        part(0,.68,0,.91,.07,.91,wood,'round')
        part(0,.75,0,.85,.009,.85,cream,'round')
        for i in range(24):
            a=i*15
            part(.354*math.sin(math.radians(a)),.759,.354*math.cos(math.radians(a)),.074,.005,.074,
                 (blue,pine,gold)[i%3],'box',a+45)
        part(0,.759,0,.49,.006,.49,blue,'round')
        for i in range(8):
            a=i*45
            canopy(.12*math.sin(math.radians(a)),.764,.12*math.cos(math.radians(a)),.085,.009,.085,cream)
    else:
        for i in range(9):part((i-4)*.134,.68,0,.13,.08,.799,(teak,'bf804c')[i%2],'padded')


def chair(v,s):
    c=blue if v=='Sea glass' else 'b85547'
    for i in sides:
        for j in sides:part(i*.206,0,j*.206,.042,.417,.042,pine)
        part(i*.206,.411,-.218,.042,.497,.042,pine)
    part(0,.404,0,.488,.024,.474,teak,'padded')
    part(0,.428,0,.457,.033,.449,c,'padded')
    for n in range(4):part(0,.61+.084*n,-.215,.455,.067,.045,c if n<3 else teak,'padded')


def bush(v,s):
    rng=random.Random(583)
    long=v.startswith('Long')
    for n in range(-2,3) if long else [0]:
        x=n*.62
        part(x,0,0,.16,.76,.16,wood,'round')
        canopy(x,.86,0,1.23 if long else 2.09,1.63,1.09 if long else 2.06,plants[0])
        for k in range(12 if long else 31):
            a=k*2.4
            h=rng.uniform(-.48,.59)
            r=(.38 if long else .81)*math.cos(h*2)
            xx,zz=x+r*math.sin(a),r*math.cos(a)
            canopy(xx,.91+h,zz,.66,.73,.615,plants[rng.choice([1,2,2,3]) if h>0 else rng.randrange(2)])
            if 'blossom' in v and k%2:
                bloom(xx,1.11+h,zz+.24,'f4cebf')


def patch(v,s):
    rng=random.Random(813)
    for k in range(17):
        x,z=rng.uniform(-.51,.51),rng.uniform(-.37,.37)
        h=rng.uniform(.32,.71)
        stem((x,0,z),(x,h,z),.008,plants[1])
        for j in range(3):leaf((x,.055+j*.067,z),k*137+j*116,61,.22,.094,plants[j+1])
        bloom(x,h,z,('ec554b','e792cf','fff1ca','a285c6')[k%4])
    for k,(x,y,z) in enumerate([(-.35,.84,.17),(.29,.77,-.23),(.06,.62,.32)]):
        for i in sides:
            for j in sides:
                for scale,c in [(1,'36252c'),(.77,('fa9836','5fbacf','f6df64')[k])]:
                    part(x+i*.046,y+.017*(1-scale),z+.033*j,.09*scale,.021,.076*scale,c,'ball')
                    parts[-1].extend([.8,i*31])
        part(x,y-.031,z,.014,.017,.111,'342735','ball')


asset('garden_bench','Garden bench','furniture/seating',tags+'park wood seat',bench,('Park green','Teak'))
asset('sitting_shed','Garden sitting shed',structures,tags+'seat shelter arbour bench',shed,('Lagoon','Coral'),
      walk_boxes=post_boxes(1.1,.77)+[[0,-.78,2.2,.08,2.3],[0,0,1.72,.52,.98]]+[[i*1.1,0,.1,1.54,2.25] for i in sides],shelter=[[0,0,2.6,2.0,2.3]])
asset('garden_arch','Decorative arch',structures,tags+'rose archway trellis',arch,('Climbing roses','Ivory'),
      walk_boxes=[[i*.92,0,.21,.79,2] for i in sides])
asset('pergola','Garden pergola',structures,tags+'shade canopy wisteria timber',pergola,('Wisteria','Timber'),
      walk_boxes=post_boxes(1.5,1.35))
asset('tiki_bar','Tiki bar hut',structures,tags+'drinks counter booth bamboo thatch',bar,
      walk_boxes=post_boxes(1.38,.97)+[[0,.89,3.04,.62,1.096],[-.6,-.88,1.52,.31,2.2]],shelter=[[0,0,3.36,2.6,2.3]])
asset('garden_table','Garden table','furniture/tables',tags+'cafe patio dining bistro',table,('Mosaic cafe','Teak'))
asset('garden_chair','Garden chair','furniture/seating',tags+'cafe patio seat bistro',chair,('Sea glass','Coral'))
asset('privacy_bush','Large privacy bush','landscaping/shrubs',tags+'divider screening hedge shrub',bush,
      ('Round','Long','Round blossom','Long blossom'))
asset('butterfly_border','Butterfly flower border','landscaping/flowerbeds',tags+'flowers pollinator wildflowers',patch)
