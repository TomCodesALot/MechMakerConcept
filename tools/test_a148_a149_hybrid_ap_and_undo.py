#!/usr/bin/env python3
"""
Black-box acceptance & regression suite for [LANE-A] tickets A-148 & A-149:
  - A-148: Hybrid AP-Tactics & GBA SRW OG2 2D Clash Overhaul (docs/83)
  - A-149: [Z] Undo Move Collision Fix, Stack Batch Revert, 1 AP Range Cap & HUD Pill Scale

Run standalone: python tools/test_a148_a149_hybrid_ap_and_undo.py
"""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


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
    ):
        txt = read_text(rel)
        bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 127]
        assert not bad, f"Non-ASCII char in {rel}: U+{bad[0][1]:04X} at {bad[0][0]}"
        code = strip_gml_comments_and_strings(txt)
        for op, cl in (("{", "}"), ("(", ")"), ("[", "]")):
            assert code.count(op) == code.count(cl), f"Unbalanced {op}/{cl} in {rel}"


def test_a148_hybrid_ap_tactics(bm_c, bm_s, bm_d0, bm_d64):
    # 1. Weapon metadata: 2 AP melee / 3 AP ranged, 1.50x player / 1.25x hostile, finisher exempt, no ammo depletion
    enrich = extract_gml_fn(bm_c, "enrich_srw_weapon_metadata")
    assert enrich is not None
    assert "1.50" in enrich and "1.25" in enrich, "A-148: weapon damage multipliers (1.50 / 1.25) missing"
    assert "will_req >= 110" in enrich or "srw_dmg_scaled" in enrich, "A-148: finisher scaling exemption missing"
    assert "max_ammo = 0" in enrich and "ammo = 0" in enrich, "A-148: per-weapon ammo depletion removal missing"
    assert "_wpn.ap_cost = _is_melee ? 2 : 3;" in enrich, "A-148: 2 AP melee / 3 AP ranged cost rule missing"

    # 2. Resource gating & consumption: AP-based, no has_acted/post_move single-attack lock, counters free
    can_use = extract_gml_fn(bm_c, "can_unit_use_weapon")
    assert can_use is not None
    assert "current_ap" in can_use and "ap_cost" in can_use and "braced" in can_use
    assert '(_u[$ "has_acted"] ?? false)' not in can_use, "A-148: legacy has_acted lockout must be removed from can_unit_use_weapon()"

    consume = extract_gml_fn(bm_c, "consume_unit_weapon_resources")
    assert consume is not None
    assert "_is_counter = false" in bm_c and "if (!_is_counter)" in consume, "A-148: counterattacks must not drain AP"
    assert "_u.has_attacked_this_turn = true;" in consume and "_u.has_acted = (_u.current_ap <= 0);" in consume

    # 3. Smart-context selector & direct executor
    sel_fn = extract_gml_fn(bm_c, "select_smart_context_weapon")
    exec_fn = extract_gml_fn(bm_c, "execute_smart_attack")
    assert sel_fn is not None and exec_fn is not None, "A-148: smart-context weapon helpers missing"
    assert '"RANGED"' in sel_fn and '"MELEE"' in sel_fn and '"SPECIAL"' in sel_fn

    # 4. Zero-modal Step_0 click & fast AI phase & Braced 0.50x mitigation
    pp_blk = re.search(r"case COMBAT_STATE\.PLAYER_PHASE:(.*?)case COMBAT_STATE\.EW_PING_MODE:", bm_s, re.DOTALL)
    tm_blk = re.search(r"case COMBAT_STATE\.TARGET_MODE:(.*?)case COMBAT_STATE\.BATTLE_FORECAST:", bm_s, re.DOTALL)
    ai_blk = re.search(r"case COMBAT_STATE\.AI_PHASE:(.*?)case COMBAT_STATE\.NEMESIS_INCURSION:", bm_s, re.DOTALL)
    assert pp_blk and tm_blk and ai_blk
    assert "execute_smart_attack" in pp_blk.group(1) and "execute_smart_attack" in tm_blk.group(1), (
        "A-148: 1-click enemy smart attack missing in PLAYER_PHASE / TARGET_MODE"
    )
    assert "open_enemy_phase_forecast" not in ai_blk.group(1), (
        "A-148: AI_PHASE must not block on open_enemy_phase_forecast()"
    )
    assert "0.50" in pp_blk.group(1) and "0.50" in bm_d64, "A-148: Braced Defend 0.50x DMG must match across Step_0 & Draw_64"

    # 5. Inline hover telemetry in Draw_0 (PLAYER_PHASE + TARGET_MODE) and override pills in Draw_64
    assert "state == COMBAT_STATE.PLAYER_PHASE || state == COMBAT_STATE.TARGET_MODE" in bm_d0
    assert "KILL!" in bm_d0 and "CTR!" in bm_d0
    for pill in ("[1] RANGED", "[2] MELEE", "[3] SPECIAL", "[B] DEFEND", "[M] MOVE"):
        assert pill in bm_d64, f"A-148: Command ribbon missing '{pill}'"

    # 6. Distinct GML weapon VFX & beam/missile/melee crescent rendering
    stage_draw = extract_gml_fn(bm_c, "draw_battle_cinematic_stage")
    assert stage_draw is not None
    assert "BEAM" in stage_draw and "if (_pj.t < 0) continue;" in stage_draw, "A-148: beam/staggered missile guard missing"
    assert "_is_thermal_cleave" in stage_draw and "AXE" in stage_draw and "battle_cinematic.weapon" in stage_draw, (
        "A-148: thermal amber vs plasma cyan crescent cleave VFX missing or referencing undeclared _hud_wpn"
    )


def test_a149_undo_move_and_hud_fixes(bm_c, bm_s, bm_d64):
    # 1. Camera reset must not steal ord("Z")
    cam_m = re.search(r"Reset Camera[^\n]*\nif\s*\(([^\n]+)\)", bm_s)
    assert cam_m is not None and "vk_home" in cam_m.group(1) and 'ord("Z")' not in cam_m.group(1), (
        "A-149: Camera reset in Step_0.gml must bind only vk_home, never ord('Z')"
    )

    # 2. [Z] Undo active across PLAYER_PHASE, MOVE_MODE, TARGET_MODE with modal guards
    undo_guard = re.search(
        r"if\s*\(!battle_forecast\.active\s*&&\s*!show_settings_modal\s*&&\s*!show_help_modal\s*&&\s*!spirit_tray_open[^\n]*COMBAT_STATE\.MOVE_MODE[^\n]*COMBAT_STATE\.TARGET_MODE[^\n]*ord\(\"Z\"\)",
        bm_s,
    )
    assert undo_guard is not None, "A-149: Global modal-guarded [Z] Undo Move handler missing for PLAYER_PHASE/MOVE_MODE/TARGET_MODE"

    # 3. Stack batch undo & spirit_accelerate restore
    undo_fn = extract_gml_fn(bm_c, "undo_unit_move")
    assert undo_fn is not None
    assert "move_undo_batch" in undo_fn and "move_undo_accel" in undo_fn and "spirit_accelerate" in undo_fn, (
        "A-149: undo_unit_move() must restore entire move_undo_batch stack and spirit_accelerate"
    )
    assert "move_undo_batch_counter++;" in bm_s and "move_undo_accel" in bm_s, (
        "A-149: MOVE_MODE must record move_undo_batch and move_undo_accel on moved units"
    )

    # 4. 1 AP range cap in recalculate_moves()
    recalc_fn = extract_gml_fn(bm_c, "recalculate_moves")
    assert recalc_fn is not None
    assert "_move_pool <= 0" in recalc_fn and "current_ap" in recalc_fn, (
        "A-149: recalculate_moves() must bound _move_pool strictly by current_ap"
    )

    # 5. [Z]UNDO HUD pill >= 0.72 scale, gated by _hud_click and !has_attacked_this_turn, and L967 log updated
    assert 'draw_text_transformed(_ux0 + 5, _uy0 + 2, "[Z]UNDO", 0.74, 0.74, 0);' in bm_d64, (
        "A-149: [Z]UNDO HUD pill must render at >= 0.72 scale (0.74)"
    )
    assert 'if (_u_hov && _hud_click)' in bm_d64 and 'has_attacked_this_turn' in bm_d64, (
        "A-149: [Z]UNDO click must be gated on _hud_click and !has_attacked_this_turn"
    )
    assert "Unit has already moved or acted this turn!" not in bm_d64, (
        "A-149: Stale L967 '[MOVE EXPENDED]' log message must be removed"
    )


def main():
    test_ascii_and_delimiters()
    print("[PASS] 0. Pure ASCII & GML delimiter balance verified.")

    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_s = read_text("objects/obj_BattleManager/Step_0.gml")
    bm_d0 = read_text("objects/obj_BattleManager/Draw_0.gml")
    bm_d64 = read_text("objects/obj_BattleManager/Draw_64.gml")

    test_a148_hybrid_ap_tactics(bm_c, bm_s, bm_d0, bm_d64)
    print("[PASS] 1. A-148 Hybrid AP-Tactics, zero-modal smart attack & SRW VFX verified.")

    test_a149_undo_move_and_hud_fixes(bm_c, bm_s, bm_d64)
    print("[PASS] 2. A-149 [Z] Undo Move, stack batch revert, 1 AP cap & HUD pill scale verified.")

    print("=== ALL A-148 & A-149 ACCEPTANCE CHECKS PASSED ===")


if __name__ == "__main__":
    try:
        main()
    except AssertionError as exc:
        print(f"[FAIL] {exc}", file=sys.stderr)
        sys.exit(1)
