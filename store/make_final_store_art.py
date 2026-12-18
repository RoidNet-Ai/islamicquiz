#!/usr/bin/env python3
"""Compose final islamicquiz store art (1.0.0+4) from semantic final shots.

Scenes, order, headlines and the size contract come from store/factory.json;
run tool/prepare_final_shots.py first to fill build/final-shots/.

Safety:
- Default OUT is the isolated build/store-art-preview/. The fastlane/ tree
  is written only with the explicit --write-fastlane flag.
- Preflight refuses to run (exit 2, nothing written) when any required
  shot is missing, instead of silently producing a partial set.
- Decorative stars never enter the headline/count text zone.
Latin digits only; no phone number text.
"""
import argparse
import json
import math
import os
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
GREEN = (7, 52, 38)
GREEN2 = (13, 84, 60)
GOLD = (232, 197, 130)
CREAM = (250, 247, 238)
WHITE = (255, 255, 255)
F_EN = "/usr/share/fonts/truetype/noto/NotoSans-ExtraBold.ttf"
F_AR = "/usr/share/fonts/truetype/noto/NotoKufiArabic-ExtraBold.ttf"

ARABIC_INDIC = re.compile(r"[٠-٩۰-۹]")
PHONE_LIKE = re.compile(r"\+?\d[\d\s-]{6,}\d")


def load_factory(path):
    factory = json.loads(Path(path).read_text(encoding="utf-8"))
    for scene in factory["scenes"]:
        for lang in factory["app"]["languages"]:
            for text in (scene["headline"][lang], scene["sub"][lang]):
                if ARABIC_INDIC.search(text):
                    raise ValueError(f"Arabic-Indic digit in {scene['id']}/{lang}: {text!r}")
                if PHONE_LIKE.search(text.replace("1100+", "").replace("250", "")):
                    raise ValueError(f"phone-like text in {scene['id']}/{lang}: {text!r}")
    return factory


def bg(w, h, keep_out=None):
    """Gradient + eight-point stars, skipping any star that would touch the
    keep_out rectangle (the headline/count zone)."""
    grad = Image.new("RGB", (1, 256))
    for y in range(256):
        u = y / 255
        grad.putpixel((0, y), tuple(int(GREEN[i] + (GREEN2[i] - GREEN[i]) * (1 - u) * 0.7)
                                     for i in range(3)))
    img = grad.resize((w, h))
    d = ImageDraw.Draw(img, "RGBA")
    step = max(240, min(w, h) // 4)
    r = step * 0.32
    for gy in range(-1, h // step + 2):
        for gx in range(-1, w // step + 2):
            cx = gx * step + (step // 2 if gy % 2 else 0)
            cy = gy * step
            if keep_out:
                x0, y0, x1, y1 = keep_out
                if cx + r > x0 and cx - r < x1 and cy + r > y0 and cy - r < y1:
                    continue
            pts = []
            for k in range(16):
                ang = math.pi * k / 8
                rad = r if k % 2 == 0 else r * 0.45
                pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
            d.polygon(pts, outline=(232, 197, 130, 15), width=3)
    return img


def font(ar, size):
    return ImageFont.truetype(F_AR if ar else F_EN, size)


def fit(d, text, ar, max_w, start):
    s = start
    while s > 24:
        f = font(ar, s)
        if d.textlength(text, font=f) <= max_w:
            return f
        s -= 6
    return font(ar, 24)


def paste_phone(canvas, im, cx, top, pw, radius=64, border=10):
    ph = int(im.height * pw / im.width)
    ph = min(ph, canvas.height - top + int(canvas.height * 0.02))
    pw2 = int(im.width * ph / im.height)
    s = im.resize((pw2, ph), Image.LANCZOS)
    x = int(cx - pw2 / 2)
    y = top
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [x - 14, y - 6, x + pw2 + 14, y + ph + 30], radius + 14, fill=(0, 0, 0, 140))
    canvas.paste(Image.alpha_composite(canvas.convert("RGBA"),
                                       shadow.filter(ImageFilter.GaussianBlur(24))).convert("RGB"), (0, 0))
    d = ImageDraw.Draw(canvas)
    d.rounded_rectangle([x - border, y - border, x + pw2 + border, y + ph + border],
                        radius + border, fill=GOLD)
    mask = Image.new("L", (pw2, ph), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, pw2, ph + radius * 2], radius, fill=255)
    canvas.paste(s, (x, y), mask)
    return pw2, ph


def card(size, ar, headline, sub, im):
    w, h = size
    scale = (h / 2450) if w / h > 0.6 else w / 1320
    # Headline zone: pill + headline + sub occupy roughly the top 30%.
    # Stars are kept out of it so they cannot cross the title or the count.
    c = bg(w, h, keep_out=(0, 0, w, int(h * 0.34)))
    d = ImageDraw.Draw(c)
    pill = "أسئلة دينية" if ar else "ISLAMIC QUIZ"
    pf = fit(d, pill, ar, w * 0.5, int(54 * scale))
    tw = d.textlength(pill, font=pf)
    px = (w - tw) / 2 - int(42 * scale)
    py = int(56 * scale)
    d.rounded_rectangle([px, py, px + tw + int(84 * scale), py + int(96 * scale)],
                        int(48 * scale), fill=GOLD)
    d.text((w / 2, py + int(48 * scale)), pill, font=pf, fill=GREEN, anchor="mm")
    lines = headline.split("\n")
    y = int(190 * scale)
    for i, line in enumerate(lines):
        f = fit(d, line, ar, w * 0.92, int(148 * scale))
        d.text((w / 2, y), line, font=f, fill=WHITE if i == 0 else GOLD, anchor="ma")
        y += int(f.size * (1.5 if ar else 1.22))
    sf = fit(d, sub, ar, w * 0.92, int(62 * scale))
    d.text((w / 2, y + int(10 * scale)), sub, font=sf, fill=CREAM, anchor="ma")
    top = y + int(150 * scale)
    paste_phone(c, im, w / 2, top, int(w * (0.58 if w / h > 0.6 else 0.86)),
                radius=int(64 * scale), border=max(6, int(10 * scale)))
    return c


def wide(size, ar, title, sub, shots_list):
    w, h = size
    scale = h / 1646
    rtl = ar
    # Text half stays free of stars (the old feature graphic had stars
    # crossing the Arabic title and the question count).
    keep = (int(w * 0.52), 0, w, h) if rtl else (0, 0, int(w * 0.48), h)
    if size == (1024, 500):
        keep = (0, 0, w, h)  # small canvas: plain gradient everywhere
    c = bg(w, h, keep_out=keep)
    n = len(shots_list)
    pw = int(h * 0.86 * 1080 / 1964)
    max_total = int(w * 0.47)
    if n * pw + (n - 1) * int(50 * scale) > max_total:
        pw = (max_total - (n - 1) * int(50 * scale)) // n
    total = n * pw + (n - 1) * int(50 * scale)
    startx = int(w * 0.045) if rtl else w - int(w * 0.045) - total
    for i, im in enumerate(shots_list):
        paste_phone(c, im, startx + i * (pw + int(50 * scale)) + pw / 2,
                    int(h * (0.07 if h < 2000 else 0.17)), pw,
                    radius=int(56 * scale), border=max(6, int(10 * scale)))
    d = ImageDraw.Draw(c)
    tx = w * 0.76 if rtl else w * 0.24
    lines = title.split("\n")
    y = int(h * (0.26 if h < 2000 else 0.34))
    for i, line in enumerate(lines):
        f = fit(d, line, ar, w * 0.38, int(min(250 * scale, 300)))
        d.text((tx, y), line, font=f, fill=WHITE if i == 0 else GOLD, anchor="ma")
        y += int(f.size * (1.85 if ar else 1.38))
    sf = fit(d, sub, ar, w * 0.38, int(min(88 * scale, 110)))
    d.text((tx, y + int(16 * scale)), sub, font=sf, fill=CREAM, anchor="ma")
    d.rounded_rectangle([tx - int(110 * scale), y + int(200 * scale),
                         tx + int(110 * scale), y + int(216 * scale)], 8, fill=GOLD)
    return c


def required_shots(factory, src):
    """(lang, scene) -> path for every shot the contract needs."""
    need = {}
    for lang in factory["app"]["languages"]:
        for scene in factory["scenes"]:
            need[(lang, scene["id"])] = src / f"{lang}-{scene['id']}.png"
    return need


def preflight(factory, src):
    missing = [f"{lang}/{scene} ({path})"
               for (lang, scene), path in required_shots(factory, src).items()
               if not path.is_file()]
    return missing


def shot_image(factory, src, lang, scene_id):
    scene = next(s for s in factory["scenes"] if s["id"] == scene_id)
    im = Image.open(src / f"{lang}-{scene_id}.png").convert("RGB")
    return im.crop((0, 96, im.width, min(scene["crop_bottom"], im.height)))


def generate(factory, src, out):
    written = []

    def save(img, rel):
        p = out / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        img.quantize(colors=256, method=Image.MEDIANCUT).save(p, "PNG", optimize=True)
        written.append((rel, img.size))
        print(rel, img.size, p.stat().st_size)

    for lang in factory["app"]["languages"]:
        ar = lang == "ar"
        loc = factory["app"]["store_locales"][lang]["apple"]
        play = factory["app"]["store_locales"][lang]["play"]
        for i, scene in enumerate(factory["scenes"], 1):
            im = shot_image(factory, src, lang, scene["id"])
            head, sub = scene["headline"][lang], scene["sub"][lang]
            save(card((1320, 2868), ar, head, sub, im),
                 f"fastlane/screenshots/{loc}/designed/{i:02d}.png")
            save(card((1179, 2556), ar, head, sub, im),
                 f"fastlane/screenshots/{loc}/designed-1179x2556/{i:02d}.png")
            save(card((2048, 2732), ar, head, sub, im),
                 f"fastlane/screenshots/{loc}/designed-ipad-2048x2732/{i:02d}.png")
            if i <= 8:
                save(card((1080, 1920), ar, head, sub, im),
                     f"fastlane/metadata/android/{play}/images/phoneScreenshots/designed/{i:02d}.png")
        title = "أسئلة دينية" if ar else "Islamic Quiz"
        sub = "تعلّم وتذكّر، سؤال بعد سؤال" if ar else "Learn and remember, one question at a time"
        header = [shot_image(factory, src, lang, s) for s in factory["wide_scenes"]["header"]]
        search = [shot_image(factory, src, lang, s) for s in factory["wide_scenes"]["search"]]
        feature = [shot_image(factory, src, lang, s) for s in factory["wide_scenes"]["feature"]]
        save(wide((3840, 1646), ar, title, sub, header),
             f"fastlane/screenshots/{loc}/designed/header-3840x1646.png")
        save(wide((3840, 2560), ar, title, sub, search),
             f"fastlane/screenshots/{loc}/designed/search-3840x2560.png")
        save(wide((1024, 500), ar, title,
                  "أكثر من 1100 سؤال" if ar else "1100+ questions", feature),
             f"fastlane/metadata/android/{play}/images/featureGraphic.png")
    return written


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--factory", default=str(ROOT / "store/factory.json"))
    ap.add_argument("--src", default=os.environ.get("SRC", "build/final-shots"))
    ap.add_argument("--out", default=os.environ.get("OUT"),
                    help="default: build/store-art-preview (isolated)")
    ap.add_argument("--write-fastlane", action="store_true",
                    help="explicitly write into the repo fastlane/ tree")
    args = ap.parse_args(argv)

    factory = load_factory(args.factory)
    src = Path(args.src)
    if args.write_fastlane:
        out = Path(args.out) if args.out else ROOT
    else:
        out = Path(args.out) if args.out else Path(factory["paths"]["default_out"])
        if (out.resolve() / "fastlane") == (ROOT / "fastlane").resolve() or \
                out.resolve() == (ROOT / "fastlane").resolve():
            print("refusing: OUT targets the fastlane tree; pass "
                  "--write-fastlane explicitly", file=sys.stderr)
            return 2
    missing = preflight(factory, src)
    if missing:
        print(f"refusing to generate: {len(missing)} required shot(s) missing "
              f"in {src}:", file=sys.stderr)
        for m in missing:
            print(f"  - {m}", file=sys.stderr)
        print("Run tool/prepare_final_shots.py after capturing; no partial "
              "set was written.", file=sys.stderr)
        return 2
    written = generate(factory, src, out)
    print(f"done: {len(written)} files under {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
