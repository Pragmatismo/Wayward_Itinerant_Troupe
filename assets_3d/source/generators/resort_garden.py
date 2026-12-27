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



# --- Variations. Lighter than the first set, because people plant these by the dozen.
def petals(x,y,z,d,c,n=5,face=0):
    """A flower as one flat star and an eye. Reads from the isometric camera."""
    dark,light=c
    part(x,y,z,d,d*.34,d,dark,'crown',face)
    part(x,y+d*.24,z,d*.46,d*.24,d*.46,light,'crown')


def palm(h,lean,leaves,spread,at=(0,0),turn=0,seed=1,nuts=None):
    """A trunk that curves towards `turn` degrees and a head of arching fronds."""
    rng=random.Random(seed)
    a=math.radians(turn)
    def spine(t):
        out=lean*t*t
        return at[0]+out*math.cos(a),h*t,at[1]+out*math.sin(a)
    n=max(6,round(h/.42))
    for i in range(n):
        p,q=spine(i/n),spine((i+1)/n)
        stem(p,q,.135-.045*i/n,('8d6443','9c7350')[i%2])
    x,y,z=spine(1)
    for i in range(leaves):
        leaf((x,y-.04,z),i*137.5+turn,104-i*70/leaves,spread*(1-.25*i/leaves),.50,GREEN[(i+rng.randrange(2))%4])
    if nuts:
        for i in range(4):
            b=i*math.tau/4+.4
            part(x+.16*math.cos(b),y-.24,z+.16*math.sin(b),.19,.20,.19,nuts,'crown')


def canopy(trunk,spread,depth,clumps,leaves,bloom=None,seed=1,width=.13,flat=.62,each=3,twist=0.,bark=BARK,puff=.30):
    """Trunk, boughs and rounded clumps. `bloom` scatters colour over the crown."""
    rng=random.Random(seed)
    if twist:
        # An old trunk that has changed its mind a few times.
        last=(0,0,0)
        for i in range(1,5):
            t=i/4
            q=(twist*math.sin(t*5.2),trunk*t,twist*.8*math.sin(t*3.7+1)-twist*.8*math.sin(1))
            stem(last,q,width*(1.35-.45*t),bark)
            last=q
        top=last
    else:
        stem((0,0,0),(0,trunk,0),width,bark)
        top=(0,trunk,0)
    for i in range(clumps):
        a=i*2.4+seed
        reach=spread*math.sqrt((i+.2)/clumps)
        x,z=top[0]+reach*math.cos(a),top[2]+reach*math.sin(a)
        y=trunk+depth*(.35+.75*(1-(reach/spread)**2))+rng.uniform(-.06,.06)*depth
        if i%2==0:stem((top[0],trunk*.9,top[2]),(x*.8+top[0]*.2,y-.1*depth,z*.8+top[2]*.2),width*.42,bark)
        w=spread*rng.uniform(.78,.96)
        blob(x,y,z,w,w*flat,w*.94,leaves[i%2])
        blob(x+.05*w,y+w*flat*.2,z-.04*w,w*.78,w*flat*.78,w*.76,leaves[1+i%2])
        for j in range(each if bloom else 0):
            b=j*math.tau/each+i
            r=w*.37
            blob(x+r*math.cos(b),y+w*flat*rng.uniform(.24,.42),z+r*math.sin(b),spread*puff*1.2,spread*puff*.74,spread*puff*1.2,bloom[(i+j)%len(bloom)])


PINK=('e87ba6','f7b3cd','ffd3e2')
variations={
    # The same trees at other ages, heights and shapes.
    'Date palm · tall':lambda:palm(5.2,.25,15,2.05,seed=3,nuts='b96e28'),
    'Date palm · young':lambda:palm(1.15,0,13,1.35,seed=4),
    'Date palm · pair':lambda:(palm(3.7,.95,13,1.75,(-.22,0),180,5,'b96e28'),palm(2.6,.8,12,1.6,(.22,.05),12,6)),
    'Coconut palm · leaning':lambda:palm(4.4,1.75,14,2.1,(-.7,0),0,7,'6f7c35'),
    'Olive · old and twisted':lambda:canopy(1.5,1.25,.8,8,('5b6f50','7c9163','9fb179'),seed=2,width=.21,twist=.16,bark='84705c'),
    'Olive · young':lambda:canopy(.85,.62,.5,6,('5b6f50','7c9163','9fb179'),seed=3,width=.055),
    'Umbrella pine · young':lambda:canopy(1.5,1.0,.4,7,('28573a','3a6b3f','527a45'),seed=5,width=.09,flat=.42),
    'Umbrella pine · windswept':lambda:canopy(2.5,1.7,.45,9,('214c35','305e39','48713a'),seed=6,width=.16,flat=.36,twist=.22),
    'Norfolk pine · young':lambda:[(part(0,.0,0,.10,2.0,.10,BARK,'round') if i==0 else None,part(0,.30+i*.42,0,1.25-i*.24,.82,1.25-i*.24,('1e5047','276252','447a51')[i%3],'cone')) for i in range(5)],
    'Italian cypress · slim pair':lambda:[(part(x,0,0,.12,.9,.12,BARK,'round'),blob(x,1.35*h,0,.52,2.3*h,.52,'193f33'),blob(x+.03,2.0*h,.02,.40,2.2*h,.40,'2b5a3f'),part(x,2.5*h,0,.26,.85*h,.26,'346446','cone')) for x,h in ((-.32,1.05),(.34,.82))],
    'Jacaranda · young':lambda:canopy(1.35,.95,.6,7,('466b49','5d8050','77955c'),('71519a','9369be','b692da'),seed=8,width=.07,puff=.42),
    'Jacaranda · white':lambda:canopy(1.8,1.55,.85,9,('3f6a48','557a4d','729259'),('e9e4f4','fbf8ff','d9cfee'),seed=9,width=.14,puff=.40),
    'Royal poinciana · golden':lambda:canopy(2.3,1.85,.5,10,('3f6d3a','59853f','7aa04a'),('f2a81d','ffc93c','ffe07a'),seed=10,width=.16,flat=.36,puff=.32),
    'Orange tree':lambda:canopy(1.15,.80,.65,7,('2f5f37','44763c','63914a'),('f07f1f','ff9a33'),seed=11,width=.08,puff=.135,each=4),
    'Weeping willow · young':lambda:(canopy(1.5,.72,.5,5,('4c7a3c','6d9448','94ad55'),seed=12,width=.08),[leaf((.62*math.cos(i*.52),1.95-.1*(i%3),.62*math.sin(i*.52)),-math.degrees(i*.52),172,1.35+.2*(i%3),.26,('4c7a3c','86aa53','a3b758')[i%3]) for i in range(12)]),
    # Trees grown for their flowers.
    'Cherry blossom':lambda:canopy(1.45,1.35,.85,9,('d98fb0','efb0c8','f8cddb'),PINK,seed=13,width=.13,bark='5b4038',puff=.36),
    'Cherry blossom · weeping':lambda:(canopy(1.75,.85,.55,6,('d98fb0','efb0c8','f8cddb'),PINK,seed=14,width=.10,bark='5b4038',puff=.42),[leaf((.78*math.cos(i*.449),2.15-.09*(i%3),.78*math.sin(i*.449)),-math.degrees(i*.449),170,1.25+.22*(i%3),.24,PINK[i%3]) for i in range(14)]),
    'Magnolia':lambda:canopy(1.25,1.2,1.05,9,('2f5a3c','436f40','658a4d'),('fff3ec','ffd9e0','f3a9bd'),seed=15,width=.12,puff=.20,each=4),
    'Frangipani':lambda:canopy(1.0,1.05,.55,8,('39693d','518344','74a152'),('fffdf2','ffe08a','ffc4cf'),seed=16,width=.10,puff=.19,each=4,bark='a08d78'),
    'Golden shower':lambda:(canopy(1.75,1.2,.75,8,('437236','5f8b40','84a94e'),('ffd52e','ffe46b'),seed=17,width=.10,puff=.30),[leaf((.95*math.cos(i*.63),2.0,.95*math.sin(i*.63)),-math.degrees(i*.63),176,.72,.24,('ffd52e','f5bd1c')[i%2]) for i in range(10)]),
    'Crepe myrtle · coral':lambda:canopy(1.35,.95,.95,8,('3c6a41','55804a','759a58'),('e8526b','f77f86','ffa8a3'),seed=18,width=.075,twist=.07,bark='b69a80',puff=.34),
    'Bottlebrush':lambda:canopy(1.2,.88,.75,8,('466f45','5e8650','7f9f62'),('c81f35','e23c46'),seed=19,width=.08,puff=.17,each=5),
}


def tree_family(v,s):
    variations[v]() if v in variations else resort_tree(v,s)


# Height, half width, leaf greens, flower colours, flower size, flowers per clump.
more_blooms={
    'Azalea white':(.55,.46,('2c5a3a','3f7340','66904a'),('f4efe6','ffffff'),.12,5),
    'Azalea coral':(.55,.46,('2c5a3a','3f7340','66904a'),('f0674f','ffb39a'),.12,5),
    'Hydrangea white':(.88,.60,('2f6040','467a45','6d984f'),('dfe8d2','ffffff'),.24,2),
    'Hydrangea violet':(.88,.60,('2f6040','467a45','6d984f'),('7a5cc0','b9a2ea'),.24,2),
    'Bougainvillea magenta':(1.35,.80,('2b5b35','41763a','638f45'),('c81e7e','f04fa6'),.20,5),
    'Bougainvillea orange':(1.35,.80,('2b5b35','41763a','638f45'),('e8692a','ffa256'),.20,5),
    'Camellia red':(1.15,.58,('1f4d36','2f6340','4a7c48'),('b81f33','ffd66b'),.15,3),
    'Gardenia':(.80,.52,('1f4d36','2f6340','4a7c48'),('fbf6e6','f6e29a'),.14,3),
    'Fuchsia':(.95,.52,('38693f','4f8347','739f54'),('c4245f','6b3fa8'),.10,6),
    'Yellow broom':(1.05,.58,('5f8a3c','7ba046','9cb857'),('f7c81a','ffe45e'),.11,7),
    'Rose of Sharon':(1.45,.55,('386a3e','4d8046','6f9b52'),('8d6fc4','e8d9ff'),.17,3),
    'Lavender':(.55,.42,('6f8a72','87a084','a3b697'),('7359b0','a58bd6'),.07,0),
    'Bird of paradise':(1.15,.45,('2f6b45','43814c','639a55'),('ff8a1f','3b5bd0'),.15,0),
}


def bush(v,s):
    if v not in more_blooms:
        return flowering(v,s)
    h,r,green,colour,size,each=more_blooms[v]
    rng=random.Random(v)
    if v=='Lavender':
        for i in range(3):
            a=i*math.tau/3
            blob(.16*math.cos(a),h*.29,.16*math.sin(a),r*1.05,h*.58,r*1.05,green[i])
        for i in range(34):
            a=i*2.4
            q=r*.92*math.sqrt(i/34)
            x,z=q*math.cos(a),q*math.sin(a)
            y=h*(1.0-.32*(q/r)**2)*rng.uniform(.9,1.08)
            stem((x*.55,h*.35,z*.55),(x,y,z),.006,green[1])
            part(x,y-.05,z,.040,.15,.040,colour[i%2],'crown')
        return
    if v=='Bird of paradise':
        for i in range(16):
            a=i*137.5
            leaf((0,0,0),a,14+2.1*i,h*(.98-.022*i),.24,green[i%3])
        for i in range(7):
            a=i*2.4+.5
            tip=radial(a,.11+.045*i,h*(1.02-.055*i))
            stem((0,.05,0),tip,.011,green[1])
            deg=-math.degrees(a)
            leaf(tip,deg,74,.27,.075,'5f7a3a')
            for k in range(3):leaf((tip[0],tip[1]+.01,tip[2]),deg+(k-1)*16,24+k*13,.25,.085,colour[0])
            leaf((tip[0],tip[1]+.01,tip[2]),deg,58,.20,.045,colour[1])
        return
    part(0,0,0,.09,h*.4,.09,BARK,'round')
    blob(0,h*.44,0,r*1.6,h*.84,r*1.55,green[0])
    for i in range(9):
        a=i*2.4+rng.random()*.3
        q=r*.72*math.sqrt((i+.15)/9)
        x,z=q*math.cos(a),q*math.sin(a)
        y=h*(.80-.40*(q/r)**2)
        w=r*rng.uniform(.70,.88)
        blob(x,y,z,w,w*.76,w,green[1+i%2])
        for j in range(each):
            b=j*math.tau/each+i*.7
            up=rng.uniform(.10,.36)
            k=w*.50*math.sqrt(max(.1,1-(up/.42)**2))
            petals(x+k*math.cos(b),y+w*.76*up,z+k*math.sin(b),size*rng.uniform(1.08,1.36),colour,face=i*40)


if __name__=='__main__':
  asset('wildflowers','Wild flowers','landscaping/flowerbeds',TAGS+'wildflower wildflowers flowers cluster unpotted soil',
      wildflowers,variants=tuple(wild))
  asset('resort_tree','Resort tree','landscaping/trees',TAGS+'tree tropical evergreen palm blossom flowering young pine',
      tree_family,variants=('Date palm','Olive','Jacaranda','Umbrella pine','Norfolk pine')+extra_trees+tuple(variations))
  asset('flowering_shrub','Flowering bush','landscaping/shrubs',TAGS+'bush shrub flowers flowering',
      bush,variants=tuple(flowers)+tuple(blooms)+tuple(more_blooms))
  asset('garden_roses','Roses · 1 m square','landscaping/flowerbeds',TAGS+'flower rose soil borderless red',roses)
