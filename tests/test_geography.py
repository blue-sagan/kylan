"""Acceptance tests for the authored Kivala master geography (stdlib unittest)."""
import json
import unittest
from pathlib import Path

BASE = Path(__file__).resolve().parents[1]
DATA = BASE / "output" / "geography.json"


def coast_x(y, coastline):
    for a, b in zip(coastline, coastline[1:]):
        if a[1] <= y <= b[1]:
            t = (y - a[1]) / (b[1] - a[1])
            return a[0] + (b[0] - a[0]) * t
    return coastline[-1][0]


class GeographyAcceptanceTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not DATA.exists():
            raise AssertionError("Run tools.world_map.generate_geography first")
        cls.data = json.loads(DATA.read_text(encoding="utf-8"))

    def test_world_scale_and_water_system(self):
        data = self.data
        self.assertEqual(data["world"]["dimensions_km"], [30, 30])
        self.assertGreater(data["ocean"]["area_km2"], 0)
        self.assertGreaterEqual(len(data["lakes"]), 4)
        self.assertGreaterEqual(len(data["rivers"]), 4)
        self.assertTrue(all(len(r["points_km"]) >= 4 for r in data["rivers"]))

    def test_exact_mountain_and_hill_counts(self):
        data = self.data
        self.assertEqual(len(data["mountains"]), 2)
        self.assertEqual(len(data["hills"]), 32)
        self.assertEqual(len({m["id"] for m in data["mountains"]}), 2)
        self.assertEqual(len({h["id"] for h in data["hills"]}), 32)

    def test_dense_forest_is_exactly_68_percent_of_world(self):
        data = self.data
        cover = data["landcover"]
        self.assertEqual((cover["width"], cover["height"]), (120, 120))
        self.assertEqual(cover["forest_cells"], 9792)
        self.assertEqual(cover["total_cells"], 14400)
        self.assertEqual(cover["forest_percent"], 68.0)
        self.assertEqual(cover["forest_character"], "dense_multilayer")

    def test_water_features_are_not_forest_and_rivers_descend(self):
        data = self.data
        forest, water = data["forest_mask"], data["water_mask"]
        self.assertEqual((len(forest), len(water)), (120, 120))
        self.assertTrue(all(len(row) == 120 for row in forest + water))
        self.assertFalse(any(forest[y][x] and water[y][x] for y in range(120) for x in range(120)))
        for river in data["rivers"]:
            levels = river["water_levels_m"]
            self.assertEqual(len(levels), len(river["points_km"]))
            self.assertTrue(all(a > b for a, b in zip(levels, levels[1:])), river["id"])

    def test_river_networks_reach_the_ocean_or_a_downstream_river(self):
        data = self.data
        by_id = {r["id"]: r for r in data["rivers"]}
        for river in data["rivers"]:
            mouth = river["points_km"][-1]
            if river["mouth"] == "eastport_coast":
                self.assertGreaterEqual(mouth[0], coast_x(mouth[1], data["ocean"]["coastline_km"]), river["id"])
            else:
                target = by_id[river["mouth"]]
                distance = min(
                    ((mouth[0] - p[0]) ** 2 + (mouth[1] - p[1]) ** 2) ** 0.5
                    for p in target["points_km"]
                )
                self.assertLessEqual(distance, 0.4, river["id"])

    def test_all_features_inside_world_bounds(self):
        data = self.data
        for feature in data["mountains"] + data["hills"] + data["lakes"]:
            x, y = feature["center_km"]
            self.assertTrue(0 <= x <= 30 and 0 <= y <= 30, feature["id"])
        for river in data["rivers"]:
            for x, y in river["points_km"]:
                self.assertTrue(0 <= x <= 30 and 0 <= y <= 30, river["id"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
