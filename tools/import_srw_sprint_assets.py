#!/usr/bin/env python3
"""
Reusable :20 ET Sprint Importer & Chroma-Key Pipeline for MechMakerConcept: Iron Vanguard.

Implements `docs/art_manifests/raster_generation_manifest.md` Sec 0.2:
  - Outer-corner BFS flood-fill of #FF00FF magenta (tolerance <= 32, default 32)
  - Interior enclosed #FF00FF pocket cleanup without eroding valid reds/pinks/purples
  - 1px edge magenta-despill pass
  - Optional 1px interior pinhole repair (--fill-pinholes) & bright-halo trim (--clean-halo)
  - Mandatory post-keying count_magenta_pixels == 0 assertion
  - Horizontal strip slicing (N * src_w x src_h) & exact / ground_anchor framing
  - Hard-refusal safety guards:
      * NEVER touch sprites/spr_fx_explosion (frozen SHA-256)
      * NEVER rewrite existing sprites/spr_ms_*/*.yy (including frame-count mismatches)
      * Non-spr_ms_* frame expansion requires --expand-frames and preserves Frame 0 / layer UUIDs
  - Lockstep PNG sync (root PNG == frame 0 PNG == layer PNG) & conditional _strip<N>.png
  - Strict valid JSON .yy / MechMakerConcept.yyp generation & --check-yyp validation
  - Single-asset CLI, --batch <manifest.json>, and --dry-run in-memory verification
"""

from __future__ import annotations

import argparse
from collections import deque
from dataclasses import dataclass, field
import glob
import io
import json
import os
import re
import sys
from typing import Any
import uuid

from PIL import Image


DEFAULT_PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
FROZEN_SPRITE_NAMES = frozenset({"spr_fx_explosion"})
STARTER_CENTERED_WEAPONS = frozenset({
    "spr_wpn_starter_mg_90",
    "spr_wpn_heat_hawk",
    "spr_wpn_ballistic_buckler",
})

RESAMPLE_MODES = {
    "nearest": Image.Resampling.NEAREST,
    "lanczos": Image.Resampling.LANCZOS,
    "bilinear": Image.Resampling.BILINEAR,
    "bicubic": Image.Resampling.BICUBIC,
}


@dataclass
class SpriteDefaults:
    width: int
    height: int
    origin_index: int
    xorigin: int
    yorigin: int
    fps: float
    fit_mode: str
    chroma_key: bool = True


@dataclass
class ImportResult:
    sprite_name: str
    frames_count: int
    size: tuple[int, int]
    origin: tuple[int, int, int]
    fps: float
    fit_mode: str
    dry_run: bool
    wrote_yy: bool
    wrote_strip: bool
    registered_in_yyp: bool
    halo_pixels: int
    pinhole_pixels: int
    magenta_pixels: int
    written_files: list[str] = field(default_factory=list)


# ---------------------------------------------------------------------------
# Pixel Detectors & Chroma-Key / Cleanup Pipeline
# ---------------------------------------------------------------------------

def is_strict_magenta(r: int, g: int, b: int, a: int = 255) -> bool:
    """Exact predicate from test_art_integrity_and_wiring.py / test_visual_overhaul_rubric.py."""
    return a > 0 and r >= 165 and b >= 165 and g <= 80 and (r - g) >= 100 and (b - g) >= 100


def count_magenta_pixels(im: Image.Image) -> int:
    """Count pixels matching the repository's strict #FF00FF leak predicate."""
    rgba = im.convert("RGBA")
    raw = rgba.tobytes()
    cnt = 0
    for i in range(0, len(raw), 4):
        if is_strict_magenta(raw[i], raw[i + 1], raw[i + 2], raw[i + 3]):
            cnt += 1
    return cnt


def count_halo_and_pinholes(im: Image.Image) -> tuple[int, int]:
    """Exact replica of tools/audit_sprites.py bright-halo & 1px interior pinhole detector."""
    rgba = im.convert("RGBA")
    w, h = rgba.size
    if w < 3 or h < 3:
        return 0, 0
    px = rgba.load()
    halo = 0
    pinholes = 0
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            r, g, b, a = px[x, y]
            if a == 0:
                opaque_n = sum(
                    1 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))
                    if px[x + dx, y + dy][3] > 0
                )
                if opaque_n == 4:
                    pinholes += 1
            elif (r + g + b) / 3.0 > 205 and (max(r, g, b) - min(r, g, b)) < 30:
                if any(px[x + dx, y + dy][3] == 0 for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))):
                    halo += 1
    return halo, pinholes


def _is_magenta_candidate(r: int, g: int, b: int, a: int, tolerance: int) -> bool:
    """Check whether a pixel is #FF00FF background/fringe within configured tolerance (<= 32)."""
    if a == 0:
        return False
    if tolerance == 0:
        return r == 255 and g == 0 and b == 255
    # Pure/near-#FF00FF scaled by tolerance; at tol >= 24 also catch JPEG chroma fringe
    # matching the strict-magenta envelope so zero leak pixels survive.
    max_dev = int(round(tolerance * 2.5))
    if max(255 - r, g, 255 - b) <= max_dev and (r - g) >= 100 and (b - g) >= 100:
        return True
    if tolerance >= 24 and is_strict_magenta(r, g, b, a):
        return True
    return False


def _is_soft_magenta_fringe(r: int, g: int, b: int, a: int, tolerance: int) -> bool:
    """Softer 1px boundary fringe check used only adjacent to cleared background."""
    if a == 0 or tolerance == 0:
        return False
    if is_strict_magenta(r, g, b, a):
        return True
    if tolerance >= 16 and r >= 135 and b >= 135 and g <= 95 and (r - g) >= 45 and (b - g) >= 45:
        return True
    return False


def _fill_interior_pinholes(im: Image.Image, passes: int = 2) -> Image.Image:
    """Fill 1px transparent pinholes surrounded on all 4 cardinal sides by opaque pixels."""
    w, h = im.size
    if w < 3 or h < 3:
        return im
    px = im.load()
    for _ in range(passes):
        fills: list[tuple[int, int, tuple[int, int, int, int]]] = []
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                if px[x, y][3] == 0:
                    ns = [px[x + dx, y + dy] for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))]
                    if all(n[3] > 0 for n in ns):
                        fills.append((
                            x,
                            y,
                            (
                                sum(n[0] for n in ns) // 4,
                                sum(n[1] for n in ns) // 4,
                                sum(n[2] for n in ns) // 4,
                                255,
                            ),
                        ))
        if not fills:
            break
        for x, y, col in fills:
            px[x, y] = col
    return im


def _trim_bright_edge_halo(im: Image.Image, passes: int = 1) -> Image.Image:
    """Remove neutral bright edge fringe pixels matching audit_sprites.py's halo detector."""
    w, h = im.size
    if w < 3 or h < 3:
        return im
    px = im.load()
    for _ in range(passes):
        to_clear: list[tuple[int, int]] = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a > 0 and (r + g + b) / 3.0 > 205 and (max(r, g, b) - min(r, g, b)) < 30:
                    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 0:
                            to_clear.append((x, y))
                            break
        if not to_clear:
            break
        for x, y in to_clear:
            px[x, y] = (0, 0, 0, 0)
    return im


def chroma_key_magenta(
    im: Image.Image,
    *,
    tolerance: int = 32,
    clean_pockets: bool = True,
    despill: bool = True,
    fill_pinholes: bool = False,
    clean_halo: bool = False,
    binarize_alpha: bool = False,
    assert_zero_magenta: bool = True,
) -> Image.Image:
    """
    Key #FF00FF magenta background via outer-corner BFS + enclosed pocket cleanup + 1px despill.

    Raises ValueError if tolerance is outside [0, 32] or if assert_zero_magenta is True
    and any strict magenta pixel remains after keying.
    """
    if not isinstance(tolerance, int) or tolerance < 0 or tolerance > 32:
        raise ValueError(f"tolerance must be an integer in [0, 32], got {tolerance!r}")

    out = im.convert("RGBA").copy()
    w, h = out.size
    if w == 0 or h == 0:
        return out
    px = out.load()

    # 1. Outer-corner & border BFS flood-fill (traversing already-transparent border margins too)
    visited: set[tuple[int, int]] = set()
    q: deque[tuple[int, int]] = deque()

    seed_coords: list[tuple[int, int]] = [
        (0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)
    ]
    for x in range(w):
        seed_coords.append((x, 0))
        seed_coords.append((x, h - 1))
    for y in range(h):
        seed_coords.append((0, y))
        seed_coords.append((w - 1, y))

    for sx, sy in seed_coords:
        if (sx, sy) in visited:
            continue
        r, g, b, a = px[sx, sy]
        if a == 0 or _is_magenta_candidate(r, g, b, a, tolerance):
            visited.add((sx, sy))
            q.append((sx, sy))

    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in visited:
                r, g, b, a = px[nx, ny]
                if a == 0 or _is_magenta_candidate(r, g, b, a, tolerance):
                    visited.add((nx, ny))
                    q.append((nx, ny))

    # 2. Interior enclosed #FF00FF pocket cleanup (gaps inside arms/weapon loops/handles)
    if clean_pockets:
        pocket_visited: set[tuple[int, int]] = set()
        for y in range(h):
            for x in range(w):
                if (x, y) in pocket_visited:
                    continue
                r, g, b, a = px[x, y]
                if _is_magenta_candidate(r, g, b, a, tolerance):
                    pq: deque[tuple[int, int]] = deque([(x, y)])
                    pocket_visited.add((x, y))
                    while pq:
                        cx, cy = pq.popleft()
                        px[cx, cy] = (0, 0, 0, 0)
                        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in pocket_visited:
                                nr, ng, nb, na = px[nx, ny]
                                if _is_magenta_candidate(nr, ng, nb, na, tolerance):
                                    pocket_visited.add((nx, ny))
                                    pq.append((nx, ny))

    # 3. 1px magenta-despill pass on edge pixels adjacent to transparent pixels
    if despill and tolerance > 0:
        to_clear: list[tuple[int, int]] = []
        to_despill: list[tuple[int, int, tuple[int, int, int, int]]] = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                touches_transparent = False
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 0:
                        touches_transparent = True
                        break
                if not touches_transparent:
                    continue
                if _is_soft_magenta_fringe(r, g, b, a, tolerance):
                    to_clear.append((x, y))
                elif (r - g) >= 24 and (b - g) >= 24 and r > g and b > g:
                    # Neutralize magenta contamination on dark/mid ink outlines without deleting outline
                    new_r = min(r, g + 12)
                    new_b = min(b, g + 12)
                    to_despill.append((x, y, (new_r, g, new_b, a)))
        for x, y in to_clear:
            px[x, y] = (0, 0, 0, 0)
        for x, y, col in to_despill:
            px[x, y] = col

    if binarize_alpha:
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                if a < 128:
                    px[x, y] = (0, 0, 0, 0)
                elif a < 255:
                    px[x, y] = (r, g, b, 255)

    if clean_halo:
        _trim_bright_edge_halo(out, passes=1)

    if fill_pinholes:
        _fill_interior_pinholes(out, passes=2)

    if assert_zero_magenta:
        remaining = count_magenta_pixels(out)
        if remaining > 0:
            raise ValueError(
                f"Post-keying assertion failed: {remaining} strict #FF00FF magenta pixel(s) remain"
            )

    return out


def clean_strip_frames(
    frames: list[Image.Image],
    *,
    chroma_key: bool = True,
    tolerance: int = 32,
    clean_pockets: bool = True,
    despill: bool = True,
    fill_pinholes: bool = False,
    clean_halo: bool = False,
    binarize_alpha: bool = False,
) -> list[Image.Image]:
    """Run chroma-keying/cleanup and strict zero-magenta assertion on every frame in a strip."""
    cleaned: list[Image.Image] = []
    for idx, frame in enumerate(frames):
        if chroma_key:
            c = chroma_key_magenta(
                frame,
                tolerance=tolerance,
                clean_pockets=clean_pockets,
                despill=despill,
                fill_pinholes=fill_pinholes,
                clean_halo=clean_halo,
                binarize_alpha=binarize_alpha,
                assert_zero_magenta=True,
            )
        else:
            c = frame.convert("RGBA").copy()
            if clean_halo:
                _trim_bright_edge_halo(c, passes=1)
            if fill_pinholes:
                _fill_interior_pinholes(c, passes=2)
            remaining = count_magenta_pixels(c)
            if remaining > 0:
                raise ValueError(
                    f"Frame {idx}: {remaining} strict #FF00FF magenta pixel(s) detected with chroma_key=False"
                )
        cleaned.append(c)
    return cleaned


# ---------------------------------------------------------------------------
# Horizontal Strip Slicing & Canvas Fitting
# ---------------------------------------------------------------------------

def infer_frame_count(
    strip_size: tuple[int, int],
    target_size: tuple[int, int] | None = None,
) -> int:
    """Infer horizontal frame count N from strip dimensions and target frame dimensions."""
    sw, sh = strip_size
    if sw <= 0 or sh <= 0:
        raise ValueError(f"Invalid strip dimensions {strip_size}")

    if target_size is None:
        if sw >= sh and sw % sh == 0:
            return sw // sh
        return 1

    tw, th = target_size
    if tw <= 0 or th <= 0:
        raise ValueError(f"Invalid target frame size {target_size}")

    if sw == tw and sh == th:
        return 1
    if sh == th and sw % tw == 0:
        return sw // tw
    if tw == th and sw >= sh and sw % sh == 0:
        return sw // sh

    expected_cell_w = sh * (float(tw) / float(th))
    if expected_cell_w > 0:
        approx_n = sw / expected_cell_w
        rounded_n = int(round(approx_n))
        if rounded_n >= 1 and abs(approx_n - rounded_n) <= 0.02 and sw % rounded_n == 0:
            return rounded_n

    raise ValueError(
        f"Cannot unambiguously infer frame count for strip {sw}x{sh} -> target {tw}x{th}; pass --frames explicitly"
    )


def slice_horizontal_strip(
    im: Image.Image,
    frame_size: tuple[int, int] | None = None,
    num_frames: int | None = None,
) -> list[Image.Image]:
    """Slice a horizontal strip into N equal-width frames."""
    rgba = im.convert("RGBA")
    sw, sh = rgba.size
    if num_frames is None:
        n = infer_frame_count((sw, sh), frame_size)
    else:
        n = int(num_frames)
    if n < 1:
        raise ValueError(f"Frame count must be >= 1, got {n}")
    if sw % n != 0:
        raise ValueError(f"Strip width {sw} is not evenly divisible by {n} frames")

    cell_w = sw // n
    return [rgba.crop((i * cell_w, 0, (i + 1) * cell_w, sh)) for i in range(n)]


def fit_frame_to_canvas(
    im: Image.Image,
    target_size: tuple[int, int],
    *,
    fit_mode: str = "exact",
    origin: tuple[int, int] | None = None,
    resample: Image.Resampling = Image.Resampling.NEAREST,
    target_h: int | None = None,
    margin_x: int = 18,
    top_margin: int = 4,
    _forced_scale: float | None = None,
) -> Image.Image:
    """
    Place a single cleaned frame onto a target_size RGBA canvas.

    Modes:
      - 'exact': keep exact dimensions or resize to target_size.
      - 'ground_anchor': trim transparent bbox, scale proportionally into safe bounds,
        and anchor bottom-center to origin (default (80, 145) on 160x160).
    """
    tw, th = target_size
    if tw <= 0 or th <= 0:
        raise ValueError(f"Invalid target_size {target_size}")

    rgba = im.convert("RGBA")
    if fit_mode == "exact":
        if rgba.size == (tw, th):
            return rgba.copy()
        return rgba.resize((tw, th), resample)

    if fit_mode != "ground_anchor":
        raise ValueError(f"Unsupported fit_mode {fit_mode!r}; expected 'exact' or 'ground_anchor'")

    bbox = rgba.getbbox()
    if not bbox:
        return Image.new("RGBA", (tw, th), (0, 0, 0, 0))

    ox, oy = origin if origin is not None else (tw // 2, int(round(th * 145.0 / 160.0)))
    crop = rgba.crop(bbox)
    cw, ch = crop.size

    if _forced_scale is not None:
        scale = _forced_scale
    else:
        max_w = max(1, tw - margin_x)
        max_h = target_h if target_h is not None else max(1, oy - 17)
        scale = min(float(max_w) / max(1, cw), float(max_h) / max(1, ch))

    nw = max(1, min(tw, int(round(cw * scale))))
    nh = max(1, min(th, int(round(ch * scale))))
    resized = crop.resize((nw, nh), resample)

    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    paste_x = ox - (nw // 2)
    paste_x = max(0, min(tw - nw, paste_x))
    paste_y = max(top_margin, oy - nh)
    if paste_y + nh > th:
        paste_y = max(0, th - nh)
    canvas.paste(resized, (paste_x, paste_y), resized)
    return canvas


def fit_strip_frames(
    frames: list[Image.Image],
    target_size: tuple[int, int],
    *,
    fit_mode: str = "exact",
    origin: tuple[int, int] | None = None,
    resample: Image.Resampling = Image.Resampling.NEAREST,
    target_h: int | None = None,
    margin_x: int = 18,
    top_margin: int = 4,
    preserve_strip_scale: bool = True,
) -> list[Image.Image]:
    """Fit all frames of a strip onto target_size canvases, preserving relative scale if ground_anchor."""
    if not frames:
        raise ValueError("frames list cannot be empty")

    forced_scale: float | None = None
    if fit_mode == "ground_anchor" and preserve_strip_scale and len(frames) > 1:
        tw, th = target_size
        ox, oy = origin if origin is not None else (tw // 2, int(round(th * 145.0 / 160.0)))
        max_w = max(1, tw - margin_x)
        max_h = target_h if target_h is not None else max(1, oy - 17)
        max_cw = 0
        max_ch = 0
        for fr in frames:
            bb = fr.getbbox()
            if bb:
                max_cw = max(max_cw, bb[2] - bb[0])
                max_ch = max(max_ch, bb[3] - bb[1])
        if max_cw > 0 and max_ch > 0:
            forced_scale = min(float(max_w) / max_cw, float(max_h) / max_ch)

    return [
        fit_frame_to_canvas(
            fr,
            target_size,
            fit_mode=fit_mode,
            origin=origin,
            resample=resample,
            target_h=target_h,
            margin_x=margin_x,
            top_margin=top_margin,
            _forced_scale=forced_scale,
        )
        for fr in frames
    ]


# ---------------------------------------------------------------------------
# Sprite Naming Conventions, Schema & Safety Guards
# ---------------------------------------------------------------------------

def default_sprite_spec(sprite_name: str) -> SpriteDefaults:
    """Return canonical dimensions, origin, FPS, and fit mode from docs/67 v2.1.0."""
    if sprite_name in STARTER_CENTERED_WEAPONS:
        return SpriteDefaults(160, 160, 9, 80, 80, 0.0, "exact", True)
    if sprite_name.startswith(("spr_ms_", "spr_veh_", "spr_inf_", "spr_trial_target_", "spr_alloy_", "spr_wpn_")):
        fps = 8.0 if sprite_name.startswith("spr_wpn_") else 6.0
        return SpriteDefaults(160, 160, 9, 80, 145, fps, "ground_anchor", True)
    if sprite_name.startswith("spr_portrait_"):
        return SpriteDefaults(200, 200, 0, 0, 0, 8.0, "exact", False)
    if sprite_name.startswith("spr_cutin_"):
        return SpriteDefaults(384, 128, 0, 0, 0, 0.0, "exact", True)
    if sprite_name.startswith("spr_tok_"):
        return SpriteDefaults(48, 48, 9, 24, 24, 1.0, "exact", True)
    if sprite_name == "spr_tech_icons":
        return SpriteDefaults(48, 48, 0, 0, 0, 0.0, "exact", True)
    if sprite_name.startswith("spr_mini_veh_"):
        return SpriteDefaults(64, 64, 0, 0, 0, 0.0, "exact", True)
    if sprite_name.startswith("spr_mini_ship_"):
        return SpriteDefaults(64, 64, 4, 32, 32, 0.0, "exact", True)
    if sprite_name.startswith(("spr_bg_", "spr_loc_", "spr_map_")):
        return SpriteDefaults(683, 384, 0, 0, 0, 0.0, "exact", False)
    return SpriteDefaults(160, 160, 9, 80, 145, 6.0, "ground_anchor", True)


def load_json_tolerant(path: str) -> dict[str, Any]:
    with open(path, "r", encoding="utf-8") as f:
        raw = f.read()
    cleaned = re.sub(r",(\s*[}\]])", r"\1", raw)
    return json.loads(cleaned)


def validate_yy_schema(yy: dict[str, Any], sprite_name: str) -> None:
    """Validate GameMaker Studio 2 sprite .yy schema against tools/validate_project.py rules."""
    if yy.get("$GMSprite") != "v2":
        raise ValueError(f"{sprite_name}.yy: $GMSprite must be 'v2', got {yy.get('$GMSprite')!r}")
    layers = yy.get("layers", [])
    if not layers:
        raise ValueError(f"{sprite_name}.yy: missing layers[]")
    for lyr in layers:
        if lyr.get("$GMImageLayer") != "":
            raise ValueError(f"{sprite_name}.yy: $GMImageLayer must be '', got {lyr.get('$GMImageLayer')!r}")
    seq = yy.get("sequence", {})
    if seq.get("$GMSequence") != "v1" or seq.get("resourceType") != "GMSequence":
        raise ValueError(f"{sprite_name}.yy: invalid sequence $GMSequence/resourceType")
    tracks = seq.get("tracks", [])
    if not tracks or tracks[0].get("$GMSpriteFramesTrack") != "":
        raise ValueError(f"{sprite_name}.yy: missing $GMSpriteFramesTrack")
    kf_store = tracks[0].get("keyframes", {})
    if kf_store.get("$KeyframeStore<SpriteFrameKeyframe>") != "":
        raise ValueError(f"{sprite_name}.yy: missing $KeyframeStore<SpriteFrameKeyframe>")
    kfs = kf_store.get("Keyframes", [])
    frames = yy.get("frames", [])
    if len(kfs) != len(frames):
        raise ValueError(f"{sprite_name}.yy: keyframe count {len(kfs)} != frames count {len(frames)}")
    for kf in kfs:
        if kf.get("$Keyframe<SpriteFrameKeyframe>") != "":
            raise ValueError(f"{sprite_name}.yy: missing $Keyframe<SpriteFrameKeyframe>")
        ch0 = kf.get("Channels", {}).get("0", {})
        if ch0.get("$SpriteFrameKeyframe") != "":
            raise ValueError(f"{sprite_name}.yy: missing $SpriteFrameKeyframe")
    if "swfPrecision" not in yy:
        raise ValueError(f"{sprite_name}.yy: missing swfPrecision")


def _make_frame_entry(fid: str) -> dict[str, Any]:
    return {
        "$GMSpriteFrame": "v1",
        "%Name": fid,
        "name": fid,
        "resourceType": "GMSpriteFrame",
        "resourceVersion": "2.0",
    }


def _make_keyframe_entry(sprite_name: str, fid: str, idx: int, kf_id: str | None = None) -> dict[str, Any]:
    return {
        "$Keyframe<SpriteFrameKeyframe>": "",
        "Channels": {
            "0": {
                "$SpriteFrameKeyframe": "",
                "Id": {
                    "name": fid,
                    "path": f"sprites/{sprite_name}/{sprite_name}.yy",
                },
                "resourceType": "SpriteFrameKeyframe",
                "resourceVersion": "2.0",
            }
        },
        "Disabled": False,
        "id": kf_id or str(uuid.uuid4()),
        "IsCreationKey": False,
        "Key": float(idx),
        "Length": 1.0,
        "resourceType": "Keyframe<SpriteFrameKeyframe>",
        "resourceVersion": "2.0",
        "Stretch": False,
    }


def build_sprite_yy(
    sprite_name: str,
    *,
    width: int,
    height: int,
    frame_ids: list[str],
    layer_id: str,
    origin_index: int,
    xorigin: int,
    yorigin: int,
    fps: float,
) -> dict[str, Any]:
    """Construct a strict valid GameMaker Studio 2 sprite .yy dictionary."""
    return {
        "$GMSprite": "v2",
        "%Name": sprite_name,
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
        "frames": [_make_frame_entry(fid) for fid in frame_ids],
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
        "name": sprite_name,
        "nineSlice": None,
        "origin": origin_index,
        "parent": {"name": "MechMakerConcept", "path": "MechMakerConcept.yyp"},
        "preMultiplyAlpha": False,
        "resourceType": "GMSprite",
        "resourceVersion": "2.0",
        "sequence": {
            "$GMSequence": "v1",
            "%Name": sprite_name,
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
            "length": float(len(frame_ids)),
            "lockOrigin": False,
            "moments": {
                "$KeyframeStore<MomentsEventKeyframe>": "",
                "Keyframes": [],
                "resourceType": "KeyframeStore<MomentsEventKeyframe>",
                "resourceVersion": "2.0",
            },
            "name": sprite_name,
            "playback": 1,
            "playbackSpeed": float(fps),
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
                            _make_keyframe_entry(sprite_name, fid, idx)
                            for idx, fid in enumerate(frame_ids)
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
            "xorigin": xorigin,
            "yorigin": yorigin,
        },
        "swatchColours": None,
        "swfPrecision": 0.5,
        "textureGroupId": {"name": "Default", "path": "texturegroups/Default"},
        "type": 0,
        "VTile": False,
        "width": width,
    }


def expand_existing_yy_frames(
    yy: dict[str, Any],
    sprite_name: str,
    target_frame_count: int,
    *,
    fps_override: float | None = None,
) -> tuple[dict[str, Any], list[str], str, list[str]]:
    """
    Update a non-spr_ms_* .yy frame count while preserving Frame 0 UUID,
    existing frame UUIDs (0..k-1), existing layer UUIDs, and playbackSpeed.

    Returns (updated_yy, new_frame_ids, layer_id, removed_frame_ids).
    """
    if sprite_name.startswith("spr_ms_"):
        raise RuntimeError(
            f"HARD REFUSAL: Cannot expand or rewrite existing spr_ms_* .yy ({sprite_name}.yy)"
        )

    out = json.loads(json.dumps(yy))
    existing_frames = [f["name"] for f in out.get("frames", [])]
    layers = out.get("layers", [])
    if not layers:
        raise ValueError(f"{sprite_name}.yy has no layers")
    layer_id = layers[0]["name"]

    old_kfs = (
        out.get("sequence", {})
        .get("tracks", [{}])[0]
        .get("keyframes", {})
        .get("Keyframes", [])
    )
    old_kf_ids = {
        kf.get("Channels", {}).get("0", {}).get("Id", {}).get("name"): kf.get("id")
        for kf in old_kfs
    }

    preserved = existing_frames[:target_frame_count]
    removed = existing_frames[target_frame_count:]
    frame_ids = list(preserved)
    while len(frame_ids) < target_frame_count:
        frame_ids.append(str(uuid.uuid4()))

    out["frames"] = [_make_frame_entry(fid) for fid in frame_ids]
    seq = out["sequence"]
    seq["length"] = float(target_frame_count)
    if fps_override is not None:
        seq["playbackSpeed"] = float(fps_override)
    seq["tracks"][0]["keyframes"]["Keyframes"] = [
        _make_keyframe_entry(sprite_name, fid, idx, kf_id=old_kf_ids.get(fid))
        for idx, fid in enumerate(frame_ids)
    ]
    validate_yy_schema(out, sprite_name)
    return out, frame_ids, layer_id, removed


def assert_sprite_safety(sprite_name: str) -> None:
    """Enforce hard-refusal safety guards against frozen assets."""
    clean_name = os.path.basename(sprite_name.rstrip("/\\"))
    if clean_name in FROZEN_SPRITE_NAMES or "spr_fx_explosion" in sprite_name.replace("\\", "/").split("/"):
        raise RuntimeError(
            f"HARD REFUSAL: {sprite_name} targets frozen asset sprites/spr_fx_explosion (SHA-256 locked)."
        )


# ---------------------------------------------------------------------------
# .yyp Validation & Registration
# ---------------------------------------------------------------------------

def check_yyp_registrations(project_root: str) -> dict[str, Any]:
    """
    Verify MechMakerConcept.yyp strict JSON validity and 1:1 sprite registration parity.
    """
    yyp_path = os.path.join(project_root, "MechMakerConcept.yyp")
    errors: list[str] = []
    strict_json = True

    if not os.path.exists(yyp_path):
        return {
            "ok": False,
            "strict_json": False,
            "total_on_disk": 0,
            "total_in_yyp": 0,
            "missing_in_yyp": [],
            "dangling_in_yyp": [],
            "duplicate_entries": [],
            "invalid_paths": [],
            "errors": [f"Missing {yyp_path}"],
        }

    with open(yyp_path, "r", encoding="utf-8") as f:
        raw = f.read()

    try:
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        strict_json = False
        errors.append(f"MechMakerConcept.yyp is not strict valid JSON: {exc}")
        data = json.loads(re.sub(r",(\s*[}\]])", r"\1", raw))

    spr_in_yyp: dict[str, str] = {}
    duplicate_entries: list[str] = []
    invalid_paths: list[str] = []
    dangling_in_yyp: list[str] = []

    for entry in data.get("resources", []):
        rid = entry.get("id", {})
        name = rid.get("name", "")
        path = rid.get("path", "").replace("\\", "/")
        if not path.startswith("sprites/"):
            continue
        expected_path = f"sprites/{name}/{name}.yy"
        if path != expected_path:
            invalid_paths.append(f"{name}: {path} != {expected_path}")
        if name in spr_in_yyp:
            duplicate_entries.append(name)
        spr_in_yyp[name] = path
        if not os.path.exists(os.path.join(project_root, path)):
            dangling_in_yyp.append(path)

    disk_yys = sorted(glob.glob(os.path.join(project_root, "sprites", "*", "*.yy")))
    disk_sprites: dict[str, str] = {}
    for yy_p in disk_yys:
        sname = os.path.basename(os.path.dirname(yy_p))
        rel_p = f"sprites/{sname}/{sname}.yy"
        disk_sprites[sname] = rel_p

    missing_in_yyp = sorted(sname for sname in disk_sprites if sname not in spr_in_yyp)

    if duplicate_entries:
        errors.append(f"Duplicate sprite entries in .yyp: {sorted(set(duplicate_entries))}")
    if invalid_paths:
        errors.append(f"Invalid sprite paths in .yyp: {invalid_paths}")
    if dangling_in_yyp:
        errors.append(f"Dangling sprite entries in .yyp missing on disk: {sorted(dangling_in_yyp)}")
    if missing_in_yyp:
        errors.append(f"Sprites on disk missing from .yyp: {missing_in_yyp}")

    return {
        "ok": len(errors) == 0,
        "strict_json": strict_json,
        "total_on_disk": len(disk_sprites),
        "total_in_yyp": len(spr_in_yyp),
        "missing_in_yyp": missing_in_yyp,
        "dangling_in_yyp": sorted(dangling_in_yyp),
        "duplicate_entries": sorted(set(duplicate_entries)),
        "invalid_paths": invalid_paths,
        "errors": errors,
    }


def register_in_yyp(
    project_root: str,
    sprite_names: list[str] | str,
    *,
    dry_run: bool = False,
) -> list[str]:
    """Idempotently register sprite names in MechMakerConcept.yyp using strict valid JSON."""
    if isinstance(sprite_names, str):
        names = [sprite_names]
    else:
        names = list(sprite_names)

    for sname in names:
        assert_sprite_safety(sname)

    yyp_path = os.path.join(project_root, "MechMakerConcept.yyp")
    data = load_json_tolerant(yyp_path)
    resources = data.setdefault("resources", [])
    existing = {r.get("id", {}).get("name") for r in resources}

    added: list[str] = []
    for sname in names:
        if sname not in existing:
            new_entry = {"id": {"name": sname, "path": f"sprites/{sname}/{sname}.yy"}}
            # Insert alphabetically inside the sprites/ block to minimize diff noise
            insert_idx = len(resources)
            for idx, r in enumerate(resources):
                rp = r.get("id", {}).get("path", "")
                if rp.startswith("sprites/") and rp > new_entry["id"]["path"]:
                    insert_idx = idx
                    break
            resources.insert(insert_idx, new_entry)
            existing.add(sname)
            added.append(sname)

    # Validate strict JSON serialization in memory even during dry-run
    serialized = json.dumps(data, indent=2)
    json.loads(serialized)

    if added and not dry_run:
        with open(yyp_path, "w", encoding="utf-8") as f:
            f.write(serialized)

    return added


# ---------------------------------------------------------------------------
# Lockstep PNG / .yy Asset Importer
# ---------------------------------------------------------------------------

def _encode_png_bytes(im: Image.Image) -> bytes:
    buf = io.BytesIO()
    im.convert("RGBA").save(buf, format="PNG")
    return buf.getvalue()


def import_sprite_asset(
    sprite_name: str,
    input_path: str,
    *,
    project_root: str = DEFAULT_PROJECT_ROOT,
    size: tuple[int, int] | None = None,
    num_frames: int | None = None,
    fps: float | None = None,
    origin: tuple[int, int] | None = None,
    origin_index: int | None = None,
    fit_mode: str | None = None,
    resample: Image.Resampling = Image.Resampling.NEAREST,
    chroma_key: bool | None = None,
    tolerance: int = 32,
    clean_pockets: bool = True,
    despill: bool = True,
    fill_pinholes: bool = False,
    clean_halo: bool = False,
    binarize_alpha: bool = False,
    flip_x: bool = False,
    write_strip: bool = False,
    expand_frames: bool = False,
    register_yyp: bool = True,
    dry_run: bool = False,
) -> ImportResult:
    """
    Import a single image or horizontal strip into a GameMaker Studio 2 sprite asset.

    When dry_run=True, executes all slicing, chroma-keying, fitting, UUID resolution,
    halo/pinhole/magenta checks, and JSON serialization in memory without writing to disk.
    """
    assert_sprite_safety(sprite_name)

    if not os.path.exists(input_path):
        raise FileNotFoundError(f"Input image not found: {input_path}")

    defaults = default_sprite_spec(sprite_name)
    sdir = os.path.join(project_root, "sprites", sprite_name)
    yy_path = os.path.join(sdir, f"{sprite_name}.yy")
    yy_exists = os.path.exists(yy_path)

    existing_yy: dict[str, Any] | None = None
    if yy_exists:
        existing_yy = load_json_tolerant(yy_path)
        target_w = size[0] if size is not None else int(existing_yy["width"])
        target_h = size[1] if size is not None else int(existing_yy["height"])
        seq = existing_yy.get("sequence", {})
        resolved_origin_idx = origin_index if origin_index is not None else int(existing_yy.get("origin", defaults.origin_index))
        resolved_ox = origin[0] if origin is not None else int(seq.get("xorigin", defaults.xorigin))
        resolved_oy = origin[1] if origin is not None else int(seq.get("yorigin", defaults.yorigin))
        resolved_fps = float(fps) if fps is not None else float(seq.get("playbackSpeed", defaults.fps))
    else:
        target_w, target_h = size if size is not None else (defaults.width, defaults.height)
        if origin is not None:
            resolved_ox, resolved_oy = origin
            resolved_origin_idx = origin_index if origin_index is not None else (0 if (resolved_ox, resolved_oy) == (0, 0) else 9)
        else:
            resolved_ox, resolved_oy = defaults.xorigin, defaults.yorigin
            resolved_origin_idx = origin_index if origin_index is not None else defaults.origin_index
        resolved_fps = float(fps) if fps is not None else defaults.fps

    resolved_fit = fit_mode if fit_mode is not None else defaults.fit_mode
    resolved_chroma = chroma_key if chroma_key is not None else defaults.chroma_key

    # Load and optionally mirror input before slicing/keying
    with Image.open(input_path) as raw_im:
        src_im = raw_im.convert("RGBA")
    if flip_x:
        src_im = src_im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)

    # Slice strip -> chroma-key + despill + pocket clean -> fit to canvas
    raw_frames = slice_horizontal_strip(src_im, frame_size=(target_w, target_h), num_frames=num_frames)
    cleaned_frames = clean_strip_frames(
        raw_frames,
        chroma_key=resolved_chroma,
        tolerance=tolerance,
        clean_pockets=clean_pockets,
        despill=despill,
        fill_pinholes=fill_pinholes,
        clean_halo=clean_halo,
        binarize_alpha=binarize_alpha,
    )
    fitted_frames = fit_strip_frames(
        cleaned_frames,
        (target_w, target_h),
        fit_mode=resolved_fit,
        origin=(resolved_ox, resolved_oy),
        resample=resample,
    )

    # Post-fit strict magenta assertion & Frame-0 quality metrics
    total_magenta = 0
    for idx, fr in enumerate(fitted_frames):
        mag = count_magenta_pixels(fr)
        total_magenta += mag
        if mag > 0:
            raise ValueError(f"{sprite_name} frame {idx}: {mag} strict #FF00FF pixel(s) remain after fit")

    halo_px, pinhole_px = count_halo_and_pinholes(fitted_frames[0])

    # Safety guards & UUID resolution
    wrote_yy = False
    removed_frames: list[str] = []
    if yy_exists and existing_yy is not None:
        existing_w = int(existing_yy["width"])
        existing_h = int(existing_yy["height"])
        existing_frames = [f["name"] for f in existing_yy.get("frames", [])]
        existing_layers = [l["name"] for l in existing_yy.get("layers", [])]
        if not existing_layers:
            raise ValueError(f"{sprite_name}.yy has no layers")

        if sprite_name.startswith("spr_ms_"):
            if (target_w, target_h) != (existing_w, existing_h):
                raise RuntimeError(
                    f"HARD REFUSAL: {sprite_name}.yy is {existing_w}x{existing_h}; "
                    f"never rewrite existing spr_ms_* .yy for {target_w}x{target_h}."
                )
            if len(fitted_frames) != len(existing_frames):
                raise RuntimeError(
                    f"HARD REFUSAL: {sprite_name}.yy has {len(existing_frames)} frame(s); "
                    f"never rewrite existing spr_ms_* .yy for {len(fitted_frames)}-frame strip."
                )
            frame_ids = existing_frames
            layer_id = existing_layers[0]
            yy_payload = existing_yy
        else:
            if (target_w, target_h) != (existing_w, existing_h):
                raise RuntimeError(
                    f"{sprite_name}.yy expects {existing_w}x{existing_h}, got {target_w}x{target_h}"
                )
            if len(fitted_frames) != len(existing_frames):
                if not expand_frames:
                    raise RuntimeError(
                        f"{sprite_name}.yy has {len(existing_frames)} frame(s), input has {len(fitted_frames)}; "
                        f"pass --expand-frames to update non-spr_ms_* .yy."
                    )
                yy_payload, frame_ids, layer_id, removed_frames = expand_existing_yy_frames(
                    existing_yy,
                    sprite_name,
                    len(fitted_frames),
                    fps_override=fps,
                )
                wrote_yy = True
            else:
                frame_ids = existing_frames
                layer_id = existing_layers[0]
                yy_payload = existing_yy
    else:
        frame_ids = [str(uuid.uuid4()) for _ in fitted_frames]
        layer_id = str(uuid.uuid4())
        yy_payload = build_sprite_yy(
            sprite_name,
            width=target_w,
            height=target_h,
            frame_ids=frame_ids,
            layer_id=layer_id,
            origin_index=resolved_origin_idx,
            xorigin=resolved_ox,
            yorigin=resolved_oy,
            fps=resolved_fps,
        )
        validate_yy_schema(yy_payload, sprite_name)
        wrote_yy = True

    # Encode all PNG frames once so root, frame UUID, and layer UUID files are byte-identical
    encoded_frames = [_encode_png_bytes(fr) for fr in fitted_frames]

    # Conditional _strip<N>.png sidecar policy
    existing_strips = sorted(glob.glob(os.path.join(sdir, "*_strip*.png"))) if os.path.isdir(sdir) else []
    should_write_strip = bool(
        existing_strips
        or (sprite_name.startswith("spr_portrait_") and len(fitted_frames) > 1)
        or write_strip
    )

    strip_bytes: bytes | None = None
    if should_write_strip:
        strip_im = Image.new("RGBA", (target_w * len(fitted_frames), target_h), (0, 0, 0, 0))
        for idx, fr in enumerate(fitted_frames):
            strip_im.paste(fr, (idx * target_w, 0), fr)
        strip_bytes = _encode_png_bytes(strip_im)

    # Validate strict JSON in memory before writing anything
    yy_serialized = json.dumps(yy_payload, indent=2) if wrote_yy else None
    if yy_serialized is not None:
        json.loads(yy_serialized)

    written_files: list[str] = []
    if not dry_run:
        os.makedirs(sdir, exist_ok=True)
        root_png = os.path.join(sdir, f"{sprite_name}.png")
        with open(root_png, "wb") as f:
            f.write(encoded_frames[0])
        written_files.append(root_png)

        for fid, png_bytes in zip(frame_ids, encoded_frames):
            fpng = os.path.join(sdir, f"{fid}.png")
            with open(fpng, "wb") as f:
                f.write(png_bytes)
            written_files.append(fpng)

            ldir = os.path.join(sdir, "layers", fid)
            os.makedirs(ldir, exist_ok=True)
            lpng = os.path.join(ldir, f"{layer_id}.png")
            with open(lpng, "wb") as f:
                f.write(png_bytes)
            written_files.append(lpng)

        # Clean up shrunk orphan frame PNGs if non-spr_ms_* frame count was reduced
        for old_fid in removed_frames:
            old_fpng = os.path.join(sdir, f"{old_fid}.png")
            if os.path.exists(old_fpng):
                os.remove(old_fpng)
            old_ldir = os.path.join(sdir, "layers", old_fid)
            if os.path.isdir(old_ldir):
                for root_d, _, files in os.walk(old_ldir, topdown=False):
                    for fn in files:
                        os.remove(os.path.join(root_d, fn))
                os.rmdir(old_ldir)

        if strip_bytes is not None:
            target_strip = os.path.join(sdir, f"{sprite_name}_strip{len(fitted_frames)}.png")
            for old_sp in existing_strips:
                if os.path.abspath(old_sp) != os.path.abspath(target_strip) and os.path.exists(old_sp):
                    os.remove(old_sp)
            with open(target_strip, "wb") as f:
                f.write(strip_bytes)
            written_files.append(target_strip)

        if yy_serialized is not None:
            with open(yy_path, "w", encoding="utf-8") as f:
                f.write(yy_serialized)
            written_files.append(yy_path)

    registered = False
    if register_yyp and not yy_exists:
        added = register_in_yyp(project_root, [sprite_name], dry_run=dry_run)
        registered = bool(added)

    return ImportResult(
        sprite_name=sprite_name,
        frames_count=len(fitted_frames),
        size=(target_w, target_h),
        origin=(resolved_origin_idx, resolved_ox, resolved_oy),
        fps=resolved_fps,
        fit_mode=resolved_fit,
        dry_run=dry_run,
        wrote_yy=wrote_yy,
        wrote_strip=should_write_strip,
        registered_in_yyp=registered,
        halo_pixels=halo_px,
        pinhole_pixels=pinhole_px,
        magenta_pixels=total_magenta,
        written_files=written_files,
    )


def import_batch_manifest(
    manifest_path: str,
    *,
    project_root: str = DEFAULT_PROJECT_ROOT,
    dry_run: bool = False,
    default_write_strip: bool = False,
    default_expand_frames: bool = False,
    default_fill_pinholes: bool = False,
    default_clean_halo: bool = False,
) -> list[ImportResult]:
    """Import a batch JSON manifest of sprite entries."""
    with open(manifest_path, "r", encoding="utf-8") as f:
        payload = json.load(f)

    if isinstance(payload, dict):
        entries = payload.get("assets", [])
    elif isinstance(payload, list):
        entries = payload
    else:
        raise ValueError("Batch manifest must be a JSON list or an object with 'assets' list")

    if not entries:
        raise ValueError("Batch manifest contains no asset entries")

    manifest_dir = os.path.dirname(os.path.abspath(manifest_path))
    results: list[ImportResult] = []
    for entry in entries:
        sname = entry["sprite"]
        raw_in = entry["input"]
        if os.path.isabs(raw_in):
            in_path = raw_in
        elif os.path.exists(os.path.join(manifest_dir, raw_in)):
            in_path = os.path.join(manifest_dir, raw_in)
        else:
            in_path = os.path.join(project_root, raw_in)

        size = parse_size_arg(entry["size"]) if "size" in entry and entry["size"] else None
        origin = parse_origin_arg(entry["origin"]) if "origin" in entry and entry["origin"] else None
        resample_name = entry.get("resample", "nearest").lower()
        if resample_name not in RESAMPLE_MODES:
            raise ValueError(f"Unknown resample mode {resample_name!r}")

        res = import_sprite_asset(
            sname,
            in_path,
            project_root=project_root,
            size=size,
            num_frames=entry.get("frames"),
            fps=entry.get("fps"),
            origin=origin,
            origin_index=entry.get("origin_index"),
            fit_mode=entry.get("fit"),
            resample=RESAMPLE_MODES[resample_name],
            chroma_key=entry.get("chroma_key"),
            tolerance=int(entry.get("tolerance", 32)),
            clean_pockets=bool(entry.get("clean_pockets", True)),
            despill=bool(entry.get("despill", True)),
            fill_pinholes=bool(entry.get("fill_pinholes", default_fill_pinholes)),
            clean_halo=bool(entry.get("clean_halo", default_clean_halo)),
            binarize_alpha=bool(entry.get("binarize_alpha", False)),
            flip_x=bool(entry.get("flip_x", False)),
            write_strip=bool(entry.get("write_strip", default_write_strip)),
            expand_frames=bool(entry.get("expand_frames", default_expand_frames)),
            register_yyp=bool(entry.get("register_yyp", True)),
            dry_run=dry_run,
        )
        results.append(res)
    return results


# ---------------------------------------------------------------------------
# CLI Argument Parsing & Entrypoint
# ---------------------------------------------------------------------------

def parse_size_arg(val: str | list[int] | tuple[int, int]) -> tuple[int, int]:
    if isinstance(val, (list, tuple)) and len(val) == 2:
        return int(val[0]), int(val[1])
    m = re.match(r"^\s*(\d+)\s*[xX,]\s*(\d+)\s*$", str(val))
    if not m:
        raise ValueError(f"Invalid --size {val!r}; expected WxH (e.g. 160x160)")
    return int(m.group(1)), int(m.group(2))


def parse_origin_arg(val: str | list[int] | tuple[int, int]) -> tuple[int, int]:
    if isinstance(val, (list, tuple)) and len(val) == 2:
        return int(val[0]), int(val[1])
    m = re.match(r"^\s*(-?\d+)\s*[,xX]\s*(-?\d+)\s*$", str(val))
    if not m:
        raise ValueError(f"Invalid --origin {val!r}; expected X,Y (e.g. 80,145)")
    return int(m.group(1)), int(m.group(2))


def build_arg_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        description="Import :20 ET SRW sprint sprites with #FF00FF chroma-keying, GameMaker .yy UUID preservation, lockstep PNG sync, and .yyp checks."
    )
    p.add_argument("--project-root", default=DEFAULT_PROJECT_ROOT, help="Path to GameMaker project root")
    p.add_argument("--check-yyp", action="store_true", help="Verify MechMakerConcept.yyp strict JSON & sprite registration parity")
    p.add_argument("--batch", help="Path to batch JSON manifest")
    p.add_argument("--sprite", help="Target GameMaker sprite name (e.g. spr_cutin_cole)")
    p.add_argument("--input", help="Source image or horizontal strip file path")
    p.add_argument("--size", help="Target frame dimensions WxH (e.g. 160x160, 200x200, 384x128)")
    p.add_argument("--frames", type=int, help="Explicit horizontal frame count N")
    p.add_argument("--fps", type=float, help="Sequence playbackSpeed (e.g. 6.0, 8.0, 12.0)")
    p.add_argument("--origin", help="Sprite origin X,Y (e.g. 80,145 or 0,0)")
    p.add_argument("--origin-index", type=int, help="GameMaker origin enum index (0=top-left, 4=center, 9=custom)")
    p.add_argument("--fit", choices=["exact", "ground_anchor"], help="Canvas fitting mode")
    p.add_argument("--resample", choices=list(RESAMPLE_MODES.keys()), default="nearest", help="Resize filter (default: nearest)")
    p.add_argument("--tolerance", type=int, default=32, help="Chroma-key tolerance <= 32 (default: 32)")
    p.add_argument("--no-chroma-key", action="store_true", help="Skip flood-fill chroma-keying (still asserts zero #FF00FF pixels)")
    p.add_argument("--no-pocket-clean", action="store_true", help="Disable enclosed interior #FF00FF pocket cleanup")
    p.add_argument("--no-despill", action="store_true", help="Disable 1px edge magenta despill pass")
    p.add_argument("--fill-pinholes", action="store_true", help="Fill 1px transparent interior pinholes")
    p.add_argument("--clean-halo", action="store_true", help="Trim neutral bright edge halo pixels")
    p.add_argument("--binarize-alpha", action="store_true", help="Snap semi-transparent alpha to {0, 255}")
    p.add_argument("--flip-x", action="store_true", help="Flip source image horizontally before slicing/fitting")
    p.add_argument("--write-strip", action="store_true", help="Always write <sprite>_strip<N>.png sidecar")
    p.add_argument("--expand-frames", action="store_true", help="Allow expanding non-spr_ms_* .yy frame counts while preserving Frame 0/layer UUIDs")
    p.add_argument("--skip-yyp", action="store_true", help="Do not register new sprites in MechMakerConcept.yyp")
    p.add_argument("--dry-run", action="store_true", help="Run full chroma-key/slicing/UUID/JSON checks in memory without writing files")
    return p


def main(argv: list[str] | None = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)
    project_root = os.path.abspath(args.project_root)

    try:
        if args.check_yyp:
            report = check_yyp_registrations(project_root)
            print(
                f"YYP Check: strict_json={report['strict_json']} "
                f"on_disk={report['total_on_disk']} in_yyp={report['total_in_yyp']}"
            )
            if not report["ok"]:
                for err in report["errors"]:
                    print(f"  [FAIL] {err}", file=sys.stderr)
                return 1
            print("  [PASS] MechMakerConcept.yyp is strict valid JSON with 100% sprite registration parity.")
            return 0

        if args.batch:
            results = import_batch_manifest(
                args.batch,
                project_root=project_root,
                dry_run=args.dry_run,
                default_write_strip=args.write_strip,
                default_expand_frames=args.expand_frames,
                default_fill_pinholes=args.fill_pinholes,
                default_clean_halo=args.clean_halo,
            )
            for res in results:
                tag = "DRY-RUN" if res.dry_run else "IMPORTED"
                print(
                    f"[{tag}] {res.sprite_name}: {res.frames_count}f @ {res.fps} FPS "
                    f"{res.size[0]}x{res.size[1]} origin={res.origin} "
                    f"halo={res.halo_pixels} pinholes={res.pinhole_pixels} strip={res.wrote_strip}"
                )
            return 0

        if not args.sprite or not args.input:
            parser.error("Specify --check-yyp, --batch <manifest.json>, or both --sprite and --input.")

        size = parse_size_arg(args.size) if args.size else None
        origin = parse_origin_arg(args.origin) if args.origin else None
        res = import_sprite_asset(
            args.sprite,
            args.input,
            project_root=project_root,
            size=size,
            num_frames=args.frames,
            fps=args.fps,
            origin=origin,
            origin_index=args.origin_index,
            fit_mode=args.fit,
            resample=RESAMPLE_MODES[args.resample],
            chroma_key=False if args.no_chroma_key else None,
            tolerance=args.tolerance,
            clean_pockets=not args.no_pocket_clean,
            despill=not args.no_despill,
            fill_pinholes=args.fill_pinholes,
            clean_halo=args.clean_halo,
            binarize_alpha=args.binarize_alpha,
            flip_x=args.flip_x,
            write_strip=args.write_strip,
            expand_frames=args.expand_frames,
            register_yyp=not args.skip_yyp,
            dry_run=args.dry_run,
        )
        tag = "DRY-RUN" if res.dry_run else "IMPORTED"
        print(
            f"[{tag}] {res.sprite_name}: {res.frames_count}f @ {res.fps} FPS "
            f"{res.size[0]}x{res.size[1]} origin={res.origin} "
            f"halo={res.halo_pixels} pinholes={res.pinhole_pixels} strip={res.wrote_strip}"
        )
        return 0
    except Exception as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
