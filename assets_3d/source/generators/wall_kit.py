"""Build original metre-scale Godot fixtures. Origin is bottom centre of the opening
or rear mounting plane. Positive Z faces the room. Sync with tools/build.py --sync.
"""
from pathlib import Path
root=Path(__file__).resolve().parents[2]/'library/architecture/wall_kit'
root.mkdir(parents=True,exist_ok=True)
parts=[]
palette=dict(oak='a67d53',bronze='94734b',cream='ebe1bb',ink='254853',mint='84aba0',glass='93c8cd',paper='efe1b9',coral='ca7655',sun='edbd66',pine='656f55')
def box(name,x,y,z,w,h,d,mat,angle=0):
    parts.append((name,x,y,z,w,h,d,mat,angle))
# The parts of a window that open: name -> hinge, how far it turns in degrees or slides, and the
# box it fills when shut. Positive X on the left hinge opens away from the room. The runtime reads these.
sashes={}
def sash(k,hinge,turn=(0,0,0),slide=(0,0,0),pane=None):sashes['Sash%d'%k]=(hinge,turn,slide,pane)
def light(k,x0,x1,y0,y1,mat,hang,z=0,bars=(),posts=(),swing=97,head=0):
    """One opening light between those edges. hang is L, R or T for the side its hinge is on, or up to slide."""
    name='Sash%d'%k;hx,hy={'L':(x0,0),'R':(x1,0),'T':(0,y1),'up':(0,0)}[hang];w,h,t=x1-x0,y1-y0,.046
    def part(what,x,y,w,h,d,m,dz=0):box(name+what,x-hx,y-hy,dz,w,h,d,m)
    cx,cy=(x0+x1)/2,(y0+y1)/2
    part('Glass',cx,cy,w-t*2+.01,h-t*2+.01,.01,'glass')
    for q in (-1,1):
        part('Stile',cx+q*(w-t)/2,cy,t,h,.052,mat)
        part('Rail',cx,cy+q*(h-t)/2,w-t*2,t,.052,mat)
    for y in bars:part('Bar',cx,y,w-t*2,.022,.04,mat)
    for x in posts:part('Post',x,cy,.022,h-t*2,.04,mat)
    if hang in 'LR':
        edge=x1-t/2 if hang=='L' else x0+t/2
        part('Catch',edge,cy-.06,.022,.10,.018,'bronze',.034);part('Handle',edge,cy-.10,.016,.018,.05,'brass',.052)
    elif hang=='T':part('Handle',cx,y0+t/2,.10,.018,.04,'brass',.044)
    else:
        for q in (-1,1):part('Lift',cx+q*w*.24,y0+t/2,.07,.018,.03,'brass',.040)
    turn={'L':(0,swing,0),'R':(0,-swing,0),'T':(82,0,0),'up':(0,0,0)}[hang]
    sash(k,(hx,hy,z),turn,(0,head-y1,0) if hang=='up' else (0,0,0),(cx-hx,cy-hy,w,h))
def save(name, hinge=None):
    lines=['[gd_scene format=3]','']
    for mat in sorted(set(p[-2] for p in parts)):
        rgb=[int(palette[mat][i:i+2],16)/255 for i in (0,2,4)]
        linear=[((c+.055)/1.055)**2.4 if c>.04045 else c/12.92 for c in rgb]
        lines+=['[sub_resource type="StandardMaterial3D" id="'+mat+'"]','albedo_color = Color('+', '.join(map(str,linear))+(', 0.24)' if mat=='glass' else ', 1)'),'roughness = '+('0.14' if mat=='glass' else '0.65')]
        if mat=='glass': lines+=['transparency = 1','cull_mode = 2']
        lines+=['']
    for i,(_,x,y,z,w,h,d,mat,angle) in enumerate(parts):
        lines += [f'[sub_resource type="BoxMesh" id="p{i}"]',f'material = SubResource("{mat}")',f'size = Vector3({w}, {h}, {d})','']
    lines += [f'[node name="{name}" type="Node3D"]','']
    if hinge is not None:
        lines += ['[node name="Leaf" type="Node3D" parent="."]',f'position = Vector3({hinge}, 0, 0)','']
    v=lambda q:'Vector3('+', '.join('%g'%n for n in q)+')'
    for key,(at,turn,slide,pane) in sashes.items():
        x,y,w,h=pane
        lines += [f'[node name="{key}" type="Node3D" parent="."]',f'position = {v(at)}',f'metadata/turn = {v(turn)}',f'metadata/slide = {v(slide)}',f'metadata/pane = Rect2({x:g}, {y:g}, {w:g}, {h:g})','']
    for i,(desc,x,y,z,w,h,d,mat,angle) in enumerate(parts):
        parent = 'Leaf' if desc.startswith('Leaf') else desc[:5] if desc[:5] in sashes else '.'
        lines += [f'[node name="{desc}{i}" type="MeshInstance3D" parent="{parent}"]',f'position = Vector3({x}, {y}, {z})',f'rotation = Vector3(0, 0, {angle})',f'mesh = SubResource("p{i}")','']
    (root/(name+'.tscn')).write_text('\n'.join(lines))
    parts.clear();sashes.clear()
palette.update(brass='cba667')
for name,mat,w,h,is_window in [('oak_passage','oak',1,2.17,False),('service_door','mint',1.08,2.2,False),('timber_casement','oak',1.24,1.04,True),('clerestory','cream',1.5,.52,True),('louvre_door','cream',.94,2.12,False),('sash_window','mint',.83,1.32,True)]:
    for sign in [-1,1]:
        box('Jamb',sign*(w/2-.0275),h/2,0,.055,h,.22,mat)
        for face in [-1,1]:box('Casing',sign*(w/2-.012),h/2,face*.117,.082,h,.018,mat)
    box('Lintel',0,h-.032,0,w-.11,.064,.22,mat)
    for face in [-1,1]:box('HeadTrim',0,h-.015,face*.117,w+.06,.072,.018,mat)
    if is_window:
        box('Sill',0,.028,0,w+.08,.056,.29,mat)
        x,low,high=w/2-.055,.056,h-.064
        if name=='sash_window':
            # The top half stays put and the bottom half slides up behind it.
            mid=.68
            box('Glass',0,(mid+high)/2,-.026,w-.11,high-mid,.008,'glass')
            for i in (-.25,.25):box('Mullion',w*i,(mid+high)/2,-.026,.03,high-mid,.036,mat)
            for y in (mid,.99):box('Crossbar',0,y,-.026,w-.11,.03,.045,mat)
            light(0,-x,x,low,mid+.02,mat,'up',z=.030,head=high,bars=(.36,),posts=(-w*.25,w*.25))
        elif name=='timber_casement':
            for k,(a,b,side) in enumerate(((-x,0,'L'),(0,x,'R'))):light(k,a,b,low,high,mat,side,bars=(h*.64,))
        else:light(0,-x,x,low,high,mat,'T',posts=(-w*.25,w*.25))
    else:
        span=w-.118
        height=h-.073
        box('LeafPanel',span/2,height/2+.006,0,span,height,.045,mat)
        if name=='louvre_door':
            for side in [-1,1]:
                for i in range(18):box('LeafSlat',span/2,.55+i*.066,side*.027,span-.14,.036,.022,'oak')
        elif name=='oak_passage':
            for level in [.53,1.57]:
                for side in [-1,1]:
                    box('LeafField',span/2,level,side*.025,span-.15,.80,.012,'oak')
                    for offset in [-.40,.40]:
                        box('LeafMoulding',span/2,level+offset,side*.033,span-.12,.025,.012,'bronze')
        else:
            for side in [-1,1]:
                box('LeafKickplate',span/2,.23,side*.024,span-.08,.36,.006,'bronze')
                box('LeafSign',span/2,1.53,side*.024,.2,.085,.004,'cream')
        for side in [-1,1]:
            box('LeafPlate',span-.082,1.01,side*.027,.05,.14,.008,'bronze')
            box('LeafLever',span-.109,1.03,side*.055,.11,.021,.061,'bronze')
    save(name,None if is_window else -w/2+.058)

box('Back',0,.35,.014,.9,.70,.028,'pine')
for sign in [-1,1]:box('Side',sign*.445,.35,.13,.03,.7,.26,'oak')
for h in [.019,.346,.681]:
    box('Shelf',0,h,.13,.86,.032,.26,'oak')
    box('Nosing',0,h,.261,.86,.038,.008,'bronze')
save('empty_bookshelf')
box('Mount',0,.32,.012,.46,.64,.024,'oak')
box('Paper',0,.32,.026,.43,.606,.003,'paper')
box('Sky',0,.357,.029,.364,.394,.002,'mint')
box('Sea',0,.235,.031,.364,.15,.002,'ink')
for row,w in enumerate([.048,.08,.096,.10,.096,.08,.048]):
    box('Sun',.083,.422+row*.012,.032,w,.013,.002,'sun')
for i in range(5):box('Surf',-.08+i*.026,.211-i*.008,.034,.14-i*.009,.004,.002,'cream')
for i,w in enumerate([.23,.14,.095]):box('Caption',0,.124-i*.015,.032,w,.005,.002,'ink')
save('seaside_print')

for key in ['mountain_print','jazz_print']:
    box('Frame',0,.31,.012,.44,.62,.024,'oak')
    box('Paper',0,.31,.026,.415,.59,.004,'paper')
    box('Field',0,.355,.030,.355,.40,.003,'mint' if key=='mountain_print' else 'ink')
    if key=='mountain_print':
        for i in range(15):
            height=.052+.017*(7-abs(i-7))
            box('Ridge',-.158+i*.022,.16+height/2,.034,.023,height,.002,'pine')
    else:
        for i in range(5):box('Keys',-.115+i*.058,.35,.033,.032,.21+.032*(i%3),.003,'sun' if i%2 else 'coral',-.24)
    for i in range(2):box('Caption',0,.115-i*.017,.034,.19-i*.07,.006,.002,'ink')
    save(key)
for occupied in [False,True]:
    box('Board',0,.62,.018,.56,.09,.036,'oak')
    for x in [-.19,0,.19]:
        box('Hook',x,.62,.051,.018,.022,.069,'bronze')
        box('Lip',x,.64,.082,.018,.046,.017,'bronze')
    if occupied:
        box('Coat',-.12,.32,.09,.24,.57,.07,'mint')
        for x in [-.255,.015]:box('Sleeve',x,.42,.09,.068,.32,.065,'mint',.15 if x<0 else -.15)
        box('Scarf',.17,.39,.091,.072,.48,.032,'coral')
    save('hooks_clothes' if occupied else 'hooks')

# Hotel frontage. Sill + opening height matches the 2.22 m entrance head.
palette.update(teal='265758', brass='cba667', ivory='e2d8bb', walnut='774332')
icons=root.parents[2]/'map_editor/object_icons'


def hotel_window(key, width, height, finish, uprights, transom=None, ledge=False, opens=None):
    """opens is above or below for the pair of lights in the middle that open, on that side of any transom."""
    if opens:
        # They meet at the centre upright, which goes with them.
        inner=[x for x in uprights if x];x=max(inner)-.023 if inner else width/2-.067;edge=.067
        low,high=(edge,transom-.0245) if transom and opens=='below' else (transom+.0245 if transom else edge,height-edge)
        if inner:
            for side in [-1,1]:box('Glass',side*(x+.023+width/2-.055)/2,height/2,0,width/2-.055-x-.023,height-.11,.012,'glass')
        if transom:
            a,b=(transom,height-.055) if opens=='below' else (.055,transom)
            box('Glass',0,(a+b)/2,0,x*2+.02,b-a,.012,'glass')
            box('Mullion',0,(a+b)/2,0,.046,b-a,.097,finish)
        for k,(a,b,side) in enumerate(((-x,0,'L'),(0,x,'R'))):light(k,a,b,max(low,.05) if ledge else low,high,finish,side)
        uprights=inner
    else:
        # Keep the glass continuous behind the muntins so both sides tint equally.
        box('Glass',0,height/2,0,width-.11,height-.11,.012,'glass')
    for side in [-1,1]:
        box('Jamb',side*(width/2-.0275),height/2,0,.055,height,.205,finish)
        box('Rail',0,height/2+side*(height/2-.0275),0,width-.11,.055,.205,finish)
        box('Gasket',side*(width/2-.061),height/2,0,.012,height-.11,.048,'bronze')
        box('Bead',0,height/2+side*(height/2-.061),0,width-.11,.012,.051,'brass')
    for x in uprights:
        box('Mullion',x,height/2,0,.046,height-.11,.097,finish)
        for face in [-1,1]:
            box('Inlay',x,height/2,face*.051,.009,height-.11,.006,'brass')
    if transom:
        box('Transom',0,transom,0,width-.11,.049,.112,finish)
    if ledge:
        box('StoneSill',0,.024,0,width,.048,.31,'ivory')
        for side in ([-1,1] if uprights and not opens else []):
            box('LatchBase',side*.021,.54,.058,.038,.081,.029,'bronze')
            box('Latch',side*.052,.54,.079,.082,.018,.026,'brass')
    else:
        # Match the entrance doors' glass manifestation bands.
        for y, thickness in [(1.3,.055),(1.24,.012)]:
            box('Band',0,y,0,width-.11,thickness,.017,'ivory')
    save(key)

    scale=82/max(width,height)
    colour=palette[finish]
    svg=['<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96">',
         f'<g transform="translate(48 48) scale({scale} {-scale}) translate(0 {-height/2})">',
         f'<rect x="{-width/2}" y="0" width="{width}" height="{height}" fill="#99cbd1" stroke="#{colour}" stroke-width=".105"/>']
    for x in uprights:
        svg.append(f'<path d="M{x} 0V{height}" stroke="#{colour}" stroke-width=".055"/>')
    if transom:
        svg.append(f'<path d="M{-width/2} {transom}h{width}" stroke="#{colour}" stroke-width=".055"/>')
    line=.02 if ledge else 1.3
    svg.append(f'<path d="M{-width/2} {line}h{width}" stroke="#eee2bf" stroke-width=".08"/></g></svg>')
    (icons/(key+'.svg')).write_text(''.join(svg)+'\n')


hotel_window('hotel_front_pane',1.2,2.22,'teal',[])
hotel_window('hotel_front_bay',2.4,2.22,'teal',[-.64,.64],1.89)
hotel_window('hotel_garden_window',1.6,1.44,'ivory',[0],1.08,True,'below')
hotel_window('hotel_lounge_window',2.0,1.32,'walnut',[-.52,0,.52],ledge=True,opens='below')

# Insulated cold-store door. All moving parts share the standard Leaf pivot.
palette.update(stainless='a3aba8', seal='344447', frost='d6e0db', cold='316889', release='77b35d')
for sign in [-1,1]:
    box('Jamb',sign*.6225,1.11,0,.055,2.22,.24,'stainless')
box('Header',0,2.185,0,1.19,.07,.24,'stainless')
span=1.30-.118
box('LeafSeal',span/2,1.0795,0,span,2.147,.085,'seal')
for side in [-1,1]:
    box('LeafInsulation',span/2,1.0795,side*.044,span-.035,2.112,.014,'frost')
    box('LeafKick',span/2,.29,side*.055,span-.07,.477,.012,'stainless')
    for y in [.227,1.058,1.907]:
        box('LeafStrap',.114,y,side*.058,.203,.057,.016,'stainless')
        box('LeafHinge',.042,y,side*.07,.039,.141,.049,'seal')
    box('LeafBadge',span/2,1.609,side*.055,.286,.286,.009,'cold')
    for k in range(3):
        box('LeafIce',span/2,1.609,side*.062,.021,.218,.006,'ivory',k*1.0472)
    box('LeafCatch',span-.092,1.048,side*.072,.154,.169,.055,'stainless')
box('LeafLatch',span-.184,1.048,.122,.275,.048,.058,'seal')
box('LeafRelease',span-.092,1.048,-.118,.128,.123,.045,'release')
save('freezer_door',-span/2)
(icons/'freezer_door.svg').write_text(
    '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96">'
    '<rect x="22" y="6" width="52" height="84" fill="#d6e0db" stroke="#344447" stroke-width="4"/>'
    '<path d="M24 68h48v19H24zM23 16h11v4H23zm0 27h11v4H23zm0 31h11v4H23z" fill="#8c9c9a"/>'
    '<path d="M48 17v20m-9-15 18 10m0-10L39 32" stroke="#316889" stroke-width="3"/>'
    '<path d="M56 48h14" stroke="#344447" stroke-width="5"/></svg>\n')

# Broad raised-sill windows. Only put a latch where there's a centre stile.
palette.update(graphite='374851', nickel='859ba0')
hotel_window('wide_oak',2.7,1.86,'oak',[-.68,0,.68],1.43,True,'below')
hotel_window('wide_metal',3,1.94,'graphite',[-.75,0,.75],.63,True,'above')
hotel_window('panoramic',3.6,1.94,'nickel',[],ledge=True)

for shop in [True,False]:
    name='shop_shutter' if shop else 'garage_shutter'
    body,trim,accent=('6a9a97','244744','e7bf75') if shop else ('abb6bc','374554','aa4935')
    svg=['<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96">',
         f'<rect x="5" y="12" width="86" height="73" fill="#{trim}"/>',
         f'<rect x="10" y="19" width="76" height="62" fill="#{body}"/>']
    for y in range(21,80,4 if shop else 9):
        svg.append(f'<path d="M10 {y}h76" stroke="#{trim}" stroke-width="1"/>')
    svg.append(f'<path d="M5 15h86" stroke="#{accent}" stroke-width="3"/>')
    if shop:
        svg.append('<path d="M39 75v-4h18v4" fill="none" stroke="#ebdfb7" stroke-width="3"/>')
    else:
        for x in (14,33,52,71):
            svg.append(f'<rect x="{x}" y="33" width="12" height="7" fill="#96cfd7" stroke="#374554" stroke-width="2"/>')
    (icons/(name+'.svg')).write_text(''.join(svg)+'</svg>\n')

# Windows with curtains are built in curtains.gd. These are only their pictures.
for name,w,h in [('curtain_tall_1',1,2.2),('curtain_tall_2',2,2.2),('curtain_tall_3',3,2.2),('curtain_tall_4',4,2.2),
                 ('curtain_short_1',1,1.2),('curtain_short_1h',1.5,1.2),('curtain_short_2',2,1.2)]:
    s=80/max(w+.2,h+.5)
    left,right,top=48-w*s/2,48+w*s/2,48-h*s/2
    drop=(h+.12)*s
    fold=max(.2,w*.17)*s
    svg=['<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96">',
         f'<rect x="{left:.1f}" y="{top:.1f}" width="{w*s:.1f}" height="{h*s:.1f}" fill="#99cbd1" stroke="#efe6d0" stroke-width="2.5"/>']
    for i in range(1,round(w)):
        x=left+w*s*i/round(w)
        svg.append(f'<path d="M{x:.1f} {top:.1f}v{h*s:.1f}" stroke="#efe6d0" stroke-width="1.6"/>')
    for x in (left-.06*s,right+.06*s-fold):
        svg.append(f'<rect x="{x:.1f}" y="{top-.1*s:.1f}" width="{fold:.1f}" height="{drop:.1f}" fill="#22439a"/>')
        for j in (1,2):
            svg.append(f'<path d="M{x+fold*j/3:.1f} {top-.1*s:.1f}v{drop:.1f}" stroke="#152d6e" stroke-width="1.2"/>')
        svg.append(f'<path d="M{x:.1f} {top+h*s*.6:.1f}h{fold:.1f}" stroke="#e0b254" stroke-width="2"/>')
    svg.append(f'<path d="M{left-.1*s:.1f} {top-.12*s:.1f}h{(w+.2)*s:.1f}" stroke="#e0b254" stroke-width="3.5"/>')
    (icons/(name+'.svg')).write_text(''.join(svg)+'</svg>\n')
