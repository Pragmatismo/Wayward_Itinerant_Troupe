"""Run with Blender --background --factory-startup --python-exit-code 1 -P ..."""
import bpy, json, math, sys
from pathlib import Path
from mathutils import Vector

root = Path(__file__).resolve().parents[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
palette = {}
parts = []
catalog = {}

def mat(name, hexcode):
    palette[name] = hexcode
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    def linear(v):
        v /= 255
        return v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4
    rgba = [linear(x) for x in bytes.fromhex(hexcode)] + [1]
    m.diffuse_color = rgba
    bs = m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value = rgba
    bs.inputs['Roughness'].default_value = .34 if name.startswith('lagoon') else .8

for line in """grass 8FBA61
meadow 79AB53
lime A7C96A
cement C4BEB2
stone E4CEAA
sand EAC586
mortar D9B9A1
clay DC8965
apricot E99B73
sunbaked D28060
foam B4E3E6
lagoon 51B7CE
lagoon_light 68CBDA
lagoon_deep 297DA9
lagoon_mid 398EB5
cream FFE5BD
ivory FFF2D9
coral F48B79
blush F9BA9E
brick B85B43
rust A94D39
cedar A96741
honey D89254""".splitlines():
    mat(*line.split())

def box(x,y,z,w,d,h,color,r=0):
    # Centre in plan, base in Z. Bevel exposed trim only.
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x,y,z+h/2))
    ob = bpy.context.object
    ob.scale = (w,d,h)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob.data.materials.append(bpy.data.materials[color])
    if r:
        bevel = ob.modifiers.new('round','BEVEL')
        bevel.width = r
        bevel.segments = 2
        bpy.ops.object.modifier_apply(modifier=bevel.name)
    parts.append(ob)

def save(name,kind='terrain',h=.1,d=1):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in parts:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = ob.data.name = name
    parts.clear()
    folder = root/'library'/kind
    folder.mkdir(exist_ok=True)
    target = folder/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(target),use_selection=True,export_animations=False,
                              export_yup=True,export_cameras=False,export_lights=False)
    tile = kind=='terrain'
    spec = dict(id=name,version=1,style='wayward_stylised_01',category=kind,
                model=target.name,dimensions_m=[1,h,d],placement='surface' if tile else 'edge',
                rotation_step=90,connections='square_1000' if tile else 'edge_200',
                collision='box',materials=sorted(m.name for m in ob.data.materials),
                triangles=sum(len(p.vertices)-2 for p in ob.data.polygons))
    target.with_suffix('.json').write_text(json.dumps(spec,indent=2)+'\n')
    catalog[name]=ob
    ob.hide_render=True
    ob.hide_set(True)

for color in ['grass','meadow','sand','cement','stone']:
    box(0,0,-.1,1,1,.1,color)
    save('ground_'+color)
for name,n,base,colors in [('terracotta',2,'mortar',['clay','apricot','sunbaked','clay']),
                            ('limestone',2,'stone',['cream']),
                            ('azure',5,'foam',['lagoon','lagoon','lagoon_light','lagoon']),
                            ('marine',5,'foam',['lagoon_mid','lagoon_deep','lagoon_deep'])]:
    box(0,0,-.1,1,1,.093,base)
    for i in range(n):
        for j in range(n):
            box((i+.5)/n-.5,(j+.5)/n-.5,-.007,1/n-.009,1/n-.009,.007,colors[(i*n+j)%len(colors)])
    save('paving_'+name)

for name,body,top in [('stucco','ivory','coral'),('pink','blush','cream'),('cement','cement','stone')]:
    for h in [.6,1.2,2]:
        box(0,0,0,1,.16,h-.09,body)
        box(0,0,h-.09,1,.2,.09,top,.012)
        save('wall_'+name+'_'+str(round(h*100)),'architecture',h,.2)
for h in [.6,1.2]:
    box(0,0,0,1,.142,h-.1,'mortar')
    for j in range(round((h-.1)*10)):
        for i in range(4+j%2):
            a=max(0,(i-.5*(j%2))*.25)
            b=min(1,(i+1-.5*(j%2))*.25)
            box((a+b-1)/2,0,j*.1+.004,b-a-.009,.16,.092,['brick','rust','brick','sunbaked','brick'][(i+2*j)%5])
    box(0,0,h-.1,1,.2,.1,'cream',.012)
    save('wall_brick_'+str(round(h*100)),'architecture',h,.2)
for color,trim in [('cedar','honey'),('ivory','cream')]:
    for x in [-.445,.445]:
        box(x,0,0,.11,.2,1,color,.012)
    for z in [.23,.7]:
        box(0,0,z,1,.07,.11,trim,.009)
    for i in range(5):
        box((i-2)*.15,-.058,.11,.116,.046,.8,color,.009)
    save('fence_'+color,'fences',1,.2)
for corner in [False,True]:
    box(0,0,-.1,1,1,.08,"cream")
    box(0,.38,-.02,1,.24,.02,"ivory",.009)
    if corner:
        box(.38,-.12,-.02,.24,.76,.02,"ivory",.009)
    save("coping_corner" if corner else "coping_straight","terrain",.1)
# Wet face points towards Blender -Y (Godot +Z)
box(0,.005,0,1,.19,1,'foam')
for i in range(5):
    for j in range(5):
        box((i-2)*.2,-.095,j*.2+.004,.192,.01,.192,'lagoon_deep' if j==4 else 'lagoon_mid')
save('pool_lining','architecture',1,.2)
(root/'reference/palette.json').write_text(json.dumps(palette,indent=2)+'\n')
if '--' in sys.argv:
    exec((root/'source/generators/preview.py').read_text())
