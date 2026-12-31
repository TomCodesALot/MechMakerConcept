#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-170 and A-171:
  - A-170 (Leader Office Auction Click-Through, Tab Reset, Uniform Scaling & Standing Reconciliation):
      1) audience_faction_id modal guard includes !auction_drawer_open, !show_settings_modal,
         save_modal_mode == "", !field_guide_open, !title_screen_active, !scr_vn_is_active(),
         and consumes _raw_click = false.
      2) auction_drawer_open modal guard includes !title_screen_active, !scr_vn_is_active(),
         !show_settings_modal, save_modal_mode == "", !field_guide_open, and consumes _raw_click = false.
      3) audience_last_fid != _afid resets audience_right_tab = 0.
      4) Header/Agenda/Deal Panel draw_text_transformed calls use uniform X/Y scaling.
      5) obj_FactionManager.get_relationship_breakdown(_fid) reconciles _factor_sum vs
         get_standing(_fid) with "Diplomatic & Battlefield History".
  - A-171 (Forge Master PSI/== Parity, Single-Toast Vent, Fine Vent Purity & >= 0.72 Rack/Plaque):
      1) _canon_defs in crucible_execute_synthesis() uses p1: 7500/1400/1000 and p0: 100 for
         Aerosteel/Lunar, matching Draw_64.gml and scr_alloy_get_target_window().
      2) Master Formulas 2-8 in Draw_64.gml use exact == stoichiometry and _no_dop_ui.
      3) crucible_vent(_heat_drop = 300.0) applies crucible_vent_count / -0.08 purity and emits
         a single toast without duplicate toast in Draw_64.gml; -200 fine vent applies -0.02 purity.
      4) Volatility cause, 4-Category Rack cards, Quench/Dopant strips, and Plaque lines use
         >= 0.72 uniform scaling with zero X-only squish.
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
    files = [
        "objects/obj_FactionManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "scripts/scr_alloy_discovery_codex/scr_alloy_discovery_codex.gml",
    ]
    for path in files:
        check_pure_latin1_and_balance(path)

    fm_c = read_text(files[0])
    hq_c = read_text(files[1])
    hq_d = read_text(files[2])
    cod = read_text(files[3])

    # --- A-170 checks ---
    m_aud = re.search(
        r'// PASS E: CIVILIZATION-STYLE FULL-SCREEN FACTION LEADER OFFICE.*?(?=// PASS H: SUB-CONTRACTING)',
        hq_d,
        re.S,
    )
    assert m_aud is not None, "A-170: could not locate Leader Office block"
    aud_blk = m_aud.group(0)
    for req_guard in (
        "!auction_drawer_open",
        "!show_settings_modal",
        'save_modal_mode == ""',
        "!field_guide_open",
        "!title_screen_active",
        "!scr_vn_is_active()",
        "audience_right_tab = 0;",
        "_raw_click = false;",
    ):
        assert req_guard in aud_blk, f"A-170: Leader Office missing '{req_guard}'"

    # Verify no X-only scaling remains in Leader Office block
    xonly_aud = re.findall(
        r"draw_text_transformed\([^\n]*\bmin\([^\n]*\),\s*0\.\d+\s*,\s*0\s*\)",
        aud_blk,
    )
    assert not xonly_aud, f"A-170: X-only draw_text_transformed in Leader Office: {xonly_aud}"

    m_auc = re.search(
        r'// PASS H: BLACK-MARKET SALVAGE AUCTION DRAWER.*?(?=// PASS J: FOUNDRY COMPLIANCE)',
        hq_d,
        re.S,
    )
    assert m_auc is not None, "A-170: could not locate Auction Drawer block"
    auc_blk = m_auc.group(0)
    for req_guard in (
        "!title_screen_active",
        "!scr_vn_is_active()",
        "!show_settings_modal",
        'save_modal_mode == ""',
        "!field_guide_open",
        "_raw_click = false;",
    ):
        assert req_guard in auc_blk, f"A-170: Auction Drawer missing '{req_guard}'"

    m_rel = re.search(r"get_relationship_breakdown = function\(_fid\).*?\n\};", fm_c, re.S)
    assert m_rel is not None, "A-170: get_relationship_breakdown not found"
    rel_blk = m_rel.group(0)
    assert "Diplomatic & Battlefield History" in rel_blk, (
        "A-170: get_relationship_breakdown must reconcile _factor_sum vs get_standing(_fid)"
    )

    # --- A-171 checks ---
    m_canon = re.search(r"var _canon_defs = \[(.*?)\];", hq_c, re.S)
    assert m_canon is not None, "A-171: _canon_defs not found"
    canon_blk = m_canon.group(1)
    assert "p1: 10000" not in canon_blk, "A-171: _canon_defs must clamp p1 to 7500 (no 10000)"
    assert 'alloy_aerosteel_flux' in canon_blk and "p0: 100" in canon_blk
    assert "p1: 7500" in canon_blk and "p1: 1400" in canon_blk and "p1: 1000" in canon_blk

    m_win = re.search(r"function scr_alloy_get_target_window\(.*?\n\}", cod, re.S)
    assert m_win is not None
    assert "if (_cw == 2 && _cc == 1 && _ctr == 0 && _cfx == 0) return { t_min: 2200, t_max: 2500, p_min: 0, p_max: 1200" in m_win.group(0)

    # UI Master Formula preview exact stoichiometry & _no_dop_ui
    m_ui_tgt = re.search(r"var _no_dop_ui = \(crucible_dopant_id == \"\"\);(.*?)var _pw_tgt = scr_alloy_get_target_window", hq_d, re.S)
    assert m_ui_tgt is not None, "A-171: UI target preview block with _no_dop_ui missing"
    ui_tgt_blk = m_ui_tgt.group(1)
    assert ">= 1" not in ui_tgt_blk and ">= 2" not in ui_tgt_blk and ">= 3" not in ui_tgt_blk, (
        "A-171: Master Formula previews in Draw_64.gml must use exact == counts, not >="
    )

    # Single-toast VENT and fine -200 purity cost
    m_vent = re.search(r"crucible_vent = function\(_heat_drop = 300\.0\).*?\n\};", hq_c, re.S)
    assert m_vent is not None
    assert "refinery_purity_mult = max(0.50, refinery_purity_mult - 0.08);" in m_vent.group(0)

    m_vbtn = re.search(r"// - VENT PRESSURE.*?// 4-Category Owned-Metals Rack", hq_d, re.S)
    assert m_vbtn is not None
    vbtn_blk = m_vbtn.group(0)
    assert 'show_toast("VENTED:' not in vbtn_blk, "A-171: VENT button must not double-toast over crucible_vent()"
    assert "refinery_purity_mult = max(0.50, refinery_purity_mult - 0.02);" in vbtn_blk, (
        "A-171: -200 fine vent must apply proportional -2% purity cost"
    )

    # Rack/Plaque >= 0.72 and zero X-only squish in Crucible UI
    m_cruc = re.search(r"if \(rd_subtab == 0\) \{(.*?)// --- SUBVIEW 1:", hq_d, re.S)
    assert m_cruc is not None
    cruc_blk = m_cruc.group(1)
    for bad_scale in ("0.68", "0.66", "0.64", "0.62", "0.70"):
        assert f", {bad_scale}, {bad_scale}" not in cruc_blk and f"min({bad_scale}," not in cruc_blk, (
            f"A-171: sub-0.72 font scale {bad_scale} still present in Crucible UI"
        )
    xonly_cruc = re.findall(
        r"draw_text_transformed\([^\n]*\bmin\([^\n]*\),\s*0\.\d+\s*,\s*0\s*\)",
        cruc_blk,
    )
    assert not xonly_cruc, f"A-171: X-only draw_text_transformed in Crucible UI: {xonly_cruc}"

    print("PASS: A-170 (Leader Office/Auction guards, tab reset, uniform scaling, standing reconciliation) and A-171 (Forge PSI/== parity, single-toast vent, -200 purity, >= 0.72 scaling) verified.")


if __name__ == "__main__":
    main()
