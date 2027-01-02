#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-188 and A-190:
  - A-188:
      1) mass_produce_certified_blueprint() propagates _copy_is_x / is_apex_x,
         +1 Move, +1 AP, +0.25 DMG, and "APEX-X" pedigree for alloy_hephaestus_apex.
      2) Stage 6 Rollout header ("SUBMIT PROTOTYPE TO ONE SUPERPOWER...") renders >= 0.72.
      3) OWNED METALS RACK separates _mn_draw (_my_box + 1) from _io_str (_my_box + 13),
         clamps _io_sc uniformly, and keeps _mn_sc / _io_sc <= 0.72 cap with clean spacing.
      4) patron_summons_modal consumes _raw_click = false; _click = false; on clicks.
  - A-190:
      1) trial_showcase _ts_ui_blocked guards against _siege_modal_open, _game_over_open,
         showing_victory_modal, and showing_retire_modal (matched in Step_0.gml);
         Draw_64.gml consumes _raw_click/_click/_ts_click and delegates [ESC] to Step_0.gml.
      2) Stage 0-3 Aura Halo and Stage 0 Ricochet Telemetry include _ts.mech_grade == "X".
      3) Zero sub-0.72 text scales remain inside trial_showcase Draw_64.gml.
"""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent


def read_text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def check_pure_ascii_and_balance(rel: str) -> str:
    txt = read_text(rel)
    bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad, f"{rel} contains non-Latin-1 char U+{bad[0][1]:04X} at {bad[0][0]}"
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
            f"{rel}: unbalanced {op}/{cl} ({code.count(op)} vs {code.count(cl)})"
        )
    return txt


def main() -> None:
    gm_c = check_pure_ascii_and_balance("objects/obj_GameManager/Create_0.gml")
    hq_s = check_pure_ascii_and_balance("objects/obj_HQTerminal/Step_0.gml")
    hq_d = check_pure_ascii_and_balance("objects/obj_HQTerminal/Draw_64.gml")

    # --- A-188 (1): mass_produce_certified_blueprint X-Tier stat propagation ---
    m_mp = re.search(r"mass_produce_certified_blueprint = function\(_bp_idx\).*?\n\};", gm_c, re.S)
    assert m_mp is not None, "Missing mass_produce_certified_blueprint()"
    mp_blk = m_mp.group(0)
    for req in (
        'var _copy_is_x = (variable_struct_get(_bp, "is_apex_x") == true) || (_bp.alloy_id == "alloy_hephaestus_apex");',
        'if (_copy_is_x) _copy_grade = "X";',
        "is_apex_x: _copy_is_x,",
        "(_copy_is_x ? 1 : 0)",
        "(_copy_is_x ? 0.25 : 0.0)",
        'pedigree_rating: _copy_is_x ? "APEX-X" : "MASS-PROD"',
    ):
        assert req in mp_blk, f"A-188: mass_produce_certified_blueprint missing {req}"

    # --- A-188 (2): Stage 6 Rollout header scale >= 0.72 ---
    assert 'draw_text_transformed(_sx0 + 10, _mw_y + 226, "SUBMIT PROTOTYPE TO ONE SUPERPOWER FOR LIVE ADOPTION TRIALS:", 0.72, 0.72, 0);' in hq_d

    # --- A-188 (3): OWNED METALS RACK spacing and uniform _io_sc clamp ---
    m_rack = re.search(r"4-Category Owned-Metals Rack.*?Action: Purge & Execute", hq_d, re.S)
    assert m_rack is not None, "Missing OWNED METALS RACK block"
    rack_blk = m_rack.group(0)
    assert "var _mn_sc = min(0.72, 108 / max(1, string_width(_mn_draw)));" in rack_blk
    assert "draw_text_transformed(_mx_box + 30, _my_box + 1, _mn_draw, _mn_sc, _mn_sc, 0);" in rack_blk
    assert "var _io_sc = min(0.72, 108 / max(1, string_width(_io_str)));" in rack_blk
    assert "draw_text_transformed(_mx_box + 30, _my_box + 13, _io_str, _io_sc, _io_sc, 0);" in rack_blk

    # --- A-188 (4): patron_summons_modal click consumption ---
    m_pat = re.search(r"if \(variable_instance_exists\(id, \"patron_summons_modal\"\).*?\n\}", hq_d, re.S)
    assert m_pat is not None
    assert m_pat.group(0).count("_raw_click = false;") >= 3

    # --- A-190 (1): Step_0 & Draw_64 modal guards, click consumption, single ESC ---
    assert "!_ts_step_siege && !_ts_step_go && !showing_victory_modal && !showing_retire_modal" in hq_s
    assert "!title_screen_active && !showing_victory_modal && !showing_retire_modal && variable_instance_exists(id, \"trial_showcase\")" in hq_s

    m_ts = re.search(r'if \(variable_instance_exists\(id, "trial_showcase"\) && trial_showcase\.active\) \{.*?\n\}', hq_d, re.S)
    assert m_ts is not None, "Missing trial_showcase Draw_64 block"
    ts_blk = m_ts.group(0)

    for tok in (
        "_siege_modal_open || _game_over_open || showing_victory_modal || showing_retire_modal",
        "if (!_ts_ui_blocked) {\n        _raw_click = false;\n        _click = false;\n    }",
    ):
        assert tok in ts_blk, f"A-190: trial_showcase missing {tok}"
    assert "keyboard_check_pressed(vk_escape)" not in ts_blk, "A-190: Draw_64 trial_showcase must not poll vk_escape"
    assert ts_blk.count("_raw_click = false; _click = false; _ts_click = false;") >= 8

    # --- A-190 (2): X-Tier Aura Halo & Ricochet telemetry ---
    assert 'if (_ts.mech_grade == "X" || _ts.mech_grade == "S" || _ts.mech_grade == "A")' in ts_blk
    assert '_ts.mech_grade == "X" || _ts.mech_grade == "S" || _ts.mech_grade == "A"' in ts_blk

    # --- A-190 (3): Zero sub-0.72 text scales inside trial_showcase ---
    for idx, line in enumerate(ts_blk.splitlines(), 1):
        if "draw_text" in line:
            for m in re.finditer(r"\b0\.([0-6]\d|7[01])\b", line):
                raise AssertionError(f"A-190: sub-0.72 scale 0.{m.group(1)} in trial_showcase line {idx}: {line.strip()}")

    print("[PASS] A-188 & A-190 X-Tier MP, Owned Metals Rack, Stage-6 scale, and trial_showcase guards/scales verified.")


if __name__ == "__main__":
    main()
