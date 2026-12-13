"""Modular hotel planting, metre beds, corner sections and clipped evergreens."""
import math
import random
from kit_recipe import asset, part, stem, leaf

SOIL='704531'
STONE='c6ad86'
BARK='84573a'
FOLIAGE=['356442','497b42','649548','82a952']
BEDS={
    'Marigolds':('e38326','ffc54c','974029',.24),
    'White daisies':('f9efd7','fff8e4','efb231',.31),
    'Coral geraniums':('ce4338','e86654','f4a75b',.265),
    'Violet asters':('8054a6','b280c6','ffc761',.33),
    'Pink cosmos':('d45386','fba8b0','edbe53',.375),
}


def bloom(x,z,style,rng):
    petal,highlight,centre,height=BEDS[style]
    y=height+rng.uniform(-.024,.028)
    stem((x,.061,z),(x,y,z),.007,FOLIAGE[0])
    angle=rng.randrange(360)
    for i in range(6):
        leaf((x,.074,z),angle+i*60,48+(i%3)*9,.128,.064,FOLIAGE[i%3+1])
    for i in range(6):
        a=math.radians(angle+60*i)
        part(x+.035*math.cos(a),y,z-.035*math.sin(a),.076,.017,.045,
             petal if i%2 else highlight,'round',angle+60*i)
    part(x,y+.013,z,.053,.023,.053,centre,'round')


def bed(style,corner):
    rng=random.Random(74)
    if corner:
        # Quarter-circle centred at the rear left grid vertex. The stone coping
        # covers the stepped edge of the soil strips, leaving the outer lawn clear.
        for j in range(48):
            z=j/48
            width=math.sqrt(.96**2-z**2) if z<.96 else 0
            if width>0:part(-.5+width/2,0,z-.5+1/96,width,.069,1/48,SOIL)
        for i in range(12):
            angle=(i+.5)*math.pi/24
            part(-.5+.95*math.cos(angle),0,-.5+.95*math.sin(angle),.093,.123,.121,
                 STONE if i%2 else 'b9a27c','padded',-math.degrees(angle))
    else:
        part(0,0,0,1,.069,1,SOIL)
        for sign in [-1,1]:
            for i in range(5):
                part((i-2)*.2,0,sign*.456,.197,.123,.088,STONE,'padded')
            for i in range(4):
                part(sign*.456,0,(i-1.5)*.206,.088,.123,.203,'bda581','padded')
    for row in range(4):
        for col in range(4):
            x=.19+col*.207+rng.uniform(-.012,.012)
            z=.19+row*.207+rng.uniform(-.012,.012)
            if corner and math.hypot(x,z)>.84:continue
            bloom(x-.5,z-.5,style,rng)


for corner in [False,True]:
    asset('flowerbed_corner' if corner else 'flowerbed_square',
          'Flowerbed · curved corner' if corner else 'Flowerbed · square',
          'landscaping/flowerbeds','outdoor garden flowers flower bed border stone lawn',
          lambda v,s:bed(v,corner),variants=tuple(BEDS))


def canopy(x,y,z,width,height,depth,colour):
    part(x,y-height/2,z,width,height,depth,colour,'ball')


def tree(style,state):
    rng=random.Random(115)
    stem((0,0,0),(0,1.43,0),.059,BARK)
    for i in range(5):
        a=math.tau*i/5
        stem((0,.22,0),(.143*math.cos(a),.036,.143*math.sin(a)),.034,BARK)
    if style=='Cypress':
        for j in range(7):
            size=.79-j*.091
            canopy(0,.83+j*.281,0,size,.97-j*.05,size,FOLIAGE[0 if j<4 else 1])
            for i in range(5):
                a=i*math.tau/5+j*.38
                canopy(.29*size*math.cos(a),.81+.281*j,.29*size*math.sin(a),
                       size*.472,.68-j*.05,size*.472,FOLIAGE[(i+j)%3])
        return
    citrus=style=='Orange tree'
    colours=FOLIAGE if citrus else ['aa5361','c76a7b','e1929b','f4bcb4']
    canopy(0,1.69,0,1.19,1.18,1.19,colours[1])
    for i in range(10):
        angle=i*math.tau/10
        x,z=.465*math.cos(angle),.465*math.sin(angle)
        y=1.56+rng.uniform(-.13,.13)
        stem((0,.77+.11*(i%3),0),(x,y,z),.027,BARK)
        canopy(x,y,z,.664,.674,.664,colours[i%3])
        canopy(.73*x,y+.363,.73*z,.61,.677,.61,colours[i%3+1])
        for j in range(4):
            a=angle+(j-1.5)*.087
            dy=[-.22,.19,.03,-.13][j]
            r=.465+math.sqrt(.335**2-dy**2)
            canopy(r*math.cos(a),y+dy,r*math.sin(a),.092,.093,.092,
                   ['ee8826','f4ab36'][j%2] if citrus else colours[3])


def bush(style,state):
    stem((0,0,0),(0,.43,0),.048,BARK)
    if style=='Box hedge':
        part(0,.086,0,1,.604,.54,FOLIAGE[1],'padded')
        for i in range(10):
            for j in range(5):
                canopy((i-4.5)*.096,.678,(j-2)*.099,.13,.064,.13,FOLIAGE[1+(i+2*j)%2])
        return
    if style=='Cone':
        for j in range(11):
            d=.76-j*.066
            canopy(0,.19+.09*j,0,d,.264,d,FOLIAGE[1 if j<6 else 2])
        return
    layers=[(.45,.805)] if style=='Round box' else [(.36,.602),(.83,.41),(1.17,.284)]
    if len(layers)>1:stem((0,.3,0),(0,1.17,0),.029,BARK)
    for y,d in layers:
        canopy(0,y,0,d,d*.92,d,FOLIAGE[1])
        for j in range(10):
            a=j*math.tau/10
            canopy(d*.285*math.cos(a),y+d*.23,d*.285*math.sin(a),d*.34,d*.31,d*.34,
                   FOLIAGE[1+j%2])


asset('ornamental_tree','Ornamental tree','landscaping/trees','outdoor garden decorative tree orchard blossom fruit',
      tree,variants=('Orange tree','Pink blossom','Cypress'))
asset('clipped_bush','Clipped bush','landscaping/shrubs','outdoor garden bush hedge topiary shrub',
      bush,variants=('Round box','Box hedge','Cone','Three balls'))
