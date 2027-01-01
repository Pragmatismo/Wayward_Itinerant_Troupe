"""What was worth having in 1988: somebody else's hair, shoulders that come off, a telephone with its own
battery, a case with a sandwich in it, and the last reel. And the desk where the announcements are made."""
import math
import random
from PIL import Image,ImageDraw
from kit_recipe import asset,part,parts,place,stem,turned
from harbour_houses import shade
from mall import extra,Sheet,box,drum,ball,ring,picture,fitted,centred,titan,tilted,BRASS,STEEL,DARK,WHITE,CREAM,CORAL,TEAL,PEACH,WOOD
from signs import plain,script

def wig(v,s):
    """0 is where the head would come up to. Hollow, in theory."""
    c={'Big perm':'d9a24a','Blue rinse':'a9bfdc','Blow-dry':'2b2130','Mullet':'8a5a30'}[v];rng=random.Random(len(v));cs=(c,shade(c,1.12),shade(c,.88))
    if v in('Big perm','Blue rinse'):
        R,n=(.155,62) if v=='Big perm' else (.125,46)
        for i in range(n):
            a=i*2.4;y=1-1.42*(i+.5)/n;r=math.sqrt(max(0,1-y*y));x,z=R*r*math.sin(a),R*r*math.cos(a)
            if z>R*.55 and y<.30:continue
            part(x,.11+R*.92*y-.035,z,.085,.080,.085,cs[i%3],'ball')
    else:
        part(0,.02,-.01,.235,.20,.25,c,'ball')
        for i in range(11):a=math.radians(-95+19*i);k=len(parts);part(0,0,0,.055,.15,.05,cs[i%3],'ball');place(k,(.115*math.sin(a),.16,.02+.10*math.cos(a)),turned(-52 if v=='Blow-dry' else -30,math.degrees(a)))
        for i in range(9 if v=='Mullet' else 6):x=(i-(4 if v=='Mullet' else 2.5))*.026;k=len(parts);part(0,-.20 if v=='Mullet' else -.09,0,.036,.24 if v=='Mullet' else .13,.034,cs[i%3],'ball');place(k,(x,.10,-.105),turned(8))
def pads(v,s):
    """A pair, on a strap. They went in by the lorryload."""
    c={'Coral':CORAL,'Grey pinstripe':'6b7078','Gold':'d8b04a'}[v]
    for q in (-1,1):
        k=len(parts);part(0,0,0,.20,.055,.17,c,'padded');part(.0,.045,0,.15,.035,.13,shade(c,1.1),'padded')
        if v!='Coral':
            for i in range(6):box(-.08+i*.032,.072,0,.004,.010,.13,shade(c,1.45))
        for i in range(7):ball(.10,-.015,-.07+i*.023,.012,.05,.012,BRASS) if v=='Gold' else None
        place(k,(q*.17,.04,0),turned(0,0 if q>0 else 180,-10))
    box(0,.035,-.03,.20,.012,.035,shade(c,.7))
def brick(v,s):
    box(0,0,0,.060,.215,.085,'d9d2c2');box(0,.01,.0435,.050,.10,.004,DARK)
    for i in range(4):
        for j in range(3):box(-.015+j*.015,.018+i*.021,.047,.010,.012,.004,'f2eee2')
    box(0,.135,.0435,.042,.028,.003,'5f8a4a');drum(0,.175,.040,.030,.004,DARK) if False else box(0,.180,.0435,.036,.018,.003,DARK)
    stem((.020,.21,-.025),(.020,.36,-.025),.0065,DARK);ball(.020,.36,-.025,.016,.02,.016,DARK);box(0,0,-.048,.056,.17,.020,DARK)
def case(v,s):
    c={'Burgundy':'6b2430','Black':'2a2a2e'}[v];part(0,0,0,.42,.29,.10,c,'padded');box(0,.0,.0,.426,.29,.012,BRASS)
    for q in (-1,1):box(q*.13,.215,.052,.045,.035,.008,BRASS);stem((q*.055,.285,0),(q*.055,.325,0),.008,BRASS)
    stem((-.055,.325,0),(.055,.325,0),.011,DARK);box(0,.13,.052,.07,.025,.004,BRASS)
REEL=Sheet(256,256)
def reel_art():
    im=Image.new('RGBA',(200,60),'#f4efe2');d=ImageDraw.Draw(im);centred(d,100,20,'REEL SIX',titan(24),'#7a2436');centred(d,100,46,'(he did it)',plain(17),'#2c2c30');REEL.add('six',im)
def reel(v,s):
    """Lying flat, and sixteen inches across."""
    drum(0,0,0,.40,.006,STEEL);drum(0,.006,0,.33,.030,'2b2226');drum(0,.036,0,.40,.006,STEEL)
    for y in (-.0015,.0415):
        for i in range(5):a=math.tau*i/5;drum(.115*math.cos(a),y,.115*math.sin(a),.105,.002,'2b2226')
        drum(0,y,0,.07,.003,DARK)
    k=len(parts);parts.append(['print','ffffff',0,.0445,.0,.11,.033,.001,0,.7,0,-90,'atlas',REEL.at['six']]);del k
DESK=Sheet(512,160)
def desk_art():
    im=Image.new('RGB',(508,110),'#3d8f93');d=ImageDraw.Draw(im);d.rectangle((6,6,501,103),outline='#ffd27a',width=4);centred(d,254,42,'INFORMATION',titan(44),'#fff6e2');centred(d,254,84,'We have some',script(30),'#ffd27a');DESK.add('info',im)
def desk(v,s):
    """Somebody has gone for a cup of tea and left it switched on."""
    for q in (-1,1):box(q*.62,0,.10,.06,.95,.74,CREAM)
    box(0,0,.42,1.30,.95,.06,PEACH);box(0,.95,.10,1.42,.05,.86,WOOD);picture(0,.38,.456,1.16,.25,DESK.at['info']);box(0,.10,.455,1.30,.03,.02,BRASS);box(0,.86,.455,1.30,.03,.02,BRASS)
    for i in range(3):box(-.46+i*.11,1.0,.30,.09,.004+.006*i,.13,(CORAL,WHITE,TEAL)[i])
    part(.46,1.0,.30,.09,.10,.09,WHITE,'round');drum(.46,1.09,.30,.07,.004,'7a5236')
    f=len(parts)
    box(0,1.0,.16,.20,.05,.16,'4a4f58');box(.05,1.05,.19,.04,.012,.04,CORAL);drum(-.05,1.05,.15,.035,.02,DARK)
    stem((-.05,1.06,.15),(-.06,1.24,.17),.008,STEEL);stem((-.06,1.24,.17),(-.02,1.34,.24),.008,STEEL);ball(-.015,1.32,.255,.05,.05,.07,DARK)
    for row in parts[f:]:
        while len(row)<12:row.append(.76 if len(row)==9 else 0)
        row[12:]=['bell']
if __name__=='__main__':
    reel_art();desk_art();P='props/personal';C='props/clothing'
    asset('wig','Wig',C,'hair wig perm headwear salon',wig,variants=('Big perm','Blue rinse','Blow-dry','Mullet'))
    asset('shoulder_pads','Shoulder pads',C,'clothes accessory shoulder pads',pads,variants=('Coral','Grey pinstripe','Gold'))
    asset('brick_phone','Portable telephone',P,'electronics telephone mobile brick',brick)
    asset('briefcase','Briefcase',P,'accessory bag case office',case,variants=('Burgundy','Black'))
    asset('film_reel','The last reel',P,'film reel cinema movie valuable',reel,texture=REEL.code(True))
    asset('info_desk','Information desk','equipment/mall','indoor mall information desk microphone tannoy announcement',desk,texture=DESK.code(True));extra('info_desk','equipment/mall',tannoy=True)
