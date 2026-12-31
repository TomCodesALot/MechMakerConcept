#!/usr/bin/env python3
"""Regression checks for A-182 (trial_showcase unarmed-only weapon overlays +
Stage 2 Competitor Feed / Hydraulic Crusher / popup clearance) and
A-186 (Flagship subtab 0 order unit_name/units_remaining crash guard + uniform scale).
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
    gm_c = check_pure_latin1_and_balance("objects/obj_GameManager/Create_0.gml")
    hq_c = check_pure_latin1_and_balance("objects/obj_HQTerminal/Create_0.gml")
    hq_d = check_pure_latin1_and_balance("objects/obj_HQTerminal/Draw_64.gml")

    # A-182 (1): trial_showcase Stages 0-3 gate floating overlays strictly on spr_ms_custom_*
    ts_idx = hq_d.index("// Draw YOUR EXACT BUILT MECH (with animated strip")
    ts_end = hq_d.index("// Stage 0 Glowing Heat-Scorch Ring", ts_idx)
    ts_blk = hq_d[ts_idx:ts_end]
    assert 'var _ts_unarmed_socket = (string_pos("spr_ms_custom_", _ts_spr_nm) > 0);' in ts_blk
    assert "_ts_unarmed_socket && !_ts_bespoke_pose" in ts_blk
    assert "_ts_ov.secondary_spr" in ts_blk and "_ts_ov.primary_spr" in ts_blk

    # A-182 (2): Stage 2 Competitor Feed moves top-right clear of gantry, telemetry lowers, popups clear top border
    pip_idx = hq_d.index("// Live Competitor PiP Telemetry Feed")
    pip_blk = hq_d[pip_idx:pip_idx + 400]
    assert "(_ts.stage == 2) ? (_vx + _vw - _pip_w - 12) : (_vx + 12)" in pip_blk

    st2_ui_idx = hq_d.index("// Stage 2: Live Hydraulic Crusher & Thermal-Cryo Stress Telemetry")
    st2_ui_end = hq_d.index("// Draw Expanding Shockwave", st2_ui_idx)
    st2_ui_blk = hq_d[st2_ui_idx:st2_ui_end]
    m_gy0 = re.search(r"var\s+_gy0\s*=\s*_ty0\s*\+\s*(\d+)\s*;", st2_ui_blk)
    assert m_gy0 and int(m_gy0.group(1)) >= 176, "Stage 2 telemetry box must sit cleanly below Top-Right Competitor Feed"
    assert "draw_text_transformed(_gx0 + 14, _gy0 + 190, _dur_sum_txt, _dur_sc, _dur_sc, 0);" in st2_ui_blk

    assert "var _pp_y = max(_vy + 18, _pp.y + _shy);" in hq_d
    m_s2 = re.search(r"else if \(_ts\.stage == 2\) \{(.*?)\n    \}\n    // STAGE 3:", hq_c, re.S)
    assert m_s2 is not None
    s2_blk = m_s2.group(1)
    assert "y: 220" not in s2_blk, "Stage 2 popups must not spawn at y=220 near top stage border"
    assert "y: 296" in s2_blk

    # A-186 (1): get_fab_bays_status & allocate_fab_contract_order normalize unit_name and units_remaining
    gfb_idx = gm_c.index("get_fab_bays_status = function()")
    gfb_end = gm_c.index("\n};", gfb_idx)
    gfb_blk = gm_c[gfb_idx:gfb_end]
    assert '_q.unit_name = string(_q[$ "suit_name"]' in gfb_blk
    assert "_q.units_remaining =" in gfb_blk

    alloc_idx = gm_c.index("allocate_fab_contract_order = function(")
    alloc_end = gm_c.index("\n};", alloc_idx)
    alloc_blk = gm_c[alloc_idx:alloc_end]
    assert "unit_name:" in alloc_blk

    # A-186 (2): Flagship subtab 0 uses safe struct accessors and uniform >= 0.72 scale
    fs_idx = hq_d.index("if (flagship_subtab == 0) {")
    fs_end = hq_d.index("// Origin Lore Banner", fs_idx)
    fs_blk = hq_d[fs_idx:fs_end]
    assert "_fs_bays.orders[0].unit_name" not in fs_blk, "Unsafe direct .unit_name access still present in Flagship subtab 0"
    assert '_ord0[$ "unit_name"]' in fs_blk and '_ord0[$ "units_remaining"]' in fs_blk
    assert "var _fs_bay_sc = max(0.72, min(0.80, _fs_bay_max_w / _fs_bay_raw_w));" in fs_blk
    assert "draw_text_transformed(_fx + _fw - floor(_fs_bay_raw_w * _fs_bay_sc), _fy, _fs_bay_txt, _fs_bay_sc, _fs_bay_sc, 0);" in fs_blk

    print("PASS: A-182 (trial_showcase unarmed overlays + Stage 2 layout) and A-186 (Flagship order unit_name guard + uniform scale) verified.")


if __name__ == "__main__":
    main()
