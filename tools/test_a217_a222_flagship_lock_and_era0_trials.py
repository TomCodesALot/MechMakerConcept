#!/usr/bin/env python3
"""Regression checks for A-217 (Starter X-Tier 1-of-1 Flagship Lock, Zero Leftover Ingots,
No Starter Codex Entry, Lean Starting Tungsten, Tutorial Step Advance)
and A-222 (Era-0 Conventional Incumbents in Procurement Fly-Off Trials & Hidden MP Candidates).
"""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent


def read_text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def check_pure_latin1_and_balance(rel: str) -> str:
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
    targets = [
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_FactionManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
    ]
    gm_c, fm_c, hq_c, hq_d, bm_c, bm_d = [check_pure_latin1_and_balance(t) for t in targets]

    # --- A-217 (1): Pre-charged starter pour gives exact 1 ingot & never unlocks Codex ---
    m_cook = re.search(r"crucible_start_quench_cook = function\(\).*?\n\};", hq_c, re.S)
    assert m_cook is not None
    cook_blk = m_cook.group(0)
    assert "quench_bonus_yield = 0;" in cook_blk, "Pre-charged cook must set quench_bonus_yield = 0"
    assert "starter_precharged_forge = false;" not in cook_blk.split("crucible_execute_synthesis()")[0], (
        "crucible_start_quench_cook must keep starter_precharged_forge set until crucible_execute_synthesis reads it"
    )

    m_syn = re.search(r"crucible_execute_synthesis = function\(\).*?^starter_precharged_forge = false;", hq_c, re.S | re.M)
    assert m_syn is not None
    syn_blk = m_syn.group(0)
    assert "var _is_precharged_pour =" in syn_blk
    assert "if (!_is_precharged_pour)" in syn_blk
    assert "var _x_yield = 1;" in syn_blk, "Starter precharged X-Tier pour must yield exact 1 ingot (0 leftover)"

    # --- A-217 (2): 1-of-1 Commander Flagship BP lock (no BUILD [X], no OUTSOURCE, no Trials) ---
    assert "is_unique_flagship_blueprint = function(_bp)" in gm_c
    m_cup = re.search(r"commission_unified_prototype = function\(.*?\n\};", gm_c, re.S)
    assert m_cup is not None
    assert "is_starter_frame: _is_first_flagship" in m_cup.group(0)
    assert "is_commander_flagship: _is_first_flagship" in m_cup.group(0)

    m_mp = re.search(r"mass_produce_certified_blueprint = function\(_bp_idx\).*?\n\};", gm_c, re.S)
    assert m_mp is not None and "is_unique_flagship_blueprint(_bp)" in m_mp.group(0)

    m_sub_can = re.search(r"can_subcontract_order = function\(.*?\n\};", gm_c, re.S)
    m_sub_new = re.search(r"create_subcontract_order = function\(.*?\n\};", gm_c, re.S)
    assert m_sub_can is not None and "is_unique_flagship_blueprint(_bp)" in m_sub_can.group(0)
    assert m_sub_new is not None and "is_unique_flagship_blueprint(" in m_sub_new.group(0)

    assert "[UNIQUE 1-OF-1 FLAGSHIP]" in hq_d
    assert "is_unique_flagship_blueprint(_cb)" in hq_d

    m_gate = re.search(r"check_suit_trial_gate = function\(.*?\n\};", fm_c, re.S)
    assert m_gate is not None and "is_commander_flagship" in m_gate.group(0)

    # --- A-217 (3) & (4): Lean post-boarding Tungsten (8-10) & last_battle_report step-4 advance ---
    assert 'add_raw_material("mat_tungsten", 25)' not in bm_d
    assert 'add_raw_material("mat_tungsten", 2);' in bm_d
    assert "_is_prol_salv" in bm_c and "_is_prol_salv_sk" in bm_c
    m_prol = re.search(r"if \(_is_prologue_aar\) \{.*?\n            \} else \{", bm_d, re.S)
    assert m_prol is not None
    prol_blk = m_prol.group(0)
    assert "boarding_defense_pending = false;" in prol_blk
    assert "last_battle_report =" in prol_blk
    assert "tutorial_step = max(4, obj_GameManager.tutorial_step);" in prol_blk

    # --- A-222: Era-0 Conventional Incumbents & Hidden [INSPECT 4 MP CANDIDATES >>] ---
    m_era0 = re.search(r"era0_conventional_incumbents = \{.*?\n\};", fm_c, re.S)
    assert m_era0 is not None
    era0_blk = m_era0.group(0)
    for tok in ["T-720 MAMMOTH TANK", "V-88 VALKYRIE GUNSHIP", "SCRAP STRIKE BOMBER", "KUROGANE CYBER-TANK", "SIDEREAL INTERCEPTOR WING"]:
        assert tok in era0_blk, f"Missing Era-0 incumbent label '{tok}'"
    for vid in ["veh_terran_mammoth", "veh_colony_gunship", "veh_syndicate_bomber", "veh_syndicate_technical", "veh_zaibatsu_kurogane", "veh_colony_dart"]:
        assert vid in era0_blk, f"Missing Era-0 vehicle ID '{vid}'"

    m_inc = re.search(r"get_incumbent_specs = function\(_faction_id\).*?\n\};", fm_c, re.S)
    assert m_inc is not None
    assert "_cur_era < 1" in m_inc.group(0) and "_fac_ms_breakout" in m_inc.group(0)

    m_cards = re.search(r"// 1\. The 6 Target Faction Cards.*?// 2\. Candidate Selection", hq_d, re.S)
    assert m_cards is not None
    assert "_fm.get_incumbent_specs(_fid)" in m_cards.group(0), (
        "6 Faction Cards in Procurement Fly-Off Trials must read _fm.get_incumbent_specs(_fid)"
    )

    m_cand = re.search(r"var _rival_ms_unlocked =.*?scr_draw_snes_button\(_cand_btn_x", hq_d, re.S)
    assert m_cand is not None
    assert "if (!_rival_ms_unlocked) trial_view_candidates_mode = false;" in hq_d
    assert "if (_rival_ms_unlocked)" in hq_d
    assert "[ERA-0 INCUMBENT]" not in hq_d

    print("PASS: A-217 (1-of-1 Flagship lock, 1x starter X-Tier pour, no starter Codex, lean Tungsten, Step 4 advance) and A-222 (Era-0 conventional incumbents & hidden MP candidates) verified.")


if __name__ == "__main__":
    main()
