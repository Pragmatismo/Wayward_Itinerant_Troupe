"""Ringmaster's whip, performing pedestal and jumping hoop.
Original work for Wayward and forks."""
import math
from kit_recipe import asset, part, parts, place, stem, thumbnail, turned

TAGS='circus carnival ringmaster tamer big-top '
RED='b3202c'; GOLD='f3b43a'; CREAM='f8f0dc'; TEAL='17706c'; BLACK='26242b'; BRASS='cba667'

def handle(grip):
    """In the hand: butt at the origin, thong leaving at +Y .26."""
    part(0,0,0,.030,.022,.030,BRASS,'ball')
    part(0,.014,0,.024,.150,.026,BLACK,'round');parts[-1].append(.8)
    for i in range(6):part(0,.026+i*.022,0,.0262,.006,.0282,grip,'round')
    part(0,.160,0,.030,.014,.030,BRASS,'round');part(0,.172,0,.017,.088,.017,BLACK,'round');part(0,.244,0,.020,.016,.020,BRASS,'round')

def coil():
    """Three loops lying in the hand beside the handle, tail hanging."""
    p=[(0,.258,0),(.012,.300,.015)]
    for i in range(16):
        a=math.pi*.5-i*math.tau/6;r=.122-.010*(i//6)
        p.append((.026+.014*(i//6)+.003*math.sin(i*2.),.150+r*1.12*math.sin(a),-.005+r*math.cos(a)))
    return [[round(v,4) for v in q] for q in p]

def whip(v,s):
    grip={'Scarlet':RED,'Tan':'b9743d','Midnight':'39405f'}[v];tint={'Scarlet':'3a2023','Tan':'8a5229','Midnight':'20232f'}[v]
    handle(grip)
    lash={'points':coil(),'radius':.0075,'tip':.0028,'start':[0,.258,0],'cracker':'f8f0dc' if v!='Scarlet' else 'f3b43a'}
    # Rest it on its side so a placed whip lies on the floor.
    parts.append(['lash',tint,0,.15,0,.06,.30,.28,0,.55,0,0,lash])

def pedestal(v,s):
    a,b={'Scarlet':(RED,CREAM),'Teal':(TEAL,GOLD),'Midnight':('2d355c','e6e3f2')}[v];h={'Low':.42,'Tall':.72}[s]
    n=16
    part(0,0,0,.98,.05,.98,GOLD,'round');part(0,h-.06,0,.80,.06,.80,GOLD,'round');part(0,h-.004,0,.72,.008,.72,a,'round');parts[-1].append(.95)
    for i in range(n):
        t=i*math.tau/n;lo,up=.455,.368;y=h-.11;tilt=math.degrees(math.atan2(lo-up,y))
        first=len(parts);part(0,-y/2,0,.166,math.hypot(y,lo-up),.018,a if i%2 else b);place(first,(0,.05+y/2,(lo+up)/2),turned(-tilt))
        place(first,(0,0,0),turned(0,math.degrees(t)))
        first=len(parts);part(0,-.026,0,.052,.052,.014,GOLD,'ball');place(first,(0,h-.032,.402),turned(0,0));place(first,(0,0,0),turned(0,math.degrees(t)))
    for i in range(5):
        first=len(parts)
        for k in range(5):
            q=k*math.tau/5;f=len(parts);part(0,0,0,.030,.075,.006,GOLD,'cone');place(f,(0,0,0),turned(0,0,math.degrees(q)))
        place(first,(0,h*.52,(.455+.368)/2+.022),turned(-9));place(first,(0,0,0),turned(0,i*72))

def hoop(v,s):
    c,d={'Star':(RED,GOLD),'Stripes':(TEAL,CREAM)}[v];y=1.12;r=.46;n=24
    part(0,0,0,.62,.05,.46,BLACK,'padded');part(0,.05,0,.44,.05,.32,GOLD,'padded');stem((0,.09,0),(0,y-r-.02,0),.030,GOLD)
    part(0,y-r-.09,0,.09,.05,.09,BLACK,'padded')
    for i in range(n):
        a,b=i*math.tau/n,(i+1)*math.tau/n
        stem((r*math.cos(a),y+r*math.sin(a),0),(r*math.cos(b),y+r*math.sin(b),0),.030,c if (i//2)%2 else CREAM if v=='Star' else GOLD)
    if s=='Papered':
        first=len(parts);part(0,-.002,0,.90,.004,.90,CREAM,'round');parts[-1].append(.95);place(first,(0,y,0),turned(90))
        if v=='Star':
            for k in range(5):
                for z in(-.004,.004):f=len(parts);part(0,0,0,.20,.36,.003,GOLD,'cone');place(f,(0,y,z),turned(0,0,k*72))
            for z in(-1,1):f=len(parts);part(0,-.002,0,.22,.004,.22,GOLD,'round');place(f,(0,y,z*.005),turned(90))
        else:
            for k in(.74,.50,.26):
                for z in(-1,1):f=len(parts);part(0,-.001,0,.90*k,.003,.90*k,TEAL if k!=.50 else CREAM,'round');place(f,(0,y,z*(.006-.004*k)),turned(90))

def icon_whip(v):
    parts.clear();whip(v,'Default');l=parts.pop();q=l[12]['points']
    for a,b in zip(q,q[1:]):stem(a,b,.010,l[1])
    return thumbnail(parts)
if __name__=='__main__':
    W=('Scarlet','Tan','Midnight')
    asset('ringmaster_whip',"Ringmaster's whip",'props/circus',TAGS+'whip lash crack show',whip,variants=W,icon={v:icon_whip(v) for v in W},grip=[0,.085,0,0,0,0],
          uses={v:[['whip_crack','Crack the whip'],['whip_twirl','Twirl and crack'],['whip_bow','Take a bow']] for v in W})
    asset('circus_pedestal','Performing pedestal','equipment/circus',TAGS+'podium stand drum tub stool',pedestal,variants=('Scarlet','Teal','Midnight'),states=('Low','Tall'))
    asset('circus_hoop','Jumping hoop','equipment/circus',TAGS+'ring hoop jump paper',hoop,variants=('Star','Stripes'),states=('Open','Papered'))
