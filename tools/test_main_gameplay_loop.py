#!/usr/bin/env python3
"""
End-to-End Main Gameplay Loop Static QA Verifier for MechMakerConcept (GMS2)

Checks:
1. GML delimiter balance (parens, brackets, braces) using a proper GML lexer.
2. Resource existence in MechMakerConcept.yyp for all referenced spr_*, snd_*, rm_*.
3. Local variable (_var) used-before-declaration & ds_*/surface_create leak check.
4. Main Gameplay Loop pipeline transitions & struct key contracts:
   - Stage 1: Title/Boot -> Prologue/Skip -> rm_hq_terminal
   - Stage 2: R&D Forge (Mining Drill -> Crucible Quench -> HOI4 Research Tree)
   - Stage 3: Hangar (5-Stage Assembly -> AMMO:/MOD: -> Reverse-Engineering)
   - Stage 4: War Map (Recon/Sabotage -> Contract -> active_combat_context -> rm_combat)
   - Stage 5: Tactical Combat ([B] Brace/Overheat, [K] Pilot Skills, 4 Objectives, AAR -> rm_hq_terminal -> last_battle_report -> Campaign Victory >= 75%)
   - Stage 6: Save/Load round-trip completeness (scr_save_system.gml)
"""

import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load_yyp_resources(yyp_path):
    with open(yyp_path, "r", encoding="utf-8", errors="ignore") as f:
        raw = f.read()
    # Strip trailing commas before } or ] if any
    cleaned = re.sub(r",(\s*[}\]])", r"\1", raw)
    data = json.loads(cleaned)
    sprites = set()
    sounds = set()
    rooms = set()
    scripts = set()
    objects = set()
    for r in data.get("resources", []):
        rid = r.get("id", {})
        name = rid.get("name", "")
        path = rid.get("path", "")
        if path.startswith("sprites/"):
            sprites.add(name)
        elif path.startswith("sounds/"):
            sounds.add(name)
        elif path.startswith("rooms/"):
            rooms.add(name)
        elif path.startswith("scripts/"):
            scripts.add(name)
        elif path.startswith("objects/"):
            objects.add(name)
    return sprites, sounds, rooms, scripts, objects


def strip_gml_comments_and_strings(src):
    """Character-level GML lexer that replaces comments and string literals with spaces/empty quotes."""
    out = []
    i = 0
    n = len(src)
    while i < n:
        ch = src[i]
        nxt = src[i + 1] if i + 1 < n else ""
        # Line comment
        if ch == "/" and nxt == "/":
            i += 2
            while i < n and src[i] != "\n":
                i += 1
            continue
        # Block comment
        if ch == "/" and nxt == "*":
            i += 2
            while i < n - 1 and not (src[i] == "*" and src[i + 1] == "/"):
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            i += 2
            continue
        # Verbatim string @"..." or @'...'
        if ch == "@" and nxt in ('"', "'"):
            quote = nxt
            i += 2
            while i < n and src[i] != quote:
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            i += 1
            out.append('""')
            continue
        # Normal string "..."
        if ch == '"':
            i += 1
            while i < n:
                if src[i] == "\\" and i + 1 < n:
                    i += 2
                    continue
                if src[i] == '"':
                    i += 1
                    break
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            out.append('""')
            continue
        # Single-quoted string (GMS2 supports '...' in some contexts)
        if ch == "'":
            i += 1
            while i < n:
                if src[i] == "\\" and i + 1 < n:
                    i += 2
                    continue
                if src[i] == "'":
                    i += 1
                    break
                if src[i] == "\n":
                    out.append("\n")
                i += 1
            out.append("''")
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def check_delimiters(gml_files):
    issues = []
    for path in gml_files:
        if "legacy_backup" in path:
            continue
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            raw = f.read()
        code = strip_gml_comments_and_strings(raw)
        p = code.count("(") - code.count(")")
        b = code.count("[") - code.count("]")
        c = code.count("{") - code.count("}")
        if p != 0 or b != 0 or c != 0:
            rel = os.path.relpath(path, ROOT)
            issues.append(f"{rel}: unbalanced delimiters paren={p}, bracket={b}, brace={c}")
    return issues


def check_resource_references(gml_files, sprites, sounds, rooms):
    issues = []
    spr_pat = re.compile(r"\b(spr_[a-zA-Z0-9_]+)\b")
    snd_pat = re.compile(r"\b(snd_[a-zA-Z0-9_]+)\b")
    rm_pat = re.compile(r"\b(rm_[a-zA-Z0-9_]+)\b")
    # Ignore known local/dynamic variable names or prefixes if any
    ignore_spr = {"spr_id", "spr_idx", "spr_name", "spr_ref", "spr_asset", "spr_w", "spr_h"}
    ignore_snd = {"snd_id", "snd_idx", "snd_name"}
    ignore_rm = {"rm_id"}

    for path in gml_files:
        if "legacy_backup" in path:
            continue
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            raw = f.read()
        code = strip_gml_comments_and_strings(raw)
        rel = os.path.relpath(path, ROOT)
        for idx, line in enumerate(code.splitlines(), 1):
            for m in spr_pat.finditer(line):
                s = m.group(1)
                if s not in sprites and s not in ignore_spr:
                    issues.append(f"{rel}:{idx}: Missing sprite in .yyp -> {s}")
            for m in snd_pat.finditer(line):
                s = m.group(1)
                if s not in sounds and s not in ignore_snd:
                    issues.append(f"{rel}:{idx}: Missing sound in .yyp -> {s}")
            for m in rm_pat.finditer(line):
                r = m.group(1)
                if r not in rooms and r not in ignore_rm:
                    issues.append(f"{rel}:{idx}: Missing room in .yyp -> {r}")
    return issues


def check_ds_leaks(gml_files):
    issues = []
    creators = ["ds_list_create", "ds_map_create", "ds_grid_create", "ds_queue_create", "ds_stack_create", "ds_priority_create", "surface_create"]
    destroyers = ["ds_list_destroy", "ds_map_destroy", "ds_grid_destroy", "ds_queue_destroy", "ds_stack_destroy", "ds_priority_destroy", "surface_free"]
    for path in gml_files:
        if "legacy_backup" in path:
            continue
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            code = strip_gml_comments_and_strings(f.read())
        rel = os.path.relpath(path, ROOT)
        for cr, ds in zip(creators, destroyers):
            c_cnt = len(re.findall(rf"\b{cr}\b", code))
            d_cnt = len(re.findall(rf"\b{ds}\b", code))
            if c_cnt > 0 and d_cnt == 0:
                # Check CleanUp_0.gml in same object folder
                cleanup_path = os.path.join(os.path.dirname(path), "CleanUp_0.gml")
                if os.path.exists(cleanup_path):
                    with open(cleanup_path, "r", encoding="utf-8", errors="ignore") as cf:
                        if ds in cf.read():
                            continue
                issues.append(f"{rel}: {cr} called {c_cnt}x but {ds} not found in file or CleanUp_0.gml")
    return issues


def check_local_vars_before_decl(gml_files):
    issues = []
    for path in gml_files:
        if "legacy_backup" in path:
            continue
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            raw_lines = f.readlines()
        code = strip_gml_comments_and_strings("".join(raw_lines))
        lines = code.splitlines()
        rel = os.path.relpath(path, ROOT)
        declared = set()
        for idx, clean in enumerate(lines, 1):
            for fm in re.findall(r"function(?:\s+[a-zA-Z0-9_]+)?\s*\(([^)]*)\)", clean):
                for arg in fm.split(","):
                    arg_name = arg.strip().split("=")[0].strip()
                    if arg_name.startswith("_"):
                        declared.add(arg_name)
            for sm in re.findall(r"static\s+([a-zA-Z0-9_]+)", clean):
                if sm.startswith("_"):
                    declared.add(sm)
            for cm in re.findall(r"catch\s*\(([^)]*)\)", clean):
                cname = cm.strip()
                if cname.startswith("_"):
                    declared.add(cname)
            for dm in re.findall(r"\bvar\s+([^;]+)", clean):
                for v in dm.split(","):
                    v_name = v.strip().split()[0] if v.strip() else ""
                    v_name = re.sub(r"[^a-zA-Z0-9_]", "", v_name)
                    if v_name.startswith("_"):
                        declared.add(v_name)
            for u in re.findall(r"\b(_[a-zA-Z0-9_]+)\b", clean):
                if f"var {u}" in clean or f", {u}" in clean or f",{u}" in clean:
                    continue
                if u not in declared:
                    issues.append(f"{rel}:{idx}: Local variable {u} used before declaration")
    return issues


def read_rel(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8", errors="ignore") as f:
        return f.read()


def check_gameplay_loop_contracts():
    issues = []
    gm_create = read_rel("objects/obj_GameManager/Create_0.gml")
    hq_create = read_rel("objects/obj_HQTerminal/Create_0.gml")
    hq_step = read_rel("objects/obj_HQTerminal/Step_0.gml")
    hq_draw = read_rel("objects/obj_HQTerminal/Draw_64.gml")
    bm_create = read_rel("objects/obj_BattleManager/Create_0.gml")
    bm_step = read_rel("objects/obj_BattleManager/Step_0.gml")
    bm_draw = read_rel("objects/obj_BattleManager/Draw_64.gml")
    res_sys = read_rel("scripts/scr_research_tree_system/scr_research_tree_system.gml")
    save_sys = read_rel("scripts/scr_save_system/scr_save_system.gml")

    # Stage 1: Title/Boot -> Prologue/Skip -> rm_hq_terminal
    for sym in ["title_screen_active", "show_boot_continue_modal", "intro_active", "scr_vn_init"]:
        if sym not in hq_create:
            issues.append(f"Stage 1: Missing {sym} in obj_HQTerminal/Create_0.gml")
    if 'has_completed_prologue' not in gm_create or 'has_completed_dossier' not in gm_create:
        issues.append("Stage 1: Missing has_completed_prologue or has_completed_dossier in obj_GameManager/Create_0.gml")

    # Stage 2: R&D Forge: Mining Drill -> Crucible Quench -> HOI4 Research Tree
    for sym in ["drill_start_extraction", "crucible_start_quench_cook", "crucible_resolve_quench"]:
        if sym not in hq_create:
            issues.append(f"Stage 2: Missing {sym} in obj_HQTerminal/Create_0.gml")
    if "scr_research_init" not in gm_create:
        issues.append("Stage 2: scr_research_init not called in obj_GameManager/Create_0.gml")
    if "scr_draw_research_tree_hoi4" not in hq_draw:
        issues.append("Stage 2: scr_draw_research_tree_hoi4 not called in obj_HQTerminal/Draw_64.gml")
    # Check dossier_tech_id referenced in Step_0.gml is initialized in scr_research_init
    if "dossier_tech_id" in hq_step and "dossier_tech_id" not in res_sys:
        issues.append("Stage 2 [CRITICAL]: obj_HQTerminal/Step_0.gml reads scr_research_get_system().dossier_tech_id, but scr_research_init() never initializes dossier_tech_id!")

    # Stage 3: Hangar 5-Stage Assembly -> AMMO:/MOD: -> Reverse-Engineering
    if "weld_start_calibration" not in hq_create or "build_mg_stage = 5" not in hq_create:
        issues.append("Stage 3: Missing 5-stage assembly functions in obj_HQTerminal/Create_0.gml")
    if '"AMMO: "' not in hq_draw or '"MOD: "' not in hq_draw:
        issues.append("Stage 3: Missing AMMO:/MOD: loadout toggles in obj_HQTerminal/Draw_64.gml")
    if "stamp_foreign_chassis" not in hq_draw or "stamp_foreign_chassis" not in gm_create:
        issues.append("Stage 3: Missing stamp_foreign_chassis reverse-engineering flow")
    # Check Stage 3 WASD conflict with global S->rm_combat hotkey
    if "build_mg_stage == 2" in hq_step and 'ord("S")' in hq_step:
        # Verify if weld_active exits before global S hotkey
        step_lines = hq_step.splitlines()
        weld_block_end = next((i for i, l in enumerate(step_lines) if "// Foundry Activation Prologue" in l), len(step_lines))
        weld_block = "\n".join(step_lines[:weld_block_end])
        if "exit;" not in weld_block.split("if (weld_active && build_mg_stage < 5)")[-1]:
            issues.append("Stage 3 [CRITICAL]: obj_HQTerminal/Step_0.gml Stage 3 Optic Grid uses ord('S') without 'exit;', falling through to global ord('S') -> room_goto(rm_combat)!")

    # Stage 4: War Map -> Recon/Sabotage -> active_combat_context -> rm_combat
    if "active_combat_context" not in hq_draw or "room_goto(rm_combat)" not in hq_draw:
        issues.append("Stage 4: Missing active_combat_context / room_goto(rm_combat) in obj_HQTerminal/Draw_64.gml")

    # Stage 5: Tactical Combat -> [B] Brace/Overheat, [K] Pilot Skills, 4 Objectives, AAR -> rm_hq_terminal -> last_battle_report -> Campaign Victory (>=75%)
    for obj_type in ["ELIMINATE", "HOLD_LINE", "DEMOLITION", "ESCORT"]:
        if obj_type not in bm_create:
            issues.append(f"Stage 5: Missing mission objective {obj_type} in obj_BattleManager/Create_0.gml")
    if 'ord("B")' not in bm_step or 'ord("K")' not in bm_step:
        issues.append("Stage 5: Missing [B] Brace or [K] Pilot Skill hotkey in obj_BattleManager/Step_0.gml")
    if "last_battle_report" not in bm_draw or "room_goto(rm_hq_terminal)" not in bm_draw:
        issues.append("Stage 5: Missing last_battle_report or room_goto(rm_hq_terminal) in obj_BattleManager/Draw_64.gml")
    if "debrief_modal_open" not in hq_draw or "pmc_pct >= 75" not in hq_draw:
        issues.append("Stage 5: Missing debrief_modal_open or >= 75% Campaign Victory modal in obj_HQTerminal/Draw_64.gml")

    # Stage 6: Save/Load round-trip completeness
    for key in ["funds", "inventory", "facilities", "research_system", "has_completed_intro", "has_completed_prologue", "territory_database", "discovered_alloy_codex"]:
        if key not in save_sys:
            issues.append(f"Stage 6: Missing '{key}' in scr_save_system.gml")
    if "scr_territory_recalculate_control_percentages" not in save_sys:
        issues.append("Stage 6 [DEFECT]: scr_load_game() restores territory_database without calling scr_territory_recalculate_control_percentages(), leaving pmc_pct stale after load!")
    for missing_key in ["has_completed_dossier", "campaign_endless_mode", "campaign_victory_shown"]:
        if missing_key not in save_sys:
            issues.append(f"Stage 6 [DEFECT]: '{missing_key}' is not persisted in scr_save_system.gml (round-trip gap)")

    # Stage 7: Wave 2 (Passes H-N) End-to-End Contracts & Beta 1.0 Save Compatibility
    fm_create = read_rel("objects/obj_FactionManager/Create_0.gml")
    for sym in ["war_bond_portfolio", "COLLAPSE_SHORT", "subcontract_orders", "leaked_knockoff_blueprints", "black_market_auction", "flag_bond_conflict_of_interest", "install_archeotech_core"]:
        if sym not in gm_create:
            issues.append(f"Stage 7 (Pass H): Missing '{sym}' in obj_GameManager/Create_0.gml")
    if "flag_bond_conflict_of_interest" not in hq_draw:
        issues.append("Stage 7 (Pass H): Missing flag_bond_conflict_of_interest sortie hook in obj_HQTerminal/Draw_64.gml")
    for sym in ["pending_foundry_audit", "scr_blueprint_calc_heat_dispersion", "resolve_foundry_audit"]:
        if sym not in gm_create:
            issues.append(f"Stage 7 (Pass J): Missing '{sym}' in obj_GameManager/Create_0.gml")
    for sym in ["corridor_integrity", "smuggler_charter_active", "run_escort_drone_sweep", "toggle_smuggler_charter"]:
        if sym not in fm_create:
            issues.append(f"Stage 7 (Pass J): Missing '{sym}' in obj_FactionManager/Create_0.gml")
    for sym in ["SPEARHEAD_WEDGE", "AEGIS_PHALANX", "SKIRMISH_ECW", "treat_pilot_trauma", "CYBER_REFLEX_SPLICE"]:
        if sym not in hq_draw:
            issues.append(f"Stage 7 (Pass K/L): Missing '{sym}' UI control in obj_HQTerminal/Draw_64.gml")
    for sym in ["counter_hegemony_bloc", "SOL_CHARTER_FEDERATION", "PARTITION_TREATY", "TOTAL_LIQUIDATION", "resolve_sol_peace_summit"]:
        if sym not in fm_create:
            issues.append(f"Stage 7 (Pass M): Missing '{sym}' in obj_FactionManager/Create_0.gml")
    for sym in ["RECONSTRUCTION", "ANTITRUST_DEFENSE", "VOID_ANOMALY"]:
        if sym not in gm_create or sym not in hq_draw:
            issues.append(f"Stage 7 (Pass M): Missing Endless Contract mode '{sym}' across GameManager/HQTerminal")
    for sym in ["SCARCITY_PROTOCOL", "RAPID_ARMS_RACE", "LETHAL_COCKPITS", "SOL_SHUFFLE", "save_legacy_vault", "load_legacy_vault", "apply_ng_plus_legacy", "unseal_ancestral_heirlooms"]:
        if sym not in gm_create:
            issues.append(f"Stage 7 (Pass N): Missing '{sym}' in obj_GameManager/Create_0.gml")
    # Verify Title Screen critical initialization order: deployable_mechs = [] BEFORE apply_ng_plus_legacy()
    dm_reset_pos = hq_draw.find("obj_GameManager.inventory.deployable_mechs = [];")
    ng_apply_pos = hq_draw.find("obj_GameManager.apply_ng_plus_legacy()")
    if dm_reset_pos == -1 or ng_apply_pos == -1 or ng_apply_pos < dm_reset_pos:
        issues.append("Stage 7 (Pass N) [CRITICAL]: apply_ng_plus_legacy() must run AFTER deployable_mechs = [] reset on New Campaign!")
    # Verify Wave 2 save persistence & Beta 1.0 backward compatibility
    for w2_save_key in [
        "war_bond_portfolio", "subcontract_orders", "leaked_knockoff_blueprints",
        "black_market_auction", "archeotech_cores_inventory", "pending_foundry_audit",
        "active_squad_formation", "post_victory_contract_mode", "active_mutators",
        "ng_plus_legacy_enabled", "counter_hegemony_bloc", "pending_sol_peace_conference",
        "combat_trauma_mode", "has_cyber_splice", "ensure_wave2_state", "ensure_wave2_faction_state"
    ]:
        if w2_save_key not in save_sys:
            issues.append(f"Stage 7 (Save/Load): Missing '{w2_save_key}' in scr_save_system.gml")

    # Stage 8: Wave 2 Cross-Module Contract Regression Checks
    # 8a. Counter-Hegemony Bloc must NOT be double-ticked per turn (once in evaluate_faction_ai_turn, not duplicated in end_turn)
    end_turn_pos = gm_create.find("end_turn = function()")
    end_turn_next = gm_create.find("apply_commander_background = function(", end_turn_pos)
    if end_turn_next == -1:
        end_turn_next = end_turn_pos + 45000
    if end_turn_pos != -1 and "evaluate_counter_hegemony_bloc()" in fm_create:
        ai_fn_pos = fm_create.find("evaluate_faction_ai_turn = function()")
        ai_fn_end = fm_create.find("evaluate_flagship_siege_assault", ai_fn_pos)
        if ai_fn_pos != -1 and ai_fn_end != -1 and "evaluate_counter_hegemony_bloc()" in fm_create[ai_fn_pos:ai_fn_end]:
            et_slice = gm_create[end_turn_pos:end_turn_next]
            if "evaluate_faction_ai_turn()" in et_slice and "evaluate_counter_hegemony_bloc()" in et_slice:
                issues.append("Stage 8 (Pass M) [BUG]: evaluate_counter_hegemony_bloc() is invoked twice per turn (in evaluate_faction_ai_turn AND obj_GameManager.end_turn), halving peace truce duration & doubling cohesion!")

    # 8b. War Bond faction_e vs faction_f consistency (War Ledger/Audience use faction_e, war_demographics uses faction_f)
    buy_wb_pos = gm_create.find("buy_war_bond = function(")
    buy_wb_end = gm_create.find("flag_bond_conflict_of_interest = function(", buy_wb_pos)
    if buy_wb_pos != -1 and buy_wb_end != -1:
        buy_wb_body = gm_create[buy_wb_pos:buy_wb_end]
        if '"faction_e"' in hq_draw and '"faction_e"' not in fm_create[fm_create.find("war_demographics ="):fm_create.find("war_demographics =") + 1200] and '"faction_e"' not in buy_wb_body:
            issues.append("Stage 8 (Pass H) [BUG]: buy_war_bond() checks war_demographics[_fid], which lacks 'faction_e' (uses 'faction_f'), causing War Bonds/Shorts for Sidereal/Tharsis in War Ledger & Audience to fail!")

    # 8c. Pass J Smuggler Intercept mission_objective_type -> mission_objective forwarding
    sd_modal_pos = hq_draw.find("FRONTLINE COUNTER-OFFENSIVE ALERT!")
    if sd_modal_pos != -1:
        sd_modal_slice = hq_draw[sd_modal_pos:sd_modal_pos + 1800]
        if "mission_objective" not in sd_modal_slice:
            issues.append("Stage 8 (Pass J) [BUG]: pending_sector_defense launch modal in obj_HQTerminal/Draw_64.gml omits mission_objective from _sd.mission_objective_type, breaking Smuggler Intercept 'ESCORT' objective!")

    # 8d. Beta 1.0 Save Load must reset Wave 2 structs when missing from old save
    load_pos = save_sys.find("function scr_load_game(")
    if load_pos != -1:
        load_slice = save_sys[load_pos:]
        for reset_sym in ["blueprint_weakness_bonuses", "subcontract_arms_race_heat", "counter_hegemony_bloc"]:
            pat_reset = re.search(rf'variable_struct_exists\([^,]+,\s*"{reset_sym}"\)[^\n]*\n\s*else\b', load_slice)
            if not pat_reset:
                issues.append(f"Stage 8 (Save/Load) [GAP]: scr_load_game() lacks 'else' reset default for '{reset_sym}' when loading a Beta 1.0 save mid-session")

    # Stage 9: Wave 3 Difficulty Preset Profile Wiring & Turn 1 -> Era 4 Boss -> NG+ Curve Invariants
    for sym in ["get_difficulty_profile", "difficulty_starter_bonus_applied", "icu_heal_bonus", "repair_cost_mult", "upkeep_mult"]:
        if sym not in gm_create:
            issues.append(f"Stage 9 (Difficulty): Missing '{sym}' in obj_GameManager/Create_0.gml")
    if "get_difficulty_profile" not in fm_create or "payout_mult" not in fm_create:
        issues.append("Stage 9 (Difficulty): obj_FactionManager/Create_0.gml missing get_difficulty_profile().payout_mult scaling")
    for sym in ["enemy_hp_mult", "enemy_armor_mult", "enemy_dmg_mult", "enemy_acc_mod", "enemy_crit_add", "base_heal_pct"]:
        if sym not in bm_create:
            issues.append(f"Stage 9 (Difficulty): Missing '{sym}' in obj_BattleManager/Create_0.gml")
    if "payout_mult" not in bm_draw or "salvage_mult" not in bm_draw:
        issues.append("Stage 9 (Difficulty): obj_BattleManager/Draw_64.gml AAR missing payout_mult / salvage_mult scaling")

    try:
        tools_dir = os.path.dirname(os.path.abspath(__file__))
        if tools_dir not in sys.path:
            sys.path.insert(0, tools_dir)
        import sim_difficulty_balance
        sim_difficulty_balance.run_simulation(verify_gml=True, verbose=False)
    except Exception as exc:
        issues.append(f"Stage 9 (Difficulty Balance Sim): {exc}")

    # Stage 10: docs/64 Unified Campaign Victory, 3-Tier Progression Horizon, Visible War-Map Feedback & Flagship Siege
    hq_create = read_rel("objects/obj_HQTerminal/Create_0.gml")
    tw_sys = read_rel("scripts/scr_territory_war_system/scr_territory_war_system.gml")

    # 10a. Unified Campaign Victory (evaluate_campaign_victory -> showing_victory_modal -> Endless Sandbox / Retire + HoF + Legacy Vault)
    for sym in ["pending_victory_modal = false;", "campaign_victory_shown = false;", "campaign_endless_mode = false;"]:
        if sym not in gm_create:
            issues.append(f"Stage 10 (Victory): obj_GameManager/Create_0.gml missing init '{sym}'")
    ecv_pos = gm_create.find("evaluate_campaign_victory = function()")
    ecv_end = gm_create.find("get_campaign_phase_status = function()", ecv_pos)
    if ecv_pos == -1 or ecv_end == -1:
        issues.append("Stage 10 (Victory): Missing evaluate_campaign_victory() or get_campaign_phase_status() in obj_GameManager/Create_0.gml")
    else:
        ecv_body = gm_create[ecv_pos:ecv_end]
        for sym in ["path: _won_path", "victory_path: _won_path", "pending_victory_modal = true;", "obj_HQTerminal.showing_victory_modal = true"]:
            if sym not in ecv_body:
                issues.append(f"Stage 10 (Victory): evaluate_campaign_victory() missing '{sym}'")
    if "obj_HQTerminal.campaign_endless_mode = true;" not in gm_create:
        issues.append("Stage 10 (Victory): resume_sandbox() missing obj_HQTerminal.campaign_endless_mode = true;")

    for sym in ["pending_victory_modal", "campaign_victory_shown", "campaign_endless_mode"]:
        if sym not in save_sys:
            issues.append(f"Stage 10 (Victory): scr_save_system.gml missing cross-room sync key '{sym}'")
    for sym in ["obj_GameManager.campaign_victory_shown", "obj_GameManager.campaign_endless_mode", "obj_GameManager.pending_victory_modal"]:
        if sym not in hq_create:
            issues.append(f"Stage 10 (Victory): obj_HQTerminal/Create_0.gml missing cross-room sync '{sym}'")

    vic_modal_pos = hq_draw.find("if (showing_victory_modal && instance_exists(obj_GameManager)")
    vic_modal_end = hq_draw.find("if (showing_retire_modal && instance_exists(obj_GameManager)", vic_modal_pos)
    if vic_modal_pos == -1 or vic_modal_end == -1:
        issues.append("Stage 10 (Victory): Missing showing_victory_modal / showing_retire_modal blocks in obj_HQTerminal/Draw_64.gml")
    else:
        vic_body = hq_draw[vic_modal_pos:vic_modal_end]
        for sym in [
            "_raw_click", "campaign_endless_mode = true", "campaign_victory_shown = true",
            "save_hall_of_fame_entry", "save_legacy_vault",
            "TOP SURVIVING SQUADRON ACES:", "IN MEMORIAM:", "BLUEPRINT LEGACY:",
            "compute_final_campaign_score",
        ]:
            if sym not in vic_body:
                issues.append(f"Stage 10 (Victory): unified showing_victory_modal missing '{sym}'")
        ret_modal_end = hq_draw.find("INTERACTIVE SITUATION BRIEFING", vic_modal_end)
        if ret_modal_end != -1 and "_raw_click" not in hq_draw[vic_modal_end:ret_modal_end]:
            issues.append("Stage 10 (Victory): showing_retire_modal missing _raw_click bypass")

    if "MODULE 2: SRW CAMPAIGN HALL OF FAME" in hq_draw:
        issues.append("Stage 10 (Victory A-023): Duplicate MODULE 2: SRW CAMPAIGN HALL OF FAME 880x560 modal must be removed")
    uni_pos = hq_draw.find("UNIFIED GRAND CAMPAIGN VICTORY ROUTING")
    uni_end = hq_draw.find("MODULE 5:", uni_pos)
    if uni_pos == -1 or uni_end == -1:
        issues.append("Stage 10 (Victory A-023): Missing UNIFIED GRAND CAMPAIGN VICTORY ROUTING block in obj_HQTerminal/Draw_64.gml")
    else:
        uni_body = hq_draw[uni_pos:uni_end]
        for sym in ["_has_grand_vic", "_has_dom_vic", "showing_victory_modal = true;", "obj_GameManager.pending_victory_modal = true;"]:
            if sym not in uni_body:
                issues.append(f"Stage 10 (Victory A-023): UNIFIED GRAND CAMPAIGN VICTORY ROUTING missing '{sym}'")
    if "obj_GameManager.campaign_victory_shown = true;" not in hq_step:
        issues.append("Stage 10 (Victory A-023): obj_HQTerminal/Step_0.gml [ESC] handler must set obj_GameManager.campaign_victory_shown = true;")

    # 10b. 3-Tier Progression Horizon & War Ledger [CAMPAIGN HORIZON] sub-view
    gps_pos = gm_create.find("get_campaign_phase_status = function()")
    if gps_pos == -1:
        issues.append("Stage 10 (Horizon): Missing get_campaign_phase_status() in obj_GameManager/Create_0.gml")
    else:
        gps_body = gm_create[gps_pos:gps_pos + 6500]
        for sym in ["MONOPOLIST", "WARLORD", "ARCHEOTECH", "CRISIS_SAVIOR", "phase_num", "phase_name", "goal_summary"]:
            if sym not in gps_body:
                issues.append(f"Stage 10 (Horizon): get_campaign_phase_status() missing '{sym}'")
    if "war_ledger_view" not in hq_create:
        issues.append("Stage 10 (Horizon): obj_HQTerminal/Create_0.gml missing war_ledger_view")
    if "[CAMPAIGN HORIZON]" not in hq_draw or 'war_ledger_view == "HORIZON"' not in hq_draw:
        issues.append("Stage 10 (Horizon): obj_HQTerminal/Draw_64.gml missing [CAMPAIGN HORIZON] War Ledger sub-view")

    # 10c. Visible War-Map Feedback Loop (mass_production_contracts & deployable_mechs in scr_territory_get_garrison_spec)
    gspec_pos = tw_sys.find("function scr_territory_get_garrison_spec(_t)")
    gspec_end = tw_sys.find("function scr_draw_tactical_counter(", gspec_pos)
    if gspec_pos == -1 or gspec_end == -1:
        issues.append("Stage 10 (War Map): Missing scr_territory_get_garrison_spec() in scripts/scr_territory_war_system/scr_territory_war_system.gml")
    else:
        gspec_body = tw_sys[gspec_pos:gspec_end]
        for sym in ["deployable_mechs", "mass_production_contracts", "ROLLOUT", "FRONTLINE", "MATURE", "replacement_name"]:
            if sym not in gspec_body:
                issues.append(f"Stage 10 (War Map): scr_territory_get_garrison_spec() missing '{sym}'")

    # Stage 11: RC2 Clean Crucible End-to-End Regressions (A-009, A-012..A-018, A-022)
    # A-009: create_event_pilot & active_event_popup affordability/material/standing/morale guards
    if "create_event_pilot = function(" not in gm_create:
        issues.append("Stage 11 (A-009): Missing create_event_pilot() in obj_GameManager/Create_0.gml")
    ev_pos = hq_draw.find("DYNAMIC NARRATIVE EVENT POPUP MODAL")
    if ev_pos == -1:
        issues.append("Stage 11 (A-009): Missing DYNAMIC NARRATIVE EVENT POPUP MODAL block in obj_HQTerminal/Draw_64.gml")
    else:
        ev_slice = hq_draw[ev_pos:ev_pos + 5500]
        for sym in ["req_material", "req_amount", "obj_GameManager.funds >= abs(_choice.credits_delta)", "create_event_pilot", "morale_delta", "standing_syndicate"]:
            if sym not in ev_slice:
                issues.append(f"Stage 11 (A-009): active_event_popup missing '{sym}'")

    # A-012: galactic_intel_wire JSON + load_narrative_events + alerts_feed ingestion
    if "galactic_intel_wire" not in gm_create or "galactic_intel_wire" not in hq_create:
        issues.append("Stage 11 (A-012): Missing galactic_intel_wire ingestion across GameManager / HQTerminal")

    # A-013: Modal blocking + save/load persistence & reset for transient modals
    for sym in ["_evt_modal_open", "_poach_modal_open", "_ult_modal_open", "show_turn_briefing_modal", "active_tutorial_modal"]:
        if sym not in hq_step:
            issues.append(f"Stage 11 (A-013): Missing _hq_modal_blocked guard '{sym}' in HQTerminal/Step_0.gml")
    mb_m = re.search(r'var\s+_modal_blocking\s*=\s*\((.*?)\);', hq_draw, re.DOTALL)
    if not mb_m:
        issues.append("Stage 11 (A-013): Missing _modal_blocking in obj_HQTerminal/Draw_64.gml")
    else:
        for sym in ["active_event_popup", "pending_poaching_offer", "pending_ultimatum", "show_turn_briefing_modal", "active_tutorial_modal"]:
            if sym not in mb_m.group(1):
                issues.append(f"Stage 11 (A-013): _modal_blocking missing '{sym}' in HQTerminal/Draw_64.gml")
    for sym in ["story_episodes_seen", "pending_ultimatum", "pending_poaching_offer", "pending_sector_defense", "pending_raid", "active_event_popup"]:
        if sym not in save_sys:
            issues.append(f"Stage 11 (A-013): Missing transient modal/episode save/load key '{sym}' in scr_save_system.gml")

    # A-014: reset_campaign_state() on GameManager & FactionManager, wired into HQ New Campaign
    if "reset_campaign_state = function()" not in gm_create or "reset_campaign_state = function()" not in fm_create:
        issues.append("Stage 11 (A-014): Missing reset_campaign_state() on GameManager or FactionManager")
    if "obj_GameManager.reset_campaign_state()" not in hq_draw:
        issues.append("Stage 11 (A-014): obj_HQTerminal/Draw_64.gml New Campaign flow must invoke reset_campaign_state()")

    # A-015..A-018: PMC_MANUAL tabs, decoupled crucible_furnace_mode, Stage 4 GUI charge, HQ [S]/[C] active_tab == 3
    man_pos = hq_draw.find("PMC_MANUAL")
    if man_pos == -1:
        issues.append("Stage 11 (A-015): Missing PMC_MANUAL section in obj_HQTerminal/Draw_64.gml")
    else:
        man_slice = hq_draw[man_pos:man_pos + 4500]
        for lbl in ["[1] WAR MAP", "[2] HANGAR", "[3] R&D FORGE", "[4] CONTRACTS", "[5] FLAGSHIP", "[6] PILOTS", "NEXT DAY >"]:
            if lbl not in man_slice:
                issues.append(f"Stage 11 (A-015): PMC_MANUAL missing accurate label '{lbl}'")
    if 'crucible_furnace_mode = "ARC_SMELT"' not in hq_create or "crucible_furnace_mode" not in hq_draw:
        issues.append("Stage 11 (A-016): crucible_furnace_mode decoupling missing across HQTerminal Create_0 / Draw_64")
    if "device_mouse_x_to_gui" not in hq_step or "build_mg_react_charging = true;" not in hq_step:
        issues.append("Stage 11 (A-017): Stage 4 reactor charge GUI click capture missing in obj_HQTerminal/Step_0.gml")
    if "active_tab == 3" not in hq_step:
        issues.append("Stage 11 (A-018): HQTerminal/Step_0.gml [S]/[C] sortie hotkey must be restricted to active_tab == 3")

    # A-022 / A-121: skip_tutorial(_grant_starter) full schema + sync_sortie_ids(), [4] CONTRACTS in _core_decks, Title unmute CTA
    skip_pos = gm_create.find("skip_tutorial = function(")
    if skip_pos == -1 or "sync_sortie_ids()" not in gm_create[skip_pos:skip_pos + 2600]:
        issues.append("Stage 11 (A-022): skip_tutorial() must populate full starter mech schema and call sync_sortie_ids()")
    if '"[4] CONTRACTS"' not in hq_draw or "show_advanced_ops ? 74 : 102" not in hq_draw:
        issues.append("Stage 11 (A-022): _core_decks must expose [4] CONTRACTS with _d_w = show_advanced_ops ? 74 : 102")
    if "AUDIO MUTED" not in hq_draw:
        issues.append("Stage 11 (A-022): Title Screen missing explicit unmute CTA when scr_audio_is_muted()")

    return issues


def main():
    yyp_path = os.path.join(ROOT, "MechMakerConcept.yyp")
    sprites, sounds, rooms, scripts, objects = load_yyp_resources(yyp_path)
    gml_files = sorted(
        glob.glob(os.path.join(ROOT, "objects", "**", "*.gml"), recursive=True)
        + glob.glob(os.path.join(ROOT, "scripts", "**", "*.gml"), recursive=True)
    )

    print(f"Loaded .yyp: {len(sprites)} sprites, {len(sounds)} sounds, {len(rooms)} rooms, {len(scripts)} scripts, {len(objects)} objects")
    print(f"Scanning {len(gml_files)} .gml files...\n")

    all_sections = [
        ("1. GML Delimiter Balance", check_delimiters(gml_files)),
        ("2. Missing .yyp Resource References (spr_*/snd_*/rm_*)", check_resource_references(gml_files, sprites, sounds, rooms)),
        ("3. Data Structure (ds_*/surface) Leak Check", check_ds_leaks(gml_files)),
        ("4. Local Variable Used-Before-Declaration", check_local_vars_before_decl(gml_files)),
        ("5. End-to-End Main Gameplay Loop Contracts", check_gameplay_loop_contracts()),
    ]

    total_issues = 0
    for title, issues in all_sections:
        print(f"=== {title} ({len(issues)} issue(s)) ===")
        for iss in issues:
            print(f"  - {iss}")
        total_issues += len(issues)
        print()

    print(f"TOTAL ISSUES DETECTED: {total_issues}")
    return 1 if total_issues > 0 else 0


if __name__ == "__main__":
    sys.exit(main())
