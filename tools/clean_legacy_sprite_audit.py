#!/usr/bin/env python3
"""
Automated Legacy Sprite Audit Cleaner for MechMakerConcept.
Fixes 1px interior transparent pinholes and neutral white-edge halos on legacy spr_ms_* assets
flagged by tools/audit_sprites.py, syncing both root frame PNGs and layer PNGs.
"""
import glob
import json
import os
import re
from PIL import Image


def clean_frame_image(im, fix_halo=False):
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    changed = False

    # 1. Remove neutral white-fringe edge halo if flagged
    if fix_halo:
        for _ in range(2):
            to_clear = []
            for y in range(1, h - 1):
                for x in range(1, w - 1):
                    r, g, b, a = px[x, y]
                    if a > 0 and (r + g + b) / 3.0 > 205 and (max(r, g, b) - min(r, g, b)) < 30:
                        if any(px[x + dx, y + dy][3] == 0 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                            to_clear.append((x, y))
            if not to_clear:
                break
            for x, y in to_clear:
                px[x, y] = (0, 0, 0, 0)
            changed = True

    # 2. Fill 1px interior transparent pinholes surrounded on all 4 orthogonal sides by opaque pixels
    for _ in range(3):
        to_fill = []
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                if px[x, y][3] == 0:
                    neighbors = [px[x + dx, y + dy] for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))]
                    if all(n[3] > 0 for n in neighbors):
                        ar = sum(n[0] for n in neighbors) // 4
                        ag = sum(n[1] for n in neighbors) // 4
                        ab = sum(n[2] for n in neighbors) // 4
                        to_fill.append((x, y, (ar, ag, ab, 255)))
        if not to_fill:
            break
        for x, y, col in to_fill:
            px[x, y] = col
        changed = True

    return im, changed


def needs_audit_cleanup(im):
    w, h = im.size
    px = im.load()
    halo = 0
    pinholes = 0
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0:
                if all(px[x + dx, y + dy][3] > 0 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                    pinholes += 1
            elif (r + g + b) / 3.0 > 205 and (max(r, g, b) - min(r, g, b)) < 30:
                if any(px[x + dx, y + dy][3] == 0 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                    halo += 1
    return (pinholes > 15), (halo > 40)


def main():
    yy_paths = sorted(glob.glob("sprites/*/*.yy"))
    cleaned_sprites = 0
    cleaned_frames = 0

    for yy_path in yy_paths:
        sdir = os.path.dirname(yy_path)
        sname = os.path.basename(sdir)
        if not sname.startswith("spr_ms_"):
            continue

        raw = open(yy_path, encoding="utf-8").read()
        data = json.loads(re.sub(r",(\s*[}\]])", r"\1", raw))
        frames = [f["name"] for f in data.get("frames", [])]
        layers = [l["name"] for l in data.get("layers", [])]
        if not frames:
            continue

        f0_path = os.path.join(sdir, frames[0] + ".png")
        if not os.path.exists(f0_path):
            continue

        f0_im = Image.open(f0_path).convert("RGBA")
        has_pinholes, has_halo = needs_audit_cleanup(f0_im)
        if not has_pinholes and not has_halo:
            continue

        sprite_changed = False
        for idx, fid in enumerate(frames):
            root_png = os.path.join(sdir, fid + ".png")
            if not os.path.exists(root_png):
                continue
            im = Image.open(root_png).convert("RGBA")
            new_im, changed = clean_frame_image(im, fix_halo=has_halo)
            if changed:
                new_im.save(root_png)
                for lid in layers:
                    lp = os.path.join(sdir, "layers", fid, lid + ".png")
                    if os.path.exists(lp):
                        new_im.save(lp)
                if idx == 0:
                    preview_png = os.path.join(sdir, sname + ".png")
                    if os.path.exists(preview_png):
                        new_im.save(preview_png)
                cleaned_frames += 1
                sprite_changed = True

        if sprite_changed:
            cleaned_sprites += 1
            print(f"  ✓ Cleaned {sname} (pinholes={has_pinholes}, halo={has_halo}, frames={len(frames)})")

    print(f"\nDone: cleaned {cleaned_sprites} sprites ({cleaned_frames} frames).")


if __name__ == "__main__":
    main()

