#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-115 and A-116:
  - A-115:
      1) scr_sync_mech_refit_fields() updates power_output, weight_tonnes,
         and speed (alongside part_composition.weapon, weapon_damage,
         combat_rating, and weapon_overlay_*) from scr_resolve_refit_weapon_part().
      2) HQTerminal/Draw_64.gml Hangar WPN:/MEL: refit buttons block silent
         wrap-around downgrade at (MAX) (_prim_at_max / _mel_at_max) and check
         reactor power surplus before upgrading primary weapon.
      3) BattleManager/Create_0.gml ALLIED deployment calls
         scr_resolve_combat_weapons_list() instead of duplicating the loop.
  - A-116:
      1) HQTerminal/Draw_64.gml trial_showcase Stages 0-3 honor
         overlay_shield_offset / overlay_primary_offset and rotate yoffset==80
         overlays by _draw_ms_ang (e.g., Stage 1 -7 deg boost tilt).
      2) HQTerminal/Draw_64.gml LIVE PREVIEW (both Certified BP and live
         assembly) and Calibration _cal_vis_suit (plus build_mg_summary)
         include alloy_accent_idx, tier_crest_idx, weapon_overlay_primary,
         and weapon_overlay_secondary.
      3) Cartel Subcontracts and Calibration Stage 6 text scales meet the
         >= 0.72 readability floor.
"""
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_pure_ascii_and_balance(rel_path):
    txt = read_text(rel_path)
    bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad, f"{rel_path} contains non-Latin-1 char U+{bad[0][1]:04X}"
    bad_ascii = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 127]
    assert not bad_ascii, f"{rel_path} contains non-ASCII char U+{bad_ascii[0][1]:04X}"
    out = []
    i = 0
    n = len(txt)
    while i < n:
        ch = txt[i]
        if ch == "/" and i + 1 < n and txt[i + 1] == "/":
            while i < n and txt[i] != "\n":
                i += 1
            continue
        if ch == "/" and i + 1 < n and txt[i + 1] == "*":
            i += 2
            while i + 1 < n and not (txt[i] == "*" and txt[i + 1] == "/"):
                i += 1
            i += 2
            continue
        if ch == '"':
            i += 1
            while i < n:
                if txt[i] == "\\" and i + 1 < n:
                    i += 2
                    continue
                if txt[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        out.append(ch)
        i += 1
    code = "".join(out)
    for op, cl in (("{", "}"), ("(", ")"), ("[", "]")):
        assert code.count(op) == code.count(cl), (
            f"{rel_path}: unbalanced {op}/{cl} ({code.count(op)} vs {code.count(cl)})"
        )


def main():
    gml_files = [
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for path in gml_files:
        check_pure_ascii_and_balance(path)

    ms_draw = read_text(gml_files[0])
    bm_c = read_text(gml_files[1])
    hq_c = read_text(gml_files[2])
    hq_d = read_text(gml_files[3])

    # A-115 (1): scr_sync_mech_refit_fields updates power_output, weight_tonnes, and speed
    sync_idx = ms_draw.index("function scr_sync_mech_refit_fields(")
    sync_end = ms_draw.index("\n/// @function scr_draw_alloy_and_tier_overlays", sync_idx)
    sync_blk = ms_draw[sync_idx:sync_end]
    for req in (
        "_old_pwr_draw",
        "_new_pwr_draw",
        "_old_mass",
        "_new_mass",
        "_mech.power_output =",
        "_mech.weight_tonnes =",
        "_mech.speed =",
    ):
        assert req in sync_blk, f"scr_sync_mech_refit_fields missing {req}"

    # A-115 (2): Hangar WPN:/MEL: block MAX wrap-around and check reactor budget
    refit_idx = hq_d.index("var _rf_prim_ids =")
    refit_end = hq_d.index("// Refit 3:", refit_idx)
    refit_blk = hq_d[refit_idx:refit_end]
    for req in (
        "var _prim_at_max =",
        "var _mel_at_max =",
        "_rf1_pwr_ok",
        "REACTOR OVERLOAD:",
        "PRIMARY WEAPON AT MAX TIER",
        "MELEE WEAPON AT MAX TIER",
    ):
        assert req in refit_blk, f"Hangar refit block missing {req}"
    assert "(_cur_pi + 1) mod 4" not in refit_blk, "WPN refit still wraps around at MAX"
    assert "(_cur_mi + 1) mod 4" not in refit_blk, "MEL refit still wraps around at MAX"

    # A-115 (3): BattleManager ALLIED deployment delegates to scr_resolve_combat_weapons_list
    allied_idx = bm_c.index("// Game Master Wiring: Honor refitted _dm.weapons[]")
    allied_blk = bm_c[allied_idx:allied_idx + 1200]
    assert "scr_resolve_combat_weapons_list(_raw_dm_wpns, _cw_part, true)" in allied_blk

    # A-116 (1): trial_showcase Stages 0-3 honor offsets & _draw_ms_ang rotation
    ts_idx = hq_d.index("// Draw YOUR EXACT BUILT MECH (with animated strip")
    ts_end = hq_d.index("// Stage 0 Glowing Heat-Scorch Ring", ts_idx)
    ts_blk = hq_d[ts_idx:ts_end]
    for req in (
        "var _ts_cos = dcos(_draw_ms_ang);",
        "var _ts_sin = dsin(_draw_ms_ang);",
        "overlay_shield_offset",
        "overlay_primary_offset",
        "_sh_rx",
        "_pr_rx",
    ):
        assert req in ts_blk, f"trial_showcase Stages 0-3 missing {req}"
    assert "overlay_primary_offset:" in hq_c and "overlay_shield_offset:" in hq_c

    # A-116 (2): LIVE PREVIEW & Calibration _cal_vis_suit & build_mg_summary parity
    lp_idx = hq_d.index("if (_bp_prev_active) {")
    lp_end = hq_d.index("// Frame Silhouette & Paint Pickers", lp_idx)
    lp_blk = hq_d[lp_idx:lp_end]
    assert lp_blk.count("alloy_accent_idx:") >= 2, "LIVE PREVIEW missing alloy_accent_idx in BP/live preview"
    assert lp_blk.count("tier_crest_idx:") >= 2, "LIVE PREVIEW missing tier_crest_idx in BP/live preview"
    assert lp_blk.count("weapon_overlay_primary:") >= 2, "LIVE PREVIEW missing weapon_overlay_primary"
    assert lp_blk.count("weapon_overlay_secondary:") >= 2, "LIVE PREVIEW missing weapon_overlay_secondary"

    cal_idx = hq_d.index("var _cal_vis_suit = {")
    cal_blk = hq_d[cal_idx:cal_idx + 900]
    for fld in ("alloy_accent_idx:", "tier_crest_idx:", "weapon_overlay_primary:", "weapon_overlay_secondary:"):
        assert fld in cal_blk, f"_cal_vis_suit missing {fld}"

    mg_idx = hq_c.index("build_mg_summary = {")
    mg_blk = hq_c[mg_idx:mg_idx + 900]
    for fld in ("alloy_accent_idx:", "tier_crest_idx:", "weapon_overlay_primary:", "weapon_overlay_secondary:"):
        assert fld in mg_blk, f"build_mg_summary missing {fld}"

    # A-116 (3): Scale >= 0.72 in Cartel Subcontracts and Calibration Stage 6
    sc_idx = hq_d.index("// Active Subcontracts Strip & Leaked Knockoff Badge")
    sc_blk = hq_d[sc_idx:sc_idx + 2200]
    assert not re.search(r"\b0\.(?:6[0-9]|70|71)\b", sc_blk), "Cartel Subcontracts still uses <0.72 scale"

    st6_idx = hq_d.index("// Left Tier Badge & Tank Benchmark")
    st6_blk = hq_d[st6_idx:st6_idx + 2400]
    assert not re.search(r"\b0\.(?:6[0-9]|70|71)\b", st6_blk), "Calibration Stage 6 still uses <0.72 scale"

    print("PASS: A-115 & A-116 refit budget/MAX guard, combat weapons helper, and preview/scale parity checks verified.")


if __name__ == "__main__":
    main()
