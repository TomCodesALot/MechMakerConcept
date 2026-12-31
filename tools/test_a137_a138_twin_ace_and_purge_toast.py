#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-137 and A-138:
  - A-137 (Melee Twin Wingman Cut 1/2/3 parity, Ranged Ace Saber gate, & cassian/takahashi _attack_ace alias):
      1) step_battle_cinematic_tick() decouples melee Twin Wingman dash/timer lifecycle from
         weapon_class == "MELEE", and draw_battle_cinematic_stage() animates twin_wingman
         dash-off in CUT_ATK (_is_twin_melee && _shot_t >= 26), travel pan in CUT_PAN
         (even with a ranged lead), and melee lunge/cleave in CUT_DEF (_shot_t >= 67..112).
      2) step_battle_cinematic_tick() _t == 15 gates "attack_ace" on weapon_class == "MELEE"
         (or bespoke "_fire_signature" sprite via "fire_signature"), preventing ranged Aces
         from drawing dual sabers while firing beams/cannons.
      3) get_unit_sprite() resolves cassian/takahashi _attack_ace via _type_spr_base aliases
         and explicit cassian/takahashi blocks, and scr_ms_db_get_unit_sprite() resolves
         attack_ace/fire_signature/entry_flight/entry_charge/guard/evade/crippled.
  - A-138 ([PURGE HOPPER] quench-abort modal preservation & silent Cycle-2+ dopant reload):
      1) [PURGE HOPPER] in obj_HQTerminal/Draw_64.gml calls promote_pending_alloy_spec_modal()
         when aborting an active quench instead of wiping Cycle 1 breakthroughs.
      2) crucible_load_dopant() accepts _silent = false and crucible_resolve_quench() passes
         true when reloading _prev_dopant_id for Cycle 2+, preserving the forge result toast.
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
        "scripts/scr_mobile_suit_database/scr_mobile_suit_database.gml",
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for gf in gml_files:
        check_pure_latin1_and_balance(gf)

    bm_c = read_text(gml_files[0])
    ms_db = read_text(gml_files[1])
    anim = read_text(gml_files[2])
    hq_c = read_text(gml_files[3])
    hq_d = read_text(gml_files[4])

    # --- A-137 checks ---
    m_tick = re.search(
        r"step_battle_cinematic_tick = function\(\).*?\n\};",
        bm_c,
        re.S,
    )
    assert m_tick is not None, "Missing step_battle_cinematic_tick()"
    tick_blk = m_tick.group(0)

    # 1) Ranged Ace Saber Mismatch gate at _t == 15
    assert 'if (battle_cinematic.weapon_class == "MELEE") {' in tick_blk, (
        "A-137: _t == 15 must gate attack_ace on weapon_class == MELEE"
    )
    assert '"fire_signature"' in tick_blk and '"_fire_signature"' in tick_blk, (
        "A-137: _t == 15 must check _fire_signature before falling back to fire on ranged Aces"
    )
    assert 'if (_state == "fire_signature")' in anim, (
        "A-137: scr_draw_animated_mobile_suit.gml must resolve fire_signature"
    )

    # 2) Melee Twin Wingman decoupled in _t == 45, 45..66, 67, 68..84, 85
    assert 'if (_t >= 98 || _twin_wcls != "MELEE")' in tick_blk, (
        "A-137: twin_dash_x decay must gate on _twin_wcls != MELEE, not lead weapon_class"
    )
    assert 'if (battle_cinematic.is_twin_attack && _twin_wcls == "MELEE") {\n                battle_cinematic.twin_dash_x = lerp(-760.0 * _fdir, 1120.0 * _fdir' in tick_blk, (
        "A-137: CUT_PAN twin_dash_x lerp must run independently of lead weapon_class"
    )

    m_stage = re.search(
        r"draw_battle_cinematic_stage = function\(\).*?\n\};",
        bm_c,
        re.S,
    )
    assert m_stage is not None, "Missing draw_battle_cinematic_stage()"
    stage_blk = m_stage.group(0)
    assert "var _is_twin_melee = false;" in stage_blk, (
        "A-137: draw_battle_cinematic_stage() must compute _is_twin_melee"
    )
    assert "(_is_twin_melee && _shot_t >= 26) ? _tw_entry_st : battle_cinematic.twin_anim_state" in stage_blk, (
        "A-137: CUT_ATK must switch twin_wingman to _tw_entry_st on melee dash-off"
    )
    assert 'if (_cut == "CUT_PAN" && (_is_melee_shot || (battle_cinematic.is_twin_attack && _is_twin_melee' in stage_blk, (
        "A-137: CUT_PAN must draw melee twin_wingman even when lead is ranged"
    )
    assert "if (battle_cinematic.is_twin_attack && _is_twin_melee && !is_undefined(battle_cinematic.twin_wingman) && _shot_t >= 67 && _shot_t <= 112)" in stage_blk, (
        "A-137: CUT_DEF must render melee twin_wingman dash and cleave"
    )

    # 3) cassian / takahashi _attack_ace alias resolution in get_unit_sprite() & scr_ms_db_get_unit_sprite()
    m_gus = re.search(r"get_unit_sprite = function\(.*?\n\};", bm_c, re.S)
    assert m_gus is not None, "Missing get_unit_sprite()"
    gus_blk = m_gus.group(0)
    for tok in (
        'if (_type_l == "cassian") _type_spr_base = "cassian_custom";',
        'else if (_type_l == "takahashi") _type_spr_base = "takahashi_custom";',
        "return spr_ms_cassian_custom_attack_ace;",
        "return spr_ms_takahashi_custom_attack_ace;",
    ):
        assert tok in gus_blk, f"A-137: get_unit_sprite() missing '{tok}'"

    m_db_spr = re.search(r"function scr_ms_db_get_unit_sprite\(.*?\n\}", ms_db, re.S)
    assert m_db_spr is not None, "Missing scr_ms_db_get_unit_sprite()"
    db_spr_blk = m_db_spr.group(0)
    for tok in (
        '_state == "attack_ace" || _state == "_attack_ace"',
        '"_attack_ace"',
        '_state == "fire_signature"',
        '_state == "entry_flight" || _state == "entry_charge"',
        '_state == "guard" || _state == "block"',
        '_state == "evade" || _state == "dodge"',
        '_state == "crippled"',
    ):
        assert tok in db_spr_blk, f"A-137: scr_ms_db_get_unit_sprite() missing '{tok}'"

    # --- A-138 checks ---
    # 1) [PURGE HOPPER] promotes pending_alloy_spec_modal on quench abort
    m_purge = re.search(
        r"if \(_purg_hov && _q_btn_click\)\s*\{[^}]*\}",
        hq_d,
        re.S,
    )
    assert m_purge is not None, "A-138: Missing [PURGE HOPPER] handler in Draw_64.gml"
    purge_blk = m_purge.group(0)
    assert "promote_pending_alloy_spec_modal();" in purge_blk, (
        "A-138: [PURGE HOPPER] must promote pending_alloy_spec_modal when aborting active quench"
    )

    # 2) crucible_load_dopant(..., _silent = false) & silent reload in crucible_resolve_quench()
    assert "crucible_load_dopant = function(_mat_id, _lbl, _col, _silent = false)" in hq_c, (
        "A-138: crucible_load_dopant() must accept optional _silent = false"
    )
    m_res = re.search(
        r"crucible_resolve_quench = function\(\).*?^weld_start_calibration = function\(",
        hq_c,
        re.S | re.M,
    )
    assert m_res is not None, "Missing crucible_resolve_quench()"
    assert "crucible_load_dopant(_prev_dopant_id, _prev_dopant_lbl, _prev_dopant_col, true);" in m_res.group(0), (
        "A-138: crucible_resolve_quench() must reload _prev_dopant_id silently (_silent = true)"
    )

    print("PASS: A-137 (melee Twin Wingman Cut 1/2/3, ranged Ace saber gate, cassian/takahashi _attack_ace) and A-138 ([PURGE HOPPER] promotion & silent dopant reload) verified.")


if __name__ == "__main__":
    main()
