#!/usr/bin/env python3
"""
Comprehensive Regression & Contract Suite for Competitor AI Antagonist System
(A-029..A-033 + C-005) and Iron Vanguard 1.0 RC2 Re-Audit (C-004).
"""

import argparse
import glob
import json
import math
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if os.path.join(ROOT, "tools") not in sys.path:
    sys.path.insert(0, os.path.join(ROOT, "tools"))

import sim_difficulty_balance as sdb
import sim_economy_pacing as sep
import sim_competitor_ai as sca

CORP_IDS = ("corp_vhi", "corp_aod", "corp_rust", "corp_hats")
STANCES = ("CLAIM_NODE", "UNDERCUT_TENDER", "STEAL_TECH", "ROLLOUT_MS", "SABOTAGE_RIVAL")

M1_GML_FILES = [
    "objects/obj_GameManager/Create_0.gml",
    "objects/obj_NemesisManager/Create_0.gml",
    "objects/obj_FactionManager/Create_0.gml",
    "objects/obj_BattleManager/Create_0.gml",
    "objects/obj_BattleManager/Draw_64.gml",
    "scripts/scr_research_tree_system/scr_research_tree_system.gml",
    "scripts/scr_save_system/scr_save_system.gml",
]

M2_GML_FILES = [
    "objects/obj_HQTerminal/Create_0.gml",
    "objects/obj_HQTerminal/Step_0.gml",
    "objects/obj_HQTerminal/Draw_64.gml",
]


def read(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read()


def extract_gml_function_body(src, fn_name):
    m = re.search(rf"(?:function\s+{re.escape(fn_name)}|{re.escape(fn_name)}\s*=\s*function)\s*\([^)]*\)\s*\{{", src)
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


def test_gml_hygiene_and_json_parity(errors, check_m2=False):
    # 1. Global scan for c_cyan and obj_<Asset>[$
    gml_paths = sorted(glob.glob(os.path.join(ROOT, "objects", "**", "*.gml"), recursive=True))
    gml_paths += sorted(glob.glob(os.path.join(ROOT, "scripts", "**", "*.gml"), recursive=True))
    for gp in gml_paths:
        rel = os.path.relpath(gp, ROOT)
        with open(gp, "r", encoding="utf-8", errors="ignore") as f:
            txt = f.read()
        if re.search(r"\bc_cyan\b", txt):
            errors.append(f"GML Safety: forbidden c_cyan found in {rel}")
        if re.search(r"\bobj_[A-Za-z0-9_]+\[\$", txt):
            errors.append(f"GML Safety: forbidden obj_<Asset>[$ access found in {rel}")

    # 2. Delimiter balance & ASCII/Latin-1 hygiene in modified GML files
    targets = list(M1_GML_FILES) + (list(M2_GML_FILES) if check_m2 else [])
    allow_deg_files = {
        "scripts/scr_research_tree_system/scr_research_tree_system.gml",
        "objects/obj_HQTerminal/Create_0.gml",
        "objects/obj_HQTerminal/Draw_64.gml",
    }
    for rel in targets:
        txt = read(rel)
        delim_err = check_delimiters(txt, rel)
        if delim_err:
            errors.append(f"Delimiter balance error: {delim_err}")
        non_latin1 = [(idx, ch) for idx, ch in enumerate(txt) if ord(ch) > 255]
        if non_latin1:
            errors.append(f"Non-Latin1 character(s) ({len(non_latin1)}) in {rel} (first ord={ord(non_latin1[0][1])})")
        non_ascii = [(idx, ch) for idx, ch in enumerate(txt) if ord(ch) > 127 and not (rel in allow_deg_files and ord(ch) == 176)]
        if non_ascii:
            errors.append(f"Non-ASCII character(s) ({len(non_ascii)}) in {rel} (first ord={ord(non_ascii[0][1])})")

    # 3. C-004 JSON mirror & ASCII parity
    for fname in ("characters_roster.json", "narrative_events.json", "materials_periodic_table.json", "solar_mining_nodes.json"):
        p_root = os.path.join(ROOT, fname)
        p_df = os.path.join(ROOT, "datafiles", fname)
        if not os.path.isfile(p_root) or not os.path.isfile(p_df):
            errors.append(f"C-004 JSON mirror missing: {fname}")
            continue
        with open(p_root, "rb") as f1, open(p_df, "rb") as f2:
            b1, b2 = f1.read(), f2.read()
        if b1 != b2:
            errors.append(f"C-004 JSON mirror mismatch between root and datafiles/: {fname}")
        txt = b2.decode("utf-8")
        if any(ord(c) > 127 for c in txt):
            errors.append(f"C-004 JSON non-ASCII detected in datafiles/{fname}")
        json.loads(txt)


def test_a029_corporate_ai_and_persistence(errors):
    gm = read("objects/obj_GameManager/Create_0.gml")
    ss = read("scripts/scr_save_system/scr_save_system.gml")

    # Initial 100% pool sum
    shares = [int(m.group(1)) for m in re.finditer(r"corp_(?:vhi|aod|rust|hats):\s*\{[\s\S]{0,350}?market_share_pct:\s*(\d+)", gm)]
    m_pmc = re.search(r"\bpmc_market_share_pct\s*=\s*(\d+)", gm)
    if len(shares) != 4 or not m_pmc or (sum(shares) + int(m_pmc.group(1)) != 100):
        errors.append(f"A-029: Initial market share pool must sum to 100 (got corps={shares}, pmc={m_pmc.group(1) if m_pmc else None})")

    # alpha_player scaling formula check
    alpha_body = extract_gml_function_body(gm, "get_corp_alpha_player")
    if not alpha_body:
        errors.append("A-029: Missing get_corp_alpha_player()")
    else:
        for tok in ("STORY", "IRONMAN", "0.20", "0.75", "0.40", "1.05", "0.65", "1.35"):
            if tok not in alpha_body:
                errors.append(f"A-029: get_corp_alpha_player() missing {tok}")

    # Mathematical scaling parity check
    def alpha_py(diff, turn, pmc):
        if diff == "STORY":
            return max(0.20, min(0.75, 0.20 + 0.018 * (turn - 1) + (0.15 if pmc >= 25 else 0.0)))
        if diff == "IRONMAN":
            return max(0.65, min(1.35, 0.65 + 0.025 * (turn - 1) + (0.25 if pmc >= 15 else 0.0)))
        return max(0.40, min(1.05, 0.40 + 0.022 * (turn - 1) + (0.20 if pmc >= 20 else 0.0)))

    for t in (1, 8, 15, 30):
        a_s = alpha_py("STORY", t, 10)
        a_n = alpha_py("STANDARD", t, 10)
        a_i = alpha_py("IRONMAN", t, 10)
        if not (a_s < a_n < a_i):
            errors.append(f"A-029: alpha_player ordering violated at turn {t}: {a_s}, {a_n}, {a_i}")

    # 5 stances, repeat penalty, 51% veto, end_turn ordering
    eval_body = extract_gml_function_body(gm, "evaluate_rival_corporations_turn") or ""
    for st in STANCES:
        if st not in eval_body:
            errors.append(f"A-029: evaluate_rival_corporations_turn() missing stance {st}")
    if "-18" not in eval_body:
        errors.append("A-029: evaluate_rival_corporations_turn() missing -18 repeat stance penalty")
    if "controlling_interest" not in eval_body or "STEAL_TECH" not in eval_body or "SABOTAGE_RIVAL" not in eval_body:
        errors.append("A-029: evaluate_rival_corporations_turn() missing 51% board veto check")

    end_body = extract_gml_function_body(gm, "end_turn") or ""
    idx_tl = end_body.find("evaluate_timeline_progression()")
    idx_rc = end_body.find("evaluate_rival_corporations_turn()")
    idx_sc = end_body.find("recompute_resource_scarcity()")
    idx_cv = end_body.find("evaluate_campaign_victory()")
    idx_sv = end_body.find('scr_save_game("pmc_autosave.json"')
    if not (0 <= idx_tl < idx_rc < idx_sc < idx_cv < idx_sv):
        errors.append("A-029: end_turn() ordering invalid (timeline -> rival_corps -> scarcity -> victory -> autosave)")

    # reset_campaign_state() & ensure_rival_tycoon_state() Turn-1 seed guard
    rst_body = extract_gml_function_body(gm, "reset_campaign_state") or ""
    for field in (
        "pmc_market_share_pct", "sol_monopoly_achieved", "player_stolen_blueprints",
        "player_leaked_alloys", "player_royalty_setback_turns", "player_rd_freeze_turns",
        "player_market_edge_vs", "resource_scarcity_surcharges", "elimination_path",
        "node_earth_baikal", "node_luna_shackleton", "node_mars_marineris", "node_jov_callisto_foundry"
    ):
        if field not in rst_body:
            errors.append(f"A-029: reset_campaign_state() missing reset for {field}")

    ens_body = extract_gml_function_body(gm, "ensure_rival_tycoon_state") or ""
    if '!variable_struct_exists(_n, "owner_id")' not in ens_body:
        errors.append("A-029: ensure_rival_tycoon_state() must guard Turn-1 node seeding with !variable_struct_exists(_n, \"owner_id\")")

    # scr_save_system.gml persistence
    save_body = extract_gml_function_body(ss, "scr_save_game") or ""
    load_body = extract_gml_function_body(ss, "scr_load_game") or ""
    for key in (
        "rival_corporations", "pmc_market_share_pct", "pmc_prev_market_share_pct", "sol_monopoly_achieved",
        "player_stolen_blueprints", "player_leaked_alloys", "player_royalty_setback_turns",
        "player_rd_freeze_turns", "player_market_edge_vs", "player_contract_undercut_turns",
        "resource_scarcity_surcharges"
    ):
        if key not in save_body:
            errors.append(f"A-029: scr_save_game() missing field {key}")
        if key not in load_body:
            errors.append(f"A-029: scr_load_game() missing restore/default for {key}")
    if "ensure_rival_tycoon_state" not in load_body:
        errors.append("A-029: scr_load_game() must call ensure_rival_tycoon_state() for legacy migration")

    # Stock Exchange market-share delta tracking (prev_market_share_pct / pmc_prev_market_share_pct)
    if "pmc_prev_market_share_pct" not in gm or "prev_market_share_pct" not in gm:
        errors.append("Stock Exchange: pmc_prev_market_share_pct / prev_market_share_pct missing in obj_GameManager/Create_0.gml")
    if "snapshot_market_share_prev" not in eval_body:
        errors.append("Stock Exchange: evaluate_rival_corporations_turn() must snapshot market share deltas via snapshot_market_share_prev()")
    if "prev_market_share_pct" not in ens_body or "pmc_prev_market_share_pct" not in ens_body:
        errors.append("Stock Exchange: ensure_rival_tycoon_state() must backfill prev_market_share_pct and pmc_prev_market_share_pct")


def test_a030_mining_race_and_scarcity(errors):
    gm = read("objects/obj_GameManager/Create_0.gml")

    # 20-node classification coverage
    with open(os.path.join(ROOT, "datafiles", "solar_mining_nodes.json"), "r", encoding="utf-8") as f:
        bundled = json.load(f)["mining_nodes"]
    nodes20 = sca.build_initial_nodes(bundled)
    if len(nodes20) != 20:
        errors.append(f"A-030: Expected 20 nodes, got {len(nodes20)}")
    groups_seen = {n["primary_resource"] for n in nodes20}
    if groups_seen != {"Tungsten", "Tritium", "Silica", "Flux"}:
        errors.append(f"A-030: Missing resource groups in 20 nodes: {groups_seen}")
    c14 = next((n for n in nodes20 if n["id"] == "node_asteroid_c14"), None)
    if not c14 or c14["owner_id"] != "player" or c14["status"] != "ACTIVE_MINING":
        errors.append("A-030: node_asteroid_c14 must boot with owner_id=='player' and status=='ACTIVE_MINING'")

    # deploy_to_node() & recall_from_node()
    dep_body = extract_gml_function_body(gm, "deploy_to_node") or ""
    rec_body = extract_gml_function_body(gm, "recall_from_node") or ""
    if "CORP_CONTROLLED" not in dep_body or "DESTROYED" not in dep_body or '"ACTIVE_MINING"' not in dep_body:
        errors.append("A-030: deploy_to_node() must reject CORP_CONTROLLED/DESTROYED and preserve ACTIVE_MINING")
    if '"unclaimed"' not in rec_body or '"UNCLAIMED"' not in rec_body:
        errors.append("A-030: recall_from_node() must reset owner_id='unclaimed' and status='UNCLAIMED'")

    # assault_mining_node()
    asn_body = extract_gml_function_body(gm, "assault_mining_node") or ""
    for tok in ("CORP_CONTROLLED", "DESTROYED", "destroyed_nodes_count", "hq_defense_rating", "transfer_market_share"):
        if tok not in asn_body:
            errors.append(f"A-030: assault_mining_node() missing {tok}")

    # scarcity formula & mining_tier >= 3 bypass & repair/forge wiring
    scar_body = extract_gml_function_body(gm, "recompute_resource_scarcity") or ""
    for tok in ("0.60", "0.20", "0.35", "_m_tier < 3"):
        if tok not in scar_body:
            errors.append(f"A-030: recompute_resource_scarcity() missing {tok}")

    rep_body = extract_gml_function_body(gm, "repair_deployable_mech") or ""
    if "RESERVE" not in rep_body or "get_scarcity_surcharge_mult" not in rep_body:
        errors.append("A-030: repair_deployable_mech() must apply Tungsten scarcity with RESERVE bypass")

    for fn_name in ("fabricate_mech_advanced", "fabricate_foundry_variant", "queue_foundry_batch", "craft_modular_part", "commission_unified_prototype", "mass_produce_certified_blueprint"):
        fn_body = extract_gml_function_body(gm, fn_name) or ""
        if "get_scarcity_surcharge_mult" not in fn_body:
            errors.append(f"A-030: {fn_name}() must wire get_scarcity_surcharge_mult()")


def test_a031_espionage_and_nemesis(errors):
    gm = read("objects/obj_GameManager/Create_0.gml")
    nm = read("objects/obj_NemesisManager/Create_0.gml")
    rs = read("scripts/scr_research_tree_system/scr_research_tree_system.gml")

    esp_body = extract_gml_function_body(gm, "resolve_corporate_espionage") or ""
    for tok in ("0.52", "0.15", "0.88", "player_to_rival", "rival_to_player", "rival_to_rival", "BLUEPRINT", "ALLOY", "_LEAK", "market_edge_vs", "royalty_setback_turns", "rd_freeze_turns"):
        if tok not in esp_body:
            errors.append(f"A-031: resolve_corporate_espionage() missing {tok}")
    if "array_delete(certified_blueprints" in esp_body or "variable_struct_remove(alloy_catalog" in esp_body:
        errors.append("A-031: resolve_corporate_espionage() must be non-destructive (never delete blueprints or alloys)")

    raid_body = extract_gml_function_body(gm, "execute_counter_espionage_raid") or ""
    for tok in ("35000", "market_edge_vs", "scandal_turns", "1500", "45000", "player_rd_freeze_turns"):
        if tok not in raid_body:
            errors.append(f"A-031: execute_counter_espionage_raid() missing {tok}")

    radv_body = extract_gml_function_body(rs, "scr_research_advance_turn") or ""
    if "player_rd_freeze_turns" not in radv_body or "variable_instance_exists(obj_GameManager" not in radv_body:
        errors.append("A-031: scr_research_advance_turn() must check player_rd_freeze_turns via variable_instance_exists")

    # NemesisManager contract_faction & !is_destroyed gate
    if not all(f'contract_faction: "{fid}"' in nm for fid in ("faction_a", "faction_b", "faction_c", "faction_d")):
        errors.append("A-031: obj_NemesisManager _corps missing contract_faction: faction_a..faction_d")
    if "_corp.contract_faction" not in nm:
        errors.append("A-031: obj_NemesisManager must query _corp.contract_faction against mass_production_contracts")
    inter_body = extract_gml_function_body(nm, "interrogate_corporate_secrets") or ""
    eval_esp_body = extract_gml_function_body(nm, "evaluate_corporate_espionage_turn") or ""
    if "is_destroyed" not in inter_body or "is_destroyed" not in eval_esp_body:
        errors.append("A-031: obj_NemesisManager must gate both interrogate_corporate_secrets() and evaluate_corporate_espionage_turn() on !is_destroyed")


def test_a032_market_takeover_hq_strike_and_flyoffs(errors):
    gm = read("objects/obj_GameManager/Create_0.gml")
    fm = read("objects/obj_FactionManager/Create_0.gml")
    bm_c = read("objects/obj_BattleManager/Create_0.gml")
    bm_d = read("objects/obj_BattleManager/Draw_64.gml")

    # Share price node_distress_mult
    sp_body = extract_gml_function_body(gm, "calculate_rival_share_price") or ""
    if "_node_distress_mult" not in sp_body or "0.45" not in sp_body or "is_destroyed" not in sp_body:
        errors.append("A-032: calculate_rival_share_price() missing _node_distress_mult or is_destroyed gate")

    # No legacy 60/75/80 caps in sabotage / flagship turn
    sab_body = extract_gml_function_body(gm, "launch_corporate_sabotage") or ""
    fs_body = extract_gml_function_body(gm, "evaluate_flagship_turn") or ""
    if "transfer_market_share" not in sab_body or "min(60," in sab_body:
        errors.append("A-032: launch_corporate_sabotage() must use transfer_market_share() without 60% cap")
    if "transfer_market_share" not in fs_body or "min(75," in fs_body or "min(80," in fs_body or "is_destroyed" not in fs_body:
        errors.append("A-032: evaluate_flagship_turn() must use transfer_market_share(), remove 75/80 caps, and skip eliminated corps")

    # Path A & Path B + 60/40 math
    for fn_name in ("can_launch_hq_strike", "launch_hq_strike_battle", "execute_corporate_hq_strike"):
        if not extract_gml_function_body(gm, fn_name):
            errors.append(f"A-032: Missing {fn_name}() in obj_GameManager")

    hq_strike_body = extract_gml_function_body(gm, "execute_corporate_hq_strike") or ""
    for tok in ("MILITARY_DESTRUCTION", "0.60", "reconcile_market_share_pool", "sol_monopoly_achieved", "evaluate_campaign_victory"):
        if tok not in hq_strike_body:
            errors.append(f"A-032: execute_corporate_hq_strike() missing {tok}")

    # BattleManager HQ strike & Era >= 3 X-spec !is_eliminated gate
    if "is_hq_strike" not in bm_c or "is_hq_strike" not in bm_d or "execute_corporate_hq_strike" not in bm_d:
        errors.append("A-032: obj_BattleManager missing is_hq_strike setup or AAR execute_corporate_hq_strike() hook")
    if not re.search(r"!\s*_rc_elim\b[\s\S]{0,260}?rare_x_chassis", bm_c):
        errors.append("A-032: obj_BattleManager Era >= 3 X-spec incursion must skip eliminated corporations")

    # FactionManager flyoff modifiers
    if "get_trial_corporate_modifiers" not in fm:
        errors.append("A-032: obj_FactionManager missing get_trial_corporate_modifiers()")
    t1_body = extract_gml_function_body(fm, "run_procurement_trial") or ""
    t2_body = extract_gml_function_body(fm, "run_procurement_trial_phase") or ""
    if "get_trial_corporate_modifiers" not in t1_body or "get_trial_corporate_modifiers" not in t2_body:
        errors.append("A-032: Both run_procurement_trial() and run_procurement_trial_phase() must apply get_trial_corporate_modifiers()")
    if "15.0" not in fm or "[LIQUIDATED]" not in t2_body:
        errors.append("A-032: obj_FactionManager fly-off must apply 15.0 board veto and [LIQUIDATED] handling")

    # Victory & Phase Status MONOPOLIST gate
    vic_body = extract_gml_function_body(gm, "evaluate_campaign_victory") or ""
    ph_body = extract_gml_function_body(gm, "get_campaign_phase_status") or ""
    if "is_destroyed" not in vic_body or "is_destroyed" not in ph_body:
        errors.append("A-032: evaluate_campaign_victory() & get_campaign_phase_status() MONOPOLIST must count is_destroyed")

    # Mathematical 60%/40% integer conservation simulation across arbitrary active survivor subsets
    for lost in (1, 5, 17, 19, 27, 32):
        for surv_shares in ([32, 27, 19], [27, 17], [19], []):
            pmc_start = 100 - lost - sum(surv_shares)
            if not surv_shares:
                pmc_end = pmc_start + lost
                surv_end = []
            else:
                pmc_gain = math.floor(lost * 0.60)
                rival_pool = lost - pmc_gain
                tot_s = sum(surv_shares)
                adds = [math.floor(rival_pool * (s / tot_s)) for s in surv_shares]
                surv_end = [s + a for s, a in zip(surv_shares, adds)]
                pmc_end = pmc_start + pmc_gain + (rival_pool - sum(adds))
            if pmc_end + sum(surv_end) != 100:
                errors.append(f"A-032 math failure: 60/40 split broke 100% zero-sum for lost={lost}, surv={surv_shares}")


def test_a033_lore_schema_and_yyp(errors, check_m2=False):
    lore_path = os.path.join(ROOT, "datafiles", "competitor_ai_lore.json")
    if not os.path.isfile(lore_path):
        errors.append("A-033: Missing datafiles/competitor_ai_lore.json")
        return
    with open(lore_path, "r", encoding="utf-8") as f:
        raw = f.read()
    if any(ord(c) > 127 for c in raw):
        errors.append("A-033: Non-ASCII characters found in datafiles/competitor_ai_lore.json")
    lore = json.loads(raw)

    for cid in CORP_IDS:
        if cid not in lore.get("corporations", {}):
            errors.append(f"A-033: corporations missing {cid}")
        if cid not in lore.get("corporate_hq_targets", {}):
            errors.append(f"A-033: corporate_hq_targets missing {cid}")
        barks = lore.get("stance_comms_barks", {}).get(cid, {})
        for st in STANCES:
            if not isinstance(barks.get(st), list) or len(barks[st]) == 0:
                errors.append(f"A-033: stance_comms_barks[{cid}][{st}] missing/empty")
        chrons = lore.get("elimination_chronicles", {}).get(cid, {})
        for ep in ("ECONOMIC_TAKEOVER", "MILITARY_DESTRUCTION"):
            if not chrons.get(ep):
                errors.append(f"A-033: elimination_chronicles[{cid}][{ep}] missing")

    for dir_k in ("rival_to_player", "player_to_rival", "rival_to_rival"):
        blk = lore.get("espionage_leak_templates", {}).get(dir_k, {})
        for tpl in ("blueprint_leak", "alloy_leak", "counter_raid_resolution"):
            if tpl not in blk or "by_corp" not in blk[tpl]:
                errors.append(f"A-033: espionage_leak_templates[{dir_k}][{tpl}] incomplete")

    yyp = read("MechMakerConcept.yyp")
    if '"competitor_ai_lore.json"' not in yyp:
        errors.append("A-033: MechMakerConcept.yyp missing IncludedFiles entry for competitor_ai_lore.json")

    gm = read("objects/obj_GameManager/Create_0.gml")
    if "load_competitor_ai_lore()" not in gm:
        errors.append("A-033: obj_GameManager must call load_competitor_ai_lore()")

    if check_m2:
        test_m2_hq_terminal_contracts(errors)


def test_m2_hq_terminal_contracts(errors):
    hq_c = read("objects/obj_HQTerminal/Create_0.gml")
    hq_s = read("objects/obj_HQTerminal/Step_0.gml")
    hq_d = read("objects/obj_HQTerminal/Draw_64.gml")

    # 1. A-030: war_map_mode == 1 Mining UI, toggle, sphere pills, scarcity badges, node actions & scroll clamp
    for tok in (
        "[WAR MAP]", "[MINING (20)]", "war_map_mode == 1", "get_mining_nodes_by_sphere",
        "resource_scarcity_surcharges", "extract_node_storage", "deploy_to_node",
        "recall_from_node", "assault_mining_node", "[CAPTURE NODE]", "[DESTROY NODE]"
    ):
        if tok not in hq_d:
            errors.append(f"M2 A-030: obj_HQTerminal/Draw_64.gml missing {tok}")
    if "war_map_mode == 1" not in hq_s or "mining_scroll_offset = clamp(" not in hq_s or "mining_scroll_offset = clamp(" not in hq_d:
        errors.append("M2 A-030: mining_scroll_offset clamping missing in Step_0.gml / Draw_64.gml")

    # 2. A-032 / A-033: Stock Exchange cards, HQ Strike modal, _modal_blocking / _hq_modal_blocked / ESC
    for tok in (
        "[LIQUIDATED // HQ DESTROYED]", "[INTEL HEIST -35k]", "[COUNTER-RAID -35k]",
        "[HQ STRIKE]", "launch_player_espionage", "execute_counter_espionage_raid",
        "can_launch_hq_strike", "launch_hq_strike_battle", "execute_corporate_hq_strike",
        "get_corp_elimination_chronicle", "corporate_hq_targets", "stance_comms_barks"
    ):
        if tok not in hq_d:
            errors.append(f"M2 A-032/A-033: obj_HQTerminal/Draw_64.gml missing {tok}")

    if "hq_strike_modal_corp_id" not in hq_c:
        errors.append("M2 A-032: obj_HQTerminal/Create_0.gml missing hq_strike_modal_corp_id")
    for tok in ("_high_prio_modal", "_hq_modal_blocked", "hq_strike_modal_corp_id"):
        if tok not in hq_s:
            errors.append(f"M2 A-032: obj_HQTerminal/Step_0.gml missing {tok}")
    if hq_d.count("hq_strike_modal_corp_id") < 2:
        errors.append("M2 A-032: obj_HQTerminal/Draw_64.gml must include hq_strike_modal_corp_id in _modal_blocking AND modal renderer")

    # Preserve existing test_competitor_rd_timeline_and_events.py anchors
    for legacy_tok in ("ACTIVE ERA:", "1. EARLY WAR", "4. APEX CRISIS", "SOL SYSTEM MARKET SHARE", "Doctrine:", "Chassis:", "X-SPEC:"):
        if legacy_tok not in hq_d:
            errors.append(f"M2 regression: obj_HQTerminal/Draw_64.gml dropped legacy anchor {legacy_tok}")

    # Stock Exchange UX Polish: 51% threshold marker, delta badges & hover polish
    for tok in ('"51%"', "0.51", "pmc_prev_market_share_pct", "prev_market_share_pct", "_cd_hov"):
        if tok not in hq_d:
            errors.append(f"M2 Stock Exchange Polish: obj_HQTerminal/Draw_64.gml missing {tok}")

    # 3. A-033: sync_corp_intel_to_alerts_feed & lore alerts
    if "sync_corp_intel_to_alerts_feed" not in hq_c or "sync_corp_intel_to_alerts_feed" not in hq_s:
        errors.append("M2 A-033: sync_corp_intel_to_alerts_feed missing in Create_0.gml / Step_0.gml")

    # 4. A-032: Trial Showcase Stage -1 corporate modifiers
    for tok in ("get_trial_corporate_modifiers", "corp_player_edge", "corp_rival_edge", "corp_board_veto"):
        if tok not in hq_c:
            errors.append(f"M2 A-032: obj_HQTerminal/Create_0.gml trial_showcase missing {tok}")
    if "get_trial_corporate_modifiers" not in hq_d or "[INTEL EDGE +" not in hq_d or "[51% BOARD VETO -" not in hq_d:
        errors.append("M2 A-032: obj_HQTerminal/Draw_64.gml trial_showcase Stage -1 missing corporate edge/veto display")

    # 5. A-030: pending_raid CORPORATE_SHADOW_RAID active_combat_context wiring
    if "CORPORATE_SHADOW_RAID" not in hq_d or "is_node_raid: true" not in hq_d or "node_index: _rd.node_index" not in hq_d:
        errors.append("M2 A-030: obj_HQTerminal/Draw_64.gml pending_raid missing CORPORATE_SHADOW_RAID active_combat_context setup")


def test_c004_rc2_gates(errors):
    combat_flags = sdb.verify_rc2_combat_fixes()
    for k, v in combat_flags.items():
        if isinstance(v, bool) and not v:
            errors.append(f"C-004 [RC2 CHECK] failed: {k}={v}")
    audit_flags = sep.verify_rc2_onboarding_and_event_guards()
    for k, v in audit_flags.items():
        if not v:
            errors.append(f"C-004 [RC2 AUDIT] failed: {k}={v}")


def test_gate2_bug_regressions(errors):
    gm = read("objects/obj_GameManager/Create_0.gml")
    ss = read("scripts/scr_save_system/scr_save_system.gml")

    # 1. Contested CLAIM_NODE destruction evacuates player mech to Hangar (DAMAGED, 0.65)
    eval_body = extract_gml_function_body(gm, "evaluate_rival_corporations_turn") or ""
    m_clash = re.search(
        r"else\s+if\s*\(_atk_pw\s*>=\s*_def_pw\s*\*\s*0\.85\)\s*\{([\s\S]*?)if\s*\(_cnode\.node_hp\s*<=\s*0\)\s*\{([\s\S]*?)\n\s{24}\}",
        eval_body,
    )
    if not m_clash:
        errors.append("Gate 2 Regression #1: could not locate contested CLAIM_NODE node_hp <= 0 branch")
    else:
        dest_blk = m_clash.group(2)
        for tok in ('_prev_own == "player"', 'assigned_mech_id != "Unassigned"', '"DAMAGED"', "0.65", 'assigned_mech_id = "Unassigned"', 'assigned_pilot_name = "Unassigned"'):
            if tok not in dest_blk:
                errors.append(f"Gate 2 Regression #1: contested CLAIM_NODE destruction missing {tok}")

    # 2. resolve_poaching_offer("sigint_sweep") gates on !is_destroyed & syncs controlling_interest at >= 51.0
    poach_body = extract_gml_function_body(gm, "resolve_poaching_offer") or ""
    m_sig = re.search(r'else\s+if\s*\(_action\s*==\s*"sigint_sweep"\)\s*\{([\s\S]*?)else\s+if\s*\(_action\s*==\s*"refuse"\)', poach_body)
    if not m_sig:
        errors.append('Gate 2 Regression #2: could not locate resolve_poaching_offer("sigint_sweep") block')
    else:
        sig_blk = m_sig.group(1)
        if '"is_destroyed"' not in sig_blk or "!_rc.is_acquired" not in sig_blk:
            errors.append('Gate 2 Regression #2: sigint_sweep must gate on !_rc.is_acquired && !is_destroyed')
        if "51.0" not in sig_blk or "controlling_interest = true" not in sig_blk:
            errors.append('Gate 2 Regression #2: sigint_sweep must sync controlling_interest = true at >= 51.0 equity')

    # 3. execute_hostile_takeover() blocks buyout whenever funds < _tender_cost (even at >= 51% equity)
    take_body = extract_gml_function_body(gm, "execute_hostile_takeover") or ""
    if "if (funds < _tender_cost)" not in take_body:
        errors.append("Gate 2 Regression #3: execute_hostile_takeover() must guard unconditionally with if (funds < _tender_cost)")
    if "BUYOUT DENIED: Remaining equity tender requires " not in take_body or 'scr_audio_play_ui("cancel")' not in take_body:
        errors.append('Gate 2 Regression #3: execute_hostile_takeover() missing "BUYOUT DENIED: Remaining equity tender requires " toast or cancel SFX')

    # 4. scr_load_game() legacy rival_corporations baseline reset + pending_corp_intel_feed + hq_strike_modal_corp_id reset
    if not extract_gml_function_body(gm, "reset_rival_corporations_baseline"):
        errors.append("Gate 2 Regression #4: obj_GameManager missing reset_rival_corporations_baseline()")
    load_body = extract_gml_function_body(ss, "scr_load_game") or ""
    if not re.search(
        r'variable_struct_exists\(_gs,\s*"rival_corporations"\)[\s\S]{0,220}?\belse\b[\s\S]{0,160}?reset_rival_corporations_baseline\(\)',
        load_body,
    ):
        errors.append("Gate 2 Regression #4: scr_load_game() missing else branch calling reset_rival_corporations_baseline()")
    if "obj_GameManager.pending_corp_intel_feed = []" not in load_body:
        errors.append("Gate 2 Regression #4: scr_load_game() must reset obj_GameManager.pending_corp_intel_feed = []")
    if 'obj_HQTerminal.hq_strike_modal_corp_id = ""' not in load_body:
        errors.append('Gate 2 Regression #4: scr_load_game() must reset obj_HQTerminal.hq_strike_modal_corp_id = ""')

    # 5. Market Share snapshot lifecycle across New Campaign & Save/Load
    rst_body = extract_gml_function_body(gm, "reset_campaign_state") or ""
    for tok in ("pmc_prev_market_share_pct = 5;", "last_share_snapshot_turn = -1;", "_rco.prev_market_share_pct = _rd.ms;"):
        if tok not in rst_body:
            errors.append(f"Gate 2 Regression #5: reset_campaign_state() missing '{tok}'")
    if "obj_GameManager.last_share_snapshot_turn = -1;" not in load_body:
        errors.append("Gate 2 Regression #5: scr_load_game() must reset obj_GameManager.last_share_snapshot_turn = -1;")
    if '!variable_struct_exists(_lrc, "prev_market_share_pct")' not in load_body or "_lrc.prev_market_share_pct = _lrc.market_share_pct;" not in load_body:
        errors.append("Gate 2 Regression #5: scr_load_game() must backfill prev_market_share_pct on loaded rival_corporations structs")


def main():
    parser = argparse.ArgumentParser(description="Competitor AI Antagonist & RC2 Regression Suite")
    parser.add_argument("--skip-m2", action="store_true", help="Skip asserting Milestone 2 obj_HQTerminal contracts")
    args = parser.parse_args()
    check_m2 = not args.skip_m2

    errors = []
    test_gml_hygiene_and_json_parity(errors, check_m2=check_m2)
    test_a029_corporate_ai_and_persistence(errors)
    test_a030_mining_race_and_scarcity(errors)
    test_a031_espionage_and_nemesis(errors)
    test_a032_market_takeover_hq_strike_and_flyoffs(errors)
    test_a033_lore_schema_and_yyp(errors, check_m2=check_m2)
    test_c004_rc2_gates(errors)
    test_gate2_bug_regressions(errors)

    if errors:
        print("COMPETITOR AI ANTAGONIST REGRESSION SUITE FAILED:")
        for e in errors:
            print("  [FAIL]", e)
        sys.exit(1)

    scope = "M1 + M2 + C-004" if check_m2 else "M1 + C-004 (skip-m2)"
    print(f"COMPETITOR AI ANTAGONIST REGRESSION SUITE ({scope}): 100% PASS")


if __name__ == "__main__":
    main()
