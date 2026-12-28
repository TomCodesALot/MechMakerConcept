#!/usr/bin/env python3
"""
Gate 2 Regression Tests for Operation Clean Crucible & Iron Vanguard 1.0 RC2.
Verifies save/load modal resets (A-013), campaign reset completeness (A-014),
and non-duel Twin Attack Spirit Command parity (A-007).
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def main():
    errors = []

    # 1. A-013: scr_load_game() must reset crisis/memorial/victory modals in else branches or unconditionally
    save_src = read("scripts/scr_save_system/scr_save_system.gml")
    m_load = re.search(r"function\s+scr_load_game\b(.*?)(?=\nfunction\s+scr_save_get_slot_meta\b)", save_src, re.S)
    if not m_load:
        errors.append("scripts/scr_save_system/scr_save_system.gml: could not locate scr_load_game()")
    else:
        load_body = m_load.group(1)
        for field, default_val in [
            ("active_faction_crisis", "undefined"),
            ("resolved_faction_crises", "{}"),
        ]:
            pat = re.compile(
                rf'variable_struct_exists\(_gs,\s*"{field}"\)[^\n]*\n(?:(?!variable_struct_exists\(_gs,).)*?\belse\b[^\n]*obj_GameManager\.{field}\s*=\s*{re.escape(default_val)}',
                re.S,
            )
            if not pat.search(load_body):
                errors.append(
                    f"A-013: scr_load_game() missing else-reset for obj_GameManager.{field} = {default_val}"
                )
        if "obj_GameManager.pending_crisis_modal = false" not in load_body:
            errors.append("A-013: scr_load_game() must reset obj_GameManager.pending_crisis_modal = false")
        if "obj_GameManager.pending_memorial_wake = undefined" not in load_body:
            errors.append("A-013: scr_load_game() must reset obj_GameManager.pending_memorial_wake = undefined")
        if "obj_GameManager.show_campaign_victory_modal = false" not in load_body:
            errors.append("A-013: scr_load_game() must reset obj_GameManager.show_campaign_victory_modal = false")

    # 2. A-014: obj_GameManager.reset_campaign_state() must reset karma & custom alloy_catalog entries
    gm_src = read("objects/obj_GameManager/Create_0.gml")
    m_rst = re.search(r"reset_campaign_state\s*=\s*function\(\)\s*\{(.*?)\n\};", gm_src, re.S)
    if not m_rst:
        errors.append("objects/obj_GameManager/Create_0.gml: could not locate reset_campaign_state()")
    else:
        rst_body = m_rst.group(1)
        for kfield in ("pmc_karma_noble", "pmc_karma_pragmatist", "pmc_karma_profiteer"):
            if kfield not in rst_body:
                errors.append(f"A-014: reset_campaign_state() does not reset {kfield}")
        if "alloy_catalog" not in rst_body:
            errors.append(
                "A-014: reset_campaign_state() does not purge is_custom entries from alloy_catalog "
                "(leaks is_alloy_unlocked() across campaigns)"
            )

    # 3. A-007: Non-duel Twin Attack path must honor spirit_bullseye and spirit_mirage
    bm_src = read("objects/obj_BattleManager/Create_0.gml")
    m_sbc = re.search(r"start_battle_cinematic\s*=\s*function\([^)]*\)\s*\{(.*?)\n\};", bm_src, re.S)
    if not m_sbc:
        errors.append("objects/obj_BattleManager/Create_0.gml: could not locate start_battle_cinematic()")
    else:
        sbc_body = m_sbc.group(1)
        m_nd = re.search(r"if\s*\(!cinematic_combat_enabled\)\s*\{(.*?)return;\s*\}", sbc_body, re.S)
        if not m_nd:
            errors.append("objects/obj_BattleManager/Create_0.gml: could not locate !cinematic_combat_enabled block")
        else:
            nd_block = m_nd.group(1)
            if "spirit_bullseye" not in nd_block or "spirit_mirage" not in nd_block:
                errors.append(
                    "A-007: non-duel Twin Attack (!cinematic_combat_enabled in start_battle_cinematic) "
                    "bypasses spirit_bullseye and spirit_mirage checks"
                )

    if errors:
        print("GATE 2 REGRESSION CHECK FAILED:")
        for e in errors:
            print("  [FAIL]", e)
        sys.exit(1)

    print("GATE 2 REGRESSION CHECK: 100% PASS")


if __name__ == "__main__":
    main()
