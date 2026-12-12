"""Original staff quarters kit. Bake images with staff_surfaces.py first.
blender -b --python-exit-code 1 -P staff_quarters.py -- /path/to/textures
"""
from pathlib import Path
import bpy, json, math, sys, struct
from mathutils import Vector
root = Path(__file__).resolve().parents[2]
textures = Path(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
parts = []
origin = Vector((0,0,0))
materials = {}
def material(name, colour, rough=.7, metal=0, texture=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    def linear(v):
        return ((v/255+.055)/1.055)**2.4 if v>10 else v/3294.6
    rgba=[linear(i) for i in bytes.fromhex(colour)]+[1]
    m.diffuse_color=rgba
    bs.inputs['Base Color'].default_value=rgba
    bs.inputs['Roughness'].default_value=rough
    bs.inputs['Metallic'].default_value=metal
    if texture:
        tex=m.node_tree.nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(textures/(texture+'.jpg')))
        m.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
    materials[name]=m

for key,c in dict(chalk='dfdcc8',sage='92a89a',petrol='385d64',ochre='c49155',cream='f0e5cd', graphite='383735',
                  charcoal='26292a', warmgrey='a49e86', shell='d5cfb6', paper='f2eee0', green='92c8a8',
                  red='b95c47', seam='a4a68f', rubber='323333',blue='5e8992',auburn='895744').items():
    material(key,c)
material('steel','9b9d93',.32,.6)
material('screen','314f52',.16,.17)
material('glint','658485',.25)
for key in ['bedroom_weave','runner','breakroom_check','honey_veneer','linen','quilt']:
    material(key,'ffffff',.92 if key!='honey_veneer' else .45,texture=key)

def finish(ob,mat):
    ob.data.materials.append(materials[mat])
    parts.append(ob)
    return ob

def box(x,y,z,w,d,h,mat,bevel=0,tilt=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=origin+Vector((x,y,z+h/2)))
    ob=bpy.context.object
    ob.scale=(w,d,h)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    # UVs in metres on each planar face, with the top occupying a full 1 m tile.
    uv=ob.data.uv_layers.active.data
    for face in ob.data.polygons:
        ax=max(range(3),key=lambda i:abs(face.normal[i]))
        for li in face.loop_indices:
            v=ob.data.vertices[ob.data.loops[li].vertex_index].co
            uv[li].uv=((v.y if ax==0 else v.x)+.5,(v.y if ax==2 else v.z)+.5)
    if bevel:
        mod=ob.modifiers.new('Soft edge','BEVEL')
        mod.width=bevel
        mod.segments=3
        bpy.ops.object.modifier_apply(modifier=mod.name)
        mod=ob.modifiers.new('Corner normals','WEIGHTED_NORMAL')
        bpy.ops.object.modifier_apply(modifier=mod.name)
    ob.rotation_euler.x=tilt
    return finish(ob,mat)

def ellipsoid(x,y,z,w,d,h,mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=origin+Vector((x,y,z)))
    ob=bpy.context.object
    ob.scale=(w/2,d/2,h/2)
    for p in ob.data.polygons: p.use_smooth=True
    return finish(ob,mat)

def rod(a,b,r,mat):
    a,b=Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=r,depth=(b-a).length,location=origin+(a+b)/2)
    ob=bpy.context.object
    ob.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    return finish(ob,mat)

def save(key,name,kind,colour,placement):
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts:p.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    ob=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    vertices=[v.co for v in ob.data.vertices]
    limits=[(min(v[i] for v in vertices),max(v[i] for v in vertices)) for i in range(3)]
    mid=Vector(((limits[0][0]+limits[0][1])/2,(limits[1][0]+limits[1][1])/2, limits[2][1] if placement=='surface' else limits[2][0]))
    for v in ob.data.vertices:v.co-=mid
    ob.name=ob.data.name=key
    folder=root/'library'/kind
    folder.mkdir(parents=True,exist_ok=True)
    path=folder/(key+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_animations=False,export_yup=True)
    raw=path.read_bytes()
    gltf=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    dims=[round(limits[i][1]-limits[i][0],5) for i in [0,2,1]]
    desc=dict(id=key,display_name=name,model=path.name,version=1,style='wayward_stylised_01',category=kind.split('/')[-1],
              family='staff_quarters',placement=placement,dimensions_m=dims,colour=colour,rotation_step=90,
              connections={'surface':'square_1000','edge':'edge_200','object':'freestanding'}[placement],
              collision='doorway' if key=='staff_doorway' else 'box',
              materials=sorted(m['name'] for m in gltf['materials']),
              triangles=sum(gltf['accessors'][p['indices']]['count']//3 for p in gltf['meshes'][0]['primitives']))
    path.with_suffix('.json').write_text(json.dumps(desc,indent=2)+'\n')
    parts.clear()
    bpy.data.objects.remove(ob,do_unlink=True)

for key,name,tex,col in [('staff_carpet_weave','Bedroom · sage herringbone','bedroom_weave','74897c'),
                          ('staff_carpet_runner','Corridor · amber lozenge','runner','8f6752'),
                          ('staff_carpet_check','Breakroom · moss check','breakroom_check','75836e')]:
    box(0,0,-.1,1,1,.1,tex)
    save(key,name,'terrain/carpets',col,'surface')

for kind in ['dado','panel']:
    box(0,0,0,1,.16,2.65,'chalk' if kind=='dado' else 'sage')
    for sign in [-1,1]:
        box(0,sign*.084,0,1,.012,1.02,'sage' if kind=='dado' else 'honey_veneer')
        box(0,sign*.09,1.02,1,.02,.043,'cream' if kind=='dado' else 'ochre',.003)
        box(0,sign*.09,0,1,.02,.113,'petrol' if kind=='dado' else 'graphite',.004)
        if kind=='panel':
            for i in [-.375,-.125,.125,.375]:box(i,sign*.092,.113,.012,.01,.907,'ochre')
    save('staff_wall_'+kind, 'Painted plaster · sage dado' if kind=='dado' else 'Timber wainscot · moss','architecture/walls','9ead9e' if kind=='dado' else 'aa855e','edge')
for x in [-.465,.465]:
    box(x,0,0,.07,.2,2.14,'honey_veneer',.005)
box(0,0,2.12,1,.2,.075,'honey_veneer',.005)
box(0,0,2.195,1,.16,.455,'chalk')
save('staff_doorway','Open doorway · oak frame','architecture/doors','d19c68','edge')

def bed():
    for x in [-.42,.42]:
        for y in [-.89,.89]:box(x,y,0,.075,.08,.29,'honey_veneer',.008)
    box(0,0,.21,.96,1.99,.12,'honey_veneer',.015)
    box(0,.975,.24,.96,.055,.55,'honey_veneer',.023)
    box(0,0,.33,.925,1.93,.18,'linen',.065)
    box(0,-.28,.50,.937,1.36,.073,'quilt',.033)
    box(0,.35,.55,.93,.143,.046,'linen',.021)
    box(0,.69,.505,.65,.36,.125,'linen',.061)
    for x in [-.305,.305]:box(x,.69,.565,.007,.28,.008,'seam',.002)
bed()
save('staff_single_bed','Single bed · sea-green quilt','furniture/beds','638a89','object')

def chair():
    for x in [-.195,.195]:
        for y in [-.185,.175]:
            rod((x*1.13,y*1.15,.012),(x,y,.435),.017,'steel')
            rod((x*1.13,y*1.15,0),(x*1.13,y*1.15,.025),.019,'rubber')
        rod((x,.14,.405),(x,.21,.82),.016,'steel')
    box(0,0,.404,.46,.437,.028,'graphite',.012)
    box(0,-.006,.427,.468,.45,.063,'quilt',.03)
    box(0,.201,.64,.445,.059,.211,'honey_veneer',.023,-.11)
    box(0,.168,.658,.413,.035,.174,'quilt',.016,-.11)
chair()
save('staff_chair','Tubular chair · upholstered seat','furniture/seating','669293','object')

def desk():
    box(0,0,.709,1.65,.73,.038,'honey_veneer',.015)
    box(0,0,.703,1.648,.728,.009,'graphite',.003)
    for x in [-.755,.755]:
        for y in [-.289,.289]:box(x,y,0,.046,.046,.707,'steel',.007)
    box(0,.293,.418,1.49,.022,.277,'honey_veneer')
    box(.524,.012,.171,.439,.614,.528,'honey_veneer',.009)
    for z,h in [(.189,.23),(.434,.12),(.565,.119)]:
        box(.524,-.308,z,.415,.024,h,'warmgrey',.008)
        box(.524,-.328,z+h-.042,.125,.018,.016,'graphite',.005)
def curved_glass():
    # Concentric rounded rectangles form the gently convex face of the CRT.
    vertices=[]
    faces=[]
    for scale,depth in [(1.0,-.184),(.94,-.190),(.79,-.196),(.50,-.201),(.18,-.204)]:
        for ix,iz,start in [(1,1,0),(-1,1,90),(-1,-1,180),(1,-1,270)]:
            for k in range(7):
                angle=math.radians(start+k*15)
                x=ix*.136+.032*math.cos(angle)
                z=iz*.089+.032*math.sin(angle)
                vertices.append(tuple(origin+Vector((-.026+scale*x,depth,.197+scale*z))))
    stride=28
    for ring in range(4):
        for j in range(stride):
            a=ring*stride+j
            b=ring*stride+(j+1)%stride
            faces.append((a,b,b+stride,a+stride))
    faces.append(tuple(range(112,140)))
    mesh=bpy.data.meshes.new('CRT face')
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    ob=bpy.data.objects.new('CRT curved glass',mesh)
    bpy.context.collection.objects.link(ob)
    for poly in mesh.polygons:poly.use_smooth=True
    finish(ob,'screen')

def lettering(text,x,y,z,size,mat,front=False):
    curve=bpy.data.curves.new('Printed legend','FONT')
    curve.body=text
    curve.size=size
    curve.align_x='CENTER'
    ob=bpy.data.objects.new(text,curve)
    bpy.context.collection.objects.link(ob)
    ob.location=origin+Vector((x,y,z))
    if front: ob.rotation_euler.x=math.pi/2
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.object.convert(target='MESH')
    finish(ob,mat)

def tv():
    for x in [-.165,.165]:box(x,.015,0,.064,.24,.016,'rubber',.006)
    box(0,.036,.014,.409,.302,.321,'warmgrey',.038)
    box(0,-.087,.018,.463,.178,.356,'graphite',.026)
    box(-.026,-.172,.058,.358,.025,.279,'charcoal',.012)
    curved_glass()
    lettering('COLOUR  14',-.084,-.1768,.034,.012,'warmgrey',True)
    for i in range(12):box(.184,-.178,.144+i*.011,.057,.005,.004,'charcoal')
    for x in [.169,.198]:ellipsoid(x,-.180,.083,.02,.012,.02,'warmgrey')
    box(.184,-.179,.048,.033,.008,.012,'rubber',.003)
    box(.15,-.179,.047,.005,.008,.005,'red')
    for i in range(11):box(-.142+i*.027,.09,.332,.013,.072,.002,'graphite')
    # Telescoping rabbit ears on the back of the set.
    ellipsoid(0,.136,.335,.097,.061,.037,'graphite')
    for sign in [-1,1]:
        rod((sign*.018,.136,.338),(sign*.116,.153,.472),.004,'steel')
        rod((sign*.116,.153,.472),(sign*.174,.163,.548),.002,'steel')

def tape(label):
    box(0,0,0,.187,.103,.025,'charcoal',.004)
    box(0,-.045,.018,.18,.012,.007,'graphite')
    for x in [-.058,.058]:
        box(x,.005,.024,.046,.046,.002,'screen',.001)
        rod((x,.005,.026),(x,.005,.0275),.017,'chalk')
        rod((x,.005,.0275),(x,.005,.028),.009,'graphite')
    box(0,.004,.025,.055,.060,.002,label,.001)
    for j in range(4):box(0,-.012+j*.008,.027,.039 if j!=2 else .026,.0018,.001,'graphite')
    box(0,-.052,.005,.11,.001,.012,'paper')
def fax():
    box(0,0,0,.307,.247,.091,'shell',.018)
    box(.023,.018,.087,.234,.166,.026,'cream',.012)
    box(.042,.115,.072,.190,.018,.164,'shell',.008,-.24)
    box(.042,.119,.119,.166,.003,.122,'paper',0,-.24)
    box(.028,-.08,.086,.216,.023,.006,'charcoal',.002)
    box(.022,-.104,.08,.155,.067,.002,'paper',0,.08)
    box(-.016,.045,.112,.079,.028,.004,'green')
    for row in range(4):
        for col in range(3):box(.053+col*.019,-.052+row*.018,.112,.014,.012,.005,'warmgrey',.002)
    lettering('READY',-.016,.043,.1165,.009,'graphite')
    for j in range(5):
        length=.094 if j%2==0 else .071
        box(.024,-.112+j*.003,.083,length,.0008,.001,'warmgrey')
    for j,col in enumerate(['green','red']):box(-.04+j*.028,-.041,.112,.018,.012,.006,col,.003)
    box(-.112,0,.086,.041,.159,.033,'graphite',.015)
    for y in [-.075,.075]:ellipsoid(-.112,y,.10,.062,.048,.044,'graphite')
    for i in range(12):
        a=(-.134,-.066-i*.003,.068+.007*math.cos(i*1.4))
        b=(-.134,-.069-i*.003,.068+.007*math.cos((i+1)*1.4))
        rod(a,b,.0025,'rubber')

desk()
save('staff_desk','Laminate desk · three drawers','furniture/desks','ad835d','object')
tv()
save('staff_crt','Portable CRT television','props/electronics','506766','object')
fax()
save('staff_fax','Thermal fax with handset','props/electronics','c7c3ad','object')
tape('paper')
save('staff_vhs','VHS cassette · handwritten label','props/media','58584f','object')
desk()
origin=Vector((-.29,.03,.747))
tv()
origin=Vector((.51,-.051,.747))
fax()
for i,(x,y,z) in enumerate([(.136,-.14,.747),(.144,-.134,.775),(.158,.045,.747)]):
    origin=Vector((x,y,z))
    tape(['paper','ochre','blue'][i])
save('staff_media_desk','Staff media desk · CRT, tapes and fax','furniture/desks','a77853','object')
