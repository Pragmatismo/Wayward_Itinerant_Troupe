"""The balance view must preserve the game's geometry, regardless of stat values."""
import math
import unittest
from unittest.mock import patch

from PIL import Image, ImageDraw

from minigames.LocustWar.art import Assets, FieldRenderer
from minigames.LocustWar.balance import BalanceSettings
from minigames.LocustWar.dev_visuals import BalanceBoard, CREATURES
from minigames.LocustWar.render_cache import Camera, PixelCanvas


class BalanceFieldTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.assets = Assets(tk_images=False)

    def board(self, rows=6, cols=6, zoom=None):
        board = BalanceBoard(PixelCanvas(Camera(1000, 650)), self.assets, rows, cols)
        board.zoom = zoom
        return board

    def test_reference_field_uses_the_battle_renderer_geometry(self):
        settings = BalanceSettings()
        for rows, cols, zoom in ((6, 6, None), (7, 9, None), (3, 3, 1.5)):
            with self.subTest(rows=rows, cols=cols, zoom=zoom):
                board = self.board(rows, cols, zoom)
                board.draw(settings, 'vision')
                game = FieldRenderer(PixelCanvas(Camera(1000, 650)), self.assets)
                game.zoom = zoom
                game.draw({}, rows, cols, placement_mode=False)
                self.assertEqual(board.layout, game.layout)
                self.assertEqual(board.to_canvas(2.5, 3.5), game.to_canvas(2.5, 3.5))
                self.assertEqual(len(board.positions), 13)

    def test_speed_edits_change_distance_without_rescaling_the_plants(self):
        settings, board = BalanceSettings(), self.board()
        board.draw(settings, 'speed')
        plant_spacing = board.layout['cell']
        old = next(g for g in board.geometry if g['kind'] == 'chicken' and g['tier'] == 0)
        settings.set('creature.chicken.speed', 10)
        board.draw(settings, 'speed')
        new = next(g for g in board.geometry if g['kind'] == 'chicken' and g['tier'] == 0)
        self.assertEqual(board.layout['cell'], plant_spacing)
        self.assertAlmostEqual(new['distance'], old['distance'] * 2)
        self.assertAlmostEqual(math.dist(board.to_canvas(*new['origin']), board.to_canvas(*new['end'])),
                               settings.stat_value('chicken', 'speed') * plant_spacing)

    def test_large_vision_and_compare_all_keep_the_camera_at_field_scale(self):
        settings, board = BalanceSettings(), self.board()
        board.draw(settings, 'vision', selected_kind='chicken')
        scale = board.scale
        board.draw(settings, 'vision', selected_kind='locust', show_all=True)
        locust = next(g for g in board.geometry if g['kind'] == 'locust')
        self.assertEqual(locust['radius'], settings.stat_value('locust', 'vision'))
        self.assertEqual(board.scale, scale)
        self.assertGreater(locust['radius'], board.cols)
        self.assertTrue(any('whole crop' in text for _, text in board.details))

    def test_device_distances_follow_the_current_field_width(self):
        settings = BalanceSettings()
        for cols in (4, 9):
            with self.subTest(cols=cols):
                board = self.board(cols=cols)
                board.draw(settings, 'apparatus', selected_kind='water')
                turret = next(g for g in board.geometry if g['kind'] == 'water' and g['tier'] == 4)
                self.assertAlmostEqual(turret['radius'], settings.get('water.4.range_fraction') * cols)
                board.draw(settings, 'apparatus', selected_kind='catapult')
                launch = next(g for g in board.geometry if g['kind'] == 'catapult' and g['tier'] == 5)
                self.assertAlmostEqual(launch['distance'], settings.get('catapult.5.distance_fraction') * cols)

    def test_zoom_changes_every_world_distance_by_the_same_amount(self):
        board, settings = self.board(zoom=1), BalanceSettings()
        board.draw(settings, 'speed')
        old = board.to_canvas(3, 2)
        origin = board.to_canvas(1, 2)
        board.zoom = 2
        board.draw(settings, 'speed')
        self.assertAlmostEqual(math.dist(board.to_canvas(3, 2), board.to_canvas(1, 2)),
                               math.dist(old, origin) * 2)
        self.assertEqual(board.scale, 192)
        for kind in CREATURES:
            x, y = board.to_canvas(*board.positions[kind])
            self.assertEqual(board.hit_test(x, y), kind)

    def test_walkers_route_around_cores_and_locusts_head_into_the_crop(self):
        board = self.board(rows=5)
        board.draw(BalanceSettings(), 'speed', selected_kind='meerkat')
        origin = board.positions['meerkat']
        path = board.movement_path('meerkat', 2.)
        self.assertTrue(all(board.navigator.clear(a, b) for a, b in zip(path, path[1:])))
        self.assertAlmostEqual(sum(math.dist(a, b) for a,b in zip(path, path[1:])), 2.)
        self.assertNotEqual(path[-1], (origin[0]+2, origin[1]))
        locust = board.movement_path('locust', .08)
        self.assertLess(locust[-1][0], locust[0][0])

    def test_all_metrics_and_specials_draw_on_a_planted_board(self):
        from minigames.LocustWar.dev_mode import METRIC_NAMES
        board, settings = self.board(), BalanceSettings()
        for metric in METRIC_NAMES:
            for kind in ('chicken', 'dragon', 'locust', 'water', 'catapult', 'caller'):
                with self.subTest(metric=metric, selected=kind):
                    board.draw(settings, metric, selected_kind=kind, show_all=True)
                    self.assertEqual(len(board.tokens), 13)
                    self.assertTrue(board.details)

    def test_extreme_valid_radii_clip_without_rescaling_or_overflow(self):
        from minigames.LocustWar.balance import PARAMS
        settings, board = BalanceSettings(), self.board(zoom=1)
        for key in ('creature.chicken.range', 'creature.chicken.vision', 'creature.chicken.attack_area',
                    'base.range', 'base.vision', 'upgrade.speed.3', 'upgrade.awareness.3', 'upgrade.machine'):
            settings.set(key, PARAMS[key].maximum)
        for metric in ('vision', 'attack_area', 'special_1'):
            board.draw(settings, metric)
            self.assertEqual(board.scale, 96)

    def test_special_random_bounds_use_the_same_field_scale_as_the_nominal_area(self):
        board = self.board()
        settings = BalanceSettings({'random.chicken.special_0': 20})
        preview = settings.preview('chicken', 'special_0', 1)
        with patch.object(board, '_cone', wraps=board._cone) as circles:
            board.draw(settings, 'special_0', samples={'chicken': preview['high']})
        bounds = [call.args[2] for call in circles.call_args_list if call.kwargs.get('dashed')]
        self.assertTrue(any(math.isclose(radius, preview['radius']*.8) for radius in bounds))
        self.assertTrue(any(math.isclose(radius, preview['radius']*1.2) for radius in bounds))

    def test_attack_cone_pixels_match_the_shared_engine_geometry(self):
        from minigames.LocustWar.simulation import in_cone
        board = self.board(zoom=1)
        board.draw(BalanceSettings(), 'attack_area')
        origin, facing = (3, 3), (1, 0)
        for angle in (45, 90):
            image = Image.new('RGBA', board._overlay_size)
            board._cone(ImageDraw.Draw(image), origin, 1, angle, '#ffcc55', facing=facing, fill=True)
            for dx, dy in ((.5,0), (.5,.1), (.5,.35), (-.5,0), (0,-.5)):
                point = origin[0]+dx, origin[1]+dy
                x, y = map(round, board.to_canvas(*point))
                self.assertEqual(image.getpixel((x,y))[3] > 0, in_cone(point, origin, facing, angle, 1),
                                 (angle, point))

    def test_swept_cone_pixels_follow_the_path_facing_instead_of_a_full_capsule(self):
        from minigames.LocustWar.simulation import swept_cone_contains
        board = self.board(zoom=1)
        board.draw(BalanceSettings(), 'attack_area')
        path, radius, angle = [(2,3), (4,3)], .8, 60
        image = Image.new('RGBA', board._overlay_size)
        board._swept_cone(ImageDraw.Draw(image), path, radius, angle, '#ffcc55')
        for point in ((1.9,3), (2.2,3), (4.3,3.1), (2.2,3.5), (3.5,3.3), (4.2,3.6)):
            x, y = map(round, board.to_canvas(*point))
            self.assertEqual(image.getpixel((x,y))[3] > 0,
                             swept_cone_contains(point, *path, angle, radius), point)

    def test_angle_edits_change_attack_sectors_but_not_vision_or_scale(self):
        settings = BalanceSettings({'creature.chicken.attack_angle': 45})
        board = self.board()
        board.draw(settings, 'attack_area')
        cell = board.scale
        self.assertTrue(all(item['shape'] == 'cone' and item['angle'] == 45 for item in board.geometry))
        self.assertTrue(any('45° forward' in text for _, text in board.details))
        board.draw(settings, 'vision')
        self.assertTrue(all(item['shape'] == 'circle' for item in board.geometry))
        self.assertEqual(board.scale, cell)

    def test_damaging_specials_are_cones_and_support_effects_stay_radial(self):
        board, settings = self.board(), BalanceSettings()
        for kind, metric, shape in (('chicken','special_0','cone'), ('duck','special_0','cone'),
                                     ('dragon','special_0','swept_cone'), ('chicken','special_1','swept_cone'),
                                     ('guinea','special_2','cone'), ('chicken','special_2','cone'),
                                     ('guinea','special_1','circle'), ('meerkat','special_0','vision')):
            board.draw(settings, metric, selected_kind=kind)
            self.assertTrue(all(item['shape'] == shape for item in board.geometry), (kind, metric))


if __name__ == '__main__':
    unittest.main()
