"""Check all modules, then optionally refresh the disposable Godot copies."""
from pathlib import Path
import argparse, json, re, struct, shutil, math
root = Path(__file__).resolve().parents[1]
project = root.parent/'godot/asset_test'
args=argparse.ArgumentParser()
args.add_argument('--sync',action='store_true')
sync=args.parse_args().sync
palette=json.loads((root/'reference/palette.json').read_text())
items={}
files={}
def check(ok,msg):
    if not ok:
        raise ValueError(f'{path}: {msg}')

for path in sorted((root/'library').rglob('*.json')):
    s=json.loads(path.read_text())
    key=path.stem
    check(key==s['id'] and re.fullmatch('[a-z][a-z0-9_]*',key) and key not in items,'id')
    check(s['category']==path.parent.name and s['model']==key+'.glb','path')
    check(s['style']=='wayward_stylised_01' and s['version']>=1,'style/version')
    staff=s.get('family')=='staff_quarters'
    check(s['collision']=='box' and s['rotation_step']==90,'placement')
    tile=s['placement']=='surface'
    w,h,d=s['dimensions_m']
    check((staff and s['placement']=='object' and min(w,h,d)>0 and s['connections']=='freestanding') or w==1 and (tile and h==.1 and d==1 and s['connections']=='square_1000' or
          s['placement']=='edge' and d==.2 and h>0 and s['connections']=='edge_200'),'socket')
    model=path.with_suffix('.glb')
    raw=model.read_bytes()
    magic,v,size,n,typ=struct.unpack_from('<4sIIII',raw)
    check(magic==b'glTF' and v==2 and size==len(raw) and typ==0x4e4f534a,'header')
    doc=json.loads(raw[20:20+n])
    check(len(doc['nodes'])==1 and set(doc['nodes'][0])=={'name','mesh'},'apply transforms')
    check((not doc.get('images') or staff and all('bufferView' in im for im in doc['images'])) and len(doc['buffers'])==1 and 'uri' not in doc['buffers'][0],'embedded geometry only')
    mats=sorted(m['name'] for m in doc['materials'])
    check(mats==s['materials'] and (staff or set(mats)<=palette.keys()),'materials')
    vertices=[]
    triangles=0
    for p in doc['meshes'][0]['primitives']:
        a=doc['accessors'][p['attributes']['POSITION']]
        view=doc['bufferViews'][a['bufferView']]
        offset=28+n+view.get('byteOffset',0)+a.get('byteOffset',0)
        for i in range(a['count']):
            vertices.append(struct.unpack_from('<3f',raw,offset+i*view.get('byteStride',12)))
        triangles+=doc['accessors'][p['indices']]['count']//3
    check(0<triangles==s['triangles']<=(20000 if staff else 2000),'triangle count')
    for coords,low,high in zip(zip(*vertices),[-w/2,-h if tile else 0,-d/2],[w/2,0 if tile else h,d/2]):
        check(all(map(math.isfinite,coords)) and abs(min(coords)-low)<.0001 and abs(max(coords)-high)<.0001,'bounds or origin')
    items[key]=s
    files[key]=model
check(set(files.values())==set((root/'library').rglob('*.glb')),'missing sidecar')
print('Verified',len(items),'GLBs')
if sync:
    # The editor and Studio are separate projects and draw the same fabrics.
    for shared in ('layers.gd','bedding.gd','cloth.gd','cloth_heaps.gd','broadcast.gd','spa_water.gd','mud.gd','flex.gd','loft.gd'):
        shutil.copyfile(root/'character_editor'/shared,root/'map_editor'/shared)
    kit=root/'library/architecture/wall_kit'
    runtime=root/'map_editor/wall_kit'
    runtime.mkdir(exist_ok=True)
    for source in kit.iterdir():
        if source.suffix in ['.tscn','.gdshader','.gd']:
            shutil.copyfile(source,runtime/source.name)
    from layout import joins
    out=project/'assets'
    out.mkdir(exist_ok=True)
    data=dict(items=items,joins=joins())
    for row in data['joins']:
        assert row[0] in items and row[4]%90==0
    for name,model in files.items():
        shutil.copyfile(model,out/model.name)
    (out/'catalog.json').write_text(json.dumps(data,indent=None,separators=(',',':')).replace('],[','],\n[')+'\n')
    print('Refreshed',out)
