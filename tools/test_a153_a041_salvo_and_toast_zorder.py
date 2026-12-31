#!/usr/bin/env python3
"""
Black-box acceptance & regression suite for [LANE-A] tickets A-153 & A-041:
  - A-153: 2D duel stack-volley salvo damage aggregation in start_battle_cinematic(),
           twin_attack_armed preview parity in Draw_0/Draw_64, stackmate fallback in
           Draw_0/Draw_64/Step_0, and guarded weapon_override_mode reset
  - A-041: [F8] Art Bug Reporter toast Z-order above modals in BattleManager & HQTerminal
           plus [F8] shortcut listing in HQ Settings Display & Shortcuts

Run standalone: python tools/test_a153_a041_salvo_and_toast_zorder.py
"""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def strip_gml_comments_and_strings(src):
    out = []
    i = 0
    n = len(src)
    while i < n:
        ch = src[i]
        if ch == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                i += 1
            continue
        if ch == "/" and i + 1 < n and src[i + 1] == "*":
            i += 2
            while i + 1 < n and not (src[i] == "*" and src[i + 1] == "/"):
                i += 1
            i += 2
            continue
        if ch == '"':
            i += 1
            while i < n:
                if src[i] == "\\" and i + 1 < n:
                    i += 2
                    continue
                if src[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def extract_gml_fn(src, fn_name):
    m = re.search(rf"\b{re.escape(fn_name)}\s*=\s*function\s*\([^)]*\)\s*\{{", src)
    if not m:
        return None
    depth = 1
    i = m.end()
    n = len(src)
    in_str = False
    while i < n and depth > 0:
        ch = src[i]
        if not in_str and ch == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                i += 1
            continue
        if not in_str and ch == "/" and i + 1 < n and src[i + 1] == "*":
            i += 2
            while i + 1 < n and not (src[i] == "*" and src[i + 1] == "/"):
                i += 1
            i += 2
            continue
        if ch == "\\" and in_str:
            i += 2
            continue
        if ch == '"':
            in_str = not in_str
        elif not in_str:
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
        i += 1
    return src[m.end():i - 1]


def test_ascii_and_delimiters():
    for rel in (
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Step_0.gml",
        "objects/obj_BattleManager/Draw_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ):
        txt = read_text(rel)
        bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
        assert not bad, f"Non-Latin1 char in {rel}: U+{bad[0][1]:04X} at {bad[0][0]}"
        code = strip_gml_comments_and_strings(txt)
        for op, cl in (("{", "}"), ("(", ")"), ("[", "]")):
            assert code.count(op) == code.count(cl), (
                f"Unbalanced {op}{cl} in {rel}: {code.count(op)} vs {code.count(cl)}"
            )


def test_a153_stack_salvo_twin_preview_and_fallback():
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_s = read_text("objects/obj_BattleManager/Step_0.gml")
    bm_d0 = read_text("objects/obj_BattleManager/Draw_0.gml")
    bm_d64 = read_text("objects/obj_BattleManager/Draw_64.gml")

    # 1. execute_stack_volley passes _fp.plan and start_battle_cinematic aggregates stackmates
    esv = extract_gml_fn(bm_c, "execute_stack_volley")
    assert esv is not None
    assert "start_battle_cinematic(_lead_u, _def_target, _lead_w, COMBAT_STATE.PLAYER_PHASE, _atk_stack, _def_stk, _fp.plan)" in esv, (
        "A-153: execute_stack_volley must pass _fp.plan to start_battle_cinematic"
    )
    sbc = extract_gml_fn(bm_c, "start_battle_cinematic")
    assert sbc is not None
    assert "calc_stackmate_salvo_hit(" in sbc, (
        "A-153: start_battle_cinematic must aggregate stackmate salvo hits via calc_stackmate_salvo_hit"
    )
    assert "_salvo_mates" in sbc and "!_is_twin_exec" in sbc, (
        "A-153: start_battle_cinematic must evaluate _salvo_mates for VOLLEY stacks"
    )

    # 2. execute_smart_attack only resets weapon_override_mode on execute_stack_volley success
    esa = extract_gml_fn(bm_c, "execute_smart_attack")
    assert esa is not None
    assert "if (execute_stack_volley(_stk, _def, _dist, _atk, _w))" in esa, (
        "A-153: execute_smart_attack must guard weapon_override_mode reset on execute_stack_volley return"
    )

    # 3. Draw_0 and Draw_64 twin_attack_armed preview & stackmate fallback
    assert "var _tw_hov = (variable_instance_exists(id, \"twin_attack_armed\") && twin_attack_armed) ? get_twin_attack_partner(_cur_u, _tgt_u)" in bm_d0
    assert "calc_forecast_preview(_disp_u, _tgt_u, _disp_w, _d, _tw_hov.eligible, \"COUNTER\")" in bm_d0
    assert "[TWIN COMBO]" in bm_d0
    assert "_fp.unit_count > 0" in bm_d0 and "_disp_w = _fp.plan[0].weapon;" in bm_d0

    m_tgt = re.search(r"// 3\. TARGETING FORECAST.*?// 3B\. SRW WEAPON PICKER", bm_d64, re.S)
    assert m_tgt is not None
    tgt_blk = m_tgt.group(0)
    assert "calc_forecast_preview(_cur_u, _target_u, _tm_wpn_sel, _dist, true, \"COUNTER\")" in tgt_blk
    assert "TWIN COMBO:" in tgt_blk and "1.65x + 35% PIERCE" in tgt_blk
    assert "var _fb_p0 = _fp.plan[0];" in tgt_blk

    # 4. Step_0 PLAYER_PHASE and TARGET_MODE allow stackmate fallback
    assert "_can_atk_stk" in bm_s and "if (!is_undefined(_smart_w) || _can_atk_stk)" in bm_s
    assert "_can_tm_stk" in bm_s and "if (!is_undefined(_w) || _can_tm_stk)" in bm_s


def test_a041_f8_toast_zorder_and_shortcut():
    bm_d64 = read_text("objects/obj_BattleManager/Draw_64.gml")
    hq_d64 = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # BattleManager: art_bug_toast_timer must draw AFTER AAR, Deployment Deck, Settings, and Help modals
    idx_aar = bm_d64.find("if (state == COMBAT_STATE.VICTORY_AAR || state == COMBAT_STATE.DEFEAT_AAR)")
    idx_deck = bm_d64.find("if (deployment_deck_active)")
    idx_set = bm_d64.find("if (show_settings_modal)")
    idx_help = bm_d64.find("if (show_help_modal && !show_settings_modal)")
    idx_ab = bm_d64.find('if (variable_instance_exists(id, "art_bug_toast_timer") && art_bug_toast_timer > 0)')
    assert min(idx_aar, idx_deck, idx_set, idx_help, idx_ab) != -1
    assert idx_ab > max(idx_aar, idx_deck, idx_set, idx_help), (
        f"A-041: art_bug_toast_timer ({idx_ab}) must draw after all 4 modals ({max(idx_aar, idx_deck, idx_set, idx_help)})"
    )
    assert bm_d64.count('variable_instance_exists(id, "art_bug_toast_timer") && art_bug_toast_timer > 0') == 1

    # HQTerminal: toast_timer must draw AFTER title screen & settings modal, and [F8] is listed in Settings shortcuts
    idx_end_main = hq_d64.find("} // end if (!title_screen_active)")
    idx_hq_set = hq_d64.find("if (show_settings_modal)")
    idx_toast = hq_d64.find("if (toast_timer > 0)")
    assert min(idx_end_main, idx_hq_set, idx_toast) != -1
    assert idx_toast > idx_end_main and idx_toast > idx_hq_set, (
        "A-041: HQTerminal toast_timer must draw outside !title_screen_active and after show_settings_modal"
    )
    assert hq_d64.count("if (toast_timer > 0)") == 1
    assert 'key: "[F8]"' in hq_d64 and "Report Art Bug" in hq_d64, (
        "A-041: HQ Settings Display & Shortcuts must list [F8] Report Art Bug"
    )


if __name__ == "__main__":
    test_ascii_and_delimiters()
    test_a153_stack_salvo_twin_preview_and_fallback()
    test_a041_f8_toast_zorder_and_shortcut()
    print("PASS: A-153 (2D duel stack salvo, twin preview, stackmate fallback) and A-041 ([F8] toast Z-order & shortcut) verified.")
