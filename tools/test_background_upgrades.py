#!/usr/bin/env python3
"""
tools/test_background_upgrades.py
Deterministic verification & optional in-situ composite preview renderer for
the Strategic War Map and 5-Theater Tactical Arena / 2D Duel Clash art upgrade.

Pure Python + PIL (zero numpy).
"""

import argparse
import glob
import json
import math
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

EXPECTED_SPRITES = {
    "spr_loc_earth_granite": (640, 360),
    "spr_loc_mars_redoubt": (640, 360),
    "spr_map_earth_theater": (1376, 768),
    "spr_map_space_theater": (1376, 768),
    "spr_map_mars_theater": (1376, 768),
    "spr_bg_warmap_deck": (683, 384),
    "spr_bg_arena_earth_badlands": (683, 384),
    "spr_bg_arena_coastal_water": (683, 384),
    "spr_bg_arena_deep_space": (683, 384),
    "spr_bg_arena_mars_slag": (683, 384),
    "spr_bg_arena_hephaestus_hull": (683, 384),
    "spr_bg_duel_earth_badlands": (683, 384),
    "spr_bg_duel_coastal_water": (683, 384),
    "spr_bg_duel_deep_space": (683, 384),
    "spr_bg_duel_mars_slag": (683, 384),
    "spr_bg_duel_hephaestus_hull": (683, 384),
}

ARENA_SPRITES = [
    "spr_bg_arena_earth_badlands",
    "spr_bg_arena_coastal_water",
    "spr_bg_arena_deep_space",
    "spr_bg_arena_mars_slag",
    "spr_bg_arena_hephaestus_hull",
]

DUEL_SPRITES = [
    "spr_bg_duel_earth_badlands",
    "spr_bg_duel_coastal_water",
    "spr_bg_duel_deep_space",
    "spr_bg_duel_mars_slag",
    "spr_bg_duel_hephaestus_hull",
]

PRESERVED_LOC_SPRITES = {
    "spr_loc_hangar_bay": (1024, 576, 2),
    "spr_loc_war_room": (1024, 576, 2),
}

LIVE_MARS_TERRITORIES = {
    "mars_marineris_rift": 9,
    "mars_elysium_spire": 8,
    "mars_phobos_citadel": 11,
    "mars_deimos_sensor": 18,
    "mars_ceres_gateway": 16,
    "mars_olympus_caldera": 2,
    "mars_hellas_basin": 0,
    "mars_tharsis_foundry": 7,
}


def rel_path(*parts):
    return os.path.join(BASE_DIR, *parts)


def read_text(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()


def load_yy(path):
    raw = read_text(path)
    cleaned = re.sub(r",(\s*[}\]])", r"\1", raw)
    return json.loads(cleaned)


def slice_between(src, start_marker, end_marker=None):
    pos = src.find(start_marker)
    assert pos != -1, f"Missing marker: {start_marker}"
    if end_marker:
        end = src.find(end_marker, pos + len(start_marker))
        assert end != -1, f"Missing end marker: {end_marker}"
        return src[pos:end]
    return src[pos:]


def strip_gml_line_comment(line):
    in_str = False
    esc = False
    for idx, ch in enumerate(line):
        if esc:
            esc = False
            continue
        if ch == "\\" and in_str:
            esc = True
            continue
        if ch == '"':
            in_str = not in_str
            continue
        if not in_str and ch == "/" and idx + 1 < len(line) and line[idx + 1] == "/":
            return line[:idx]
    return line


def mean_rgb_region(img, y_start=0, y_end=None):
    rgb = img.convert("RGB")
    w, h = rgb.size
    if y_end is None:
        y_end = h
    cropped = rgb.crop((0, y_start, w, y_end))
    raw = cropped.tobytes()
    return sum(raw) / float(len(raw))


def verify_sprites_and_yyp():
    yyp = load_yy(rel_path("MechMakerConcept.yyp"))
    yyp_resources = {}
    for entry in yyp.get("resources", []):
        rid = entry.get("id", {})
        if "name" in rid and "path" in rid:
            yyp_resources[rid["name"]] = rid["path"]

    for name, (exp_w, exp_h) in EXPECTED_SPRITES.items():
        sdir = rel_path("sprites", name)
        yy_path = os.path.join(sdir, f"{name}.yy")
        assert os.path.exists(yy_path), f"Missing .yy for {name}: {yy_path}"

        expected_yyp_path = f"sprites/{name}/{name}.yy"
        assert yyp_resources.get(name) == expected_yyp_path, (
            f"{name} not cleanly registered in MechMakerConcept.yyp "
            f"(got {yyp_resources.get(name)!r}, expected {expected_yyp_path!r})"
        )

        yy = load_yy(yy_path)
        assert yy.get("$GMSprite") == "v2", f"{name}.yy: $GMSprite must be 'v2'"
        assert yy.get("origin") == 0, f"{name}.yy: origin must be 0, got {yy.get('origin')!r}"
        assert yy.get("width") == exp_w and yy.get("height") == exp_h, (
            f"{name}.yy: expected {exp_w}x{exp_h}, got {yy.get('width')}x{yy.get('height')}"
        )
        assert yy.get("bbox_right") == exp_w - 1 and yy.get("bbox_bottom") == exp_h - 1, (
            f"{name}.yy: bbox_right/bottom mismatch"
        )
        seq = yy.get("sequence", {})
        assert seq.get("xorigin") == 0 and seq.get("yorigin") == 0, (
            f"{name}.yy: sequence xorigin/yorigin must be 0,0"
        )

        frames = yy.get("frames", [])
        layers = yy.get("layers", [])
        assert len(frames) == 1, f"{name}.yy: expected 1 frame, got {len(frames)}"
        assert len(layers) >= 1, f"{name}.yy: expected >=1 layer"
        for lyr in layers:
            assert lyr.get("$GMImageLayer") == "", (
                f"{name}.yy: $GMImageLayer must be '', got {lyr.get('$GMImageLayer')!r}"
            )

        fid = frames[0]["name"]
        lid = layers[0]["name"]
        root_png = os.path.join(sdir, f"{name}.png")
        frame_png = os.path.join(sdir, f"{fid}.png")
        layer_png = os.path.join(sdir, "layers", fid, f"{lid}.png")

        for p in (root_png, frame_png, layer_png):
            assert os.path.exists(p), f"Missing PNG for {name}: {p}"

        im_root = Image.open(root_png)
        im_frame = Image.open(frame_png)
        im_layer = Image.open(layer_png)

        for label, im in (("root", im_root), ("frame", im_frame), ("layer", im_layer)):
            assert im.mode == "RGBA", f"{name} ({label}): expected RGBA mode, got {im.mode}"
            assert im.size == (exp_w, exp_h), (
                f"{name} ({label}): expected {(exp_w, exp_h)}, got {im.size}"
            )

        b_root = im_root.tobytes()
        assert b_root == im_frame.tobytes() == im_layer.tobytes(), (
            f"{name}: root/frame/layer PNG pixel bytes are out of sync"
        )

    # Ensure spr_map_earth_theater is distinct from spr_map_earth_global
    p_global = rel_path("sprites", "spr_map_earth_global", "spr_map_earth_global.png")
    p_theater = rel_path("sprites", "spr_map_earth_theater", "spr_map_earth_theater.png")
    assert os.path.exists(p_global), "Missing spr_map_earth_global.png"
    assert Image.open(p_global).convert("RGBA").tobytes() != Image.open(p_theater).convert("RGBA").tobytes(), (
        "spr_map_earth_theater must NOT be a duplicate of spr_map_earth_global"
    )

    # Preserved HQ room backdrops
    for name, (exp_w, exp_h, exp_frames) in PRESERVED_LOC_SPRITES.items():
        sdir = rel_path("sprites", name)
        yy = load_yy(os.path.join(sdir, f"{name}.yy"))
        assert yy.get("width") == exp_w and yy.get("height") == exp_h, (
            f"{name}: expected {exp_w}x{exp_h}, got {yy.get('width')}x{yy.get('height')}"
        )
        frames = yy.get("frames", [])
        assert len(frames) == exp_frames, f"{name}: expected {exp_frames} frames, got {len(frames)}"
        for fr in frames:
            im = Image.open(os.path.join(sdir, f"{fr['name']}.png"))
            assert im.size == (exp_w, exp_h), f"{name} frame {fr['name']}: size {im.size} != {(exp_w, exp_h)}"

    print(f"  [OK] All {len(EXPECTED_SPRITES)} upgraded/new sprites + 2 preserved HQ backdrops + .yyp verified")


def verify_luminance_budgets():
    for name in ARENA_SPRITES:
        im = Image.open(rel_path("sprites", name, f"{name}.png"))
        m = mean_rgb_region(im)
        assert m <= 55.0, f"{name}: arena mean RGB {m:.2f} exceeds budget <= 55.0"

    for name in DUEL_SPRITES:
        im = Image.open(rel_path("sprites", name, f"{name}.png"))
        m_sky = mean_rgb_region(im, 0, 196)
        m_gnd = mean_rgb_region(im, 205, 384)
        assert m_sky <= 65.0, f"{name}: duel sky (y=0..195) mean RGB {m_sky:.2f} exceeds budget <= 65.0"
        assert m_gnd <= 60.0, f"{name}: duel ground (y=205..384) mean RGB {m_gnd:.2f} exceeds budget <= 60.0"

    print("  [OK] Arena (<=55) and Duel sky (<=65) / ground (<=60) contrast luminance budgets verified")


def verify_hq_warmap_and_mars_routing():
    hq_draw = read_text(rel_path("objects", "obj_HQTerminal", "Draw_64.gml"))

    tab3_block = slice_between(hq_draw, "if (active_tab == 3) {\n    // War Map Command Deck Backdrop", "// 2. PERSISTENT TOP COMMAND BAR")
    assert "spr_bg_warmap_deck" in tab3_block, "obj_HQTerminal/Draw_64.gml: spr_bg_warmap_deck not wired inside active_tab == 3"

    for sym in [
        "if (_mars_locked)",
        "Red Crypt Encrypted Tactical Blackout Raster",
        "_mb_scan_off",
        "_ret_cx",
        "_sw_ang",
        "_bcn_pts",
        "spr_map_earth_global",
        "spr_map_earth_theater",
        "spr_map_space_theater",
        "spr_map_mars_theater",
    ]:
        assert sym in hq_draw, f"obj_HQTerminal/Draw_64.gml missing War Map wiring symbol: {sym}"

    tw_src = read_text(rel_path("scripts", "scr_territory_war_system", "scr_territory_war_system.gml"))
    fn_src = slice_between(tw_src, "function scr_territory_get_battle_map_id(", "function scr_stronghold_get_layout(")
    pre_default = fn_src.split("default:")[0]
    assert "default:" in fn_src, "scr_territory_get_battle_map_id missing default: branch"

    for tid, exp_map_id in LIVE_MARS_TERRITORIES.items():
        m = re.search(rf'case\s+"{re.escape(tid)}"\s*:\s*return\s+(\d+)\s*;', pre_default)
        assert m is not None, f"scr_territory_get_battle_map_id missing explicit case for live Mars ID '{tid}' before default:"
        got_id = int(m.group(1))
        assert got_id == exp_map_id, f"Mars territory '{tid}' mapped to {got_id}, expected {exp_map_id}"
        if tid != "mars_hellas_basin":
            assert got_id != 0, f"Mars territory '{tid}' must not map to fallback 0"

    print("  [OK] HQ War Map deck/sweep/beacons/blackout + all 8 Mars territory map IDs verified")


def verify_battle_manager_and_safety():
    bm_create = read_text(rel_path("objects", "obj_BattleManager", "Create_0.gml"))
    bm_draw0 = read_text(rel_path("objects", "obj_BattleManager", "Draw_0.gml"))

    # 1. resolve_arena_theater
    res_fn = slice_between(bm_create, "resolve_arena_theater = function(", "damage_tile_cover = function(")
    for th in ["HEPHAESTUS_HULL", "DEEP_SPACE", "COASTAL_WATER", "MARS_SLAG", "EARTH_BADLANDS"]:
        assert f'"{th}"' in res_fn, f"resolve_arena_theater missing theater return '{th}'"

    # 1b. Cross-milestone Space combat context fix (active_combat_context["region"] == "SPACE")
    # Orbital HQ Strikes (launch_hq_strike_battle) and CORPORATE_SHADOW_RAID set sector_id == ""
    # (which maps to current_map_id = 0, an EARTH map) with region == "SPACE".
    res_code = "\n".join(strip_gml_line_comment(ln) for ln in res_fn.splitlines())
    assert "active_combat_context" in res_code, "resolve_arena_theater must inspect obj_GameManager.active_combat_context"
    assert re.search(r'active_combat_context\[\$\s*"region"\s*\]', res_code) or re.search(
        r'variable_struct_get\([^)]*active_combat_context\s*,\s*"region"\s*\)', res_code
    ), "resolve_arena_theater must read active_combat_context 'region'"
    assert re.search(r'_is_space_ctx\s*=\s*\(\s*_ctx_region\s*==\s*"SPACE"\s*\)', res_code), (
        'resolve_arena_theater must set _is_space_ctx = (_ctx_region == "SPACE")'
    )
    m_space_ret = re.search(r'if\s*\([^)]*_is_space_ctx[^)]*\)\s*return\s+"DEEP_SPACE"\s*;', res_code)
    assert m_space_ret is not None, 'resolve_arena_theater must return "DEEP_SPACE" when _is_space_ctx is true'
    for lower_th in ("COASTAL_WATER", "MARS_SLAG", "EARTH_BADLANDS"):
        pos_lower = res_code.find(f'return "{lower_th}"')
        assert pos_lower != -1 and m_space_ret.start() < pos_lower, (
            f'resolve_arena_theater must return "DEEP_SPACE" for _is_space_ctx before "{lower_th}"'
        )

    gm_create = read_text(rel_path("objects", "obj_GameManager", "Create_0.gml"))
    hq_strike_fn = slice_between(gm_create, "launch_hq_strike_battle = function(", "execute_corporate_hq_strike = function(")
    assert re.search(r'sector_id:\s*""', hq_strike_fn) and re.search(r'region:\s*"SPACE"', hq_strike_fn), (
        'launch_hq_strike_battle() expected to set sector_id: "" and region: "SPACE" in active_combat_context'
    )

    hq_draw = read_text(rel_path("objects", "obj_HQTerminal", "Draw_64.gml"))
    shadow_raid_blk = slice_between(hq_draw, "if (_is_shadow_raid) {", "obj_GameManager.pending_raid = undefined;")
    assert re.search(r'sector_id:\s*""', shadow_raid_blk) and re.search(r'region:\s*"SPACE"', shadow_raid_blk), (
        'CORPORATE_SHADOW_RAID defense expected to set sector_id: "" and region: "SPACE" in active_combat_context'
    )

    # 2. battle_cinematic init & start_battle_cinematic
    bc_init = slice_between(bm_create, "battle_cinematic = {", "};")
    for field in ["is_slag:", "map_id:", "duel_theater:"]:
        assert field in bc_init, f"battle_cinematic struct init missing '{field}'"

    start_bc = slice_between(bm_create, "start_battle_cinematic = function(", "update_battle_cinematic = function(")
    assert "battle_cinematic.map_id = current_map_id;" in start_bc, "start_battle_cinematic must set battle_cinematic.map_id"
    assert "battle_cinematic.duel_theater = resolve_arena_theater(_terr);" in start_bc, (
        "start_battle_cinematic must set battle_cinematic.duel_theater = resolve_arena_theater(_terr);"
    )

    # 3. Clean slice between process_flagship_siege_turn_step and draw_battle_cinematic_stage
    siege_slice = slice_between(bm_create, "process_flagship_siege_turn_step = function()", "draw_battle_cinematic_stage = function()")
    assert len(siege_slice) > 100 and "resolve_arena_theater" not in siege_slice, (
        "process_flagship_siege_turn_step -> draw_battle_cinematic_stage slice must stay clean"
    )

    # 4. Duel stage wiring & contact shadows
    duel_fn = slice_between(bm_create, "draw_battle_cinematic_stage = function()", "apply_formation_modifiers = function(")
    for spr in DUEL_SPRITES:
        assert spr in duel_fn, f"draw_battle_cinematic_stage missing '{spr}'"
    assert "_sh_col" in duel_fn and "draw_ellipse(" in duel_fn, (
        "draw_battle_cinematic_stage missing ground contact shadows"
    )

    # 5. Arena Draw_0 wiring & 48px overscan clamp
    assert "resolve_arena_theater(-1)" in bm_draw0, "obj_BattleManager/Draw_0.gml must call resolve_arena_theater(-1)"
    for spr in ARENA_SPRITES:
        assert spr in bm_draw0, f"obj_BattleManager/Draw_0.gml missing '{spr}'"
    for req in [
        "clamp(cam_x * 0.08, -44, 44)",
        "clamp(cam_y * 0.08, -44, 44)",
        "-48 + _px, -48 + _py, _view_w + 96, _view_h + 96",
    ]:
        assert req in bm_draw0, f"obj_BattleManager/Draw_0.gml missing 48px overscan clamp expression: {req}"

    # 6. Pure Latin-1 (ord <= 255) across obj_BattleManager/*.gml and scr_territory_war_system.gml
    latin1_targets = sorted(glob.glob(rel_path("objects", "obj_BattleManager", "*.gml"))) + [
        rel_path("scripts", "scr_territory_war_system", "scr_territory_war_system.gml")
    ]
    for gml_p in latin1_targets:
        txt = read_text(gml_p)
        for lno, raw_ln in enumerate(txt.splitlines(), 1):
            bad = [f"U+{ord(ch):04X}" for ch in raw_ln if ord(ch) > 255]
            assert not bad, f"{gml_p}:{lno}: non-Latin1 glyph(s) {bad}"

    # 7. Forbid obj_<Asset>[$ across all GML files
    for gml_p in sorted(glob.glob(rel_path("objects", "**", "*.gml"), recursive=True) + glob.glob(rel_path("scripts", "**", "*.gml"), recursive=True)):
        txt = read_text(gml_p)
        for lno, raw_ln in enumerate(txt.splitlines(), 1):
            code_part = strip_gml_line_comment(raw_ln)
            assert not re.search(r"\bobj_[A-Za-z0-9_]+\[\$", code_part), (
                f"{gml_p}:{lno}: illegal obj_<Asset>[$ struct accessor"
            )

    print("  [OK] obj_BattleManager Arena/Duel wiring, 48px overscan, Latin-1 & obj_[$ safety verified")


def verify_m2_live_regressions():
    # 1. scr_save_system.gml serializes & restores mars_unlocked inside faction_state (default false)
    save_src = read_text(rel_path("scripts", "scr_save_system", "scr_save_system.gml"))
    save_fn = slice_between(save_src, "function scr_save_game(", "function scr_load_game(")
    fs_pack = slice_between(save_fn, "faction_state = {", "};")
    assert re.search(
        r'mars_unlocked:\s*\(\s*variable_instance_exists\(\s*obj_FactionManager\s*,\s*"mars_unlocked"\s*\)\s*\?\s*obj_FactionManager\.mars_unlocked\s*:\s*false\s*\)',
        fs_pack,
    ), "scr_save_game faction_state must serialize mars_unlocked with default false"

    load_fn = slice_between(save_src, "function scr_load_game(", "function scr_save_get_slot_meta(")
    assert re.search(
        r'if\s*\(\s*variable_struct_exists\(\s*_fs\s*,\s*"mars_unlocked"\s*\)\s*\)\s*obj_FactionManager\.mars_unlocked\s*=\s*_fs\.mars_unlocked\s*;\s*else\s+obj_FactionManager\.mars_unlocked\s*=\s*false\s*;',
        load_fn,
    ), "scr_load_game must restore _fs.mars_unlocked with safe default false"

    # 2. obj_BattleManager/Step_0.gml camera panning must NOT intercept W/A/S/D combat hotkeys
    bm_step = read_text(rel_path("objects", "obj_BattleManager", "Step_0.gml"))
    cam_blk = slice_between(bm_step, "// 5. Camera Navigation", "// Mouse Drag Navigation")
    cam_code = "\n".join(strip_gml_line_comment(ln) for ln in cam_blk.splitlines())
    for vk in ("vk_up", "vk_down", "vk_left", "vk_right"):
        assert f"keyboard_check({vk})" in cam_code, f"Camera navigation missing {vk} check"
    for blocked_key in ("W", "A", "S", "D"):
        assert f'ord("{blocked_key}")' not in cam_code, (
            f'Camera navigation in Step_0.gml must not intercept ord("{blocked_key}")'
        )

    # 3a. obj_BattleManager/Create_0.gml resolves sprite_asset from mech_type fallback
    bm_create = read_text(rel_path("objects", "obj_BattleManager", "Create_0.gml"))
    dm_sync = slice_between(
        bm_create,
        "// Sync Allied Units with Player Commissioned Deployable Mechs & Pedigree",
        'if (variable_struct_exists(_dm, "custom_paint_color")',
    )
    assert "else {" in dm_sync and "_au.mech_type" in dm_sync, (
        "deployable_mechs sync must include else fallback resolving sprite from _au.mech_type"
    )
    for req in (
        "spr_ms_pmc_aegis_visor",
        "spr_ms_pmc_colossus_forge",
        "spr_ms_pmc_stratos_vector",
        'asset_get_index("spr_ms_" + _mt_l + "_idle")',
        "_au.sprite_idle = _rs_spr;",
        "_au.sprite_asset = _rs_spr;",
    ):
        assert req in dm_sync, f"deployable_mechs sprite fallback missing: {req}"

    # 3b. obj_BattleManager/Create_0.gml decays atk_dash_x & twin_dash_x after _t > 65
    tick_fn = slice_between(bm_create, "step_battle_cinematic_tick = function()", "skip_battle_cinematic = function()")
    post65 = slice_between(tick_fn, "if (_t > 65) {", "if (_t > 65 && _t <= 85)")
    assert "battle_cinematic.atk_dash_x" in post65 and "lerp(battle_cinematic.atk_dash_x, 0.0" in post65, (
        "step_battle_cinematic_tick must decay atk_dash_x toward 0.0 when _t > 65"
    )
    assert "battle_cinematic.twin_dash_x" in post65 and "lerp(battle_cinematic.twin_dash_x, 0.0" in post65, (
        "step_battle_cinematic_tick must decay twin_dash_x toward 0.0 when _t > 65"
    )

    # 3c. obj_BattleManager/Create_0.gml & Draw_64.gml sync battle_cinematic.theater & HUD header from resolve_arena_theater()
    start_bc = slice_between(bm_create, "start_battle_cinematic = function(", "update_battle_cinematic = function(")
    assert "_duel_th_hud = resolve_arena_theater(_terr);" in start_bc, (
        "start_battle_cinematic must compute _duel_th_hud = resolve_arena_theater(_terr)"
    )
    assert 'if (_duel_th_hud == "MARS_SLAG") _theater = "MARS";' in start_bc, (
        'start_battle_cinematic must map MARS_SLAG to _theater = "MARS"'
    )
    assert 'else if (_duel_th_hud == "DEEP_SPACE" || _duel_th_hud == "HEPHAESTUS_HULL") _theater = "SPACE";' in start_bc, (
        'start_battle_cinematic must map DEEP_SPACE/HEPHAESTUS_HULL to _theater = "SPACE"'
    )
    assert "battle_cinematic.theater = _theater;" in start_bc, (
        "start_battle_cinematic must assign battle_cinematic.theater = _theater"
    )

    bm_draw64 = read_text(rel_path("objects", "obj_BattleManager", "Draw_64.gml"))
    hdr_blk = slice_between(bm_draw64, "var _hdr_ath = resolve_arena_theater(-1);", "draw_text_transformed(_hdr_x, 6, _hdr_line")
    assert 'if (_hdr_ath == "MARS_SLAG") _hdr_th = "MARS";' in hdr_blk, (
        'obj_BattleManager/Draw_64.gml header must map MARS_SLAG to "MARS"'
    )
    assert 'else if (_hdr_ath == "DEEP_SPACE" || _hdr_ath == "HEPHAESTUS_HULL") _hdr_th = "SPACE";' in hdr_blk, (
        'obj_BattleManager/Draw_64.gml header must map DEEP_SPACE/HEPHAESTUS_HULL to "SPACE"'
    )

    # 3d. obj_HQTerminal/Draw_64.gml War Map dossier text clamping & layout stacking
    hq_draw = read_text(rel_path("objects", "obj_HQTerminal", "Draw_64.gml"))
    assert "_ctrl_sc = min(0.74, (_dos_w - 48) / max(1, string_width(_ctrl_lbl)));" in hq_draw, (
        "obj_HQTerminal/Draw_64.gml missing width-clamped CONTROLLER dossier readout"
    )
    assert "var _law_y = _f_alert_y + 26 + _lore_h + _strat_h;" in hq_draw, (
        "obj_HQTerminal/Draw_64.gml missing dynamic _strat_h offset for MANPOWER dossier line"
    )

    print("  [OK] M2 live-caught GML regressions (mars_unlocked save/load, arrow cam, mech_type sprite fallback, dash decay, theater sync) verified")


def verify_gate2_challenger_regressions():
    bm_create = read_text(rel_path("objects", "obj_BattleManager", "Create_0.gml"))

    # 1. Melee cleave target/coords in battle_cinematic, Phase 4 counter (_t == 169), and draw_battle_cinematic_stage
    bc_init = slice_between(bm_create, "battle_cinematic = {", "};")
    for field in ("melee_cleave_x:", "melee_cleave_y:", "melee_cleave_target:"):
        assert field in bc_init, f"battle_cinematic struct init missing '{field}'"

    tick_fn = slice_between(bm_create, "step_battle_cinematic_tick = function()", "skip_battle_cinematic = function()")
    p4_blk = slice_between(tick_fn, "// --- PHASE 4: Counter-Attack Salvo", "// Counter Impact at frame 175")
    assert "_t == 169" in p4_blk, "Phase 4 melee counter missing _t == 169 cleave block"
    assert "battle_cinematic.melee_cleave_target = 0;" in p4_blk, (
        "Phase 4 counter (_t == 169) must set battle_cinematic.melee_cleave_target = 0;"
    )
    assert "battle_cinematic.melee_cleave_x = 340 + battle_cinematic.atk_dash_x;" in p4_blk, (
        "Phase 4 counter (_t == 169) must anchor melee_cleave_x to attacker (340 + atk_dash_x)"
    )

    duel_fn = slice_between(bm_create, "draw_battle_cinematic_stage = function()", "apply_formation_modifiers = function(")
    cleave_draw = slice_between(duel_fn, "if (battle_cinematic.melee_cleave_timer > 0) {", "gpu_set_blendmode(bm_normal);")
    assert 'melee_cleave_target' in cleave_draw and "== 0" in cleave_draw and 'melee_cleave_x' in cleave_draw, (
        "draw_battle_cinematic_stage() must resolve _cx via melee_cleave_target == 0 / melee_cleave_x instead of hardcoding 1026"
    )
    assert not re.search(r'var\s+_cx\s*=\s*1026\s*\+\s*_shake_x', cleave_draw), (
        "draw_battle_cinematic_stage() must NOT hardcode _cx = 1026 + _shake_x"
    )

    # 2. Phase 3 primary damage popups vertical separation (>= 26px) without collision
    p3_blk = slice_between(tick_fn, "// --- PHASE 3:", "// --- PHASE 4:")
    m_dmg_y = re.search(r'text:\s*"-"\s*\+\s*string\(_dmg\)\s*\+\s*" DMG[^"]*"[^}]*?y:\s*(\d+)', p3_blk, re.S)
    m_hull_y = re.search(r'text:\s*"-"\s*\+\s*string\(_dmg\)\s*\+\s*\(battle_cinematic\.is_crushing\s*\?\s*" CRIT!"\s*:\s*" HULL"\)[^}]*?y:\s*(\d+)', p3_blk, re.S)
    m_spl_y = re.search(r'text:\s*"SPLASH x"\s*\+[^}]*?y:\s*(\d+)', p3_blk, re.S)
    m_twin_y = re.search(r'text:\s*"TWIN COMBO! 1\.65x"[^}]*?y:\s*(\d+)', p3_blk, re.S)
    assert m_dmg_y and m_hull_y and m_spl_y and m_twin_y, (
        "Phase 3 missing one or more expected damage/splash/twin popups"
    )
    y_dmg = int(m_dmg_y.group(1))
    y_hull = int(m_hull_y.group(1))
    y_spl = int(m_spl_y.group(1))
    y_twin = int(m_twin_y.group(1))
    assert abs(y_hull - y_dmg) >= 26, (
        f"Phase 3 DMG ({y_dmg}) and HULL/CRIT ({y_hull}) popups must be >= 26px apart vertically"
    )
    ys = sorted([y_twin, y_spl, y_dmg, y_hull])
    for idx in range(len(ys) - 1):
        assert ys[idx + 1] - ys[idx] >= 26, (
            f"Phase 3 popup Y stack {ys} has collision (< 26px spacing)"
        )

    # 3. Shutter retraction bottom telemetry deck check uses _shut >= 106 (not >= 60)
    assert "if (_shut >= 106) {" in duel_fn, (
        "draw_battle_cinematic_stage() bottom telemetry deck must guard on if (_shut >= 106)"
    )
    assert "if (_shut >= 60)" not in duel_fn, (
        "draw_battle_cinematic_stage() must NOT use legacy if (_shut >= 60) telemetry guard"
    )

    # 4. obj_HQTerminal/Draw_64.gml Mars Blackout & Stock Exchange vertical spacing
    hq_draw = read_text(rel_path("objects", "obj_HQTerminal", "Draw_64.gml"))
    mb_blk = slice_between(hq_draw, "if (_mars_locked) {", "var _mb_w = _mb_x2 - _mb_x1;")
    assert "var _mb_y1 = _rad_y + 34;" in mb_blk, (
        "Mars Blackout panel must set var _mb_y1 = _rad_y + 34; to clear War Map header controls"
    )

    se_blk = slice_between(hq_draw, "// Timeline Tech Era Progression Banner (docs/27)", "var _cd_w = (_rw - 16) / 2;")
    assert "var _era_y = _ry + 30;" in se_blk, (
        "Stock Exchange must set var _era_y = _ry + 30;"
    )
    assert "var _cd_y_start = _mbar_y + _mbar_h + 8;" in se_blk, (
        "Stock Exchange must set var _cd_y_start = _mbar_y + _mbar_h + 8;"
    )

    print("  [OK] Gate 2 Challenger GML regressions (melee cleave target, popup Y-spacing, _shut>=106, Mars/Stock spacing) verified")


# =========================================================================
# OPTIONAL IN-SITU COMPOSITE PREVIEW RENDERER (--render-previews <out_dir>)
# =========================================================================

def _load_fonts():
    bold_p = "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"
    mono_p = "/usr/share/fonts/dejavu/DejaVuSansMono-Bold.ttf"
    try:
        return (
            ImageFont.truetype(bold_p, 15),
            ImageFont.truetype(bold_p, 12),
            ImageFont.truetype(mono_p, 11),
        )
    except Exception:
        d = ImageFont.load_default()
        return d, d, d


def _load_sprite_rgba(name):
    return Image.open(rel_path("sprites", name, f"{name}.png")).convert("RGBA")


def _draw_snes_panel(draw, x, y, w, h, title, accent, font_hdr):
    draw.rectangle([x, y, x + w, y + h], fill=(10, 16, 26, 236), outline=accent, width=2)
    draw.rectangle([x + 2, y + 2, x + w - 2, y + 24], fill=(18, 32, 50, 255))
    draw.line([(x + 2, y + 24), (x + w - 2, y + 24)], fill=accent, width=1)
    draw.text((x + 10, y + 5), title, fill=accent, font=font_hdr)


def _draw_token_badge(canvas, tok_name, cx, cy, stack_str, ring_col, font_sm):
    draw = ImageDraw.Draw(canvas, "RGBA")
    draw.ellipse([cx - 22, cy - 16, cx + 22, cy + 16], fill=(14, 24, 38, 220), outline=ring_col, width=2)
    tok = _load_sprite_rgba(tok_name)
    tw, th = tok.size
    canvas.paste(tok, (int(cx - tw // 2), int(cy - th // 2 - 4)), tok)
    draw = ImageDraw.Draw(canvas, "RGBA")
    draw.rectangle([cx + 8, cy + 4, cx + 24, cy + 18], fill=(6, 12, 18, 240), outline=ring_col, width=1)
    draw.text((cx + 12, cy + 5), stack_str, fill=(240, 248, 255, 255), font=font_sm)


def _alpha_draw(canvas, draw_fn):
    ov = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov, "RGBA")
    draw_fn(d)
    return Image.alpha_composite(canvas, ov)


def _render_warmap_previews(out_dir, font_hdr, font_md, font_sm):
    deck = _load_sprite_rgba("spr_bg_warmap_deck").resize((1366, 768), Image.Resampling.NEAREST)
    deck_a = deck.copy()
    r, g, b, a = deck_a.split()
    a = a.point(lambda v: int(v * 0.42))
    deck_a = Image.merge("RGBA", (r, g, b, a))

    configs = [
        ("preview_warmap_earth.png", "EARTH", "GLOBAL", "spr_map_earth_global", "spr_loc_earth_granite",
         "EARTH SPHERE // GLOBAL STRATEGIC WORLD MAP", (8, 16, 28), (40, 195, 245),
         [(280, 280, "spr_tok_ironclad", "4", (0, 235, 255), "GRANITE REDOUBT"),
          (510, 250, "spr_tok_centurion", "3", (255, 175, 60), "GIBRALTAR BASTION"),
          (700, 290, "spr_tok_kage", "5", (220, 70, 90), "SHANGHAI ARCOLOGY")]),
        ("preview_warmap_space.png", "SPACE", "GLOBAL", "spr_map_space_theater", "spr_loc_colony_cylinder",
         "SPACE THEATER // GLOBAL STRATEGIC OVERVIEW", (5, 8, 16), (90, 175, 255),
         [(320, 310, "spr_tok_aether", "4", (0, 235, 255), "KEPLER HAVEN (L5)"),
          (560, 270, "spr_tok_chronos", "3", (90, 185, 255), "LAGRANGE-1 CITADEL"),
          (740, 350, "spr_tok_muramasa", "4", (235, 80, 100), "SIDE-3 FOUNDRY")]),
        ("preview_warmap_mars.png", "MARS", "GLOBAL", "spr_map_mars_theater", "spr_loc_mars_redoubt",
         "MARS THEATER // GLOBAL STRATEGIC OVERVIEW", (24, 10, 14), (240, 105, 70),
         [(310, 300, "spr_tok_ironclad", "4", (0, 235, 255), "OLYMPUS CALDERA"),
          (520, 340, "spr_tok_vandal", "5", (245, 100, 65), "MARINERIS RIFT"),
          (710, 260, "spr_tok_martian_seeker", "4", (255, 70, 70), "PHOBOS CITADEL")]),
        ("preview_warmap_stronghold.png", "EARTH", "STRONGHOLD", "spr_map_earth_theater", "spr_loc_earth_granite",
         "STRATEGIC STRONGHOLD // GRANITE DEEP COMMAND", (8, 14, 22), (255, 215, 60),
         [(260, 300, "spr_tok_ironclad", "4", (0, 235, 255), "FORWARD STAGING"),
          (480, 340, "spr_tok_centurion", "3", (255, 215, 60), "SOUTH PERIMETER"),
          (690, 290, "spr_tok_hyena", "5", (255, 85, 85), "CORE BUNKER")]),
    ]

    for fname, region, mode, map_spr, loc_spr, title, base_fill, rim_col, nodes in configs:
        canvas = Image.new("RGBA", (1366, 768), (6, 10, 16, 255))
        canvas = Image.alpha_composite(canvas, deck_a)

        def _draw_chrome(d):
            d.rectangle([0, 0, 1366, 14], fill=(4, 8, 14, 96))
            d.rectangle([0, 754, 1366, 768], fill=(4, 8, 14, 96))
            _draw_snes_panel(d, 16, 10, 1334, 42, "IRON VANGUARD // STRATEGIC OPERATIONS COMMAND", (0, 220, 255), font_hdr)
            tabs = ["[1. EARTH SPHERE // 10 CITADELS]", "[2. SPACE & COLONIES // 15 SECTORS]", "[3. MARS & ASTEROIDS // 8 REDOUBTS]"]
            act_idx = 0 if region == "EARTH" else (1 if region == "SPACE" else 2)
            for ti, tlbl in enumerate(tabs):
                tx = 16 + ti * 310
                is_act = (ti == act_idx)
                d.rectangle([tx, 60, tx + 300, 92], fill=(28, 62, 98, 255) if is_act else (12, 18, 28, 255),
                            outline=(0, 240, 255, 255) if is_act else (40, 70, 105, 255), width=2 if is_act else 1)
                d.text((tx + 12, 69), tlbl, fill=(255, 255, 255, 255) if is_act else (160, 190, 220, 255), font=font_md)
            d.rectangle([946, 60, 1350, 92], fill=(12, 22, 34, 255), outline=(255, 215, 60, 255), width=1)
            d.text((960, 69), "USN-X HEPHAESTUS // READY", fill=(255, 225, 110, 255), font=font_md)
            _draw_snes_panel(d, 16, 98, 954, 524, title, (60, 180, 240), font_hdr)
            d.rectangle([28, 132, 28 + 930, 132 + 478], fill=(*base_fill, 255))

        canvas = _alpha_draw(canvas, _draw_chrome)
        vx1, vy1, vw, vh = 28, 132, 930, 478

        ms_im = _load_sprite_rgba(map_spr).resize((vw, vh), Image.Resampling.NEAREST)
        mr, mg, mb, ma = ms_im.split()
        alpha_f = 0.84 if (region == "EARTH" and mode == "GLOBAL") else (0.78 if region == "SPACE" else 0.80)
        ma = ma.point(lambda v: int(v * alpha_f))
        ms_im = Image.merge("RGBA", (mr, mg, mb, ma))
        ov_map = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        ov_map.paste(ms_im, (vx1, vy1), ms_im)
        canvas = Image.alpha_composite(canvas, ov_map)

        def _draw_radar_overlays(d):
            if mode == "STRONGHOLD":
                for c in range(16):
                    for r_idx in range(10):
                        hx = vx1 + 44 + c * 54
                        hy = vy1 + 36 + r_idx * 42 + (21 if (c & 1) else 0)
                        pts = [(hx + 24 * math.cos(math.radians(60 * k)), hy + 20 * math.sin(math.radians(60 * k))) for k in range(6)]
                        d.polygon(pts, fill=(14, 26, 40, 72), outline=(55, 105, 145, 155))
            else:
                for gx in range(vx1 + 28, vx1 + vw - 8, 64):
                    d.line([(gx, vy1), (gx, vy1 + vh)], fill=(20, 36, 54, 92), width=1)
                for gy in range(vy1 + 24, vy1 + vh - 8, 48):
                    d.line([(vx1, gy), (vx1 + vw, gy)], fill=(20, 36, 54, 92), width=1)

            rcx, rcy = 16 + 954 // 2, 98 + 524 // 2
            d.ellipse([rcx - 140, rcy - 140, rcx + 140, rcy + 140], outline=(*rim_col, 72), width=1)
            d.ellipse([rcx - 224, rcy - 224, rcx + 224, rcy + 224], outline=(*rim_col, 72), width=1)
            sw_ang = 0.65
            sw_r = min(vw * 0.48, vh * 0.47)
            for swi in range(3, 0, -1):
                ang = sw_ang - swi * 0.075
                d.line([(rcx, rcy), (rcx + sw_r * math.cos(ang), rcy - sw_r * math.sin(ang))],
                       fill=(*rim_col, 32 - swi * 7), width=2)
            d.line([(rcx, rcy), (rcx + sw_r * math.cos(sw_ang), rcy - sw_r * math.sin(sw_ang))],
                   fill=(*rim_col, 80), width=2)

            for bxp, byp in [(vx1 + 48, vy1 + 44), (vx1 + vw - 48, vy1 + 64), (vx1 + 52, vy1 + vh - 44), (vx1 + vw - 52, vy1 + vh - 44)]:
                d.ellipse([bxp - 5, byp - 5, bxp + 5, byp + 5], outline=(*rim_col, 110), width=1)
                d.line([(bxp - 7, byp), (bxp + 7, byp)], fill=(*rim_col, 110), width=1)
                d.line([(bxp, byp - 7), (bxp, byp + 7)], fill=(*rim_col, 110), width=1)

            for i in range(len(nodes) - 1):
                d.line([(nodes[i][0], nodes[i][1]), (nodes[i + 1][0], nodes[i + 1][1])], fill=(60, 180, 230, 155), width=2)

            # Radar inner vignette
            d.rectangle([vx1, vy1, vx1 + vw, vy1 + 14], fill=(5, 9, 15, 115))
            d.rectangle([vx1, vy1 + vh - 14, vx1 + vw, vy1 + vh], fill=(5, 9, 15, 115))
            d.rectangle([vx1, vy1, vx1 + vw, vy1 + vh], outline=(35, 72, 108, 225), width=2)

        canvas = _alpha_draw(canvas, _draw_radar_overlays)

        for nx, ny, tok, st, ncol, nlbl in nodes:
            _draw_token_badge(canvas, tok, nx, ny, st, ncol, font_sm)
            draw = ImageDraw.Draw(canvas)
            draw.rectangle([nx - 58, ny + 20, nx + 58, ny + 35], fill=(8, 14, 22, 235), outline=(*ncol, 255), width=1)
            draw.text((nx - 52, ny + 21), nlbl[:17], fill=(230, 240, 255, 255), font=font_sm)

        # Right Dossier Panel (982..1350, 98..622)
        dos_x, dos_y, dos_w, dos_h = 982, 98, 368, 524
        draw = ImageDraw.Draw(canvas)
        _draw_snes_panel(draw, dos_x, dos_y, dos_w, dos_h, "TACTICAL SECTOR DOSSIER", (100, 200, 255), font_hdr)
        tx, ty, tw, th = dos_x + 16, dos_y + 34, dos_w - 32, 189
        loc_im = _load_sprite_rgba(loc_spr).resize((tw, th), Image.Resampling.NEAREST)
        canvas.paste(loc_im, (tx, ty), loc_im)
        draw = ImageDraw.Draw(canvas)
        draw.rectangle([tx, ty, tx + tw, ty + th], outline=(0, 220, 255, 255), width=2)
        draw.rectangle([tx + 6, ty + th - 20, tx + 185, ty + th - 4], fill=(12, 18, 28, 255), outline=(0, 240, 255, 255), width=1)
        draw.text((tx + 12, ty + th - 18), "RECON TELEMETRY // SEC-01", fill=(0, 240, 255, 255), font=font_sm)

        draw.text((dos_x + 16, ty + th + 14), nodes[0][5], fill=(255, 220, 90, 255), font=font_hdr)
        draw.text((dos_x + 16, ty + th + 36), f"THEATER: {region} // VIEW: {mode}", fill=(140, 185, 225, 255), font=font_md)
        draw.rectangle([dos_x + 16, ty + th + 64, dos_x + dos_w - 16, ty + th + 124], fill=(12, 18, 28, 255), outline=(40, 75, 115, 255), width=1)
        _draw_token_badge(canvas, nodes[0][2], dos_x + 48, ty + th + 94, nodes[0][3], (0, 235, 255), font_sm)
        draw = ImageDraw.Draw(canvas)
        draw.text((dos_x + 84, ty + th + 76), "GARRISON VANGUARD", fill=(235, 245, 255, 255), font=font_md)
        draw.text((dos_x + 84, ty + th + 96), "STATUS: COMBAT READY", fill=(100, 240, 160, 255), font=font_sm)

        # Bottom Command Bar
        _draw_snes_panel(draw, 16, 632, 1334, 122, "COMMAND DECK TELEMETRY & DEPLOYMENT", (60, 150, 210), font_hdr)
        draw.text((32, 672), "SAT-LINK ACTIVE // ALLOY RESERVES NOMINAL // SELECT SECTOR TO DEPLOY VANGUARD", fill=(185, 215, 240, 255), font=font_md)

        canvas.convert("RGB").save(os.path.join(out_dir, fname))


def _hex_points(cx, cy, rad):
    return [(cx + rad * math.cos(math.radians(60 * k)), cy + rad * math.sin(math.radians(60 * k))) for k in range(6)]


def _render_arena_previews(out_dir, font_hdr, font_md, font_sm):
    theaters = [
        ("preview_arena_earth_badlands.png", "spr_bg_arena_earth_badlands", "EARTH BADLANDS // GRANITE RIDGE",
         (34, 28, 22), (52, 44, 34), (72, 62, 48), "GROUND",
         [(6, 4, "spr_tok_ironclad", (0, 230, 255)), (7, 5, "spr_tok_centurion", (0, 230, 255)),
          (11, 4, "spr_tok_hyena", (255, 85, 85)), (12, 5, "spr_tok_kage", (255, 85, 85))]),
        ("preview_arena_coastal_water.png", "spr_bg_arena_coastal_water", "COASTAL WATER // ARCHIPELAGO RUINS",
         (14, 38, 52), (28, 54, 66), (46, 76, 88), "WATER",
         [(6, 4, "spr_tok_aether", (0, 230, 255)), (7, 6, "spr_tok_ironclad", (0, 230, 255)),
          (11, 4, "spr_tok_kage", (255, 85, 85)), (12, 6, "spr_tok_vandal", (255, 85, 85))]),
        ("preview_arena_deep_space.png", "spr_bg_arena_deep_space", "DEEP SPACE // ORBITAL DEBRIS FIELD",
         (18, 26, 42), (34, 46, 68), (52, 68, 96), "SPACE",
         [(6, 4, "spr_tok_aether", (0, 230, 255)), (7, 5, "spr_tok_chronos", (0, 230, 255)),
          (11, 4, "spr_tok_muramasa", (255, 85, 85)), (12, 5, "spr_tok_kamaitachi", (255, 85, 85))]),
        ("preview_arena_mars_slag.png", "spr_bg_arena_mars_slag", "MARS SLAG // CALDERA FOUNDRY",
         (42, 22, 18), (64, 32, 24), (88, 45, 30), "SLAG",
         [(6, 4, "spr_tok_ironclad", (0, 230, 255)), (7, 5, "spr_tok_ballista", (0, 230, 255)),
          (11, 4, "spr_tok_martian_seeker", (255, 85, 85)), (12, 5, "spr_tok_gorgon", (255, 85, 85))]),
        ("preview_arena_hephaestus_hull.png", "spr_bg_arena_hephaestus_hull", "MAP 24 // USN-X HEPHAESTUS EXTERIOR HULL",
         (30, 35, 44), (48, 55, 68), (70, 80, 98), "HEPHAESTUS",
         [(6, 4, "spr_tok_centurion", (0, 230, 255)), (7, 5, "spr_tok_aether", (0, 230, 255)),
          (11, 4, "spr_tok_siegebreaker", (255, 85, 85)), (12, 5, "spr_tok_muramasa", (255, 85, 85))]),
    ]

    cam_x, cam_y, zoom = 160.0, 140.0, 1.02
    px = max(-44.0, min(44.0, cam_x * 0.08))
    py = max(-44.0, min(44.0, cam_y * 0.08))
    hex_rad = 33.0 * zoom
    hex_dx = 34.0 * 1.5 * zoom
    hex_dy = 34.0 * 1.7320508 * zoom

    for fname, spr_name, title, col0, col1, col2, kind, units in theaters:
        bg_big = _load_sprite_rgba(spr_name).resize((1366 + 96, 768 + 96), Image.Resampling.NEAREST)
        canvas = Image.new("RGBA", (1366, 768), (4, 7, 15, 255))
        canvas.paste(bg_big, (int(-48 + px), int(-48 + py)))

        def _draw_hexes(d):
            for c in range(20):
                hx = int(c * hex_dx + cam_x)
                odd_off = (0.5 * hex_dy) if (c & 1) else 0.0
                for r in range(20):
                    hy = int(r * hex_dy + odd_off + cam_y)
                    if hx < -40 or hx > 1406 or hy < -40 or hy > 808:
                        continue
                    elev = 1 if ((c + r) % 5 == 0) else (2 if (c in (8, 9) and r in (4, 5)) else 0)
                    is_void = (kind == "SPACE" and (c + r) % 3 == 0)
                    is_liquid = (kind in ("WATER", "SLAG") and (c + r) % 4 == 1)
                    if is_void:
                        fill_col = (8, 12, 22, int(255 * 0.20))
                    elif is_liquid:
                        base_liq = (22, 74, 118) if kind == "WATER" else (188, 72, 20)
                        fill_col = (*base_liq, int(255 * 0.64))
                    elif elev >= 1:
                        c_e = col1 if elev == 1 else col2
                        fill_col = (*c_e, int(255 * 0.92))
                    else:
                        fill_col = (*col0, int(255 * 0.78))

                    pts = _hex_points(hx, hy, hex_rad)
                    d.polygon(pts, fill=fill_col, outline=(42, 66, 92, 220))

        def _draw_highlights(d):
            for c in range(20):
                hx = int(c * hex_dx + cam_x)
                odd_off = (0.5 * hex_dy) if (c & 1) else 0.0
                for r in range(20):
                    hy = int(r * hex_dy + odd_off + cam_y)
                    if c in (5, 6, 7) and r in (3, 4, 5):
                        d.polygon(_hex_points(hx, hy, hex_rad * 0.94), fill=(50, 190, 255, int(255 * 0.34)), outline=(90, 225, 255, 210))
                    elif c in (10, 11, 12) and r in (3, 4, 5):
                        d.polygon(_hex_points(hx, hy, hex_rad * 0.92), fill=(255, 110, 40, int(255 * 0.24)), outline=(255, 145, 70, 210))

        canvas = _alpha_draw(canvas, _draw_hexes)
        canvas = _alpha_draw(canvas, _draw_highlights)

        for uc, ur, tok_name, team_col in units:
            ux = int(uc * hex_dx + cam_x)
            uy = int((ur + (0.5 if (uc & 1) else 0.0)) * hex_dy + cam_y)
            _draw_token_badge(canvas, tok_name, ux, uy, "4", team_col, font_sm)

        draw = ImageDraw.Draw(canvas)
        draw.rectangle([16, 12, 540, 46], fill=(10, 16, 26, 255), outline=(0, 220, 255, 255), width=2)
        draw.text((28, 21), title, fill=(240, 248, 255, 255), font=font_hdr)

        canvas.convert("RGB").save(os.path.join(out_dir, fname))


def _paste_mech_at(canvas, spr_name, cx, cy, scale, facing):
    im = _load_sprite_rgba(spr_name)
    if facing < 0:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    nw = int(round(im.width * scale))
    nh = int(round(im.height * scale))
    im_s = im.resize((nw, nh), Image.Resampling.NEAREST)
    ox = int(round(80 * scale))
    oy = int(round(145 * scale))
    canvas.paste(im_s, (int(cx - ox), int(cy - oy)), im_s)


def _render_duel_previews(out_dir, font_hdr, font_md, font_sm):
    theaters = [
        ("preview_duel_earth_badlands.png", "spr_bg_duel_earth_badlands", "EARTH BADLANDS",
         "spr_ms_ironclad_idle", "spr_ms_kage_idle", False, False),
        ("preview_duel_coastal_water.png", "spr_bg_duel_coastal_water", "COASTAL WATER",
         "spr_ms_aether_idle", "spr_ms_kage_idle", False, True),
        ("preview_duel_deep_space.png", "spr_bg_duel_deep_space", "DEEP SPACE",
         "spr_ms_aether_idle", "spr_ms_muramasa_idle", True, False),
        ("preview_duel_mars_slag.png", "spr_bg_duel_mars_slag", "MARS SLAG",
         "spr_ms_centurion_idle", "spr_ms_hyena_idle", False, False),
        ("preview_duel_hephaestus_hull.png", "spr_bg_duel_hephaestus_hull", "HEPHAESTUS HULL",
         "spr_ms_centurion_idle", "spr_ms_muramasa_idle", False, False),
    ]

    for fname, spr_name, label, atk_spr, def_spr, is_space, is_water in theaters:
        bg = _load_sprite_rgba(spr_name).resize((1366 + 32, 768 + 32), Image.Resampling.NEAREST)
        canvas = Image.new("RGBA", (1366, 768), (4, 7, 15, 255))
        canvas.paste(bg, (-16, -16))

        sh_a = int(255 * (0.25 if is_space else 0.45))
        y_off = 12 if is_water else 0
        w_y_off = 10 if is_water else 0

        formations = [
            (210, 420 + w_y_off, 1.08, 1, atk_spr, 44, 10),
            (170, 525 + w_y_off, 1.08, 1, atk_spr, 44, 10),
            (340, 480 + y_off, 1.30, 1, atk_spr, 56, 13),
            (1156, 420 + w_y_off, 1.08, -1, def_spr, 44, 10),
            (1196, 525 + w_y_off, 1.08, -1, def_spr, 44, 10),
            (1026, 480 + y_off, 1.30, -1, def_spr, 56, 13),
        ]

        def _draw_shadows(d):
            for mx, my, _sc, _fac, _mspr, rx, ry in formations:
                d.ellipse([mx - rx, my + 2 - ry, mx + rx, my + 2 + ry], fill=(6, 10, 16, sh_a))
                if is_water:
                    d.ellipse([mx - rx - 4, my + 1 - ry, mx + rx + 4, my + 1 + ry], outline=(110, 200, 245, 72), width=1)

        canvas = _alpha_draw(canvas, _draw_shadows)
        for mx, my, sc, fac, mspr, _rx, _ry in formations:
            _paste_mech_at(canvas, mspr, mx, my, sc, fac)

        draw = ImageDraw.Draw(canvas)
        draw.rectangle([0, 0, 1366, 115], fill=(0, 0, 0, 255))
        draw.rectangle([0, 653, 1366, 768], fill=(0, 0, 0, 255))
        draw.line([(0, 115), (1366, 115)], fill=(45, 90, 135, 255), width=2)
        draw.line([(0, 653), (1366, 653)], fill=(45, 90, 135, 255), width=2)

        _draw_snes_panel(draw, 24, 16, 430, 82, f"VANGUARD // {label}", (0, 225, 255), font_hdr)
        _draw_snes_panel(draw, 912, 16, 430, 82, f"OPFOR // {label}", (255, 90, 90), font_hdr)
        _draw_snes_panel(draw, 24, 661, 1318, 96, "TACTICAL DUEL TELEMETRY // 2.39:1 CINEMATIC STAGE", (255, 215, 60), font_hdr)
        draw.text((40, 702), "ATK HP: 100%  |  HIT: 92%  |  CRIT: 18%  |  STAGE PLANE: y=480  |  VIEWPORT: y=115..653",
                  fill=(220, 235, 250, 255), font=font_md)

        canvas.convert("RGB").save(os.path.join(out_dir, fname))


def render_previews(out_dir):
    out_abs = os.path.abspath(out_dir)
    os.makedirs(out_abs, exist_ok=True)
    font_hdr, font_md, font_sm = _load_fonts()
    _render_warmap_previews(out_abs, font_hdr, font_md, font_sm)
    _render_arena_previews(out_abs, font_hdr, font_md, font_sm)
    _render_duel_previews(out_abs, font_hdr, font_md, font_sm)
    print(f"  [OK] Rendered 14 simulated 1366x768 in-situ previews to {out_abs}")


def main():
    parser = argparse.ArgumentParser(description="Verify upgraded War Map, Tactical Arena, and Duel Clash backgrounds.")
    parser.add_argument("--render-previews", metavar="OUT_DIR", default=None,
                        help="Optional directory to write 14 simulated 1366x768 in-situ composite previews.")
    args = parser.parse_args()

    print("=== BACKGROUND ART UPGRADES VERIFICATION ===")
    verify_sprites_and_yyp()
    verify_luminance_budgets()
    verify_hq_warmap_and_mars_routing()
    verify_battle_manager_and_safety()
    verify_m2_live_regressions()
    verify_gate2_challenger_regressions()

    if args.render_previews is not None:
        render_previews(args.render_previews)

    print(">>> BACKGROUND ART UPGRADES QA: 100% PASS <<<")


if __name__ == "__main__":
    main()
