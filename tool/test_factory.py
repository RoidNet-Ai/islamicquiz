#!/usr/bin/env python3
"""Local, repeatable tests for the store-art factory.

Run from repo root:  python3 -m unittest discover -s tool -p 'test_factory.py' -v
Synthetic PNGs are generated under build/test-tmp/ only to prove mapping,
provenance, refusal and output sizes; they are not real captures.
"""
import hashlib
import importlib.util
import json
import shutil
import subprocess
import sys
import unittest
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
TMP = ROOT / "build" / "test-tmp"


def load_module(name, rel):
    spec = importlib.util.spec_from_file_location(name, ROOT / rel)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


prepare = load_module("prepare_final_shots", "tool/prepare_final_shots.py")
art = load_module("make_final_store_art", "store/make_final_store_art.py")
FACTORY = json.loads((ROOT / "store/factory.json").read_text(encoding="utf-8"))


def synthetic_png(path, seed=0):
    path.parent.mkdir(parents=True, exist_ok=True)
    small = Image.new("RGB", (135, 300))
    px = small.load()
    for y in range(300):
        for x in range(135):
            px[x, y] = ((x * 8 + seed * 37) % 256, (y * 8 + seed * 91) % 256,
                        (x + y + seed) % 256)
    small.resize((1080, 2400), Image.NEAREST).save(path)
    assert path.stat().st_size > 4096


def make_sources(base, skip=(), bad_dump=()):
    """Create the first candidate of every scene/lang under base roots."""
    roots = {"emulator": base / "emulator-shots", "store_shots": base / "store_shots"}
    seed = 0
    for lang in FACTORY["app"]["languages"]:
        for scene in FACTORY["scenes"]:
            if (lang, scene["id"]) in skip:
                continue
            cand = scene["candidates"][lang][0]
            seed += 1
            synthetic_png(prepare.resolve(cand["path"], roots), seed)
            if cand.get("dump"):
                dump = prepare.resolve(cand["dump"], roots)
                dump.parent.mkdir(parents=True, exist_ok=True)
                marker = "WRONG" if (lang, scene["id"]) in bad_dump \
                    else scene["markers"][lang][0]
                dump.write_text(f'<hierarchy><node text="{marker}"/></hierarchy>',
                                encoding="utf-8")
    return roots


class FactoryContractTest(unittest.TestCase):
    def test_contract_totals(self):
        c = FACTORY["contract_per_language"]
        basic = (c["play_phone_1080x1920"] + c["play_feature_1024x500"]
                 + c["apple_phone_1320x2868"] + c["apple_header_3840x1646"]
                 + c["apple_search_3840x2560"])
        extra = c["extra_phone_1179x2556"] + c["extra_ipad_2048x2732"]
        self.assertEqual(basic * 2, 42)
        self.assertEqual(extra * 2, 40)
        self.assertEqual(FACTORY["contract_totals"], {"basic": 42, "extra": 40, "all": 82})

    def test_scene_order_and_identity(self):
        self.assertEqual([s["id"] for s in FACTORY["scenes"][:3]],
                         ["question", "answer_source", "duel"])
        self.assertEqual(len(FACTORY["scenes"]), 10)
        self.assertEqual(FACTORY["app"]["package"], "com.roidnet.islamicquiz")
        self.assertEqual(FACTORY["app"]["version"], "1.0.0+4")
        self.assertEqual(FACTORY["app"]["languages"], ["ar", "en"])
        # Home screen appears in exactly one scene (no repeat behind titles).
        homes = [s["id"] for s in FACTORY["scenes"]
                 if any("home" in c["path"] for c in s["candidates"]["ar"])]
        self.assertEqual(homes, ["home"])


class PrepareTest(unittest.TestCase):
    def setUp(self):
        self.base = TMP / self.id().split(".")[-1]
        shutil.rmtree(self.base, ignore_errors=True)
        self.base.mkdir(parents=True)

    def test_maps_all_scenes_and_provenance(self):
        roots = make_sources(self.base)
        out = self.base / "final-shots"
        records, errors = prepare.prepare(FACTORY, roots, out)
        self.assertEqual(errors, [])
        self.assertEqual(len(records), 20)
        prov = json.loads((out / "provenance.json").read_text(encoding="utf-8"))
        self.assertEqual(len(prov["records"]), 20)
        self.assertEqual(prov["missing"], [])
        for r in prov["records"]:
            data = Path(r["final_path"]).read_bytes()
            self.assertEqual(r["sha256"], hashlib.sha256(data).hexdigest())
            self.assertIn(r["source"], ("android-emulator", "flutter-test-engine"))
            self.assertTrue(r["time_utc"])
        # No UI dumps copied into the output.
        self.assertEqual(list(out.glob("*.xml")), [])

    def test_missing_scene_fails_loudly(self):
        roots = make_sources(self.base, skip={("ar", "duel"), ("en", "settings")})
        out = self.base / "final-shots"
        records, errors = prepare.prepare(FACTORY, roots, out)
        self.assertEqual(len(errors), 2)
        self.assertTrue(any("ar/duel" in e for e in errors))
        self.assertTrue(any("en/settings" in e for e in errors))
        prov = json.loads((out / "provenance.json").read_text(encoding="utf-8"))
        self.assertEqual(len(prov["missing"]), 2)
        # CLI exit code is non-zero and names the missing scenes.
        proc = subprocess.run(
            [sys.executable, str(ROOT / "tool/prepare_final_shots.py"),
             "--emulator-dir", str(roots["emulator"]),
             "--store-shots-dir", str(roots["store_shots"]),
             "--out", str(out)],
            capture_output=True, text=True, cwd=ROOT)
        self.assertEqual(proc.returncode, 1)
        self.assertIn("ar/duel", proc.stderr)

    def test_wrong_language_dump_rejected(self):
        roots = make_sources(self.base, bad_dump={("en", "question")})
        # Remove the fallback candidates so rejection must surface.
        (roots["emulator"] / "05-english-question.png").unlink(missing_ok=True)
        records, errors = prepare.prepare(FACTORY, roots, self.base / "final-shots")
        self.assertTrue(any("en/question" in e for e in errors), errors)


class ArtTest(unittest.TestCase):
    def setUp(self):
        self.base = TMP / self.id().split(".")[-1]
        shutil.rmtree(self.base, ignore_errors=True)
        self.base.mkdir(parents=True)
        roots = make_sources(self.base)
        self.src = self.base / "final-shots"
        records, errors = prepare.prepare(FACTORY, roots, self.src)
        assert not errors, errors

    def test_preflight_refuses_missing_and_writes_nothing(self):
        (self.src / "ar-duel.png").unlink()
        out = self.base / "preview"
        proc = subprocess.run(
            [sys.executable, str(ROOT / "store/make_final_store_art.py"),
             "--src", str(self.src), "--out", str(out)],
            capture_output=True, text=True, cwd=ROOT)
        self.assertEqual(proc.returncode, 2)
        self.assertIn("ar/duel", proc.stderr)
        self.assertFalse(out.exists())

    def test_generates_82_isolated_with_contract_sizes(self):
        out = self.base / "preview"
        fastlane_before = {str(p): p.stat().st_mtime_ns
                           for p in (ROOT / "fastlane").rglob("*.png")}
        written = art.generate(FACTORY, self.src, out)
        self.assertEqual(len(written), 82)
        sizes = {}
        for rel, size in written:
            sizes[size] = sizes.get(size, 0) + 1
            with Image.open(out / rel) as im:
                self.assertEqual(im.size, size)
        self.assertEqual(sizes[(1080, 1920)], 16)   # Play 8 x2
        self.assertEqual(sizes[(1024, 500)], 2)     # feature x2
        self.assertEqual(sizes[(1320, 2868)], 20)   # Apple 10 x2
        self.assertEqual(sizes[(3840, 1646)], 2)    # header x2
        self.assertEqual(sizes[(3840, 2560)], 2)    # search x2
        self.assertEqual(sizes[(1179, 2556)], 20)   # extra x2
        self.assertEqual(sizes[(2048, 2732)], 20)   # iPad x2
        fastlane_after = {str(p): p.stat().st_mtime_ns
                          for p in (ROOT / "fastlane").rglob("*.png")}
        self.assertEqual(fastlane_before, fastlane_after)

    def test_default_out_is_isolated_and_fastlane_needs_flag(self):
        self.assertEqual(FACTORY["paths"]["default_out"], "build/store-art-preview")
        proc = subprocess.run(
            [sys.executable, str(ROOT / "store/make_final_store_art.py"),
             "--src", str(self.src), "--out", str(ROOT)],
            capture_output=True, text=True, cwd=ROOT)
        self.assertEqual(proc.returncode, 2)
        self.assertIn("--write-fastlane", proc.stderr)

    def test_stars_kept_out_of_headline_zone(self):
        # Plain gradient in the keep-out zone: no gold star pixels there.
        img = art.bg(1320, 2868, keep_out=(0, 0, 1320, int(2868 * 0.34)))
        zone = img.crop((0, 0, 1320, int(2868 * 0.34)))
        goldish = sum(1 for px in zone.getdata()
                      if px[0] > 150 and px[1] > 120 and px[2] < 170)
        self.assertEqual(goldish, 0)


if __name__ == "__main__":
    unittest.main()
