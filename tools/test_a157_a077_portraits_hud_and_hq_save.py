#!/usr/bin/env python3
"""Regression tests for [LANE-A] A-157 (Nemesis market portraits, _resolve_pilot_portrait
title hijack fix, intercom portrait parity, Active Unit HUD >= 0.72 scale) and A-077
(HQ state cache persistence across rm_combat saves & Return-to-Title/New-Campaign resets)."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def read_text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def main() -> int:
    gm = read_text("objects/obj_GameManager/Create_0.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_d = read_text("objects/obj_BattleManager/Draw_64.gml")
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_s = read_text("objects/obj_HQTerminal/Step_0.gml")
    nem = read_text("scripts/scr_nemesis_system/scr_nemesis_system.gml")
    sav = read_text("scripts/scr_save_system/scr_save_system.gml")

    # 1. Pure ASCII / Latin-1 check on all modified GMLs
    for rel, txt in [
        ("objects/obj_GameManager/Create_0.gml", gm),
        ("objects/obj_BattleManager/Create_0.gml", bm_c),
        ("objects/obj_BattleManager/Draw_64.gml", bm_d),
        ("objects/obj_HQTerminal/Create_0.gml", hq_c),
        ("objects/obj_HQTerminal/Step_0.gml", hq_s),
        ("scripts/scr_nemesis_system/scr_nemesis_system.gml", nem),
        ("scripts/scr_save_system/scr_save_system.gml", sav),
    ]:
        bad = [ord(ch) for ch in txt if ord(ch) > 255]
        assert not bad, f"{rel} has non-Latin-1 codepoints: {bad[:5]}"

    # 2. A-157(1): populate_market_from_nemesis() copies portrait / portrait_asset / faction_id
    m_pop = re.search(
        r"populate_market_from_nemesis\s*=\s*function\(\)\s*\{(.*?)\n\};",
        gm,
        re.S,
    )
    assert m_pop, "Missing populate_market_from_nemesis"
    pop_body = m_pop.group(1)
    for field in ("faction_id:", "current_faction_id:", "portrait_asset:", "portrait: scr_nemesis_resolve_portrait_sprite"):
        assert field in pop_body, f"populate_market_from_nemesis missing {field}"

    # 2b. A-157(1): Allied roster sync uses scr_nemesis_resolve_portrait_sprite and resolve_combat_impact delegates to resolve_unit_pilot_portrait
    assert "var _mp_port = scr_nemesis_resolve_portrait_sprite(_matched_plt, _au.pilot_is_player);" in bm_c
    m_rci = re.search(r"resolve_combat_impact\s*=\s*function\([^)]*\)\s*\{(.*?)\n\};", bm_c, re.S)
    assert m_rci and m_rci.group(1).count("resolve_unit_pilot_portrait(") >= 3

    # 3. A-157(2): resolve_unit_pilot_portrait resolves _u.portrait / named characters BEFORE generic titles, and gates titles on player flag
    m_res = re.search(
        r"resolve_unit_pilot_portrait\s*=\s*function\([^)]*\)\s*\{(.*?)\n\};",
        bm_c,
        re.S,
    )
    assert m_res, "Missing resolve_unit_pilot_portrait"
    res_body = m_res.group(1)
    idx_uport = res_body.find("variable_struct_exists(_u, \"portrait\")")
    idx_cassian = res_body.find('string_pos("Cassian", _pname)')
    idx_jinbo = res_body.find('string_pos("Jinbo", _pname)')
    idx_jin = res_body.find('string_pos("Jin", _pname)')
    idx_title = res_body.find('string_pos("Commander", _pname)')
    assert min(idx_uport, idx_cassian, idx_jinbo, idx_jin, idx_title) >= 0
    assert idx_uport < idx_title and idx_cassian < idx_title and idx_jinbo < idx_jin < idx_title, (
        "resolve_unit_pilot_portrait must evaluate explicit portraits & named characters before generic titles"
    )
    assert "if (!is_struct(_u) || _is_plr_u)" in res_body, (
        "Generic Commander/Captain matching must be gated on (!is_struct(_u) || _is_plr_u)"
    )

    # 4. A-157(3): Active Unit HUD widens _ap_off and keeps _cs_sc / _sub_sc >= 0.72
    assert "var _ap_off = (_stat_w >= 860) ? 344 : 300;" in bm_d
    assert "var _cs_sc = clamp(_max_hud_name_w / max(1, string_width(_cs_upper)), 0.72, 1.0);" in bm_d
    assert "var _sub_sc = clamp(_max_hud_name_w / max(1, string_width(_sub_upper)), 0.72, 0.88);" in bm_d

    # 5. A-077: hq_state_cache mirrors HQ state across rm_combat saves, room transitions, and resets
    assert "hq_state_cache = {" in gm
    assert "reset_hq_state_cache = function()" in gm
    assert "reset_hq_state_cache()" in gm
    assert "sync_hq_state_cache = function()" in hq_c
    assert "restore_from_hq_state_cache = function()" in hq_c
    assert "restore_from_hq_state_cache();" in hq_c
    assert "sync_hq_state_cache();" in hq_s
    assert "obj_GameManager.hq_state_cache" in sav
    assert "reset_hq_state_cache" in sav

    print("PASS: A-157 (Nemesis portraits, title hijack guard, HUD scale) and A-077 (hq_state_cache persistence) passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
