#!/usr/bin/env python3
"""
tools/test_pilot_academy_wingman_and_pmc.py
Automated QA Contract & Formula Verification Suite for:
  - R1: Pilot Academy & 5 Multi-Tier Tactical Doctrine Perk Trees (15 Perks)
  - R2: Explicit Wingman Pairing & Accelerated (2x) Bond Growth
  - R3: PMC Banner Color & Callsign Customization (HQ + Combat HUD)
  - R4: Grounded Progress Dashboard Framing (Planned Feature Checklist %)
  - R5: Lane Guardrails, Pure ASCII / GML Static Hygiene, & Save/Load Persistence
"""

import glob
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

OWNED_M1_M2_M3_GML = [
    "scripts/scr_nemesis_system/scr_nemesis_system.gml",
    "scripts/scr_save_system/scr_save_system.gml",
    "objects/obj_GameManager/Create_0.gml",
    "objects/obj_FactionManager/Create_0.gml",
    "objects/obj_HQTerminal/Create_0.gml",
    "objects/obj_HQTerminal/Step_0.gml",
    "objects/obj_HQTerminal/Draw_64.gml",
    "objects/obj_BattleManager/Create_0.gml",
    "objects/obj_BattleManager/Step_0.gml",
    "objects/obj_BattleManager/Draw_0.gml",
    "objects/obj_BattleManager/Draw_64.gml",
]

EXPECTED_DOCTRINES = {
    "BREACHER": [
        ("doc_breacher_t1", 1, 60, 8000, ""),
        ("doc_breacher_t2", 2, 120, 16000, "doc_breacher_t1"),
        ("doc_breacher_t3", 3, 200, 30000, "doc_breacher_t2"),
    ],
    "SNIPER": [
        ("doc_sniper_t1", 1, 60, 8000, ""),
        ("doc_sniper_t2", 2, 120, 16000, "doc_sniper_t1"),
        ("doc_sniper_t3", 3, 200, 30000, "doc_sniper_t2"),
    ],
    "INTERCEPTOR": [
        ("doc_interceptor_t1", 1, 60, 8000, ""),
        ("doc_interceptor_t2", 2, 120, 16000, "doc_interceptor_t1"),
        ("doc_interceptor_t3", 3, 200, 30000, "doc_interceptor_t2"),
    ],
    "EW_SPECIALIST": [
        ("doc_ew_t1", 1, 60, 8000, ""),
        ("doc_ew_t2", 2, 120, 16000, "doc_ew_t1"),
        ("doc_ew_t3", 3, 200, 30000, "doc_ew_t2"),
    ],
    "COMMANDER": [
        ("doc_commander_t1", 1, 60, 8000, ""),
        ("doc_commander_t2", 2, 120, 16000, "doc_commander_t1"),
        ("doc_commander_t3", 3, 200, 30000, "doc_commander_t2"),
    ],
}

EXPECTED_BANNER_PALETTES = [
    ("COBALT_CYAN", "#00DCFF"),
    ("CRIMSON_VANGUARD", "#EB4646"),
    ("SOLAR_GOLD", "#FFCD3C"),
    ("EMERALD_AEGIS", "#46DC8C"),
    ("OBSIDIAN_VIOLET", "#AF6EFF"),
    ("RUST_AMBER", "#F58C32"),
    ("TUNGSTEN_STEEL", "#96AFCA"),
    ("ARCTIC_FROST", "#DCEBFF"),
]


def read(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def extract_gml_function_body(src, fn_name):
    m = re.search(
        rf"(?:function\s+{re.escape(fn_name)}|{re.escape(fn_name)}\s*=\s*function)\s*\([^)]*\)\s*\{{",
        src,
    )
    if not m:
        return None
    i = m.end() - 1
    depth = 0
    in_str = False
    in_line = False
    in_block = False
    n = len(src)
    while i < n:
        ch = src[i]
        nxt = src[i + 1] if i + 1 < n else ""
        if in_line:
            if ch == "\n":
                in_line = False
        elif in_block:
            if ch == "*" and nxt == "/":
                in_block = False
                i += 1
        elif in_str:
            if ch == "\\":
                i += 1
            elif ch == '"':
                in_str = False
        else:
            if ch == "/" and nxt == "/":
                in_line = True
                i += 1
            elif ch == "/" and nxt == "*":
                in_block = True
                i += 1
            elif ch == '"':
                in_str = True
            elif ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    return src[m.end() : i]
        i += 1
    return None


def check_delimiters(src, rel_path):
    stack = []
    pairs = {"{": "}", "(": ")", "[": "]"}
    closing = {v: k for k, v in pairs.items()}
    in_str = False
    in_line = False
    in_block = False
    line = 1
    n = len(src)
    i = 0
    while i < n:
        ch = src[i]
        nxt = src[i + 1] if i + 1 < n else ""
        if ch == "\n":
            line += 1
        if in_line:
            if ch == "\n":
                in_line = False
        elif in_block:
            if ch == "*" and nxt == "/":
                in_block = False
                i += 1
        elif in_str:
            if ch == "\\":
                i += 1
            elif ch == '"':
                in_str = False
        else:
            if ch == "/" and nxt == "/":
                in_line = True
                i += 1
            elif ch == "/" and nxt == "*":
                in_block = True
                i += 1
            elif ch == '"':
                in_str = True
            elif ch in pairs:
                stack.append((ch, line))
            elif ch in closing:
                if not stack or stack[-1][0] != closing[ch]:
                    return f"{rel_path}:{line}: unmatched '{ch}'"
                stack.pop()
        i += 1
    if stack:
        op, ln = stack[-1]
        return f"{rel_path}:{ln}: unclosed '{op}'"
    return None


# ---------------------------------------------------------------------------
# R1: Pilot Academy & 5 Multi-Tier Tactical Doctrine Perk Trees
# ---------------------------------------------------------------------------
def test_r1_doctrine_academy(errors):
    nem = read("scripts/scr_nemesis_system/scr_nemesis_system.gml")
    gm = read("objects/obj_GameManager/Create_0.gml")
    fm = read("objects/obj_FactionManager/Create_0.gml")
    bm_c = read("objects/obj_BattleManager/Create_0.gml")
    bm_s = read("objects/obj_BattleManager/Step_0.gml")
    bm_d64 = read("objects/obj_BattleManager/Draw_64.gml")
    hq_d64 = read("objects/obj_HQTerminal/Draw_64.gml")

    # 1. Canonical UID & Normalization
    uid_body = extract_gml_function_body(nem, "scr_pilot_get_uid")
    if not uid_body:
        errors.append("R1: scr_pilot_get_uid() missing in scr_nemesis_system.gml")
    else:
        for tok in ("is_struct", "character_id", '"id"'):
            if tok not in uid_body:
                errors.append(f"R1: scr_pilot_get_uid() missing '{tok}'")

    ens_body = extract_gml_function_body(nem, "scr_pilot_ensure_stats")
    if not ens_body:
        errors.append("R1: scr_pilot_ensure_stats() missing in scr_nemesis_system.gml")
    else:
        for field in (
            "doctrine",
            "doctrine_perks",
            "wingman_id",
            "twin_bonds",
            "support_def_bonds",
            "commander_salary_reduced",
        ):
            if field not in ens_body:
                errors.append(f"R1: scr_pilot_ensure_stats() missing field '{field}'")

    # Startup & Cantina hiring normalization
    if gm.count("scr_pilot_ensure_stats(") < 2:
        errors.append("R1: obj_GameManager/Create_0.gml must call scr_pilot_ensure_stats() at startup and hire_cantina_pilot()")
    hire_body = extract_gml_function_body(gm, "hire_cantina_pilot") or ""
    if "scr_pilot_ensure_stats(" not in hire_body:
        errors.append("R1: hire_cantina_pilot() must normalize new pilot via scr_pilot_ensure_stats()")

    # 2. Catalog schema & tier/cost/prereq contracts (5 doctrines x 3 tiers = 15 perks)
    cat_body = extract_gml_function_body(nem, "scr_pilot_get_doctrine_catalog")
    if not cat_body:
        errors.append("R1: scr_pilot_get_doctrine_catalog() missing in scr_nemesis_system.gml")
    else:
        for doc_id, tiers in EXPECTED_DOCTRINES.items():
            if f'"{doc_id}"' not in cat_body:
                errors.append(f"R1: catalog missing doctrine '{doc_id}'")
            for perk_id, tier, xp_cost, cr_cost, prereq in tiers:
                m_entry = re.search(
                    rf'\{{[^{{}}]*?"{re.escape(perk_id)}"[^{{}}]*?\}}',
                    cat_body,
                    re.S,
                )
                if not m_entry:
                    errors.append(f"R1: catalog missing entry for perk '{perk_id}'")
                    continue
                entry_txt = m_entry.group(0)
                if f'"{doc_id}"' not in entry_txt:
                    errors.append(f"R1: perk '{perk_id}' not tagged with doctrine '{doc_id}'")
                if not re.search(rf'\btier\s*:\s*{tier}\b', entry_txt):
                    errors.append(f"R1: perk '{perk_id}' missing tier: {tier}")
                if not re.search(rf'\bxp_cost\s*:\s*{xp_cost}\b', entry_txt):
                    errors.append(f"R1: perk '{perk_id}' missing xp_cost: {xp_cost}")
                if not re.search(rf'\bcredit_cost\s*:\s*{cr_cost}\b', entry_txt):
                    errors.append(f"R1: perk '{perk_id}' missing credit_cost: {cr_cost}")
                if not re.search(rf'\bprereq_id\s*:\s*"{re.escape(prereq)}"', entry_txt):
                    errors.append(f"R1: perk '{perk_id}' missing prereq_id: '{prereq}'")

    # 3. Unlock validation, XP + Credit deduction, prereqs, idempotency, salary reduction
    find_perk_body = extract_gml_function_body(nem, "scr_pilot_find_doctrine_perk")
    if not find_perk_body or "scr_pilot_get_doctrine_catalog" not in find_perk_body:
        errors.append("R1: scr_pilot_find_doctrine_perk() missing or does not call scr_pilot_get_doctrine_catalog()")

    unlock_body = extract_gml_function_body(nem, "scr_pilot_unlock_doctrine_perk")
    if not unlock_body:
        errors.append("R1: scr_pilot_unlock_doctrine_perk() missing in scr_nemesis_system.gml")
    else:
        if "scr_pilot_get_doctrine_catalog" not in unlock_body and "scr_pilot_find_doctrine_perk" not in unlock_body:
            errors.append("R1: scr_pilot_unlock_doctrine_perk() must resolve catalog via scr_pilot_find_doctrine_perk() or scr_pilot_get_doctrine_catalog()")
        for tok in (
            "scr_pilot_has_doctrine_perk",
            "is_alive",
            "prereq_id",
            "xp_cost",
            "credit_cost",
            "spend_funds",
            "doc_commander_t2",
            "commander_salary_reduced",
            "0.85",
            "last_turn_events",
        ):
            if tok not in unlock_body:
                errors.append(f"R1: scr_pilot_unlock_doctrine_perk() missing contract check '{tok}'")

    # Simulate doctrine unlock & payout cap math in Python
    def sim_unlock(pilot, funds, perk_id):
        flat = {
            pid: (doc, tier, xp_c, cr_c, pre)
            for doc, rows in EXPECTED_DOCTRINES.items()
            for pid, tier, xp_c, cr_c, pre in rows
        }
        if not pilot.get("is_alive", True):
            return False, funds
        if perk_id not in flat or perk_id in pilot["doctrine_perks"]:
            return False, funds
        doc, _tier, xp_c, cr_c, pre = flat[perk_id]
        if pre and pre not in pilot["doctrine_perks"]:
            return False, funds
        if pilot["xp"] < xp_c or funds < cr_c:
            return False, funds
        pilot["xp"] -= xp_c
        funds -= cr_c
        pilot["doctrine_perks"].append(perk_id)
        if not pilot["doctrine"]:
            pilot["doctrine"] = doc
        if perk_id == "doc_commander_t2" and not pilot.get("commander_salary_reduced", False):
            pilot["salary_daily"] = max(90, int(pilot["salary_daily"] * 0.85))
            pilot["commander_salary_reduced"] = True
        return True, funds

    p_sim = {"is_alive": True, "xp": 380, "salary_daily": 1000, "doctrine": "", "doctrine_perks": [], "commander_salary_reduced": False}
    assert sim_unlock(p_sim, 60000, "doc_commander_t2")[0] is False, "Tier 2 must fail without Tier 1 prereq"
    ok1, f1 = sim_unlock(p_sim, 60000, "doc_commander_t1")
    ok2, f2 = sim_unlock(p_sim, f1, "doc_commander_t2")
    ok_dup, _ = sim_unlock(p_sim, f2, "doc_commander_t2")
    assert ok1 and ok2 and not ok_dup and p_sim["salary_daily"] == 850 and f2 == 36000

    for fn in ("scr_pilot_has_doctrine_perk", "scr_pilot_get_doctrine_bonuses"):
        if not extract_gml_function_body(nem, fn):
            errors.append(f"R1: {fn}() missing in scr_nemesis_system.gml")

    for gm_fn in ("unlock_pilot_doctrine_perk", "set_pilot_doctrine", "get_squadron_doctrine_payout_bonus"):
        if not extract_gml_function_body(gm, gm_fn):
            errors.append(f"R1: obj_GameManager.{gm_fn}() missing in obj_GameManager/Create_0.gml")

    payout_body = extract_gml_function_body(gm, "get_squadron_doctrine_payout_bonus") or ""
    if "doc_commander_t2" not in payout_body or "0.20" not in payout_body or "0.10" not in payout_body:
        errors.append("R1: get_squadron_doctrine_payout_bonus() must scale +0.10 per living doc_commander_t2 capped at 0.20")

    fulfill_body = extract_gml_function_body(fm, "fulfill_contract") or ""
    if "get_squadron_doctrine_payout_bonus" not in fulfill_body:
        errors.append("R1: obj_FactionManager.fulfill_contract() must scale payout via get_squadron_doctrine_payout_bonus()")
    if "get_squadron_doctrine_payout_bonus" not in bm_d64:
        errors.append("R1: obj_BattleManager/Draw_64.gml Victory AAR must scale payouts via get_squadron_doctrine_payout_bonus()")

    # 4. Combat consolidation (5c-2 vs 5c/5a-ii) + D3 + has_affinity_match preservation
    m_5c2 = re.search(r"//\s*5c-2\..*?(?=//\s*5d\.|//\s*6\.|//\s*5c\.)", bm_c, re.S)
    if m_5c2:
        sec_5c2 = m_5c2.group(0)
        if "rank_perks" in sec_5c2 and "fatigue" in sec_5c2 and "_found_p = facilities.roster_pilots" in sec_5c2:
            errors.append("R1: Broken first-ACTIVE-pilot-for-all loop still present in section 5c-2 of obj_BattleManager/Create_0.gml")
    if "D3: Custom Cooked Alloy Trait Synergy" not in bm_c or "has_affinity_match" not in bm_c:
        errors.append("R1: D3 Custom Alloy Synergy or has_affinity_match missing in obj_BattleManager/Create_0.gml")
    if bm_c.count("scr_pilot_get_doctrine_bonuses(") < 2 or "pilot_perks_applied" not in bm_c:
        errors.append("R1: Section 5c & 5a-ii must apply scr_pilot_get_doctrine_bonuses() guarded by pilot_perks_applied")

    # Quick Draw (+1 Turn 1 Move) must be preserved in apply_pilot_combat_perks_and_doctrines & recalculate_moves (and not clobbered by Section 5c-0)
    m_5c0 = re.search(r"//\s*5c-0\..*?(?=//\s*5c-1\.)", bm_c, re.S)
    perks_fn = extract_gml_function_body(bm_c, "apply_pilot_combat_perks_and_doctrines") or ""
    recalc_fn = extract_gml_function_body(bm_c, "recalculate_moves") or ""
    if not m_5c0:
        errors.append("R1 Regression: Could not locate Section 5c-0 in obj_BattleManager/Create_0.gml")
    else:
        sec_5c0 = m_5c0.group(0)
        if re.search(r"\bcurrent_ap\s*=\s*units\[u\]\.max_ap\s*;", sec_5c0):
            errors.append("R1 Regression: Section 5c-0 raw-overwrites current_ap = units[u].max_ap, clobbering Quick Draw Turn-1 Move")
        if re.search(r"\bturn1_bonus_move\s*=\s*0\b", sec_5c0) or re.search(r"\bmove_range\s*=\s*[^+]", sec_5c0):
            errors.append("R1 Regression: Section 5c-0 clobbers move_range/turn1_bonus_move for Quick Draw Turn-1 Move")
    if "turn_number == 1" not in recalc_fn or "turn1_bonus_move" not in recalc_fn:
        errors.append("R1 Regression: recalculate_moves() must add turn1_bonus_move on turn_number == 1 for Quick Draw")
    if "Quick Draw" not in perks_fn or "turn1_bonus_move" not in perks_fn:
        errors.append("R1 Regression: apply_pilot_combat_perks_and_doctrines() must preserve Quick Draw (+1 Turn-1 Move)")

    # 5. Shared try_apply_breacher_endure helper & all 5 torso-damage sites
    endure_body = extract_gml_function_body(bm_c, "try_apply_breacher_endure")
    if not endure_body:
        errors.append("R1: try_apply_breacher_endure() helper missing in obj_BattleManager/Create_0.gml")
    else:
        for tok in ("breacher_endure_ready", '"torso"', "1", "is_destroyed = false"):
            if tok not in endure_body:
                errors.append(f"R1: try_apply_breacher_endure() missing '{tok}'")

    for fn_name, min_calls in [
        ("resolve_combat_impact", 1),
        ("step_battle_cinematic_tick", 2),
        ("skip_battle_cinematic", 2),
    ]:
        fn_body = extract_gml_function_body(bm_c, fn_name) or ""
        cnt = fn_body.count("try_apply_breacher_endure(")
        if cnt < min_calls:
            errors.append(f"R1: {fn_name}() must call try_apply_breacher_endure() at {min_calls} torso-damage site(s) (found {cnt})")

    # 6. Commander aura & Twin Attack sp_cost propagation
    aura_body = extract_gml_function_body(bm_c, "get_unit_doctrine_aura_mods")
    if not aura_body:
        errors.append("R1: get_unit_doctrine_aura_mods() missing in obj_BattleManager/Create_0.gml")
    else:
        for tok in ("doc_commander_t1", "doc_commander_t3", "calculate_distance", "<= 2", "twin_sp_disc"):
            if tok not in aura_body:
                errors.append(f"R1: get_unit_doctrine_aura_mods() missing '{tok}'")

    twin_body = extract_gml_function_body(bm_c, "get_twin_attack_partner") or ""
    if "35" not in twin_body or "sp_cost" not in twin_body or "twin_sp_disc" not in twin_body:
        errors.append("R1: get_twin_attack_partner() must preserve 35 base SP, apply doc_commander_t3 discount, and return sp_cost")
    if ".sp_cost" not in bm_s or ".sp_cost" not in bm_d64:
        errors.append("R1: Twin Attack SP cost must propagate via .sp_cost in BattleManager Step_0.gml and Draw_64.gml")

    # 7. Other doctrine combat hooks
    ew_ping_fn = extract_gml_function_body(bm_c, "unit_has_ew_ping") or ""
    if "doc_ew_t1" not in ew_ping_fn and "has_ew_doctrine" not in ew_ping_fn:
        errors.append("R1: unit_has_ew_ping() must unlock [EW PING] for doc_ew_t1")
    if "doc_interceptor_t3" not in bm_c and "doc_fatigue_reduction" not in bm_c:
        errors.append("R1: obj_BattleManager/Create_0.gml post-prune sortie fatigue must apply doc_interceptor_t3 reduction (-5)")
    if "1.65" not in bm_c or "0.80" not in bm_c:
        errors.append("R1: Sniper T3 crit mult (1.65) or Breacher T2 armor ignore (0.80) missing in BattleManager/Create_0.gml")

    # 8. Backward compatibility in [6] PILOTS
    for legacy_tok in (
        "BRANCH I: GUNNERY",
        "BRANCH II: PILOTING",
        "BRANCH III: TACTICS",
        "MERCENARY CANTINA REGISTRY",
        "MEDICAL BAY & EMERGENCY EJECTION CONVALESCENCE",
    ):
        if legacy_tok not in hq_d64:
            errors.append(f"R1 Back-Compat: '{legacy_tok}' removed from obj_HQTerminal/Draw_64.gml")
    if not extract_gml_function_body(gm, "unlock_pilot_perk"):
        errors.append("R1 Back-Compat: obj_GameManager.unlock_pilot_perk() missing")


# ---------------------------------------------------------------------------
# R2: Explicit Wingman Pairing & Accelerated Bond Growth
# ---------------------------------------------------------------------------
def test_r2_wingman_duos(errors):
    nem = read("scripts/scr_nemesis_system/scr_nemesis_system.gml")
    gm = read("objects/obj_GameManager/Create_0.gml")
    bm_c = read("objects/obj_BattleManager/Create_0.gml")
    hq_s = read("objects/obj_HQTerminal/Step_0.gml")
    hq_d64 = read("objects/obj_HQTerminal/Draw_64.gml")

    for fn in (
        "scr_pilot_are_wingman_duo",
        "scr_pilot_pair_wingman_duo",
        "scr_pilot_unpair_wingman_duo",
        "scr_pilot_reconcile_wingmen",
        "scr_pilot_record_wingman_bond_action",
        "scr_pilot_get_wingman_bond_tier",
    ):
        if not extract_gml_function_body(nem, fn):
            errors.append(f"R2: {fn}() missing in scr_nemesis_system.gml")

    pair_body = extract_gml_function_body(nem, "scr_pilot_pair_wingman_duo") or ""
    for tok in ("scr_pilot_get_uid", "scr_pilot_unpair_wingman_duo", "is_alive", "wingman_id"):
        if tok not in pair_body:
            errors.append(f"R2: scr_pilot_pair_wingman_duo() missing '{tok}'")

    # KIA & poaching defection cleanup
    kia_body = extract_gml_function_body(nem, "scr_pilot_resolve_destruction") or ""
    poach_body = extract_gml_function_body(gm, "resolve_poaching_offer") or ""
    if "scr_pilot_unpair_wingman_duo" not in kia_body:
        errors.append("R2: scr_pilot_resolve_destruction() must call scr_pilot_unpair_wingman_duo() on KIA")
    if "scr_pilot_unpair_wingman_duo" not in poach_body:
        errors.append("R2: resolve_poaching_offer() must call scr_pilot_unpair_wingman_duo() on defection")

    # 2x accelerated bond growth (+2 paired vs +1 unpaired)
    shared_body = extract_gml_function_body(nem, "scr_pilot_record_shared_sorties") or ""
    if "scr_pilot_are_wingman_duo" not in shared_body or "2" not in shared_body:
        errors.append("R2: scr_pilot_record_shared_sorties() must grant +2 for paired Wingman Duos vs +1 unpaired")

    bond_act_body = extract_gml_function_body(nem, "scr_pilot_record_wingman_bond_action") or ""
    for tok in ("TWIN_ATTACK", "SUPPORT_DEFENSE", "twin_bonds", "support_def_bonds", "scr_pilot_are_wingman_duo"):
        if tok not in bond_act_body:
            errors.append(f"R2: scr_pilot_record_wingman_bond_action() missing '{tok}'")

    if bm_c.count("scr_pilot_record_wingman_bond_action(") < 2:
        errors.append("R2: obj_BattleManager/Create_0.gml must record bond actions for both TWIN_ATTACK and SUPPORT_DEFENSE")
    if "scr_pilot_get_wingman_bond_tier(" not in bm_c:
        errors.append("R2: obj_BattleManager/Create_0.gml must apply scr_pilot_get_wingman_bond_tier() synergy bonuses")

    # Bond tier formula sanity simulation
    def sim_bond_tier(shared, twin_b, guard_b):
        score = shared + twin_b + guard_b
        if score >= 7:
            return 3
        if score >= 4:
            return 2
        if score >= 2:
            return 1
        return 0

    assert sim_bond_tier(1, 0, 0) == 0
    assert sim_bond_tier(2, 0, 0) == 1  # Paired duo reaches Tier 1 after 1 shared sortie (+2)
    assert sim_bond_tier(2, 2, 0) == 2
    assert sim_bond_tier(4, 2, 2) == 3

    # HQ 5-subtab cycling & Pilot Academy UI
    if "% 5" not in hq_s:
        errors.append("R2/UI: obj_HQTerminal/Step_0.gml must cycle active_tab == 5 subtabs with % 5")
    if "[5. PILOT ACADEMY]" not in hq_d64 or "PAIR WINGMAN DUO" not in hq_d64 or "UNPAIR DUO" not in hq_d64:
        errors.append("R2/UI: obj_HQTerminal/Draw_64.gml missing [5. PILOT ACADEMY] subtab or Wingman pairing controls")


# ---------------------------------------------------------------------------
# R3: PMC Banner Color & Callsign Customization
# ---------------------------------------------------------------------------
def test_r3_pmc_customization(errors):
    gm = read("objects/obj_GameManager/Create_0.gml")
    hq_c = read("objects/obj_HQTerminal/Create_0.gml")
    hq_s = read("objects/obj_HQTerminal/Step_0.gml")
    hq_d64 = read("objects/obj_HQTerminal/Draw_64.gml")
    bm_d64 = read("objects/obj_BattleManager/Draw_64.gml")

    for tok in ("callsign", "banner_color", "banner_color_hex", "banner_color_id"):
        if tok not in gm:
            errors.append(f"R3: obj_GameManager/Create_0.gml pmc_profile missing '{tok}'")

    pal_body = extract_gml_function_body(gm, "get_pmc_banner_palettes") or ""
    if not pal_body:
        errors.append("R3: get_pmc_banner_palettes() missing in obj_GameManager/Create_0.gml")
    else:
        for pid, phex in EXPECTED_BANNER_PALETTES:
            if pid not in pal_body or phex not in pal_body:
                errors.append(f"R3: get_pmc_banner_palettes() missing ({pid}, {phex})")

    ens_pmc = extract_gml_function_body(gm, "ensure_pmc_profile") or ""
    if not ens_pmc or "scr_ace_parse_hex_color" not in ens_pmc:
        errors.append("R3: ensure_pmc_profile() missing or does not recompute color via scr_ace_parse_hex_color()")

    cs_body = extract_gml_function_body(gm, "set_pmc_callsign") or ""
    if not cs_body:
        errors.append("R3: set_pmc_callsign() missing in obj_GameManager/Create_0.gml")
    else:
        for tok in ("16", "IRON_RIDGE", "string_upper"):
            if tok not in cs_body:
                errors.append(f"R3: set_pmc_callsign() missing '{tok}'")

    # Python parity simulation of callsign sanitizer
    def sanitize_callsign(raw):
        cleaned = "".join(ch for ch in raw if 32 <= ord(ch) <= 126).replace("//", "")
        cleaned = cleaned.strip().upper()[:16].strip()
        if len(cleaned) < 2:
            return "IRON_RIDGE"
        return cleaned

    assert sanitize_callsign("  alpha//wolf_squad_99 ") == "ALPHAWOLF_SQUAD_"
    assert sanitize_callsign("é") == "IRON_RIDGE"
    assert sanitize_callsign("A") == "IRON_RIDGE"
    assert sanitize_callsign("Vanguard-01") == "VANGUARD-01"

    if not extract_gml_function_body(gm, "set_pmc_banner_color"):
        errors.append("R3: set_pmc_banner_color() missing in obj_GameManager/Create_0.gml")

    rst_body = extract_gml_function_body(gm, "reset_campaign_state") or ""
    for tok in ("COBALT_CYAN", "#00DCFF", "IRON_RIDGE"):
        if tok not in rst_body:
            errors.append(f"R3: reset_campaign_state() must reset pmc_profile banner/callsign ({tok})")

    # HQ modal guards & UI
    if "pmc_callsign_edit_active" not in hq_c:
        errors.append("R3/UI: pmc_callsign_edit_active init missing in obj_HQTerminal/Create_0.gml")
    m_blk_s = re.search(r"var\s+_hq_modal_blocked\s*=\s*\(([^;]+)\);", hq_s)
    if not m_blk_s or "pmc_callsign_edit_active" not in m_blk_s.group(1):
        errors.append("R3/UI: pmc_callsign_edit_active missing from _hq_modal_blocked in obj_HQTerminal/Step_0.gml")
    m_blk_d = re.search(r"var\s+_modal_blocking\s*=\s*\(([^;]+)\);", hq_d64)
    if not m_blk_d or "pmc_callsign_edit_active" not in m_blk_d.group(1):
        errors.append("R3/UI: pmc_callsign_edit_active missing from _modal_blocking in obj_HQTerminal/Draw_64.gml")

    # Combat HUD / Deployment / AAR banner rendering
    if bm_d64.count("banner_color") < 3 or "ensure_pmc_profile" not in bm_d64:
        errors.append("R3/Combat: obj_BattleManager/Draw_64.gml must render pmc_profile banner_color & callsign in HUD, Deployment Deck, and AAR")


# ---------------------------------------------------------------------------
# Save / Load Persistence Contract
# ---------------------------------------------------------------------------
def test_save_load_persistence(errors):
    ss = read("scripts/scr_save_system/scr_save_system.gml")
    nem = read("scripts/scr_nemesis_system/scr_nemesis_system.gml")

    save_body = extract_gml_function_body(ss, "scr_save_game") or ""
    load_body = extract_gml_function_body(ss, "scr_load_game") or ""

    for field in ("pmc_profile", "doctrine", "doctrine_perks", "wingman_id", "twin_bonds", "support_def_bonds"):
        if field not in save_body:
            errors.append(f"Save/Load: scr_save_game() missing '{field}'")
        if field not in load_body:
            errors.append(f"Save/Load: scr_load_game() missing '{field}'")

    for fn in ("ensure_pmc_profile", "scr_pilot_ensure_stats", "scr_pilot_reconcile_wingmen"):
        if fn not in load_body:
            errors.append(f"Save/Load: scr_load_game() must invoke {fn}()")

    # Ensure nemesis_pilot_states restore has else defaults for all 5 new fields
    for field in ("doctrine", "doctrine_perks", "wingman_id", "twin_bonds", "support_def_bonds"):
        pat = re.compile(rf'variable_struct_exists\(_st,\s*"{field}"\)[^\n]*\n[^\n]*\belse\b', re.S)
        if not pat.search(load_body):
            errors.append(f"Save/Load: scr_load_game() nemesis_pilot_states missing else-default reset for '{field}'")

    rec_body = extract_gml_function_body(nem, "scr_pilot_reconcile_wingmen") or ""
    if "scr_pilot_get_uid" not in rec_body or "wingman_id" not in rec_body:
        errors.append("Save/Load: scr_pilot_reconcile_wingmen() must verify bidirectional wingman symmetry via scr_pilot_get_uid()")


# ---------------------------------------------------------------------------
# R4: Grounded Progress Dashboard Framing
# ---------------------------------------------------------------------------
def test_r4_dashboard_framing(errors):
    gen = read("tools/update_daily_progress_dashboard.py")
    doc = read("docs/76_daily_3machine_progress_dashboard.md")

    for label in ("Planned Feature Checklist %", "PLANNED FEATURE CHECKLIST", "Checklist %", "unverified by manual playtest"):
        if label not in gen:
            errors.append(f"R4: tools/update_daily_progress_dashboard.py missing '{label}'")
        if label not in doc:
            errors.append(f"R4: docs/76_daily_3machine_progress_dashboard.md missing '{label}'")

    for forbidden in ("TOTAL GAME COMPLETION STATUS", "OVERALL COMPLETION:"):
        if forbidden in gen or forbidden in doc:
            errors.append(f"R4: misleading label '{forbidden}' still present in generator or doc 76")

    # Verify pillar count (12) and preserved percentage math
    m_pillars = re.search(r"pillars\s*=\s*\[(.*?)\n\s*\]", gen, re.S)
    if not m_pillars:
        errors.append("R4: Could not locate pillars list in tools/update_daily_progress_dashboard.py")
    else:
        pillar_rows = re.findall(r'\("\d+\.', m_pillars.group(1))
        if len(pillar_rows) != 12:
            errors.append(f"R4: Expected 12 pillars in dashboard generator, found {len(pillar_rows)}")
    if "total_game_pct = round(sum(p[1] for p in pillars) / len(pillars))" not in gen:
        errors.append("R4: total_game_pct arithmetic formula modified unexpectedly")


# ---------------------------------------------------------------------------
# R5: Lane Guardrails & Pure ASCII / GML Static Hygiene
# ---------------------------------------------------------------------------
def test_r5_hygiene_and_guardrails(errors):
    for rel in OWNED_M1_M2_M3_GML:
        txt = read(rel)
        d_err = check_delimiters(txt, rel)
        if d_err:
            errors.append(f"R5 Delimiters: {d_err}")
        if re.search(r"\bc_cyan\b", txt):
            errors.append(f"R5 Safety: forbidden c_cyan in {rel}")
        if re.search(r"\bobj_[A-Za-z0-9_]+\[\$", txt):
            errors.append(f"R5 Safety: forbidden obj_<Asset>[$ in {rel}")

        bad_chars = [
            (i + 1, ch, ord(ch))
            for i, ln in enumerate(txt.splitlines())
            for ch in ln
            if ord(ch) > 127
        ]
        if bad_chars:
            ln, ch, code = bad_chars[0]
            errors.append(f"R5 ASCII: non-ASCII char ord={code} at {rel}:{ln}")

        for i, ln in enumerate(txt.splitlines(), 1):
            if "{" in ln or "}" in ln:
                for s in re.findall(r'"([^"]*)"', ln):
                    if "//" in s:
                        errors.append(f"R5 Brace/String: '//' inside string literal on brace line {rel}:{i}")

    # Verify forbidden paths not modified in git working tree
    res = subprocess.run(["git", "status", "--porcelain"], cwd=ROOT, capture_output=True, text=True)
    if res.returncode == 0:
        for ln in res.stdout.splitlines():
            path = ln[3:].strip()
            if path == "MechMakerConcept.yyp" or path.startswith(("sprites/", "docs/art_showcase/", "sounds/")):
                errors.append(f"R5 Lane Guardrail: forbidden path modified in working tree: {path}")


def main():
    errors = []
    test_r1_doctrine_academy(errors)
    test_r2_wingman_duos(errors)
    test_r3_pmc_customization(errors)
    test_save_load_persistence(errors)
    test_r4_dashboard_framing(errors)
    test_r5_hygiene_and_guardrails(errors)

    if errors:
        print(f"PILOT ACADEMY, WINGMAN DUOS & PMC SUITE FAILED ({len(errors)} issue(s)):")
        for e in errors:
            print("  [FAIL]", e)
        sys.exit(1)

    print("PILOT ACADEMY, WINGMAN DUOS & PMC SUITE: 100% PASS (R1-R5 + Save/Load verified)")


if __name__ == "__main__":
    main()
