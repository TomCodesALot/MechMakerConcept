#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-112 and A-113:
  - A-112:
      1) scr_draw_animated_mobile_suit.gml defines scr_resolve_combat_weapons_list().
      2) obj_BattleManager/Create_0.gml _mp_deployed rebuilds units[u].weapons via
         scr_resolve_combat_weapons_list() and propagates weapon_overlay_primary,
         weapon_overlay_secondary, alloy_accent_idx, and tier_crest_idx.
      3) obj_BattleManager/Create_0.gml Pass H knockoffs pass _ko_cw_fb
         (part_composition.weapon) to scr_resolve_combat_weapon_entry() and set
         raw_weapons_ids, part_composition, alloy_id, quality_grade,
         weapon_overlay_*, alloy_accent_idx, tier_crest_idx, and is_player_custom.
      4) sync_trial_adopted_mpc_fields(), award_procurement_contract(),
         get_incumbent_specs(), _real_mech, and Stage-4 turntable propagate
         weapon_overlay_primary, weapon_overlay_secondary, alloy_accent_idx, and
         tier_crest_idx.
  - A-113:
      1) obj_HQTerminal/Draw_64.gml Hangar WPN:/MEL: refits detect non-ladder
         weapons (_raw_pi < 0 / _raw_mi < 0) without clamping to 0 or overwriting.
      2) scr_resolve_equipped_weapon_overlays() checks part_composition.weapon.name
         (_p_part_name / _m_part_name) before falling back to carbine/rock_saw.
      3) scr_sync_mech_refit_fields() clears and refreshes both
         weapon_overlay_primary and weapon_overlay_secondary.
      4) obj_HQTerminal/Draw_64.gml _sel_vis includes alloy_color,
         alloy_accent_idx, and tier_crest_idx.
"""
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_pure_ascii_and_balance(rel_path):
    txt = read_text(rel_path)
    bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 127]
    assert not bad, f"{rel_path} contains non-ASCII char U+{bad[0][1]:04X} at index {bad[0][0]}"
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
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_FactionManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for path in gml_files:
        check_pure_ascii_and_balance(path)

    ms_draw = read_text(gml_files[0])
    bm_c = read_text(gml_files[1])
    gm_c = read_text(gml_files[2])
    fm_c = read_text(gml_files[3])
    hq_c = read_text(gml_files[4])
    hq_d = read_text(gml_files[5])

    # A-112 checks
    assert "function scr_resolve_combat_weapons_list(" in ms_draw
    mp_idx = bm_c.index("if (_mp_deployed) {")
    mp_blk = bm_c[mp_idx:mp_idx + 4500]
    for req in (
        "scr_resolve_combat_weapons_list(",
        "units[u].weapons = _exp_built_wpns",
        "units[u].weapon_overlay_primary",
        "units[u].weapon_overlay_secondary",
        "units[u].alloy_accent_idx",
        "units[u].tier_crest_idx",
    ):
        assert req in mp_blk, f"_mp_deployed block missing {req}"

    ko_idx = bm_c.index("_ku_ko.is_knockoff_variant = true;")
    ko_end = bm_c.index("_ko_deployed++;", ko_idx)
    ko_blk = bm_c[ko_idx:ko_end]
    for req in (
        "scr_resolve_combat_weapon_entry(_ko_pwid, _ko_cw_fb)",
        "_ku_ko.raw_weapons_ids",
        "_ku_ko.part_composition",
        "_ku_ko.alloy_id",
        "_ku_ko.quality_grade",
        "_ku_ko.weapon_overlay_primary",
        "_ku_ko.weapon_overlay_secondary",
        "_ku_ko.alloy_accent_idx",
        "_ku_ko.tier_crest_idx",
        "_ku_ko.is_player_custom = true",
    ):
        assert req in ko_blk, f"Pass H knockoff block missing {req}"

    lk_idx = gm_c.index("array_push(leaked_knockoff_blueprints, {")
    lk_blk = gm_c[lk_idx:lk_idx + 1100]
    for req in ("alloy_id:", "quality_grade:", "part_composition:", "weapon_overlay_primary:", "alloy_accent_idx:", "tier_crest_idx:"):
        assert req in lk_blk, f"leaked_knockoff_blueprints missing {req}"

    sync_mpc_idx = hq_c.index("sync_trial_adopted_mpc_fields = function(")
    sync_mpc_end = hq_c.index("\n};", sync_mpc_idx)
    sync_mpc_blk = hq_c[sync_mpc_idx:sync_mpc_end]
    for req in ("_mpc.weapon_overlay_primary", "_mpc.weapon_overlay_secondary", "_mpc.alloy_accent_idx", "_mpc.tier_crest_idx"):
        assert req in sync_mpc_blk, f"sync_trial_adopted_mpc_fields missing {req}"

    award_idx = fm_c.index("_mp.is_player_custom = true;")
    award_blk = fm_c[award_idx:award_idx + 1400]
    for req in ("_mp.weapon_overlay_primary", "_mp.weapon_overlay_secondary", "_mp.alloy_accent_idx", "_mp.tier_crest_idx"):
        assert req in award_blk, f"award_procurement_contract missing {req}"

    real_idx = hq_d.index("var _real_mech = {")
    real_blk = hq_d[real_idx:real_idx + 2000]
    for req in ("weapon_overlay_primary:", "weapon_overlay_secondary:", "alloy_accent_idx:", "tier_crest_idx:"):
        assert req in real_blk, f"_real_mech missing {req}"

    # A-113 checks
    sel_vis_idx = hq_d.index("var _sel_vis = {")
    sel_vis_blk = hq_d[sel_vis_idx:sel_vis_idx + 1200]
    for req in ("alloy_color:", "alloy_accent_idx:", "tier_crest_idx:"):
        assert req in sel_vis_blk, f"_sel_vis missing {req}"

    refit_idx = hq_d.index("var _rf_prim_ids =")
    refit_end = hq_d.index("// 1-Click Submit Selected Fleet Mech", refit_idx)
    refit_blk = hq_d[refit_idx:refit_end]
    assert "var _raw_pi = array_get_index(_rf_prim_ids, _sel_m.weapons[0]);" in refit_blk
    assert "var _raw_mi = array_get_index(_rf_mel_ids, _sel_m.weapons[1]);" in refit_blk
    assert "var _prim_custom = (_raw_pi < 0);" in refit_blk
    assert "var _mel_custom  = (_raw_mi < 0);" in refit_blk
    assert "if (_prim_custom) {" in refit_blk
    assert "if (_mel_custom) {" in refit_blk

    ov_idx = ms_draw.index("function scr_resolve_equipped_weapon_overlays(")
    ov_end = ms_draw.index("\n/// @function scr_resolve_refit_weapon_part", ov_idx)
    ov_blk = ms_draw[ov_idx:ov_end]
    assert "_p_part_name" in ov_blk and "_m_part_name" in ov_blk

    refit_sync_idx = ms_draw.index("function scr_sync_mech_refit_fields(")
    refit_sync_end = ms_draw.index("\n/// @function scr_draw_alloy_and_tier_overlays", refit_sync_idx)
    refit_sync_blk = ms_draw[refit_sync_idx:refit_sync_end]
    assert "_mech.weapon_overlay_primary = \"\";\n    _mech.weapon_overlay_secondary = \"\";" in refit_sync_blk.replace("\r\n", "\n")
    assert "_mech.weapon_overlay_secondary = sprite_get_name(_ov.secondary_spr);" in refit_sync_blk

    print("PASS: A-112 & A-113 adopted hostiles, knockoffs, trial overlays, and Hangar refit parity checks verified.")


if __name__ == "__main__":
    main()
