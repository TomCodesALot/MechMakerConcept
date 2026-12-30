#!/usr/bin/env python3
"""
Headless Turn 1 -> Turn 30 & Era 0 -> Era 4 / NG+ Economy & Pacing Simulation
for MechMakerConcept.

Inspects & verifies live GML constants from:
  - objects/obj_GameManager/Create_0.gml
  - objects/obj_FactionManager/Create_0.gml
  - objects/obj_HQTerminal/Create_0.gml
  - objects/obj_HQTerminal/Draw_64.gml
  - scripts/scr_alloy_discovery_codex/scr_alloy_discovery_codex.gml
  - scripts/scr_territory_war_system/scr_territory_war_system.gml

Audits:
  1. Rare Dopants & Crucible Metallurgy (Spec Tenders, Patent Royalties, Drill yields)
  2. Turn 1 -> Turn 30 Economy Curve across STORY / STANDARD / IRONMAN
  3. Procurement Trial Offers, Compliance Audits, Arms Race & Embargoes
  4. Era 0 -> Era 4 Progression, Flagship Upgrade Sink & NG+ Legacy Vault Transition
"""

import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8", errors="ignore") as f:
        return f.read()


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


def parse_gml_economy_constants():
    gm = read_text("objects/obj_GameManager/Create_0.gml")
    fm = read_text("objects/obj_FactionManager/Create_0.gml")
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")
    hq_d64 = read_text("objects/obj_HQTerminal/Draw_64.gml")
    codex = read_text("scripts/scr_alloy_discovery_codex/scr_alloy_discovery_codex.gml")
    terr = read_text("scripts/scr_territory_war_system/scr_territory_war_system.gml")

    # 1. Difficulty profiles
    prof_body = extract_gml_function_body(gm, "get_difficulty_profile")
    assert prof_body is not None, "Missing get_difficulty_profile()"
    profiles = {}
    for preset in ("STORY", "IRONMAN", "STANDARD"):
        if preset != "STANDARD":
            pm = re.search(rf'"{preset}"[\s\S]*?return\s*\{{([^}}]*)\}}', prof_body)
            assert pm is not None, f"Missing {preset} profile"
            blk = pm.group(1)
        else:
            all_rets = re.findall(r'return\s*\{([^}]*)\}', prof_body)
            assert all_rets, "Missing STANDARD profile"
            blk = all_rets[-1]
        pdict = {}
        for k in ("start_credits", "start_tungsten_bonus", "start_tritium_bonus",
                  "payout_mult", "salvage_mult", "repair_cost_mult", "upkeep_mult"):
            km = re.search(rf'\b{k}\s*:\s*(-?\d+(?:\.\d+)?)', blk)
            assert km is not None, f"Missing {k} in {preset}"
            pdict[k] = float(km.group(1))
        profiles[preset] = pdict

    # 2. Spec tenders
    m_tend = re.search(r'alloy_spec_tenders\s*=\s*\[([\s\S]*?)\];', gm)
    assert m_tend is not None, "Missing alloy_spec_tenders"
    tenders = []
    for tm in re.finditer(
        r'id:\s*"([^"]+)"[\s\S]*?fac_id:\s*"([^"]+)"[\s\S]*?title:\s*"([^"]+)"[\s\S]*?req_trait:\s*"([^"]+)"[\s\S]*?req_qty:\s*(\d+)[\s\S]*?pay:\s*(\d+)[\s\S]*?rep:\s*(\d+)[\s\S]*?bonus_dopant:\s*"([^"]+)"',
        m_tend.group(1),
    ):
        tenders.append({
            "id": tm.group(1),
            "fac_id": tm.group(2),
            "title": tm.group(3),
            "req_trait": tm.group(4),
            "req_qty": int(tm.group(5)),
            "pay": int(tm.group(6)),
            "rep": int(tm.group(7)),
            "bonus_dopant": tm.group(8),
        })
    assert len(tenders) == 3, f"Expected 3 alloy_spec_tenders, found {len(tenders)}"

    # 3. Forge upgrade specs (Lv.1..5)
    forge_body = extract_gml_function_body(gm, "get_forge_upgrade_spec")
    assert forge_body is not None, "Missing get_forge_upgrade_spec()"
    forge_specs = {}
    for fm_m in re.finditer(
        r'case\s+(\d+):\s*return\s*\{[^}]*cost_cr:\s*(\d+),\s*w:\s*(\d+),\s*c:\s*(\d+),\s*tr:\s*(\d+),\s*fx:\s*(\d+)',
        forge_body,
    ):
        forge_specs[int(fm_m.group(1))] = {
            "cost_cr": int(fm_m.group(2)),
            "w": int(fm_m.group(3)),
            "c": int(fm_m.group(4)),
            "tr": int(fm_m.group(5)),
            "fx": int(fm_m.group(6)),
        }
    assert len(forge_specs) == 5, f"Expected 5 forge tiers, got {len(forge_specs)}"

    # 4. Starting Kepler Haven daily credits
    m_kep = re.search(r'space_kepler_haven\s*=\s*\{[\s\S]*?daily_credits:\s*(\d+)[\s\S]*?daily_materials:\s*(\d+)', terr)
    assert m_kep is not None, "Could not parse space_kepler_haven in scr_territory_war_system.gml"
    kepler_daily_cr = int(m_kep.group(1))
    kepler_daily_mats = int(m_kep.group(2))

    # 5. Patent royalty rates in Draw_64.gml
    m_pat_spec = re.search(r'alloy_patent_royalties\s*\+=\s*(\d+);', hq_d64)
    all_pat_adds = [int(x) for x in re.findall(r'alloy_patent_royalties\s*\+=\s*(\d+);', hq_d64)]
    assert len(all_pat_adds) >= 2, "Expected codex license (+8k) and spec patent (+4k) royalty adds"

    # 6. Drill dopant probabilities in obj_HQTerminal/Create_0.gml
    quench_body = extract_gml_function_body(hq_c, "crucible_resolve_quench")
    assert quench_body is not None, "Missing crucible_resolve_quench()"
    m_dop = re.search(r'_dop_chance\s*=\s*_is_rich_orbit\s*\?\s*(\d+)\s*:\s*(\d+)', quench_body)
    assert m_dop is not None, "Missing _dop_chance in crucible_resolve_quench()"
    dop_rich_pct = int(m_dop.group(1))
    dop_earth_pct = int(m_dop.group(2))

    # 7. Mass production contracts & Flagship upgrade sums
    mp_contracts = {}
    for fid in ("faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"):
        mm = re.search(
            rf'{fid}\s*:\s*\{{[\s\S]*?licensing_bounty:\s*(\d+)[\s\S]*?royalty_per_turn:\s*(\d+)[\s\S]*?req_armor:\s*(\d+)[\s\S]*?req_power:\s*(\d+)',
            fm,
        )
        assert mm is not None, f"Missing mass_production_contracts.{fid}"
        mp_contracts[fid] = {
            "bounty": int(mm.group(1)),
            "royalty": int(mm.group(2)),
            "req_armor": int(mm.group(3)),
            "req_power": int(mm.group(4)),
        }

    # 8. Static GML anomaly checks across the 3 files
    anomalies = {}
    # 8a. turn_count typo in evaluate_flagship_turn
    ef_body = extract_gml_function_body(gm, "evaluate_flagship_turn")
    anomalies["sigint_turn_count_undeclared"] = ("turn_count" in ef_body and "turn_count" not in gm.split("evaluate_flagship_turn")[0])

    # 8b. count_faction_sectors / check_and_advance_faction_crises treating territory_database struct as array
    cfs_body = extract_gml_function_body(gm, "count_faction_sectors")
    cafc_body = extract_gml_function_body(gm, "check_and_advance_faction_crises")
    anomalies["territory_db_array_length_on_struct"] = (
        "array_length(_db)" in (cfs_body or "") and "var _db = {};" in terr
    )
    anomalies["crisis_unconditional_turn_trigger"] = (
        "current_turn >= 14" in (cafc_body or "") and "current_turn >= 16" in (cafc_body or "")
    )

    # 8c. get_faction_demand_mult / get_faction_royalty_mult dead code
    all_gml_hits_demand = len(re.findall(r'\bget_faction_demand_mult\b', gm + fm + hq_c + hq_d64 + terr))
    all_gml_hits_royalty = len(re.findall(r'\bget_faction_royalty_mult\b', gm + fm + hq_c + hq_d64 + terr))
    anomalies["unused_war_demand_mult"] = (all_gml_hits_demand <= 1)
    anomalies["unused_war_royalty_mult"] = (all_gml_hits_royalty <= 1)

    # 8d. Spec tender text vs codex threshold (1400 vs 1450)
    anomalies["tender_armor_label_mismatch"] = (
        "Armor >= 1400" in tenders[0]["title"] and "_armor_rating >= 1450" in codex
    )

    # 8e. Spec tender payout & Codex license payout ignore difficulty payout_mult
    tender_block = hq_d64[hq_d64.find("alloy_spec_tenders"):hq_d64.find("alloy_spec_tenders") + 3200]
    lic_idx = hq_d64.find("_lic_pay")
    lic_block = hq_d64[max(0, lic_idx - 200):lic_idx + 400] if lic_idx != -1 else ""
    anomalies["tender_ignores_payout_mult"] = (
        ("add_funds(_td.pay)" in tender_block and "payout_mult" not in tender_block)
        or ("payout_mult" not in lic_block)
    )

    # 8f. Compliance audit req_armor * 4.5 vs incumbent * 5.2 (A-027)
    audit_body = extract_gml_function_body(gm, "evaluate_foundry_audit")
    anomalies["audit_armor_x6_vs_incumbent_x10"] = (
        "(_mp.req_armor ?? 150) * 6" in (audit_body or "")
        or "_mpc.req_armor * 10" in fm
        or "round((_mp.req_armor ?? 150) * 4.5)" not in (audit_body or "")
        or "round(_mpc.req_armor * 5.2)" not in fm
    )

    # 8g. End turn daily retainer / kepler_daily_cr & frontline unit taper (A-028)
    anomalies["kepler_daily_cr"] = kepler_daily_cr
    frontline_taper_ok = "min(2.75, 1.0 + max(0, _mp.active_frontline_units - 50) / 115.0)" in gm
    demand_wired_in_fm = "get_faction_demand_mult(_faction_id)" in fm
    royalty_wired_in_gm = "get_faction_royalty_mult(_fid)" in gm

    return {
        "profiles": profiles,
        "tenders": tenders,
        "forge_specs": forge_specs,
        "kepler_daily_cr": kepler_daily_cr,
        "kepler_daily_mats": kepler_daily_mats,
        "patent_adds": all_pat_adds,
        "dop_rich_pct": dop_rich_pct,
        "dop_earth_pct": dop_earth_pct,
        "mp_contracts": mp_contracts,
        "anomalies": anomalies,
        "frontline_taper_ok": frontline_taper_ok,
        "demand_wired_in_fm": demand_wired_in_fm,
        "royalty_wired_in_gm": royalty_wired_in_gm,
    }


def analyze_alloy_codex_and_tenders():
    """Python mirror of scr_alloy_discovery_analyze() to check if Spec Tenders are solvable without dopants."""
    def sim_alloy(w, c, tr, fx, temp, press, method, dopant="", purity=1.0):
        tot = w + c + tr + fx
        if tot <= 0:
            return None
        parts = [("tungsten", w), ("silica", c), ("tritium", tr), ("flux", fx)]
        sum_ten = sum_melt = sum_dens = sum_cond = 0.0
        c_rat = v_rat = f_rat = 0.0
        for name, q in parts:
            if q <= 0:
                continue
            frac = q / tot
            if name == "tungsten":
                ten, melt, dens, cond = 1510.0, 3422.0, 19.3, 173.0
            elif name == "silica":
                ten, melt, dens, cond = 1800.0, 3550.0, 2.3, 140.0
                c_rat += frac
            elif name == "tritium":
                ten, melt, dens, cond = 50.0, 50.0, 0.5, 280.0
                v_rat += frac
            else:
                ten, melt, dens, cond = 450.0, 1520.0, 4.8, 120.0
                f_rat += frac
            sum_ten += ten * frac
            sum_melt += melt * frac
            sum_dens += dens * frac
            sum_cond += cond * frac

        # Failure checks
        if v_rat > 0.35 and f_rat < 0.15 and temp > 3500:
            return {"fail": True}
        if c_rat > 0.40 and press < 1500:
            return {"fail": True}
        if temp > sum_melt + 1400 and f_rat < 0.10:
            return {"fail": True}

        press_f = max(0.0, min(1.4, press / 8000.0))
        arm = int(sum_ten * (1.0 + press_f * 0.35))
        therm = max(10.0, min(95.0, sum_cond * 0.32))
        dens = sum_dens
        supercon = max(0.0, min(2.5, (v_rat * 1.5 + f_rat * 2.0) * (press / 6000.0)))
        stealth = max(0.0, min(0.50, c_rat * 0.45))

        m_tag = "OIL"
        if method == "MAGNETIC_PULSE":
            arm = int(arm * 1.18)
            therm *= 1.12
            supercon = min(2.5, supercon + 0.25)
            stealth = min(0.55, stealth + 0.18)
            m_tag = "MAG"
        elif method == "PLASMA_ANNEAL":
            therm *= 1.32
            supercon = min(2.5, supercon + 0.22)
        elif method == "CRYO_LN2":
            dens = max(1.2, dens * 0.80)
            supercon = min(2.5, supercon + 0.35)
            stealth = min(0.55, stealth + 0.08)
        else:
            arm = int(arm * 1.20)
            dens += 0.6

        d_tag = ""
        if dopant in ("mat_076_os",):
            arm += 320; dens += 2.8; d_tag = "OS"
        elif dopant in ("mat_002_he",):
            dens = max(1.1, dens * 0.72); therm += 10.0; d_tag = "LT"
        elif dopant in ("mat_060_nd",):
            supercon = min(2.5, supercon + 0.55); therm += 12.0; d_tag = "SC"

        arm = int(arm * purity)
        supercon = round(min(2.5, supercon * purity), 2)
        dens = round(dens, 1)

        traits = []
        if arm >= 1450 or d_tag == "OS":
            traits.append("KINETIC_RICOCHET")
        if dens <= 4.5 or d_tag == "LT":
            traits.append("FEATHERWEIGHT_VERNIER")
        if supercon >= 1.15 or d_tag == "SC":
            traits.append("BEAM_AMPLIFIER")
        return {"fail": False, "arm": arm, "dens": dens, "sc": supercon, "traits": traits}

    # Test Tier-1 Crucible limits (max 3000C, 2000 PSI) vs Tier-2 (5000C, 10000 PSI) without dopants
    solvable_t1 = {"KINETIC_RICOCHET": False, "FEATHERWEIGHT_VERNIER": False, "BEAM_AMPLIFIER": False}
    solvable_t2 = {"KINETIC_RICOCHET": False, "FEATHERWEIGHT_VERNIER": False, "BEAM_AMPLIFIER": False}
    for w in range(0, 5):
        for c in range(0, 5):
            for tr in range(0, 4):
                for fx in range(0, 4):
                    if w + c + tr + fx == 0 or w + c + tr + fx > 6:
                        continue
                    for method in ("OIL_QUENCH", "CRYO_LN2", "PLASMA_ANNEAL", "MAGNETIC_PULSE"):
                        r1 = sim_alloy(w, c, tr, fx, 2400, 1800, method, "", 1.0)
                        if r1 and not r1["fail"]:
                            for t in r1["traits"]:
                                if t in solvable_t1:
                                    solvable_t1[t] = True
                        r2 = sim_alloy(w, c, tr, fx, 3200, 7500, method, "", 1.10)
                        if r2 and not r2["fail"]:
                            for t in r2["traits"]:
                                if t in solvable_t2:
                                    solvable_t2[t] = True

    return {
        "solvable_t1_no_dopant": solvable_t1,
        "solvable_t2_no_dopant": solvable_t2,
    }


def simulate_turn_1_to_30_economy(preset, prof, consts):
    """Simulate realistic Turn 1 -> Turn 30 player progression for economy & pacing."""
    funds = prof["start_credits"]
    tung = 25 + prof["start_tungsten_bonus"]
    sic = 40
    flux = 12
    trit = 8 + prof["start_tritium_bonus"]
    alloys_vanguard = 12

    num_mechs = 1  # unit_ironclad_01 (+1 finishes Turn 6)
    assembly_lines = 1
    forge_lv = 0
    crucible_tier = 1
    pmc_sectors = 1  # space_kepler_haven (22,000 Cr/turn + 4 SiC + 1 Tritium)
    pmc_pct = 5.0
    patent_royalties = 0
    mp_contracts_active = 0
    mp_royalty_income_total = 0
    patent_income_total = 0
    sector_income_total = 0
    sortie_income_total = 0
    tender_income_total = 0
    flagship_upgrades_bought = 0
    flagship_spend_total = 0

    # Active Mining Node C-14: +4W, +3C/turn
    # Scheduled player actions across 30 turns:
    # - Sorties on Turns 2, 5, 8, 11, 14, 17, 20, 23, 26, 29 (every 3 turns; captures 1 sector on T8, T14, T20, T26 -> up to 5 sectors)
    # - Upgrades Forge Lv.1..5 as soon as affordable
    # - Files 2 alloy patents (T6 & T12: 10k Cr -> +4k/T each, plus 1 Codex License T15: +110k + 8k/T)
    # - Wins 1st Procurement Trial at Turn 13 (Terran 1.8M Cr bounty + 45k/T scaling royalty) and 2nd at Turn 22 (Colony 2.1M Cr + 52k/T)
    # - Buys Flagship upgrades (T2 -> T3 -> T4) when affordable

    min_funds = funds
    era_reached = 0
    turn_snapshots = {}
    forge_specs = consts["forge_specs"]
    tenders = consts["tenders"]
    tenders_done = set()

    for turn in range(1, 31):
        if turn == 2:
            era_reached = 1  # First MS deployed
        elif turn == 12:
            era_reached = 2
        elif turn == 26:
            era_reached = 3

        # 1. Strategic upgrades during turn
        while forge_lv < 5:
            sp = forge_specs[forge_lv + 1]
            if funds >= sp["cost_cr"] + 15000 and tung >= sp["w"] and sic >= sp["c"] and trit >= sp["tr"] and flux >= sp["fx"]:
                funds -= sp["cost_cr"]
                tung -= sp["w"]; sic -= sp["c"]; trit -= sp["tr"]; flux -= sp["fx"]
                forge_lv += 1
                if forge_lv >= 4:
                    crucible_tier = 3
                elif forge_lv >= 2:
                    crucible_tier = 2
            else:
                break

        # Patent registration / Codex licensing milestones
        if turn == 6 and funds >= 10000:
            funds -= 10000
            patent_royalties += 4000
        if turn == 12 and funds >= 10000:
            funds -= 10000
            patent_royalties += 4000
        if turn == 15:
            # Codex License (Tier 2 alloy: 85k + 2*25k = 135k upfront * payout_mult + 8k/T)
            lic_pay = round(135000 * prof["payout_mult"])
            funds += lic_pay
            patent_royalties += 8000

        # Spec Tenders (if Crucible >= 2 on T10 / T16 / T21; scaled by payout_mult per A-028)
        if turn == 10 and "t_colony_light" not in tenders_done:
            tenders_done.add("t_colony_light")
            tpay = round(tenders[1]["pay"] * prof["payout_mult"])
            funds += tpay
            tender_income_total += tpay
        if turn == 16 and forge_lv >= 2 and "t_terran_armor" not in tenders_done:
            tenders_done.add("t_terran_armor")
            tpay = round(tenders[0]["pay"] * prof["payout_mult"])
            funds += tpay
            tender_income_total += tpay
        if turn == 21 and forge_lv >= 2 and "t_zai_beam" not in tenders_done:
            tenders_done.add("t_zai_beam")
            tpay = round(tenders[2]["pay"] * prof["payout_mult"])
            funds += tpay
            tender_income_total += tpay

        # Procurement Trials (realistic Era 2 wins at Turn 13 and Turn 22)
        if turn == 13:
            bounty = round(consts["mp_contracts"]["faction_a"]["bounty"] * prof["payout_mult"])
            funds += bounty
            mp_contracts_active += 1
        if turn == 22:
            bounty = round(consts["mp_contracts"]["faction_b"]["bounty"] * prof["payout_mult"])
            funds += bounty
            mp_contracts_active += 1

        # Buy Flagship upgrades (avg T2 ~230k, T3 ~570k) when treasury > 400k buffer
        while flagship_upgrades_bought < 8 and funds >= 450000:
            cost = 230000 if flagship_upgrades_bought < 4 else 570000
            if funds >= cost + 150000:
                funds -= cost
                flagship_spend_total += cost
                flagship_upgrades_bought += 1
            else:
                break

        # Tactical Sorties every 3 turns
        if turn in (2, 5, 8, 11, 14, 17, 20, 23, 26, 29):
            trit = max(0, trit - max(1, min(4, num_mechs) // 2))
            base_pay = 120000 if era_reached <= 1 else (180000 if era_reached == 2 else 260000)
            pay = int(base_pay * prof["payout_mult"])
            rep_cost = int(0.25 * 45000 * prof["repair_cost_mult"]) * min(4, num_mechs)
            funds += (pay - rep_cost)
            sortie_income_total += pay
            tung += int((20 if era_reached <= 1 else 30) * prof["salvage_mult"])
            alloys_vanguard += int((3 if era_reached <= 1 else 4) * prof["salvage_mult"])
            if turn in (8, 14, 20, 26):
                pmc_sectors += 1
                pmc_pct = min(60.0, pmc_pct + 4.0)

        # End Turn (matches obj_GameManager.end_turn exact logic)
        if patent_royalties > 0:
            ppay = round(patent_royalties * prof["payout_mult"])
            funds += ppay
            patent_income_total += ppay

        daily_retainer = 1200 + int(pmc_pct * 450)
        salaries = 220 + 190 + 180 + 160
        fleet_upkeep = int(num_mechs * 350 * prof["upkeep_mult"])
        maint = int((150 + (assembly_lines - 1) * 75) * prof["upkeep_mult"]) + fleet_upkeep
        funds += (daily_retainer - salaries - maint)

        # Mining node C-14
        tung += 4
        sic += 3

        # Turn 6 factory rollout
        if turn == 6:
            num_mechs += 1

        # Daily Territory Logistics (space_kepler_haven + captured sectors)
        sec_cr = consts["kepler_daily_cr"] + max(0, pmc_sectors - 1) * 42000
        funds += sec_cr
        sector_income_total += sec_cr
        sic += 4 * pmc_sectors
        trit += 1 * pmc_sectors

        # Mass Production Royalties (after 2-turn tooling, with A-028 frontline taper + war royalty mult)
        if turn >= 15 and mp_contracts_active >= 1:
            units_a = min(250, 50 + (turn - 15) * 17)
            um_a = min(2.75, 1.0 + max(0, units_a - 50) / 115.0)
            war_roy_a = 1.25 if turn >= 18 else 1.0
            roy_a = round(consts["mp_contracts"]["faction_a"]["royalty"] * um_a * 1.0 * 1.15 * 1.0 * war_roy_a * prof["payout_mult"])
            funds += roy_a
            mp_royalty_income_total += roy_a
        if turn >= 24 and mp_contracts_active >= 2:
            units_b = min(250, 50 + (turn - 24) * 17)
            um_b = min(2.75, 1.0 + max(0, units_b - 50) / 115.0)
            war_roy_b = 1.25 if turn >= 26 else 1.0
            roy_b = round(consts["mp_contracts"]["faction_b"]["royalty"] * um_b * 1.0 * 1.35 * 1.0 * war_roy_b * prof["payout_mult"])
            funds += roy_b
            mp_royalty_income_total += roy_b

        min_funds = min(min_funds, funds)
        if turn in (1, 5, 10, 15, 20, 25, 30):
            turn_snapshots[turn] = funds

    return {
        "preset": preset,
        "end_funds_t30": int(round(funds)),
        "min_funds": int(round(min_funds)),
        "forge_lv": forge_lv,
        "crucible_tier": crucible_tier,
        "flagship_upgrades": flagship_upgrades_bought,
        "flagship_spend": int(round(flagship_spend_total)),
        "sector_income": int(round(sector_income_total)),
        "sortie_income": int(round(sortie_income_total)),
        "patent_income": int(round(patent_income_total)),
        "tender_income": int(round(tender_income_total)),
        "mp_royalty_income": int(round(mp_royalty_income_total)),
        "snapshots": {k: int(round(v)) for k, v in turn_snapshots.items()},
        "tung": tung,
        "trit": trit,
        "alloys": alloys_vanguard,
    }


def evaluate_trials_and_audits(consts):
    """Compare Player Foundry Variant stats against get_incumbent_specs & evaluate_foundry_audit."""
    # compute_foundry_variant_stats(alloy_id, t_rea, t_hyd, t_thr, prop_id)
    # Lineages: 0=Aegis(860/14/50), 1=Colossus(1050/16/36), 2=Stratos(680/15/68)
    lineages = [
        ("Aegis Visor", 860, 14, 50),
        ("Colossus Forge", 1050, 16, 36),
        ("Stratos Vector", 680, 15, 68),
    ]
    inc_era0 = {
        "faction_a": (round(consts["mp_contracts"]["faction_a"]["req_armor"] * 5.2), 8, 45, 480, [0.40, 0.15, 0.10, 0.35]),
        "faction_b": (round(consts["mp_contracts"]["faction_b"]["req_armor"] * 5.2), 16, 120, 510, [0.10, 0.30, 0.40, 0.20]),
        "faction_c": (round(consts["mp_contracts"]["faction_c"]["req_armor"] * 5.2), 10, 75, 440, [0.25, 0.15, 0.25, 0.35]),
        "faction_d": (round(consts["mp_contracts"]["faction_d"]["req_armor"] * 5.2), 14, 95, 560, [0.20, 0.25, 0.25, 0.30]),
    }

    audit_results = []
    trial_results = []
    for lname, b_arm, b_pwr, b_spd in lineages:
        for tier in (1, 2, 3):
            arm = b_arm + (tier - 1) * 140
            pwr = b_pwr + (tier - 1) * 4
            spd = b_spd + (tier - 1) * 9
            cr = int(arm / 5 + spd / 2 + pwr * 3)
            # A-027: Check audit vs Terran (round(180 * 4.5) = 810) and Colony (round(120 * 4.5) = 540)
            req_arm_a = round(consts["mp_contracts"]["faction_a"]["req_armor"] * 4.5)
            req_arm_b = round(consts["mp_contracts"]["faction_b"]["req_armor"] * 4.5)
            audit_results.append({
                "lineage": lname, "tier": tier, "armor": arm,
                "pass_terran_audit": arm >= req_arm_a,
                "pass_colony_audit": arm >= req_arm_b,
            })
            if tier == 2:
                for fid, (ia, ip, ispd, icr, w) in inc_era0.items():
                    sa = min(160.0, max(20.0, (arm / ia) * 100.0))
                    sp = min(160.0, max(20.0, (pwr / ip) * 100.0))
                    ss = min(160.0, max(20.0, (spd / ispd) * 100.0))
                    sc = min(160.0, max(20.0, (cr / icr) * 100.0))
                    base = sa * w[0] + sp * w[1] + ss * w[2] + sc * w[3]
                    # Grade B (+4) + 8.0 combat pedigree + 0 standing = +12
                    score_with_pedigree = round(base + 12.0, 1)
                    trial_results.append({
                        "lineage": lname, "faction": fid,
                        "base_score": round(base, 1),
                        "with_pedigree_b": score_with_pedigree,
                        "pass_raw": base >= 100.0,
                        "pass_pedigree": score_with_pedigree >= 100.0,
                    })

    return audit_results, trial_results


def evaluate_ng_plus_transition(consts):
    """Verify NG+ Legacy Vault heirloom costs & unseal pacing."""
    lv1 = consts["forge_specs"][1]
    lv2 = consts["forge_specs"][2]
    unseal_cr = lv1["cost_cr"] + lv2["cost_cr"]
    unseal_w = lv1["w"] + lv2["w"]
    unseal_c = lv1["c"] + lv2["c"]
    return {
        "unseal_cr": unseal_cr,
        "unseal_w": unseal_w,
        "unseal_c": unseal_c,
        "turn1_affordable_standard": consts["profiles"]["STANDARD"]["start_credits"] >= unseal_cr,
        "turn1_affordable_ironman": consts["profiles"]["IRONMAN"]["start_credits"] >= unseal_cr,
        "ancestral_scale_locked": 0.75,
        "ancestral_scale_unsealed": 1.00,
    }


def _slice_between_anchors(src, start_anchor, end_anchor):
    i0 = src.find(start_anchor)
    if i0 < 0:
        return ""
    i1 = src.find(end_anchor, i0)
    if i1 < 0:
        return src[i0:]
    return src[i0:i1]


def verify_rc2_onboarding_and_event_guards():
    """Non-failing [RC2 AUDIT] diagnostic for A-009 (event popup guards), A-022 (skip_tutorial schema), and A-014 (New Campaign reset)."""
    gm = read_text("objects/obj_GameManager/Create_0.gml")
    fm = read_text("objects/obj_FactionManager/Create_0.gml")
    hq_d64 = read_text("objects/obj_HQTerminal/Draw_64.gml")

    # A-009: Slice _modal_blocking + active_event_popup choice handler
    modal_block_slice = _slice_between_anchors(hq_d64, "var _modal_blocking =", "var _click =")
    event_popup_slice = _slice_between_anchors(
        hq_d64,
        "// 6. DYNAMIC NARRATIVE EVENT POPUP MODAL",
        "// 7. NODE PIRATE RAID EMERGENCY MODAL",
    )
    choice_handler_slice = _slice_between_anchors(event_popup_slice, "if (_chov && _raw_click)", "var _clbl =")
    if not choice_handler_slice:
        choice_handler_slice = _slice_between_anchors(event_popup_slice, "if (_chov && _click)", "var _clbl =")
    if not choice_handler_slice:
        choice_handler_slice = _slice_between_anchors(event_popup_slice, "if (_chov &&", "var _clbl =")
    evt_pilot_body = extract_gml_function_body(gm, "create_event_pilot") or ""

    # A-022: Slice skip_tutorial() in obj_GameManager/Create_0.gml
    skip_body = extract_gml_function_body(gm, "skip_tutorial") or ""

    # A-014: Slice >> NEW CAMPAIGN << reset block in obj_HQTerminal/Draw_64.gml + reset_campaign_state()
    new_camp_slice = _slice_between_anchors(hq_d64, 'if (_tb.id == "NEW")', '} else if (_tb.id == "CONTINUE")')
    gm_reset_body = extract_gml_function_body(gm, "reset_campaign_state") or ""
    fm_reset_body = extract_gml_function_body(fm, "reset_campaign_state") or ""
    reset_scope = (
        new_camp_slice
        + ("\n" + gm_reset_body + "\n" + fm_reset_body if "reset_campaign_state" in new_camp_slice else "")
    )

    return {
        "a009_event_modal_blocking": "active_event_popup" in modal_block_slice,
        "a009_event_req_material_guarded": ("req_material" in choice_handler_slice) and ("req_amount" in choice_handler_slice),
        "a009_event_morale_delta_wired": "morale_delta" in choice_handler_slice,
        "a009_event_standing_syndicate_wired": "standing_syndicate" in choice_handler_slice,
        "a009_event_pilot_stats_ensured": (
            "scr_pilot_ensure_stats" in choice_handler_slice
            or ("create_event_pilot" in choice_handler_slice and "scr_pilot_ensure_stats" in evt_pilot_body)
        ),
        "a022_skip_tutorial_chassis_id": bool(re.search(r'\bchassis_id\s*:', skip_body)),
        "a022_skip_tutorial_mech_type": bool(re.search(r'\bmech_type\s*:', skip_body)),
        "a022_skip_tutorial_power_output": bool(re.search(r'\bpower_output\s*:', skip_body)),
        "a022_skip_tutorial_speed": bool(re.search(r'\bspeed\s*:', skip_body)),
        "a022_skip_tutorial_part_composition": bool(re.search(r'\bpart_composition\s*:', skip_body)),
        "a022_skip_tutorial_sync_sortie_ids": "sync_sortie_ids" in skip_body,
        "a014_new_campaign_resets_current_turn": "current_turn" in reset_scope,
        "a014_new_campaign_resets_timeline_era": "timeline_era" in reset_scope,
        "a014_new_campaign_resets_territory_db": "territory_database" in reset_scope,
        "a014_new_campaign_resets_certified_blueprints": "certified_blueprints" in reset_scope,
    }


def run_economy_audit(verbose=True):
    consts = parse_gml_economy_constants()
    alloy_check = analyze_alloy_codex_and_tenders()
    sim_rows = {
        p: simulate_turn_1_to_30_economy(p, consts["profiles"][p], consts)
        for p in ("STORY", "STANDARD", "IRONMAN")
    }
    audit_rows, trial_rows = evaluate_trials_and_audits(consts)
    ng_check = evaluate_ng_plus_transition(consts)
    rc2_audit = verify_rc2_onboarding_and_event_guards()

    # Hard invariants (fail only on catastrophic softlocks)
    for p, r in sim_rows.items():
        assert r["min_funds"] >= 0, f"{p}: Treasury went negative ({r['min_funds']})"
        assert r["forge_lv"] == 5, f"{p}: Could not reach Forge Lv.5 by Turn 30"

    assert ng_check["turn1_affordable_standard"] and ng_check["turn1_affordable_ironman"], (
        "NG+ Forge Lv.2 unseal should be affordable by Turn 1-2"
    )

    # Assert ALL A-025..A-028 GML static checks remain FIXED (False)
    for anom_key in (
        "sigint_turn_count_undeclared",
        "territory_db_array_length_on_struct",
        "crisis_unconditional_turn_trigger",
        "unused_war_demand_mult",
        "unused_war_royalty_mult",
        "tender_armor_label_mismatch",
        "tender_ignores_payout_mult",
        "audit_armor_x6_vs_incumbent_x10",
    ):
        assert consts["anomalies"][anom_key] is False, (
            f"GML regression detected: {anom_key} must be False (fixed), got {consts['anomalies'][anom_key]}"
        )
    assert consts["anomalies"]["kepler_daily_cr"] == 22000, (
        f"Expected space_kepler_haven.daily_credits == 22000 (A-028), got {consts['anomalies']['kepler_daily_cr']}"
    )
    assert consts["frontline_taper_ok"], "A-028: missing frontline unit royalty taper min(2.75, ...)"
    assert consts["demand_wired_in_fm"] and consts["royalty_wired_in_gm"], (
        "A-028: get_faction_demand_mult / get_faction_royalty_mult must stay wired"
    )

    if verbose:
        print("=== ECONOMY & PACING SIMULATION (TURN 1 -> TURN 30 / ERA 0..4 / NG+) ===")
        for p in ("STORY", "STANDARD", "IRONMAN"):
            r = sim_rows[p]
            print(
                f"  [{p:<8}] T30_Funds={r['end_funds_t30']:>10,} | MinFunds={r['min_funds']:>7,} | "
                f"ForgeLv={r['forge_lv']} | FlagUpgr={r['flagship_upgrades']}/8 (-{r['flagship_spend']:,})"
            )
            print(
                f"             Income Mix: Sectors=+{r['sector_income']:,} | Sorties=+{r['sortie_income']:,} | "
                f"Patents=+{r['patent_income']:,} | Tenders=+{r['tender_income']:,} | MP_Royalties=+{r['mp_royalty_income']:,}"
            )
            snaps = " -> ".join(f"T{t}:{int(v//1000)}k" for t, v in sorted(r["snapshots"].items()))
            print(f"             Trajectory: {snaps}")

        print("\n=== RARE DOPANTS & SPEC TENDERS SOLVABILITY ===")
        print(f"  Drill Dopant Drop Rates: Rich Orbit={consts['dop_rich_pct']}% | Earth={consts['dop_earth_pct']}%")
        print(f"  Tier-1 (<=3000C, <=2000PSI, NO Dopant): {alloy_check['solvable_t1_no_dopant']}")
        print(f"  Tier-2 (<=5000C, <=10000PSI, NO Dopant): {alloy_check['solvable_t2_no_dopant']}")

        print("\n=== PROCUREMENT TRIALS (TIER-2 VARIANT vs ERA-0 INCUMBENT) & COMPLIANCE AUDITS ===")
        for tr in trial_rows:
            print(
                f"  {tr['lineage']:<14} vs {tr['faction']} | Raw={tr['base_score']:5.1f} ({'PASS' if tr['pass_raw'] else 'FAIL'}) | "
                f"GradeB+Pedigree={tr['with_pedigree_b']:5.1f} ({'PASS' if tr['pass_pedigree'] else 'FAIL'})"
            )
        print("  Compliance Audit (Armor >= round(req_armor * 4.5)):")
        for ar in audit_rows:
            print(
                f"    {ar['lineage']:<14} T{ar['tier']} Arm={ar['armor']:>4} | "
                f"Terran(>=810): {'PASS' if ar['pass_terran_audit'] else 'FAIL'} | "
                f"Colony(>=540): {'PASS' if ar['pass_colony_audit'] else 'FAIL'}"
            )

        print("\n=== NG+ LEGACY VAULT UNSEAL & STATIC GML ANOMALIES ===")
        print(
            f"  NG+ Forge Lv.2 Unseal Cost: {ng_check['unseal_cr']:,} Cr + {ng_check['unseal_w']}W + {ng_check['unseal_c']}C "
            f"(T1 Affordable: STD={ng_check['turn1_affordable_standard']}, IRON={ng_check['turn1_affordable_ironman']})"
        )
        for k, v in consts["anomalies"].items():
            print(f"  [GML CHECK] {k}: {v}")

        print("\n=== RC2 ONBOARDING & EVENT GUARD AUDIT (A-009, A-014, A-022) ===")
        for k, v in rc2_audit.items():
            print(f"  [RC2 AUDIT] {k}: {v}")

        treasury_rows = simulate_faction_treasury_and_trial_cooldown()
        print("\n=== FACTION TREASURY, MASS-PROD COOLDOWN & SINGULAR ACE ORDERS (A-037) ===")
        for tr_f in treasury_rows:
            print(
                f"  {tr_f['faction']:<10} | Nodes={tr_f['nodes']} | Net/T=+{tr_f['net_per_turn']:,} Cr | "
                f"T10_Treas={tr_f['t10_treasury']:,} Cr | MP_Ready_T={tr_f['mp_first_affordable_turn']} | "
                f"Singular_Ace_Orders_30T={tr_f['singular_ace_orders_30t']}"
            )

    return {"sim": sim_rows, "alloy": alloy_check, "audits": audit_rows, "trials": trial_rows, "ng": ng_check, "anomalies": consts["anomalies"], "rc2_audit": rc2_audit}


def simulate_faction_treasury_and_trial_cooldown(turns=30):
    """Models Total War-style per-faction node treasury, 8-turn MP retool cooldown, and 3-turn Singular Ace Orders."""
    factions = [
        {"faction": "faction_a", "nodes": 6, "node_cr": 42000, "upkeep": 95000, "bounty": 1800000, "start_cr": 450000},
        {"faction": "faction_b", "nodes": 5, "node_cr": 44000, "upkeep": 88000, "bounty": 2100000, "start_cr": 420000},
        {"faction": "faction_c", "nodes": 4, "node_cr": 38000, "upkeep": 68000, "bounty": 1400000, "start_cr": 310000},
        {"faction": "faction_d", "nodes": 5, "node_cr": 48000, "upkeep": 102000, "bounty": 2400000, "start_cr": 520000},
        {"faction": "faction_e", "nodes": 4, "node_cr": 46000, "upkeep": 86000, "bounty": 2200000, "start_cr": 390000},
        {"faction": "faction_f", "nodes": 4, "node_cr": 50000, "upkeep": 92000, "bounty": 2600000, "start_cr": 440000},
    ]
    out = []
    for f in factions:
        treas = f["start_cr"]
        net_t = f["nodes"] * f["node_cr"] - f["upkeep"]
        mp_req = int(f["bounty"] * 0.50)
        mp_cd = 0
        ace_cd = 0
        mp_first_t = None
        t10_cr = treas
        ace_orders = 0
        for t in range(1, turns + 1):
            treas = max(0, treas + net_t)
            if mp_cd > 0:
                mp_cd -= 1
            if ace_cd > 0:
                ace_cd -= 1
            if t == 10:
                t10_cr = treas
            if mp_first_t is None and treas >= mp_req and mp_cd == 0:
                mp_first_t = t
                treas -= mp_req
                mp_cd = 8
            elif treas >= 180000 and ace_cd == 0 and t >= 3:
                treas -= 180000
                ace_cd = 3
                ace_orders += 1
        out.append({
            "faction": f["faction"],
            "nodes": f["nodes"],
            "net_per_turn": net_t,
            "t10_treasury": t10_cr,
            "mp_first_affordable_turn": mp_first_t or 99,
            "singular_ace_orders_30t": ace_orders,
        })
    return out


def audit_a037_gml_readiness():
    """Non-failing diagnostic checking A-037 Faction Treasury & Cooldown fields in GML."""
    fm_path = os.path.join(ROOT, "objects", "obj_FactionManager", "Create_0.gml")
    save_path = os.path.join(ROOT, "scripts", "scr_save_system", "scr_save_system.gml")
    fm_txt = open(fm_path, encoding="utf-8", errors="replace").read() if os.path.exists(fm_path) else ""
    save_txt = open(save_path, encoding="utf-8", errors="replace").read() if os.path.exists(save_path) else ""
    checks = {
        "fm_treasury_cr": "treasury_cr" in fm_txt,
        "fm_adoption_cooldown_turns": "adoption_cooldown_turns" in fm_txt,
        "fm_singular_ace_cooldown_turns": "singular_ace_cooldown_turns" in fm_txt,
        "save_treasury_persisted": (
            ("mass_production_contracts" in save_txt and "ensure_wave2_faction_state" in save_txt)
            or ("treasury_cr" in save_txt and "adoption_cooldown_turns" in save_txt)
        ),
    }
    print("\n=== A-037 GML IMPLEMENTATION READINESS (DIAGNOSTIC) ===")
    for k, v in checks.items():
        print(f"  [A-037 AUDIT] {k}: {v}")
    return checks


def audit_extended_economy_integrity():
    """Check Drill material-key mapping, 6-faction MP royalty/arms-race coverage, and Pilot Academy + Competitor AI T1-30 stress."""
    gm = read_text("objects/obj_GameManager/Create_0.gml")
    fm = read_text("objects/obj_FactionManager/Create_0.gml")
    hq_c = read_text("objects/obj_HQTerminal/Create_0.gml")

    add_mat_body = extract_gml_function_body(gm, "add_raw_material") or ""
    norm_mat_body = extract_gml_function_body(gm, "normalize_raw_material_key") or ""
    quench_body = extract_gml_function_body(hq_c, "crucible_resolve_quench") or ""
    end_turn_body = extract_gml_function_body(gm, "end_turn") or ""
    arms_body = extract_gml_function_body(fm, "evaluate_arms_race_and_embargoes") or ""

    # 1. Drill local sector bonus passes unprefixed _dock_sec.material_type ("composite", "tungsten", "tritium", etc.)
    drill_passes_raw_type = "_dock_sec.material_type" in quench_body
    add_mat_maps_unprefixed = (
        ('"composite"' in add_mat_body)
        or ('"tungsten"' in add_mat_body)
        or ("normalize_raw_material_key" in add_mat_body and '"composite"' in norm_mat_body and '"tungsten"' in norm_mat_body)
    )
    drill_local_material_key_unmapped = drill_passes_raw_type and not add_mat_maps_unprefixed

    # 2. end_turn Step 5b MP royalties loop vs 6 factions (faction_a..faction_f)
    m_et_fkeys = re.search(r'_f_keys\s*=\s*\[([^\]]+)\]', end_turn_body)
    et_fkeys_txt = m_et_fkeys.group(1) if m_et_fkeys else ""
    end_turn_excludes_faction_ef = ("faction_e" not in et_fkeys_txt) or ("faction_f" not in et_fkeys_txt)

    # 3. evaluate_arms_race_and_embargoes loop vs faction_f
    m_ar_keys = re.search(r'_ar_keys\s*=\s*\[([^\]]+)\]', arms_body)
    ar_keys_txt = m_ar_keys.group(1) if m_ar_keys else ""
    arms_race_excludes_faction_f = "faction_f" not in ar_keys_txt

    # 4. Competitor AI + Pilot Academy stress comparison (T1-30 with T1-T3 Academy spend -108k Cr, +10% sortie payout,
    #    periodic -25% royalty setback/undercut on 6 turns, and +20% Tungsten scarcity repair/forge surcharge on 4 turns)
    consts = parse_gml_economy_constants()
    stress_rows = {}
    for p in ("STORY", "STANDARD", "IRONMAN"):
        base = simulate_turn_1_to_30_economy(p, consts["profiles"][p], consts)
        academy_cost = 2 * (8000 + 16000 + 30000)  # 2 pilots T1-T3 = 108,000 Cr
        cmd_sortie_bonus = int(base["sortie_income"] * 0.10)
        ai_royalty_drag = int((base["patent_income"] + base["mp_royalty_income"]) * 0.25 * (6.0 / 30.0))
        scarcity_drag = int(45000 * 0.20 * 4 * consts["profiles"][p]["repair_cost_mult"])
        adj_funds = base["end_funds_t30"] - academy_cost + cmd_sortie_bonus - ai_royalty_drag - scarcity_drag
        stress_rows[p] = {
            "base_t30": base["end_funds_t30"],
            "stressed_t30": adj_funds,
            "academy_cost": academy_cost,
            "cmd_sortie_bonus": cmd_sortie_bonus,
            "ai_drag": ai_royalty_drag + scarcity_drag,
        }

    print("\n=== EXTENDED ECONOMY INTEGRITY & AI/ACADEMY STRESS (2026-12-29) ===")
    print(f"  [ECON AUDIT] drill_local_material_key_unmapped: {drill_local_material_key_unmapped}")
    print(f"  [ECON AUDIT] end_turn_excludes_faction_ef_royalties: {end_turn_excludes_faction_ef}")
    print(f"  [ECON AUDIT] arms_race_excludes_faction_f: {arms_race_excludes_faction_f}")
    for p in ("STORY", "STANDARD", "IRONMAN"):
        sr = stress_rows[p]
        print(
            f"  [STRESS {p:<8}] BaseT30={sr['base_t30']:>10,} -> StressedT30={sr['stressed_t30']:>10,} "
            f"(Academy=-{sr['academy_cost']:,}, CmdPayout=+{sr['cmd_sortie_bonus']:,}, AI/ScarcityDrag=-{sr['ai_drag']:,})"
        )
    return {
        "drill_local_material_key_unmapped": drill_local_material_key_unmapped,
        "end_turn_excludes_faction_ef": end_turn_excludes_faction_ef,
        "arms_race_excludes_faction_f": arms_race_excludes_faction_f,
        "stress": stress_rows,
    }


def audit_crucible_and_catalog_data_integrity(verbose=True):
    """Verify C-004 JSON mirror parity, pure-ASCII law, C-015 Crucible matrix, and C-011 catalog/alloy parity."""
    mirrored_names = (
        "characters_roster.json",
        "narrative_events.json",
        "materials_periodic_table.json",
        "solar_mining_nodes.json",
    )
    mirror_status = {}
    for name in mirrored_names:
        df_bytes = open(os.path.join(ROOT, "datafiles", name), "rb").read()
        root_bytes = open(os.path.join(ROOT, name), "rb").read()
        assert df_bytes == root_bytes, f"JSON mirror mismatch between datafiles/{name} and root {name}"
        mirror_status[name] = True

    json_paths = sorted(
        glob.glob(os.path.join(ROOT, "datafiles", "*.json"))
        + glob.glob(os.path.join(ROOT, "*.json"))
    )
    assert len(json_paths) > 0, "Expected JSON files in datafiles/ and root"
    unicode_escape_re = re.compile(r"\\u[0-9a-fA-F]{4}")
    for jp in json_paths:
        raw = open(jp, "r", encoding="utf-8").read()
        non_ascii_raw = [c for c in raw if ord(c) > 127]
        assert not non_ascii_raw, f"Non-ASCII raw bytes in {os.path.relpath(jp, ROOT)}: {non_ascii_raw[:5]}"
        assert unicode_escape_re.search(raw) is None, f"Literal \\uXXXX escape in {os.path.relpath(jp, ROOT)}"
        parsed = json.loads(raw)
        serialized = json.dumps(parsed, ensure_ascii=False)
        non_ascii_post = [c for c in serialized if ord(c) > 127]
        assert not non_ascii_post, f"Non-ASCII post-json.load() char in {os.path.relpath(jp, ROOT)}: {non_ascii_post[:5]}"

    mat_data = json.load(open(os.path.join(ROOT, "datafiles", "materials_periodic_table.json"), "r", encoding="utf-8"))
    mat_by_id = {m["id"]: m for m in mat_data.get("materials", [])}
    alloy_traits = mat_data.get("alloy_visual_traits", {})
    csm = mat_data.get("crucible_smelting_matrix", {})
    base_metals = csm.get("base_metals", [])
    recipes = csm.get("multi_metal_recipes", [])

    assert len(base_metals) == 18, f"Expected 18 base_metals in crucible_smelting_matrix, got {len(base_metals)}"
    for bm in base_metals:
        mid = bm.get("material_id")
        assert mid in mat_by_id, f"crucible_smelting_matrix base_metal missing from materials[]: {mid}"
        assert mat_by_id[mid].get("symbol") == bm.get("symbol"), f"Symbol mismatch for {mid}"
        assert 0 <= bm["temp_min"] < bm["temp_max"] <= 5000, f"Invalid temp bounds for {mid}"
        assert 0 <= bm["psi_min"] < bm["psi_max"] <= 10000, f"Invalid psi bounds for {mid}"

    assert len(recipes) == 10, f"Expected 10 multi_metal_recipes in crucible_smelting_matrix, got {len(recipes)}"
    for rec in recipes:
        aid = rec.get("alloy_id")
        assert aid in alloy_traits, f"multi_metal_recipes alloy_id missing from alloy_visual_traits: {aid}"
        inputs = rec.get("inputs", [])
        assert len(inputs) >= 2, f"Expected >=2 inputs for recipe {aid}"
        for inp in inputs:
            assert isinstance(inp, str) and inp.startswith("mat_") and inp in mat_by_id, (
                f"Invalid recipe input {inp} in {aid}"
            )
        assert 0 <= rec["temp_min"] < rec["temp_max"] <= 5000, f"Invalid recipe temp bounds for {aid}"
        assert 0 <= rec["psi_min"] < rec["psi_max"] <= 10000, f"Invalid recipe psi bounds for {aid}"

    assert len(alloy_traits) == 13, f"Expected 13 alloys in alloy_visual_traits, got {len(alloy_traits)}"
    cat_data = json.load(open(os.path.join(ROOT, "datafiles", "mobile_suit_catalog.json"), "r", encoding="utf-8"))
    assert len(cat_data) == 24, f"Expected 24 canonical suits in mobile_suit_catalog.json, got {len(cat_data)}"

    weapon_ids = set()
    for aid, trait in alloy_traits.items():
        pw = trait.get("paired_weapon_ids")
        assert isinstance(pw, dict) and set(pw.keys()) == {"primary", "melee", "defense"}, (
            f"alloy_visual_traits[{aid}] missing valid paired_weapon_ids"
        )
        weapon_ids.update(pw.values())

    for sid, suit in cat_data.items():
        ec = suit.get("entry_choreography")
        assert ec in ("EARLY_GROUND", "ADVANCED_FLIGHT"), (
            f"mobile_suit_catalog[{sid}] invalid entry_choreography: {ec}"
        )
        pw = suit.get("paired_weapon_ids")
        assert isinstance(pw, dict) and set(pw.keys()) == {"primary", "melee", "defense"}, (
            f"mobile_suit_catalog[{sid}] missing valid paired_weapon_ids"
        )
        weapon_ids.update(pw.values())

    gml_paths = (
        glob.glob(os.path.join(ROOT, "objects", "**", "*.gml"), recursive=True)
        + glob.glob(os.path.join(ROOT, "scripts", "**", "*.gml"), recursive=True)
    )
    all_gml = "\n".join(open(p, "r", encoding="utf-8", errors="ignore").read() for p in gml_paths)
    missing_alloys = [aid for aid in alloy_traits if aid not in all_gml]
    missing_weapons = [wid for wid in sorted(weapon_ids) if wid not in all_gml]
    assert not missing_alloys, f"alloy_visual_traits keys missing in GML: {missing_alloys}"
    assert not missing_weapons, f"paired_weapon_ids missing in GML: {missing_weapons}"

    if verbose:
        print("\n=== CRUCIBLE & CATALOG DATA-INTEGRITY AUDIT (C-004 / C-011 / C-015) ===")
        print(f"  [DATA CHECK] 4/4 JSON Mirrors Byte-Identical: {all(mirror_status.values())}")
        print(f"  [DATA CHECK] Pure-ASCII JSONs Checked: {len(json_paths)}/{len(json_paths)} PASS")
        print(
            f"  [DATA CHECK] C-015 Crucible Matrix: {len(base_metals)} base_metals, "
            f"{len(recipes)} multi_metal_recipes PASS"
        )
        print(
            f"  [DATA CHECK] C-011 Parity: {len(alloy_traits)} alloy_visual_traits, "
            f"{len(cat_data)} suits, {len(weapon_ids)} GML-verified weapon_ids PASS"
        )

    return {
        "mirrors_ok": True,
        "ascii_json_count": len(json_paths),
        "base_metals": len(base_metals),
        "multi_metal_recipes": len(recipes),
        "alloy_visual_traits": len(alloy_traits),
        "catalog_suits": len(cat_data),
        "verified_weapon_ids": len(weapon_ids),
    }


if __name__ == "__main__":
    run_economy_audit(verbose=True)
    audit_a037_gml_readiness()
    audit_extended_economy_integrity()
    audit_crucible_and_catalog_data_integrity(verbose=True)
