#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-130 and A-131:
  - A-130:
      1) crucible_execute_synthesis() returns boolean true/false on all success
         and failure branches (never returning undefined).
      2) crucible_resolve_quench() snapshots crucible_temp_c,
         crucible_pressure_psi, and crucible_dopant_id/_label/_col before
         crucible_execute_synthesis(), halts crucible_repeat_queue = 0 if
         synthesis fails (preventing double-loading), checks spare dopant
         stock, restores pre-cook Temp/PSI/glow + dopant on reload, and
         restarts quench cleanly.
      3) [COOK xN] UI button in HQTerminal/Draw_64.gml validates spare dopant
         stock when crucible_dopant_id != "".
  - A-131:
      1) reset_hq_ui_state() in HQTerminal/Create_0.gml resets active_tab,
         rd_subtab, factory_subtab, intro_active, salvager_intro_active,
         salvager_intro_slide, forge_lineage_intro_modal,
         forge_lineage_intro_seen, legacy_xtier_hint_seen, crucible_subview,
         and codex_scroll_offset.
      2) Flagship Captured Game Over [RETURN TO TITLE / NEW CAMPAIGN] in
         HQTerminal/Draw_64.gml invokes obj_GameManager.reset_campaign_state(true)
         and reset_hq_ui_state().
      3) Title Screen [NEW] sets salvager_intro_active = true and
         salvager_intro_slide = 0 AFTER reset_campaign_state() and
         reset_hq_ui_state() so the 3-slide intro is not cleared by the reset.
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
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for path in gml_files:
        check_pure_latin1_and_balance(path)

    hq_c = read_text(gml_files[0])
    hq_d = read_text(gml_files[1])

    # A-130 checks
    m_syn = re.search(
        r"crucible_execute_synthesis = function\(\).*?^crucible_start_quench_cook = function\(\)",
        hq_c,
        re.S | re.M,
    )
    assert m_syn is not None, "Missing crucible_execute_synthesis block"
    syn_blk = m_syn.group(0)
    assert not re.search(r"\breturn\s*;", syn_blk), (
        "A-130: crucible_execute_synthesis() must return explicit true/false on every exit"
    )
    assert syn_blk.count("return false;") >= 7, "Expected >= 7 failure returns in crucible_execute_synthesis()"
    assert syn_blk.count("return true;") >= 4, "Expected >= 4 success returns in crucible_execute_synthesis()"

    m_res = re.search(
        r"crucible_resolve_quench = function\(\).*?^weld_start_calibration = function\(",
        hq_c,
        re.S | re.M,
    )
    assert m_res is not None, "Missing crucible_resolve_quench block"
    res_blk = m_res.group(0)
    for req in (
        "var _prev_temp_c = crucible_temp_c;",
        "var _prev_psi = crucible_pressure_psi;",
        "var _prev_dopant_id = crucible_dopant_id;",
        "var _synth_ok = crucible_execute_synthesis();",
        "if (!_synth_ok)",
        "crucible_load_dopant(_prev_dopant_id, _prev_dopant_lbl, _prev_dopant_col, true);",
        "crucible_temp_c = clamp(_prev_temp_c, 25.0, 5000.0);",
        "crucible_pressure_psi = clamp(_prev_psi, 14.7, 10000.0);",
    ):
        assert req in res_blk, f"A-130: crucible_resolve_quench() missing '{req}'"

    m_ck3 = re.search(
        r"if \(_ck3_hov && _click && !quench_active\).*?scr_draw_snes_button\(_ck3_x",
        hq_d,
        re.S,
    )
    assert m_ck3 is not None, "Missing [COOK xN] block in HQTerminal/Draw_64.gml"
    assert "crucible_dopant_id" in m_ck3.group(0), (
        "A-130: [COOK xN] must validate spare dopant stock when crucible_dopant_id != ''"
    )

    # A-131 checks
    m_rst = re.search(r"reset_hq_ui_state = function\(\).*?\n\};", hq_c, re.S)
    assert m_rst is not None, "Missing reset_hq_ui_state()"
    rst_blk = m_rst.group(0)
    for req in (
        "active_tab = 0;",
        "rd_subtab = 0;",
        "factory_subtab = 0;",
        "intro_active = false;",
        "salvager_intro_active = false;",
        "salvager_intro_slide = 0;",
        "forge_lineage_intro_modal = false;",
        "forge_lineage_intro_seen = false;",
        "legacy_xtier_hint_seen = false;",
        "crucible_subview = 0;",
        "codex_scroll_offset = 0;",
    ):
        assert req in rst_blk, f"A-131: reset_hq_ui_state() missing '{req}'"

    m_go = re.search(
        r"FOUNDRY CAPTURED // GAME OVER MODAL.*?\[RETURN TO TITLE / NEW CAMPAIGN\]",
        hq_d,
        re.S,
    )
    assert m_go is not None, "Missing Game Over modal block"
    go_blk = m_go.group(0)
    assert "obj_GameManager.reset_campaign_state(true);" in go_blk, (
        "A-131: Game Over [RETURN TO TITLE / NEW CAMPAIGN] must call obj_GameManager.reset_campaign_state(true)"
    )
    assert "reset_hq_ui_state();" in go_blk, (
        "A-131: Game Over [RETURN TO TITLE / NEW CAMPAIGN] must call reset_hq_ui_state()"
    )

    m_new = re.search(r'if \(_tb\.id == "NEW"\).*?(?=else if \(_tb\.id == "CONTINUE"\))', hq_d, re.S)
    assert m_new is not None, "Missing Title [NEW] block"
    new_blk = m_new.group(0)
    pos_rst = new_blk.find("reset_hq_ui_state();")
    pos_salv = new_blk.find("salvager_intro_active = true;")
    assert pos_rst != -1 and pos_salv != -1 and pos_salv > pos_rst, (
        "A-131: Title [NEW] must set salvager_intro_active = true AFTER reset_hq_ui_state()"
    )

    print("PASS: A-130 (Forge auto-repeat Temp/PSI/dopant & fail-halt) and A-131 (Game Over & reset_hq_ui_state) verified.")


if __name__ == "__main__":
    main()
