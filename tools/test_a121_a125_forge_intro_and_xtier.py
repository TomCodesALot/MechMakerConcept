"""Regression checks for A-121 (True Zero-Mech Forge Intro & X-TIER Alloy) and A-125 (Commander Questionnaire Removal)."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def main() -> None:
    gm_c = read("objects/obj_GameManager/Create_0.gml")
    hq_c = read("objects/obj_HQTerminal/Create_0.gml")
    hq_s = read("objects/obj_HQTerminal/Step_0.gml")
    hq_d = read("objects/obj_HQTerminal/Draw_64.gml")
    bm_c = read("objects/obj_BattleManager/Create_0.gml")
    bm_d = read("objects/obj_BattleManager/Draw_64.gml")
    dbg_d = read("objects/obj_DebugManager/Draw_64.gml")
    save_sys = read("scripts/scr_save_system/scr_save_system.gml")
    vn = read("scripts/scr_vn_engine/scr_vn_engine.gml")
    col_s = read("scripts/scr_alloy_color_synthesis/scr_alloy_color_synthesis.gml")
    draw_s = read("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml")

    # 1. A-125: Legacy Commander questionnaire completely removed from active files
    for fname, src in [
        ("objects/obj_HQTerminal/Create_0.gml", hq_c),
        ("objects/obj_HQTerminal/Step_0.gml", hq_s),
        ("objects/obj_HQTerminal/Draw_64.gml", hq_d),
        ("objects/obj_DebugManager/Draw_64.gml", dbg_d),
        ("scripts/scr_vn_engine/scr_vn_engine.gml", vn),
    ]:
        assert "show_commander_modal" not in src, f"A-125 regression: show_commander_modal still present in {fname}"
    assert "INTERACTIVE SITUATION BRIEFING & COMMANDER PROFILE SETUP MODAL" not in hq_d
    assert "APPOINT COMMANDER DOSSIER" not in hq_d

    # 2. A-121 Part 1: Zero-Mech Start, Starting Stock, and Forge-first Entry
    assert "boarding_defense_pending = false;" in gm_c
    m_raw = re.search(r"raw_materials:\s*\{[^}]+\}", gm_c)
    assert m_raw is not None
    raw_blk = m_raw.group(0)
    for tok in ["mat_tungsten: 8", "mat_silica_carb: 6", "mat_syn_flux: 3", "mat_tritium: 3"]:
        assert tok in raw_blk, f"Expected starting material stock '{tok}' in obj_GameManager"

    m_new = re.search(r'if \(_tb\.id == "NEW"\).*?(?=else if \(_tb\.id == "CONTINUE"\))', hq_d, re.S)
    assert m_new is not None
    new_blk = m_new.group(0)
    assert "deployable_mechs = [];" in new_blk
    assert "selected_sortie_indices = [];" in new_blk
    assert "obj_GameManager.tutorial_step = 2;" in new_blk
    assert "active_tab = 0;" in new_blk and "rd_subtab = 0;" in new_blk and "crucible_subview = 0;" in new_blk

    assert "forge_lineage_intro_modal = false;" in hq_c
    assert "legacy_xtier_hint_seen = false;" in hq_c
    assert "HEPHAESTUS OS // 50-YEAR AUTOMATED HULL DESIGN ARCHIVE" in hq_d
    assert "AEGIS VISOR" in hq_d and "COLOSSUS FORGE" in hq_d and "STRATOS VECTOR" in hq_d
    assert "3800-3950 C" in hq_d and "4200-4450 PSI" in hq_d and "legacy_xtier_hint_seen" in hq_d

    # 3. A-121 Part 2: Strict X-TIER 1.50x Alloy, Crucible Fine Controls, Spec Modal Preservation
    assert "alloy_hephaestus_apex" in gm_c
    assert 'alloy_hephaestus_apex:    { name: "Hephaestus Genesis-X"' in gm_c
    assert "if (_aid == \"alloy_hephaestus_apex\") return ((variable_struct_get(inventory.alloys, _alloy_id) ?? 0) > 0);" in gm_c or \
           'if (_alloy_id == "alloy_hephaestus_apex") return ((variable_struct_get(inventory.alloys, _alloy_id) ?? 0) > 0);' in gm_c
    assert "1.50" in gm_c and '_grade == "X"' in gm_c and '_grade = "X"' in gm_c
    assert 'case "alloy_hephaestus_apex":' in col_s
    assert 'case "alloy_hephaestus_apex":' in draw_s

    assert "+100" in hq_d and "-100" in hq_d and "+200" in hq_d and "-200" in hq_d
    assert "crucible_temp_c >= 3800.0 && crucible_temp_c <= 3950.0" in hq_c
    assert "crucible_pressure_psi >= 4200.0 && crucible_pressure_psi <= 4450.0" in hq_c
    syn_m = re.search(r"crucible_execute_synthesis = function\(\).*?^crucible_start_quench_cook = function\(\)", hq_c, re.S | re.M)
    assert syn_m is not None
    syn_blk = syn_m.group(0)
    assert "alloy_spec_modal =" in syn_blk and "active_tab = 1" not in syn_blk
    assert '50-YEAR APEX X-TIER BREAKTHROUGH (1.50x)!' in hq_d

    # 4. A-121 Part 3: Flagship Build -> Slot 1 Commander -> Boarding Defense -> Retreat Lock -> Skip Guide Fallback
    assert "is_commander_flagship" in gm_c and "COMMANDER FLAGSHIP - NO TRIALS" in hq_d
    assert "boarding_defense_pending" in save_sys
    assert "is_boarding_defense" in bm_c and "is_prologue" in bm_c
    assert "[SHIP: NO RETREAT]" in bm_d
    assert "ensure_empty_hangar_starter = function()" in gm_c
    assert "skip_tutorial = function(_grant_starter = false)" in gm_c

    # Verify pure Latin-1 across edited GML files (excluding untouched DebugManager strings)
    for p_rel in [
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Step_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
        "scripts/scr_save_system/scr_save_system.gml",
        "scripts/scr_vn_engine/scr_vn_engine.gml",
        "scripts/scr_alloy_color_synthesis/scr_alloy_color_synthesis.gml",
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
    ]:
        txt = read(p_rel)
        bad = [c for c in txt if ord(c) > 255]
        assert not bad, f"Non-Latin1 chars in {p_rel}: {bad[:5]}"

    print("[PASS] A-121 & A-125 regression checks + pure ASCII/Latin-1 verification passed!")


if __name__ == "__main__":
    main()
