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


# Additional silhouettes use the same variant families as the original planting.
extra_trees=('Italian cypress','Fan palm','Dragon tree','Royal poinciana','Lemon','Weeping willow')


def radial(a,r,y):
    return r*math.cos(a),y,r*math.sin(a)


def resort_tree(v,s):
    if v not in extra_trees:
        return tree(v,s)
    rng=random.Random(v)
    if v=='Italian cypress':
        part(0,0,0,.21,3.7,.21,BARK,'round')
        for k in range(6):
            d=1.02-.126*k
            blob(0,1.32+.55*k,0,d,1.79,d,'193f33')
            for i in range(5):
                x,y,z=radial(k+i*math.tau/5,d*.35,1.25+.56*k)
                blob(x,y,z,d*.37,1.18+rng.random()*.25,d*.38,('23523b','346446','416f44')[i%3])
        part(0,4.18,0,.36,.86,.36,'346446','cone')
    elif v=='Fan palm':
        for i in range(16):
            w=.31-.005*i
            part(0,.156*i,0,w,.16,w,'8f5a38','round')
            part(0,.156*i+.12,0,w+.023,.033,w+.023,'b48659','round')
        for i in range(12):
            a=i*137.5
            tip=radial(-math.radians(a),.89-.043*i,2.28+i*.101)
            stem((0,2.43,0),tip,.027,'818438')
            for j in range(-3,4):
                leaf(tip,a+12*j,111-i*7,.89-.064*abs(j),.264,GREEN[(i+j)%3+1])
    elif v=='Dragon tree':
        part(0,0,0,.47,1.21,.47,'947760','round')
        for i in range(8):
            tip=radial(i*2.4,.32+i*.113,2.49-i*.135+rng.random()*.16)
            stem((0,.89,0),tip,.098,'a28468')
            for j in range(14):
                leaf(tip,j*137.5,24+j*5,.65+.16*rng.random(),.126,('39634b','708d47','8caa63')[j%3])
    else:
        flame=v=='Royal poinciana'
        lemon=v=='Lemon'
        h,r=(2.38,1.84) if flame else (1.45,.93) if lemon else (2.62,1.54)
        part(0,0,0,.18 if lemon else .34,h,.18 if lemon else .34,BARK,'round')
        for i in range(11):
            a=i*2.4
            x,y,z=radial(a,r*math.sqrt(i/11),h+.82-.054*i+rng.uniform(-.1,.1))
            stem((0,h*.58,0),(x,y,z),.048 if lemon else .079,BARK)
            blob(x,y,z,r*1.07,.64 if flame else 1.15,r*.96,GREEN[i%2])
            blob(x,y+.27,z,r*.97,.53 if flame else .94,r*.86,GREEN[1+i%2])
            if flame:
                for j in range(5):
                    b=j*2.4+i
                    blob(x+.56*math.cos(b),y+.49+rng.random()*.14,z+.56*math.sin(b),
                         .69,.37,.64,('c43322','ee572a','fa7938')[j%3])
            elif lemon:
                for j in range(4):
                    b=a+j*1.51
                    blob(x+.48*math.cos(b),y+rng.uniform(-.21,.37),z+.44*math.sin(b),.089,.12,.089,'ffdb44')
            elif i>3:
                for j in range(8):
                    b=a+(j-3.5)*.37
                    top=(x+.55*math.cos(b),y+.22,z+.55*math.sin(b))
                    leaf(top,-math.degrees(b),171+rng.random()*8,rng.uniform(1.55,2.45),
                         .34,('4c7a3c','86aa53','a3b758')[j%3])


blooms={'Hibiscus':('eb493a','ffce48',5),'Oleander':('ffafc9','dd547d',5),
        'Cape daisy':('fff6e1','6d427a',9),'Blue plumbago':('8fb6ff','edfaff',5),
        'Golden lantana':('ffb422','f66a22',6)}
wild={'Oxeye daisy':('fffbea','ffbd29',10,4,.34),'Field poppy':('ed3429','302034',5,3,.43),
      'Cornflower':('5176db','28295a',8,5,.39),'Buttercup':('ffcf20','df8121',5,6,.21),
      'Pink cosmos':('ec7da9','ffbf39',8,3,.53)}


def blossom(x,y,z,style,d,a):
    petal,centre,n=style[:3]
    for j in range(n):
        b=a+j*math.tau/n
        leaf((x,y,z),math.degrees(b),69+8*math.cos(b),d*.6,d*4.1/n,petal)
    blob(x,y+d*.103,z,d*.36,d*.27,d*.36,centre)


def flowering(v,s):
    if v not in blooms:
        return shrub(v,s)
    h,r,count={'Hibiscus':(1.12,.58,10),'Oleander':(1.48,.67,14),'Cape daisy':(.43,.5,13),
               'Blue plumbago':(.74,.69,15),'Golden lantana':(.58,.51,14)}[v]
    part(0,0,0,.06,h*.55,.06,BARK,'round')
    blob(0,h*.42,0,r*1.51,h*.79,r*1.51,GREEN[0])
    for i in range(count):
        a=i*2.4
        t=math.sqrt(i/count)
        x,y,z=radial(a,t*r,h*(1-.46*t*t+.07*math.cos(3*a)))
        stem((0,.05,0),(x,y,z),.009,GREEN[0])
        blob(x*.86,y*.72,z*.86,r*.77,h*.46,r*.78,GREEN[1+i%2])
        for j in range(4):
            leaf((x,y*.81,z),j*90+i*37,62,.23 if h>1 else .155,.082,GREEN[1+(j+i)%3])
        if v=='Golden lantana':
            for j in range(6):
                b=j*math.tau/6
                blob(x+.038*math.cos(b),y,z+.038*math.sin(b),.055,.058,.055,blooms[v][j%2])
        else:
            blossom(x,y,z,blooms[v],.169 if v=='Hibiscus' else .109,a)
            if v=='Hibiscus':stem((x,y,z),(x+.033,y+.086,z),.009,'f4aa32')


def wildflowers(v,s):
    rng=random.Random(v)
    for i in range(wild[v][3]):
        a=i*2.4
        x,_,z=radial(a,.091*math.sqrt(i),0)
        h=wild[v][4]*rng.uniform(.69,1.09)
        tip=(x+.046*math.cos(a),h,z+.046*math.sin(a))
        stem((x,0,z),tip,.004,GREEN[1])
        for j in range(5):
            t=.07+j*.125
            leaf((x+(tip[0]-x)*t,h*t,z+(tip[2]-z)*t),j*141+i*37,65-j*6,
                 .12-j*.012,.034,GREEN[1+(j+i)%3])
        blossom(*tip,wild[v],.064 if v=='Buttercup' else .096,a)


asset('wildflowers','Wild flowers','landscaping/flowerbeds',TAGS+'wildflower wildflowers flowers cluster unpotted soil',
      wildflowers,variants=tuple(wild))
asset('resort_tree','Resort tree','landscaping/trees',TAGS+'tree tropical evergreen',
      resort_tree,variants=('Date palm','Olive','Jacaranda','Umbrella pine','Norfolk pine')+extra_trees)
asset('flowering_shrub','Flowering bush','landscaping/shrubs',TAGS+'bush shrub flowers flowering',
      flowering,variants=tuple(flowers)+tuple(blooms))
asset('garden_roses','Roses · 1 m square','landscaping/flowerbeds',TAGS+'flower rose soil borderless red',roses)
