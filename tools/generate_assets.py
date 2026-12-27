#!/usr/bin/env python3
"""
Procedural 32-bit pixel art (GBA / Sega Saturn style) and retro PCM WAV
asset generator for Crazy Leg (Godot 4).

Uses only Python standard library + Pillow (PIL).
"""

import math
import os
import random
import struct
import sys
import wave
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SPRITES_DIR = ROOT / "assets" / "sprites"
AUDIO_DIR = ROOT / "assets" / "audio"

# Signature 32-bit dark-indigo outline (richer than flat black)
OUTLINE = (28, 22, 48, 255)
OUTLINE_SOFT = (44, 34, 68, 255)
CLEAR = (0, 0, 0, 0)
WHITE = (252, 250, 245, 255)
CREAM = (242, 232, 206, 255)
GRAY_L = (196, 202, 214, 255)
GRAY_M = (132, 139, 158, 255)
GRAY_D = (74, 80, 98, 255)

RED_H = (255, 108, 104, 255)
RED_M = (228, 56, 60, 255)
RED_D = (158, 28, 42, 255)

BLUE_H = (128, 212, 255, 255)
BLUE_M = (52, 138, 226, 255)
BLUE_D = (32, 76, 158, 255)

TEAL_H = (104, 234, 214, 255)
TEAL_M = (38, 182, 174, 255)
TEAL_D = (22, 118, 126, 255)

GOLD_H = (255, 242, 140, 255)
GOLD_M = (248, 198, 48, 255)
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

GREEN_H = (140, 226, 106, 255)
GREEN_M = (84, 178, 68, 255)
GREEN_D = (48, 124, 46, 255)
GREEN_DD = (30, 82, 34, 255)

PINK_H = (255, 168, 204, 255)
PINK_M = (234, 102, 158, 255)
PINK_D = (168, 56, 108, 255)

BROWN_H = (176, 126, 86, 255)
BROWN_M = (132, 86, 52, 255)
BROWN_D = (84, 52, 32, 255)

GLASS_H = (230, 250, 255, 235)
GLASS_M = (124, 208, 246, 190)
GLASS_D = (68, 148, 204, 210)


def ensure_dir(p: Path) -> None:
    p.mkdir(parents=True, exist_ok=True)


def add_outline(img: Image.Image, color=OUTLINE) -> Image.Image:
    """Adds a crisp 4-neighbor pixel outline around non-transparent pixels."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                found = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 20:
                        found = True
                        break
                if found:
                    dst[x, y] = color
    return out


def save_img(img: Image.Image, rel_path: str) -> Image.Image:
    full = ROOT / rel_path
    ensure_dir(full.parent)
    img.save(full)
    return img


def draw_spring(d: ImageDraw.ImageDraw, x0: float, y0: float, x1: float, y1: float, coils=4, amp=3.0, glow=False):
    """Draw a chunky metallic spring coil with crisp gaps between coils."""
    dx = x1 - x0
    dy = y1 - y0
    dist = max(1.0, math.hypot(dx, dy))
    nx = -dy / dist
    ny = dx / dist
    pts = []
    steps = coils * 2
    for i in range(steps + 1):
        t = i / steps
        px = x0 + dx * t
        py = y0 + dy * t
        if 0 < i < steps:
            side = 1.0 if (i % 2 == 1) else -1.0
            px += nx * amp * side
            py += ny * amp * side
        pts.append((int(round(px)), int(round(py))))
    dark_col = OUTLINE if not glow else RED_D
    mid_col = GOLD_M if glow else GRAY_L
    hi_col = WHITE
    # Draw crisp dark separation shadow then bright coil strokes
    d.line([(p[0], p[1] + 1) for p in pts], fill=dark_col, width=2)
    d.line(pts, fill=mid_col, width=1)
    for idx in range(0, len(pts) - 1, 2):
        d.line([pts[idx], pts[idx + 1]], fill=hi_col, width=1)


def draw_sneaker(d: ImageDraw.ImageDraw, cx: int, cy: int, scale=1.0, kick_angle=0.0):
    """Draw Crazy Leg's signature oversized chunky red-and-white high-top sneaker."""
    s = scale
    # Simple crisp pixel sneaker oriented facing right (+x)
    rx = int(round(7 * s))
    ry = int(round(4 * s))
    if kick_angle != 0:
        # Tilted mega-kick boot
        pts = [
            (cx - int(7 * s), cy - int(3 * s)),
            (cx + int(3 * s), cy - int(6 * s)),
            (cx + int(9 * s), cy - int(1 * s)),
            (cx + int(8 * s), cy + int(5 * s)),
            (cx - int(6 * s), cy + int(5 * s)),
        ]
        d.polygon(pts, fill=RED_M)
        d.polygon(pts[:3] + [(cx + int(2 * s), cy - int(1 * s))], fill=RED_H)
        # Toe cap
        d.ellipse([cx + int(2 * s), cy - int(3 * s), cx + int(10 * s), cy + int(5 * s)], fill=WHITE)
        d.ellipse([cx + int(4 * s), cy - int(2 * s), cx + int(9 * s), cy + int(2 * s)], fill=WHITE)
        # Rubber sole
        d.line([cx - int(6 * s), cy + int(5 * s), cx + int(8 * s), cy + int(4 * s)], fill=CREAM, width=max(2, int(2.2 * s)))
        d.line([cx - int(6 * s), cy + int(6 * s), cx + int(8 * s), cy + int(5 * s)], fill=GOLD_M, width=1)
        # Stripe & laces
        d.line([cx - int(2 * s), cy - int(1 * s), cx + int(3 * s), cy + int(2 * s)], fill=WHITE, width=max(1, int(1.4 * s)))
        d.line([cx + int(1 * s), cy - int(4 * s), cx + int(4 * s), cy - int(1 * s)], fill=GOLD_H, width=1)
    else:
        # High-top ankle cuff
        d.rectangle([cx - int(6 * s), cy - int(6 * s), cx + int(1 * s), cy - int(1 * s)], fill=RED_D)
        d.rectangle([cx - int(5 * s), cy - int(6 * s), cx, cy - int(2 * s)], fill=RED_M)
        # Main body
        d.rectangle([cx - int(6 * s), cy - int(2 * s), cx + int(6 * s), cy + ry - 1], fill=RED_M)
        d.rectangle([cx - int(5 * s), cy - int(2 * s), cx + int(2 * s), cy], fill=RED_H)
        # White rounded toe cap
        d.ellipse([cx + int(1 * s), cy - int(3 * s), cx + rx + 1, cy + ry], fill=WHITE)
        d.rectangle([cx + int(1 * s), cy + int(1 * s), cx + rx, cy + ry - 1], fill=GRAY_L)
        # Thick sole
        d.rectangle([cx - int(6 * s), cy + ry - 1, cx + rx, cy + ry + 1], fill=CREAM)
        d.line([cx - int(6 * s), cy + ry + 1, cx + rx, cy + ry + 1], fill=GOLD_D, width=1)
        # Lightning stripe + laces
        d.line([cx - int(4 * s), cy + 1, cx + int(1 * s), cy - 1], fill=WHITE, width=max(1, int(1.4 * s)))
        d.point([(cx + int(1 * s), cy - int(3 * s)), (cx + int(2 * s), cy - int(2 * s))], fill=GOLD_H)


def draw_player_frame(row: int, col: int) -> Image.Image:
    """Draws one 48x48 frame of Crazy Leg (wacky kid with spring-loaded giant leg)."""
    im = Image.new("RGBA", (48, 48), CLEAR)
    d = ImageDraw.Draw(im)

    bob = 0
    lean_x = 0
    charge = 0.0
    kicking = False
    normal_leg_dx = 0
    arm_swing = 0
    glow = False

    if row == 0:  # Idle bob
        bob = [0, 1, 2, 1][col]
    elif row == 1:  # Bouncy run
        bob = [0, -2, 0, -2][col]
        normal_leg_dx = [-4, 0, 4, 0][col]
        arm_swing = [3, 0, -3, 0][col]
        lean_x = 1
    elif row == 2:  # Charge windup (coiling the spring!)
        charge = [0.25, 0.55, 0.85, 1.0][col]
        bob = int(2 + charge * 4)
        lean_x = -int(1 + charge * 3)
        glow = col >= 1
    elif row == 3:  # Mega kick extension!
        kicking = True
        lean_x = [-2, 1, 2, 0][col]
        bob = [0, -2, -1, 0][col]

    cx = 20 + lean_x
    cy = 24 + bob

    # Regular left leg + little blue sneaker
    if kicking:
        d.line([cx - 3, cy + 5, cx - 5, cy + 14], fill=SKIN_D, width=3)
        d.rectangle([cx - 8, cy + 13, cx - 2, cy + 17], fill=BLUE_M)
        d.rectangle([cx - 7, cy + 16, cx - 2, cy + 17], fill=WHITE)
    else:
        lx = cx - 4 + normal_leg_dx
        d.line([cx - 3, cy + 4, lx, cy + 13], fill=SKIN_M, width=3)
        d.rectangle([lx - 2, cy + 12, lx + 4, cy + 16], fill=BLUE_M)
        d.rectangle([lx - 2, cy + 15, lx + 4, cy + 16], fill=WHITE)

    # Shorts (navy denim)
    d.polygon([(cx - 6, cy + 2), (cx + 6, cy + 2), (cx + 7, cy + 8), (cx - 7, cy + 8)], fill=BLUE_D)
    d.rectangle([cx - 5, cy + 2, cx + 4, cy + 4], fill=BLUE_M)
    d.line([cx, cy + 4, cx, cy + 8], fill=OUTLINE_SOFT, width=1)

    # Torso (teal 90s tee with yellow lightning stripe)
    d.rounded_rectangle([cx - 7, cy - 7, cx + 7, cy + 3], radius=2, fill=TEAL_M)
    d.rectangle([cx - 5, cy - 6, cx + 3, cy - 1], fill=TEAL_H)
    d.line([cx - 5, cy + 2, cx + 6, cy + 2], fill=TEAL_D, width=1)
    # Shirt emblem
    d.polygon([(cx - 1, cy - 5), (cx + 3, cy - 5), (cx, cy - 1), (cx + 3, cy - 1), (cx - 2, cy + 2), (cx, cy - 1)], fill=GOLD_H)

    # Back arm
    d.line([cx - 6, cy - 5, cx - 10 - arm_swing, cy + 1], fill=SKIN_D, width=3)
    d.ellipse([cx - 12 - arm_swing, cy, cx - 8 - arm_swing, cy + 4], fill=SKIN_M)

    # Front arm
    if kicking:
        d.line([cx + 5, cy - 5, cx + 1, cy - 11], fill=SKIN_M, width=3)
        d.ellipse([cx - 1, cy - 13, cx + 3, cy - 9], fill=SKIN_H)
    elif row == 2:
        d.line([cx + 5, cy - 4, cx + 11, cy - 2 - int(charge * 3)], fill=SKIN_M, width=3)
        d.ellipse([cx + 10, cy - 4 - int(charge * 3), cx + 14, cy - int(charge * 3)], fill=SKIN_H)
    else:
        d.line([cx + 5, cy - 5, cx + 9 + arm_swing, cy + 1], fill=SKIN_M, width=3)
        d.ellipse([cx + 8 + arm_swing, cy, cx + 12 + arm_swing, cy + 4], fill=SKIN_H)

    # Oversized cartoon head
    hx, hy = cx, cy - 12
    d.ellipse([hx - 7, hy - 7, hx + 7, hy + 6], fill=SKIN_M)
    d.ellipse([hx - 6, hy - 6, hx + 5, hy + 2], fill=SKIN_H)
    # Cheek blush
    d.point([(hx + 4, hy + 1), (hx + 5, hy + 1)], fill=RED_H)
    # Determined goofy eyes
    d.rectangle([hx - 1, hy - 2, hx + 1, hy + 1], fill=WHITE)
    d.rectangle([hx + 3, hy - 2, hx + 5, hy + 1], fill=WHITE)
    d.point([(hx + 1, hy - 1), (hx + 1, hy), (hx + 5, hy - 1), (hx + 5, hy)], fill=OUTLINE)
    # Expression mouth
    if kicking:
        d.rectangle([hx + 1, hy + 2, hx + 5, hy + 5], fill=RED_D)
        d.line([hx + 2, hy + 2, hx + 4, hy + 2], fill=WHITE, width=1)
    elif row == 2:
        d.line([hx, hy + 3, hx + 4, hy + 3], fill=OUTLINE, width=1)
        d.point([(hx + 4, hy + 2)], fill=OUTLINE)
    else:
        d.line([hx, hy + 3, hx + 4, hy + 3], fill=RED_D, width=1)
        d.point([(hx + 4, hy + 2)], fill=RED_D)

    # Spiky hair tuft peeking out front
    d.polygon([(hx + 1, hy - 6), (hx + 7, hy - 5), (hx + 5, hy - 2)], fill=BROWN_M)

    # Signature backwards red cap!
    d.pieslice([hx - 8, hy - 9, hx + 7, hy + 2], start=180, end=360, fill=RED_M)
    d.pieslice([hx - 6, hy - 8, hx + 4, hy - 2], start=190, end=340, fill=RED_H)
    # White front panel
    d.rectangle([hx - 2, hy - 8, hx + 2, hy - 5], fill=WHITE)
    # Backwards visor jutting left
    d.rectangle([hx - 13, hy - 5, hx - 5, hy - 2], fill=RED_D)
    d.line([hx - 12, hy - 5, hx - 6, hy - 5], fill=RED_H, width=1)

    # CRAZY SPRING LEG (the star of the show!)
    hip_x, hip_y = cx + 3, cy + 5
    if row == 0:
        sx, sy = cx + 7, cy + 12
        draw_spring(d, hip_x, hip_y, sx, sy, coils=3, amp=2.6)
        draw_sneaker(d, sx + 2, sy + 2, scale=0.95)
    elif row == 1:
        foot_off = [(7, 11), (5, 13), (10, 10), (5, 13)][col]
        sx, sy = cx + foot_off[0], cy + foot_off[1]
        draw_spring(d, hip_x, hip_y, sx, sy, coils=3, amp=2.8)
        draw_sneaker(d, sx + 2, sy + 1, scale=0.95)
    elif row == 2:
        # Tightly compressed glowing spring pulled behind hip!
        sx = hip_x - int(3 + charge * 4)
        sy = hip_y + int(7 - charge * 3)
        draw_spring(d, hip_x, hip_y, sx, sy, coils=5, amp=3.5 + charge, glow=glow)
        draw_sneaker(d, sx + 1, sy + 2, scale=1.05 + charge * 0.15)
        # Charge sparks around coil
        if col >= 1:
            for i in range(col * 2 + 1):
                ang = (col * 1.4 + i * 2.1)
                px = int(sx + math.cos(ang) * (7 + col * 1.5))
                py = int(sy + math.sin(ang) * (6 + col))
                if 2 <= px < 46 and 2 <= py < 46:
                    scol = GOLD_H if i % 2 == 0 else RED_H
                    d.point([(px, py), (px + 1, py)], fill=scol)
    elif row == 3:
        # Full slapstick extension!
        ext = [15, 21, 18, 11][col]
        sy = [cy + 3, cy + 1, cy + 3, cy + 8][col]
        draw_spring(d, hip_x, hip_y, hip_x + ext - 4, sy, coils=4 if col < 2 else 3, amp=2.2 if col == 1 else 2.8, glow=(col <= 1))
        draw_sneaker(d, min(39, hip_x + ext), sy, scale=1.25 if col == 1 else 1.05, kick_angle=1.0)
        # Motion speed lines on peak frame
        if col in (1, 2):
            d.arc([20, 14, 46, 38], start=300, end=50, fill=GOLD_H, width=2)
            d.line([16, sy - 4, 29, sy - 4], fill=WHITE, width=1)
            d.line([14, sy + 3, 27, sy + 3], fill=GOLD_H, width=1)

    return add_outline(im)


def make_player_sheet():
    sheet = Image.new("RGBA", (192, 192), CLEAR)
    for r in range(4):
        for c in range(4):
            frame = draw_player_frame(r, c)
            sheet.paste(frame, (c * 48, r * 48))
    save_img(sheet, "assets/sprites/player/player_crazy_leg.png")


def make_kick_fx():
    sheet = Image.new("RGBA", (128, 32), CLEAR)
    for i in range(4):
        f = Image.new("RGBA", (32, 32), CLEAR)
        d = ImageDraw.Draw(f)
        cx, cy = 16, 16
        if i == 0:
            # Impact starburst flash
            pts = []
            for k in range(12):
                ang = k * math.pi / 6
                rad = 12 if k % 2 == 0 else 5
                pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
            d.polygon(pts, fill=GOLD_H)
            d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=WHITE)
        elif i == 1:
            # Big crescent punch arc
            d.pieslice([2, 2, 30, 30], start=295, end=65, fill=GOLD_M)
            d.pieslice([5, 5, 29, 27], start=305, end=55, fill=WHITE)
            d.pieslice([0, 4, 22, 28], start=280, end=80, fill=CLEAR)
            for ang_d in (-45, 0, 45):
                ang = math.radians(ang_d)
                d.line([cx + 4, cy, cx + math.cos(ang) * 14, cy + math.sin(ang) * 14], fill=ORANGE_H, width=1)
        elif i == 2:
            d.arc([3, 3, 29, 29], start=295, end=65, fill=ORANGE_H, width=3)
            d.arc([6, 6, 26, 26], start=305, end=55, fill=GOLD_H, width=2)
            for px, py in [(24, 6), (27, 15), (24, 25), (19, 10)]:
                d.rectangle([px, py, px + 1, py + 1], fill=WHITE)
        else:
            for px, py in [(26, 5), (29, 13), (28, 22), (23, 27), (22, 9), (25, 19)]:
                d.rectangle([px, py, px + 1, py + 1], fill=GOLD_H)
        sheet.paste(add_outline(f, OUTLINE_SOFT) if i < 2 else f, (i * 32, 0))
    save_img(sheet, "assets/sprites/player/kick_fx.png")


# ---------------- OBJECTS ----------------

def make_coffee_table():
    im = Image.new("RGBA", (36, 24), CLEAR)
    d = ImageDraw.Draw(im)
    # 4 sturdy legs
    for lx in (4, 29):
        d.rectangle([lx, 15, lx + 3, 21], fill=WOOD_DD)
        d.rectangle([lx, 15, lx + 1, 20], fill=WOOD_D)
    # Front bevel apron
    d.rectangle([2, 12, 33, 17], fill=WOOD_D)
    d.rectangle([3, 13, 32, 15], fill=WOOD_M)
    # Tabletop surface (3/4 view)
    d.rounded_rectangle([2, 3, 33, 14], radius=2, fill=WOOD_M)
    d.rounded_rectangle([3, 4, 32, 12], radius=1, fill=WOOD_H)
    # Wood grain stripes
    for gy, x0, x1 in [(6, 5, 18), (8, 12, 30), (10, 6, 23)]:
        d.line([x0, gy, x1, gy], fill=WOOD_M, width=1)
    # Glossy coffee mug & magazine on top!
    d.rectangle([6, 5, 13, 10], fill=BLUE_H)
    d.line([7, 7, 12, 7], fill=WHITE, width=1)
    d.rectangle([22, 4, 27, 9], fill=WHITE)
    d.rectangle([27, 5, 29, 8], fill=WHITE)
    d.rectangle([23, 5, 26, 6], fill=BROWN_M)
    save_img(add_outline(im), "assets/sprites/objects/coffee_table.png")


def make_dining_table():
    im = Image.new("RGBA", (48, 30), CLEAR)
    d = ImageDraw.Draw(im)
    for lx in (5, 40):
        d.rectangle([lx, 19, lx + 3, 27], fill=WOOD_DD)
        d.rectangle([lx, 19, lx + 1, 26], fill=WOOD_D)
    d.rectangle([2, 15, 45, 21], fill=WOOD_D)
    d.rounded_rectangle([2, 3, 45, 18], radius=3, fill=WOOD_M)
    d.rounded_rectangle([3, 4, 44, 16], radius=2, fill=WOOD_H)
    # Red-and-white checkered runner down the middle
    for ry in range(5, 16, 2):
        for rx in range(17, 31, 2):
            col = RED_M if ((rx // 2 + ry // 2) % 2 == 0) else CREAM
            d.rectangle([rx, ry, rx + 1, ry + 1], fill=col)
    # Fruit bowl on runner
    d.ellipse([20, 6, 28, 12], fill=GOLD_D)
    d.ellipse([21, 7, 24, 10], fill=RED_M)
    d.ellipse([24, 6, 27, 9], fill=GREEN_H)
    # Grain lines
    d.line([5, 8, 15, 8], fill=WOOD_M, width=1)
    d.line([33, 11, 42, 11], fill=WOOD_M, width=1)
    save_img(add_outline(im), "assets/sprites/objects/dining_table.png")


def make_lamp_table():
    im = Image.new("RGBA", (22, 26), CLEAR)
    d = ImageDraw.Draw(im)
    # Side table base
    d.rectangle([5, 19, 7, 23], fill=WOOD_DD)
    d.rectangle([14, 19, 16, 23], fill=WOOD_DD)
    d.rectangle([4, 15, 17, 20], fill=WOOD_D)
    d.rectangle([3, 12, 18, 16], fill=WOOD_M)
    d.rectangle([4, 13, 17, 15], fill=WOOD_H)
    # Brass lamp stem & base
    d.ellipse([8, 12, 14, 15], fill=GOLD_D)
    d.rectangle([10, 8, 12, 13], fill=GOLD_M)
    # Cozy warm glowing lampshade
    d.polygon([(5, 9), (17, 9), (14, 2), (8, 2)], fill=GOLD_M)
    d.polygon([(6, 8), (12, 8), (11, 3), (8, 3)], fill=GOLD_H)
    d.line([5, 9, 17, 9], fill=ORANGE_D, width=1)
    d.ellipse([8, 1, 14, 3], fill=CREAM)
    save_img(add_outline(im), "assets/sprites/objects/lamp_table.png")


def make_tv_crt():
    im = Image.new("RGBA", (26, 24), CLEAR)
    d = ImageDraw.Draw(im)
    # Rabbit-ear antennas
    d.line([13, 5, 7, 1], fill=GRAY_L, width=1)
    d.line([13, 5, 19, 1], fill=GRAY_L, width=1)
    d.point([(7, 1), (19, 1)], fill=RED_H)
    # Chunky 90s wood/gray CRT cabinet
    d.rounded_rectangle([2, 5, 23, 21], radius=2, fill=GRAY_D)
    d.rectangle([3, 6, 22, 18], fill=GRAY_M)
    d.rectangle([3, 5, 22, 7], fill=GRAY_L)
    # Glowing cyan curved screen
    d.rounded_rectangle([4, 7, 17, 17], radius=2, fill=BLUE_D)
    d.rounded_rectangle([5, 8, 16, 16], radius=1, fill=BLUE_M)
    d.line([6, 9, 12, 9], fill=BLUE_H, width=2)
    d.line([6, 11, 9, 11], fill=WHITE, width=1)
    # Retro dials & speaker grille
    d.ellipse([18, 8, 21, 11], fill=CREAM)
    d.ellipse([18, 12, 21, 15], fill=GOLD_M)
    d.line([18, 17, 21, 17], fill=OUTLINE_SOFT, width=1)
    # Feet
    d.rectangle([4, 20, 7, 22], fill=OUTLINE_SOFT)
    d.rectangle([18, 20, 21, 22], fill=OUTLINE_SOFT)
    save_img(add_outline(im), "assets/sprites/objects/tv_crt.png")


def make_soccer_ball():
    im = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 2, 13, 13], fill=WHITE)
    d.ellipse([3, 3, 10, 9], fill=WHITE)
    d.pieslice([2, 2, 13, 13], start=20, end=155, fill=GRAY_L)
    d.polygon([(7, 6), (9, 6), (10, 8), (8, 9), (6, 8)], fill=OUTLINE_SOFT)
    d.point([(4, 4), (5, 4), (4, 5)], fill=WHITE)
    d.rectangle([3, 10, 4, 11], fill=OUTLINE_SOFT)
    d.rectangle([11, 5, 12, 6], fill=OUTLINE_SOFT)
    d.rectangle([10, 11, 11, 12], fill=OUTLINE_SOFT)
    save_img(add_outline(im), "assets/sprites/objects/soccer_ball.png")


def make_basketball():
    im = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 2, 13, 13], fill=ORANGE_M)
    d.ellipse([3, 3, 10, 9], fill=ORANGE_H)
    d.pieslice([2, 2, 13, 13], start=35, end=165, fill=ORANGE_D)
    d.line([2, 7, 13, 7], fill=OUTLINE_SOFT, width=1)
    d.line([7, 2, 7, 13], fill=OUTLINE_SOFT, width=1)
    d.arc([0, 3, 6, 12], start=290, end=70, fill=OUTLINE_SOFT, width=1)
    d.arc([9, 3, 15, 12], start=110, end=250, fill=OUTLINE_SOFT, width=1)
    d.point([(5, 4), (6, 4)], fill=GOLD_H)
    save_img(add_outline(im), "assets/sprites/objects/basketball.png")


def make_beach_ball():
    im = Image.new("RGBA", (20, 20), CLEAR)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 2, 17, 17], fill=WHITE)
    d.pieslice([2, 2, 17, 17], start=0, end=75, fill=RED_M)
    d.pieslice([2, 2, 17, 17], start=120, end=195, fill=BLUE_M)
    d.pieslice([2, 2, 17, 17], start=240, end=315, fill=GOLD_M)
    d.ellipse([8, 8, 11, 11], fill=WHITE)
    d.point([(5, 5), (6, 5), (5, 6)], fill=WHITE)
    save_img(add_outline(im), "assets/sprites/objects/beach_ball.png")


def make_teddy_bear():
    im = Image.new("RGBA", (18, 20), CLEAR)
    d = ImageDraw.Draw(im)
    # Ears
    d.ellipse([3, 2, 7, 6], fill=BROWN_M)
    d.ellipse([10, 2, 14, 6], fill=BROWN_M)
    d.point([(5, 4), (12, 4)], fill=PINK_M)
    # Body
    d.ellipse([4, 9, 13, 17], fill=BROWN_M)
    d.ellipse([6, 11, 11, 16], fill=WOOD_H)
    # Arms & feet
    d.ellipse([2, 10, 5, 14], fill=BROWN_D)
    d.ellipse([12, 10, 15, 14], fill=BROWN_D)
    d.ellipse([4, 15, 7, 18], fill=BROWN_D)
    d.ellipse([10, 15, 13, 18], fill=BROWN_D)
    # Head
    d.ellipse([4, 3, 13, 11], fill=BROWN_M)
    d.ellipse([5, 4, 10, 8], fill=BROWN_H)
    # Snout, eyes, red bowtie
    d.ellipse([6, 7, 11, 10], fill=CREAM)
    d.point([(8, 8), (9, 8)], fill=OUTLINE)
    d.point([(6, 6), (11, 6)], fill=OUTLINE)
    d.rectangle([7, 10, 10, 11], fill=RED_M)
    save_img(add_outline(im), "assets/sprites/objects/teddy_bear.png")


def make_toy_robot():
    im = Image.new("RGBA", (18, 22), CLEAR)
    d = ImageDraw.Draw(im)
    # Antenna
    d.line([8, 4, 8, 1], fill=GRAY_L, width=1)
    d.rectangle([7, 1, 9, 2], fill=RED_H)
    # Boxy head
    d.rectangle([4, 4, 13, 10], fill=BLUE_M)
    d.rectangle([5, 5, 12, 6], fill=BLUE_H)
    d.rectangle([5, 6, 7, 8], fill=GOLD_H)
    d.rectangle([10, 6, 12, 8], fill=GOLD_H)
    # Body with retro dial panel
    d.rectangle([4, 11, 13, 17], fill=GRAY_M)
    d.rectangle([5, 12, 12, 15], fill=GRAY_L)
    d.point([(6, 13), (8, 13)], fill=RED_M)
    d.point([(10, 13)], fill=GREEN_H)
    # Arms & legs
    d.rectangle([2, 12, 3, 16], fill=GRAY_D)
    d.rectangle([14, 12, 15, 16], fill=GRAY_D)
    d.rectangle([5, 17, 7, 20], fill=BLUE_D)
    d.rectangle([10, 17, 12, 20], fill=BLUE_D)
    save_img(add_outline(im), "assets/sprites/objects/toy_robot.png")


def make_toy_truck():
    im = Image.new("RGBA", (22, 16), CLEAR)
    d = ImageDraw.Draw(im)
    # Dump bed (bright yellow)
    d.polygon([(2, 4), (13, 4), (14, 11), (3, 11)], fill=GOLD_M)
    d.rectangle([3, 5, 12, 7], fill=GOLD_H)
    d.line([3, 9, 13, 9], fill=GOLD_D, width=1)
    # Red cab
    d.rectangle([13, 6, 19, 11], fill=RED_M)
    d.rectangle([14, 7, 18, 9], fill=BLUE_H)
    # Wheels
    for wx in (6, 15):
        d.ellipse([wx - 2, 10, wx + 2, 14], fill=OUTLINE_SOFT)
        d.point([(wx, 12)], fill=GRAY_L)
    save_img(add_outline(im), "assets/sprites/objects/toy_truck.png")


def make_skateboard():
    im = Image.new("RGBA", (24, 12), CLEAR)
    d = ImageDraw.Draw(im)
    # Wheels
    for wx in (6, 17):
        d.rectangle([wx - 1, 8, wx + 1, 10], fill=GOLD_M)
        d.point([(wx, 9)], fill=WHITE)
    # Curved deck (radical 90s purple/pink stripe)
    d.rounded_rectangle([2, 3, 21, 8], radius=3, fill=PINK_M)
    d.rounded_rectangle([4, 4, 19, 7], radius=2, fill=TEAL_H)
    d.line([7, 4, 15, 7], fill=GOLD_H, width=2)
    save_img(add_outline(im), "assets/sprites/objects/skateboard.png")


# ---------------- SMALL ANIMALS (MULTI-FRAME) ----------------

def make_cat_sheet():
    sheet = Image.new("RGBA", (72, 20), CLEAR)
    for f_idx in range(3):
        im = Image.new("RGBA", (24, 20), CLEAR)
        d = ImageDraw.Draw(im)
        bob = 1 if f_idx == 1 else (0 if f_idx == 0 else -1)
        # Curvy tail
        tx = 3 if f_idx != 2 else 4
        d.line([tx, 6 + bob, tx + 2, 12 + bob, 7, 13 + bob], fill=ORANGE_D, width=2)
        # Chubby orange tabby body
        d.ellipse([6, 9 + bob, 18, 16 + bob], fill=ORANGE_M)
        d.line([9, 10 + bob, 10, 13 + bob], fill=ORANGE_D, width=1)
        d.line([13, 10 + bob, 14, 13 + bob], fill=ORANGE_D, width=1)
        # Legs
        if f_idx == 2:
            # Airborne wide-paw pose!
            d.line([7, 15 + bob, 5, 18 + bob], fill=ORANGE_D, width=2)
            d.line([17, 15 + bob, 19, 18 + bob], fill=ORANGE_D, width=2)
        else:
            step = 1 if f_idx == 1 else -1
            d.rectangle([8 + step, 15, 9 + step, 18], fill=CREAM)
            d.rectangle([15 - step, 15, 16 - step, 18], fill=CREAM)
        # Head & pointy ears
        d.ellipse([13, 4 + bob, 21, 11 + bob], fill=ORANGE_M)
        d.polygon([(14, 5 + bob), (15, 1 + bob), (17, 4 + bob)], fill=ORANGE_M)
        d.polygon([(18, 4 + bob), (20, 1 + bob), (21, 5 + bob)], fill=ORANGE_M)
        d.point([(15, 3 + bob), (19, 3 + bob)], fill=PINK_M)
        # Eyes
        if f_idx == 2:
            d.rectangle([15, 6 + bob, 16, 7 + bob], fill=WHITE)
            d.rectangle([18, 6 + bob, 19, 7 + bob], fill=WHITE)
            d.point([(16, 7 + bob), (19, 7 + bob)], fill=OUTLINE)
        else:
            d.point([(16, 7 + bob), (19, 7 + bob)], fill=OUTLINE)
        d.point([(18, 8 + bob)], fill=PINK_H)
        sheet.paste(add_outline(im), (f_idx * 24, 0))
    save_img(sheet, "assets/sprites/objects/cat_sheet.png")


def make_hamster_ball_sheet():
    sheet = Image.new("RGBA", (40, 20), CLEAR)
    for f_idx in range(2):
        im = Image.new("RGBA", (20, 20), CLEAR)
        d = ImageDraw.Draw(im)
        # Translucent cyan plastic hamster ball
        d.ellipse([2, 2, 17, 17], fill=(166, 232, 255, 185))
        # Cute plump golden hamster inside
        hy = 0 if f_idx == 0 else 1
        d.ellipse([6, 8 + hy, 14, 14 + hy], fill=GOLD_M)
        d.ellipse([8, 9 + hy, 13, 13 + hy], fill=CREAM)
        d.ellipse([10, 6 + hy, 14, 10 + hy], fill=ORANGE_H)
        d.point([(11, 5 + hy), (13, 5 + hy)], fill=PINK_M)
        d.point([(13, 8 + hy)], fill=OUTLINE)
        # Glossy plastic highlights & rolling vent slits
        d.arc([3, 3, 16, 16], start=200, end=300, fill=WHITE, width=2)
        slit_x = 5 if f_idx == 0 else 13
        d.line([slit_x, 6, slit_x, 12], fill=(220, 246, 255, 220), width=1)
        sheet.paste(add_outline(im, OUTLINE_SOFT), (f_idx * 20, 0))
    save_img(sheet, "assets/sprites/objects/hamster_ball_sheet.png")


def make_corgi_sheet():
    sheet = Image.new("RGBA", (72, 20), CLEAR)
    for f_idx in range(3):
        im = Image.new("RGBA", (24, 20), CLEAR)
        d = ImageDraw.Draw(im)
        bob = 1 if f_idx == 1 else (0 if f_idx == 0 else -1)
        # Fluffy corgi loaf body
        d.rounded_rectangle([4, 9 + bob, 17, 15 + bob], radius=3, fill=ORANGE_M)
        d.rectangle([6, 12 + bob, 16, 15 + bob], fill=WHITE)
        d.ellipse([3, 10 + bob, 6, 13 + bob], fill=CREAM)  # nub tail
        # Short paws
        step = 1 if f_idx == 1 else (-1 if f_idx == 0 else 0)
        d.rectangle([6 + step, 15 + bob, 8 + step, 18 + bob], fill=WHITE)
        d.rectangle([14 - step, 15 + bob, 16 - step, 18 + bob], fill=WHITE)
        # Big happy head & giant ears
        d.ellipse([13, 4 + bob, 21, 12 + bob], fill=ORANGE_H)
        d.polygon([(14, 5 + bob), (12, 1 + bob), (16, 4 + bob)], fill=ORANGE_M)
        d.polygon([(18, 4 + bob), (20, 1 + bob), (21, 5 + bob)], fill=ORANGE_M)
        d.ellipse([16, 8 + bob, 21, 12 + bob], fill=WHITE)
        d.point([(16, 7 + bob), (19, 7 + bob)], fill=OUTLINE)
        d.point([(20, 9 + bob)], fill=OUTLINE)  # nose
        d.point([(19, 10 + bob)], fill=PINK_M)  # tongue
        sheet.paste(add_outline(im), (f_idx * 24, 0))
    save_img(sheet, "assets/sprites/objects/corgi_sheet.png")


def make_bunny_sheet():
    sheet = Image.new("RGBA", (60, 20), CLEAR)
    for f_idx in range(3):
        im = Image.new("RGBA", (20, 20), CLEAR)
        d = ImageDraw.Draw(im)
        bob = 0 if f_idx == 0 else (-2 if f_idx == 1 else -3)
        # Cotton tail
        d.ellipse([3, 12 + bob, 6, 15 + bob], fill=WHITE)
        # Round bunny body
        d.ellipse([5, 10 + bob, 14, 17 + bob], fill=CREAM)
        d.ellipse([6, 11 + bob, 12, 16 + bob], fill=WHITE)
        # Feet
        d.ellipse([6, 16 + bob, 10, 18 + bob], fill=GRAY_L)
        d.ellipse([11, 16 + bob, 15, 18 + bob], fill=WHITE)
        # Head + long floppy ears
        d.ellipse([9, 5 + bob, 16, 12 + bob], fill=WHITE)
        ear_tilt = 0 if f_idx == 0 else (-1 if f_idx == 1 else -2)
        d.ellipse([8 + ear_tilt, 1 + bob, 11 + ear_tilt, 7 + bob], fill=WHITE)
        d.ellipse([12 + ear_tilt, 1 + bob, 15 + ear_tilt, 7 + bob], fill=CREAM)
        d.point([(9 + ear_tilt, 3 + bob), (13 + ear_tilt, 3 + bob)], fill=PINK_H)
        d.point([(14, 8 + bob)], fill=OUTLINE)
        d.point([(15, 9 + bob)], fill=PINK_M)
        sheet.paste(add_outline(im), (f_idx * 20, 0))
    save_img(sheet, "assets/sprites/objects/bunny_sheet.png")


def make_parachute():
    im = Image.new("RGBA", (22, 16), CLEAR)
    d = ImageDraw.Draw(im)
    # Canopy strings
    d.line([3, 9, 9, 15], fill=CREAM, width=1)
    d.line([11, 9, 11, 15], fill=CREAM, width=1)
    d.line([18, 9, 12, 15], fill=CREAM, width=1)
    # Cute striped safety chute canopy
    d.pieslice([2, 2, 19, 15], start=180, end=360, fill=RED_M)
    d.pieslice([5, 2, 16, 15], start=180, end=360, fill=WHITE)
    d.pieslice([8, 2, 13, 15], start=180, end=360, fill=GOLD_H)
    d.line([2, 9, 19, 9], fill=OUTLINE_SOFT, width=1)
    save_img(add_outline(im), "assets/sprites/objects/parachute.png")


# ---------------- ENVIRONMENT TILES & WINDOWS ----------------

def make_tiles():
    rng = random.Random(42)

    # Warm hardwood living room floor (32x32 seamless)
    im = Image.new("RGBA", (32, 32), WOOD_H)
    d = ImageDraw.Draw(im)
    plank_colors = [(204, 152, 102, 255), (192, 138, 88, 255), (212, 162, 112, 255), (186, 132, 84, 255)]
    for row in range(4):
        y = row * 8
        c = plank_colors[row]
        d.rectangle([0, y, 31, y + 7], fill=c)
        d.line([0, y + 7, 31, y + 7], fill=WOOD_D, width=1)
        d.line([0, y, 31, y], fill=WOOD_H, width=1)
        joint_x = (row * 13 + 5) % 32
        d.line([joint_x, y, joint_x, y + 7], fill=WOOD_D, width=1)
        d.point([(joint_x + 4) % 32, y + 3], fill=WOOD_D)
        d.point([(joint_x + 11) % 32, y + 5], fill=WOOD_H)
    save_img(im, "assets/sprites/environment/floor_wood.png")

    # Retro kitchen checkerboard (32x32 seamless)
    im = Image.new("RGBA", (32, 32), CREAM)
    d = ImageDraw.Draw(im)
    for ty in range(2):
        for tx in range(2):
            c = CREAM if (tx + ty) % 2 == 0 else (164, 212, 218, 255)
            d.rectangle([tx * 16, ty * 16, tx * 16 + 15, ty * 16 + 15], fill=c)
            d.line([tx * 16, ty * 16, tx * 16 + 15, ty * 16], fill=(255, 255, 255, 255) if (tx + ty) % 2 == 0 else (196, 232, 236, 255))
            d.line([tx * 16, ty * 16 + 15, tx * 16 + 15, ty * 16 + 15], fill=GRAY_L)
    save_img(im, "assets/sprites/environment/floor_kitchen.png")

    # Playroom sky-blue plush carpet
    im = Image.new("RGBA", (32, 32), (108, 168, 214, 255))
    d = ImageDraw.Draw(im)
    for _ in range(90):
        px, py = rng.randrange(32), rng.randrange(32)
        d.point((px, py), fill=(134, 192, 232, 255) if rng.random() > 0.5 else (86, 144, 192, 255))
    d.point([(6, 6), (22, 18), (12, 27)], fill=(182, 224, 248, 255))
    save_img(im, "assets/sprites/environment/floor_carpet_play.png")

    # Bedroom lavender/warm plush carpet
    im = Image.new("RGBA", (32, 32), (196, 152, 198, 255))
    d = ImageDraw.Draw(im)
    for _ in range(90):
        px, py = rng.randrange(32), rng.randrange(32)
        d.point((px, py), fill=(216, 178, 218, 255) if rng.random() > 0.5 else (168, 124, 174, 255))
    save_img(im, "assets/sprites/environment/floor_carpet_bed.png")

    # Lush front yard grass (32x32 seamless)
    im = Image.new("RGBA", (32, 32), GREEN_M)
    d = ImageDraw.Draw(im)
    for _ in range(70):
        px, py = rng.randrange(32), rng.randrange(32)
        col = GREEN_H if rng.random() > 0.6 else GREEN_D
        d.point((px, py), fill=col)
    for bx, by in [(4, 6), (18, 12), (9, 24), (25, 27)]:
        d.line([bx, by, bx, by - 2], fill=GREEN_H)
        d.line([bx + 2, by, bx + 3, by - 2], fill=GREEN_D)
    d.point([(14, 5)], fill=GOLD_H)  # tiny dandelion
    d.point([(27, 17)], fill=WHITE)   # tiny daisy
    save_img(im, "assets/sprites/environment/grass_yard.png")

    # Concrete driveway tile (32x32)
    im = Image.new("RGBA", (32, 32), GRAY_L)
    d = ImageDraw.Draw(im)
    for _ in range(55):
        px, py = rng.randrange(32), rng.randrange(32)
        d.point((px, py), fill=CREAM if rng.random() > 0.5 else GRAY_M)
    d.line([0, 31, 31, 31], fill=GRAY_M)
    save_img(im, "assets/sprites/environment/driveway.png")

    # Wall top trim tile (32x32) - rich slate/cream siding aesthetic
    im = Image.new("RGBA", (32, 32), (82, 74, 96, 255))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 31, 12], fill=(108, 98, 126, 255))
    d.rectangle([0, 12, 31, 22], fill=(228, 212, 186, 255))
    d.rectangle([0, 22, 31, 31], fill=(176, 156, 130, 255))
    for x in range(0, 32, 8):
        d.line([x, 0, x, 11], fill=(70, 62, 84, 255))
    d.line([0, 11, 31, 11], fill=OUTLINE)
    d.line([0, 31, 31, 31], fill=OUTLINE)
    save_img(im, "assets/sprites/environment/wall_top.png")


def make_props():
    # Cozy patterned living room rug (96x64)
    im = Image.new("RGBA", (96, 64), (186, 56, 68, 255))
    d = ImageDraw.Draw(im)
    d.rectangle([3, 3, 92, 60], outline=GOLD_M, width=2)
    d.rectangle([7, 7, 88, 56], fill=(154, 42, 58, 255))
    d.rectangle([10, 10, 85, 53], outline=CREAM, width=1)
    d.polygon([(48, 16), (72, 32), (48, 48), (24, 32)], fill=GOLD_M)
    d.polygon([(48, 21), (63, 32), (48, 43), (33, 32)], fill=(208, 72, 82, 255))
    d.polygon([(48, 26), (55, 32), (48, 38), (41, 32)], fill=CREAM)
    # Fringe tassels
    for y in range(2, 62, 4):
        d.rectangle([0, y, 2, y + 1], fill=CREAM)
        d.rectangle([93, y, 95, y + 1], fill=CREAM)
    save_img(im, "assets/sprites/environment/rug_living.png")

    # Shrub bush (28x24)
    im = Image.new("RGBA", (28, 24), CLEAR)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 6, 16, 20], fill=GREEN_D)
    d.ellipse([11, 5, 25, 20], fill=GREEN_D)
    d.ellipse([6, 2, 21, 17], fill=GREEN_M)
    d.ellipse([8, 4, 15, 10], fill=GREEN_H)
    d.ellipse([15, 7, 21, 12], fill=GREEN_H)
    d.point([(9, 12), (18, 14), (14, 6)], fill=RED_H)  # cute berries
    save_img(add_outline(im), "assets/sprites/environment/bush.png")

    # White picket fence (32x16)
    im = Image.new("RGBA", (32, 16), CLEAR)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 6, 31, 8], fill=GRAY_L)
    d.rectangle([0, 11, 31, 13], fill=GRAY_L)
    for x in (2, 10, 18, 26):
        d.polygon([(x, 4), (x + 2, 1), (x + 5, 4), (x + 5, 14), (x, 14)], fill=WHITE)
        d.line([x + 4, 4, x + 4, 14], fill=GRAY_L)
    save_img(add_outline(im, OUTLINE_SOFT), "assets/sprites/environment/fence_h.png")

    # Glass shard particle (8x8)
    im = Image.new("RGBA", (8, 8), CLEAR)
    d = ImageDraw.Draw(im)
    d.polygon([(1, 5), (4, 1), (7, 4), (4, 7)], fill=GLASS_H)
    d.line([2, 4, 4, 2], fill=WHITE)
    save_img(add_outline(im, GLASS_D), "assets/sprites/environment/glass_shard.png")

    # Dust puff (12x12)
    im = Image.new("RGBA", (12, 12), CLEAR)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 3, 9, 10], fill=CREAM)
    d.ellipse([4, 2, 10, 8], fill=WHITE)
    d.point([(3, 6), (5, 4)], fill=WHITE)
    save_img(im, "assets/sprites/environment/dust_puff.png")


def make_windows():
    # Horizontal windows (48x20)
    for state in ("intact", "cracked", "broken"):
        im = Image.new("RGBA", (48, 20), CLEAR)
        d = ImageDraw.Draw(im)
        # Outer white sill & wood frame
        d.rectangle([0, 2, 47, 17], fill=WOOD_D)
        d.rectangle([1, 3, 46, 16], fill=CREAM)
        # Glass opening
        if state == "broken":
            d.rectangle([4, 5, 43, 14], fill=(42, 48, 66, 210))
            # Jagged broken glass teeth around edges!
            for tx in (4, 11, 22, 31, 39):
                d.polygon([(tx, 5), (tx + 4, 5), (tx + 2, 9)], fill=GLASS_H)
            for bx in (6, 16, 27, 36):
                d.polygon([(bx, 14), (bx + 5, 14), (bx + 2, 10)], fill=GLASS_M)
        else:
            d.rectangle([4, 5, 43, 14], fill=GLASS_M)
            d.line([6, 6, 13, 13], fill=GLASS_H, width=2)
            d.line([11, 6, 18, 13], fill=WHITE, width=1)
            d.line([28, 6, 35, 13], fill=GLASS_H, width=2)
            # Center mullion bar
            d.rectangle([23, 4, 24, 15], fill=CREAM)
            if state == "cracked":
                d.line([14, 6, 18, 10, 12, 13], fill=WHITE, width=1)
                d.line([18, 10, 22, 9], fill=WHITE, width=1)
                d.line([18, 10, 20, 14], fill=OUTLINE_SOFT, width=1)
                d.line([31, 7, 35, 10, 39, 13], fill=WHITE, width=1)
        # Top/bottom lip shadow
        d.rectangle([0, 0, 47, 2], fill=OUTLINE)
        d.rectangle([0, 17, 47, 19], fill=OUTLINE)
        save_img(im, f"assets/sprites/environment/window_h_{state}.png")

    # Vertical windows (20x48)
    for state in ("intact", "cracked", "broken"):
        im = Image.new("RGBA", (20, 48), CLEAR)
        d = ImageDraw.Draw(im)
        d.rectangle([2, 0, 17, 47], fill=WOOD_D)
        d.rectangle([3, 1, 16, 46], fill=CREAM)
        if state == "broken":
            d.rectangle([5, 4, 14, 43], fill=(42, 48, 66, 210))
            for ty in (4, 13, 24, 34, 40):
                d.polygon([(5, ty), (5, ty + 4), (9, ty + 2)], fill=GLASS_H)
            for by in (7, 19, 30, 38):
                d.polygon([(14, by), (14, by + 5), (10, by + 2)], fill=GLASS_M)
        else:
            d.rectangle([5, 4, 14, 43], fill=GLASS_M)
            d.line([6, 8, 13, 15], fill=GLASS_H, width=2)
            d.line([6, 13, 13, 20], fill=WHITE, width=1)
            d.line([6, 29, 13, 36], fill=GLASS_H, width=2)
            d.rectangle([4, 23, 15, 24], fill=CREAM)
            if state == "cracked":
                d.line([6, 14, 10, 18, 13, 15], fill=WHITE, width=1)
                d.line([10, 18, 8, 22], fill=WHITE, width=1)
                d.line([10, 18, 13, 21], fill=OUTLINE_SOFT, width=1)
                d.line([7, 31, 11, 35, 13, 39], fill=WHITE, width=1)
        d.rectangle([0, 0, 2, 47], fill=OUTLINE)
        d.rectangle([17, 0, 19, 47], fill=OUTLINE)
        save_img(im, f"assets/sprites/environment/window_v_{state}.png")


# ---------------- UI ASSETS & ICON ----------------

def draw_mom_portrait(mad: bool) -> Image.Image:
    im = Image.new("RGBA", (48, 48), CLEAR)
    d = ImageDraw.Draw(im)
    # Circular retro portrait backdrop
    bg = (214, 62, 68, 255) if mad else (78, 178, 226, 255)
    bg_hi = (242, 112, 104, 255) if mad else (140, 218, 248, 255)
    d.ellipse([2, 2, 45, 45], fill=bg, outline=GOLD_M, width=3)
    d.pieslice([5, 5, 42, 42], start=180, end=360, fill=bg_hi)
    # Shoulders (pink cardigan)
    d.pieslice([8, 28, 40, 56], start=180, end=360, fill=PINK_M if not mad else RED_D)
    d.polygon([(20, 32), (28, 32), (24, 42)], fill=WHITE)
    # Big 90s hair / curlers silhouette
    d.ellipse([10, 8, 38, 31], fill=BROWN_M)
    d.ellipse([8, 14, 15, 25], fill=BROWN_D)
    d.ellipse([33, 14, 40, 25], fill=BROWN_D)
    # Hair curlers for comedic charm!
    d.rectangle([12, 7, 17, 12], fill=PINK_H)
    d.rectangle([31, 7, 36, 12], fill=TEAL_H)
    d.rectangle([21, 5, 27, 10], fill=GOLD_H)
    # Face
    d.ellipse([14, 13, 34, 33], fill=SKIN_M)
    d.ellipse([15, 14, 31, 27], fill=SKIN_H)
    if mad:
        # Angry brows & open shouting mouth + steam puff!
        d.line([17, 18, 22, 21], fill=OUTLINE, width=2)
        d.line([31, 18, 26, 21], fill=OUTLINE, width=2)
        d.rectangle([19, 21, 21, 23], fill=OUTLINE)
        d.rectangle([27, 21, 29, 23], fill=OUTLINE)
        d.ellipse([19, 26, 29, 32], fill=RED_D)
        d.line([21, 27, 27, 27], fill=WHITE, width=1)
        # Anime anger vein mark on temple
        d.line([33, 12, 36, 15], fill=RED_H, width=2)
        d.line([36, 12, 33, 15], fill=RED_H, width=2)
    else:
        # Shocked / pleasantly stunned (house is spotless!)
        d.arc([17, 16, 23, 21], start=190, end=350, fill=OUTLINE, width=1)
        d.arc([25, 16, 31, 21], start=190, end=350, fill=OUTLINE, width=1)
        d.ellipse([18, 20, 22, 24], fill=WHITE)
        d.ellipse([26, 20, 30, 24], fill=WHITE)
        d.point([(20, 22), (28, 22)], fill=OUTLINE)
        d.ellipse([21, 26, 27, 30], fill=PINK_M)
        d.point([(16, 24), (32, 24)], fill=RED_H)
        # Sparkle!
        d.line([37, 8, 41, 8], fill=GOLD_H, width=1)
        d.line([39, 6, 39, 10], fill=GOLD_H, width=1)
    # Pearl earrings
    d.point([(13, 24), (35, 24)], fill=WHITE)
    return add_outline(im)


def make_ui_assets():
    # Title Logo (280x76)
    im = Image.new("RGBA", (280, 76), CLEAR)
    d = ImageDraw.Draw(im)
    # Retro slanted badge backdrop
    d.polygon([(14, 18), (266, 8), (258, 66), (8, 70)], fill=OUTLINE)
    d.polygon([(18, 21), (262, 12), (254, 62), (12, 66)], fill=BLUE_D)
    d.polygon([(22, 24), (256, 16), (250, 58), (16, 62)], fill=TEAL_M)
    # Diagonal speed stripes
    for sx in (36, 66, 198, 226):
        d.polygon([(sx, 60), (sx + 14, 18), (sx + 24, 18), (sx + 10, 60)], fill=TEAL_H)

    # Big chunky hand-drawn bitmap lettering via Pillow default/DejaVu fallback scaled pixelated
    font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    try:
        font_big = ImageFont.truetype(font_path, 38)
        font_sub = ImageFont.truetype(font_path, 11)
    except Exception:
        font_big = ImageFont.load_default()
        font_sub = ImageFont.load_default()

    # Render crisp pixel text onto small canvas and blit with thick outline + 3D extrusion
    txt_layer = Image.new("RGBA", (280, 76), CLEAR)
    td = ImageDraw.Draw(txt_layer)
    text = "CRAZY LEG"
    bbox = td.textbbox((0, 0), text, font=font_big)
    tw = bbox[2] - bbox[0]
    tx = (280 - tw) // 2 - 4
    ty = 13
    # 3D drop extrusion
    for off in range(5, 0, -1):
        td.text((tx + off, ty + off), text, font=font_big, fill=OUTLINE)
    # Outer glow border
    for dx in (-2, -1, 0, 1, 2):
        for dy in (-2, -1, 0, 1, 2):
            td.text((tx + dx, ty + dy), text, font=font_big, fill=OUTLINE)
    td.text((tx, ty), text, font=font_big, fill=GOLD_M)
    # Upper gradient highlight
    hi_mask = Image.new("RGBA", (280, 76), CLEAR)
    hd = ImageDraw.Draw(hi_mask)
    hd.text((tx, ty), text, font=font_big, fill=GOLD_H)
    hi_arr = hi_mask.load()
    tl_arr = txt_layer.load()
    for y in range(76):
        if y < ty + 20:
            for x in range(280):
                if hi_arr[x, y][3] > 180:
                    tl_arr[x, y] = GOLD_H if y > ty + 8 else WHITE
    im.alpha_composite(txt_layer)

    # Subtitle ribbon
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([54, 52, 224, 69], radius=4, fill=RED_M, outline=OUTLINE, width=2)
    sb = d.textbbox((0, 0), "HOUSE-CLEANING BLITZ!", font=font_sub)
    sw = sb[2] - sb[0]
    d.text(((280 - sw) // 2, 54), "HOUSE-CLEANING BLITZ!", font=font_sub, fill=WHITE)
    # Little decorative sneaker stamp on far bottom-right
    draw_sneaker(d, 250, 56, scale=1.05, kick_angle=1.0)
    save_img(im, "assets/sprites/ui/title_logo.png")

    # Mom's red minivan (28x16)
    im = Image.new("RGBA", (28, 16), CLEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([2, 3, 24, 12], radius=2, fill=RED_M)
    d.rectangle([4, 4, 21, 6], fill=RED_H)
    # Windows
    d.rectangle([5, 5, 10, 8], fill=BLUE_H)
    d.rectangle([12, 5, 17, 8], fill=BLUE_H)
    d.polygon([(19, 5), (23, 8), (19, 8)], fill=BLUE_H)
    # Headlight & bumper
    d.rectangle([24, 9, 25, 11], fill=GOLD_H)
    d.rectangle([1, 10, 26, 12], fill=GRAY_L)
    # Wheels
    for wx in (7, 20):
        d.ellipse([wx - 2, 10, wx + 2, 14], fill=OUTLINE)
        d.point([(wx, 12)], fill=GRAY_L)
    save_img(add_outline(im), "assets/sprites/ui/mom_car.png")

    save_img(draw_mom_portrait(False), "assets/sprites/ui/mom_surprised.png")
    save_img(draw_mom_portrait(True), "assets/sprites/ui/mom_mad.png")

    # Tiny store icon (16x16)
    im = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 6, 13, 14], fill=CREAM)
    for x in range(2, 14, 4):
        d.rectangle([x, 3, x + 1, 6], fill=RED_M)
        d.rectangle([x + 2, 3, x + 3, 6], fill=WHITE)
    d.rectangle([6, 9, 9, 14], fill=BLUE_M)
    save_img(add_outline(im), "assets/sprites/ui/store_icon.png")

    # Tiny house icon (16x16)
    im = Image.new("RGBA", (16, 16), CLEAR)
    d = ImageDraw.Draw(im)
    d.polygon([(1, 7), (8, 1), (14, 7)], fill=RED_M)
    d.rectangle([3, 7, 12, 14], fill=CREAM)
    d.rectangle([6, 9, 9, 14], fill=WOOD_M)
    d.rectangle([4, 9, 5, 11], fill=BLUE_H)
    d.rectangle([10, 9, 11, 11], fill=BLUE_H)
    save_img(add_outline(im), "assets/sprites/ui/house_icon.png")


def make_app_icon():
    # Crisp 32x32 spring sneaker badge upscaled cleanly to 128x128
    base = Image.new("RGBA", (32, 32), CLEAR)
    d = ImageDraw.Draw(base)
    d.rounded_rectangle([1, 1, 30, 30], radius=6, fill=TEAL_M, outline=OUTLINE, width=2)
    d.rounded_rectangle([4, 4, 27, 27], radius=4, fill=TEAL_H)
    d.pieslice([4, 14, 28, 36], start=180, end=360, fill=BLUE_D)
    draw_spring(d, 7, 24, 15, 16, coils=3, amp=2.2, glow=True)
    draw_sneaker(d, 19, 14, scale=1.05, kick_angle=1.0)
    icon = base.resize((128, 128), Image.NEAREST)
    save_img(icon, "icon.png")


# ---------------- CONTACT SHEET (SCRATCH) ----------------

def make_contact_sheet():
    scratch_path = Path(
        "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/"
        "72cfcdea-779f-4b1e-b56a-e4f88db133f8/scratch/sprite_contact_sheet.png"
    )
    ensure_dir(scratch_path.parent)
    sheet = Image.new("RGBA", (720, 460), (54, 62, 78, 255))
    d = ImageDraw.Draw(sheet)

    def place(rel, x, y, scale=2, label=""):
        p = ROOT / rel
        if not p.exists():
            return
        sp = Image.open(p).convert("RGBA")
        up = sp.resize((sp.width * scale, sp.height * scale), Image.NEAREST)
        sheet.alpha_composite(up, (x, y))
        if label:
            d.text((x, y + up.height + 2), label, fill=WHITE)

    place("assets/sprites/player/player_crazy_leg.png", 12, 12, scale=1, label="player_crazy_leg (4x4)")
    place("assets/sprites/player/kick_fx.png", 230, 12, scale=1, label="kick_fx")
    place("assets/sprites/ui/title_logo.png", 230, 62, scale=1, label="title_logo")
    place("assets/sprites/ui/mom_surprised.png", 530, 12, scale=1, label="mom_ok")
    place("assets/sprites/ui/mom_mad.png", 590, 12, scale=1, label="mom_mad")
    place("assets/sprites/ui/mom_car.png", 650, 20, scale=2, label="car")

    # Objects row
    objs = [
        ("assets/sprites/objects/coffee_table.png", "coffee"),
        ("assets/sprites/objects/dining_table.png", "dining"),
        ("assets/sprites/objects/lamp_table.png", "lamp"),
        ("assets/sprites/objects/tv_crt.png", "tv"),
        ("assets/sprites/objects/soccer_ball.png", "soccer"),
        ("assets/sprites/objects/basketball.png", "bball"),
        ("assets/sprites/objects/beach_ball.png", "beach"),
        ("assets/sprites/objects/teddy_bear.png", "bear"),
        ("assets/sprites/objects/toy_robot.png", "robot"),
        ("assets/sprites/objects/toy_truck.png", "truck"),
        ("assets/sprites/objects/skateboard.png", "skate"),
    ]
    ox = 16
    for rel, lbl in objs:
        place(rel, ox, 224, scale=2 if "dining" in rel else 2, label=lbl)
        ox += 62 if "coffee" not in rel and "dining" not in rel else (106 if "dining" in rel else 82)

    # Animals row
    place("assets/sprites/objects/cat_sheet.png", 16, 304, scale=2, label="cat_sheet")
    place("assets/sprites/objects/hamster_ball_sheet.png", 180, 304, scale=2, label="hamster")
    place("assets/sprites/objects/corgi_sheet.png", 280, 304, scale=2, label="corgi_sheet")
    place("assets/sprites/objects/bunny_sheet.png", 444, 304, scale=2, label="bunny_sheet")
    place("assets/sprites/objects/parachute.png", 584, 304, scale=2, label="chute")

    # Environment row
    place("assets/sprites/environment/floor_wood.png", 16, 376, scale=2, label="wood")
    place("assets/sprites/environment/floor_kitchen.png", 90, 376, scale=2, label="kitch")
    place("assets/sprites/environment/grass_yard.png", 164, 376, scale=2, label="grass")
    place("assets/sprites/environment/window_h_intact.png", 240, 384, scale=2, label="win_ok")
    place("assets/sprites/environment/window_h_cracked.png", 348, 384, scale=2, label="win_crk")
    place("assets/sprites/environment/window_h_broken.png", 456, 384, scale=2, label="win_brk")
    place("assets/sprites/environment/rug_living.png", 570, 376, scale=1, label="rug")

    sheet.save(scratch_path)
    print(f"Saved contact sheet: {scratch_path}")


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
    rng = random.Random(99)

    # 1. Light kick (snappy whoosh + pop)
    n = int(SR * 0.14)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 28.0)
        freq = 320.0 * math.exp(-t * 14.0) + 75.0
        ph += freq / SR
        out.append((math.sin(ph * math.tau) * 0.65 + (rng.random() * 2 - 1) * 0.35 * math.exp(-t * 40)) * env * 0.8)
    save_wav("assets/audio/sfx_kick_light.wav", out)

    # 2. Heavy spring mega-kick (boing + punchy boom!)
    n = int(SR * 0.32)
    out = []
    ph1 = 0.0
    ph2 = 0.0
    for i in range(n):
        t = i / SR
        env = math.exp(-t * 8.5)
        punch = math.sin(ph1 * math.tau) * math.exp(-t * 18.0)
        ph1 += (180.0 * math.exp(-t * 16.0) + 52.0) / SR
        boing_f = 220.0 + 170.0 * math.sin(t * 58.0) * math.exp(-t * 5.0)
        ph2 += boing_f / SR
        boing = tri(ph2) * 0.45 * math.exp(-t * 7.0)
        crunch = (rng.random() * 2 - 1) * 0.45 * math.exp(-t * 28.0)
        out.append((punch * 0.65 + boing + crunch) * 0.85)
    save_wav("assets/audio/sfx_kick_heavy.wav", out)

    # 3. Charge loop (seamless rising spring-tension hum)
    n = int(SR * 0.5)
    out = []
    for i in range(n):
        t = i / SR
        # Integer cycles across 0.5s for click-free looping!
        wobble = math.sin(t * 16.0 * math.tau) * 0.25 + 0.75
        s = (sq(t * 140.0, 0.35) * 0.22 + tri(t * 280.0) * 0.25) * wobble
        out.append(s * 0.45)
    save_wav("assets/audio/sfx_charge_loop.wav", out)

    # 4. Hop dash
    n = int(SR * 0.16)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += (260.0 + t * 1800.0) / SR
        noise = (rng.random() * 2 - 1) * 0.4 * math.exp(-t * 18.0)
        out.append((tri(ph) * 0.35 + noise) * math.exp(-t * 12.0))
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

    # 6. Glass shatter (BIG satisfying crash!)
    n = int(SR * 0.48)
    out = []
    tinkle_freqs = [2800, 3450, 4120, 4780, 5600, 6200]
    for i in range(n):
        t = i / SR
        crash = (rng.random() * 2 - 1) * math.exp(-t * 12.0) * 0.55
        tinkles = 0.0
        for idx, f in enumerate(tinkle_freqs):
            delay = idx * 0.025
            if t >= delay:
                dt = t - delay
                tinkles += math.sin(dt * f * math.tau) * math.exp(-dt * 18.0) * 0.14
        out.append((crash + tinkles) * 0.9)
    save_wav("assets/audio/sfx_glass_shatter.wav", out)

    # 7. Bounce thump
    n = int(SR * 0.12)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += (190.0 * math.exp(-t * 14.0) + 60.0) / SR
        out.append(math.sin(ph * math.tau) * math.exp(-t * 22.0) * 0.65)
    save_wav("assets/audio/sfx_bounce.wav", out)

    # 8. Pet comical boing!
    n = int(SR * 0.30)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        f = 340.0 + 380.0 * (1.0 - math.exp(-t * 10.0)) + math.sin(t * 50.0) * 65.0 * math.exp(-t * 4.0)
        ph += f / SR
        out.append(tri(ph) * math.exp(-t * 7.0) * 0.68)
    save_wav("assets/audio/sfx_pet_boing.wav", out)

    # 9. Score pop chime
    n = int(SR * 0.22)
    out = []
    for i in range(n):
        t = i / SR
        f = 587.3 if t < 0.08 else 880.0
        out.append((sq(t * f, 0.25) * 0.35 + tri(t * f) * 0.25) * math.exp(-t * 11.0))
    save_wav("assets/audio/sfx_score_pop.wav", out)

    # 10. Timer tick
    n = int(SR * 0.09)
    out = []
    for i in range(n):
        t = i / SR
        out.append(sq(t * 1046.5, 0.5) * math.exp(-t * 40.0) * 0.45)
    save_wav("assets/audio/sfx_timer_tick.wav", out)

    # 11. Stage Win fanfare!
    notes = [(523.25, 0.11), (659.25, 0.11), (783.99, 0.11), (1046.5, 0.35)]
    out = []
    for freq, dur in notes:
        cnt = int(SR * dur)
        for i in range(cnt):
            t = i / SR
            env = min(1.0, t * 80.0) * math.exp(-t * 3.8)
            s = sq(t * freq, 0.25) * 0.35 + tri(t * freq * 0.5) * 0.3 + math.sin(t * freq * 1.5 * math.tau) * 0.12
            out.append(s * env * 0.8)
    save_wav("assets/audio/sfx_win.wav", out)

    # 12. Mom Caught You lose stinger!
    notes = [(392.0, 0.18), (369.99, 0.18), (349.23, 0.18), (261.63, 0.48)]
    out = []
    for freq, dur in notes:
        cnt = int(SR * dur)
        for i in range(cnt):
            t = i / SR
            vib = math.sin(t * 28.0) * 4.0 if dur > 0.3 else 0.0
            env = math.exp(-t * 2.8)
            out.append((sq(t * (freq + vib), 0.45) * 0.4 + tri(t * (freq * 0.5)) * 0.25) * env * 0.72)
    save_wav("assets/audio/sfx_lose.wav", out)

    # 13. Upbeat 16s GBA/Saturn funk-arcade loop ("House Blitz" @ 120 BPM, 32 eighth-notes per 8s * 2)
    bpm = 135.0
    step_s = 60.0 / bpm / 2.0  # 1/8 note
    total_steps = 64  # 8 bars, ~14.2s seamless loop
    n_total = int(total_steps * step_s * SR)
    bgm = [0.0] * n_total

    def midi_to_hz(m):
        return 440.0 * (2.0 ** ((m - 69) / 12.0))

    # Catchy C-major/mixolydian funky bassline (8-bar loop)
    bass_pat = [
        48, -1, 48, 55, 52, -1, 55, 57,
        53, -1, 53, 60, 57, -1, 55, 53,
        48, -1, 48, 55, 52, -1, 55, 58,
        55, -1, 53, 52, 50, -1, 55, -1,
    ] * 2

    # Playful arcade lead riff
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

        # Funky bass
        bn = bass_pat[step]
        if bn > 0:
            bf = midi_to_hz(bn)
            benv = math.exp(-st * 7.5)
            s += tri(t * bf) * benv * 0.28

        # Bouncy lead
        ln = lead_pat[step]
        if ln > 0:
            lf = midi_to_hz(ln)
            lenv = min(1.0, st * 90.0) * math.exp(-st * 6.0)
            s += sq(t * lf, 0.25) * lenv * 0.14

        # Kick drum on beats 0, 4, 8, ...
        if step % 4 == 0:
            kf = 120.0 * math.exp(-st * 28.0) + 46.0
            s += math.sin(st * kf * math.tau) * math.exp(-st * 18.0) * 0.24
        # Snare/clap on backbeats 2, 6, ...
        elif step % 4 == 2:
            s += (rng.random() * 2 - 1) * math.exp(-st * 26.0) * 0.12
        # Crisp hi-hat offbeats
        elif step % 2 == 1:
            s += (rng.random() * 2 - 1) * math.exp(-st * 45.0) * 0.05

        bgm[i] = max(-0.92, min(0.92, s))
    save_wav("assets/audio/bgm_house_blitz.wav", bgm)


def main():
    ensure_dir(SPRITES_DIR)
    ensure_dir(AUDIO_DIR)
    make_player_sheet()
    make_kick_fx()
    make_coffee_table()
    make_dining_table()
    make_lamp_table()
    make_tv_crt()
    make_soccer_ball()
    make_basketball()
    make_beach_ball()
    make_teddy_bear()
    make_toy_robot()
    make_toy_truck()
    make_skateboard()
    make_cat_sheet()
    make_hamster_ball_sheet()
    make_corgi_sheet()
    make_bunny_sheet()
    make_parachute()
    make_tiles()
    make_props()
    make_windows()
    make_ui_assets()
    make_app_icon()
    make_contact_sheet()
    make_audio()
    print("All Crazy Leg sprites & audio generated successfully!")


if __name__ == "__main__":
    main()
