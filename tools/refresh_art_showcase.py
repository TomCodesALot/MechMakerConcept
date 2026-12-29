#!/usr/bin/env python3
"""
tools/refresh_art_showcase.py
Deterministic 2x PNG & Animated GIF Showcase Refresh for MechMakerConcept: Iron Vanguard.

Reads frames directly from sprites/<name>/<frames[i]>.png in exact .yy frame UUID order,
scales 2x using Image.Resampling.NEAREST, and writes crisp 2x PNGs and clean transparent
animated GIFs (disposal=2, loop=0) into docs/art_showcase/ across all categories:
  - pmc/, terran/, colony/, syndicate/, zaibatsu/, martian/
  - portraits/ (including B-013 & B-014 updates + animated GIFs for multi-frame portraits)
  - cutins/
  - trials/
  - duel_stages/
  - vehicles/
  - tokens/ (28 tokens + tokens_sheet_2x.png contact sheet)
  - weapons/ (12 modular weapon overlays + tech icons + alloy accents & tier crests)
"""

from __future__ import annotations

import argparse
import glob
import json
import math
import os
import re
import sys
from typing import Iterable

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPRITES_DIR = os.path.join(ROOT, "sprites")
SHOWCASE_DIR = os.path.join(ROOT, "docs", "art_showcase")


def load_yy(sprite_name: str) -> dict:
    yy_path = os.path.join(SPRITES_DIR, sprite_name, f"{sprite_name}.yy")
    if not os.path.exists(yy_path):
        raise FileNotFoundError(f"Missing .yy for {sprite_name}: {yy_path}")
    with open(yy_path, "r", encoding="utf-8") as f:
        raw = f.read()
    cleaned = re.sub(r",(\s*[}\]])", r"\1", raw)
    return json.loads(cleaned)


def load_sprite_frames(sprite_name: str) -> tuple[list[Image.Image], float, tuple[int, int]]:
    yy = load_yy(sprite_name)
    w = int(yy["width"])
    h = int(yy["height"])
    seq = yy.get("sequence", {})
    fps = float(seq.get("playbackSpeed", 6.0) or 0.0)
    frames: list[Image.Image] = []
    for fr in yy.get("frames", []):
        fid = fr["name"]
        fpng = os.path.join(SPRITES_DIR, sprite_name, f"{fid}.png")
        if not os.path.exists(fpng):
            raise FileNotFoundError(f"Missing frame PNG {fpng}")
        im = Image.open(fpng).convert("RGBA")
        if im.size != (w, h):
            raise ValueError(f"{sprite_name} frame {fid} size {im.size} != {(w, h)}")
        frames.append(im)
    if not frames:
        raise ValueError(f"{sprite_name} has 0 frames")
    return frames, fps, (w, h)


def scale_2x(im: Image.Image) -> Image.Image:
    w, h = im.size
    return im.resize((w * 2, h * 2), Image.Resampling.NEAREST)


def build_contact_sheet(
    images: list[Image.Image],
    cols: int,
    cell_pad: int = 8,
    bg_color: tuple[int, int, int, int] = (18, 22, 31, 255),
    cell_bg: tuple[int, int, int, int] = (28, 34, 46, 255),
    border_color: tuple[int, int, int, int] = (64, 78, 102, 255),
) -> Image.Image:
    cw = max(im.size[0] for im in images)
    ch = max(im.size[1] for im in images)
    rows = math.ceil(len(images) / cols)
    sheet_w = cols * cw + (cols + 1) * cell_pad
    sheet_h = rows * ch + (rows + 1) * cell_pad
    sheet = Image.new("RGBA", (sheet_w, sheet_h), bg_color)
    draw = ImageDraw.Draw(sheet)

    for idx, im in enumerate(images):
        r = idx // cols
        c = idx % cols
        x0 = cell_pad + c * (cw + cell_pad)
        y0 = cell_pad + r * (ch + cell_pad)
        draw.rectangle(
            [(x0 - 1, y0 - 1), (x0 + cw, y0 + ch)],
            fill=cell_bg,
            outline=border_color,
            width=1,
        )
        ox = x0 + (cw - im.size[0]) // 2
        oy = y0 + (ch - im.size[1]) // 2
        sheet.paste(im, (ox, oy), im)
    return sheet


def save_transparent_gif(frames_rgba: list[Image.Image], out_path: str, duration_ms: int) -> None:
    """Save a crisp multi-frame GIF with shared 255-color palette, index 255 transparent, disposal=2."""
    w, h = frames_rgba[0].size
    # Sample all opaque pixels into a single strip to build one stable 255-color palette
    strip = Image.new("RGB", (w * len(frames_rgba), h), (0, 0, 0))
    has_any_trans = False
    for idx, fr in enumerate(frames_rgba):
        rgba = fr.convert("RGBA")
        alpha = rgba.getchannel("A")
        if alpha.getextrema()[0] < 128:
            has_any_trans = True
        rgb = Image.new("RGB", (w, h), (0, 0, 0))
        rgb.paste(rgba, mask=alpha)
        strip.paste(rgb, (idx * w, 0))

    max_colors = 255 if has_any_trans else 256
    pal_ref = strip.quantize(colors=max_colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    raw_pal = pal_ref.getpalette() or []
    # Pad palette to 768 bytes (256 * 3)
    if len(raw_pal) < 768:
        raw_pal = raw_pal + [0] * (768 - len(raw_pal))
    if has_any_trans:
        raw_pal[255 * 3 : 255 * 3 + 3] = [0, 0, 0]

    gif_frames: list[Image.Image] = []
    for fr in frames_rgba:
        rgba = fr.convert("RGBA")
        alpha = rgba.getchannel("A")
        rgb = Image.new("RGB", (w, h), (0, 0, 0))
        rgb.paste(rgba, mask=alpha)
        q = rgb.quantize(palette=pal_ref, dither=Image.Dither.NONE)
        if has_any_trans:
            q_bytes = bytearray(q.tobytes())
            a_bytes = alpha.tobytes()
            for i, a_val in enumerate(a_bytes):
                if a_val < 128:
                    q_bytes[i] = 255
            p_im = Image.frombytes("P", (w, h), bytes(q_bytes))
            p_im.putpalette(raw_pal)
            p_im.info["transparency"] = 255
        else:
            p_im = q
            p_im.putpalette(raw_pal)
        gif_frames.append(p_im)

    save_kwargs = {
        "save_all": True,
        "append_images": gif_frames[1:],
        "duration": duration_ms,
        "loop": 0,
        "disposal": 2,
        "optimize": False,
    }
    if has_any_trans:
        save_kwargs["transparency"] = 255
    gif_frames[0].save(out_path, **save_kwargs)


def export_sprite(
    sprite_name: str,
    out_dir: str,
    *,
    export_gif: bool = True,
    contact_sheet_cols: int | None = None,
    static_sheet_gif_ms: int = 500,
) -> list[str]:
    os.makedirs(out_dir, exist_ok=True)
    frames, fps, _ = load_sprite_frames(sprite_name)
    scaled = [scale_2x(fr) for fr in frames]
    written: list[str] = []

    png_path = os.path.join(out_dir, f"{sprite_name}.png")
    if contact_sheet_cols is not None and len(scaled) > 1:
        sheet = build_contact_sheet(scaled, cols=contact_sheet_cols)
        sheet.save(png_path, "PNG", optimize=True)
    else:
        scaled[0].save(png_path, "PNG", optimize=True)
    written.append(png_path)

    if export_gif and len(scaled) > 1:
        gif_path = os.path.join(out_dir, f"{sprite_name}.gif")
        if fps > 0:
            dur = max(40, int(round(1000.0 / fps)))
        else:
            dur = static_sheet_gif_ms
        save_transparent_gif(scaled, gif_path, duration_ms=dur)
        written.append(gif_path)

    return written


def clean_directory_stale_files(dir_path: str, expected_paths: Iterable[str]) -> list[str]:
    expected_abs = {os.path.abspath(p) for p in expected_paths}
    removed: list[str] = []
    if not os.path.isdir(dir_path):
        return removed
    for entry in sorted(os.listdir(dir_path)):
        full = os.path.join(dir_path, entry)
        if os.path.isfile(full) and os.path.abspath(full) not in expected_abs:
            os.remove(full)
            removed.append(full)
    return removed


def build_showcase_manifest() -> dict[str, list[dict]]:
    all_tok = sorted(
        os.path.basename(d) for d in glob.glob(os.path.join(SPRITES_DIR, "spr_tok_*")) if os.path.isdir(d)
    )
    all_portraits = sorted(
        os.path.basename(d) for d in glob.glob(os.path.join(SPRITES_DIR, "spr_portrait_*")) if os.path.isdir(d)
    )

    return {
        "pmc": [
            {"name": "spr_ms_pmc_aegis_visor", "gif": True},
            {"name": "spr_ms_pmc_colossus_forge", "gif": True},
            {"name": "spr_ms_pmc_stratos_vector", "gif": True},
        ],
        "terran": [
            {"name": "spr_inf_terran_squad_idle", "gif": True},
            {"name": "spr_ms_ballista_idle", "gif": True},
            {"name": "spr_ms_centurion_idle", "gif": True},
            {"name": "spr_ms_ironclad_idle", "gif": True},
            {"name": "spr_ms_siegebreaker_anchor", "gif": True},
            {"name": "spr_ms_titan_proto", "gif": True},
            {"name": "spr_ms_trenchcoat_idle", "gif": True},
            {"name": "spr_veh_terran_mammoth_idle", "gif": True},
            {"name": "spr_veh_terran_sabre_idle", "gif": True},
            {"name": "spr_veh_terran_skyhammer_idle", "gif": True},
        ],
        "colony": [
            {"name": "spr_inf_colony_squad_idle", "gif": True},
            {"name": "spr_ms_aether_idle", "gif": True},
            {"name": "spr_ms_cassian_custom_idle", "gif": True},
            {"name": "spr_ms_chronos_idle", "gif": True},
            {"name": "spr_ms_kepler_idle", "gif": True},
            {"name": "spr_ms_oberon_idle", "gif": True},
            {"name": "spr_ms_zephyr_idle", "gif": True},
            {"name": "spr_veh_colony_dart_idle", "gif": True},
            {"name": "spr_veh_colony_gunship_idle", "gif": True},
            {"name": "spr_veh_colony_stiletto_idle", "gif": True},
        ],
        "syndicate": [
            {"name": "spr_inf_syndicate_squad_idle", "gif": True},
            {"name": "spr_ms_bloodhound_idle", "gif": True},
            {"name": "spr_ms_gorgon_idle", "gif": True},
            {"name": "spr_ms_hyena_idle", "gif": True},
            {"name": "spr_ms_iron_reaver_idle", "gif": True},
            {"name": "spr_ms_marauder_idle", "gif": True},
            {"name": "spr_ms_vandal_idle", "gif": True},
            {"name": "spr_veh_syndicate_bomber_idle", "gif": True},
            {"name": "spr_veh_syndicate_chopper_idle", "gif": True},
            {"name": "spr_veh_syndicate_technical_idle", "gif": True},
        ],
        "zaibatsu": [
            {"name": "spr_inf_zaibatsu_squad_idle", "gif": True},
            {"name": "spr_ms_kage_idle", "gif": True},
            {"name": "spr_ms_kamaitachi_idle", "gif": True},
            {"name": "spr_ms_muramasa_idle", "gif": True},
            {"name": "spr_ms_ronin_idle", "gif": True},
            {"name": "spr_ms_takahashi_custom_idle", "gif": True},
            {"name": "spr_ms_tessen_idle", "gif": True},
            {"name": "spr_veh_zaibatsu_drone_jet_idle", "gif": True},
            {"name": "spr_veh_zaibatsu_kurogane_idle", "gif": True},
            {"name": "spr_veh_zaibatsu_rotor_idle", "gif": True},
        ],
        "martian": [
            {"name": "spr_ms_martian_seeker_idle", "gif": True},
        ],
        "portraits": [{"name": p, "gif": True} for p in all_portraits],
        "cutins": [
            {"name": "spr_cutin_vance", "gif": False},
            {"name": "spr_cutin_cole", "gif": False},
        ],
        "trials": [
            {"name": "spr_bg_trial_terran", "gif": False},
            {"name": "spr_bg_trial_colony", "gif": False},
            {"name": "spr_bg_trial_zaibatsu", "gif": False},
            {"name": "spr_trial_target_hulk", "gif": True},
            {"name": "spr_trial_target_drone", "gif": True},
            {"name": "spr_snes_trial_stamps", "gif": True, "sheet_cols": 3},
            {"name": "spr_snes_faction_crests", "gif": True, "sheet_cols": 4},
        ],
        "duel_stages": [
            {"name": "spr_bg_duel_earth_badlands", "gif": False},
            {"name": "spr_bg_duel_coastal_water", "gif": False},
            {"name": "spr_bg_duel_deep_space", "gif": False},
            {"name": "spr_bg_duel_mars_slag", "gif": False},
            {"name": "spr_bg_duel_hephaestus_hull", "gif": False},
        ],
        "vehicles": [
            {"name": "spr_mini_veh_dropship", "gif": False},
            {"name": "spr_mini_veh_heavy_tank", "gif": False},
            {"name": "spr_mini_veh_gunship", "gif": False},
            {"name": "spr_mini_veh_technical", "gif": False},
            {"name": "spr_mini_ship_hephaestus", "gif": False},
            {"name": "spr_veh_wreckage_plane", "gif": True},
            {"name": "spr_veh_wreckage_tank", "gif": True},
            {"name": "spr_inf_suppressed", "gif": True},
        ],
        "tokens": [{"name": t, "gif": False} for t in all_tok],
        "weapons": [
            {"name": "spr_wpn_abc_needle_pistol", "gif": True},
            {"name": "spr_wpn_abc_tachyon_katana", "gif": True},
            {"name": "spr_wpn_abc_tessen_fan", "gif": True},
            {"name": "spr_wpn_ocl_beam_lance", "gif": True},
            {"name": "spr_wpn_ocl_beam_spray", "gif": True},
            {"name": "spr_wpn_ocl_deflector_wing", "gif": True},
            {"name": "spr_wpn_rsc_harpoon_winch", "gif": True},
            {"name": "spr_wpn_rsc_rock_saw", "gif": True},
            {"name": "spr_wpn_rsc_scrap_flechette", "gif": True},
            {"name": "spr_wpn_tc_cannon_150mm", "gif": True},
            {"name": "spr_wpn_tc_carbine_90mm", "gif": True},
            {"name": "spr_wpn_tc_tower_shield", "gif": True},
            {"name": "spr_tech_icons", "gif": True, "sheet_cols": 6},
            {"name": "spr_alloy_accents", "gif": True, "sheet_cols": 5},
            {"name": "spr_alloy_tier_crests", "gif": True, "sheet_cols": 4},
        ],
    }


def refresh_all(categories: list[str] | None = None) -> tuple[int, int]:
    manifest = build_showcase_manifest()
    selected = categories or list(manifest.keys())
    total_written = 0
    total_removed = 0

    for cat in selected:
        if cat not in manifest:
            raise KeyError(f"Unknown showcase category: {cat}")
        out_dir = os.path.join(SHOWCASE_DIR, cat)
        written_cat: list[str] = []

        for spec in manifest[cat]:
            written_cat.extend(
                export_sprite(
                    spec["name"],
                    out_dir,
                    export_gif=spec.get("gif", True),
                    contact_sheet_cols=spec.get("sheet_cols"),
                )
            )

        if cat == "tokens":
            tok_imgs = [scale_2x(load_sprite_frames(spec["name"])[0][0]) for spec in manifest["tokens"]]
            sheet_path = os.path.join(out_dir, "tokens_sheet_2x.png")
            build_contact_sheet(tok_imgs, cols=7, cell_pad=8).save(sheet_path, "PNG", optimize=True)
            written_cat.append(sheet_path)

        removed = clean_directory_stale_files(out_dir, written_cat)
        total_written += len(written_cat)
        total_removed += len(removed)
        print(f"  [{cat:12s}] exported {len(written_cat):3d} file(s), removed {len(removed)} stale")

    return total_written, total_removed


def main() -> int:
    parser = argparse.ArgumentParser(description="Refresh 2x PNG & animated GIF showcase galleries.")
    parser.add_argument(
        "--category",
        action="append",
        help="Optional showcase category to refresh (repeatable; defaults to all).",
    )
    args = parser.parse_args()
    print("=== Refreshing docs/art_showcase/ (2x NEAREST PNG + disposal=2 GIF) ===")
    written, removed = refresh_all(args.category)
    print(f"=== Showcase Refresh Complete: {written} file(s) written, {removed} stale file(s) removed ===")
    return 0


if __name__ == "__main__":
    sys.exit(main())
