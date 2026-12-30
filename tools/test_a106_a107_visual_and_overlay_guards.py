#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-106 and A-107:
  - A-106:
      1) scr_draw_alloy_and_tier_overlays() in scr_draw_animated_mobile_suit.gml
         guards alloy_accent_idx and tier_crest_idx with is_numeric(...) before
         clamp() / numeric comparison.
      2) obj_HQTerminal/Draw_64.gml certified_blueprints copy loop resolves
         non-numeric / undefined alloy_accent_idx and tier_crest_idx via
         scr_resolve_alloy_accent_index() / scr_resolve_quality_crest_index().
      3) obj_GameManager/Create_0.gml apply_ng_plus_legacy() populates
         alloy_accent_idx, tier_crest_idx, weapon_overlay_primary, and
         weapon_overlay_secondary on _anc_bp and _anc_mech, and defines
         ensure_suit_visual_fields().
      4) scripts/scr_save_system/scr_save_system.gml normalizes visual fields
         on deployable_mechs and certified_blueprints during scr_load_game().
  - A-107:
      1) scr_draw_animated_mobile_suit.gml includes "attack_ace" and "_attack_ace"
         in _has_bespoke_pose_spr so Pass 1 & Pass 3 skip idle weapon/shield
         stamps when an _attack_ace / signature strip is active.
      2) scr_draw_animated_mobile_suit.gml "attack_ace" branch checks
         scr_ms_resolve_pmc_sprite_base() before falling back to melee/fire.
      3) obj_BattleManager/Create_0.gml get_unit_sprite() -> _resolve_action_spr()
         strips and resolves _attack_ace, _entry_flight, and _entry_charge
         with PMC lineage alias fallback.
"""
import os
import re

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
        "scripts/scr_save_system/scr_save_system.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for gf in gml_files:
        check_pure_ascii_and_balance(gf)

    anim = read_text("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml")
    save = read_text("scripts/scr_save_system/scr_save_system.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    gm_c = read_text("objects/obj_GameManager/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # A-106 checks
    m_ov = re.search(
        r"function scr_draw_alloy_and_tier_overlays\(.*?\n\}",
        anim,
        re.S,
    )
    assert m_ov is not None, "Missing scr_draw_alloy_and_tier_overlays"
    ov_blk = m_ov.group(0)
    assert 'is_numeric(_acc_raw)' in ov_blk or 'is_numeric(_suit_data[$ "alloy_accent_idx"])' in ov_blk, (
        "scr_draw_alloy_and_tier_overlays must guard alloy_accent_idx with is_numeric()"
    )
    assert 'is_numeric(_cr_raw)' in ov_blk or 'is_numeric(_suit_data[$ "tier_crest_idx"])' in ov_blk, (
        "scr_draw_alloy_and_tier_overlays must guard tier_crest_idx with is_numeric()"
    )
    assert "is_numeric(_cr_idx) && _cr_idx >= 0" in ov_blk, (
        "scr_draw_alloy_and_tier_overlays must guard _cr_idx >= 0 with is_numeric()"
    )

    m_cert = re.search(
        r"for \(var cbi = 0; cbi < array_length\(_gm\.certified_blueprints\); cbi\+\+\).*?array_push\(_mechs, \{.*?\}\);",
        hq_d,
        re.S,
    )
    assert m_cert is not None, "Missing certified_blueprints copy loop in Draw_64.gml"
    cert_blk = m_cert.group(0)
    assert "scr_resolve_alloy_accent_index(" in cert_blk, (
        "Draw_64.gml certified_blueprints copy must resolve fallback alloy_accent_idx"
    )
    assert "scr_resolve_quality_crest_index(" in cert_blk, (
        "Draw_64.gml certified_blueprints copy must resolve fallback tier_crest_idx"
    )
    assert 'alloy_accent_idx: variable_struct_get(_cb, "alloy_accent_idx")' not in cert_blk, (
        "Draw_64.gml must not copy raw undefined alloy_accent_idx onto _mechs"
    )

    assert "ensure_suit_visual_fields = function(" in gm_c, (
        "obj_GameManager/Create_0.gml missing ensure_suit_visual_fields()"
    )
    m_ng = re.search(
        r"apply_ng_plus_legacy = function\(\).*?\n\};",
        gm_c,
        re.S,
    )
    assert m_ng is not None, "Missing apply_ng_plus_legacy"
    ng_blk = m_ng.group(0)
    assert "resolve_alloy_visual_spec(" in ng_blk, (
        "apply_ng_plus_legacy() must populate visual spec fields on _anc_bp/_anc_mech"
    )
    for fld in ("alloy_accent_idx:", "tier_crest_idx:", "weapon_overlay_primary:", "weapon_overlay_secondary:"):
        assert ng_blk.count(fld) >= 2, f"apply_ng_plus_legacy() must populate {fld} on both _anc_bp and _anc_mech"

    assert save.count("ensure_suit_visual_fields") >= 2, (
        "scr_save_system.gml must normalize visual fields for deployable_mechs and certified_blueprints"
    )

    # A-107 checks
    m_pose = re.search(r"var _has_bespoke_pose_spr = .*?;", anim)
    assert m_pose is not None, "Missing _has_bespoke_pose_spr in scr_draw_animated_mobile_suit.gml"
    pose_line = m_pose.group(0)
    assert '"attack_ace"' in pose_line and '"_attack_ace"' in pose_line, (
        "_has_bespoke_pose_spr must include attack_ace and _attack_ace"
    )

    m_ace = re.search(
        r'if \(_state == "attack_ace" \|\| _state == "_attack_ace"\).*?// Firing actions',
        anim,
        re.S,
    )
    assert m_ace is not None, "Missing attack_ace block in scr_draw_animated_mobile_suit.gml"
    ace_blk = m_ace.group(0)
    assert "scr_ms_resolve_pmc_sprite_base(" in ace_blk, (
        "attack_ace branch must resolve PMC lineage aliases via scr_ms_resolve_pmc_sprite_base()"
    )
    assert ace_blk.index("scr_ms_resolve_pmc_sprite_base(") < ace_blk.index("_ace_chain"), (
        "PMC lineage _attack_ace alias resolution must run before melee/fire fallback chain"
    )

    m_gus = re.search(r"get_unit_sprite = function\(.*?\n\};", bm_c, re.S)
    assert m_gus is not None, "Missing get_unit_sprite in obj_BattleManager/Create_0.gml"
    gus_blk = m_gus.group(0)
    for tok in ('"_attack_ace"', '"_entry_flight"', '"_entry_charge"', "scr_ms_resolve_pmc_sprite_base("):
        assert tok in gus_blk, f"get_unit_sprite() missing {tok}"

    print("PASS: A-106 & A-107 visual overlay guards, NG+/legacy normalization, and attack_ace/entry resolution verified.")


if __name__ == "__main__":
    main()
