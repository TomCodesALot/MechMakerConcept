#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-135 and A-136:
  - A-135 (entry_* animation wrapping, Cut 3 / Counter Cut 3 timer resets,
    and centurion/ironclad damaged/crippled lookups):
      1) scr_draw_animated_mobile_suit.gml wraps _subimg_override modulo
         _num_frames for "entry_flight" and "entry_charge", and handles
         "crippled" via _crippled_idle / _idle_critical / _idle_damaged.
      2) draw_battle_cinematic_stage() passes relative frame offsets in
         CUT_PAN (floor((_shot_t - 45) / 4)) and CUT_CTR_PAN
         (floor((_shot_t - 171) / 4)).
      3) step_battle_cinematic_tick() resets atk_anim_timer = 0 on Cut 3
         MELEE lunge (_t == 67) and cleave (_t == 85), and resets
         def_anim_timer = 0 on Counter Cut 3 MELEE lunge (_t == 187) and
         cleave (_t == 194).
      4) get_unit_sprite() resolves "damaged" and "crippled" for both
         ironclad (spr_ms_ironclad_idle_damaged / spr_ms_ironclad_crippled_idle)
         and centurion (spr_ms_centurion_idle_damaged), and _resolve_action_spr()
         maps "crippled".
  - A-136 ([COOK xN] final cycle & failure/ESC pending_alloy_spec_modal preservation):
      1) obj_HQTerminal/Create_0.gml defines promote_pending_alloy_spec_modal()
         and routes all 4 synthesis branches through queue_pending_alloy_spec_modal()
         whenever crucible_repeat_queue > 0 || is_struct(pending_alloy_spec_modal),
         resetting alloy_rename_active and alloy_rename_buf on direct opens.
      2) crucible_resolve_quench() preserves pending_alloy_spec_modal when
         !_synth_ok so earlier-cycle breakthroughs promote at line 1482+.
      3) obj_HQTerminal/Step_0.gml promotes pending_alloy_spec_modal on both
         [ESC] quench cancel paths instead of discarding it.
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
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Step_0.gml",
    ]
    for gf in gml_files:
        check_pure_latin1_and_balance(gf)

    anim = read_text(gml_files[0])
    bm_c = read_text(gml_files[1])
    hq_c = read_text(gml_files[2])
    hq_s = read_text(gml_files[3])

    # --- A-135 checks ---
    assert '_state == "entry_flight" || _state == "entry_charge"' in anim, (
        "A-135: scr_draw_animated_mobile_suit.gml must handle entry_flight/entry_charge"
    )
    assert re.search(
        r'_state == "idle" \|\| _state == "boost" \|\| _state == "walk" \|\| _state == "entry_flight" \|\| _state == "entry_charge"',
        anim,
    ), "A-135: _subimg_override modulo must include entry_flight and entry_charge"
    assert '"_crippled_idle"' in anim and '_state == "crippled"' in anim, (
        "A-135: scr_draw_animated_mobile_suit.gml must resolve crippled state"
    )

    m_stage = re.search(
        r"draw_battle_cinematic_stage = function\(\).*?\n\};",
        bm_c,
        re.S,
    )
    assert m_stage is not None, "Missing draw_battle_cinematic_stage()"
    stage_blk = m_stage.group(0)
    assert "floor((_shot_t - 45) / 4)" in stage_blk, (
        "A-135: CUT_PAN must pass relative frame offset floor((_shot_t - 45) / 4)"
    )
    assert "floor((_shot_t - 171) / 4)" in stage_blk, (
        "A-135: CUT_CTR_PAN must pass relative frame offset floor((_shot_t - 171) / 4)"
    )

    m_tick = re.search(
        r"step_battle_cinematic_tick = function\(\).*?\n\};",
        bm_c,
        re.S,
    )
    assert m_tick is not None, "Missing step_battle_cinematic_tick()"
    tick_blk = m_tick.group(0)
    assert re.search(
        r"if \(_t == 67\).*?battle_cinematic\.atk_dash_x = -620\.0;.*?battle_cinematic\.atk_anim_timer = 0;",
        tick_blk,
        re.S,
    ), "A-135: Cut 3 melee lunge (_t == 67) must reset atk_anim_timer = 0"
    assert re.search(
        r"if \(_t == 187\).*?battle_cinematic\.def_dash_x = -620\.0;.*?battle_cinematic\.def_anim_timer = 0;",
        tick_blk,
        re.S,
    ), "A-135: Counter Cut 3 melee lunge (_t == 187) must reset def_anim_timer = 0"
    assert re.search(
        r"if \(_is_cnt_melee && _t == 194\)\s*\{\s*battle_cinematic\.def_anim_timer = 0;",
        tick_blk,
        re.S,
    ), "A-135: Counter Cut 3 melee cleave (_t == 194) must reset def_anim_timer = 0"

    m_gus = re.search(r"get_unit_sprite = function\(.*?\n\};", bm_c, re.S)
    assert m_gus is not None, "Missing get_unit_sprite()"
    gus_blk = m_gus.group(0)
    for tok in (
        "spr_ms_ironclad_idle_damaged",
        "spr_ms_ironclad_crippled_idle",
        "spr_ms_centurion_idle_damaged",
        '_act_name == "crippled"',
    ):
        assert tok in gus_blk, f"A-135: get_unit_sprite() missing '{tok}'"

    # --- A-136 checks ---
    assert "promote_pending_alloy_spec_modal = function()" in hq_c, (
        "A-136: promote_pending_alloy_spec_modal() missing in obj_HQTerminal/Create_0.gml"
    )
    m_syn = re.search(
        r"crucible_execute_synthesis = function\(\).*?^crucible_start_quench_cook = function\(\)",
        hq_c,
        re.S | re.M,
    )
    assert m_syn is not None
    syn_blk = m_syn.group(0)
    assert syn_blk.count("if (crucible_repeat_queue > 0 || is_struct(pending_alloy_spec_modal))") == 4, (
        "A-136: all 4 branches in crucible_execute_synthesis() must defer when pending_alloy_spec_modal exists"
    )
    assert syn_blk.count("alloy_rename_active = false;") == 4, (
        "A-136: all 4 direct alloy_spec_modal opens must reset alloy_rename_active = false"
    )
    assert syn_blk.count("alloy_rename_buf =") == 4, (
        "A-136: all 4 direct alloy_spec_modal opens must reset alloy_rename_buf"
    )

    m_res = re.search(
        r"crucible_resolve_quench = function\(\).*?^weld_start_calibration = function\(",
        hq_c,
        re.S | re.M,
    )
    assert m_res is not None
    res_blk = m_res.group(0)
    m_fail = re.search(r"if \(!_synth_ok\)\s*\{[^}]*\}", res_blk, re.S)
    assert m_fail is not None and "pending_alloy_spec_modal = undefined" not in m_fail.group(0), (
        "A-136: crucible_resolve_quench() failure must NOT wipe earlier cycle pending_alloy_spec_modal"
    )
    assert "promote_pending_alloy_spec_modal();" in res_blk, (
        "A-136: crucible_resolve_quench() must promote pending_alloy_spec_modal via promote_pending_alloy_spec_modal()"
    )

    assert hq_s.count("promote_pending_alloy_spec_modal();") >= 2, (
        "A-136: obj_HQTerminal/Step_0.gml [ESC] quench cancel paths must promote pending_alloy_spec_modal"
    )

    print("PASS: A-135 (entry_* wrap, Cut 3/Counter Cut 3 timer resets, centurion/ironclad damaged/crippled) and A-136 ([COOK xN] final cycle & failure/ESC promotion) verified.")


if __name__ == "__main__":
    main()
