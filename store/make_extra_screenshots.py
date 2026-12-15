#!/usr/bin/env python3
"""Extra designed store screenshots 05-10 (Apple) / 05-08 (Play).

Recomposes the phone region of the existing designed frames 01-04 with new
headlines in the same identity (deep green #0B3D2E / cream), so each locale
reaches 10 Apple screenshots and 8 Play screenshots. Run from repo root.
"""
import os
from PIL import Image, ImageDraw, ImageFont

GREEN = (11, 61, 46)
CREAM = (250, 247, 238)
GOLD = (233, 197, 130)
FONT_EN = "assets/fonts/NotoSans-Regular.ttf"
FONT_AR = "assets/fonts/almarai/Almarai-ExtraBold.ttf"

# (index, source frame, en headline, en sub, ar headline, ar sub)
CARDS = [
    (5, 2, "SIX\nCATEGORIES", "PROPHETS TO MANNERS", "ست فئات", "من الأنبياء إلى الأخلاق"),
    (6, 3, "EVERY ANSWER\nEXPLAINED", "WITH ITS SOURCE", "شرح لكل إجابة", "مع ذكر المصدر"),
    (7, 4, "DAILY\nCHALLENGE", "TEN NEW QUESTIONS", "تحدي اليوم", "عشرة أسئلة جديدة"),
    (8, 1, "PLAY WITH\nA FRIEND", "DUEL MODE", "العب مع صديق", "وضع التحدي الثنائي"),
    (9, 2, "WORKS\nOFFLINE", "ARABIC + ENGLISH", "يعمل دون اتصال", "عربي وإنجليزي"),
    (10, 3, "1,100+\nQUESTIONS", "CHECKED SOURCES", "+1,100 سؤال", "مصادر موثقة"),
]


def phone_crop(path):
    img = Image.open(path).convert("RGB")  # 1320x2868 designed frame
    return img.crop((90, 1060, 1230, 2868))


def compose(headline, sub, phone, size, font_path):
    w, h = size
    canvas = Image.new("RGB", size, GREEN)
    d = ImageDraw.Draw(canvas)
    scale = w / 1320
    # headline
    lines = headline.split("\n")
    fsize = int(150 * scale)
    while fsize > 40:
        font = ImageFont.truetype(font_path, fsize)
        if max(d.textlength(l, font=font) for l in lines) <= w * 0.9:
            break
        fsize -= 8
    y = int(120 * scale)
    for line in lines:
        d.text((w / 2, y), line, font=font, fill=(255, 255, 255), anchor="ma")
        y += int(fsize * 1.18)
    sfont = ImageFont.truetype(font_path, int(64 * scale))
    d.text((w / 2, y + int(30 * scale)), sub, font=sfont, fill=GOLD, anchor="ma")
    # phone, bottom-anchored, rounded top corners via mask
    pw = int(w * 0.86)
    ph = int(phone.height * pw / phone.width)
    ph = min(ph, h - int(760 * scale))
    pw = int(phone.width * ph / phone.height)
    shot = phone.resize((pw, ph), Image.LANCZOS)
    mask = Image.new("L", (pw, ph), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([0, 0, pw, ph + 200], radius=int(90 * scale), fill=255)
    canvas.paste(shot, ((w - pw) // 2, h - ph), mask)
    return canvas


def main():
    for locale, is_ar in (("en-US", False), ("ar-SA", True)):
        src_dir = f"fastlane/screenshots/{locale}/designed"
        for idx, src, en_h, en_s, ar_h, ar_s in CARDS:
            phone = phone_crop(f"{src_dir}/{src:02d}.png")
            head, sub = (ar_h, ar_s) if is_ar else (en_h, en_s)
            font = FONT_AR if is_ar else FONT_EN
            img = compose(head, sub, phone, (1320, 2868), font)
            img.save(f"{src_dir}/{idx:02d}.png")
            img.resize((1179, 2556), Image.LANCZOS).save(
                f"fastlane/screenshots/{locale}/designed-1179x2556/{idx:02d}.png")
            if idx <= 8:
                play_locale = "ar" if is_ar else "en-US"
                play = compose(head, sub, phone, (1080, 1920), font)
                play.save(f"fastlane/metadata/android/{play_locale}/images/"
                          f"phoneScreenshots/designed/{idx:02d}.png")
            print(locale, idx, "done")


if __name__ == "__main__":
    main()
