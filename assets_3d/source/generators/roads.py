"""Bake metre tiles and editable road stamps from the existing road and lawn textures."""
import base64, io, json, math
import numpy as np
from PIL import Image
from kit_recipe import root,asset,part,parts
folder=root/'terrain/roads'
def read(file):
    return np.array(Image.open(io.BytesIO(base64.b64decode(json.loads(file.read_text())['texture']))).resize((96,96)).convert('RGB'))

def encode(rgb):
    out=io.BytesIO()
    Image.fromarray(rgb).save(out,'JPEG',quality=83)
    return base64.b64encode(out.getvalue()).decode()

extras={}
def tile(key,label,rgb,stamp=None,title=None):
    if not stamp:
        extras[key]=encode(rgb)
        return
    def mesh(v,s):
        part(0,-.1,0,1,.099,1,'555357')
        part(0,-.001,0,1,.001,1,'ffffff','floor_print')
        parts[-1].append(.85)
    asset(key,label,'terrain/roads','outdoor road',mesh,placement='surface',texture=encode(rgb))
    file=folder/(key+'.kit')
    data=json.loads(file.read_text())
    data.update(stamp=stamp,stamp_title=title)
    if extras:
        data['stamp_textures']=extras.copy()
        extras.clear()
    file.write_text(json.dumps(data,separators=(',',':'))+'\n')

y,x=(np.indices((96,96))+.5)/96
grass=read(root/'terrain/lawns/lawn_spring.kit')
for material in ('asphalt','weathered'):
    prefix='road_'+material+'_'
    base=read(folder/(prefix+'plain.kit'))
    def paint(mask,lawn=False):
        image=base.copy()
        image[mask]=[237,233,211]
        image[lawn]=grass[lawn]
        return image
    for width in (3,7):
        mid=width//2
        key=prefix+str(width)+'m_'
        name=material.title()+' '+str(width)+' m · '
        def road():
            return [[prefix+('centre_dash' if i==mid else 'plain'),0] for i in range(width)]
        rows=[road() for _ in range(8)]
        rows[0][mid]=[key+'straight',0]
        tile(key+'straight',name+'Straight',read(folder/(prefix+'centre_dash.kit')),rows,'Straight · %d × 8 m'%width)
        # Turn from north to west around the top-left corner. Empty cells preserve previous paint.
        n=width+1
        rows=[]
        images={}
        for j in range(n):
            row=[]
            for i in range(n):
                r=np.hypot(x+i,y+j)
                if r.min()>n:row.append([]);continue
                arc=np.arctan2(y+j,x+i)*round(math.pi*(mid+1.5)/2)*2/math.pi
                line=(abs(r-(mid+1.5))<.055)&(abs(arc%1-.5)<.32)
                lawn=(r<1)|(r>n)
                id=prefix+'plain'
                if line.any() or lawn.any():
                    id=key+('bend' if i==mid+1 and j==0 else 'arc_%d_%d'%(i,j))
                    images[id]=paint(line,lawn)
                row.append([id,0])
            rows.append(row)
        for id,img in sorted(images.items()):
            tile(id,name+'Bend',img,rows if id==key+'bend' else None,'Bend · %d × %d m'%(n,n))
        # Through road with a three-metre branch to the right and a give-way line.
        rows=[road() for _ in range(7)]
        for j in range(2,5):
            rows[j]+=[[key+'give_way',0],[prefix+'plain',0],[prefix+'plain',0]]
        rows[1]+=[[key+'junction',0]]
        rows[5]+=[[key+'junction',1]]
        for j in range(7):rows[j]+=[[] for _ in range(width+3-len(rows[j]))]
        tile(key+'give_way',name+'Give way',paint((abs(x-.24)<.06)&(y% .5<.32)))
        tile(key+'junction',name+'Side turning',paint(False,np.hypot(x-1,y)<=1),rows,'Turning · %d × 7 m'%(width+3))
        # Parallel pull-off with two diagonal tapers, six metres of usable kerb.
        rows=[road() for _ in range(10)]
        for j in range(10):
            for k in range(2):
                t=min(j,9-j)
                if t<k:item=[]
                elif t==k:item=[key+'bay' if j<5 else key+'exit',0]
                else:item=[key+'edge' if k else prefix+'plain',0]
                rows[j].append(item)
        tile(key+'edge',name+'Parking edge',paint(abs(x-.90)<.05))
        tile(key+'exit',name+'Parking exit',paint(abs(x+y-.9)<.055,x+y>1))
        tile(key+'bay',name+'Parking bay',paint(abs(x-y+.1)<.055,x>y),rows,'Pull-off · %d × 10 m'%(width+2))
