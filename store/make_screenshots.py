#!/usr/bin/env python3
"""Compose the Play phone screenshots (1080x1920) from the app's own renders.

Frames come from test/store_shots_test.dart (STORE_SHOTS=1) at 1290x2796, which
is 2.17:1, outside Play's 2:1 limit. Each is scaled to the full height of a
16:9 canvas and set on the app's own surface colour rather than stretched.
"""
import glob
import os
import sys
import shutil

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORCE = "--force" in sys.argv

def guard_output(path, planned, force, what):
    """Refuse to delete files this run would not write.

    These scripts empty a destination folder and then write their own set. On
    25 December travel.packinglist would have deleted four frames that ship and
    written two different ones in their place, and nothing about running it
    looked dangerous. So: name what this run writes, and stop if the folder
    holds anything else. --force is the only way past it.
    """
    if force or not os.path.isdir(path):
        return
    # this script deletes *.png only, so a subdirectory or a stray text file is
    # not at risk and is not named as one
    here = {os.path.basename(f) for f in glob.glob(os.path.join(path, "*.png"))}
    extra = sorted(here - set(planned))
    if extra:
        sys.exit(
            "refusing to run: %s (%s) holds %d frame(s) this run would not "
            "write, and this script deletes before it writes:\n  %s\n"
            "Re-run with --force if deleting them is what you mean."
            % (path, what, len(extra), "\n  ".join(extra)))

SRC = os.path.join(ROOT, "build", "store_shots")
OUT = os.path.join(ROOT, "fastlane/metadata/android/{locale}/images/phoneScreenshots")
PLAY_LOCALE = {"en": "en-US", "ar": "ar"}
SURFACE = (250, 247, 238)

W, H = 1080, 1920

for lang, locale in PLAY_LOCALE.items():
    src = sorted(glob.glob(os.path.join(SRC, lang, "*.png")))
    if not src:
        raise SystemExit(f"no frames in {SRC}/{lang}; run the capture test first")
    dst = OUT.format(locale=locale)
    os.makedirs(dst, exist_ok=True)
    guard_output(dst, {f"{i:02d}-{os.path.splitext(os.path.basename(path))[0]}.png"
                       for i, path in enumerate(src, start=1)}, FORCE,
                 "phone screenshots")
    for old in glob.glob(os.path.join(dst, "*.png")):
        os.remove(old)
    for i, path in enumerate(src, start=1):
        shot = Image.open(path).convert("RGB")
        scale = H / shot.height
        shot = shot.resize((int(shot.width * scale), H), Image.LANCZOS)
        canvas = Image.new("RGB", (W, H), SURFACE)
        canvas.paste(shot, ((W - shot.width) // 2, 0))
        name = f"{i:02d}-{os.path.splitext(os.path.basename(path))[0]}.png"
        canvas.save(os.path.join(dst, name), "PNG")
        print("wrote", os.path.join(dst, name), canvas.size)
