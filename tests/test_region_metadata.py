import json
import math
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def polygon_centroid(vertices):
    twice_area = 0.0
    cx = 0.0
    cy = 0.0
    for index, point in enumerate(vertices):
        following = vertices[(index + 1) % len(vertices)]
        cross = point["x"] * following["y"] - following["x"] * point["y"]
        twice_area += cross
        cx += (point["x"] + following["x"]) * cross
        cy += (point["y"] + following["y"]) * cross
    if abs(twice_area) < 1e-9:
        raise ValueError("Region polygon has zero area")
    return cx / (3.0 * twice_area), cy / (3.0 * twice_area)


class RegionMetadataTests(unittest.TestCase):
    def test_all_region_centroids_match_their_polygon_geometry(self):
        metadata = json.loads((ROOT / "world" / "world_metadata.json").read_text(encoding="utf-8"))
        polygons = json.loads((ROOT / "world" / "region_polygons.json").read_text(encoding="utf-8"))
        regions_by_id = {region["id"]: region for region in metadata["regions"]}
        self.assertEqual(set(regions_by_id), set(polygons))
        for region_id, region in regions_by_id.items():
            with self.subTest(region=region_id):
                expected_x, expected_y = polygon_centroid(polygons[region_id]["vertices_km"])
                actual = region["centroid_km"]
                distance = math.hypot(actual["x"] - expected_x, actual["y"] - expected_y)
                self.assertLessEqual(distance, 0.5, f"{region_id} centroid is {distance:.2f} km from polygon centroid")

    def test_godot_region_polygon_copy_matches_authoritative_source(self):
        source = (ROOT / "world" / "region_polygons.json").read_bytes()
        copy = (ROOT / "godot" / "data" / "region_polygons.json").read_bytes()
        self.assertEqual(source, copy)


if __name__ == "__main__":
    unittest.main()
