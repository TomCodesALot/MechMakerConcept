#!/usr/bin/env python3
"""Regression tests for [LANE-A] A-159 (Incursion Jackal/Rivals portrait resolution,
Cross-Banter portrait fallback without mech-sprite substitution, Active Unit HUD
named-rival portrait resolution) and A-123 (Custom Player PMC 6-Crest Emblem Selector,
dynamic callsign initials, Banner Studio & Title New-Campaign setup wiring)."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def read_text(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def main() -> int:
    files = [
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Step_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "scripts/scr_snes_ui/scr_snes_ui.gml",
        "scripts/scr_save_system/scr_save_system.gml",
    ]
    texts = {rel: read_text(rel) for rel in files}

    # 1. Pure ASCII / Latin-1 check on all modified GMLs
    for rel, txt in texts.items():
        bad = [ord(ch) for ch in txt if ord(ch) > 255]
        assert not bad, f"{rel} has non-Latin-1 codepoints: {bad[:5]}"

    bm_c = texts["objects/obj_BattleManager/Create_0.gml"]
    bm_s = texts["objects/obj_BattleManager/Step_0.gml"]
    bm_d = texts["objects/obj_BattleManager/Draw_64.gml"]
    gm = texts["objects/obj_GameManager/Create_0.gml"]
    hq_c = texts["objects/obj_HQTerminal/Create_0.gml"]
    hq_d = texts["objects/obj_HQTerminal/Draw_64.gml"]
    snes = texts["scripts/scr_snes_ui/scr_snes_ui.gml"]
    sav = texts["scripts/scr_save_system/scr_save_system.gml"]

    # 2. A-159(1): Incursion drop-pod resolves via scr_nemesis_resolve_portrait_sprite / resolve_unit_pilot_portrait (no jackal -> spr_portrait_cruz bug)
    m_inc = re.search(
        r"evaluate_nemesis_incursion\s*=\s*function\(\)\s*\{(.*?)\n\};",
        bm_c,
        re.S,
    )
    assert m_inc, "Missing evaluate_nemesis_incursion()"
    inc_body = m_inc.group(1)
    assert 'string_pos("jackal", incursion_data.nemesis_id) > 0) _port = spr_portrait_cruz' not in inc_body, (
        "A-159(1): legacy jackal -> spr_portrait_cruz hardcode still present"
    )
    assert "scr_nemesis_resolve_portrait_sprite(_candidate, false)" in inc_body, (
        "A-159(1): evaluate_nemesis_incursion must consult scr_nemesis_resolve_portrait_sprite(_candidate, false)"
    )
    assert "resolve_unit_pilot_portrait(_cand_nm, _candidate)" in inc_body, (
        "A-159(1): evaluate_nemesis_incursion must consult resolve_unit_pilot_portrait()"
    )
    assert "portrait: incursion_data.portrait_asset" in bm_s, (
        "A-159(1): spawned Nemesis unit in Step_0 must carry portrait: incursion_data.portrait_asset"
    )
    assert "portrait: incursion_data.portrait_asset" in bm_d, (
        "A-159(1): Nemesis incursion modal must pass incursion_data.portrait_asset"
    )

    # 3. A-159(2): try_trigger_cross_character_banter delegates to resolve_banter_pilot_portrait (no mech sprite fallback)
    m_rb = re.search(
        r"resolve_banter_pilot_portrait\s*=\s*function\([^)]*\)\s*\{(.*?)\n\};",
        bm_c,
        re.S,
    )
    assert m_rb, "Missing resolve_banter_pilot_portrait()"
    rb_body = m_rb.group(1)
    assert "resolve_unit_pilot_portrait(_ux_name, _ux)" in rb_body, (
        "A-159(2): resolve_banter_pilot_portrait must call resolve_unit_pilot_portrait()"
    )
    assert "scr_nemesis_resolve_portrait_sprite(_nem_ref, false)" in rb_body, (
        "A-159(2): resolve_banter_pilot_portrait must call scr_nemesis_resolve_portrait_sprite()"
    )
    assert "sprite_asset" not in rb_body, (
        "A-159(2): resolve_banter_pilot_portrait must not fall back to mech sprite_asset"
    )
    m_cb = re.search(
        r"try_trigger_cross_character_banter\s*=\s*function\([^)]*\)\s*\{(.*?)\n\};",
        bm_c,
        re.S,
    )
    assert m_cb, "Missing try_trigger_cross_character_banter()"
    cb_body = m_cb.group(1)
    assert "resolve_banter_pilot_portrait(_ua" in cb_body and "resolve_banter_pilot_portrait(_ub" in cb_body, (
        "A-159(2): try_trigger_cross_character_banter must resolve both participants via resolve_banter_pilot_portrait()"
    )
    assert "_ua.sprite_asset" not in cb_body and "_ub.sprite_asset" not in cb_body, (
        "A-159(2): try_trigger_cross_character_banter must not use mech sprite_asset as portrait"
    )

    # 4. A-159(3): Active Unit HUD checks ace_character_id and resolve_unit_pilot_portrait before mech sprite_asset
    hud_idx = bm_d.find("// 44x44 Framed Unit/Pilot Portrait Box")
    assert hud_idx != -1, "Missing Active Unit HUD portrait block"
    hud_block = bm_d[hud_idx:hud_idx + 3000]
    assert '(_cur_u[$ "ace_character_id"] ?? "")' in hud_block, (
        "A-159(3): Active Unit HUD should check ace_character_id"
    )
    assert "resolve_unit_pilot_portrait(_hud_pname, _cur_u)" in hud_block, (
        "A-159(3): Active Unit HUD must call resolve_unit_pilot_portrait before sprite_asset"
    )
    assert hud_block.find("resolve_unit_pilot_portrait(_hud_pname, _cur_u)") < hud_block.find("_use_non_port_spr = true"), (
        "A-159(3): resolve_unit_pilot_portrait must run before _use_non_port_spr mech fallback"
    )

    # 5. A-123: PMC emblem catalog, validation, setter, reset, and save fallback
    for tok in ('emblem_id: "SHIELD"', "get_pmc_emblem_catalog", "set_pmc_emblem"):
        assert tok in gm, f"A-123: obj_GameManager/Create_0.gml missing '{tok}'"
    m_cat = re.search(r"get_pmc_emblem_catalog\s*=\s*function\(\)\s*\{(.*?)\n\};", gm, re.S)
    assert m_cat, "Missing get_pmc_emblem_catalog()"
    for eid in ("SHIELD", "WING", "GEAR", "CROSSHAIR", "BLADE", "PHOENIX"):
        assert f'id: "{eid}"' in m_cat.group(1), f"A-123: catalog missing crest '{eid}'"
    m_rst = re.search(r"reset_campaign_state\s*=\s*function\([^)]*\)\s*\{(.*?)\n\};", gm, re.S)
    assert m_rst and 'pmc_profile.emblem_id = "SHIELD";' in m_rst.group(1), (
        "A-123: reset_campaign_state() must reset pmc_profile.emblem_id"
    )
    assert 'obj_GameManager.pmc_profile.emblem_id = "SHIELD";' in sav, (
        "A-123: scr_save_system.gml legacy pmc_profile fallback must reset emblem_id"
    )

    # 6. A-123: scr_draw_pmc_emblem supports 6 crests + dynamic initials
    m_emb = re.search(r"function scr_draw_pmc_emblem\(([^)]*)\)\s*\{(.*?)\n\}", snes, re.S)
    assert m_emb, "Missing scr_draw_pmc_emblem()"
    assert '_emblem_id = ""' in m_emb.group(1), "scr_draw_pmc_emblem must accept optional _emblem_id"
    emb_body = m_emb.group(2)
    for eid in ("WING", "GEAR", "CROSSHAIR", "BLADE", "PHOENIX"):
        assert f'"{eid}"' in emb_body, f"scr_draw_pmc_emblem missing branch for '{eid}'"
    assert "obj_GameManager.pmc_profile.emblem_id" in emb_body, (
        "scr_draw_pmc_emblem must read active emblem_id from obj_GameManager.pmc_profile"
    )

    # 7. A-123: HQ Header, Banner Studio, Title Screen, & Battle Deployment Deck wiring
    assert "pmc_emblem_presets" in hq_c and "title_pmc_emblem_id" in hq_c, (
        "A-123: obj_HQTerminal/Create_0.gml missing pmc_emblem_presets / title_pmc_emblem_id"
    )
    assert "scr_draw_pmc_emblem(140 + _sx, _top_y + 24 + _sy" in hq_d, (
        "A-123: Top-left HQ header should render scr_draw_pmc_emblem"
    )
    assert "obj_GameManager.set_pmc_emblem(_em.id)" in hq_d, (
        "A-123: Banner Studio must wire 6-crest emblem selector buttons"
    )
    assert "Title Screen New-Campaign PMC Insignia" in hq_d and "obj_GameManager.set_pmc_emblem(_ts_keep_eid)" in hq_d, (
        "A-123: Title Screen New-Campaign setup must configure & apply PMC emblem/color/callsign"
    )
    assert "scr_draw_pmc_emblem(_dk_pmc_x + 3, _dk_pmc_y + 2, 16, _dk_pmc_col, _pmc_callsign)" in bm_d, (
        "A-123: Deployment Deck PMC badge should render scr_draw_pmc_emblem"
    )

    print("PASS: A-159 portraits & A-123 custom PMC emblem/initials verified (100%).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
