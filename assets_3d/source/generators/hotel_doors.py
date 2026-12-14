"""Generate original two-sided hotel door scenes and their palette icons."""
from pathlib import Path

root = Path(__file__).resolve().parents[2]
palette = {
    'frame': '423734', 'walnut': '774332', 'honey': 'ae7247', 'red': 'a5352c',
    'teal': '265758', 'grey': '687b79', 'glass': '94c6cb', 'brass': 'cba667',
    'steel': 'a3aba8', 'white': 'e1dcbe', 'green': '22795a', 'black': '283334'
}


def make(key, width, colour, double=False, window=None, fire=False):
    resources=[]
    nodes=[f'[node name="{key}" type="Node3D"]']
    hardware='steel' if colour in ('red','grey','green') else 'brass'
    used=set()

    def box(parent, name, x, y, z, w, h, d, material):
        used.add(material)
        ref='Box'+str(len(resources))
        position=tuple(round(i,5) for i in (x,y,z))
        size=tuple(round(i,5) for i in (w,h,d))
        resources.append(f'[sub_resource type="BoxMesh" id="{ref}"]\nsize = Vector3{size}\nmaterial = SubResource("{material}")')
        nodes.append(f'[node name="{name}{ref}" type="MeshInstance3D" parent="{parent}"]\nposition = Vector3{position}\nmesh = SubResource("{ref}")')

    for side in [-1,1]:
        box('.','Jamb',side*(width/2-.025),1.11,0,.05,2.22,.215,'frame')
    box('.','Lintel',0,2.185,0,width,.07,.218,'frame')
    w=(width-.105)/2 if double else width-.118
    for hand in ([1,-1] if double else [1]):
        parent=('Left' if hand==1 else 'Right') if double else 'Leaf'
        pivot=-hand*w if double else -w/2
        nodes.append(f'[node name="{parent}" type="Node3D" parent="."]\nposition = Vector3({pivot}, 0, 0)')

        def leaf(name, x, y, z, dx, dy, dz, mat):
            box(parent,name,hand*x,y,z,dx,dy,dz,mat)

        if window:
            sill,top,border=window
            leaf('Lower',w/2,.006+sill/2,0,w-.004,sill,.045,colour)
            leaf('Crown',w/2,(top+2.145)/2,0,w-.004,2.145-top,.045,colour)
            for x in [border/2,w-border/2]:
                leaf('Stile',x,(sill+top)/2,0,border-.004,top-sill,.045,colour)
            leaf('Pane',w/2,(sill+top)/2,0,w-border*2,top-sill,.011,'glass')
            for x in [border,w-border]:
                leaf('Bead',x,(sill+top)/2,0,.015,top-sill,.05,hardware)
            for y in [sill,top]:
                leaf('Bead',w/2,y,0,w-border*2,.018,.05,hardware)
        else:
            leaf('Leaf',w/2,1.075,0,w-.004,2.14,.045,colour)
        for face in [-1,1]:
            leaf('Kick',w/2,.099,face*.025,w-.046,.15,.006,hardware)
            if fire and face==1:
                for x in [.114,w-.114]:
                    leaf('Bracket',x,.998,.05,.093,.11,.065,'black')
                leaf('PushBar',w/2,1,.086,w-.16,.067,.038,'steel')
                leaf('PushPad',w/2,1,.108,.33,.046,.008,'green')
                for sign in [-1,1]:
                    for j in range(4):
                        leaf('Chevron',w/2+sign*(.058+.011*j),1,.114,.012,.009+j*.008,.005,'white')
            elif key.startswith('hotel_glass') or key=='restaurant_double':
                for y in [.85,1.32]:
                    leaf('Mount',w-.08,y,face*.054,.031,.035,.069,hardware)
                leaf('Pull',w-.08,1.085,face*.09,.027,.57,.032,hardware)
            else:
                leaf('Lock',w-.104,1,face*.029,.057,.215,.014,hardware)
                leaf('Spindle',w-.104,1.037,face*.052,.032,.032,.053,'black')
                leaf('Lever',w-.161,1.037,face*.079,.15,.028,.028,hardware)
            if key.startswith('hotel_glass'):
                leaf('SafetyStripe',w/2,1.30,face*.008,w-.15,.055,.004,'white')
                leaf('Pinstripe',w/2,1.24,face*.008,w-.15,.012,.004,'white')
            if key in ['restaurant_double','staff_smart']:
                for y in [.252,.823]:
                    leaf('Rail',w/2,y,face*.026,w-.19,.019,.01,'brass')
                for x in [.101,w-.101]:
                    leaf('Trim',x,.537,face*.026,.016,.56,.01,'brass')
                leaf('Panel',w/2,.536,face*.027,w-.269,.494,.012,'honey')
            if key=='staff_smart':
                leaf('Inset',w/2,1.54,face*.025,w-.209,.802,.008,'honey')
                leaf('Plaque',w/2,1.57,face*.034,.248,.087,.011,'brass')
            if key in ('wc_men','wc_women'):
                leaf('PlaqueEdge',w/2,1.55,face*.028,.276,.368,.011,'brass')
                leaf('Plaque',w/2,1.55,face*.035,.256,.348,.005,'black')
                # Raised pictograms on both faces follow the moving leaf.
                ref='Head'+str(len(resources))
                resources.append(f'[sub_resource type="SphereMesh" id="{ref}"]\nradius = 0.029\nheight = 0.058\nmaterial = SubResource("white")')
                nodes.append(f'[node name="{ref}" type="MeshInstance3D" parent="Leaf"]\nposition = Vector3({w/2}, 1.663, {face*.039})\nscale = Vector3(1,1,0.18)\nmesh = SubResource("{ref}")')
                leaf('Body',w/2,1.565,face*.041,.073,.112,.007,'white')
                for side in (-1,1):
                    leaf('Leg',w/2+side*.023,1.462,face*.041,.027,.116,.007,'white')
                    leaf('Arm',w/2+side*.056,1.563,face*.041,.019,.113,.007,'white')
                    leaf('Shoulder',w/2+side*.04,1.608,face*.041,.03,.026,.007,'white')
                if key=='wc_women':
                    for j in range(10):
                        leaf('Skirt',w/2,1.556-j*.008,face*.046,.073+j*.008,.008,.004,'white')
            if key=='staff_backroom':
                for j in range(6):
                    leaf('Vent',w/2,.345+j*.036,face*.026,w-.32,.015,.01,'black')
            if key=='stairwell_door':
                leaf('Sign',w/2,.815,face*.029,.228,.205,.012,'black')
                for j in range(4):
                    leaf('Step',w/2+face*(j-1.5)*.037,.769+j*.031,face*.038,.04,.015,.008,'white')
    mats=[]
    for name in sorted(used):
        rgb=', '.join(str(round((v/255)**2.2,5)) for v in bytes.fromhex(palette[name]))
        alpha=.28 if name=='glass' else 1
        finish='transparency = 1\nroughness = 0.12' if name=='glass' else ('metallic = 0.58\nroughness = 0.34' if name in ['brass','steel'] else 'roughness = 0.62')
        mats.append(f'[sub_resource type="StandardMaterial3D" id="{name}"]\nalbedo_color = Color({rgb}, {alpha})\n{finish}')
    output=root/'library/architecture/wall_kit'/(key+'.tscn')
    output.write_text('[gd_scene format=3]\n\n'+'\n\n'.join(mats+resources+nodes)+'\n')
    svg=['<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">']
    for x in ([10,49] if double else [29]):
        svg.append(f'<rect x="{x}" y="7" width="37" height="82" fill="#{palette[colour]}" stroke="#423734" stroke-width="3"/>')
        if window:
            sill,top,border=window
            inset=round(border*37/w)
            svg.append(f'<rect x="{x+inset}" y="{87-top*36}" width="{37-inset*2}" height="{(top-sill)*36}" fill="#abd4d9" stroke="#e5d3ae"/>')
        svg.append(f'<rect x="{x+3}" y="79" width="31" height="6" fill="#{palette[hardware]}"/>')
        if fire:
            svg.append(f'<rect x="{x+3}" y="49" width="31" height="5" fill="#e8e3cb"/>')
        else:
            handle=x+(5 if x==49 else 30)
            svg.append(f'<path d="M{handle} 43v14" stroke="#f9cf81" stroke-width="3"/>')
        if key in ('wc_men','wc_women'):
            svg.append('<rect x="37" y="17" width="21" height="29" rx="2" fill="#20272a"/><circle cx="47.5" cy="22" r="3" fill="#fff6d4"/><path d="M41 35v-8h13v8M45 32v11m5-11v11" fill="none" stroke="#fff6d4" stroke-width="2.4"/>')
            svg.append('<path d="M45 26h5l5 11H40Z" fill="#fff6d4"/>' if key=='wc_women' else '<rect x="43.5" y="26" width="8" height="10" fill="#fff6d4"/>')
        if key=='staff_backroom':
            svg.append(f'<path d="M{x+8} 66h21m-21 4h21m-21 4h21" stroke="#283334" stroke-width="2"/>')
        if key=='staff_smart':
            svg.append(f'<rect x="{x+9}" y="26" width="19" height="6" fill="#dfb86d"/>')
        if key=='stairwell_door':
            svg.append(f'<path d="M{x+8} 66h6v-5h6v-5h6" stroke="#ffffff" stroke-width="2" fill="none"/>')
    (root/'map_editor/object_icons'/(key+'.svg')).write_text(''.join(svg)+'</svg>\n')


make('fire_exit',1.12,'red',window=(1.26,1.86,.29),fire=True)
make('fire_exit_double',2.06,'red',True,(1.26,1.86,.29),True)
make('hotel_glass',1.18,'teal',window=(.21,2.05,.07))
make('hotel_glass_double',2.16,'teal',True,(.21,2.05,.07))
make('restaurant_double',1.96,'walnut',True,(1.0,1.97,.154))
make('staff_smart',1.06,'walnut')
make('staff_backroom',1.04,'grey',window=(1.37,1.77,.23))
make('stairwell_door',1.14,'green',window=(1.17,1.98,.36))
make('wc_men',1.04,'walnut')
make('wc_women',1.04,'walnut')
