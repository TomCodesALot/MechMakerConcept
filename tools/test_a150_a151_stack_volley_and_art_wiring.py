#!/usr/bin/env python3
"""
Black-box acceptance & regression suite for [LANE-A] tickets A-150 & A-151:
  - A-150: test_art_integrity_and_wiring.py rule alignment check accepts srworiggen2 / SRW OG2
  - A-151: execute_stack_volley() return_state & non-duel multi-unit firing,
           resolve_battle_forecast("TWIN") has_acted preservation, and Draw_0 hover salvo telemetry

Run standalone: python tools/test_a150_a151_stack_volley_and_art_wiring.py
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
    ):
        txt = read_text(rel)
        bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 127]
        assert not bad, f"Non-ASCII char in {rel}: U+{bad[0][1]:04X} at {bad[0][0]}"
        code = strip_gml_comments_and_strings(txt)
        for op, cl in (("{", "}"), ("(", ")"), ("[", "]")):
            assert code.count(op) == code.count(cl), f"Unbalanced {op}/{cl} in {rel}"


def test_a150_art_wiring_rules():
    import test_art_integrity_and_wiring as aiw
    errs = []
    aiw.check_docs_and_rules(errs)
    assert not errs, f"A-150: check_docs_and_rules failed: {errs}"


def test_a151_stack_volley_twin_and_hover():
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_s = read_text("objects/obj_BattleManager/Step_0.gml")
    bm_d0 = read_text("objects/obj_BattleManager/Draw_0.gml")

    # 1a. execute_stack_volley passes PLAYER_PHASE (never ATTACK_EXECUTION) and spawns all _fp.plan when duels off
    esv = extract_gml_fn(bm_c, "execute_stack_volley")
    assert esv is not None
    assert "COMBAT_STATE.PLAYER_PHASE, _atk_stack, _def_stk" in esv, (
        "A-151: execute_stack_volley must pass COMBAT_STATE.PLAYER_PHASE as _return_state"
    )
    assert "COMBAT_STATE.ATTACK_EXECUTION, _atk_stack" not in esv, (
        "A-151: execute_stack_volley must not pass ATTACK_EXECUTION as _return_state"
    )
    assert "if (cinematic_combat_enabled)" in esv and "legacy_spawn_combat_projectile(" in esv, (
        "A-151: execute_stack_volley must spawn legacy_spawn_combat_projectile for all _fp.plan stackmates when duels are off"
    )
    assert "for (var _p2 = 0; _p2 < array_length(_fp.plan)" in esv, (
        "A-151: execute_stack_volley non-duel loop over _fp.plan missing"
    )

    # 1b. start_battle_cinematic non-duel fallback handles _atk_stack_override & resolve_combat_impact guards destroyed _def
    sbc = extract_gml_fn(bm_c, "start_battle_cinematic")
    assert sbc is not None
    assert "is_array(_atk_stack_override) && array_length(_atk_stack_override) > 1" in sbc, (
        "A-151: start_battle_cinematic non-duel branch must handle _atk_stack_override"
    )
    rci = extract_gml_fn(bm_c, "resolve_combat_impact")
    assert rci is not None
    assert 'if (!is_struct(_def) || (_def[$ "is_destroyed"] ?? false)) return;' in rci, (
        "A-151: resolve_combat_impact must guard already-destroyed _def during multi-projectile stack volleys"
    )

    # 1c. Step_0 recalculates moves when returning from non-duel ATTACK_EXECUTION to PLAYER_PHASE
    m_ae = re.search(r"case COMBAT_STATE\.ATTACK_EXECUTION:.*?break;", bm_s, re.S)
    assert m_ae is not None
    assert "state = COMBAT_STATE.PLAYER_PHASE;\n                recalculate_moves();" in m_ae.group(0).replace("\r\n", "\n"), (
        "A-151: ATTACK_EXECUTION return to PLAYER_PHASE must call recalculate_moves()"
    )

    # 2. resolve_battle_forecast("TWIN") does not hardcode _atk.has_acted = true
    rbf = extract_gml_fn(bm_c, "resolve_battle_forecast")
    assert rbf is not None
    assert "_atk.has_acted = true;" not in rbf, (
        "A-151: resolve_battle_forecast must rely on consume_unit_weapon_resources() for AP-based has_acted"
    )

    # 3. Draw_0 hover badge passes _cur_u, _smart_hw and computes combined _salvo_dmg
    assert "get_stack_max_firepower(_friendly_stack, _tgt_u, _d, _cur_u, _smart_hw)" in bm_d0, (
        "A-151: Draw_0 hover badge must pass _cur_u, _smart_hw to get_stack_max_firepower()"
    )
    assert "_salvo_dmg" in bm_d0 and "(_salvo_dmg >= _tgt_u.hp)" in bm_d0 and 'string(_salvo_dmg) + " DMG"' in bm_d0, (
        "A-151: Draw_0 hover badge must display combined _salvo_dmg and KILL threshold across _fp.plan"
    )


def main():
    test_ascii_and_delimiters()
    test_a150_art_wiring_rules()
    test_a151_stack_volley_twin_and_hover()
    print("[PASS] A-150 & A-151 art wiring, stack volley, TWIN AP & hover telemetry verified.")


if __name__ == "__main__":
    main()
