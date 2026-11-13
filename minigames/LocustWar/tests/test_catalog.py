"""Check the authored balance data against the game's published rules."""
import unittest

from minigames.LocustWar.catalog import APPARATUS, STAT_NAMES, UNITS


class CatalogTests(unittest.TestCase):
    def test_six_unit_stat_modifiers_match_design(self):
        expected = {
            "guinea": (3, 3, 4, 1, 2, 5, 2),
            "chicken": (5, 6, 5, 1, 4, 4, 2),
            "duck": (5, 5, 6, 3, 5, 5, 2),
            "starling": (8, 3, 6, 1, 7, 4, 3),
            "meerkat": (4, 4, 8, 5, 5, 7, 5),
            "dragon": (2, 4, 5, 9, 5, 9, 9),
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


if __name__ == "__main__":
    unittest.main()
