"""Check the authored balance data against the game's published rules."""
import unittest
import hashlib

from minigames.LocustWar.art import Assets, FieldRenderer
from minigames.LocustWar.catalog import APPARATUS, STAT_NAMES, UNITS


class CatalogTests(unittest.TestCase):
    def test_six_unit_stat_modifiers_match_design(self):
        expected = {
            "guinea": (3.5, 4.5, 4, 2, 3.5, 6, 3),
            "chicken": (5, 6, 5, 1, 4, 4, 2),
            "duck": (5, 5, 6, 3, 5, 5, 2),
            "starling": (8, 3, 6, 1, 7, 4, 3),
            "meerkat": (4, 4.5, 8, 5, 5, 7, 5),
            "dragon": (2.5, 5.5, 5, 9, 5, 9, 9),
        }
        self.assertEqual(set(UNITS), set(expected))
        for kind, stats in expected.items():
            with self.subTest(unit=kind):
                self.assertEqual(tuple(UNITS[kind]["stats"][name] for name in STAT_NAMES), stats)

    def test_every_item_tier_has_a_player_facing_description(self):
        self.assertEqual({key: value["max_level"] for key, value in APPARATUS.items()},
                         {"water": 5, "catapult": 5, "caller": 10})
        for kind, item in APPARATUS.items():
            with self.subTest(item=kind):
                self.assertEqual(len(item["descriptions"]), item["max_level"])
                self.assertTrue(all(item["descriptions"]))

    def test_every_apparatus_upgrade_has_its_own_name_and_representative_icon(self):
        assets = Assets(tk_images=False)
        for kind, item in APPARATUS.items():
            with self.subTest(item=kind):
                self.assertEqual(len(item["level_names"]), item["max_level"])
                self.assertEqual(len(set(item["level_names"])), item["max_level"])
                self.assertTrue(all(name.strip() for name in item["level_names"]))
                icons = [assets.source(kind+str(level)) for level in range(1,item["max_level"]+1)]
                signatures = {hashlib.sha256(icon.tobytes()).digest() for icon in icons}
                self.assertEqual(len(signatures), item["max_level"])

    def test_water_device_names_explain_their_upgraded_form_without_level_numbers(self):
        self.assertEqual([name.casefold() for name in APPARATUS["water"]["level_names"]],
                         ["water dish", "hanging bowl", "water fountain", "water turret", "robo turret"])

    def test_empty_field_has_no_header_footer_or_apparatus_level_text(self):
        from minigames.LocustWar.render_cache import Camera, PixelCanvas
        class TextCanvas(PixelCanvas):
            def __init__(self, camera):
                super().__init__(camera)
                self.texts = []
            def create_text(self, x, y, **kwargs):
                self.texts.append(kwargs.get('text', ''))
                return super().create_text(x, y, **kwargs)
        canvas = TextCanvas(Camera(900, 600))
        renderer = FieldRenderer(canvas, Assets(tk_images=False))
        renderer.draw({'turn': 0, 'units': [], 'locusts': [], 'effects': [],
                       'apparatus': [{'kind': 'water', 'level': 5, 'x': -.25, 'y': 2}]},
                      6, 6, placement_mode=False)
        self.assertEqual(canvas.texts, [])

    def test_fit_field_uses_the_vertical_space_without_label_margins(self):
        from minigames.LocustWar.art import field_layout
        layout = field_layout(1400, 500, 6, 6)
        self.assertLessEqual(layout['top'], 8.001)
        self.assertGreaterEqual(layout['bottom'], 491.999)
        self.assertGreaterEqual(layout['deploy_left'], 0)
        self.assertLessEqual(layout['right']+.5*layout['cell'], 1400)


if __name__ == "__main__":
    unittest.main()
