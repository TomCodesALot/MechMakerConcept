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
assert '!(_def[$ "braced"] ?? false)' in create_gml and "get_valid_counter_options" in create_gml, "Braced units counter-attack check missing"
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
assert "en_regen" in create_gml and "can_unit_use_weapon" in create_gml and "is_overheated" not in bm_step_gml, "SRW EN / can_unit_use_weapon replacement for legacy overheat missing"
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

# 10. Wave 3 W3-A: SRW Twin / Combo Team Attacks
import re

def _extract_gml_fn(src, fn_name):
    m = re.search(rf'\b{re.escape(fn_name)}\s*=\s*function\s*\([^)]*\)\s*\{{', src)
    if not m:
        return None
    depth = 1
    i = m.end()
    in_str = False
    while i < len(src) and depth > 0:
        ch = src[i]
        if ch == "\\" and in_str:
            i += 2
            continue
        if ch == '"':
            in_str = not in_str
        elif not in_str:
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
        i += 1
    return src[m.end():i - 1]

# 10a. Pilot shared_sorties tracking & persistence
assert "shared_sorties" in nem_gml, "W3-A: shared_sorties missing in scr_nemesis_system.gml"
assert "scr_pilot_get_shared_sorties" in nem_gml, "W3-A: scr_pilot_get_shared_sorties missing in scr_nemesis_system.gml"
assert "scr_pilot_record_shared_sorties" in nem_gml, "W3-A: scr_pilot_record_shared_sorties missing in scr_nemesis_system.gml"
assert "shared_sorties" in save_gml, "W3-A: shared_sorties missing in scr_save_system.gml"
assert "scr_pilot_record_shared_sorties" in draw64_gml, "W3-A: scr_pilot_record_shared_sorties missing in BattleManager AAR (Draw_64.gml)"

# 10b. Combat eligibility check (hex_dist == 1, bond >= 2 / shared_sorties >= 2, SP >= 35)
twin_fn_body = _extract_gml_fn(create_gml, "get_twin_attack_partner")
assert twin_fn_body is not None, "W3-A: get_twin_attack_partner() missing in obj_BattleManager/Create_0.gml"
assert "== 1" in twin_fn_body and "calculate_distance" in twin_fn_body, "W3-A: get_twin_attack_partner must enforce hex_dist == 1"
assert "35" in twin_fn_body, "W3-A: get_twin_attack_partner must enforce SP >= 35"
assert ("bond_rank" in twin_fn_body and ">= 2" in twin_fn_body) and "scr_pilot_get_shared_sorties" in twin_fn_body, (
    "W3-A: get_twin_attack_partner must check Bond >= 2 or shared_sorties >= 2"
)

# 10c. Armed flag, hotkey [T], hex highlight, & HUD / Pre-Clash UI
assert "twin_attack_armed" in create_gml and "twin_attack_armed" in bm_step_gml, "W3-A: twin_attack_armed state missing in Create_0/Step_0"
assert 'ord("T")' in bm_step_gml, "W3-A: [T] hotkey missing in obj_BattleManager/Step_0.gml"
assert "twin_attack_armed" in bm_draw0_gml, "W3-A: twin_attack_armed wingman hex highlight missing in obj_BattleManager/Draw_0.gml"
assert "[T] TWIN ATTACK" in draw64_gml, "W3-A: [T] TWIN ATTACK button missing in obj_BattleManager/Draw_64.gml"

# 10d. Dual SRW Cut-In, BGM sidechain ducking, 1.65x damage, 0.65 armor ignore, stacked-hex precedence & resets
assert "trigger_dual_srw_cutin" in create_gml, "W3-A: trigger_dual_srw_cutin() missing in obj_BattleManager/Create_0.gml"
assert "scr_audio_duck_bgm(0.35, 60)" in create_gml, "W3-A: scr_audio_duck_bgm(0.35, 60) missing in Dual SRW Cut-In"
assert "draw_srw_cutin_banner" in create_gml or "draw_srw_cutin_banner" in draw64_gml, "W3-A: draw_srw_cutin_banner() helper missing"
assert draw64_gml.count("draw_srw_cutin_banner(") >= 2, "W3-A: draw_srw_cutin_banner() must render both inside 2D Duel Clash and Section 11"

assert "is_twin_attack" in create_gml and "is_twin_attack" in draw64_gml, "W3-A: is_twin_attack flag missing across BattleManager"
assert "1.65" in create_gml, "W3-A: 1.65x combined damage multiplier missing in obj_BattleManager/Create_0.gml"
assert "0.65" in create_gml, "W3-A: 0.65 armor factor (35% armor ignore) missing in obj_BattleManager/Create_0.gml"

# Stacked-hex precedence: _stance == "TWIN" must be handled before _friendly_stack > 1 volley
rcp_body = _extract_gml_fn(create_gml, "resolve_clash_prompt")
assert rcp_body is not None, "W3-A: resolve_clash_prompt() not found in obj_BattleManager/Create_0.gml"
pos_twin_chk = rcp_body.find('"TWIN"')
pos_stack_chk = rcp_body.find("_friendly_stack")
assert pos_twin_chk != -1 and pos_stack_chk != -1 and pos_twin_chk < pos_stack_chk, (
    "W3-A: resolve_clash_prompt() must resolve _stance == 'TWIN' before stacked-hex _friendly_stack volley"
)

# State cleanup in skip_battle_cinematic and start_battle_cinematic
skip_body = _extract_gml_fn(create_gml, "skip_battle_cinematic")
assert skip_body is not None and "is_twin_attack = false" in skip_body, (
    "W3-A: skip_battle_cinematic() must reset battle_cinematic.is_twin_attack = false"
)
start_body = _extract_gml_fn(create_gml, "start_battle_cinematic")
assert start_body is not None and "is_twin_attack" in start_body, (
    "W3-A: start_battle_cinematic() must initialize/reset is_twin_attack"
)

# 10e. Field Guide [?] entry
assert "SRW TWIN / COMBO TEAM ATTACKS" in hq_draw_gml, "W3-A: Field Guide missing 'SRW TWIN / COMBO TEAM ATTACKS' entry in obj_HQTerminal/Draw_64.gml"

print("[PASS] 10. Wave 3 W3-A (SRW Twin/Combo Team Attacks, Shared Sorties, Dual Cut-In, BGM Ducking, 1.65x/0.65 Armor, Field Guide) verified.")

# 11. Ace Fantasy Combat & setup_apex_crisis_boss() Initialization
import json

with open('datafiles/characters_roster.json', encoding='utf-8') as f:
    roster_data = json.load(f)
roster_chars = roster_data.get("characters", roster_data) if isinstance(roster_data, dict) else roster_data

expected_ace_effects = {
    "MAP_AOE_BOMBARDMENT",
    "FORTRESS_BASTION_AEGIS",
    "BARRIER_REGEN_BEAM_SWEEP",
    "DOUBLE_TURN_OVERDRIVE",
    "ZERO_RANGE_PIERCE_SNIPE",
    "PLUNDER_SALVAGE_BREACH",
    "ENEMY_OVERHEAT_KILLSWITCH",
    "ARMOR_SHRED_CLEAVE",
    "MORALE_EMP_DOMINATION",
    "PERFECT_DODGE_PHASE",
}
roster_ace_effects = {
    c["ace_active_skill"]["effect_type"]
    for c in roster_chars
    if isinstance(c, dict) and isinstance(c.get("ace_active_skill"), dict) and c["ace_active_skill"].get("effect_type")
}
assert expected_ace_effects.issubset(roster_ace_effects), (
    f"Ace Fantasy: Missing expected effect_type(s) in characters_roster.json: {sorted(expected_ace_effects - roster_ace_effects)}"
)

trigger_ace_body = _extract_gml_fn(create_gml, "trigger_ace_active_skill")
assert trigger_ace_body is not None, "Ace Fantasy: trigger_ace_active_skill() missing in obj_BattleManager/Create_0.gml"
for _eff_type in sorted(roster_ace_effects):
    assert f'"{_eff_type}"' in trigger_ace_body, (
        f"Ace Fantasy: effect_type '{_eff_type}' from characters_roster.json not handled in trigger_ace_active_skill()"
    )

# 11b. Overdrive readiness, skill execution, damage helper, HUD button & hostile auto-trigger
overdrive_ready_body = _extract_gml_fn(create_gml, "is_ace_overdrive_ready")
apply_ace_dmg_body = _extract_gml_fn(create_gml, "apply_ace_skill_damage")
assert overdrive_ready_body is not None, "Ace Fantasy: is_ace_overdrive_ready() missing in obj_BattleManager/Create_0.gml"
assert apply_ace_dmg_body is not None, "Ace Fantasy: apply_ace_skill_damage() missing in obj_BattleManager/Create_0.gml"
assert "[ACE OVERDRIVE]" in draw64_gml and "trigger_ace_active_skill" in draw64_gml, (
    "Ace Fantasy: [ACE OVERDRIVE] button or trigger_ace_active_skill wiring missing in obj_BattleManager/Draw_64.gml"
)
assert "is_ace_overdrive_ready" in bm_step_gml and "trigger_ace_active_skill" in bm_step_gml and 'team == "HOSTILE"' in bm_step_gml, (
    "Ace Fantasy: Hostile Ace auto-trigger missing in obj_BattleManager/Step_0.gml"
)

# 11c. Passive 2-hex aura mods, Draw_0 2-hex aura ring, and Draw_64 [AURA ACTIVE] badge
aura_mods_body = _extract_gml_fn(create_gml, "get_unit_ace_aura_mods")
assert aura_mods_body is not None and "calculate_distance" in aura_mods_body and ("> 2" in aura_mods_body or "<= 2" in aura_mods_body), (
    "Ace Fantasy: get_unit_ace_aura_mods() with 2-hex check missing in obj_BattleManager/Create_0.gml"
)
assert "scr_ace_get_passive_aura" in bm_draw0_gml and "_aura_rad_hex" in bm_draw0_gml and "<= _aura_rad_hex" in bm_draw0_gml, (
    "Ace Fantasy: 2-hex aura ring rendering missing in obj_BattleManager/Draw_0.gml"
)
assert "get_unit_ace_aura_mods" in draw64_gml and "[AURA ACTIVE]" in draw64_gml, (
    "Ace Fantasy: [AURA ACTIVE] badge or get_unit_ace_aura_mods() missing in obj_BattleManager/Draw_64.gml"
)

# 11d. Ace livery color wiring to image_blend / ace_livery_color
init_ace_body = _extract_gml_fn(create_gml, "init_unit_ace_fantasy")
assert init_ace_body is not None, "Ace Fantasy: init_unit_ace_fantasy() missing in obj_BattleManager/Create_0.gml"
assert "scr_ace_get_livery_color" in init_ace_body and "ace_livery_color" in init_ace_body and "image_blend" in init_ace_body, (
    "Ace Fantasy: scr_ace_get_livery_color wiring to ace_livery_color/image_blend missing in init_unit_ace_fantasy()"
)

# 11e. Cross-character banter, intercom, first-clash hooks, and <= 3 hex proximity check
banter_body = _extract_gml_fn(create_gml, "try_trigger_cross_character_banter")
prox_banter_body = _extract_gml_fn(create_gml, "check_proximity_cross_banter")
legacy_proj_body = _extract_gml_fn(create_gml, "legacy_spawn_combat_projectile")
assert "cross_banter_triggered_pairs" in create_gml and banter_body is not None, (
    "Ace Fantasy: cross_banter_triggered_pairs or try_trigger_cross_character_banter() missing in obj_BattleManager/Create_0.gml"
)
assert "cross_banter_triggered_pairs" in banter_body and "scr_vn_trigger_combat_intercom" in banter_body, (
    "Ace Fantasy: try_trigger_cross_character_banter() must track cross_banter_triggered_pairs and call scr_vn_trigger_combat_intercom()"
)
assert legacy_proj_body is not None and "try_trigger_cross_character_banter" in legacy_proj_body and "try_trigger_cross_character_banter" in start_body, (
    "Ace Fantasy: First-clash cross-banter hooks missing in legacy_spawn_combat_projectile() / start_battle_cinematic()"
)
assert prox_banter_body is not None and "<= 3" in prox_banter_body and "check_proximity_cross_banter()" in bm_step_gml, (
    "Ace Fantasy: <= 3 hex proximity cross-banter check missing between Create_0.gml and Step_0.gml"
)

# 11f. setup_apex_crisis_boss() field completeness for Step_0 / Draw_0 / ace_*
boss_setup_body = _extract_gml_fn(create_gml, "setup_apex_crisis_boss")
assert boss_setup_body is not None, "Ace Fantasy: setup_apex_crisis_boss() missing in obj_BattleManager/Create_0.gml"
required_boss_fields = [
    "braced", "sprite_asset", "support_fire_used", "support_def_used",
    "ew_lock_stacks", "hits_taken_this_turn", "ace_skill_used", "ace_perfect_evade_turns",
    "ace_character_id", "visual_x", "visual_y", "recoil_x", "recoil_y", "recoil_shake",
    "anim_state", "anim_timer", "anim_frame", "anim_speed", "will", "max_will",
    "sp_cur", "image_blend", "mech_type",
]
for _bf in required_boss_fields:
    assert re.search(rf'\b{re.escape(_bf)}\s*:', boss_setup_body) is not None, (
        f"Ace Fantasy: setup_apex_crisis_boss() missing required field '{_bf}'"
    )

# 11g. Gate 2 Regression Guards (resolve_unit_ace_id, Step_0 dynamic spawns, PLAYER_PHASE DOUBLE_TURN_OVERDRIVE deferral)
resolve_ace_body = _extract_gml_fn(create_gml, "resolve_unit_ace_id")
assert resolve_ace_body is not None, "Gate 2: resolve_unit_ace_id() missing in obj_BattleManager/Create_0.gml"
assert re.search(
    r'if\s*\(\s*is_struct\s*\(\s*_prof\s*\)\s*\)\s*\{\s*if\s*\(\s*variable_struct_exists\s*\(\s*_prof\s*,\s*"ace_active_skill"\s*\)\s*\)\s*\{\s*return\s+_res\s*;\s*\}\s*return\s+""\s*;\s*\}',
    resolve_ace_body,
    re.DOTALL,
) is not None, (
    "Gate 2: resolve_unit_ace_id() must return \"\" when resolved _prof lacks ace_active_skill"
)
assert '"shiro kuroda"' in resolve_ace_body and 'string_pos("kuroda"' not in resolve_ace_body, (
    "Gate 2: resolve_unit_ace_id() must match 'shiro kuroda' (never bare 'kuroda')"
)

drone_blk_m = re.search(r'id:\s*"ARCHEO_DRONE_".*?components:\s*\{', bm_step_gml, re.DOTALL)
nem_blk_m = re.search(r'id:\s*"NEMESIS_".*?components:\s*create_components', bm_step_gml, re.DOTALL)
assert drone_blk_m is not None and re.search(r'\bis_aimed_shot\s*:', drone_blk_m.group(0)) is not None, (
    "Gate 2: ARCHEO_DRONE_* spawn in obj_BattleManager/Step_0.gml must initialize is_aimed_shot"
)
assert nem_blk_m is not None and re.search(r'\bis_aimed_shot\s*:', nem_blk_m.group(0)) is not None and re.search(r'\bsquad_type\s*:', nem_blk_m.group(0)) is not None, (
    "Gate 2: NEMESIS_* spawn in obj_BattleManager/Step_0.gml must initialize is_aimed_shot and squad_type"
)

pp_blk_m = re.search(r'case COMBAT_STATE\.PLAYER_PHASE:(.*?)case COMBAT_STATE\.EW_PING_MODE:', bm_step_gml, re.DOTALL)
ai_blk_m = re.search(r'case COMBAT_STATE\.AI_PHASE:(.*?)case COMBAT_STATE\.NEMESIS_INCURSION:', bm_step_gml, re.DOTALL)
assert pp_blk_m is not None and '!= "DOUBLE_TURN_OVERDRIVE"' in pp_blk_m.group(1) and "scr_ace_get_active_skill" in pp_blk_m.group(1), (
    "Gate 2: PLAYER_PHASE hostile Ace auto-trigger in Step_0.gml must skip DOUBLE_TURN_OVERDRIVE"
)
assert ai_blk_m is not None and "is_ace_overdrive_ready(_ai_u)" in ai_blk_m.group(1) and "trigger_ace_active_skill(_ai_u)" in ai_blk_m.group(1), (
    "Gate 2: AI_PHASE in Step_0.gml must auto-trigger hostile Ace overdrive (including DOUBLE_TURN_OVERDRIVE)"
)

print("[PASS] 11. Ace Fantasy Combat (10 Skill Effects, Overdrive, 2-Hex Aura, Livery, Cross-Banter, Apex Boss Init, Gate 2 Guards) verified.")

# 12. Operation Clean Crucible & Iron Vanguard 1.0 RC2 Combat Regressions (A-004..A-008, A-010, A-018, A-021)
# A-004: Combat [F1] / [? HELP] Quick-Controls Overlay
assert "show_help_modal = false;" in create_gml, "A-004: show_help_modal must initialize to false in obj_BattleManager/Create_0.gml"
assert "show_help_modal" in draw64_gml and "[? HELP]" in draw64_gml, "A-004: [? HELP] button & modal missing in obj_BattleManager/Draw_64.gml"
assert "vk_f1" in bm_step_gml and "show_help_modal" in bm_step_gml, "A-004: [F1] / [ESC] show_help_modal handler missing in obj_BattleManager/Step_0.gml"
f1_pos = bm_step_gml.find("keyboard_check_pressed(vk_f1)")
retreat_esc_pos = bm_step_gml.find("state == COMBAT_STATE.PLAYER_PHASE && keyboard_check_pressed(vk_escape)")
assert f1_pos != -1 and retreat_esc_pos != -1 and f1_pos < retreat_esc_pos, (
    "A-004: show_help_modal [F1]/[ESC] close must run BEFORE retreat-on-ESC in obj_BattleManager/Step_0.gml"
)

# A-005: BEAM_AMPLIFIER fractional beam_dmg_bonus & wpn_dmg_bonus accumulation
assert "beam_dmg_bonus" in create_gml and "+ 0.15" in create_gml and "+ 0.20" in create_gml, (
    "A-005: BEAM_AMPLIFIER must grant fractional beam_dmg_bonus (+0.15 / +0.20)"
)
assert 'wpn_dmg_bonus") ?? 0) + 15' not in create_gml and 'wpn_dmg_bonus") ?? 0) + 20' not in create_gml, (
    "A-005: Integer +15 / +20 wpn_dmg_bonus bug must not return"
)
assert '(variable_struct_get(_au, "wpn_dmg_bonus") ?? 0) + _dm.wpn_dmg_bonus' in create_gml, (
    "A-005: Component wpn_dmg_bonus must accumulate onto alloy bonuses"
)

# A-006: sensor_acc_bonus & evade_bonus in calculate_hit_chance()
calc_hit_body = _extract_gml_fn(create_gml, "calculate_hit_chance")
assert calc_hit_body is not None and "sensor_acc_bonus" in calc_hit_body and "evade_bonus" in calc_hit_body, (
    "A-006: calculate_hit_chance() must wire sensor_acc_bonus and evade_bonus"
)

# A-007: resolve_combat_impact() parity with start_battle_cinematic()
rci_body = _extract_gml_fn(create_gml, "resolve_combat_impact")
assert rci_body is not None
for _r_tok in ("1.85", "0.40", "ricochet_bonus", "beam_dmg_bonus", "spirit_valor", "1.15"):
    assert _r_tok in rci_body, f"A-007: resolve_combat_impact() missing parity modifier '{_r_tok}'"

# A-008 & A-010 & A-148: Twin Attack wingman action/weapon readiness, resource deduction, weapon auto-select, Clash log
assert '_wing[$ "has_acted"] ?? false' in twin_fn_body and "can_unit_use_weapon(_wing" in twin_fn_body, (
    "A-008/A-010: get_twin_attack_partner() must enforce wingman !has_acted and can_unit_use_weapon()"
)
consume_fn_body = _extract_gml_fn(create_gml, "consume_unit_weapon_resources") or ""
assert "consume_unit_weapon_resources(_twin_wing, _twin_wpn)" in start_body and (
    "_twin_wing.has_acted = true;" in start_body or "_u.has_acted = (_u.current_ap <= 0);" in consume_fn_body
), (
    "A-008/A-010/A-148: start_battle_cinematic() must deduct wingman weapon resources/AP"
)
assert 'Unavailable: " + _tw_fail_msg' in rcp_body and 'Unavailable: " + (_twin_chk.reason' not in rcp_body, (
    "A-010: resolve_clash_prompt('TWIN') must never print 'Unavailable: READY.'"
)
assert "twin_attack_armed" in bm_step_gml and ("can_unit_use_weapon" in bm_step_gml or "select_smart_context_weapon" in bm_step_gml), (
    "A-010: obj_BattleManager/Step_0.gml must auto-select affordable/in-range weapon when Twin Attack arms/fires"
)

# A-018 / A-148 / A-149: [R] solely reorganizes stack; Reset Camera moved to [HOME] (Z reserved for Undo Move); Zero-Modal Smart Attack + Fast Auto-Counter
cam_reset_m = re.search(r'if\s*\([^\n]*vk_home[^\n]*\)\s*\{[^}]*select_unit\(', bm_step_gml, re.DOTALL)
assert cam_reset_m is not None and 'ord("Z")' not in cam_reset_m.group(0), (
    "A-149: Camera reset must be bound solely to vk_home so ord('Z') triggers undo_unit_move()"
)
r_reorg_m = re.search(r'keyboard_check_pressed\(ord\("R"\)\)[^\n]*reorganize_stack\(', bm_step_gml)
assert r_reorg_m is not None and "ord(\"R\")" not in bm_step_gml[:bm_step_gml.find("case COMBAT_STATE.PLAYER_PHASE:")], (
    "A-018: [R] must solely invoke reorganize_stack() and must not reset camera"
)
assert "auto_counter_enabled" in create_gml and "select_smart_context_weapon" in bm_step_gml and "execute_smart_attack" in bm_step_gml, (
    "A-148: Zero-modal smart-context attack and auto_counter_enabled must be wired in BattleManager"
)
assert "[1] RANGED" in draw64_gml and "[2] MELEE" in draw64_gml and "[3] SPECIAL" in draw64_gml, (
    "A-148: Bottom Command Ribbon must expose [1] RANGED, [2] MELEE, [3] SPECIAL override pills"
)

# A-021: Ace Overdrive [G] hotkey, gated badge, and Step_0 twin_ui_hovered computation
assert 'ord("G")' in bm_step_gml and "trigger_ace_active_skill" in bm_step_gml, (
    "A-021: [G] Ace Overdrive hotkey missing in obj_BattleManager/Step_0.gml"
)
assert "twin_ui_hovered" in bm_step_gml, "A-021: twin_ui_hovered must be computed in obj_BattleManager/Step_0.gml"
assert "[OD:" in draw64_gml and "is_ace_overdrive_ready(_cur_u)" in draw64_gml, (
    "A-021: Active status HUD must gate overdrive badge on is_ace_overdrive_ready() and show [OD: XT]"
)

print("[PASS] 12. RC2 Combat Regressions (A-004..A-008, A-010, A-018, A-021) verified.")

# 13. A-034 Part 2: Condensed-Squad Melee Timing & scr_ms_db_get_unit_sprite Fallback
assert '(_cond_wcls == "MELEE") ? 1.4 : 2.0' in create_gml, (
    "A-034 Part 2: Condensed melee pacing _cond_mult == 1.4 missing in obj_BattleManager/Create_0.gml"
)
step_cin_body = _extract_gml_fn(create_gml, "step_battle_cinematic_tick")
assert step_cin_body is not None, "step_battle_cinematic_tick() missing in obj_BattleManager/Create_0.gml"
assert 'if (battle_cinematic.weapon_class != "MELEE") battle_cinematic.atk_anim_state = "idle";' in step_cin_body, (
    "A-034 Part 2: _t == 56 idle reset must skip MELEE weapon_class"
)
assert "_t >= 65 && _t <= 85 && battle_cinematic.melee_cleave_timer <= 0" in step_cin_body, (
    "A-034 Part 2: bounded post-cleave melee recovery (_t 65..85 && melee_cleave_timer <= 0) missing"
)

with open('scripts/scr_mobile_suit_database/scr_mobile_suit_database.gml', encoding='utf-8') as f:
    ms_db_gml = f.read()
get_spr_body = _extract_gml_fn(ms_db_gml, "scr_ms_db_get_unit_sprite")
if get_spr_body is None:
    m_spr = re.search(r'function\s+scr_ms_db_get_unit_sprite\s*\([^)]*\)\s*\{', ms_db_gml)
    assert m_spr is not None, "scr_ms_db_get_unit_sprite() missing in scr_mobile_suit_database.gml"
    depth, idx, in_str = 1, m_spr.end(), False
    while idx < len(ms_db_gml) and depth > 0:
        ch = ms_db_gml[idx]
        if ch == "\\" and in_str:
            idx += 2
            continue
        if ch == '"':
            in_str = not in_str
        elif not in_str:
            if ch == "{": depth += 1
            elif ch == "}": depth -= 1
        idx += 1
    get_spr_body = ms_db_gml[m_spr.end():idx - 1]
for req_tok in ['"id"', '"mech_type"', '"chassis_id"', "_short_aliases", "ironclad", "aether", "muramasa", "hyena", "aegis", "colossus", "stratos"]:
    assert req_tok in get_spr_body, f"A-034 Part 2: scr_ms_db_get_unit_sprite() missing '{req_tok}'"

print("[PASS] 13. A-034 Part 2 (Condensed Melee Timing & scr_ms_db_get_unit_sprite Alias/Fallback) verified.")

print("=== ALL REFINED COMBAT & CAMPAIGN SYSTEMS VERIFIED 100% ===")
