#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-103 and A-104:
  - A-103:
      1) scr_draw_animated_mobile_suit.gml strips _entry_flight/_entry_charge
         suffixes, resolves "entry_flight" and "entry_charge" (with PMC lineage
         aliases + boost/walk fallback), and excludes idle weapon/shield stamps
         when _action_spr != -1 on guard/block/evade/dodge/entry_flight/entry_charge.
      2) obj_BattleManager/Create_0.gml shifts Phase 0 windup transition to
         _t == 15 (after _t == 14 entry completion) and drives "entry_flight" /
         "entry_charge" during timer <= 14 in draw_battle_cinematic_stage().
  - A-104:
      1) obj_HQTerminal/Draw_64.gml passes full _inc struct + livery_col to
         scr_draw_animated_mobile_suit() in Contracts Phase 1 Static Audit.
      2) Certified Blueprint entries in Contracts _mechs preserve weapons,
         part_composition, custom_paint_color, is_player_custom, and grade/net_power/boost_speed
         fallbacks.
      3) Stage-6 Rollout [SUBMIT] and Guided Step-4 reuse build_trial_showcase_payload()
         so weapons, part_composition, power_output, and mech_col are preserved.
"""
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_pure_ascii_and_balance(rel_path):
    txt = read_text(rel_path)
    bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 127]
    assert not bad, f"{rel_path} contains non-ASCII char U+{bad[0][1]:04X} at index {bad[0][0]}"
    # Strip GML comments and strings before checking brace/paren/bracket balance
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
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for gf in gml_files:
        check_pure_ascii_and_balance(gf)

    anim = read_text("scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # A-103 checks
    assert '"_entry_flight", "_entry_charge"' in anim, "Missing entry suffixes in _strip_sufs"
    assert '_state == "entry_flight" || _state == "entry_charge"' in anim, (
        "Missing entry_flight/entry_charge branch in scr_draw_animated_mobile_suit"
    )
    assert "scr_ms_resolve_pmc_sprite_base(" in anim, "Missing shared PMC lineage helper"
    assert "_has_bespoke_pose_spr" in anim and "!_has_bespoke_pose_spr" in anim, (
        "Pass 1 & Pass 3 must suppress idle weapon/shield stamps on bespoke guard/evade/entry poses"
    )
    for pose in ('"guard"', '"block"', '"evade"', '"dodge"', '"entry_flight"', '"entry_charge"'):
        assert pose in anim, f"Missing pose exclusion {pose} in scr_draw_animated_mobile_suit"

    m_step = re.search(
        r"step_battle_cinematic_tick = function\(\).*?\n\};",
        bm_c,
        re.S,
    )
    assert m_step is not None
    step_blk = m_step.group(0)
    assert "if (_t == 15)" in step_blk, "Windup transition must fire at _t == 15 after _t == 14 entry"
    assert "if (_t == 12)" not in step_blk, "Stale _t == 12 windup transition still present"

    m_stage = re.search(
        r"draw_battle_cinematic_stage = function\(\).*?\n\};",
        bm_c,
        re.S,
    )
    assert m_stage is not None
    stage_blk = m_stage.group(0)
    assert 'battle_cinematic.atk_entry_mode == "ADVANCED_FLIGHT") ? "entry_flight" : "entry_charge"' in stage_blk
    assert 'battle_cinematic.def_entry_mode == "ADVANCED_FLIGHT") ? "entry_flight" : "entry_charge"' in stage_blk
    assert '"boost", -1,' not in stage_blk, "ADVANCED_FLIGHT entry afterimages must use entry_flight, not boost"

    # A-104 checks
    assert 'scr_draw_animated_mobile_suit(_inc, _col2_x + _col2_w - 75, _cmp_y + 98, 0.65, -1, "idle", -1, variable_struct_get(_inc, "livery_col") ?? c_white, "front")' in hq_d, (
        "Contracts Phase 1 Static Audit must pass _inc struct and livery_col"
    )
    assert "scr_draw_animated_mobile_suit(_inc.id, _col2_x + _col2_w - 75" not in hq_d

    m_cert = re.search(
        r"for \(var cbi = 0; cbi < array_length\(_gm\.certified_blueprints\); cbi\+\+\).*?array_push\(_mechs, \{.*?\}\);",
        hq_d,
        re.S,
    )
    assert m_cert is not None, "Could not locate certified_blueprints copy loop"
    cert_blk = m_cert.group(0)
    for fld in ("weapons:", "part_composition:", "custom_paint_color:", "is_player_custom: true", "net_power", "boost_speed"):
        assert fld in cert_blk, f"Certified Blueprint _mechs entry missing {fld}"

    assert "var _last_pay = build_trial_showcase_payload(_last_m);" in hq_d, (
        "Stage-6 Rollout [SUBMIT] must reuse build_trial_showcase_payload(_last_m)"
    )
    assert "var _p_sm = build_trial_showcase_payload(_fm_m);" in hq_d, (
        "Guided Step-4 Trial CTA must reuse build_trial_showcase_payload(_fm_m)"
    )

    print("PASS: A-103 & A-104 entry choreography and trial/incumbent overlay parity verified.")


if __name__ == "__main__":
    main()
