#!/usr/bin/env python3
"""Regression tests for A-183 (Mining Overhaul, Sphere Gate, Escort Lockout, Techs) and A-191 (Batch Queue Accounting)."""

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

    # Check balanced braces and parens outside strings/comments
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
        errors.append(f"{rel_path}: unbalanced delimiters brace={brace}, paren={paren}")


def extract_gml_function_body(src, fn_name):
    m = re.search(rf"{re.escape(fn_name)}\s*=\s*function\([^)]*\)\s*\{{([\s\S]*?)\n\}};", src)
    return m.group(1) if m else ""


def main():
    errors = []

    gml_files = [
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_BattleManager/Draw_64.gml",
        "objects/obj_NemesisManager/Create_0.gml",
        "scripts/scr_research_tree_system/scr_research_tree_system.gml",
        "scripts/scr_save_system/scr_save_system.gml",
    ]
    for gf in gml_files:
        check_latin1_and_balance(gf, errors)

    gm = read_text("objects/obj_GameManager/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")
    bm_d = read_text("objects/obj_BattleManager/Draw_64.gml")
    nm = read_text("objects/obj_NemesisManager/Create_0.gml")
    rs = read_text("scripts/scr_research_tree_system/scr_research_tree_system.gml")
    ss = read_text("scripts/scr_save_system/scr_save_system.gml")

    # A-183: 1) Daily Extraction Cap + Persistence
    for tok in ("daily_extractions_used = 0", "daily_extractions_max = 3"):
        if gm.count(tok) < 3:
            errors.append(f"A-183: Expected >= 3 occurrences of '{tok}' in GameManager (init, end_turn, reset_campaign_state)")
    if "daily_extractions_used" not in ss or "daily_extractions_max" not in ss:
        errors.append("A-183: scr_save_system.gml must save/load daily_extractions_used and daily_extractions_max")
    if "EXTRACTIONS:" not in hq_d or "SHIP:" not in hq_d:
        errors.append("A-183: HQTerminal Mining header must display EXTRACTIONS: X/3 and SHIP sphere")

    # A-183: 2) Hephaestus Sphere Gate & Autonomous Drone Miners + Multi-Node Array
    can_ext = extract_gml_function_body(gm, "can_extract_node")
    ext_fn = extract_gml_function_body(gm, "extract_node_storage")
    sph_fn = extract_gml_function_body(gm, "is_node_in_hephaestus_sphere")
    if not can_ext or not ext_fn or not sph_fn:
        errors.append("A-183: Missing can_extract_node / extract_node_storage / is_node_in_hephaestus_sphere")
    else:
        if "tech_ind_multi_node_array" not in can_ext or "tech_ind_autonomous_drones" not in can_ext:
            errors.append("A-183: can_extract_node() must gate on tech_ind_multi_node_array and tech_ind_autonomous_drones")
        if "SHIP NOT IN SPHERE" not in can_ext:
            errors.append("A-183: can_extract_node() must expose SHIP NOT IN SPHERE reason/badge")
        if "can_extract_node" not in ext_fn or "daily_extractions_used" not in ext_fn:
            errors.append("A-183: extract_node_storage() must enforce can_extract_node() and increment daily_extractions_used")
        if "escort_bonus_used" not in ext_fn:
            errors.append("A-183: extract_node_storage() must support +1 escort bonus extraction without infinite clicks")

    # A-183: 3) Escort Name Display & Competitor Lockout -> Node Defense Raid
    esc_fn = extract_gml_function_body(gm, "get_node_escort_mech_name")
    if not esc_fn or "deployable_mechs" not in esc_fn:
        errors.append("A-183: Missing get_node_escort_mech_name() resolving real mech name from deployable_mechs")
    if "get_node_escort_mech_name" not in hq_d or "get_node_escort_mech_name" not in nm:
        errors.append("A-183: HQTerminal and NemesisManager must display get_node_escort_mech_name() instead of raw mech_uni_* ID")

    eval_fn = extract_gml_function_body(gm, "evaluate_rival_corporations_turn")
    if "_has_p_escort" not in eval_fn or "CORPORATE_SHADOW_RAID" not in eval_fn:
        errors.append("A-183: evaluate_rival_corporations_turn() must lock out silent seizure of escorted player nodes and trigger CORPORATE_SHADOW_RAID")
    if "resolve_node_raid_outcome" not in gm or "resolve_node_raid_outcome" not in bm_d:
        errors.append("A-183: resolve_node_raid_outcome() must be defined in GameManager and wired into BattleManager/Draw_64.gml")

    # A-183: 4) Two Tech Tree Upgrades in INDUSTRY branch
    for tid, tname in (
        ("tech_ind_multi_node_array", "Multi-Node Extraction Array"),
        ("tech_ind_autonomous_drones", "Autonomous Drone Miners"),
    ):
        if tid not in rs or tname not in rs:
            errors.append(f"A-183: Missing {tid} ({tname}) in scr_research_tree_system.gml")

    # A-191: Foundry Batch Queue vs Contract Orders Accounting
    fab_st = extract_gml_function_body(gm, "get_fab_bays_status")
    q_batch = extract_gml_function_body(gm, "queue_foundry_batch")
    if "queue_count: array_length(_orders)" not in fab_st:
        errors.append("A-191: get_fab_bays_status() must set queue_count: array_length(_orders)")
    if "_player_q_cnt" not in q_batch or '"CONTRACT_ORDER"' not in q_batch:
        errors.append("A-191: queue_foundry_batch() must count only non-CONTRACT_ORDER entries for 3-slot cap")

    if errors:
        print("FAIL:")
        for e in errors:
            print(" -", e)
        return 1

    print("PASS: A-183 Mining Overhaul & A-191 Batch Queue Accounting verified cleanly.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
