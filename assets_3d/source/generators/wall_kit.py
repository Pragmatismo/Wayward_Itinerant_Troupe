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
    for i,(desc,x,y,z,w,h,d,mat,angle) in enumerate(parts):
        parent = 'Leaf' if desc.startswith('Leaf') else '.'
        lines += [f'[node name="{desc}{i}" type="MeshInstance3D" parent="{parent}"]',f'position = Vector3({x}, {y}, {z})',f'rotation = Vector3(0, 0, {angle})',f'mesh = SubResource("p{i}")','']
    (root/(name+'.tscn')).write_text('\n'.join(lines))
    parts.clear()
for name,mat,w,h,is_window in [('oak_passage','oak',1,2.17,False),('service_door','mint',1.08,2.2,False),('timber_casement','oak',1.24,1.04,True),('clerestory','cream',1.5,.52,True),('louvre_door','cream',.94,2.12,False),('sash_window','mint',.83,1.32,True)]:
    for sign in [-1,1]:
        box('Jamb',sign*(w/2-.0275),h/2,0,.055,h,.22,mat)
        for face in [-1,1]:box('Casing',sign*(w/2-.012),h/2,face*.117,.082,h,.018,mat)
    box('Lintel',0,h-.032,0,w-.11,.064,.22,mat)
    for face in [-1,1]:box('HeadTrim',0,h-.015,face*.117,w+.06,.072,.018,mat)
    if is_window:
        box('Sill',0,.028,0,w+.08,.056,.29,mat)
        box('Glass',0,h/2,0,w-.11,h-.11,.008,'glass')
        for i in ([0] if name=='timber_casement' else [-.25,.25]):
            box('Mullion',w*i,h/2,0,.03,h-.08,.05,mat)
        if name=='sash_window':
            for y in [.36,.68,.99]:box('Crossbar',0,y,0,w-.11,.03,.055,mat)
        if name=='timber_casement':box('Rail',0,h*.64,0,w-.11,.025,.05,mat)
        box('Latch',.041,.12,.037,.062,.018,.025,'bronze')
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
