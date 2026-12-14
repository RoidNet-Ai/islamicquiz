#!/usr/bin/env python3
"""Feature graphic (1024x500) for the Play listing, one per shipping locale.

The frame is the app's own quiz screen, captured by test/store_shots_test.dart with
STORE_SHOTS=1 and kept in store/frames/. The count line is read from the question
bank, so the number on the art cannot drift from the number of questions the app
ships.
"""
import hashlib
import json
import os
import shutil

from PIL import Image, ImageDraw, ImageFilter, ImageFont

FW, FH = 1024, 500
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FRAMES = os.path.join(ROOT, "store", "frames")
FONTS = os.path.join(ROOT, "assets", "fonts")
OUT = os.path.join(ROOT, "store", "out")
PLAY_LOCALE = {"en": "en-US", "ar": "ar"}
SHIP = "fastlane/metadata/android/{locale}/images/featureGraphic.png"
MANIFEST = "store/art_manifest.txt"

CREAM = (247, 243, 234)
GREEN = (16, 78, 60)
INK = (20, 40, 32)
AMBER = (198, 158, 92)

AR_DIGITS = str.maketrans("0123456789", "٠١٢٣٤٥٦٧٨٩")

COPY = {
    "en": ("Learn the Quran, one question at a time", None),
    "ar": ("تعلّم القرآن سؤالًا بعد سؤال", None),
}


def bank_count():
    """Every question the app can ask: the reviewed bank plus the generated one."""
    import re
    total = 0
    for name in ("questions.dart", "generated_quran_questions.dart"):
        src = open(os.path.join(ROOT, "lib", "core", name), encoding="utf-8").read()
        total += len(re.findall(r"\n  Q\(", src))
    if total == 0:
        raise SystemExit("no questions found; the art would paint nothing")
    return total


def painted(bank):
    return bank if bank < 100 else (bank // 100) * 100


def count_line(lang, bank):
    n = painted(bank)
    if lang == "ar":
        return f"أكثر من {str(n).translate(AR_DIGITS)} سؤال"
    return f"{n:,}+ questions"


SYSTEM = {
    "en": "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf",
    "ar": "/usr/share/fonts/truetype/noto/NotoNaskhArabic-Bold.ttf",
}


def font(lang, size):
    bundled = os.path.join(FONTS, "almarai", "Almarai-Bold.ttf")
    path = bundled if (lang == "ar" and os.path.exists(bundled)) else SYSTEM[lang]
    return ImageFont.truetype(path, size)


def fit(draw, text, lang, max_w, start):
    size = start
    while size > 18:
        f = font(lang, size)
        if draw.textlength(text, font=f) <= max_w:
            return f
        size -= 2
    return font(lang, 18)


def build(lang):
    bank = bank_count()
    title, _ = COPY[lang]
    line = count_line(lang, bank)
    img = Image.new("RGB", (FW, FH), CREAM)
    d = ImageDraw.Draw(img)
    for y in range(FH):
        u = y / FH
        d.line([(0, y), (FW, y)],
               fill=tuple(int(CREAM[i] + (GREEN[i] - CREAM[i]) * u * 0.18) for i in range(3)))
    img = img.convert("RGBA")

    shot = Image.open(os.path.join(FRAMES, lang, "quiz.png")).convert("RGB")
    pw = 300
    shot = shot.resize((pw, int(shot.height * pw / shot.width)), Image.LANCZOS)
    rtl = lang == "ar"
    px = 64 if rtl else FW - 64 - pw
    py = 40
    shadow = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [px - 12, py - 6, px + pw + 12, py + 700], 46, fill=(60, 50, 30, 120))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(16)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([px - 12, py - 12, px + pw + 12, py + 700], 46, fill=(28, 26, 20))
    mask = Image.new("L", (pw, shot.height), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, pw, shot.height + 80], 34, fill=255)
    img.paste(shot, (px, py), mask)

    d = ImageDraw.Draw(img)
    if rtl:
        tx0, tx1 = px + pw + 50, FW - 56
    else:
        tx0, tx1 = 56, px - 50
    cx, mw = (tx0 + tx1) / 2, tx1 - tx0
    f1 = fit(d, title, lang, mw, 58)
    f2 = fit(d, line, lang, mw, 42)
    y = 150
    d.text((cx, y), title, font=f1, fill=INK, anchor="ma")
    y2 = y + f1.size + 44
    d.text((cx, y2), line, font=f2, fill=GREEN, anchor="ma")
    d.rounded_rectangle([cx - 56, y2 + f2.size + 40, cx + 56, y2 + f2.size + 48], 4, fill=AMBER)

    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, f"{lang}_feature_graphic.png")
    img.convert("RGB").save(path, "PNG")
    return path


def ship():
    rows = []
    for lang, locale in PLAY_LOCALE.items():
        src = os.path.join(OUT, f"{lang}_feature_graphic.png")
        dst = SHIP.format(locale=locale)
        os.makedirs(os.path.dirname(os.path.join(ROOT, dst)), exist_ok=True)
        shutil.copyfile(src, os.path.join(ROOT, dst))
        digest = hashlib.sha256(open(os.path.join(ROOT, dst), "rb").read()).hexdigest()
        rows.append((dst, digest, painted(bank_count())))
        print("shipped", dst, digest[:12])
    with open(os.path.join(ROOT, MANIFEST), "w", encoding="utf-8") as fh:
        fh.write("# Feature graphics the store uploads, written by store/make_feature_graphic.py.\n")
        fh.write("# path<TAB>sha256<TAB>painted count. test/art_manifest_test.dart fails when a\n")
        fh.write("# shipping file does not match its hash, or the painted count is not the bank\n")
        fh.write("# floored above a hundred and stated exactly below it.\n")
        for path, digest, count in rows:
            fh.write(f"{path}\t{digest}\t{count}\n")
    print("wrote", MANIFEST)


if __name__ == "__main__":
    for lang in PLAY_LOCALE:
        build(lang)
    ship()
