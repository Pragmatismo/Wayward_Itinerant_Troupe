"""Deterministic original resort planting, in metres. No planters or soil geometry."""
import math
import random
from kit_recipe import asset, part, stem, leaf

BARK='76503b'
GREEN=('245641','407943','669440','86ac54')
TAGS='outdoor landscaping garden plant '


def blob(x,y,z,w,h,d,c):
    part(x,y-h/2,z,w,h,d,c,'crown')


def tree(v,s):
    rng=random.Random(104)
    if v=='Date palm':
        for i in range(13):
            y=i*.228
            part(0,y,0,.287-i*.006,.24,.287-i*.006,'916142','round')
            part(0,y+.171,0,.307-i*.006,.052,.307-i*.006,'bd8954','round')
        for i in range(16):
            a=i*137.5
            leaf((0,2.94,0),a,107-i*4,1.95-i*.047,.55,GREEN[i%4])
        for i in range(6):
            a=i*math.pi/3
            blob(.18*math.cos(a),2.82,.18*math.sin(a),.23,.39,.23,'b96e28')
        return
    if v=='Norfolk pine':
        part(0,0,0,.215,4.01,.215,BARK,'round')
        for i in range(6):
            w=2.24-i*.305
            part(0,.72+i*.585,0,w,1.32-i*.052,w,('1e5047','276252','447a51')[i//2],'cone')
            for j in range(8):
                a=i+j*math.pi/4
                leaf((0,1.07+i*.585,0),math.degrees(a),106,w*.51,w*.33,GREEN[i%3])
        return
    # trunk height, spread, foliage profile, palette
    h,r,depth,palette={
        'Olive':(1.12,1.18,.88,('536a48','748b58','91a66b','adba88')),
        'Umbrella pine':(2.78,1.83,.69,('214c35','305e39','48713a','618947')),
        'Jacaranda':(1.79,1.54,1.13,('375942','71519a','9369be','b692da'))
    }[v]
    part(0,0,0,.29,h,.29,BARK,'round')
    for j in range(5):
        a=j*math.tau/5
        stem((0,.46,0),(.31*math.cos(a),.045,.31*math.sin(a)),.053,BARK)
    for i in range(9):
        a=i*2.4
        reach=r*math.sqrt((i+.35)/9)
        x,z=reach*math.cos(a),reach*math.sin(a)
        y=h+.42+(1-reach/r)*depth+rng.random()*.22
        stem((0,h*.71,0),(x*.84,y,z*.84),.072,BARK)
        blob(x,y,z,r*.92,depth,r*.86,palette[0])
        for j in range(4):
            b=a+j*math.pi/2
            blob(x+r*.246*math.cos(b),y+depth*(.19+.06*j),z+r*.246*math.sin(b),
                 r*.62,depth*.67,r*.57,palette[1+(i+j)%3])


flowers={'Azalea':('cc2351','ff6382'),'Buddleia':('75479b','bd8bdd'),
         'Rhododendron':('ae315e','eb7bb2'),'Hydrangea blue':('5984cc','a4c9fc'),
         'Hydrangea pink':('e27f96','ffc2d2')}


def shrub(v,s):
    height,width={'Azalea':(.52,.84),'Rhododendron':(1.01,1.36),'Buddleia':(1.14,.92)}.get(v,(.83,1.14))
    dark,light=flowers[v]
    part(0,0,0,.106,height*.5,.106,BARK,'round')
    blob(0,height*.49,0,width*.82,height*.87,width*.82,GREEN[0])
    for i in range(15):
        a=i*2.4
        t=math.sqrt((i+.1)/15)
        x,z=width*t*.444*math.cos(a),width*t*.444*math.sin(a)
        y=height*(1-.53*t*t)
        stem((0,.09,0),(x,y,z),.012,GREEN[0])
        blob(x*.83,y*.76,z*.83,width*.38,height*.42,width*.37,GREEN[1+i%2])
        for j in range(3):
            leaf((x,y-.12,z),math.degrees(a)+j*120,63,.217,.092,GREEN[(j+i)%4])
        if v=='Buddleia':
            for k in range(4):
                d=.103-k*.021
                blob(x+x*.12*k,y+.056*k,z+z*.12*k,d,.102,d,light if k>1 else dark)
        else:
            d=.18 if v.startswith('Hydrangea') else .135 if v=='Rhododendron' else .095
            blob(x,y,z,d,d*.84,d,dark)
            for j in range(5):
                b=j*math.tau/5
                blob(x+d*.39*math.cos(b),y+.026,z+d*.39*math.sin(b),d*.52,d*.55,d*.52,light if j%3 else dark)
            blob(x,y+d*.41,z,d*.52,d*.39,d*.52,light if v.startswith('Hydrangea') else 'ffd585')


def roses(v,s):
    rng=random.Random(45)
    for i in range(4):
        for j in range(4):
            x,z=(i-1.5)*.239,(j-1.5)*.239
            y=rng.uniform(.38,.69)
            part(x,0,z,.015,y,.015,GREEN[0],'round')
            for k in range(6):
                leaf((x,.062+k*y*.123,z),k*137+i*42,67,.152,.079,GREEN[(k+j)%3])
            blob(x,y,z,.125,.091,.125,'912342')
            for k in range(5):
                a=k*math.tau/5
                blob(x+.039*math.cos(a),y+.027,z+.039*math.sin(a),.078,.072,.078,'db3348')
            blob(x,y+.059,z,.063,.061,.063,'ff6765')


asset('resort_tree','Resort tree','landscaping/trees',TAGS+'tree tropical evergreen',
      tree,variants=('Date palm','Olive','Jacaranda','Umbrella pine','Norfolk pine'))
asset('flowering_shrub','Flowering bush','landscaping/shrubs',TAGS+'bush shrub flowers flowering',
      shrub,variants=tuple(flowers))
asset('garden_roses','Roses · 1 m square','landscaping/flowerbeds',TAGS+'flower rose soil borderless red',roses)
