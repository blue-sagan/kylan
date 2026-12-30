"""Regression validation for KYLAN's complete 30 km × 30 km master map."""
import json
import re
import unittest
from collections import Counter
from pathlib import Path

BASE = Path(__file__).resolve().parents[1]
WORLD = BASE / "world"
OUTPUT = BASE / "output"


class MasterMapValidation(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.meta = json.loads((WORLD / "world_metadata.json").read_text(encoding="utf-8"))
        cls.polygons = json.loads((WORLD / "region_polygons.json").read_text(encoding="utf-8"))
        cls.sectors = json.loads((OUTPUT / "sectors.json").read_text(encoding="utf-8"))
        cls.elevation = json.loads((OUTPUT / "elevation.json").read_text(encoding="utf-8"))
        cls.biomes = json.loads((OUTPUT / "biome_raster.json").read_text(encoding="utf-8"))
        cls.geo = json.loads((OUTPUT / "geography.json").read_text(encoding="utf-8"))
        cls.svg = (OUTPUT / "map.svg").read_text(encoding="utf-8").lower()

    def test_seven_regions_and_900_unique_sectors(self):
        self.assertEqual(len(self.meta["regions"]), 7)
        self.assertEqual(len(self.sectors), 900)
        self.assertEqual(len({s["id"] for s in self.sectors}), 900)
        self.assertEqual({s["region"] for s in self.sectors}, set(self.polygons))
        self.assertNotIn("unknown", {s["region"] for s in self.sectors})

    def test_sector_coordinates_and_region_distribution(self):
        self.assertTrue(all(0 <= s["x_km"] <= 30 and 0 <= s["y_km"] <= 30 for s in self.sectors))
        counts = Counter(s["region"] for s in self.sectors)
        self.assertEqual(set(counts), set(self.polygons))
        self.assertTrue(all(90 <= count <= 180 for count in counts.values()), counts)

    def test_elevation_grid_is_valid(self):
        self.assertEqual(len(self.elevation), 121)
        self.assertTrue(all(len(row) == 121 for row in self.elevation))
        values = [v for row in self.elevation for v in row]
        self.assertTrue(all(isinstance(v, (int, float)) for v in values))
        self.assertGreaterEqual(min(values), 0)
        self.assertLessEqual(max(values), 4500)

    def test_biome_raster_is_complete(self):
        self.assertEqual(len(self.biomes), 120)
        self.assertTrue(all(len(row) == 120 for row in self.biomes))
        classes = {v for row in self.biomes for v in row}
        self.assertGreaterEqual(len(classes), 7)
        self.assertNotIn("unknown", classes)
        self.assertTrue(all(v and v != "unknown" for row in self.biomes for v in row))

    def test_exact_physical_feature_counts(self):
        self.assertEqual(len(self.geo["mountains"]), 2)
        self.assertEqual(len(self.geo["hills"]), 32)
        self.assertEqual(len(self.geo["lakes"]), 5)
        self.assertEqual(len(self.geo["rivers"]), 5)
        self.assertTrue(all("summit_m" in m for m in self.geo["mountains"] + self.geo["hills"]))

    def test_forest_is_exactly_68_percent_and_thick(self):
        land = self.geo["landcover"]
        ecology = self.geo["forest_ecology"]
        self.assertEqual(land["total_cells"], 14400)
        self.assertEqual(land["forest_cells"], 9792)
        self.assertEqual(land["forest_percent"], 68.0)
        self.assertEqual(land["forest_area_km2"], 612.0)
        self.assertGreaterEqual(ecology["canopy_cover_percent"], 90)
        self.assertGreaterEqual(ecology["tree_density_per_hectare"], 600)
        self.assertEqual(ecology["understory_density"], "very_dense")
        self.assertFalse(any(self.geo["forest_mask"][y][x] and self.geo["water_mask"][y][x] for y in range(120) for x in range(120)))

    def test_ocean_coast_and_waterways_exist(self):
        self.assertGreater(self.geo["ocean"]["area_km2"], 0)
        self.assertEqual(len(self.geo["ocean"]["coastline_km"]), 11)
        for river in self.geo["rivers"]:
            levels = river["water_levels_m"]
            self.assertTrue(all(a > b for a, b in zip(levels, levels[1:])), river["id"])

    def test_svg_is_a_complete_annotated_map(self):
        self.assertIn("<svg", self.svg)
        for term in ("kalo city", "legend", "scale: 30 km", "<line", "mount iron", "mount kivala"):
            self.assertIn(term, self.svg)

    def test_svg_meets_minimum_cartography_size_and_annotations(self):
        root_tag = re.search(r'<svg[^>]+width="(\d+)"[^>]+height="(\d+)"', self.svg)
        self.assertIsNotNone(root_tag, "SVG must declare explicit pixel dimensions")
        width, height = map(int, root_tag.groups())
        self.assertGreaterEqual(width, 2000)
        self.assertGreaterEqual(height, 2000)
        for hill in self.geo["hills"]:
            self.assertIn(hill["name"].lower(), self.svg, hill["name"])
        for term in ('indian ocean', 'id="ocean-margin"', 'id="north-arrow"', 'id="scale-bar-5km"', 'id="hypsometric-relief"', 'id="elevation-contours"'):
            self.assertIn(term, self.svg)


if __name__ == "__main__":
    unittest.main(verbosity=2)
