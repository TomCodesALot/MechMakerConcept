#!/usr/bin/env python3
"""Regression tests for A-193 (extraction_result_modal guards/clamps/resets) and A-194 (6-faction war sync, border pre-filter & alert prefix)."""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_latin1_and_balance(rel_path, errors):
    txt = read_text(rel_path)
    bad = [(i + 1, ch, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    if bad:
        errors.append(f"{rel_path}: non-Latin1 chars at {bad[:5]}")

    i = 0
    n = len(txt)
    brace = 0
    paren = 0
    in_str = False
    in_line_cmt = False
    in_blk_cmt = False
    while i < n:
        ch = txt[i]
        nxt = txt[i + 1] if i + 1 < n else ""
        if in_line_cmt:
            if ch == "\n":
                in_line_cmt = False
        elif in_blk_cmt:
            if ch == "*" and nxt == "/":
                in_blk_cmt = False
                i += 1
        elif in_str:
            if ch == "\\" and nxt:
                i += 1
            elif ch == '"':
                in_str = False
        else:
            if ch == "/" and nxt == "/":
                in_line_cmt = True
                i += 1
            elif ch == "/" and nxt == "*":
                in_blk_cmt = True
                i += 1
            elif ch == '"':
                in_str = True
            elif ch == "{":
                brace += 1
            elif ch == "}":
                brace -= 1
            elif ch == "(":
                paren += 1
            elif ch == ")":
                paren -= 1
        i += 1
    if brace != 0 or paren != 0:
        errors.append(f"{rel_path}: unbalanced delimiters brace={brace} paren={paren}")


def slice_between(src, start_marker, end_marker):
    s = src.find(start_marker)
    assert s != -1, f"Missing start marker: {start_marker}"
    e = src.find(end_marker, s)
    assert e != -1, f"Missing end marker after {start_marker}: {end_marker}"
    return src[s:e]


def main():
    errors = []
    targets = [
        "objects/obj_HQTerminal/Step_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_GameManager/Create_0.gml",
        "scripts/scr_save_system/scr_save_system.gml",
        "objects/obj_FactionManager/Create_0.gml",
        "scripts/scr_territory_war_system/scr_territory_war_system.gml",
    ]
    for path in targets:
        check_latin1_and_balance(path, errors)

    step0 = read_text("objects/obj_HQTerminal/Step_0.gml")
    draw64 = read_text("objects/obj_HQTerminal/Draw_64.gml")
    hq_create = read_text("objects/obj_HQTerminal/Create_0.gml")
    gm_create = read_text("objects/obj_GameManager/Create_0.gml")
    save_gml = read_text("scripts/scr_save_system/scr_save_system.gml")
    fm_create = read_text("objects/obj_FactionManager/Create_0.gml")
    tw_gml = read_text("scripts/scr_territory_war_system/scr_territory_war_system.gml")

    # A-193: extraction_result_modal Step_0 guards + ESC handling
    high_prio_blk = slice_between(step0, "var _high_prio_modal =", "if (!_high_prio_modal")
    if "extraction_result_modal" not in high_prio_blk:
        errors.append("A-193: extraction_result_modal missing from _high_prio_modal in Step_0.gml")

    esc_blk = slice_between(step0, "var _esc_handled = false;", "var _hq_modal_blocked =")
    if "extraction_result_modal = undefined;" not in esc_blk:
        errors.append("A-193: extraction_result_modal ESC handler missing in Step_0.gml")

    hq_blk = slice_between(step0, "var _hq_modal_blocked =", "if (!_hq_modal_blocked)")
    if "extraction_result_modal" not in hq_blk:
        errors.append("A-193: extraction_result_modal missing from _hq_modal_blocked in Step_0.gml")

    # A-193: Draw_64 modal gating, clamps, click consumption, and no duplicate Draw_64 vk_escape
    ext_draw_blk = slice_between(draw64, "// 8b. ORE EXTRACTION MANIFEST POPUP", "// 9. IN-ENGINE TUTORIAL")
    if "!showing_victory_modal && !showing_retire_modal" not in ext_draw_blk:
        errors.append("A-193: Draw_64 extraction_result_modal missing !showing_victory_modal && !showing_retire_modal")
    if "_hdr_max_w = _emw - 118" not in ext_draw_blk:
        errors.append("A-193: Draw_64 extraction_result_modal header width clamp missing")
    if "_lbl_max_w = max(80, _emw - 116 - _q_w)" not in ext_draw_blk:
        errors.append("A-193: Draw_64 extraction_result_modal item label width clamp missing")
    if "keyboard_check_pressed(vk_escape)" in ext_draw_blk:
        errors.append("A-193: Draw_64 extraction_result_modal should not duplicate Step_0 vk_escape polling")

    # A-193: resets across HQTerminal, GameManager, and scr_save_system
    reset_hq_blk = slice_between(hq_create, "reset_hq_ui_state = function()", "sync_hq_state_cache();")
    if "extraction_result_modal = undefined;" not in reset_hq_blk:
        errors.append("A-193: reset_hq_ui_state() missing extraction_result_modal = undefined;")
    reset_gm_blk = slice_between(gm_create, "reset_campaign_state = function(", "inventory.deployable_mechs = [];")
    reset_gm_tail = gm_create[gm_create.find("daily_extractions_used = 0;") : gm_create.find("daily_extractions_used = 0;") + 300]
    if "last_extraction_report = undefined;" not in reset_gm_tail:
        errors.append("A-193: reset_campaign_state() missing last_extraction_report = undefined;")
    if "obj_HQTerminal.extraction_result_modal = undefined;" not in save_gml:
        errors.append("A-193: scr_load_game() missing obj_HQTerminal.extraction_result_modal = undefined;")

    # A-194: 6-faction territory_control sum, border pre-filter, toast & alert prefix preservation
    sim_war_blk = slice_between(fm_create, "simulate_war_turn = function()", "pitch_mass_production_replacement = function(")
    for token in ("_astran_pwr", "_martian_pwr", "_brk_e", "_brk_f", "_astran_pct", "_martian_pct", "_cap_toast"):
        if token not in sim_war_blk:
            errors.append(f"A-194: simulate_war_turn() missing {token}")
    if "+ _astran_pct + _martian_pct;" not in sim_war_blk:
        errors.append("A-194: _total_factions must include _astran_pct + _martian_pct")

    skirm_blk = slice_between(tw_gml, "function scr_territory_resolve_ai_skirmishes()", "function scr_territory_simulate_faction_clash()")
    cand_pre = skirm_blk.split("_target_candidates")[0]
    if "_has_hostile_nb" not in cand_pre:
        errors.append("A-194: scr_territory_resolve_ai_skirmishes() missing _has_hostile_nb pre-filter")

    turn_war_blk = slice_between(gm_create, "if (current_turn % 4 == 0) {", "scr_brig_process_turn();")
    if 'string_copy(_shift_rep, 1, 2) == "! "' not in turn_war_blk:
        errors.append("A-194: end_turn() must preserve leading '! ' alert prefix on last_shift_report")

    if errors:
        for e in errors:
            print("FAIL:", e)
        return 1

    print("PASS: A-193 extraction_result_modal guards/clamps/resets & A-194 6-faction war sync verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
