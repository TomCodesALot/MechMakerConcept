import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read_text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="latin-1")


def check_latin1_and_balance(rel: str):
    txt = read_text(rel)
    non_ascii = [(i + 1, ord(c)) for i, c in enumerate(txt) if ord(c) > 127]
    assert not non_ascii, f"{rel}: non-ASCII codepoints found: {non_ascii[:5]}"
    in_str = False
    in_line_cmt = False
    in_blk_cmt = False
    esc = False
    braces = 0
    parens = 0
    i = 0
    n = len(txt)
    while i < n:
        ch = txt[i]
        nxt = txt[i + 1] if i + 1 < n else ""
        if in_line_cmt:
            if ch == "\n":
                in_line_cmt = False
        elif in_blk_cmt:
            if ch == "*" and nxt == "/":
                in_blk_cmt = False
                i += 1
        elif in_str:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == '"':
                in_str = False
        else:
            if ch == "/" and nxt == "/":
                in_line_cmt = True
                i += 1
            elif ch == "/" and nxt == "*":
                in_blk_cmt = True
                i += 1
            elif ch == '"':
                in_str = True
            elif ch == "{":
                braces += 1
            elif ch == "}":
                braces -= 1
            elif ch == "(":
                parens += 1
            elif ch == ")":
                parens -= 1
        assert braces >= 0, f"{rel}: negative brace balance at offset {i}"
        assert parens >= 0, f"{rel}: negative paren balance at offset {i}"
        i += 1
    assert braces == 0, f"{rel}: unbalanced braces ({braces})"
    assert parens == 0, f"{rel}: unbalanced parens ({parens})"


def main():
    modified_files = (
        "objects/obj_GameManager/Create_0.gml",
        "scripts/scr_save_system/scr_save_system.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Step_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Step_0.gml",
        "objects/obj_FactionManager/Create_0.gml",
    )
    for rel in modified_files:
        check_latin1_and_balance(rel)

    gm_c = read_text("objects/obj_GameManager/Create_0.gml")
    save_gml = read_text("scripts/scr_save_system/scr_save_system.gml")
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_s = read_text("objects/obj_HQTerminal/Step_0.gml")
    hq_d64 = read_text("objects/obj_HQTerminal/Draw_64.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_s = read_text("objects/obj_BattleManager/Step_0.gml")
    fm_c = read_text("objects/obj_FactionManager/Create_0.gml")

    # --- A-166(1): end_turn() autosaves AFTER espionage & daily_executive_brief, and save/load persists brief ---
    idx_victory = gm_c.index("evaluate_campaign_victory();")
    idx_esp = gm_c.index("obj_NemesisManager.evaluate_corporate_espionage_turn();")
    idx_brief = gm_c.index("daily_executive_brief = {", idx_esp)
    idx_autosave = gm_c.index('scr_save_game("pmc_autosave.json", true);', idx_victory)
    assert idx_victory < idx_esp < idx_brief < idx_autosave, "A-166: autosave must run after espionage & daily_executive_brief"

    assert "daily_executive_brief: (variable_instance_exists(obj_GameManager, \"daily_executive_brief\")" in save_gml
    assert "if (variable_struct_exists(_gs, \"daily_executive_brief\") && is_struct(_gs.daily_executive_brief))" in save_gml
    assert "obj_GameManager.daily_executive_brief = undefined;" in save_gml
    assert "obj_HQTerminal.show_turn_briefing_modal = false;" in save_gml

    # --- A-166(2): FACTORY ROLLOUT must not match sol_war_front ---
    m_war_cond = re.search(r'else if \(string_pos\("MINING", _bu\)[^\n]+\)', gm_c)
    assert m_war_cond is not None, "A-166: brief war routing condition not found"
    war_line = m_war_cond.group(0)
    assert 'string_pos("ROLLOUT", _bu)' not in war_line, "A-166: bare ROLLOUT still routes FACTORY ROLLOUT to sol_war_front"
    assert 'string_pos("DOCTRINE ROLLOUT", _bu)' in war_line
    assert 'string_pos("FRONTLINE ROLLOUT", _bu)' in war_line

    # --- A-166(3): show_turn_briefing_modal Draw_64 modal guards, click consumption & Step_0 [L] guard ---
    m_brief_draw = re.search(
        r'var _brief_gm_modal = ([^;]+);[\r\n]+if \(show_turn_briefing_modal([^\n]+)\)',
        hq_d64,
    )
    assert m_brief_draw is not None, "A-166: Draw_64 show_turn_briefing_modal block not found"
    gm_blk = m_brief_draw.group(1)
    hq_blk = m_brief_draw.group(2)
    for tok in (
        "pending_poaching_offer",
        "pending_foundry_audit",
        "active_event_popup",
        "pending_raid",
        "pending_sector_defense",
        "pending_ultimatum",
        "pending_crisis_modal",
        "pending_sol_peace_conference",
    ):
        assert tok in gm_blk, f"A-166: _brief_gm_modal missing {tok}"
    for tok in (
        "!field_guide_open",
        "!war_ledger_open",
        'active_tutorial_modal == ""',
        "!trial_showcase.active",
        "!forge_lineage_intro_modal",
        "!is_struct(alloy_spec_modal)",
        "!salvager_intro_active",
        "!patron_summons_modal",
        'audience_faction_id == ""',
        "!_brief_gm_modal",
    ):
        assert tok in hq_blk, f"A-166: Draw_64 brief guard missing {tok}"
    assert "if (_cl_hov && _raw_click) { _raw_click = false; _click = false; }" in hq_d64
    assert "_raw_click = false;\n        _click = false;" in hq_d64 or "_raw_click = false;\r\n        _click = false;" in hq_d64

    assert "else if (show_turn_briefing_modal && !title_screen_active && !show_settings_modal" in hq_s

    # --- A-166(4): Stack volley duel_mode check, cut-in gating after duel_mode checks, [C] _step_modal_open guard ---
    m_sv = re.search(r"execute_stack_volley = function[\s\S]*?return true;\s*\};", bm_c)
    assert m_sv is not None
    assert "for (var _svi = 0; _svi < array_length(_fp.plan); _svi++)" in m_sv.group(0)
    assert "should_play_srw_duel(_fp.plan[_svi].unit, _def_target, false)" in m_sv.group(0)

    m_sc = re.search(r"start_battle_cinematic = function[\s\S]*?battle_cinematic\.is_twin_attack = _is_twin_exec;", bm_c)
    assert m_sc is not None
    sc_head = m_sc.group(0)
    idx_no_cin = sc_head.index("if (!cinematic_combat_enabled)")
    idx_no_duel = sc_head.index("if (!_should_duel_sc)")
    idx_cutin = sc_head.index("trigger_srw_cutin(_atk, _ci_tag, \"\");")
    assert idx_no_cin < idx_no_duel < idx_cutin, "A-166: trigger_srw_cutin must run after duel_mode early exits"
    assert "_atk_plan_override" in sc_head and "_atk_stack_override" in sc_head

    assert "if (!_step_modal_open && !battle_forecast.active && state != COMBAT_STATE.BATTLE_FORECAST && keyboard_check_pressed(ord(\"C\")))" in bm_s

    # --- A-059: Adopted Mobile Suit stats/sprite stored on _mp and returned in get_incumbent_specs/patrol/trial ---
    m_pitch = re.search(r"pitch_mass_production_replacement = function[\s\S]*?return true;\s*\};", fm_c)
    assert m_pitch is not None
    for tok in (
        "exported_sprite_asset",
        "replacement_sprite_asset",
        "exported_armor",
        "replacement_armor",
        "exported_power",
        "replacement_power",
        "exported_speed",
        "replacement_speed",
        "exported_combat_rating",
        "replacement_combat_rating",
        "replacement_chassis_id",
    ):
        assert tok in m_pitch.group(0), f"A-059: pitch_mass_production_replacement missing {tok}"

    m_award = re.search(r"award_procurement_contract = function[\s\S]*?return true;\s*\};", fm_c)
    assert m_award is not None
    for tok in (
        "_mp.sprite_asset =",
        "_mp.replacement_sprite_asset =",
        "_mp.replacement_armor =",
        "_mp.replacement_power =",
        "_mp.replacement_speed =",
        "_mp.replacement_combat_rating =",
        "_mp.replacement_chassis_id =",
    ):
        assert tok in m_award.group(0), f"A-059: award_procurement_contract missing {tok}"

    m_inc = re.search(r"get_incumbent_specs = function[\s\S]*?// Dynamically query mass_production_contracts", fm_c)
    assert m_inc is not None
    assert "replacement_armor" in m_inc.group(0) and "replacement_sprite_asset" in m_inc.group(0)

    m_pat = re.search(r"get_faction_patrol_squad = function[\s\S]*?return _squad;\s*\};", fm_c)
    assert m_pat is not None
    assert "exported_sprite_asset" in m_pat.group(0) and "replacement_sprite_asset" in m_pat.group(0)

    assert "_mpc.replacement_sprite_asset = _ts_src.mech_spr;" in hq_c
    assert 'variable_struct_get(_cur_mpc, "replacement_sprite_asset")' in hq_c

    print("[PASS] A-166 & A-059 regression checks verified (100% PASS).")


if __name__ == "__main__":
    main()
