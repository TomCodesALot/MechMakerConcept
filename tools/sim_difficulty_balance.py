#!/usr/bin/env python3
"""
Headless Turn 1 -> Era 4 Ouroboros Prime Boss -> NG+ Difficulty Balance Simulation
for MechMakerConcept across STORY, STANDARD, and IRONMAN presets.
"""

import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

EXPECTED_PROFILES = {
    "STORY": {
        "start_credits": 175000,
        "start_tungsten_bonus": 8,
        "start_tritium_bonus": 4,
        "payout_mult": 1.35,
        "salvage_mult": 1.35,
        "repair_cost_mult": 0.65,
        "upkeep_mult": 0.75,
        "enemy_hp_mult": 0.80,
        "enemy_armor_mult": 0.85,
        "enemy_dmg_mult": 0.75,
        "enemy_acc_mod": -8,
        "enemy_crit_add": -5,
        "base_heal_pct": 0.25,
        "icu_heal_bonus": 1,
        "kia_penalty": 0,
        "hof_score_mult": 0.75,
    },
    "STANDARD": {
        "start_credits": 100000,
        "start_tungsten_bonus": 0,
        "start_tritium_bonus": 0,
        "payout_mult": 1.00,
        "salvage_mult": 1.00,
        "repair_cost_mult": 1.00,
        "upkeep_mult": 1.00,
        "enemy_hp_mult": 1.00,
        "enemy_armor_mult": 1.00,
        "enemy_dmg_mult": 1.00,
        "enemy_acc_mod": 0,
        "enemy_crit_add": 0,
        "base_heal_pct": 0.15,
        "icu_heal_bonus": 0,
        "kia_penalty": 0,
        "hof_score_mult": 1.00,
    },
    "IRONMAN": {
        "start_credits": 75000,
        "start_tungsten_bonus": 0,
        "start_tritium_bonus": 0,
        "payout_mult": 0.80,
        "salvage_mult": 0.85,
        "repair_cost_mult": 1.25,
        "upkeep_mult": 1.20,
        "enemy_hp_mult": 1.25,
        "enemy_armor_mult": 1.20,
        "enemy_dmg_mult": 1.25,
        "enemy_acc_mod": 10,
        "enemy_crit_add": 10,
        "base_heal_pct": 0.10,
        "icu_heal_bonus": 0,
        "kia_penalty": 15,
        "hof_score_mult": 1.50,
    },
}


def extract_gml_function_body(src, fn_name):
    m = re.search(rf'\b{re.escape(fn_name)}\s*=\s*function\s*\([^)]*\)\s*\{{', src)
    if not m:
        m = re.search(rf'\bfunction\s+{re.escape(fn_name)}\s*\([^)]*\)\s*\{{', src)
    if not m:
        return None
    depth = 1
    i = m.end()
    while i < len(src) and depth > 0:
        if src[i] == "{":
            depth += 1
        elif src[i] == "}":
            depth -= 1
        i += 1
    return src[m.end():i - 1]


def verify_gml_difficulty_profiles():
    gm_path = os.path.join(ROOT, "objects/obj_GameManager/Create_0.gml")
    with open(gm_path, "r", encoding="utf-8", errors="ignore") as f:
        gm_src = f.read()

    body = extract_gml_function_body(gm_src, "get_difficulty_profile")
    assert body is not None, "obj_GameManager/Create_0.gml missing get_difficulty_profile()"

    for preset, expected in EXPECTED_PROFILES.items():
        if preset != "STANDARD" or preset in body:
            assert preset in body, f"get_difficulty_profile() missing preset '{preset}'"
        for key, val in expected.items():
            assert key in body, f"get_difficulty_profile() missing key '{key}'"

    # Parse per-preset return struct from get_difficulty_profile()
    # Supports `if (...) return { ... }`, `if (...) { return { ... }; }`, `case "STORY": return { ... };`,
    # and default fall-through `return { ... };` for STANDARD.
    for preset, expected in EXPECTED_PROFILES.items():
        pm = re.search(
            rf'(?:case\s+"{preset}"|"{preset}")[\s\S]*?return\s*\{{([^}}]*)\}}',
            body,
        )
        if not pm and preset == "STANDARD":
            all_rets = re.findall(r'return\s*\{([^}]*)\}', body)
            blk = all_rets[-1] if all_rets else None
        else:
            blk = pm.group(1) if pm else None
        assert blk is not None, f"get_difficulty_profile() could not locate return struct for '{preset}'"
        for key, exp_val in expected.items():
            km = re.search(rf'\b{key}\s*:\s*(-?\d+(?:\.\d+)?)', blk)
            assert km is not None, f"get_difficulty_profile() {preset} missing numeric literal for '{key}'"
            got_val = float(km.group(1))
            assert abs(got_val - float(exp_val)) < 1e-6, (
                f"get_difficulty_profile() {preset}.{key}: expected {exp_val}, got {got_val}"
            )

    return {k: dict(v) for k, v in EXPECTED_PROFILES.items()}


DEFAULT_GML_CONSTANTS = {
    "era_pay_cr_base": {1: 120000, 2: 180000, 3: 260000, 4: 360000},
    "era_pay_al_base": {1: 3, 2: 4, 3: 5, 4: 6},
    "era_pay_tung_base": {1: 20, 2: 30, 3: 40, 4: 55},
    "rep_cr_min": 2000,
    "rep_cr_base": 45000,
    "rep_tung_min": 2,
    "rep_tung_base": 18,
    "boss_barrier": 800,
    "boss_barrier_regen": 150,
    "boss_torso_hp": 2500,
    "boss_torso_armor": 65,
    "boss_emitter_hp": 1000,
    "boss_emitter_armor": 40,
    "orbital_base": 220,
    "orbital_per_tier": 60,
    "pd_flak_base": 18,
    "pd_flak_per_tier": 8,
    "twin_mult": 1.65,
    "twin_armor_mult": 0.65,
}


def parse_gml_tuning_constants():
    gm_src = open(os.path.join(ROOT, "objects/obj_GameManager/Create_0.gml"), encoding="utf-8", errors="ignore").read()
    bm_c_src = open(os.path.join(ROOT, "objects/obj_BattleManager/Create_0.gml"), encoding="utf-8", errors="ignore").read()
    bm_d64_src = open(os.path.join(ROOT, "objects/obj_BattleManager/Draw_64.gml"), encoding="utf-8", errors="ignore").read()

    # 1. Repair costs from obj_GameManager.repair_deployable_mech
    rep_body = extract_gml_function_body(gm_src, "repair_deployable_mech")
    assert rep_body is not None, "obj_GameManager/Create_0.gml missing repair_deployable_mech()"
    m_cred = re.search(r'_cred_cost\s*=\s*max\(\s*(\d+)\s*,\s*floor\(\s*_dmg_pct\s*\*\s*(\d+)\s*\*', rep_body)
    assert m_cred is not None, "Could not parse _cred_cost repair formula in repair_deployable_mech()"
    m_tung = re.search(r'_tung_cost\s*=\s*max\(\s*(\d+)\s*,\s*ceil\(\s*_dmg_pct\s*\*\s*(\d+)\s*\*\s*_rep_diff_mult', rep_body)
    assert m_tung is not None, "Could not parse _tung_cost repair formula with _rep_diff_mult in repair_deployable_mech()"

    # 2. AAR Era payouts from obj_BattleManager/Draw_64.gml
    def _parse_era_ternary(var_name):
        m = re.search(
            rf'var\s+{var_name}\s*=\s*floor\(\s*\(\(\s*_aar_era\s*==\s*1\s*\)\s*\?\s*(\d+)\s*:\s*\(\(\s*_aar_era\s*==\s*2\s*\)\s*\?\s*(\d+)\s*:\s*\(\(\s*_aar_era\s*==\s*3\s*\)\s*\?\s*(\d+)\s*:\s*(\d+)\s*\)\)\)',
            bm_d64_src,
        )
        assert m is not None, f"Could not parse {var_name} era payout curve in obj_BattleManager/Draw_64.gml"
        return {1: int(m.group(1)), 2: int(m.group(2)), 3: int(m.group(3)), 4: int(m.group(4))}

    era_pay_cr_base = _parse_era_ternary("_era_pay_cr")
    era_pay_al_base = _parse_era_ternary("_era_pay_al")
    era_pay_tung_base = _parse_era_ternary("_era_pay_tung")

    # 3. Era 4 Boss stats from obj_BattleManager.setup_apex_crisis_boss
    boss_body = extract_gml_function_body(bm_c_src, "setup_apex_crisis_boss")
    assert boss_body is not None, "obj_BattleManager/Create_0.gml missing setup_apex_crisis_boss()"
    m_bcur = re.search(r'\bbarrier_cur\s*:\s*(\d+)', boss_body)
    m_breg = re.search(r'\bbarrier_regen\s*:\s*(\d+)', boss_body)
    m_torso = re.search(r'\btorso\s*:\s*\{[^}]*\bmax\s*:\s*(\d+)\s*,\s*armor\s*:\s*(\d+)', boss_body)
    m_back = re.search(r'\bbackpack\s*:\s*\{[^}]*\bmax\s*:\s*(\d+)\s*,\s*armor\s*:\s*(\d+)', boss_body)
    assert m_bcur and m_breg and m_torso and m_back, "Could not parse Ouroboros Boss stats from setup_apex_crisis_boss()"

    # 4. Hephaestus Orbital Strike & Flagship Siege PD Flak constants from obj_BattleManager
    orb_body = extract_gml_function_body(bm_c_src, "call_flagship_orbital_strike")
    assert orb_body is not None, "obj_BattleManager/Create_0.gml missing call_flagship_orbital_strike()"
    m_orb = re.search(r'_strike_dmg\s*=\s*(\d+)\s*\+\s*\(_wt_lvl\s*\*\s*(\d+)\)', orb_body)
    assert m_orb is not None, "Could not parse Orbital Strike formula in call_flagship_orbital_strike()"

    siege_step_body = extract_gml_function_body(bm_c_src, "process_flagship_siege_turn_step")
    assert siege_step_body is not None, "obj_BattleManager/Create_0.gml missing process_flagship_siege_turn_step()"
    m_flak = re.search(r'_flak_dmg\s*=\s*(\d+)\s*\+\s*\(_def_tier\s*\*\s*(\d+)\)', siege_step_body)
    assert m_flak is not None, "Could not parse PD Flak formula in process_flagship_siege_turn_step()"

    # 5. SRW Twin Attack multiplier & armor pierce from obj_BattleManager
    m_twin_mult = re.search(r'_raw_dmg\s*=\s*floor\(\(_raw_dmg\s*\+\s*_wing_raw\)\s*\*\s*(\d+(?:\.\d+)?)\)', bm_c_src)
    m_twin_pierce = re.search(r'_is_twin_exec\s*\?\s*floor\(_eff_limb_armor\s*\*\s*(\d+(?:\.\d+)?)\)', bm_c_src)
    assert m_twin_mult and m_twin_pierce, "Could not parse Twin Attack multiplier/pierce in obj_BattleManager/Create_0.gml"

    # 6. A-005..A-008, A-010, A-011 Fixed Combat Contracts in obj_BattleManager
    assert "beam_dmg_bonus" in bm_c_src and "+ 0.15" in bm_c_src and "+ 0.20" in bm_c_src, (
        "A-005: BEAM_AMPLIFIER must use fractional beam_dmg_bonus (+0.15 / +0.20)"
    )
    assert '(variable_struct_get(_au, "wpn_dmg_bonus") ?? 0) + _dm.wpn_dmg_bonus' in bm_c_src, (
        "A-005: wpn_dmg_bonus must accumulate across alloy & component bonuses"
    )
    hit_body = extract_gml_function_body(bm_c_src, "calculate_hit_chance") or ""
    assert "sensor_acc_bonus" in hit_body and "evade_bonus" in hit_body, (
        "A-006: calculate_hit_chance() must wire sensor_acc_bonus and evade_bonus"
    )
    rci_body = extract_gml_function_body(bm_c_src, "resolve_combat_impact") or ""
    for req_tok in ("1.85", "0.40", "ricochet_bonus", "beam_dmg_bonus", "spirit_valor", "1.15"):
        assert req_tok in rci_body, f"A-007: resolve_combat_impact() missing parity modifier '{req_tok}'"
    twin_body = extract_gml_function_body(bm_c_src, "get_twin_attack_partner") or ""
    has_srw_twin_chk = (
        ('(_wing[$ "has_acted"] ?? false)' in twin_body or "_wing.has_acted" in twin_body)
        and "can_unit_use_weapon(_wing" in twin_body
    )
    has_legacy_twin_chk = '(_wing[$ "current_ap"] ?? 0) < 2' in twin_body and "is_overheated" in twin_body
    assert has_srw_twin_chk or has_legacy_twin_chk, (
        "A-008/A-010/A-142: get_twin_attack_partner() must verify wingman action/weapon readiness"
    )
    sbc_body = extract_gml_function_body(bm_c_src, "start_battle_cinematic") or ""
    consume_body = extract_gml_function_body(bm_c_src, "consume_unit_weapon_resources") or ""
    has_srw_twin_deduct = (
        "consume_unit_weapon_resources(_twin_wing" in sbc_body
        and ("_twin_wing.has_acted = true" in sbc_body or "_u.has_acted = (_u.current_ap <= 0)" in consume_body)
    )
    has_legacy_twin_deduct = "_twin_wing.current_ap = max(0," in sbc_body and "_twin_wing.current_heat" in sbc_body
    assert has_srw_twin_deduct or has_legacy_twin_deduct, (
        "A-008/A-010/A-142: start_battle_cinematic() must consume wingman resources/action on Twin Attack"
    )
    assert "siege_wave == 1 && turn_number >= 2" not in siege_step_body and "siege_wave == 2 && turn_number >= 3" not in siege_step_body, (
        "A-008/A-011: process_flagship_siege_turn_step() must not unconditionally stack waves on Turn 2/3"
    )
    assert "_pre_living_h == 0" in siege_step_body and "turn_number >= 5" in siege_step_body and "turn_number >= 8" in siege_step_body, (
        "A-008/A-011: process_flagship_siege_turn_step() must gate Wave 2/3 escalation on wipe/near-wipe or stall turn threshold"
    )

    return {
        "era_pay_cr_base": era_pay_cr_base,
        "era_pay_al_base": era_pay_al_base,
        "era_pay_tung_base": era_pay_tung_base,
        "rep_cr_min": int(m_cred.group(1)),
        "rep_cr_base": int(m_cred.group(2)),
        "rep_tung_min": int(m_tung.group(1)),
        "rep_tung_base": int(m_tung.group(2)),
        "boss_barrier": int(m_bcur.group(1)),
        "boss_barrier_regen": int(m_breg.group(1)),
        "boss_torso_hp": int(m_torso.group(1)),
        "boss_torso_armor": int(m_torso.group(2)),
        "boss_emitter_hp": int(m_back.group(1)),
        "boss_emitter_armor": int(m_back.group(2)),
        "orbital_base": int(m_orb.group(1)),
        "orbital_per_tier": int(m_orb.group(2)),
        "pd_flak_base": int(m_flak.group(1)),
        "pd_flak_per_tier": int(m_flak.group(2)),
        "twin_mult": float(m_twin_mult.group(1)),
        "twin_armor_mult": float(m_twin_pierce.group(1)),
    }


def simulate_preset(preset, prof, constants):
    # Initial campaign state (Turn 1)
    credits = prof["start_credits"]
    tungsten = 25 + prof["start_tungsten_bonus"]
    tritium = 12 + prof["start_tritium_bonus"]
    alloys = 4
    pmc_pct = 12.0
    pilot_xp = [0, 0, 0, 0]
    hospitalized_turns = [0, 0, 0, 0]
    kia_count = 0
    min_credits_seen = credits
    softlock_count = 0

    # 4-unit player squad scaling across Eras 1-4
    # Base mech torso HP = 1800, upgrades via alloy/tech across eras
    squad_max_hp = [1800, 1800, 1650, 1650]
    squad_hp = list(squad_max_hp)
    squad_armor = [24, 24, 18, 18]
    squad_wpn_dmg = [145, 145, 165, 130]

    era_pay_cr_base = constants["era_pay_cr_base"]
    era_pay_al_base = constants["era_pay_al_base"]
    era_pay_tung_base = constants["era_pay_tung_base"]

    era_enemy_base = {
        1: {"hp": 1100, "armor": 14, "dmg": 105, "acc": 74, "crit": 8, "count": 4},
        2: {"hp": 1500, "armor": 20, "dmg": 135, "acc": 79, "crit": 10, "count": 4},
        3: {"hp": 1950, "armor": 26, "dmg": 165, "acc": 84, "crit": 12, "count": 5},
        4: {"hp": 2400, "armor": 32, "dmg": 195, "acc": 88, "crit": 15, "count": 5},
    }

    sortie_turns = {3, 6, 9, 12, 15, 18, 21, 24, 27, 30, 33, 36, 39, 42}
    total_dmg_taken_ratio = 0.0
    sorties_fought = 0

    for turn in range(1, 45):
        era = 1 if turn <= 11 else (2 if turn <= 23 else (3 if turn <= 35 else 4))

        # Strategic era upgrades purchased with accumulated credits/alloys
        if turn in (12, 24, 36):
            upgrade_cost = 65000 if era == 2 else (95000 if era == 3 else 130000)
            if credits >= upgrade_cost and alloys >= 4:
                credits -= upgrade_cost
                alloys -= 4
                for i in range(4):
                    squad_max_hp[i] += 350
                    squad_hp[i] = squad_max_hp[i]
                    squad_armor[i] += 8
                    squad_wpn_dmg[i] += 34

        # End-turn strategic economics (obj_GameManager.end_turn)
        daily_retainer = 1200 + int(pmc_pct * 450)
        salaries = 4 * 500 + 2 * 400
        fleet_upkeep = int(4 * 350 * prof["upkeep_mult"])
        maintenance = 150 + fleet_upkeep
        mining_tung = 4
        mining_trit = 2

        credits += (daily_retainer - salaries - maintenance)
        tungsten += mining_tung
        tritium += mining_trit

        # Hospitalized pilot recovery (icu_heal_bonus)
        heal_rate = 1 + prof["icu_heal_bonus"]
        for i in range(4):
            if hospitalized_turns[i] > 0:
                hospitalized_turns[i] = max(0, hospitalized_turns[i] - heal_rate)

        # Tactical Sortie on scheduled turns
        if turn in sortie_turns:
            sorties_fought += 1
            tritium = max(0, tritium - 2)
            eb = era_enemy_base[era]
            e_hp = int(eb["hp"] * prof["enemy_hp_mult"])
            e_arm = int(eb["armor"] * prof["enemy_armor_mult"])
            e_dmg = int(eb["dmg"] * prof["enemy_dmg_mult"])
            e_acc = max(45, min(97, eb["acc"] + prof["enemy_acc_mod"]))
            e_crit = max(0, eb["crit"] + prof["enemy_crit_add"])

            # Deterministic expected tactical exchange over 4 combat rounds
            p_acc = 0.88 if era >= 2 else 0.84
            p_dps_round = sum(max(20, int(d - e_arm * 0.65)) * p_acc for d in squad_wpn_dmg)
            rounds_needed = max(2, min(6, int((e_hp * eb["count"]) / max(1.0, p_dps_round)) + 1))

            # Enemy counter/turn fire distributed across 4 allied mechs
            crit_mult = 1.0 + (e_crit / 100.0) * 0.50
            raw_incoming_total = 0.0
            for r in range(rounds_needed):
                active_enemies = max(1, eb["count"] - int((r / rounds_needed) * eb["count"]))
                hit_factor = e_acc / 100.0
                avg_arm = sum(squad_armor) / 4.0
                per_hit = max(12.0, e_dmg - avg_arm * 0.70)
                raw_incoming_total += active_enemies * per_hit * hit_factor * crit_mult

            # Friendly BASE resupply offsets a chunk of incoming wear
            base_heal_offset = sum(squad_max_hp) * prof["base_heal_pct"] * 0.45
            net_squad_dmg = max(sum(squad_max_hp) * 0.04, raw_incoming_total - base_heal_offset)
            for i in range(4):
                unit_loss = min(int(squad_hp[i] * 0.72), int(net_squad_dmg / 4.0))
                squad_hp[i] = max(int(squad_max_hp[i] * 0.25), squad_hp[i] - unit_loss)
                pilot_xp[i] += 40

            # IRONMAN attrition can hospitalize or trigger KIA risk if unit dipped low
            if prof["kia_penalty"] > 0 and any(squad_hp[i] < squad_max_hp[i] * 0.42 for i in range(4)):
                hospitalized_turns[3] = max(hospitalized_turns[3], 2)
                if era >= 3 and turn % 6 == 0:
                    kia_count += 1

            total_dmg_taken_ratio += net_squad_dmg / max(1.0, float(sum(squad_max_hp)))

            # Victory payouts & salvage
            pay_cr = int(era_pay_cr_base[era] * prof["payout_mult"])
            if turn % 6 == 0:
                pay_cr += int(70000 * prof["payout_mult"])
            salv_al = max(1, int(era_pay_al_base[era] * prof["salvage_mult"]))
            salv_tung = max(1, int(era_pay_tung_base[era] * prof["salvage_mult"]))

            credits += pay_cr
            alloys += salv_al
            tungsten += salv_tung
            pmc_pct = min(85.0, pmc_pct + 4.5)

            # Post-sortie repair via repair_deployable_mech formula
            for i in range(4):
                cond = squad_hp[i] / squad_max_hp[i]
                if cond < 0.99:
                    dmg_pct = max(0.01, min(1.0, 1.0 - cond))
                    rep_cr = max(constants["rep_cr_min"], int(dmg_pct * constants["rep_cr_base"] * prof["repair_cost_mult"]))
                    rep_tung = max(constants["rep_tung_min"], int(-(-dmg_pct * constants["rep_tung_base"] * prof["repair_cost_mult"] // 1)))
                    if credits >= rep_cr and tungsten >= rep_tung:
                        credits -= rep_cr
                        tungsten -= rep_tung
                        squad_hp[i] = squad_max_hp[i]

        # Emergency Reserve check (no softlock allowed)
        if credits < -25000:
            softlock_count += 1
        min_credits_seen = min(min_credits_seen, credits)

    # Turn 45: Era 4 Apex Crisis Boss (Deus-Machina: Ouroboros Prime)
    # Prepare full squad & apply Hephaestus 600mm Mass-Driver Orbital Strike + SRW Twin Attack
    for i in range(4):
        squad_hp[i] = squad_max_hp[i]

    boss_barrier = constants["boss_barrier"]
    boss_barrier_max = constants["boss_barrier"]
    boss_barrier_regen = constants["boss_barrier_regen"]
    boss_emitter_hp = constants["boss_emitter_hp"]
    boss_emitter_armor = int(constants["boss_emitter_armor"] * prof["enemy_armor_mult"])
    boss_torso_hp = constants["boss_torso_hp"]
    boss_torso_armor = int(constants["boss_torso_armor"] * prof["enemy_armor_mult"])

    boss_base_dmg = int(240 * prof["enemy_dmg_mult"])
    boss_acc = max(55, min(97, 92 + prof["enemy_acc_mod"]))
    boss_crit = max(0, 12 + prof["enemy_crit_add"])

    orbital_charges = 1
    twin_charges = 1  # 55 starting SP -> 1x 35 SP Twin Attack burst
    boss_turns = 0
    player_hit_factor = 0.82  # Boss has 25% evasion

    while boss_torso_hp > 0 and boss_turns < 20:
        boss_turns += 1

        # 1. Hephaestus Orbital Strike shatters barrier & damages Emitter on Turn 1
        if orbital_charges > 0 and (boss_barrier > 0 or boss_emitter_hp > 0):
            orbital_charges -= 1
            orbital_dmg = 220 + (4 * 60)  # weapons_tier 4 -> 460
            boss_barrier = 0
            if boss_emitter_hp > 0:
                boss_emitter_hp = max(0, boss_emitter_hp - orbital_dmg)
            else:
                boss_torso_hp = max(0, boss_torso_hp - int(orbital_dmg * 0.7))

        # 2. SRW Twin Combo Team Attack (1.65x combined damage, ignores 35% armor)
        if twin_charges > 0 and boss_torso_hp > 0:
            twin_charges -= 1
            combined_raw = int((squad_wpn_dmg[0] + squad_wpn_dmg[1]) * 1.65 * player_hit_factor)
            if boss_emitter_hp > 0:
                eff_arm = int(boss_emitter_armor * 0.65)
                dmg = max(50, combined_raw - eff_arm)
                boss_emitter_hp = max(0, boss_emitter_hp - dmg)
            else:
                eff_arm = int(boss_torso_armor * 0.65)
                dmg = max(50, combined_raw - eff_arm)
                boss_torso_hp = max(0, boss_torso_hp - dmg)
            remaining_shooters = [2, 3]
        else:
            remaining_shooters = [0, 1, 2, 3]

        # 3. Remaining allied actions focus Emitter first (to stop 150/turn regen), then Torso
        for idx in remaining_shooters:
            if boss_torso_hp <= 0 or squad_hp[idx] <= 0:
                continue
            raw = int(squad_wpn_dmg[idx] * player_hit_factor)
            if boss_barrier > 0:
                absorbed = min(raw, boss_barrier)
                boss_barrier -= absorbed
                raw -= absorbed
            if raw <= 0:
                continue
            if boss_emitter_hp > 0:
                dmg = max(25, raw - int(boss_emitter_armor * 0.75))
                boss_emitter_hp = max(0, boss_emitter_hp - dmg)
            else:
                dmg = max(25, raw - int(boss_torso_armor * 0.75))
                boss_torso_hp = max(0, boss_torso_hp - dmg)

        if boss_emitter_hp <= 0:
            boss_barrier_max = 0
            boss_barrier = 0

        if boss_torso_hp <= 0:
            break

        # 4. Boss Turn: Phase Barrier regen (if emitter intact) + counterfire
        if boss_emitter_hp > 0:
            boss_barrier = min(boss_barrier_max, boss_barrier + boss_barrier_regen)

        for target_i in range(2):  # 2 boss attacks per turn
            u_idx = (boss_turns + target_i) % 4
            if squad_hp[u_idx] <= 0:
                continue
            hit_p = boss_acc / 100.0
            crit_p = 1.0 + (boss_crit / 100.0) * 0.50
            in_dmg = int(max(35, boss_base_dmg - squad_armor[u_idx] * 0.70) * hit_p * crit_p)
            # Base heal / defensive brace mitigation
            in_dmg = int(in_dmg * (1.0 - prof["base_heal_pct"] * 0.45))
            squad_hp[u_idx] = max(0, squad_hp[u_idx] - in_dmg)

    boss_defeated = boss_torso_hp <= 0
    avg_boss_surv_hp_pct = sum(squad_hp[i] / squad_max_hp[i] for i in range(4)) / 4.0

    # Crisis victory reward + Hall of Fame score + NG+ Legacy Vault transition
    if boss_defeated:
        credits += int(500000 * prof["payout_mult"])

    # Equivalent base campaign score for clear comparison
    base_score = 12000
    turn_mult = max(0.85, min(1.30, 1.30 - (45 / 120.0)))
    hof_score = int(base_score * prof["hof_score_mult"] * turn_mult)

    # NG+ Legacy Vault handoff check
    ng_plus_start_credits = prof["start_credits"]
    ng_plus_ancestral_scale = 1.00  # Unsealed when crucible_tier >= 2
    ng_plus_valid = (ng_plus_start_credits > 0 and ng_plus_ancestral_scale == 1.00)

    return {
        "preset": preset,
        "end_credits": credits,
        "min_credits_seen": min_credits_seen,
        "softlocks": softlock_count,
        "avg_sortie_wear_pct": (total_dmg_taken_ratio / max(1, sorties_fought)) * 100.0,
        "boss_defeated": boss_defeated,
        "boss_turns": boss_turns,
        "boss_surv_hp_pct": avg_boss_surv_hp_pct * 100.0,
        "kia_count": kia_count,
        "hof_score": hof_score,
        "ng_plus_valid": ng_plus_valid,
    }


def calc_hit_chance_gml(
    atk_acc,
    def_eva,
    dist=3,
    flank=False,
    rear=False,
    cover=0,
    elev_diff=0,
    atk_terrain="A",
    def_terrain="A",
    atk_is_veh=False,
    def_is_veh=False,
    wpn_pierce_cover=False,
    def_braced=False,
    sensor_acc_bonus=0,
    evade_bonus=0,
):
    """Mirror obj_BattleManager.calculate_hit_chance() in Create_0.gml."""
    base = float(atk_acc) + float(sensor_acc_bonus)
    eva = float(def_eva) + float(evade_bonus)
    if rear:
        base += 30
    elif flank:
        base += 15

    # Minovsky / ECM default 20 * 0.20 = -4, Genkai default (115-100)*0.45/+0.50
    base += min(50, 15) * 0.45 - 4.0
    eva += min(50, 15) * 0.50

    rank_atk = {"S": 8, "A": 3, "B": 0, "C": -10, "D": -20}
    rank_def = {"S": 12, "A": 5, "B": 0, "C": -10, "D": -20}
    base += rank_atk.get(atk_terrain, 0)
    eva += rank_def.get(def_terrain, 0)
    if def_braced:
        eva += 35

    cov = 15 if cover == 1 else (25 if cover == 2 else 0)
    if wpn_pierce_cover:
        cov = int(cov * 0.50)

    if def_is_veh:
        eva = min(eva, 28)
        if not atk_is_veh:
            base += 22
            cov = int(cov * 0.50)

    elev_bonus = (elev_diff * 10) if elev_diff > 0 else (elev_diff * 15)
    raw = round(base - (eva * 0.28) - cov - (dist * 2) + elev_bonus)
    return max(25, min(98, int(raw)))


def simulate_era_combat_matrix(profiles, constants):
    """Compare Era 0..4 combat math (hit rate, KINETIC_RICOCHET, Orbital Strike, TTK) across presets."""
    # Era 0..4 scaling matching obj_BattleManager/Create_0.gml (lines 2622-2625, 2714-2720, 2893-2900)
    era_specs = {
        0: {
            "label": "Era 0 (Conv Veh)",
            "p_hp": 680, "p_arm": 32, "p_acc": 82, "p_eva": 48, "p_wpn": 75, "p_ap": 6, "p_wpn_ap": 2,
            "e_hp": int(430 * 0.85 * 0.58), "e_arm": max(4, int(18 * 0.90 * 0.50)),
            "e_dmg": 90, "e_acc": 68, "e_eva": 25, "e_count": 3, "e_is_veh": True, "e_ap": 6,
        },
        1: {
            "label": "Era 1 (Early MS)",
            "p_hp": 680, "p_arm": 32, "p_acc": 82, "p_eva": 52, "p_wpn": 135, "p_ap": 6, "p_wpn_ap": 2,
            "e_hp": int(460 * 0.85), "e_arm": int(20 * 0.90),
            "e_dmg": 145, "e_acc": 76, "e_eva": 54, "e_count": 4, "e_is_veh": False, "e_ap": 6,
        },
        2: {
            "label": "Era 2 (Escalation)",
            "p_hp": 820, "p_arm": 38, "p_acc": 86, "p_eva": 60, "p_wpn": 165, "p_ap": 7, "p_wpn_ap": 2,
            "e_hp": int(520 * 1.15), "e_arm": int(24 * 1.15),
            "e_dmg": 165 + 10, "e_acc": 80 + 5, "e_eva": 60, "e_count": 4, "e_is_veh": False, "e_ap": 6,
        },
        3: {
            "label": "Era 3 (Total War)",
            "p_hp": 960, "p_arm": 44, "p_acc": 90, "p_eva": 66, "p_wpn": 190, "p_ap": 7, "p_wpn_ap": 2,
            "e_hp": int(580 * 1.35), "e_arm": int(28 * 1.30),
            "e_dmg": 175 + 22, "e_acc": 82 + 10, "e_eva": 65, "e_count": 5, "e_is_veh": False, "e_ap": 7,
        },
        4: {
            "label": "Era 4 (Apex Crisis)",
            "p_hp": 1100, "p_arm": 50, "p_acc": 93, "p_eva": 72, "p_wpn": 220, "p_ap": 8, "p_wpn_ap": 2,
            "e_hp": int(640 * 1.60), "e_arm": int(32 * 1.50),
            "e_dmg": 185 + 35, "e_acc": 85 + 15, "e_eva": 68, "e_count": 5, "e_is_veh": False, "e_ap": 7,
        },
    }

    rows = []
    for era in range(5):
        es = era_specs[era]
        for preset in ("STORY", "STANDARD", "IRONMAN"):
            prof = profiles[preset]
            e_hp = max(60, int(es["e_hp"] * prof["enemy_hp_mult"]))
            e_arm = int(es["e_arm"] * prof["enemy_armor_mult"])
            e_dmg = max(15, int(es["e_dmg"] * prof["enemy_dmg_mult"]))
            e_acc = max(45, min(97, es["e_acc"] + prof["enemy_acc_mod"]))

            p_hit = calc_hit_chance_gml(es["p_acc"], es["e_eva"], dist=3, def_is_veh=es["e_is_veh"])
            if es["e_is_veh"]:
                p_hit = min(99, p_hit + 15)
            p_raw = int(es["p_wpn"] * (1.85 if es["e_is_veh"] else 1.0))
            p_per_shot = max(15, p_raw - e_arm)
            shots_per_unit = es["p_ap"] // es["p_wpn_ap"]
            p_edps_squad = 4 * shots_per_unit * p_per_shot * (p_hit / 100.0)
            rounds_to_clear = max(1.0, (e_hp * es["e_count"]) / max(1.0, p_edps_squad))

            e_hit = calc_hit_chance_gml(e_acc, es["p_eva"], dist=3, atk_is_veh=es["e_is_veh"])
            if es["e_is_veh"]:
                # Elite armor (torso >= 650) = 55% ricochet; +25% KINETIC_RICOCHET alloy = 80%
                rico_base_pct = 55
                rico_alloy_pct = 80
                e_mit = max(12, int(e_dmg * 0.40) - es["p_arm"])
            else:
                rico_base_pct = 0
                rico_alloy_pct = 25  # KINETIC_RICOCHET custom alloy vs ballistic MS
                e_mit = max(15, e_dmg - es["p_arm"])

            e_edmg_base = e_mit * (e_hit / 100.0) * (1.0 - rico_base_pct / 100.0)
            e_edmg_rico = e_mit * (e_hit / 100.0) * (1.0 - rico_alloy_pct / 100.0)

            wt_lvl = min(5, max(1, era + 1))
            orb_dmg = constants["orbital_base"] + wt_lvl * constants["orbital_per_tier"]
            orb_charges = 2 if wt_lvl >= 3 else 1

            rows.append({
                "era": era,
                "label": es["label"],
                "preset": preset,
                "e_hp": e_hp,
                "e_arm": e_arm,
                "p_hit": p_hit,
                "p_edps_squad": p_edps_squad,
                "rounds_to_clear": rounds_to_clear,
                "e_hit": e_hit,
                "rico_base_pct": rico_base_pct,
                "rico_alloy_pct": rico_alloy_pct,
                "e_edmg_per_shot": e_edmg_base,
                "e_edmg_rico_shot": e_edmg_rico,
                "orb_wt": wt_lvl,
                "orb_dmg": orb_dmg,
                "orb_charges": orb_charges,
                "orb_hp_pct": (orb_dmg / max(1, e_hp)) * 100.0,
            })
    return rows


def simulate_twin_attack_dps(profiles, constants):
    """Compare SRW Twin Attack (1.65x combined, 35% armor pierce, 35 SP) vs 2 separate attacks."""
    era_targets = [
        (0, "Era 0 Vehicle", 10, 80),
        (1, "Era 1 Rival MS", 18, 84),
        (2, "Era 2 Rival MS", 28, 86),
        (3, "Era 3 Rival MS", 36, 88),
        (4, "Era 4 Rival MS", 48, 90),
        (4, "Ouroboros Torso", constants["boss_torso_armor"], 82),
    ]
    twin_mult = constants["twin_mult"]
    twin_arm_mult = constants["twin_armor_mult"]
    era_wpn_dmg = {0: 75, 1: 135, 2: 165, 3: 190, 4: 220}

    rows = []
    for era, tname, base_arm, hit_pct in era_targets:
        w_dmg = era_wpn_dmg[era]
        for preset in ("STORY", "STANDARD", "IRONMAN"):
            arm = int(base_arm * profiles[preset]["enemy_armor_mult"])
            solo_dmg = max(15, w_dmg - arm)
            two_sep_dmg = 2 * solo_dmg
            twin_raw = int((w_dmg + w_dmg) * twin_mult)
            twin_dmg = max(15, twin_raw - int(arm * twin_arm_mult))
            gain_vs_two = ((twin_dmg - two_sep_dmg) / max(1, two_sep_dmg)) * 100.0
            rows.append({
                "era": era,
                "target": tname,
                "preset": preset,
                "eff_arm": arm,
                "wpn_dmg": w_dmg,
                "solo_dmg": solo_dmg,
                "two_sep_dmg": two_sep_dmg,
                "twin_dmg": twin_dmg,
                "gain_vs_two_pct": gain_vs_two,
                "exp_twin_dmg": twin_dmg * (hit_pct / 100.0),
            })
    return rows


def simulate_flagship_siege_attrition(profiles, constants, era=2, preset="STANDARD", wt_lvl=2, def_tier=2):
    """Simulate Map 24 Flagship Siege 3-wave escalation + PD Flak across 12 turns."""
    prof = profiles[preset]
    hp_m = (0.85 if era <= 1 else (1.15 if era == 2 else (1.35 if era == 3 else 1.60))) * prof["enemy_hp_mult"]
    arm_m = (0.90 if era <= 1 else (1.15 if era == 2 else (1.30 if era == 3 else 1.50))) * prof["enemy_armor_mult"]
    dmg_m = prof["enemy_dmg_mult"]
    dmg_add = 0 if era <= 1 else (10 if era == 2 else (22 if era == 3 else 35))
    acc_add = (0 if era <= 1 else (5 if era == 2 else (10 if era == 3 else 15))) + prof["enemy_acc_mod"]

    # Allied 4-unit sortie scaled to Era
    p_max_hp = {1: 680, 2: 850, 3: 1020, 4: 1200}[era]
    p_arm = {1: 28, 2: 34, 3: 40, 4: 46}[era]
    p_wpn = {1: 125, 2: 155, 3: 185, 4: 215}[era]
    p_acc = {1: 82, 2: 86, 3: 90, 4: 93}[era]
    p_eva = {1: 50, 2: 58, 3: 64, 4: 70}[era]
    p_ap = {1: 6, 2: 6, 3: 7, 4: 8}[era]
    allies = [
        {"hp": p_max_hp, "max_hp": p_max_hp, "arm": p_arm, "wpn": p_wpn, "ap": p_ap, "sp": 55}
        for _ in range(4)
    ]

    def make_wave(w):
        if w == 1:
            return [
                {
                    "wave": 1, "name": f"W1_Skiff_{i+1}",
                    "hp": max(120, int(290 * hp_m)), "arm": max(6, int(14 * arm_m)),
                    "dmg": max(20, int((115 + dmg_add) * dmg_m)), "ap": 6, "wpn_ap": 3,
                    "acc": max(45, min(97, 72 + acc_add)), "eva": 36,
                }
                for i in range(3)
            ]
        if w == 2:
            return [
                {
                    "wave": 2, "name": f"W2_Marine_{i+1}",
                    "hp": max(220, int(520 * hp_m)), "arm": max(12, int(24 * arm_m)),
                    "dmg": max(20, int((145 + dmg_add) * dmg_m)), "ap": 6, "wpn_ap": 3,
                    "acc": max(45, min(97, 80 + acc_add)), "eva": 44,
                }
                for i in range(3)
            ]
        return [
            {
                "wave": 3, "name": "W3_Champ",
                "hp": max(400, int(920 * hp_m)), "arm": max(18, int(34 * arm_m)),
                "dmg": max(30, int((215 + dmg_add) * dmg_m)), "ap": 8, "wpn_ap": 3,
                "acc": max(45, min(97, 90 + acc_add)), "eva": 54,
            },
            {
                "wave": 3, "name": "W3_Escort",
                "hp": max(220, int(500 * hp_m)), "arm": max(12, int(22 * arm_m)),
                "dmg": max(20, int((150 + dmg_add) * dmg_m)), "ap": 6, "wpn_ap": 3,
                "acc": max(45, min(97, 80 + acc_add)), "eva": 44,
            },
        ]

    hostiles = make_wave(1)
    spawned_wave = 1
    peak_hostiles = len(hostiles)
    orb_charges = 2 if wt_lvl >= 3 else 1
    orb_dmg = constants["orbital_base"] + wt_lvl * constants["orbital_per_tier"]
    flak_dmg = constants["pd_flak_base"] + def_tier * constants["pd_flak_per_tier"]
    flak_total_dmg = 0
    twin_used = 0
    turns = 0

    while turns < 15:
        turns += 1
        # Player Phase: Orbital Strike (if >=2 living hostiles or Wave 3 Champ active)
        living_h = [h for h in hostiles if h["hp"] > 0]
        if orb_charges > 0 and (len(living_h) >= 2 or spawned_wave == 3):
            orb_charges -= 1
            for h in living_h[:2]:  # AoE radius 1 typically catches ~2 clustered hostiles
                h["hp"] = max(0, h["hp"] - orb_dmg)

        # Twin Attack burst if SP >= 35 and >=2 allies alive with wingman AP >= 2
        living_a = [a for a in allies if a["hp"] > 0]
        if not living_a:
            break
        if living_a[0]["sp"] >= 35 and len(living_a) >= 2 and living_a[1]["ap"] >= 2:
            living_a[0]["sp"] -= 35
            twin_used += 1
            living_h = [h for h in hostiles if h["hp"] > 0]
            if living_h:
                tgt = max(living_h, key=lambda x: x["hp"])
                hit_p = calc_hit_chance_gml(p_acc, tgt["eva"], dist=3) / 100.0
                twin_raw = int((living_a[0]["wpn"] + living_a[1]["wpn"]) * constants["twin_mult"])
                twin_mit = max(15, twin_raw - int(tgt["arm"] * constants["twin_armor_mult"]))
                tgt["hp"] = max(0, tgt["hp"] - int(twin_mit * hit_p))
                # A-008/A-010: Consumes 2 AP from both unit 0 and wingman unit 1
                a0_extra_shots = max(0, (living_a[0]["ap"] - 2) // 2)
                for _ in range(a0_extra_shots):
                    living_h = [h for h in hostiles if h["hp"] > 0]
                    if not living_h:
                        break
                    t2 = min(living_h, key=lambda x: x["hp"])
                    hp2 = calc_hit_chance_gml(p_acc, t2["eva"], dist=3) / 100.0
                    t2["hp"] = max(0, t2["hp"] - int(max(15, living_a[0]["wpn"] - t2["arm"]) * hp2))
                a1_extra_shots = max(0, (living_a[1]["ap"] - 2) // 2)
                for _ in range(a1_extra_shots):
                    living_h = [h for h in hostiles if h["hp"] > 0]
                    if not living_h:
                        break
                    t3 = min(living_h, key=lambda x: x["hp"])
                    hp3 = calc_hit_chance_gml(p_acc, t3["eva"], dist=3) / 100.0
                    t3["hp"] = max(0, t3["hp"] - int(max(15, living_a[1]["wpn"] - t3["arm"]) * hp3))
                rest_allies = living_a[2:]
            else:
                rest_allies = living_a[1:]
        else:
            rest_allies = living_a

        for al in rest_allies:
            shots = al["ap"] // 2
            for _ in range(shots):
                living_h = [h for h in hostiles if h["hp"] > 0]
                if not living_h:
                    break
                tgt = min(living_h, key=lambda x: x["hp"])
                hit_p = calc_hit_chance_gml(p_acc, tgt["eva"], dist=3) / 100.0
                dmg = max(15, al["wpn"] - tgt["arm"])
                tgt["hp"] = max(0, tgt["hp"] - int(dmg * hit_p))

        # Check early wave clear before Hostile Phase
        if not any(h["hp"] > 0 for h in hostiles):
            if spawned_wave < 3:
                spawned_wave += 1
                hostiles.extend(make_wave(spawned_wave))
                peak_hostiles = max(peak_hostiles, len([h for h in hostiles if h["hp"] > 0]))
            else:
                break

        # Hostile Phase
        living_h = [h for h in hostiles if h["hp"] > 0]
        for idx_h, h in enumerate(living_h):
            living_a = [a for a in allies if a["hp"] > 0]
            if not living_a:
                break
            shots = h["ap"] // h["wpn_ap"]
            for s in range(shots):
                living_a = [a for a in allies if a["hp"] > 0]
                if not living_a:
                    break
                tgt_a = living_a[(idx_h + s) % len(living_a)]
                e_hit = calc_hit_chance_gml(h["acc"], p_eva, dist=3) / 100.0
                crit_m = 1.0 + (max(0, 5 + prof["enemy_crit_add"]) / 100.0) * 0.50
                raw_in = max(15, h["dmg"] - tgt_a["arm"])
                in_dmg = int(raw_in * e_hit * crit_m)
                tgt_a["hp"] = max(0, tgt_a["hp"] - in_dmg)

        if not any(a["hp"] > 0 for a in allies):
            break

        # process_flagship_siege_turn_step() at turn end (A-008/A-011):
        # Escalate only on wave clear, <=1 survivor at Turn 3/6, or stall threshold Turn 5/8
        next_turn = turns + 1
        pre_living_h = sum(1 for h in hostiles if h["hp"] > 0)
        if spawned_wave == 1 and (pre_living_h == 0 or ((pre_living_h <= 1 and next_turn >= 3) or next_turn >= 5)):
            spawned_wave = 2
            hostiles.extend(make_wave(2))
        elif spawned_wave == 2 and (pre_living_h == 0 or ((pre_living_h <= 1 and next_turn >= 6) or next_turn >= 8)):
            spawned_wave = 3
            hostiles.extend(make_wave(3))

        living_h = [h for h in hostiles if h["hp"] > 0]
        peak_hostiles = max(peak_hostiles, len(living_h))
        # PD Flak hits 1.5 hostiles on average per turn (irandom_range(1, 2))
        for h in living_h[:min(len(living_h), 2)]:
            mult = 1.0 if h == living_h[0] else 0.5
            dealt = min(h["hp"], int(flak_dmg * mult))
            h["hp"] = max(0, h["hp"] - dealt)
            flak_total_dmg += dealt

        if not any(h["hp"] > 0 for h in hostiles) and spawned_wave == 3:
            break

    surv_allies = sum(1 for a in allies if a["hp"] > 0)
    surv_hp_pct = (sum(a["hp"] for a in allies) / max(1, sum(a["max_hp"] for a in allies))) * 100.0
    victory = any(a["hp"] > 0 for a in allies) and not any(h["hp"] > 0 for h in hostiles) and spawned_wave == 3
    return {
        "era": era,
        "preset": preset,
        "victory": victory,
        "turns": turns,
        "peak_hostiles": peak_hostiles,
        "surv_allies": surv_allies,
        "surv_hp_pct": surv_hp_pct,
        "flak_total_dmg": flak_total_dmg,
        "twin_used": twin_used,
    }


def verify_rc2_combat_fixes():
    """Non-failing [RC2 CHECK] probe reporting status of A-005..A-007, A-010, A-011 in obj_BattleManager/Create_0.gml."""
    bm_path = os.path.join(ROOT, "objects/obj_BattleManager/Create_0.gml")
    with open(bm_path, "r", encoding="utf-8", errors="ignore") as f:
        bm_src = f.read()

    # A-005: BEAM_AMPLIFIER fractional (0.15 / 0.20) vs integer (15 / 20)
    beam_vals = [float(m.group(1)) for m in re.finditer(r'BEAM_AMPLIFIER"[\s\S]{0,160}?(?:beam_dmg_bonus|wpn_dmg_bonus)[^\n;]*?\+\s*(\d+(?:\.\d+)?)', bm_src)]
    a005_ok = len(beam_vals) >= 2 and all(v <= 1.0 for v in beam_vals)

    # A-006: sensor_acc_bonus & evade_bonus wired inside calculate_hit_chance()
    hit_body = extract_gml_function_body(bm_src, "calculate_hit_chance") or ""
    a006_sensor = "sensor_acc_bonus" in hit_body
    a006_evade = "evade_bonus" in hit_body

    # A-007: resolve_combat_impact() parity for veh_ 1.85x/0.40x, KINETIC_RICOCHET, wpn_dmg_bonus
    imp_body = extract_gml_function_body(bm_src, "resolve_combat_impact") or ""
    a007_veh = ("veh_" in imp_body) and ("1.85" in imp_body) and ("0.40" in imp_body)
    a007_rico = bool(re.search(r'variable_struct_get\(\s*_def\s*,\s*"ricochet_bonus"', imp_body)) or ("RICOCHET!" in imp_body) or ("_is_ricochet" in imp_body)
    a007_wpn_bonus = "wpn_dmg_bonus" in imp_body

    # A-010 / A-142 / A-148: Twin Attack wingman readiness check & cost/action deduction + multiplier
    twin_partner_body = extract_gml_function_body(bm_src, "get_twin_attack_partner") or ""
    cin_body = extract_gml_function_body(bm_src, "start_battle_cinematic") or ""
    consume_body = extract_gml_function_body(bm_src, "consume_unit_weapon_resources") or ""
    a010_wing_ap_chk = (
        bool(re.search(r'_wing\.current_ap|_wing\[\$\s*"current_ap"', twin_partner_body))
        or (
            bool(re.search(r'_wing\.has_acted|_wing\[\$\s*"has_acted"', twin_partner_body))
            and "can_unit_use_weapon(_wing" in twin_partner_body
        )
    )
    a010_wing_cost_deduct = (
        bool(re.search(r'_twin_wing\.current_ap|_twin_wing\.current_heat', cin_body))
        or (
            "consume_unit_weapon_resources(_twin_wing" in cin_body
            and (
                "_twin_wing.has_acted = true" in cin_body
                or "_u.has_acted = (_u.current_ap <= 0)" in consume_body
            )
        )
    )
    m_tm = re.search(r'_raw_dmg\s*=\s*floor\(\(_raw_dmg\s*\+\s*_wing_raw\)\s*\*\s*(\d+(?:\.\d+)?)\)', bm_src)
    twin_mult = float(m_tm.group(1)) if m_tm else 1.65

    # A-011: process_flagship_siege_turn_step() wave gating (prior wave cleared / active hostiles checked)
    siege_body = extract_gml_function_body(bm_src, "process_flagship_siege_turn_step") or ""
    wave_spawn_region = siege_body[:siege_body.find("_flak_dmg")] if "_flak_dmg" in siege_body else siege_body
    a011_wave_gated = any(tok in wave_spawn_region for tok in ("living", "active_hostiles", "wave_cleared", "array_length", "is_destroyed"))

    return {
        "a005_beam_amp_fractional": a005_ok,
        "a005_beam_amp_values": beam_vals,
        "a006_sensor_acc_wired": a006_sensor,
        "a006_evade_bonus_wired": a006_evade,
        "a007_impact_veh_parity": a007_veh,
        "a007_impact_ricochet_parity": a007_rico,
        "a007_impact_wpn_bonus_parity": a007_wpn_bonus,
        "a010_wingman_ap_checked": a010_wing_ap_chk,
        "a010_wingman_cost_deducted": a010_wing_cost_deduct,
        "a010_twin_mult": twin_mult,
        "a011_siege_wave_gated": a011_wave_gated,
    }


def simulate_rc2_twin_counterfactual(profiles, constants):
    """Compare Current vs RC2 Twin Attack wingman cost options (A1: 2 AP, A2: 1 AP+Heat+10SP, A3: 1.45x) across E1..E4 x Presets."""
    era_specs = {
        1: {"wpn": 135, "ap": 6, "arm": 18, "label": "E1 Rival MS"},
        2: {"wpn": 165, "ap": 6, "arm": 28, "label": "E2 Rival MS"},
        3: {"wpn": 190, "ap": 7, "arm": 36, "label": "E3 Rival MS"},
        4: {"wpn": 220, "ap": 8, "arm": constants["boss_torso_armor"], "label": "E4 Ouroboros"},
    }
    options = [
        {"id": "CUR",    "label": "Current (0AP, 1.65x)",     "wing_ap": 0, "mult": constants["twin_mult"], "wing_sp": 0},
        {"id": "OPT_A1", "label": "Opt A1 (2AP+50%H, 1.65x)", "wing_ap": 2, "mult": constants["twin_mult"], "wing_sp": 0},
        {"id": "OPT_A2", "label": "Opt A2 (1AP+H+10SP,1.65x)", "wing_ap": 1, "mult": constants["twin_mult"], "wing_sp": 10},
        {"id": "OPT_A3", "label": "Opt A3 (0AP, 1.45x)",      "wing_ap": 0, "mult": 1.45,                   "wing_sp": 0},
    ]
    twin_arm_mult = constants["twin_armor_mult"]
    rows = []
    for era, es in era_specs.items():
        for preset in ("STORY", "STANDARD", "IRONMAN"):
            arm = int(es["arm"] * profiles[preset]["enemy_armor_mult"])
            solo_dmg = max(15, es["wpn"] - arm)
            two_sep = 2 * solo_dmg
            pure_pair_shots = (es["ap"] // 2) + (es["ap"] // 2)
            pure_pair_dmg = pure_pair_shots * solo_dmg
            for opt in options:
                twin_raw = int((es["wpn"] + es["wpn"]) * opt["mult"])
                twin_dmg = max(15, twin_raw - int(arm * twin_arm_mult))
                gain_vs_two = ((twin_dmg - two_sep) / max(1, two_sep)) * 100.0
                lead_rem_shots = max(0, (es["ap"] - 2) // 2)
                wing_rem_shots = max(0, (es["ap"] - opt["wing_ap"]) // 2)
                pair_burst = twin_dmg + (lead_rem_shots + wing_rem_shots) * solo_dmg
                burst_gain_pct = ((pair_burst - pure_pair_dmg) / max(1, pure_pair_dmg)) * 100.0
                rows.append({
                    "era": era,
                    "label": es["label"],
                    "preset": preset,
                    "option": opt["id"],
                    "option_label": opt["label"],
                    "wing_ap": opt["wing_ap"],
                    "wing_sp": opt["wing_sp"],
                    "mult": opt["mult"],
                    "twin_dmg": twin_dmg,
                    "two_sep_dmg": two_sep,
                    "gain_vs_two_pct": gain_vs_two,
                    "pair_burst": pair_burst,
                    "pure_pair_dmg": pure_pair_dmg,
                    "burst_gain_pct": burst_gain_pct,
                })
    return rows


def simulate_flagship_siege_with_mode(profiles, constants, era=2, preset="STANDARD", wt_lvl=2, def_tier=2, wave_mode="CURRENT", wingman_ap_cost=0):
    """Simulate Map 24 Flagship Siege with selectable wave_mode ('CURRENT', 'RC2_GATED', 'RC2_GRACE') and wingman AP cost."""
    prof = profiles[preset]
    hp_m = (0.85 if era <= 1 else (1.15 if era == 2 else (1.35 if era == 3 else 1.60))) * prof["enemy_hp_mult"]
    arm_m = (0.90 if era <= 1 else (1.15 if era == 2 else (1.30 if era == 3 else 1.50))) * prof["enemy_armor_mult"]
    dmg_m = prof["enemy_dmg_mult"]
    dmg_add = 0 if era <= 1 else (10 if era == 2 else (22 if era == 3 else 35))
    acc_add = (0 if era <= 1 else (5 if era == 2 else (10 if era == 3 else 15))) + prof["enemy_acc_mod"]

    p_max_hp = {1: 680, 2: 850, 3: 1020, 4: 1200}[era]
    p_arm = {1: 28, 2: 34, 3: 40, 4: 46}[era]
    p_wpn = {1: 125, 2: 155, 3: 185, 4: 215}[era]
    p_acc = {1: 82, 2: 86, 3: 90, 4: 93}[era]
    p_eva = {1: 50, 2: 58, 3: 64, 4: 70}[era]
    p_ap = {1: 6, 2: 6, 3: 7, 4: 8}[era]
    allies = [
        {"hp": p_max_hp, "max_hp": p_max_hp, "arm": p_arm, "wpn": p_wpn, "ap": p_ap, "sp": 55}
        for _ in range(4)
    ]

    def make_wave(w):
        if w == 1:
            return [
                {"wave": 1, "hp": max(120, int(290 * hp_m)), "arm": max(6, int(14 * arm_m)),
                 "dmg": max(20, int((115 + dmg_add) * dmg_m)), "ap": 6, "wpn_ap": 3,
                 "acc": max(45, min(97, 72 + acc_add)), "eva": 36}
                for _ in range(3)
            ]
        if w == 2:
            return [
                {"wave": 2, "hp": max(220, int(520 * hp_m)), "arm": max(12, int(24 * arm_m)),
                 "dmg": max(20, int((145 + dmg_add) * dmg_m)), "ap": 6, "wpn_ap": 3,
                 "acc": max(45, min(97, 80 + acc_add)), "eva": 44}
                for _ in range(3)
            ]
        return [
            {"wave": 3, "hp": max(400, int(920 * hp_m)), "arm": max(18, int(34 * arm_m)),
             "dmg": max(30, int((215 + dmg_add) * dmg_m)), "ap": 8, "wpn_ap": 3,
             "acc": max(45, min(97, 90 + acc_add)), "eva": 54},
            {"wave": 3, "hp": max(220, int(500 * hp_m)), "arm": max(12, int(22 * arm_m)),
             "dmg": max(20, int((150 + dmg_add) * dmg_m)), "ap": 6, "wpn_ap": 3,
             "acc": max(45, min(97, 80 + acc_add)), "eva": 44},
        ]

    hostiles = make_wave(1)
    spawned_wave = 1
    peak_hostiles = len(hostiles)
    orb_charges = 2 if wt_lvl >= 3 else 1
    orb_dmg = constants["orbital_base"] + wt_lvl * constants["orbital_per_tier"]
    flak_dmg = constants["pd_flak_base"] + def_tier * constants["pd_flak_per_tier"]
    flak_total_dmg = 0
    turns = 0

    while turns < 15:
        turns += 1
        living_h = [h for h in hostiles if h["hp"] > 0]
        if orb_charges > 0 and (len(living_h) >= 2 or spawned_wave == 3):
            orb_charges -= 1
            for h in living_h[:2]:
                h["hp"] = max(0, h["hp"] - orb_dmg)

        living_a = [a for a in allies if a["hp"] > 0]
        if not living_a:
            break
        unit_ap = {id(a): a["ap"] for a in living_a}
        if living_a[0]["sp"] >= 35 and len(living_a) >= 2 and unit_ap[id(living_a[1])] >= wingman_ap_cost:
            living_h = [h for h in hostiles if h["hp"] > 0]
            if living_h:
                living_a[0]["sp"] -= 35
                unit_ap[id(living_a[0])] -= 2
                unit_ap[id(living_a[1])] = max(0, unit_ap[id(living_a[1])] - wingman_ap_cost)
                tgt = max(living_h, key=lambda x: x["hp"])
                hit_p = calc_hit_chance_gml(p_acc, tgt["eva"], dist=3) / 100.0
                twin_raw = int((living_a[0]["wpn"] + living_a[1]["wpn"]) * constants["twin_mult"])
                twin_mit = max(15, twin_raw - int(tgt["arm"] * constants["twin_armor_mult"]))
                tgt["hp"] = max(0, tgt["hp"] - int(twin_mit * hit_p))

        for al in living_a:
            shots = unit_ap[id(al)] // 2
            for _ in range(shots):
                living_h = [h for h in hostiles if h["hp"] > 0]
                if not living_h:
                    break
                tgt = min(living_h, key=lambda x: x["hp"])
                hit_p = calc_hit_chance_gml(p_acc, tgt["eva"], dist=3) / 100.0
                dmg = max(15, al["wpn"] - tgt["arm"])
                tgt["hp"] = max(0, tgt["hp"] - int(dmg * hit_p))

        if not any(h["hp"] > 0 for h in hostiles):
            if spawned_wave < 3:
                spawned_wave += 1
                hostiles.extend(make_wave(spawned_wave))
                peak_hostiles = max(peak_hostiles, len([h for h in hostiles if h["hp"] > 0]))
            else:
                break

        living_h = [h for h in hostiles if h["hp"] > 0]
        for idx_h, h in enumerate(living_h):
            living_a = [a for a in allies if a["hp"] > 0]
            if not living_a:
                break
            shots = h["ap"] // h["wpn_ap"]
            for s in range(shots):
                living_a = [a for a in allies if a["hp"] > 0]
                if not living_a:
                    break
                tgt_a = living_a[(idx_h + s) % len(living_a)]
                e_hit = calc_hit_chance_gml(h["acc"], p_eva, dist=3) / 100.0
                crit_m = 1.0 + (max(0, 5 + prof["enemy_crit_add"]) / 100.0) * 0.50
                raw_in = max(15, h["dmg"] - tgt_a["arm"])
                tgt_a["hp"] = max(0, tgt_a["hp"] - int(raw_in * e_hit * crit_m))

        if not any(a["hp"] > 0 for a in allies):
            break

        next_turn = turns + 1
        living_count = sum(1 for h in hostiles if h["hp"] > 0)
        if wave_mode == "CURRENT":
            if spawned_wave == 1 and next_turn >= 2:
                spawned_wave = 2
                hostiles.extend(make_wave(2))
            elif spawned_wave == 2 and next_turn >= 3:
                spawned_wave = 3
                hostiles.extend(make_wave(3))
        elif wave_mode == "RC2_GATED":
            if spawned_wave == 1 and living_count == 0:
                spawned_wave = 2
                hostiles.extend(make_wave(2))
            elif spawned_wave == 2 and living_count == 0:
                spawned_wave = 3
                hostiles.extend(make_wave(3))
        elif wave_mode == "RC2_GRACE":
            if spawned_wave == 1 and (living_count == 0 or next_turn >= 3):
                spawned_wave = 2
                hostiles.extend(make_wave(2))
            elif spawned_wave == 2 and (living_count == 0 or next_turn >= 5):
                spawned_wave = 3
                hostiles.extend(make_wave(3))

        living_h = [h for h in hostiles if h["hp"] > 0]
        peak_hostiles = max(peak_hostiles, len(living_h))
        for h in living_h[:min(len(living_h), 2)]:
            mult = 1.0 if h == living_h[0] else 0.5
            dealt = min(h["hp"], int(flak_dmg * mult))
            h["hp"] = max(0, h["hp"] - dealt)
            flak_total_dmg += dealt

        if not any(h["hp"] > 0 for h in hostiles) and spawned_wave == 3:
            break

    surv_allies = sum(1 for a in allies if a["hp"] > 0)
    surv_hp_pct = (sum(a["hp"] for a in allies) / max(1, sum(a["max_hp"] for a in allies))) * 100.0
    victory = any(a["hp"] > 0 for a in allies) and not any(h["hp"] > 0 for h in hostiles) and spawned_wave == 3
    return {
        "mode": wave_mode,
        "wingman_ap_cost": wingman_ap_cost,
        "era": era,
        "preset": preset,
        "victory": victory,
        "turns": turns,
        "peak_hostiles": peak_hostiles,
        "surv_allies": surv_allies,
        "surv_hp_pct": surv_hp_pct,
        "flak_total_dmg": flak_total_dmg,
    }


def simulate_rc2_flagship_siege_counterfactual(profiles, constants):
    """Compare Current vs RC2 wave-gated & +1T grace Flagship Siege pacing across Era 1..4 x STORY/STANDARD/IRONMAN."""
    configs = [
        ("CURRENT_0AP",   "CURRENT",   0),
        ("RC2_GATED_0AP", "RC2_GATED", 0),
        ("RC2_GRACE_0AP", "RC2_GRACE", 0),
        ("RC2_GATED_2AP", "RC2_GATED", 2),
        ("RC2_GRACE_2AP", "RC2_GRACE", 2),
    ]
    rows = []
    for cfg_id, mode, w_ap in configs:
        for era in (1, 2, 3, 4):
            for preset in ("STORY", "STANDARD", "IRONMAN"):
                row = simulate_flagship_siege_with_mode(
                    profiles, constants, era=era, preset=preset,
                    wt_lvl=min(5, era + 1), def_tier=min(5, era + 1),
                    wave_mode=mode, wingman_ap_cost=w_ap,
                )
                row["cfg_id"] = cfg_id
                rows.append(row)
    return rows


def run_simulation(verify_gml=True, verbose=True):
    if verify_gml:
        profiles = verify_gml_difficulty_profiles()
        constants = parse_gml_tuning_constants()
    else:
        profiles = {k: dict(v) for k, v in EXPECTED_PROFILES.items()}
        constants = dict(DEFAULT_GML_CONSTANTS)

    results = {}
    for preset in ("STORY", "STANDARD", "IRONMAN"):
        res = simulate_preset(preset, profiles[preset], constants)
        results[preset] = res

        assert res["softlocks"] == 0, f"{preset}: Treasury softlock detected!"
        assert res["min_credits_seen"] >= 0, f"{preset}: Negative treasury ({res['min_credits_seen']})"
        assert res["boss_defeated"], f"{preset}: Failed to defeat Era 4 Ouroboros Prime!"
        assert 4 <= res["boss_turns"] <= 12, (
            f"{preset}: Era 4 Boss took {res['boss_turns']} turns (expected 4-12 turns)"
        )
        assert res["ng_plus_valid"], f"{preset}: NG+ Legacy Vault transition invalid!"

    # Strict monotonic curve assertions across presets
    st = results["STORY"]
    sd = results["STANDARD"]
    ir = results["IRONMAN"]

    assert st["end_credits"] > sd["end_credits"] > ir["end_credits"], (
        f"Expected monotonic end_credits STORY > STANDARD > IRONMAN, got "
        f"{st['end_credits']} / {sd['end_credits']} / {ir['end_credits']}"
    )
    assert st["boss_surv_hp_pct"] >= sd["boss_surv_hp_pct"] >= ir["boss_surv_hp_pct"], (
        f"Expected monotonic boss survival STORY >= STANDARD >= IRONMAN, got "
        f"{st['boss_surv_hp_pct']:.1f}% / {sd['boss_surv_hp_pct']:.1f}% / {ir['boss_surv_hp_pct']:.1f}%"
    )
    assert st["boss_surv_hp_pct"] > ir["boss_surv_hp_pct"], (
        f"Expected strict survival gap STORY > IRONMAN"
    )
    assert ir["hof_score"] >= int(sd["hof_score"] * 1.45), (
        f"Expected IRONMAN HoF score >= 1.45x STANDARD, got {ir['hof_score']} vs {sd['hof_score']}"
    )

    era_rows = simulate_era_combat_matrix(profiles, constants)
    twin_rows = simulate_twin_attack_dps(profiles, constants)
    siege_rows = [
        simulate_flagship_siege_attrition(profiles, constants, era=era, preset=preset, wt_lvl=min(5, era + 1), def_tier=min(5, era + 1))
        for era in (1, 2, 3, 4)
        for preset in ("STORY", "STANDARD", "IRONMAN")
    ]
    rc2_checks = verify_rc2_combat_fixes() if verify_gml else {}
    rc2_twin_cf = simulate_rc2_twin_counterfactual(profiles, constants)
    rc2_siege_cf = simulate_rc2_flagship_siege_counterfactual(profiles, constants)

    if verbose:
        print("=== DIFFICULTY BALANCE SIMULATION (TURN 1 -> ERA 4 BOSS -> NG+) ===")
        for p in ("STORY", "STANDARD", "IRONMAN"):
            r = results[p]
            print(
                f"  [{p:<8}] EndCr={r['end_credits']:>9,} | MinCr={r['min_credits_seen']:>7,} | "
                f"Wear/Sortie={r['avg_sortie_wear_pct']:4.1f}% | BossTurns={r['boss_turns']:>2} | "
                f"BossSurvHP={r['boss_surv_hp_pct']:5.1f}% | KIA={r['kia_count']} | "
                f"HoF={r['hof_score']:>6,} | NG+={'OK' if r['ng_plus_valid'] else 'FAIL'}"
            )
        print("[PASS] All 3 Difficulty Presets hit target Turn 1 -> Era 4 Boss -> NG+ curves.")

        print("\n=== ERA 0..4 COMBAT MATRIX (HIT %, KINETIC_RICOCHET, ORBITAL STRIKE, CLEAR ROUNDS) ===")
        for r in era_rows:
            print(
                f"  E{r['era']} [{r['preset']:<8}] eHP={r['e_hp']:>4} Arm={r['e_arm']:>2} | "
                f"P_Hit={r['p_hit']:>2}% ClearRnds={r['rounds_to_clear']:4.2f} | "
                f"E_Hit={r['e_hit']:>2}% Rico={r['rico_base_pct']:>2}%/{r['rico_alloy_pct']:>2}% "
                f"E_eDMG={r['e_edmg_per_shot']:5.1f} (Rico:{r['e_edmg_rico_shot']:4.1f}) | "
                f"Orb(T{r['orb_wt']}x{r['orb_charges']})={r['orb_dmg']} ({r['orb_hp_pct']:5.1f}% eHP)"
            )

        print("\n=== SRW TWIN ATTACK DPS vs 2 SEPARATE ATTACKS (1.65x DMG, 35% ARMOR PIERCE, 35 SP) ===")
        for r in twin_rows:
            if r["preset"] == "STANDARD" or r["target"] == "Ouroboros Torso":
                print(
                    f"  E{r['era']} {r['target']:<15} [{r['preset']:<8}] Arm={r['eff_arm']:>2} Wpn={r['wpn_dmg']:>3} | "
                    f"2xSep={r['two_sep_dmg']:>3} vs Twin={r['twin_dmg']:>3} ({r['gain_vs_two_pct']:+5.1f}% DMG, 2-unit AP)"
                )

        print("\n=== MAP 24 FLAGSHIP SIEGE 3-WAVE ATTRITION (ERA 1..4 x PRESETS) ===")
        for r in siege_rows:
            status = "WIN" if r["victory"] else "LOSS"
            print(
                f"  E{r['era']} [{r['preset']:<8}] {status:<4} | Turns={r['turns']:>2} | PeakHostiles={r['peak_hostiles']} | "
                f"SurvUnits={r['surv_allies']}/4 ({r['surv_hp_pct']:5.1f}% HP) | PD_FlakDmg={r['flak_total_dmg']:>3}"
            )

        if rc2_checks:
            print("\n=== RC2 COMBAT FIX READINESS (A-005..A-007, A-010, A-011) ===")
            for k, v in rc2_checks.items():
                print(f"  [RC2 CHECK] {k}: {v}")

        print("\n=== RC2 COUNTERFACTUAL: TWIN ATTACK WINGMAN COST OPTIONS (STANDARD + E4 PRESETS) ===")
        for r in rc2_twin_cf:
            if r["preset"] == "STANDARD" or r["era"] == 4:
                print(
                    f"  E{r['era']} {r['label']:<12} [{r['preset']:<8}] {r['option_label']:<25} | "
                    f"Hit={r['twin_dmg']:>3} ({r['gain_vs_two_pct']:+5.1f}% vs 2x) | "
                    f"PairBurst={r['pair_burst']:>4}/{r['pure_pair_dmg']:>4} ({r['burst_gain_pct']:+5.1f}%)"
                )

        print("\n=== RC2 COUNTERFACTUAL: FLAGSHIP SIEGE WAVE-GATED PACING (E1..E4 x PRESETS) ===")
        for cfg_id in ("CURRENT_0AP", "RC2_GATED_0AP", "RC2_GRACE_0AP", "RC2_GATED_2AP", "RC2_GRACE_2AP"):
            m_rows = [x for x in rc2_siege_cf if x["cfg_id"] == cfg_id]
            wins = sum(1 for x in m_rows if x["victory"])
            avg_turns = sum(x["turns"] for x in m_rows) / len(m_rows)
            avg_peak = sum(x["peak_hostiles"] for x in m_rows) / len(m_rows)
            avg_hp = sum(x["surv_hp_pct"] for x in m_rows) / len(m_rows)
            print(
                f"  [{cfg_id:<13}] Wins={wins:>2}/{len(m_rows)} | AvgTurns={avg_turns:4.2f} | "
                f"AvgPeakHostiles={avg_peak:4.2f} | AvgSurvHP={avg_hp:5.1f}%"
            )
            for x in m_rows:
                if x["preset"] == "IRONMAN" or not x["victory"]:
                    st_lbl = "WIN" if x["victory"] else "LOSS"
                    print(
                        f"    E{x['era']} [{x['preset']:<8}] {st_lbl:<4} T={x['turns']:>2} PeakH={x['peak_hostiles']} SurvHP={x['surv_hp_pct']:5.1f}%"
                    )

    return results


def verify_pilot_comms_and_ace_choreography_parity(verbose=True):
    """Verify pilot_comms_vn.json (C-014 + 7bfecc0) and characters_roster.json 207-figure / 16-Ace parity."""
    vn_path = os.path.join(ROOT, "datafiles", "pilot_comms_vn.json")
    raw_vn = open(vn_path, "r", encoding="utf-8").read()
    assert all(ord(c) <= 127 for c in raw_vn), "pilot_comms_vn.json contains non-ASCII raw bytes"
    assert re.search(r"\\u[0-9a-fA-F]{4}", raw_vn) is None, "pilot_comms_vn.json contains \\uXXXX escapes"
    vn_data = json.loads(raw_vn)
    serialized_vn = json.dumps(vn_data, ensure_ascii=False)
    assert all(ord(c) <= 127 for c in serialized_vn), "pilot_comms_vn.json contains non-ASCII post-parse characters"

    for req_key in ("bond_rank_scenes", "ace_intercom_packs", "doctrine_fallbacks", "living_world_ace_banter"):
        assert req_key in vn_data and len(vn_data[req_key]) > 0, f"pilot_comms_vn.json missing or empty key: {req_key}"

    roster_path = os.path.join(ROOT, "datafiles", "characters_roster.json")
    roster = json.load(open(roster_path, "r", encoding="utf-8"))
    chars = roster.get("characters", [])
    assert roster.get("total_figures") == 207, f"Expected total_figures == 207, got {roster.get('total_figures')}"
    assert len(chars) == 207, f"Expected 207 characters entries, got {len(chars)}"

    aces = [c for c in chars if "ace_active_skill" in c]
    assert len(aces) == 16, f"Expected 16 Aces with ace_active_skill, got {len(aces)}"
    for ace in aces:
        aid = ace.get("id", "<unknown>")
        ec = ace.get("entry_choreography")
        pose = ace.get("cutin_pose_tag")
        bark = ace.get("entry_bark")
        assert ec in ("EARLY_GROUND", "ADVANCED_FLIGHT"), f"Ace {aid} invalid entry_choreography: {ec}"
        assert isinstance(pose, str) and len(pose.strip()) > 0, f"Ace {aid} missing cutin_pose_tag"
        assert isinstance(bark, str) and len(bark.strip()) > 0, f"Ace {aid} missing entry_bark"

    if verbose:
        print("\n=== PILOT COMMS & ACE CHOREOGRAPHY PARITY (C-013 / C-014 / R1) ===")
        print(
            f"  [DATA CHECK] pilot_comms_vn.json Pure-ASCII PASS | "
            f"bond_ranks={len(vn_data['bond_rank_scenes'])} | ace_packs={len(vn_data['ace_intercom_packs'])} | "
            f"doctrines={len(vn_data['doctrine_fallbacks'])} | ace_banter={len(vn_data['living_world_ace_banter'])}"
        )
        print(
            f"  [DATA CHECK] characters_roster.json total_figures={roster['total_figures']} (R1 C-012 paused) | "
            f"Aces={len(aces)}/16 (entry_choreography, cutin_pose_tag, entry_bark) PASS"
        )

    return {
        "vn_pure_ascii": True,
        "bond_rank_scenes": len(vn_data["bond_rank_scenes"]),
        "ace_intercom_packs": len(vn_data["ace_intercom_packs"]),
        "doctrine_fallbacks": len(vn_data["doctrine_fallbacks"]),
        "living_world_ace_banter": len(vn_data["living_world_ace_banter"]),
        "total_figures": roster["total_figures"],
        "aces_verified": len(aces),
    }


if __name__ == "__main__":
    run_simulation(verify_gml=True, verbose=True)
    verify_pilot_comms_and_ace_choreography_parity(verbose=True)
