#!/usr/bin/env python3
"""
Regression verification suite for [LANE-A] tickets A-099 and A-110:
  - A-099:
      1) scr_draw_animated_mobile_suit.gml provides scr_resolve_refit_weapon_part(),
         scr_resolve_refit_melee_trial_bonus(), scr_resolve_combat_weapon_entry(),
         and scr_sync_mech_refit_fields() updating part_composition.weapon,
         weapon_damage, combat_rating, and weapon_overlay_primary/secondary.
      2) obj_HQTerminal/Draw_64.gml invokes scr_sync_mech_refit_fields() in both
         WPN: and MEL: Hangar refit click handlers.
      3) obj_BattleManager/Create_0.gml prioritizes _dm.weapons[] via
         scr_resolve_combat_weapon_entry() instead of bypassing _dm.weapons[]
         with hardcoded "Ace Beam Saber" when part_composition.weapon exists.
      4) obj_HQTerminal/Create_0.gml build_trial_showcase_payload() honors
         _sel_m.weapons[] via scr_resolve_refit_weapon_part() and
         scr_resolve_refit_melee_trial_bonus() and forwards weapon overlays.
  - A-110:
      1) scr_resolve_equipped_weapon_overlays() resolves _prim_id unconditionally
         when _prim_id != "" (not gated by _res.primary_spr == -1) so
         refitted weapons[0] overrides stale weapon_overlay_primary strings.
      2) scr_sync_mech_refit_fields() refreshes weapon_overlay_primary and
         weapon_overlay_secondary on refit.
"""
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def check_pure_ascii_and_balance(rel_path):
    txt = read_text(rel_path)
    bad = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 255]
    assert not bad, f"{rel_path} contains non-Latin-1 char U+{bad[0][1]:04X} at index {bad[0][0]}"
    bad_ascii = [(i, ord(ch)) for i, ch in enumerate(txt) if ord(ch) > 127]
    assert not bad_ascii, f"{rel_path} contains non-ASCII char U+{bad_ascii[0][1]:04X} at index {bad_ascii[0][0]}"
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
        "scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_BattleManager/Create_0.gml",
    ]
    for path in gml_files:
        check_pure_ascii_and_balance(path)

    ms_draw = read_text(gml_files[0])
    hq_d = read_text(gml_files[1])
    hq_c = read_text(gml_files[2])
    bm_c = read_text(gml_files[3])

    # A-099 & A-110 helpers in scr_draw_animated_mobile_suit.gml
    for fn in (
        "function scr_resolve_refit_weapon_part(",
        "function scr_resolve_refit_melee_trial_bonus(",
        "function scr_resolve_combat_weapon_entry(",
        "function scr_sync_mech_refit_fields(",
    ):
        assert fn in ms_draw, f"Missing helper {fn} in scr_draw_animated_mobile_suit.gml"

    assert "} else if (_prim_id != \"\") {" in ms_draw, (
        "scr_resolve_equipped_weapon_overlays must resolve _prim_id unconditionally over stale weapon_overlay_primary"
    )
    assert "} else if (_res.primary_spr == -1 && _prim_id != \"\") {" not in ms_draw, (
        "Stale _res.primary_spr == -1 gate still blocks _prim_id in scr_resolve_equipped_weapon_overlays"
    )

    sync_idx = ms_draw.index("function scr_sync_mech_refit_fields(")
    sync_end = ms_draw.index("\n/// @function scr_draw_alloy_and_tier_overlays", sync_idx)
    sync_blk = ms_draw[sync_idx:sync_end]
    for req in (
        "_mech.part_composition.weapon = _new_prim_part",
        "_mech.weapon_damage = _new_prim_part.damage",
        "_mech.power_output =",
        "_mech.weight_tonnes =",
        "_mech.speed =",
        "_mech.combat_rating =",
        "_mech.weapon_overlay_primary =",
        "scr_resolve_equipped_weapon_overlays(_mech, \"idle\")",
    ):
        assert req in sync_blk, f"scr_sync_mech_refit_fields missing {req}"

    # HQTerminal/Draw_64.gml refit buttons call scr_sync_mech_refit_fields
    assert hq_d.count("scr_sync_mech_refit_fields(_sel_m,") >= 2, (
        "Expected scr_sync_mech_refit_fields(_sel_m, ...) in both WPN: and MEL: refit handlers"
    )

    # HQTerminal/Create_0.gml build_trial_showcase_payload & trial_showcase copy
    payload_idx = hq_c.index("build_trial_showcase_payload = function(")
    payload_end = hq_c.index("\n};", payload_idx)
    payload_blk = hq_c[payload_idx:payload_end]
    assert "scr_resolve_refit_weapon_part(" in payload_blk, (
        "build_trial_showcase_payload must resolve weapons[0] via scr_resolve_refit_weapon_part()"
    )
    assert "scr_resolve_refit_melee_trial_bonus(" in payload_blk, (
        "build_trial_showcase_payload must apply scr_resolve_refit_melee_trial_bonus()"
    )
    assert "weapon_overlay_primary:" in payload_blk and "weapon_overlay_secondary:" in payload_blk, (
        "build_trial_showcase_payload must forward weapon_overlay_primary & weapon_overlay_secondary"
    )
    assert "trial_showcase.weapon_overlay_primary =" in hq_c, (
        "start_military_trial_showcase must populate trial_showcase.weapon_overlay_primary"
    )

    # BattleManager/Create_0.gml honors _dm.weapons[] via scr_resolve_combat_weapons_list()
    bm_wpn_idx = bm_c.index("var _raw_dm_wpns =")
    bm_wpn_blk = bm_c[bm_wpn_idx:bm_wpn_idx + 600]
    assert "scr_resolve_combat_weapons_list(_raw_dm_wpns, _cw_part, true)" in bm_wpn_blk, (
        "BattleManager unit weapon sync must delegate to scr_resolve_combat_weapons_list()"
    )
    assert "\"Ace Beam Saber\"" not in bm_wpn_blk, (
        "BattleManager unit weapon sync still hardcodes Ace Beam Saber"
    )
    cw_list_idx = ms_draw.index("function scr_resolve_combat_weapons_list(")
    cw_list_end = ms_draw.index("\n/// @function scr_sync_mech_refit_fields", cw_list_idx)
    cw_list_blk = ms_draw[cw_list_idx:cw_list_end]
    assert "scr_resolve_combat_weapon_entry(" in cw_list_blk, (
        "scr_resolve_combat_weapons_list must use scr_resolve_combat_weapon_entry()"
    )
    assert cw_list_blk.index("is_array(_raw_wpns)") < cw_list_blk.index("var _fb = scr_resolve_combat_weapon_entry("), (
        "scr_resolve_combat_weapons_list must prioritize _raw_wpns before falling back to part_composition.weapon"
    )

    print("PASS: A-099 & A-110 Hangar refit stats, combat/trial sync, and weapon overlay checks verified.")


if __name__ == "__main__":
    main()
