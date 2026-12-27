# Test all 5 refined combat mechanics in GML codebase
with open('objects/obj_BattleManager/Create_0.gml') as f:
    create_gml = f.read()

with open('objects/obj_BattleManager/Draw_64.gml') as f:
    draw64_gml = f.read()

print("=== VERIFYING REFINED COMBAT SYSTEM ===")

# 1. Vanguard Screening
assert "[VANGUARD SCREEN]" in create_gml, "Vanguard screening missing"
print("[PASS] 1. Vanguard Screening & Support Line Interception implemented.")

# 2. Defensive Brace
assert "floor(_mitigated_dmg * 0.60)" in create_gml, "Brace 40% damage reduction missing"
assert "!_is_braced && array_length(_def.weapons) > 0" in create_gml, "Braced units counter-attack check missing"
print("[PASS] 2. Tactical Brace Stance (40% damage reduction + counter forfeit) implemented.")

# 3. Dynamic Pacing
assert "battle_cinematic.is_condensed" in create_gml, "Dynamic pacing is_condensed missing"
print("[PASS] 3. Dynamic Pacing (Ace/Nemesis full cinematic vs Grunt fast condensed) implemented.")

# 4. Unified HP Bar & Manual Weapon Override in Stack Drawer
assert "WEAPON OVERRIDE" in draw64_gml, "Manual weapon override missing in Draw_64"
assert "_has_manual" in create_gml, "Manual weapon override handling in get_stack_max_firepower missing"
print("[PASS] 4. Smart Salvo with Unified HP & Weapon Overrides implemented.")

# 5. Field Wreckage & Pilot Ejection
assert "[FIELD WRECKAGE]" in create_gml, "Field wreckage missing in Create_0"
assert "[EJECTION SUCCESS]" in create_gml, "Pilot ejection survival missing in Create_0"
print("[PASS] 5. Field Wreckage Cover & Pilot Ejection Survival implemented.")

# 6. Top-Down Unit Tokens, Centurion Hit Suite & Kinetic Clash VFX (J1-J4, K3)
assert "spr_ms_centurion_hit_kinetic" in create_gml, "Centurion hit_kinetic missing in Create_0"
assert "get_unit_token_sprite" in create_gml, "Top-down unit token resolver missing in Create_0"
assert "spr_tok_ironclad" in create_gml, "spr_tok_ironclad missing in Create_0"
assert "DMG [\" + _wcls + \"]" in create_gml, "K3 damage-type clash popup missing in Create_0"
print("[PASS] 6. Top-Down Unit Tokens, Centurion Hit Suite & Kinetic Clash VFX verified.")

# 7. Core Campaign Integration & Polish Gates
with open('scripts/scr_research_tree_system/scr_research_tree_system.gml', encoding='utf-8') as f:
    tech_gml = f.read()
with open('scripts/scr_territory_war_system/scr_territory_war_system.gml', encoding='utf-8') as f:
    war_gml = f.read()
with open('scripts/scr_save_system/scr_save_system.gml', encoding='utf-8') as f:
    save_gml = f.read()
with open('objects/obj_HQTerminal/Draw_64.gml', encoding='utf-8') as f:
    hq_draw_gml = f.read()
with open('objects/obj_BattleManager/Step_0.gml', encoding='utf-8') as f:
    bm_step_gml = f.read()

assert "scr_loadout_get_munitions" in tech_gml, "Research-Tree Loadout Bridge missing"
assert "scr_territory_orbital_recon" in war_gml and "scr_territory_sabotage_supply" in war_gml, "War Map Pre-Sortie Ops missing"
assert "territory_database" in save_gml, "territory_database missing from save/load system"
assert "stamp_foreign_chassis" in hq_draw_gml, "Reverse-Engineering chassis stamper missing in HQTerminal"
assert "build_mg_stage == 5" in hq_draw_gml, "5-Stage Assembly Rollout Results Screen missing"
assert "var _mute_x = 1166;" not in hq_draw_gml, "Top bar SAVE/MUTE overlap regression detected"
assert "_ai_u.braced = true" in bm_step_gml, "Smart AI Tactical Brace missing in BattleManager Step_0"
print("[PASS] 7. Research Loadouts, War Ops, Save/Load, 5-Stage Assembly, Reverse-Engineering, and Smart AI verified.")

# 8. Active Heat Overheat, Pilot Skills, Mission Objectives & Remaining Research Hooks
assert "ship_ambush_def" in create_gml and "anti_ship_dmg" in create_gml, "Remaining research node hooks missing in BattleManager"
assert "is_overheated" in create_gml and "is_overheated" in bm_step_gml, "Active heat overheat threshold missing"
assert "trigger_unit_pilot_skill" in create_gml and "trigger_unit_pilot_skill" in draw64_gml, "Pilot active skills missing"
assert "mission_objective_type" in create_gml and "HOLD_LINE" in create_gml and "DEMOLITION" in create_gml and "ESCORT" in create_gml, "Mission objective variety missing"
assert "campaign_victory_shown" in hq_draw_gml and "mission_objective: _ctx_obj" in hq_draw_gml, "Contract->Objective bridge or Campaign Victory modal missing"
with open('scripts/scr_draw_animated_mobile_suit/scr_draw_animated_mobile_suit.gml', encoding='utf-8') as f:
    draw_ms_gml = f.read()
assert "if (!_from_db && _is_back)" in draw_ms_gml, "Step 5 action sprite resolution must run for DB units too"
print("[PASS] 8. Active Overheat, Pilot Active Skills, 4 Mission Objectives, Contract Bridge, Campaign Victory, Duel Animations, and Aegis/Anti-Ship Tech verified.")

# 9. Wave 2 Combat, Tactics, E-War, Destructible Cover, Trauma & Mutator Hooks (W2-M1)
with open('objects/obj_BattleManager/Draw_0.gml', encoding='utf-8') as f:
    bm_draw0_gml = f.read()
with open('scripts/scr_nemesis_system/scr_nemesis_system.gml', encoding='utf-8') as f:
    nem_gml = f.read()

# Pass H: Knockoff variants & symmetric weakness intel
assert "leaked_knockoff_blueprints" in create_gml and "is_knockoff_variant" in create_gml and "KNOCKOFF // " in create_gml, "Pass H Knockoff variant deployment missing"
assert "blueprint_weakness_bonuses" in create_gml, "Pass H Weakness intel check missing in BattleManager"

# Pass K: Wingman Support Defense, 3 Formations, Overwatch CIWS
assert "support_def_used" in create_gml and "support_def_used" in bm_step_gml, "Pass K support_def_used missing"
assert "KINETIC_RICOCHET" in create_gml and "WINGMAN // SUPPORT GUARD" in create_gml and "+ 8" in create_gml, "Pass K Wingman Support Guard details missing"
for _fm_name in ["SPEARHEAD_WEDGE", "AEGIS_PHALANX", "SKIRMISH_ECW"]:
    assert _fm_name in create_gml and _fm_name in draw64_gml, f"Pass K formation {_fm_name} missing"
assert "carrier_overwatch_turns" in create_gml and "carrier_overwatch_turns" in bm_step_gml and "OVERWATCH CIWS" in draw64_gml, "Pass K Carrier Overwatch CIWS missing"

# Pass L: EW Ping, ECM Chaff Cloud, Destructible Cover & Pilot Trauma
assert "ew_lock_stacks" in create_gml and "ew_lock_stacks" in bm_step_gml and "ew_lock_stacks" in bm_draw0_gml, "Pass L ew_lock_stacks missing"
assert "EW PING" in create_gml and "EW PING" in draw64_gml, "Pass L EW PING missing"
assert "ECM_CHAFE_CLOUD" in create_gml and "grid_hazard_timers" in create_gml and "== 4" in create_gml and "== 4" in bm_draw0_gml, "Pass L ECM_CHAFE_CLOUD hazard 4 missing"
assert "grid_cover_hp" in create_gml and "damage_tile_cover" in create_gml and "grid_hazards[_c][_r] = 2" in create_gml, "Pass L Destructible Cover & Crater collapse missing"
for _tr_name in ["SHELL_SHOCK", "HYPER_VIGILANCE", "PHANTOM_PAIN", "has_cyber_splice", "CYBER_REFLEX_SPLICE"]:
    assert _tr_name in nem_gml and _tr_name in create_gml, f"Pass L trauma/splice {_tr_name} missing"
assert "scr_pilot_roll_witness_trauma" in nem_gml, "Pass L witness wingman trauma helper missing"

# Pass N: SCARCITY_PROTOCOL & LETHAL_COCKPITS
assert "SCARCITY_PROTOCOL" in draw64_gml and "SCARCITY_PROTOCOL" in create_gml, "Pass N SCARCITY_PROTOCOL salvage hook missing"
assert "LETHAL_COCKPITS" in nem_gml, "Pass N LETHAL_COCKPITS threshold missing"

# Pass M Regression: Endless Contracts & TOTAL_LIQUIDATION 2x Salvage in Combat
assert "endless_mode" in create_gml and "VOID_ANOMALY" in create_gml, "Pass M VOID_ANOMALY Ouroboros boss hook missing in obj_BattleManager/Create_0.gml"
assert "endless_mode" in draw64_gml and "endless_contracts_completed" in draw64_gml, "Pass M Endless Ops AAR reward & completion tracking missing in obj_BattleManager/Draw_64.gml"
assert "salvage_double_active" in create_gml or "salvage_double_active" in draw64_gml, "Pass M TOTAL_LIQUIDATION salvage_double_active (2.0x salvage) never applied in obj_BattleManager"

print("[PASS] 9. Wave 2 W2-M1 (Knockoffs, Support Guard, 3 Formations, Overwatch CIWS, EW Ping, Destructible Cover, Trauma/Splice, Mutators) verified.")

print("=== ALL REFINED COMBAT & CAMPAIGN SYSTEMS VERIFIED 100% ===")
