#!/usr/bin/env python3
"""Regression tests for [LANE-A] A-074 (Marcus Vance / Rostova portrait disambiguation,
intercom portrait_asset parity, Prologue ALLIED_0 pilot_struct) and A-129 (QA alignment)."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def read_text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def main() -> int:
    gm = read_text("objects/obj_GameManager/Create_0.gml")
    bm = read_text("objects/obj_BattleManager/Create_0.gml")
    nem = read_text("scripts/scr_nemesis_system/scr_nemesis_system.gml")

    # 1. Pure ASCII / Latin-1 check on modified GMLs
    for rel, txt in [
        ("objects/obj_GameManager/Create_0.gml", gm),
        ("objects/obj_BattleManager/Create_0.gml", bm),
        ("scripts/scr_nemesis_system/scr_nemesis_system.gml", nem),
    ]:
        bad = [ord(ch) for ch in txt if ord(ch) > 255]
        assert not bad, f"{rel} has non-Latin-1 codepoints: {bad[:5]}"

    # 2. A-074(1): Marcus Vance & Elena Rostova must NOT use spr_portrait_vance
    m_mv_init = re.search(
        r'id:\s*"pilot_terran_vance_starter"[^}]*portrait:\s*([A-Za-z0-9_]+)', gm
    )
    assert m_mv_init and m_mv_init.group(1) == "spr_portrait_commander_male", (
        f"available_hire_pilots Marcus Vance wrong portrait: {m_mv_init.group(1) if m_mv_init else None}"
    )

    m_er_init = re.search(
        r'id:\s*"plt_terran_02"[^}]*portrait:\s*([A-Za-z0-9_]+)', gm
    )
    assert m_er_init and m_er_init.group(1) == "spr_portrait_commander_female", (
        f"available_hire_pilots Elena Rostova wrong portrait: {m_er_init.group(1) if m_er_init else None}"
    )

    m_mv_mkt = re.search(
        r'array_insert\(facilities\.available_hire_pilots,\s*0,\s*\{.*?portrait:\s*([A-Za-z0-9_]+)',
        gm,
        re.S,
    )
    assert m_mv_mkt and m_mv_mkt.group(1) == "spr_portrait_commander_male", (
        f"populate_market_from_nemesis Marcus Vance wrong portrait: {m_mv_mkt.group(1) if m_mv_mkt else None}"
    )

    # _resolve_pilot_portrait must match Marcus Vance & Rostova before generic Vance
    idx_mv = bm.find('string_pos("Marcus Vance", _pname)')
    idx_er = bm.find('string_pos("Rostova", _pname)')
    idx_dv = bm.find('string_pos("Vance", _pname)')
    assert idx_mv != -1 and idx_er != -1 and idx_dv != -1, "Missing portrait checks in _resolve_pilot_portrait"
    assert idx_mv < idx_dv and idx_er < idx_dv, (
        "Marcus Vance and Rostova must precede generic Vance in _resolve_pilot_portrait"
    )

    # scr_draw_composite_portrait must disambiguate pilot_terran_vance_starter / Marcus Vance / Rostova
    assert 'pilot_terran_vance_starter' in nem and 'marcus vance' in nem, (
        "scr_draw_composite_portrait missing Marcus Vance disambiguation"
    )
    assert 'rostova' in nem, "scr_draw_composite_portrait missing Rostova disambiguation"

    # 3. A-074(2): resolve_combat_impact intercom barks must route through resolve_unit_pilot_portrait (honoring player_commander.portrait_asset)
    m_rci = re.search(r"resolve_combat_impact\s*=\s*function\([^)]*\)\s*\{(.*?)\n\};", bm, re.S)
    assert m_rci, "Could not find resolve_combat_impact"
    rci_body = m_rci.group(1)
    assert rci_body.count("resolve_unit_pilot_portrait(") >= 3, (
        "resolve_combat_impact radio barks must delegate to resolve_unit_pilot_portrait"
    )
    assert "obj_GameManager.player_commander.portrait_asset" in bm, (
        "resolve_unit_pilot_portrait must honor obj_GameManager.player_commander.portrait_asset"
    )

    # 4. A-074(3): Prologue ALLIED_0 must bind pilot_struct / character_id and avoid pre-Turn-1 fatigue
    m_prol = re.search(
        r'if\s*\(!is_undefined\(_combat_ctx\)\s*&&\s*variable_struct_exists\(_combat_ctx,\s*"is_prologue"\)\s*&&\s*_combat_ctx\.is_prologue\)\s*\{(.*?)\n\}',
        bm,
        re.S,
    )
    assert m_prol, "Could not find is_prologue override block"
    prol_body = m_prol.group(1)
    assert "pilot_struct: _pro_cmdr_rp" in prol_body, "Prologue ALLIED_0 missing pilot_struct"
    assert "character_id:" in prol_body and "pilot_id:" in prol_body, (
        "Prologue ALLIED_0 missing character_id / pilot_id"
    )
    assert "if (!_is_prol_run && array_get_index(_fatigued_uids, _f_uid) == -1)" in bm, (
        "Post-prune sortie fatigue must skip _is_prol_run"
    )

    print("PASS: A-074 portrait disambiguation, intercom parity, Prologue pilot_struct, and ASCII checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
