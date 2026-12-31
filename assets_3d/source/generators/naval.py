"""What a well-dressed harbour wears: medals, neckerchiefs, an anchor on a chain, an eye patch,
a spyglass, and a ship in a bottle to bring as a present. Original work for Wayward and forks."""
import math
from kit_recipe import asset, part, parts, place, stem, turned

GOLD='d9ac3f';BRASS='c79a4b';NAVY='22335f';RED='b3303a';CREAM='f4eedd';DARK='1d1f27'
def ball(x,y,z,w,h,d,c,yaw=0,shape='ball'):part(x,y-h/2,z,w,h,d,c,shape,yaw)

def medals(v,s):
    rows={'Three':[(NAVY,CREAM,GOLD),(RED,'e8b84a','cfd4d8'),('2f7a5c',CREAM,BRASS)],'One':[(RED,CREAM,GOLD)]}[v];n=len(rows)
    part(0,.030,0,.021*n+.004,.007,.007,GOLD,'padded')
    for i,(a,b,m) in enumerate(rows):
        x=(i-(n-1)/2)*.021
        part(x,.004,0,.017,.028,.003,a);part(x,.004,.0006,.005,.028,.003,b)
        f=len(parts);part(0,-.002,0,.021,.004,.021,m,'round');part(0,.002,0,.013,.0015,.013,b if m!=GOLD else 'f0cf73','round');place(f,(x,-.008,.002),turned(90))
        for k in range(5):
            t=k*math.tau/5+math.pi/2;ball(x+.0105*math.cos(t),-.008+.0105*math.sin(t),.003,.007,.007,.004,m)

def kerchief(v,s):
    c,d={'Navy':(NAVY,'16223f'),'Red spotted':(RED,'8c222b'),'Black silk':('24252c','121318')}[v];n=20
    for i in range(n):
        a,b=i*math.tau/n,(i+1)*math.tau/n;stem((.060*math.sin(a),.008,.060*math.cos(a)),(.060*math.sin(b),.008,.060*math.cos(b)),.0105 if i%2 else .0095,c)
    # The square behind, folded to a point.
    for i in range(5):part(0,.003+.0018*i,-.072-.013*i,.094-.018*i,.004,.016,d if i==4 else c,'padded')
    ball(0,.010,.068,.022,.020,.020,d)
    for q in(-1,1):
        f=len(parts);part(0,-.002,.030,.019,.004,.052,c,'padded');part(0,-.002,.055,.026,.004,.016,c,'padded');place(f,(q*.004,.006,.068),turned(10,q*20))
    if v=='Red spotted':
        for i in range(9):a=i*math.tau/9;ball(.066*math.sin(a),.015,.066*math.cos(a),.006,.006,.006,CREAM)

def pendant(v,s):
    m={'Gold':GOLD,'Silver':'cfd4d8'}[v];n=26
    for i in range(n):a=i*math.tau/n;ball(.060*math.sin(a),.004,.062*math.cos(a),.0085,.0055,.0055,m,math.degrees(a))
    z=.070
    for i in range(8):a,b=i*math.tau/8,(i+1)*math.tau/8;stem((.005*math.cos(a),.004,z+.005*math.sin(a)),(.005*math.cos(b),.004,z+.005*math.sin(b)),.0014,m)
    stem((0,.004,z+.005),(0,.004,z+.042),.0032,m);stem((-.013,.004,z+.013),(.013,.004,z+.013),.0024,m)
    pts=[(.024*math.sin(t),.004,z+.020+.024*math.cos(t)) for t in [math.radians(-84+i*21) for i in range(9)]]
    for p,q in zip(pts,pts[1:]):stem(p,q,.0030,m)
    for q in(-1,1):f=len(parts);part(0,-.002,0,.011,.004,.011,m,'cone');place(f,(q*.025,.006,z+.019),turned(0,0,0))

def patch(v,s):
    part(0,0,0,.034,.004,.030,DARK,'round');part(0,.003,0,.026,.002,.022,'2b2e38','round')
    for q in(-1,1):
        pts=[(q*(.015+.007*i),.003,.010*math.sin(i*.55)+.004) for i in range(9)]
        for p,r in zip(pts,pts[1:]):stem(p,r,.0014,DARK)

def spyglass(v,s):
    c={'Brass and leather':'6e4426','Brass and navy':NAVY}[v];first=len(parts)
    for y,h,w,k in((0,.010,.046,GOLD),(.010,.092,.043,c),(.102,.010,.045,GOLD),(.112,.060,.034,BRASS),(.172,.006,.036,GOLD),(.178,.052,.026,BRASS),(.230,.007,.028,GOLD),(.237,.012,.023,DARK)):part(0,y,0,w,h,w,k,'round')
    part(0,-.0008,0,.036,.002,.036,'cfe4ee','round')
    for y in(.028,.052,.076):part(0,y,0,.0445,.002,.0445,GOLD,'round')
    place(first,(0,.023,-.12),turned(90))

def bottle(v,s):
    first=len(parts)
    # The glass is only its edges, so what is inside shows.
    for y in(.004,.060,.118):
        n=18
        for i in range(n):a,b=i*math.tau/n,(i+1)*math.tau/n;stem((.048*math.cos(a),y,.048*math.sin(a)),(.048*math.cos(b),y,.048*math.sin(b)),.0016,'a9d3c5')
    for i in range(8):
        a=i*math.tau/8+.2;x,z=math.cos(a),math.sin(a)
        stem((.048*x,.004,.048*z),(.048*x,.118,.048*z),.0010,'a9d3c5');stem((.048*x,.118,.048*z),(.017*x,.152,.017*z),.0012,'a9d3c5')
    part(0,.150,0,.036,.034,.036,'8fc4b4','round');part(0,.184,0,.026,.020,.026,'b98a52','round')
    place(first,(0,.050,-.09),turned(90))
    part(0,.004,-.030,.080,.018,.104,'2f7fa0','ball');part(0,.010,-.030,.070,.014,.092,'4f9fbc','ball')
    # One small ship, bound for the cork.
    for i in range(5):t=(i-2)/2;part(0,.020,-.030+t*.026,.020*(1-.45*t*t),.011,.014,'6e4426','padded')
    part(0,.030,-.030,.016,.002,.050,'d9b77c','padded')
    for z,h in((-.046,.034),(-.028,.040),(-.010,.032)):
        stem((0,.030,z),(0,.030+h,z),.0011,'6e4426')
        for k in(.35,.72):part(0,.030+h*k-.007,z+.002,.030*(1.15-k*.5),.013,.0026,CREAM,'padded')
    ball(0,.075,-.028,.007,.004,.002,RED)

if __name__=='__main__':
    C='props/clothing';P='props/personal';N='sea naval sailor harbour '
    asset('medals','Medals',C,N+'medal ribbon admiral accessory valuable',medals,variants=('Three','One'))
    asset('neckerchief','Neckerchief',C,N+'scarf neck cotton silk accessory clothing',kerchief,variants=('Navy','Red spotted','Black silk'))
    asset('anchor_pendant','Anchor on a chain',C,N+'necklace jewellery anchor accessory valuable',pendant,variants=('Gold','Silver'))
    asset('eye_patch','Eye patch',C,N+'pirate eye accessory',patch)
    asset('spyglass','Spyglass',P,N+'telescope brass valuable',spyglass,variants=('Brass and leather','Brass and navy'))
    asset('ship_in_bottle','Ship in a bottle',P,N+'souvenir ornament gift ship glass',bottle)
