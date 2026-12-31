#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-122 and A-064:
  - A-122 (True 3-Scene GBA SRW OG1 Duel Architecture):
      1) Removes matrix_world stage zoom from draw_battle_cinematic_stage().
      2) Renders 3 separate full-screen cuts (CUT_ATK solo attacker on left @ 2.15x,
         CUT_PAN scrolling backdrop + speedlines/projectile/dash, CUT_DEF solo defender
         on right @ 2.15x) plus full reverse 3-cut counterattack (CUT_CTR_ATK,
         CUT_CTR_PAN, CUT_CTR_DEF).
      3) Classic GBA SRW Duel HUD: top weapon-name banner + Hit%/Crit%, animated
         portraits, HP + EN bars, and [SPACE / CLICK] 2x fast-forward then skip.
      4) Rival/Ace-only spr_cutin_* slash banners (no grunt SUPER_ACE cut-ins).
  - A-064 (pending_raid & pending_sector_defense Modal Guards + [ESC] Raid Fix):
      1) Draw_64.gml gates pending_raid and pending_sector_defense on !title_screen_active,
         !show_settings_modal, save_modal_mode == "", and !scr_vn_is_active(), and
         includes pending_sector_defense in _quench_overlay_blocked & _modal_blocking.
      2) Step_0.gml includes _w2_sdef_open in _high_prio_modal, _hq_modal_blocked,
         and [ESC] -> Settings guard, and does NOT silently clear pending_raid on [ESC].
"""
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_pure_ascii_and_balance(rel_path):
    txt = read_text(rel_path)
    bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 127]
    assert not bad, f"{rel_path} contains non-ASCII char U+{bad[0][1]:04X} at index {bad[0][0]}"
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
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_BattleManager/Draw_64.gml",
        "objects/obj_HQTerminal/Step_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for gf in gml_files:
        check_pure_ascii_and_balance(gf)

    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    bm_d = read_text("objects/obj_BattleManager/Draw_64.gml")
    hq_s = read_text("objects/obj_HQTerminal/Step_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # A-122 assertions
    idx_s = bm_c.find("draw_battle_cinematic_stage = function()")
    idx_e = bm_c.find("apply_formation_modifiers = function(", idx_s)
    assert idx_s != -1 and idx_e != -1
    stage_blk = bm_c[idx_s:idx_e]
    assert "matrix_set(matrix_world" not in stage_blk, "A-122: matrix_world zoom must be removed"
    assert "var _ms_scale = 2.15;" in stage_blk, "A-122: crisp 2.15x native scale missing"
    for cut_tok in ('"CUT_ATK"', '"CUT_PAN"', '"CUT_DEF"', '"CUT_CTR_ATK"', '"CUT_CTR_PAN"', '"CUT_CTR_DEF"'):
        assert cut_tok in bm_c, f"A-122: missing duel cut {cut_tok}"
    assert "pan_scroll_x" in stage_blk, "A-122: scrolling pan offset missing"
    assert '"EN: "' in stage_blk and "CRIT: " in stage_blk, "A-122: EN/CRIT HUD bars/readout missing"

    m_upd = re.search(r"update_battle_cinematic = function\(\).*?\n\};", bm_c, re.S)
    assert m_upd is not None
    upd_blk = m_upd.group(0)
    assert "fast_forward_2x" in upd_blk, "A-122: 2x fast-forward toggle missing in update_battle_cinematic"

    m_allow = re.search(r"var _allow_duel_cutin =.*?draw_srw_cutin_banner\(\);", bm_d, re.S)
    assert m_allow is not None
    assert 'squad_type"] == "SUPER_ACE"' not in m_allow.group(0), (
        "A-122: grunt SUPER_ACE must not trigger spr_cutin_* slash banners"
    )

    # A-128 assertions (counterattack melee strictly checks counter_weapon_class, CUT_ATK wingmen sync entry, no dead timer<=14 in CUT_DEF)
    assert "var _is_cnt_melee = (battle_cinematic.counter_weapon_class == \"MELEE\");" in bm_c, (
        "A-128: Phase 4 counterattack must check strictly counter_weapon_class == MELEE"
    )
    assert "var _is_cnt_melee_d = (battle_cinematic.counter_weapon_class == \"MELEE\");" in bm_c, (
        "A-128: draw_battle_cinematic_stage must check strictly counter_weapon_class == MELEE"
    )
    assert "twin_entry_mode" in bm_c and "((_atk_side > 0) ? 1101 : 265) + battle_cinematic.atk_entry_x" in bm_c, (
        "A-128: twin_wingman must sync atk_entry_x/atk_entry_y and entry pose during CUT_ATK"
    )
    assert "((_atk_side > 0) ? 1116 : 250) + battle_cinematic.atk_entry_x" in bm_c and "((_atk_side > 0) ? 1161 : 205) + battle_cinematic.atk_entry_x" in bm_c, (
        "A-128: PLATOON_3 wingmen must sync atk_entry_x/atk_entry_y during CUT_ATK"
    )
    cut_def_idx = stage_blk.find('if (_cut == "CUT_DEF")')
    cut_ctr_idx = stage_blk.find('if (_cut == "CUT_CTR_ATK")', cut_def_idx)
    assert cut_def_idx != -1 and cut_ctr_idx != -1
    assert "timer <= 14" not in stage_blk[cut_def_idx:cut_ctr_idx], (
        "A-128: dead timer <= 14 entry ternary must be removed from CUT_DEF"
    )

    # A-064 assertions
    assert 'variable_instance_exists(obj_GameManager, "pending_sector_defense")' in hq_d
    assert 'if (instance_exists(obj_GameManager) && !is_undefined(obj_GameManager.pending_raid) && !title_screen_active && !show_settings_modal && save_modal_mode == "" && !scr_vn_is_active()' in hq_d
    assert 'if (instance_exists(obj_GameManager) && !is_undefined(obj_GameManager.pending_sector_defense) && !title_screen_active && !show_settings_modal && save_modal_mode == ""' in hq_d
    assert "var _w2_sdef_open =" in hq_s and "|| _w2_sdef_open" in hq_s and "&& !_w2_sdef_open" in hq_s
    assert "obj_GameManager.pending_raid = undefined;" not in hq_s, (
        "A-064: Step_0.gml [ESC] must never silently clear pending_raid"
    )

    print("PASS: A-122 3-scene duel architecture & A-064 modal/ESC guards verified.")


if __name__ == "__main__":
    main()
