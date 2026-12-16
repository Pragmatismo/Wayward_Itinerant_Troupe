"""Original Wayward adult base meshes. Run in Blender 4.3 with Node.js available on PATH."""
import bpy, json, struct, subprocess, tempfile
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi
import numpy as np

SOURCE = Path(__file__).resolve()
DESTINATION = SOURCE.parents[2]/'characters'
DESTINATION.mkdir(exist_ok=True)
# Work in metres, Y up, +Z forward. Convert to Blender at mesh construction.
def xyz(p):return (p[0],-p[2],p[1])


def material(label,hexcode):
    m=bpy.data.materials.new(label)
    m.use_nodes=True
    rgb=[((n/255+.055)/1.055)**2.4 for n in bytes.fromhex(hexcode)]
    m.diffuse_color=(*rgb,1)
    bs=m.node_tree.nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value=m.diffuse_color
    bs.inputs['Roughness'].default_value=.74
    return m


def loft(rows,mat=None,n=16,group=None):
    # y, centre x and z, half-width, front and back radius
    verts=[]
    for y,x,z,w,f,*back in rows:
        for j in range(n):
            a=j*2*pi/n
            verts.append(xyz((x+w*cos(a),y,z+sin(a)*(f if sin(a)>0 or not back else back[0]))))
    faces=[]
    for k in range(len(rows)-1):
        for j in range(n):
            u=k*n+j
            v=k*n+(j+1)%n
            faces.append((u,u+n,v+n,v))
    faces.extend([tuple(range(n)),tuple(reversed(range(len(verts)-n,len(verts))))])
    mesh=bpy.data.meshes.new('Surface')
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj=bpy.data.objects.new('Form',mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(mat or skin)
    for p in mesh.polygons:p.use_smooth=True
    if group:obj.vertex_groups.new(name=group).add(list(range(len(verts))),1,'REPLACE')
    return obj


def oval(x,y,z,w,h,d,mat=None,group=None,n=12):
    return loft([(y+h*sin(a),x,z,w*cos(a),d*cos(a)) for a in [-1.51,-1.15,-.76,-.38,0,.38,.76,1.15,1.51]],mat,n,group)


def join():
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.join()
    return bpy.context.object


def modifier(obj,kind,**options):
    m=obj.modifiers.new(kind,kind)
    for k,v in options.items():setattr(m,k,v)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.modifier_apply(modifier=m.name)


def smooth(t):
    t=np.clip(t,0,1)
    return t*t*(3-2*t)


def rig_body(body):
    # Anatomical zones blend around each pivot. Upper arms hang slightly out
    # from the torso in the reference pose so sleeves can be fitted later.
    x,y,z=np.array([(v.co.x,v.co.z,-v.co.y) for v in body.data.vertices]).T
    a=np.abs(x)
    weights={}
    arm=smooth((a-(.152 if female else .175)-np.clip(1.31-y,0,.44)*.148)/.038)
    arm*=smooth((y-.55)/.22)*smooth((1.57-y)/.105)
    legs=smooth((.978-y)/.173)
    trunk=(1-arm)*(1-legs)
    def chain(amount,names,limits):
        for name,threshold in zip(names,limits):
            weights[name]=amount*(1-threshold)
            amount=amount*threshold
        weights[names[-1]]=amount
    chain(trunk,['hips','spine','chest','neck','head'],
          [smooth((y-1.01)/.132),smooth((y-1.185)/.166),smooth((y-1.465)/.086),smooth((y-1.549)/.083)])
    for side,mask in [('L',x>0),('R',x<=0)]:
        chain(arm*mask,['upper_arm_'+side,'forearm_'+side,'hand_'+side],
              [smooth((1.213-y)/.115),smooth((.929-y)/.078)])
        chain(legs*(1-arm)*mask,['thigh_'+side,'shin_'+side,'foot_'+side,'toe_'+side],
              [smooth((.571-y)/.148),smooth((.143-y)/.108),smooth((z-.115)/.058)*smooth((.122-y)/.07)])
    indexed=np.array(list(weights.values())).T
    keep=np.argsort(indexed,axis=1)[:,-4:]
    groups=[body.vertex_groups.new(name=name) for name in weights]
    for i,bones in enumerate(keep):
        total=sum(indexed[i,b] for b in bones)
        for b in bones:
            if indexed[i,b]>.0001:groups[b].add([i],indexed[i,b]/total,'REPLACE')


def base():
    hip=.179 if female else .166
    waist=.122 if female else .145
    loft([(.835,0,0,.064,.065),(.89,0,0,hip*.83,.104,.122),(.962,0,0,hip,.117,.132),
          (1.044,0,0,hip*.92,.11,.115),(1.13,0,0,waist,.098,.098),
          (1.22,0,0,waist+.014,.109,.109),(1.33,0,0,shoulder-.034,.121,.114),
          (1.405,0,0,shoulder-.013,.107,.102),(1.454,0,0,shoulder,.084),
          (1.488,0,0,.133,.071),(1.514,0,0,.078,.056)])
    loft([(1.46,0,0,.08,.062),(1.54,0,0,.055,.056),(1.63,0,.01,.064,.067)])
    for side in [-1,1]:
        if female:oval(side*.072,1.317,.09,.078,.072,.057)
        else:oval(side*.079,1.35,.078,.092,.074,.049)
        oval(side*.078,.937,-.056,.092,.104,.088)
        loft([(y,x*side,z,w,d) for y,x,z,w,d in [
            (.055,.103,-.008,.038,.048),(.123,.103,-.012,.034,.039),
            (.205,.103,-.016,.041,.053),(.336,.103,-.022,.063,.074),
            (.425,.101,-.008,.054,.061),(.495,.1,.004,.055,.061),
            (.562,.1,.003,.062,.068),(.72,.097,0,.083,.097),
            (.855,.094,0,.092,.111),(.935,.089,0,.084,.097),(.986,.09,0,.067,.077)]])
        loft([(.001,side*.103,.061,.049,.134),(.031,side*.103,.065,.054,.141),
              (.063,side*.103,.052,.051,.141),(.085,side*.103,.008,.042,.089),(.112,side*.103,0,.033,.052)])
        # Shoulder, biceps, elbow, wrist and thumb roots.
        loft([(y,side*(shoulder+dx),z,w,d) for y,dx,z,w,d in [
            (.839,.117,.047,.028,.039),(.89,.114,.036,.027,.033),(.983,.101,.014,.036,.044),
            (1.092,.083,-.006,.046,.055),(1.154,.073,-.012,.042,.046),
            (1.28,.046,-.008,.054,.062),(1.385,.019,0,.062,.069),
            (1.44,0,0,.067,.067),(1.478,-.015,0,.05,.05),(1.491,-.03,0,.028,.031)]])
        oval(side*(shoulder+.119),.816,.051,.031,.073,.049)
        oval(side*(shoulder+.096),.813,.093,.017,.045,.021)
    obj=join()
    obj.data.remesh_voxel_size=.009
    bpy.ops.object.voxel_remesh()
    modifier(obj,'SMOOTH',factor=.75,iterations=5)
    modifier(obj,'DECIMATE',ratio=min(1,8200/(len(obj.data.polygons)*2)))
    rig_body(obj)
    for side in [-1,1]:
        suffix='_L' if side>0 else '_R'
        for i in range(4):
            z=.021+i*.021
            x=side*(shoulder+.119)
            oval(x,.767,z,.014,.031,.0115,skin,'fingers'+suffix,8)
            oval(x,.729+.003*abs(i-2),z,.012,.026-.003*abs(i-2),.011,skin,'tips'+suffix,8)


def head_details():
    def dot(x,y,z,w,h,d,m,n=12):
        return oval(x,y,z,w,h,d,m,'head',n)
    # A tapered jaw, full cheeks and a rounded cranium.
    jaw=.064 if female else .076
    loft([(1.568,0,.055,.029,.027),(1.581,0,.04,jaw*.74,.054,.067),
          (1.608,0,.02,jaw,.081,.091),(1.649,0,.009,.091,.092,.107),
          (1.681,0,.005,.09,.093,.105),(1.72,0,0,.091,.099,.108),
          (1.761,0,0,.079,.087,.096),(1.791,0,0,.05,.055),(1.801,0,0,.012,.015)],skin,24,'head')
    for side in [-1,1]:
        x=.036*side
        dot(.09*side,1.653,.0,.018,.032,.018,skin)
        dot(.096*side,1.653,.011,.009,.018,.008,lip)
        dot(x,1.678,.092,.020,.010,.007,white)
        dot(x,1.678,.098,.0082,.009,.004,iris)
        dot(x,1.678,.101,.0046,.006,.002,hair)
        dot(x-.002,1.682,.103,.002,.002,.001,white,8)
        dot(x,1.699,.093,.023,.0045,.005,hair)
        dot(.014*side,1.612,.099,.012,.0026,.0025,lip)
    loft([(1.635,0,.099,.009,.009),(1.642,0,.104,.014,.016),
          (1.652,0,.104,.012,.017),(1.69,0,.092,.006,.008)],skin,10,'head')
    dot(0,1.609,.101,.019,.004,.003,lip)
    dot(0,1.605,.1,.015,.003,.003,lip)
    dot(0,1.753,-.015,.099,.067,.116,hair,20)
    dot(0,1.701,-.053,.097,.093,.071,hair,18)
    for side in [-1,1]:
        dot(side*.08,1.728,.005,.019,.059,.068,hair)
    if female:
        dot(0,1.756,-.124,.072,.07,.064,hair,16)
        dot(.046,1.749,.065,.051,.032,.033,hair)
        dot(-.033,1.761,.067,.061,.033,.034,hair)
        for side in [-1,1]:dot(side*.097,1.627,.012,.005,.006,.005,brass)
    else:
        for i in range(5):
            dot((i-2)*.03,1.759+.012*sin(i),.07-.009*abs(i-2),.037,.039,.034,hair)
        for side in [-1,1]:dot(.085*side,1.695,.034,.01,.023,.017,hair)


def export(key,scale):
    bpy.ops.object.select_all(action='DESELECT')
    base()
    head_details()
    obj=join()
    obj.name=key+'_body'
    for v in obj.data.vertices:v.co*=scale
    for p in obj.data.polygons:p.use_smooth=True
    arm=bpy.data.armatures.new('WaywardAdult')
    rig=bpy.data.objects.new('WaywardAdult',arm)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT')
    def bone(name,parent,start,end):
        b=arm.edit_bones.new(name)
        b.head=Vector(xyz(start))*scale
        b.tail=Vector(xyz(end))*scale
        if parent:b.parent=arm.edit_bones[parent]
    bone('root',None,(0,0,0),(0,.15,0))
    for name,parent,y,end in [('hips','root',.936,1.07),('spine','hips',1.07,1.253),
                              ('chest','spine',1.253,1.49),('neck','chest',1.49,1.571),('head','neck',1.571,1.81)]:
        bone(name,parent,(0,y,0),(0,end,0))
    for side,k in [('L',1),('R',-1)]:
        for chain,parent,positions in [
            (['thigh','shin','foot','toe'],'hips',[(.097,.936,0),(.1,.5,0),(.103,.09,0),(.103,.034,.144),(.103,.03,.205)]),
            (['upper_arm','forearm','hand'],'chest',[(shoulder,1.44,0),(shoulder+.073,1.154,-.012),
                    (shoulder+.114,.89,.036),(shoulder+.12,.724,.057)])]:
            for name,start,end in zip(chain,positions,positions[1:]):
                label=name+'_'+side
                bone(label,parent,(k*start[0],*start[1:]),(k*end[0],*end[1:]))
                parent=label
        x=k*(shoulder+.119)
        bone('fingers_'+side,'hand_'+side,(x,.788,.052),(x,.746,.052))
        bone('tips_'+side,'fingers_'+side,(x,.746,.052),(x,.704,.052))
    bpy.ops.object.mode_set(mode='OBJECT')
    obj.parent=rig
    obj.modifiers.new('Skin','ARMATURE').object=rig
    path=ROOT/(key+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False,
                              export_texcoords=False,export_tangents=False,export_yup=True)
    info=json.loads(path.read_bytes()[20:20+struct.unpack_from('<I',path.read_bytes(),12)[0]])
    tris=sum(info['accessors'][p['indices']]['count']//3 for p in info['meshes'][0]['primitives'])
    spec=dict(id=key,display_name=key.capitalize(),rig='wayward_adult_v1',model=path.name,
              scale=scale,height_m=round(obj.dimensions.z,3),triangles=tris)
    (ROOT/(key+'.json')).write_text(json.dumps(spec,indent=2)+'\n')
    print(spec)


# The control cages are temporary. The generator writes complete LOD families.
with tempfile.TemporaryDirectory(prefix="wayward-adults-") as work:
    ROOT = Path(work)
    for key,female,shoulder,scale in [('mara',True,.188,.925),('leo',False,.212,1.)]:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        skin=material('Skin','b87550' if female else 'e1a077')
        hair=material('Hair','35222a' if female else '603c2c')
        lip=material('Lips','903e3d' if female else 'aa5241')
        white=material('Eye','fbf3e5')
        iris=material('Iris','704331' if female else '3c6966')
        brass=material('Gold','dba851')
        export(key,scale)
    subprocess.run(['node', str(SOURCE.with_name('people_lod.mjs')), work, str(DESTINATION)], check=True)
