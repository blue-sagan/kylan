import json
import struct
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MANIFEST_PATH = ROOT / "godot/assets/architecture/rural_homestead/asset_manifest.json"


class RuralHomesteadAssetTests(unittest.TestCase):
    def test_asset_is_source_backed_textured_and_godot_ready(self):
        self.assertTrue(MANIFEST_PATH.is_file(), "rural homestead asset manifest is missing")
        manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))

        self.assertEqual(manifest["asset_id"], "KYL-ARCH-RURAL-HOMESTEAD-001")
        self.assertEqual(manifest["category"], "architecture/residential/rural_homestead")
        self.assertTrue((ROOT / manifest["source_blend"]).is_file())
        self.assertTrue((ROOT / manifest["preview"]).is_file())

        glb_path = ROOT / manifest["godot_glb"]
        self.assertTrue(glb_path.is_file())
        payload = glb_path.read_bytes()
        self.assertGreaterEqual(len(payload), 20)
        magic, version, declared_length = struct.unpack_from("<4sII", payload)
        self.assertEqual(magic, b"glTF")
        self.assertEqual(version, 2)
        self.assertEqual(declared_length, len(payload))
        json_length, json_type = struct.unpack_from("<II", payload, 12)
        self.assertEqual(json_type, 0x4E4F534A)
        gltf = json.loads(payload[20 : 20 + json_length].decode("utf-8").rstrip(" \t\r\n\0"))
        self.assertGreaterEqual(len(gltf.get("nodes", [])), 1)
        self.assertLessEqual(len(gltf.get("nodes", [])), 12, "hero GLB should be merged into a small number of draw-call surfaces")
        self.assertGreaterEqual(len(gltf.get("materials", [])), 6)
        self.assertGreaterEqual(len(gltf.get("images", [])), 3)

        lod1_path = ROOT / manifest["lod1_glb"]
        self.assertTrue(lod1_path.is_file(), "a reduced-distance LOD1 GLB is required")
        lod1_payload = lod1_path.read_bytes()
        lod1_magic, lod1_version, lod1_length = struct.unpack_from("<4sII", lod1_payload)
        self.assertEqual((lod1_magic, lod1_version, lod1_length), (b"glTF", 2, len(lod1_payload)))

        scene_path = ROOT / manifest["godot_scene"]
        self.assertTrue(scene_path.is_file())
        scene_text = scene_path.read_text(encoding="utf-8")
        self.assertIn(manifest["godot_glb"].replace("godot/", "res://"), scene_text)
        self.assertIn('type="StaticBody3D"', scene_text)
        self.assertGreaterEqual(scene_text.count('type="CollisionShape3D"'), 5)
        self.assertIn("entrance", " ".join(manifest["features"]).lower())


if __name__ == "__main__":
    unittest.main()
