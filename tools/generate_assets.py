#!/usr/bin/env python3
"""
High-res Super Mario 64–inspired smooth painted texture, UI art, and retro PCM WAV
asset generator for Crazy Leg 64 (Godot 4 Rounded 3D).

Uses only Python standard library + Pillow (PIL).
"""

import math
import random
import struct
import wave
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "textures"
UI_DIR = ROOT / "assets" / "sprites" / "ui"
AUDIO_DIR = ROOT / "assets" / "audio"

OUTLINE = (24, 18, 44, 255)
OUTLINE_SOFT = (44, 34, 68, 255)
CLEAR = (0, 0, 0, 0)
WHITE = (252, 250, 245, 255)
CREAM = (246, 235, 208, 255)
GRAY_L = (204, 210, 224, 255)
GRAY_M = (138, 146, 166, 255)
GRAY_D = (74, 80, 98, 255)

RED_H = (255, 114, 108, 255)
RED_M = (228, 52, 56, 255)
RED_D = (158, 26, 40, 255)

BLUE_H = (134, 216, 255, 255)
BLUE_M = (44, 134, 228, 255)
BLUE_D = (26, 72, 162, 255)

TEAL_H = (108, 238, 218, 255)
TEAL_M = (38, 184, 176, 255)
TEAL_D = (22, 118, 128, 255)

GOLD_H = (255, 245, 148, 255)
GOLD_M = (248, 198, 42, 255)
GOLD_D = (196, 122, 24, 255)

ORANGE_H = (255, 184, 96, 255)
ORANGE_M = (238, 124, 42, 255)
ORANGE_D = (172, 74, 24, 255)

SKIN_H = (255, 226, 194, 255)
SKIN_M = (246, 196, 154, 255)
SKIN_D = (204, 142, 104, 255)

WOOD_H = (226, 168, 108, 255)
WOOD_M = (182, 118, 66, 255)
WOOD_D = (126, 74, 38, 255)
WOOD_DD = (84, 48, 24, 255)

GREEN_H = (148, 232, 106, 255)
GREEN_M = (86, 184, 68, 255)
GREEN_D = (48, 132, 46, 255)

PINK_H = (255, 176, 212, 255)
PINK_M = (234, 106, 162, 255)

LILAC_H = (228, 200, 246, 255)
LILAC_M = (178, 136, 208, 255)
LILAC_D = (122, 82, 156, 255)

BROWN_M = (132, 86, 52, 255)
BROWN_D = (84, 52, 32, 255)


def ensure_dir(p: Path) -> None:
    p.mkdir(parents=True, exist_ok=True)


def save_img(img: Image.Image, rel_path: str) -> Image.Image:
    full = ROOT / rel_path
    ensure_dir(full.parent)
    img.save(full)
    return img


def get_font(size: int):
    for fp in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    ):
        if Path(fp).exists():
            return ImageFont.truetype(fp, size)
    return ImageFont.load_default()


# ---------------- HIGH-RES SMOOTH SM64-STYLE 3D TEXTURES ----------------

def make_textures():
    rng = random.Random(6464)

    # 1. Warm painted hardwood planks (256x256 seamless)
    im = Image.new("RGBA", (256, 256), WOOD_M)
    d = ImageDraw.Draw(im)
    plank_shades = [(214, 158, 102), (198, 142, 88), (222, 168, 112), (190, 134, 82)]
    for row in range(4):
        y0 = row * 64
        c = plank_shades[row]
        for py in range(64):
            t = py / 63.0
            shade = 1.08 - 0.14 * t + 0.04 * math.sin(t * math.pi)
            rc = (min(255, int(c[0] * shade)), min(255, int(c[1] * shade)), min(255, int(c[2] * shade)), 255)
            d.line([0, y0 + py, 255, y0 + py], fill=rc)
        # Soft wavy painted grain
        for g in range(5):
            base_y = y0 + 8 + g * 11
            phase = rng.random() * math.tau
            pts = [(x, base_y + math.sin(x / 256.0 * math.tau * 2 + phase) * 2.5) for x in range(0, 257, 8)]
            d.line(pts, fill=(max(0, c[0] - 24), max(0, c[1] - 20), max(0, c[2] - 16), 110), width=2)
        # Subtle bevel seams + end joint + brass nail dots
        d.line([0, y0, 255, y0], fill=WOOD_H, width=2)
        d.line([0, y0 + 62, 255, y0 + 62], fill=WOOD_D, width=3)
        jx = (row * 91 + 36) % 256
        d.line([jx, y0, jx, y0 + 63], fill=WOOD_D, width=3)
        d.line([jx + 2, y0, jx + 2, y0 + 63], fill=WOOD_H, width=1)
        for nx in (jx - 10, jx + 12):
            for ny in (y0 + 18, y0 + 46):
                d.ellipse([(nx % 256) - 2, ny - 2, (nx % 256) + 2, ny + 2], fill=WOOD_DD)
    save_img(im, "assets/textures/wood_planks.png")

    # 2. Glossy beveled kitchen checkerboard tiles (256x256 seamless)
    im = Image.new("RGBA", (256, 256), CREAM)
    d = ImageDraw.Draw(im)
    for ty in range(2):
        for tx in range(2):
            is_light = (tx + ty) % 2 == 0
            base = (248, 238, 214) if is_light else (106, 200, 210)
            hi = (255, 253, 246) if is_light else (164, 234, 242)
            lo = (204, 188, 160) if is_light else (64, 146, 162)
            x0, y0 = tx * 128, ty * 128
            d.rectangle([x0, y0, x0 + 127, y0 + 127], fill=base + (255,))
            # Soft inner pillow highlight
            d.rounded_rectangle([x0 + 6, y0 + 6, x0 + 121, y0 + 121], radius=14, fill=hi + (255,))
            d.rounded_rectangle([x0 + 11, y0 + 11, x0 + 118, y0 + 118], radius=11, fill=base + (255,))
            # Glossy diagonal sheen
            d.polygon([(x0 + 18, y0 + 18), (x0 + 70, y0 + 18), (x0 + 18, y0 + 70)], fill=(255, 255, 255, 85))
            # Soft grout border
            d.rectangle([x0, y0, x0 + 127, y0 + 127], outline=lo + (255,), width=4)
            # Decorative rounded diamond accent
            d.polygon([(x0 + 64, y0 + 48), (x0 + 80, y0 + 64), (x0 + 64, y0 + 80), (x0 + 48, y0 + 64)], fill=hi + (180,))
    save_img(im.filter(ImageFilter.SMOOTH), "assets/textures/kitchen_tile.png")

    # 3. Playroom plush sky-blue carpet (256x256 smooth tufted texture)
    im = Image.new("RGBA", (256, 256), (92, 164, 222, 255))
    d = ImageDraw.Draw(im)
    for _ in range(950):
        px, py = rng.randrange(256), rng.randrange(256)
        r = rng.randint(2, 6)
        col = (128, 194, 242, 120) if rng.random() > 0.48 else (68, 134, 190, 120)
        d.ellipse([px - r, py - r, px + r, py + r], fill=col)
    # Subtle soft pastel playroom stars
    for sx, sy in [(56, 60), (186, 92), (112, 184), (212, 214)]:
        d.ellipse([sx - 9, sy - 9, sx + 9, sy + 9], fill=(168, 222, 255, 95))
    save_img(im.filter(ImageFilter.GaussianBlur(radius=0.8)), "assets/textures/carpet_play.png")

    # 4. Bedroom soft lavender plush carpet (256x256)
    im = Image.new("RGBA", (256, 256), (188, 146, 204, 255))
    d = ImageDraw.Draw(im)
    for _ in range(950):
        px, py = rng.randrange(256), rng.randrange(256)
        r = rng.randint(2, 6)
        col = (218, 182, 232, 120) if rng.random() > 0.48 else (154, 112, 174, 120)
        d.ellipse([px - r, py - r, px + r, py + r], fill=col)
    save_img(im.filter(ImageFilter.GaussianBlur(radius=0.8)), "assets/textures/carpet_bed.png")

    # 5. Vibrant Super Mario 64 sunlit lawn grass (256x256 seamless)
    im = Image.new("RGBA", (256, 256), GREEN_M)
    d = ImageDraw.Draw(im)
    for _ in range(580):
        px, py = rng.randrange(256), rng.randrange(256)
        r = rng.randint(4, 14)
        col = (116, 208, 86, 110) if rng.random() > 0.5 else (62, 152, 54, 100)
        d.ellipse([px - r, py - r, px + r, py + r], fill=col)
    im = im.filter(ImageFilter.GaussianBlur(radius=1.2))
    d = ImageDraw.Draw(im)
    for _ in range(42):
        bx, by = rng.randrange(12, 244), rng.randrange(12, 244)
        d.line([bx, by, bx - 4, by - 12], fill=(154, 236, 108, 190), width=2)
        d.line([bx + 4, by, bx + 9, by - 10], fill=(56, 142, 48, 180), width=2)
    for fx, fy, fcol in [(54, 66, GOLD_H), (192, 174, WHITE), (108, 212, GOLD_H), (178, 52, WHITE)]:
        for a_i in range(5):
            a = a_i * math.tau / 5.0
            d.ellipse([fx + math.cos(a) * 5 - 3, fy + math.sin(a) * 5 - 3, fx + math.cos(a) * 5 + 3, fy + math.sin(a) * 5 + 3], fill=fcol)
        d.ellipse([fx - 3, fy - 3, fx + 3, fy + 3], fill=ORANGE_H)
    save_img(im, "assets/textures/grass_64.png")

    # 6. Smooth brushed concrete driveway (256x256 seamless)
    im = Image.new("RGBA", (256, 256), (198, 204, 214, 255))
    d = ImageDraw.Draw(im)
    for _ in range(700):
        px, py = rng.randrange(256), rng.randrange(256)
        r = rng.randint(1, 5)
        col = (218, 224, 232, 90) if rng.random() > 0.5 else (162, 170, 182, 90)
        d.ellipse([px - r, py - r, px + r, py + r], fill=col)
    im = im.filter(ImageFilter.GaussianBlur(radius=0.7))
    d = ImageDraw.Draw(im)
    d.line([0, 252, 255, 252], fill=GRAY_M, width=4)
    d.line([252, 0, 252, 255], fill=GRAY_M, width=3)
    save_img(im, "assets/textures/driveway_64.png")

    # 7. Cozy striped wallpaper + smooth wood wainscoting (256x256)
    im = Image.new("RGBA", (256, 256), (246, 234, 204, 255))
    d = ImageDraw.Draw(im)
    for x in range(0, 256, 32):
        d.rectangle([x, 0, x + 15, 192], fill=(232, 216, 182, 255))
    # Subtle soft crown molding
    d.rectangle([0, 0, 255, 22], fill=(252, 246, 230, 255))
    d.line([0, 22, 255, 22], fill=WOOD_M, width=4)
    d.line([0, 26, 255, 26], fill=(160, 118, 72, 90), width=4)
    # Wood wainscoting baseboard + recessed rounded panels
    d.rectangle([0, 192, 255, 255], fill=WOOD_M)
    d.line([0, 192, 255, 192], fill=WOOD_H, width=6)
    for px in (14, 142):
        d.rounded_rectangle([px, 206, px + 100, 242], radius=8, fill=(162, 102, 54, 255), outline=WOOD_D, width=3)
    d.rectangle([0, 246, 255, 255], fill=WOOD_DD)
    save_img(im, "assets/textures/wall_wallpaper.png")

    # 8. Plush patterned living room rug (512x384 smooth!)
    im = Image.new("RGBA", (512, 384), (190, 48, 64, 255))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([18, 18, 493, 365], radius=22, outline=GOLD_M, width=14)
    d.rounded_rectangle([38, 38, 473, 345], radius=16, fill=(152, 36, 54, 255))
    d.rounded_rectangle([54, 54, 457, 329], radius=12, outline=CREAM, width=6)
    d.polygon([(256, 86), (392, 192), (256, 298), (120, 192)], fill=GOLD_M)
    d.polygon([(256, 118), (344, 192), (256, 266), (168, 192)], fill=(218, 68, 82, 255))
    d.ellipse([212, 152, 300, 232], fill=CREAM)
    for y in range(20, 364, 22):
        d.rounded_rectangle([2, y, 16, y + 10], radius=4, fill=CREAM)
        d.rounded_rectangle([496, y, 510, y + 10], radius=4, fill=CREAM)
    save_img(im.filter(ImageFilter.SMOOTH), "assets/textures/rug_64.png")

    # 9. Smooth glossy wood furniture grain (256x256)
    im = Image.new("RGBA", (256, 256), WOOD_H)
    d = ImageDraw.Draw(im)
    for y in range(256):
        wave_s = 0.045 * math.sin(y / 256.0 * math.tau * 5.0)
        rc = (
            min(255, int(218 * (1.0 + wave_s))),
            min(255, int(156 * (1.0 + wave_s))),
            min(255, int(94 * (1.0 + wave_s))),
            255,
        )
        d.line([0, y, 255, y], fill=rc)
    for g in range(16):
        by = g * 16 + rng.randint(0, 6)
        pts = [(x, by + math.sin(x / 256.0 * math.tau * 2 + g) * 4.0) for x in range(0, 257, 8)]
        d.line(pts, fill=(138, 86, 44, 95), width=3)
    save_img(im.filter(ImageFilter.GaussianBlur(radius=0.6)), "assets/textures/wood_furniture.png")

    # 10. Soft woven checkered table runner (256x256)
    im = Image.new("RGBA", (256, 256), CREAM)
    d = ImageDraw.Draw(im)
    for ty in range(8):
        for tx in range(8):
            if (tx + ty) % 2 == 0:
                d.rectangle([tx * 32, ty * 32, tx * 32 + 31, ty * 32 + 31], fill=RED_M)
    save_img(im.filter(ImageFilter.SMOOTH), "assets/textures/table_runner.png")

    # 11. Smooth soccer ball wrap (256x128)
    im = Image.new("RGBA", (256, 128), WHITE)
    d = ImageDraw.Draw(im)
    centers = [(32, 32), (96, 64), (160, 32), (224, 64), (64, 102), (192, 102)]
    for cx, cy in centers:
        pts = [(cx + math.cos(a * math.tau / 5 - math.pi / 2) * 20, cy + math.sin(a * math.tau / 5 - math.pi / 2) * 20) for a in range(5)]
        d.polygon(pts, fill=OUTLINE_SOFT)
        d.line([cx, cy, cx, max(0, cy - 28)], fill=GRAY_L, width=3)
    save_img(im, "assets/textures/soccer_tex.png")

    # 12. Smooth pebbled basketball wrap (256x128)
    im = Image.new("RGBA", (256, 128), ORANGE_M)
    d = ImageDraw.Draw(im)
    for _ in range(900):
        px, py = rng.randrange(256), rng.randrange(128)
        d.ellipse([px - 1, py - 1, px + 1, py + 1], fill=ORANGE_D)
    d.line([0, 64, 255, 64], fill=OUTLINE, width=6)
    for x in (64, 128, 192):
        d.line([x, 0, x, 127], fill=OUTLINE, width=6)
    d.arc([-32, 16, 96, 112], start=280, end=80, fill=OUTLINE, width=6)
    d.arc([160, 16, 288, 112], start=100, end=260, fill=OUTLINE, width=6)
    save_img(im, "assets/textures/basketball_tex.png")

    # 13. Glossy beach ball stripes (256x128)
    im = Image.new("RGBA", (256, 128), WHITE)
    d = ImageDraw.Draw(im)
    cols = [RED_M, WHITE, BLUE_M, WHITE, GOLD_M, WHITE, GREEN_M, WHITE]
    for i, c in enumerate(cols):
        d.rectangle([i * 32, 0, i * 32 + 31, 127], fill=c)
    save_img(im, "assets/textures/beach_ball_tex.png")

    # 14. Soft fluffy tabby cat fur (256x256)
    im = Image.new("RGBA", (256, 256), ORANGE_M)
    d = ImageDraw.Draw(im)
    for y in range(12, 256, 36):
        pts = [(x, y + math.sin(x / 256.0 * math.tau * 3) * 5) for x in range(0, 257, 8)]
        d.line(pts, fill=ORANGE_D, width=14)
    im = im.filter(ImageFilter.GaussianBlur(radius=3.0))
    save_img(im, "assets/textures/cat_fur.png")

    # 15. Smooth striped safety parachute canopy (256x256)
    im = Image.new("RGBA", (256, 256), WHITE)
    d = ImageDraw.Draw(im)
    cols = [RED_M, WHITE, GOLD_M, WHITE]
    for i in range(8):
        d.rectangle([i * 32, 0, i * 32 + 31, 255], fill=cols[i % 4])
    save_img(im, "assets/textures/parachute_tex.png")

    # 16. Glossy spiderweb cracked glass (256x256)
    im = Image.new("RGBA", (256, 256), (170, 228, 255, 118))
    d = ImageDraw.Draw(im)
    d.polygon([(0, 0), (112, 0), (0, 112)], fill=(255, 255, 255, 120))
    cx, cy = 132, 120
    for ang_d, rad in [(20, 124), (72, 112), (128, 134), (192, 108), (242, 126), (308, 116)]:
        a = math.radians(ang_d)
        mx = cx + math.cos(a) * rad * 0.55
        my = cy + math.sin(a) * rad * 0.55
        ex = cx + math.cos(a + 0.12) * rad
        ey = cy + math.sin(a + 0.12) * rad
        d.line([cx, cy, mx, my, ex, ey], fill=WHITE, width=5)
    d.ellipse([cx - 32, cy - 32, cx + 32, cy + 32], outline=(240, 252, 255, 235), width=3)
    d.ellipse([cx - 64, cy - 64, cx + 64, cy + 64], outline=(220, 244, 255, 200), width=3)
    save_img(im, "assets/textures/glass_cracked.png")

    # 17. Crisp high-res TV channel screens (256x256 x 4 channels!)
    im = Image.new("RGBA", (256, 256), BLUE_M)
    d = ImageDraw.Draw(im)
    for y in range(0, 256, 8):
        d.line([0, y, 255, y], fill=BLUE_D, width=2)
    d.rounded_rectangle([22, 34, 146, 56], radius=10, fill=BLUE_H)
    d.rounded_rectangle([22, 68, 96, 82], radius=7, fill=WHITE)
    d.text((46, 128), "CH 01", fill=WHITE, font=get_font(48))
    save_img(im, "assets/textures/tv_screen_0.png")

    im = Image.new("RGBA", (256, 256), WHITE)
    d = ImageDraw.Draw(im)
    bars = [WHITE, GOLD_M, TEAL_H, GREEN_H, PINK_M, RED_M, BLUE_M]
    bw = 256 // len(bars) + 1
    for i, c in enumerate(bars):
        d.rectangle([i * bw, 0, i * bw + bw, 186], fill=c)
    d.rectangle([0, 186, 255, 255], fill=OUTLINE)
    d.text((28, 198), "NO SIG", fill=GOLD_H, font=get_font(48))
    save_img(im, "assets/textures/tv_screen_1.png")

    im = Image.new("RGBA", (256, 256), (24, 52, 34, 255))
    d = ImageDraw.Draw(im)
    for y in range(0, 256, 8):
        d.line([0, y, 255, y], fill=(14, 34, 20, 255), width=2)
    d.rounded_rectangle([16, 16, 239, 239], radius=16, outline=GREEN_H, width=6)
    d.ellipse([178, 36, 214, 72], fill=RED_M)
    d.text((32, 34), "REC", fill=RED_H, font=get_font(38))
    d.text((30, 108), "MOM-", fill=GREEN_H, font=get_font(54))
    d.text((42, 166), "CAM!", fill=GREEN_H, font=get_font(54))
    save_img(im, "assets/textures/tv_screen_2.png")

    im = Image.new("RGBA", (256, 256), (86, 24, 140, 255))
    d = ImageDraw.Draw(im)
    for r in (112, 82, 52):
        d.ellipse([128 - r, 128 - r, 128 + r, 128 + r], outline=GOLD_M if r == 82 else PINK_H, width=6)
    d.text((54, 58), "64!", fill=GOLD_H, font=get_font(88))
    d.text((36, 174), "BLAST", fill=WHITE, font=get_font(50))
    save_img(im, "assets/textures/tv_screen_3.png")


# ---------------- HIGH-RES ROUNDED UI ASSETS & ICON ----------------

def draw_smooth_sneaker(d: ImageDraw.ImageDraw, cx: float, cy: float, scale: float = 1.0):
    s = scale
    # Plump rounded Mario-64 style sneaker!
    d.rounded_rectangle([cx - 18 * s, cy - 10 * s, cx + 14 * s, cy + 12 * s], radius=8 * s, fill=RED_M, outline=OUTLINE, width=max(1, int(2 * s)))
    d.rounded_rectangle([cx - 14 * s, cy - 8 * s, cx + 6 * s, cy - 1 * s], radius=4 * s, fill=RED_H)
    d.ellipse([cx + 2 * s, cy - 8 * s, cx + 26 * s, cy + 12 * s], fill=WHITE, outline=OUTLINE, width=max(1, int(2 * s)))
    d.rounded_rectangle([cx - 18 * s, cy + 6 * s, cx + 24 * s, cy + 15 * s], radius=4 * s, fill=CREAM, outline=OUTLINE, width=max(1, int(1.5 * s)))
    d.line([cx - 16 * s, cy + 13 * s, cx + 22 * s, cy + 13 * s], fill=GOLD_M, width=max(1, int(2 * s)))


def draw_mom_portrait(mad: bool) -> Image.Image:
    # Supersampled 2x -> downsampled smoothly with LANCZOS for silky curves!
    S = 224
    im = Image.new("RGBA", (S, S), CLEAR)
    d = ImageDraw.Draw(im)
    bg = (218, 56, 62, 255) if mad else (70, 178, 232, 255)
    bg_hi = (246, 114, 106, 255) if mad else (142, 222, 252, 255)
    d.ellipse([8, 8, S - 9, S - 9], fill=bg, outline=OUTLINE, width=10)
    d.pieslice([20, 20, S - 21, S - 21], start=180, end=360, fill=bg_hi)
    d.ellipse([16, 16, S - 17, S - 17], outline=GOLD_M, width=9)

    d.pieslice([36, 128, S - 37, S + 44], start=180, end=360, fill=PINK_M if not mad else RED_D, outline=OUTLINE, width=6)
    d.polygon([(92, 144), (132, 144), (112, 194)], fill=WHITE)

    d.ellipse([44, 34, 180, 144], fill=BROWN_M, outline=OUTLINE, width=6)
    d.ellipse([34, 62, 72, 118], fill=BROWN_D, outline=OUTLINE, width=5)
    d.ellipse([152, 62, 190, 118], fill=BROWN_D, outline=OUTLINE, width=5)
    # Curlers
    d.rounded_rectangle([54, 30, 82, 56], radius=10, fill=PINK_H, outline=OUTLINE, width=4)
    d.rounded_rectangle([142, 30, 170, 56], radius=10, fill=TEAL_H, outline=OUTLINE, width=4)
    d.rounded_rectangle([94, 22, 130, 48], radius=10, fill=GOLD_H, outline=OUTLINE, width=4)

    d.ellipse([64, 58, 160, 154], fill=SKIN_M, outline=OUTLINE, width=6)
    d.ellipse([72, 64, 146, 128], fill=SKIN_H)
    if mad:
        d.line([76, 84, 102, 98], fill=OUTLINE, width=8)
        d.line([148, 84, 122, 98], fill=OUTLINE, width=8)
        d.ellipse([86, 100, 100, 114], fill=OUTLINE)
        d.ellipse([124, 100, 138, 114], fill=OUTLINE)
        d.ellipse([88, 120, 136, 148], fill=RED_D, outline=OUTLINE, width=5)
        d.rounded_rectangle([98, 123, 126, 133], radius=4, fill=WHITE)
        d.line([156, 56, 174, 74], fill=RED_H, width=7)
        d.line([174, 56, 156, 74], fill=RED_H, width=7)
    else:
        d.arc([78, 76, 104, 96], start=190, end=350, fill=OUTLINE, width=6)
        d.arc([120, 76, 146, 96], start=190, end=350, fill=OUTLINE, width=6)
        d.ellipse([82, 92, 102, 116], fill=WHITE, outline=OUTLINE, width=4)
        d.ellipse([122, 92, 142, 116], fill=WHITE, outline=OUTLINE, width=4)
        d.ellipse([89, 100, 97, 108], fill=OUTLINE)
        d.ellipse([129, 100, 137, 108], fill=OUTLINE)
        d.ellipse([96, 122, 128, 144], fill=PINK_M, outline=OUTLINE, width=4)
        d.ellipse([70, 112, 86, 124], fill=(255, 138, 142, 170))
        d.ellipse([138, 112, 154, 124], fill=(255, 138, 142, 170))
        d.line([172, 36, 196, 36], fill=GOLD_H, width=6)
        d.line([184, 24, 184, 48], fill=GOLD_H, width=6)
    d.ellipse([58, 110, 68, 120], fill=WHITE, outline=OUTLINE, width=2)
    d.ellipse([156, 110, 166, 120], fill=WHITE, outline=OUTLINE, width=2)
    return im.resize((112, 112), Image.LANCZOS)


def make_ui_assets():
    # Smooth high-res CRAZY LEG 64 Logo (560x148)
    S = 2
    W, H = 560 * S, 148 * S
    im = Image.new("RGBA", (W, H), CLEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([14 * S, 18 * S, 544 * S, 126 * S], radius=24 * S, fill=OUTLINE)
    d.rounded_rectangle([20 * S, 24 * S, 538 * S, 120 * S], radius=20 * S, fill=BLUE_D)
    d.rounded_rectangle([26 * S, 30 * S, 532 * S, 114 * S], radius=16 * S, fill=TEAL_M)
    for sx in (56, 116, 316, 378):
        d.polygon([
            (sx * S, 112 * S),
            ((sx + 28) * S, 32 * S),
            ((sx + 48) * S, 32 * S),
            ((sx + 20) * S, 112 * S),
        ], fill=TEAL_H)

    font_big = get_font(56 * S)
    font_64 = get_font(54 * S)
    font_sub = get_font(18 * S)

    txt = Image.new("RGBA", (W, H), CLEAR)
    td = ImageDraw.Draw(txt)
    text = "CRAZY LEG"
    tx, ty = 38 * S, 28 * S
    for off in range(8, 0, -1):
        td.text((tx + off * S, ty + off * S), text, font=font_big, fill=OUTLINE)
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            td.text((tx + dx * S // 2, ty + dy * S // 2), text, font=font_big, fill=OUTLINE)
    td.text((tx, ty), text, font=font_big, fill=GOLD_M)
    hi = Image.new("RGBA", (W, H), CLEAR)
    ImageDraw.Draw(hi).text((tx, ty), text, font=font_big, fill=GOLD_H)
    ha, ta = hi.load(), txt.load()
    for y in range(ty, ty + 34 * S):
        for x in range(420 * S):
            if ha[x, y][3] > 180:
                ta[x, y] = WHITE if y < ty + 14 * S else GOLD_H
    im.alpha_composite(txt)

    # Colorful smooth rounded "64" block emblem cleanly clear of G!
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([424 * S, 20 * S, 534 * S, 106 * S], radius=16 * S, fill=OUTLINE)
    inner_box = Image.new("RGBA", (98 * S, 74 * S), CLEAR)
    ibd = ImageDraw.Draw(inner_box)
    ibd.rectangle([0, 0, 49 * S, 37 * S], fill=RED_M)
    ibd.rectangle([49 * S, 0, 98 * S, 37 * S], fill=BLUE_M)
    ibd.rectangle([0, 37 * S, 49 * S, 74 * S], fill=(48, 182, 74, 255))
    ibd.rectangle([49 * S, 37 * S, 98 * S, 74 * S], fill=GOLD_M)
    mask = Image.new("L", (98 * S, 74 * S), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 98 * S - 1, 74 * S - 1], radius=12 * S, fill=255)
    im.paste(inner_box, (430 * S, 26 * S), mask)
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            d.text((442 * S + dx * S // 2, 27 * S + dy * S // 2), "64", font=font_64, fill=OUTLINE)
    d.text((442 * S, 27 * S), "64", font=font_64, fill=WHITE)

    # Subtitle pill
    d.rounded_rectangle([72 * S, 98 * S, 434 * S, 134 * S], radius=14 * S, fill=RED_M, outline=OUTLINE, width=4 * S)
    sub_text = "HOUSE-CLEANING BLITZ 3D!"
    sb = d.textbbox((0, 0), sub_text, font=font_sub)
    sw = sb[2] - sb[0]
    d.text((72 * S + (362 * S - sw) // 2, 105 * S), sub_text, font=font_sub, fill=WHITE)
    draw_smooth_sneaker(d, 482 * S, 114 * S, scale=1.35 * S)
    save_img(im.resize((560, 148), Image.LANCZOS), "assets/sprites/ui/title_logo.png")

    # Smooth Mom minivan (64x36)
    im = Image.new("RGBA", (128, 72), CLEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([8, 12, 114, 52], radius=14, fill=RED_M, outline=OUTLINE, width=5)
    d.rounded_rectangle([16, 16, 94, 28], radius=6, fill=RED_H)
    d.rounded_rectangle([20, 24, 46, 38], radius=4, fill=BLUE_H, outline=OUTLINE, width=3)
    d.rounded_rectangle([52, 24, 78, 38], radius=4, fill=BLUE_H, outline=OUTLINE, width=3)
    d.polygon([(84, 24), (106, 38), (84, 38)], fill=BLUE_H)
    d.ellipse([108, 38, 118, 48], fill=GOLD_H, outline=OUTLINE, width=2)
    d.rounded_rectangle([4, 48, 122, 56], radius=4, fill=GRAY_L, outline=OUTLINE, width=3)
    for wx in (32, 92):
        d.ellipse([wx - 12, 44, wx + 12, 68], fill=OUTLINE)
        d.ellipse([wx - 5, 51, wx + 5, 61], fill=GRAY_L)
    save_img(im.resize((64, 36), Image.LANCZOS), "assets/sprites/ui/mom_car.png")

    save_img(draw_mom_portrait(False), "assets/sprites/ui/mom_surprised.png")
    save_img(draw_mom_portrait(True), "assets/sprites/ui/mom_mad.png")

    # Smooth Grandma Cottage (40x40)
    im = Image.new("RGBA", (80, 80), CLEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([52, 12, 64, 34], radius=3, fill=RED_D, outline=OUTLINE, width=3)
    d.polygon([(6, 36), (40, 8), (74, 36)], fill=LILAC_M, outline=OUTLINE, width=4)
    d.rounded_rectangle([14, 34, 66, 72], radius=5, fill=CREAM, outline=OUTLINE, width=4)
    d.rounded_rectangle([32, 46, 48, 72], radius=4, fill=WOOD_M, outline=OUTLINE, width=3)
    d.rounded_rectangle([20, 44, 28, 54], radius=2, fill=GOLD_H, outline=OUTLINE, width=2)
    d.rounded_rectangle([52, 44, 60, 54], radius=2, fill=GOLD_H, outline=OUTLINE, width=2)
    save_img(im.resize((40, 40), Image.LANCZOS), "assets/sprites/ui/grandma_icon.png")

    # Smooth McDonald's sign (32x32)
    im = Image.new("RGBA", (64, 64), CLEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([6, 6, 57, 57], radius=10, fill=RED_M, outline=OUTLINE, width=4)
    d.arc([12, 18, 34, 62], start=180, end=360, fill=GOLD_H, width=6)
    d.arc([30, 18, 52, 62], start=180, end=360, fill=GOLD_H, width=6)
    save_img(im.resize((32, 32), Image.LANCZOS), "assets/sprites/ui/mcd_icon.png")

    # Smooth Home House (40x40)
    im = Image.new("RGBA", (80, 80), CLEAR)
    d = ImageDraw.Draw(im)
    d.polygon([(6, 36), (40, 8), (74, 36)], fill=RED_M, outline=OUTLINE, width=4)
    d.rounded_rectangle([14, 34, 66, 72], radius=5, fill=CREAM, outline=OUTLINE, width=4)
    d.rounded_rectangle([32, 46, 48, 72], radius=4, fill=WOOD_M, outline=OUTLINE, width=3)
    d.rounded_rectangle([20, 44, 28, 54], radius=2, fill=BLUE_H, outline=OUTLINE, width=2)
    d.rounded_rectangle([52, 44, 60, 54], radius=2, fill=BLUE_H, outline=OUTLINE, width=2)
    save_img(im.resize((40, 40), Image.LANCZOS), "assets/sprites/ui/house_icon.png")


def make_app_icon():
    S = 512
    im = Image.new("RGBA", (S, S), CLEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([16, 16, S - 17, S - 17], radius=96, fill=TEAL_M, outline=OUTLINE, width=22)
    d.rounded_rectangle([46, 46, S - 47, S - 47], radius=72, fill=BLUE_D)
    d.pieslice([46, 204, S - 47, S + 68], start=180, end=360, fill=TEAL_H)
    draw_smooth_sneaker(d, 224, 320, scale=7.6)
    d.rounded_rectangle([244, 48, 466, 214], radius=36, fill=RED_M, outline=OUTLINE, width=16)
    f = get_font(126)
    d.text((272, 54), "64", font=f, fill=GOLD_H)
    save_img(im.resize((256, 256), Image.LANCZOS), "icon.png")


def make_preview_sheet():
    scratch_path = Path(
        "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/"
        "72cfcdea-779f-4b1e-b56a-e4f88db133f8/scratch/assets_64_preview.png"
    )
    ensure_dir(scratch_path.parent)
    sheet = Image.new("RGBA", (880, 460), (48, 56, 74, 255))
    d = ImageDraw.Draw(sheet)

    def place(rel, x, y, w=None, h=None, label=""):
        p = ROOT / rel
        if not p.exists():
            return
        sp = Image.open(p).convert("RGBA")
        if w and h:
            sp = sp.resize((w, h), Image.LANCZOS)
        sheet.alpha_composite(sp, (x, y))
        if label:
            d.text((x, y + sp.height + 2), label, fill=WHITE)

    place("assets/sprites/ui/title_logo.png", 12, 10, 448, 118, "title_logo")
    place("icon.png", 476, 12, 104, 104, "icon.png")
    place("assets/sprites/ui/mom_surprised.png", 596, 14, 72, 72, "mom_ok")
    place("assets/sprites/ui/mom_mad.png", 680, 14, 72, 72, "mom_mad")
    place("assets/sprites/ui/mom_car.png", 764, 30, 96, 54, "car")
    place("assets/sprites/ui/grandma_icon.png", 596, 102, 40, 40, "grandma")
    place("assets/sprites/ui/mcd_icon.png", 662, 106, 32, 32, "mcd")
    place("assets/sprites/ui/house_icon.png", 718, 102, 40, 40, "house")

    tx = 12
    for name in [
        "wood_planks", "kitchen_tile", "carpet_play", "carpet_bed",
        "grass_64", "driveway_64", "wall_wallpaper", "wood_furniture", "table_runner",
    ]:
        place(f"assets/textures/{name}.png", tx, 166, 80, 80, name[:10])
        tx += 94

    tx = 12
    for name in ["rug_64", "glass_cracked", "tv_screen_0", "tv_screen_1", "tv_screen_2", "tv_screen_3", "parachute_tex"]:
        place(f"assets/textures/{name}.png", tx, 272, 112 if "rug" in name else 80, 80, name)
        tx += 126 if "rug" in name else 96

    place("assets/textures/soccer_tex.png", 12, 382, 128, 64, "soccer")
    place("assets/textures/basketball_tex.png", 156, 382, 128, 64, "bball")
    place("assets/textures/beach_ball_tex.png", 300, 382, 128, 64, "beach")
    place("assets/textures/cat_fur.png", 444, 382, 80, 64, "cat_fur")

    sheet.save(scratch_path)
    print(f"Saved preview sheet: {scratch_path}")


def main():
    ensure_dir(TEX_DIR)
    ensure_dir(UI_DIR)
    ensure_dir(AUDIO_DIR)
    make_textures()
    make_ui_assets()
    make_app_icon()
    make_preview_sheet()
    print("All smooth high-res Crazy Leg 64 textures & UI generated (existing WAV audio preserved)!")


if __name__ == "__main__":
    main()
