#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-072 and A-076:
  - A-072 (Hangar/Step-4 trial stats, Step_0 minigame overlay guard, scr_load_game minigame reset):
      1) build_trial_showcase_payload() reads armor_rating/speed/refit weapons/reactor_ap_bonus/alloy_catalog
         and is invoked by Hangar Fleet trial buttons, Calibration Stage-6, Trial Picker, and Guided Step-4.
      2) obj_HQTerminal/Step_0.gml wraps BOTH quench_active and weld_active inside `if (!_step_quench_blocked)`,
         preventing minigame clicks/keys/timers from leaking beneath Settings, Field Guide, Save/Load, VN, or Raid modals.
      3) scr_save_system.gml scr_load_game() resets weld_active, quench_active, pending_unified_prototype,
         build_mg_react_charging, alloy_spec_modal, pending_alloy_spec_modal, alloy_rename_active, crucible_repeat_queue,
         trial_picker_mech_idx, and trial_showcase.active on load.
  - A-076 (Trial Showcase [ESC] toast/verdict guard, Title [ESC] no-op, Stage-4 >=0.72 scales & zero duplicate license copy):
      1) obj_HQTerminal/Step_0.gml [ESC] trial_showcase handler gates Stage-4 payout on verdict_timer >= 6 with toast
         feedback and emits a cancellation toast at stage < 4.
      2) obj_HQTerminal/Step_0.gml [ESC] handler includes `else if (title_screen_active) { _esc_handled = true; }`
         so pressing [ESC] on the Title Screen does not fall into cancel-SFX fallback.
      3) obj_HQTerminal/Draw_64.gml trial_showcase Stage 4 uses >= 0.72 scales across card/verdict labels and
         renders one clean `2. SELL BLUEPRINT LICENSE` line without duplicating `SELL LICENSE (0 BAYS)`.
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


def extract_braced(src, open_idx):
    depth = 0
    i = open_idx
    n = len(src)
    while i < n:
        ch = src[i]
        if ch == '"':
            i += 1
            while i < n:
                if src[i] == "\\" and i + 1 < n:
                    i += 2
                    continue
                if src[i] == '"':
                    break
                i += 1
        elif ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return src[open_idx : i + 1]
        i += 1
    return src[open_idx:]


def main():
    files = [
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Step_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "scripts/scr_save_system/scr_save_system.gml",
    ]
    for rel in files:
        check_pure_latin1_and_balance(rel)

    hq_c = read_text(files[0])
    hq_s = read_text(files[1])
    hq_d = read_text(files[2])
    save_s = read_text(files[3])

    # --- A-072 checks ---
    assert "build_trial_showcase_payload(_sel_m)" in hq_d, "A-072: Hangar Fleet trial CTA must use build_trial_showcase_payload()"
    assert "build_trial_showcase_payload(_fm_m)" in hq_d, "A-072: Guided Step-4 trial CTA must use build_trial_showcase_payload()"
    m_pay = re.search(r"build_trial_showcase_payload\s*=\s*function\(_sel_m\)\s*\{", hq_c)
    assert m_pay is not None, "Missing build_trial_showcase_payload()"
    pay_blk = extract_braced(hq_c, m_pay.end() - 1)
    for tok in ("armor_rating", "speed", "reactor_ap_bonus", "alloy_catalog", "scr_resolve_refit_weapon_part"):
        assert tok in pay_blk, f"A-072: build_trial_showcase_payload missing `{tok}`"

    m_qb = re.search(r"if\s*\(\s*!_step_quench_blocked\s*\)\s*\{", hq_s)
    assert m_qb is not None, "A-072: Step_0.gml missing `if (!_step_quench_blocked)` guard"
    qb_blk = extract_braced(hq_s, m_qb.end() - 1)
    assert "if (quench_active)" in qb_blk, "A-072: quench_active must sit inside !_step_quench_blocked"
    assert "if (weld_active)" in qb_blk, "A-072: weld_active must sit inside !_step_quench_blocked"
    for blk_tok in ("show_title_load_modal", "pmc_callsign_edit_active", "alloy_rename_active", "mech_name_edit_active", "pending_sector_defense"):
        assert blk_tok in hq_s[:m_qb.start()], f"A-072: _step_quench_blocked missing `{blk_tok}`"

    m_lg = re.search(r"function\s+scr_load_game\s*\([^)]*\)\s*\{", save_s)
    assert m_lg is not None, "A-072: Missing scr_load_game()"
    lg_blk = extract_braced(save_s, m_lg.end() - 1)
    m_load = re.search(r"// 3b\. Restore HQ Crucible / Refinery state.*?if\s*\(instance_exists\(obj_HQTerminal\)\)\s*\{", lg_blk, re.S)
    assert m_load is not None, "A-072: Missing 3b. Restore HQ Crucible block in scr_load_game()"
    load_hq_blk = extract_braced(lg_blk, m_load.end() - 1)
    for rst_tok in (
        "obj_HQTerminal.weld_active = false",
        "obj_HQTerminal.quench_active = false",
        "obj_HQTerminal.pending_unified_prototype = undefined",
        "obj_HQTerminal.build_mg_react_charging = false",
        "obj_HQTerminal.alloy_spec_modal = undefined",
        "obj_HQTerminal.pending_alloy_spec_modal = undefined",
        "obj_HQTerminal.crucible_repeat_queue = 0",
        "obj_HQTerminal.trial_picker_mech_idx = -1",
        "obj_HQTerminal.trial_showcase.active = false",
    ):
        assert rst_tok in load_hq_blk, f"A-072: scr_load_game() missing `{rst_tok}`"

    # --- A-076 checks ---
    m_esc_ts = re.search(
        r"else if \(variable_instance_exists\(id, \"trial_showcase\"\) && is_struct\(trial_showcase\) && trial_showcase\.active\)\s*\{",
        hq_s,
    )
    assert m_esc_ts is not None, "A-076: Missing trial_showcase [ESC] block in Step_0.gml"
    esc_ts_blk = extract_braced(hq_s, m_esc_ts.end() - 1)
    assert "verdict_timer" in esc_ts_blk and "_ts_vt >= 6" in esc_ts_blk, (
        "A-076: Stage-4 [ESC] close must guard on verdict_timer >= 6"
    )
    assert "DECLINED CONTRACT" in esc_ts_blk and "TRIAL REJECTED" in esc_ts_blk and "TRIAL CANCELLED" in esc_ts_blk, (
        "A-076: trial_showcase [ESC] handler must show clear toast feedback for Stage 4 and stage < 4"
    )

    assert "else if (title_screen_active) {\n        _esc_handled = true;" in hq_s, (
        "A-076: Step_0.gml [ESC] chain must guard title_screen_active as clean no-op"
    )
    assert "_w2_sdef_open" in hq_s, "A-076: Step_0.gml must include _w2_sdef_open in modal/ESC guards"

    m_s4 = re.search(
        r"// STAGE 4: FINAL FACTION VERDICT & EXCLUSIVE CONTRACT OFFER.*?// =========================================================================\s*\n// BREAKTHROUGH",
        hq_d,
        re.S,
    )
    assert m_s4 is not None, "A-076: Could not locate trial_showcase Stage 4 block in Draw_64.gml"
    s4_blk = m_s4.group(0)
    assert "2. SELL BLUEPRINT LICENSE:" in s4_blk, "A-076: Stage 4 must keep 2. SELL BLUEPRINT LICENSE line"
    assert "SELL LICENSE (0 BAYS):" not in s4_blk, "A-076: Duplicate SELL LICENSE (0 BAYS) copy must be removed from Stage 4"
    for bad_sc in ("0.62", "0.64", "0.66", "0.68", "0.70"):
        assert bad_sc not in s4_blk, f"A-076: Sub-0.72 scale `{bad_sc}` still present in trial_showcase Stage 4"

    print("ALL A-072 AND A-076 REGRESSION CHECKS PASSED!")


if __name__ == "__main__":
    main()
