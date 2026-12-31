#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-173 and A-174:
  - A-173 (Forge Purity Reset, New Campaign Refinery Reset & Procedural Slag Batch Consumption):
      1) crucible_reset_batch_purity() restores refinery_purity_mult to active
         refinery_method_idx baseline (1.0 / 1.12 / 1.25) and resets crucible_vent_count = 0.
      2) crucible_purge_hopper() and all poured/destroyed paths of crucible_execute_synthesis()
         call crucible_reset_batch_purity().
      3) reset_hq_ui_state() resets refinery_method_idx = 0, refinery_purity_mult = 1.0,
         and crucible_vent_count = 0 before sync_hq_state_cache().
      4) Procedural Slag failure in crucible_execute_synthesis() calls crucible_clear_batch()
         instead of crucible_purge_hopper(), preventing free rare-ore refund + slag exploit.
  - A-174 (War Ledger [AUDIENCE] Click-Through Consumption & >= 0.72 Font Scales):
      1) War Ledger [CLOSE], [AUDIENCE], and modal tail consume _raw_click = false; _click = false;.
      2) 4-Category Rack _io_str abbreviates owned >= 100 and maintains _io_sc >= 0.72.
      3) War Ledger rows/bond note, Patron Summons, and Subcontracts use >= 0.72 scales.
"""
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_pure_latin1_and_balance(rel_path):
    txt = read_text(rel_path)
    bad_l1 = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad_l1, f"{rel_path} contains non-Latin-1 char U+{bad_l1[0][1]:04X}"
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


def test_a173_forge_purity_and_slag_fix():
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")

    m_rst_fn = re.search(r"crucible_reset_batch_purity = function\(\).*?\n\};", hq_c, re.S)
    assert m_rst_fn is not None, "A-173: missing crucible_reset_batch_purity()"
    fn_txt = m_rst_fn.group(0)
    assert "refinery_method_idx" in fn_txt and "1.25" in fn_txt and "1.12" in fn_txt
    assert "crucible_vent_count = 0;" in fn_txt

    m_purge = re.search(r"crucible_purge_hopper = function\(\).*?\n\};", hq_c, re.S)
    assert m_purge is not None and "crucible_reset_batch_purity();" in m_purge.group(0), (
        "A-173: crucible_purge_hopper() must call crucible_reset_batch_purity()"
    )

    m_syn = re.search(r"crucible_execute_synthesis = function\(\).*?\n\};", hq_c, re.S)
    assert m_syn is not None, "Missing crucible_execute_synthesis()"
    syn_txt = m_syn.group(0)
    assert syn_txt.count("crucible_reset_batch_purity();") >= 8, (
        "A-173: crucible_execute_synthesis() must restore purity on all pour/failure/breach paths"
    )

    m_fail = re.search(r"if \(_discovery\.is_failure\).*?\n\s*\} else \{", syn_txt, re.S)
    assert m_fail is not None, "Missing _discovery.is_failure branch"
    fail_txt = m_fail.group(0)
    assert "crucible_clear_batch();" in fail_txt, "A-173: procedural Slag failure must call crucible_clear_batch()"
    assert "crucible_purge_hopper();" not in fail_txt, "A-173: procedural Slag failure must not refund ore via crucible_purge_hopper()"

    m_ui_rst = re.search(r"reset_hq_ui_state = function\(\).*?\n\};", hq_c, re.S)
    assert m_ui_rst is not None
    ui_rst_txt = m_ui_rst.group(0)
    for token in ("refinery_method_idx = 0;", "refinery_purity_mult = 1.0;", "crucible_vent_count = 0;"):
        assert token in ui_rst_txt, f"A-173: reset_hq_ui_state() missing {token}"
    assert ui_rst_txt.index("crucible_vent_count = 0;") < ui_rst_txt.index("sync_hq_state_cache();")
    print("[PASS] A-173 Forge purity reset & Slag consumption verified.")


def test_a174_ledger_clickthrough_and_scales():
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # 1. Rack card _io_sc >= 0.72
    m_rack = re.search(r'var _io_own_s = .*?var _io_sc = 0\.72;', hq_d, re.S)
    assert m_rack is not None, "A-174: Rack _io_own_s / _io_sc = 0.72 fix missing"
    assert '"100+"' in m_rack.group(0)

    # 2. War Ledger [CLOSE], [AUDIENCE], and modal tail click consumption
    m_wl = re.search(
        r"// HOI4-STYLE SOL WAR LEDGER MODAL.*?// INTERACTIVE PEACE SETTLEMENT MODAL",
        hq_d,
        re.S,
    )
    assert m_wl is not None, "Could not locate War Ledger modal block"
    wl_txt = m_wl.group(0)
    m_close = re.search(r"if \(_wcl_hov && _raw_click\) \{[^\}]*\}", wl_txt)
    assert m_close is not None and "_raw_click = false;" in m_close.group(0) and "_click = false;" in m_close.group(0)
    m_aud = re.search(r"if \(_ab_hov && _raw_click\) \{[^\}]*\}", wl_txt)
    assert m_aud is not None and "_raw_click = false;" in m_aud.group(0) and "_click = false;" in m_aud.group(0)
    assert "0.66," not in wl_txt and "0.68," not in wl_txt and "0.70," not in wl_txt, (
        "A-174: War Ledger still contains sub-0.72 text scale"
    )

    # 3. Patron Summons >= 0.72
    m_pat = re.search(r"for \(var _pi = 0; _pi < 3; _pi\+\+\).*?\[STAY DARK FOR NOW", hq_d, re.S)
    assert m_pat is not None
    assert "0.70," not in m_pat.group(0) and "0.66," not in m_pat.group(0), (
        "A-174: Patron Summons still contains sub-0.72 text scale"
    )

    # 4. Subcontracts >= 0.72
    m_sub = re.search(r"PASS H: SUB-CONTRACTING CARTEL MODAL.*?A-032: CORPORATE HQ STRIKE", hq_d, re.S)
    assert m_sub is not None
    assert "0.70," not in m_sub.group(0), "A-174: Subcontracts modal still contains sub-0.72 text scale"
    print("[PASS] A-174 War Ledger click-through & >= 0.72 scales verified.")


def main():
    check_pure_latin1_and_balance("objects/obj_HQTerminal/Create_0.gml")
    check_pure_latin1_and_balance("objects/obj_HQTerminal/Draw_64.gml")
    test_a173_forge_purity_and_slag_fix()
    test_a174_ledger_clickthrough_and_scales()
    print("=== ALL A-173 / A-174 CHECKS PASSED ===")


if __name__ == "__main__":
    main()
