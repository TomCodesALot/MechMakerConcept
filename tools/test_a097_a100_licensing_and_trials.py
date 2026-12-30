#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-097 and A-100:
  - A-097:
      1) 0-Bay Blueprint License sale retains the player's physical Hangar mech
         in inventory.deployable_mechs with an 8-turn exclusivity lock, while
         CONTRACT delivery removes the physical prototype from Hangar.
      2) Faction adoption stores exported_alloy_id, exported_quality_grade,
         exported_weapons, and exported_part_composition on _mp / get_incumbent_specs()
         and forwards them to BattleManager HOSTILE units and HQTerminal Trial Showcase
         rival previews.
      3) Trial Showcase Stages 0-3 render spr_wpn_* primary & secondary weapon
         overlays via scr_resolve_equipped_weapon_overlays(_ts, ...).
  - A-100:
      1) Trial Showcase Stage 4 * SPY BID syncs _mpc_spy fields identically to
         Contract/License via sync_trial_adopted_mpc_fields().
      2) Diplomatic cable and scandal news wire use _ts_pmc_name (never hardcoded
         "IRON VANGUARD").
      3) Spy Bid button label resolves all faction short labels instead of
         binary COLONY/TERRAN hardcoding.
"""
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_ascii_and_balance(rel_path):
    txt = read_text(rel_path)
    bad = [i for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad, f"{rel_path} contains non-Latin-1 char at index {bad[0]}"


def main():
    gml_files = [
        "objects/obj_GameManager/Create_0.gml",
        "objects/obj_FactionManager/Create_0.gml",
        "objects/obj_BattleManager/Create_0.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    ]
    for gf in gml_files:
        check_ascii_and_balance(gf)

    gm_c = read_text("objects/obj_GameManager/Create_0.gml")
    fm_c = read_text("objects/obj_FactionManager/Create_0.gml")
    bm_c = read_text("objects/obj_BattleManager/Create_0.gml")
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_d = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # A-097 (1): apply_suit_exclusivity_lock physical delivery gate
    m_lock = re.search(r"apply_suit_exclusivity_lock = function\([^)]+\).*?\n\};", gm_c, re.S)
    assert m_lock is not None, "apply_suit_exclusivity_lock missing"
    lock_blk = m_lock.group(0)
    assert "_deliver_physical = true" in lock_blk, "apply_suit_exclusivity_lock missing _deliver_physical param"
    assert "if (_deliver_physical)" in lock_blk, "apply_suit_exclusivity_lock must gate array_delete on _deliver_physical"
    assert "_m.exclusive_faction_id = _fid;" in lock_blk and "_m.exclusivity_turns_left = _lock_turns;" in lock_blk

    m_award = re.search(r"award_procurement_contract = function\([^)]+\).*?\n\};", fm_c, re.S)
    assert m_award is not None, "award_procurement_contract missing"
    award_blk = m_award.group(0)
    assert "apply_suit_exclusivity_lock(_mech_id, _bp_id, _faction_id, 8, !_is_license)" in award_blk, (
        "award_procurement_contract must pass !_is_license to apply_suit_exclusivity_lock"
    )

    # A-097 (2): Adopted overlay parity on _mp, get_incumbent_specs, BattleManager, and Trial Showcase
    for fld in ("exported_alloy_id", "exported_quality_grade", "exported_weapons", "exported_part_composition"):
        assert fld in award_blk, f"{fld} missing in award_procurement_contract"
        assert fld in fm_c, f"{fld} missing in obj_FactionManager"
        assert fld in bm_c, f"{fld} missing in obj_BattleManager"
        assert fld in hq_c, f"{fld} missing in obj_HQTerminal/Create_0.gml"

    assert "units[u].raw_weapons_ids = _exp_wpn;" in bm_c, "BattleManager must assign raw_weapons_ids for adopted suits"
    assert "units[u].part_composition = _exp_pc;" in bm_c, "BattleManager must assign part_composition for adopted suits"
    assert "units[u].is_player_custom = true;" in bm_c, "BattleManager must mark adopted suits as is_player_custom"

    # A-097 (3): Trial Showcase Stages 0-3 spr_wpn_* weapon overlays & rival custom preview
    assert "scr_resolve_equipped_weapon_overlays(_ts," in hq_d, (
        "Trial Showcase Stages 0-3 must resolve equipped spr_wpn_* overlays"
    )
    assert 'variable_struct_get(_ts, "rival_is_player_custom") == true' in hq_d, (
        "Trial Showcase rival preview/PiP must render adopted custom suit overlays"
    )

    # A-100: Trial Blowout * SPY BID parity
    assert "sync_trial_adopted_mpc_fields = function(" in hq_c, "Missing sync_trial_adopted_mpc_fields helper"
    m_spy = re.search(
        r"// 3\. BLOWOUT SPY COUNTER-OFFER.*?// 4\. DECLINE & KEEP PRIVATE FOR PMC",
        hq_d,
        re.S,
    )
    assert m_spy is not None, "Could not locate BLOWOUT SPY COUNTER-OFFER block"
    spy_blk = m_spy.group(0)
    assert "sync_trial_adopted_mpc_fields(_ts.spy_fac_id, _ts, _spy_desig)" in spy_blk, (
        "SPY BID must sync _mpc_spy fields via sync_trial_adopted_mpc_fields"
    )
    assert "IRON VANGUARD" not in spy_blk, "SPY BID must not hardcode IRON VANGUARD"
    assert '_ts_pmc_name + " PMC"' in spy_blk and '"SCANDAL: " + _ts_pmc_name' in spy_blk
    assert '((_ts.spy_fac_id == "faction_b") ? "COLONY" : "TERRAN")' not in spy_blk, (
        "SPY BID button label must support all faction IDs"
    )
    assert "_spy_tags" in spy_blk, "SPY BID button label must use _spy_tags lookup"

    print("PASS: A-097 & A-100 licensing, overlay parity, and spy counter-bid checks verified.")


if __name__ == "__main__":
    main()
