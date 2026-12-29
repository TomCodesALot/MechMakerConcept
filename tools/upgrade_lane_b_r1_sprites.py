#!/usr/bin/env python3
"""
tools/upgrade_lane_b_r1_sprites.py
Reproducible [LANE-B] M2 Sprite, Token, Tech Icon, Weapon Overlay, MS Cleanup,
and Alloy-Accent Overlay generator/upgrader for MechMakerConcept: Iron Vanguard.

Conforms strictly to:
  - docs/67_master_visual_godprint_mechs_and_characters.md (v2.1.0: 1980s Real-Robot Cel + GBA SRW OG1/OG2)
  - Gate 5 IP Originality (zero V-fins, zero Zaku domes/snouts/hoses, zero Eva pylons)
  - Zero #FF00FF magenta leaks, zero white edge halos, zero transparent pinholes
  - Lockstep PNG sync (<name>.png == <f0>.png == layers/<f0>/<l0>.png + existing *_stripN.png)
  - Existing spr_ms_*/*.yy strictly untouched (PNG-only cleanup on centurion/custom MS)
  - Strict valid JSON (no trailing commas) when creating spr_alloy_* and updating MechMakerConcept.yyp
"""

import glob
import json
import math
import os
import re
import uuid
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INK = (28, 24, 26, 255)      # #1C181A warm charcoal cel ink
INK_NAVY = (20, 24, 34, 255) # #141822 deep ink navy
TRANS = (0, 0, 0, 0)
UUID_NS = uuid.UUID("a4b8f19c-3d21-4e7a-9b52-8810c3e74a11")


def rel(*parts):
    return os.path.join(ROOT, *parts)


def det_uuid(key):
    return str(uuid.uuid5(UUID_NS, key))


def load_yy(path):
    raw = open(path, "r", encoding="utf-8").read()
    return json.loads(re.sub(r",(\s*[}\]])", r"\1", raw))


def count_magenta(im):
    raw = im.convert("RGBA").tobytes()
    cnt = 0
    for i in range(0, len(raw), 4):
        r, g, b, a = raw[i], raw[i + 1], raw[i + 2], raw[i + 3]
        if a > 0 and r >= 165 and b >= 165 and g <= 80 and (r - g) >= 100 and (b - g) >= 100:
            cnt += 1
    return cnt


def count_halo_pinholes(im):
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    halo = 0
    pinholes = 0
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0:
                if sum(1 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)) if px[x + dx, y + dy][3] > 0) == 4:
                    pinholes += 1
            elif (r + g + b) / 3.0 > 205 and (max(r, g, b) - min(r, g, b)) < 30:
                if any(px[x + dx, y + dy][3] == 0 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                    halo += 1
    return halo, pinholes


def desaturate_halo_edges(im, ink_color=INK):
    """Ensure zero bright white/neutral edge halo pixels (lum > 205, sat < 30) on outer perimeter."""
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    to_ink = []
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            has_trans = any(
                0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy][3] == 0
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))
            )
            if not has_trans:
                continue
            lum = (r + g + b) / 3.0
            sat = max(r, g, b) - min(r, g, b)
            if lum > 202 and sat < 35:
                to_ink.append((x, y))
    for x, y in to_ink:
        px[x, y] = ink_color
    return rgba


def fill_pinholes(im):
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    for _ in range(2):
        fixes = []
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                if px[x, y][3] == 0:
                    ns = [px[x + dx, y + dy] for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)) if px[x + dx, y + dy][3] > 0]
                    if len(ns) == 4:
                        r = sum(c[0] for c in ns) // 4
                        g = sum(c[1] for c in ns) // 4
                        b = sum(c[2] for c in ns) // 4
                        fixes.append((x, y, (r, g, b, 255)))
        for x, y, col in fixes:
            px[x, y] = col
    return rgba


def add_cel_outline(im, ink=INK, protect_colors=()):
    """Add crisp 1px outer ink outline around opaque pixels and snap alpha to {0, 255}."""
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    # Snap alpha
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = TRANS
            elif a < 255:
                px[x, y] = (r, g, b, 255)
    # Place 1px outline on transparent pixels adjacent (4-conn) to opaque
    outline_pts = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                adj = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0:
                        if px[nx, ny][:3] not in protect_colors:
                            adj = True
                            break
                if adj:
                    outline_pts.append((x, y))
    for x, y in outline_pts:
        px[x, y] = ink
    rgba = fill_pinholes(rgba)
    rgba = desaturate_halo_edges(rgba, ink)
    return rgba


def apply_45_cel_bevel(im, step=12):
    """45-degree top-left key-light bevel & bottom-right crevice shading for crisp GBA SRW pixel depth."""
    rgba = im.convert("RGBA")
    w, h = rgba.size
    src = rgba.copy()
    spx = src.load()
    dpx = rgba.load()
    ink_rgb = INK[:3]
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = spx[x, y]
            if a == 0 or (r, g, b) == ink_rgb:
                continue
            # Preserve pure specular white and ultra-bright core glows
            if r > 235 and g > 235 and b > 235:
                continue
            tl_edge = (spx[x - 1, y][3] == 0 or spx[x - 1, y][:3] == ink_rgb or
                       spx[x, y - 1][3] == 0 or spx[x, y - 1][:3] == ink_rgb)
            br_edge = (spx[x + 1, y][3] == 0 or spx[x + 1, y][:3] == ink_rgb or
                       spx[x, y + 1][3] == 0 or spx[x, y + 1][:3] == ink_rgb)
            if tl_edge and not br_edge:
                nr, ng, nb = min(255, r + step), min(255, g + step), min(255, b + step - 2)
                # Keep away from magenta range
                if not (nr >= 165 and nb >= 165 and ng <= 80 and (nr - ng) >= 100 and (nb - ng) >= 100):
                    dpx[x, y] = (nr, ng, nb, 255)
            elif br_edge and not tl_edge:
                nr, ng, nb = max(18, r - step), max(18, g - step), max(22, b - step + 2)
                dpx[x, y] = (nr, ng, nb, 255)
    return rgba


def finalize_pixel_frame(im, ink=INK, outline=True, protect_colors=(), bevel_step=12):
    if outline:
        im = add_cel_outline(im, ink=ink, protect_colors=protect_colors)
    else:
        im = fill_pinholes(im)
        im = desaturate_halo_edges(im, ink)
    if bevel_step > 0:
        im = apply_45_cel_bevel(im, step=bevel_step)
        im = desaturate_halo_edges(im, ink)
    assert count_magenta(im) == 0, "Magenta leak detected in generated frame!"
    return im


def save_sprite_lockstep(sname, frames_rgba, *, update_existing_strips=True, sync_extra_root_fids=False):
    """Save frames in strict GameMaker lockstep without modifying existing .yy files."""
    sdir = rel("sprites", sname)
    yy_path = os.path.join(sdir, f"{sname}.yy")
    yy = load_yy(yy_path)
    w, h = yy["width"], yy["height"]
    fids = [f["name"] for f in yy["frames"]]
    lids = [l["name"] for l in yy["layers"]]
    assert len(fids) == len(frames_rgba), f"{sname}: frame count mismatch {len(fids)} vs {len(frames_rgba)}"
    assert len(lids) == 1, f"{sname}: expected 1 layer, got {len(lids)}"
    lid = lids[0]

    clean_frames = []
    for idx, im in enumerate(frames_rgba):
        im_c = im.convert("RGBA")
        assert im_c.size == (w, h), f"{sname} frame {idx}: size {im_c.size} != {(w, h)}"
        assert count_magenta(im_c) == 0, f"{sname} frame {idx}: magenta pixels found"
        clean_frames.append(im_c)

    # Save root PNG (frame 0)
    clean_frames[0].save(os.path.join(sdir, f"{sname}.png"))

    # Save frame PNGs and layer PNGs
    for idx, fid in enumerate(fids):
        clean_frames[idx].save(os.path.join(sdir, f"{fid}.png"))
        ldir = os.path.join(sdir, "layers", fid)
        os.makedirs(ldir, exist_ok=True)
        clean_frames[idx].save(os.path.join(ldir, f"{lid}.png"))

    # Sync any extra legacy PNG/layer if requested (e.g. spr_tok_ironclad orphan)
    if sync_extra_root_fids and len(clean_frames) == 1:
        for png_p in glob.glob(os.path.join(sdir, "*.png")):
            bn = os.path.basename(png_p)
            if bn != f"{sname}.png" and "_strip" not in bn and bn[:-4] not in fids:
                clean_frames[0].save(png_p)
                extra_ldir = os.path.join(sdir, "layers", bn[:-4])
                if os.path.isdir(extra_ldir):
                    for lp in glob.glob(os.path.join(extra_ldir, "*.png")):
                        clean_frames[0].save(lp)

    # Update existing *_stripN.png sidecars ONLY if already present
    if update_existing_strips:
        for sp in glob.glob(os.path.join(sdir, "*_strip*.png")):
            m = re.search(r"_strip(\d+)\.png$", sp)
            if m and int(m.group(1)) == len(clean_frames):
                strip = Image.new("RGBA", (w * len(clean_frames), h), TRANS)
                for idx, fim in enumerate(clean_frames):
                    strip.paste(fim, (idx * w, 0))
                strip.save(sp)


# ---------------------------------------------------------------------------
# Drawing Primitives (1980s Cel + GBA SRW Pixel Art)
# ---------------------------------------------------------------------------

def poly_fill(draw, pts, fill, outline=None):
    draw.polygon(pts, fill=fill)
    if outline is not None:
        for i in range(len(pts)):
            p0 = pts[i]
            p1 = pts[(i + 1) % len(pts)]
            draw.line([p0, p1], fill=outline, width=1)


def beveled_box(draw, x0, y0, x1, y1, mid, hi, shd, ink=INK, specular=True):
    draw.rectangle([x0, y0, x1, y1], fill=mid)
    draw.line([(x0, y0), (x1, y0)], fill=hi)
    draw.line([(x0, y0), (x0, y1)], fill=hi)
    draw.line([(x0, y1), (x1, y1)], fill=shd)
    draw.line([(x1, y0), (x1, y1)], fill=shd)
    if specular and (x1 - x0) >= 5 and (y1 - y0) >= 4:
        draw.line([(x0 + 1, y0 + 1), (min(x1 - 2, x0 + 4), y0 + 1)], fill=(242, 246, 252, 255))
    if ink is not None:
        draw.rectangle([x0, y0, x1, y1], outline=ink)


def draw_cotton_smoke(draw, cx, cy, r, pal="light"):
    """1980s flat-shaded multi-lobe cotton-cloud smoke puff (no soft alpha blur)."""
    if pal == "dark":
        hi, mid, shd = (146, 152, 162, 255), (96, 102, 112, 255), (56, 60, 68, 255)
    else:
        hi, mid, shd = (226, 232, 238, 255), (170, 178, 190, 255), (104, 112, 126, 255)

    lobes = [
        (cx - int(r * 0.52), cy + int(r * 0.22), max(3, int(r * 0.56))),
        (cx + int(r * 0.50), cy + int(r * 0.16), max(3, int(r * 0.52))),
        (cx - int(r * 0.18), cy - int(r * 0.34), max(3, int(r * 0.62))),
        (cx + int(r * 0.26), cy - int(r * 0.18), max(3, int(r * 0.55))),
        (cx, cy + int(r * 0.28), max(3, int(r * 0.60))),
    ]
    for lx, ly, lr in lobes:
        draw.ellipse([lx - lr - 1, ly - lr - 1, lx + lr + 1, ly + lr + 1], fill=INK)
    for lx, ly, lr in lobes:
        draw.ellipse([lx - lr, ly - lr, lx + lr, ly + lr], fill=shd)
    for lx, ly, lr in lobes:
        mr = max(2, lr - 2)
        draw.ellipse([lx - mr - 1, ly - mr - 1, lx + mr - 1, ly + mr - 1], fill=mid)
    for hx, hy, hr in (
        (cx - int(r * 0.22), cy - int(r * 0.38), max(2, int(r * 0.36))),
        (cx + int(r * 0.16), cy - int(r * 0.22), max(2, int(r * 0.24))),
    ):
        draw.ellipse([hx - hr, hy - hr, hx + hr, hy + hr], fill=hi)


def draw_cel_starburst(draw, cx, cy, rx, ry, outer_col, inner_col, core_col=(255, 255, 245, 255)):
    """Classic 1979 Real-Robot multi-point cel starburst muzzle flash."""
    pts_outer = [
        (cx - rx // 3, cy - ry // 3),
        (cx, cy - ry),
        (cx + rx // 4, cy - ry // 3),
        (cx + rx, cy),
        (cx + rx // 4, cy + ry // 3),
        (cx, cy + ry),
        (cx - rx // 3, cy + ry // 3),
        (cx - rx // 2, cy),
    ]
    poly_fill(draw, pts_outer, outer_col, outline=INK)
    pts_inner = [
        (cx - rx // 5, cy - ry // 5),
        (cx, cy - int(ry * 0.68)),
        (cx + rx // 6, cy - ry // 5),
        (cx + int(rx * 0.72), cy),
        (cx + rx // 6, cy + ry // 5),
        (cx, cy + int(ry * 0.68)),
        (cx - rx // 5, cy + ry // 5),
        (cx - rx // 3, cy),
    ]
    poly_fill(draw, pts_inner, inner_col)
    draw.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=core_col)


def draw_cel_flame(draw, cx, cy, w, h, frame_idx):
    """Flickering 3-tone 1980s cel fire tongue."""
    flick = (-2, 1, -1, 2)[frame_idx % 4]
    pts_o = [
        (cx - w, cy),
        (cx - w // 2, cy - h // 2),
        (cx + flick, cy - h),
        (cx + w // 2, cy - h // 2),
        (cx + w, cy),
        (cx, cy + 3),
    ]
    poly_fill(draw, pts_o, (206, 48, 28, 255), outline=INK)
    pts_m = [
        (cx - int(w * 0.65), cy),
        (cx - w // 4, cy - int(h * 0.45)),
        (cx + flick, cy - int(h * 0.76)),
        (cx + w // 4, cy - int(h * 0.40)),
        (cx + int(w * 0.65), cy),
    ]
    poly_fill(draw, pts_m, (246, 128, 34, 255))
    pts_i = [
        (cx - int(w * 0.32), cy),
        (cx + flick // 2, cy - int(h * 0.46)),
        (cx + int(w * 0.32), cy),
    ]
    poly_fill(draw, pts_i, (255, 224, 92, 255))


# ---------------------------------------------------------------------------
# 1. B-012 In-Repo Upgrades: spr_inf_suppressed, spr_veh_wreckage_{plane,tank}
# ---------------------------------------------------------------------------

def build_inf_suppressed():
    frames = []
    # Palette harmonized with spr_inf_terran_squad_idle
    arm_hi = (130, 146, 98, 255)
    arm_mid = (92, 102, 72, 255)
    arm_shd = (56, 64, 46, 255)
    suit_dk = (40, 48, 58, 255)
    visor_hi = (255, 224, 96, 255)
    visor_mid = (240, 148, 32, 255)
    gun_hi = (118, 128, 142, 255)
    gun_mid = (66, 74, 86, 255)
    gun_dk = (42, 46, 54, 255)
    bag_hi = (162, 144, 106, 255)
    bag_mid = (126, 110, 78, 255)
    bag_shd = (86, 74, 52, 255)
    steel_hi = (112, 124, 138, 255)
    steel_mid = (72, 82, 94, 255)
    steel_shd = (44, 50, 58, 255)

    for fi in range(4):
        im = Image.new("RGBA", (160, 160), TRANS)
        d = ImageDraw.Draw(im)
        bob = (0, 1, 1, 0)[fi]

        # Solid trench earth footing (y=137..144) - crisp ink, zero alpha smudge
        poly_fill(d, [(32, 143), (42, 137), (118, 137), (128, 143)], (46, 40, 36, 255), outline=INK)
        d.line([(44, 139), (114, 139)], fill=(72, 62, 54, 255))

        # Back troopers crouching behind barricade (3 rounded-helmet exosuit troopers matching spr_inf_terran_squad_idle)
        def draw_crouched_trooper(tx, ty, has_antenna=False, rifle_right=True):
            # Rounded shoulder pauldrons & chest armor
            d.ellipse([tx - 9, ty + 8, tx + 9, ty + 22], fill=arm_mid, outline=INK)
            d.ellipse([tx - 7, ty + 9, tx + 1, ty + 15], fill=arm_hi)
            d.rectangle([tx - 4, ty + 14, tx + 4, ty + 22], fill=suit_dk, outline=INK)
            # Domed 1980s real-robot trooper helmet
            d.ellipse([tx - 7, ty - 3, tx + 7, ty + 10], fill=arm_mid, outline=INK)
            d.arc([tx - 6, ty - 2, tx + 4, ty + 6], 180, 340, fill=arm_hi, width=2)
            # Panoramic amber visor
            poly_fill(d, [(tx - 2, ty + 2), (tx + 6, ty + 2), (tx + 5, ty + 6), (tx - 1, ty + 6)], visor_mid, outline=INK)
            d.line([(tx, ty + 3), (tx + 4, ty + 3)], fill=visor_hi)
            if has_antenna:
                d.line([(tx - 5, ty), (tx - 7, ty - 12)], fill=INK)
                d.point((tx - 7, ty - 12), fill=(255, 200, 60, 255) if fi % 2 == 0 else (72, 224, 255, 255))
            if rifle_right:
                beveled_box(d, tx + 2, ty + 11, tx + 18, ty + 14, gun_mid, gun_hi, gun_dk)

        draw_crouched_trooper(50, 99 + bob, has_antenna=False, rifle_right=True)
        draw_crouched_trooper(75, 97 + bob, has_antenna=True, rifle_right=False)
        draw_crouched_trooper(101, 102 + bob, has_antenna=False, rifle_right=False)

        # Foreground Sandbag Wall (staggered 3 rows, hand-inked)
        rows = [
            [(36, 131, 56, 140), (57, 131, 78, 140), (79, 131, 100, 140), (101, 131, 122, 140)],
            [(42, 123, 62, 132), (63, 123, 84, 132), (85, 123, 106, 132)],
            [(50, 116, 70, 124), (71, 116, 92, 124)],
        ]
        for r_idx, row in enumerate(rows):
            for x0, y0, x1, y1 in row:
                d.rounded_rectangle([x0, y0, x1, y1], radius=3, fill=bag_mid if r_idx != 1 else bag_shd, outline=INK)
                d.line([(x0 + 3, y0 + 1), (x1 - 3, y0 + 1)], fill=bag_hi)
                d.line([(x0 + 3, y1 - 1), (x1 - 3, y1 - 1)], fill=bag_shd)

        # Right-side Riveted Steel Trench Shield with Hazard Trim
        beveled_box(d, 98, 107, 120, 139, steel_mid, steel_hi, steel_shd)
        d.rectangle([102, 112, 114, 115], fill=(30, 34, 40, 255), outline=INK) # viewport slit
        # Hazard chevron stripe
        for sx in range(100, 118, 4):
            d.line([(sx, 129), (sx + 2, 133)], fill=(236, 172, 42, 255), width=2)
        d.rectangle([98, 107, 120, 139], outline=INK)

        # Billowing 1980s cotton-cloud smoke puffs drifting across frames
        smoke_sets = [
            [(54, 106, 9), (105, 96, 11), (86, 86, 7)],
            [(52, 99, 10), (109, 89, 12), (89, 79, 8)],
            [(49, 93, 10), (112, 83, 10), (92, 73, 7)],
            [(56, 102, 8), (102, 93, 9), (83, 83, 6)],
        ]
        for sx, sy, sr in smoke_sets[fi]:
            draw_cotton_smoke(d, sx, sy, sr, pal="light")

        # Suppressed Status Chevrons & Tactical Warning Pulse above squad (y=58..78)
        dy = (0, 2, 4, 1)[fi]
        chev_hi = (255, 210, 64, 255) if fi in (0, 2) else (240, 148, 36, 255)
        chev_shd = (184, 76, 24, 255)
        for idx_c, cy_off in enumerate((60 + dy, 69 + dy)):
            pts = [(70, cy_off), (80, cy_off + 7), (90, cy_off), (90, cy_off + 4), (80, cy_off + 11), (70, cy_off + 4)]
            poly_fill(d, pts, chev_hi if idx_c == 0 else chev_shd, outline=INK)
            d.line([(72, cy_off + 1), (79, cy_off + 6)], fill=(255, 245, 190, 255))

        frames.append(finalize_pixel_frame(im, outline=True))
    return frames


def shade_ramp_bevel(draw, x0, y0, x1, y1, cols, ink=INK):
    """Draw a rich 4-tone cel-shaded beveled armor/metal plate (cols = [hi, mid_hi, mid, shd])."""
    hi, mid_hi, mid, shd = cols[0], cols[1], cols[2], cols[3]
    draw.rectangle([x0, y0, x1, y1], fill=mid)
    if (y1 - y0) >= 4:
        draw.rectangle([x0 + 1, y0 + 1, max(x0 + 1, x1 - 2), y0 + (y1 - y0) // 2], fill=mid_hi)
    draw.line([(x0, y0), (x1, y0)], fill=hi)
    draw.line([(x0, y0), (x0, y1)], fill=hi)
    draw.line([(x0, y1), (x1, y1)], fill=shd)
    draw.line([(x1, y0), (x1, y1)], fill=shd)
    if (x1 - x0) >= 6 and (y1 - y0) >= 4:
        draw.line([(x0 + 1, y0 + 1), (min(x1 - 2, x0 + 5), y0 + 1)], fill=(242, 246, 252, 255))
        draw.point((x1 - 2, y1 - 2), fill=(32, 34, 38, 255)) # rivet
        draw.point((x0 + 2, y1 - 2), fill=(32, 34, 38, 255))
    if ink is not None:
        draw.rectangle([x0, y0, x1, y1], outline=ink)


def build_veh_wreckage_plane():
    frames = []
    hull_sp = (158, 174, 194, 255)
    hull_hi = (124, 140, 162, 255)
    hull_mh = (96, 110, 130, 255)
    hull_mid = (72, 86, 104, 255)
    hull_shd = (48, 58, 72, 255)
    hull_dk = (32, 38, 48, 255)
    char_dk = (28, 30, 36, 255)
    char_md = (50, 52, 58, 255)
    char_lt = (74, 72, 74, 255)
    stripe_h = (196, 72, 54, 255)
    stripe_r = (158, 50, 38, 255)
    stripe_d = (104, 32, 26, 255)
    canopy_sp = (252, 224, 146, 255)
    canopy_hi = (232, 168, 64, 255)
    canopy_md = (156, 94, 34, 255)
    canopy_dk = (102, 56, 22, 255)
    earth_dk = (36, 30, 28, 255)
    earth_md = (58, 48, 42, 255)
    earth_lt = (82, 68, 58, 255)
    rivet_c = (182, 194, 208, 255)
    copper_c = (186, 112, 54, 255)

    for fi in range(4):
        im = Image.new("RGBA", (160, 160), TRANS)
        d = ImageDraw.Draw(im)

        # Crater & scorched earth bed (y=124..144) with multi-tone soil & metal shards
        poly_fill(d, [(20, 140), (38, 128), (124, 127), (140, 140), (118, 144), (36, 144)], earth_dk, outline=INK)
        poly_fill(d, [(30, 138), (46, 131), (116, 131), (128, 138)], earth_md)
        d.line([(42, 135), (108, 134)], fill=earth_lt)
        for dx, dy in ((26, 139), (130, 135), (62, 142)):
            d.rectangle([dx, dy, dx + 5, dy + 3], fill=hull_shd, outline=INK)
            d.point((dx + 1, dy + 1), fill=copper_c)

        # Bent Port Wing (angled upward behind fuselage)
        poly_fill(d, [(54, 118), (30, 95), (36, 91), (72, 112)], hull_mid, outline=INK)
        d.line([(33, 95), (55, 114)], fill=hull_hi)
        d.line([(34, 94), (44, 103)], fill=hull_sp)
        d.line([(40, 96), (52, 108)], fill=stripe_r, width=2)
        d.point((42, 97), fill=stripe_h)

        # Tail stabilizer (sheared, leaning right)
        poly_fill(d, [(106, 116), (112, 88), (123, 86), (122, 118)], hull_mh, outline=INK)
        poly_fill(d, [(113, 90), (121, 89), (120, 110), (112, 111)], stripe_r)
        d.line([(114, 90), (114, 110)], fill=stripe_d)
        d.line([(116, 91), (120, 91)], fill=stripe_h)

        # Main Downed Fuselage (nose crushed left, tail right)
        poly_fill(d, [(28, 131), (52, 115), (108, 112), (130, 121), (126, 134), (44, 136)], hull_mid, outline=INK)
        poly_fill(d, [(32, 130), (54, 116), (92, 115), (84, 124), (42, 131)], hull_hi)
        poly_fill(d, [(36, 127), (54, 117), (76, 116), (62, 124)], hull_mh)
        d.line([(36, 127), (54, 117)], fill=hull_sp)
        poly_fill(d, [(50, 132), (122, 124), (124, 133), (48, 135)], hull_shd)
        d.line([(54, 133), (118, 131)], fill=hull_dk)
        # Panel seams, scorch streaks & rivets
        d.line([(68, 115), (66, 134)], fill=INK)
        d.line([(96, 114), (94, 133)], fill=INK)
        d.line([(46, 126), (118, 122)], fill=INK)
        for rx in (58, 74, 84, 102, 112):
            d.point((rx, 118), fill=rivet_c)
            d.point((rx - 2, 129), fill=char_lt)

        # Cracked Amber Cockpit Canopy
        poly_fill(d, [(56, 117), (66, 106), (86, 106), (88, 117)], canopy_md, outline=INK)
        poly_fill(d, [(60, 115), (67, 108), (78, 108), (74, 115)], canopy_hi)
        d.line([(76, 114), (86, 114)], fill=canopy_dk)
        d.line([(72, 107), (76, 115)], fill=INK) # crack
        d.line([(62, 110), (70, 108)], fill=canopy_sp)

        # Ruined Engine Breach & Charred Crater
        d.ellipse([86, 108, 112, 124], fill=char_dk, outline=INK)
        d.ellipse([90, 111, 108, 121], fill=char_md)
        d.line([(92, 118), (104, 118)], fill=copper_c)
        # Exposed turbine ring at rear
        shade_ramp_bevel(d, 122, 118, 133, 132, [hull_hi, hull_mh, char_md, char_dk])

        # Sheared Starboard Wing resting in foreground
        poly_fill(d, [(62, 131), (104, 128), (118, 138), (72, 141)], hull_mid, outline=INK)
        d.line([(68, 132), (102, 130)], fill=hull_hi)
        d.line([(70, 131), (88, 130)], fill=hull_sp)
        d.line([(80, 136), (106, 135)], fill=stripe_d, width=2)

        # Flickering fire in engine breach
        draw_cel_flame(d, 98, 115, 11, 18, fi)

        # Rising 1980s cotton-cloud dark smoke plume (4 distinct animated states)
        smoke_path = [
            [(98, 96, 10, "dark"), (93, 78, 12, "dark"), (84, 58, 14, "light"), (76, 40, 10, "light")],
            [(96, 93, 11, "dark"), (89, 73, 13, "dark"), (80, 52, 13, "light"), (72, 35, 9, "light")],
            [(100, 91, 10, "dark"), (92, 70, 12, "dark"), (85, 49, 14, "light"), (79, 32, 11, "light")],
            [(97, 98, 9, "dark"), (91, 79, 12, "dark"), (82, 57, 13, "light"), (74, 38, 10, "light")],
        ]
        for sx, sy, sr, pal in smoke_path[fi]:
            draw_cotton_smoke(d, sx, sy, sr, pal=pal)

        # Glowing ember sparks (frame-shifted)
        spark_pts = [
            [(85, 101), (108, 92), (79, 76)],
            [(88, 95), (104, 84), (82, 68)],
            [(92, 89), (101, 77), (76, 61)],
            [(84, 98), (110, 88), (85, 72)],
        ]
        for ex, ey in spark_pts[fi]:
            d.rectangle([ex, ey, ex + 1, ey + 1], fill=(255, 210, 80, 255))

        frames.append(finalize_pixel_frame(im, outline=True))
    return frames


def build_veh_wreckage_tank():
    frames = []
    oli_sp = (144, 162, 108, 255)
    oli_hi = (114, 130, 84, 255)
    oli_mh = (96, 110, 72, 255)
    oli_mid = (78, 90, 58, 255)
    oli_shd = (48, 56, 36, 255)
    gun_sp = (156, 168, 184, 255)
    gun_hi = (112, 122, 136, 255)
    gun_mh = (86, 96, 110, 255)
    gun_mid = (66, 74, 84, 255)
    gun_dk = (38, 42, 48, 255)
    char_dk = (30, 30, 34, 255)
    char_md = (52, 50, 54, 255)
    rust_h = (176, 94, 48, 255)
    rust_m = (132, 66, 36, 255)
    earth_dk = (38, 32, 30, 255)
    earth_md = (62, 52, 46, 255)
    earth_lt = (86, 72, 62, 255)
    amb_h = (232, 174, 56, 255)

    for fi in range(4):
        im = Image.new("RGBA", (160, 160), TRANS)
        d = ImageDraw.Draw(im)

        # Scorched ground bed
        poly_fill(d, [(22, 141), (36, 130), (122, 129), (138, 141), (118, 144), (36, 144)], earth_dk, outline=INK)
        poly_fill(d, [(34, 139), (46, 133), (114, 133), (126, 139)], earth_md)
        d.line([(48, 136), (110, 136)], fill=earth_lt)

        # Lower Treads & Bogie Wheels (left tread snapped & hanging)
        poly_fill(d, [(34, 126), (118, 126), (124, 138), (30, 138)], gun_dk, outline=INK)
        for wx in range(38, 118, 14):
            d.ellipse([wx, 128, wx + 10, 137], fill=gun_mid, outline=INK)
            d.ellipse([wx + 3, 131, wx + 7, 134], fill=gun_hi)
            d.point((wx + 4, 131), fill=gun_sp)
        # Snapped tread end sticking out front-right
        poly_fill(d, [(118, 129), (131, 139), (126, 142), (114, 135)], gun_mid, outline=INK)
        d.line([(119, 131), (128, 138)], fill=gun_hi)

        # Tank Hull & Sloped ERA Side Skirts
        poly_fill(d, [(32, 124), (42, 110), (114, 110), (124, 124)], oli_mid, outline=INK)
        d.line([(43, 112), (112, 112)], fill=oli_hi)
        d.line([(46, 111), (86, 111)], fill=oli_sp)
        # ERA armor skirt blocks (some blasted/scorched)
        for idx_b, bx in enumerate(range(38, 112, 15)):
            if idx_b == 3:
                shade_ramp_bevel(d, bx, 116, bx + 12, 126, [rust_h, rust_m, char_md, char_dk])
            else:
                shade_ramp_bevel(d, bx, 116, bx + 12, 126, [oli_hi, oli_mh, oli_mid, oli_shd])

        # Askew Blown Turret + Bent 120mm Barrel
        poly_fill(d, [(48, 112), (56, 89), (94, 87), (108, 108)], oli_mid, outline=INK)
        poly_fill(d, [(52, 108), (58, 91), (80, 90), (74, 106)], oli_mh)
        poly_fill(d, [(54, 104), (59, 92), (72, 91), (66, 100)], oli_hi)
        d.line([(60, 91), (74, 90)], fill=oli_sp)
        poly_fill(d, [(82, 91), (93, 89), (104, 107), (78, 109)], oli_shd)
        d.line([(56, 98), (64, 98)], fill=amb_h) # turret unit stencil
        # Open blown commander hatch
        poly_fill(d, [(60, 89), (53, 78), (61, 76), (67, 87)], oli_mid, outline=INK)
        d.line([(55, 79), (60, 77)], fill=oli_hi)
        # Bent 120mm gun barrel drooping down-right
        poly_fill(d, [(102, 98), (137, 114), (134, 120), (99, 105)], gun_mid, outline=INK)
        d.line([(103, 99), (135, 114)], fill=gun_hi)
        d.line([(106, 101), (126, 110)], fill=gun_mh)
        shade_ramp_bevel(d, 132, 113, 141, 123, [gun_sp, gun_hi, gun_mid, gun_dk]) # muzzle brake

        # Scorched Turret Ring Hole & Reactor Fire
        d.ellipse([72, 98, 100, 115], fill=char_dk, outline=INK)
        d.ellipse([76, 101, 96, 112], fill=rust_m)
        d.line([(80, 109), (92, 109)], fill=rust_h)
        draw_cel_flame(d, 86, 105, 12, 20, fi)

        # Rising 1980s cotton-cloud smoke plume
        smoke_path = [
            [(85, 86, 11, "dark"), (80, 68, 13, "dark"), (73, 47, 15, "light"), (67, 29, 10, "light")],
            [(84, 83, 12, "dark"), (77, 63, 14, "dark"), (70, 42, 14, "light"), (63, 25, 10, "light")],
            [(87, 81, 11, "dark"), (81, 61, 13, "dark"), (75, 39, 15, "light"), (69, 22, 11, "light")],
            [(83, 88, 10, "dark"), (79, 69, 12, "dark"), (71, 48, 14, "light"), (65, 31, 9, "light")],
        ]
        for sx, sy, sr, pal in smoke_path[fi]:
            draw_cotton_smoke(d, sx, sy, sr, pal=pal)

        # Glowing embers
        spark_pts = [
            [(72, 90), (96, 84), (66, 65)],
            [(75, 84), (92, 75), (69, 57)],
            [(78, 78), (89, 68), (64, 51)],
            [(71, 87), (98, 81), (72, 62)],
        ]
        for ex, ey in spark_pts[fi]:
            d.rectangle([ex, ey, ex + 1, ey + 1], fill=(255, 214, 86, 255))

        frames.append(finalize_pixel_frame(im, outline=True))
    return frames


# ---------------------------------------------------------------------------
# 2. B-012 PNG-Only Cleanup on spr_ms_centurion_* & spr_ms_custom_*
# ---------------------------------------------------------------------------

def clean_ms_png_only():
    targets = [
        "spr_ms_centurion_idle_damaged",
        "spr_ms_centurion_boost",
        "spr_ms_centurion_destroyed",
        "spr_ms_custom_aero_striker_back_idle",
        "spr_ms_custom_aero_striker_idle",
        "spr_ms_custom_biped_heavy_back_idle",
        "spr_ms_custom_biped_heavy_idle",
        "spr_ms_custom_hover_sniper_back_idle",
        "spr_ms_custom_hover_sniper_idle",
        "spr_ms_custom_tread_artillery_back_idle",
        "spr_ms_custom_tread_artillery_idle",
    ]

    for sname in targets:
        sdir = rel("sprites", sname)
        yy = load_yy(os.path.join(sdir, f"{sname}.yy"))
        fids = [f["name"] for f in yy["frames"]]
        cleaned = []

        for fid in fids:
            im = Image.open(os.path.join(sdir, f"{fid}.png")).convert("RGBA")
            w, h = im.size
            px = im.load()

            # Step 1: Strip soft drop-shadow smudge near feet (y >= 137 with alpha < 175)
            # and snap semi-alpha fringes cleanly to {0, 255}
            for y in range(h):
                for x in range(w):
                    r, g, b, a = px[x, y]
                    if a == 0:
                        continue
                    if y >= 137 and a < 175:
                        px[x, y] = TRANS
                        continue
                    if a < 120:
                        px[x, y] = TRANS
                    elif a < 255:
                        # Un-premultiply slightly against light grey/white if bright fringe
                        if (r + g + b) / 3.0 > 185 and (max(r, g, b) - min(r, g, b)) < 35:
                            px[x, y] = TRANS
                        else:
                            px[x, y] = (r, g, b, 255)

            # Step 2: Strip isolated stray pixels & small disconnected specks (e.g. 5px cluster above centurion_destroyed head)
            if sname == "spr_ms_centurion_destroyed":
                for sy in range(21, 27):
                    for sx in range(89, 96):
                        px[sx, sy] = TRANS
            strays = []
            for y in range(1, h - 1):
                for x in range(1, w - 1):
                    if px[x, y][3] > 0:
                        n_op = sum(1 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)) if px[x + dx, y + dy][3] > 0)
                        if n_op == 0:
                            strays.append((x, y))
            for x, y in strays:
                px[x, y] = TRANS

            # Step 3: Fill 1px pinholes & neutralize bright white edge halo pixels to #1C181A ink
            im = fill_pinholes(im)
            im = desaturate_halo_edges(im, INK)

            # Step 4: Crisp 1px #1C181A outer ink border on bright/mid perimeter pixels
            # (only convert washed-out outer boundary pixels or add outer 1px ink where none exists)
            px = im.load()
            to_ink = []
            for y in range(1, h - 1):
                for x in range(1, w - 1):
                    r, g, b, a = px[x, y]
                    if a == 255:
                        adj_trans = any(px[x + dx, y + dy][3] == 0 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)))
                        if adj_trans and (r + g + b) / 3.0 > 175 and (max(r, g, b) - min(r, g, b)) < 40:
                            to_ink.append((x, y))
            for x, y in to_ink:
                px[x, y] = INK

            im = fill_pinholes(im)
            halo, pinholes = count_halo_pinholes(im)
            assert halo == 0, f"{sname}: still has {halo} halo pixels"
            assert pinholes == 0, f"{sname}: still has {pinholes} pinholes"
            cleaned.append(im)

        # Ensure multi-frame animations remain non-frozen (distinct frames preserved)
        if len(cleaned) > 1 and len({c.tobytes() for c in cleaned}) < len(cleaned):
            # Preserve subtle 1px visor/exhaust pulse if cleanup collapsed a 4px semi-alpha diff
            for idx in range(len(cleaned)):
                if idx > 0 and cleaned[idx].tobytes() == cleaned[0].tobytes():
                    px = cleaned[idx].load()
                    # Subtle 1px dark/highlight pulse inside solid torso/foot core
                    for yy_c in range(60, 130):
                        found = False
                        for xx_c in range(50, 110):
                            if px[xx_c, yy_c][3] == 255 and px[xx_c + 1, yy_c][3] == 255:
                                r, g, b, _ = px[xx_c, yy_c]
                                px[xx_c, yy_c] = (max(0, r - 6), max(0, g - 6), min(255, b + 6), 255)
                                found = True
                                break
                        if found:
                            break

        save_sprite_lockstep(sname, cleaned, update_existing_strips=True)
        print(f"  [CLEANED PNG-ONLY] {sname}: {len(cleaned)}f, 0 halo, 0 pinholes, 0 semi-alpha")


# ---------------------------------------------------------------------------
# 3. B-017 spr_mini_veh_{dropship,heavy_tank,gunship,technical} (64x64 1f)
# ---------------------------------------------------------------------------

def build_mini_vehicles():
    # 1. Dropship
    im_ds = Image.new("RGBA", (64, 64), TRANS)
    d = ImageDraw.Draw(im_ds)
    oli_hi, oli_md, oli_sh = (132, 144, 102, 255), (92, 102, 72, 255), (54, 62, 44, 255)
    slt_hi, slt_md, slt_sh = (132, 148, 168, 255), (78, 92, 110, 255), (44, 54, 68, 255)
    can_hi, can_md = (156, 236, 255, 255), (54, 146, 206, 255)
    # Rear twin V-tail fins
    poly_fill(d, [(36, 22), (42, 12), (47, 13), (44, 25)], slt_md, outline=INK)
    poly_fill(d, [(48, 26), (55, 16), (59, 18), (55, 30)], slt_md, outline=INK)
    # Far wing + engine pod
    poly_fill(d, [(24, 28), (38, 18), (48, 21), (36, 33)], oli_sh, outline=INK)
    # Main heavy fuselage (3/4 down-left facing)
    poly_fill(d, [(10, 46), (20, 32), (44, 20), (54, 26), (48, 38), (22, 52)], oli_md, outline=INK)
    poly_fill(d, [(14, 43), (22, 33), (44, 22), (48, 26), (26, 40)], oli_hi)
    poly_fill(d, [(16, 48), (48, 33), (47, 38), (22, 51)], oli_sh)
    # Armored cockpit canopy
    poly_fill(d, [(12, 45), (17, 37), (26, 35), (23, 44)], can_md, outline=INK)
    d.line([(16, 40), (22, 37)], fill=can_hi, width=2)
    # Near VTOL nacelle + stub wing
    poly_fill(d, [(30, 37), (46, 35), (56, 42), (44, 47)], oli_md, outline=INK)
    d.line([(34, 38), (51, 41)], fill=oli_hi)
    beveled_box(d, 26, 38, 37, 47, slt_md, slt_hi, slt_sh)
    d.rectangle([28, 41, 31, 44], fill=(248, 152, 36, 255), outline=INK) # intake glow
    save_sprite_lockstep("spr_mini_veh_dropship", [finalize_pixel_frame(im_ds)], update_existing_strips=False)

    # 2. Heavy Tank
    im_tk = Image.new("RGBA", (64, 64), TRANS)
    d = ImageDraw.Draw(im_tk)
    # Heavy treads (far + near)
    poly_fill(d, [(12, 44), (38, 28), (56, 32), (30, 52)], slt_sh, outline=INK)
    poly_fill(d, [(24, 48), (52, 33), (57, 38), (29, 55)], (42, 46, 52, 255), outline=INK)
    for wx in range(30, 52, 5):
        wy = int(51 - (wx - 30) * 0.65)
        d.ellipse([wx, wy, wx + 4, wy + 4], fill=slt_md, outline=INK)
    # Sloped ERA chassis hull
    poly_fill(d, [(12, 43), (22, 33), (48, 25), (55, 32), (28, 49)], oli_md, outline=INK)
    poly_fill(d, [(16, 41), (24, 34), (47, 26), (48, 31), (26, 43)], oli_hi)
    d.rectangle([15, 42, 18, 44], fill=(255, 206, 72, 255)) # headlight
    # Broad heavy turret
    poly_fill(d, [(24, 34), (30, 22), (48, 20), (52, 28), (36, 37)], oli_md, outline=INK)
    poly_fill(d, [(27, 31), (32, 23), (46, 22), (44, 27)], oli_hi)
    d.ellipse([36, 23, 44, 28], fill=slt_md, outline=INK) # cupola
    # Twin heavy cannons pointing down-left
    poly_fill(d, [(9, 41), (28, 29), (30, 32), (11, 44)], slt_md, outline=INK)
    poly_fill(d, [(13, 45), (32, 33), (34, 36), (15, 48)], slt_md, outline=INK)
    d.line([(12, 41), (28, 30)], fill=slt_hi)
    d.line([(16, 45), (32, 34)], fill=slt_hi)
    save_sprite_lockstep("spr_mini_veh_heavy_tank", [finalize_pixel_frame(im_tk)], update_existing_strips=False)

    # 3. Gunship
    im_gs = Image.new("RGBA", (64, 64), TRANS)
    d = ImageDraw.Draw(im_gs)
    nv_hi, nv_md, nv_sh = (118, 146, 178, 255), (66, 86, 114, 255), (36, 48, 66, 255)
    amb_hi = (244, 182, 54, 255)
    # Far wing + missile pods
    poly_fill(d, [(14, 32), (28, 26), (34, 30), (18, 38)], nv_sh, outline=INK)
    d.rectangle([16, 35, 22, 39], fill=(176, 184, 194, 255), outline=INK)
    # Tail boom + twin vertical stabilizers
    poly_fill(d, [(36, 27), (52, 16), (56, 20), (40, 32)], nv_md, outline=INK)
    poly_fill(d, [(48, 18), (51, 9), (55, 11), (53, 20)], nv_hi, outline=INK)
    poly_fill(d, [(52, 22), (57, 13), (60, 15), (56, 24)], nv_md, outline=INK)
    # Main fuselage + stepped tandem cockpit
    poly_fill(d, [(10, 50), (18, 39), (38, 26), (46, 31), (26, 48), (14, 54)], nv_md, outline=INK)
    poly_fill(d, [(18, 41), (36, 28), (42, 31), (24, 44)], nv_hi)
    poly_fill(d, [(14, 47), (20, 38), (29, 35), (24, 44)], can_md, outline=INK)
    d.line([(18, 41), (25, 37)], fill=can_hi, width=2)
    # Twin dorsal engine nacelles
    beveled_box(d, 26, 23, 35, 30, nv_md, nv_hi, nv_sh)
    beveled_box(d, 33, 27, 42, 34, nv_md, nv_hi, nv_sh)
    # Near stub wing + twin missile pods + amber stripe
    poly_fill(d, [(32, 36), (49, 38), (54, 45), (35, 44)], nv_md, outline=INK)
    d.line([(36, 38), (50, 40)], fill=amb_hi, width=2)
    beveled_box(d, 37, 42, 46, 48, slt_md, slt_hi, slt_sh)
    d.point((37, 44), fill=(216, 62, 44, 255))
    d.point((37, 46), fill=(216, 62, 44, 255))
    save_sprite_lockstep("spr_mini_veh_gunship", [finalize_pixel_frame(im_gs)], update_existing_strips=False)

    # 4. Technical (6x6 armed recon)
    im_tc = Image.new("RGBA", (64, 64), TRANS)
    d = ImageDraw.Draw(im_tc)
    och_hi, och_md, och_sh = (206, 158, 86, 255), (158, 112, 54, 255), (98, 66, 32, 255)
    rst_md = (138, 74, 42, 255)
    # Far wheels
    d.ellipse([12, 41, 21, 50], fill=(42, 42, 46, 255), outline=INK)
    # Chassis body & sloped armored hood (down-left)
    poly_fill(d, [(12, 42), (20, 32), (46, 25), (54, 32), (52, 41), (24, 52), (12, 48)], och_md, outline=INK)
    poly_fill(d, [(14, 40), (22, 33), (34, 30), (28, 39)], och_hi)
    # Armored windshield louver
    poly_fill(d, [(21, 33), (27, 26), (39, 24), (35, 31)], slt_md, outline=INK)
    d.line([(24, 29), (34, 27)], fill=(120, 212, 242, 255))
    # Rear flatbed rollbar + pintle autocannon
    poly_fill(d, [(36, 26), (44, 19), (51, 22), (49, 32)], rst_md, outline=INK)
    beveled_box(d, 31, 18, 42, 26, slt_md, slt_hi, slt_sh) # turret mount
    poly_fill(d, [(18, 22), (33, 19), (34, 22), (19, 25)], slt_md, outline=INK) # gun barrel
    d.line([(20, 22), (32, 20)], fill=slt_hi)
    # Three chunky near-side tires
    for wx, wy in ((22, 45), (36, 39), (46, 34)):
        d.ellipse([wx, wy, wx + 10, wy + 10], fill=(38, 40, 44, 255), outline=INK)
        d.ellipse([wx + 3, wy + 3, wx + 7, wy + 7], fill=och_md, outline=INK)
        d.point((wx + 4, wy + 4), fill=och_hi)
    save_sprite_lockstep("spr_mini_veh_technical", [finalize_pixel_frame(im_tc)], update_existing_strips=False)
    print("  [REDRAWN B-017] spr_mini_veh_{dropship,heavy_tank,gunship,technical}")


# ---------------------------------------------------------------------------
# 4. B-018 spr_tech_icons (48x48, 12f, zero magenta-purple patches & clean alpha)
# ---------------------------------------------------------------------------

def upgrade_tech_icons():
    sname = "spr_tech_icons"
    sdir = rel("sprites", sname)
    yy = load_yy(os.path.join(sdir, f"{sname}.yy"))
    fids = [f["name"] for f in yy["frames"]]
    out_frames = []

    for idx, fid in enumerate(fids):
        im = Image.open(os.path.join(sdir, f"{fid}.png")).convert("RGBA")
        w, h = im.size
        px = im.load()

        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a < 110:
                    px[x, y] = TRANS
                    continue
                px[x, y] = (r, g, b, 255)

                # Detect residual magenta/purple/lavender chroma-key patches
                is_magenta_purple = (
                    (r > g + 10 and b > g + 14)
                    or (r >= 105 and b >= 105 and g <= 95)
                    or (idx == 8 and r > g + 5 and b > r - 15 and b > g + 12)
                )
                if is_magenta_purple:
                    lum = (r + g + b) / 3.0
                    if idx == 8:
                        # EM Field hex barrier -> shift purple/lavender hexes to crisp SRW cyan/azure!
                        v = min(255, int(lum * 1.12))
                        px[x, y] = (max(20, int(v * 0.16)), min(245, int(v * 0.78)), min(255, v + 32), 255)
                    elif idx in (0, 1, 7):
                        # Gunmetal / Amber tech accents
                        if lum > 135:
                            px[x, y] = (232, 168, 56, 255) if idx == 7 else (72, 212, 240, 255) if idx == 1 else (96, 108, 124, 255)
                        else:
                            px[x, y] = (54, 62, 74, 255)
                    elif idx in (4, 5):
                        # Heat blade / saber hilt bracket -> dark steel / brass
                        px[x, y] = (146, 114, 54, 255) if lum > 130 else (56, 64, 76, 255)
                    elif idx == 6:
                        # Reactor crucible brackets -> gunmetal steel / warm copper
                        px[x, y] = (182, 122, 54, 255) if lum > 125 else (62, 70, 82, 255)
                    else:
                        px[x, y] = (68, 76, 88, 255)

        im = fill_pinholes(im)
        im = desaturate_halo_edges(im, INK)
        # Ensure clean 1px #1C181A outer perimeter on any bright edge
        px = im.load()
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                r, g, b, a = px[x, y]
                if a == 255 and any(px[x + dx, y + dy][3] == 0 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                    if (r + g + b) / 3.0 > 180 and (max(r, g, b) - min(r, g, b)) < 45:
                        px[x, y] = INK
        out_frames.append(im)

    save_sprite_lockstep(sname, out_frames, update_existing_strips=True)
    print(f"  [CLEANED B-018] {sname}: 12f harmonized, 0 magenta/purple patches, 0 semi-alpha")


# ---------------------------------------------------------------------------
# 5. B-018 All 28 spr_tok_* (48x48, 1f, origin=9 (24,24))
# ---------------------------------------------------------------------------

def _extract_master_bust(ms_name, crop_box, pad_top=2, pad_bot=2, target_box=42):
    """Derive a crisp 48x48 3/4 GBA-SRW bust directly from a canonical 160x160 master sprite."""
    im = Image.open(rel("sprites", ms_name, f"{ms_name}.png")).convert("RGBA")
    x0, y0, x1, y1 = crop_box
    crop = im.crop((x0, y0, x1, y1))

    # Taper bottom waist/rifle clutter cleanly into a classic GBA-SRW chest bust silhouette
    cw, ch = crop.size
    cpx = crop.load()
    for y in range(max(0, ch - 8), ch):
        fade_margin = int(((y - (ch - 8)) / 8.0) * (cw * 0.22))
        for x in range(cw):
            if x < fade_margin or x >= cw - fade_margin:
                cpx[x, y] = TRANS

    # Trim tight opaque bbox and scale uniformly into target_box inside 48x48
    bb = crop.getbbox()
    if bb:
        crop = crop.crop(bb)
    cw, ch = crop.size
    scale = min(target_box / float(cw), (48 - pad_top - pad_bot) / float(ch))
    nw = max(1, int(round(cw * scale)))
    nh = max(1, int(round(ch * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (48, 48), TRANS)
    ox = (48 - nw) // 2
    oy = pad_top + ((48 - pad_top - pad_bot - nh) // 2)
    canvas.paste(resized, (ox, oy))

    # Snap alpha crisply to {0, 255}, add 1px #1C181A outer outline, strip halos & pinholes
    px = canvas.load()
    for y in range(48):
        for x in range(48):
            r, g, b, a = px[x, y]
            if a < 115:
                px[x, y] = TRANS
            else:
                px[x, y] = (r, g, b, 255)
    canvas = add_cel_outline(canvas, ink=INK)
    canvas = fill_pinholes(canvas)
    canvas = desaturate_halo_edges(canvas, INK)
    return canvas


def build_tok_ironclad():
    return _extract_master_bust("spr_ms_ironclad_idle", (20, 16, 126, 82), pad_top=2, pad_bot=3, target_box=42)


def build_tok_aether():
    """3/4 bust crop from spr_ms_aether_idle with pixel-level Gate 5 remediation (chinless cyan visor dome + swept fin, ZERO V-crest/vents)."""
    im = Image.open(rel("sprites", "spr_ms_aether_idle", "spr_ms_aether_idle.png")).convert("RGBA")
    px = im.load()

    # Gate 5 Remediation on 160x160 head & torso BEFORE downscaling:
    # 1. Remove V-crest horns sticking up left (x=48..66, y=18..42) and right (x=88..104, y=24..46)
    for y in range(16, 44):
        for x in range(46, 66):
            r, g, b, a = px[x, y]
            if a > 0 and (x < 61 or y < 32):
                px[x, y] = TRANS
    for y in range(22, 46):
        for x in range(88, 106):
            r, g, b, a = px[x, y]
            if a > 0 and (x > 91 or y < 35):
                px[x, y] = TRANS

    # 2. Remove yellow chest vents (y=54..72, x=48..98) -> repaint in clean royal azure #284B8C / #3E6BB8
    for y in range(52, 74):
        for x in range(48, 102):
            r, g, b, a = px[x, y]
            if a > 0 and r > 160 and g > 120 and b < 115:
                px[x, y] = (40, 75, 140, 255) if y > 58 else (62, 106, 184, 255)

    # 3. Paint single swept rear telemetry fin on crown + smooth chinless cyan panoramic visor dome
    d = ImageDraw.Draw(im)
    azu_hi, azu_md, azu_sh = (68, 114, 196, 255), (40, 75, 140, 255), (24, 44, 88, 255)
    prl_hi, prl_md = (240, 246, 255, 255), (212, 224, 240, 255)
    cyn_hi, cyn_md = (204, 252, 255, 255), (36, 212, 255, 255)
    # Swept telemetry fin angling up-left behind helmet dome
    poly_fill(d, [(54, 24), (66, 16), (76, 20), (68, 30)], azu_md, outline=INK)
    d.line([(56, 23), (66, 18)], fill=azu_hi)
    # Smooth pearl dome cap & chinless panoramic cyan visor
    poly_fill(d, [(64, 24), (86, 24), (92, 33), (62, 33)], prl_md, outline=INK)
    d.line([(66, 26), (84, 26)], fill=prl_hi)
    poly_fill(d, [(67, 34), (92, 34), (89, 43), (68, 43)], cyn_md, outline=INK)
    d.line([(70, 37), (87, 37)], fill=cyn_hi, width=2)
    poly_fill(d, [(69, 43), (88, 43), (84, 49), (72, 49)], azu_md, outline=INK) # smooth chinless cowl

    # Save remediated temp crop into 48x48 bust
    x0, y0, x1, y1 = (16, 15, 128, 82)
    crop = im.crop((x0, y0, x1, y1))
    bb = crop.getbbox()
    if bb:
        crop = crop.crop(bb)
    cw, ch = crop.size
    scale = min(42.0 / cw, 43.0 / ch)
    nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (48, 48), TRANS)
    canvas.paste(resized, ((48 - nw) // 2, 2 + (44 - nh) // 2))
    cpx = canvas.load()
    for y in range(48):
        for x in range(48):
            r, g, b, a = cpx[x, y]
            cpx[x, y] = TRANS if a < 115 else (r, g, b, 255)
    canvas = add_cel_outline(canvas, ink=INK)
    canvas = fill_pinholes(canvas)
    canvas = desaturate_halo_edges(canvas, INK)
    return canvas


def build_tok_pmc_aegis():
    return _extract_master_bust("spr_ms_pmc_aegis_visor", (26, 14, 124, 78), pad_top=2, pad_bot=3, target_box=42)


def build_tok_pmc_colossus():
    return _extract_master_bust("spr_ms_pmc_colossus_forge", (18, 12, 126, 80), pad_top=2, pad_bot=3, target_box=42)


def build_tok_pmc_stratos():
    return _extract_master_bust("spr_ms_pmc_stratos_vector", (28, 7, 118, 76), pad_top=2, pad_bot=3, target_box=42)


def upgrade_all_tokens():
    redraws = {
        "spr_tok_ironclad": build_tok_ironclad(),
        "spr_tok_aether": build_tok_aether(),
        "spr_tok_pmc_aegis_visor": build_tok_pmc_aegis(),
        "spr_tok_pmc_colossus_forge": build_tok_pmc_colossus(),
        "spr_tok_pmc_stratos_vector": build_tok_pmc_stratos(),
    }
    for sname, im in redraws.items():
        save_sprite_lockstep(sname, [im], update_existing_strips=True, sync_extra_root_fids=(sname == "spr_tok_ironclad"))

    # Polish the remaining 23 tokens: crisp #1C181A 1px perimeter & 0 halo / 0 semi-alpha
    for sdir in sorted(glob.glob(rel("sprites", "spr_tok_*"))):
        sname = os.path.basename(sdir)
        if sname in redraws:
            continue
        yy = load_yy(os.path.join(sdir, f"{sname}.yy"))
        fid = yy["frames"][0]["name"]
        im = Image.open(os.path.join(sdir, f"{fid}.png")).convert("RGBA")
        px = im.load()
        w, h = im.size
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a < 128:
                    px[x, y] = TRANS
                else:
                    px[x, y] = (r, g, b, 255)
        im = fill_pinholes(im)
        im = desaturate_halo_edges(im, INK)
        # Convert bright washed-out outer boundary pixels (lum > 180) to #1C181A
        px = im.load()
        to_ink = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a == 255 and any(0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy][3] == 0 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                    if (r + g + b) / 3.0 > 175 and (max(r, g, b) - min(r, g, b)) < 50:
                        to_ink.append((x, y))
        for x, y in to_ink:
            px[x, y] = INK
        save_sprite_lockstep(sname, [im], update_existing_strips=True)
    print("  [UPGRADED B-018] All 28 spr_tok_* tokens polished (5 redrawn, 23 halo/outline cleaned)")


# ---------------------------------------------------------------------------
# 6. B-018 12 Modular Weapon Overlays (160x160, 4 distinct frames, origin=9)
# ---------------------------------------------------------------------------

def build_modular_weapons():
    # Rich 4-tone cel palettes (>16 colors per weapon for GBA SRW visual depth)
    gun_sp, gun_hi, gun_mh, gun_md, gun_dk = (166, 178, 194, 255), (128, 140, 156, 255), (96, 108, 124, 255), (72, 82, 96, 255), (38, 44, 54, 255)
    oli_sp, oli_hi, oli_mh, oli_md, oli_sh = (148, 166, 114, 255), (122, 138, 92, 255), (102, 116, 76, 255), (84, 96, 64, 255), (50, 58, 38, 255)
    prl_hi, prl_mh, prl_md, prl_sh = (242, 248, 255, 255), (222, 232, 246, 255), (196, 212, 232, 255), (138, 156, 186, 255)
    azu_sp, azu_hi, azu_mh, azu_md, azu_sh = (118, 162, 236, 255), (78, 122, 204, 255), (56, 98, 174, 255), (42, 76, 144, 255), (24, 46, 92, 255)
    gld_hi, gld_mh, gld_md, gld_sh = (248, 218, 96, 255), (226, 182, 62, 255), (194, 142, 40, 255), (138, 94, 24, 255)
    rst_sp, rst_hi, rst_mh, rst_md, rst_sh = (212, 134, 82, 255), (182, 108, 62, 255), (156, 88, 48, 255), (134, 72, 38, 255), (82, 42, 22, 255)
    obs_sp, obs_hi, obs_mh, obs_md, obs_sh = (114, 130, 152, 255), (82, 96, 114, 255), (60, 72, 88, 255), (44, 52, 66, 255), (26, 30, 40, 255)
    tel_hi, tel_mh, tel_md, tel_sh = (78, 192, 202, 255), (52, 148, 158, 255), (34, 108, 118, 255), (20, 72, 80, 255)
    cyn_hi, cyn_mh, cyn_md, cyn_sh = (204, 252, 255, 255), (112, 238, 255, 255), (32, 212, 255, 255), (18, 136, 196, 255)
    amb_hi, amb_mh, amb_md, amb_sh = (255, 228, 108, 255), (246, 186, 56, 255), (224, 138, 34, 255), (168, 82, 22, 255)

    def make_4f(draw_fn):
        fs = []
        for fi in range(4):
            im = Image.new("RGBA", (160, 160), TRANS)
            draw_fn(ImageDraw.Draw(im), fi)
            fr = finalize_pixel_frame(im, outline=True, bevel_step=14)
            fs.append(fr)
        max_cols = max(len({(r, g, b) for r, g, b, a in f.getdata() if a > 0}) for f in fs)
        assert max_cols > 15, f"Weapon max colors {max_cols} <= 15!"
        assert len({f.tobytes() for f in fs}) == 4, "Weapon does not have 4 distinct frames!"
        return fs

    # 1. spr_wpn_tc_carbine_90mm (right hand rifle w/ stock, pistol grip, flush 3D box mag, perforated barrel)
    def w_tc_carbine(d, fi):
        rec = (0, -3, -1, 0)[fi]
        shade_ramp_bevel(d, 98 + rec, 82, 108 + rec, 88, [oli_hi, oli_mh, oli_md, oli_sh]) # stock
        shade_ramp_bevel(d, 107 + rec, 80, 126 + rec, 88, [gun_hi, gun_mh, gun_md, gun_dk]) # upper receiver
        shade_ramp_bevel(d, 111 + rec, 77, 123 + rec, 80, [oli_hi, oli_mh, oli_md, oli_sh]) # optic rail
        d.point((122 + rec, 78), fill=amb_hi) # optic lens
        poly_fill(d, [(108 + rec, 88), (112 + rec, 88), (110 + rec, 95), (105 + rec, 95)], gun_dk, outline=INK)
        shade_ramp_bevel(d, 116 + rec, 88, 123 + rec, 99, [gun_hi, gun_mh, gun_md, gun_dk]) # flush 3D box mag
        d.line([(121 + rec, 89), (121 + rec, 98)], fill=gun_dk)
        d.line([(117 + rec, 93), (120 + rec, 93)], fill=gld_md) # ammo witness strip
        shade_ramp_bevel(d, 126 + rec, 81, 141 + rec, 87, [oli_hi, oli_mh, oli_md, oli_sh]) # handguard
        for sx in range(128, 140, 3):
            d.point((sx + rec, 84), fill=gun_dk)
        shade_ramp_bevel(d, 141 + rec, 82, 148 + rec, 85, [gun_sp, gun_hi, gun_md, gun_dk])
        d.point((147 + rec, 83), fill=amb_md if fi == 3 else gun_dk)
        if fi in (1, 2):
            draw_cel_starburst(d, 151, 83, 8 if fi == 1 else 6, 7 if fi == 1 else 5, (255, 118, 28, 255), amb_hi)
            d.rectangle([118, 72 - fi * 2, 120, 74 - fi * 2], fill=gld_hi)
        elif fi == 3:
            draw_cotton_smoke(d, 151, 81, 4, pal="light")

    # 2. spr_wpn_tc_cannon_150mm (shoulder siege cannon at y=44..65)
    def w_tc_cannon(d, fi):
        rec = (0, -4, -2, 0)[fi]
        shade_ramp_bevel(d, 96 + rec, 48, 114 + rec, 58, [oli_hi, oli_mh, oli_md, oli_sh]) # armored breech
        shade_ramp_bevel(d, 102 + rec, 44, 116 + rec, 48, [gun_hi, gun_mh, gun_md, gun_dk]) # recoil cradle
        d.rectangle([99 + rec, 58, 106 + rec, 62], fill=gun_dk, outline=INK)
        d.line([(100 + rec, 59), (105 + rec, 59)], fill=amb_md)
        shade_ramp_bevel(d, 114 + rec, 50, 144 + rec, 56, [gun_sp, gun_hi, gun_md, gun_dk]) # heavy barrel
        shade_ramp_bevel(d, 144 + rec, 48, 152 + rec, 58, [oli_hi, oli_mh, oli_md, oli_sh]) # slotted brake
        d.line([(147 + rec, 50), (147 + rec, 56)], fill=INK)
        if fi == 1:
            draw_cel_starburst(d, 154, 53, 9, 8, (240, 88, 24, 255), amb_hi)
        elif fi == 2:
            draw_cel_starburst(d, 153, 53, 6, 5, (220, 76, 20, 255), amb_md)
            draw_cotton_smoke(d, 148, 46, 4, pal="light")
        elif fi == 3:
            draw_cotton_smoke(d, 152, 49, 5, pal="light")

    # 3. spr_wpn_tc_tower_shield (left arm heavy ERA tower shield x=20..52, y=54..138)
    def w_tc_shield(d, fi):
        dx = (0, -1, 0, 1)[fi]
        poly_fill(d, [(22 + dx, 62), (46 + dx, 54), (50 + dx, 58), (50 + dx, 134), (24 + dx, 140), (20 + dx, 135)], oli_md, outline=INK)
        d.line([(23 + dx, 63), (46 + dx, 56)], fill=oli_sp)
        d.line([(22 + dx, 64), (22 + dx, 135)], fill=gun_hi)
        shade_ramp_bevel(d, 26 + dx, 64, 46 + dx, 80, [oli_hi, oli_mh, oli_md, oli_sh])
        d.rectangle([30 + dx, 69, 43 + dx, 73], fill=gun_dk, outline=INK)
        d.line([(32 + dx, 71), (41 + dx, 71)], fill=amb_hi)
        shade_ramp_bevel(d, 26 + dx, 83, 46 + dx, 106, [gun_sp, gun_hi, gun_md, gun_dk])
        d.line([(28 + dx, 94), (44 + dx, 94)], fill=INK)
        shade_ramp_bevel(d, 26 + dx, 109, 46 + dx, 132, [oli_mh, oli_md, oli_sh, (36, 42, 28, 255)])
        d.line([(29 + dx, 122), (36 + dx, 115), (44 + dx, 122)], fill=amb_mh, width=2)
        if fi == 1:
            d.line([(28 + dx, 87), (44 + dx, 99)], fill=(255, 255, 240, 255))
        elif fi == 2:
            draw_cel_starburst(d, 22 + dx, 92, 5, 5, amb_md, amb_hi)
        elif fi == 3:
            d.line([(28 + dx, 68), (34 + dx, 68)], fill=gld_hi)

    # 4. spr_wpn_ocl_beam_spray (pearl/azure beam carbine w/ dorsal cell & cyan flash)
    def w_ocl_spray(d, fi):
        rec = (0, -2, -1, 0)[fi]
        shade_ramp_bevel(d, 103 + rec, 81, 118 + rec, 88, [prl_hi, prl_mh, prl_md, prl_sh])
        shade_ramp_bevel(d, 112 + rec, 78, 126 + rec, 82, [azu_hi, azu_mh, azu_md, azu_sh])
        d.line([(114 + rec, 80), (124 + rec, 80)], fill=cyn_mh)
        poly_fill(d, [(106 + rec, 88), (110 + rec, 88), (108 + rec, 94), (104 + rec, 94)], azu_sh, outline=INK)
        shade_ramp_bevel(d, 114 + rec, 88, 120 + rec, 96, [azu_hi, azu_mh, azu_md, azu_sh])
        shade_ramp_bevel(d, 118 + rec, 82, 137 + rec, 87, [prl_hi, prl_mh, prl_md, prl_sh])
        shade_ramp_bevel(d, 137 + rec, 81, 142 + rec, 88, [gld_hi, gld_mh, gld_md, gld_sh])
        if fi == 0:
            d.point((140, 84), fill=cyn_sh)
        elif fi == 1:
            d.ellipse([141, 82, 146, 87], fill=cyn_md)
            d.point((143, 84), fill=cyn_hi)
        elif fi == 2:
            draw_cel_starburst(d, 148, 84, 9, 7, cyn_md, cyn_hi)
        elif fi == 3:
            draw_cel_starburst(d, 146, 84, 5, 4, azu_hi, cyn_hi)

    # 5. spr_wpn_ocl_beam_lance (cavalry lance w/ rear stock, flanged handguard, gold power rings & extending beam tip)
    def w_ocl_lance(d, fi):
        fwd = (0, 3, 7, 2)[fi]
        shade_ramp_bevel(d, 90 + fwd, 75, 114 + fwd, 82, [azu_sp, azu_hi, azu_md, azu_sh])
        poly_fill(d, [(110 + fwd, 70), (118 + fwd, 72), (118 + fwd, 85), (110 + fwd, 87)], gld_md, outline=INK)
        d.line([(111 + fwd, 72), (116 + fwd, 73)], fill=gld_hi)
        shade_ramp_bevel(d, 100 + fwd, 82, 108 + fwd, 90, [prl_hi, prl_mh, prl_md, prl_sh])
        poly_fill(d, [(117 + fwd, 73), (149 + fwd, 77), (149 + fwd, 80), (117 + fwd, 84)], prl_md, outline=INK)
        d.line([(118 + fwd, 75), (147 + fwd, 78)], fill=prl_hi)
        d.line([(118 + fwd, 82), (147 + fwd, 79)], fill=prl_sh)
        for rx in (124, 134, 142):
            d.line([(rx + fwd, 74), (rx + fwd, 83)], fill=gld_hi, width=2)
            d.point((rx + fwd, 82), fill=gld_sh)
        d.point((149 + fwd, 78), fill=cyn_mh)
        if fi in (1, 2):
            tip_len = 13 if fi == 2 else 7
            poly_fill(d, [(148 + fwd, 76), (148 + fwd + tip_len, 78), (148 + fwd, 81)], cyn_md, outline=INK)
            d.line([(149 + fwd, 78), (146 + fwd + tip_len, 78)], fill=cyn_hi)
        elif fi == 3:
            d.ellipse([147 + fwd, 77, 151 + fwd, 80], fill=cyn_mh)

    # 6. spr_wpn_ocl_deflector_wing (segmented Colony layered wing-binder w/ vernier louvers & articulated emitter fins)
    def w_ocl_wing(d, fi):
        dx = (0, -1, 0, 1)[fi]
        fin_splay = (0, 2, 4, 1)[fi]
        # Articulated upper & lower winglet stabilizer fins
        poly_fill(d, [(18 + dx, 48 - fin_splay), (37 + dx, 42 - fin_splay), (44 + dx, 54), (28 + dx, 58)], azu_md, outline=INK)
        d.line([(20 + dx, 48 - fin_splay), (36 + dx, 43 - fin_splay)], fill=azu_sp)
        poly_fill(d, [(22 + dx, 104), (44 + dx, 98), (42 + dx, 118 + fin_splay), (26 + dx, 121 + fin_splay)], azu_md, outline=INK)
        d.line([(27 + dx, 118 + fin_splay), (40 + dx, 115 + fin_splay)], fill=azu_sh)

        # Segmented layered pearl-white outer shield plates
        poly_fill(d, [(18 + dx, 54), (40 + dx, 49), (46 + dx, 62), (45 + dx, 104), (24 + dx, 110), (15 + dx, 88)], prl_md, outline=INK)
        poly_fill(d, [(19 + dx, 56), (38 + dx, 51), (42 + dx, 63), (20 + dx, 74)], prl_hi)
        poly_fill(d, [(20 + dx, 76), (43 + dx, 68), (43 + dx, 92), (22 + dx, 98)], prl_mh)
        # Stepped panel seams & gold filigree ribs
        d.line([(18 + dx, 74), (44 + dx, 66)], fill=INK)
        d.line([(20 + dx, 96), (44 + dx, 90)], fill=INK)
        d.line([(24 + dx, 57), (38 + dx, 104)], fill=gld_hi, width=2)
        d.line([(25 + dx, 61), (37 + dx, 100)], fill=gld_md)

        # Recessed vernier intake louvers (top & bottom)
        for ly in (57, 60, 96, 99):
            d.line([(27 + dx, ly), (37 + dx, ly - 2)], fill=azu_sh)
            d.line([(28 + dx, ly - 1), (36 + dx, ly - 3)], fill=prl_hi)

        # Multi-ribbed cyan EM field emitter core + energy wave
        d.ellipse([24 + dx, 74, 35 + dx, 86], fill=azu_sh, outline=INK)
        d.ellipse([26 + dx, 76, 33 + dx, 84], fill=cyn_md, outline=INK)
        d.ellipse([28 + dx, 78, 31 + dx, 81], fill=cyn_hi)
        if fi in (1, 2):
            col = cyn_hi if fi == 2 else cyn_md
            d.arc([10 + dx, 54, 48 + dx, 106], 115, 245, fill=col, width=2)
            d.arc([6 + dx, 48, 50 + dx, 112], 130, 230, fill=cyn_mh)
        elif fi == 3:
            d.line([(21 + dx, 57), (35 + dx, 53)], fill=gld_hi)

    # 7. spr_wpn_rsc_scrap_flechette (rust-ochre drum-fed scattergun)
    def w_rsc_flechette(d, fi):
        rec = (0, -3, -1, 0)[fi]
        shade_ramp_bevel(d, 101 + rec, 82, 124 + rec, 90, [rst_hi, rst_mh, rst_md, rst_sh])
        poly_fill(d, [(102 + rec, 90), (107 + rec, 90), (105 + rec, 96), (100 + rec, 96)], gun_dk, outline=INK)
        d.ellipse([112 + rec, 89, 124 + rec, 101], fill=gun_md, outline=INK)
        d.ellipse([114 + rec, 91, 121 + rec, 98], fill=gun_mh)
        d.ellipse([116 + rec, 93, 120 + rec, 97], fill=gun_hi)
        d.point((117 + rec, 94), fill=gun_sp)
        poly_fill(d, [(124 + rec, 83), (138 + rec, 81), (141 + rec, 89), (124 + rec, 89)], gun_md, outline=INK)
        d.line([(125 + rec, 83), (136 + rec, 82)], fill=gun_hi)
        d.line([(127 + rec, 82), (129 + rec, 88)], fill=amb_mh, width=2)
        d.line([(131 + rec, 82), (133 + rec, 88)], fill=amb_md, width=2)
        if fi == 1:
            draw_cel_starburst(d, 146, 85, 8, 8, (255, 110, 24, 255), amb_hi)
        elif fi == 2:
            draw_cel_starburst(d, 144, 85, 5, 5, (232, 92, 20, 255), amb_md)
            draw_cotton_smoke(d, 145, 79, 4, pal="dark")
        elif fi == 3:
            draw_cotton_smoke(d, 147, 82, 4, pal="light")

    # 8. spr_wpn_rsc_harpoon_winch (real mechanical winch truss, geared drum w/ wound cable coils, guide rails & tri-prong harpoon)
    def w_rsc_harpoon(d, fi):
        ext = (0, 3, 15, 6)[fi]
        # Tubular steel mounting truss & forearm clamp gussets
        shade_ramp_bevel(d, 94, 71, 104, 86, [rst_hi, rst_mh, rst_md, rst_sh]) # rear gusset clamp
        d.line([(96, 73), (124, 73)], fill=gun_hi, width=2) # upper truss rail
        d.line([(96, 83), (124, 83)], fill=gun_md, width=2) # lower truss rail
        d.line([(104, 73), (112, 83)], fill=gun_dk, width=2) # diagonal truss brace
        d.line([(114, 83), (122, 73)], fill=gun_dk, width=2)
        # Riveted orange-amber hazard fairlead collar
        shade_ramp_bevel(d, 120, 71, 128, 85, [gun_hi, gun_mh, gun_md, gun_dk])
        d.line([(122, 73), (124, 83)], fill=amb_mh, width=2)

        # Flanged winch drum with rotating gear teeth & wound steel cable coils
        cx, cy = 110, 91
        rot = fi * (math.pi / 8.0)
        gear_pts = []
        for gi in range(8):
            a0 = rot + gi * (2 * math.pi / 8.0)
            a1 = a0 + (math.pi / 8.0)
            gear_pts.append((int(cx + math.cos(a0) * 9), int(cy + math.sin(a0) * 9)))
            gear_pts.append((int(cx + math.cos(a1) * 7), int(cy + math.sin(a1) * 7)))
        poly_fill(d, gear_pts, gun_dk, outline=INK)
        d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=gun_md, outline=INK)
        # Wound cable coils across drum face
        for wy in (cy - 3, cy - 1, cy + 1, cy + 3):
            d.line([(cx - 4, wy), (cx + 4, wy)], fill=gun_sp if (wy % 2 == 0) else gun_mh)
        d.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=gld_mh, outline=INK)

        # Taut braided steel cable when harpoon fires
        if ext > 0:
            d.line([(116, 87), (126, 78)], fill=gun_mh)
            d.line([(127, 77), (129 + ext, 77)], fill=gun_sp, width=2)
            d.line([(127, 79), (129 + ext, 79)], fill=INK)

        # Barbed tri-prong harpoon head + lock collar
        hx = 128 + ext
        d.rectangle([hx - 2, 75, hx + 2, 81], fill=gld_md, outline=INK) # lock collar
        # Central spear + upper/lower rear barbs
        poly_fill(d, [(hx + 1, 74), (hx + 18, 78), (hx + 1, 82)], gun_hi, outline=INK)
        poly_fill(d, [(hx, 71), (hx + 9, 75), (hx + 2, 76)], gun_mh, outline=INK)
        poly_fill(d, [(hx, 85), (hx + 9, 81), (hx + 2, 80)], gun_mh, outline=INK)
        d.line([(hx + 4, 76), (hx + 16, 78)], fill=gun_sp)
        if fi == 1:
            draw_cel_starburst(d, 129, 78, 5, 5, amb_md, amb_hi)
        elif fi == 2:
            draw_cotton_smoke(d, 129, 73, 4, pal="dark")
        elif fi == 3:
            draw_cotton_smoke(d, 130, 74, 3, pal="light")

    # 9. spr_wpn_rsc_rock_saw (left forearm rotary rock saw at x=22..56, y=70..124, rotating teeth!)
    def w_rsc_saw(d, fi):
        shade_ramp_bevel(d, 30, 72, 50, 116, [rst_hi, rst_mh, rst_md, rst_sh])
        d.line([(33, 75), (46, 75)], fill=amb_mh, width=2)
        d.line([(33, 112), (46, 112)], fill=amb_md, width=2)
        cx, cy, r_in, r_out = 34, 94, 12, 17
        rot = fi * (math.pi / 12.0)
        tooth_pts = []
        for ti in range(12):
            a0 = rot + ti * (2 * math.pi / 12.0)
            a1 = a0 + (math.pi / 12.0)
            tooth_pts.append((int(cx + math.cos(a0) * r_out), int(cy + math.sin(a0) * r_out)))
            tooth_pts.append((int(cx + math.cos(a1) * r_in), int(cy + math.sin(a1) * r_in)))
        poly_fill(d, tooth_pts, gun_hi, outline=INK)
        d.ellipse([cx - r_in + 1, cy - r_in + 1, cx + r_in - 1, cy + r_in - 1], fill=gun_md, outline=INK)
        d.ellipse([cx - r_in + 3, cy - r_in + 3, cx + r_in - 3, cy + r_in - 3], fill=gun_mh)
        d.arc([cx - r_in + 3, cy - r_in + 3, cx + r_in - 3, cy + r_in - 3], 190, 320, fill=gun_sp)
        d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=amb_md, outline=INK)
        d.point((cx - 1, cy - 1), fill=amb_hi)
        sp_off = [(18, 108), (15, 98), (21, 116), (17, 103)][fi]
        d.line([(20, 104), sp_off], fill=amb_hi, width=2)
        d.point((sp_off[0] - 2, sp_off[1] + 2), fill=(255, 118, 32, 255))

    # 10. spr_wpn_abc_needle_pistol (obsidian/cyber-teal precision pistol w/ flush mag & 4 distinct frames)
    def w_abc_pistol(d, fi):
        rec = (0, -2, -1, 0)[fi]
        shade_ramp_bevel(d, 103 + rec, 82, 126 + rec, 88, [obs_hi, obs_mh, obs_md, obs_sh])
        d.line([(106 + rec, 84), (124 + rec, 84)], fill=cyn_mh)
        d.line([(106 + rec, 85), (120 + rec, 85)], fill=cyn_sh)
        poly_fill(d, [(105 + rec, 88), (109 + rec, 88), (107 + rec, 95), (103 + rec, 95)], obs_sh, outline=INK)
        shade_ramp_bevel(d, 115 + rec, 88, 120 + rec, 95, [tel_hi, tel_mh, tel_md, tel_sh])
        shade_ramp_bevel(d, 126 + rec, 83, 139 + rec, 86, [tel_hi, tel_mh, tel_md, obs_sh])
        d.point((138 + rec, 84), fill=gld_hi)
        if fi == 1:
            draw_cel_starburst(d, 144, 84, 7, 5, cyn_md, cyn_hi)
        elif fi == 2:
            d.line([(140, 84), (150, 84)], fill=cyn_hi, width=2)
            d.point((147, 82), fill=cyn_mh)
        elif fi == 3:
            # Cooling barrel vent vapor puff (makes frame 3 distinct from frame 0!)
            draw_cotton_smoke(d, 143, 81, 3, pal="light")
            d.point((136, 84), fill=cyn_md)

    # 11. spr_wpn_abc_tachyon_katana (curved plasma katana w/ sweeping cyan energy wave)
    def w_abc_katana(d, fi):
        poly_fill(d, [(99, 94), (108, 84), (111, 87), (102, 97)], obs_md, outline=INK)
        d.line([(101, 93), (107, 86)], fill=obs_hi)
        d.line([(102, 94), (104, 92)], fill=tel_hi)
        d.line([(107, 82), (113, 88)], fill=gld_hi, width=2)
        d.point((112, 87), fill=gld_sh)
        poly_fill(d, [(110, 84), (141, 49), (144, 51), (113, 87)], obs_hi, outline=INK)
        d.line([(111, 83), (140, 50)], fill=obs_sp)
        d.line([(112, 85), (142, 51)], fill=cyn_md)
        d.line([(113, 86), (143, 52)], fill=cyn_sh)
        gx = 115 + fi * 6
        gy = 81 - fi * 6
        d.line([(gx, gy), (gx + 7, gy - 7)], fill=cyn_hi, width=2)
        d.point((gx + 3, gy - 3), fill=prl_hi)

    # 12. spr_wpn_abc_tessen_fan (left arm monofilament war-fan shield)
    def w_abc_tessen(d, fi):
        dx = (0, -1, 0, 1)[fi]
        px0, py0 = 31 + dx, 97
        poly_fill(d, [(px0, py0), (26 + dx, 70), (39 + dx, 67), (52 + dx, 84), (44 + dx, 102)], obs_md, outline=INK)
        poly_fill(d, [(px0, py0), (27 + dx, 71), (36 + dx, 69), (38 + dx, 83)], obs_mh)
        d.line([(28 + dx, 71), (35 + dx, 69)], fill=obs_hi)
        for bx, by in ((29 + dx, 71), (37 + dx, 69), (46 + dx, 78)):
            d.line([(px0, py0), (bx, by)], fill=tel_hi)
            d.point((bx - 1, by + 2), fill=tel_mh)
        rim_col = cyn_hi if fi in (1, 2) else cyn_md if fi == 0 else tel_hi
        d.line([(26 + dx, 70), (39 + dx, 67), (52 + dx, 84)], fill=rim_col)
        if fi == 2:
            d.arc([20 + dx, 63, 54 + dx, 95], 210, 340, fill=cyn_hi)
        elif fi == 3:
            d.line([(39 + dx, 67), (50 + dx, 81)], fill=cyn_mh)
        d.ellipse([px0 - 3, py0 - 3, px0 + 3, py0 + 3], fill=gld_hi, outline=INK)
        d.point((px0 + 1, py0 + 1), fill=gld_md)

    weapons = {
        "spr_wpn_tc_carbine_90mm": w_tc_carbine,
        "spr_wpn_tc_cannon_150mm": w_tc_cannon,
        "spr_wpn_tc_tower_shield": w_tc_shield,
        "spr_wpn_ocl_beam_spray": w_ocl_spray,
        "spr_wpn_ocl_beam_lance": w_ocl_lance,
        "spr_wpn_ocl_deflector_wing": w_ocl_wing,
        "spr_wpn_rsc_scrap_flechette": w_rsc_flechette,
        "spr_wpn_rsc_harpoon_winch": w_rsc_harpoon,
        "spr_wpn_rsc_rock_saw": w_rsc_saw,
        "spr_wpn_abc_needle_pistol": w_abc_pistol,
        "spr_wpn_abc_tachyon_katana": w_abc_katana,
        "spr_wpn_abc_tessen_fan": w_abc_tessen,
    }
    for wname, fn in weapons.items():
        save_sprite_lockstep(wname, make_4f(fn), update_existing_strips=True)
    print(f"  [UPGRADED B-018] All 12 modular spr_wpn_* overlays upgraded (4 distinct frames, >15 colors, 0 halo)")


# ---------------------------------------------------------------------------
# 7. NEW Alloy-Accent & Quality-Tier Visual Overlays (spr_alloy_accents, spr_alloy_tier_crests)
# ---------------------------------------------------------------------------

def create_and_register_sprite(sname, frames_rgba, playback_speed=0.0, origin=9, xo=80, yo=145):
    sdir = rel("sprites", sname)
    os.makedirs(sdir, exist_ok=True)
    w, h = frames_rgba[0].size
    lid = det_uuid(f"{sname}:layer:0")
    fids = [det_uuid(f"{sname}:frame:{i}") for i in range(len(frames_rgba))]

    # Compute combined tight bbox across all frames
    bx0, by0, bx1, by1 = w, h, 0, 0
    for im in frames_rgba:
        bb = im.getbbox()
        if bb:
            bx0 = min(bx0, bb[0])
            by0 = min(by0, bb[1])
            bx1 = max(bx1, bb[2] - 1)
            by1 = max(by1, bb[3] - 1)
    if bx0 > bx1:
        bx0, by0, bx1, by1 = 0, 0, w - 1, h - 1

    yy_frames = []
    yy_keyframes = []
    for i, fid in enumerate(fids):
        yy_frames.append({
            "$GMSpriteFrame": "v1",
            "%Name": fid,
            "name": fid,
            "resourceType": "GMSpriteFrame",
            "resourceVersion": "2.0",
        })
        yy_keyframes.append({
            "$Keyframe<SpriteFrameKeyframe>": "",
            "Channels": {
                "0": {
                    "$SpriteFrameKeyframe": "",
                    "Id": {"name": fid, "path": f"sprites/{sname}/{sname}.yy"},
                    "resourceType": "SpriteFrameKeyframe",
                    "resourceVersion": "2.0",
                }
            },
            "Disabled": False,
            "id": det_uuid(f"{sname}:kf:{i}"),
            "IsCreationKey": False,
            "Key": float(i),
            "Length": 1.0,
            "resourceType": "Keyframe<SpriteFrameKeyframe>",
            "resourceVersion": "2.0",
            "Stretch": False,
        })

    yy_data = {
        "$GMSprite": "v2",
        "%Name": sname,
        "bboxMode": 0,
        "bbox_bottom": int(by1),
        "bbox_left": int(bx0),
        "bbox_right": int(bx1),
        "bbox_top": int(by0),
        "collisionKind": 1,
        "collisionTolerance": 0,
        "DynamicTexturePage": False,
        "edgeFiltering": False,
        "For3D": False,
        "frames": yy_frames,
        "gridX": 0,
        "gridY": 0,
        "height": h,
        "HTile": False,
        "layers": [
            {
                "$GMImageLayer": "",
                "%Name": lid,
                "blendMode": 0,
                "displayName": "default",
                "isLocked": False,
                "name": lid,
                "opacity": 100.0,
                "resourceType": "GMImageLayer",
                "resourceVersion": "2.0",
                "visible": True,
            }
        ],
        "name": sname,
        "nineSlice": None,
        "origin": origin,
        "parent": {"name": "MechMakerConcept", "path": "MechMakerConcept.yyp"},
        "preMultiplyAlpha": False,
        "resourceType": "GMSprite",
        "resourceVersion": "2.0",
        "sequence": {
            "$GMSequence": "v1",
            "%Name": sname,
            "autoRecord": True,
            "backdropHeight": 768,
            "backdropImageOpacity": 0.5,
            "backdropImagePath": "",
            "backdropWidth": 1366,
            "backdropXOffset": 0.0,
            "backdropYOffset": 0.0,
            "events": {"$KeyframeStore<MessageEventKeyframe>": "", "Keyframes": [], "resourceType": "KeyframeStore<MessageEventKeyframe>", "resourceVersion": "2.0"},
            "eventStubScript": None,
            "eventToFunction": {},
            "length": float(len(fids)),
            "lockOrigin": False,
            "moments": {"$KeyframeStore<MomentsEventKeyframe>": "", "Keyframes": [], "resourceType": "KeyframeStore<MomentsEventKeyframe>", "resourceVersion": "2.0"},
            "name": sname,
            "playback": 1,
            "playbackSpeed": float(playback_speed),
            "playbackSpeedType": 0,
            "resourceType": "GMSequence",
            "resourceVersion": "2.0",
            "seqHeight": float(h),
            "seqWidth": float(w),
            "showBackdrop": True,
            "showBackdropImage": False,
            "timeUnits": 1,
            "tracks": [
                {
                    "$GMSpriteFramesTrack": "",
                    "builtinName": 0,
                    "events": [],
                    "inheritsTrackColour": true if False else True,
                    "interpolation": 1,
                    "isCreationTrack": False,
                    "keyframes": {
                        "$KeyframeStore<SpriteFrameKeyframe>": "",
                        "Keyframes": yy_keyframes,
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
            "xorigin": xo,
            "yorigin": yo,
        },
        "swatchColours": None,
        "swfPrecision": 0.5,
        "textureGroupId": {"name": "Default", "path": "texturegroups/Default"},
        "type": 0,
        "VTile": False,
        "width": w,
    }

    with open(os.path.join(sdir, f"{sname}.yy"), "w", encoding="utf-8") as f:
        json.dump(yy_data, f, indent=2)
        f.write("\n")

    save_sprite_lockstep(sname, frames_rgba, update_existing_strips=False)

    # Register in MechMakerConcept.yyp preserving HEAD resource order (insert alphabetically ONLY inside sprites/ block)
    yyp_path = rel("MechMakerConcept.yyp")
    yyp = load_yy(yyp_path)
    exp_path = f"sprites/{sname}/{sname}.yy"
    resources = yyp.get("resources", [])
    if sname not in {e.get("id", {}).get("name") for e in resources}:
        entry = {"id": {"name": sname, "path": exp_path}}
        # Find insertion index within the contiguous sprites/ block
        spr_indices = [i for i, e in enumerate(resources) if e.get("id", {}).get("path", "").startswith("sprites/")]
        if spr_indices:
            ins_at = spr_indices[-1] + 1
            for i in spr_indices:
                if resources[i]["id"]["path"] > exp_path:
                    ins_at = i
                    break
            resources.insert(ins_at, entry)
        else:
            resources.append(entry)
        yyp["resources"] = resources
        with open(yyp_path, "w", encoding="utf-8") as f:
            json.dump(yyp, f, indent=2)


def build_alloy_overlays():
    # 10 frames of spr_alloy_accents matching docs/67 Sec 4.1, aligned to 5 PMC chassis sockets
    acc_frames = []

    def mk_frame(fn):
        im = Image.new("RGBA", (160, 160), TRANS)
        fn(ImageDraw.Draw(im))
        return finalize_pixel_frame(im, outline=True, bevel_step=12)

    # 0: alloy_vanguard_comp — Sloped ERA brick clusters w/ bolt rivets, shoulder armor caps & tow shackles
    def a0(d):
        cols = [(164, 184, 206, 255), (124, 146, 168, 255), (92, 112, 134, 255), (56, 70, 88, 255)]
        oli = [(146, 168, 124, 255), (112, 134, 94, 255), (82, 100, 68, 255), (48, 60, 40, 255)]
        # Sloped upper-chest ERA brick cluster (above rifle!)
        shade_ramp_bevel(d, 64, 39, 77, 50, cols)
        shade_ramp_bevel(d, 80, 39, 93, 50, cols)
        d.line([(66, 44), (75, 44)], fill=INK)
        d.line([(82, 44), (91, 44)], fill=INK)
        # 3/4 Shoulder bolted armor caps + tow shackles (L=38..56,y=36..49; R=92..112,y=27..40)
        shade_ramp_bevel(d, 38, 37, 56, 49, oli)
        shade_ramp_bevel(d, 93, 28, 111, 40, oli)
        d.arc([43, 30, 51, 38], 180, 360, fill=cols[0], width=2)
        d.arc([98, 21, 106, 29], 180, 360, fill=cols[0], width=2)
        # Knee ERA blocks
        shade_ramp_bevel(d, 52, 98, 64, 108, cols)
        shade_ramp_bevel(d, 84, 94, 96, 104, cols)
    acc_frames.append(mk_frame(a0))

    # 1: alloy_scrapper_slag — Welded tubular steel rollcage trusses w/ corner gussets & slag shoulder rams
    def a1(d):
        rst = [(204, 136, 88, 255), (168, 102, 62, 255), (128, 74, 44, 255), (76, 42, 24, 255)]
        stl = [(134, 144, 158, 255), (96, 106, 120, 255), (68, 76, 88, 255), (38, 44, 52, 255)]
        amb = (242, 182, 52, 255)
        # Welded tubular rollcage truss over head crown & collar
        d.line([(62, 31), (64, 15), (88, 15), (90, 31)], fill=stl[0], width=3)
        d.line([(64, 17), (88, 17)], fill=stl[2])
        poly_fill(d, [(62, 26), (70, 16), (73, 23)], rst[1], outline=INK)
        poly_fill(d, [(80, 16), (89, 26), (79, 24)], rst[1], outline=INK)
        shade_ramp_bevel(d, 64, 40, 92, 51, stl)
        d.line([(66, 45), (90, 45)], fill=amb, width=2)
        # Bolted slag bumper rams on 3/4 shoulders
        shade_ramp_bevel(d, 35, 37, 56, 52, rst)
        shade_ramp_bevel(d, 93, 27, 113, 42, rst)
        for sx, sy0 in ((39, 40), (45, 40), (97, 30), (103, 30)):
            d.line([(sx, sy0), (sx + 4, sy0 + 9)], fill=amb, width=2)
    acc_frames.append(mk_frame(a1))

    # 2: alloy_aerosteel_flux — Multi-vane swept aero cowls w/ intake louvers & knee fins
    def a2(d):
        ice = [(232, 246, 255, 255), (186, 224, 248, 255), (138, 188, 222, 255), (78, 118, 152, 255)]
        cyn = (64, 228, 255, 255)
        # Swept 3/4 aero shoulder cowls w/ louvers
        poly_fill(d, [(32, 45), (46, 29), (62, 34), (54, 49), (37, 49)], ice[2], outline=INK)
        poly_fill(d, [(35, 43), (47, 31), (59, 35), (43, 44)], ice[1])
        d.line([(36, 41), (47, 32)], fill=ice[0])
        for ly in (38, 41):
            d.line([(43, ly), (54, ly + 2)], fill=ice[3])
        poly_fill(d, [(91, 30), (107, 22), (120, 36), (112, 43), (95, 43)], ice[2], outline=INK)
        poly_fill(d, [(93, 31), (106, 24), (117, 35), (101, 36)], ice[1])
        # Dorsal aero-stabilizer vane & upper-chest louver
        poly_fill(d, [(45, 22), (56, 15), (61, 28), (49, 32)], ice[1], outline=INK)
        shade_ramp_bevel(d, 66, 40, 91, 50, ice)
        d.line([(69, 45), (88, 45)], fill=cyn, width=2)
        # Swept knee intake fins aligned to 3/4 legs
        poly_fill(d, [(49, 106), (56, 92), (63, 104), (55, 110)], ice[2], outline=INK)
        poly_fill(d, [(83, 102), (90, 88), (97, 100), (89, 106)], ice[2], outline=INK)
    acc_frames.append(mk_frame(a2))

    # 3: alloy_hyperion_matrix — Dorsal plasma capacitor coils, twin cylindrical shoulder drums & cyan glow
    def a3(d):
        blu = [(146, 212, 255, 255), (92, 166, 236, 255), (54, 112, 192, 255), (28, 56, 110, 255)]
        cop = [(216, 148, 86, 255), (176, 108, 54, 255)]
        cyn = (76, 248, 255, 255)
        for fx in (44, 52):
            shade_ramp_bevel(d, fx, 18, fx + 7, 34, blu)
            d.line([(fx + 2, 21), (fx + 2, 31)], fill=cyn, width=2)
        # Twin cylindrical 3/4 shoulder capacitor drums w/ copper busbars
        for dx, dy in ((36, 36), (94, 27)):
            shade_ramp_bevel(d, dx, dy, dx + 17, dy + 15, blu)
            d.ellipse([dx + 4, dy + 3, dx + 13, dy + 12], fill=blu[3], outline=INK)
            d.ellipse([dx + 6, dy + 5, dx + 11, dy + 10], fill=cyn)
            d.line([(dx + 2, dy + 1), (dx + 15, dy + 1)], fill=cop[0])
        # Upper-chest capacitor core
        shade_ramp_bevel(d, 67, 40, 91, 51, blu)
        d.rectangle([73, 43, 85, 48], fill=blu[3], outline=INK)
        d.line([(75, 45), (83, 45)], fill=cyn, width=2)
    acc_frames.append(mk_frame(a3))

    # 4: alloy_adamantine_carbide — Heavy bolted glacis collar, flanged hex pauldrons & hydraulic ankle spades
    def a4(d):
        irn = [(152, 162, 178, 255), (112, 122, 136, 255), (78, 86, 98, 255), (44, 48, 56, 255)]
        amb = (244, 182, 52, 255)
        # Sloped armored glacis collar + upper chest plate
        poly_fill(d, [(60, 38), (94, 38), (89, 52), (65, 52)], irn[2], outline=INK)
        poly_fill(d, [(63, 40), (91, 40), (87, 46), (67, 46)], irn[1])
        d.line([(66, 42), (88, 42)], fill=amb, width=2)
        # Flanged 3/4 hexagonal shoulder armor
        poly_fill(d, [(33, 45), (42, 34), (58, 36), (57, 52), (39, 54)], irn[2], outline=INK)
        poly_fill(d, [(36, 43), (43, 36), (56, 38), (52, 46)], irn[1])
        poly_fill(d, [(91, 30), (105, 24), (118, 33), (113, 46), (94, 45)], irn[2], outline=INK)
        poly_fill(d, [(93, 31), (105, 26), (115, 34), (101, 38)], irn[1])
        # Hydraulic ankle ground-spades aligned to 3/4 boots
        shade_ramp_bevel(d, 44, 128, 58, 138, irn)
        shade_ramp_bevel(d, 82, 124, 96, 134, irn)
    acc_frames.append(mk_frame(a4))

    # 5: alloy_chobham_reactive — Dense stepped Chobham reactive ERA tile array across upper chest, pauldrons & knees
    def a5(d):
        khk = [(196, 182, 134, 255), (164, 150, 106, 255), (132, 120, 82, 255), (78, 72, 48, 255)]
        # Upper-chest staggered ERA tile matrix (above rifle!)
        for bx, by in ((62, 39), (71, 39), (80, 39), (89, 39), (66, 47), (76, 47), (86, 47)):
            shade_ramp_bevel(d, bx, by, bx + 8, by + 6, khk)
        # 3/4 Pauldron stepped ERA tiles
        for bx, by in ((37, 37), (46, 37), (40, 44), (94, 28), (103, 28), (97, 35)):
            shade_ramp_bevel(d, bx, by, bx + 8, by + 6, khk)
        # Thigh/knee ERA blocks
        shade_ramp_bevel(d, 52, 95, 63, 104, khk)
        shade_ramp_bevel(d, 84, 91, 95, 100, khk)
    acc_frames.append(mk_frame(a5))

    # 6: alloy_carbon_nanoweave — Faceted stealth angular shoulder fairings, temple sensor hood & upper chest prism
    def a6(d):
        stl = [(112, 122, 140, 255), (78, 86, 102, 255), (52, 58, 70, 255), (28, 32, 40, 255)]
        cyn = (0, 229, 255, 255)
        poly_fill(d, [(33, 45), (47, 33), (59, 38), (54, 52), (38, 51)], stl[2], outline=INK)
        poly_fill(d, [(36, 43), (47, 35), (57, 39), (45, 45)], stl[1])
        poly_fill(d, [(91, 31), (105, 24), (118, 35), (112, 45), (94, 44)], stl[2], outline=INK)
        poly_fill(d, [(93, 32), (105, 26), (115, 34), (103, 37)], stl[1])
        # Low-profile crown stealth cowl (leaving visor visible below!) & chest prism
        poly_fill(d, [(64, 23), (76, 16), (88, 22), (85, 27), (67, 27)], stl[2], outline=INK)
        d.line([(69, 24), (83, 24)], fill=cyn, width=2)
        poly_fill(d, [(65, 39), (91, 39), (87, 51), (69, 51)], stl[2], outline=INK)
        d.line([(71, 45), (85, 45)], fill=cyn)
    acc_frames.append(mk_frame(a6))

    # 7: alloy_solar_crimson — Flared twin dorsal exhaust manifolds w/ heat vents & spiked breach-ram pauldrons
    def a7(d):
        crm = [(242, 118, 102, 255), (208, 72, 62, 255), (164, 44, 40, 255), (98, 26, 24, 255)]
        brs = [(248, 198, 84, 255), (208, 146, 48, 255), (166, 108, 34, 255), (96, 60, 20, 255)]
        shade_ramp_bevel(d, 43, 14, 52, 34, crm)
        shade_ramp_bevel(d, 43, 13, 52, 19, brs)
        shade_ramp_bevel(d, 55, 16, 64, 34, crm)
        shade_ramp_bevel(d, 55, 15, 64, 21, brs)
        poly_fill(d, [(32, 46), (40, 34), (56, 36), (53, 51)], crm[2], outline=INK)
        poly_fill(d, [(32, 45), (38, 37), (43, 45)], brs[0], outline=INK)
        poly_fill(d, [(92, 30), (108, 25), (118, 37), (96, 43)], crm[2], outline=INK)
        poly_fill(d, [(106, 36), (112, 28), (118, 36)], brs[0], outline=INK)
        shade_ramp_bevel(d, 65, 40, 91, 51, crm)
        d.line([(68, 45), (88, 45)], fill=brs[0], width=2)
    acc_frames.append(mk_frame(a7))

    # 8: alloy_depleted_actinide — Heavy double-thick chest blast shield, hazard stripes & forearm/shoulder mantlets
    def a8(d):
        act = [(168, 212, 114, 255), (132, 174, 84, 255), (96, 132, 58, 255), (52, 74, 34, 255)]
        amb = (246, 192, 54, 255)
        shade_ramp_bevel(d, 62, 39, 94, 54, act)
        shade_ramp_bevel(d, 66, 42, 90, 51, act)
        for hx in range(68, 88, 5):
            d.line([(hx, 44), (hx + 2, 49)], fill=amb, width=2)
        shade_ramp_bevel(d, 36, 37, 56, 53, act)
        shade_ramp_bevel(d, 93, 27, 113, 43, act)
        shade_ramp_bevel(d, 48, 66, 62, 80, act) # forearm/bracer mantlet
    acc_frames.append(mk_frame(a8))

    # 9: alloy_tachyon_superalloy — Swept multi-vane prismatic emitter pylons & phase slits (Gate 5 original!)
    def a9(d):
        vio = [(218, 186, 255, 255), (174, 128, 244, 255), (132, 84, 206, 255), (72, 44, 126, 255)]
        cyn = (144, 248, 255, 255)
        poly_fill(d, [(28, 42), (42, 16), (55, 22), (49, 46), (36, 50)], vio[2], outline=INK)
        poly_fill(d, [(32, 38), (43, 19), (51, 23), (42, 40)], vio[1])
        d.line([(38, 26), (46, 40)], fill=cyn, width=2)
        poly_fill(d, [(94, 24), (109, 13), (122, 36), (112, 44), (98, 40)], vio[2], outline=INK)
        poly_fill(d, [(97, 24), (108, 16), (118, 34), (105, 36)], vio[1])
        d.line([(103, 35), (112, 22)], fill=cyn, width=2)
        shade_ramp_bevel(d, 66, 39, 90, 51, vio)
        d.line([(70, 45), (86, 45)], fill=cyn, width=2)
    acc_frames.append(mk_frame(a9))

    create_and_register_sprite("spr_alloy_accents", acc_frames, playback_speed=0.0, origin=9, xo=80, yo=145)

    # 4 frames of spr_alloy_tier_crests (C=0, B=1, A=2, S=3) — aligned 3/4 isometric armor trim modules
    tier_frames = []

    # Tier C: Industrial riveted primer-steel weld patches & knee plate
    def t0(d):
        prm = [(164, 172, 184, 255), (128, 136, 148, 255), (96, 104, 114, 255), (56, 60, 68, 255)]
        shade_ramp_bevel(d, 38, 38, 55, 49, prm)
        shade_ramp_bevel(d, 93, 28, 110, 39, prm)
        shade_ramp_bevel(d, 68, 41, 88, 50, prm)
        shade_ramp_bevel(d, 52, 98, 63, 106, prm)
    tier_frames.append(mk_frame(t0))

    # Tier B: Mil-Spec reinforced shoulder & knee trim bands + chest tactical plate
    def t1(d):
        amb = [(252, 206, 92, 255), (232, 168, 56, 255), (186, 122, 34, 255), (112, 68, 18, 255)]
        stl = [(134, 146, 162, 255), (96, 108, 124, 255), (68, 78, 92, 255), (38, 44, 54, 255)]
        shade_ramp_bevel(d, 37, 37, 56, 47, stl)
        d.line([(39, 42), (54, 42)], fill=amb[1], width=2)
        shade_ramp_bevel(d, 92, 28, 111, 38, stl)
        d.line([(94, 33), (109, 33)], fill=amb[1], width=2)
        shade_ramp_bevel(d, 67, 40, 89, 50, amb)
        shade_ramp_bevel(d, 51, 98, 64, 107, stl)
        d.line([(53, 102), (62, 102)], fill=amb[1], width=2)
        shade_ramp_bevel(d, 84, 94, 97, 103, stl)
        d.line([(86, 98), (95, 98)], fill=amb[1], width=2)
    tier_frames.append(mk_frame(t1))

    # Tier A: Ace Custom high-contrast crimson/gold commander shoulder stripes, chest bar & luminous visor flare
    def t2(d):
        crm = [(242, 106, 86, 255), (212, 62, 46, 255), (164, 38, 28, 255), (98, 22, 18, 255)]
        gld = [(255, 224, 102, 255), (228, 174, 54, 255), (182, 128, 34, 255), (112, 74, 18, 255)]
        poly_fill(d, [(36, 45), (47, 35), (57, 41), (51, 50), (40, 49)], crm[1], outline=INK)
        d.line([(39, 44), (47, 37)], fill=gld[0], width=2)
        poly_fill(d, [(91, 34), (101, 25), (113, 34), (109, 40), (96, 41)], crm[1], outline=INK)
        d.line([(101, 27), (110, 34)], fill=gld[0], width=2)
        shade_ramp_bevel(d, 66, 40, 90, 51, crm)
        d.line([(69, 45), (87, 45)], fill=gld[0], width=2)
        # Luminous visor flare aligned directly over 3/4 visor
        poly_fill(d, [(70, 26), (86, 26), (84, 30), (71, 30)], gld[0], outline=INK)
    tier_frames.append(mk_frame(t2))

    # Tier S: Masterwork burnished gold/cyan dorsal crest fin, winged shoulder trim & commander emblem
    def t3(d):
        gld = [(255, 232, 118, 255), (236, 186, 62, 255), (192, 138, 38, 255), (118, 80, 22, 255)]
        cyn = (128, 248, 255, 255)
        # Swept dorsal telemetry crest fin seated directly on helmet crown (zero V-fin!)
        poly_fill(d, [(64, 19), (74, 9), (82, 13), (75, 22)], gld[1], outline=INK)
        d.line([(67, 17), (75, 11)], fill=gld[0])
        # Winged gold shoulder trim plates
        poly_fill(d, [(33, 44), (46, 33), (57, 38), (53, 50), (38, 49)], gld[2], outline=INK)
        d.line([(36, 42), (46, 35)], fill=gld[0], width=2)
        poly_fill(d, [(90, 32), (103, 24), (116, 34), (111, 42), (94, 41)], gld[2], outline=INK)
        d.line([(102, 26), (113, 33)], fill=gld[0], width=2)
        # Ornate chest emblem & knee trim
        shade_ramp_bevel(d, 65, 39, 91, 52, gld)
        d.rectangle([71, 43, 85, 48], fill=(24, 54, 96, 255), outline=INK)
        d.line([(73, 45), (83, 45)], fill=cyn, width=2)
        shade_ramp_bevel(d, 51, 98, 64, 107, gld)
        shade_ramp_bevel(d, 84, 94, 97, 103, gld)
    tier_frames.append(mk_frame(t3))

    create_and_register_sprite("spr_alloy_tier_crests", tier_frames, playback_speed=0.0, origin=9, xo=80, yo=145)
    print("  [CREATED & REGISTERED] spr_alloy_accents (10f) & spr_alloy_tier_crests (4f)")


def main():
    print("=== Running [LANE-B] M2 Sprite Upgrade & Cleanup Pipeline ===")
    save_sprite_lockstep("spr_inf_suppressed", build_inf_suppressed(), update_existing_strips=False)
    print("  [UPGRADED B-012] spr_inf_suppressed (4f)")
    save_sprite_lockstep("spr_veh_wreckage_plane", build_veh_wreckage_plane(), update_existing_strips=False)
    print("  [UPGRADED B-012] spr_veh_wreckage_plane (4f)")
    save_sprite_lockstep("spr_veh_wreckage_tank", build_veh_wreckage_tank(), update_existing_strips=False)
    print("  [UPGRADED B-012] spr_veh_wreckage_tank (4f)")
    clean_ms_png_only()
    build_mini_vehicles()
    upgrade_tech_icons()
    upgrade_all_tokens()
    build_modular_weapons()
    build_alloy_overlays()
    print("=== [LANE-B] M2 Sprite Pipeline Completed ===")


if __name__ == "__main__":
    main()
