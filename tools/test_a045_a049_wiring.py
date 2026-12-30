#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-045 and A-049:
  - A-045: Alloy-driven silhouette accents (spr_alloy_accents), quality tier crests
           (spr_alloy_tier_crests), equipped weapon overlays (spr_wpn_*), and
           procedural AL-* alloy color wiring across compute_foundry_variant_stats(),
           commission_unified_prototype(), scr_draw_custom_mobile_suit(),
           scr_draw_animated_mobile_suit(), HQTerminal Live Preview/Hangar/Trials,
           and BattleManager combat/deployment.
  - A-049: 6-faction Mass-Production Royalties in end_turn() Step 5b (including
           faction_e astran_pct and faction_f martian_pct) and faction_f in
           evaluate_arms_race_and_embargoes().
"""
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def main():
    gm_c = read_text("objects/obj_GameManager/Create_0.gml")
    fm_c = read_text("objects/obj_FactionManager/Create_0.gml")
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_d = read_text("objects/obj_BattleManager/Draw_64.gml")
    al_col = read_text("scripts/scr_alloy_color_synthesis/scr_alloy_color_synthesis.gml")
    ms_draw = read_text("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml")

    # A-045 checks
    assert "spr_alloy_accents" in ms_draw, "scr_draw_animated_mobile_suit.gml missing spr_alloy_accents"
    assert "spr_alloy_tier_crests" in ms_draw, "scr_draw_animated_mobile_suit.gml missing spr_alloy_tier_crests"
    assert "scr_resolve_alloy_accent_index" in ms_draw
    assert "scr_resolve_quality_crest_index" in ms_draw
    assert "scr_resolve_equipped_weapon_overlays" in ms_draw
    assert "scr_draw_alloy_and_tier_overlays" in ms_draw
    assert 'string_starts_with(_alloy_data_or_key, "AL-")' in al_col, "scr_get_alloy_procedural_color missing AL-* lookup"
    assert "alloy_accent_idx" in gm_c and "tier_crest_idx" in gm_c
    assert "resolve_alloy_visual_spec" in gm_c
    assert "is_player_custom" in gm_c and "is_player_custom" in bm_c
    assert "scr_get_alloy_procedural_color(_dm_aid)" in bm_c, "BattleManager must apply alloy color when PAINT: Alloy Raw"
    assert "scr_draw_animated_mobile_suit(_cur_slot_u," in bm_d, "Deployment Deck should pass full unit struct"
    assert "scr_draw_animated_mobile_suit(_sel_vis," in hq_d, "Hangar Fleet Preview should pass full visual struct"
    assert "scr_draw_animated_mobile_suit(_cal_vis_suit," in hq_d, "Calibration preview should pass full visual struct"
    assert "scr_draw_alloy_and_tier_overlays(_ts," in hq_d, "Trial showcase stages should render alloy/tier overlays"
    assert "is_player_custom: true" in hq_c

    # A-049 checks
    m_fk = re.search(r'var\s+_f_keys\s*=\s*\[([^\]]+)\]', gm_c)
    assert m_fk is not None, "Missing _f_keys in end_turn()"
    for fid in ("faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"):
        assert fid in m_fk.group(1), f"Missing {fid} in end_turn() _f_keys"
    m_tp = re.search(r'var\s+_t_pct_keys\s*=\s*\[([^\]]+)\]', gm_c)
    assert m_tp is not None, "Missing _t_pct_keys in end_turn()"
    for pkey in ("astran_pct", "martian_pct"):
        assert pkey in m_tp.group(1), f"Missing {pkey} in end_turn() _t_pct_keys"
    assert "for (var fk = 0; fk < array_length(_f_keys); fk++)" in gm_c
    m_ar = re.search(r'var\s+_ar_keys\s*=\s*\[([^\]]+)\]', fm_c)
    assert m_ar is not None and "faction_f" in m_ar.group(1), "Missing faction_f in evaluate_arms_race_and_embargoes()"

    print("PASS: A-045 & A-049 GML wiring assertions verified.")


if __name__ == "__main__":
    main()
