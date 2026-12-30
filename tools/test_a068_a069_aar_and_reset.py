#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-068 and A-069:
  - A-068 (AAR Single XP/Fatigue on Deployed Pilots & AUTO_SIM Turn-End Parity):
      1) Removes pre-prune +25 bench-pilot fatigue from 5a-ii and applies sortie
         fatigue once per deployed pilot post-prune in obj_BattleManager/Create_0.gml.
      2) Removes duplicate +55 XP / +15 fatigue from ATTACK_EXECUTION in
         obj_BattleManager/Step_0.gml while keeping unified VICTORY_AAR Ghost of
         Phobos trauma checks across all victory paths.
      3) Awards mission XP/sorties/defeat ICU strictly to actual deployed units[]
         pilots once per battle (guarded by aar_rewards_applied) in Draw_64.gml.
      4) AUTO_SIM turn rollover invokes check_combat_resolution(),
         process_flagship_siege_turn_step(), and advance_combat_turn_timers(true).
  - A-069 (Full Campaign Reset across NemesisManager, GameManager & HQTerminal):
      1) obj_NemesisManager/Create_0.gml defines reset_campaign_state() clearing
         characters_map, named_rivals, active_nemeses, prisoner_list, executed_list,
         and re-ingesting pristine characters_roster.json.
      2) obj_GameManager/Create_0.gml reset_campaign_state() calls
         obj_NemesisManager.reset_campaign_state() and obj_HQTerminal.reset_hq_ui_state().
      3) obj_HQTerminal/Create_0.gml reset_hq_ui_state() resets squad_slot_roles,
         crucible_batch, hangar_fleet_selected_idx, selected_roster_pilot_idx,
         academy_pair_target_idx, pending_unified_prototype, build_mg_stage,
         pmc_callsign_edit_active, alloy_rename_active, mech_name_edit_active,
         and stronghold_defeat_acknowledged, and is invoked from Title [NEW],
         Settings [RETURN TO TITLE SCREEN], and boot continue [NEW CAMPAIGN].
"""
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_latin1_and_balance(rel_path):
    txt = read_text(rel_path)
    bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad, f"{rel_path} contains non-Latin-1 char U+{bad[0][1]:04X} at index {bad[0][0]}"
    stack = []
    pairs = {"{": "}", "(": ")", "[": "]"}
    closing = {v: k for k, v in pairs.items()}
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
        if ch in pairs:
            stack.append(ch)
        elif ch in closing:
            assert stack and stack[-1] == closing[ch], f"{rel_path} unbalanced delimiter '{ch}' at {i}"
            stack.pop()
        i += 1
    assert not stack, f"{rel_path} unclosed delimiters: {stack}"


def slice_between(text, start_anchor, end_anchor):
    s = text.find(start_anchor)
    assert s != -1, f"Missing start anchor: {start_anchor}"
    e = text.find(end_anchor, s + len(start_anchor))
    assert e != -1, f"Missing end anchor: {end_anchor}"
    return text[s:e]


def main():
    modified_gmls = [
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Step_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
        "objects/obj_NemesisManager/Create_0.gml",
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for gml in modified_gmls:
        check_latin1_and_balance(gml)

    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_s = read_text("objects/obj_BattleManager/Step_0.gml")
    bm_d = read_text("objects/obj_BattleManager/Draw_64.gml")
    nm_c = read_text("objects/obj_NemesisManager/Create_0.gml")
    gm_c = read_text("objects/obj_GameManager/Create_0.gml")
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # A-068 assertions
    assert "victory_trauma_checked = false;" in bm_c
    assert "aar_rewards_applied = false;" in bm_c
    assert "advance_combat_turn_timers = function(_tick_all_ace = false)" in bm_c

    sec_5a_ii = slice_between(bm_c, "// 5a-ii. Pilot Roster Integration", "// 5a. Dynamic Mass-Production")
    assert "25)" not in sec_5a_ii, "A-068/A-071: 5a-ii must NOT add +25 fatigue pre-prune"

    post_prune = slice_between(bm_c, "// Ensure every deployed allied unit", "// Ensure every unit has SRW Pilot Will")
    assert "_fatigued_uids" in post_prune and "25 - _fat_red_5c" in post_prune

    atk_exec = slice_between(bm_s, "case COMBAT_STATE.ATTACK_EXECUTION:", "case COMBAT_STATE.AI_PHASE:")
    assert "scr_pilot_award_xp" not in atk_exec, "A-068: ATTACK_EXECUTION must not double-award +55 XP"
    assert "15 - _fat_red" not in atk_exec, "A-068: ATTACK_EXECUTION must not double-add +15 fatigue"
    assert "victory_trauma_checked" in bm_s and 'mutate_pilot_trait(p, "Ghost of Phobos")' in bm_s

    auto_sim = slice_between(bm_s, "case COMBAT_STATE.AUTO_SIM:", "// Unified Victory Trauma Check")
    assert "check_combat_resolution()" in auto_sim and "process_flagship_siege_turn_step()" in auto_sim
    assert "advance_combat_turn_timers(true)" in auto_sim

    aar_exit = slice_between(bm_d, "if (_p_hov && _aar_click && !aar_rewards_applied)", "// Pillar 3 + Permadeath:")
    assert "aar_rewards_applied = true;" in aar_exit
    assert "_awarded_p_indices" in aar_exit and "pilot_add_xp(_xp_pid, _xp_reward)" in aar_exit
    assert "_plt_fat_inc" not in aar_exit, "A-068: AAR exit must not re-add +25 sortie fatigue"
    assert "_dep_applied < 4" not in aar_exit, "A-068: AAR exit must not loop blind roster_pilots[0..3]"

    # A-069 assertions
    assert nm_c.count("reset_campaign_state = function()") == 1
    nm_reset = slice_between(nm_c, "reset_campaign_state = function()", "reset_campaign_state();")
    for tok in ["characters_map", "named_rivals", "active_nemeses", "prisoner_list", "executed_list", "scr_campaign_seed_allegiance_roll", "scr_nemesis_init_named_rivals"]:
        assert tok in nm_reset, f"A-069: obj_NemesisManager.reset_campaign_state() missing {tok}"

    gm_reset = slice_between(gm_c, "reset_campaign_state = function()", "report_art_bug = function(")
    assert "obj_NemesisManager.reset_campaign_state()" in gm_reset
    assert "obj_HQTerminal.reset_hq_ui_state()" in gm_reset

    assert hq_c.count("reset_hq_ui_state = function()") == 1, "reset_hq_ui_state must be defined exactly once"
    hq_reset = hq_c[hq_c.find("reset_hq_ui_state = function()"):]
    for field in [
        "squad_slot_roles",
        "crucible_batch",
        "hangar_fleet_selected_idx",
        "selected_roster_pilot_idx",
        "academy_pair_target_idx",
        "pending_unified_prototype",
        "build_mg_stage",
        "pmc_callsign_edit_active",
        "alloy_rename_active",
        "mech_name_edit_active",
        "stronghold_defeat_acknowledged",
        "trial_showcase.active = false",
    ]:
        assert field in hq_reset, f"A-069: reset_hq_ui_state() missing {field}"

    assert hq_d.count("reset_hq_ui_state()") >= 3, "A-069: Title [NEW], Return to Title, and Boot Continue [NEW] must invoke reset_hq_ui_state()"

    print("PASS: A-068 & A-069 AAR unification, AUTO_SIM turn-end, and full campaign reset verified.")


if __name__ == "__main__":
    main()
