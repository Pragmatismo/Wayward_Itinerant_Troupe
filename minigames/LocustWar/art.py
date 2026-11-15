"""Illustrated board renderer, using the supplied transparent wildlife tokens.

All Tk images are created on the UI thread. Source art is never modified; leaf
and apparatus sprites are cropped from the supplied atlases in memory.
"""
from __future__ import annotations

from collections import OrderedDict
from pathlib import Path
import math
import random
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps, ImageTk
from .navigation import PADDING
from .cone_geometry import revealed_path, sector_points, swept_cone_polygons
from .replay import along_path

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
                d.ellipse((58,91,106,125),fill='#64828a',outline='#b4cecb',width=4)
                d.arc((54,86,111,132),185,345,fill='#e0d698',width=4)
                d.polygon([(55,95),(46,89),(53,108)],fill='#e0d698')
            if level >= 4:
                d.line((20,42,124,107),fill='#83a6a1',width=15)
                d.line((22,39,126,104),fill='#c9e5d0',width=3)
                d.line((43,109,60,75,92,109),fill='#658a87',width=8)
                for x in (38,119):
                    d.ellipse((x-11,115,x+11,137),fill='#7e9e97',outline='#dae5c1',width=3)
                    for dx,dy in ((-13,0),(13,0),(0,-13),(0,13)):
                        d.rectangle((x+dx-3,126+dy-3,x+dx+3,126+dy+3),fill='#a2b9a7')
        else:
            d.polygon([(38,112),(49,73),(128,35),(144,62),(68,108)],fill='#607f82',outline='#cad3bc')
            d.ellipse((118,32,146,64),fill='#273f3c',outline='#b8cbb2',width=4)
            d.polygon([(24,112),(99,112),(117,129),(20,129)],fill='#a67e4b',outline='#e2c58b')
            for x in (39,102):d.ellipse((x-16,110,x+16,142),fill='#453e32',outline='#cfaf76',width=4)
    elif kind == 'caller':
        level = max(1, min(10, level))
        d.ellipse((23,123,140,144), fill='#152d2066')
        if level <= 2:
            # Reed whistle, then a double-barrel whistle with its own silhouette.
            d.line((48,120,76,74), fill='#8e663f', width=10)
            d.rounded_rectangle((31,57,124,87), radius=12, fill='#d3ac64', outline='#f1d295', width=4)
            for x in (57,78,99):d.ellipse((x-5,65,x+5,75), fill='#62452e')
            d.polygon([(111,57),(139,45),(139,75),(122,82)], fill='#b47d42', outline='#f1d295')
            if level == 2:
                d.rounded_rectangle((41,26,117,51), radius=10, fill='#7dbaa9', outline='#d2e8c3', width=4)
                d.line((119,39,145,30), fill='#b8d49e', width=5)
        elif level == 3:
            d.line((79,132,79,75), fill='#b28a4f', width=9)
            d.polygon([(29,70),(79,27),(130,70)], fill='#b66e4f', outline='#e5b187')
            d.rounded_rectangle((39,67,117,119), radius=7, fill='#d5ad6b', outline='#f0d99c', width=4)
            d.ellipse((66,77,94,104), fill='#1c4135', outline='#8b6b46', width=3)
            d.line((79,112,106,112), fill='#815d3b', width=6)
        elif level in (4,5,6):
            # The chimes gain distinctly different hanging instruments.
            d.line((28,37,133,37), fill='#9e764b', width=10)
            d.line((36,39,29,126), fill='#835e3a', width=7)
            d.line((125,39,132,126), fill='#835e3a', width=7)
            if level == 4:
                for x,y in ((60,68),(104,86)):
                    d.line((x,39,x,y), fill='#d8c18a', width=3)
                    d.polygon([(x-11,y),(x+11,y),(x+18,y+28),(x-18,y+28)], fill='#c08b5b', outline='#f3d499')
                    d.ellipse((x-17,y+23,x+17,y+32), fill='#78503b', outline='#e0ad73', width=3)
            elif level == 5:
                d.line((79,37,79,61), fill='#dbca91', width=4)
                d.pieslice((42,54,116,126),180,360,fill='#d6aa4f',outline='#f5df9a',width=4)
                d.rectangle((43,87,115,111),fill='#d6aa4f')
                d.ellipse((36,103,122,120),fill='#855d35',outline='#f5df9a',width=4)
                d.ellipse((72,104,87,126),fill='#e6c57a')
            else:
                for i,x in enumerate((49,69,90,111)):
                    bottom=96+(i%3)*13
                    d.line((x,38,x,57),fill='#d3ca9d',width=2)
                    d.rounded_rectangle((x-5,54,x+5,bottom),radius=4,fill=('#8ab3ae','#c2c9ad','#d9ad64','#7caaa5')[i],outline='#e4e8c6',width=2)
        elif level in (7,8):
            d.line((79,132,79,89),fill='#a8844c',width=10)
            d.polygon([(40,119),(116,119),(130,133),(29,133)],fill='#8b6741',outline='#d5b37c')
            d.polygon([(63,77),(107,64),(143,37),(143,103),(104,82),(65,92)],fill='#b5b997' if level==7 else '#d6ae57',outline='#f3d89c')
            d.ellipse((130,35,151,105),fill='#29483d',outline='#e0cb89',width=5)
            d.arc((33,74,89,120),70,285,fill='#d3b36d',width=12)
            if level == 8:
                d.polygon([(34,63),(49,30),(19,11),(9,54)],fill='#c9a05a',outline='#f5dca1')
                d.ellipse((5,9,25,56),fill='#304c3e',outline='#f0d193',width=4)
        else:
            d.polygon([(37,120),(45,62),(115,62),(124,120)],fill='#6d928b',outline='#c8d9bc')
            d.rounded_rectangle((28,116,131,138),radius=6,fill='#8b6c46',outline='#d9c38a',width=3)
            d.line((80,62,80,29),fill='#b9d0b7',width=7)
            d.ellipse((68,14,92,39),fill='#dae7a4',outline='#fcf2bc',width=3)
            d.arc((35,3,125,91),210,330,fill='#b6d9ab',width=5)
            if level == 10:
                d.line((48,71,30,32),fill='#b9d0b7',width=5)
                d.line((111,71,132,32),fill='#b9d0b7',width=5)
                for x in (28,132):d.ellipse((x-10,17,x+10,39),fill='#f0cc76',outline='#fbedb6',width=3)
                d.polygon([(58,91),(80,73),(102,91),(80,110)],fill='#d4e4a5',outline='#f5f4bd')
            else:
                d.ellipse((61,78,99,113),fill='#cad8aa',outline='#f0e6ac',width=3)
    elif kind == 'manure' or kind == 'poop':
        d.ellipse((27,113,135,142),fill='#152d2055')
        d.rounded_rectangle((24,99,139,133),radius=20,fill='#987047',outline='#d0ad70',width=3)
        d.rounded_rectangle((39,73,123,111),radius=18,fill='#a97b4e',outline='#d0ad70',width=3)
        d.ellipse((58,52,107,90),fill='#b88b57',outline='#d9b877',width=3)
        d.polygon([(72,58),(90,27),(100,62)],fill='#b88b57')
    elif kind == 'droplet':
        d.polygon([(80,16),(32,91),(128,91)], fill='#308dc5')
        d.ellipse((30,59,130,145), fill='#308dc5', outline='#a2d9f1', width=5)
        d.arc((46,78,106,130), 35, 120, fill='#d0eff9', width=7)
    return im


class Assets:
    """Bounded image cache; ``size`` may be an integer or (width, height)."""
    def __init__(self, root=None, tk_images=True):
        self.root = root
        self.tk_images = tk_images
        self.sources = {kind: _trim(Image.open(HERE/file).convert('RGBA')) for kind, file in TOKEN_FILES.items()}
        atlas = Image.open(HERE/'leaf.png').convert('RGBA')
        self.leaves = [_trim(atlas.crop(box)) for box in ((0,0,500,724),(500,0,990,724),(990,0,1463,724))]
        self.stalk = _trim(Image.open(HERE/'stalk.png').convert('RGBA'))
        self.sources['stalk'] = self.stalk
        water = Image.open(HERE/'water_feeder.png').convert('RGBA')
        self.sources.update({
            'water1':_trim(water.crop((25,145,415,530))),
            'water2':_trim(water.crop((428,40,804,560))),
            'water3':_trim(water.crop((822,0,1448,595))),
            'water4':_trim(water.crop((375,700,676,945))),
            'water5':_trim(water.crop((1080,687,1448,987))),
        })
        self.cache = OrderedDict()
        self.ui_cache = {}  # Keep widget icons alive while transient zoom sprites rotate through the LRU.
        self.plant_cache = OrderedDict()
        self.background_cache = OrderedDict()
        self.sprite_cache = OrderedDict()
        self.leaf_cache = OrderedDict()
        self.wood_cache = OrderedDict()

    def as_photo(self, image):
        """Workers keep Pillow images; only the UI creates Tk resources."""
        return ImageTk.PhotoImage(image, master=self.root) if self.tk_images else image

    def sprite(self, kind, size):
        size = (int(size), int(size)) if isinstance(size, (int, float)) else tuple(map(int, size))
        size = tuple(max(1, n) for n in size)
        key = kind, size
        if key not in self.sprite_cache:
            image = self.source(kind).copy()
            image.thumbnail(size, RESAMPLE)
            tile = Image.new('RGBA', size)
            tile.alpha_composite(image, ((size[0]-image.width)//2, (size[1]-image.height)//2))
            self.sprite_cache[key] = tile
            if len(self.sprite_cache) > 256:
                self.sprite_cache.popitem(last=False)
        self.sprite_cache.move_to_end(key)
        return self.sprite_cache[key]

    def source(self, kind):
        if kind in self.sources:return self.sources[kind]
        if kind == 'water':return self.sources['water1']
        for prefix in ('catapult','caller','manure','poop','droplet'):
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
        if key in self.ui_cache:
            return self.ui_cache[key]
        if key not in self.cache:
            self.cache[key]=self.as_photo(self.sprite(kind, size))
            if len(self.cache)>256:self.cache.popitem(last=False)
        self.cache.move_to_end(key)
        photo = self.cache[key]
        if kind in (*TOKEN_FILES, 'water', 'catapult', 'caller', 'manure', 'poop', 'droplet') and size in ((15,15),(27,27),(43,43),(54,54),(72,72),(86,86),(110,110)):
            self.ui_cache[key] = photo
        return photo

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
            key = size, layer, n, health
            if key not in self.leaf_cache:
                leaf=self.leaves[3-min(3,health)].resize((width,length),RESAMPLE)
                if layer:leaf=ImageEnhance.Brightness(leaf).enhance((1,2/3,4/9)[layer])
                ray=Image.new('RGBA',(size,size));ray.alpha_composite(leaf,(center-width//2,center-length))
                self.leaf_cache[key]=ray.rotate(-(n*45+layer*22.5+90),resample=Image.Resampling.BICUBIC,center=(center,center))
                if len(self.leaf_cache) > 144:
                    self.leaf_cache.popitem(last=False)
            ray = self.leaf_cache[key]
            self.leaf_cache.move_to_end(key)
            image.alpha_composite(ray)
        return image

    def plant(self, size, states, stalk=True, occupants=()):
        """Compose leaves bottom-up; feeding locusts sit below upper leaves."""
        size=max(14,int(size)); states=tuple(states)
        # Occupants are (leaf index, badge size), independent of locust identity.
        occupants=tuple(sorted(occupants))
        key=(size,states,bool(stalk),occupants)
        if key not in self.plant_cache:
            display_size = size
            size *= 2  # Compose leaves at 2x, then antialias down to display size.
            occupants = tuple((index, badge * 2) for index, badge in occupants)
            image=Image.new('RGBA',(size,size))
            for layer in (2,1,0):
                image.alpha_composite(self._leaf_layer(size,layer,states))
                for index,badge_size in occupants:
                    if min(2,int(index)//8)!=layer:continue
                    angle=math.radians((int(index)%8)*45+layer*22.5)
                    radius=size*(.13,.23,.34)[layer]/.94
                    loc=self.sprite('locust', badge_size)
                    pos=(int(size/2+math.cos(angle)*radius-loc.width/2),int(size/2+math.sin(angle)*radius-loc.height/2))
                    image.alpha_composite(loc,pos)
            if stalk:
                top=self.sprite('stalk', round(size*.30))
                image.alpha_composite(top,((size-top.width)//2,(size-top.height)//2))
            for index,badge_size in occupants:
                if int(index)!=24:continue
                loc=self.sprite('locust', badge_size)
                image.alpha_composite(loc,((size-loc.width)//2,(size-loc.height)//2))
            self.plant_cache[key]=self.as_photo(image.resize((display_size,display_size),RESAMPLE))
            if len(self.plant_cache)>240:self.plant_cache.popitem(last=False)
        self.plant_cache.move_to_end(key)
        return self.plant_cache[key]

    def eaten_photo(self, size, red, opacity=1.):
        step = max(0, min(15, round(opacity * 15)))
        kind = f'eaten_{"red" if red else "black"}_{step}'
        if kind not in self.sources:
            original = self.sources['locust']
            gray = ImageOps.grayscale(original)
            tinted = ImageOps.colorize(gray, '#760000' if red else '#000000', '#ff4c3c' if red else '#151815').convert('RGBA')
            tinted.putalpha(original.getchannel('A').point(lambda a: round(a * step / 15)))
            self.sources[kind] = tinted
        return self.photo(kind, size)

    def ground(self, width, height):
        key=(max(1,int(width)),max(1,int(height)))
        if key not in self.background_cache:
            rng=random.Random(144);im=Image.new('RGB',key,'#66533a');d=ImageDraw.Draw(im)
            for _ in range(max(50,key[0]*key[1]//90)):
                x=rng.randrange(key[0]);y=rng.randrange(key[1]);r=rng.choice((1,1,2,3))
                d.ellipse((x,y,x+r*2,y+r),fill=rng.choice(('#705c40','#5d4c36','#796345','#614e35','#826b49')))
            # Fine soil grooves keep the large expanse from looking flat.
            for x in range(12,key[0],22):d.line((x,0,x-14,key[1]),fill='#69563b',width=1)
            self.background_cache[key]=self.as_photo(im)
            if len(self.background_cache)>3:self.background_cache.popitem(last=False)
        return self.background_cache[key]

    def wood_board(self, size):
        """A reusable timber surface for sidebar signs and buttons."""
        width, height = (max(8, int(n)) for n in size)
        key = width, height
        if key not in self.wood_cache:
            scale = 2
            w, h = width*scale, height*scale
            image = Image.new('RGBA', (w,h), '#523720')
            draw = ImageDraw.Draw(image)
            rng = random.Random(width*37+height*101)
            draw.rounded_rectangle((2,2,w-3,h-3), radius=8, fill='#855936', outline='#3f2b1d', width=5)
            bands = max(1, min(4, height//36))
            for row in range(bands):
                y0=5+row*(h-10)//bands; y1=5+(row+1)*(h-10)//bands
                draw.rectangle((7,y0,w-8,y1),fill=('#805634','#8b5e37','#79502f','#92643b')[row%4])
                if row:draw.line((7,y0,w-8,y0),fill='#4e321f',width=3)
                for _ in range(max(8,width//4)):
                    y=rng.randint(y0,max(y0,y1-1)); x=rng.randrange(9,max(10,w-20))
                    length=rng.randint(12,max(13,w//3))
                    draw.line((x,y,min(w-9,x+length),y+rng.choice((-2,-1,0,1,2))),fill=rng.choice(('#a27648','#634025','#94683e','#775030')),width=1)
            for x in (15,w-16):
                for y in (14,h-15):
                    draw.ellipse((x-4,y-4,x+4,y+4),fill='#463b2a',outline='#c5a06a',width=1)
                    draw.line((x-2,y-2,x+2,y+2),fill='#292b24',width=1)
            draw.rounded_rectangle((3,3,w-4,h-4),radius=7,outline='#bf9059',width=2)
            self.wood_cache[key]=self.as_photo(image.resize((width,height),RESAMPLE))
            if len(self.wood_cache)>16:self.wood_cache.popitem(last=False)
        self.wood_cache.move_to_end(key)
        return self.wood_cache[key]


def field_layout(width, height, rows, cols, zoom=None):
    """Pure world geometry shared by live and saved-image replay views.

    The plot uses all but an eight-pixel vertical margin. Fit includes staging,
    both empty aprons and arrival arrows, so a whole-board render never crops.
    """
    width, height = max(160, float(width)), max(40, float(height))
    rows, cols = max(1,int(rows)), max(1,int(cols))
    def deploy(cell):
        return max(24., min(78., cell*.38))
    def needed_width(cell):
        return deploy(cell)*3+(cols+2*PADDING)*cell+40
    if zoom is None:
        low, high = 0., max(1., (height-16)/rows)
        for _ in range(28):
            cell = (low+high)/2
            if needed_width(cell) <= width:
                low = cell
            else:
                high = cell
        cell = max(1., low)
    else:
        cell = max(1., 96*float(zoom))
    deploy_width = deploy(cell)
    deploy_space = deploy_width*3
    world_w = max(width,needed_width(cell))
    world_h = max(height,rows*cell+16)
    deploy_left = (world_w-needed_width(cell))/2+8
    deploy_right = deploy_left+deploy_space
    left = deploy_right+10+PADDING*cell
    top = (world_h-rows*cell)/2
    return dict(left=left,top=top,right=left+cols*cell,bottom=top+rows*cell,
                cell=cell,rows=rows,cols=cols,deploy_left=deploy_left,
                deploy_right=deploy_right,deploy_width=deploy_width,
                world_width=world_w,world_height=world_h)


def water_jet_span(age, duration=3):
    """Grow, hold the entire jet, then retract from the turret end."""
    if age < 0 or age >= duration:
        return 1., 1., 0.
    end = min(1., age / .4)
    start = max(0., (age - 1.25) / max(.01, duration - 1.25))
    return start, end, min(1., (duration - age) / .6)


class FieldRenderer:
    """Native-resolution sprites on a zoomable, scrollable world canvas."""
    def __init__(self, canvas, assets):
        self.canvas, self.assets = canvas, assets
        self.refs, self.layout = [], {}
        self.zoom = None  # None fits the complete field. 100% = 96px per plant.

    def _image(self, x, y, image):
        self.refs.append(image)
        self.canvas.create_image(x, y, image=image)

    def to_canvas(self, x, y):
        b = self.layout
        return b['left'] + x * b['cell'], b['top'] + y * b['cell']

    def _on_screen(self, x, y, radius):
        c = self.canvas
        return (x+radius >= c.canvasx(0) and x-radius <= c.canvasx(0)+c.winfo_width()
                and y+radius >= c.canvasy(0) and y-radius <= c.canvasy(0)+c.winfo_height())

    def hit_test(self, event_x, event_y):
        if not self.layout:
            return None
        b = self.layout
        x, y = self.canvas.canvasx(event_x), self.canvas.canvasy(event_y)
        if b['top'] <= y < b['bottom']:
            if b['deploy_left'] <= x < b['deploy_right']:
                offset = (y - b['top']) / b['cell']
                # Exactly rows-1 gaps, never the top or bottom plant corners.
                if not .5 <= offset < b['rows'] - .5:
                    return None
                lane = min(b['rows'] - 2, max(0, round(offset) - 1))
                column = int((x - b['deploy_left']) / b['deploy_width'])
                return {'area': 'deployment', 'row': 2 - min(2, column), 'lane': lane}
            if b['left'] - PADDING * b['cell'] <= x < b['right'] + PADDING * b['cell']:
                wx, wy = (x - b['left']) / b['cell'], (y - b['top']) / b['cell']
                return {'area': 'apparatus' if wx < 0 else 'field', 'x': wx, 'y': wy}
        return None

    def draw(self, frame, rows, cols, placements=None, apparatus=None, selected=None, placement_mode=True):
        c = self.canvas
        c.delete('all')
        self.refs = []
        min_width, min_height = (160, 40) if getattr(c, 'is_raster', False) else (300, 220)
        viewport_w, viewport_h = max(min_width, c.winfo_width()), max(min_height, c.winfo_height())
        self.layout = field_layout(viewport_w, viewport_h, rows, cols, self.zoom)
        cell = self.layout['cell']
        left, top, right, bottom = (self.layout[key] for key in ('left','top','right','bottom'))
        deploy_left, deploy_right, deploy_width = (self.layout[key] for key in ('deploy_left','deploy_right','deploy_width'))
        world_w, world_h = self.layout['world_width'], self.layout['world_height']
        c.configure(bg='#1a2d24', scrollregion=(0, 0, world_w, world_h), highlightthickness=0)
        static_key = rows, cols, self.zoom, viewport_w, viewport_h
        reused = hasattr(c, 'reuse_static') and c.reuse_static(static_key)
        if not reused:
            for column in range(3):
                x1 = deploy_left + column * deploy_width
                c.create_rectangle(x1+2, top+.5*cell, x1+deploy_width-2, bottom-.5*cell,
                                   fill=('#243c2e', '#2a4332', '#304c38')[column], outline='#3c5140', dash=(2, 5))
                for lane in range(rows - 1):
                    y = top + (lane+1) * cell
                    c.create_oval(x1+deploy_width/2-3, y-3, x1+deploy_width/2+3, y+3, fill='#94a477', outline='')
                    if cell > 25:
                        c.create_line(x1+4, y+cell/2, x1+deploy_width-4, y+cell/2, fill='#3b4c38')
            # Soil includes a clear leaf-length apron on both sides of the crop.
            soil_left, soil_right = left-PADDING*cell, right+PADDING*cell
            c.create_rectangle(soil_left-4, top-4, soil_right+4, bottom+4, fill='#9a8654', outline='#b29c67')
            self._image((soil_left+soil_right)/2, (top+bottom)/2, self.assets.ground(round(soil_right-soil_left), round(bottom-top)))
            for i in range(cols+1):
                c.create_line(left+i*cell, top, left+i*cell, bottom, fill='#7d6948')
            for i in range(rows+1):
                c.create_line(left, top+i*cell, right, top+i*cell, fill='#7d6948')
            for y in (top+.5*cell, (top+bottom)/2, bottom-.5*cell):
                c.create_polygon(soil_right+3, y, soil_right+12, y-4, soil_right+12, y+4, fill='#d2ad6c')
            for px, py in ((-PADDING/2, .45), (-PADDING/2, rows-.45)):
                x, y = self.to_canvas(px, py)
                pw, ph = max(5, cell*.14), max(3, cell*.065)
                c.create_oval(x-pw, y-ph, x+pw, y+ph, fill='#25494d', outline='#8fa8a0', width=2)
            if hasattr(c, 'save_static'):
                c.save_static()
        frame = frame or {}
        plants = frame.get('plants') or [dict(id=r*cols+q, x=q+.5, y=r+.5, leaves=[3]*24, stalk=True) for r in range(rows) for q in range(cols)]
        feeders, free_locusts = {}, []
        locust_size = max(10, round(cell*.23))
        for locust in frame.get('locusts', []):
            leaf = locust.get('leaf')
            if isinstance(leaf, (list, tuple)) and len(leaf) == 2:
                feeders.setdefault(leaf[0], []).append((leaf[1], locust_size))
            else:
                free_locusts.append(locust)
        for plant in plants:
            x, y = self.to_canvas(plant['x'], plant['y'])
            if not self._on_screen(x, y, cell*.55):
                continue
            if plant.get('stalk', True) or any(plant['leaves']):
                self._image(x, y, self.assets.plant(round(cell*.94), plant['leaves'], plant.get('stalk', True), feeders.get(plant['id'], ())))
            else:
                c.create_oval(x-4, y-2, x+4, y+2, fill='#483b2e', outline='')
        for item in frame.get('apparatus', apparatus or []):
            x, y = self.to_canvas(item['x'], item['y'])
            size = max(36, round(cell*.86))
            self._image(x, y, self.assets.photo(item['kind']+str(item['level']), size))
        self._overlay(frame)
        for locust in free_locusts:
            self._image(*self.to_canvas(locust['x'], locust['y']), self.assets.photo('locust', locust_size))
        # Dying insects are separate visual effects, never live/prey entities.
        for effect in frame.get('effects', []):
            if effect['kind'] == 'eaten':
                self._effect(effect, frame)
        if placement_mode:
            for placed in placements or []:
                x = deploy_left+(2-placed['row']+.5)*deploy_width
                y = top+(placed['lane']+1)*cell
                size = max(18, round(min(cell*.6, deploy_width*.88)))
                c.create_oval(x-size/2-2, y-size/2-2, x+size/2+2, y+size/2+2, fill='#d7b269', outline='')
                self._image(x, y, self.assets.photo(placed['kind'], size))
        for unit in frame.get('units', []):
            x, y = self.to_canvas(unit['x'], unit['y'])
            size = max(21, round(cell*.50))
            if unit.get('status') == 'waiting':
                x = deploy_left+(2-unit.get('row', 0)+.5)*deploy_width
                size = max(18, round(min(cell*.6, deploy_width*.88)))
            if not self._on_screen(x, y, size):
                continue
            self._image(x, y, self.assets.photo(unit['kind'], size))
            if unit.get('status') != 'waiting':
                self._meters(x, y, size, unit)
        for effect in frame.get('effects', []):
            if effect['kind'] != 'eaten':
                self._effect(effect, frame)
        return self.layout

    def _overlay(self, frame):
        """Real alpha overlays, cropped to the visible viewport, in one layer."""
        c, cell = self.canvas, self.layout['cell']
        ox, oy = c.canvasx(0), c.canvasy(0)
        width, height = max(1, c.winfo_width()), max(1, c.winfo_height())
        overlay = Image.new('RGBA', (width, height))
        draw = ImageDraw.Draw(overlay)
        time = frame.get('render_time', frame.get('turn', 0))
        used = False
        def point(p):
            x, y = self.to_canvas(*p)
            return x-ox, y-oy
        for effect in frame.get('effects', []):
            age = time-effect.get('born', 0)+1
            duration = effect.get('duration', 4)
            if age < 0 or age >= duration:
                continue
            kind = effect['kind']
            if kind == 'water_jet':
                start, end, opacity = water_jet_span(age, duration)
                a, b = point((effect['x'], effect['y'])), point((effect['tx'], effect['ty']))
                for i in range(24):
                    low, high = max(start, i/24), min(end, (i+1)/24)
                    if high > low:
                        p = (a[0]+(b[0]-a[0])*low, a[1]+(b[1]-a[1])*low)
                        q = (a[0]+(b[0]-a[0])*high, a[1]+(b[1]-a[1])*high)
                        draw.line((p, q), fill=(43, 157, 242, round(255*opacity)), width=max(3, round(cell*.045)))
                used = True
                continue
            if kind not in ('skill', 'launch', 'sweep', 'murmuration'):
                continue
            path = effect.get('path', [[effect['x'], effect['y']]])
            path = [point(p) for p in path]
            radius = effect.get('radius', .3)*cell
            fade = min(1., age/.2)*max(0., 1-age/duration)
            color = (126, 198, 239) if effect.get('special') == 'Sentry Stance' else (240, 194, 95)
            fill = (*color, round(66*fade))
            shape = effect.get('shape')
            if shape in ('corridor', 'swept_cone') and len(path) > 1:
                # The footprint reveals outward from the movement's origin.
                reveal = min(1., age/.65)
                if shape == 'swept_cone':
                    visible_path = revealed_path(path, reveal)
                    angle = effect.get('attack_angle', 90)
                    for polygon in swept_cone_polygons(visible_path, radius, angle, overlay.size,
                                                        effect.get('facing', (1, 0))):
                        draw.polygon(polygon, fill=fill, outline=(*color, round(140*fade)), width=2)
                else:
                    previous = along_path(path, 0)
                    for i in range(1, 25):
                        progress = min(reveal, i/24)
                        current = along_path(path, progress)
                        draw.line((previous, current), fill=fill, width=max(2, round(radius*2)))
                        previous = current
                        if i/24 >= reveal:
                            break
                if effect.get('rapid') or kind in ('sweep', 'murmuration'):
                    head = min(1., age/.85)
                    previous = along_path(path, 0)
                    for i in range(1, 33):
                        progress = min(head, i/32)
                        current = along_path(path, progress)
                        # The oldest section (the origin) disappears first.
                        alpha = max(0., min(1., 1-(age-progress*.85)/1.6))
                        draw.line((previous, current), fill=(217, 207, 246, round(105*alpha)), width=max(2, round(cell*.055)))
                        previous = current
                        if i/32 >= head:
                            break
            else:
                x, y = point((effect['x'], effect['y']))
                radius *= min(1., max(.05, age/.5))
                box = (x-radius, y-radius, x+radius, y+radius)
                if shape in ('cone', 'swept_cone'):
                    polygon = sector_points((x, y), radius, effect.get('attack_angle', 90),
                                            effect.get('facing', (1, 0)), overlay.size)
                    draw.polygon(polygon, fill=fill, outline=(*color, round(140*fade)), width=2)
                elif shape == 'semicircle':
                    fx, fy = effect.get('facing', (1, 0))
                    angle = math.degrees(math.atan2(fy, fx))
                    draw.pieslice(box, angle-90, angle+90, fill=fill, outline=(*color, round(140*fade)), width=2)
                else:
                    draw.ellipse(box, fill=fill, outline=(*color, round(140*fade)), width=2)
            used = True
        if used:
            self._image(ox+width/2, oy+height/2, self.assets.as_photo(overlay))

    def _effect(self, effect, frame):
        cell = self.layout['cell']
        age = frame.get('render_time', frame.get('turn', 0))-effect.get('born', 0)+1
        duration = effect.get('duration', 4)
        if not 0 <= age < duration:
            return
        x, y = self.to_canvas(effect['x'], effect['y'])
        kind = effect['kind']
        if kind == 'eaten':
            size = max(10, round(cell*.23))
            if age < effect.get('eat_at', .55):
                photo = self.assets.photo('locust', size)
            else:
                red = age <= 1.05
                opacity = 1. if red else max(0., 1-(age-1)/(duration-1))
                photo = self.assets.eaten_photo(size, red, opacity)
            self._image(x, y, photo)
        elif kind == 'poop':
            self._image(x, y, self.assets.faded_photo('poop', max(10, round(cell*.23)), 1-age/duration))
        elif kind == 'water':
            self._image(x, y-9, self.assets.faded_photo('droplet', max(10, round(cell*.18)), 1-age/duration))
        elif kind in ('call', 'reinforcement'):
            self.canvas.create_text(x, y, text='♪', fill='#d3dd98', font=('DejaVu Sans', 17, 'bold'))
        if kind in ('sweep', 'murmuration') and age <= 1:
            point = along_path(effect.get('path', [[effect['x'], effect['y']]]), min(1., age/.85))
            self._image(*self.to_canvas(*point), self.assets.photo('starling', max(15, round(cell*.35))))
        if effect.get('special') and effect.get('label', True) and age < 2:
            color = _blend('#f0d691', '#667254', age/2)
            self.canvas.create_text(x, y-max(15, cell*.4), text=effect['special'], fill=color,
                                    font=('DejaVu Sans', 8, 'bold'), tags='skill_label')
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
