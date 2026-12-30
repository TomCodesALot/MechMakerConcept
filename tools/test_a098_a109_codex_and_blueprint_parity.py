#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-098 and A-109:
  - A-098:
      1) HQTerminal/Create_0.gml defines crucible_is_known_codex_batch() covering
         discovered_master_alloys and scr_alloy_codex_get_all().
      2) crucible_load_mat(_mat_id, _from_codex = false) exempts Codex/known
         batches from 7/8-ore volatility spikes and caps 7-ore manual load <= 85%.
      3) crucible_load_codex_recipe() passes _from_codex = true and resets
         volatility_meter = 0.0; crucible_execute_synthesis() exempts known
         Codex batches from 8/8 criticality breach and requires unvented
         instability (volatility_meter >= 65.0) for experimental 8/8 breach.
  - A-109:
      1) mass_produce_certified_blueprint() populates alloy_color,
         alloy_accent_idx, tier_crest_idx, weapon_overlay_primary,
         weapon_overlay_secondary, is_player_custom: true, built_turn, and calls
         ensure_suit_visual_fields(_copy_mech, false).
      2) apply_ng_plus_legacy() populates part_composition, lineage_idx,
         chassis_id, alloy_color, is_player_custom: true, is_starter_frame: false,
         exclusive_faction_id, exclusivity_turns_left, built_turn, and modular
         bonuses on _anc_mech (and built_turn/lineage_idx/chassis_id on _anc_bp).
      3) commission_unified_prototype() populates built_turn: current_turn on
         both _new_mech and _bp_entry.
      4) scr_resolve_quality_crest_index("ANCESTRAL") maps to crest frame 3,
         and HQTerminal/Draw_64.gml Certified Blueprint cards stay >= 0.72 scale
         without cramming "[LOCKED: ...]" onto _bt1.
"""
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_pure_latin1_and_balance(rel_path):
    txt = read_text(rel_path)
    bad_l1 = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad_l1, f"{rel_path} contains non-Latin-1 char U+{bad_l1[0][1]:04X}"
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
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_GameManager/Create_0.gml",
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
    ]
    for path in gml_files:
        check_pure_latin1_and_balance(path)

    hq_c = read_text(gml_files[0])
    hq_d = read_text(gml_files[1])
    gm_c = read_text(gml_files[2])
    anim = read_text(gml_files[3])

    # A-098 checks
    assert "crucible_is_known_codex_batch = function()" in hq_c
    m_known = re.search(r"crucible_is_known_codex_batch = function\(\).*?\n\};", hq_c, re.S)
    assert m_known is not None
    known_blk = m_known.group(0)
    assert "discovered_master_alloys" in known_blk
    assert "scr_alloy_codex_get_all()" in known_blk

    m_load_mat = re.search(r"crucible_load_mat = function\(_mat_id, _from_codex = false\).*?\n\};", hq_c, re.S)
    assert m_load_mat is not None, "crucible_load_mat must accept _from_codex = false"
    load_mat_blk = m_load_mat.group(0)
    assert "crucible_is_known_codex_batch()" in load_mat_blk
    assert "min(85.0, volatility_meter + 12.0)" in load_mat_blk

    m_codex_load = re.search(r"crucible_load_codex_recipe = function\(_entry\).*?\n\};", hq_c, re.S)
    assert m_codex_load is not None
    codex_load_blk = m_codex_load.group(0)
    assert "crucible_load_mat(_lkey, true);" in codex_load_blk
    assert "volatility_meter = 0.0;" in codex_load_blk

    m_syn = re.search(r"crucible_execute_synthesis = function\(\).*?^crucible_start_quench_cook = function\(\)", hq_c, re.S | re.M)
    assert m_syn is not None
    syn_blk = m_syn.group(0)
    assert "var _is_known_safe = crucible_is_known_codex_batch();" in syn_blk
    assert "!_is_known_safe" in syn_blk and "volatility_meter >= 65.0" in syn_blk

    # A-109 checks
    m_crest = re.search(r"function scr_resolve_quality_crest_index\(_grade\).*?\n\}", anim, re.S)
    assert m_crest is not None
    assert '"ANCESTRAL"' in m_crest.group(0), "ANCESTRAL grade must resolve to a valid tier crest"

    m_comm = re.search(r"commission_unified_prototype = function\(.*?\n\};", gm_c, re.S)
    assert m_comm is not None
    assert m_comm.group(0).count("built_turn: current_turn") >= 2, (
        "commission_unified_prototype must populate built_turn on _new_mech and _bp_entry"
    )

    m_mp = re.search(r"mass_produce_certified_blueprint = function\(_bp_idx\).*?\n\};", gm_c, re.S)
    assert m_mp is not None
    mp_blk = m_mp.group(0)
    for req in (
        "built_turn: current_turn",
        "alloy_color:",
        "alloy_accent_idx:",
        "tier_crest_idx:",
        "weapon_overlay_primary:",
        "weapon_overlay_secondary:",
        "is_player_custom: true",
        "ensure_suit_visual_fields(_copy_mech, false);",
    ):
        assert req in mp_blk, f"mass_produce_certified_blueprint missing {req}"

    m_ng = re.search(r"apply_ng_plus_legacy = function\(\).*?\n\};", gm_c, re.S)
    assert m_ng is not None
    ng_blk = m_ng.group(0)
    for req in (
        "built_turn: current_turn",
        "lineage_idx: _anc_lineage",
        "chassis_id: _anc_chassis",
        "alloy_color: _anc_alloy_col",
        "is_player_custom: true",
        "is_starter_frame: false",
        "exclusive_faction_id:",
        "exclusivity_turns_left:",
        "part_composition: _anc_parts",
        "ensure_suit_visual_fields(_anc_bp, true);",
        "ensure_suit_visual_fields(_anc_mech, false);",
    ):
        assert req in ng_blk, f"apply_ng_plus_legacy missing {req}"

    bp_idx = hq_d.index("CERTIFIED BLUEPRINTS (CLICK CARD TO PREVIEW):")
    bp_end = hq_d.index("mass_produce_certified_blueprint(bi)", bp_idx)
    bp_blk = hq_d[bp_idx:bp_end]
    assert 'var _bt2_sc = min(0.72,' in bp_blk
    assert 'var _bt3_sc = min(0.72,' in bp_blk
    assert 'min(0.64,' not in bp_blk
    assert 'var _bt1 = _cb.name + " [" + _cb.grade + "] [DAY " + string(_cb_day) + "]";' in bp_blk

    print("[PASS] A-098 & A-109 Codex safety, blueprint parity, and scale checks passed!")


if __name__ == "__main__":
    main()
