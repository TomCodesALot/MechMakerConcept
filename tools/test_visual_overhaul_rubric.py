#!/usr/bin/env python3
"""
tools/test_visual_overhaul_rubric.py
Deterministic black-box acceptance suite & 7-Axis Visual QA Rubric evaluator
for MechMakerConcept: Iron Vanguard (1980s Anime + GBA SRW OG1/OG2 Visual Overhaul).

Pure Python + PIL (zero external dependencies beyond Pillow).
Does NOT modify any project files.
"""

import glob
import hashlib
import json
import os
import re
import subprocess
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ---------------------------------------------------------------------------
# Frozen Baseline Constants (SPEC.md Section 1.3 & Pre-Edit Working Tree)
# ---------------------------------------------------------------------------

FROZEN_EXPLOSION_FRAME_HASHES = {
    "383b8f77-0fbe-4a0b-b959-dac54da80e22": "ab89b608d25ed33ed04c5cffd675ce8e401033e4abee455c70e9f8f2d4c1502c",
    "a3a1de33-bb36-48ce-b8a5-6a50041fa4cd": "9bca7e0e51c096a130b8683a0c3fc9b71b4e8a9b5bc9c64e5620e5826e30eb66",
    "842854f3-3ce2-46bc-86f0-077c991694f6": "b296fa628b192530674a3cfffed8d713adf3011996e21ed2853b98f58c4e874e",
    "5bca6f7c-e0c3-46de-812f-f349dbc9bfc5": "6e0d37b8e3a0f027163e93a98d38e8b3eba5eec77243f67626c2abf691436c8e",
}
FROZEN_EXPLOSION_LAYER_ID = "8c00fe70-44b9-4418-bb9d-5ce20e123662"

PRESERVED_DESTROYED_SPRITES = [
    "spr_ms_pmc_aegis_visor_destroyed",
    "spr_ms_pmc_colossus_forge_destroyed",
    "spr_ms_pmc_stratos_vector_destroyed",
    "spr_ms_ironclad_destroyed",
]

# Pre-existing IDE compaction diffs on HEAD 357ed80 (must never expand)
PRE_EXISTING_DIRTY_MS_YY = {
    "sprites/spr_ms_aether_attack_saber/spr_ms_aether_attack_saber.yy",
    "sprites/spr_ms_aether_back_idle/spr_ms_aether_back_idle.yy",
    "sprites/spr_ms_aether_fire_beam/spr_ms_aether_fire_beam.yy",
    "sprites/spr_ms_aether_hit_kinetic/spr_ms_aether_hit_kinetic.yy",
    "sprites/spr_ms_aether_idle/spr_ms_aether_idle.yy",
    "sprites/spr_ms_ballista_attack_melee/spr_ms_ballista_attack_melee.yy",
    "sprites/spr_ms_bloodhound_attack_melee/spr_ms_bloodhound_attack_melee.yy",
    "sprites/spr_ms_cassian_custom_attack_melee/spr_ms_cassian_custom_attack_melee.yy",
    "sprites/spr_ms_cassian_custom_back_idle/spr_ms_cassian_custom_back_idle.yy",
    "sprites/spr_ms_centurion_attack_melee/spr_ms_centurion_attack_melee.yy",
    "sprites/spr_ms_centurion_fire_chaingun/spr_ms_centurion_fire_chaingun.yy",
    "sprites/spr_ms_centurion_hit_kinetic/spr_ms_centurion_hit_kinetic.yy",
    "sprites/spr_ms_chronos_attack_melee/spr_ms_chronos_attack_melee.yy",
    "sprites/spr_ms_chronos_back_idle/spr_ms_chronos_back_idle.yy",
    "sprites/spr_ms_gorgon_attack_melee/spr_ms_gorgon_attack_melee.yy",
    "sprites/spr_ms_hyena_attack_claw/spr_ms_hyena_attack_claw.yy",
    "sprites/spr_ms_hyena_fire_flak/spr_ms_hyena_fire_flak.yy",
    "sprites/spr_ms_hyena_hit_kinetic/spr_ms_hyena_hit_kinetic.yy",
    "sprites/spr_ms_iron_reaver_attack_melee/spr_ms_iron_reaver_attack_melee.yy",
    "sprites/spr_ms_kage_attack_melee/spr_ms_kage_attack_melee.yy",
    "sprites/spr_ms_kage_back_idle/spr_ms_kage_back_idle.yy",
    "sprites/spr_ms_kage_fire/spr_ms_kage_fire.yy",
    "sprites/spr_ms_kage_hit_kinetic/spr_ms_kage_hit_kinetic.yy",
    "sprites/spr_ms_kage_idle/spr_ms_kage_idle.yy",
    "sprites/spr_ms_kamaitachi_attack_blade/spr_ms_kamaitachi_attack_blade.yy",
    "sprites/spr_ms_kamaitachi_back_idle/spr_ms_kamaitachi_back_idle.yy",
    "sprites/spr_ms_kamaitachi_fire_plasma/spr_ms_kamaitachi_fire_plasma.yy",
    "sprites/spr_ms_kamaitachi_hit_kinetic/spr_ms_kamaitachi_hit_kinetic.yy",
    "sprites/spr_ms_kamaitachi_idle/spr_ms_kamaitachi_idle.yy",
    "sprites/spr_ms_kepler_attack_melee/spr_ms_kepler_attack_melee.yy",
    "sprites/spr_ms_kepler_back_idle/spr_ms_kepler_back_idle.yy",
    "sprites/spr_ms_kepler_fire/spr_ms_kepler_fire.yy",
    "sprites/spr_ms_kepler_hit_kinetic/spr_ms_kepler_hit_kinetic.yy",
    "sprites/spr_ms_kepler_idle/spr_ms_kepler_idle.yy",
    "sprites/spr_ms_marauder_attack_melee/spr_ms_marauder_attack_melee.yy",
    "sprites/spr_ms_martian_seeker_attack_melee/spr_ms_martian_seeker_attack_melee.yy",
    "sprites/spr_ms_muramasa_attack_blade/spr_ms_muramasa_attack_blade.yy",
    "sprites/spr_ms_muramasa_fire_plasma/spr_ms_muramasa_fire_plasma.yy",
    "sprites/spr_ms_muramasa_hit_kinetic/spr_ms_muramasa_hit_kinetic.yy",
    "sprites/spr_ms_oberon_attack_melee/spr_ms_oberon_attack_melee.yy",
    "sprites/spr_ms_oberon_back_idle/spr_ms_oberon_back_idle.yy",
    "sprites/spr_ms_oberon_fire/spr_ms_oberon_fire.yy",
    "sprites/spr_ms_oberon_hit_kinetic/spr_ms_oberon_hit_kinetic.yy",
    "sprites/spr_ms_oberon_idle/spr_ms_oberon_idle.yy",
    "sprites/spr_ms_ronin_attack_melee/spr_ms_ronin_attack_melee.yy",
    "sprites/spr_ms_ronin_back_idle/spr_ms_ronin_back_idle.yy",
    "sprites/spr_ms_ronin_fire/spr_ms_ronin_fire.yy",
    "sprites/spr_ms_ronin_hit_kinetic/spr_ms_ronin_hit_kinetic.yy",
    "sprites/spr_ms_ronin_idle/spr_ms_ronin_idle.yy",
    "sprites/spr_ms_siegebreaker_attack_melee/spr_ms_siegebreaker_attack_melee.yy",
    "sprites/spr_ms_takahashi_custom_attack_melee/spr_ms_takahashi_custom_attack_melee.yy",
    "sprites/spr_ms_takahashi_custom_back_idle/spr_ms_takahashi_custom_back_idle.yy",
    "sprites/spr_ms_takahashi_custom_fire/spr_ms_takahashi_custom_fire.yy",
    "sprites/spr_ms_takahashi_custom_hit_kinetic/spr_ms_takahashi_custom_hit_kinetic.yy",
    "sprites/spr_ms_tessen_attack_melee/spr_ms_tessen_attack_melee.yy",
    "sprites/spr_ms_tessen_back_idle/spr_ms_tessen_back_idle.yy",
    "sprites/spr_ms_tessen_fire/spr_ms_tessen_fire.yy",
    "sprites/spr_ms_tessen_hit_kinetic/spr_ms_tessen_hit_kinetic.yy",
    "sprites/spr_ms_tessen_idle/spr_ms_tessen_idle.yy",
    "sprites/spr_ms_titan_proto_attack_melee/spr_ms_titan_proto_attack_melee.yy",
    "sprites/spr_ms_trenchcoat_attack_melee/spr_ms_trenchcoat_attack_melee.yy",
    "sprites/spr_ms_vandal_attack_melee/spr_ms_vandal_attack_melee.yy",
    "sprites/spr_ms_zephyr_attack_melee/spr_ms_zephyr_attack_melee.yy",
    "sprites/spr_ms_zephyr_back_idle/spr_ms_zephyr_back_idle.yy",
    "sprites/spr_ms_zephyr_fire/spr_ms_zephyr_fire.yy",
    "sprites/spr_ms_zephyr_hit_kinetic/spr_ms_zephyr_hit_kinetic.yy",
    "sprites/spr_ms_zephyr_idle/spr_ms_zephyr_idle.yy",
}

CORE_12F_PORTRAITS = [
    "vance", "cole", "cassian", "sorren", "cruz", "nadia", "renzo", "null07",
]

WPN_12_UPGRADES = [
    "spr_wpn_abc_needle_pistol",
    "spr_wpn_abc_tachyon_katana",
    "spr_wpn_abc_tessen_fan",
    "spr_wpn_ocl_beam_lance",
    "spr_wpn_ocl_beam_spray",
    "spr_wpn_ocl_deflector_wing",
    "spr_wpn_rsc_harpoon_winch",
    "spr_wpn_rsc_rock_saw",
    "spr_wpn_rsc_scrap_flechette",
    "spr_wpn_tc_cannon_150mm",
    "spr_wpn_tc_carbine_90mm",
    "spr_wpn_tc_tower_shield",
]

CORE_10_ALLOYS = [
    "alloy_vanguard_comp",
    "alloy_scrapper_slag",
    "alloy_aerosteel_flux",
    "alloy_hyperion_matrix",
    "alloy_adamantine_carbide",
    "alloy_chobham_reactive",
    "alloy_carbon_nanoweave",
    "alloy_solar_crimson",
    "alloy_depleted_actinide",
    "alloy_tachyon_superalloy",
]

ICONIC_16_ACE_SLUGS = [
    "vance", "briggs", "cole",
    "cassian", "sorren", "elysium", "zhao",
    "cruz", "nadia", "torval", "jackal",
    "renzo", "null07", "kuroda",
    "jin", "node0",
]

B012_IRONCLAD_VARIANTS = [
    "spr_ms_ironclad_crippled",
    "spr_ms_ironclad_crippled_idle",
    "spr_ms_ironclad_damage_both_arms",
    "spr_ms_ironclad_damage_left_arm",
    "spr_ms_ironclad_damage_right_arm",
    "spr_ms_ironclad_damage_energy",
    "spr_ms_ironclad_damage_kinetic",
    "spr_ms_ironclad_damage_melee",
    "spr_ms_ironclad_damage_rocket",
    "spr_ms_ironclad_hit_armless",
    "spr_ms_ironclad_hit_left_arm_off",
    "spr_ms_ironclad_hit_right_arm_off",
]

B012_CUSTOM_VARIANTS = [
    "spr_ms_custom_aero_striker_idle",
    "spr_ms_custom_aero_striker_back_idle",
    "spr_ms_custom_biped_heavy_idle",
    "spr_ms_custom_biped_heavy_back_idle",
    "spr_ms_custom_hover_sniper_idle",
    "spr_ms_custom_hover_sniper_back_idle",
]

B012_INF_STRIPS = [
    f"spr_inf_{fac}_squad_{pose}"
    for fac in ("terran", "colony", "syndicate", "zaibatsu")
    for pose in ("fire", "defeat", "back_idle")
]

B013_PORTRAIT_SLUGS = [
    "cole", "nadia", "null07", "renzo", "cruz", "cassian", "sorren",
    "selene_astran", "lorian_astran", "vael_martian", "omega_martian",
]

B014_PORTRAIT_SLUGS = [
    "vance", "commander_male", "commander_female", "commander_silhouette",
    "node0", "briggs", "zhao", "jackal", "jin", "elysium", "torval", "kuroda",
]


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def rel(*parts):
    return os.path.join(ROOT, *parts)


def read_text(rel_path):
    p = rel(rel_path)
    if not os.path.exists(p):
        return None
    with open(p, "r", encoding="utf-8") as f:
        return f.read()


def load_yy(path):
    raw = open(path, "r", encoding="utf-8").read()
    cleaned = re.sub(r",(\s*[}\]])", r"\1", raw)
    return json.loads(cleaned)


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            chunk = f.read(65536)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def mean_rgb_region(img, y_start=0, y_end=None):
    rgb = img.convert("RGB")
    w, h = rgb.size
    if y_end is None:
        y_end = h
    cropped = rgb.crop((0, y_start, w, y_end))
    raw = cropped.tobytes()
    return sum(raw) / float(len(raw))


def count_unique_opaque_colors(img):
    rgba = img.convert("RGBA")
    raw = rgba.tobytes()
    colors = set()
    for i in range(0, len(raw), 4):
        if raw[i + 3] > 0:
            colors.add((raw[i], raw[i + 1], raw[i + 2]))
    return len(colors)


def count_magenta_pixels(img):
    rgba = img.convert("RGBA")
    raw = rgba.tobytes()
    cnt = 0
    for i in range(0, len(raw), 4):
        r, g, b, a = raw[i], raw[i + 1], raw[i + 2], raw[i + 3]
        if a > 0 and r >= 165 and b >= 165 and g <= 80 and (r - g) >= 100 and (b - g) >= 100:
            cnt += 1
    return cnt


def count_halo_and_pinholes(img):
    """Exact replica of tools/audit_sprites.py Frame-0 white-halo & pinhole detector."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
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


def load_yyp_resources():
    yyp = load_yy(rel("MechMakerConcept.yyp"))
    res = {}
    for entry in yyp.get("resources", []):
        rid = entry.get("id", {})
        if "name" in rid and "path" in rid:
            res[rid["name"]] = rid["path"]
    return res


def check_sprite_contract(
    sname,
    yyp_res,
    *,
    expected_size=None,
    expected_frames=None,
    distinct_frames=False,
    expected_origin=None,
    full_bbox=False,
    min_colors=None,
    check_yyp=True,
):
    errs = []
    sdir = rel("sprites", sname)
    yy_path = os.path.join(sdir, f"{sname}.yy")
    if not os.path.exists(yy_path):
        return [f"{sname}: missing .yy file at {yy_path}"], []

    if check_yyp:
        exp_path = f"sprites/{sname}/{sname}.yy"
        if yyp_res.get(sname) != exp_path:
            errs.append(f"{sname}: not registered in MechMakerConcept.yyp as {exp_path!r} (got {yyp_res.get(sname)!r})")

    try:
        yy = load_yy(yy_path)
    except Exception as exc:
        return [f"{sname}.yy: JSON parse failure ({exc})"], []

    if yy.get("$GMSprite") != "v2":
        errs.append(f"{sname}.yy: $GMSprite must be 'v2', got {yy.get('$GMSprite')!r}")

    w = yy.get("width")
    h = yy.get("height")
    if expected_size is not None and (w, h) != expected_size:
        errs.append(f"{sname}.yy: expected size {expected_size}, got {(w, h)}")

    if full_bbox and (
        yy.get("bbox_left") != 0
        or yy.get("bbox_top") != 0
        or yy.get("bbox_right") != w - 1
        or yy.get("bbox_bottom") != h - 1
    ):
        errs.append(
            f"{sname}.yy: expected full bbox (0,0,{w-1},{h-1}), got "
            f"({yy.get('bbox_left')},{yy.get('bbox_top')},{yy.get('bbox_right')},{yy.get('bbox_bottom')})"
        )

    seq = yy.get("sequence", {})
    if expected_origin is not None:
        exp_ori, exp_xo, exp_yo = expected_origin
        if yy.get("origin") != exp_ori or (seq.get("xorigin"), seq.get("yorigin")) != (exp_xo, exp_yo):
            errs.append(
                f"{sname}.yy: expected origin={exp_ori} ({exp_xo},{exp_yo}), "
                f"got origin={yy.get('origin')} ({seq.get('xorigin')},{seq.get('yorigin')})"
            )

    frames = [f["name"] for f in yy.get("frames", [])]
    layers = yy.get("layers", [])
    if not layers:
        errs.append(f"{sname}.yy: no layers defined")
    for lyr in layers:
        if lyr.get("$GMImageLayer") != "":
            errs.append(f"{sname}.yy: $GMImageLayer must be '', got {lyr.get('$GMImageLayer')!r}")

    if expected_frames is not None and len(frames) != expected_frames:
        errs.append(f"{sname}.yy: expected {expected_frames} frames, got {len(frames)}")

    root_png = os.path.join(sdir, f"{sname}.png")
    root_bytes = None
    if not os.path.exists(root_png):
        errs.append(f"{sname}: missing root PNG {sname}.png")
    else:
        im_r = Image.open(root_png).convert("RGBA")
        if (w, h) != im_r.size:
            errs.append(f"{sname}: root PNG size {im_r.size} != .yy {(w, h)}")
        root_bytes = im_r.tobytes()

    frame_imgs = []
    frame_bytes = []
    max_colors = 0
    for idx, fid in enumerate(frames):
        fpng = os.path.join(sdir, f"{fid}.png")
        if not os.path.exists(fpng):
            errs.append(f"{sname}: missing frame {idx} PNG {fid}.png")
            continue
        im_f = Image.open(fpng).convert("RGBA")
        if (w, h) != im_f.size:
            errs.append(f"{sname} frame {idx}: size {im_f.size} != .yy {(w, h)}")
        fb = im_f.tobytes()
        frame_imgs.append(im_f)
        frame_bytes.append(fb)
        if idx == 0 and root_bytes is not None and fb != root_bytes:
            errs.append(f"{sname}: root PNG out of sync with frame 0")
        if len(layers) == 1:
            lid = layers[0]["name"]
            lpng = os.path.join(sdir, "layers", fid, f"{lid}.png")
            if not os.path.exists(lpng):
                errs.append(f"{sname} frame {idx}: missing layer PNG {lpng}")
            else:
                im_l = Image.open(lpng).convert("RGBA")
                if im_l.tobytes() != fb:
                    errs.append(f"{sname} frame {idx}: layer PNG out of sync with frame PNG")
        mag = count_magenta_pixels(im_f)
        if mag > 0:
            errs.append(f"{sname} frame {idx}: {mag} #FF00FF magenta pixel(s)")
        max_colors = max(max_colors, count_unique_opaque_colors(im_f))

    if distinct_frames and len(frame_bytes) > 1 and len(set(frame_bytes)) < len(frame_bytes):
        errs.append(
            f"{sname}: expected {len(frame_bytes)} distinct frames, found only {len(set(frame_bytes))} unique frame(s)"
        )

    if min_colors is not None and frame_imgs and max_colors <= min_colors:
        errs.append(f"{sname}: expected >{min_colors} unique opaque colors, got {max_colors}")

    return errs, frame_imgs


# ---------------------------------------------------------------------------
# Section Checks
# ---------------------------------------------------------------------------

def check_frozen_explosions():
    errs = []
    sdir = rel("sprites", "spr_fx_explosion")
    yy_path = os.path.join(sdir, "spr_fx_explosion.yy")
    if not os.path.exists(yy_path):
        return [f"Missing {yy_path}"]

    yy = load_yy(yy_path)
    if yy.get("$GMSprite") != "v2":
        errs.append(f"spr_fx_explosion.yy: expected $GMSprite=='v2', got {yy.get('$GMSprite')!r}")
    if (yy.get("width"), yy.get("height")) != (96, 96):
        errs.append(f"spr_fx_explosion.yy: expected 96x96, got {yy.get('width')}x{yy.get('height')}")
    seq = yy.get("sequence", {})
    if yy.get("origin") != 9 or (seq.get("xorigin"), seq.get("yorigin")) != (48, 48):
        errs.append("spr_fx_explosion.yy: expected origin=9 (48,48)")

    frames = [f["name"] for f in yy.get("frames", [])]
    if frames != list(FROZEN_EXPLOSION_FRAME_HASHES.keys()):
        errs.append(f"spr_fx_explosion.yy: frame UUID list changed ({frames})")

    root_png = os.path.join(sdir, "spr_fx_explosion.png")
    first_hash = FROZEN_EXPLOSION_FRAME_HASHES["383b8f77-0fbe-4a0b-b959-dac54da80e22"]
    if not os.path.exists(root_png) or sha256_file(root_png) != first_hash:
        errs.append("spr_fx_explosion.png SHA-256 mismatch against frozen baseline")

    for fid, exp_hash in FROZEN_EXPLOSION_FRAME_HASHES.items():
        fp = os.path.join(sdir, f"{fid}.png")
        lp = os.path.join(sdir, "layers", fid, f"{FROZEN_EXPLOSION_LAYER_ID}.png")
        if not os.path.exists(fp) or sha256_file(fp) != exp_hash:
            errs.append(f"spr_fx_explosion/{fid}.png SHA-256 mismatch against frozen baseline")
        if not os.path.exists(lp) or sha256_file(lp) != exp_hash:
            errs.append(f"spr_fx_explosion/layers/{fid}/{FROZEN_EXPLOSION_LAYER_ID}.png SHA-256 mismatch")

    yyp_res = load_yyp_resources()
    for pspr in PRESERVED_DESTROYED_SPRITES:
        perrs, _ = check_sprite_contract(
            pspr, yyp_res, expected_size=(160, 160), expected_origin=(9, 80, 145)
        )
        errs.extend(perrs)

    return errs


def check_art_bible_and_crosslinks():
    errs = []
    doc67 = read_text("docs/67_master_visual_godprint_mechs_and_characters.md")
    if doc67 is None:
        return ["Missing docs/67_master_visual_godprint_mechs_and_characters.md"]

    d67_low = doc67.lower().replace("×", "x").replace("–", "-").replace("—", "-")
    # Retain all v2.0 keywords required by tools/test_art_integrity_and_wiring.py
    for kw in ("2.0", "1979", "Yasuhiko", "Mikimoto", "Okawara", "Nakamura", "Kobayashi", "#1C181A", "Gate 5"):
        if kw.lower() not in d67_low:
            errs.append(f"docs/67: missing retained v2.0 keyword {kw!r}")

    # Unified v2.1 1980s Anime + GBA SRW OG1/OG2 requirements
    v21_required = [
        ("2.1", "v2.1 version marker"),
        ("1980", "1980s anime era marker"),
        ("super robot", "Super Robot Taisen / Wars reference"),
        ("og1", "SRW OG1 aesthetic reference"),
        ("og2", "SRW OG2 aesthetic reference"),
        ("spr_cutin_", "Ace zoom-in cut-in sprite prefix"),
        ("384x128", "Ace zoom-in cut-in dimensions (384x128)"),
        ("_attack_ace", "Heroic signature attack pose tag"),
        ("early_ground", "Tier I Ground Charge-In choreography tag"),
        ("advanced_flight", "Tier II Thruster Flight-In choreography tag"),
        ("spr_bg_trial_", "Combat Trials proving ground sprite spec"),
        ("spr_trial_target_", "Combat Trials target dummy sprite spec"),
        ("spr_snes_trial_stamps", "Military Adoption stamps spec"),
        ("rubric", "7-Axis Visual QA Rubric section"),
    ]
    for token, desc in v21_required:
        if token not in d67_low:
            errs.append(f"docs/67: missing v2.1 {desc} ({token!r})")

    # GBA SRW OG1/OG2 Keyframe Pose + Camera/FX Choreography assertions
    srw_keyframe_checks = [
        (("keyframe",), "keyframe pose specification"),
        (("idle",), "Idle keyframe pose"),
        (("ground-charge", "early_ground"), "Ground-Charge entry keyframe pose"),
        (("flight-entry", "advanced_flight"), "Flight-Entry keyframe pose"),
        (("fire",), "Fire keyframe pose"),
        (("brace",), "Brace keyframe pose"),
        (("melee",), "Dynamic Melee keyframe pose"),
        (("finisher",), "Finisher keyframe pose"),
        (("hit",), "Hit keyframe pose"),
        (("guard",), "Guard keyframe pose"),
        (("1.0x",), "1.0x camera zoom baseline"),
        (("1.45x",), "1.45x finisher/cut-in camera zoom"),
        (("3-5",), "3-5 frame hit-stop freeze"),
        (("hit-stop", "hitstop"), "hit-stop impact freeze"),
        (("eas",), "easing curve specification"),
        (("speed-line", "speedline", "speed line"), "speed-line FX specification"),
        (("cut-in", "cutin"), "cut-in choreography specification"),
    ]
    for alts, desc in srw_keyframe_checks:
        if not any(a in d67_low for a in alts):
            errs.append(f"docs/67: missing SRW Keyframe/Camera/FX spec ({desc}: {alts!r})")

    # All 10 core Crucible alloys + 4 quality tiers
    for alloy in CORE_10_ALLOYS:
        if alloy not in d67_low:
            errs.append(f"docs/67: missing alloy design matrix entry {alloy!r}")
    for tier_kw in ("industrial", "mil-spec", "ace custom", "masterwork"):
        if tier_kw not in d67_low:
            errs.append(f"docs/67: missing quality tier {tier_kw!r}")

    # Cross-link / superseded banners on fragmented visual docs
    crosslink_checks = [
        ("docs/66_master_animation_bible.md", ("docs/67", "2.1", "_entry_charge", "_entry_flight", "_attack_ace")),
        ("docs/72_major_character_ace_fantasy_bible.md", ("docs/67", "spr_cutin_")),
        ("docs/33_audio_system_soundscape_and_visual_asset_overhaul.md", ("docs/67", "superseded")),
        ("docs/48_combat_concept_mockups_and_visual_direction.md", ("docs/67", "superseded")),
        ("docs/49_modular_combat_clash_and_dynamic_mecha_animation_engine.md", ("docs/67", "superseded")),
        ("docs/art_team_asset_delivery_report.md", ("docs/67", "raster_generation_manifest.md")),
        ("docs/lore_animation_briefs.md", ("docs/67", "raster_generation_manifest.md")),
    ]
    for path, req_tokens in crosslink_checks:
        txt = read_text(path)
        if txt is None:
            errs.append(f"Missing cross-linked doc: {path}")
            continue
        low = txt.lower()
        for tok in req_tokens:
            if tok.lower() not in low:
                errs.append(f"{path}: missing cross-link / superseded token {tok!r}")

    return errs


def check_raster_manifest():
    errs = []
    mpath = "docs/art_manifests/raster_generation_manifest.md"
    txt = read_text(mpath)
    if txt is None:
        return [f"Missing {mpath}"]

    low = txt.lower().replace("×", "x")
    # Structural prompt fields
    for tok in ("160x160", "200x200", "384x128", "origin", "#1c181a", "gate 5", "palette", "composition"):
        if tok not in low:
            errs.append(f"{mpath}: missing global prompt specification token {tok!r}")

    # B-012 MS + Infantry
    b012_ms = (
        B012_IRONCLAD_VARIANTS
        + [
            "spr_ms_hephaestus_avatar_back_idle",
            "spr_ms_muramasa_sprint",
            "spr_ms_martian_seeker_back_idle",
            "spr_ms_centurion_idle_damaged",
            "spr_ms_centurion_destroyed",
        ]
        + B012_CUSTOM_VARIANTS
        + B012_INF_STRIPS
    )
    for asset in b012_ms:
        if asset not in txt:
            errs.append(f"{mpath}: missing B-012 entry {asset!r}")

    # B-013 (11 portraits incl. 12f @ 8.0 FPS notice on core 7)
    for slug in B013_PORTRAIT_SLUGS:
        if f"spr_portrait_{slug}" not in txt:
            errs.append(f"{mpath}: missing B-013 portrait spr_portrait_{slug}")
    if "12" not in txt or "8.0" not in txt:
        errs.append(f"{mpath}: missing 12f @ 8.0 FPS contract note for core animated portraits")

    # B-014 (12 harmonizations)
    for slug in B014_PORTRAIT_SLUGS:
        if f"spr_portrait_{slug}" not in txt:
            errs.append(f"{mpath}: missing B-014 portrait spr_portrait_{slug}")

    # 16 Ace Cut-Ins
    for slug in ICONIC_16_ACE_SLUGS:
        if f"spr_cutin_{slug}" not in txt:
            errs.append(f"{mpath}: missing Ace cut-in spr_cutin_{slug}")

    # Heroic Ace Attack Poses & Era Entry Strips
    if "_attack_ace" not in txt and "_fire_signature" not in txt:
        errs.append(f"{mpath}: missing Ace heroic signature attack pose manifest entries (_attack_ace)")
    if "_entry_charge" not in txt or "_entry_flight" not in txt:
        errs.append(f"{mpath}: missing era entry choreography manifest entries (_entry_charge & _entry_flight)")

    # Gate 5 remediation entries for spr_ms_aether_idle & spr_tok_aether
    for aether_asset in ("spr_ms_aether_idle", "spr_tok_aether"):
        if aether_asset not in txt:
            errs.append(f"{mpath}: missing Gate 5 remediation entry {aether_asset!r}")

    return errs


def _extract_lane_section(doc_text, lane_tag):
    """Return text belonging to `## `[LANE-X]` ...` up to the next `## ` section header."""
    m = re.search(rf'^##\s+`?\[{re.escape(lane_tag)}\]`?[^\n]*\n', doc_text, re.MULTILINE)
    if not m:
        return ""
    rest = doc_text[m.end():]
    nxt = re.search(r'^##\s+', rest, re.MULTILINE)
    return rest[:nxt.start()] if nxt else rest


def check_backlog_tickets():
    errs = []
    doc73 = read_text("docs/73_autonomous_polish_backlog.md")
    if doc73 is None:
        return ["Missing docs/73_autonomous_polish_backlog.md"]

    # Preserve B-012..B-018 and A-034 / A-038 DONE
    for tid in ("B-012", "B-013", "B-014", "B-015", "B-016", "B-017", "B-018"):
        if tid not in doc73:
            errs.append(f"docs/73: missing preserved ticket {tid}")

    for done_id in ("A-034", "A-038"):
        m = re.search(rf'\|\s*`{done_id}`\s*\|\s*P\d\s*\|\s*`([^`]+)`', doc73)
        if not m or "DONE" not in m.group(1):
            errs.append(f"docs/73: {done_id} must remain marked DONE")

    lane_a_sec = _extract_lane_section(doc73, "LANE-A")
    lane_c_sec = _extract_lane_section(doc73, "LANE-C")

    lane_a_targets = {
        "A-039": "scr_nemesis_system",
        "A-043": "obj_BattleManager",
        "A-044": "obj_BattleManager",
        "A-045": "obj_GameManager",
        "A-046": "obj_HQTerminal",
        "A-047": "scr_mobile_suit_database",
    }
    for tid, target in lane_a_targets.items():
        m = re.search(rf'^\|\s*`{tid}`\s*\|.*$', doc73, re.MULTILINE)
        if not m:
            errs.append(f"docs/73: missing ticket {tid}")
        else:
            row = m.group(0)
            in_lane = (f"`{tid}`" in lane_a_sec) or ("LANE-A" in row)
            if not in_lane or target not in row:
                errs.append(f"docs/73: {tid} must be under [LANE-A] (section or row) and reference {target}")

    lane_c_targets = {
        "C-011": "materials_periodic_table.json",
        "C-012": "characters_roster.json",
        "C-013": "characters_roster.json",
    }
    for tid, target in lane_c_targets.items():
        m = re.search(rf'^\|\s*`{tid}`\s*\|.*$', doc73, re.MULTILINE)
        if not m:
            errs.append(f"docs/73: missing ticket {tid}")
        else:
            row = m.group(0)
            in_lane = (f"`{tid}`" in lane_c_sec) or ("LANE-C" in row)
            if not in_lane or target not in row:
                errs.append(f"docs/73: {tid} must be under [LANE-C] (section or row) and reference {target}")

    # SRW Duel Choreography Engine directives in docs/73
    d73_norm = doc73.lower().replace("–", "-").replace("—", "-")
    choreo_tokens = [
        (("srw duel choreography engine", "duel choreography engine"), "SRW Duel Choreography Engine"),
        (("1.0x",), "1.0x camera zoom"),
        (("1.45x",), "1.45x camera zoom"),
        (("3-5",), "3-5 frame hit-stop"),
        (("hit-stop", "hitstop"), "hit-stop"),
        (("eas",), "easing curves"),
        (("speed-line", "speedline", "speed line"), "speed-line"),
        (("cut-in", "cutin"), "cut-in"),
    ]
    for alts, desc in choreo_tokens:
        if not any(a in d73_norm for a in alts):
            errs.append(f"docs/73: missing SRW Duel Choreography Engine directive ({desc}: {alts!r})")

    return errs


def check_in_repo_upgrades():
    errs = []
    yyp_res = load_yyp_resources()

    # 1. New Combat Trials arenas (683x384, origin=0, full bbox, mean RGB <= 55.0)
    for fac in ("terran", "colony", "zaibatsu"):
        sname = f"spr_bg_trial_{fac}"
        serrs, imgs = check_sprite_contract(
            sname, yyp_res,
            expected_size=(683, 384),
            expected_frames=1,
            expected_origin=(0, 0, 0),
            full_bbox=True,
            min_colors=40,
        )
        errs.extend(serrs)
        if imgs:
            lum = mean_rgb_region(imgs[0])
            if lum > 55.0:
                errs.append(f"{sname}: mean RGB {lum:.2f} exceeds 55.0 budget")

    # 2. Combat Trials target dummies (160x160, 4 distinct frames, origin=9 (80,145))
    for tgt in ("hulk", "drone"):
        sname = f"spr_trial_target_{tgt}"
        serrs, _ = check_sprite_contract(
            sname, yyp_res,
            expected_size=(160, 160),
            expected_frames=4,
            distinct_frames=True,
            expected_origin=(9, 80, 145),
            min_colors=20,
        )
        errs.extend(serrs)

    # 3. Existing Arena & Duel backdrops retain luminance budgets + layered color richness
    for fac_bg in ("earth_badlands", "coastal_water", "deep_space", "mars_slag", "hephaestus_hull"):
        aname = f"spr_bg_arena_{fac_bg}"
        serrs, aimgs = check_sprite_contract(
            aname, yyp_res, expected_size=(683, 384), expected_frames=1,
            expected_origin=(0, 0, 0), full_bbox=True, min_colors=40,
        )
        errs.extend(serrs)
        if aimgs and mean_rgb_region(aimgs[0]) > 55.0:
            errs.append(f"{aname}: mean RGB exceeds 55.0")

        dname = f"spr_bg_duel_{fac_bg}"
        serrs, dimgs = check_sprite_contract(
            dname, yyp_res, expected_size=(683, 384), expected_frames=1,
            expected_origin=(0, 0, 0), full_bbox=True, min_colors=40,
        )
        errs.extend(serrs)
        if dimgs:
            sky = mean_rgb_region(dimgs[0], 0, 195)
            gnd = mean_rgb_region(dimgs[0], 205, 384)
            if sky > 65.0:
                errs.append(f"{dname}: sky mean RGB {sky:.2f} exceeds 65.0")
            if gnd > 60.0:
                errs.append(f"{dname}: ground mean RGB {gnd:.2f} exceeds 60.0")

    # 4. Trial UI & Mini-Ship upgrades
    serrs, _ = check_sprite_contract(
        "spr_snes_trial_stamps", yyp_res,
        expected_size=(84, 26), expected_frames=6, distinct_frames=True, expected_origin=(0, 0, 0),
    )
    errs.extend(serrs)

    serrs, _ = check_sprite_contract(
        "spr_snes_faction_crests", yyp_res,
        expected_size=(64, 64), expected_frames=4, distinct_frames=True, expected_origin=(0, 0, 0), min_colors=8,
    )
    errs.extend(serrs)

    serrs, _ = check_sprite_contract(
        "spr_mini_ship_hephaestus", yyp_res,
        expected_size=(64, 64), expected_frames=1, expected_origin=(4, 32, 32), min_colors=25,
    )
    errs.extend(serrs)

    # 5. Portraits: commander_silhouette + 8 core 12f @ 8.0 FPS contract
    serrs, _ = check_sprite_contract(
        "spr_portrait_commander_silhouette", yyp_res,
        expected_size=(200, 200), expected_frames=4, distinct_frames=True,
        expected_origin=(0, 0, 0), full_bbox=True, min_colors=30,
    )
    errs.extend(serrs)

    for cname in CORE_12F_PORTRAITS + ["commander_male", "commander_female"]:
        pname = f"spr_portrait_{cname}"
        serrs, _ = check_sprite_contract(
            pname, yyp_res,
            expected_size=(200, 200), expected_frames=12,
            expected_origin=(0, 0, 0), full_bbox=True,
        )
        errs.extend(serrs)
        p_yy_path = rel("sprites", pname, f"{pname}.yy")
        if os.path.exists(p_yy_path):
            pyy = load_yy(p_yy_path)
            seq = pyy.get("sequence", {})
            if cname in CORE_12F_PORTRAITS:
                if seq.get("playbackSpeed") != 8.0 or seq.get("length") != 12.0:
                    errs.append(
                        f"{pname}.yy: expected 12f @ 8.0 FPS (length=12.0), "
                        f"got playbackSpeed={seq.get('playbackSpeed')}, length={seq.get('length')}"
                    )

    # 6. Suppression, Wreckage, and 12 Weapon Overlay upgrades
    serrs, _ = check_sprite_contract(
        "spr_inf_suppressed", yyp_res,
        expected_size=(160, 160), expected_frames=4, distinct_frames=True,
        expected_origin=(9, 80, 145), min_colors=15,
    )
    errs.extend(serrs)

    for wrek in ("spr_veh_wreckage_plane", "spr_veh_wreckage_tank"):
        serrs, _ = check_sprite_contract(
            wrek, yyp_res,
            expected_size=(160, 160), expected_frames=4, distinct_frames=True,
            expected_origin=(9, 80, 145), min_colors=35,
        )
        errs.extend(serrs)

    for wpn in WPN_12_UPGRADES:
        serrs, _ = check_sprite_contract(
            wpn, yyp_res,
            expected_size=(160, 160), expected_frames=4, distinct_frames=True,
            expected_origin=(9, 80, 145), min_colors=15,
        )
        errs.extend(serrs)

    # 7. White-halo, pinhole & magenta cleanliness across ALL frames of ALL spr_ms_* sprites
    cleaned_targets = {
        "spr_ms_centurion_idle_damaged",
        "spr_ms_centurion_boost",
        "spr_ms_centurion_destroyed",
        "spr_ms_custom_biped_heavy_idle",
        "spr_ms_custom_biped_heavy_back_idle",
    }
    all_ms_yys = sorted(glob.glob(rel("sprites", "spr_ms_*", "*.yy")))
    for yy_path in all_ms_yys:
        ms_name = os.path.basename(os.path.dirname(yy_path))
        serrs, imgs = check_sprite_contract(
            ms_name, yyp_res,
            expected_size=(160, 160),
            expected_origin=(9, 80, 145),
            check_yyp=(ms_name in cleaned_targets),
        )
        errs.extend(serrs)
        for fidx, fim in enumerate(imgs):
            halo, pinholes = count_halo_and_pinholes(fim)
            if halo > 40:
                errs.append(f"{ms_name} frame {fidx}: white halo pixels {halo} > 40")
            if pinholes > 15:
                errs.append(f"{ms_name} frame {fidx}: transparent pinholes {pinholes} > 15")
            mag = count_magenta_pixels(fim)
            if mag > 0:
                errs.append(f"{ms_name} frame {fidx}: {mag} #FF00FF magenta pixel(s)")

    # Also verify zero new spr_ms_*/*.yy diffs compared to pre-edit baseline
    try:
        head_proc = subprocess.run(
            ["git", "rev-parse", "--short", "HEAD"],
            cwd=ROOT, capture_output=True, text=True, check=False,
        )
        diff_proc = subprocess.run(
            ["git", "diff", "--name-only", "--", "sprites/spr_ms_*/*.yy"],
            cwd=ROOT, capture_output=True, text=True, check=False,
        )
        if diff_proc.returncode == 0 and head_proc.stdout.strip() == "357ed80":
            dirty_ms = {ln.strip() for ln in diff_proc.stdout.splitlines() if ln.strip()}
            unexpected_dirty = sorted(dirty_ms - PRE_EXISTING_DIRTY_MS_YY)
            if unexpected_dirty:
                errs.append(
                    f"Unexpected spr_ms_*/*.yy diffs introduced (must be PNG-only): {unexpected_dirty[:10]}"
                )
    except FileNotFoundError:
        pass

    return errs


def check_gate5_compliance_guards():
    """Verify Gate 5 IP originality & zero legacy V-fin/Zaku directives in v2.1 docs/manifests."""
    errs = []
    doc67 = read_text("docs/67_master_visual_godprint_mechs_and_characters.md") or ""
    manifest = read_text("docs/art_manifests/raster_generation_manifest.md") or ""

    for label, txt in (("docs/67", doc67), ("raster_generation_manifest.md", manifest)):
        low = txt.lower()
        for guard in ("gate 5", "v-fin", "zaku"):
            if guard not in low:
                errs.append(f"{label}: missing explicit Gate 5 IP prohibition keyword {guard!r}")
    return errs


# ---------------------------------------------------------------------------
# 7-Axis Visual QA Rubric Evaluation
# ---------------------------------------------------------------------------

def main():
    e_expl = check_frozen_explosions()
    e_docs = check_art_bible_and_crosslinks()
    e_man = check_raster_manifest()
    e_bklg = check_backlog_tickets()
    e_repo = check_in_repo_upgrades()
    e_gate5 = check_gate5_compliance_guards()

    # Map checks to the 7 required Visual QA Rubric axes
    rubric_axes = [
        (
            "1. 1980s Anime + GBA SRW OG1/OG2 Style Alignment",
            [e for e in e_docs if "67" in e or "cross-link" in e or "docs/" in e]
            + [e for e in e_repo if any(k in e for k in ("spr_bg_arena_", "spr_bg_duel_", "spr_portrait_", "spr_mini_ship_hephaestus", "spr_veh_wreckage_"))],
        ),
        (
            "2. Ace Zoom-In Cut-Ins & Heroic Signature Poses",
            [e for e in e_docs if any(k in e for k in ("spr_cutin_", "_attack_ace", "docs/72", "keyframe", "1.0x", "1.45x", "hit-stop", "speed-line", "cut-in", "easing"))]
            + [e for e in e_man if any(k in e for k in ("spr_cutin_", "_attack_ace", "B-013", "B-014"))]
            + [e for e in e_bklg if any(k in e for k in ("A-039", "A-043", "A-047", "C-012", "C-013", "Duel Choreography", "1.0x", "1.45x", "hit-stop", "speed-line", "cut-in", "easing"))],
        ),
        (
            "3. Era-Tiered Ground-Charge vs. Thruster Flight-In Visual Clarity",
            [e for e in e_docs if any(k in e for k in ("early_ground", "advanced_flight", "ground-charge", "flight-entry", "_entry_charge", "_entry_flight"))]
            + [e for e in e_man if "_entry_charge" in e or "_entry_flight" in e]
            + [e for e in e_bklg if "A-044" in e],
        ),
        (
            "4. Combat Trials Proving Ground & UI Polish",
            [e for e in e_docs if any(k in e for k in ("spr_bg_trial_", "spr_trial_target_", "spr_snes_trial_stamps"))]
            + [e for e in e_repo if any(k in e for k in ("spr_bg_trial_", "spr_trial_target_", "spr_snes_trial_stamps", "spr_snes_faction_crests"))]
            + [e for e in e_bklg if "A-046" in e],
        ),
        (
            "5. Animation Continuity, Readability & Zero Explosions Regression",
            e_expl
            + [e for e in e_man if "B-012" in e or "12f" in e]
            + [e for e in e_repo if any(k in e for k in ("spr_inf_suppressed", "spr_ms_", "halo", "pinhole", "magenta", "distinct frames", "12f"))],
        ),
        (
            "6. Alloy Silhouette Differentiation & Weapon Loadout Pairing",
            [e for e in e_docs if any(k in e for k in ("alloy", "industrial", "mil-spec", "ace custom", "masterwork"))]
            + [e for e in e_repo if "spr_wpn_" in e]
            + [e for e in e_bklg if "A-045" in e or "C-011" in e],
        ),
        (
            "7. Gate 5 IP Originality Compliance",
            e_gate5
            + [e for e in e_docs if "gate 5" in e.lower()]
            + [e for e in e_man if "gate 5" in e.lower() or "aether" in e.lower()],
        ),
    ]

    all_errors = []
    seen = set()
    for err in e_expl + e_docs + e_man + e_bklg + e_repo + e_gate5:
        if err not in seen:
            seen.add(err)
            all_errors.append(err)

    print("=== 7-AXIS VISUAL QA RUBRIC EVALUATION REPORT ===")
    for axis_name, axis_errs in rubric_axes:
        status = "PASS" if not axis_errs else f"FAIL ({len(axis_errs)} issue(s))"
        print(f"  [{status:4s}] {axis_name}")
        for ae in axis_errs[:8]:
            print(f"         - {ae}")
        if len(axis_errs) > 8:
            print(f"         ... and {len(axis_errs) - 8} more")

    print("\n--- Component Verification Summary ---")
    print(f"  Frozen Explosions & Destroyed MS : {'PASS' if not e_expl else f'FAIL ({len(e_expl)})'}")
    print(f"  Art Bible v2.1 & Cross-Links     : {'PASS' if not e_docs else f'FAIL ({len(e_docs)})'}")
    print(f"  Raster Generation Manifest       : {'PASS' if not e_man else f'FAIL ({len(e_man)})'}")
    print(f"  Backlog Tickets (A-039..C-011)   : {'PASS' if not e_bklg else f'FAIL ({len(e_bklg)})'}")
    print(f"  In-Repo Sprite & BG Upgrades     : {'PASS' if not e_repo else f'FAIL ({len(e_repo)})'}")
    print(f"  Gate 5 IP Originality Guards     : {'PASS' if not e_gate5 else f'FAIL ({len(e_gate5)})'}")

    if all_errors:
        print(f"\n>>> VISUAL OVERHAUL RUBRIC QA: FAIL ({len(all_errors)} total issue(s)) <<<")
        sys.exit(1)

    print("\n>>> VISUAL OVERHAUL RUBRIC QA: 100% PASS (7/7 Axes Verified) <<<")


if __name__ == "__main__":
    main()
