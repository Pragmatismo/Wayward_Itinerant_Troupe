"""Cached replay overlays must show the same forward footprint as combat."""
import unittest

from minigames.LocustWar.art import Assets, FieldRenderer, field_layout
from minigames.LocustWar.cone_geometry import revealed_path
from minigames.LocustWar.simulation import in_cone, swept_cone_contains


class OverlayCanvas:
    def __init__(self, width=1100, height=800, pan=(0,0)):
        self.width, self.height, self.pan = width, height, pan
        self.photos = []
    def winfo_width(self): return self.width
    def winfo_height(self): return self.height
    def canvasx(self, x): return x+self.pan[0]
    def canvasy(self, y): return y+self.pan[1]
    def create_image(self, x, y, image, **kwargs): self.photos.append(image)


class ReplayConeRenderingTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.assets = Assets(tk_images=False)

    def render(self, effect, time=1, pan=(0,0)):
        canvas = OverlayCanvas(pan=pan)
        renderer = FieldRenderer(canvas, self.assets)
        renderer.layout = field_layout(canvas.width, canvas.height, 6, 6, zoom=1)
        renderer._overlay({'turn': 1, 'render_time': time, 'effects': [
            {'kind':'skill', 'x':3, 'y':3, 'radius':1, 'born':1, 'duration':4, **effect}]})
        return renderer, canvas.photos[-1]

    def visible(self, renderer, image, point):
        x, y = renderer.to_canvas(*point)
        x -= renderer.canvas.pan[0]
        y -= renderer.canvas.pan[1]
        return image.getpixel((round(x), round(y)))[3] > 0

    def test_stationary_cone_matches_engine_including_aperture_and_facing(self):
        for angle, facing in ((45,(1,0)), (90,(1,0)), (60,(0,-1))):
            with self.subTest(angle=angle, facing=facing):
                renderer, image = self.render({'shape':'cone', 'attack_angle':angle, 'facing':facing})
                for point in ((3.5,3), (3.5,3.35), (2.5,3), (3,2.5), (3,3.5)):
                    self.assertEqual(self.visible(renderer, image, point),
                                     in_cone(point, (3,3), facing, angle, 1), point)

    def test_swept_cone_matches_local_path_direction_not_a_round_corridor(self):
        path, radius, angle = [(1,3),(3,3)], .5, 90
        renderer, image = self.render({'shape':'swept_cone', 'path':path, 'radius':radius,
                                       'attack_angle':angle, 'facing':(1,0)})
        for point in ((.9,3), (1.1,3.4), (1.5,3), (2.5,3.3), (3.2,3.1), (3.3,3.4)):
            self.assertEqual(self.visible(renderer, image, point),
                             swept_cone_contains(point, *path, angle, radius), point)

    def test_swept_cone_reveals_outward_and_replay_pan_preserves_its_position(self):
        effect = {'shape':'swept_cone', 'path':[(1,3),(3,3)], 'x':1, 'radius':.5, 'attack_angle':90}
        renderer, image = self.render(effect, time=.1, pan=(70,40))
        self.assertFalse(self.visible(renderer, image, (3,3)))
        renderer, image = self.render(effect, time=1, pan=(70,40))
        self.assertTrue(self.visible(renderer, image, (3,3)))

    def test_legacy_semicircle_and_corridor_effects_remain_renderable(self):
        renderer, image = self.render({'shape':'semicircle', 'facing':(1,0)})
        self.assertTrue(self.visible(renderer, image, (3.5,3)))
        self.assertFalse(self.visible(renderer, image, (2.5,3)))
        renderer, image = self.render({'shape':'corridor', 'path':[(1,3),(3,3)]})
        self.assertTrue(self.visible(renderer, image, (2,3.3)))

    def test_extreme_cone_radii_clip_without_overflow_or_covering_the_rear(self):
        renderer, image = self.render({'shape':'cone', 'radius':1e12, 'attack_angle':45, 'facing':(1,0)})
        self.assertTrue(self.visible(renderer, image, (5,3)))
        self.assertFalse(self.visible(renderer, image, (2,3)))

    def test_revealed_path_retains_route_corners(self):
        self.assertEqual(revealed_path([(0,0),(1,0),(1,1)], .75), [(0,0),(1,0),(1,.5)])


if __name__ == '__main__':
    unittest.main()
