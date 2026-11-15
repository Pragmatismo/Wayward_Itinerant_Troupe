"""Balance overlays on the same planted field and world scale as a battle."""
from __future__ import annotations

import colorsys
import math

from PIL import Image, ImageDraw

from .art import FieldRenderer
from .catalog import APPARATUS, RESERVES, UNITS
from .cone_geometry import sector_points, swept_cone_polygons
from .navigation import FLYING, PADDING, GroundNavigator

CREATURES = tuple(UNITS) + tuple(RESERVES) + ('locust',)
TIER_COLORS = ('#e4ead8', '#83e06e', '#64baff', '#e8a1ff', '#ffce61')
TIER_LABELS = ('Base', 'I', 'II', 'III', 'Machine')
INK = '#213d30'
METRIC_NAMES = {
    'speed': 'One-turn movement', 'range': 'Attack reach', 'attack_area': 'Attack footprint',
    'intelligence': 'Target selection', 'consumption': 'Bugs per attack',
    'vision': 'Vision', 'capacity': 'Capacity before pooping', 'thirst': 'Thirst threshold',
    'thirst_per_turn': 'Thirst gained per turn', 'poop': 'Retreat before pooping',
    'drink': 'Time spent drinking', 'wander_speed': 'Locust wandering movement',
    'feeding_turns': 'Locust feeding duration', 'special_0': 'First special',
    'special_1': 'Second special', 'special_2': 'Third special',
    'apparatus': 'Apparatus effectiveness',
}


def _number(value, default=0.):
    try:
        value = float(value)
        return value if math.isfinite(value) else default
    except (TypeError, ValueError):
        return default


def _fmt(value):
    return f'{_number(value):.3g}'


def _name(kind):
    return (UNITS.get(kind) or RESERVES.get(kind) or APPARATUS.get(kind) or {}).get('name', kind.title())


def _rgba(color, alpha=255):
    return tuple(int(color[i:i+2], 16) for i in (1, 3, 5)) + (alpha,)


class ReferenceField(FieldRenderer):
    """Retain the whole reference field so native canvas scrolling stays complete."""
    def _on_screen(self, x, y, radius):
        return True


class BalanceBoard:
    """All distances are world units multiplied by the game's plant spacing.

    Stat edits never change the camera scale. Large areas are clipped to the
    board, rather than shrinking the plants to fit an ability's range.
    """
    def __init__(self, canvas, assets, rows=6, cols=6):
        self.canvas, self.assets = canvas, assets
        self.rows, self.cols = rows, cols
        self.renderer = ReferenceField(canvas, assets)
        self.navigator = GroundNavigator(rows, cols)
        self.refs, self.tokens, self.positions = [], {}, {}
        self.cards = self.tokens  # Existing callers can still inspect hit bounds.
        self.layout, self.details = {}, []
        self.scale = 1.
        self.font_size = 14
        self.metric = 'speed'
        self._previews = {}

    @property
    def zoom(self):
        return self.renderer.zoom

    @zoom.setter
    def zoom(self, value):
        self.renderer.zoom = value

    def to_canvas(self, x, y):
        return self.renderer.to_canvas(x, y)

    def hit_test(self, x, y):
        x, y = self.canvas.canvasx(x), self.canvas.canvasy(y)
        # Prefer the nearest token when the small-field hit areas overlap.
        hits = [(math.hypot(x-(a+c)/2, y-(b+d)/2), kind)
                for kind, (a, b, c, d) in self.tokens.items() if a <= x <= c and b <= y <= d]
        return min(hits)[1] if hits else None

    @staticmethod
    def _preview(settings, kind, metric, tier):
        try:
            return settings.preview(kind, metric, tier)
        except (KeyError, ValueError):
            return None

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
            signature = tuple(round(_number(data.get(k)), 8) for k in
                              ('value', 'low', 'high', 'radius', 'distance', 'duration', 'quantity'))
            if signature not in seen:
                seen.add(signature)
                records.append((tier, data))
        return records

    @staticmethod
    def _bounds(data, magnitude):
        if data.get('random_geometry', data.get('unit') not in ('turns', 'birds')):
            value = _number(data.get('value'))
            if value:
                return tuple(magnitude * _number(data.get(key, value)) / value for key in ('low', 'high'))
        return magnitude, magnitude

    def _positions(self):
        # Intersections of plant rows leave walking animals outside plant cores.
        xs = (1 if self.cols > 3 else 0, self.cols // 2, self.cols - 1)
        ys = (1, self.rows / 2, self.rows - 1)
        positions = {kind: (xs[i % 3], ys[i // 3])
                     for i, kind in enumerate(CREATURES[:-1])}
        positions['locust'] = (self.cols + PADDING / 2, self.rows / 2)
        positions.update({kind: (-PADDING / 2, self.rows * (.2 + .3*i))
                          for i, kind in enumerate(APPARATUS)})
        return positions

    def draw(self, settings, metric, selected_kind='chicken', show_all=False, samples=None):
        self.settings, self.metric = settings, metric
        self.refs, self.tokens, self.details = [], {}, []
        self.cards = self.tokens
        self.positions = self._positions()
        self.layout = self.renderer.draw({'units': [], 'locusts': [], 'effects': []},
                                         self.rows, self.cols, placement_mode=False)
        self.scale = self.layout['cell']
        self._previews = {kind: self._tiers(settings, kind, metric) for kind in CREATURES}
        width, height = (max(1, math.ceil(self.layout[k])) for k in ('world_width', 'world_height'))
        overlay = Image.new('RGBA', (width, height))
        self._overlay_size = overlay.size
        draw = ImageDraw.Draw(overlay)
        self.geometry = []  # World-space records also make scale checks straightforward.
        for kind in CREATURES:
            if show_all or kind == selected_kind:
                self._creature_overlay(draw, kind, samples or {})
        for kind in APPARATUS:
            if kind == selected_kind or (show_all and metric == 'apparatus'):
                self._apparatus_overlay(draw, kind)
        # Coverage may exceed the field. Keep its true size and clip the pixels.
        mask = Image.new('L', overlay.size)
        ImageDraw.Draw(mask).rectangle(self._field_box(), fill=255)
        overlay.putalpha(Image.composite(overlay.getchannel('A'), Image.new('L', overlay.size), mask))
        photo = self.assets.as_photo(overlay)
        self.refs.append(photo)
        self.canvas.create_image(width/2, height/2, image=photo)
        for kind, position in self.positions.items():
            self._token(kind, position, kind == selected_kind)
        # Short movement ranges can end inside the normal-sized animal icon.
        # Keep the exact endpoint ticks visible above that icon, at true scale.
        if metric in ('speed', 'wander_speed'):
            for record in self.geometry:
                if 'end' not in record:
                    continue
                x, y = self.to_canvas(*record['end'])
                tier = record['tier']
                tick = 6+tier*3
                self.canvas.create_line(x, y-tick, x, y+tick, fill=TIER_COLORS[tier], width=3)
        self._ruler()
        self._describe(selected_kind, samples or {})
        return dict(width=width, height=height, scale=self.scale)

    def _field_box(self):
        b = self.layout
        return b['left']-PADDING*self.scale, b['top'], b['right']+PADDING*self.scale, b['bottom']

    def _circle(self, draw, origin, radius, color, fill=False, dashed=False, semicircle=False):
        cx, cy = self.to_canvas(*origin)
        radius = max(0., radius) * self.scale
        width, height = self._overlay_size
        furthest = max(math.hypot(cx-x, cy-y) for x in (0, width) for y in (0, height))
        if radius >= furthest:
            # Valid balance experiments can have enormous radii. Clip before
            # passing coordinates to Pillow's integer drawing implementation.
            if fill and not dashed:
                left = max(0, cx) if semicircle else 0
                if left < width:
                    draw.rectangle((left, 0, width, height), fill=_rgba(color, 22))
            return
        box = cx-radius, cy-radius, cx+radius, cy+radius
        if dashed:
            start, end = (-90, 90) if semicircle else (0, 360)
            for angle in range(start, end, 12):
                draw.arc(box, angle, angle+6, fill=_rgba(color, 200), width=2)
        elif semicircle:
            draw.pieslice(box, -90, 90, fill=_rgba(color, 28) if fill else None,
                          outline=_rgba(color), width=3)
        else:
            draw.ellipse(box, fill=_rgba(color, 22) if fill else None, outline=_rgba(color), width=3)

    def _sector_points(self, origin, radius, angle, facing):
        """A forward sector in pixels; extremely large experiments still clip safely."""
        return sector_points(self.to_canvas(*origin), radius*self.scale, angle, facing, self._overlay_size)

    @staticmethod
    def _dashed_line(draw, points, color):
        phase = 0.
        for a, b in zip(points, points[1:]):
            length = math.dist(a, b)
            start = 0.
            while start < length-1e-9:
                ink = phase < 4
                run = min(length-start, (4 if ink else 9)-phase)
                if ink:
                    low, high = start/length, (start+run)/length
                    draw.line((tuple(x+(y-x)*low for x,y in zip(a,b)),
                               tuple(x+(y-x)*high for x,y in zip(a,b))), fill=_rgba(color, 210), width=2)
                start += run
                phase = (phase+run) % 9

    def _cone(self, draw, origin, radius, angle, color, facing=(1, 0), fill=False, dashed=False):
        points = self._sector_points(origin, radius, angle, facing)
        if fill and not dashed:
            draw.polygon(points, fill=_rgba(color, 25))
        if dashed:
            self._dashed_line(draw, [*points, points[0]], color)
        else:
            draw.line([*points, points[0]], fill=_rgba(color), width=3, joint='curve')

    def _swept_cone(self, draw, path, radius, angle, color, fill=True, dashed=False):
        pixels = [self.to_canvas(*p) for p in path]
        for points in swept_cone_polygons(pixels, radius*self.scale, angle, self._overlay_size):
            if fill and not dashed:
                draw.polygon(points, fill=_rgba(color, 25))
            if dashed:
                self._dashed_line(draw, [*points, points[0]], color)
            else:
                draw.line([*points, points[0]], fill=_rgba(color), width=2, joint='curve')

    def _path(self, draw, points, color, radius=0., marker=0):
        pixels = [self.to_canvas(*p) for p in points]
        if len(pixels) < 2:
            return
        if radius:
            stroke = min(2*max(self._overlay_size), max(2, round(2*radius*self.scale)))
            draw.line(pixels, fill=_rgba(color, 38), width=stroke, joint='curve')
        draw.line(pixels, fill=_rgba(color), width=5, joint='curve')
        x, y = pixels[-1]
        dx, dy = x-pixels[-2][0], y-pixels[-2][1]
        length = math.hypot(dx, dy) or 1.
        ux, uy = dx/length, dy/length
        # Arrow and tier tick at the actual endpoint, without offsetting distance.
        draw.polygon([(x, y), (x-ux*10-uy*6, y-uy*10+ux*6),
                      (x-ux*10+uy*6, y-uy*10-ux*6)], fill=_rgba(color))
        tick = 6 + marker*3
        draw.line((x, y-tick, x, y+tick), fill=_rgba(color), width=3)

    def movement_path(self, kind, distance, airborne=False):
        """Use the game's ground routing and consume one turn's movement budget."""
        origin = self.positions[kind]
        direction = -1 if kind == 'locust' else 1
        target = (max(-PADDING, min(self.cols+PADDING, origin[0]+direction*distance)), origin[1])
        route = [target] if kind in FLYING or kind == 'locust' or airborne else self.navigator.route(origin, target)
        path, remaining = [origin], max(0, distance)
        for point in route:
            length = math.dist(path[-1], point)
            if length > remaining:
                fraction = remaining / length
                path.append(tuple(a+(b-a)*fraction for a,b in zip(path[-1], point)))
                break
            path.append(point)
            remaining -= length
        return path

    def _creature_overlay(self, draw, kind, samples):
        origin = self.positions[kind]
        tiers = self._previews[kind]
        direction = -1 if kind == 'locust' else 1
        for tier, data in reversed(tiers):
            color = TIER_COLORS[tier]
            metric, shape = self.metric, data.get('shape')
            radius = _number(data.get('radius'))
            distance = _number(data.get('distance'))
            angle = _number(data.get('angle', data.get('attack_angle',
                            self.settings.get(f'creature.{kind}.attack_angle', 90))), 90)
            facing = (-1, 0) if kind == 'locust' else (1, 0)
            if metric in ('speed', 'wander_speed'):
                distance = _number(data['value'])
                path = self.movement_path(kind, distance)
                self._path(draw, path, color, marker=tier)
                low, high = data.get('low', distance), data.get('high', distance)
                if high > low:
                    a, b = (self.to_canvas(*self.movement_path(kind, amount)[-1]) for amount in (low, high))
                    draw.line((a, b), fill=_rgba(color, 80), width=16)
                self.geometry.append(dict(kind=kind, tier=tier, distance=distance, origin=origin,
                                          end=path[-1], path=path))
            elif metric in ('range', 'attack_area', 'vision', 'consumption'):
                if metric == 'consumption' and kind == 'locust':
                    radius = self.settings.get('creature.locust.range')
                if radius:
                    cone = metric != 'vision' and kind != 'locust'
                    if cone:
                        self._cone(draw, origin, radius, angle, color, facing=facing, fill=tier == tiers[-1][0])
                    else:
                        self._circle(draw, origin, radius, color, fill=tier == tiers[-1][0])
                    low, high = self._bounds(data, radius)
                    if high-low > 1e-8:
                        for boundary in (low, high):
                            if cone:
                                self._cone(draw, origin, boundary, angle, color, facing=facing, dashed=True)
                            else:
                                self._circle(draw, origin, boundary, color, dashed=True)
                    self.geometry.append(dict(kind=kind, tier=tier, radius=radius, origin=origin,
                                              shape='cone' if cone else 'circle', angle=angle if cone else None,
                                              facing=facing))
            elif metric.startswith('special_') and shape != 'buff':
                if data.get('label') == 'Murmuration':
                    path = [(self.cols/2, 0), (self.cols/2, self.rows)]
                    self._swept_cone(draw, path, radius, angle, color)
                    self._path(draw, path, color)
                elif shape in ('swept_cone', 'corridor') and distance:
                    path = self.movement_path(kind, distance, airborne=data.get('label') == 'Flying Dash')
                    self._swept_cone(draw, path, radius, angle, color)
                    self._path(draw, path, color, marker=tier)
                    low, high = self._bounds(data, distance)
                    if high > low:
                        for boundary in (low, high):
                            point = self.movement_path(kind, boundary, airborne=data.get('label') == 'Flying Dash')[-1]
                            px, py = self.to_canvas(*point)
                            for offset in range(-18, 18, 6):
                                draw.line((px, py+offset, px, py+offset+3), fill=_rgba(color), width=2)
                elif radius:
                    if shape == 'cone':
                        self._cone(draw, origin, radius, angle, color, facing=facing, fill=tier == tiers[-1][0])
                    else:
                        self._circle(draw, origin, radius, color, fill=tier == tiers[-1][0])
                    low, high = self._bounds(data, radius)
                    if high > low:
                        for boundary in (low, high):
                            if shape == 'cone':
                                self._cone(draw, origin, boundary, angle, color, facing=facing, dashed=True)
                            else:
                                self._circle(draw, origin, boundary, color, dashed=True)
                self.geometry.append(dict(kind=kind, tier=tier, radius=radius, distance=distance, origin=origin,
                                          shape='swept_cone' if data.get('label') == 'Murmuration' else shape,
                                          angle=angle if shape in ('cone', 'swept_cone', 'corridor') else None,
                                          facing=facing))
        # One gold diamond represents the current sampled action, in world units.
        sample = samples.get(kind)
        if sample is not None and tiers:
            data = tiers[0][1]
            if self.metric in ('speed', 'wander_speed'):
                amount = _number(sample)
            elif self.metric in ('range', 'vision', 'attack_area'):
                amount = _number(sample)
            elif self.metric.startswith('special_') and data.get('random_geometry', True) and data.get('shape') != 'buff':
                magnitude = data.get('distance', data.get('radius', 0))
                amount = magnitude*_number(sample)/data['value'] if data['value'] else magnitude
            else:
                return
            moves = self.metric in ('speed', 'wander_speed') or (self.metric.startswith('special_') and data.get('distance'))
            x, y = (self.to_canvas(*self.movement_path(kind, amount, airborne=data.get('label') == 'Flying Dash')[-1]) if moves
                    else self.to_canvas(origin[0]+direction*amount, origin[1]))
            draw.polygon([(x,y-8),(x+7,y),(x,y+8),(x-7,y)], fill='#ffcb48', outline='#302b19')

    @staticmethod
    def _device_color(level, maximum):
        rgb = colorsys.hsv_to_rgb((level-1)/max(1, maximum)*.8, .45, 1.)
        return '#'+''.join(f'{round(component*255):02x}' for component in rgb)

    def _apparatus_overlay(self, draw, kind):
        origin = self.positions[kind]
        maximum = APPARATUS[kind]['max_level']
        for level in reversed(range(1, maximum+1)):
            data = self.settings.apparatus_preview(kind, level)
            color = self._device_color(level, maximum)
            if kind == 'water':
                radius = data['radius_fraction']*self.cols
                if radius:
                    self._circle(draw, origin, radius, color, fill=True)
                self.geometry.append(dict(kind=kind, tier=level, radius=radius, origin=origin))
            elif kind == 'catapult':
                distance = data['distance_fraction']*self.cols
                self._path(draw, [origin, (origin[0]+distance, origin[1])], color, marker=level)
                low, high = data['low']*self.cols, data['high']*self.cols
                if high > low:
                    draw.line((self.to_canvas(origin[0]+low, origin[1]), self.to_canvas(origin[0]+high, origin[1])),
                              fill=_rgba(color, 70), width=16)
                self.geometry.append(dict(kind=kind, tier=level, distance=distance, origin=origin))
            else:
                # Callers summon from the north; corridor width uses game units.
                self._path(draw, [(self.cols/2, 0), (self.cols/2, self.rows)], color, data['radius'])
                self.geometry.append(dict(kind=kind, tier=level, radius=data['radius'], origin=origin))

    def _token(self, kind, position, selected):
        x, y = self.to_canvas(*position)
        size = max(10, round(self.scale*.23)) if kind == 'locust' else max(36, round(self.scale*.86)) if kind in APPARATUS else max(21, round(self.scale*.5))
        radius = max(13, size/2+3)
        self.tokens[kind] = x-radius, y-radius, x+radius, y+radius
        if selected:
            self.canvas.create_oval(x-radius-3, y-radius-3, x+radius+3, y+radius+3,
                                    outline='#ffe0a0', fill='#204634', width=3)
        photo = self.assets.photo(kind+'1' if kind in APPARATUS else kind, size)
        self.refs.append(photo)
        self.canvas.create_image(x, y, image=photo)
        if selected:
            name = _name(kind)
            width = len(name)*self.font_size*.85+18
            text_y = y-radius-self.font_size-10
            self.canvas.create_rectangle(x-width/2, text_y-self.font_size, x+width/2, text_y+self.font_size,
                                         fill='#183d2c', outline='#ffe0a0', width=1)
            self.canvas.create_text(x, text_y, text=name, fill='#ffffff', font=('DejaVu Sans', self.font_size, 'bold'))

    def _ruler(self):
        c = self.canvas
        x, y = self.to_canvas(0, 0)
        end = x+self.scale
        # A white measuring bar spans exactly one plant-to-plant spacing.
        box_end = max(end+8, x+self.font_size*6.5)
        c.create_rectangle(x-8, y+8, box_end, y+42+self.font_size+4, fill='#193c2d', outline='#b4c59c')
        c.create_line(x, y+22, end, y+22, fill='#ffffff', width=3)
        for px in (x, end):
            c.create_line(px, y+15, px, y+29, fill='#ffffff', width=3)
        c.create_text(x+8, y+42, text='1 plant', fill='#ffffff', anchor='w',
                      font=('DejaVu Sans', self.font_size))

    def _describe(self, kind, samples):
        """Readable values live outside the field; labels never shrink with zoom."""
        if kind in APPARATUS:
            maximum = APPARATUS[kind]['max_level']
            for level in range(1, maximum+1):
                data = self.settings.apparatus_preview(kind, level)
                if kind == 'water':
                    facts = f"{_fmt(data['duration'])} turns to drink; jet reach {_fmt(data['radius_fraction']*self.cols)} plants"
                elif kind == 'catapult':
                    facts = f"{_fmt(data['distance_fraction']*self.cols)} plants; roll {_fmt(data['low']*self.cols)}–{_fmt(data['high']*self.cols)}"
                else:
                    facts = f"{100*data['probability']:.1f}% call; {data['quantity']} birds; {100*data['reserve_probability']:.1f}% reserve"
                self.details.append((self._device_color(level, maximum), f"{level}. {data['label']} — {facts}"))
            return
        tiers = self._previews.get(kind, [])
        if not tiers:
            self.details.append(('#ffffff', 'This creature does not use the selected behavior.'))
            return
        for tier, data in tiers:
            unit = data.get('unit', '').replace('spacings', 'plants')
            facts = [f"{TIER_LABELS[tier]}: {_fmt(data['value'])} {unit}"]
            angle = data.get('angle', data.get('attack_angle', self.settings.get(f'creature.{kind}.attack_angle', 90)))
            cone = (self.metric in ('range', 'attack_area', 'consumption') and kind != 'locust') or data.get('shape') in ('cone', 'swept_cone')
            if cone:
                facts.append(f"{_fmt(angle)}° forward")
            if data.get('high') != data.get('low'):
                facts.append(f"roll {_fmt(data['low'])}–{_fmt(data['high'])}")
            if self.metric.startswith('special_'):
                facts[0] = f"{TIER_LABELS[tier]} · {data['label']}: {_fmt(data['value'])} {unit}"
                if 'quantity' in data: facts.append(f"{_fmt(data['quantity'])} bugs")
                if 'duration' in data and data.get('unit') != 'turns': facts.append(f"{_fmt(data['duration'])} turns")
                if 'probability' in data: facts.append(f"{100*data['probability']:.0f}% initial chance")
                if 'decay' in data: facts.append(f"×{_fmt(data['decay'])} per chain")
                if 'charge' in data: facts.append(f"{100*data['charge']:.0f}% charge/turn")
                if 'multiplier' in data: facts.append(f"×{_fmt(data['multiplier'])} boost")
            self.details.append((TIER_COLORS[tier], ' · '.join(facts)))
        if self.metric in ('vision', 'range', 'attack_area'):
            origin = self.positions[kind]
            furthest = max(math.dist(origin, (x,y)) for x in (0,self.cols) for y in (0,self.rows))
            covered = [TIER_LABELS[tier] for tier, data in tiers if data['value'] >= furthest]
            if covered:
                if self.metric != 'vision' and kind != 'locust':
                    self.details.append(('#ffffff', f"{', '.join(covered)}: reach exceeds the field, but only the forward cone can attack."))
                else:
                    self.details.append(('#ffffff', f"{', '.join(covered)}: radius extends across the whole crop. Areas stay at true size and clip at the field edge."))
        elif self.metric not in ('speed', 'wander_speed') and not self.metric.startswith('special_'):
            self.details.append(('#ffffff', 'Values use the units above; only distance and area are drawn to field scale.'))
