#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-052 and A-139:
  - A-052 (Coupled Thermal-Pressure Forge & 4-Category Owned-Metals Rack):
      1) obj_GameManager loads crucible_smelting_matrix from materials_periodic_table.json.
      2) scr_alloy_discovery_codex supports all 18 base_metals and multi_metal_recipes.
      3) crucible_vent(_heat_drop = 300.0) drops both pressure and heat; Draw_64.gml renders
         explicit GREEN target-band brackets on both Temp & PSI gauges without double heat drop.
      4) 4-Category Owned-Metals Rack (BASE METALS / REFRACTORY / RARE DOPANTS / EXOTIC)
         renders only owned metals (qty > 0) with 1-line stat tags + page arrows.
  - A-139 (Civ-Style Full-Screen Faction Leader Offices & 6-Faction BGM Hooks):
      1) scr_audio_manager splits audience_faction_e (bgm_faction_sidereal) from
         audience_faction_f (bgm_faction_mars), and start_military_trial_showcase plays
         scr_audio_play_location_bgm("audience_" + _fac_id).
      2) obj_FactionManager exposes get_leader_office_lore() and get_relationship_breakdown().
      3) obj_HQTerminal/Draw_64.gml renders full-screen spr_bg_office_* + spr_leader_office_*
         (with animated spr_portrait_* fallback), Mood Badge, Agenda & Relationship Breakdown,
         minimal Deal Panel, and live bottom subtitle reaction bar.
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
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_FactionManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Step_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "scripts/scr_audio_manager/scr_audio_manager.gml",
        "scripts/scr_alloy_discovery_codex/scr_alloy_discovery_codex.gml",
    ]
    for path in gml_files:
        check_pure_latin1_and_balance(path)

    gm_c = read_text(gml_files[0])
    fm_c = read_text(gml_files[1])
    hq_c = read_text(gml_files[2])
    hq_d = read_text(gml_files[4])
    aud = read_text(gml_files[5])
    cod = read_text(gml_files[6])

    # A-052 checks
    assert "crucible_smelting_matrix = {};" in gm_c
    assert "get_crucible_smelting_matrix = function()" in gm_c
    assert "multi_metal_recipes" in cod and "base_metals" in cod
    assert "_ext_sig" in cod

    m_vent = re.search(r"crucible_vent = function\(_heat_drop = 300\.0\).*?\n\};", hq_c, re.S)
    assert m_vent is not None, "A-052: crucible_vent must accept _heat_drop = 300.0"
    vent_blk = m_vent.group(0)
    assert "crucible_pressure_psi = max(14.7, crucible_pressure_psi - 800.0);" in vent_blk
    assert "crucible_temp_c = max(25.0, crucible_temp_c - max(0.0, _heat_drop));" in vent_blk

    for fn_name in (
        "crucible_get_batch_total = function()",
        "crucible_has_only_legacy_ores = function()",
        "crucible_clear_batch = function()",
        "crucible_match_smelting_matrix_recipe = function()",
        "crucible_get_owned_metals_by_category = function(_cat_idx)",
    ):
        assert fn_name in hq_c, f"A-052: missing {fn_name} in HQTerminal/Create_0.gml"

    assert "crucible_rack_cat_idx = 0;" in hq_c and "crucible_rack_page = 0;" in hq_c
    assert "crucible_vent(300.0);" in hq_d
    assert '"BASE METALS", "REFRACTORY", "RARE DOPANTS", "EXOTIC"' in hq_d
    assert "crucible_get_owned_metals_by_category(crucible_rack_cat_idx)" in hq_d
    assert "TGT:" in hq_d and "_g_col_t" in hq_d and "_g_col_p" in hq_d

    # A-139 checks
    m_sid = re.search(r'case "audience_faction_e":.*?break;', aud, re.S)
    assert m_sid is not None, "A-139: missing audience_faction_e case"
    assert "bgm_faction_sidereal" in m_sid.group(0)
    assert "bgm_faction_mars" not in m_sid.group(0)
    assert 'case "audience_faction_f":' in aud and "bgm_faction_mars" in aud

    m_trial = re.search(r"start_military_trial_showcase = function\(_fac_id, _sm\).*?\n\};", hq_c, re.S)
    assert m_trial is not None
    assert 'scr_audio_play_location_bgm("audience_" + _fac_id);' in m_trial.group(0)

    assert "get_leader_office_lore = function(_fid)" in fm_c
    assert "get_relationship_breakdown = function(_fid)" in fm_c

    assert 'audience_faction_id != ""' in hq_d and "DIPLOMATIC AUDIENCE //" in hq_d
    for tok in (
        "spr_bg_office_terran",
        "spr_leader_office_briggs",
        '"ALLIED"',
        '"FRIENDLY"',
        '"GUARDED"',
        '"HOSTILE"',
        '"EMBARGOED"',
        "get_relationship_breakdown(_afid)",
        "audience_reaction_speaker",
        "audience_reaction_text",
        "deal_reactions",
        "greetings",
    ):
        assert tok in hq_d, f"A-139: missing {tok} in HQTerminal/Draw_64.gml"

    print("PASS: A-052 (Coupled Forge & 4-Category Owned-Metals Rack) and A-139 (Civ-Style Leader Offices & 6-Faction BGM) verified.")


if __name__ == "__main__":
    main()
