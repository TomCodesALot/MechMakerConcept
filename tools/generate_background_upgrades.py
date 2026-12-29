#!/usr/bin/env python3
"""
M1 Pixel-Art Background & Map Generator (Pure Python + PIL, zero numpy).
Generates:
  - Upgraded 640x360 Sector Dossier sprites:
      spr_loc_earth_granite, spr_loc_mars_redoubt
  - Upgraded 1376x768 Strategic Theater Maps:
      spr_map_earth_theater, spr_map_space_theater, spr_map_mars_theater
  - New 683x384 War Map, Arena, and 2D Duel Clash Backdrops:
      spr_bg_warmap_deck
      spr_bg_arena_{earth_badlands,coastal_water,deep_space,mars_slag,hephaestus_hull}
      spr_bg_duel_{earth_badlands,coastal_water,deep_space,mars_slag,hephaestus_hull}
  - Registers all 11 new spr_bg_* assets in MechMakerConcept.yyp.

All artwork adheres to GBA Super Robot Taisen (OG/OG2/J) + Front Mission 16-bit
pixel-art conventions: ordered Bayer 4x4 dithering, #141822 crisp ink outlines,
top-left 45-degree cel-shading, strict luminance budgets, and 100% Gate-5 original IP.
"""

import json
import math
import os
import random
import re
import uuid
from PIL import Image, ImageDraw

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPRITES_DIR = os.path.join(REPO_ROOT, "sprites")
YYP_PATH = os.path.join(REPO_ROOT, "MechMakerConcept.yyp")

INK = (20, 24, 34)  # #141822 canonical dark outline

BAYER4 = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)

NEW_BG_SPRITES = [
    "spr_bg_warmap_deck",
    "spr_bg_arena_earth_badlands",
    "spr_bg_arena_coastal_water",
    "spr_bg_arena_deep_space",
    "spr_bg_arena_mars_slag",
    "spr_bg_arena_hephaestus_hull",
    "spr_bg_duel_earth_badlands",
    "spr_bg_duel_coastal_water",
    "spr_bg_duel_deep_space",
    "spr_bg_duel_mars_slag",
    "spr_bg_duel_hephaestus_hull",
]


# =============================================================================
# PURE PYTHON DETERMINISTIC NOISE, SPHERE SHADING & BAYER DITHERING
# =============================================================================

def clamp_byte(v):
    return 0 if v < 0 else (255 if v > 255 else int(v))


def lerp(a, b, t):
    return a + (b - a) * t


def smoothstep(edge0, edge1, x):
    if edge1 == edge0:
        return 0.0
    t = (x - edge0) / (edge1 - edge0)
    t = 0.0 if t < 0.0 else (1.0 if t > 1.0 else t)
    return t * t * (3.0 - 2.0 * t)


def make_perm(seed):
    rng = random.Random(seed)
    p = list(range(256))
    rng.shuffle(p)
    return p + p


def _sstep(t):
    return t * t * (3.0 - 2.0 * t)


def value_noise(x, y, perm):
    xi = int(math.floor(x))
    yi = int(math.floor(y))
    xf = x - xi
    yf = y - yi
    xi &= 255
    yi &= 255
    u = _sstep(xf)
    v = _sstep(yf)

    aa = perm[(perm[xi] + yi) & 255] / 255.0
    ba = perm[(perm[(xi + 1) & 255] + yi) & 255] / 255.0
    ab = perm[(perm[xi] + ((yi + 1) & 255)) & 255] / 255.0
    bb = perm[(perm[(xi + 1) & 255] + ((yi + 1) & 255)) & 255] / 255.0

    x1 = aa + (ba - aa) * u
    x2 = ab + (bb - ab) * u
    return x1 + (x2 - x1) * v


def fbm(x, y, perm, octaves=4, lacunarity=2.05, gain=0.5):
    total = 0.0
    amp = 1.0
    norm = 0.0
    freq = 1.0
    for _ in range(octaves):
        total += value_noise(x * freq, y * freq, perm) * amp
        norm += amp
        amp *= gain
        freq *= lacunarity
    return total / norm


def bayer_pick(palette, t, x, y):
    """Pick discrete palette color using 4x4 ordered Bayer dithering."""
    n = len(palette)
    if n <= 1:
        return palette[0]
    t = 0.0 if t < 0.0 else (0.9999 if t >= 1.0 else t)
    scaled = t * (n - 1)
    idx = int(scaled)
    frac = scaled - idx
    threshold = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
    if frac > threshold and idx + 1 < n:
        idx += 1
    return palette[idx]


def upscale_2x_crop(low_img, target_w, target_h):
    up = low_img.resize((low_img.width * 2, low_img.height * 2), Image.Resampling.NEAREST)
    if up.width != target_w or up.height != target_h:
        up = up.crop((0, 0, target_w, target_h))
    return up.convert("RGBA")


def draw_panel_box(draw, x0, y0, x1, y1, base, hi, sh, outline=INK, rivets=True):
    """Crisp GBA-style cel-shaded armored plate with top-left highlight & bottom-right shadow."""
    if x1 <= x0 or y1 <= y0:
        return
    draw.rectangle([x0, y0, x1, y1], fill=base, outline=outline)
    if x1 - x0 >= 3 and y1 - y0 >= 3:
        draw.line([(x0 + 1, y0 + 1), (x1 - 1, y0 + 1)], fill=hi)
        draw.line([(x0 + 1, y0 + 1), (x0 + 1, y1 - 1)], fill=hi)
        draw.line([(x0 + 1, y1 - 1), (x1 - 1, y1 - 1)], fill=sh)
        draw.line([(x1 - 1, y0 + 1), (x1 - 1, y1 - 1)], fill=sh)
    if rivets and (x1 - x0) >= 10 and (y1 - y0) >= 8:
        for rx in (x0 + 3, x1 - 3):
            for ry in (y0 + 3, y1 - 3):
                draw.point((rx, ry), fill=sh)


def draw_lit_windows(draw, x0, y0, cols, rows, cw, ch, gap_x, gap_y, lit_col, dim_col, rng):
    for r in range(rows):
        for c in range(cols):
            wx = x0 + c * (cw + gap_x)
            wy = y0 + r * (ch + gap_y)
            col = lit_col if rng.random() < 0.72 else dim_col
            draw.rectangle([wx, wy, wx + cw - 1, wy + ch - 1], fill=col)


def draw_hazard_bar(draw, x0, y0, x1, y1, c_yel, c_blk, stripe_w=3):
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            col = c_yel if ((x + y) // stripe_w) % 2 == 0 else c_blk
            draw.point((x, y), fill=col)


def draw_starfield(px, w, h, seed, count, max_y=None, brightness_scale=1.0):
    rng = random.Random(seed)
    my = h if max_y is None else min(h, max_y)
    for i in range(count):
        x = rng.randint(0, w - 1)
        y = rng.randint(0, max(0, my - 1))
        roll = rng.random()
        if roll < 0.65:
            b = int(115 * brightness_scale)
            col = (b, int(b * 1.04), int(b * 1.15))
        elif roll < 0.88:
            b = int(165 * brightness_scale)
            col = (int(b * 0.82), int(b * 0.96), clamp_byte(b * 1.1))
        else:
            b = int(195 * brightness_scale)
            col = (b, int(b * 0.88), int(b * 0.72))
        px[x, y] = col
        if i % 19 == 0 and x + 1 < w and y + 1 < my and x - 1 >= 0 and y - 1 >= 0:
            dim = (col[0] // 2, col[1] // 2, col[2] // 2)
            px[x - 1, y] = dim
            px[x + 1, y] = dim
            px[x, y - 1] = dim
            px[x, y + 1] = dim


def draw_3d_planet(px, w, h, cx, cy, pr, sun_vec, lit_pal, dark_col, rim_col, perm, cloud_freq=0.05):
    """Authentic 3D sphere normal lighting so planetary terminators form curved crescents."""
    sx, sy, sz = sun_vec
    sn = math.sqrt(sx * sx + sy * sy + sz * sz)
    sx, sy, sz = sx / sn, sy / sn, sz / sn

    for y in range(max(0, int(cy - pr - 3)), min(h, int(cy + pr + 4))):
        for x in range(max(0, int(cx - pr - 3)), min(w, int(cx + pr + 4))):
            dx = (x - cx) / float(pr)
            dy = (y - cy) / float(pr)
            r2 = dx * dx + dy * dy
            if r2 <= 1.0:
                nz = math.sqrt(max(0.0, 1.0 - r2))
                ndotl = dx * sx + dy * sy + nz * sz
                if ndotl > -0.02:
                    n = fbm(x * cloud_freq, y * cloud_freq * 1.35, perm, octaves=3)
                    t = ndotl * 0.82 + (n - 0.5) * 0.36
                    col = bayer_pick(lit_pal, t, x, y)
                    # Thin atmospheric Fresnel rim on lit hemisphere
                    if nz < 0.28 and ndotl > 0.08:
                        col = rim_col if (x + y) % 2 == 0 else col
                    px[x, y] = col
                else:
                    px[x, y] = dark_col
            elif r2 <= ((pr + 1.8) / float(pr)) ** 2:
                # Subtle atmospheric rim halo on sunlit side
                inv_r = math.sqrt(r2)
                ndotl_edge = (dx / inv_r) * sx + (dy / inv_r) * sy
                if ndotl_edge > 0.0:
                    px[x, y] = rim_col


def compute_luminance_stats(img, y_start=0, y_end=None):
    rgb = img.convert("RGB")
    w, h = rgb.size
    ye = h if y_end is None else min(h, y_end)
    px = rgb.load()
    total = 0
    count = (ye - y_start) * w
    for y in range(y_start, ye):
        for x in range(w):
            r, g, b = px[x, y]
            total += (r + g + b)
    return total / float(max(1, count * 3))


# =============================================================================
# 1. UPGRADED LOCATION THUMBNAILS (640x360 -> drawn at 320x180)
# =============================================================================

def gen_loc_earth_granite():
    W, H = 320, 180
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(101)
    rng = random.Random(101)

    sky_pal = [(22, 32, 48), (30, 44, 66), (42, 60, 86), (58, 78, 106), (76, 98, 126)]
    cloud_pal = [(42, 56, 78), (58, 76, 102), (82, 102, 130)]

    for y in range(95):
        yt = y / 94.0
        for x in range(W):
            n = fbm(x * 0.025, y * 0.05, perm, octaves=3)
            t = yt * 0.78 + (n - 0.5) * 0.45
            col = bayer_pick(sky_pal, t, x, y)
            if y < 65 and n > 0.57:
                col = bayer_pick(cloud_pal, (n - 0.55) * 2.2, x, y)
            px[x, y] = col

    # Distant mountain silhouettes
    for x in range(W):
        mh = int(58 + 14 * math.sin(x * 0.022 + 0.8) + 9 * fbm(x * 0.04, 2.3, perm, 3))
        for y in range(mh, 95):
            shade = (y - mh) / 35.0
            px[x, y] = bayer_pick([(28, 38, 54), (36, 48, 66), (44, 58, 76)], shade, x, y)

    # Massive tiered basalt cliffs
    cliff_pal = [(24, 28, 36), (36, 42, 52), (52, 60, 72), (70, 80, 94), (90, 102, 116)]
    cliff_tops = [0] * W
    for x in range(W):
        if x < 105:
            top_y = int(34 + 6 * math.sin(x * 0.05) + 5 * fbm(x * 0.06, 1.1, perm, 3))
        elif x < 232:
            top_y = int(52 + 5 * fbm(x * 0.07, 4.2, perm, 3))
        else:
            top_y = int(42 + 9 * math.sin((x - 232) * 0.04) + 5 * fbm(x * 0.06, 7.1, perm, 3))
        cliff_tops[x] = top_y
        px[x, top_y] = INK
        for y in range(top_y + 1, 134):
            strata = math.sin(y * 0.28 + fbm(x * 0.05, y * 0.05, perm, 2) * 3.0)
            ridge = fbm(x * 0.08, y * 0.10, perm, 3)
            lit = 0.56 - (x / W) * 0.18 - (y - top_y) / 140.0 + strata * 0.18 + (ridge - 0.5) * 0.45
            col = bayer_pick(cliff_pal, lit, x, y)
            if abs(strata) > 0.94 and (y % 9 == 0):
                col = INK
            px[x, y] = col

    draw = ImageDraw.Draw(img)

    # Grounded Left Cliff Radar Bastion (mounted solidly on cliff_tops[46])
    radar_base_y = cliff_tops[46] + 2
    draw_panel_box(draw, 34, radar_base_y - 10, 62, radar_base_y + 10, (48, 56, 68), (78, 90, 106), (28, 34, 44), rivets=True)
    draw.line([(48, radar_base_y - 10), (48, radar_base_y - 20)], fill=INK, width=2)
    draw.line([(44, radar_base_y - 10), (48, radar_base_y - 18)], fill=(86, 98, 114))
    draw.line([(52, radar_base_y - 10), (48, radar_base_y - 18)], fill=(54, 64, 78))
    draw.ellipse([38, radar_base_y - 26, 56, radar_base_y - 13], fill=(74, 86, 102), outline=INK)
    draw.arc([40, radar_base_y - 24, 54, radar_base_y - 15], start=190, end=350, fill=(144, 162, 184))
    draw.line([(47, radar_base_y - 19), (55, radar_base_y - 24)], fill=(230, 174, 58))

    # Grounded Right Cliff Armored Overwatch Bunker + Lattice Comms Mast
    rb_base = cliff_tops[268] + 18
    draw.polygon([(242, rb_base), (248, rb_base - 24), (294, rb_base - 24), (302, rb_base)], fill=(44, 52, 64), outline=INK)
    draw_panel_box(draw, 250, rb_base - 22, 292, rb_base - 4, (56, 66, 80), (88, 100, 116), (32, 38, 48), rivets=True)
    draw.rectangle([254, rb_base - 17, 288, rb_base - 12], fill=INK)
    draw_lit_windows(draw, 256, rb_base - 16, 5, 1, 5, 3, 1, 0, (240, 178, 62), (76, 62, 40), rng)
    # Lattice comms mast anchored on overwatch roof
    mast_y0 = rb_base - 24
    draw.line([(272, mast_y0), (272, mast_y0 - 26)], fill=INK, width=2)
    draw.line([(267, mast_y0), (272, mast_y0 - 22)], fill=(116, 128, 144))
    draw.line([(277, mast_y0), (272, mast_y0 - 22)], fill=(74, 86, 100))
    draw.line([(266, mast_y0 - 16), (278, mast_y0 - 16)], fill=(128, 142, 160))
    draw.point((272, mast_y0 - 26), fill=(255, 86, 64))

    # Main Subterranean Bunker & Armored Blast Doors (center x=90..232, y=62..132)
    # Side sloping concrete buttress wings
    draw.polygon([(80, 132), (92, 66), (96, 66), (96, 132)], fill=(40, 48, 60), outline=INK)
    draw.polygon([(228, 66), (232, 66), (244, 132), (228, 132)], fill=(32, 38, 48), outline=INK)
    draw_panel_box(draw, 92, 64, 228, 132, (46, 54, 66), (76, 88, 104), (28, 34, 44), rivets=True)
    draw_panel_box(draw, 86, 58, 234, 72, (62, 72, 86), (94, 106, 122), (38, 44, 54), rivets=True)
    # Recessed observation slit bank
    draw.rectangle([104, 75, 216, 84], fill=INK)
    draw_lit_windows(draw, 107, 77, 15, 1, 5, 5, 2, 0, (240, 178, 62), (76, 62, 40), rng)

    # Twin giant armored blast doors with vertical reinforcing ribs
    draw_panel_box(draw, 108, 88, 158, 132, (56, 66, 78), (84, 96, 112), (34, 40, 50), rivets=True)
    draw_panel_box(draw, 162, 88, 212, 132, (56, 66, 78), (84, 96, 112), (34, 40, 50), rivets=True)
    for rx in (124, 141, 178, 195):
        draw.line([(rx, 90), (rx, 126)], fill=INK)
        draw.line([(rx + 1, 90), (rx + 1, 126)], fill=(78, 90, 104))
    draw.rectangle([156, 90, 164, 132], fill=(22, 26, 34))
    draw.rectangle([158, 96, 162, 130], fill=(214, 152, 54))
    draw_hazard_bar(draw, 108, 127, 212, 131, (224, 168, 44), (24, 28, 36), stripe_w=3)

    # Left cliff-embedded turret bunker
    draw_panel_box(draw, 22, 82, 82, 132, (44, 52, 64), (72, 84, 98), (26, 32, 42))
    draw.rectangle([28, 90, 76, 95], fill=INK)
    draw_lit_windows(draw, 31, 91, 6, 1, 5, 3, 2, 0, (100, 220, 240), (38, 62, 74), rng)

    # Floodlight towers & subtle warm light cones
    for lx in (90, 230):
        draw.line([(lx, 132), (lx, 96)], fill=INK, width=2)
        draw.rectangle([lx - 3, 93, lx + 3, 97], fill=(240, 214, 144), outline=INK)
        for dy in range(4, 34):
            hw = int(dy * 0.45)
            for dx in range(-hw, hw + 1):
                xx, yy = lx + dx, 97 + dy
                if 0 <= xx < W and 0 <= yy < H and (xx + yy) % 2 == 0:
                    r, g, b = px[xx, yy]
                    px[xx, yy] = (clamp_byte(r + 14), clamp_byte(g + 12), clamp_byte(b + 6))

    # Foreground Rail-Gantry Tarmac (y=132..180)
    tarmac_pal = [(30, 35, 44), (40, 46, 56), (52, 60, 72)]
    for y in range(132, H):
        yt = (y - 132) / 48.0
        for x in range(W):
            n = fbm(x * 0.12, y * 0.14, perm, 2)
            px[x, y] = bayer_pick(tarmac_pal, 0.3 + yt * 0.4 + (n - 0.5) * 0.35, x, y)
    draw.line([(0, 132), (W - 1, 132)], fill=INK)
    for ry in (146, 151, 164, 170):
        draw.line([(0, ry), (W - 1, ry)], fill=INK)
        draw.line([(0, ry - 1), (W - 1, ry - 1)], fill=(78, 90, 106))
    for tx in range(6, W, 10):
        draw.line([(tx, 146), (tx, 151)], fill=(48, 56, 68))
        draw.line([(tx, 164), (tx, 170)], fill=(48, 56, 68))

    # Overhead Yellow/Gunmetal Rail-Gantry Crane Truss
    draw_panel_box(draw, 14, 98, 22, 145, (148, 106, 34), (212, 164, 58), (88, 62, 22), rivets=False)
    draw_panel_box(draw, 78, 98, 86, 145, (148, 106, 34), (212, 164, 58), (88, 62, 22), rivets=False)
    draw_panel_box(draw, 10, 92, 92, 102, (162, 118, 38), (224, 174, 64), (96, 68, 24), rivets=True)
    for tx in range(16, 84, 12):
        draw.line([(tx, 93), (tx + 8, 101)], fill=INK)
        draw.line([(tx + 8, 93), (tx, 101)], fill=INK)
    draw.line([(50, 102), (50, 118)], fill=INK)
    draw_panel_box(draw, 44, 118, 56, 126, (66, 76, 90), (96, 110, 128), (38, 44, 54), rivets=False)

    # Stacked Alloy Crates & Armored Hauler (right foreground)
    draw_panel_box(draw, 226, 134, 246, 148, (68, 80, 62), (96, 112, 86), (42, 50, 38), rivets=True)
    draw_panel_box(draw, 248, 136, 266, 148, (76, 86, 98), (108, 122, 136), (44, 52, 62), rivets=True)
    draw_panel_box(draw, 234, 124, 252, 135, (142, 102, 36), (196, 148, 58), (86, 60, 20), rivets=False)
    draw_panel_box(draw, 264, 140, 294, 154, (74, 86, 66), (104, 120, 92), (44, 52, 40), rivets=True)
    draw_panel_box(draw, 294, 143, 306, 154, (64, 74, 58), (92, 106, 82), (38, 46, 36), rivets=False)
    draw.rectangle([297, 145, 303, 148], fill=(96, 210, 235))
    for wx in (270, 284, 299):
        draw.ellipse([wx - 3, 152, wx + 3, 158], fill=(26, 30, 36), outline=INK)
        draw.point((wx, 155), fill=(90, 100, 114))

    for bx in range(8, 220, 24):
        draw_panel_box(draw, bx, 168, bx + 20, 178, (54, 62, 74), (82, 94, 110), (32, 38, 46), rivets=False)

    return upscale_2x_crop(img, 640, 360)


def gen_loc_mars_redoubt():
    W, H = 320, 180
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(202)
    rng = random.Random(202)

    sky_pal = [(28, 12, 18), (44, 18, 24), (68, 28, 28), (96, 42, 34), (124, 58, 40)]
    for y in range(105):
        yt = y / 104.0
        for x in range(W):
            n = fbm(x * 0.025, y * 0.04, perm, 3)
            px[x, y] = bayer_pick(sky_pal, yt * 0.85 + (n - 0.5) * 0.35, x, y)

    draw = ImageDraw.Draw(img)

    # Distant Phobos moon (3D shaded) & Orbital Elevator Tether
    draw_3d_planet(
        px, W, H, 44, 24, 9, (-0.7, -0.5, 0.5),
        [(62, 38, 38), (92, 56, 52), (128, 82, 72)], (34, 18, 22), (144, 96, 84), perm, 0.14
    )
    draw.line([(236, 0), (236, 92)], fill=(90, 48, 44), width=2)
    draw.line([(236, 0), (236, 86)], fill=(186, 110, 82), width=1)
    for by in range(8, 84, 14):
        draw.point((236, by), fill=(255, 190, 110))

    # Distant stepped Martian mesa silhouettes
    for x in range(W):
        step = 10 if math.sin(x * 0.045) > 0.2 else 0
        mh = int(68 - step + 5 * fbm(x * 0.05, 1.8, perm, 3))
        for y in range(mh, 108):
            px[x, y] = bayer_pick([(56, 22, 22), (76, 32, 26), (94, 42, 32)], (y - mh) / 38.0, x, y)

    # Spotlight beams
    for bx0, bx1 in ((118, 92), (196, 228)):
        for y in range(28, 95):
            t = (95 - y) / 67.0
            cx = int(lerp(bx0, bx1, t))
            half_w = int(1 + t * 7)
            for x in range(max(0, cx - half_w), min(W, cx + half_w + 1)):
                r, g, b = px[x, y]
                px[x, y] = (clamp_byte(r + 22), clamp_byte(g + 14), clamp_byte(b + 10))

    # Terraced Iron-Oxide Canyon Citadel Walls (y=82..136)
    canyon_pal = [(34, 14, 16), (56, 24, 22), (84, 36, 28), (114, 52, 36), (144, 70, 44)]
    for x in range(W):
        cy = int(86 + 8 * math.cos(x * 0.025) + 6 * fbm(x * 0.06, 5.5, perm, 3))
        px[x, cy] = INK
        for y in range(cy + 1, 136):
            n = fbm(x * 0.07, y * 0.09, perm, 3)
            strata = math.sin(y * 0.34 + n * 2.5)
            lit = 0.52 - (x / W) * 0.16 + strata * 0.22 + (n - 0.5) * 0.4
            px[x, y] = bayer_pick(canyon_pal, lit, x, y)

    # Flared Geothermal Cooling Towers (behind right dome edge, x=212..256)
    for tx in (212, 244):
        pts = [(tx - 10, 68), (tx + 10, 68), (tx + 15, 130), (tx - 15, 130)]
        draw.polygon(pts, fill=(76, 40, 36), outline=INK)
        draw.polygon([(tx - 9, 69), (tx - 2, 69), (tx - 4, 129), (tx - 14, 129)], fill=(112, 58, 46))
        draw.polygon([(tx + 4, 69), (tx + 9, 69), (tx + 14, 129), (tx + 6, 129)], fill=(46, 22, 22))
        draw.polygon(pts, outline=INK)
        draw.rectangle([tx - 11, 66, tx + 11, 70], fill=(138, 74, 52), outline=INK)
        for ry in (86, 104, 120):
            draw.line([(tx - 12, ry), (tx + 12, ry)], fill=INK)
        for sy in range(44, 66):
            spread = int((66 - sy) * 0.45) + 4
            for sx in range(tx - spread, tx + spread):
                if ((sx + sy) % 2 == 0) and rng.random() < 0.55:
                    px[sx, sy] = (146, 98, 86)

    # Pressurized Octagonal Armored Domes anchored into canyon plinth (y -> 132!)
    def draw_octo_dome(cx, cy, rx, ry):
        pts = [
            (cx - rx, cy),
            (cx - int(rx * 0.68), cy - int(ry * 0.8)),
            (cx - int(rx * 0.25), cy - ry),
            (cx + int(rx * 0.25), cy - ry),
            (cx + int(rx * 0.68), cy - int(ry * 0.8)),
            (cx + rx, cy),
            (cx + rx + 4, 132),
            (cx - rx - 4, 132),
        ]
        draw.polygon(pts, fill=(84, 38, 36), outline=INK)
        draw.polygon(
            [pts[0], pts[1], pts[2], (cx - int(rx * 0.15), 130), (cx - rx - 2, 130)],
            fill=(118, 56, 46),
        )
        draw.polygon([pts[1], pts[2], pts[3], (cx, cy - int(ry * 0.45))], fill=(144, 72, 54))
        draw.polygon([pts[3], pts[4], pts[5], pts[6], (cx + int(rx * 0.35), 130)], fill=(52, 24, 24))
        draw.polygon(pts, outline=INK)
        draw.line([pts[2], (cx - int(rx * 0.25), 130)], fill=INK)
        draw.line([pts[3], (cx + int(rx * 0.25), 130)], fill=INK)
        # Foundation plinth band
        draw_panel_box(draw, cx - rx - 4, 118, cx + rx + 4, 132, (64, 32, 30), (96, 48, 42), (38, 18, 18), rivets=True)
        draw_lit_windows(draw, cx - int(rx * 0.55), cy + 2, 6, 1, 3, 3, 2, 0, (255, 110, 56), (110, 38, 32), rng)

    draw_octo_dome(92, 102, 32, 22)
    draw_octo_dome(156, 94, 40, 28)

    # Foreground Canyon Rim & Industrial Slag-Trench Causeway (y=130..180)
    deck_pal = [(26, 16, 18), (38, 22, 24), (52, 30, 30), (68, 38, 34)]
    for y in range(130, H):
        for x in range(W):
            n = fbm(x * 0.10, y * 0.12, perm, 3)
            px[x, y] = bayer_pick(deck_pal, 0.35 + (y - 130) / 80.0 + (n - 0.5) * 0.4, x, y)
    draw.line([(0, 130), (W - 1, 130)], fill=INK)

    # Glowing geothermal slag trench (center-left y=148..162)
    draw.polygon([(40, 148), (186, 148), (200, 162), (26, 162)], fill=(28, 12, 12), outline=INK)
    for x in range(34, 192):
        for y in range(152, 160):
            if fbm(x * 0.15, y * 0.25, perm, 2) > 0.52:
                px[x, y] = (232, 92, 28) if (x + y) % 3 != 0 else (255, 168, 56)

    # Grounded Rusted Gantry Crane on right rim track (bogie at x=270..294, y=132..144)
    draw_panel_box(draw, 272, 84, 282, 138, (108, 48, 32), (148, 72, 46), (64, 28, 20), rivets=False)
    draw_panel_box(draw, 266, 136, 290, 146, (74, 38, 32), (112, 58, 46), (42, 20, 18), rivets=True)
    draw_panel_box(draw, 212, 78, 296, 86, (118, 52, 34), (160, 78, 48), (70, 30, 22), rivets=True)
    for gx in range(216, 292, 10):
        draw.line([(gx, 79), (gx + 6, 85)], fill=INK)
    draw.line([(230, 86), (230, 122)], fill=INK)
    draw_panel_box(draw, 224, 122, 236, 132, (88, 46, 38), (124, 68, 52), (50, 26, 22), rivets=False)

    # Armored redoubt bastion gate & piping (left foreground)
    draw_panel_box(draw, 8, 114, 58, 142, (62, 30, 30), (96, 48, 42), (38, 18, 18), rivets=True)
    draw_hazard_bar(draw, 12, 136, 54, 140, (216, 138, 38), (24, 14, 16), stripe_w=3)
    draw.rectangle([0, 166, W - 1, 174], fill=(48, 26, 26), outline=INK)
    draw.line([(0, 168), (W - 1, 168)], fill=(98, 54, 46))

    return upscale_2x_crop(img, 640, 360)


# =============================================================================
# 2. UPGRADED STRATEGIC THEATER MAPS (1376x768 -> drawn at 688x384)
# =============================================================================

def gen_map_earth_theater():
    """Dedicated Earth Stronghold 16x10 tactical recon terrain canvas (NO globe duplicate)."""
    W, H = 688, 384
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(303)
    perm_river = make_perm(304)

    sea_pal = [(8, 18, 34), (12, 26, 46), (18, 38, 62), (26, 52, 80)]
    land_pal = [(20, 30, 28), (26, 38, 34), (34, 48, 40), (44, 58, 48), (56, 70, 56)]
    ridge_pal = [(48, 58, 52), (62, 74, 66), (80, 92, 80)]

    for y in range(H):
        ny = y / float(H)
        for x in range(W):
            nx = x / float(W)
            base_elev = (
                0.30 * nx
                + 0.14 * math.sin(nx * 4.2 + 0.5)
                - 0.20 * math.exp(-((nx - 0.16) ** 2 + (ny - 0.62) ** 2) / 0.08)
                - 0.15 * math.exp(-((nx - 0.85) ** 2 + (ny - 0.18) ** 2) / 0.05)
                + 0.24 * math.exp(-((nx - 0.56) ** 2 + (ny - 0.44) ** 2) / 0.11)
            )
            detail = fbm(x * 0.012, y * 0.012, perm, octaves=4)
            elev = base_elev + (detail - 0.5) * 0.52

            # Continuous meandering river valley carving through terrain into coastal bay
            river_c = 0.22 + 0.50 * nx + 0.07 * math.sin(nx * 9.0) + (fbm(x * 0.02, y * 0.02, perm_river, 2) - 0.5) * 0.06
            dist_river = abs(ny - river_c)
            if dist_river < 0.036:
                elev -= (0.036 - dist_river) * 8.5

            if dist_river < 0.011:
                col = (14, 34, 58) if dist_river < 0.006 else (24, 54, 82)
            elif elev < 0.28:
                t = elev / 0.28
                col = bayer_pick(sea_pal, t, x, y)
                if 0.262 < elev < 0.28 and (x + y) % 2 == 0:
                    col = (36, 74, 96)  # coastal shoal contour
            elif elev < 0.58:
                t = (elev - 0.28) / 0.30
                col = bayer_pick(land_pal, t, x, y)
                if ((elev * 24.0) % 1.0) < 0.055:
                    col = (clamp_byte(col[0] + 10), clamp_byte(col[1] + 14), clamp_byte(col[2] + 10))
            else:
                elev_tl = base_elev + (fbm((x - 2) * 0.012, (y - 2) * 0.012, perm, octaves=3) - 0.5) * 0.52
                slope = (elev - elev_tl) * 8.0
                t = (elev - 0.58) / 0.32 + slope * 0.35
                col = bayer_pick(ridge_pal, t, x, y)
                if ((elev * 24.0) % 1.0) < 0.06:
                    col = (clamp_byte(col[0] + 12), clamp_byte(col[1] + 14), clamp_byte(col[2] + 12))
            px[x, y] = col

    # Faint 16x10 Stronghold Tactical Coordinate Grid & Crosshair Ticks
    draw = ImageDraw.Draw(img)
    col_tick = (30, 62, 82)
    col_grid = (18, 36, 48)
    step_x = W / 16.0
    step_y = H / 10.0
    for gx_i in range(1, 16):
        gx = int(gx_i * step_x)
        for y in range(0, H, 6):
            px[gx, y] = col_grid
    for gy_i in range(1, 10):
        gy = int(gy_i * step_y)
        for x in range(0, W, 6):
            px[x, gy] = col_grid
    for gx_i in range(1, 16):
        for gy_i in range(1, 10):
            gx = int(gx_i * step_x)
            gy = int(gy_i * step_y)
            draw.line([(gx - 3, gy), (gx + 3, gy)], fill=col_tick)
            draw.line([(gx, gy - 3), (gx, gy + 3)], fill=col_tick)

    return upscale_2x_crop(img, 1376, 768)


def gen_map_space_theater():
    """Clean cislunar/Lagrange orbital radar chart with ZERO baked ships/stations."""
    W, H = 688, 384
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(404)
    rng = random.Random(404)

    neb_pal = [(5, 9, 18), (8, 15, 28), (12, 24, 42), (17, 36, 56), (24, 50, 72)]
    for y in range(H):
        for x in range(W):
            nx = x / float(W)
            ny = y / float(H)
            band = math.exp(-((ny - (0.72 - 0.44 * nx)) ** 2) / 0.08)
            n = fbm(x * 0.011, y * 0.014, perm, octaves=4)
            px[x, y] = bayer_pick(neb_pal, band * 0.55 + (n - 0.45) * 0.65, x, y)

    draw_starfield(px, W, H, seed=405, count=260, brightness_scale=0.85)
    draw = ImageDraw.Draw(img)

    # Faint radar grid & orbital range rings (zero ship clutter)
    grid_col = (14, 34, 52)
    for gx in range(43, W, 43):
        for y in range(0, H, 4):
            px[gx, y] = grid_col
    for gy in range(38, H, 38):
        for x in range(0, W, 4):
            px[x, gy] = grid_col

    # Sweeping orbital trajectory arcs (dashed pixel arcs)
    for r_arc in (165, 255, 350, 445):
        for deg in range(180, 360, 2):
            rad = math.radians(deg)
            ax = int(590 + math.cos(rad) * r_arc)
            ay = int(336 + math.sin(rad) * r_arc * 0.72)
            if 0 <= ax < W and 0 <= ay < H and (deg % 6 != 0):
                px[ax, ay] = (28, 72, 98)

    # Diagonal asteroid debris belt (tiny raw mineral rocks ONLY — zero ships/stations)
    rock_pal = [(38, 44, 54), (58, 66, 78), (82, 92, 108)]
    for i in range(170):
        u = rng.random()
        bx = int(lerp(40, 640, u) + rng.gauss(0, 26))
        by = int(lerp(310, 65, u) + rng.gauss(0, 22))
        if 210 < bx < 470 and 120 < by < 260 and rng.random() < 0.65:
            continue
        rad = rng.choice([1, 1, 2, 2, 3])
        if 4 <= bx < W - 4 and 4 <= by < H - 4:
            draw.ellipse([bx - rad, by - rad, bx + rad, by + rad], fill=rock_pal[i % 3], outline=INK)
            px[bx - max(0, rad - 1), by - max(0, rad - 1)] = (102, 114, 130)

    # Authentic 3D-shaded Earth/Luna Orbital Limb in lower-right (curved crescent terminator!)
    draw_3d_planet(
        px, W, H, 600, 322, 74, (-0.75, -0.58, 0.32),
        [(14, 34, 62), (24, 58, 98), (42, 94, 140), (74, 136, 178)],
        (7, 12, 22), (76, 176, 224), perm, cloud_freq=0.055
    )

    return upscale_2x_crop(img, 1376, 768)


def gen_map_mars_theater():
    """Clean Martian orbital & Tharsis topographic radar chart (NO white glare, NO heavy hexes)."""
    W, H = 688, 384
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(505)

    mars_pal = [
        (24, 10, 12),
        (38, 16, 16),
        (56, 24, 20),
        (78, 34, 24),
        (102, 46, 30),
        (124, 58, 36),
    ]
    polar_pal = [(46, 34, 42), (60, 48, 56), (74, 62, 72)]

    craters = [
        (185, 115, 42),
        (485, 258, 54),
        (560, 145, 28),
        (118, 286, 34),
        (332, 298, 24),
    ]

    for y in range(H):
        ny = y / float(H)
        for x in range(W):
            nx = x / float(W)
            n = fbm(x * 0.013, y * 0.015, perm, octaves=4)
            elev = (
                0.38
                + 0.25 * math.exp(-((nx - 0.28) ** 2 + (ny - 0.44) ** 2) / 0.06)
                + 0.16 * math.exp(-((nx - 0.78) ** 2 + (ny - 0.56) ** 2) / 0.05)
                + (n - 0.5) * 0.55
            )
            # Smoothly tapered Valles Marineris grand canyon rift (zero sharp cutoff!)
            taper = smoothstep(0.22, 0.34, nx) * (1.0 - smoothstep(0.68, 0.80, nx))
            rift_y = 0.49 + 0.04 * math.sin(nx * 14.0) + (fbm(x * 0.03, y * 0.03, perm, 2) - 0.5) * 0.04
            dr = abs(ny - rift_y)
            if taper > 0.0 and dr < 0.045:
                elev -= (0.045 - dr) * 9.5 * taper

            # Rugged noise-warped impact craters with 45-degree rim lighting
            for ccx, ccy, cr in craters:
                dx = x - ccx
                dy = y - ccy
                warp = (fbm(x * 0.05, y * 0.05, perm, 2) - 0.5) * 0.22
                d = math.hypot(dx, dy) / cr + warp
                if d < 1.18:
                    if d < 0.76:
                        elev -= (0.76 - d) * 0.48
                    else:
                        rim = math.exp(-((d - 0.94) ** 2) / 0.016) * 0.26
                        dir_bias = (-dx - dy) / max(1.0, cr) * 0.10
                        elev += rim + dir_bias

            polar_dist = math.hypot((nx - 0.70) * 0.9, (ny + 0.04) * 1.8) + (n - 0.5) * 0.12
            if polar_dist < 0.28:
                col = bayer_pick(polar_pal, 1.0 - polar_dist / 0.28, x, y)
            else:
                col = bayer_pick(mars_pal, elev, x, y)
                if ((elev * 18.0) % 1.0) < 0.045:
                    col = (clamp_byte(col[0] + 10), clamp_byte(col[1] + 6), clamp_byte(col[2] + 4))
            px[x, y] = col

    draw = ImageDraw.Draw(img)
    tick_col = (72, 34, 30)
    grid_col = (44, 20, 18)
    for gx in range(86, W, 86):
        for y in range(0, H, 6):
            px[gx, y] = grid_col
    for gy in range(64, H, 64):
        for x in range(0, W, 6):
            px[x, gy] = grid_col
    for gx in range(86, W, 86):
        for gy in range(64, H, 64):
            draw.line([(gx - 3, gy), (gx + 3, gy)], fill=tick_col)
            draw.line([(gx, gy - 3), (gx, gy + 3)], fill=tick_col)

    return upscale_2x_crop(img, 1376, 768)


# =============================================================================
# 3. WAR MAP COMMAND DECK (683x384 -> drawn at 342x192)
# =============================================================================

def gen_bg_warmap_deck():
    W, H = 342, 192
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(606)
    rng = random.Random(606)

    for y in range(H):
        for x in range(W):
            n = fbm(x * 0.018, y * 0.024, perm, 4)
            px[x, y] = bayer_pick([(6, 10, 18), (9, 15, 28), (13, 22, 40), (18, 32, 54)], 0.25 + (n - 0.45) * 0.65, x, y)

    draw_starfield(px, W, H, seed=607, count=140, max_y=155, brightness_scale=0.75)
    draw = ImageDraw.Draw(img)

    # Authentic 3D sphere terminator on orbital planet in lower-right viewport
    draw_3d_planet(
        px, W, H, 276, 162, 68, (-0.72, -0.58, 0.38),
        [(10, 18, 32), (18, 36, 60), (30, 60, 92)], (7, 12, 20), (46, 114, 158), perm, cloud_freq=0.06
    )

    # Angled Bridge Viewport Struts + Ceiling Truss Ribs
    for sx0, sx1 in ((74, 52), (268, 290)):
        draw.polygon([(sx0, 0), (sx0 + 6, 0), (sx1 + 6, 154), (sx1, 154)], fill=(28, 36, 48), outline=INK)
        draw.line([(sx0 + 1, 0), (sx1 + 1, 153)], fill=(52, 66, 84))

    # Left & Right Angled CIC Steel Bulkhead Wings with Tactical Radar/Wave Displays
    draw.polygon([(0, 0), (54, 0), (34, 154), (0, 166)], fill=(22, 28, 38), outline=INK)
    draw.polygon([(341, 0), (288, 0), (308, 154), (341, 166)], fill=(22, 28, 38), outline=INK)
    draw_panel_box(draw, 4, 24, 36, 66, (16, 22, 32), (44, 56, 72), (12, 16, 24))
    draw.ellipse([8, 29, 32, 53], fill=(10, 26, 38), outline=(36, 122, 156))
    draw.line([(20, 41), (28, 33)], fill=(68, 210, 235))
    draw_lit_windows(draw, 8, 56, 4, 1, 5, 4, 2, 0, (34, 148, 184), (22, 48, 66), rng)

    draw_panel_box(draw, 305, 24, 337, 66, (16, 22, 32), (44, 56, 72), (12, 16, 24))
    for wx in range(309, 334, 4):
        bar_h = rng.randint(4, 16)
        draw.rectangle([wx, 52 - bar_h, wx + 2, 52], fill=(176, 118, 38))
    draw_lit_windows(draw, 309, 56, 4, 1, 5, 4, 2, 0, (210, 148, 48), (52, 38, 24), rng)

    # Upper Bridge Canopy Header & Lower CIC Console Deck
    draw_panel_box(draw, 0, 0, W - 1, 18, (24, 32, 44), (48, 62, 82), (14, 18, 26))
    draw_panel_box(draw, 0, 150, W - 1, H - 1, (20, 26, 36), (44, 56, 74), (12, 16, 24))
    draw.line([(24, 156), (318, 156)], fill=(38, 92, 124))
    for kx in range(36, 310, 28):
        draw_panel_box(draw, kx, 162, kx + 18, 180, (24, 32, 44), (42, 54, 70), (14, 18, 26), rivets=False)
        draw.rectangle([kx + 3, 165, kx + 15, 170], fill=(24, 88, 114) if (kx % 56 != 0) else (120, 82, 30))

    return upscale_2x_crop(img, 683, 384)


# =============================================================================
# 4. TACTICAL ARENA BACKDROPS (683x384, mean RGB <= 55)
# =============================================================================

def gen_bg_arena_earth_badlands():
    W, H = 342, 192
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(701)
    perm2 = make_perm(702)

    pal = [(18, 16, 22), (26, 24, 30), (36, 32, 36), (46, 40, 42), (56, 50, 48)]
    for y in range(H):
        for x in range(W):
            n = fbm(x * 0.024, y * 0.024, perm, 4)
            n_tl = fbm((x - 2) * 0.024, (y - 2) * 0.024, perm, 3)
            # Stepped mesa shelf quantization for crisp Front Mission contour ridges
            shelf = int(n * 5.0) / 5.0
            t = 0.42 + (n - 0.5) * 0.45 + (shelf - 0.4) * 0.45 + (n - n_tl) * 3.5
            col = bayer_pick(pal, t, x, y)
            if abs((n * 5.0) % 1.0 - 0.04) < 0.035:
                col = (16, 14, 18)  # dark cliff step line
            crack = abs(fbm(x * 0.04, y * 0.04, perm2, 3) - 0.5)
            if crack < 0.015:
                col = (14, 12, 16)
            px[x, y] = col

    draw = ImageDraw.Draw(img)
    # Ruined octagonal concrete bunker foundations & tactical rock outcrops
    for bx, by in ((38, 26), (298, 156)):
        pts = [(bx - 16, by - 8), (bx + 10, by - 12), (bx + 20, by), (bx + 14, by + 10), (bx - 12, by + 8)]
        draw.polygon(pts, fill=(32, 32, 38), outline=INK)
        draw.line([pts[0], pts[1], pts[2]], fill=(54, 52, 58))
        draw.rectangle([bx - 6, by - 4, bx + 6, by + 3], fill=(18, 18, 22), outline=INK)
    for cx, cy, rx, ry in ((92, 62, 18, 12), (244, 118, 22, 14), (168, 96, 15, 10)):
        draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], outline=(20, 18, 22))
        draw.arc([cx - rx + 1, cy - ry + 1, cx + rx - 1, cy + ry - 1], start=180, end=330, fill=(58, 52, 50))

    return upscale_2x_crop(img, 683, 384)


def gen_bg_arena_coastal_water():
    W, H = 342, 192
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(711)

    sea_pal = [(10, 22, 38), (14, 30, 50), (18, 40, 62), (24, 50, 74), (32, 62, 86)]
    for y in range(H):
        for x in range(W):
            n = fbm(x * 0.022, y * 0.035, perm, 4)
            swell = math.sin(y * 0.22 + n * 4.0) * 0.14
            shoal = math.exp(-((x / W - 0.16) ** 2 + (y / H - 0.22) ** 2) / 0.06) + math.exp(-((x / W - 0.86) ** 2 + (y / H - 0.82) ** 2) / 0.06)
            t = 0.30 + (n - 0.5) * 0.6 + swell + shoal * 0.35
            col = bayer_pick(sea_pal, t, x, y)
            if 0.68 < t < 0.74 and (x + y) % 3 == 0:
                col = (44, 78, 102)
            px[x, y] = col

    # Stepped rocky basalt headlands & riveted concrete seawall piers with bollards
    draw = ImageDraw.Draw(img)
    draw.polygon([(0, 0), (76, 0), (62, 18), (38, 34), (16, 46), (0, 52)], fill=(24, 30, 38), outline=INK)
    draw.polygon([(0, 0), (54, 0), (42, 14), (16, 28), (0, 32)], fill=(36, 44, 54), outline=INK)
    draw.polygon([(W - 1, H - 1), (W - 84, H - 1), (W - 64, H - 22), (W - 32, H - 38), (W - 1, H - 52)], fill=(24, 30, 38), outline=INK)
    draw.polygon([(W - 1, H - 1), (W - 58, H - 1), (W - 44, H - 16), (W - 18, H - 30), (W - 1, H - 34)], fill=(36, 44, 54), outline=INK)
    for mx, my in ((14, 10), (30, 8), (W - 20, H - 14), (W - 38, H - 12)):
        draw.ellipse([mx - 3, my - 3, mx + 3, my + 3], fill=(48, 58, 70), outline=INK)
        draw.point((mx - 1, my - 1), fill=(72, 86, 102))

    return upscale_2x_crop(img, 683, 384)


def gen_bg_arena_deep_space():
    W, H = 342, 192
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(721)
    rng = random.Random(722)

    neb_pal = [(5, 8, 16), (8, 13, 24), (13, 20, 36), (18, 28, 48), (24, 36, 58)]
    for y in range(H):
        for x in range(W):
            nx = x / float(W)
            ny = y / float(H)
            band = math.exp(-((ny - (0.3 + 0.45 * nx)) ** 2) / 0.12)
            n = fbm(x * 0.018, y * 0.022, perm, 4)
            px[x, y] = bayer_pick(neb_pal, band * 0.5 + (n - 0.45) * 0.65, x, y)

    draw_starfield(px, W, H, seed=723, count=190, brightness_scale=0.80)

    # Authentic 3D-shaded ice/gas moon limb in lower-left corner
    draw_3d_planet(
        px, W, H, 36, 174, 58, (0.52, -0.76, 0.38),
        [(10, 16, 28), (18, 30, 50), (30, 50, 76), (46, 76, 108)],
        (6, 10, 18), (52, 98, 136), perm, cloud_freq=0.06
    )

    draw = ImageDraw.Draw(img)
    for _ in range(18):
        ax = rng.choice([rng.randint(8, 52), rng.randint(W - 56, W - 8)])
        ay = rng.randint(10, H - 10)
        r = rng.choice([2, 3, 4])
        draw.ellipse([ax - r, ay - r, ax + r, ay + r], fill=(32, 38, 48), outline=INK)
        px[ax - 1, ay - 1] = (54, 62, 74)

    return upscale_2x_crop(img, 683, 384)


def gen_bg_arena_mars_slag():
    W, H = 342, 192
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(731)
    perm_crack = make_perm(732)

    slag_pal = [(20, 12, 14), (30, 16, 18), (42, 22, 20), (56, 28, 24), (68, 34, 28)]
    for y in range(H):
        for x in range(W):
            n = fbm(x * 0.024, y * 0.024, perm, 4)
            n_tl = fbm((x - 2) * 0.024, (y - 2) * 0.024, perm, 3)
            shelf = int(n * 4.0) / 4.0
            t = 0.42 + (n - 0.5) * 0.48 + (shelf - 0.4) * 0.42 + (n - n_tl) * 3.0
            col = bayer_pick(slag_pal, t, x, y)
            if abs((n * 4.0) % 1.0 - 0.04) < 0.032:
                col = (16, 10, 12)
            cr = abs(fbm(x * 0.036, y * 0.036, perm_crack, 3) - 0.5)
            if cr < 0.011:
                col = (178, 68, 22)
            elif cr < 0.022:
                col = (96, 32, 18)
            px[x, y] = col

    # Recessed caldera depressions
    draw = ImageDraw.Draw(img)
    for cx, cy, rx, ry in ((76, 52, 20, 13), (262, 138, 24, 15)):
        draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], outline=(16, 10, 12))
        draw.arc([cx - rx + 1, cy - ry + 1, cx + rx - 1, cy + ry - 1], start=180, end=330, fill=(76, 36, 28))

    return upscale_2x_crop(img, 683, 384)


def gen_bg_arena_hephaestus_hull():
    W, H = 342, 192
    img = Image.new("RGB", (W, H))
    px = img.load()

    for y in range(H):
        for x in range(W):
            px[x, y] = (6, 9, 16)
    draw_starfield(px, W, H, seed=742, count=90, brightness_scale=0.75)

    draw = ImageDraw.Draw(img)
    # Chamfered dreadnought dorsal hull silhouette
    hull_poly = [(26, 0), (315, 0), (336, 38), (336, 154), (315, 191), (26, 191), (5, 154), (5, 38)]
    draw.polygon(hull_poly, fill=(24, 30, 42), outline=INK)

    # Varied multi-scale armor slabs (asymmetric & industrial, NOT a boring uniform grid!)
    slabs = [
        (18, 8, 82, 42, True), (84, 8, 158, 42, False), (184, 8, 254, 42, True), (256, 8, 322, 42, False),
        (10, 56, 66, 96, False), (68, 56, 158, 96, True), (184, 56, 272, 96, False), (274, 56, 330, 96, True),
        (10, 98, 94, 134, True), (96, 98, 158, 134, False), (184, 98, 246, 134, True), (248, 98, 330, 134, False),
        (18, 150, 98, 184, False), (100, 150, 158, 184, True), (184, 150, 260, 184, False), (262, 150, 322, 184, True),
    ]
    for x0, y0, x1, y1, tone in slabs:
        base = (30, 38, 50) if tone else (24, 30, 42)
        draw_panel_box(draw, x0, y0, x1, y1, base, (44, 54, 70), (16, 20, 28), rivets=True)

    # Recessed dorsal turret barbettes & missile VLS cells
    for bx, by in ((42, 74), (298, 114)):
        draw.ellipse([bx - 12, by - 12, bx + 12, by + 12], fill=(20, 26, 36), outline=INK)
        draw.ellipse([bx - 8, by - 8, bx + 8, by + 8], fill=(38, 46, 60), outline=INK)
        draw.line([(bx, by), (bx + 14, by - 4)], fill=(58, 70, 88), width=2)

    # Recessed radiator louver trenches & amber hazard stripes
    for ty in (44, 136):
        draw.rectangle([16, ty, 324, ty + 10], fill=(14, 18, 26), outline=INK)
        for lx in range(20, 320, 6):
            draw.line([(lx, ty + 2), (lx, ty + 8)], fill=(42, 52, 66))
        for hx in range(20, 320, 14):
            draw.rectangle([hx, ty - 2, hx + 6, ty - 1], fill=(134, 88, 26))

    # Central spine gantry track with recessed hatches
    draw.rectangle([160, 4, 182, 187], fill=(18, 24, 34), outline=INK)
    draw.line([(165, 4), (165, 187)], fill=(54, 66, 84))
    draw.line([(177, 4), (177, 187)], fill=(54, 66, 84))
    for hy in range(18, 174, 32):
        draw_panel_box(draw, 167, hy, 175, hy + 16, (28, 36, 48), (46, 56, 72), (14, 18, 24), rivets=False)

    return upscale_2x_crop(img, 683, 384)


# =============================================================================
# 5. 2D DUEL CLASH PANORAMIC STAGES (683x384 -> drawn at 342x192)
#    Horizon/Deck strictly at y ~ 98..101 in 192p -> y ~ 196..202 in 384p!
#    Luminance budget: Sky mean RGB <= 65, Ground mean RGB <= 60.
# =============================================================================

def gen_bg_duel_earth_badlands():
    W, H = 342, 192
    HOR = 99  # -> 198 in 384p!
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(801)

    sky_pal = [(22, 22, 36), (32, 30, 48), (44, 38, 56), (58, 48, 64)]
    for y in range(HOR):
        yt = y / float(HOR)
        for x in range(W):
            n = fbm(x * 0.025, y * 0.045, perm, 3)
            px[x, y] = bayer_pick(sky_pal, yt * 0.78 + (n - 0.5) * 0.4, x, y)

    # Layered slate mountain silhouettes
    for x in range(W):
        m1 = int(64 + 11 * math.sin(x * 0.026) + 8 * fbm(x * 0.04, 1.4, perm, 3))
        m2 = int(78 + 7 * math.cos(x * 0.036 + 1.2) + 5 * fbm(x * 0.06, 4.1, perm, 2))
        for y in range(m1, HOR):
            px[x, y] = (28, 28, 40)
        for y in range(m2, HOR):
            px[x, y] = (36, 34, 44) if y - m2 < 2 else (22, 22, 30)

    draw = ImageDraw.Draw(img)
    # Distant ruined concrete viaduct, A-frame lattice radar tower & sloped flak bunker
    draw.rectangle([20, 86, 128, 91], fill=(38, 38, 48), outline=INK)
    for ax in range(24, 124, 18):
        draw.rectangle([ax, 90, ax + 6, HOR - 1], fill=(30, 30, 40), outline=INK)
    # A-frame lattice radar tower
    draw.line([(162, HOR - 1), (168, 66)], fill=INK, width=2)
    draw.line([(174, HOR - 1), (168, 66)], fill=INK, width=2)
    draw.line([(164, 84), (172, 84)], fill=(48, 52, 64))
    draw.line([(166, 75), (170, 75)], fill=(48, 52, 64))
    draw.ellipse([163, 60, 173, 68], fill=(46, 52, 64), outline=INK)
    draw.arc([165, 62, 171, 66], start=190, end=340, fill=(78, 88, 104))
    # Sloped concrete flak pillbox right horizon
    draw.polygon([(242, HOR - 1), (248, 76), (274, 76), (282, HOR - 1)], fill=(36, 38, 46), outline=INK)
    draw.line([(249, 77), (273, 77)], fill=(58, 62, 74))
    draw.rectangle([252, 82, 270, 86], fill=INK)
    draw.line([(268, 78), (282, 70)], fill=(58, 64, 76), width=2)
    draw.line([(266, 76), (280, 68)], fill=INK)

    # Ground tarmac & cracked basalt badlands (y=HOR..191)
    gnd_pal = [(24, 22, 26), (34, 30, 34), (44, 40, 42), (54, 48, 48)]
    for y in range(HOR, H):
        yt = (y - HOR) / float(H - HOR)
        for x in range(W):
            n = fbm(x * 0.04, y * 0.06, perm, 3)
            px[x, y] = bayer_pick(gnd_pal, 0.25 + yt * 0.45 + (n - 0.5) * 0.35, x, y)
    draw.line([(0, HOR), (W - 1, HOR)], fill=INK)
    draw.line([(0, HOR + 1), (W - 1, HOR + 1)], fill=(64, 58, 56))

    # Perspective tarmac slabs, tread ruts, scattered basalt rocks & steel revetments
    for cx_off in (-110, -45, 52, 118):
        draw.line([(W // 2 + int(cx_off * 0.35), HOR + 2), (W // 2 + cx_off, H - 1)], fill=(20, 18, 22))
    for jy in (118, 146, 174):
        draw.line([(0, jy), (W - 1, jy)], fill=(22, 20, 24))
    draw_panel_box(draw, 4, 152, 34, 174, (42, 44, 52), (62, 66, 76), (24, 26, 32), rivets=True)
    draw_panel_box(draw, 306, 154, 338, 176, (42, 44, 52), (62, 66, 76), (24, 26, 32), rivets=True)
    draw.polygon([(52, 178), (64, 168), (78, 174), (72, 184)], fill=(38, 34, 36), outline=INK)
    draw.polygon([(264, 176), (278, 166), (292, 174), (284, 184)], fill=(38, 34, 36), outline=INK)

    return upscale_2x_crop(img, 683, 384)


def gen_bg_duel_coastal_water():
    W, H = 342, 192
    HOR = 99  # -> 198 in 384p!
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(811)

    sky_pal = [(14, 26, 44), (20, 38, 62), (28, 50, 78), (38, 64, 94)]
    for y in range(82):
        yt = y / 82.0
        for x in range(W):
            n = fbm(x * 0.024, y * 0.04, perm, 3)
            px[x, y] = bayer_pick(sky_pal, yt * 0.8 + (n - 0.5) * 0.35, x, y)

    # Distant ocean swell band (y=82..99)
    for y in range(82, HOR):
        yt = (y - 82) / 17.0
        for x in range(W):
            w = math.sin(x * 0.14 + y * 0.7) * 0.25
            px[x, y] = bayer_pick([(14, 36, 58), (22, 52, 80), (34, 72, 102)], yt * 0.7 + w, x, y)

    draw = ImageDraw.Draw(img)
    # Distant offshore armored sea-fortress rig (legs, tiered deck, derrick, warning lights) & sea-wall
    for lx in (58, 86):
        draw.rectangle([lx, 76, lx + 4, 86], fill=(16, 24, 36), outline=INK)
    draw_panel_box(draw, 50, 66, 94, 76, (24, 36, 52), (42, 60, 82), (14, 22, 32), rivets=False)
    draw_panel_box(draw, 58, 56, 80, 66, (28, 42, 60), (46, 66, 88), (16, 24, 36), rivets=False)
    draw.line([(66, 56), (69, 44)], fill=INK, width=2)
    draw.line([(72, 56), (69, 44)], fill=INK, width=2)
    draw.point((69, 44), fill=(255, 110, 48))
    draw.point((63, 61), fill=(230, 172, 68))
    draw.point((68, 61), fill=(230, 172, 68))
    draw.polygon([(228, 84), (234, 74), (312, 74), (318, 84)], fill=(20, 30, 44), outline=INK)
    draw.line([(235, 75), (311, 75)], fill=(42, 60, 82))

    # Wet Dark Basalt & Steel Breakwater Causeway Foreground (y=HOR..191)
    deck_pal = [(18, 28, 38), (26, 38, 50), (34, 48, 62), (42, 58, 74)]
    for y in range(HOR, H):
        yt = (y - HOR) / float(H - HOR)
        for x in range(W):
            n = fbm(x * 0.04, y * 0.05, perm, 3)
            px[x, y] = bayer_pick(deck_pal, 0.25 + yt * 0.4 + (n - 0.5) * 0.35, x, y)

    # Continuous concrete seawall parapet at y=HOR with heavy spaced buttress pilings
    draw.line([(0, HOR - 2), (W - 1, HOR - 2)], fill=INK)
    draw.rectangle([0, HOR - 1, W - 1, HOR + 3], fill=(44, 60, 76), outline=INK)
    for bx in (24, 96, 171, 246, 318):
        draw_panel_box(draw, bx - 7, HOR - 4, bx + 7, HOR + 4, (36, 48, 62), (56, 74, 92), (20, 28, 38), rivets=False)

    # Perspective steel expansion joints & wet reflection puddles on causeway deck
    for jx in (-110, -45, 45, 110):
        draw.line([(W // 2 + int(jx * 0.4), HOR + 4), (W // 2 + jx, H - 1)], fill=(16, 22, 30))
    for jy in (122, 152):
        draw.line([(0, jy), (W - 1, jy)], fill=(18, 26, 36))

    return upscale_2x_crop(img, 683, 384)


def gen_bg_duel_deep_space():
    W, H = 342, 192
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(821)

    neb_pal = [(5, 8, 16), (9, 14, 28), (14, 22, 42), (20, 32, 56), (26, 42, 68)]
    for y in range(H):
        for x in range(W):
            nx = x / float(W)
            ny = y / float(H)
            band = math.exp(-((ny - (0.35 + 0.25 * nx)) ** 2) / 0.10)
            n = fbm(x * 0.018, y * 0.025, perm, 4)
            px[x, y] = bayer_pick(neb_pal, band * 0.52 + (n - 0.45) * 0.65, x, y)

    draw_starfield(px, W, H, seed=823, count=180, brightness_scale=0.85)

    # Authentic 3D-shaded sweeping planetary terminator below stage center
    draw_3d_planet(
        px, W, H, 224, 250, 152, (-0.38, -0.84, 0.39),
        [(8, 14, 24), (16, 28, 48), (26, 48, 76), (40, 74, 108)],
        (5, 9, 16), (56, 134, 182), perm, cloud_freq=0.045
    )

    draw = ImageDraw.Draw(img)
    for ax, ay, r in ((46, 54, 7), (294, 48, 9), (168, 38, 4), (78, 128, 5)):
        draw.ellipse([ax - r, ay - r, ax + r, ay + r], fill=(24, 30, 42), outline=INK)
        draw.arc([ax - r + 1, ay - r + 1, ax + r - 1, ay + r - 1], start=170, end=310, fill=(48, 58, 76))

    return upscale_2x_crop(img, 683, 384)


def gen_bg_duel_mars_slag():
    W, H = 342, 192
    HOR = 99  # -> 198 in 384p!
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(831)
    perm2 = make_perm(832)

    sky_pal = [(26, 11, 16), (42, 18, 22), (58, 24, 24), (76, 32, 28)]
    for y in range(HOR):
        yt = y / float(HOR)
        for x in range(W):
            n = fbm(x * 0.025, y * 0.04, perm, 3)
            px[x, y] = bayer_pick(sky_pal, yt * 0.8 + (n - 0.5) * 0.35, x, y)

    for x in range(W):
        step = 10 if math.sin(x * 0.045) > 0.25 else 0
        mh = int(76 - step + 5 * fbm(x * 0.05, 2.2, perm, 2))
        for y in range(mh, HOR):
            px[x, y] = (46, 20, 20) if y - mh < 3 else (32, 14, 16)
    draw = ImageDraw.Draw(img)
    # Industrial geothermal ore-smelters & reactor silos along horizon
    for bx in (56, 254):
        draw_panel_box(draw, bx, 78, bx + 32, HOR - 1, (38, 20, 22), (58, 30, 30), (22, 12, 14), rivets=False)
        draw.polygon([(bx + 4, 78), (bx + 10, 70), (bx + 22, 70), (bx + 28, 78)], fill=(44, 22, 24), outline=INK)
        draw.rectangle([bx + 8, 60, bx + 12, 70], fill=(38, 20, 22), outline=INK)
        draw.rectangle([bx + 20, 62, bx + 24, 70], fill=(38, 20, 22), outline=INK)
        draw.point((bx + 10, 59), fill=(210, 96, 38))
        draw.point((bx + 22, 61), fill=(210, 96, 38))
        draw.rectangle([bx + 6, 84, bx + 26, 87], fill=(120, 46, 24))

    gnd_pal = [(22, 13, 15), (32, 18, 19), (44, 24, 22), (56, 30, 26)]
    for y in range(HOR, H):
        yt = (y - HOR) / float(H - HOR)
        for x in range(W):
            n = fbm(x * 0.038, y * 0.06, perm, 3)
            col = bayer_pick(gnd_pal, 0.25 + yt * 0.45 + (n - 0.5) * 0.35, x, y)
            cr = abs(fbm(x * 0.045, y * 0.075, perm2, 3) - 0.5)
            if cr < 0.010 and y > HOR + 6:
                col = (184, 72, 24)
            elif cr < 0.020 and y > HOR + 6:
                col = (94, 32, 20)
            px[x, y] = col

    draw.line([(0, HOR), (W - 1, HOR)], fill=INK)
    draw.line([(0, HOR + 1), (W - 1, HOR + 1)], fill=(78, 38, 32))
    draw.polygon([(8, 174), (24, 156), (44, 166), (40, 180)], fill=(38, 22, 22), outline=INK)
    draw.polygon([(298, 172), (318, 158), (336, 170), (328, 182)], fill=(38, 22, 22), outline=INK)

    return upscale_2x_crop(img, 683, 384)


def gen_bg_duel_hephaestus_hull():
    W, H = 342, 192
    HOR = 99  # -> 198 in 384p!
    img = Image.new("RGB", (W, H))
    px = img.load()
    perm = make_perm(841)

    for y in range(HOR):
        for x in range(W):
            n = fbm(x * 0.02, y * 0.03, perm, 3)
            px[x, y] = bayer_pick([(5, 8, 16), (8, 12, 24), (12, 18, 34)], n, x, y)
    draw_starfield(px, W, H, seed=842, count=110, max_y=HOR - 4, brightness_scale=0.80)

    draw = ImageDraw.Draw(img)
    rng = random.Random(843)
    # Colossal USN-X Hephaestus dorsal superstructures along horizon (stepped armor + recessed slit windows + turrets)
    draw.polygon([(22, HOR - 1), (30, 74), (110, 74), (118, HOR - 1)], fill=(28, 34, 46), outline=INK)
    draw_panel_box(draw, 34, 76, 106, HOR - 2, (32, 40, 54), (50, 62, 80), (18, 22, 32), rivets=True)
    draw_panel_box(draw, 48, 56, 92, 74, (36, 44, 60), (58, 70, 92), (20, 24, 34), rivets=True)
    draw.rectangle([52, 61, 88, 65], fill=INK)
    draw_lit_windows(draw, 54, 62, 6, 1, 4, 2, 2, 0, (224, 164, 58), (82, 58, 24), rng)
    draw.line([(70, 56), (70, 38)], fill=INK, width=2)
    draw.line([(65, 46), (75, 46)], fill=(64, 76, 94))
    draw.point((70, 38), fill=(255, 110, 48))

    draw.polygon([(210, HOR - 1), (218, 70), (314, 70), (322, HOR - 1)], fill=(28, 34, 46), outline=INK)
    draw_panel_box(draw, 222, 72, 310, HOR - 2, (32, 40, 54), (50, 62, 80), (18, 22, 32), rivets=True)
    draw_panel_box(draw, 240, 50, 292, 70, (36, 44, 60), (58, 70, 92), (20, 24, 34), rivets=True)
    draw.rectangle([244, 55, 288, 59], fill=INK)
    draw_lit_windows(draw, 246, 56, 7, 1, 4, 2, 2, 0, (72, 210, 240), (28, 64, 78), rng)
    draw.line([(266, 50), (266, 32)], fill=INK, width=2)
    draw.line([(260, 40), (272, 40)], fill=(64, 76, 94))
    draw.point((266, 32), fill=(72, 210, 240))

    # Twin-barrel anti-ship barbette turret along mid-horizon
    draw.polygon([(144, HOR - 1), (150, 82), (184, 82), (190, HOR - 1)], fill=(24, 30, 40), outline=INK)
    draw.line([(160, 84), (178, 75)], fill=(64, 76, 94), width=2)
    draw.line([(164, 86), (182, 77)], fill=(48, 58, 74), width=2)

    # Exterior Titanium Dorsal Deck (y=HOR..191)
    deck_pal = [(20, 26, 36), (28, 36, 48), (36, 46, 60), (46, 56, 72)]
    for y in range(HOR, H):
        yt = (y - HOR) / float(H - HOR)
        for x in range(W):
            n = fbm(x * 0.03, y * 0.05, perm, 2)
            px[x, y] = bayer_pick(deck_pal, 0.28 + yt * 0.35 + (n - 0.5) * 0.22, x, y)

    draw.line([(0, HOR), (W - 1, HOR)], fill=INK)
    draw.line([(0, HOR + 1), (W - 1, HOR + 1)], fill=(64, 78, 98))
    for rx in (-140, -76, -24, 24, 76, 140):
        draw.line([(W // 2 + int(rx * 0.45), HOR + 2), (W // 2 + rx, H - 1)], fill=INK)
    for hy in (114, 134, 160):
        draw.line([(0, hy), (W - 1, hy)], fill=INK)
        draw.line([(0, hy + 1), (W - 1, hy + 1)], fill=(48, 58, 74))

    draw_panel_box(draw, 140, 118, 202, 132, (20, 26, 36), (40, 48, 62), (12, 16, 22))
    draw.line([(12, 146), (330, 146)], fill=(116, 78, 24))

    return upscale_2x_crop(img, 683, 384)


# =============================================================================
# 6. GMS2 .YY / .PNG / .YYP WRITER & SCHEMA PRESERVATION
# =============================================================================

def read_existing_uuids(yy_path):
    """Preserve existing frame & layer UUIDs when updating an existing sprite."""
    with open(yy_path, "r", encoding="utf-8") as f:
        raw = f.read()
    data = json.loads(re.sub(r",(\s*[}\]])", r"\1", raw))
    frame_id = data["frames"][0]["name"]
    layer_id = data["layers"][0]["name"]
    keyframe_id = data["sequence"]["tracks"][0]["keyframes"]["Keyframes"][0]["id"]
    return frame_id, layer_id, keyframe_id


def build_yy_dict(name, width, height, frame_id, layer_id, keyframe_id):
    return {
        "$GMSprite": "v2",
        "%Name": name,
        "bboxMode": 0,
        "bbox_bottom": height - 1,
        "bbox_left": 0,
        "bbox_right": width - 1,
        "bbox_top": 0,
        "collisionKind": 1,
        "collisionTolerance": 0,
        "DynamicTexturePage": False,
        "edgeFiltering": False,
        "For3D": False,
        "frames": [
            {
                "$GMSpriteFrame": "v1",
                "%Name": frame_id,
                "name": frame_id,
                "resourceType": "GMSpriteFrame",
                "resourceVersion": "2.0",
            }
        ],
        "gridX": 0,
        "gridY": 0,
        "height": height,
        "HTile": False,
        "layers": [
            {
                "$GMImageLayer": "",
                "%Name": layer_id,
                "blendMode": 0,
                "displayName": "default",
                "isLocked": False,
                "name": layer_id,
                "opacity": 100.0,
                "resourceType": "GMImageLayer",
                "resourceVersion": "2.0",
                "visible": True,
            }
        ],
        "name": name,
        "nineSlice": None,
        "origin": 0,
        "parent": {
            "name": "MechMakerConcept",
            "path": "MechMakerConcept.yyp",
        },
        "preMultiplyAlpha": False,
        "resourceType": "GMSprite",
        "resourceVersion": "2.0",
        "sequence": {
            "$GMSequence": "v1",
            "%Name": name,
            "autoRecord": True,
            "backdropHeight": 768,
            "backdropImageOpacity": 0.5,
            "backdropImagePath": "",
            "backdropWidth": 1366,
            "backdropXOffset": 0.0,
            "backdropYOffset": 0.0,
            "events": {
                "$KeyframeStore<MessageEventKeyframe>": "",
                "Keyframes": [],
                "resourceType": "KeyframeStore<MessageEventKeyframe>",
                "resourceVersion": "2.0",
            },
            "eventStubScript": None,
            "eventToFunction": {},
            "length": 1.0,
            "lockOrigin": False,
            "moments": {
                "$KeyframeStore<MomentsEventKeyframe>": "",
                "Keyframes": [],
                "resourceType": "KeyframeStore<MomentsEventKeyframe>",
                "resourceVersion": "2.0",
            },
            "name": name,
            "playback": 1,
            "playbackSpeed": 30.0,
            "playbackSpeedType": 0,
            "resourceType": "GMSequence",
            "resourceVersion": "2.0",
            "showBackdrop": True,
            "showBackdropImage": False,
            "timeUnits": 1,
            "tracks": [
                {
                    "$GMSpriteFramesTrack": "",
                    "builtinName": 0,
                    "events": [],
                    "inheritsTrackColour": True,
                    "interpolation": 1,
                    "isCreationTrack": False,
                    "keyframes": {
                        "$KeyframeStore<SpriteFrameKeyframe>": "",
                        "Keyframes": [
                            {
                                "$Keyframe<SpriteFrameKeyframe>": "",
                                "Channels": {
                                    "0": {
                                        "$SpriteFrameKeyframe": "",
                                        "Id": {
                                            "name": frame_id,
                                            "path": f"sprites/{name}/{name}.yy",
                                        },
                                        "resourceType": "SpriteFrameKeyframe",
                                        "resourceVersion": "2.0",
                                    }
                                },
                                "Disabled": False,
                                "id": keyframe_id,
                                "IsCreationKey": False,
                                "Key": 0.0,
                                "Length": 1.0,
                                "resourceType": "Keyframe<SpriteFrameKeyframe>",
                                "resourceVersion": "2.0",
                                "Stretch": False,
                            }
                        ],
                        "resourceType": "KeyframeStore<SpriteFrameKeyframe>",
                        "resourceVersion": "2.0",
                    },
                    "modifiers": [],
                    "name": "frames",
                    "resourceType": "GMSpriteFramesTrack",
                    "resourceVersion": "2.0",
                    "spriteId": None,
                    "trackColour": 0,
                    "tracks": [],
                    "traits": 0,
                }
            ],
            "visibleRange": None,
            "volume": 1.0,
            "xorigin": 0,
            "yorigin": 0,
        },
        "swatchColours": None,
        "swfPrecision": 2.525,
        "textureGroupId": {
            "name": "Default",
            "path": "texturegroups/Default",
        },
        "type": 0,
        "VTile": False,
        "width": width,
    }


def write_sprite(name, img):
    sdir = os.path.join(SPRITES_DIR, name)
    yy_path = os.path.join(sdir, f"{name}.yy")
    os.makedirs(sdir, exist_ok=True)

    if os.path.exists(yy_path) and os.path.getsize(yy_path) > 0:
        try:
            frame_id, layer_id, keyframe_id = read_existing_uuids(yy_path)
        except Exception:
            frame_id = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"mechmaker.{name}.frame0"))
            layer_id = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"mechmaker.{name}.layer0"))
            keyframe_id = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"mechmaker.{name}.keyframe0"))
    else:
        frame_id = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"mechmaker.{name}.frame0"))
        layer_id = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"mechmaker.{name}.layer0"))
        keyframe_id = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"mechmaker.{name}.keyframe0"))

    rgba = img.convert("RGBA")
    w, h = rgba.size

    root_png = os.path.join(sdir, f"{name}.png")
    frame_png = os.path.join(sdir, f"{frame_id}.png")
    layer_dir = os.path.join(sdir, "layers", frame_id)
    layer_png = os.path.join(layer_dir, f"{layer_id}.png")
    os.makedirs(layer_dir, exist_ok=True)

    rgba.save(root_png, "PNG")
    rgba.save(frame_png, "PNG")
    rgba.save(layer_png, "PNG")

    yy_obj = build_yy_dict(name, w, h, frame_id, layer_id, keyframe_id)
    with open(yy_path, "w", encoding="utf-8") as f:
        json.dump(yy_obj, f, indent=2)


def register_new_sprites_in_yyp(names):
    with open(YYP_PATH, "r", encoding="utf-8") as f:
        content = f.read()

    missing = [n for n in names if f'"name":"{n}"' not in content and f'"name": "{n}"' not in content]
    if not missing:
        print("All 11 new spr_bg_* sprites already registered in MechMakerConcept.yyp.")
        return

    anchor = '    {"id":{"name":"spr_comp_head","path":"sprites/spr_comp_head/spr_comp_head.yy",},},'
    if anchor not in content:
        raise RuntimeError("Could not find spr_comp_head anchor in MechMakerConcept.yyp")

    entries = "\n".join(
        f'    {{"id":{{"name":"{n}","path":"sprites/{n}/{n}.yy",}},}},'
        for n in sorted(missing)
    )
    updated = content.replace(anchor, entries + "\n" + anchor, 1)
    with open(YYP_PATH, "w", encoding="utf-8") as f:
        f.write(updated)
    print(f"Registered {len(missing)} new sprites in MechMakerConcept.yyp.")


def main():
    jobs = [
        ("spr_loc_earth_granite", gen_loc_earth_granite),
        ("spr_loc_mars_redoubt", gen_loc_mars_redoubt),
        ("spr_map_earth_theater", gen_map_earth_theater),
        ("spr_map_space_theater", gen_map_space_theater),
        ("spr_map_mars_theater", gen_map_mars_theater),
        ("spr_bg_warmap_deck", gen_bg_warmap_deck),
        ("spr_bg_arena_earth_badlands", gen_bg_arena_earth_badlands),
        ("spr_bg_arena_coastal_water", gen_bg_arena_coastal_water),
        ("spr_bg_arena_deep_space", gen_bg_arena_deep_space),
        ("spr_bg_arena_mars_slag", gen_bg_arena_mars_slag),
        ("spr_bg_arena_hephaestus_hull", gen_bg_arena_hephaestus_hull),
        ("spr_bg_duel_earth_badlands", gen_bg_duel_earth_badlands),
        ("spr_bg_duel_coastal_water", gen_bg_duel_coastal_water),
        ("spr_bg_duel_deep_space", gen_bg_duel_deep_space),
        ("spr_bg_duel_mars_slag", gen_bg_duel_mars_slag),
        ("spr_bg_duel_hephaestus_hull", gen_bg_duel_hephaestus_hull),
    ]

    for name, fn in jobs:
        img = fn()
        write_sprite(name, img)
        mean_all = compute_luminance_stats(img)
        if name.startswith("spr_bg_duel_"):
            sky_mean = compute_luminance_stats(img, 0, 198)
            gnd_mean = compute_luminance_stats(img, 200, 384)
            print(
                f"  [OK] {name:30s} {img.size[0]}x{img.size[1]} | "
                f"mean={mean_all:5.2f} | sky={sky_mean:5.2f} | ground={gnd_mean:5.2f}"
            )
        else:
            print(f"  [OK] {name:30s} {img.size[0]}x{img.size[1]} | mean={mean_all:5.2f}")

    register_new_sprites_in_yyp(NEW_BG_SPRITES)
    print("M1 sprite generation complete (16 assets).")


if __name__ == "__main__":
    main()
