"""Illustrated board renderer, using the supplied transparent wildlife tokens.

All Tk images are created on the UI thread. Source art is never modified; leaf
and apparatus sprites are cropped from the supplied atlases in memory.
"""
from __future__ import annotations

from collections import OrderedDict
from pathlib import Path
import math
import random
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageTk

HERE = Path(__file__).resolve().parent
RESAMPLE = Image.Resampling.LANCZOS
TOKEN_FILES = {
    'guinea': 'counter_guinea.png', 'chicken': 'counter_chicken.png',
    'duck': 'counter_duck.png', 'starling': 'counter_starling.png',
    'meerkat': 'counter_meerkat.png', 'dragon': 'counter_dragon.png',
    'locust': 'counter_locust.png', 'robin': 'counter_tobin.png',
    'lark': 'counter_lark.png', 'bat': 'counter_bat.png',
}


def _trim(image):
    box = image.getchannel('A').getbbox()
    return image.crop(box) if box else image


def _blend(a, b, amount):
    amount = max(0.0, min(1.0, amount))
    av, bv = tuple(int(a[n:n+2], 16) for n in (1, 3, 5)), tuple(int(b[n:n+2], 16) for n in (1, 3, 5))
    return '#%02x%02x%02x' % tuple(round(x + (y-x)*amount) for x, y in zip(av, bv))


def _procedural(kind, level=1):
    """Small hand-drawn apparatus symbols at twice their display resolution."""
    im = Image.new('RGBA', (160, 160)); d = ImageDraw.Draw(im)
    if kind == 'catapult':
        d.ellipse((19, 116, 143, 142), fill='#152d20aa')
        if level == 1:
            d.polygon([(22,108),(124,108),(140,124),(20,124)], fill='#9a643a', outline='#dfbd7d')
            d.line((40,108,65,79,92,108), fill='#d5ae68', width=9)
            d.polygon([(32,76),(119,47),(125,65),(38,94)], fill='#ce9c50', outline='#f0cf91')
        elif level < 5:
            d.polygon([(40,119),(78,62),(119,119)], fill='#a47847', outline='#e5c98a')
            d.line((20,42,124,107), fill='#d8b26c', width=14)
            d.arc((3,10,52,56), 0, 180, fill='#efd49b', width=9)
            d.line((20,50,109,107), fill='#573b2b', width=3)
            for x in (38,119):
                d.ellipse((x-15,111,x+15,141),fill='#594b38',outline='#c8a574',width=4)
                d.ellipse((x-4,122,x+4,130),fill='#e6c998')
            if level >= 3:
                d.ellipse((67,93,97,123),fill='#64828a',outline='#b4cecb',width=3)
            if level >= 4:
                d.line((26,66,58,86),fill='#c9e5d0',width=4)
        else:
            d.polygon([(38,112),(49,73),(128,35),(144,62),(68,108)],fill='#607f82',outline='#cad3bc')
            d.ellipse((118,32,146,64),fill='#273f3c',outline='#b8cbb2',width=4)
            d.polygon([(24,112),(99,112),(117,129),(20,129)],fill='#a67e4b',outline='#e2c58b')
            for x in (39,102):d.ellipse((x-16,110,x+16,142),fill='#453e32',outline='#cfaf76',width=4)
    elif kind == 'caller':
        d.ellipse((27,118,135,142),fill='#152d20aa')
        d.line((75,131,75,69),fill='#a8864d',width=9)
        d.polygon([(29,69),(78,28),(126,69)],fill='#b66e4f',outline='#e5b187')
        d.rounded_rectangle((39,66,116,121),radius=7,fill='#d5ad6b',outline='#f0d99c',width=4)
        d.ellipse((63,75,93,105),fill='#1c4135',outline='#896d45',width=3)
        d.line((78,109,98,109),fill='#7b593c',width=6)
        d.arc((111,24,143,70),270,70,fill='#b7db9e',width=4)
        d.arc((118,12,159,82),270,70,fill='#b7db9e',width=3)
        if level >= 5:d.line((41,50,41,27),fill='#e7c66d',width=5)
    elif kind == 'manure' or kind == 'poop':
        d.ellipse((27,113,135,142),fill='#152d2055')
        d.rounded_rectangle((24,99,139,133),radius=20,fill='#987047',outline='#d0ad70',width=3)
        d.rounded_rectangle((39,73,123,111),radius=18,fill='#a97b4e',outline='#d0ad70',width=3)
        d.ellipse((58,52,107,90),fill='#b88b57',outline='#d9b877',width=3)
        d.polygon([(72,58),(90,27),(100,62)],fill='#b88b57')
    return im


class Assets:
    """Bounded image cache; ``size`` may be an integer or (width, height)."""
    def __init__(self, root=None):
        self.root = root
        self.sources = {kind: _trim(Image.open(HERE/file).convert('RGBA')) for kind, file in TOKEN_FILES.items()}
        atlas = Image.open(HERE/'leaf.png').convert('RGBA')
        self.leaves = [_trim(atlas.crop(box)) for box in ((0,0,500,724),(500,0,990,724),(990,0,1463,724))]
        self.stalk = _trim(Image.open(HERE/'stalk.png').convert('RGBA'))
        water = Image.open(HERE/'water_feeder.png').convert('RGBA')
        self.sources.update({
            'water1':_trim(water.crop((25,145,415,530))),
            'water2':_trim(water.crop((428,40,804,560))),
            'water3':_trim(water.crop((822,0,1448,595))),
            'water4':_trim(water.crop((375,700,676,945))),
            'water5':_trim(water.crop((1080,687,1448,987))),
        })
        self.cache = OrderedDict()
        self.plant_cache = OrderedDict()
        self.background_cache = OrderedDict()

    def source(self, kind):
        if kind in self.sources:return self.sources[kind]
        if kind == 'water':return self.sources['water1']
        for prefix in ('catapult','caller','manure','poop'):
            if kind.startswith(prefix):
                suffix=kind[len(prefix):]
                self.sources[kind]=_procedural(prefix,int(suffix) if suffix.isdigit() else 1)
                return self.sources[kind]
        # Graceful support for effect/unknown reserve keys.
        return self.sources['starling']

    def photo(self, kind, size):
        size=(int(size),int(size)) if isinstance(size,(int,float)) else tuple(map(int,size))
        size=tuple(max(1,n) for n in size)
        key=(kind,size)
        if key not in self.cache:
            src=self.source(kind); im=src.copy(); im.thumbnail(size,RESAMPLE)
            tile=Image.new('RGBA',size);tile.alpha_composite(im,((size[0]-im.width)//2,(size[1]-im.height)//2))
            self.cache[key]=ImageTk.PhotoImage(tile,master=self.root)
            if len(self.cache)>256:self.cache.popitem(last=False)
        self.cache.move_to_end(key)
        return self.cache[key]

    def faded_photo(self, kind, size, opacity):
        """Quantized opacity keeps ephemeral effects from growing the cache."""
        step=max(1,min(4,round(float(opacity)*4)))
        key=f'{kind}_fade{step}'
        if key not in self.sources:
            image=self.source(kind).copy()
            image.putalpha(image.getchannel('A').point(lambda value:round(value*step/4)))
            self.sources[key]=image
        return self.photo(key,size)

    def _leaf_layer(self, size, layer, states):
        image=Image.new('RGBA',(size,size)); center=size//2
        # The lower layers are larger, darker and offset by 22.5 degrees.
        length=round(size*(.27,.36,.47)[layer]); width=max(2,round(length*.66))
        for n in range(8):
            health=int(states[layer*8+n])
            if health<=0:continue
            leaf=self.leaves[3-min(3,health)].resize((width,length),RESAMPLE)
            if layer:leaf=ImageEnhance.Brightness(leaf).enhance((1,2/3,4/9)[layer])
            ray=Image.new('RGBA',(size,size));ray.alpha_composite(leaf,(center-width//2,center-length))
            ray=ray.rotate(-(n*45+layer*22.5),resample=Image.Resampling.BICUBIC,center=(center,center))
            image.alpha_composite(ray)
        return image

    def plant(self, size, states, stalk=True, occupants=()):
        """Compose leaves bottom-up; feeding locusts sit below upper leaves."""
        size=max(14,int(size)); states=tuple(states)
        # Occupants are (leaf index, badge size), independent of locust identity.
        occupants=tuple(sorted(occupants))
        key=(size,states,bool(stalk),occupants)
        if key not in self.plant_cache:
            image=Image.new('RGBA',(size,size))
            for layer in (2,1,0):
                image.alpha_composite(self._leaf_layer(size,layer,states))
                for index,badge_size in occupants:
                    if min(2,int(index)//8)!=layer:continue
                    angle=math.radians((int(index)%8)*45+layer*22.5-90)
                    radius=size*(.13,.23,.34)[layer]
                    loc=self.sources['locust'].copy();loc.thumbnail((badge_size,badge_size),RESAMPLE)
                    pos=(int(size/2+math.cos(angle)*radius-loc.width/2),int(size/2+math.sin(angle)*radius-loc.height/2))
                    image.alpha_composite(loc,pos)
            if stalk:
                top=self.stalk.copy();top.thumbnail((round(size*.30),round(size*.30)),RESAMPLE)
                image.alpha_composite(top,((size-top.width)//2,(size-top.height)//2))
            for index,badge_size in occupants:
                if int(index)!=24:continue
                loc=self.sources['locust'].copy();loc.thumbnail((badge_size,badge_size),RESAMPLE)
                image.alpha_composite(loc,((size-loc.width)//2,(size-loc.height)//2))
            self.plant_cache[key]=ImageTk.PhotoImage(image,master=self.root)
            if len(self.plant_cache)>240:self.plant_cache.popitem(last=False)
        self.plant_cache.move_to_end(key)
        return self.plant_cache[key]

    def ground(self, width, height):
        key=(max(1,int(width)),max(1,int(height)))
        if key not in self.background_cache:
            rng=random.Random(144);im=Image.new('RGB',key,'#66533a');d=ImageDraw.Draw(im)
            for _ in range(max(50,key[0]*key[1]//90)):
                x=rng.randrange(key[0]);y=rng.randrange(key[1]);r=rng.choice((1,1,2,3))
                d.ellipse((x,y,x+r*2,y+r),fill=rng.choice(('#705c40','#5d4c36','#796345','#614e35','#826b49')))
            # Fine soil grooves keep the large expanse from looking flat.
            for x in range(12,key[0],22):d.line((x,0,x-14,key[1]),fill='#69563b',width=1)
            self.background_cache[key]=ImageTk.PhotoImage(im,master=self.root)
            if len(self.background_cache)>3:self.background_cache.popitem(last=False)
        return self.background_cache[key]


class FieldRenderer:
    """Draw a replay frame or editable deployment board on a Tk canvas."""
    def __init__(self, canvas, assets):
        self.canvas=canvas;self.assets=assets;self.refs=[];self.layout={}

    def _image(self,x,y,image):
        self.refs.append(image);self.canvas.create_image(x,y,image=image)

    def to_canvas(self,x,y):
        b=self.layout
        return b['left']+x*b['cell'],b['top']+y*b['cell']

    def hit_test(self,event_x,event_y):
        if not self.layout:return None
        b=self.layout;x,y=event_x,event_y
        if b['top']<=y<b['bottom']:
            lane=min(b['rows']-1,int((y-b['top'])/b['cell']))
            if b['deploy_left']<=x<b['deploy_right']:
                column=int((x-b['deploy_left'])/b['deploy_width'])
                return {'area':'deployment','row':2-min(2,column),'lane':lane}
            if b['left']<=x<b['right']:
                return {'area':'field','x':(x-b['left'])/b['cell'],'y':(y-b['top'])/b['cell']}
        return None

    def draw(self,frame,rows,cols,placements=None,apparatus=None,selected=None,placement_mode=True):
        c=self.canvas;c.delete('all');self.refs=[]
        width=max(300,c.winfo_width());height=max(250,c.winfo_height())
        rows=max(1,int(rows));cols=max(1,int(cols))
        deploy_width=max(24,min(40,(width-190)/18)); deploy_space=deploy_width*3
        available_w=width-deploy_space-74;available_h=height-103
        cell=max(13,min(available_w/cols,available_h/rows))
        field_w,field_h=cols*cell,rows*cell
        left=deploy_space+30+(available_w-field_w)/2;top=49+(available_h-field_h)/2
        right,bottom=left+field_w,top+field_h
        deploy_right=left-13;deploy_left=deploy_right-deploy_space
        self.layout=dict(left=left,top=top,right=right,bottom=bottom,cell=cell,rows=rows,cols=cols,
                         deploy_left=deploy_left,deploy_right=deploy_right,deploy_width=deploy_width)
        c.configure(bg='#1a2d24',highlightthickness=0)
        # Header and deployment staging lanes.
        c.create_text(deploy_left,16,text='DEPLOYMENT',anchor='w',fill='#a3b49f',font=('DejaVu Sans',8,'bold'))
        c.create_text(left,16,text=f'THE CABBAGE PATCH  /  {rows} × {cols}',anchor='w',fill='#c9d1ba',font=('DejaVu Sans',8,'bold'))
        for column in range(3):
            x1=deploy_left+column*deploy_width
            c.create_rectangle(x1+2,top,x1+deploy_width-2,bottom,fill=('#243c2e','#2a4332','#304c38')[column],outline='#3c5140',dash=(2,5))
            c.create_text(x1+deploy_width/2,top-17,text=('T10','T05','T01')[column],fill='#9aaa8b',font=('DejaVu Sans',8,'bold'))
            for lane in range(rows):
                cy=top+(lane+.5)*cell
                c.create_oval(x1+deploy_width/2-2,cy-2,x1+deploy_width/2+2,cy+2,fill='#69785b',outline='')
                if lane and cell>23:c.create_line(x1+4,top+lane*cell,x1+deploy_width-4,top+lane*cell,fill='#3b4c38')
        c.create_text((deploy_left+deploy_right)/2,bottom+19,text='STAGGERED RELEASE  →',fill='#86987c',font=('DejaVu Sans',7,'bold'))
        # A raised, subtly textured muddy plot.
        c.create_rectangle(left-5,top-5,right+5,bottom+5,fill='#9a8654',outline='#b29c67',width=1)
        self._image((left+right)/2,(top+bottom)/2,self.assets.ground(round(field_w),round(field_h)))
        for i in range(cols+1):
            x=left+i*cell;c.create_line(x,top,x,bottom,fill='#7d6948')
        for i in range(rows+1):
            y=top+i*cell;c.create_line(left,y,right,y,fill='#7d6948')
        # Spawn points, with directional chevrons.
        c.create_text(right+16,(top+bottom)/2,text='L\nO\nC\nU\nS\nT\nS',fill='#c1a270',font=('DejaVu Sans',7,'bold'))
        for y in (top+cell*.5,(top+bottom)/2,bottom-cell*.5):
            c.create_polygon(right+2,y,right+10,y-4,right+10,y+4,fill='#d2ad6c',outline='')
        # Default natural water sources always exist independently of apparatus.
        for px,py in ((-.18,.45),(-.18,rows-.45)):
            x,y=self.to_canvas(px,py);pond_w=max(5,min(16,cell*.16));pond_h=max(3,min(8,cell*.08))
            c.create_oval(x-pond_w,y-pond_h,x+pond_w,y+pond_h,fill='#25494d',outline='#8fa8a0',width=2)
            c.create_arc(x-pond_w*.7,y-pond_h*.6,x+pond_w*.7,y+pond_h*.6,start=15,extent=150,style='arc',outline='#72a5aa',width=2)
        # Collect locusts by occupied plant leaf for correct layer ordering.
        frame=frame or {}; plants=frame.get('plants')
        if plants is None:
            plants=[dict(id=r*cols+q,x=q+.5,y=r+.5,leaves=[3]*24,stalk=True) for r in range(rows) for q in range(cols)]
        feeders={};free_locusts=[];locust_size=max(10,min(18,round(cell*.23)))
        for loc in frame.get('locusts',[]):
            leaf=loc.get('leaf')
            if isinstance(leaf,(tuple,list)) and len(leaf)>=2:
                feeders.setdefault(leaf[0],[]).append((leaf[1],locust_size))
            elif isinstance(leaf,dict):
                pid=leaf.get('plant',leaf.get('plant_id'));idx=leaf.get('index',leaf.get('leaf',0))
                feeders.setdefault(pid,[]).append((idx,locust_size))
            else:free_locusts.append(loc)
        plant_size=round(cell*.94)
        for plant in plants:
            x,y=self.to_canvas(plant['x'],plant['y']);leaves=plant.get('leaves',[3]*24)
            stalk=plant.get('stalk',True)
            if stalk or any(leaves):
                photo=self.assets.plant(plant_size,leaves,stalk,feeders.get(plant.get('id'),()))
                self._image(x,y,photo)
            else:
                c.create_oval(x-4,y-2,x+4,y+2,fill='#483b2e',outline='')
        # Apparatus sits on top of soil and below animals.
        for item in frame.get('apparatus',apparatus or []):
            x,y=self.to_canvas(item.get('x',.12),item.get('y',.5))
            kind=item.get('kind','water');level=int(item.get('level',1));size=max(18,min(43,round(cell*.55)))
            c.create_oval(x-size*.53,y-size*.35,x+size*.53,y+size*.53,fill='#4c462f',outline='')
            self._image(x,y,self.assets.photo(kind+str(level),size))
            c.create_text(x+size*.39,y+size*.37,text=str(level),fill='#f3e5be',font=('DejaVu Sans',7,'bold'))
        for loc in free_locusts:
            x,y=self.to_canvas(loc['x'],loc['y']);self._image(x,y,self.assets.photo('locust',locust_size))
        # Deployment previews can be overwritten by replay units once Play is pressed.
        if placement_mode:
            for placed in placements or []:
                row=int(placed.get('row',0));lane=int(placed.get('lane',0));x=deploy_left+(2-row+.5)*deploy_width;y=top+(lane+.5)*cell
                sz=max(18,min(35,round(min(cell*.6,deploy_width*.88))))
                c.create_oval(x-sz/2-2,y-sz/2-2,x+sz/2+2,y+sz/2+2,fill='#d7b269',outline='')
                self._image(x,y,self.assets.photo(placed['kind'],sz))
        for unit in frame.get('units',[]):
            if unit.get('status') in ('waiting','reserve','queued'):
                row=int(unit.get('row',max(0,min(2,round(abs(unit.get('x',-.22))/.22)-1))))
                x=deploy_left+(2-row+.5)*deploy_width
                y=top+float(unit.get('y',.5))*cell
                size=max(18,min(35,round(min(cell*.6,deploy_width*.88))))
                self._image(x,y,self.assets.photo(unit['kind'],size))
                continue
            x,y=self.to_canvas(unit['x'],unit['y'])
            size=max(21,min(43,round(cell*.54)))
            self._image(x,y,self.assets.photo(unit['kind'],size))
            self._meters(x,y,size,unit)
        for effect in frame.get('effects',[]):self._effect(effect,cell)
        # Footer is also the placement/replay legend.
        text='SELECT A UNIT, THEN CLICK A STAGING SLOT.  •  APPARATUS GOES ON THE LEFT EDGE.' if placement_mode else 'WHITE → BLUE  THIRST     WHITE → GREEN  FULLNESS     WHITE → PURPLE  SPECIALS'
        if width<720:
            text='CLICK STAGING SLOTS TO DEPLOY  ·  CLICK FIELD EDGE FOR ITEMS' if placement_mode else 'TOP: THIRST   BOTTOM: FULLNESS   SIDES: SPECIALS'
        c.create_text(left,bottom+35,text=text,anchor='w',fill='#91a184',font=('DejaVu Sans',7))
        return self.layout

    def _meters(self,x,y,size,unit):
        c=self.canvas;r=size/2+3
        thirst=float(unit.get('thirst_ratio',0));full=float(unit.get('fullness_ratio',0))
        status=unit.get('status','active')
        top='#e2be58' if status in ('fetching water','fetching_water','water','drinking','seeking_water') else _blend('#f2f2dc','#1c66a3',thirst)
        bottom='#e2be58' if status in ('retreating','pooping','poop','retreat') else _blend('#f2f2dc','#235c32',full)
        for angle,color in ((48,top),(228,bottom),(138,_blend('#f2f2dc','#923d9b',float(unit.get('charge1',0)))),(318,_blend('#f2f2dc','#923d9b',float(unit.get('charge2',0))))):
            c.create_arc(x-r,y-r,x+r,y+r,start=angle,extent=84,style='arc',outline=color,width=3)
        if status in ('drinking','pooping','stunned','sun_bake','baking'):
            labels={'drinking':'DRINK','pooping':'POOP','stunned':'STUN','sun_bake':'BAKE','baking':'BAKE'}
            c.create_text(x,y+r+8,text=labels.get(status,status.upper()),fill='#efdaa5',font=('DejaVu Sans',6,'bold'))

    def _effect(self,effect,cell):
        x,y=self.to_canvas(effect.get('x',0),effect.get('y',0));c=self.canvas;kind=effect.get('kind','special')
        if kind=='poop':
            size=max(10,min(19,round(cell*.25)))
            opacity=max(.15,min(1,float(effect.get('ttl',3))/3))
            self._image(x,y,self.assets.faded_photo('poop',size,opacity));return
        if kind in ('water','drink'):
            c.create_line(x-9,y-7,x,y+3,x+9,y-7,fill='#96dbdf',width=2,smooth=True)
        elif kind=='launch':
            c.create_arc(x-14,y-27,x+14,y+7,start=0,extent=160,style='arc',outline='#f0cc74',width=2)
        elif kind in ('call','reinforcement'):
            c.create_text(x,y,text='♪',fill='#d3dd98',font=('DejaVu Sans',17,'bold'))
        else:
            radius=max(7,min(20,cell*.3));c.create_oval(x-radius,y-radius,x+radius,y+radius,outline='#e3cb7c' if kind!='stun' else '#c59add',width=2,dash=(3,3))
