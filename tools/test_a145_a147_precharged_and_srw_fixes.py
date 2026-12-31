#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-145 and A-147:
  - A-145:
      1) starter_precharged_batch tracks pre-charged Genesis-X hopper materials
         so crucible_purge_hopper() never refunds free ore to raw_materials.
      2) crucible_load_mat() and crucible_load_dopant() clear
         starter_precharged_forge = false so modifying the batch cannot bypass
         quench/synthesis rules.
      3) reset_hq_ui_state() and scr_load_game() reset starter_precharged_forge
         and starter_precharged_batch cleanly.
      4) [COOK xN] blocks batch auto-repeat while starter_precharged_forge is true.
  - A-147:
      1) MOVE_MODE accepts keyboard [ESC] alongside _rclick to cancel to PLAYER_PHASE.
      2) TARGET_MODE Forecast passes selected_weapon to calculate_hit_chance()
         and get_stack_max_firepower(), and WEAPON_PICKER footer scales cleanly
         before [ESC] CANCEL (_wpc_x).
      3) resolve_battle_forecast("START") passes (_atk, _w) to
         execute_stack_volley() -> get_stack_max_firepower(), honoring the
         player's Forecast weapon and lead unit, and resolve_battle_forecast("TWIN")
         gates ATTACK_EXECUTION on active cinematic or in-flight projectiles.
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
    assert not bad, f"{rel_path} contains non-Latin-1 char U+{bad[0][1]:04X}"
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
    targets = [
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "scripts/scr_save_system/scr_save_system.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Step_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
    ]
    for t in targets:
        check_pure_latin1_and_balance(t)

    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")
    save_s = read_text("scripts/scr_save_system/scr_save_system.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_s = read_text("objects/obj_BattleManager/Step_0.gml")
    bm_d = read_text("objects/obj_BattleManager/Draw_64.gml")

    # A-145 assertions
    assert "starter_precharged_batch =" in hq_c
    m_purge = re.search(r"crucible_purge_hopper = function\(\).*?\n\};", hq_c, re.S)
    assert m_purge is not None
    purge_blk = m_purge.group(0)
    assert "starter_precharged_batch" in purge_blk
    assert "max(0, _amt - _pre_amt)" in purge_blk
    assert "starter_precharged_forge = false;" in purge_blk

    m_load = re.search(r"crucible_load_mat = function\(.*?\n\};", hq_c, re.S)
    assert m_load is not None and "starter_precharged_forge = false;" in m_load.group(0)

    m_dop = re.search(r"crucible_load_dopant = function\(.*?\n\};", hq_c, re.S)
    assert m_dop is not None and "starter_precharged_forge = false;" in m_dop.group(0)

    m_rst = re.search(r"reset_hq_ui_state = function\(\).*?\n\};", hq_c, re.S)
    assert m_rst is not None
    assert "starter_precharged_forge = false;" in m_rst.group(0)
    assert "starter_precharged_batch =" in m_rst.group(0)

    assert "obj_HQTerminal.starter_precharged_forge = false;" in save_s
    assert "obj_HQTerminal.starter_precharged_batch =" in save_s

    m_ck = re.search(r"if \(_ck3_hov && _click && !quench_active\).*?scr_draw_snes_button\(_ck3_x", hq_d, re.S)
    assert m_ck is not None and "starter_precharged_forge" in m_ck.group(0)

    # A-147 assertions
    m_mv = re.search(r"case COMBAT_STATE\.MOVE_MODE:.*?break;", bm_s, re.S)
    assert m_mv is not None and "if (_rclick || keyboard_check_pressed(vk_escape))" in m_mv.group(0)

    m_tgt = re.search(r"// 3\. TARGETING FORECAST.*?// 3B\. SRW WEAPON PICKER", bm_d, re.S)
    assert m_tgt is not None
    assert "calculate_hit_chance(_cur_u, _target_u, _dist, _tm_wpn_sel)" in m_tgt.group(0)
    assert "get_stack_max_firepower(_friendly_stack, _target_u, _dist, _cur_u, _tm_wpn_sel)" in m_tgt.group(0)

    m_wp = re.search(r"// 3B\. SRW WEAPON PICKER.*?// 4\. RIGHT BATTLEGROUP STACK DRAWER", bm_d, re.S)
    assert m_wp is not None
    assert "_wpc_x - (_wp_x + 12)" in m_wp.group(0)

    m_fp = re.search(r"get_stack_max_firepower = function\(_atk_stack, _def_target, _dist, _pref_unit = undefined, _pref_wpn = undefined\).*?\n\};", bm_c, re.S)
    assert m_fp is not None and "_au == _pref_unit && is_struct(_pref_wpn)" in m_fp.group(0)

    m_sv = re.search(r"execute_stack_volley = function\(_atk_stack, _def_target, _dist, _pref_unit = undefined, _pref_wpn = undefined\).*?\n\};", bm_c, re.S)
    assert m_sv is not None and "_fp.plan[lp].unit == _pref_unit" in m_sv.group(0)
    assert "battle_cinematic.active || array_length(projectiles) > 0" in m_sv.group(0)

    m_rbf = re.search(r"resolve_battle_forecast = function\(.*?\n\};", bm_c, re.S)
    assert m_rbf is not None
    assert "execute_stack_volley(_stk, _def, _dist, _atk, _w)" in m_rbf.group(0)
    assert "(battle_cinematic.active || array_length(projectiles) > 0) ? COMBAT_STATE.ATTACK_EXECUTION : _ret_st" in m_rbf.group(0)

    print("PASS: A-145 (pre-charged hopper purge/reset/cook-batch) and A-147 (MOVE_MODE ESC, TARGET_MODE hit%, WEAPON_PICKER footer, stack-volley weapon) verified.")


if __name__ == "__main__":
    main()
