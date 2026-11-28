"""Generates PLACEHOLDER (PH) art for the Godot port of NewsPlease.

Every file written here has "_PH" in its name so it can be found and replaced
with final art later:  find godot/assets -name "*_PH*"
Run from the repo root:  python3 tools/make_ph_assets.py
"""
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "sprites")

TOPIC_COLOURS = {
    "weather": (70, 120, 170),
    "politics": (160, 50, 45),
    "ad": (70, 130, 70),
}


def out(*parts: str) -> str:
    path = os.path.join(ROOT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def stamp_ph(draw: ImageDraw.ImageDraw, w: int, h: int) -> None:
    """Small 'PH' corner stamp so placeholders are obvious in-game too."""
    draw.rectangle([w - 18, h - 12, w - 1, h - 1], fill=(255, 0, 255))
    draw.text((w - 16, h - 12), "PH", fill=(0, 0, 0))


def desk_background() -> None:
    w, h = 1280, 720
    img = Image.new("RGB", (w, h), (92, 64, 44))
    d = ImageDraw.Draw(img)
    rng = random.Random(7)
    for y in range(0, h, 3):
        shade = rng.randint(-10, 10)
        d.line([(0, y), (w, y)], fill=(92 + shade, 64 + shade, 44 + shade))
    for x in range(0, w, 160):
        d.line([(x, 0), (x, h)], fill=(70, 48, 32), width=2)
    stamp_ph(d, w, h)
    img.save(out("desk", "desk_background_PH.png"))


def envelopes() -> None:
    w, h = 200, 96
    for topic, col in TOPIC_COLOURS.items():
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.rectangle([0, 0, w - 1, h - 1], fill=(222, 205, 170), outline=(90, 70, 50), width=2)
        d.polygon([(0, 0), (w // 2, h // 2), (w, 0)], fill=(205, 188, 152), outline=(90, 70, 50))
        d.rectangle([0, h - 14, w - 1, h - 1], fill=col)
        d.ellipse([w // 2 - 10, h // 2 - 10, w // 2 + 10, h // 2 + 10], fill=col)
        stamp_ph(d, w, h)
        img.save(out("envelopes", f"envelope_{topic}_PH.png"))


def topic_icons() -> None:
    s = 32
    for topic, col in TOPIC_COLOURS.items():
        img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        if topic == "weather":
            d.ellipse([6, 6, 26, 26], fill=(240, 200, 60), outline=col, width=2)
        elif topic == "politics":
            d.rectangle([6, 12, 26, 26], fill=col)
            d.polygon([(4, 12), (16, 4), (28, 12)], fill=col)
        else:
            d.rectangle([4, 8, 28, 24], fill=col)
            d.text((9, 10), "$", fill=(255, 255, 255))
        d.rectangle([s - 10, s - 7, s - 1, s - 1], fill=(255, 0, 255))
        img.save(out("articles", f"topic_icon_{topic}_PH.png"))


def paper_textures() -> None:
    s = 64
    img = Image.new("RGB", (s, s), (236, 230, 214))
    d = ImageDraw.Draw(img)
    rng = random.Random(3)
    for _ in range(90):
        x, y = rng.randrange(s), rng.randrange(s)
        g = rng.randint(215, 232)
        d.point((x, y), fill=(g, g - 4, g - 16))
    img.save(out("paper", "newspaper_paper_PH.png"))

    w, h = 300, 200
    memo = Image.new("RGB", (w, h), (246, 240, 200))
    d = ImageDraw.Draw(memo)
    d.rectangle([0, 0, w - 1, 26], fill=(120, 30, 30))
    for y in range(40, h, 18):
        d.line([(10, y), (w - 10, y)], fill=(220, 210, 170))
    stamp_ph(d, w, h)
    memo.save(out("memo", "memo_paper_PH.png"))


if __name__ == "__main__":
    desk_background()
    envelopes()
    topic_icons()
    paper_textures()
    print("PH assets written to", os.path.abspath(ROOT))
