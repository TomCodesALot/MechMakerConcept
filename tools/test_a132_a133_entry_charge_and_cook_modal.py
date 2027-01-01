#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-132 and A-133:
  - A-132 (EARLY_GROUND melee dash & travel pan entry_charge + Ace counterattack):
      1) draw_battle_cinematic_stage() in obj_BattleManager/Create_0.gml resolves
         _atk_entry_st, _def_entry_st, and _tw_entry_st from atk_entry_mode /
         def_entry_mode / twin_entry_mode instead of hardcoding "entry_flight"
         in CUT_ATK melee windup/afterimages, CUT_PAN, CUT_CTR_PAN, CUT_DEF,
         CUT_CTR_ATK, and CUT_CTR_DEF.
      2) Cyan/amber flight vernier triangle cones in CUT_ATK melee dash,
         CUT_PAN, and CUT_CTR_PAN are gated strictly on "ADVANCED_FLIGHT".
      3) Counter-attacker _def checks Ace flags (_def_is_ace_c / _def_c_ace)
         for "attack_ace" in both CUT_CTR_ATK windup and CUT_CTR_DEF lunge.
  - A-133 ([COOK xN] alloy_spec_modal deferral & quench Step_0 overlay guard):
      1) obj_HQTerminal/Create_0.gml declares pending_alloy_spec_modal, resets it
         in reset_hq_ui_state(), defers alloy_spec_modal into
         queue_pending_alloy_spec_modal() inside crucible_execute_synthesis()
         when crucible_repeat_queue > 0, and promotes pending_alloy_spec_modal
         once crucible_repeat_queue <= 0 && !quench_active in
         crucible_resolve_quench() (clearing on synthesis failure).
      2) obj_HQTerminal/Step_0.gml guards `if (quench_active)` with
         `!_step_quench_blocked` (covering alloy_spec_modal, forge_lineage_intro_modal,
         salvager_intro_active, title_screen_active, show_settings_modal,
         save_modal_mode, scr_vn_is_active(), war_ledger_open, field_guide_open,
         pending_raid, pending_sector_defense) and clears pending_alloy_spec_modal
         on [ESC] quench cancel.
"""
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_pure_latin1_and_balance(rel_path):
    txt = read_text(rel_path)
    bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad, f"{rel_path} contains non-Latin-1 char U+{bad[0][1]:04X} at index {bad[0][0]}"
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
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Step_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for gf in gml_files:
        check_pure_latin1_and_balance(gf)

    bm_c = read_text(gml_files[0])
    hq_c = read_text(gml_files[1])
    hq_s = read_text(gml_files[2])
    hq_d = read_text(gml_files[3])

    # --- A-132 checks ---
    m_stage = re.search(
        r"draw_battle_cinematic_stage = function\(\).*?\n\};",
        bm_c,
        re.S,
    )
    assert m_stage is not None, "Missing draw_battle_cinematic_stage()"
    stage_blk = m_stage.group(0)

    for req in (
        'var _atk_entry_st = (battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT") ? "entry_flight" : "entry_charge";',
        'var _def_entry_st = (battle_cinematic.def_entry_mode == "ADVANCED_FLIGHT") ? "entry_flight" : "entry_charge";',
        'var _tw_entry_st = (_tw_entry_mode == "ADVANCED_FLIGHT") ? "entry_flight" : "entry_charge";',
        '(_is_melee_shot && _shot_t >= 26) ? _atk_entry_st : battle_cinematic.atk_anim_state',
        '(_is_cnt_melee_d && _shot_t >= 154) ? _def_entry_st : battle_cinematic.def_anim_state',
        '(_shot_t >= 85) ? (battle_cinematic.is_ace_signature ? "attack_ace" : "melee") : _atk_entry_st',
        '(_shot_t >= 194) ? (_def_is_ace_c ? "attack_ace" : "melee") : _def_entry_st',
    ):
        assert req in stage_blk, f"A-132: draw_battle_cinematic_stage() missing '{req}'"

    # Ensure zero raw hardcoded "entry_flight" remain inside scr_draw_animated_mobile_suit(...) calls in stage_blk
    raw_flight_calls = re.findall(
        r'scr_draw_animated_mobile_suit\([^;\n]*"entry_flight"[^;\n]*\)',
        stage_blk,
    )
    assert not raw_flight_calls, (
        f"A-132: raw hardcoded 'entry_flight' in scr_draw_animated_mobile_suit: {raw_flight_calls}"
    )

    # Check vernier cones in CUT_ATK entry, CUT_ATK dash, and CUT_PAN are gated on ADVANCED_FLIGHT
    assert stage_blk.count('battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT"') >= 4, (
        "A-132: CUT_ATK entry, CUT_ATK melee dash, and CUT_PAN vernier cones must gate on ADVANCED_FLIGHT"
    )
    assert "_def_c_ace ? \"attack_ace\" : \"melee\"" in bm_c, (
        "A-132: Phase 4 counterattack windup must also check Ace flags"
    )

    # --- A-133 checks ---
    assert "pending_alloy_spec_modal = undefined;" in hq_c, "A-133: pending_alloy_spec_modal init missing"
    m_rst = re.search(r"reset_hq_ui_state = function\(\).*?\n\};", hq_c, re.S)
    assert m_rst is not None and "pending_alloy_spec_modal = undefined;" in m_rst.group(0), (
        "A-133: reset_hq_ui_state() must clear pending_alloy_spec_modal"
    )

    m_syn = re.search(
        r"crucible_execute_synthesis = function\(\).*?^crucible_start_quench_cook = function\(\)",
        hq_c,
        re.S | re.M,
    )
    assert m_syn is not None
    syn_blk = m_syn.group(0)
    assert syn_blk.count("if (crucible_repeat_queue > 0 || is_struct(pending_alloy_spec_modal))") >= 4, (
        "A-133/A-136: all 4 alloy_spec_modal branches in crucible_execute_synthesis() must defer when crucible_repeat_queue > 0 or pending_alloy_spec_modal exists"
    )
    assert syn_blk.count("queue_pending_alloy_spec_modal(") >= 4, (
        "A-133: all 4 deferred branches must call queue_pending_alloy_spec_modal()"
    )

    m_res = re.search(
        r"crucible_resolve_quench = function\(\).*?^weld_start_calibration = function\(",
        hq_c,
        re.S | re.M,
    )
    assert m_res is not None
    res_blk = m_res.group(0)
    assert "if (crucible_repeat_queue <= 0 && !quench_active && !is_struct(alloy_spec_modal)" in res_blk, (
        "A-133: crucible_resolve_quench() must promote pending_alloy_spec_modal once repeat queue completes"
    )

    m_qb = re.search(
        r"var _step_quench_blocked = \(.*?\);\s*if \(!_step_quench_blocked\)\s*\{\s*if \(quench_active\)",
        hq_s,
        re.S,
    )
    assert m_qb is not None, "A-133: Step_0.gml must guard `if (quench_active)` behind `!_step_quench_blocked`"
    qb_blk = m_qb.group(0)
    for tok in (
        "alloy_spec_modal",
        "forge_lineage_intro_modal",
        "salvager_intro_active",
        "title_screen_active",
        "show_settings_modal",
        "save_modal_mode",
        "scr_vn_is_active()",
        "war_ledger_open",
        "field_guide_open",
        "pending_raid",
        "pending_sector_defense",
    ):
        assert tok in qb_blk, f"A-133: _step_quench_blocked missing '{tok}'"

    assert "promote_pending_alloy_spec_modal();" in hq_d and "pending_alloy_spec_modal = undefined;" in hq_d, (
        "A-133/A-138: [PURGE HOPPER] in Draw_64.gml must promote pending_alloy_spec_modal on quench abort and clear when idle"
    )

    print("PASS: A-132 (EARLY_GROUND _entry_charge & Ace counterattack) and A-133 ([COOK xN] modal deferral & Step_0 quench guard) verified.")


if __name__ == "__main__":
    main()
