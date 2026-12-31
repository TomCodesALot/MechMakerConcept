#!/usr/bin/env python3
"""Regression checks for A-177 (X-Tier Masterwork Rollout Report & Step 3->4 advance)
and A-180 (Empty Hopper target brackets suppression & Owned Metals Rack card spacing).
"""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent


def read_text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def check_pure_latin1_and_balance(rel: str) -> str:
    txt = read_text(rel)
    bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad, f"{rel} has non-Latin-1 char U+{bad[0][1]:04X} at {bad[0][0]}"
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
    hq_c = check_pure_latin1_and_balance("objects/obj_HQTerminal/Create_0.gml")
    hq_d = check_pure_latin1_and_balance("objects/obj_HQTerminal/Draw_64.gml")

    # A-177 (1): weld_complete_calibration syncs post-promotion quality_grade ("X") and bonuses
    wcc_idx = hq_c.index("weld_complete_calibration = function(")
    wcc_end = hq_c.index("\n// =====", wcc_idx)
    wcc_blk = hq_c[wcc_idx:wcc_end]
    assert '_fm_grade = string(variable_struct_get(_fm_last, "quality_grade") ?? _grade);' in wcc_blk
    assert '_built_name = _proto_base_name + " [" + _grade + "]";' in wcc_blk
    assert '(_grade == "X") ? 24 :' in wcc_blk
    assert "boarding_defense_pending" in wcc_blk

    # A-177 (2): Rollout Report renders * [X-TIER MASTERWORK] * when grade == "X"
    assert 'var _is_x_tier = (string(_sm.grade) == "X");' in hq_d
    assert '* [X-TIER MASTERWORK] *' in hq_d
    assert 'if (_ml_aid == "alloy_hephaestus_apex") _ml_grd = "X";' in hq_d

    # A-177 (3): Boarding defense win advances tutorial_step to >= 4 when flagship already exists
    bd_idx = hq_d.index("if ((variable_struct_get(_lbr, \"is_boarding_defense\")")
    bd_blk = hq_d[bd_idx:bd_idx + 900]
    assert "array_length(obj_GameManager.inventory.deployable_mechs) >= 1 && obj_GameManager.tutorial_step >= 3" in bd_blk
    assert "obj_GameManager.tutorial_step = max(4, obj_GameManager.tutorial_step);" in bd_blk

    # A-180 (1): _show_tgt_brackets gated strictly on _batch_tot > 0
    assert "var _show_tgt_brackets = (_batch_tot > 0);" in hq_d
    assert "(_batch_tot > 0 || _starter_undisc)" not in hq_d

    # A-180 (2): Owned Metals Rack card vertical spacing gives clean clearance above [+1 LOAD]
    rack_idx = hq_d.index("// 1-line Stat Synergy Tag + [+1 LOAD] Button")
    rack_blk = hq_d[rack_idx:rack_idx + 1200]
    m_tag = re.search(r"draw_text_transformed\(_mx_box \+ 5, _my_box \+ (\d+), _tag_draw", rack_blk)
    m_lb = re.search(r"var _lb_y = _my_box \+ (\d+);", rack_blk)
    assert m_tag and m_lb, "Failed to find _tag_draw and _lb_y in Owned Metals Rack card"
    tag_y = int(m_tag.group(1))
    lb_y = int(m_lb.group(1))
    assert lb_y - tag_y >= 14, f"Insufficient clearance between stat tag (+{tag_y}) and [+1 LOAD] (+{lb_y})"

    print("PASS: A-177 (X-Tier Rollout Report & Step 3->4 advance) and A-180 (Empty Hopper brackets & Rack spacing) verified.")


if __name__ == "__main__":
    main()
