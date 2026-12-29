"""Hand tools and the opening toolbox. Original work for Wayward and forks.

Tools are drawn in the hand: handle along +Y, working side towards +Z. Kits lie
flat on a surface. The same drawing fills the toolbox."""
import math
from kit_recipe import asset, part, parts, place, turned

TAGS='tools toolbox workshop maintenance repair '
STEEL='a3aba8'; DARK='384347'; RED='c8443a'; BLUE='2f6f9f'; YELLOW='efb52f'; ASH='d2a468'; IRON='6d787b'; CREAM='f3ead0'
FLAT=((0,0,1),(-1,0,0),(0,-1,0))            # hand X down, Y to -Z, Z to +X


def rod(y0,y1,w,d,c,x=0,z=0,shape='round',rough=.6):
    part(x,y0,z,w,y1-y0,d,c,shape);parts[-1].append(rough)

def bar(a,b,w,t,c,shape='box',rough=.45):
    """A bar in the YZ plane from a to b, width w across, thickness t in X."""
    dy,dz=b[0]-a[0],b[1]-a[1];n=math.hypot(dy,dz)
    parts.append([shape,c,0,round((a[0]+b[0])/2,5),round((a[1]+b[1])/2,5),t,round(n,5),w,0,rough,0,round(math.degrees(math.atan2(dz,dy)),3)])

def hammer(v='Default',s='Default'):
    rod(.0,.13,.030,.034,RED,rough=.9);rod(.010,.022,.032,.036,DARK,rough=.9);rod(.118,.13,.032,.036,DARK,rough=.9)
    rod(.12,.315,.020,.026,ASH)
    rod(.285,.325,.028,.030,STEEL,shape='box',rough=.4)
    bar((.306,.012),(.306,.052),.020,.020,STEEL,'round');bar((.306,.046),(.306,.066),.029,.029,STEEL,'round')
    for x in(-.0065,.0065):
        for a,b,w in(((.310,-.010),(.308,-.036),.017),((.309,-.033),(.298,-.058),.012),((.299,-.056),(.284,-.072),.007)):
            bar(a,b,w,.009,STEEL);parts[-1][2]=x

def screwdriver(v='Slotted',s='Default'):
    c=RED if v=='Slotted' else BLUE
    rod(0,.012,.026,.026,c);rod(.010,.088,.031,.031,c,shape='round');rod(.086,.104,.022,.022,c);rod(.100,.108,.026,.026,DARK)
    for i in range(6):
        a=i*math.pi/3;rod(.018,.080,.004,.004,CREAM if i%2 else DARK,.0148*math.cos(a),.0148*math.sin(a))
    rod(.105,.205,.0065,.0065,STEEL,rough=.35)
    if v=='Slotted':rod(.200,.215,.0085,.002,STEEL,shape='box')
    else:
        rod(.203,.211,.0062,.002,DARK,shape='box');rod(.203,.211,.002,.0062,DARK,shape='box')

def pliers(v='Default',s='Closed'):
    a=5 if s=='Closed' else 15
    for side in(-1,1):
        first=len(parts)
        bar((0,0),(.050,.002),.015,.013,BLUE,'padded',.85);bar((.045,.003),(.090,-.006),.014,.013,BLUE,'padded',.85)
        for row in parts[first:]:row[4]+=.016
        bar((.082,.012),(.108,.000),.012,.009,IRON);bar((.104,-.001),(.126,-.0065),.013,.009,IRON);bar((.122,-.0065),(.160,-.0045),.0075,.009,IRON)
        # Mirror the second half, then swing each about the pivot.
        if side<0:
            for row in parts[first:]:row[4]*=-1;row[11]*=-1
        place(first,(0,-.108,0));place(first,(.0028*side,.108,0),turned((a-5)*side))
    parts.append(['round',STEEL,0,.108,0,.020,.022,.020,90,.35,90,0])

def saw(v='Default',s='Default'):
    # Pistol grip: the blade runs out ahead of the knuckles with its teeth down.
    for a,b,w in(((-.052,-.006),(.045,.004),.030),((.040,-.004),(.056,.050),.028),((-.050,-.010),(-.040,.048),.026),((-.046,.040),(.052,.052),.026)):
        bar(a,b,w,.024,ASH,'padded',.6)
    for y in(-.022,.034):parts.append(['round','cba667',0,y,.052,.013,.027,.013,90,.4,90,0])
    n=14
    for i in range(n):
        z0,z1=.045+i*.0225,.045+(i+1)*.0225;h=.095-.055*(i+.5)/n;top=.050-.001*i
        parts.append(['box',STEEL,0,round(top-h/2,5),(z0+z1)/2,.0022,round(h,5),z1-z0+.001,0,.35,0,0])
        for k in range(2):
            parts.append(['box','c9d0ce',0,round(top-h,5),round(z0+.0056+k*.0112,5),.0021,.0068,.0068,0,.35,0,45])

def knife(v='Yellow',s='Blade in'):
    c=YELLOW if v=='Yellow' else IRON
    bar((0,-.004),(.075,.001),.031,.017,c,'padded',.7);bar((.068,.001),(.142,.004),.026,.015,c,'padded',.7)
    bar((.020,-.001),(.070,.002),.018,.0195,DARK,'padded',.9)
    bar((.138,.004),(.150,.004),.017,.010,STEEL)
    slide=.085 if s=='Blade in' else .112
    part(0,slide,-.0125,.008,.016,.006,DARK,'padded')
    if s=='Blade out':
        bar((.148,.005),(.168,.005),.015,.0016,'c9d0ce',rough=.25);bar((.166,.0015),(.178,-.0015),.009,.0015,'c9d0ce',rough=.25)
    else:bar((.146,.004),(.151,.004),.010,.0016,'c9d0ce')

def spanner(v='Default',s='Default'):
    bar((0,0),(.104,0),.015,.0075,STEEL,'padded',.35);bar((.012,0),(.085,0),.007,.0085,IRON)
    parts.append(['round',STEEL,0,.004,0,.020,.0078,.020,90,.35,90,0]);parts.append(['round',DARK,0,.004,0,.009,.0084,.009,90,.6,90,0])
    parts.append(['round',STEEL,0,.116,.002,.036,.0095,.036,90,.35,90,0])
    bar((.118,-.012),(.150,-.006),.010,.0095,STEEL);bar((.122,.016),(.143,.021),.009,.0088,STEEL)
    parts.append(['round',DARK,0,.111,.014,.010,.0115,.010,0,.5,0,90])

def tape(v='Default',s='Default'):
    part(0,-.030,.0,.030,.060,.062,YELLOW,'padded')
    parts.append(['round',DARK,0,0,0,.040,.032,.040,90,.6,90,0]);parts.append(['round',CREAM,0,0,0,.026,.0335,.026,90,.7,90,0])
    part(0,.027,.006,.018,.006,.028,DARK,'padded')
    end=.033 if s=='Default' else .420
    if s!='Default':
        part(0,-.0275,.031+(end-.031)/2,.019,.0012,end-.031,'f6d64c')
        for i in range(18):part(0,-.0263,.045+i*.0205,.019 if i%5==0 else .009,.0003,.0014,'2a2f31','box')
    part(0,-.034,end,.020,.009,.002,STEEL)

def level(v='Default',s='Default'):
    bar((-.20,0),(.20,0),.044,.019,YELLOW,rough=.6)
    for y in(-.202,.202):part(0,y-.005,0,.022,.010,.047,DARK)
    for z in(-.0215,.0215):part(0,-.195,z,.0195,.39,.002,STEEL)
    for y in(-.150,0,.150):
        part(0,y-.021,0,.0215,.042,.026,DARK,'padded')
        rod(y-.015,y+.015,.0235,.011,'c8e25a',rough=.2);rod(y-.004,y+.004,.0242,.009,'effad0',rough=.2)

DRAW=dict(claw_hammer=hammer,screwdriver=screwdriver,pliers=pliers,hand_saw=saw,utility_knife=knife,adjustable_spanner=spanner,tape_measure=tape,spirit_level=level)
GRIP=dict(claw_hammer=.055,screwdriver=.055,pliers=.050,hand_saw=0,utility_knife=.045,adjustable_spanner=.045,tape_measure=0,spirit_level=0)
UPRIGHT={'tape_measure','spirit_level'}

def corners(row):
    y,t,p=(math.radians(v) for v in(row[8],row[10] if len(row)>10 else 0,row[11] if len(row)>11 else 0))
    # Only the height matters here.
    return abs(math.sin(t))*row[5]/2+abs(math.cos(t)*math.cos(p))*row[6]/2+abs(math.cos(t)*math.sin(p))*row[7]/2

def lay(key,v,s,at=(0,0,0),yaw=0,edge=None):
    """Lay a tool down with its lowest point at the given height."""
    first=len(parts);DRAW[key](v,s)
    if edge is None:edge=key in UPRIGHT
    if key=='tape_measure':rest=((1,0,0),(0,1,0),(0,0,1))
    elif edge and key=='spirit_level':rest=((1,0,0),(0,0,1),(0,-1,0))    # on its long edge
    elif edge:rest=((1,0,0),(0,1,0),(0,0,1))
    else:rest=FLAT
    a=turned(0,yaw);rest=[[sum(a[i][k]*rest[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    place(first,(0,0,0),rest);low=min(r[3]-corners(r) for r in parts[first:])
    for r in parts[first:]:r[2]=round(r[2]+at[0],5);r[3]=round(r[3]+at[1]-low,5);r[4]=round(r[4]+at[2],5)
    return (at[0],at[1]-low,at[2]),rest

def euler(m):
    x=math.asin(max(-1,min(1,-m[1][2])))
    if abs(m[1][2])<.9999:y,z=math.atan2(m[0][2],m[2][2]),math.atan2(m[1][0],m[1][1])
    else:y,z=math.atan2(-m[2][0],m[0][0]),0
    return [round(math.degrees(v),2) for v in(x,y,z)]

def grip(key,at,m,extra=0):
    """The palm on a tool that has been laid down."""
    h=GRIP[key]
    # These point along the forearm. The others stand out of the thumb side of the fist.
    if key in('screwdriver','pliers'):
        m=[[row[0],-row[2],row[1]] for row in m];h=-h
        return [round(-m[i][2]*h+at[i],4) for i in range(3)]+euler(m)
    return [round(m[i][1]*h+at[i],4) for i in range(3)]+euler(m)

BOX=(.47,.23);RIM=.19;TRAY=.112;HINGE=(0,.19,-.112);SWING=-105
#            x, z of the tool's own origin, yaw. The handle runs along -Z when laid flat.
STOW=dict(hand_saw=(-.165,-.084,90),spirit_level=(0,-.048,90),claw_hammer=(.125,.037,90),pliers=(.140,.002,90),utility_knife=(-.020,.004,90),
    screwdriver=(.045,.085,90),adjustable_spanner=(.205,.087,90),tape_measure=(.182,.040,90))
INSIDE={}

def toolbox(v,s):
    c,lid=('ab543f','bf694c') if v=='Default' else ('2f6f9f','4186b8')
    w,d=BOX
    part(0,0,0,w,.014,d,c)
    for z in(-1,1):part(0,.012,z*(d/2-.004),w,RIM-.012,.008,c)
    for x in(-1,1):part(x*(w/2-.004),.012,0,.008,RIM-.012,d-.012,c)
    for z in(-1,1):part(0,RIM-.010,z*(d/2-.002),w+.004,.010,.008,lid,'padded')
    for y in(.030,.150):part(0,y,d/2,w-.02,.006,.003,lid)
    for x in(-.16,.16):part(x,.140,d/2+.003,.030,.030,.006,STEEL)
    part(0,TRAY-.012,0,w-.018,.012,d-.018,DARK)
    first=len(parts)
    t=.008;y=RIM+.001;h=.054;L,D=w+.006,d+.006
    part(0,y+h-t,0,L,t,D,lid,'padded')
    for z in(-1,1):part(0,y,z*(D/2-t/2),L,h-.003,t,lid)
    for x in(-1,1):part(x*(L/2-t/2),y,0,t,h-.003,D-2*t,lid)
    for x in(-.105,.105):part(x,y+h-.002,0,.021,.040,.027,DARK)
    part(0,y+h+.036,0,.23,.023,.028,DARK,'padded')
    for x in(-.16,.16):part(x,y-.018,D/2+.004,.026,.040,.007,STEEL)
    MOVES['lid']={'pivot':list(HINGE),'indices':list(range(first,len(parts)))}
    if s=='Open':
        place(first,[-h for h in HINGE]);place(first,HINGE,turned(SWING))
    for key,(x,z,yaw) in STOW.items():
        first=len(parts)
        var={'screwdriver':'Slotted','utility_knife':'Yellow'}.get(key,'Default');st={'pliers':'Closed','utility_knife':'Blade in'}.get(key,'Default')
        at,m=lay(key,var,st,(x,TRAY,z),yaw,edge=key in('hand_saw','spirit_level','tape_measure'))
        INSIDE[key]=grip(key,at,m)
        MOVES[key]={'pivot':[0,0,0],'indices':list(range(first,len(parts)))}
MOVES={}

def tool(key,title,tags,variants=('Default',),states=('Default',),uses=None):
    keep={}
    def make(v,s):
        parts.clear();at,m=lay(key,v,s);g=grip(key,at,m)
        keep.setdefault('g',g)
    asset(key,title,'props/tools',TAGS+tags,make,variants=variants,states=states,uses=uses and {v:uses for v in variants},grip=None)
    # The grip is only known once the tool has been laid down.
    parts.clear();make(variants[0],states[0])
    asset(key,title,'props/tools',TAGS+tags,make,variants=variants,states=states,uses=uses and {v:uses for v in variants},grip=keep['g'])

if __name__=='__main__':
    tool('claw_hammer','Claw hammer','hammer nail carpentry joinery',uses=[['use_hammer','Knock in a nail']])
    tool('screwdriver','Screwdriver','screw driver phillips flat',('Slotted','Cross head'),uses=[['use_screwdriver','Drive a screw']])
    tool('pliers','Combination pliers','pliers grips pincers wire',states=('Closed','Open'),uses=[['use_pliers','Grip and twist']])
    tool('hand_saw','Toolbox saw','saw handsaw wood cutting carpentry',uses=[['use_saw','Saw']])
    tool('utility_knife','Utility knife','stanley knife trimming box cutter blade',('Yellow','Grey'),('Blade in','Blade out'),uses=[['use_knife','Score and cut']])
    tool('adjustable_spanner','Adjustable spanner','spanner wrench nut bolt plumbing',uses=[['use_spanner','Tighten a nut']])
    tool('tape_measure','Tape measure','tape ruler measuring',states=('Default','Extended'),uses=[['use_tape','Measure up']])
    tool('spirit_level','Spirit level','level bubble measuring')
    parts.clear();toolbox('Default','Default')
    asset('tool_case','Steel toolbox','props/tools','indoor service-area '+TAGS+'hammer saw pliers screwdriver knife',toolbox,
          variants=('Default','Blue'),states=('Default','Open'),moving_parts=MOVES,interactive=True)
