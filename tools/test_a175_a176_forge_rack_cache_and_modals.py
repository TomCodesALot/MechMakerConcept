#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-175 and A-176:
  - A-175 (Forge CENTRIFUGE Purity Reset, crucible_vent_count Cache/Save, Rack Raw Lookup & P1..P3 Presets):
      1) CENTRIFUGE imbalance calls crucible_reset_batch_purity() instead of hardcoding 1.0x.
      2) crucible_vent_count is mirrored in GameManager.hq_state_cache, sync_hq_state_cache(),
         restore_from_hq_state_cache(), and scr_save_system.gml pack/unpack (+ legacy reset).
      3) crucible_get_owned_metals_by_category() uses obj_GameManager.get_raw_material().
      4) P1..P3 Codex presets delegate to crucible_load_codex_recipe(_pr_item).
  - A-176 (7 Late-Modal Occlusion Guards, Double-ESC Removal, Click Consumption & War Ledger Scales):
      1) All 7 late-drawn modals include !title_screen_active && !show_settings_modal && save_modal_mode == "" && !scr_vn_is_active().
      2) patron_summons_modal and field_guide_open no longer poll keyboard_check_pressed(vk_escape) in Draw_64.gml.
      3) All 7 late-drawn modals consume _raw_click = false; _click = false;.
      4) War Ledger text clamps use uniform x/y scales >= 0.72 without X-only squish.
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
    assert not bad, f"{rel_path} contains non-ASCII char U+{bad[0][1]:04X} at {bad[0][0]}"
    stack = []
    pairs = {"(": ")", "[": "]", "{": "}"}
    closing = {")": "(", "]": "[", "}": "{"}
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
        if ch in pairs:
            stack.append(ch)
        elif ch in closing:
            assert stack and stack[-1] == closing[ch], f"{rel_path}: unbalanced '{ch}' at {i}"
            stack.pop()
        i += 1
    assert not stack, f"{rel_path}: unclosed delimiters {stack}"


def test_a175_forge_and_cache():
    gm_c = read_text("objects/obj_GameManager/Create_0.gml")
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")
    sav = read_text("scripts/scr_save_system/scr_save_system.gml")

    # 1. CENTRIFUGE imbalance restores baseline via crucible_reset_batch_purity()
    m_cent = re.search(r'if \(quench_mode == "CENTRIFUGE"\).*?\n    \}', hq_c, re.S)
    assert m_cent is not None, "Missing CENTRIFUGE branch in crucible_resolve_quench()"
    cent_blk = m_cent.group(0)
    assert "crucible_reset_batch_purity();" in cent_blk, "A-175: CENTRIFUGE imbalance must call crucible_reset_batch_purity()"
    assert "refinery_purity_mult = 1.0;" not in cent_blk, "A-175: CENTRIFUGE imbalance must not hardcode refinery_purity_mult = 1.0"

    # 2. crucible_vent_count mirrored in hq_state_cache and scr_save_system
    assert gm_c.count("crucible_vent_count: 0") >= 2, "A-175: crucible_vent_count missing from GameManager hq_state_cache / reset_hq_state_cache"
    m_sync = re.search(r"sync_hq_state_cache = function\(\).*?\n\};", hq_c, re.S)
    m_rest = re.search(r"restore_from_hq_state_cache = function\(\).*?\n\};", hq_c, re.S)
    assert m_sync and "crucible_vent_count:" in m_sync.group(0), "A-175: sync_hq_state_cache() missing crucible_vent_count"
    assert m_rest and "crucible_vent_count" in m_rest.group(0), "A-175: restore_from_hq_state_cache() missing crucible_vent_count"
    assert sav.count("crucible_vent_count") >= 7, "A-175: scr_save_system.gml must pack/unpack/reset crucible_vent_count"

    # 3. crucible_get_owned_metals_by_category uses get_raw_material()
    m_rack = re.search(r"crucible_get_owned_metals_by_category = function\(_cat_idx\).*?\n\};", hq_c, re.S)
    assert m_rack is not None
    rack_blk = m_rack.group(0)
    assert "obj_GameManager.get_raw_material(_mid)" in rack_blk
    assert "obj_GameManager.get_raw_material(_pid)" in rack_blk
    assert "variable_struct_get(obj_GameManager.inventory.raw_materials" not in rack_blk

    # 4. P1..P3 presets delegate Codex structs to crucible_load_codex_recipe()
    m_pr = re.search(r"for \(var pr = 0; pr < 3; pr\+\+\).*?\n        \}", hq_d, re.S)
    assert m_pr is not None
    assert "crucible_load_codex_recipe(_pr_item);" in m_pr.group(0)
    print("[PASS] A-175 Forge purity, crucible_vent_count cache/save, rack lookup & P1..P3 presets verified.")


def test_a176_modal_guards_and_war_ledger():
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # 1. 7 late modals guarded against Title/Settings/Save/VN overlays
    req_guard = '!title_screen_active && !show_settings_modal && save_modal_mode == "" && !scr_vn_is_active()'
    late_modals = [
        ("pending_peace_settlement", r"if \(instance_exists\(obj_FactionManager\)[^\n]*pending_peace_settlement[^\n]*\)"),
        ("patron_summons_modal", r"if \(variable_instance_exists\(id, \"patron_summons_modal\"\)[^\n]*\)"),
        ("subcontract_modal_bp_id", r"if \(variable_instance_exists\(id, \"subcontract_modal_bp_id\"\)[^\n]*\)"),
        ("hq_strike_modal_corp_id", r"if \(variable_instance_exists\(id, \"hq_strike_modal_corp_id\"\)[^\n]*\)"),
        ("pending_foundry_audit", r"if \(instance_exists\(obj_GameManager\)[^\n]*pending_foundry_audit[^\n]*\)"),
        ("pending_sol_peace_conference", r"if \(instance_exists\(obj_FactionManager\)[^\n]*pending_sol_peace_conference[^\n]*\)"),
        ("field_guide_open", r"if \(variable_instance_exists\(id, \"field_guide_open\"\)[^\n]*\)"),
    ]
    for name, pat in late_modals:
        m = re.search(pat, hq_d)
        assert m is not None, f"A-176: missing late modal guard for {name}"
        assert req_guard in m.group(0), f"A-176: {name} missing overlay guard ({req_guard})"

    # 2. No vk_escape polling inside Draw_64.gml for patron_summons_modal or field_guide_open, and click consumption present
    m_pat_blk = re.search(r"if \(variable_instance_exists\(id, \"patron_summons_modal\"\).*?\n\}\n", hq_d, re.S)
    m_fg_blk = re.search(r"if \(variable_instance_exists\(id, \"field_guide_open\"\).*?\n\}\n", hq_d, re.S)
    assert m_pat_blk and "keyboard_check_pressed(vk_escape)" not in m_pat_blk.group(0)
    assert m_fg_blk and "keyboard_check_pressed(vk_escape)" not in m_fg_blk.group(0)
    assert m_pat_blk.group(0).count("_raw_click = false;") >= 3
    assert m_fg_blk.group(0).count("_raw_click = false;") >= 3

    for marker in (
        r"// INTERACTIVE PEACE SETTLEMENT MODAL.*?// BEAT 4->5",
        r"// PASS H: SUB-CONTRACTING CARTEL MODAL.*?// A-032: CORPORATE HQ STRIKE",
        r"// A-032: CORPORATE HQ STRIKE.*?// PASS H: BLACK-MARKET SALVAGE AUCTION",
        r"// PASS J: FOUNDRY COMPLIANCE AUDIT.*?// PASS M: SOL PEACE",
        r"// PASS M: SOL PEACE.*?// PASS I: \[\?\] TACTICAL",
    ):
        mb = re.search(marker, hq_d, re.S)
        assert mb is not None, f"Missing block {marker}"
        assert mb.group(0).count("_raw_click = false;") >= 2 and "_click = false;" in mb.group(0)

    # 3. War Ledger uniform scales >= 0.72
    m_wl = re.search(r"// HOI4-STYLE SOL WAR LEDGER MODAL.*?// INTERACTIVE PEACE SETTLEMENT MODAL", hq_d, re.S)
    assert m_wl is not None
    wl = m_wl.group(0)
    assert "min(0.72, 190 /" not in wl
    assert "min(0.74, (_tc_w - 24) /" not in wl
    assert "min(0.78, (_wlw - 64) /" not in wl
    assert "min(0.84, (_wlw - 280) /" not in wl
    assert "min(0.72, (_wlw - 64) /" not in wl
    assert "var _th_sc = clamp(" in wl
    assert "var _gs_sc = clamp(" in wl
    assert "var _vp_sc = clamp(" in wl
    print("[PASS] A-176 late-modal guards, vk_escape cleanup, click consumption & War Ledger scales verified.")


def main():
    for path in (
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "scripts/scr_save_system/scr_save_system.gml",
    ):
        check_pure_ascii_and_balance(path)
    test_a175_forge_and_cache()
    test_a176_modal_guards_and_war_ledger()
    print("=== ALL A-175 / A-176 CHECKS PASSED ===")


if __name__ == "__main__":
    main()
