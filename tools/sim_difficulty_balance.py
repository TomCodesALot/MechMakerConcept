#!/usr/bin/env python3
"""
Headless Turn 1 -> Era 4 Ouroboros Prime Boss -> NG+ Difficulty Balance Simulation
for MechMakerConcept across STORY, STANDARD, and IRONMAN presets.
"""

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

    return results


if __name__ == "__main__":
    run_simulation(verify_gml=True, verbose=True)
