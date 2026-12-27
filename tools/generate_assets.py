#!/usr/bin/env python3
"""
Procedural 64-bit (Nintendo 64 style) texture, UI art, and retro PCM WAV
asset generator for Crazy Leg 64 (Godot 4 Low-Poly 3D).

Uses only Python standard library + Pillow (PIL).
"""

import math
import random
import struct
import wave
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "textures"
UI_DIR = ROOT / "assets" / "sprites" / "ui"
AUDIO_DIR = ROOT / "assets" / "audio"

OUTLINE = (24, 18, 44, 255)
OUTLINE_SOFT = (44, 34, 68, 255)
CLEAR = (0, 0, 0, 0)
WHITE = (252, 250, 245, 255)
CREAM = (244, 232, 204, 255)
GRAY_L = (200, 206, 218, 255)
GRAY_M = (132, 140, 158, 255)
GRAY_D = (74, 80, 98, 255)

RED_H = (255, 106, 100, 255)
RED_M = (228, 52, 56, 255)
RED_D = (158, 26, 40, 255)

BLUE_H = (128, 212, 255, 255)
BLUE_M = (46, 134, 226, 255)
BLUE_D = (28, 72, 158, 255)

TEAL_H = (104, 234, 214, 255)
TEAL_M = (38, 182, 174, 255)
TEAL_D = (22, 118, 126, 255)

GOLD_H = (255, 244, 142, 255)
GOLD_M = (248, 198, 42, 255)
GOLD_D = (196, 122, 24, 255)

ORANGE_H = (255, 178, 92, 255)
ORANGE_M = (238, 124, 42, 255)
ORANGE_D = (172, 74, 24, 255)

SKIN_H = (255, 222, 188, 255)
SKIN_M = (244, 194, 152, 255)
SKIN_D = (204, 142, 104, 255)

WOOD_H = (218, 158, 98, 255)
WOOD_M = (176, 114, 62, 255)
WOOD_D = (122, 72, 36, 255)
WOOD_DD = (82, 46, 24, 255)

GREEN_H = (142, 228, 104, 255)
GREEN_M = (82, 178, 66, 255)
GREEN_D = (48, 124, 46, 255)

PINK_H = (255, 172, 208, 255)
PINK_M = (232, 104, 160, 255)
PINK_D = (168, 56, 108, 255)

LILAC_H = (224, 196, 242, 255)
LILAC_M = (176, 134, 206, 255)
LILAC_D = (122, 82, 156, 255)

BROWN_H = (176, 126, 86, 255)
BROWN_M = (132, 86, 52, 255)
BROWN_D = (84, 52, 32, 255)


def ensure_dir(p: Path) -> None:
    p.mkdir(parents=True, exist_ok=True)


def save_img(img: Image.Image, rel_path: str) -> Image.Image:
    full = ROOT / rel_path
    ensure_dir(full.parent)
    img.save(full)
    return img


def add_outline(img: Image.Image, color=OUTLINE) -> Image.Image:
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 20:
                        dst[x, y] = color
                        break
    return out


def get_font(size: int):
    for fp in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    ):
        if Path(fp).exists():
            return ImageFont.truetype(fp, size)
    return ImageFont.load_default()


# ---------------- N64 64-BIT 3D TEXTURES ----------------

def make_textures():
    rng = random.Random(64)

    # 1. Warm hardwood floor planks (64x64 seamless)
    im = Image.new("RGBA", (64, 64), WOOD_M)
    d = ImageDraw.Draw(im)
    plank_shades = [
        (208, 152, 98, 255),
        (194, 138, 86, 255),
        (216, 162, 108, 255),
        (184, 128, 78, 255),
    ]
    for row in range(4):
        y = row * 16
        c = plank_shades[row]
        d.rectangle([0, y, 63, y + 15], fill=c)
        d.line([0, y, 63, y], fill=WOOD_H, width=1)
        d.line([0, y + 15, 63, y + 15], fill=WOOD_D, width=1)
        # Soft grain bands
        for gy in (y + 4, y + 9, y + 12):
            off = rng.randrange(64)
            d.line([off, gy, (off + 24) % 64, gy], fill=(c[0] - 16, c[1] - 14, c[2] - 12, 255))
        jx = (row * 23 + 9) % 64
        d.line([jx, y, jx, y + 15], fill=WOOD_D, width=1)
        d.point([(jx + 4) % 64, y + 7], fill=WOOD_DD)
        d.point([(jx + 4) % 64, y + 8], fill=WOOD_DD)
    save_img(im, "assets/textures/wood_planks.png")

    # 2. Retro kitchen checkerboard tiles (64x64 seamless)
    im = Image.new("RGBA", (64, 64), CREAM)
    d = ImageDraw.Draw(im)
    for ty in range(2):
        for tx in range(2):
            is_light = (tx + ty) % 2 == 0
            c = CREAM if is_light else (112, 198, 206, 255)
            hi = WHITE if is_light else (164, 232, 238, 255)
            lo = (206, 192, 166, 255) if is_light else (72, 146, 158, 255)
            x0, y0 = tx * 32, ty * 32
            d.rectangle([x0, y0, x0 + 31, y0 + 31], fill=c)
            d.line([x0, y0, x0 + 31, y0], fill=hi, width=2)
            d.line([x0, y0, x0, y0 + 31], fill=hi, width=1)
            d.line([x0, y0 + 31, x0 + 31, y0 + 31], fill=lo, width=2)
            d.line([x0 + 31, y0, x0 + 31, y0 + 31], fill=lo, width=1)
            # Subtle specular diamond
            d.polygon([(x0 + 10, y0 + 8), (x0 + 14, y0 + 12), (x0 + 10, y0 + 16), (x0 + 6, y0 + 12)], fill=hi)
    save_img(im, "assets/textures/kitchen_tile.png")

    # 3. Playroom sky-blue plush carpet (64x64)
    im = Image.new("RGBA", (64, 64), (92, 158, 212, 255))
    d = ImageDraw.Draw(im)
    for _ in range(380):
        px, py = rng.randrange(64), rng.randrange(64)
        col = (122, 184, 234, 255) if rng.random() > 0.48 else (68, 128, 182, 255)
        d.rectangle([px, py, min(63, px + 1), min(63, py + 1)], fill=col)
    # Playful faint star speckles
    for sx, sy in [(14, 16), (44, 42), (30, 52)]:
        d.point([(sx, sy), (sx + 1, sy), (sx, sy + 1)], fill=(176, 224, 252, 255))
    save_img(im, "assets/textures/carpet_play.png")

    # 4. Bedroom lavender plush carpet (64x64)
    im = Image.new("RGBA", (64, 64), (186, 142, 198, 255))
    d = ImageDraw.Draw(im)
    for _ in range(380):
        px, py = rng.randrange(64), rng.randrange(64)
        col = (212, 172, 222, 255) if rng.random() > 0.48 else (154, 110, 168, 255)
        d.rectangle([px, py, min(63, px + 1), min(63, py + 1)], fill=col)
    save_img(im, "assets/textures/carpet_bed.png")

    # 5. Vibrant N64 lawn grass (64x64 seamless)
    im = Image.new("RGBA", (64, 64), GREEN_M)
    d = ImageDraw.Draw(im)
    for _ in range(320):
        px, py = rng.randrange(64), rng.randrange(64)
        col = GREEN_H if rng.random() > 0.55 else GREEN_D
        d.rectangle([px, py, min(63, px + 1), min(63, py + 1)], fill=col)
    for bx, by in [(8, 12), (28, 22), (48, 10), (16, 44), (42, 50), (54, 34)]:
        d.line([bx, by, bx - 1, by - 4], fill=GREEN_H, width=1)
        d.line([bx + 2, by, bx + 4, by - 4], fill=GREEN_D, width=1)
    # Little daisies & dandelions
    for fx, fy, fcol in [(20, 18, GOLD_H), (52, 48, WHITE), (10, 54, GOLD_H)]:
        d.ellipse([fx - 1, fy - 1, fx + 1, fy + 1], fill=fcol)
    save_img(im, "assets/textures/grass_64.png")

    # 6. Concrete driveway (64x64 seamless)
    im = Image.new("RGBA", (64, 64), (192, 196, 206, 255))
    d = ImageDraw.Draw(im)
    for _ in range(280):
        px, py = rng.randrange(64), rng.randrange(64)
        col = (212, 216, 224, 255) if rng.random() > 0.5 else (156, 162, 174, 255)
        d.point((px, py), fill=col)
    d.line([0, 62, 63, 62], fill=GRAY_M, width=2)
    d.line([62, 0, 62, 63], fill=GRAY_M, width=1)
    save_img(im, "assets/textures/driveway_64.png")

    # 7. Cozy striped wallpaper + wood baseboard (64x64)
    im = Image.new("RGBA", (64, 64), (242, 228, 196, 255))
    d = ImageDraw.Draw(im)
    for x in range(0, 64, 8):
        d.rectangle([x, 0, x + 3, 47], fill=(228, 212, 176, 255))
    # Crown molding at top
    d.rectangle([0, 0, 63, 5], fill=CREAM)
    d.line([0, 5, 63, 5], fill=WOOD_M, width=2)
    # Wood wainscoting baseboard at bottom
    d.rectangle([0, 48, 63, 63], fill=WOOD_M)
    d.line([0, 48, 63, 48], fill=WOOD_H, width=2)
    d.line([0, 61, 63, 61], fill=WOOD_DD, width=3)
    save_img(im, "assets/textures/wall_wallpaper.png")

    # 8. Plush living room rug (128x96)
    im = Image.new("RGBA", (128, 96), (186, 48, 62, 255))
    d = ImageDraw.Draw(im)
    d.rectangle([4, 4, 123, 91], outline=GOLD_M, width=4)
    d.rectangle([10, 10, 117, 85], fill=(148, 36, 52, 255))
    d.rectangle([14, 14, 113, 81], outline=CREAM, width=2)
    d.polygon([(64, 22), (98, 48), (64, 74), (30, 48)], fill=GOLD_M)
    d.polygon([(64, 30), (86, 48), (64, 66), (42, 48)], fill=(214, 68, 78, 255))
    d.polygon([(64, 38), (74, 48), (64, 58), (54, 48)], fill=CREAM)
    for y in range(4, 92, 6):
        d.rectangle([0, y, 3, y + 2], fill=CREAM)
        d.rectangle([124, y, 127, y + 2], fill=CREAM)
    save_img(im, "assets/textures/rug_64.png")

    # 9. Wood furniture grain (64x64)
    im = Image.new("RGBA", (64, 64), WOOD_H)
    d = ImageDraw.Draw(im)
    for y in range(0, 64, 4):
        shade = (212 - (y % 12), 148 - (y % 10), 86 - (y % 8), 255)
        d.rectangle([0, y, 63, y + 3], fill=shade)
    for _ in range(18):
        y = rng.randrange(64)
        x = rng.randrange(32)
        d.line([x, y, x + rng.randrange(12, 28), y], fill=WOOD_D, width=1)
    save_img(im, "assets/textures/wood_furniture.png")

    # 10. Checkered dining table runner (64x64)
    im = Image.new("RGBA", (64, 64), CREAM)
    d = ImageDraw.Draw(im)
    for ty in range(8):
        for tx in range(8):
            if (tx + ty) % 2 == 0:
                d.rectangle([tx * 8, ty * 8, tx * 8 + 7, ty * 8 + 7], fill=RED_M)
    save_img(im, "assets/textures/table_runner.png")

    # 11. Soccer ball equirectangular-ish wrap (64x32)
    im = Image.new("RGBA", (64, 32), WHITE)
    d = ImageDraw.Draw(im)
    for cx, cy in [(8, 8), (24, 16), (40, 8), (56, 16), (16, 26), (48, 26)]:
        d.polygon([(cx, cy - 5), (cx + 5, cy - 1), (cx + 3, cy + 5), (cx - 3, cy + 5), (cx - 5, cy - 1)], fill=OUTLINE_SOFT)
    save_img(im, "assets/textures/soccer_tex.png")

    # 12. Basketball texture (64x32)
    im = Image.new("RGBA", (64, 32), ORANGE_M)
    d = ImageDraw.Draw(im)
    for _ in range(160):
        d.point((rng.randrange(64), rng.randrange(32)), fill=ORANGE_D)
    d.line([0, 16, 63, 16], fill=OUTLINE, width=2)
    for x in (16, 32, 48):
        d.line([x, 0, x, 31], fill=OUTLINE, width=2)
    d.arc([-8, 4, 24, 28], start=280, end=80, fill=OUTLINE, width=2)
    d.arc([40, 4, 72, 28], start=100, end=260, fill=OUTLINE, width=2)
    save_img(im, "assets/textures/basketball_tex.png")

    # 13. Beach ball stripes (64x32)
    im = Image.new("RGBA", (64, 32), WHITE)
    d = ImageDraw.Draw(im)
    cols = [RED_M, WHITE, BLUE_M, WHITE, GOLD_M, WHITE, GREEN_M, WHITE]
    for i, c in enumerate(cols):
        d.rectangle([i * 8, 0, i * 8 + 7, 31], fill=c)
    save_img(im, "assets/textures/beach_ball_tex.png")

    # 14. Tabby cat fur (64x64)
    im = Image.new("RGBA", (64, 64), ORANGE_M)
    d = ImageDraw.Draw(im)
    for y in range(4, 64, 10):
        d.rectangle([0, y, 63, y + 3], fill=ORANGE_D)
    for _ in range(80):
        d.point((rng.randrange(64), rng.randrange(64)), fill=ORANGE_H)
    save_img(im, "assets/textures/cat_fur.png")

    # 15. Parachute canopy stripes (64x64)
    im = Image.new("RGBA", (64, 64), WHITE)
    d = ImageDraw.Draw(im)
    cols = [RED_M, WHITE, GOLD_M, WHITE]
    for i in range(8):
        d.rectangle([i * 8, 0, i * 8 + 7, 63], fill=cols[i % 4])
    save_img(im, "assets/textures/parachute_tex.png")

    # 16. Cracked transparent glass (64x64)
    im = Image.new("RGBA", (64, 64), (168, 224, 255, 118))
    d = ImageDraw.Draw(im)
    # Glossy corner highlight
    d.polygon([(0, 0), (28, 0), (0, 28)], fill=(255, 255, 255, 110))
    # Spiderweb crack radiating from center
    cx, cy = 34, 30
    for ang_d, rad in [(20, 30), (75, 28), (130, 34), (195, 26), (245, 32), (310, 29)]:
        a = math.radians(ang_d)
        mx = cx + math.cos(a) * rad * 0.55
        my = cy + math.sin(a) * rad * 0.55
        ex = cx + math.cos(a + 0.14) * rad
        ey = cy + math.sin(a + 0.14) * rad
        d.line([cx, cy, mx, my, ex, ey], fill=WHITE, width=2)
    d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], outline=(240, 252, 255, 230), width=1)
    d.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], outline=(220, 244, 255, 190), width=1)
    save_img(im, "assets/textures/glass_cracked.png")

    # 17. TV channel screens (64x64 x 4 channels!)
    # Channel 0: bright blue CRT scanlines
    im = Image.new("RGBA", (64, 64), BLUE_M)
    d = ImageDraw.Draw(im)
    for y in range(0, 64, 4):
        d.line([0, y, 63, y], fill=BLUE_D, width=1)
    d.line([6, 12, 28, 12], fill=BLUE_H, width=4)
    d.line([6, 20, 20, 20], fill=WHITE, width=2)
    d.text((12, 34), "CH 01", fill=WHITE, font=get_font(12))
    save_img(im, "assets/textures/tv_screen_0.png")

    # Channel 1: SMPTE retro color bars
    im = Image.new("RGBA", (64, 64), WHITE)
    d = ImageDraw.Draw(im)
    bars = [WHITE, GOLD_M, TEAL_H, GREEN_H, PINK_M, RED_M, BLUE_M]
    bw = 64 // len(bars) + 1
    for i, c in enumerate(bars):
        d.rectangle([i * bw, 0, i * bw + bw, 46], fill=c)
    d.rectangle([0, 46, 63, 63], fill=OUTLINE)
    d.text((6, 48), "NO SIG", fill=GOLD_H, font=get_font(11))
    save_img(im, "assets/textures/tv_screen_1.png")

    # Channel 2: MOM-CAM security warning!
    im = Image.new("RGBA", (64, 64), (24, 52, 34, 255))
    d = ImageDraw.Draw(im)
    for y in range(0, 64, 4):
        d.line([0, y, 63, y], fill=(16, 38, 22, 255), width=1)
    d.rectangle([4, 4, 59, 59], outline=GREEN_H, width=2)
    d.ellipse([44, 10, 54, 20], fill=RED_M)
    d.text((8, 10), "REC", fill=RED_H, font=get_font(10))
    d.text((6, 28), "MOM-", fill=GREEN_H, font=get_font(13))
    d.text((10, 42), "CAM!", fill=GREEN_H, font=get_font(13))
    save_img(im, "assets/textures/tv_screen_2.png")

    # Channel 3: 64-BIT BLAST!
    im = Image.new("RGBA", (64, 64), (82, 26, 134, 255))
    d = ImageDraw.Draw(im)
    for r in (28, 20, 12):
        d.ellipse([32 - r, 32 - r, 32 + r, 32 + r], outline=GOLD_M if r == 20 else PINK_H, width=2)
    d.text((14, 16), "64!", fill=GOLD_H, font=get_font(22))
    d.text((10, 44), "BLAST", fill=WHITE, font=get_font(12))
    save_img(im, "assets/textures/tv_screen_3.png")


# ---------------- UI ASSETS & ICON ----------------

def draw_sneaker(d: ImageDraw.ImageDraw, cx: int, cy: int, scale=1.0):
    s = scale
    pts = [
        (cx - int(7 * s), cy - int(3 * s)),
        (cx + int(3 * s), cy - int(6 * s)),
        (cx + int(9 * s), cy - int(1 * s)),
        (cx + int(8 * s), cy + int(5 * s)),
        (cx - int(6 * s), cy + int(5 * s)),
    ]
    d.polygon(pts, fill=RED_M)
    d.polygon(pts[:3] + [(cx + int(2 * s), cy - int(1 * s))], fill=RED_H)
    d.ellipse([cx + int(2 * s), cy - int(3 * s), cx + int(10 * s), cy + int(5 * s)], fill=WHITE)
    d.line([cx - int(6 * s), cy + int(5 * s), cx + int(8 * s), cy + int(4 * s)], fill=CREAM, width=max(2, int(2.2 * s)))
    d.line([cx - int(6 * s), cy + int(6 * s), cx + int(8 * s), cy + int(5 * s)], fill=GOLD_M, width=1)
    d.line([cx - int(2 * s), cy - int(1 * s), cx + int(3 * s), cy + int(2 * s)], fill=WHITE, width=max(1, int(1.4 * s)))


def draw_mom_portrait(mad: bool) -> Image.Image:
    im = Image.new("RGBA", (56, 56), CLEAR)
    d = ImageDraw.Draw(im)
    bg = (214, 58, 64, 255) if mad else (74, 178, 228, 255)
    bg_hi = (242, 110, 102, 255) if mad else (138, 218, 250, 255)
    d.ellipse([2, 2, 53, 53], fill=bg, outline=GOLD_M, width=3)
    d.pieslice([6, 6, 49, 49], start=180, end=360, fill=bg_hi)
    # Shoulders
    d.pieslice([9, 32, 47, 64], start=180, end=360, fill=PINK_M if not mad else RED_D)
    d.polygon([(23, 36), (33, 36), (28, 48)], fill=WHITE)
    # Big hair & curlers
    d.ellipse([11, 9, 45, 36], fill=BROWN_M)
    d.ellipse([9, 16, 17, 29], fill=BROWN_D)
    d.ellipse([39, 16, 47, 29], fill=BROWN_D)
    d.rectangle([14, 8, 20, 14], fill=PINK_H)
    d.rectangle([36, 8, 42, 14], fill=TEAL_H)
    d.rectangle([24, 6, 32, 12], fill=GOLD_H)
    # Face
    d.ellipse([16, 15, 40, 38], fill=SKIN_M)
    d.ellipse([18, 16, 36, 31], fill=SKIN_H)
    if mad:
        d.line([19, 21, 25, 24], fill=OUTLINE, width=2)
        d.line([37, 21, 31, 24], fill=OUTLINE, width=2)
        d.rectangle([22, 25, 24, 27], fill=OUTLINE)
        d.rectangle([32, 25, 34, 27], fill=OUTLINE)
        d.ellipse([22, 30, 34, 37], fill=RED_D)
        d.line([24, 31, 32, 31], fill=WHITE, width=2)
        d.line([39, 14, 43, 18], fill=RED_H, width=2)
        d.line([43, 14, 39, 18], fill=RED_H, width=2)
    else:
        d.arc([20, 19, 26, 24], start=190, end=350, fill=OUTLINE, width=2)
        d.arc([30, 19, 36, 24], start=190, end=350, fill=OUTLINE, width=2)
        d.ellipse([21, 23, 25, 28], fill=WHITE)
        d.ellipse([31, 23, 35, 28], fill=WHITE)
        d.point([(23, 25), (33, 25)], fill=OUTLINE)
        d.ellipse([24, 30, 32, 35], fill=PINK_M)
        d.point([(19, 28), (37, 28)], fill=RED_H)
        d.line([43, 9, 49, 9], fill=GOLD_H, width=2)
        d.line([46, 6, 46, 12], fill=GOLD_H, width=2)
    d.point([(15, 28), (41, 28)], fill=WHITE)
    return add_outline(im)


def make_ui_assets():
    # CRAZY LEG 64 Logo (360x96)
    im = Image.new("RGBA", (360, 96), CLEAR)
    d = ImageDraw.Draw(im)
    # Chunky N64 diagonal arcade frame
    d.polygon([(14, 20), (344, 6), (336, 82), (8, 88)], fill=OUTLINE)
    d.polygon([(18, 24), (340, 11), (332, 78), (12, 84)], fill=BLUE_D)
    d.polygon([(22, 28), (335, 16), (328, 74), (17, 79)], fill=TEAL_M)
    for sx in (36, 74, 210, 248):
        d.polygon([(sx, 76), (sx + 16, 22), (sx + 28, 22), (sx + 12, 76)], fill=TEAL_H)

    font_big = get_font(42)
    font_64 = get_font(38)
    font_sub = get_font(12)

    txt_layer = Image.new("RGBA", (360, 96), CLEAR)
    td = ImageDraw.Draw(txt_layer)
    text = "CRAZY LEG"
    tx, ty = 22, 16
    for off in range(6, 0, -1):
        td.text((tx + off, ty + off), text, font=font_big, fill=OUTLINE)
    for dx in (-2, -1, 0, 1, 2):
        for dy in (-2, -1, 0, 1, 2):
            td.text((tx + dx, ty + dy), text, font=font_big, fill=OUTLINE)
    td.text((tx, ty), text, font=font_big, fill=GOLD_M)
    # Metallic top sheen
    hi_mask = Image.new("RGBA", (360, 96), CLEAR)
    ImageDraw.Draw(hi_mask).text((tx, ty), text, font=font_big, fill=GOLD_H)
    ha = hi_mask.load()
    ta = txt_layer.load()
    for y in range(ty + 22):
        for x in range(290):
            if ha[x, y][3] > 180:
                ta[x, y] = WHITE if y < ty + 10 else GOLD_H
    im.alpha_composite(txt_layer)

    # Colorful N64-style "64" block badge on the right!
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([274, 14, 344, 68], radius=8, fill=OUTLINE)
    d.polygon([(278, 18), (309, 18), (309, 64), (278, 64)], fill=RED_M)
    d.polygon([(309, 18), (340, 18), (340, 64), (309, 64)], fill=BLUE_M)
    d.polygon([(278, 42), (340, 42), (340, 64), (278, 64)], fill=(48, 178, 72, 255))
    d.polygon([(309, 42), (340, 42), (340, 64), (309, 64)], fill=GOLD_M)
    for dx in (-2, -1, 0, 1, 2):
        for dy in (-2, -1, 0, 1, 2):
            d.text((284 + dx, 18 + dy), "64", font=font_64, fill=OUTLINE)
    d.text((284, 18), "64", font=font_64, fill=WHITE)

    # Subtitle ribbon
    d.rounded_rectangle([48, 66, 286, 87], radius=5, fill=RED_M, outline=OUTLINE, width=2)
    sb = d.textbbox((0, 0), "HOUSE-CLEANING BLITZ 3D!", font=font_sub)
    sw = sb[2] - sb[0]
    d.text((48 + (238 - sw) // 2, 69), "HOUSE-CLEANING BLITZ 3D!", font=font_sub, fill=WHITE)
    draw_sneaker(d, 316, 77, scale=1.15)
    save_img(im, "assets/sprites/ui/title_logo.png")

    # Mom's red minivan (32x18)
    im = Image.new("RGBA", (32, 18), CLEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([2, 3, 28, 13], radius=3, fill=RED_M)
    d.rectangle([4, 4, 24, 6], fill=RED_H)
    d.rectangle([5, 6, 11, 9], fill=BLUE_H)
    d.rectangle([13, 6, 19, 9], fill=BLUE_H)
    d.polygon([(21, 6), (26, 9), (21, 9)], fill=BLUE_H)
    d.rectangle([28, 10, 29, 12], fill=GOLD_H)
    d.rectangle([1, 12, 30, 14], fill=GRAY_L)
    for wx in (8, 23):
        d.ellipse([wx - 3, 11, wx + 3, 16], fill=OUTLINE)
        d.ellipse([wx - 1, 13, wx + 1, 15], fill=GRAY_L)
    save_img(add_outline(im), "assets/sprites/ui/mom_car.png")

    save_img(draw_mom_portrait(False), "assets/sprites/ui/mom_surprised.png")
    save_img(draw_mom_portrait(True), "assets/sprites/ui/mom_mad.png")

    # Grandma's House icon (20x20 cozy lilac cottage with chimney!)
    im = Image.new("RGBA", (20, 20), CLEAR)
    d = ImageDraw.Draw(im)
    d.rectangle([13, 3, 15, 8], fill=RED_D)
    d.polygon([(2, 9), (10, 2), (17, 9)], fill=LILAC_D)
    d.polygon([(4, 9), (10, 4), (15, 9)], fill=LILAC_M)
    d.rectangle([4, 9, 15, 17], fill=CREAM)
    d.rectangle([8, 11, 11, 17], fill=WOOD_M)
    d.rectangle([5, 11, 7, 13], fill=GOLD_H)
    d.rectangle([12, 11, 14, 13], fill=GOLD_H)
    save_img(add_outline(im), "assets/sprites/ui/grandma_icon.png")

    # McDonald's pit-stop mini sign (16x16 red sign with golden double arches)
    im = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([2, 2, 13, 13], radius=2, fill=RED_M)
    d.arc([3, 5, 8, 16], start=180, end=360, fill=GOLD_H, width=2)
    d.arc([7, 5, 12, 16], start=180, end=360, fill=GOLD_H, width=2)
    save_img(add_outline(im), "assets/sprites/ui/mcd_icon.png")

    # Home House icon (20x20)
    im = Image.new("RGBA", (20, 20), CLEAR)
    d = ImageDraw.Draw(im)
    d.polygon([(2, 9), (10, 2), (17, 9)], fill=RED_M)
    d.rectangle([4, 9, 15, 17], fill=CREAM)
    d.rectangle([8, 11, 11, 17], fill=WOOD_M)
    d.rectangle([5, 11, 7, 13], fill=BLUE_H)
    d.rectangle([12, 11, 14, 13], fill=BLUE_H)
    save_img(add_outline(im), "assets/sprites/ui/house_icon.png")


def make_app_icon():
    base = Image.new("RGBA", (64, 64), CLEAR)
    d = ImageDraw.Draw(base)
    d.rounded_rectangle([2, 2, 61, 61], radius=12, fill=TEAL_M, outline=OUTLINE, width=3)
    d.rounded_rectangle([6, 6, 57, 57], radius=9, fill=BLUE_D)
    d.pieslice([6, 26, 58, 70], start=180, end=360, fill=TEAL_H)
    # Chunky sneaker
    draw_sneaker(d, 30, 38, scale=2.2)
    # Bold "64" corner badge
    f = get_font(17)
    d.rounded_rectangle([28, 6, 58, 29], radius=5, fill=RED_M, outline=OUTLINE, width=2)
    d.text((31, 8), "64", font=f, fill=GOLD_H)
    icon = base.resize((128, 128), Image.NEAREST)
    save_img(icon, "icon.png")


def make_preview_sheet():
    scratch_path = Path(
        "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/"
        "72cfcdea-779f-4b1e-b56a-e4f88db133f8/scratch/assets_64_preview.png"
    )
    ensure_dir(scratch_path.parent)
    sheet = Image.new("RGBA", (720, 420), (48, 56, 74, 255))
    d = ImageDraw.Draw(sheet)

    def place(rel, x, y, w=None, h=None, label=""):
        p = ROOT / rel
        if not p.exists():
            return
        sp = Image.open(p).convert("RGBA")
        if w and h:
            sp = sp.resize((w, h), Image.NEAREST)
        sheet.alpha_composite(sp, (x, y))
        if label:
            d.text((x, y + sp.height + 2), label, fill=WHITE)

    place("assets/sprites/ui/title_logo.png", 12, 12, label="title_logo (CRAZY LEG 64)")
    place("icon.png", 390, 12, 88, 88, "icon.png")
    place("assets/sprites/ui/mom_surprised.png", 496, 16, 56, 56, "mom_ok")
    place("assets/sprites/ui/mom_mad.png", 564, 16, 56, 56, "mom_mad")
    place("assets/sprites/ui/mom_car.png", 632, 24, 64, 36, "car")
    place("assets/sprites/ui/grandma_icon.png", 496, 92, 40, 40, "grandma")
    place("assets/sprites/ui/mcd_icon.png", 554, 96, 32, 32, "mcd")
    place("assets/sprites/ui/house_icon.png", 604, 92, 40, 40, "house")

    tx = 12
    for name in [
        "wood_planks", "kitchen_tile", "carpet_play", "carpet_bed",
        "grass_64", "driveway_64", "wall_wallpaper", "wood_furniture", "table_runner",
    ]:
        place(f"assets/textures/{name}.png", tx, 152, 64, 64, name[:9])
        tx += 78

    tx = 12
    for name in ["rug_64", "glass_cracked", "tv_screen_0", "tv_screen_1", "tv_screen_2", "tv_screen_3", "parachute_tex"]:
        place(f"assets/textures/{name}.png", tx, 248, 84 if "rug" in name else 64, 64, name)
        tx += 98 if "rug" in name else 82

    place("assets/textures/soccer_tex.png", 12, 340, 96, 48, "soccer")
    place("assets/textures/basketball_tex.png", 126, 340, 96, 48, "bball")
    place("assets/textures/beach_ball_tex.png", 240, 340, 96, 48, "beach")
    place("assets/textures/cat_fur.png", 354, 340, 64, 48, "cat_fur")

    sheet.save(scratch_path)
    print(f"Saved preview sheet: {scratch_path}")


# ---------------- RETRO AUDIO SYNTHESIS ----------------

SR = 22050


def save_wav(rel_path: str, samples: list[float]):
    full = ROOT / rel_path
    ensure_dir(full.parent)
    with wave.open(str(full), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        buf = bytearray()
        for s in samples:
            val = max(-1.0, min(1.0, s))
            buf.extend(struct.pack("<h", int(val * 32767)))
        wf.writeframes(buf)


def sq(phase: float, duty=0.5) -> float:
    return 1.0 if (phase % 1.0) < duty else -1.0


def tri(phase: float) -> float:
    p = phase % 1.0
    return 4.0 * p - 1.0 if p < 0.5 else 3.0 - 4.0 * p


def make_audio():
    rng = random.Random(6464)

    # 1. Light kick
    n = int(SR * 0.14)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        ph += (320.0 * math.exp(-t * 14.0) + 75.0) / SR
        out.append((math.sin(ph * math.tau) * 0.65 + (rng.random() * 2 - 1) * 0.35 * math.exp(-t * 40)) * math.exp(-t * 28.0) * 0.8)
    save_wav("assets/audio/sfx_kick_light.wav", out)

    # 2. Heavy spring mega-kick
    n = int(SR * 0.32)
    out, ph1, ph2 = [], 0.0, 0.0
    for i in range(n):
        t = i / SR
        punch = math.sin(ph1 * math.tau) * math.exp(-t * 18.0)
        ph1 += (180.0 * math.exp(-t * 16.0) + 52.0) / SR
        ph2 += (220.0 + 170.0 * math.sin(t * 58.0) * math.exp(-t * 5.0)) / SR
        boing = tri(ph2) * 0.45 * math.exp(-t * 7.0)
        crunch = (rng.random() * 2 - 1) * 0.45 * math.exp(-t * 28.0)
        out.append((punch * 0.65 + boing + crunch) * 0.85)
    save_wav("assets/audio/sfx_kick_heavy.wav", out)

    # 3. Charge loop
    n = int(SR * 0.5)
    out = []
    for i in range(n):
        t = i / SR
        wobble = math.sin(t * 16.0 * math.tau) * 0.25 + 0.75
        out.append((sq(t * 140.0, 0.35) * 0.22 + tri(t * 280.0) * 0.25) * wobble * 0.45)
    save_wav("assets/audio/sfx_charge_loop.wav", out)

    # 4. Hop dash
    n = int(SR * 0.16)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        ph += (260.0 + t * 1800.0) / SR
        out.append((tri(ph) * 0.35 + (rng.random() * 2 - 1) * 0.4 * math.exp(-t * 18.0)) * math.exp(-t * 12.0))
    save_wav("assets/audio/sfx_dash.wav", out)

    # 5. Glass crack
    n = int(SR * 0.16)
    out = []
    for i in range(n):
        t = i / SR
        hp = (rng.random() * 2 - 1) * math.exp(-t * 36.0)
        ring = math.sin(t * 3400.0 * math.tau) * math.exp(-t * 24.0) * 0.4
        ring2 = math.sin(t * 4900.0 * math.tau) * math.exp(-t * 32.0) * 0.3
        out.append((hp * 0.5 + ring + ring2) * 0.75)
    save_wav("assets/audio/sfx_glass_crack.wav", out)

    # 6. Glass shatter
    n = int(SR * 0.48)
    out = []
    tinkles_f = [2800, 3450, 4120, 4780, 5600, 6200]
    for i in range(n):
        t = i / SR
        crash = (rng.random() * 2 - 1) * math.exp(-t * 12.0) * 0.55
        tk = sum(math.sin((t - idx * 0.025) * f * math.tau) * math.exp(-(t - idx * 0.025) * 18.0) * 0.14
                 for idx, f in enumerate(tinkles_f) if t >= idx * 0.025)
        out.append((crash + tk) * 0.9)
    save_wav("assets/audio/sfx_glass_shatter.wav", out)

    # 7. Bounce thump
    n = int(SR * 0.12)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        ph += (190.0 * math.exp(-t * 14.0) + 60.0) / SR
        out.append(math.sin(ph * math.tau) * math.exp(-t * 22.0) * 0.65)
    save_wav("assets/audio/sfx_bounce.wav", out)

    # 8. Pet comical boing
    n = int(SR * 0.30)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        ph += (340.0 + 380.0 * (1.0 - math.exp(-t * 10.0)) + math.sin(t * 50.0) * 65.0 * math.exp(-t * 4.0)) / SR
        out.append(tri(ph) * math.exp(-t * 7.0) * 0.68)
    save_wav("assets/audio/sfx_pet_boing.wav", out)

    # 9. Score pop chime
    n = int(SR * 0.22)
    out = [(sq(i / SR * (587.3 if i / SR < 0.08 else 880.0), 0.25) * 0.35 + tri(i / SR * (587.3 if i / SR < 0.08 else 880.0)) * 0.25) * math.exp(-(i / SR) * 11.0) for i in range(n)]
    save_wav("assets/audio/sfx_score_pop.wav", out)

    # 10. Timer tick
    n = int(SR * 0.09)
    save_wav("assets/audio/sfx_timer_tick.wav", [sq((i / SR) * 1046.5, 0.5) * math.exp(-(i / SR) * 40.0) * 0.45 for i in range(n)])

    # 11. Stage Win fanfare
    out = []
    for freq, dur in [(523.25, 0.11), (659.25, 0.11), (783.99, 0.11), (1046.5, 0.35)]:
        for i in range(int(SR * dur)):
            t = i / SR
            env = min(1.0, t * 80.0) * math.exp(-t * 3.8)
            out.append((sq(t * freq, 0.25) * 0.35 + tri(t * freq * 0.5) * 0.3 + math.sin(t * freq * 1.5 * math.tau) * 0.12) * env * 0.8)
    save_wav("assets/audio/sfx_win.wav", out)

    # 12. Lose stinger
    out = []
    for freq, dur in [(392.0, 0.18), (369.99, 0.18), (349.23, 0.18), (261.63, 0.48)]:
        for i in range(int(SR * dur)):
            t = i / SR
            vib = math.sin(t * 28.0) * 4.0 if dur > 0.3 else 0.0
            out.append((sq(t * (freq + vib), 0.45) * 0.4 + tri(t * freq * 0.5) * 0.25) * math.exp(-t * 2.8) * 0.72)
    save_wav("assets/audio/sfx_lose.wav", out)

    # 13. NEW: Portable phone classic 90s cordless ring!
    n = int(SR * 0.58)
    out = []
    for i in range(n):
        t = i / SR
        burst = 1.0 if (t < 0.22 or (0.30 <= t < 0.52)) else 0.0
        trill = 1280.0 if (int(t * 30) % 2 == 0) else 960.0
        out.append((sq(t * trill, 0.35) * 0.32 + math.sin(t * trill * math.tau) * 0.25) * burst * 0.65)
    save_wav("assets/audio/sfx_phone_ring.wav", out)

    # 14. NEW: Phone busy signal (too late — left Grandma's!)
    n = int(SR * 0.56)
    out = []
    for i in range(n):
        t = i / SR
        on = 1.0 if (int(t * 4) % 2 == 0) else 0.0
        s = (math.sin(t * 480.0 * math.tau) + math.sin(t * 620.0 * math.tau)) * 0.3
        out.append(s * on * 0.7)
    save_wav("assets/audio/sfx_phone_busy.wav", out)

    # 15. NEW: Mom agrees to McDonald's! (+1:00 joyful golden arpeggio!)
    out = []
    for freq, dur in [(523.25, 0.08), (659.25, 0.08), (783.99, 0.08), (1046.5, 0.12), (1318.5, 0.28)]:
        for i in range(int(SR * dur)):
            t = i / SR
            env = min(1.0, t * 90.0) * math.exp(-t * 4.5)
            out.append((tri(t * freq) * 0.45 + sq(t * freq, 0.25) * 0.3) * env * 0.8)
    save_wav("assets/audio/sfx_mcd_yes.wav", out)

    # 16. NEW: Mom says NO McDonald's! (-0:30 angry brass honk!)
    out = []
    for freq, dur in [(233.08, 0.18), (174.61, 0.38)]:
        for i in range(int(SR * dur)):
            t = i / SR
            env = min(1.0, t * 60.0) * math.exp(-t * 3.5)
            out.append((sq(t * freq, 0.48) * 0.4 + sq(t * freq * 1.01, 0.3) * 0.22) * env * 0.75)
    save_wav("assets/audio/sfx_mcd_no.wav", out)

    # 17. NEW: Kitten pop! (comical cork pop + adorable squeaky meow!)
    n = int(SR * 0.38)
    out, ph_pop, ph_mew = [], 0.0, 0.0
    for i in range(n):
        t = i / SR
        if t < 0.09:
            ph_pop += (280.0 + t * 4200.0) / SR
            out.append(math.sin(ph_pop * math.tau) * math.exp(-t * 16.0) * 0.85)
        else:
            mt = t - 0.09
            mf = 680.0 + 460.0 * math.sin(min(1.0, mt / 0.24) * math.pi)
            ph_mew += mf / SR
            env = min(1.0, mt * 35.0) * math.exp(-mt * 6.5)
            out.append((tri(ph_mew) * 0.55 + sq(ph_mew, 0.3) * 0.2) * env * 0.72)
    save_wav("assets/audio/sfx_kitten_pop.wav", out)

    # 18. NEW: Easter egg sparkle jingle!
    out = []
    for freq, dur in [(659.25, 0.07), (783.99, 0.07), (987.77, 0.07), (1318.51, 0.26)]:
        for i in range(int(SR * dur)):
            t = i / SR
            env = min(1.0, t * 90.0) * math.exp(-t * 5.2)
            out.append((math.sin(t * freq * math.tau) * 0.45 + sq(t * freq * 2.0, 0.15) * 0.18) * env * 0.75)
    save_wav("assets/audio/sfx_easter_egg.wav", out)

    # 19. Upbeat N64 funk-arcade loop ("House Blitz 64")
    bpm = 138.0
    step_s = 60.0 / bpm / 2.0
    total_steps = 64
    n_total = int(total_steps * step_s * SR)
    bgm = [0.0] * n_total

    def mhz(m):
        return 440.0 * (2.0 ** ((m - 69) / 12.0))

    bass_pat = [
        48, -1, 48, 55, 52, -1, 55, 57,
        53, -1, 53, 60, 57, -1, 55, 53,
        48, -1, 48, 55, 52, -1, 55, 58,
        55, -1, 53, 52, 50, -1, 55, -1,
    ] * 2
    lead_pat = [
        72, -1, 76, 79, 76, 72, 74, -1,
        77, -1, 76, 74, 72, -1, 67, -1,
        72, -1, 76, 79, 81, 79, 76, -1,
        79, 77, 76, 74, 72, -1, -1, -1,
        84, -1, 81, 79, 76, 79, 81, -1,
        77, -1, 81, 84, 83, -1, 79, -1,
        76, -1, 79, 84, 81, 79, 76, 74,
        72, -1, 74, 76, 79, -1, 72, -1,
    ]
    for i in range(n_total):
        t = i / SR
        step = int(t / step_s) % total_steps
        st = t - int(t / step_s) * step_s
        s = 0.0
        bn = bass_pat[step]
        if bn > 0:
            s += tri(t * mhz(bn)) * math.exp(-st * 7.2) * 0.28
        ln = lead_pat[step]
        if ln > 0:
            s += (sq(t * mhz(ln), 0.25) * 0.12 + math.sin(t * mhz(ln) * math.tau) * 0.08) * min(1.0, st * 90.0) * math.exp(-st * 5.8)
        if step % 4 == 0:
            s += math.sin(st * (120.0 * math.exp(-st * 28.0) + 46.0) * math.tau) * math.exp(-st * 18.0) * 0.24
        elif step % 4 == 2:
            s += (rng.random() * 2 - 1) * math.exp(-st * 26.0) * 0.12
        elif step % 2 == 1:
            s += (rng.random() * 2 - 1) * math.exp(-st * 45.0) * 0.05
        bgm[i] = max(-0.92, min(0.92, s))
    save_wav("assets/audio/bgm_house_blitz.wav", bgm)


def main():
    ensure_dir(TEX_DIR)
    ensure_dir(UI_DIR)
    ensure_dir(AUDIO_DIR)
    make_textures()
    make_ui_assets()
    make_app_icon()
    make_preview_sheet()
    make_audio()
    print("All Crazy Leg 64 textures, UI sprites, and audio generated successfully!")


if __name__ == "__main__":
    main()
