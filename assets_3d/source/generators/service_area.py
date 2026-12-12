"""Original metre-scale service-area equipment and fixtures (+Z is front)."""
import base64
import io
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw
from kit_recipe import asset, part

root=Path(__file__).resolve().parents[2]
steel='a3aba8'
iron='384347'
wood='ae8159'
ivory='e6e0cc'
blue='617d87'
def add(key,title,category,draw,tags,**options):
    asset(key,title,category,'indoor service-area '+tags,draw,**options)

def head(x,y,z):
    part(x,y,z,.03,.21,.03,steel,'round')
    part(x,y+.18,z+.07,.032,.032,.16,steel)
    part(x,y+.15,z+.15,.12,.032,.12,steel,'round')
    part(x,y+.148,z+.15,.10,.006,.10,iron,'round')
def shower(width,count):
    part(0,0,0,width,.065,.89,ivory)
    for side in [-1,1]:
        part(side*(width/2-.018),.065,0,.036,.045,.89,ivory)
        part(side*(width/2-.015),.10,0,.018,1.88,.86,'9cbfc1')
        for z in [-.422,.422]:part(side*(width/2-.018),.07,z,.028,1.95,.028,steel)
        part(side*(width/2-.018),1.98,0,.03,.034,.87,steel)
    part(0,.065,-.43,width,1.95,.025,'aebdb6')
    for i in range(count):
        x=width*((i+.5)/count-.5)
        head(x,1.72,-.397)
        part(x,1.03,-.395,.15,.04,.06,steel)
        part(x,.066,.12,.096,.004,.096,iron,'round')
    part(-width*.28,.10,.423,width*.42,1.88,.012,'9cbfc1')
for width,n,key in [(.90,1,'single'),(1.65,2,'double')]:
    add('shower_'+key,key.title()+' shower cubicle','architecture/plumbing',lambda v,s:shower(width,n),'bathroom washroom')
add('shower_head','Shower head','architecture/plumbing',lambda v,s:head(0,0,.018),'bathroom shower wall',placement='wall')
def buttons(v,s):
    part(0,0,.014,.145,.29,.028,steel)
    for i in range(2):
        part(0,.048+i*.127,.031,.084,.08,.012,iron,'padded')
        for j in range(4):part(0,.072+i*.126+j*.008,.039,.016+.008*(j if i==0 else 3-j),.009,.003,'dec995')
add('lift_buttons','Elevator call buttons','architecture/electrical',buttons,'elevator lift wall',placement='wall')
def table(v,s):
    worn=v=='Tatty'
    for x in [-.60,.60]:
        for z in [-.32,.32]:part(x,0,z,.064,.72,.064,'866a50' if worn else wood)
    for z in [-.32,.32]:part(0,.58,z,1.25,.12,.034,wood)
    for i in range(5):part(0,.70,-.32+i*.16,1.38,.046,.158,(['a28a71','998268','ad9177'] if worn else ['ba9068','b68c64','bf966e'])[i%3])
    if worn:
        for i in range(7):part(.20+i*.024,.746,.08-i*.019,.14-i*.011,.001,.004,'7b6c57','box',22)
add('work_table','Wooden table','furniture/tables',table,'wood table workshop',variants=('Clean','Tatty'))
def vhs(v,s):
    part(0,0,0,.42,.078,.28,iron,'padded')
    part(-.046,.035,.139,.245,.03,.008,'242829')
    part(-.046,.058,.145,.204,.002,.003,steel)
    part(.134,.042,.14,.083,.025,.005,'273b37')
    for i in range(4):
        part(.107+i*.016,.05,.144,.009,.008,.002,'86b6a6')
        part(.091+i*.021,.016,.14,.014,.01,.009,steel)
    for i in range(8):part(-.11+i*.025,.077,-.055,.014,.002,.07,'292e30')
add('vhs_deck','VHS video cassette recorder','electronics/media',vhs,'vcr tape player video')
def locker(v,s):
    for x in [-.205,.205]:part(x,0,0,.018,1.69,.45,blue)
    part(0,0,-.216,.40,1.69,.018,blue)
    for y in [.06,1.30,1.67]:part(0,y,0,.41,.018,.45,blue)
    opened=s=='Open'
    def front(x,y,z,w,h,d,c):
        if opened:part(-.199+z,y,.224+x+.199,d,h,w,c)
        else:part(x,y,.225+z,w,h,d,c)
    front(0,.06,0,.397,1.60,.020,blue)
    for i in range(6):front(0,1.35+i*.037,.011,.25,.012,.005,iron)
    front(.145,.84,.02,.032,.104,.035,steel)
    front(0,1.22,.012,.088,.028,.004,ivory)
    part(0,1.18,-.02,.38,.018,.018,steel)
add('gym_locker','Steel changing-room locker','furniture/storage',locker,'gym locker metal',states=('Closed','Open'))
def toolbox(v,s):
    part(0,0,0,.47,.19,.23,'ab543f','padded')
    part(0,.185,0,.475,.055,.235,'bf694c','padded')
    for x in [-.105,.105]:part(x,.239,0,.021,.046,.027,iron)
    part(0,.28,0,.23,.023,.028,iron)
    for x in [-.16,.16]:part(x,.156,.118,.03,.055,.009,steel)
add('tool_case','Steel toolbox','props/tools',toolbox,'tools toolbox workshop')
def crate(v,s):
    part(0,0,0,.69,.055,.49,wood)
    for i in range(3):
        y=.055+i*.089
        for sign in [-1,1]:
            part(sign*.33,y,0,.03,.081,.49,wood)
            part(0,y,sign*.23,.64,.081,.03,'b58d63')
    part(-.08,.055,0,.32,.213,.25,iron)
    for i in range(3):
        part(-.17+i*.098,.267,0,.088,.086,.088,steel,'round')
        part(-.17+i*.098,.353,0,.057,.004,.057,iron,'round')
    for i in range(4):part(.18,.055+i*.044,.03,.14,.043,.14,steel if i%2 else iron,'round')
add('engine_crate','Crate of engine parts','props/containers',crate,'workshop engine spares')
def stack(timber):
    for x in [-.38,.38]:part(x,0,0,.10,.075,.62,wood)
    for i in range(4):part(0,.075,-.225+i*.15,1.12,.025,.142,wood)
    for j in range(5):
        if timber:
            for i in range(4):part(.012*((i+j)%3),.10+j*.052,-.21+i*.14,1.36,.052,.13,['c39c6f','ba9164','aa8055'][(i+j)%3])
        else:
            for i in range(4):
                for k in range(3):part(-.37+i*.244+.02*(j%2),.10+j*.071,-.16+k*.16,.238,.071,.153,['b0664d','a55e49','bb7756'][(i+j+k)%3])
for key,kind in [('brick_stack','Bricks'),('timber_stack','Timber')]:
    add(key,kind+' on pallet','props/building_materials',lambda v,s:stack(kind=='Timber'),'construction wood lumber' if kind=='Timber' else 'construction bricks')
for dirty in [False,True]:
    rng=random.Random(193)
    img=Image.new('RGB',(256,256))
    pix=img.load()
    for y in range(256):
        for x in range(256):
            edge=min(x%64,63-x%64,y%64,63-y%64)
            stain=(10+8*math.cos(x*math.tau/128+math.sin(y*math.tau/256)))*(1+math.exp(-edge/5)) if dirty else 0
            base=(132,133,124) if edge<2 else (203,203,188)
            noise=rng.gauss(0,2)
            pix[x,y]=tuple(max(0,int(c+noise-stain)) for c in base)
    out=io.BytesIO();img.save(out,format='JPEG',quality=90)
    def floor(v,s):
        part(0,-.1,0,1,.099,1,'85857c')
        part(0,-.001,0,1,.001,1,'ffffff','floor_print')
    img.thumbnail((80,80));icon=io.BytesIO();img.save(icon,format='PNG')
    add('floor_tile_'+('dirty' if dirty else 'clean'),('Dirty' if dirty else 'Clean')+' ceramic floor tiles','terrain/tiles',floor,'bathroom tiled floor',placement='surface',texture=base64.b64encode(out.getvalue()).decode(),icon=base64.b64encode(icon.getvalue()).decode())

def double_door(sliding):
    key='lift_door' if sliding else 'workshop_double'
    width=1.62 if sliding else 1.90
    height=2.22
    sections=[]
    nodes=[]
    for name,c in [('Steel',steel),('Enamel',blue),('Dark',iron),('Brass','b69b60')]:
        rgb=[(int(c[i:i+2],16)/255)**2.2 for i in (0,2,4)]
        sections.append(f'[sub_resource type="StandardMaterial3D" id="{name}"]\nalbedo_color = Color({rgb[0]}, {rgb[1]}, {rgb[2]}, 1)\nmetallic = 0.45\nroughness = 0.43')
    def box(name,parent,at,size,mat):
        sections.append(f'[sub_resource type="BoxMesh" id="{name}"]\nsize = Vector3{size}\nmaterial = SubResource("{mat}")')
        nodes.append(f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\nposition = Vector3{at}\nmesh = SubResource("{name}")')
    nodes.append(f'[node name="{key}" type="Node3D"]')
    for i,side in enumerate([-1,1]):
        box('Jamb'+str(i),'.',(side*(width/2-.025),height/2,0),(.05,height,.22),'Dark')
    box('Header','.',(0,height-.035,0),(width,.07,.23),'Dark')
    w=(width-.105)/2
    for i,side in enumerate([-1,1]):
        leaf='Panel'+str(i)
        nodes.append(f'[node name="{leaf}" type="Node3D" parent="."]\nposition = Vector3({side*w}, 0, 0)')
        x=-side*w/2
        box('Slab'+str(i),leaf,(x,1.075,0),(w-.003,2.14,.045),'Steel' if sliding else 'Enamel')
        for j,face in enumerate([-1,1]):
            if sliding:
                for k in range(3):box(f'Reed{i}{j}{k}',leaf,(x+side*(.18+.014*k),1.075,face*.024),(.006,2.08,.003),'Dark')
            else:
                box(f'Kick{i}{j}',leaf,(x,.22,face*.025),(w-.046,.36,.006),'Steel')
                box(f'Handle{i}{j}',leaf,(-side*(w-.085),1.04,face*.046),(.029,.24,.056),'Brass')
    (root/'library/architecture/wall_kit'/(key+'.tscn')).write_text('[gd_scene format=3]\n\n'+'\n\n'.join(sections+nodes)+'\n')
    panels='<path d="M29 16v62m3-62v62m32-62v62m3-62v62" stroke="#899392"/>' if sliding else '<path d="M41 43v9m14-9v9" stroke="#d4b06a" stroke-width="3"/><path d="M16 67h30v12H16zm34 0h30v12H50z" fill="#a6aeaa"/>'
    (root/'map_editor/object_icons'/(key+'.svg')).write_text('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96"><path fill="#374447" d="M9 8h78v76H9z"/><path fill="'+('#b9c1bd' if sliding else '#617d87')+'" d="M14 14h32v67H14zm36 0h32v67H50z"/>'+panels+'</svg>\n')
double_door(False)
double_door(True)
