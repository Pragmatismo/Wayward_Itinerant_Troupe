"""Stat diagrams for the balancing workbench, using live simulation previews.

This canvas is a comparison board, not a running battle. Distances use a common
scale across the creature cards; apparatus distances are labelled as fractions
of field width, so the reference stays explicit for every field size.
"""
from __future__ import annotations

import colorsys
import math

from .catalog import APPARATUS, RESERVES, UNITS

CREATURES = tuple(UNITS) + tuple(RESERVES) + ('locust',)
TIER_COLORS = ('#6d817c', '#39854c', '#327bad', '#8658a4', '#be8e22')
TIER_LABELS = ('Base', 'I', 'II', 'III', 'Machine')
PAPER, BOARD, INK, MUTED = '#fffcf4', '#e8eee1', '#213d30', '#748074'
METRIC_NAMES = {
    'speed': 'One-turn movement', 'range': 'Attack reach', 'attack_area': 'Attack footprint',
    'intelligence': 'Target selection', 'consumption': 'Bugs per attack',
    'vision': 'Vision', 'capacity': 'Capacity before pooping', 'thirst': 'Thirst threshold',
    'thirst_per_turn': 'Thirst gained per turn', 'poop': 'Retreat before pooping',
    'drink': 'Time spent drinking', 'wander_speed': 'Locust wandering movement',
    'feeding_turns': 'Locust feeding duration', 'special_0': 'First special',
    'special_1': 'Second special', 'special_2': 'Third special',
}


def _number(value, default=0.):
    try:
        value = float(value)
        return value if math.isfinite(value) else default
    except (TypeError, ValueError):
        return default


def _fmt(value):
    value = _number(value)
    return f'{value:.3g}'


def _name(kind):
    return (UNITS.get(kind) or RESERVES.get(kind) or APPARATUS.get(kind) or {}).get('name', kind.title())


class BalanceBoard:
    """Render one representative of every creature and apparatus.

    ``samples`` optionally maps creature kinds (or ``(kind, metric)`` pairs) to
    numeric random samples. A gold diamond marks the supplied sampled value.
    """
    CARD_W, CARD_H = 300, 270

    def __init__(self, canvas, assets):
        self.canvas, self.assets = canvas, assets
        self.refs, self.cards = [], {}
        self.scale = 1.
        self.scalar_scale = 1.
        self.metric = 'speed'
        self._previews = {}

    def hit_test(self, x, y):
        x, y = self.canvas.canvasx(x), self.canvas.canvasy(y)
        return next((kind for kind, (left, top, right, bottom) in self.cards.items()
                     if left <= x <= right and top <= y <= bottom), None)

    def _photo(self, kind, x, y, size=50):
        photo = self.assets.photo(kind, size)
        self.refs.append(photo)
        self.canvas.create_image(x, y, image=photo)

    def _text(self, x, y, text, size=9, color=INK, bold=False, **kwargs):
        return self.canvas.create_text(x, y, text=text, fill=color,
            font=('DejaVu Sans', size, 'bold' if bold else 'normal'), **kwargs)

    @staticmethod
    def _preview(settings, kind, metric, tier):
        try:
            result = settings.preview(kind, metric, tier)
        except (KeyError, ValueError):
            return None
        if not isinstance(result, dict) or result.get('value') is None:
            return None
        return result

    def _tiers(self, settings, kind, metric):
        if metric.startswith('special_'):
            candidates = (1, 2, 3)
        elif kind == 'locust' or kind in RESERVES or metric == 'thirst_per_turn':
            candidates = (0,)
        elif metric in ('poop', 'drink'):
            candidates = (0, 1, 2)
        else:
            candidates = (0, 1, 2, 3, 4)
        records, seen = [], set()
        for tier in candidates:
            data = self._preview(settings, kind, metric, tier)
            if data is None:
                continue
            # Don't imply nonexistent tiers for a stat that is not upgraded.
            signature = tuple(round(_number(data.get(k)), 8) for k in
                              ('value', 'low', 'high', 'radius', 'distance', 'duration', 'quantity'))
            if signature in seen:
                continue
            seen.add(signature)
            records.append((tier, data))
        return records

    def draw(self, settings, metric, selected_kind='chicken', show_all=True, samples=None):
        c = self.canvas
        c.delete('all')
        self.refs, self.cards, self._previews = [], {}, {}
        self.metric = metric
        self.settings = settings
        samples = samples or {}
        width = max(600, c.winfo_width())
        columns = max(2, min(4, int((width-24)/(self.CARD_W+12))))
        world_w = max(width, columns*(self.CARD_W+12)+12)
        c.configure(bg=BOARD)
        self._text(16, 18, METRIC_NAMES.get(metric, metric.replace('_', ' ').title()), 15, INK, True, anchor='w')
        caption=('Click a card to edit · Spatial diagrams share one scale · Bars use their labelled units'
                 if show_all else 'Selected creature uses the diagram space · Click another card to inspect it')
        self._text(16, 43, caption,
                   9, MUTED, anchor='w')
        for i, (label, color) in enumerate(zip(TIER_LABELS, TIER_COLORS)):
            x = 16+i*105
            c.create_line(x, 65, x+17, 65, fill=color, width=4)
            self._text(x+23, 65, label, 8, MUTED, anchor='w')
        self._text(16, 86, 'Dashed bounds = randomizer range   ◆ = sampled roll', 8, MUTED, anchor='w')

        maximum, scalar_maximum = .001, .001
        for kind in CREATURES:
            tiers = self._tiers(settings, kind, metric)
            self._previews[kind] = tiers
            if show_all or kind==selected_kind:
                for _, data in tiers:
                    maximum = max(maximum, self._extent(data, metric))
                    scalar_maximum = max(scalar_maximum, _number(data.get('high', data.get('value'))))
        # A fixed scale shared across cards makes relative effectiveness visible.
        circular = metric in ('vision', 'attack_area') or metric.startswith('special_')
        self.scale = (76 if circular else 198)/maximum
        self.scalar_scale = 198/scalar_maximum
        unit = 'plant spacing' if circular or metric in ('speed', 'range', 'wander_speed') else 'stat unit'
        if show_all or selected_kind in CREATURES:
            self._text(world_w-16, 86, f'1 {unit} = {_fmt(self.scale)} px', 8, MUTED, anchor='e')
        start_y = 104
        for index, kind in enumerate(CREATURES):
            x = 12+(index % columns)*(self.CARD_W+12)
            y = start_y+(index//columns)*(self.CARD_H+12)
            active = show_all or kind == selected_kind
            self._creature(settings, kind, x, y, selected_kind == kind, active, samples)

        creature_rows = math.ceil(len(CREATURES)/columns)
        apparatus_y = start_y+creature_rows*(self.CARD_H+12)+23
        self._text(16, apparatus_y-9, 'FIELD APPARATUS · ALL UPGRADE LEVELS', 11, INK, True, anchor='w')
        for index, kind in enumerate(APPARATUS):
            x = 12+(index % columns)*(self.CARD_W+12)
            y = apparatus_y+12+(index//columns)*(self.CARD_H+12)
            self._apparatus(settings, kind, x, y, kind == selected_kind,
                            show_all or kind == selected_kind)
        bottom = apparatus_y+12+math.ceil(len(APPARATUS)/columns)*(self.CARD_H+12)
        c.configure(scrollregion=(0, 0, world_w, bottom+12))
        return dict(width=world_w, height=bottom+12, scale=self.scale)

    def _card(self, kind, x, y, selected):
        self.cards[kind] = x, y, x+self.CARD_W, y+self.CARD_H
        self.canvas.create_rectangle(x, y, x+self.CARD_W, y+self.CARD_H,
            fill='#f4f9e6' if selected else PAPER, outline='#3d7447' if selected else '#cdd7c5', width=3 if selected else 1)
        self._text(x+14, y+18, _name(kind), 12, INK, True, anchor='w')

    @staticmethod
    def _extent(data, metric):
        if metric.startswith('special_'):
            if data.get('shape') == 'buff':
                return 0.
            # Special primary values may be durations or quantities. Only
            # world distances contribute to the shared diagram scale.
            extent = max(_number(data.get('radius')), _number(data.get('distance')))
            value = _number(data.get('value'))
            if value and BalanceBoard._geometry_random(data):
                extent *= max(1., _number(data.get('high', value))/value)
            return extent
        return _number(data.get('high', data.get('value')))

    @staticmethod
    def _bounds(data, magnitude):
        """Transfer a special's power roll to its distance or radius."""
        if not BalanceBoard._geometry_random(data):
            return magnitude, magnitude
        value = _number(data.get('value'))
        if value:
            return tuple(magnitude*_number(data.get(key, value))/value for key in ('low', 'high'))
        return magnitude, magnitude

    @staticmethod
    def _sample_distance(data, sample, magnitude):
        value = _number(data.get('value'))
        return magnitude*_number(sample)/value if value else magnitude

    @staticmethod
    def _geometry_random(data):
        return data.get('random_geometry', data.get('unit') not in ('turns', 'birds'))

    def _creature(self, settings, kind, x, y, selected, active, samples):
        self._card(kind, x, y, selected)
        tiers = self._previews[kind]
        if not active:
            self._photo(kind, x+150, y+125, 64)
            self._text(x+150, y+206, 'Select to inspect', 10, MUTED)
            return
        if not tiers:
            self._photo(kind, x+150, y+120, 64)
            self._text(x+150, y+186, 'Not used by this creature', 10, MUTED)
            self._text(x+150, y+217, 'Choose a relevant behavior or special.', 8, MUTED)
            return
        metric = self.metric
        title = tiers[0][1].get('label') or METRIC_NAMES.get(metric, metric)
        self._text(x+14, y+40, title, 9, MUTED, anchor='w', width=272)
        sample = samples.get((kind, metric), samples.get(kind))
        if isinstance(sample, dict):
            sample = sample.get('value')
        if metric in ('speed', 'range', 'wander_speed'):
            self._trajectory(kind, x, y, tiers, sample, active)
        elif metric in ('vision', 'attack_area'):
            self._circles(kind, x, y, tiers, sample, metric == 'vision', active)
        elif metric == 'intelligence':
            self._intelligence(kind, x, y, tiers, sample, active)
        elif metric.startswith('special_'):
            self._special(kind, x, y, tiers, sample, active)
        else:
            self._bars(kind, x, y, tiers, sample, active)
        details = []
        for tier, data in tiers:
            details.append(f'{TIER_LABELS[tier]} {_fmt(data["value"])}')
        unit = tiers[0][1].get('unit', '')
        self._text(x+150, y+234, ' · '.join(details), 8, INK, width=280, justify='center')
        low, high = tiers[0][1].get('low'), tiers[0][1].get('high')
        bounds = ''
        if low is not None and high is not None and abs(_number(high)-_number(low)) > 1e-8:
            bounds = f' · roll {_fmt(low)}–{_fmt(high)}'
        if sample is not None:
            bounds += f' · sample {_fmt(sample)}'
        self._text(x+150, y+255, str(unit)+bounds, 8, MUTED, width=280)

    def _trajectory(self, kind, x, y, tiers, sample, active):
        c = self.canvas
        sx, sy = x+47, y+135
        c.create_line(sx, sy, x+275, sy, fill='#dde3d4', width=1)
        self._photo(kind, sx-18, sy-58, 42)
        for tier, data in reversed(tiers):
            color = TIER_COLORS[tier] if active else '#a5b09e'
            value = max(0., _number(data['value']))
            end = sx+value*self.scale
            low = sx+max(0., _number(data.get('low', value)))*self.scale
            high = sx+max(0., _number(data.get('high', value)))*self.scale
            if high-low > 1:
                c.create_line(low, sy, high, sy, fill=color, width=14, stipple='gray25')
                c.create_line(low, sy-11, low, sy+11, fill=color, width=1, dash=(2, 3))
                c.create_line(high, sy-11, high, sy+11, fill=color, width=1, dash=(2, 3))
            c.create_line(sx, sy, end, sy, fill=color, width=5 if tier == tiers[0][0] else 3, arrow='last')
            c.create_oval(end-4, sy-4, end+4, sy+4, fill=color, outline=PAPER)
            offset = (-25, -45, 25, 45, 65)[tier]
            label_y = sy+offset
            c.create_line(end, sy+(6 if offset>0 else -6), end,
                          label_y+(-7 if offset>0 else 7), fill=color, width=1)
            self._text(end, label_y, TIER_LABELS[tier], 7, color)
        if sample is not None:
            self._diamond(sx+max(0., _number(sample))*self.scale, sy, '#d29b21')

    def _circles(self, kind, x, y, tiers, sample, vision, active):
        c = self.canvas
        cx, cy = x+150, y+137
        self._photo(kind, cx, cy, 42)
        for tier, data in reversed(tiers):
            color = TIER_COLORS[tier] if active else '#a5b09e'
            value = max(0., _number(data.get('radius', data['value'])))
            radius = value*self.scale
            c.create_oval(cx-radius, cy-radius, cx+radius, cy+radius, outline=color, width=2)
            angle = -.9+tier*.24
            self._text(cx+math.cos(angle)*(radius+8), cy+math.sin(angle)*(radius+8), TIER_LABELS[tier], 7, color)
            low, high = self._bounds(data, value)
            if high-low > 1e-8:
                for boundary in (low, high):
                    r = max(0., boundary)*self.scale
                    c.create_oval(cx-r, cy-r, cx+r, cy+r, outline=color, dash=(2, 4))
        if vision:
            c.create_line(cx, cy, cx+32, cy, fill='#354b3c', width=2, arrow='last')
            if not self.metric.startswith('special_'):
                self._text(x+150, y+210, 'Circle = reach; arrow = facing', 8, MUTED)
        else:
            # Dots illustrate victims, rather than duplicate locust entities.
            count = min(16, max(1, round(_number(tiers[0][1].get('quantity', 1)))))
            for i in range(count):
                angle = i*2.399
                distance = min(35., 5+5*math.sqrt(i))
                px, py = cx+math.cos(angle)*distance, cy+math.sin(angle)*distance
                c.create_oval(px-2, py-2, px+2, py+2, fill='#b95b35', outline='')
        if sample is not None and self._geometry_random(tiers[0][1]):
            radius = _number(tiers[0][1].get('radius', tiers[0][1]['value']))
            magnitude = self._sample_distance(tiers[0][1], sample, radius)
            self._diamond(cx+max(0., magnitude)*self.scale, cy, '#d29b21')

    def _bars(self, kind, x, y, tiers, sample, active):
        c = self.canvas
        self._photo(kind, x+42, y+105, 48)
        top = y+75
        bar_scale = self.scalar_scale
        for row, (tier, data) in enumerate(tiers):
            cy = top+row*23
            color = TIER_COLORS[tier] if active else '#a5b09e'
            start = x+76
            end = start+max(0., _number(data['value']))*bar_scale
            c.create_rectangle(start, cy-5, x+280, cy+6, fill='#e9ecdf', outline='')
            c.create_rectangle(start, cy-5, end, cy+6, fill=color, outline='')
            self._text(start-5, cy, TIER_LABELS[tier], 7, color, anchor='e')
            low = start+max(0., _number(data.get('low', data['value'])))*bar_scale
            high = start+max(0., _number(data.get('high', data['value'])))*bar_scale
            if high-low > 1:
                c.create_line(low, cy-8, high, cy-8, fill=color, width=2)
                for px in (low, high):
                    c.create_line(px, cy-11, px, cy-5, fill=color)
        if sample is not None:
            self._diamond(x+76+max(0., _number(sample))*bar_scale, top, '#d29b21')
        if self.metric == 'consumption':
            count = max(0, round(_number(tiers[0][1]['value'])))
            for i in range(min(count, 32)):
                px, py = x+25+(i%16)*15, y+183+(i//16)*13
                c.create_oval(px-3, py-3, px+3, py+3, fill='#b95b35', outline='')
            self._text(x+150, y+213, f'{count} bugs / attack' + (' (first 32 drawn)' if count>32 else ''), 8, MUTED)

    def _intelligence(self, kind, x, y, tiers, sample, active):
        c = self.canvas
        self._photo(kind, x+42, y+125, 46)
        targets = ((x+210,y+88),(x+258,y+130),(x+188,y+181))
        for i,(px,py) in enumerate(targets):
            c.create_oval(px-6,py-6,px+6,py+6,fill='#b95b35',outline='')
            self._text(px,py+16,('near','far','cluster')[i],7,MUTED)
            c.create_line(x+73,y+125,px-10,py,fill='#bac6b4',dash=(3,4))
        self._text(x+150,y+210,'Pool = share of visible targets assessed',8,MUTED)
        for row,(tier,data) in enumerate(tiers):
            py=y+75+row*23
            value=_number(data['value'])
            fraction=(value/10 if kind=='locust' else
                      self.settings.get('behavior.target_sample_base',.15)+value*
                      self.settings.get('behavior.target_intelligence_factor',.1))
            percent=max(0.,min(1.,fraction))*100
            self._text(x+86,py,f'{TIER_LABELS[tier]} {_fmt(value)} · {percent:.0f}% pool',7,
                       TIER_COLORS[tier] if active else MUTED,anchor='w')

    def _special(self, kind, x, y, tiers, sample, active):
        data = tiers[0][1]
        name = str(data.get('label', ''))
        shape = data.get('shape', '')
        if name == 'Murmuration':
            c=self.canvas
            self._photo(kind,x+43,y+82,42)
            for tier,record in reversed(tiers):
                sy=y+118+tier*18
                color=TIER_COLORS[tier]
                radius=_number(record.get('radius'))*self.scale
                c.create_line(x+30,sy,x+270,sy,fill=color,width=max(2,round(radius*2)),
                              stipple='gray25',arrow='last')
                flock=max(1,round(_number(record.get('flock',1))))
                for i in range(min(flock,10)):
                    bx=x+40+i*210/max(1,min(flock,10)-1)
                    c.create_line(bx-3,sy-3,bx,sy,bx+3,sy-3,fill=color,width=2)
                self._text(x+283,sy,TIER_LABELS[tier],7,color,anchor='e')
            self._text(x+150,y+190,'Whole-field pass; corridor width is to scale',8,MUTED,width=280)
        elif shape in ('circle','vision','semicircle') or name in ('Scratch Storm','Wing Flurry','Screech','Flock Call','Mob','Sentry Stance'):
            if shape != 'semicircle':
                self._circles(kind,x,y,tiers,sample,shape=='vision',active)
            else:
                c=self.canvas;cx,cy=x+113,y+140
                self._photo(kind,cx,cy,42)
                for tier,record in reversed(tiers):
                    magnitude=max(0.,_number(record.get('radius',record['value'])))
                    radius=magnitude*self.scale
                    c.create_arc(cx-radius,cy-radius,cx+radius,cy+radius,start=-90,extent=180,
                                 style='arc',outline=TIER_COLORS[tier],width=3)
                    low,high=self._bounds(record,magnitude)
                    if high-low > 1e-8:
                        for boundary in (low,high):
                            r=boundary*self.scale
                            c.create_arc(cx-r,cy-r,cx+r,cy+r,start=-90,extent=180,
                                         style='arc',outline=TIER_COLORS[tier],dash=(2,4))
                c.create_line(cx,cy,cx+85,cy,arrow='last',fill=INK,width=2)
                if sample is not None:
                    magnitude=self._sample_distance(data,sample,_number(data.get('radius')))
                    self._diamond(cx+magnitude*self.scale,cy,'#d29b21')
        elif 'Bake' in name or (not _number(data.get('distance')) and not _number(data.get('radius'))):
            self._bars(kind,x,y,tiers,sample,active)
        else:
            c=self.canvas;sx,sy=x+42,y+128
            self._photo(kind,sx,sy-31,46)
            for tier,record in reversed(tiers):
                distance=max(0.,_number(record.get('distance',record['value'])))
                end=sx+distance*self.scale
                color=TIER_COLORS[tier]
                low,high=self._bounds(record,distance)
                if high-low > 1e-8:
                    for boundary in (low,high):
                        bx=sx+boundary*self.scale
                        c.create_line(bx,sy-19,bx,sy+19,fill=color,dash=(2,4))
                if name in ('Dive Frenzy','Peck Combo'):
                    points=[sx,sy]
                    for i in range(1,5):
                        px=sx+(end-sx)*i/4;py=sy+(14 if i%2 else -14)
                        points.extend((px,py))
                        c.create_oval(px-3,py-3,px+3,py+3,fill=color,outline='')
                    c.create_line(*points,fill=color,width=3,arrow='last')
                else:
                    radius=max(0.,_number(record.get('radius')))*self.scale
                    c.create_line(sx,sy,end,sy,fill=color,width=max(3,min(40,round(radius*2))),stipple='gray25')
                    c.create_line(sx,sy,end,sy,fill=color,width=2,arrow='last')
                self._text(end,sy-25-tier*10,TIER_LABELS[tier],7,color)
            if sample is not None:
                magnitude=self._sample_distance(data,sample,_number(data.get('distance',data['value'])))
                self._diamond(sx+magnitude*self.scale,sy,'#d29b21')
        facts=[]
        if 'radius' in data and shape!='buff': facts.append(f'Radius {_fmt(data["radius"])}')
        if 'distance' in data and data.get('distance')!=data.get('radius'):
            facts.append(f'move {_fmt(data["distance"])}')
        if 'quantity' in data: facts.append(f'{_fmt(data["quantity"])} bugs')
        if 'duration' in data: facts.append(f'{_fmt(data["duration"])} turns')
        if 'probability' in data: facts.append(f'{100*_number(data["probability"]):.1f}% chance')
        if 'decay' in data: facts.append(f'×{_fmt(data["decay"])}/chain')
        if 'multiplier' in data: facts.append(f'×{_fmt(data["multiplier"])} stats')
        if 'charge' in data: facts.append(f'{100*_number(data["charge"]):.1f}% charge/turn')
        if facts:self._text(x+150,y+208,' · '.join(facts),8,MUTED,width=280)

    def _diamond(self, x, y, color):
        self.canvas.create_polygon(x,y-7,x+6,y,x,y+7,x-6,y,fill=color,outline=PAPER,width=1)

    def _apparatus(self, settings, kind, x, y, selected, active=True):
        c=self.canvas
        self._card(kind,x,y,selected)
        records=[]
        for level in range(1,APPARATUS[kind]['max_level']+1):
            try: record=settings.apparatus_preview(kind,level)
            except (KeyError,ValueError): continue
            if isinstance(record,dict):records.append((level,record))
        if not records:
            self._photo(kind+'1',x+150,y+110,54)
            self._text(x+150,y+150,'No preview available',10,MUTED)
            return
        if not active:
            self._photo(kind+'1',x+150,y+105,60)
            data=records[0][1]
            if kind=='water': summary=f'{_fmt(data.get("duration"))} turns to drink'
            elif kind=='catapult': summary=f'{100*_number(data.get("distance_fraction")):.0f}% of field width'
            else: summary=f'{100*_number(data.get("probability")):.1f}% chance / turn · {_fmt(data.get("quantity"))} birds'
            self._text(x+150,y+161,data.get('label',kind),10,MUTED)
            self._text(x+150,y+186,summary,9,MUTED,width=280)
            self._text(x+150,y+237,'Select to compare all upgrade levels.',8,MUTED)
            return
        self._photo(kind+str(APPARATUS[kind]['max_level']),x+42,y+73,54)
        if kind=='water':
            self._text(x+93,y+55,'Drinking duration / remote coverage',9,MUTED,anchor='w',width=185)
            maximum=max(1.,max(_number(data.get('radius_fraction')) for _,data in records))
            for row,(level,data) in enumerate(records):
                cy=y+91+row*23
                color=self._level_color(level,5)
                self._text(x+18,cy,str(level),8,color,True,anchor='w')
                duration=_number(data.get('duration',data.get('value')))
                fraction=_number(data.get('radius_fraction',data.get('range_fraction',0)))
                if fraction:
                    c.create_line(x+54,cy,x+54+fraction/maximum*105,cy,fill='#3a9dcc',width=4,arrow='last')
                    desc=f'{fraction*100:.0f}% field · {_fmt(duration)} turn'
                else:
                    c.create_rectangle(x+54,cy-5,x+54+min(duration,6)*22,cy+6,fill=color,outline='')
                    desc=f'{_fmt(duration)} turns'
                self._text(x+280,cy,desc,8,INK,anchor='e')
            speed=_number(records[-1][1].get('speed'))
            self._text(x+150,y+239,f'Robo movement: {_fmt(speed)} plant spaces / turn',8,MUTED,width=280)
        elif kind=='catapult':
            sx,sy=x+39,y+143
            c.create_line(sx,sy,x+270,sy,fill='#d9dfd0',width=1)
            maximum=max(1.,max(_number(data.get('high',data.get('distance_fraction'))) for _,data in records))
            field_scale=225/maximum
            field_end=sx+field_scale
            c.create_line(field_end,sy-28,field_end,sy+28,fill='#c9d0bf',dash=(2,3))
            self._text(field_end,sy-38,'field edge',7,MUTED)
            for level,data in reversed(records):
                fraction=max(0.,_number(data.get('distance_fraction',data.get('value'))))
                end=sx+fraction*field_scale
                color=self._level_color(level,5)
                low=sx+_number(data.get('low',fraction))*field_scale
                high=sx+_number(data.get('high',fraction))*field_scale
                c.create_line(low,sy-6-level,high,sy-6-level,fill=color,width=2,dash=(2,2))
                c.create_line(sx,sy,end,sy,fill=color,width=3,arrow='last')
                c.create_oval(end-4,sy-4,end+4,sy+4,fill=color,outline=PAPER)
                self._text(end,sy+(-18 if level%2 else 18),str(level),8,color,True)
            self._text(x+150,y+193,'Markers = launch fraction of field length',8,MUTED,width=280)
            lines=[]
            for level,data in records:
                fraction=_number(data.get('distance_fraction',data.get('value')))
                lines.append(f'{level}: {fraction*100:.0f}%')
            self._text(x+150,y+219,' · '.join(lines),8,INK,width=280)
            errors=' / '.join(f'{math.degrees(_number(data.get("angle_error"))):.0f}°' for _,data in records)
            self._text(x+150,y+248,f'Directional error by level: ± {errors}',8,MUTED,width=280)
        else:
            max_flock=max(1,max(_number(data.get('quantity',data.get('flock',1))) for _,data in records))
            for level,data in records:
                px=x+28+(level-1)*26
                probability=_number(data.get('probability'))
                flock=_number(data.get('quantity',data.get('flock',1)))
                bar=flock/max_flock*85
                color=self._level_color(level,10)
                c.create_rectangle(px-7,y+182-bar,px+7,y+182,fill=color,outline='')
                self._text(px,y+195,str(level),7,MUTED)
                self._text(px,y+176-bar,f'{probability*100:.1f}%',6,color)
            self._text(x+150,y+220,'Bar height = flypast flock size · Labels = chance / turn',8,MUTED,width=280)
            reserve=_number(records[-1][1].get('reserve_probability'))
            self._text(x+150,y+248,f'Top-tier reserve chance: {100*reserve:.2f}% / turn',8,MUTED,width=280)

    @staticmethod
    def _level_color(level, total):
        r,g,b=colorsys.hsv_to_rgb(.30+(level-1)/max(1,total-1)*.47,.58,.62)
        return '#%02x%02x%02x'%(round(r*255),round(g*255),round(b*255))
