"""Author and register six defensive kits on the original voxel grid. Use --bake to render."""
import argparse
import math
import subprocess
import sys
from pathlib import Path
from make_models import ASSETS, Brush, catalog, model, person
from voxel import BASE
from ramraid.common import read_json, write_json
from ramraid.defence_sets import SETS

# Building fabric, structure, livery, trim, role, projectile and display names.
STYLE = {
    "crown": ("oak", "thatch", "burgundy", "grain", "sword", "bolt", "Sheaf swordsman", "Tithe arbalist", "Harrow teeth", "Sheaf loft", "Sheaf mantlet"),
    "harebell": ("darkwood", "sage", "teal", "linen", "spear", "fire", "Ford spearman", "Pitchreed archer", "Reedbed stakes", "Ferry lookout", "Osier screen"),
    "briar": ("bark", "leafdark", "green", "rye", "pike", "bolt", "Antler pikeman", "Grove arbalist", "Thorn hurdle", "Coppice blind", "Woven deer hurdle"),
    "iron": ("flint", "iron", "indigo", "silver", "sword", "bolt", "Forge swordsman", "Riveter arbalist", "Riveter’s saw", "Foundry gantry", "Boiler shield"),
    "ember": ("clay", "copper", "petrol", "saffron", "pike", "fire", "Kiln pikeman", "Cinder fire archer", "Cinder wheel", "Kiln balcony", "Glazed mantlet"),
    "blackthorn": ("slate", "chalk", "velvet", "orchid", "spear", "fire", "Sable spearman", "Vesper fire archer", "Winter rose blades", "Vesper belfry", "Vesper shield"),
}


def pennon(b, x, y, z, cloth, trim, length=9):
    b.line((x, y, z-6), (x, y, z+9), 0.9, "darkwood")
    for j in range(length):
        k = y + round(math.sin(j*.63))
        b.box(x+j, k, z+3+j//3, x+j, k, z+8, cloth, j%3)
        b.dot(x+j, k-1, z+7, trim)
    b.dot(x, y, z+10, "brass")


def soldier(name, theme, weapon, phase, attack=False):
    wood, roof, cloth, trim, *_ = STYLE[theme]
    b = person("porter", phase)
    dyes = {BASE[src]+i: BASE[dst]+i for src,dst in
            (("linen",cloth),("burgundy",roof)) for i in range(3)}
    b.vox = {p: dyes.get(col,col) for p,col in b.vox.items()}
    b.ell(0, 0, 18, 3.3, 3.4, 2.6, roof if theme in ("briar","ember") else "steel")
    b.box(-3, -3, 17, 3, -2, 18, cloth)
    b.box(-2, -3, 8, 2, -3, 14, cloth)
    b.line((-2,-3,14),(2,-3,8),.85,trim)
    b.dot(0,-2,7,"brass")
    if theme == "briar":
        for side in (-1,1):
            b.line((side*2,0,19),(side*5,-1,24),.82,"cut")
            b.dot(side*5,0,22,"rye")
    elif theme == "iron":
        b.ell(0,2,19,2,1.5,2,"brass")
        b.dot(0,3,19,"saffron")
        for x in (-4,4):
            b.ell(x,0,12,1.6,2.4,2,"steel")
    elif theme == "ember":
        b.line((0,0,19),(1,-2,24),1.3,"ember")
    elif theme == "blackthorn":
        b.line((0,0,19),(-1,-2,24),1.3,"velvet")
        b.dot(-2,-3,24,"orchid")
    else:
        b.line((0,-1,19),(-2,-4,22),1.1,trim)
    if weapon in ("sword","spear","pike"):
        # Shield motifs and exaggerated weapon silhouettes remain legible in the chase view.
        b.ell(-4,2,10,2.3,2.0,4.7,cloth)
        b.line((-6,2,10),(-3,3,10),1.0,trim)
        b.ell(-5,3,11,1.2,1.0,1.1,"brass")
        tip = (5,17,13) if attack else (5,6,24)
        if weapon == "sword":
            b.line((4,3,12),tip,1.35,"silver")
            b.line((2,4,14),(6,4,14),1,"brass")
        else:
            tip = (5,25 if weapon=="pike" else 20,12) if attack else (4,12 if weapon=="pike" else 8,29)
            b.line((4,-3,7),tip,.97,"honey")
            b.line(tip,(tip[0],tip[1]+(4 if attack else 1),tip[2]+(0 if attack else 4)),1.25,"silver")
            b.box(3,tip[1]-2,tip[2]-3,5,tip[1],tip[2]-2,cloth)
    elif weapon == "bolt":
        b.line((1,-2,10),(1,10,14),1.35,wood)
        b.line((-5,6,13),(1,8,14),1.23,"steel")
        b.line((1,8,14),(7,6,13),1.23,"steel")
        b.line((-5,6,13),(7,6,13),.7,"linen")
        b.line((1,3,14),(1,11,15),.7,"silver")
        b.box(-3,-4,8,-1,-3,14,"hide")
    else:
        b.line((-4,5,8),(-4,8,14),1,"honey")
        b.line((-4,8,14),(-4,5,21),1,"honey")
        b.line((-4,5,8),(-4,5,21),.7,"linen")
        b.line((-1,1,13),(-2,10,13),.9,"cut")
        b.ell(-2,10,14,1.7,1.6,2,"ember")
        b.dot(-2,10,16,"saffron")
        for x in (-2,0,2):
            b.line((x,-3,10),(x,-4,18),.86,"oak")
            b.dot(x,-4,18,"marigold")
    return b


def shield(theme):
    wood, roof, cloth, trim, *_ = STYLE[theme]
    b = Brush()
    for x in (-9,9):
        b.box(x-2,-6,0,x+2,6,2,wood)
        b.line((x,-4,1),(x,1,12),1.3,wood)
    for x in range(-12,13):
        z = 17-abs(x)//4
        if theme=="blackthorn":
            z += 5 if abs(x)<3 or abs(x)>9 else 0
        if theme in ("iron","ember"):
            z += round(3*math.cos(x*.15))
        for level in range(3,z+1):
            y=round(x*x/88)
            mat = wood if theme in ("crown","briar","harebell") else roof
            if theme in ("harebell","briar"):
                mat = "honey" if (level+(x//4)%2)%4==0 else wood
            if level in (4,z) or (abs(x) in (10,11) and theme in ("iron","ember")):
                mat=trim
            b.box(x,y-1,level,x,y+1,level,mat,(x//4+level//5)%3)
    b.box(-3,-2,7,3,-2,14,cloth)
    b.line((-2,-3,10),(0,-3,13),.9,trim)
    b.line((0,-3,13),(2,-3,10),.9,trim)
    return b


def tower(theme):
    wood,roof,cloth,trim,*_ = STYLE[theme]
    b=Brush()
    for x in (-12,12):
        for y in (-9,9):
            b.box(x-3,y-3,0,x+3,y+3,3,"stone")
            b.box(x-2,y-2,4,x+2,y+2,28,wood)
            if theme in ("iron","blackthorn","ember"):
                for z in (6,17,24):
                    b.box(x-3,y-3,z,x+3,y+3,z+1,roof)
            b.box(x-1,y-1,29,x+1,y+1,35,wood)
    for x in (-12,12):
        b.line((x,-9,5),(x,9,25),1.5,wood)
        b.line((x,9,5),(x,-9,25),1.5,wood)
    for j in range(-15,15,3):
        b.box(j,-12,26,j+2,12,28,"plank",(j//3)%3)
    for y in (-10,10):
        b.box(-15,y-1,29,15,y+1,31,wood)
        for x in (-13,-8,8,13):
            b.box(x-1,y-1,32,x+1,y+1,34,roof)
    b.box(-6,-12,22,4,-12,30,cloth)
    for x in range(-6,5):
        b.box(x,-12,20+abs(x+1)//2,x,-12,22,cloth)
    b.line((-4,-13,26),(-1,-13,23),1,trim)
    b.line((-1,-13,23),(2,-13,26),1,trim)
    if theme in ("crown","briar","harebell"):
        for x in (-13,13):
            b.box(x-1,8,31,x+1,10,43,wood)
        for y in range(2,15):
            z=44-(y-6)//3
            b.box(-16,y,z,16,y,z+1,roof,(y//3)%3)
        if theme=="briar":
            for x in (-13,10):
                b.ell(x,8,43,6,5,3,"leaf")
    elif theme=="ember":
        for x in (-13,13):
            b.ell(x,9,35,3.5,3.5,3,"copper")
            b.ell(x,9,38,1.8,1.8,3,"ember")
    elif theme=="blackthorn":
        for x in (-13,13):
            for i in range(5):
                b.box(x-3+i*.55,7+i*.55,34+i*2,x+3-i*.55,13-i*.55,35+i*2,"slate")
    else:
        b.box(-17,8,33,16,10,36,"iron")
        for x in range(-15,16,5):
            b.dot(x,7,35,"silver")
    pennon(b,-12,8,38,cloth,trim)
    return b


def warning(b,x,y):
    b.box(x-1,y,0,x+1,y+1,10,"char")
    for dx in range(-4,5):
        h=4-abs(dx)
        b.box(x+dx,y-1,9-h,x+dx,y-1,9+h,"marigold")
    b.box(x,y-2,8,x,y-2,11,"char")
    b.dot(x,y-2,6,"char")


def hazard(theme, phase=0):
    wood,roof,cloth,trim,*_=STYLE[theme]
    b=Brush()
    rotor=theme in ("iron","ember","blackthorn")
    if rotor:
        for x in (-10,10):
            b.box(x-2,-11,0,x+2,11,3,wood)
        b.box(-12,-7,3,12,7,5,wood)
        b.ell(0,0,8,6,6,6,roof)
        for x in (-10,-6,-2,2,6,10):
            b.box(x,-8,3,x+1,-7,5,"marigold" if x%8 else "char")
        blades={"iron":6,"ember":4,"blackthorn":5}[theme]
        for j in range(blades):
            a=math.tau*(j+phase/4)/blades
            for k in range(4,17):
                curl=a + (k-4)*(.039 if theme=="blackthorn" else .019)
                x,y=math.cos(curl)*k,math.sin(curl)*k
                w=1.4 if k>13 else 2.4
                b.ell(x,y,11+int(k>12),w,w,1.3,"silver" if k>12 else "copper" if theme=="ember" else "steel")
                if theme=="iron" and k%3==0:
                    b.dot(x-math.sin(curl)*3,y+math.cos(curl)*3,12,"silver")
        b.ell(0,0,12,4.3,4.3,2.5,trim)
    else:
        for y in (-6,5):
            b.box(-15,y-2,1,15,y+2,4,wood)
            for x in range(-14,15,5):
                b.box(x,y-2,2,x+1,y-2,4,"marigold")
        for j,x in enumerate((-12,-6,0,6,12)):
            for y in (-3,5):
                high=14+(j%2)*4+(2 if theme=="briar" else 0)
                side=2 if j%2 else -2
                b.line((x,y,3),(x+side,y-4,high-3),1.65,"darkwood" if theme=="briar" else "iron")
                b.line((x+side,y-4,high-3),(x+side,y-7,high+1),1.05,"silver")
                if theme=="briar":
                    b.line((x,y-2,6),(x-side*2,y-4,10),1.05,"cut")
        if theme=="harebell":
            for x in (-15,14):
                b.line((x,4,0),(x+1,4,11),1.1,"sage")
    warning(b,13,-8)
    return b


def furnish_keep(kits, specs, family, theme, ids):
    """Fit the guard positions into clear floor space beside each authored gate approach."""
    keep = kits[family+"_keep"]
    members = [m for m in keep["members"] if not m.get("field_garrison")]
    keep["members"] = members
    doors = sorted((m["y"], m["x"]) for m in members if m["piece"].endswith("_gate")
                   or m["piece"] == "stakegate")
    throne = next(m for m in members if m["piece"].endswith("_throne"))
    doors.append((throne["y"], throne["x"]))
    def clear(x, y, w, h):
        for m in members:
            spec = specs[m["piece"]]
            if not spec["solid"] or m.get("z", 0) > 2.8:
                continue
            sw, sh = spec["footprint"]
            if m.get("r",0) % 180:
                sw, sh = sh, sw
            if abs(x-m["x"]) < (w+sw)/2+.35 and abs(y-m["y"]) < (h+sh)/2+.35:
                return False
        return True
    def add(key, x, y, **etc):
        members.append(dict(piece=key, x=x, y=y, field_garrison=True, **etc))
    # A gallery on one flank, a visible trap on the other; a reserve guards the inner court.
    jobs = [("gallery",0,-1),("trap",0,1),("melee",len(doors)-2,-1),("screen",len(doors)-2,1)]
    if len(doors)>3:
        jobs.extend([("trap",1,-1),("melee",1,1)])
    for index,(job, bay, side) in enumerate(jobs):
        y0,x0=doors[bay]
        y1,x1=doors[bay+1]
        key={"gallery":ids.platform,"trap":ids.trap,"melee":ids.melee,"screen":ids.screen}[job]
        w,h=specs[key]["footprint"]
        placed=False
        for progress in (.42,.60,.28,.75,.50):
            y=round(y0 + (y1-y0)*progress,1)
            for reach in (6.2,8.5,5.0,10.0):
                x=round(x0+(x1-x0)*progress+side*reach,1)
                if not clear(x,y,w,h):
                    continue
                if job=="gallery":
                    name="field_gallery_"+str(index)
                    add(key,x,y,id=name)
                    add(ids.ranged,x,y,z=2.9,r=180,supports=[name])
                else:
                    add(key,x,y,r=180 if job=="melee" else 0)
                placed=True
                break
            if placed:
                break


def build():
    kits=read_json(ASSETS/"prefabs.json")
    for i,(theme,ids) in enumerate(SETS.items()):
        wood,roof,cloth,trim,close,missile,*titles=STYLE[theme]
        group=("Crown Tithe","Harebell Ford","Hartwood","Ironfast","Cinder Crown","Winterthorn")[i]+" defences"
        for key,name,weapon,ranged in ((ids.melee,titles[0],close,False),(ids.ranged,titles[1],missile,True)):
            poses=[soldier(key,theme,weapon,p) for p in (0,1,3)]
            poses.append(soldier(key,theme,weapon,1,True))
            model(key,name,poses[0],[.8,.72],3+i*.65,38+i*9,"cloth",group,
                  behavior="archer" if ranged else "soldier",angles=8,parts=0,animated=poses[1:])
            if ranged:
                catalog[key].update(projectile=missile,bow_reach=17+i,bow_reload=3.25-i*.09)
            else:
                catalog[key]["melee"]=close
        model(ids.platform,titles[3],tower(theme),[3.05,2.4],20+i*5,96+i*17,
              "wood" if i<3 else "stone",group,parts=8)
        catalog[ids.platform].update(cover_height=3.2,occludes_ram=True)
        model(ids.screen,titles[4],shield(theme),[2.6,1.15],6+i*2.3,45+i*7,
              "wood" if i<3 else "metal",group,parts=5)
        catalog[ids.screen]["cover_height"]=1.75
        rotor=i>=3
        poses=[hazard(theme,p) for p in range(4 if rotor else 1)]
        model(ids.trap,titles[2],poses[0],[3.45,3.4] if rotor else [3.15,2.1],14+i*4,82+i*12,
              "metal" if rotor else "wood",group,parts=7,animated=poses[1:])
        catalog[ids.trap]["hazard"]="blade" if rotor else "spikes"
        if rotor:
            catalog[ids.trap]["cycle_hz"]=10
        kits[theme+"_sentry_gallery"]={"name":titles[3]+" garrison","members":[
            {"piece":ids.platform,"x":0,"y":0,"id":"gallery"},
            {"piece":ids.ranged,"x":0,"y":0,"z":2.9,"r":180,"supports":["gallery"]}]}
        kits[theme+"_road_picket"]={"name":titles[0]+" picket","members":[
            {"piece":ids.screen,"x":0,"y":0,"r":0},{"piece":ids.melee,"x":-2.3,"y":.7,"r":180}]}
    old=read_json(ASSETS/"catalog.json")
    old.update(catalog)
    for key in ("guard", "soldier", "briar_warden", "iron_warden", "ember_warden", "blackthorn_warden"):
        old[key]["melee"] = "spear"
    for family, (theme, ids) in zip(("tithe","ford","briar","iron","ember","blackthorn"), SETS.items()):
        furnish_keep(kits, old, family, theme, ids)
    write_json(ASSETS/"catalog.json",old)
    write_json(ASSETS/"prefabs.json",kits)
    return list(catalog)


if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--bake",action="store_true")
    args=ap.parse_args()
    ids=build()
    print(f"Built {len(ids)} defensive models and 12 field assemblies.",flush=True)
    if args.bake:
        subprocess.run([sys.executable,str(Path(__file__).with_name("bake_sprites.py")),*ids],check=True)
