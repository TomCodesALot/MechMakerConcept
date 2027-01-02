/// @description obj_GameManager Create Event
// Core Global Game State Singleton: Funds, Temporal Calendar, Facilities, Mining Operations & Narrative Engine
// Strictly adheres to docs/01, 04, 06, 07, 08

// 1. Enforce Persistent Singleton Pattern
if (instance_number(obj_GameManager) > 1) {
    show_debug_message("[obj_GameManager] Duplicate singleton detected. Destroying instance (ID: " + string(id) + ")");
    instance_destroy();
    exit;
}

persistent = true;
show_debug_message("[obj_GameManager] Initializing Persistent Game Manager Singleton...");

// 2. Economy & Treasury State
funds = 100000;         // Current Credits (Cr) - Balanced PMC Seed Capital (100k Cr)
alloy_patent_royalties = 0;
licensed_faction_alloy_traits = { faction_a: [], faction_b: [], faction_c: [], faction_d: [] };
alloy_spec_tenders = [
    { id: "t_terran_armor", fac_id: "faction_a", fac_lbl: "TERRAN",   title: "HEAVY GLACIS TENDER: Armor >= 1450 + KINETIC_RICOCHET (3x)",   req_trait: "KINETIC_RICOCHET",      req_qty: 3, pay: 165000, rep: 18, bonus_dopant: "mat_076_os", done: false },
    { id: "t_colony_light", fac_id: "faction_b", fac_lbl: "COLONY",   title: "ZERO-G VERNIER TENDER: Density <= 4.5 + FEATHERWEIGHT (3x)",  req_trait: "FEATHERWEIGHT_VERNIER", req_qty: 3, pay: 145000, rep: 18, bonus_dopant: "mat_002_he", done: false },
    { id: "t_zai_beam",     fac_id: "faction_d", fac_lbl: "ZAIBATSU", title: "BEAM-CORE TENDER: Supercon >= 1.15 + BEAM_AMPLIFIER (3x)",    req_trait: "BEAM_AMPLIFIER",        req_qty: 3, pay: 195000, rep: 18, bonus_dopant: "mat_060_nd", done: false }
];
escrow_funds = 0;       // Escrow withheld for pending operations
rd_points = 0;          // R&D Telemetry Points earned from combat eureka & flashpoints
show_campaign_victory_modal = false;
campaign_difficulty = "STANDARD"; // "STORY" | "STANDARD" | "IRONMAN"
difficulty_starter_bonus_applied = false;

/// @function get_difficulty_profile()
/// @description Returns exact tuned difficulty preset multipliers for STORY / STANDARD / IRONMAN.
get_difficulty_profile = function() {
    if (campaign_difficulty == "STORY") {
        return {
            start_credits: 175000,
            start_tungsten_bonus: 8,
            start_tritium_bonus: 4,
            payout_mult: 1.35,
            salvage_mult: 1.35,
            repair_cost_mult: 0.65,
            upkeep_mult: 0.75,
            enemy_hp_mult: 0.80,
            enemy_armor_mult: 0.85,
            enemy_dmg_mult: 0.75,
            enemy_acc_mod: -8,
            enemy_crit_add: -5,
            base_heal_pct: 0.25,
            icu_heal_bonus: 1,
            kia_penalty: 0,
            hof_score_mult: 0.75
        };
    } else if (campaign_difficulty == "IRONMAN") {
        return {
            start_credits: 75000,
            start_tungsten_bonus: 0,
            start_tritium_bonus: 0,
            payout_mult: 0.80,
            salvage_mult: 0.85,
            repair_cost_mult: 1.25,
            upkeep_mult: 1.20,
            enemy_hp_mult: 1.25,
            enemy_armor_mult: 1.20,
            enemy_dmg_mult: 1.25,
            enemy_acc_mod: 10,
            enemy_crit_add: 10,
            base_heal_pct: 0.10,
            icu_heal_bonus: 0,
            kia_penalty: 15,
            hof_score_mult: 1.50
        };
    }
    return {
        start_credits: 100000,
        start_tungsten_bonus: 0,
        start_tritium_bonus: 0,
        payout_mult: 1.00,
        salvage_mult: 1.00,
        repair_cost_mult: 1.00,
        upkeep_mult: 1.00,
        enemy_hp_mult: 1.00,
        enemy_armor_mult: 1.00,
        enemy_dmg_mult: 1.00,
        enemy_acc_mod: 0,
        enemy_crit_add: 0,
        base_heal_pct: 0.15,
        icu_heal_bonus: 0,
        kia_penalty: 0,
        hof_score_mult: 1.00
    };
};

/// @function get_faction_label(_fid)
/// @description Returns clean display label for a faction ID.
get_faction_label = function(_fid) {
    var _f = string(_fid ?? "");
    if (_f == "faction_a" || _f == "faction_terran") return "Terran Coalition";
    if (_f == "faction_b" || _f == "faction_colony") return "Outer Colony";
    if (_f == "faction_c" || _f == "faction_syndicate") return "Reaver Syndicate";
    if (_f == "faction_d" || _f == "faction_zaibatsu") return "Apex Zaibatsu";
    if (_f == "faction_e" || _f == "faction_astran") return "Astran League";
    if (_f == "faction_f" || _f == "faction_martian") return "Martian Directorate";
    if (_f == "pmc") return variable_instance_exists(id, "pmc_name") ? pmc_name : "Iron Ridge PMC";
    return (_f != "") ? _f : "Independent";
};

/// @function repair_mech(_idx)
/// @description Repairs a deployable mech in inventory.deployable_mechs to 100% hull.
repair_mech = function(_idx) {
    if (!variable_struct_exists(inventory, "deployable_mechs")) return false;
    if (_idx < 0 || _idx >= array_length(inventory.deployable_mechs)) return false;
    var _m = inventory.deployable_mechs[_idx];
    if (!is_struct(_m)) return false;
    var _cond = variable_struct_exists(_m, "current_condition_pct") ? _m.current_condition_pct : 1.0;
    if (_cond >= 0.99) return false;
    var _prof = get_difficulty_profile();
    var _dmg_pct = clamp(1.0 - _cond, 0.01, 1.0);
    var _cost = max(250, round(_dmg_pct * 4000 * _prof.repair_cost_mult));
    if (funds < _cost) return false;
    funds -= _cost;
    _m.current_condition_pct = 1.0;
    if (variable_struct_exists(_m, "max_hp")) _m.cur_hp = _m.max_hp;
    _m.status = "READY";
    return true;
};

/// @function apply_campaign_difficulty(_diff, _is_new_campaign)
apply_campaign_difficulty = function(_diff, _is_new_campaign = false) {
    campaign_difficulty = _diff;
    var _prof = get_difficulty_profile();
    if (_is_new_campaign || (current_turn <= 1 && !difficulty_starter_bonus_applied)) {
        funds = _prof.start_credits;
        if (!difficulty_starter_bonus_applied) {
            if (_prof.start_tungsten_bonus > 0) add_raw_material("mat_tungsten", _prof.start_tungsten_bonus);
            if (_prof.start_tritium_bonus > 0) add_raw_material("mat_tritium", _prof.start_tritium_bonus);
            difficulty_starter_bonus_applied = true;
        }
    }
};

// --- GOAL A: STRATEGIC LOGISTICS & FLEET UPKEEP ---
supply_starvation = false;        // True when funds < 0 or Tritium depleted
mech_upkeep_cr_per_unit = 350;    // Credits per strategic turn per deployable mech
mech_upkeep_tritium_ratio = 2;    // 1 Tritium consumed per 2 deployable mechs (min 1 if mechs > 0)
total_fleet_upkeep_cr = 0;        // Cached total credit upkeep
total_fleet_tritium_burn = 0;     // Cached total tritium fuel burn

// --- GOAL B & C: PILOT HELPER & FLAGSHIP THEATER MAPPING ---
pilot_add_xp = function(_pilot_id, _xp_gain) {
    if (!variable_struct_exists(facilities, "roster_pilots")) return;
    for (var p = 0; p < array_length(facilities.roster_pilots); p++) {
        var _plt = facilities.roster_pilots[p];
        if (_plt.id == _pilot_id || _plt.character_id == _pilot_id) {
            _plt.xp = (variable_struct_exists(_plt, "xp") ? _plt.xp : 0) + _xp_gain;

            // Milestone 56: Automatic Level-Up & Unspent Stat Point Issuance
            var _cur_lvl = variable_struct_exists(_plt, "level") ? _plt.level : 1;
            var _calc_lvl = 1 + floor(_plt.xp / 150);
            if (_calc_lvl > _cur_lvl) {
                var _lvl_delta = _calc_lvl - _cur_lvl;
                _plt.level = _calc_lvl;
                if (!variable_struct_exists(_plt, "unspent_stat_points")) _plt.unspent_stat_points = 0;
                _plt.unspent_stat_points += _lvl_delta * 2;
                array_push(last_turn_events, "* PROMOTION: " + _plt.name + " (" + _plt.callsign + ") reached Level " + string(_calc_lvl) + "! Earned +" + string(_lvl_delta * 2) + " Stat Points!");
                if (instance_exists(obj_HQTerminal)) {
                    obj_HQTerminal.show_toast("PROMOTION: " + _plt.callsign + " Level " + string(_calc_lvl) + " (+" + string(_lvl_delta * 2) + " Stat Points)!", c_yellow);
                }
            }

            if (!variable_struct_exists(_plt, "rank_perks") || !is_array(_plt.rank_perks)) {
                _plt.rank_perks = [];
            }
            // Check Ace Perk thresholds
            if (_plt.xp >= 100 && !array_contains(_plt.rank_perks, "Quick Draw")) {
                array_push(_plt.rank_perks, "Quick Draw");
                array_push(last_turn_events, "* ACE PERK UNLOCKED: " + _plt.name + " (" + _plt.callsign + ") earned 'Quick Draw' (+1 AP on Turn 1)!");
                if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("* ACE PERK: " + _plt.callsign + " unlocked Quick Draw!", c_yellow);
            }
            if (_plt.xp >= 250 && !array_contains(_plt.rank_perks, "Deadeye")) {
                array_push(_plt.rank_perks, "Deadeye");
                array_push(last_turn_events, "* ACE PERK UNLOCKED: " + _plt.name + " (" + _plt.callsign + ") earned 'Deadeye' (+15% Critical Chance)!");
                if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("* ACE PERK: " + _plt.callsign + " unlocked Deadeye!", c_yellow);
            }
            if (_plt.xp >= 500 && !array_contains(_plt.rank_perks, "Overdrive")) {
                array_push(_plt.rank_perks, "Overdrive");
                array_push(last_turn_events, "* ACE PERK UNLOCKED: " + _plt.name + " (" + _plt.callsign + ") earned 'Overdrive' (+20% DMG when wounded)!");
                if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("* ACE PERK: " + _plt.callsign + " unlocked Overdrive!", c_yellow);
            }
            return;
        }
    }
};

/// @function create_event_pilot(_pdata)
/// @description Normalizes a narrative event pilot payload into a full roster pilot struct.
create_event_pilot = function(_pdata) {
    var _src = is_struct(_pdata) ? _pdata : {};
    var _uid = "pilot_evt_" + string(current_turn) + "_" + string(array_length(facilities.roster_pilots)) + "_" + string(irandom(9999));
    var _has_acc = variable_struct_exists(_src, "accuracy") && is_numeric(_src.accuracy);
    var _has_cstat = variable_struct_exists(_src, "combat_stat") && is_numeric(_src.combat_stat);
    var _acc = _has_acc ? _src.accuracy : (_has_cstat ? clamp(60 + _src.combat_stat * 3, 60, 95) : 78);
    var _ref = (variable_struct_exists(_src, "reflexes") && is_numeric(_src.reflexes)) ? _src.reflexes : 76;
    var _mor = (variable_struct_exists(_src, "morale") && is_numeric(_src.morale)) ? _src.morale : 85;
    var _cstat = _has_cstat ? _src.combat_stat : max(5, round(_acc / 10));
    var _tstat = (variable_struct_exists(_src, "tactics_stat") && is_numeric(_src.tactics_stat)) ? _src.tactics_stat : max(5, round(_ref / 10));
    var _plt = {
        id: _uid,
        character_id: _uid,
        name: variable_struct_get(_src, "name") ?? "Event Mercenary Pilot",
        callsign: variable_struct_get(_src, "callsign") ?? "MERC-1",
        salary_daily: variable_struct_get(_src, "salary_daily") ?? 250,
        accuracy: _acc,
        reflexes: _ref,
        morale: _mor,
        combat_stat: _cstat,
        tactics_stat: _tstat,
        specialty: variable_struct_get(_src, "specialty") ?? "",
        is_alive: true,
        status: "ACTIVE",
        is_deployed: false,
        fatigue: 0,
        recovery_days: 0,
        recovery_days_left: 0,
        combat_trauma_mode: "",
        trauma_rehab_turns: 0,
        has_cyber_splice: false,
        level: 1,
        unspent_stat_points: 0,
        xp: variable_struct_get(_src, "xp") ?? 80,
        kills: 0,
        sorties: 1,
        rank_perks: [],
        mutated_traits: []
    };
    scr_pilot_ensure_stats(_plt);
    return _plt;
};

flagship_is_in_theater = function(_theater_name) {
    if (!variable_struct_exists(flagship, "current_sphere")) return false;
    if (flagship.transit_turns_left > 0) return false; // En route, not stationed

    var _tn = string_upper(_theater_name);
    if (variable_struct_exists(flagship, "current_sector_id") && flagship.current_sector_id != "") {
        var _dock_sec = scr_territory_get(flagship.current_sector_id);
        if (is_struct(_dock_sec) && variable_struct_exists(_dock_sec, "region") && string_upper(_dock_sec.region) == _tn) {
            return true;
        }
    }

    var _cs = string_lower(flagship.current_sphere);

    if (_tn == "EARTH" && (string_pos("earth", _cs) > 0 || string_pos("lagrange", _cs) > 0)) return true;
    if (_tn == "SPACE" && (string_pos("space", _cs) > 0 || string_pos("colon", _cs) > 0 || string_pos("asteroid", _cs) > 0 || string_pos("jovian", _cs) > 0 || string_pos("saturn", _cs) > 0 || string_pos("deep solar", _cs) > 0)) return true;
    if (_tn == "MARS" && (string_pos("mars", _cs) > 0 || string_pos("martian", _cs) > 0)) return true;

    return false;
};       // Escrow withheld for pending operations       // Escrow withheld for pending operations

// 3. Turn-Based Strategic Simulation State
current_turn = 1;           // Strategic Turn Counter
current_cycle_year = 214;    // Standard Galactic Calendar Year
current_cycle_day = 1;      // Day within current operational cycle
last_turn_events = [];       // Historical log of transactions and developments from the latest turn
daily_executive_brief = undefined; // Consolidated 3-column Daily Executive Brief (A-140)
daily_extractions_used = 0;        // A-183: 3/day base manual extraction cap
daily_drills_used = 0;             // A-211: [DRILL ORE] 3/turn cap
daily_drills_max = 3;
trial_telemetry_claimed = {};      // A-211: Trial decline/reject telemetry bonus pays once per unique suit

/// @function claim_trial_telemetry_bonus(_mech_key, _amt)
/// @description A-211: Pays the Trial telemetry bonus at most once per unique suit; returns credits paid (0 if already claimed).
claim_trial_telemetry_bonus = function(_mech_key, _amt) {
    if (!is_struct(trial_telemetry_claimed)) trial_telemetry_claimed = {};
    var _k = string_lower(string(_mech_key));
    if (_k == "") _k = "unknown_suit";
    if (variable_struct_exists(trial_telemetry_claimed, _k)) return 0;
    variable_struct_set(trial_telemetry_claimed, _k, true);
    add_funds(_amt);
    return _amt;
};
daily_extractions_max = 3;
last_extraction_report = undefined; // Detailed manifest of last manual node extraction
show_turn_report = false;    // Modal toggle for turn transition summary
time_speed = 0;              // Preserved as 0 (turn-based architecture)

// 3b. Career Legacy & Sandbox Endgame State (docs/12)
career_summary = undefined;  // Sid Meier's Pirates style retirement dossier struct
total_sorties_won = 0;       // Total successful PMC sorties and sector conquests

// 3b-ii. Grand Campaign Victory Paths State (Goal D)
campaign_won = false;
campaign_victory_claimed = false;
campaign_victory_path = "";  // "MONOPOLIST", "WARLORD", "ARCHEOTECH", "CRISIS_SAVIOR"
campaign_victory_data = undefined;
pending_victory_modal = false;
campaign_victory_shown = false;
campaign_endless_mode = false;

// A-077: Persistent mirror of non-persistent obj_HQTerminal Crucible/Squad/Victory flags across rm_combat & saves
hq_state_cache = {
    refinery_method_idx: 0,
    refinery_purity_mult: 1.0,
    crucible_vent_count: 0,
    crucible_process_method: "OIL_QUENCH",
    discovered_master_alloys: {},
    squad_slot_roles: ["VANGUARD", "ASSAULT", "ASSAULT", "SUPPORT"],
    campaign_victory_shown: false,
    campaign_endless_mode: false,
    patron_summons_modal: false,
    salvager_intro_active: false
};

reset_hq_state_cache = function() {
    hq_state_cache = {
        refinery_method_idx: 0,
        refinery_purity_mult: 1.0,
        crucible_vent_count: 0,
        crucible_process_method: "OIL_QUENCH",
        discovered_master_alloys: {},
        squad_slot_roles: ["VANGUARD", "ASSAULT", "ASSAULT", "SUPPORT"],
        campaign_victory_shown: false,
        campaign_endless_mode: false,
        patron_summons_modal: false,
        salvager_intro_active: false
    };
};
flagship_captured_game_over = false;
crisis_defeated = false;
active_crisis_boss_sortie = false;
launch_crisis_boss_sortie = false;
active_combat_context = undefined;
last_battle_report = undefined;
// Last-Stand Faction Desperation Crisis Events (Operation Iron Rain, Project Titan-Graft Cyborgs, Phobos Grey Goo, Project Blackout Kill-Switch)
active_faction_crisis = undefined;
resolved_faction_crises = {};
cyber_vanguard_active = false;
cyber_pilots_unlocked = false;
pending_crisis_modal = false;

// 3b-iii. Corporate Espionage & Pilot Poaching State (Goal E)
pending_poaching_offer = undefined;
pending_ultimatum = undefined;
pending_memorial_wake = undefined;

// =========================================================================
// COHESIVE HEARTBEAT: LIVE COMMAND FEED (3 Timed Opportunity Cards)
// =========================================================================
command_feed = [];

generate_command_card = function(_slot_type) {
    var _cur_era = variable_instance_exists(id, "timeline_era") ? max(0, timeline_era) : 0;
    var _endless_active = (variable_instance_exists(id, "campaign_victory_claimed") && campaign_victory_claimed && ((variable_instance_exists(id, "campaign_endless_mode") && campaign_endless_mode) || (instance_exists(obj_HQTerminal) && variable_instance_exists(obj_HQTerminal, "id") && variable_instance_exists(obj_HQTerminal, "campaign_endless_mode") && obj_HQTerminal.campaign_endless_mode)));
    if (_endless_active) {
        if (!variable_instance_exists(id, "post_victory_contract_mode") || post_victory_contract_mode == "") {
            if (campaign_victory_path == "WARLORD") post_victory_contract_mode = "RECONSTRUCTION";
            else if (campaign_victory_path == "MONOPOLIST") post_victory_contract_mode = "ANTITRUST_DEFENSE";
            else post_victory_contract_mode = "VOID_ANOMALY";
        }
        if (_slot_type == "SORTIE") {
            var _end_cnt = variable_instance_exists(id, "endless_contracts_completed") ? endless_contracts_completed : 0;
            if (post_victory_contract_mode == "RECONSTRUCTION") {
                return {
                    type: "SORTIE",
                    endless_mode: "RECONSTRUCTION",
                    title: "RECONSTRUCTION: PACIFY INSURGENTS",
                    subtitle: "Era-4 Outer Sector | +220k Cr & +4x Rare Alloy Ingots",
                    sector_id: "mars_marineris_rift",
                    faction_id: "faction_c",
                    defense_rating: 75,
                    reward_cr: 220000,
                    reward_ore: 16,
                    reward_alloy: "alloy_adamantine_carbide",
                    reward_alloy_qty: 4,
                    turns_left: 3,
                    completed: false
                };
            } else if (post_victory_contract_mode == "ANTITRUST_DEFENSE") {
                return {
                    type: "SORTIE",
                    endless_mode: "ANTITRUST_DEFENSE",
                    title: "ANTITRUST DEFENSE: PROXY TRIAL",
                    subtitle: "Repel Nationalization Fleet or Lobby 120k Cr (+180k Cr)",
                    sector_id: "space_kepler_haven",
                    faction_id: "faction_a",
                    defense_rating: 72,
                    cost_cr: 120000,
                    reward_cr: 180000,
                    reward_ore: 12,
                    turns_left: 3,
                    completed: false
                };
            } else {
                var _dop_pick = choose("mat_076_os", "mat_077_ir", "mat_002_he", "mat_060_nd");
                var _b_phase = (_end_cnt mod 3) + 1;
                return {
                    type: "SORTIE",
                    endless_mode: "VOID_ANOMALY",
                    boss_phase: _b_phase,
                    title: "VOID ANOMALY: OUROBOROS REMNANT P" + string(_b_phase),
                    subtitle: "Boss Phase " + string(_b_phase) + " | +250k Cr & +2x Tier-5 Dopant",
                    sector_id: "mars_olympus_caldera",
                    faction_id: "faction_f",
                    defense_rating: 85,
                    reward_cr: 250000,
                    reward_ore: 18,
                    reward_dopant: _dop_pick,
                    reward_dopant_qty: 2,
                    turns_left: 3,
                    completed: false
                };
            }
        } else if (_slot_type == "FLASHPOINT" && post_victory_contract_mode == "ANTITRUST_DEFENSE") {
            return {
                type: "FLASHPOINT",
                endless_mode: "ANTITRUST_DEFENSE",
                title: "ANTITRUST LOBBY SETTLEMENT",
                subtitle: "Pay 120k Cr -> Preserve Royalty Tier & +10 Rep",
                cost_cr: 120000,
                deal_kind: "ANTITRUST_LOBBY",
                deal_val: 1,
                turns_left: 2,
                completed: false
            };
        }
    }
    if (_slot_type == "SORTIE") {
        var _sec_id = "space_kepler_haven";
        var _sec_name = "Kepler Haven Orbit";
        var _sec_fac = "faction_c";
        if (variable_global_exists("territories") && is_struct(global.territories)) {
            var _tkeys = variable_struct_get_names(global.territories);
            var _cands = [];
            for (var ti = 0; ti < array_length(_tkeys); ti++) {
                var _t = variable_struct_get(global.territories, _tkeys[ti]);
                if (is_struct(_t) && _t.controlling_faction != "pmc") array_push(_cands, _t);
            }
            if (array_length(_cands) > 0) {
                var _pk = _cands[irandom(array_length(_cands) - 1)];
                _sec_id = _pk.id;
                _sec_name = _pk.name;
                _sec_fac = _pk.controlling_faction;
            }
        }
        return {
            type: "SORTIE",
            title: "URGENT RAID: " + _sec_name,
            subtitle: "Bonus +" + string(35000 + _cur_era * 15000) + " Cr & +12 Titanium",
            sector_id: _sec_id,
            faction_id: _sec_fac,
            reward_cr: 35000 + _cur_era * 15000,
            reward_ore: 12,
            turns_left: irandom_range(2, 3),
            completed: false
        };
    } else if (_slot_type == "MECH_ORDER") {
        var _facs = [
            { id: "faction_a", name: "Terran Coalition",   req: "HEAVY",   req_lbl: "Heavy Frame (Armor 140+)" },
            { id: "faction_b", name: "Outer Colony",       req: "FAST",    req_lbl: "Fast Interceptor (Spd 55+)" },
            { id: "faction_c", name: "Rim-Syndicate",      req: "ANY_B",   req_lbl: "Any Built Mobile Suit" },
            { id: "faction_d", name: "Apex Zaibatsu",      req: "GRADE_A", req_lbl: "Quality B/A/S Frame" }
        ];
        var _pay = 65000 + _cur_era * 20000;
        var _eligible = [];
        for (var _fi = 0; _fi < array_length(_facs); _fi++) {
            var _cand = _facs[_fi];
            var _cfid = _cand.id;
            var _skip = false;
            if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "mass_production_contracts") && variable_struct_exists(obj_FactionManager.mass_production_contracts, _cfid)) {
                var _mp = variable_struct_get(obj_FactionManager.mass_production_contracts, _cfid);
                if (is_struct(_mp)) {
                    if (variable_struct_get(_mp, "replaced") ?? false) _skip = true;
                    if ((variable_struct_get(_mp, "adoption_cooldown_turns") ?? 0) > 0) _skip = true;
                    var _ftreas = variable_struct_get(_mp, "treasury_cr");
                    if (is_numeric(_ftreas) && _ftreas < _pay) _skip = true;
                }
            }
            if (!_skip && is_array(command_feed)) {
                for (var _cfi = 0; _cfi < array_length(command_feed); _cfi++) {
                    var _ec = command_feed[_cfi];
                    if (is_struct(_ec) && (variable_struct_get(_ec, "type") ?? "") == "MECH_ORDER" && !(variable_struct_get(_ec, "completed") ?? false) && (variable_struct_get(_ec, "faction_id") ?? "") == _cfid) {
                        _skip = true;
                        break;
                    }
                }
            }
            if (!_skip) array_push(_eligible, _cand);
        }
        if (array_length(_eligible) == 0) {
            return generate_command_card(choose("FLASHPOINT", "SORTIE"));
        }
        var _fp = _eligible[irandom(array_length(_eligible) - 1)];
        return {
            type: "MECH_ORDER",
            title: "MECH ORDER: " + _fp.name,
            subtitle: _fp.req_lbl + " | +" + string(_pay div 1000) + "k Cr & +15 Rep",
            faction_id: _fp.id,
            faction_name: _fp.name,
            req_type: _fp.req,
            req_lbl: _fp.req_lbl,
            reward_cr: _pay,
            reward_rep: 15,
            turns_left: irandom_range(3, 4),
            completed: false
        };
    } else {
        var _deals = [
            { title: "DERELICT ALLOY CACHE",  subtitle: "Pay 12k Cr -> +3x Vanguard Alloy",   cost_cr: 12000, kind: "ALLOY",   val: 3 },
            { title: "TRITIUM SMUGGLER DROP", subtitle: "Pay 8k Cr -> +10 Tritium & +15 Ti",  cost_cr: 8000,  kind: "FUEL",    val: 10 },
            { title: "BLACK-BOX R&D DATA",    subtitle: "Pay 10k Cr -> +180 R&D Points",      cost_cr: 10000, kind: "RD",      val: 180 },
            { title: "MERCENARY BOUNTY TIP",  subtitle: "Free Intel -> +18,000 Cr Salvage",   cost_cr: 0,     kind: "CREDITS", val: 18000 }
        ];
        var _dp = _deals[irandom(array_length(_deals) - 1)];
        return {
            type: "FLASHPOINT",
            title: _dp.title,
            subtitle: _dp.subtitle,
            cost_cr: _dp.cost_cr,
            deal_kind: _dp.kind,
            deal_val: _dp.val,
            turns_left: irandom_range(1, 2),
            completed: false
        };
    }
};

ensure_command_feed = function() {
    if (!is_array(command_feed) || array_length(command_feed) < 3) {
        command_feed = [
            generate_command_card("SORTIE"),
            generate_command_card("MECH_ORDER"),
            generate_command_card("FLASHPOINT")
        ];
    }
};

tick_command_feed = function() {
    ensure_command_feed();
    var _types = ["SORTIE", "MECH_ORDER", "FLASHPOINT"];
    for (var i = 0; i < 3; i++) {
        var _c = command_feed[i];
        if (!is_struct(_c) || _c.completed) {
            command_feed[i] = generate_command_card(_types[i]);
            continue;
        }
        _c.turns_left--;
        if (_c.turns_left <= 0) {
            array_push(last_turn_events, "[EXP] EXPIRED: " + _c.title + " - New opportunity posted!");
            command_feed[i] = generate_command_card(_types[i]);
        }
    }
};

find_matching_order_mech = function(_order) {
    if (!is_struct(_order) || !variable_struct_exists(inventory, "deployable_mechs")) return -1;
    var _dml = inventory.deployable_mechs;
    // Never sacrifice the player's sole remaining mech!
    if (array_length(_dml) <= 1) return -1;
    var _ord_fid = string(variable_struct_get(_order, "faction_id") ?? "");
    for (var i = array_length(_dml) - 1; i >= 0; i--) {
        var _m = _dml[i];
        if (!is_struct(_m)) continue;
        if ((variable_struct_get(_m, "is_starter_frame") ?? false) || (variable_struct_get(_m, "id") ?? "") == "ms_salvager_starter_01") continue;
        if (_ord_fid != "" && is_suit_locked_for_faction(_m, _ord_fid)) continue;
        var _arm = variable_struct_get(_m, "armor_rating") ?? 100;
        var _spd = variable_struct_get(_m, "speed") ?? 50;
        var _grd = string_upper(string(variable_struct_get(_m, "quality_grade") ?? "C"));
        if (_order.req_type == "HEAVY" && _arm >= 140) return i;
        if (_order.req_type == "FAST" && _spd >= 55) return i;
        if (_order.req_type == "GRADE_A" && (_grd == "B" || _grd == "A" || _grd == "S")) return i;
        if (_order.req_type == "ANY_B") return i;
    }
    return -1;
};

deliver_command_mech_order = function(_card_idx) {
    ensure_command_feed();
    if (_card_idx < 0 || _card_idx >= array_length(command_feed)) return false;
    var _c = command_feed[_card_idx];
    if (!is_struct(_c) || _c.type != "MECH_ORDER" || _c.completed) return false;
    var _midx = find_matching_order_mech(_c);
    if (_midx < 0) return false;
    var _mname = inventory.deployable_mechs[_midx].name;
    array_delete(inventory.deployable_mechs, _midx, 1);
    // Keep sortie indices valid
    var _new_si = [];
    for (var si = 0; si < array_length(selected_sortie_indices); si++) {
        var _sv = selected_sortie_indices[si];
        if (_sv < _midx) array_push(_new_si, _sv);
        else if (_sv > _midx) array_push(_new_si, _sv - 1);
    }
    if (array_length(_new_si) == 0 && array_length(inventory.deployable_mechs) > 0) array_push(_new_si, 0);
    selected_sortie_indices = _new_si;
    sync_sortie_ids();

    var _order_pay = round(_c.reward_cr * get_difficulty_profile().payout_mult);
    add_funds(_order_pay);
    if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing(_c.faction_id, _c.reward_rep);
    _c.completed = true;
    array_push(last_turn_events, "* RUSH ORDER DELIVERED: Sold " + _mname + " to " + _c.faction_name + " for +" + string(_order_pay) + " Cr & +" + string(_c.reward_rep) + " Rep!");
    return true;
};

accept_command_flashpoint = function(_card_idx) {
    ensure_command_feed();
    if (_card_idx < 0 || _card_idx >= array_length(command_feed)) return false;
    var _c = command_feed[_card_idx];
    if (!is_struct(_c) || _c.type != "FLASHPOINT" || _c.completed) return false;
    if (_c.cost_cr > 0 && !spend_funds(_c.cost_cr)) return false;
    if (_c.deal_kind == "ALLOY") add_alloy("alloy_vanguard_comp", _c.deal_val);
    else if (_c.deal_kind == "FUEL") { add_raw_material("mat_tritium", _c.deal_val); add_raw_material("mat_titanium", 15); }
    else if (_c.deal_kind == "RD") rd_points += _c.deal_val;
    else if (_c.deal_kind == "CREDITS") add_funds(round(_c.deal_val * get_difficulty_profile().payout_mult));
    else if (_c.deal_kind == "ANTITRUST_LOBBY") {
        endless_contracts_completed += 1;
        antitrust_threat_pending = false;
        if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_a", 10);
    }
    _c.completed = true;
    array_push(last_turn_events, "* FLASHPOINT CLAIMED: " + _c.title + " (" + _c.subtitle + ")");
    return true;
};
ultimatum_cooldown = 0;

/// @function resolve_ultimatum(_choice)
/// @description Resolves a Faction Leader Diplomatic Ultimatum ("TRIBUTE", "DEFY", "BRIBE").
resolve_ultimatum = function(_choice) {
    if (is_undefined(pending_ultimatum) || !is_struct(pending_ultimatum)) return false;
    var _u = pending_ultimatum;
    var _fm = instance_exists(obj_FactionManager) ? obj_FactionManager : undefined;
    if (_choice == "TRIBUTE") {
        if (funds < 60000) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NEED 60,000 Cr TO PAY DIPLOMATIC TRIBUTE!", c_red);
            return false;
        }
        spend_funds(60000);
        if (!is_undefined(_fm)) _fm.modify_standing(_u.faction_id, 25);
        array_push(last_turn_events, "* ULTIMATUM SETTLED: Paid 60,000 Cr tribute to " + _u.faction_name + " (+25 Standing).");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TRIBUTE PAID: " + _u.faction_name + " stands down (+25 Rep).", c_yellow);
    } else if (_choice == "BRIBE") {
        if (funds < 35000) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NEED 35,000 Cr TO BRIBE LIAISON!", c_red);
            return false;
        }
        spend_funds(35000);
        if (!is_undefined(_fm)) _fm.modify_standing(_u.faction_id, 12);
        array_push(last_turn_events, "* LIAISON BRIBED: Quietly stalled " + _u.faction_name + " sanctions (-35,000 Cr, +12 Standing).");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("LIAISON BRIBED: " + _u.faction_name + " delayed (+12 Rep).", c_aqua);
    } else {
        if (variable_struct_exists(facilities, "roster_pilots")) {
            for (var _pi = 0; _pi < array_length(facilities.roster_pilots); _pi++) {
                var _rp = facilities.roster_pilots[_pi];
                if (is_struct(_rp) && _rp.is_alive) {
                    scr_pilot_ensure_stats(_rp);
                    _rp.resolve = min(99, _rp.resolve + 5);
                    _rp.morale = min(100, (variable_struct_get(_rp, "morale") ?? 75) + 12);
                }
            }
        }
        if (!is_undefined(_fm)) {
            _fm.modify_standing(_u.faction_id, -10);
            if (_u.rival_id != "") _fm.modify_standing(_u.rival_id, 15);
        }
        array_push(last_turn_events, "! DEFIED " + string_upper(_u.leader_name) + ": Squadron Resolve +5! Hostile retaliation fleet mobilized!");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("DEFIED " + _u.faction_name + "! (+5 Pilot Resolve, +15 Rival Rep!)", make_color_rgb(255, 110, 80));
    }
    pending_ultimatum = undefined;
    ultimatum_cooldown = 6;
    return true;
};

/// @function save_hall_of_fame_entry(_vdata)
/// @description Appends a completed campaign record to persistent hall_of_fame.json.
save_hall_of_fame_entry = function(_vdata) {
    try {
        var _entries = [];
        if (file_exists("hall_of_fame.json")) {
            var _fr = file_text_open_read("hall_of_fame.json");
            if (_fr != -1) {
                var _raw = file_text_read_string(_fr);
                file_text_close(_fr);
                var _parsed = json_parse(_raw);
                if (is_array(_parsed)) _entries = _parsed;
            }
        }
        var _aces_n = 0;
        if (variable_struct_exists(facilities, "roster_pilots")) {
            for (var _pi = 0; _pi < array_length(facilities.roster_pilots); _pi++) {
                if (is_struct(facilities.roster_pilots[_pi]) && (variable_struct_get(facilities.roster_pilots[_pi], "is_ace") ?? false)) _aces_n++;
            }
        }
        var _fallen_n = 0;
        if (is_struct(facilities) && variable_struct_exists(facilities, "pmc_memorial_wall") && is_array(facilities.pmc_memorial_wall)) {
            _fallen_n = array_length(facilities.pmc_memorial_wall);
        } else if (variable_instance_exists(self, "pmc_memorial_wall") && is_array(pmc_memorial_wall)) {
            _fallen_n = array_length(pmc_memorial_wall);
        }
        var _base_sc = (is_struct(career_summary) && variable_struct_exists(career_summary, "base_score")) ? career_summary.base_score : (variable_instance_exists(id, "compute_base_campaign_score") ? compute_base_campaign_score() : 2000);
        var _final_sc = variable_instance_exists(id, "compute_final_campaign_score") ? compute_final_campaign_score(_base_sc) : _base_sc;
        var _mut_copy = [];
        if (variable_instance_exists(id, "active_mutators") && is_array(active_mutators)) {
            for (var _mi = 0; _mi < array_length(active_mutators); _mi++) array_push(_mut_copy, active_mutators[_mi]);
        }
        var _entry = {
            commander: (variable_struct_exists(pmc_profile, "commander_name") ? pmc_profile.commander_name : "Commander"),
            victory_path: is_struct(_vdata) ? (variable_struct_get(_vdata, "path") ?? (variable_struct_get(_vdata, "victory_path") ?? "WARLORD")) : "WARLORD",
            victory_title: is_struct(_vdata) ? (variable_struct_get(_vdata, "title") ?? "GALACTIC DOMINATION") : "GALACTIC DOMINATION",
            turns: current_turn,
            era: timeline_era,
            funds: funds,
            difficulty: campaign_difficulty,
            mutators: _mut_copy,
            base_score: _base_sc,
            final_score: _final_sc,
            aces: _aces_n,
            fallen: _fallen_n,
            blueprints: (variable_instance_exists(self, "certified_blueprints") && is_array(certified_blueprints)) ? array_length(certified_blueprints) : 0,
            date: string(current_year) + "-" + string(current_month) + "-" + string(current_day)
        };
        array_push(_entries, _entry);
        var _fw = file_text_open_write("hall_of_fame.json");
        if (_fw != -1) {
            file_text_write_string(_fw, json_stringify(_entries));
            file_text_close(_fw);
        }
    } catch (_ex) {
        show_debug_message("[Hall of Fame] Save warning: " + string(_ex));
    }
};

// 3c. Timeline Tech Eras & Progression (docs/27 & doc 38 Prometheus Catalyst)
timeline_era = 0; // 0 = Conventional Steel & Jet Fuel, 1 = First Mover Catalyst, 2 = Industrial Escalation, 3 = Total War, 4 = Apex Crisis
timeline_era_name = "ERA 0: CONVENTIONAL STEEL & JET FUEL";
first_mobile_suit_created = true; // Player foundry created the world's first working bipedal humanoid frame
first_mobile_suit_deployed = false; // Maiden combat deployment triggers global revolution
reverse_engineering_progress = {
    corp_vhi: 0.0,   // Vanguard Heavy Industries (Terran)
    corp_aod: 0.0,   // Astraea Orbital Dynamics (Colonies)
    corp_rust: 0.0,  // Rustworks Scrap Forge (Syndicates)
    corp_hats: 0.0   // Hyperion Advanced Tech (Zaibatsu)
};
reverse_engineering_unlocked = false;
timeline_era_year_start = 214;

// 3d. Player Commander Executive Dossier & Origins (Doc 51 RPG Framework)
has_dismissed_title_screen = false;
has_completed_dossier = false;
has_completed_prologue = false;
prologue_active = false;
pending_sector_defense = undefined;
has_completed_intro = false;
boarding_defense_pending = false;
has_seen_ep01 = false;
has_seen_cabin_intro = false;
foundry_lineage = 0; // 0=Aegis Visor, 1=Colossus Forge, 2=Stratos Vector
has_calibrated_foundry = false;
foundry_variants = []; // Saved custom blueprint variants inheriting from foundry_lineage
foundry_batch_queue = []; // F3 + Hephaestus Fab Bay production orders queue
fab_bays_used = 0;

// Phase E3: Daily Rotating Custom-Alloy Faction Bounty
rotate_alloy_bounty = function(_turn_num) {
    var _traits = ["Kinetic Hardened", "Zero-Void Matrix", "Plasma Conduit", "Cryo-Crystalline"];
    var _factions = [
        { id: "faction_a", name: "TERRAN HEGEMONY" },
        { id: "faction_b", name: "COLONY SYNDICATE" },
        { id: "faction_c", name: "MARS ZAIBATSU" },
        { id: "faction_d", name: "OUTER BELT UNION" }
    ];
    var _t_idx = (_turn_num + irandom(3)) mod 4;
    var _f_idx = (_turn_num + irandom(3)) mod 4;
    return {
        faction_id: _factions[_f_idx].id,
        faction_name: _factions[_f_idx].name,
        req_trait: _traits[_t_idx],
        req_qty: 2,
        reward_cr: 48000,
        reward_standing: 10,
        turn_issued: _turn_num,
        fulfilled: false
    };
};
active_alloy_bounty = rotate_alloy_bounty(1);

find_matching_bounty_alloy = function(_req_trait) {
    var _codex = scr_alloy_codex_get_all();
    for (var i = 0; i < array_length(_codex); i++) {
        var _c = _codex[i];
        var _tr = variable_struct_get(_c, "trait_name") ?? "Standard";
        if (_tr == _req_trait && get_alloy(_c.code) >= 2) {
            return _c;
        }
    }
    return undefined;
};

fulfill_alloy_bounty = function() {
    if (is_undefined(active_alloy_bounty) || active_alloy_bounty.fulfilled) return false;
    var _match = find_matching_bounty_alloy(active_alloy_bounty.req_trait);
    if (is_undefined(_match)) return false;
    if (!spend_alloy(_match.code, active_alloy_bounty.req_qty)) return false;
    add_funds(round(active_alloy_bounty.reward_cr * get_difficulty_profile().payout_mult));
    if (instance_exists(obj_FactionManager)) {
        obj_FactionManager.modify_standing(active_alloy_bounty.faction_id, active_alloy_bounty.reward_standing);
    }
    active_alloy_bounty.fulfilled = true;
    return true;
};

commander_backgrounds = {
    bg_terran_officer: {
        id: "bg_terran_officer",
        title: "Ex-Terran Coalition Officer",
        default_name: "Alexei Kane",
        default_callsign: "VANGUARD",
        portrait_asset: spr_portrait_commander_male,
        faction_standings: { faction_a: 15, faction_b: -10, faction_c: -5 },
        starting_credits: 100000,
        starting_materials: { "mat_titanium": 40, "mat_tungsten": 8, "mat_tritium": 10 },
        starting_trait: "Artillery Spotter",
        trait_desc: "+10% Kinetic Cannon DMG, Tactical Orbital Shelling Call-in.",
        starting_mech_id: "bp_ms_ironclad_07",
        starter_mech_name: "GHA-07 Ironclad",
        starter_mech_type: "ironclad",
        starter_mech_sprite: spr_ms_custom_biped_heavy_idle,
        bio: "Decorated veteran of the Jovian border wars who resigned in protest against unprovoked mineral levies. Brings disciplined federal doctrine, kinetic mastery, and strong initial standing with Terran Command."
    },
    bg_colony_guerrilla: {
        id: "bg_colony_guerrilla",
        title: "Spacenoid Guerrilla Fighter",
        default_name: "Cmdr. Morgan Kestrel",
        default_callsign: "VALKYRIE",
        portrait_asset: spr_portrait_commander_female,
        faction_standings: { faction_b: 15, faction_a: -15, faction_c: 5 },
        starting_credits: 90000,
        starting_materials: { "mat_titanium": 30, "mat_tungsten": 6, "mat_tritium": 35 },
        starting_trait: "Vernier Ace",
        trait_desc: "+15% Evasion, +10% Beam Weapon DMG, Overboost agility surge.",
        starting_mech_id: "bp_ms_aerostriker",
        starter_mech_name: "Aero-Striker Mk-II",
        starter_mech_type: "aether",
        starter_mech_sprite: spr_ms_custom_aero_striker_idle,
        bio: "Former colonial orbital defense pilot who fought during the Lunar Blockade. Dedicated to spacenoid self-determination; master of zero-G vernier maneuvering and high-frequency beam weaponry."
    },
    bg_zaibatsu_defector: {
        id: "bg_zaibatsu_defector",
        title: "Zaibatsu Cybernetics Defector",
        default_name: "Cmdr. Renjiro Sato",
        default_callsign: "NULL-ZERO",
        portrait_asset: spr_portrait_null07,
        faction_standings: { faction_d: 10, faction_c: -10, faction_a: 0 },
        starting_credits: 150000,
        starting_materials: { "mat_titanium": 25, "mat_tungsten": 7, "mat_tritium": 20 },
        starting_trait: "Neural Synchronizer",
        trait_desc: "+15% Critical Hit Chance, ECM Jammer Pulse, +50,000 Bonus Credits.",
        starting_mech_id: "bp_ms_hoversniper",
        starter_mech_name: "HS-04 Hover-Sniper",
        starter_mech_type: "muramasa",
        starter_mech_sprite: spr_ms_custom_hover_sniper_idle,
        bio: "Former chief prototype test pilot for Apex Bio-Cybernetics who fled with classified neural interface telemetry. Possesses lethal precision targeting, vast credit reserves, and advanced electronic warfare tools."
    },
    bg_scavenger_veteran: {
        id: "bg_scavenger_veteran",
        title: "Scavenger Asteroid Veteran",
        default_name: "Cmdr. 'Rusty' Briggs",
        default_callsign: "RUST-HOUND",
        portrait_asset: spr_portrait_cruz,
        faction_standings: { faction_c: 15, faction_a: -10, faction_b: 0 },
        starting_credits: 80000,
        starting_materials: { "mat_titanium": 60, "mat_tungsten": 10, "mat_tritium": 10 },
        starting_trait: "Scrap Harvester",
        trait_desc: "+25% Battlefield Alloy Salvage Yield, +15% Mech Armor Durability.",
        starting_mech_id: "bp_ms_artillery",
        starter_mech_name: "Tread-Artillery Brawler",
        starter_mech_type: "hyena",
        starter_mech_sprite: spr_ms_custom_tread_artillery_idle,
        bio: "Survived a decade in the lawless asteroid belt scrapyards assembling deadly franken-mechs from military battle wreckage. Boasts unmatched salvage recycling efficiency and indestructible armor hulls."
    }
};

player_commander = {
    id: "player_commander_01",
    background_id: "bg_terran_officer",
    background_title: "Ex-Terran Coalition Officer",
    callsign: "VANGUARD",
    name: "Player",
    portrait_asset: spr_portrait_commander_silhouette,
    rank: "Commander",
    pmc_name: "Iron Ridge Dynamics",
    flagship_name: "Pre-War Dreadnought Hephaestus",
    trait: "Artillery Spotter",
    trait_desc: "+10% Kinetic Cannon DMG, Tactical Orbital Shelling Call-in.",
    starter_mech_name: "GHA-07 Ironclad",
    starter_mech_type: "ironclad",
    starter_mech_sprite: spr_ms_custom_biped_heavy_idle,
    background: "Decorated veteran of the Jovian border wars who resigned in protest against unprovoked mineral levies.",
    leadership: 9,
    tactics: 9,
    morale: 100
};

build_player_commander_roster_entry = function() {
    var _pc = (variable_instance_exists(id, "player_commander") && is_struct(player_commander)) ? player_commander : {};
    var _cname = variable_struct_get(_pc, "name") ?? "Player";
    var _ccall = variable_struct_get(_pc, "callsign") ?? "VANGUARD";
    var _cport = variable_struct_get(_pc, "portrait_asset") ?? spr_portrait_commander_silhouette;
    if (!is_numeric(_cport) || !sprite_exists(_cport)) _cport = spr_portrait_commander_silhouette;
    var _cstats = variable_struct_get(_pc, "stats");
    var _acc = 88;
    var _ref = 75;
    var _mor = 100;
    if (is_struct(_cstats)) {
        _acc = max(78, variable_struct_get(_cstats, "gunnery") ?? 88);
        _ref = max(72, variable_struct_get(_cstats, "evasion") ?? 75);
    }
    return {
        id: "player_commander",
        character_id: "player_commander",
        is_player_commander: true,
        name: _cname,
        callsign: _ccall,
        portrait: _cport,
        rank: "Commander",
        rank_idx: 2,
        level: 1,
        unspent_stat_points: 0,
        combat_stat: 9,
        tactics_stat: 9,
        accuracy: _acc,
        reflexes: _ref,
        morale: _mor,
        gunnery: _acc,
        reflex: _ref,
        resolve: _mor,
        salary_daily: 0,
        is_deployed: false,
        is_alive: true,
        status: "ACTIVE",
        recovery_days: 0,
        recovery_days_left: 0,
        kills: 0,
        sorties: 0,
        fatigue: 0,
        xp: 0,
        rank_perks: [],
        mutated_traits: []
    };
};

sync_commander_roster_entry = function() {
    if (!variable_instance_exists(id, "facilities") || !is_struct(facilities)) return;
    if (!variable_struct_exists(facilities, "roster_pilots") || !is_array(facilities.roster_pilots)) {
        facilities.roster_pilots = [];
    }
    var _fresh = build_player_commander_roster_entry();
    var _found_idx = -1;
    for (var _ci = 0; _ci < array_length(facilities.roster_pilots); _ci++) {
        var _rp = facilities.roster_pilots[_ci];
        if (!is_struct(_rp)) continue;
        if ((variable_struct_get(_rp, "is_player_commander") ?? false) || (variable_struct_get(_rp, "id") ?? "") == "player_commander") {
            _found_idx = _ci;
            break;
        }
    }
    if (_found_idx >= 0) {
        var _cur = facilities.roster_pilots[_found_idx];
        variable_struct_set(_cur, "id", "player_commander");
        _cur.character_id = "player_commander";
        _cur.is_player_commander = true;
        _cur.name = _fresh.name;
        _cur.callsign = _fresh.callsign;
        _cur.portrait = _fresh.portrait;
        _cur.rank = "Operator";
        _cur.rank_idx = 2;
        _cur.combat_stat = _fresh.combat_stat;
        _cur.tactics_stat = _fresh.tactics_stat;
        _cur.accuracy = _fresh.accuracy;
        _cur.reflexes = _fresh.reflexes;
        _cur.morale = _fresh.morale;
        _cur.gunnery = _fresh.gunnery;
        _cur.reflex = _fresh.reflex;
        _cur.resolve = _fresh.resolve;
        _cur.salary_daily = 0;
        _cur.is_alive = true;
    } else {
        array_insert(facilities.roster_pilots, 0, _fresh);
    }
    player_pilots = facilities.roster_pilots;
};

apply_commander_background = function(_bg_id, _custom_name, _custom_callsign, _custom_portrait) {
    if (!variable_struct_exists(commander_backgrounds, _bg_id)) _bg_id = "bg_terran_officer";
    var _bg = variable_struct_get(commander_backgrounds, _bg_id);
    
    player_commander.background_id = _bg_id;
    player_commander.background_title = _bg.title;
    player_commander.name = (_custom_name != "") ? _custom_name : _bg.default_name;
    player_commander.callsign = (_custom_callsign != "") ? _custom_callsign : _bg.default_callsign;
    player_commander.portrait_asset = (_custom_portrait != -1 && sprite_exists(_custom_portrait)) ? _custom_portrait : _bg.portrait_asset;
    player_commander.trait = _bg.starting_trait;
    player_commander.trait_desc = _bg.trait_desc;
    player_commander.background = _bg.bio;
    player_commander.starter_mech_name = _bg.starter_mech_name;
    player_commander.starter_mech_type = _bg.starter_mech_type;
    player_commander.starter_mech_sprite = _bg.starter_mech_sprite;
    
    // Set funds & starting raw materials
    funds = _bg.starting_credits;
    if (variable_struct_exists(_bg, "starting_materials") && variable_instance_exists(id, "inventory") && variable_struct_exists(inventory, "raw_materials")) {
        var _mkeys = variable_struct_get_names(_bg.starting_materials);
        for (var m = 0; m < array_length(_mkeys); m++) {
            var _mk = _mkeys[m];
            var _amt = variable_struct_get(_bg.starting_materials, _mk);
            variable_struct_set(inventory.raw_materials, _mk, _amt);
        }
    }
    
    // Apply initial Faction Standing Modifiers
    if (instance_exists(obj_FactionManager) && variable_struct_exists(_bg, "faction_standings")) {
        var _fkeys = variable_struct_get_names(_bg.faction_standings);
        for (var f = 0; f < array_length(_fkeys); f++) {
            var _fid = _fkeys[f];
            var _mod = variable_struct_get(_bg.faction_standings, _fid);
            obj_FactionManager.modify_standing(_fid, _mod);
        }
    }
    
    has_completed_dossier = true;
    has_completed_intro = false;
boarding_defense_pending = false;
    prologue_active = true;
    
    // Configure Prologue Combat Context
    active_combat_context = {
        is_prologue: true,
        sector_id: "prologue_ambush",
        sector_name: "Cascadia Outpost SEC-00",
        region: "EARTH",
        subregion: "Emergency Relay Bunker",
        controlling_faction: "faction_c",
        defense_rating: 25,
        garrison_unit: "Unmarked Syndicate Raiders",
        is_invasion: false,
        origin_base_id: "earth_cascadia_driver",
        commander_mech_type: _bg.starter_mech_type,
        commander_mech_name: _bg.starter_mech_name,
        commander_mech_sprite: _bg.starter_mech_sprite
    };
    sync_commander_roster_entry();
};

apply_salvager_origin = function(_past_idx, _rig_idx, _code_idx, _beacon_idx, _portrait_asset, _callsign) {
    var _past_titles = [
        "Void Scrapper // Ex-Terran Mutineer",
        "Void Scrapper // Escaped Jovian Miner",
        "Void Scrapper // Cybernetics Fugitive",
        "Void Scrapper // Born to the Rust"
    ];
    
    // Core Pilot Attributes calculation
    var _gun = 40;
    var _eva = 40;
    var _mel = 40;
    var _eng = 40;
    
    // Past modifier
    if (_past_idx == 0) { _gun += 15; _eva -= 5; }
    else if (_past_idx == 1) { _eva += 15; _eng += 5; }
    else if (_past_idx == 2) { _gun += 10; _eng += 10; }
    else { _mel += 10; _eng += 15; }
    
    // Rig Specialization modifier
    if (_rig_idx == 0) { _gun += 10; _mel += 10; }
    else if (_rig_idx == 1) { _eva += 15; _gun += 5; }
    else if (_rig_idx == 2) { _gun += 20; _mel -= 5; }
    else { _mel += 15; _eng += 10; }
    
    // Signature Perks from Combat Instinct
    var _perk_ids = ["perk_point_blank", "perk_chaff_decoy", "perk_smuggler", "perk_scrappers_eye"];
    var _perk_names = ["Point-Blank Specialist", "Chaff Decoy", "Smuggler Contacts", "Scrapper's Eye"];
    var _perk_descs = [
        "+20% Close-Range Kinetic DMG and instant Melee Counter-Attack opportunity.",
        "+25% Evasion vs guided missiles and +1 free thruster dash AP per round.",
        "+15% Sell Value on salvaged components, Black Market trade unlocked, +15,000 Cr upfront.",
        "+25% Battlefield Salvage and raw ore recovery from wrecks, -20% Repair costs."
    ];
    
    player_commander.background_id = "salvager_custom";
    player_commander.background_title = _past_titles[_past_idx];
    player_commander.name = (_callsign != "") ? ("Scrapper " + _callsign) : "Scrapper Shadow";
    player_commander.callsign = (_callsign != "") ? _callsign : "RUST-1";
    player_commander.portrait_asset = (_portrait_asset != -1 && sprite_exists(_portrait_asset)) ? _portrait_asset : spr_portrait_commander_silhouette;
    
    // Assign stats & signature perk
    player_commander.stats = {
        gunnery: _gun,
        evasion: _eva,
        melee: _mel,
        engineering: _eng
    };
    player_commander.perk_id = _perk_ids[_code_idx];
    player_commander.perk_name = _perk_names[_code_idx];
    player_commander.perk_desc = _perk_descs[_code_idx];
    player_commander.trait = _perk_names[_code_idx];
    player_commander.trait_desc = _perk_descs[_code_idx];
    
    // The Historic Genesis Prototype (Fixed Frame)
    player_commander.starter_mech_name = "GHA-00 Genesis Prototype";
    player_commander.starter_mech_type = "ironclad";
    player_commander.starter_mech_sprite = spr_ms_custom_biped_heavy_idle;
    player_commander.background = "Operating from a battered salvage tug on the fringes of the Cascadia asteroid graveyard. Survived on stripped hulls and rusted components before intercepting the dying distress beacon of the USN-X Hephaestus.";
    
    // Starting funds & raw materials
    funds = (_code_idx == 2) ? 65000 : 50000;
    if (_beacon_idx == 2) funds += 15000;
    
    if (variable_instance_exists(id, "inventory") && variable_struct_exists(inventory, "raw_materials")) {
        inventory.raw_materials.mat_tungsten = (_past_idx == 0 || _beacon_idx == 0) ? 8 : 6; // A-235: lean start (mine nodes for more)
        inventory.raw_materials.mat_titanium = (_past_idx == 3 || _beacon_idx == 1) ? 30 : 15;
        inventory.raw_materials.mat_syn_flux = (_past_idx == 2) ? 12 : 5;
    }
    
    // Faction Standing biases
    if (instance_exists(obj_FactionManager)) {
        if (_past_idx == 0) { obj_FactionManager.modify_standing("faction_a", -10); obj_FactionManager.modify_standing("faction_b", 10); }
        else if (_past_idx == 1) { obj_FactionManager.modify_standing("faction_b", 15); obj_FactionManager.modify_standing("faction_a", -10); }
        else if (_past_idx == 2) { obj_FactionManager.modify_standing("faction_d", -15); obj_FactionManager.modify_standing("faction_c", 10); }
        else { obj_FactionManager.modify_standing("faction_c", 15); }
    }
    
    has_completed_dossier = true;
    has_completed_intro = false;
boarding_defense_pending = false;
    prologue_active = true;
    
    active_combat_context = {
        is_prologue: true,
        sector_id: "prologue_ambush",
        sector_name: "Derelict Dreadnought Hangar Threshold",
        region: "EARTH",
        subregion: "Lagrange Point 5 Graveyard",
        controlling_faction: "faction_c",
        defense_rating: 25,
        garrison_unit: "Corsair Raider Squadron",
        is_invasion: false,
        origin_base_id: "earth_cascadia_driver",
        commander_mech_type: "ironclad",
        commander_mech_name: "GHA-00 Genesis Prototype",
        commander_mech_sprite: spr_ms_custom_biped_heavy_idle
    };
    sync_commander_roster_entry();
};

select_commander = function(_gender_type) {
    if (_gender_type == "female") apply_commander_background("bg_colony_guerrilla", "", "", spr_portrait_commander_female);
    else if (_gender_type == "silhouette") apply_commander_background("bg_zaibatsu_defector", "", "", spr_portrait_commander_silhouette);
    else apply_commander_background("bg_terran_officer", "", "", spr_portrait_commander_male);
};

set_foundry_lineage = function(_lineage_idx) {
    foundry_lineage = clamp(_lineage_idx, 0, 2);
    has_calibrated_foundry = true;

    var _lin_sprites = [spr_ms_pmc_aegis_visor, spr_ms_pmc_colossus_forge, spr_ms_pmc_stratos_vector];
    var _lin_names   = ["Aegis Visor Doctrine", "Colossus Heavy Forge Doctrine", "Stratos Vector Doctrine"];
    var _lin_types   = ["pmc_aegis_visor", "pmc_colossus_forge", "pmc_stratos_vector"];
    var _chosen_spr  = _lin_sprites[foundry_lineage];

    if (variable_instance_exists(id, "player_commander") && is_struct(player_commander)) {
        player_commander.foundry_lineage = foundry_lineage;
        player_commander.starter_mech_sprite = _chosen_spr;
        player_commander.starter_mech_type = _lin_types[foundry_lineage];
        player_commander.starter_mech_name = _lin_names[foundry_lineage] + " [PMC-01]";
    }
    if (variable_instance_exists(id, "active_combat_context") && is_struct(active_combat_context)) {
        active_combat_context.commander_mech_sprite = _chosen_spr;
        active_combat_context.commander_mech_type = _lin_types[foundry_lineage];
    }
    if (variable_struct_exists(inventory, "deployable_mechs") && is_array(inventory.deployable_mechs) && array_length(inventory.deployable_mechs) > 0) {
        var _st_m = inventory.deployable_mechs[0];
        if (is_struct(_st_m) && (variable_struct_get(_st_m, "is_starter_frame") == true || variable_struct_get(_st_m, "id") == "ms_salvager_starter_01")) {
            _st_m.sprite_asset = _chosen_spr;
            _st_m.lineage_idx = foundry_lineage;
            _st_m.chassis_id = _lin_types[foundry_lineage];
            _st_m.chassis_type = _lin_types[foundry_lineage];
            _st_m.mech_type = _lin_types[foundry_lineage];
        }
    }
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.assembly_frame_idx = foundry_lineage;
    }

    // Standard-Issue Starter Trio: Type-90 MG + Type-1 Heat Axe + Type-1 Ballistic Buckler
    foundry_starter_kit = ["wp_starter_mg_90", "wp_heat_hawk", "sld_ballistic_buckler"];

    if (instance_exists(obj_DebugManager)) {
        obj_DebugManager.builder_lineage_idx = foundry_lineage;
    }
};

has_completed_intro = false;
boarding_defense_pending = false;

// 3e. Operation Groundwork: 4-Step Guided Forge Onboarding Cadre
has_completed_tutorial = false;
tutorial_step = 0; // 0: Pre-Pirate Boarding Defense, 1: Mine Ore, 2: Forge Alloy, 3: Build Mech in Hangar, 4: Submit New Suit to Faction Trial, >= 5: Complete
tutorial_active = true;

advance_tutorial_step = function(_target_step = -1) {
    if (_target_step >= 0) {
        tutorial_step = max(tutorial_step, _target_step);
    } else {
        tutorial_step += 1;
    }
    if (tutorial_step >= 5) {
        has_completed_tutorial = true;
        tutorial_active = false;
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("* FORGE OS COMMISSION CONFIRMED! ALL COMMAND DECKS UNLOCKED *", make_color_rgb(60, 240, 140));
        }
        scr_audio_play_ui("confirm");
    } else {
        scr_audio_play_ui("confirm");
    }
};

skip_tutorial = function(_grant_starter = false) {
    tutorial_step = 5;
    has_completed_intro = true;
    has_completed_dossier = true;
    has_completed_prologue = true;
    has_calibrated_foundry = true;
    has_completed_tutorial = true;
    tutorial_active = false;
    boarding_defense_pending = false;
    sync_commander_roster_entry();
    if (_grant_starter && variable_struct_exists(inventory, "deployable_mechs") && array_length(inventory.deployable_mechs) == 0) {
        array_push(inventory.deployable_mechs, {
            id: "ms_salvager_starter_01", blueprint_id: "bp_ms_aegis_visor_01",
            callsign: "HEPHAESTUS-01", name: "MS-01 Hephaestus Reserve", class: "Medium Tactical",
            chassis_type: "pmc_aegis_visor", chassis_id: "pmc_aegis_visor", mech_type: "pmc_aegis_visor",
            lineage_idx: 0, sprite_asset: spr_ms_pmc_aegis_visor,
            alloy_id: "alloy_vanguard_comp", alloy_name: "Vanguard Composite",
            quality_grade: "C", locked_grade: "C", spec_type: "PROTOTYPE",
            is_starter_frame: true, is_commander_flagship: true, exclusive_faction_id: "", exclusivity_turns_left: 0,
            propulsion_id: "prop_std_biped", assigned_pilot: "Unassigned", status: "READY",
            current_condition_pct: 1.0, max_hp: 680, cur_hp: 680, armor_rating: 680,
            power_output: 12, speed: 50, speed_rating: 50, weapon_damage: 110, max_ap: 7, combat_rating: 280,
            weapons: ["wp_starter_mg_90", "wp_heat_hawk", "sld_ballistic_buckler"],
            part_composition: {
                head: { id: "hd_vanguard_01", name: "HD-01 Vanguard Target-Lock" },
                core: { id: "tr_aegis_03", name: "TR-03 Aegis Balanced Core" },
                weapon: { id: "wp_starter_mg_90", name: "90mm Machine Gun", damage: 80 }
            },
            pilot_name: "", custom_paint_color: c_white, kills: 0, sorties_survived: 0
        });
        sync_sortie_ids();
    } else if (variable_struct_exists(inventory, "deployable_mechs")) {
        for (var _smi = 0; _smi < array_length(inventory.deployable_mechs); _smi++) {
            var _sm = inventory.deployable_mechs[_smi];
            if (is_struct(_sm) && (variable_struct_get(_sm, "id") ?? "") == "ms_salvager_starter_01") {
                _sm.is_starter_frame = true;
            }
        }
        sync_sortie_ids();
    }
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.salvager_intro_active = false;
        if (_grant_starter) {
            obj_HQTerminal.active_tab = 3; // Open War Map Sandbox
            obj_HQTerminal.show_toast("SALVAGER INTRO BYPASSED | C-GRADE RESERVE FRAME DEPLOYED!", c_orange);
        } else {
            obj_HQTerminal.show_toast("GUIDE HIDDEN | Forge your own alloy & frame, or exit to auto-deploy C-grade reserve.", c_orange);
        }
    }
    scr_audio_play_location_bgm((instance_exists(obj_HQTerminal) && obj_HQTerminal.active_tab == 0) ? "prototyping" : "hq");
    scr_audio_play_ui("cancel");
};

ensure_empty_hangar_starter = function() {
    if (variable_struct_exists(inventory, "deployable_mechs") && array_length(inventory.deployable_mechs) == 0) {
        skip_tutorial(true);
        return true;
    }
    return false;
};

// 4c. Procedural Competitor R&D Catalog & Lineages (docs/27)
competitor_catalog = {};

init_competitor_catalog = function() {
    competitor_catalog = {
        corp_vhi: {
            id: "corp_vhi",
            name: "Valkyrie Heavy Industries",
            ticker: "VHI",
            branch: choose("BRANCH_A", "BRANCH_B"),
            branch_name: "",
            doctrine: "",
            suits_by_era: {},
            active_line_chassis: undefined,
            has_rare_x_spec: (random(100) < 35.0),
            rare_x_chassis: undefined
        },
        corp_aod: {
            id: "corp_aod",
            name: "Astraea Orbital Dynamics",
            ticker: "AOD",
            branch: choose("BRANCH_A", "BRANCH_B"),
            branch_name: "",
            doctrine: "",
            suits_by_era: {},
            active_line_chassis: undefined,
            has_rare_x_spec: (random(100) < 35.0),
            rare_x_chassis: undefined
        },
        corp_rust: {
            id: "corp_rust",
            name: "Rustworks Salvage Cartel",
            ticker: "RUST",
            branch: choose("BRANCH_A", "BRANCH_B"),
            branch_name: "",
            doctrine: "",
            suits_by_era: {},
            active_line_chassis: undefined,
            has_rare_x_spec: (random(100) < 35.0),
            rare_x_chassis: undefined
        },
        corp_hats: {
            id: "corp_hats",
            name: "Hyperion Advanced Tactical Systems",
            ticker: "HATS",
            branch: choose("BRANCH_A", "BRANCH_B"),
            branch_name: "",
            doctrine: "",
            suits_by_era: {},
            active_line_chassis: undefined,
            has_rare_x_spec: (random(100) < 35.0),
            rare_x_chassis: undefined
        }
    };

    // Populate Valkyrie R&D Branch
    var _vhi = competitor_catalog.corp_vhi;
    if (_vhi.branch == "BRANCH_A") {
        _vhi.branch_name = "Tungsten Citadel Doctrine";
        _vhi.doctrine = "Impenetrable frontal kinetic armor & stationary siege artillery";
        _vhi.suits_by_era = {
            era_1: { id: "TCM-03", name: "TCM-03 Bulwark", armor: 1620, power: 8, speed: 38, combat: 380, class: "Line Defense", primary_weapon: "90mm Rifled Cannon" },
            era_2: { id: "GHA-07", name: "GHA-07 Ironclad", armor: 2480, power: 12, speed: 45, combat: 480, class: "Assault Wall", primary_weapon: "Type-77 120mm Autocannon" },
            era_3: { id: "GHA-08", name: "GHA-08 Ironclad Bastion", armor: 3200, power: 15, speed: 40, combat: 590, class: "Heavy Bastion", primary_weapon: "Twin 150mm Siege Howitzer" },
            era_4: { id: "TCX-11", name: "TCX-11 Behemoth Mk.IV", armor: 4800, power: 22, speed: 35, combat: 720, class: "Heavy Dreadnought", primary_weapon: "Dual 400mm Hyper-Rail Batteries" }
        };
        _vhi.rare_x_chassis = { id: "VHI-X01", name: "VHI-X01 'Goliath Prime'", armor: 5400, power: 24, speed: 32, combat: 810, class: "Prototype Juggernaut", primary_weapon: "Supercritical Kinetic Ram" };
    } else {
        _vhi.branch_name = "Mobile Blitzkrieg Doctrine";
        _vhi.doctrine = "Tracked trench stormers & continuous feed rotary cannons";
        _vhi.suits_by_era = {
            era_1: { id: "VHI-01", name: "VHI Centurion Scout", armor: 1450, power: 9, speed: 55, combat: 390, class: "Light Blitz", primary_weapon: "40mm Twin Autocannon" },
            era_2: { id: "VHI-02", name: "VHI Centurion Assault", armor: 2200, power: 14, speed: 62, combat: 510, class: "Medium Striker", primary_weapon: "GAU-88 Rotary Heavy Vulcan" },
            era_3: { id: "VHI-03", name: "VHI Warhammer Breaker", armor: 2950, power: 18, speed: 58, combat: 620, class: "Heavy Stormer", primary_weapon: "Quad Rotary Shredder Cannon" },
            era_4: { id: "VHI-04", name: "VHI Titan Dreadnought", armor: 4300, power: 26, speed: 52, combat: 760, class: "Assault Dreadnought", primary_weapon: "Cyclic 200mm Autocannon Battery" }
        };
        _vhi.rare_x_chassis = { id: "VHI-X02", name: "VHI-X02 'Colossus Blitz'", armor: 4700, power: 28, speed: 60, combat: 830, class: "Prototype Breaker", primary_weapon: "Twin 50mm Continuous Chaingun" };
    }

    // Populate Astraea R&D Branch
    var _aod = competitor_catalog.corp_aod;
    if (_aod.branch == "BRANCH_A") {
        _aod.branch_name = "Coherent Energy Monopoly";
        _aod.doctrine = "Spinal particle beam accelerators & prism energy screen barriers";
        _aod.suits_by_era = {
            era_1: { id: "OCM-04", name: "OCM-04 Sylph", armor: 1180, power: 14, speed: 110, combat: 410, class: "Light Interceptor", primary_weapon: "Particle Carbine" },
            era_2: { id: "AET-01", name: "AET-01 Aether", armor: 1580, power: 16, speed: 120, combat: 510, class: "Energy Striker", primary_weapon: "Coherent Beam Pulse Rifle" },
            era_3: { id: "OCA-07", name: "OCA-07 Helios Arbalest", armor: 1850, power: 22, speed: 115, combat: 620, class: "Spinal Beam Sniper", primary_weapon: "Heavy Spinal Beam Accelerator" },
            era_4: { id: "OCX-15", name: "OCX-15 Seraphim Trans-Am", armor: 2900, power: 30, speed: 135, combat: 780, class: "Supercritical Dominator", primary_weapon: "Dual Hyper-Beam Cannons" }
        };
        _aod.rare_x_chassis = { id: "AOD-X01", name: "AOD-X01 'Solarion Phoenix'", armor: 3200, power: 34, speed: 140, combat: 850, class: "Prototype Dominator", primary_weapon: "Linear Vector Plasma Lance" };
    } else {
        _aod.branch_name = "Micro-G Vector Acrobatics";
        _aod.doctrine = "3D omni-directional vernier matrix & high-frequency plasma blades";
        _aod.suits_by_era = {
            era_1: { id: "AOD-01", name: "AOD Vector Dart", armor: 1050, power: 15, speed: 125, combat: 420, class: "Light Skirmisher", primary_weapon: "Twin Thermal Needles" },
            era_2: { id: "AOD-02", name: "AOD Mirage Skirmisher", armor: 1420, power: 18, speed: 135, combat: 530, class: "Vector Striker", primary_weapon: "High-Frequency Plasma Saber" },
            era_3: { id: "AOD-03", name: "AOD Valkyrie Wing", armor: 1750, power: 24, speed: 145, combat: 640, class: "Acrobatic Duelist", primary_weapon: "Twin Beam Naginata" },
            era_4: { id: "AOD-04", name: "AOD Chronos Interceptor", armor: 2600, power: 32, speed: 160, combat: 800, class: "Omni-Vector Ace", primary_weapon: "Relativistic Phase Blades" }
        };
        _aod.rare_x_chassis = { id: "AOD-X02", name: "AOD-X02 'Astraea Seraph'", armor: 2800, power: 36, speed: 175, combat: 880, class: "Prototype Interceptor", primary_weapon: "Chrono-Phase Beam Claws" };
    }

    // Populate Rustworks R&D Branch
    var _rust = competitor_catalog.corp_rust;
    if (_rust.branch == "BRANCH_A") {
        _rust.branch_name = "Molten Scrap Demolition";
        _rust.doctrine = "Converted ore refinery slag mortars & incendiary cluster bombs";
        _rust.suits_by_era = {
            era_1: { id: "SCR-05", name: "SCR-05 Marauder", armor: 1350, power: 8, speed: 65, combat: 360, class: "Pirate Raider", primary_weapon: "90mm Shrapnel Gun" },
            era_2: { id: "SCR-12", name: "SCR-12 Hyena", armor: 1720, power: 10, speed: 75, combat: 440, class: "Scav Raider", primary_weapon: "Flak Scattergun" },
            era_3: { id: "SCA-14", name: "SCA-14 Slag-Lobber", armor: 2250, power: 14, speed: 70, combat: 540, class: "Scrap Mortar", primary_weapon: "Molten Slag Catapult" },
            era_4: { id: "SCX-19", name: "SCX-19 Chimera Apex", armor: 3800, power: 20, speed: 78, combat: 710, class: "Hybrid Behemoth", primary_weapon: "Stolen Siege Railcannon" }
        };
        _rust.rare_x_chassis = { id: "RST-X01", name: "RST-X01 'Slag Titan'", armor: 4400, power: 22, speed: 65, combat: 790, class: "Prototype Demolisher", primary_weapon: "Thermal Slag Geyser" };
    } else {
        _rust.branch_name = "Overclocked Pirate Brawlers";
        _rust.doctrine = "Overpowered diesel-fusion cores & hydraulic wrecking cleavers";
        _rust.suits_by_era = {
            era_1: { id: "RST-01", name: "SCR Junk Ripper", armor: 1200, power: 10, speed: 80, combat: 370, class: "Light Brawler", primary_weapon: "Serrated Scrap Saw" },
            era_2: { id: "RST-02", name: "SCR Reaver Raider", armor: 1650, power: 13, speed: 90, combat: 470, class: "Medium Charger", primary_weapon: "Hydraulic Breaching Ram" },
            era_3: { id: "RST-03", name: "RST Blood Hound", armor: 2100, power: 18, speed: 95, combat: 580, class: "Heavy Berserker", primary_weapon: "Dual Crushing Shears" },
            era_4: { id: "RST-04", name: "RST Hellion Warlord", armor: 3400, power: 26, speed: 100, combat: 740, class: "Warlord Juggernaut", primary_weapon: "Spinal Kinetic Cleaver" }
        };
        _rust.rare_x_chassis = { id: "RST-X02", name: "RST-X02 'Junk Leviathan'", armor: 4100, power: 30, speed: 88, combat: 820, class: "Prototype Leviathan", primary_weapon: "Quad Wrecking Piles" };
    }

    // Populate Hyperion R&D Branch
    var _hats = competitor_catalog.corp_hats;
    if (_hats.branch == "BRANCH_A") {
        _hats.branch_name = "Cybernetic Neural-Drive";
        _hats.doctrine = "Transhuman brain-machine sync & predictive quantum combat AI";
        _hats.suits_by_era = {
            era_1: { id: "ZM-06", name: "ZM-06 Ronin", armor: 1250, power: 12, speed: 85, combat: 420, class: "Corporate Security", primary_weapon: "High-Frequency Vibro-Blade" },
            era_2: { id: "ZAI-03", name: "ZAI-03 Muramasa", armor: 1610, power: 18, speed: 95, combat: 560, class: "Cyber-Striker", primary_weapon: "Muramasa Plasma Katana" },
            era_3: { id: "ZMA-15", name: "ZMA-15 Raiden", armor: 1780, power: 24, speed: 100, combat: 670, class: "Precision Sniper", primary_weapon: "Hyper-Velocity Railgun" },
            era_4: { id: "ZX-22", name: "ZX-22 Susanoo Cyber-Drive", armor: 2750, power: 34, speed: 125, combat: 820, class: "Transhuman Godframe", primary_weapon: "Relativistic Tachyon Sabers" }
        };
        _hats.rare_x_chassis = { id: "HATS-X01", name: "HATS-X01 'Zero Muramasa'", armor: 3100, power: 38, speed: 135, combat: 910, class: "Prototype Cyber-Frame", primary_weapon: "Quantum Singularity Blade" };
    } else {
        _hats.branch_name = "Thermo-Optic Infiltration";
        _hats.doctrine = "Active light-bending camouflage & silent magnetic accelerators";
        _hats.suits_by_era = {
            era_1: { id: "HATS-01", name: "HATS Shadow Scout", armor: 1100, power: 13, speed: 95, combat: 430, class: "Stealth Scout", primary_weapon: "Suppressed Gauss Needle" },
            era_2: { id: "HATS-02", name: "HATS Specter Infiltrator", armor: 1520, power: 20, speed: 105, combat: 580, class: "Ghost Striker", primary_weapon: "Silent Mag-Sniper" },
            era_3: { id: "HATS-03", name: "HATS Phantom Recon", armor: 1720, power: 26, speed: 112, combat: 690, class: "EW Infiltrator", primary_weapon: "Disruptor Beam Pistol" },
            era_4: { id: "HATS-04", name: "HATS Shadow Raven", armor: 2550, power: 35, speed: 130, combat: 830, class: "Stealth Assassin", primary_weapon: "Phase-Cloaked Thermal Lance" }
        };
        _hats.rare_x_chassis = { id: "HATS-X02", name: "HATS-X02 'Eclipse Ghost'", armor: 2900, power: 40, speed: 145, combat: 920, class: "Prototype Infiltrator", primary_weapon: "Null-Trace Plasma Sniper" };
    }

    update_competitors_for_new_era();
};


// =============================================================================
// CONVENTIONAL VEHICLES REGISTRY & THE PROMETHEUS PROTOCOL (doc 38)
// =============================================================================
conventional_vehicles = [];
load_conventional_vehicles = function() {
    var _paths = ["datafiles/conventional_vehicles.json", "conventional_vehicles.json"];
    for (var p = 0; p < array_length(_paths); p++) {
        if (file_exists(_paths[p])) {
            try {
                var _buf = buffer_load(_paths[p]);
                var _str = buffer_read(_buf, buffer_string);
                buffer_delete(_buf);
                var _data = json_parse(_str);
                if (is_struct(_data) && variable_struct_exists(_data, "vehicles")) {
                    conventional_vehicles = _data.vehicles;
                    show_debug_message("[obj_GameManager] Loaded " + string(array_length(conventional_vehicles)) + " conventional vehicles from " + _paths[p]);
                    return;
                }
            } catch (_ex) {
                show_debug_message("[obj_GameManager] Error loading conventional vehicles: " + string(_ex));
            }
        }
    }
};
load_conventional_vehicles();

get_conventional_vehicle = function(_id) {
    for (var v = 0; v < array_length(conventional_vehicles); v++) {
        if (conventional_vehicles[v].id == _id) return conventional_vehicles[v];
    }
    return undefined;
};

trigger_mobile_suit_revolution = function(_mech_struct) {
    if (first_mobile_suit_deployed) return;
    first_mobile_suit_deployed = true;
    timeline_era = 1;
    timeline_era_name = "ERA I: THE FIRST MOVER CATALYST";
    reverse_engineering_unlocked = true;

    var _m_call = (is_struct(_mech_struct) && variable_struct_exists(_mech_struct, "callsign")) ? _mech_struct.callsign : "Alpha-01 'WARHAMMER'";

    array_push(last_turn_events, "! THE PROMETHEUS CATALYST: Mobile Suit (" + _m_call + ") publicly deployed in combat!");
    array_push(last_turn_events, "! DIPLOMATIC EMBARGO LIFTED: All Superpowers halt hostility to bid for player arms contracts!");
    array_push(last_turn_events, "! 365-DAY ARMS RACE TRIGGERED: Rival defense contractors scramble to reverse-engineer our frame!");

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("THE REVOLUTION: First Mobile Suit Deployed!", c_lime);
    }

    if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "on_mobile_suit_revolution")) {
        obj_FactionManager.on_mobile_suit_revolution();
    }
};

update_competitors_for_new_era = function() {
    var _era_key = "era_" + string(timeline_era);
    var _corps = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
    for (var c = 0; c < 4; c++) {
        var _cid = _corps[c];
        var _cp = variable_struct_get(competitor_catalog, _cid);
        var _rc_chk = variable_struct_exists(rival_corporations, _cid) ? variable_struct_get(rival_corporations, _cid) : undefined;
        var _is_elim = (is_struct(_rc_chk) && ((variable_struct_get(_rc_chk, "is_acquired") ?? false) || (variable_struct_get(_rc_chk, "is_destroyed") ?? false))) || (variable_struct_get(_cp, "is_eliminated") ?? false);
        if (_is_elim) {
            _cp.is_eliminated = true;
            continue;
        }
        if (variable_struct_exists(_cp.suits_by_era, _era_key)) {
            _cp.active_line_chassis = variable_struct_get(_cp.suits_by_era, _era_key);
            if (variable_struct_exists(rival_corporations, _cid)) {
                variable_struct_get(rival_corporations, _cid).flagship_chassis = _cp.active_line_chassis.name;
            }
        } else {
            _cp.active_line_chassis = undefined;
            if (variable_struct_exists(rival_corporations, _cid)) {
                variable_struct_get(rival_corporations, _cid).flagship_chassis = "None (Reverse-Engineering...)";
            }
        }
    }
};

evaluate_timeline_progression = function() {
    var _old_era = timeline_era;

    // In Era 0, timeline stays conventional until player deploys their Mobile Suit
    if (!first_mobile_suit_deployed) {
        timeline_era = 0;
        timeline_era_name = "ERA 0: CONVENTIONAL STEEL & JET FUEL";
        return;
    }

    // Stage 3 Balance: Punchy Reverse-Engineering Tick across 4 Rival Megacorps (~3.5%-5.0% per turn -> Rival MS rollout ~Turn 18-24!)
    if (reverse_engineering_unlocked) {
        var _corps = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
        for (var c = 0; c < 4; c++) {
            var _cid = _corps[c];
            var _rc_re = variable_struct_exists(rival_corporations, _cid) ? variable_struct_get(rival_corporations, _cid) : undefined;
            if (is_struct(_rc_re) && ((variable_struct_get(_rc_re, "is_acquired") ?? false) || (variable_struct_get(_rc_re, "is_destroyed") ?? false))) {
                continue;
            }
            if (is_struct(_rc_re) && (variable_struct_get(_rc_re, "rd_freeze_turns") ?? 0) > 0) {
                continue;
            }
            var _cur_prog = variable_struct_get(reverse_engineering_progress, _cid);
            if (_cur_prog < 100.0) {
                var _re_mult = (variable_instance_exists(id, "has_mutator") && has_mutator("RAPID_ARMS_RACE")) ? 1.8 : 1.0;
                var _delta = (3.6 + random_range(0.0, 1.4)) * _re_mult;
                _cur_prog = min(100.0, _cur_prog + _delta);
                variable_struct_set(reverse_engineering_progress, _cid, _cur_prog);
                if (_cur_prog >= 100.0 && is_struct(_rc_re)) {
                    array_push(last_turn_events, "! ARMS REPLICATION: " + _rc_re.name + " rolled out their first reverse-engineered Mobile Suit!");
                    if (instance_exists(obj_HQTerminal)) {
                        obj_HQTerminal.show_toast("COMPETITOR MS ROLLOUT: " + _rc_re.name + "!", c_red);
                    }
                }
            }
        }
    }

    // Stage 3 Balance: Tight 45-Turn Era 0 -> Era 4 Escalation Curve (also accelerates with PMC Territory Control!)
    var _pmc_ctrl = (instance_exists(obj_FactionManager) && variable_struct_exists(obj_FactionManager.territory_control, "pmc_pct")) ? obj_FactionManager.territory_control.pmc_pct : 0;
    if (current_turn >= 42 || _pmc_ctrl >= 60 || current_cycle_year >= 218) {
        timeline_era = 4;
        timeline_era_name = "ERA IV: APEX CRISIS & ARCHEOTECH";
    } else if (current_turn >= 26 || _pmc_ctrl >= 42 || current_cycle_year >= 216) {
        timeline_era = 3;
        timeline_era_name = "ERA III: TOTAL STRATEGIC WAR";
    } else if (current_turn >= 12 || _pmc_ctrl >= 24 || current_cycle_year >= 215) {
        timeline_era = 2;
        timeline_era_name = "ERA II: INDUSTRIAL ESCALATION";
    } else {
        timeline_era = 1;
        timeline_era_name = "ERA I: THE FIRST MOVER CATALYST";
    }

    if (timeline_era != _old_era) {
        array_push(last_turn_events, "! TIMELINE TECH ADVANCEMENT: Sol System enters " + timeline_era_name + "!");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("TECH ADVANCEMENT: " + timeline_era_name + "!", c_yellow);
        }
        update_competitors_for_new_era();

        // Trigger Era II-IV Escalation VN Episodes (once per era)
        if (!scr_vn_is_active()) {
            if (timeline_era == 2 && !variable_instance_exists(self, "has_seen_era2_vn")) {
                has_seen_era2_vn = true;
                scr_vn_start_episode("ep_era2_industrial_escalation");
            } else if (timeline_era == 3 && !variable_instance_exists(self, "has_seen_era3_vn")) {
                has_seen_era3_vn = true;
                scr_vn_start_episode("ep_era3_total_strategic_war");
            } else if (timeline_era == 4 && !variable_instance_exists(self, "has_seen_era4_vn")) {
                has_seen_era4_vn = true;
                scr_vn_start_episode("ep_era4_apex_crisis");
            }
        }
    }
};

evaluate_corporate_random_events = function() {
    if (!is_undefined(active_event_popup)) return false;
    if (array_length(narrative_events_list) == 0) return false;

    // 14% chance per turn to trigger an event
    if (random(100) < 14.0) {
        var _rand_idx = irandom(array_length(narrative_events_list) - 1);
        trigger_event_by_id(narrative_events_list[_rand_idx].id);
        return true;
    }
    return false;
};

// 4. PMC Company Profile
pmc_profile = {
    name: "Iron Ridge Tactical Operations",
    callsign: "IRON_RIDGE",
    banner_color: make_color_rgb(0, 220, 255),
    banner_color_hex: "#00DCFF",
    banner_color_id: "COBALT_CYAN",
    emblem_id: "SHIELD",
    license_tier: 2,
    tier_label: "Tier-2 Mercenary Guild Standard"
};

get_pmc_emblem_catalog = function() {
    return [
        { id: "SHIELD",    label: "AEGIS SHIELD",   short: "SHIELD" },
        { id: "WING",      label: "VALKYRIE WING",  short: "WING" },
        { id: "GEAR",      label: "FORGE GEAR",     short: "GEAR" },
        { id: "CROSSHAIR", label: "TARGET RETICLE", short: "TARGET" },
        { id: "BLADE",     label: "LANCE BLADE",    short: "BLADE" },
        { id: "PHOENIX",   label: "SOLAR PHOENIX",  short: "PHOENIX" }
    ];
};

get_pmc_banner_palettes = function() {
    return [
        { id: "COBALT_CYAN",      label: "COBALT CYAN",      hex: "#00DCFF", color: make_color_rgb(0, 220, 255) },
        { id: "CRIMSON_VANGUARD", label: "CRIMSON VANGUARD", hex: "#EB4646", color: make_color_rgb(235, 70, 70) },
        { id: "SOLAR_GOLD",       label: "SOLAR GOLD",       hex: "#FFCD3C", color: make_color_rgb(255, 205, 60) },
        { id: "EMERALD_AEGIS",    label: "EMERALD AEGIS",    hex: "#46DC8C", color: make_color_rgb(70, 220, 140) },
        { id: "OBSIDIAN_VIOLET",  label: "OBSIDIAN VIOLET",  hex: "#AF6EFF", color: make_color_rgb(175, 110, 255) },
        { id: "RUST_AMBER",       label: "RUST AMBER",       hex: "#F58C32", color: make_color_rgb(245, 140, 50) },
        { id: "TUNGSTEN_STEEL",   label: "TUNGSTEN STEEL",   hex: "#96AFCA", color: make_color_rgb(150, 175, 202) },
        { id: "ARCTIC_FROST",     label: "ARCTIC FROST",     hex: "#DCEBFF", color: make_color_rgb(220, 235, 255) }
    ];
};

ensure_pmc_profile = function() {
    if (!is_struct(pmc_profile)) {
        pmc_profile = {
            name: "Iron Ridge Tactical Operations",
            callsign: "IRON_RIDGE",
            banner_color: make_color_rgb(0, 220, 255),
            banner_color_hex: "#00DCFF",
            banner_color_id: "COBALT_CYAN",
            emblem_id: "SHIELD",
            license_tier: 2,
            tier_label: "Tier-2 Mercenary Guild Standard"
        };
        return pmc_profile;
    }
    if (!variable_struct_exists(pmc_profile, "name") || !is_string(pmc_profile.name) || pmc_profile.name == "") {
        pmc_profile.name = "Iron Ridge Tactical Operations";
    }
    if (!variable_struct_exists(pmc_profile, "license_tier") || !is_numeric(pmc_profile.license_tier)) {
        pmc_profile.license_tier = 2;
    }
    if (!variable_struct_exists(pmc_profile, "tier_label") || !is_string(pmc_profile.tier_label) || pmc_profile.tier_label == "") {
        pmc_profile.tier_label = "Tier-2 Mercenary Guild Standard";
    }
    if (!variable_struct_exists(pmc_profile, "callsign") || !is_string(pmc_profile.callsign)) {
        pmc_profile.callsign = "IRON_RIDGE";
    } else {
        var _cs_chk = string_trim(pmc_profile.callsign);
        if (string_length(_cs_chk) < 2) pmc_profile.callsign = "IRON_RIDGE";
    }
    var _palettes = get_pmc_banner_palettes();
    var _matched = undefined;
    var _cur_bid = variable_struct_exists(pmc_profile, "banner_color_id") ? string(pmc_profile.banner_color_id) : "";
    var _cur_bhex = variable_struct_exists(pmc_profile, "banner_color_hex") ? string_upper(string(pmc_profile.banner_color_hex)) : "";
    for (var _pi = 0; _pi < array_length(_palettes); _pi++) {
        if (_cur_bid != "" && _palettes[_pi].id == _cur_bid) {
            _matched = _palettes[_pi];
            break;
        }
    }
    if (is_undefined(_matched) && _cur_bhex != "") {
        for (var _pj = 0; _pj < array_length(_palettes); _pj++) {
            if (_palettes[_pj].hex == _cur_bhex) {
                _matched = _palettes[_pj];
                break;
            }
        }
    }
    if (is_undefined(_matched)) _matched = _palettes[0];
    pmc_profile.banner_color_id = _matched.id;
    pmc_profile.banner_color_hex = _matched.hex;
    pmc_profile.banner_color = scr_ace_parse_hex_color(_matched.hex);
    var _em_cat = get_pmc_emblem_catalog();
    var _cur_eid = variable_struct_exists(pmc_profile, "emblem_id") ? string_upper(string(pmc_profile.emblem_id)) : "";
    var _em_ok = false;
    for (var _ei = 0; _ei < array_length(_em_cat); _ei++) {
        if (_em_cat[_ei].id == _cur_eid) {
            _em_ok = true;
            break;
        }
    }
    pmc_profile.emblem_id = _em_ok ? _cur_eid : "SHIELD";
    return pmc_profile;
};

set_pmc_emblem = function(_emblem_id) {
    ensure_pmc_profile();
    var _em_cat = get_pmc_emblem_catalog();
    var _eid = string_upper(string(_emblem_id ?? ""));
    for (var _ei = 0; _ei < array_length(_em_cat); _ei++) {
        if (_em_cat[_ei].id == _eid) {
            pmc_profile.emblem_id = _em_cat[_ei].id;
            return true;
        }
    }
    return false;
};

set_pmc_banner_color = function(_palette_id) {
    ensure_pmc_profile();
    var _palettes = get_pmc_banner_palettes();
    for (var _pi = 0; _pi < array_length(_palettes); _pi++) {
        if (_palettes[_pi].id == _palette_id) {
            pmc_profile.banner_color_id = _palettes[_pi].id;
            pmc_profile.banner_color_hex = _palettes[_pi].hex;
            pmc_profile.banner_color = scr_ace_parse_hex_color(_palettes[_pi].hex);
            return true;
        }
    }
    return false;
};

set_pmc_callsign = function(_raw_str) {
    ensure_pmc_profile();
    var _s = is_string(_raw_str) ? _raw_str : string(_raw_str ?? "");
    var _ascii = "";
    var _slen = string_length(_s);
    for (var _ci = 1; _ci <= _slen; _ci++) {
        var _ch = string_char_at(_s, _ci);
        var _ord = ord(_ch);
        if (_ord >= 32 && _ord <= 126) _ascii += _ch;
    }
    var _slash2 = "/" + "/";
    while (string_pos(_slash2, _ascii) > 0) {
        _ascii = string_replace_all(_ascii, _slash2, "");
    }
    while (string_length(_ascii) > 0 && string_char_at(_ascii, 1) == " ") {
        _ascii = string_delete(_ascii, 1, 1);
    }
    while (string_length(_ascii) > 0 && string_char_at(_ascii, string_length(_ascii)) == " ") {
        _ascii = string_delete(_ascii, string_length(_ascii), 1);
    }
    _ascii = string_upper(_ascii);
    if (string_length(_ascii) > 16) {
        _ascii = string_copy(_ascii, 1, 16);
    }
    while (string_length(_ascii) > 0 && string_char_at(_ascii, string_length(_ascii)) == " ") {
        _ascii = string_delete(_ascii, string_length(_ascii), 1);
    }
    if (string_length(_ascii) < 2) {
        pmc_profile.callsign = "IRON_RIDGE";
        return { ok: false, callsign: "IRON_RIDGE" };
    }
    pmc_profile.callsign = _ascii;
    return { ok: true, callsign: _ascii };
};

// 4b. Pre-War Experimental Flagship: USN-X Hephaestus (Doc 23)
// Scavenger origin: Discovered in Asteroid Belt debris; equipped with archeotech molecular fabrication bay.
flagship = {
    name: "USN-X Hephaestus",
    class: "Pre-War Foundry Dreadnought",
    origin_lore: "Unearthed from Scrapline debris; equipped with an ancient molecular nanite fabrication core.",
    current_sphere: "Earth Sphere",
    current_sector_id: "earth_cascadia_driver",
    moved_this_turn: false,
    interception_threat: 0,
    boarding_alert: false,
    anim_from_sector: "",
    anim_t: 1.0,
    destination_sphere: "",
    transit_turns_left: 0,
    hull_hp: 8500,
    hull_max_hp: 8500,
    upgrades: {
        fabrication_tier: 1, // 1 to 5: 1-5 bays, print speed, +25% masterwork, +15% base armor/power
        mining_tier: 1,      // 1 to 5: local node yield (+25% to +250%), passive +15kg elements/turn at T5
        defense_tier: 1,     // 1 to 5: hull HP (8,500 to 40,000), pirate raid immunity at T4/T5
        weapons_tier: 1,     // 1 to 5: 600mm mass driver -> particle lance -> kinetic rods -> doomsday cleaver
        propulsion_tier: 1,  // 1 to 5: transit 3T -> 2T -> 1T -> 1T -> 0T Instant Tachyon Fold Warp
        pilot_suite_tier: 1, // 1 to 5: cryo-regen, +2 passive pilot combat stat/turn, Genkai +20%, trauma stabilization
        sigint_tier: 1,      // 1 to 5: raid alerts, 15% trade discount, sabotage immunity, passive market siphon
        command_tier: 1      // 1 to 5: +15% payouts, +1 combat deployment, +2 AP / +20% acc & armor in combat
    },
    specialization_protocol: "", // "", "forge_titan", "siege_fortress", "shadow_panopticon"
    orbital_strike_available: false,
    orbital_strike_cooldown: 0,
    under_siege: false,
    siege_attacker: "",
    siege_attacker_name: ""
};

/// @function ensure_flagship_nav_fields()
/// @description Backfills mobile-HQ navigation fields on older save files.
ensure_flagship_nav_fields = function() {
    if (!variable_struct_exists(flagship, "current_sphere") || flagship.current_sphere == "" || flagship.current_sphere == "Space") {
        flagship.current_sphere = "Earth Sphere";
    } else if (flagship.current_sphere == "Space & Colonies") {
        flagship.current_sphere = "Asteroid Belt";
    } else if (flagship.current_sphere == "Mars & Asteroids") {
        flagship.current_sphere = "Martian Sphere";
    }
    if (!variable_struct_exists(flagship, "current_sector_id") || flagship.current_sector_id == "") {
        var _sph = variable_struct_exists(flagship, "current_sphere") ? flagship.current_sphere : "Earth Sphere";
        if (string_pos("Space", _sph) > 0 || string_pos("Asteroid", _sph) > 0 || string_pos("Jovian", _sph) > 0 || string_pos("Saturn", _sph) > 0 || string_pos("Deep", _sph) > 0) flagship.current_sector_id = "space_kepler_haven";
        else if (string_pos("Mars", _sph) > 0 || string_pos("Martian", _sph) > 0) flagship.current_sector_id = "mars_ceres_gateway";
        else flagship.current_sector_id = "earth_cascadia_driver";
    }
    if (!variable_struct_exists(flagship, "moved_this_turn")) flagship.moved_this_turn = false;
    if (!variable_struct_exists(flagship, "interception_threat")) flagship.interception_threat = 0;
    if (!variable_struct_exists(flagship, "boarding_alert")) flagship.boarding_alert = false;
    if (!variable_struct_exists(flagship, "anim_from_sector")) flagship.anim_from_sector = "";
    if (!variable_struct_exists(flagship, "anim_t")) flagship.anim_t = 1.0;
    if (!variable_struct_exists(flagship, "under_siege")) flagship.under_siege = false;
    if (!variable_struct_exists(flagship, "siege_attacker")) flagship.siege_attacker = "";
    if (!variable_struct_exists(flagship, "siege_attacker_name")) flagship.siege_attacker_name = "";
};

/// @function resolve_flagship_siege_outcome(_is_win, _attacker_fid)
/// @description Resolves Operation Forge Breach hull defense victory or defeat.
resolve_flagship_siege_outcome = function(_is_win, _attacker_fid = "") {
    ensure_flagship_nav_fields();
    var _saved_fid = string(variable_struct_get(flagship, "siege_attacker") ?? "");
    var _saved_fname = string(variable_struct_get(flagship, "siege_attacker_name") ?? "");
    var _fid = (_attacker_fid != "") ? string(_attacker_fid) : _saved_fid;
    var _atk_name = (_saved_fname != "") ? _saved_fname : ((_fid != "") ? string_upper(_fid) : "HOSTILE ARMADA");

    flagship.under_siege = false;
    flagship.siege_attacker = "";
    flagship.siege_attacker_name = "";

    if (_is_win) {
        add_funds(250000);
        add_raw_material("mat_076_os", 2);
        add_raw_material("mat_002_he", 2);
        add_raw_material("mat_tritium", 3);
        add_raw_material("mat_tungsten", 8);

        if (_fid != "" && instance_exists(obj_FactionManager)) {
            var _fm = obj_FactionManager;
            if (variable_instance_exists(_fm, "factions") && is_struct(_fm.factions) && variable_struct_exists(_fm.factions, _fid)) {
                var _f = variable_struct_get(_fm.factions, _fid);
                if (is_struct(_f)) {
                    _f.offensive_broken_turns = 20;
                    _f.siege_cooldown = 20;
                    if (variable_struct_exists(_f, "name")) _atk_name = _f.name;
                }
            }
            if (variable_instance_exists(_fm, "war_demographics") && is_struct(_fm.war_demographics) && variable_struct_exists(_fm.war_demographics, _fid)) {
                var _wd = variable_struct_get(_fm.war_demographics, _fid);
                if (is_struct(_wd)) {
                    _wd.war_exhaustion = min(100, (variable_struct_get(_wd, "war_exhaustion") ?? 0) + 10);
                }
            }
            if (variable_instance_exists(_fm, "add_diplomatic_cable")) {
                _fm.add_diplomatic_cable("USN-X Hephaestus", _atk_name, "SIEGE BROKEN: OPERATION FORGE BREACH REPELLED", _atk_name + " boarding armada shattered against Hephaestus exterior hull! Enemy offensive capacity broken for 20 turns.", "HIGH", "WAR");
            }
        }
        array_push(last_turn_events, "* SIEGE BROKEN: Repelled " + _atk_name + " armada! +250,000 Cr, rare isotopes & 20-turn enemy offensive lockout!");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("SIEGE BROKEN! +250,000 Cr & 20T Enemy Offensive Lockout!", c_lime);
        }
    } else {
        if (_fid != "" && instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "factions") && is_struct(obj_FactionManager.factions) && variable_struct_exists(obj_FactionManager.factions, _fid)) {
            var _f_win = variable_struct_get(obj_FactionManager.factions, _fid);
            if (is_struct(_f_win) && variable_struct_exists(_f_win, "name")) _atk_name = _f_win.name;
        }
        flagship_captured_game_over = true;
        array_push(last_turn_events, "! HULL BREACH CRITICAL: USN-X HEPHAESTUS CAPTURED BY " + string_upper(_atk_name) + " !");
        scr_audio_play_location_bgm("defeat");
    }
};

/// @function get_hephaestus_max_hops()
get_hephaestus_max_hops = function() {
    ensure_flagship_nav_fields();
    var _pt = (variable_struct_exists(flagship, "upgrades") && variable_struct_exists(flagship.upgrades, "propulsion_tier")) ? flagship.upgrades.propulsion_tier : 1;
    return 2 + ((_pt >= 3) ? 1 : 0);
};

/// @function get_hephaestus_hop_dist(_target_sector_id)
/// @description BFS shortest hop distance along connected_ids from USN-X Hephaestus's current sector.
get_hephaestus_hop_dist = function(_target_sector_id) {
    ensure_flagship_nav_fields();
    var _start = flagship.current_sector_id;
    if (_start == _target_sector_id) return 0;
    var _t_start = scr_territory_get(_start);
    var _t_end = scr_territory_get(_target_sector_id);
    if (is_undefined(_t_start) || is_undefined(_t_end)) return 99;
    if (_t_start.region != _t_end.region) return 99;

    var _queue = [{ id: _start, d: 0 }];
    var _visited = {};
    variable_struct_set(_visited, _start, true);
    var _head = 0;
    while (_head < array_length(_queue)) {
        var _cur = _queue[_head++];
        if (_cur.d >= 6) continue;
        var _node = scr_territory_get(_cur.id);
        if (!is_undefined(_node) && variable_struct_exists(_node, "connected_ids")) {
            for (var _ci = 0; _ci < array_length(_node.connected_ids); _ci++) {
                var _nxt = _node.connected_ids[_ci];
                if (_nxt == _target_sector_id) return _cur.d + 1;
                if (!variable_struct_exists(_visited, _nxt)) {
                    variable_struct_set(_visited, _nxt, true);
                    array_push(_queue, { id: _nxt, d: _cur.d + 1 });
                }
            }
        }
    }
    return 99;
};

/// @function move_hephaestus_to_sector(_target_sector_id)
/// @description Flies USN-X Hephaestus along orbital lanes (1 move/turn, 1 Tritium Fuel per hop).
move_hephaestus_to_sector = function(_target_sector_id) {
    ensure_flagship_nav_fields();
    if (flagship.moved_this_turn) {
        return { ok: false, msg: "HEPHAESTUS ALREADY MOVED THIS TURN (CLICK NEXT DAY)" };
    }
    var _hops = get_hephaestus_hop_dist(_target_sector_id);
    var _max_h = get_hephaestus_max_hops();
    if (_hops <= 0) return { ok: false, msg: "HEPHAESTUS ALREADY DOCKED AT THIS SECTOR" };
    if (_hops > _max_h) return { ok: false, msg: "OUT OF TRANSIT RANGE (" + string(_hops) + " HOPS > MAX " + string(_max_h) + ")" };
    var _fuel = get_raw_material("mat_tritium");
    if (_fuel < _hops) return { ok: false, msg: "INSUFFICIENT FUEL: NEED " + string(_hops) + "x TRITIUM (HAVE " + string(_fuel) + ")" };

    add_raw_material("mat_tritium", -_hops);
    flagship.anim_from_sector = flagship.current_sector_id;
    flagship.anim_t = 0.0;
    flagship.current_sector_id = _target_sector_id;
    flagship.moved_this_turn = true;

    var _dest_t = scr_territory_get(_target_sector_id);
    if (!is_undefined(_dest_t)) {
        var _cur_fs_sph = string(variable_struct_get(flagship, "current_sphere") ?? "");
        var _is_outer_mining = (_cur_fs_sph == "Jovian Outer Sphere" || _cur_fs_sph == "Saturnian Outer Sphere" || _cur_fs_sph == "Deep Solar Frontier");
        if (!_is_outer_mining) {
            if (_cur_fs_sph == "" || _cur_fs_sph == "Space" || _cur_fs_sph == "Space & Colonies" || _cur_fs_sph == "Mars & Asteroids") {
                if (_dest_t.region == "EARTH") flagship.current_sphere = "Earth Sphere";
                else if (_dest_t.region == "SPACE") flagship.current_sphere = "Asteroid Belt";
                else flagship.current_sphere = "Martian Sphere";
            }
        }
        if (_dest_t.controlling_faction == "pmc") {
            flagship.interception_threat = max(0, flagship.interception_threat - 25);
            flagship.boarding_alert = false;
        }
        array_push(last_turn_events, "* HEPHAESTUS TRANSIT: Docked at " + _dest_t.name + " (-" + string(_hops) + " Tritium Fuel).");
    }
    scr_audio_play_sfx(snd_mech_boost, 0.85, 0.05);
    scr_audio_play_ui("confirm");
    return { ok: true, msg: "HEPHAESTUS ARRIVED AT " + (!is_undefined(_dest_t) ? string_upper(_dest_t.name) : _target_sector_id) + " (-" + string(_hops) + " FUEL)" };
};

/// @function jump_hephaestus_sphere(_target_region)
/// @description Executes an Orbital Transfer Jump to another planetary sphere (2 Tritium Fuel, uses turn move).
jump_hephaestus_sphere = function(_target_region) {
    ensure_flagship_nav_fields();
    if (is_struct(active_faction_crisis) && active_faction_crisis.id == "CRISIS_KESSLER_SHROUD") {
        return { ok: false, msg: "ORBITAL JUMP BLOCKED: KESSLER SHROUD DEBRIS FIELD ACTIVE!" };
    }
    if (flagship.moved_this_turn) {
        return { ok: false, msg: "HEPHAESTUS ALREADY MOVED THIS TURN (CLICK NEXT DAY)" };
    }
    var _fuel = get_raw_material("mat_tritium");
    if (_fuel < 2) return { ok: false, msg: "ORBITAL JUMP REQUIRES 2x TRITIUM FUEL (HAVE " + string(_fuel) + ")" };

    var _entry_id = "earth_cascadia_driver";
    var _sph_name = "Earth Sphere";
    var _mining_sph = "Earth Sphere";
    if (_target_region == "SPACE") { _entry_id = "space_kepler_haven"; _sph_name = "Space & Colonies"; _mining_sph = "Asteroid Belt"; }
    else if (_target_region == "MARS") { _entry_id = "mars_ceres_gateway"; _sph_name = "Mars & Asteroids"; _mining_sph = "Martian Sphere"; }

    add_raw_material("mat_tritium", -2);
    var _cur_jump_sph = string(variable_struct_get(flagship, "current_sphere") ?? "");
    if (_cur_jump_sph != "Jovian Outer Sphere" && _cur_jump_sph != "Saturnian Outer Sphere" && _cur_jump_sph != "Deep Solar Frontier") {
        flagship.current_sphere = _mining_sph;
    }
    flagship.current_sector_id = _entry_id;
    flagship.anim_from_sector = "";
    flagship.anim_t = 1.0;
    flagship.moved_this_turn = true;
    array_push(last_turn_events, "* ORBITAL TRANSFER JUMP: USN-X Hephaestus entered " + _sph_name + " (-2 Tritium Fuel).");
    scr_audio_play_sfx(snd_mech_boost, 0.95, 0.04);
    scr_audio_play_ui("boot");
    return { ok: true, msg: "ORBITAL JUMP COMPLETE: DOCKED IN " + string_upper(_sph_name) + " (-2 FUEL)" };
};

/// @function emergency_fuel_siphon()
/// @description Soft-lock safety net: siphons +2 Tritium Fuel from solar wind at the cost of ending the turn.
emergency_fuel_siphon = function() {
    ensure_flagship_nav_fields();
    add_raw_material("mat_tritium", 2);
    array_push(last_turn_events, "* EMERGENCY FUEL SIPHON: Collector arrays gathered +2x Tritium Fuel (1 turn elapsed).");
    scr_audio_play_sfx(snd_hydraulic_press, 0.75, 0.05);
    end_turn();
};

/// @function get_forge_upgrade_tier()
get_forge_upgrade_tier = function() {
    if (!variable_struct_exists(facilities, "forge_upgrade_tier")) facilities.forge_upgrade_tier = 0;
    return clamp(facilities.forge_upgrade_tier, 0, 5);
};

/// @function get_forge_upgrade_spec(_tier)
get_forge_upgrade_spec = function(_tier) {
    switch (_tier) {
        case 1: return { tier: 1, name: "Optical Spectrometer",    cost_cr: 15000,  w: 4,  c: 0, tr: 0, fx: 0, perk: "Live WARMER/COOLER/PSI Hints on ??? Formulas" };
        case 2: return { tier: 2, name: "Acid Leach & PID",        cost_cr: 30000,  w: 6,  c: 4, tr: 0, fx: 0, perk: "Acid Leach 1.12x | -40% Volatility | +35% S-Quench Bar" };
        case 3: return { tier: 3, name: "Cryo-Mag Injector",       cost_cr: 45000,  w: 8,  c: 0, tr: 0, fx: 4, perk: "+1 Dual-Yield S-Quench Ingot | +25% Dopant Potency" };
        case 4: return { tier: 4, name: "Centrifuge Telemetry",    cost_cr: 75000,  w: 10, c: 0, tr: 4, fx: 0, perk: "Centrifuge 1.25x | Exact Temp/PSI + [AUTO-TUNE]" };
        case 5: return { tier: 5, name: "Zero-G Batch Crucible",   cost_cr: 120000, w: 12, c: 0, tr: 6, fx: 6, perk: "[COOK x5] Zero-Volatility Batch | +15% Base Purity" };
    }
    return { tier: 0, name: "Derelict Furnace", cost_cr: 0, w: 0, c: 0, tr: 0, fx: 0, perk: "Jaw Crusher 1.0x | Blind Discovery" };
};

/// @function upgrade_forge_hardware()
upgrade_forge_hardware = function() {
    var _cur = get_forge_upgrade_tier();
    if (_cur >= 5) return { ok: false, msg: "FORGE HARDWARE ALREADY AT MAX LV.5!" };
    var _sp = get_forge_upgrade_spec(_cur + 1);
    if (funds < _sp.cost_cr) return { ok: false, msg: "NEED " + string(_sp.cost_cr) + " Cr FOR LV." + string(_sp.tier) + " " + string_upper(_sp.name) + "!" };
    if (get_raw_material("mat_tungsten") < _sp.w) return { ok: false, msg: "NEED " + string(_sp.w) + "x TUNGSTEN (W)!" };
    if (get_raw_material("mat_silica_carb") < _sp.c) return { ok: false, msg: "NEED " + string(_sp.c) + "x SILICA (C)!" };
    if (get_raw_material("mat_tritium") < _sp.tr) return { ok: false, msg: "NEED " + string(_sp.tr) + "x TRITIUM (Tr)!" };
    if (get_raw_material("mat_syn_flux") < _sp.fx) return { ok: false, msg: "NEED " + string(_sp.fx) + "x FLUX (Fx)!" };

    spend_funds(_sp.cost_cr);
    if (_sp.w > 0)  add_raw_material("mat_tungsten", -_sp.w);
    if (_sp.c > 0)  add_raw_material("mat_silica_carb", -_sp.c);
    if (_sp.tr > 0) add_raw_material("mat_tritium", -_sp.tr);
    if (_sp.fx > 0) add_raw_material("mat_syn_flux", -_sp.fx);

    facilities.forge_upgrade_tier = _sp.tier;
    facilities.crucible_tier = max(facilities.crucible_tier, (_sp.tier >= 4) ? 3 : ((_sp.tier >= 2) ? 2 : 1));
    if (variable_instance_exists(id, "unseal_ancestral_heirlooms")) {
        unseal_ancestral_heirlooms();
    }
    scr_audio_play_sfx(snd_discovery_fanfare, 0.95, 0.02);
    scr_audio_play_sfx(snd_ui_stamp, 0.90, 0.04);
    array_push(last_turn_events, "* FOUNDRY UPGRADE LV." + string(_sp.tier) + ": " + _sp.name + " installed (" + _sp.perk + ")!");
    return { ok: true, msg: "FORGE UPGRADED TO LV." + string(_sp.tier) + ": " + string_upper(_sp.name) + "!" };
};

/// @function count_faction_sectors(_fid)
count_faction_sectors = function(_fid) {
    if (!instance_exists(obj_FactionManager) || !variable_instance_exists(obj_FactionManager, "territory_database")) return 5;
    var _db = obj_FactionManager.territory_database;
    if (!is_struct(_db)) return 5;
    var _tkeys = variable_struct_get_names(_db);
    var _cnt = 0;
    for (var _i = 0; _i < array_length(_tkeys); _i++) {
        var _sec = variable_struct_get(_db, _tkeys[_i]);
        if (is_struct(_sec) && (variable_struct_get(_sec, "controlling_faction") ?? "") == _fid) _cnt++;
    }
    return _cnt;
};

/// @function check_and_advance_faction_crises()
/// @description Triggers & ticks Gihren's Greed Last-Stand Faction Crisis Events when a superpower is on its last legs.
check_and_advance_faction_crises = function() {
    if (!instance_exists(obj_FactionManager)) return;
    if (current_turn < 4) return;

    // 1. Tick an already-active crisis
    if (is_struct(active_faction_crisis)) {
        active_faction_crisis.turns_left = max(0, active_faction_crisis.turns_left - 1);
        // Grey Goo spreads every single turn until stopped!
        if (active_faction_crisis.id == "CRISIS_GREY_GOO") {
            active_faction_crisis.infected_count = (variable_struct_get(active_faction_crisis, "infected_count") ?? 1) + 1;
            var _db_g = obj_FactionManager.territory_database;
            if (is_struct(_db_g)) {
                var _gk_g = variable_struct_get_names(_db_g);
                for (var _gi = 0; _gi < array_length(_gk_g); _gi++) {
                    var _sec_g = variable_struct_get(_db_g, _gk_g[_gi]);
                    if (is_struct(_sec_g) && (_sec_g.region == "MARS" || _sec_g.region == "SPACE")) {
                        _sec_g.defense_rating = max(10, _sec_g.defense_rating - 12);
                    }
                }
            }
            array_push(last_turn_events, "! GREY GOO SPREADING: Nanite tide consumed sector defenses (" + string(active_faction_crisis.turns_left) + "T until Earth Impact)!");
        } else if (active_faction_crisis.turns_left > 0) {
            array_push(last_turn_events, "! CRISIS COUNTDOWN: " + active_faction_crisis.title + " - " + string(active_faction_crisis.turns_left) + " TURN(S) REMAINING!");
        }

        // Countdown reached 0 -> Catastrophic Detonation / Activation!
        if (active_faction_crisis.turns_left <= 0) {
            var _cid = active_faction_crisis.id;
            variable_struct_set(resolved_faction_crises, _cid, "DETONATED");
            if (_cid == "CRISIS_SOLAR_RAY") {
                var _db_s = obj_FactionManager.territory_database;
                var _hits = 0;
                if (is_struct(_db_s)) {
                    var _gk_s = variable_struct_get_names(_db_s);
                    for (var _si = 0; _si < array_length(_gk_s) && _hits < 3; _si++) {
                        var _sec_s = variable_struct_get(_db_s, _gk_s[_si]);
                        if (is_struct(_sec_s) && _sec_s.region == "EARTH" && _sec_s.controlling_faction == "faction_a") {
                            _sec_s.defense_rating = max(10, _sec_s.defense_rating - 45);
                            _hits++;
                        }
                    }
                }
                array_push(last_turn_events, "!!! OPERATION IRON RAIN IMPACT !!! Outer Colony kinetic asteroids slammed into Earth Sphere citadels (-45 DEF across 3 Terran sectors)!");
                obj_FactionManager.inflict_war_casualties("faction_a", 12.0, 65.0, false);
            } else if (_cid == "CRISIS_CYBER_VANGUARD") {
                cyber_vanguard_active = true;
                array_push(last_turn_events, "!!! PROJECT TITAN-GRAFT ONLINE !!! Terran Coalition deployed hardwired Cyborg Soldiers (+35% DMG, +25% Evade)!");
            } else if (_cid == "CRISIS_GREY_GOO") {
                var _db_m = obj_FactionManager.territory_database;
                if (is_struct(_db_m)) {
                    var _gk_m = variable_struct_get_names(_db_m);
                    for (var _mi = 0; _mi < array_length(_gk_m); _mi++) {
                        var _sec_m = variable_struct_get(_db_m, _gk_m[_mi]);
                        if (is_struct(_sec_m) && _sec_m.region == "EARTH") _sec_m.defense_rating = max(10, _sec_m.defense_rating - 30);
                    }
                }
                funds = max(0, funds - 25000);
                array_push(last_turn_events, "!!! PHOBOS GREY GOO BREACHED EARTH ORBIT !!! Nanite clouds ravaged Earth defenses (-30 DEF) & containment cost -25k Cr!");
                obj_FactionManager.inflict_war_casualties("faction_a", 18.0, 140.0, false);
            } else if (_cid == "CRISIS_MOBILE_DOLL_AI") {
                var _db_z = obj_FactionManager.territory_database;
                if (is_struct(_db_z)) {
                    var _gk_z = variable_struct_get_names(_db_z);
                    for (var _zi = 0; _zi < array_length(_gk_z); _zi++) {
                        var _sec_z = variable_struct_get(_db_z, _gk_z[_zi]);
                        if (is_struct(_sec_z) && _sec_z.controlling_faction == "faction_d") _sec_z.defense_rating = min(100, _sec_z.defense_rating + 35);
                    }
                }
                array_push(last_turn_events, "!!! PROJECT BLACKOUT TRIGGERED !!! Zaibatsu corporate kill-switch firmware hijacked orbital grids & fortified Zaibatsu sectors!");
            } else if (_cid == "CRISIS_KESSLER_SHROUD") {
                var _db_k = obj_FactionManager.territory_database;
                if (is_struct(_db_k)) {
                    var _gk_k = variable_struct_get_names(_db_k);
                    for (var _ki = 0; _ki < array_length(_gk_k); _ki++) {
                        var _sec_k = variable_struct_get(_db_k, _gk_k[_ki]);
                        if (is_struct(_sec_k) && _sec_k.region == "SPACE") _sec_k.defense_rating = max(10, _sec_k.defense_rating - 25);
                    }
                }
                array_push(last_turn_events, "!!! KESSLER SHROUD DETONATED !!! Orbital shrapnel belt crippled Space defenses (-25 DEF)!");
            } else if (_cid == "CRISIS_ARMS_COALITION") {
                funds = max(0, funds - 40000);
                var _ckeys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e"];
                for (var _ci = 0; _ci < array_length(_ckeys); _ci++) {
                    obj_FactionManager.modify_standing(_ckeys[_ci], -20);
                }
                array_push(last_turn_events, "!!! ANTI-PMC COALITION BLOCKADE !!! Joint superpower fleet seized 40k Cr in tariffs (-20 Standing ALL)!");
            }
            active_faction_crisis = undefined;
            pending_crisis_modal = false;
        }
        return;
    }

    // 2. Check if any superpower dropped onto its last legs (<= 2 sectors OR Scraping the Barrel conscription!)
    var _b_desp = (count_faction_sectors("faction_b") <= 2 || obj_FactionManager.war_demographics.faction_b.conscription_lvl >= 3);
    var _a_desp = (count_faction_sectors("faction_a") <= 2 || obj_FactionManager.war_demographics.faction_a.conscription_lvl >= 3);
    var _f_desp = (obj_FactionManager.mars_unlocked && (count_faction_sectors("faction_f") <= 2 || obj_FactionManager.war_demographics.faction_f.conscription_lvl >= 3));
    var _d_desp = (count_faction_sectors("faction_d") <= 2 || obj_FactionManager.war_demographics.faction_d.conscription_lvl >= 3);
    if (!variable_struct_exists(resolved_faction_crises, "CRISIS_SOLAR_RAY") && _b_desp) {
        active_faction_crisis = {
            id: "CRISIS_SOLAR_RAY",
            faction_id: "faction_b",
            faction_name: "OUTER COLONY LEAGUE",
            title: "OPERATION IRON RAIN (ASTEROID BOMBARDMENT)",
            sector_id: "space_valkyrie_array",
            turns_left: 4,
            bounty_cr: 120000,
            exploit_lbl: "SELL ABLATIVE REENTRY PLATING (+220k Cr / EARTH CRATERED)",
            brief: "Cornered Outer Colony hardliners have strapped mass-driver thrusters onto a cluster of nickel-iron asteroids and slung them toward Earth Sphere! Raid the guidance relay in 4 turns to deflect the rocks - or secretly sell them heat-resistant reentry alloys for a massive black-market payday."
        };
        pending_crisis_modal = true;
        array_push(last_turn_events, "!!! DESPERATION CRISIS: OUTER COLONY LAUNCHED OPERATION IRON RAIN ASTEROID BOMBARDMENT (4T) !!!");
    } else if (!variable_struct_exists(resolved_faction_crises, "CRISIS_CYBER_VANGUARD") && _a_desp) {
        active_faction_crisis = {
            id: "CRISIS_CYBER_VANGUARD",
            faction_id: "faction_a",
            faction_name: "TERRAN COALITION",
            title: "PROJECT TITAN-GRAFT (CYBORG SOLDIERS)",
            sector_id: "earth_granite_redoubt",
            turns_left: 4,
            bounty_cr: 110000,
            exploit_lbl: "STEAL REFLEX IMPLANTS (-35k Cr -> PMC PILOTS +12 ACC/+15 SP)",
            brief: "Facing collapse, Terran military surgeons unsealed black-site cybernetics vaults to hardwire veteran pilots directly into Mobile Suit frames (+35% DMG, +25% Evade, zero fear). Raid the surgical lab to stop them - or run a covert heist to steal the neural-reflex implants for your own pilots!"
        };
        pending_crisis_modal = true;
        array_push(last_turn_events, "!!! DESPERATION CRISIS: TERRAN COALITION ACTIVATED PROJECT TITAN-GRAFT CYBORG SOLDIERS (4T) !!!");
    } else if (!variable_struct_exists(resolved_faction_crises, "CRISIS_GREY_GOO") && _f_desp) {
        active_faction_crisis = {
            id: "CRISIS_GREY_GOO",
            faction_id: "faction_f",
            faction_name: "RED MARS / THARSIS",
            title: "PHOBOS GREY GOO NANITE SWARM",
            sector_id: "mars_phobos_citadel",
            turns_left: 5,
            infected_count: 1,
            bounty_cr: 180000,
            exploit_lbl: "CRUCIBLE ANTI-NANITE PURGE (LV.2 FORGE + 3x FLUX -> +140k)",
            brief: "A desperate Martian molecular-assembler weapon has broken containment! A self-replicating GREY GOO nanite swarm is eating sector defenses every turn and hurtling toward Earth Sphere. Launch a Thermal Purge sortie - or synthesize an Anti-Nanite Alloy Countermeasure from the Hephaestus Crucible!"
        };
        pending_crisis_modal = true;
        array_push(last_turn_events, "!!! EXISTENTIAL CRISIS: PHOBOS GREY GOO NANITE SWARM SPREADING TOWARD EARTH (5T) !!!");
    } else if (!variable_struct_exists(resolved_faction_crises, "CRISIS_MOBILE_DOLL_AI") && _d_desp) {
        active_faction_crisis = {
            id: "CRISIS_MOBILE_DOLL_AI",
            faction_id: "faction_d",
            faction_name: "APEX ZAIBATSU",
            title: "PROJECT BLACKOUT (CORPORATE KILL-SWITCH)",
            sector_id: "earth_shanghai_spire",
            turns_left: 4,
            bounty_cr: 125000,
            exploit_lbl: "BUY MASTER OVERRIDE KEY (-60k Cr -> +2 HIJACKED MECHS)",
            brief: "Cornered Zaibatsu executives triggered hidden kill-switch firmware embedded in half of Sol's commercial targeting chips! Raid the Shanghai Broadcast Spire before they lock down the theater - or bribe an insider for the master override key to hijack 2 high-spec Mobile Suits into your Hangar."
        };
        pending_crisis_modal = true;
        array_push(last_turn_events, "!!! DESPERATION CRISIS: APEX ZAIBATSU TRIGGERED PROJECT BLACKOUT CORPORATE KILL-SWITCH (4T) !!!");
    } else if (!variable_struct_exists(resolved_faction_crises, "CRISIS_KESSLER_SHROUD") && (count_faction_sectors("faction_c") <= 2 || obj_FactionManager.war_demographics.faction_c.conscription_lvl >= 3)) {
        active_faction_crisis = {
            id: "CRISIS_KESSLER_SHROUD",
            faction_id: "faction_c",
            faction_name: "IRON SYNDICATE",
            title: "SYNDICATE KESSLER SHROUD (ORBITAL LOCKDOWN)",
            sector_id: "space_kepler_haven",
            turns_left: 4,
            bounty_cr: 135000,
            exploit_lbl: "PAY SCRAP CORRIDOR TOLL (-45k Cr -> CLEAR SHROUD +15 REP)",
            brief: "Iron Syndicate demolition barges have detonated derelict hulls across high orbit, creating a lethal Kessler Shroud that blocks USN-X Hephaestus Orbital Jumps! Clear the debris beacon in 4 turns - or pay the Syndicate scrap cartels for safe transit codes."
        };
        pending_crisis_modal = true;
        array_push(last_turn_events, "!!! ORBITAL CRISIS: SYNDICATE KESSLER SHROUD BLOCKED ORBITAL JUMPS (4T) !!!");
    } else if (!variable_struct_exists(resolved_faction_crises, "CRISIS_ARMS_COALITION") && variable_instance_exists(obj_FactionManager, "is_faction_embargoed")) {
        var _emb_cnt = 0;
        var _ek = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e"];
        for (var _ei2 = 0; _ei2 < array_length(_ek); _ei2++) {
            if (obj_FactionManager.is_faction_embargoed(_ek[_ei2])) _emb_cnt++;
        }
        if (_emb_cnt >= 2) {
            active_faction_crisis = {
                id: "CRISIS_ARMS_COALITION",
                faction_id: "faction_a",
                faction_name: "SUPERPOWER COALITION",
                title: "ARMS EMBARGO COALITION (JOINT BLOCKADE)",
                sector_id: "earth_cascadia_driver",
                turns_left: 4,
                bounty_cr: 165000,
                exploit_lbl: "BROKER GENEVA ACCORD (-75k Cr -> LIFT ALL EMBARGOES +15 REP)",
                brief: "Alarmed by your PMC's unchecked arms dealing, embargoed superpowers have formed a joint Anti-PMC Strike Coalition! Break their flagship blockade in combat - or spend 75k Cr to broker an emergency Geneva Arms Accord."
            };
            pending_crisis_modal = true;
            array_push(last_turn_events, "!!! COALITION CRISIS: EMBARGOED POWERS FORMED AN ANTI-PMC BLOCKADE (4T) !!!");
        }
    }
};

/// @function resolve_active_crisis_victory()
/// @description Called when the player wins a Crisis Intercept Sortie in rm_combat.
resolve_active_crisis_victory = function() {
    if (!is_struct(active_faction_crisis)) return;
    var _c = active_faction_crisis;
    add_funds(_c.bounty_cr);
    variable_struct_set(resolved_faction_crises, _c.id, "INTERCEPTED");
    if (instance_exists(obj_FactionManager)) {
        if (_c.id == "CRISIS_SOLAR_RAY") obj_FactionManager.modify_standing("faction_a", 35);
        else if (_c.id == "CRISIS_CYBER_VANGUARD") { obj_FactionManager.modify_standing("faction_b", 25); obj_FactionManager.modify_standing("faction_d", 25); }
        else if (_c.id == "CRISIS_GREY_GOO") {
            obj_FactionManager.modify_standing("faction_a", 25);
            obj_FactionManager.modify_standing("faction_b", 25);
            obj_FactionManager.modify_standing("faction_d", 25);
            crisis_defeated = true;
        } else if (_c.id == "CRISIS_MOBILE_DOLL_AI") {
            obj_FactionManager.modify_standing("faction_a", 20);
            obj_FactionManager.modify_standing("faction_b", 20);
        } else if (_c.id == "CRISIS_KESSLER_SHROUD") {
            obj_FactionManager.modify_standing("faction_b", 25);
            obj_FactionManager.modify_standing("faction_a", 15);
        } else if (_c.id == "CRISIS_ARMS_COALITION") {
            var _ak = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e"];
            for (var _ai = 0; _ai < array_length(_ak); _ai++) {
                obj_FactionManager.lift_faction_embargo(_ak[_ai], 0);
            }
        }
    }
    array_push(last_turn_events, "* CRISIS AVERTED: " + _c.title + " destroyed! Bounty +" + string(_c.bounty_cr) + " Cr & Sol-wide acclaim!");
    active_faction_crisis = undefined;
    pending_crisis_modal = false;
};

/// @function execute_crisis_exploit_choice()
/// @description Executes the alternate strategic / moral-dilemma / Crucible countermeasure choice for the active crisis.
execute_crisis_exploit_choice = function() {
    if (!is_struct(active_faction_crisis)) return { ok: false, msg: "NO ACTIVE CRISIS" };
    var _c = active_faction_crisis;
    if (_c.id == "CRISIS_SOLAR_RAY") {
        if (get_raw_material("mat_tungsten") < 3 || get_raw_material("mat_syn_flux") < 2) {
            return { ok: false, msg: "NEED 3x TUNGSTEN + 2x FLUX TO SUPPLY ABLATIVE REENTRY PLATING!" };
        }
        add_raw_material("mat_tungsten", -3);
        add_raw_material("mat_syn_flux", -2);
        add_funds(220000);
        if (instance_exists(obj_FactionManager)) {
            obj_FactionManager.modify_standing("faction_b", 35);
            obj_FactionManager.modify_standing("faction_a", -40);
            var _db_e = obj_FactionManager.territory_database;
            var _ec = 0;
            if (is_struct(_db_e)) {
                var _gk_e = variable_struct_get_names(_db_e);
                for (var _ei = 0; _ei < array_length(_gk_e) && _ec < 3; _ei++) {
                    var _sec_e = variable_struct_get(_db_e, _gk_e[_ei]);
                    if (is_struct(_sec_e) && _sec_e.region == "EARTH" && _sec_e.controlling_faction == "faction_a") {
                        _sec_e.defense_rating = max(10, _sec_e.defense_rating - 45);
                        _ec++;
                    }
                }
            }
        }
        variable_struct_set(resolved_faction_crises, _c.id, "EXPLOITED");
        array_push(last_turn_events, "* ARMS DEALER INFAMY: Supplied Iron Rain reentry plating (+220k Cr)! Earth citadels cratered!");
        active_faction_crisis = undefined;
        pending_crisis_modal = false;
        return { ok: true, msg: "IRON RAIN SUPPLIED: +220,000 Cr & +35 Colony Rep (-40 Terran Rep)!" };
    } else if (_c.id == "CRISIS_CYBER_VANGUARD") {
        if (!spend_funds(35000)) return { ok: false, msg: "NEED 35,000 Cr FOR COVERT REFLEX-IMPLANT HEIST!" };
        cyber_pilots_unlocked = true;
        cyber_vanguard_active = true;
        if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_a", -25);
        variable_struct_set(resolved_faction_crises, _c.id, "EXPLOITED");
        array_push(last_turn_events, "* COVERT HEIST: Stole Titan-Graft reflex implants! All PMC pilots permanently gain +12 Acc & +15 Max SP!");
        active_faction_crisis = undefined;
        pending_crisis_modal = false;
        return { ok: true, msg: "REFLEX IMPLANTS UNLOCKED: All PMC pilots gain +12 Acc & +15 Max SP!" };
    } else if (_c.id == "CRISIS_GREY_GOO") {
        if (get_forge_upgrade_tier() < 2 || get_raw_material("mat_syn_flux") < 3) {
            return { ok: false, msg: "REQUIRES FORGE LV.2+ AND 3x FLUX FOR ANTI-NANITE COUNTERMEASURE!" };
        }
        add_raw_material("mat_syn_flux", -3);
        add_funds(140000);
        crisis_defeated = true;
        if (instance_exists(obj_FactionManager)) {
            obj_FactionManager.modify_standing("faction_a", 20);
            obj_FactionManager.modify_standing("faction_b", 20);
            obj_FactionManager.modify_standing("faction_d", 20);
        }
        variable_struct_set(resolved_faction_crises, _c.id, "COUNTERMEASURED");
        array_push(last_turn_events, "* CRUCIBLE COUNTERMEASURE: Anti-Nanite Alloy aerosol neutralized Phobos Grey Goo (+140k Cr, +20 ALL Rep)!");
        active_faction_crisis = undefined;
        pending_crisis_modal = false;
        return { ok: true, msg: "GREY GOO NEUTRALIZED FROM ORBIT! +140,000 Cr & +20 Rep ALL Factions!" };
    } else if (_c.id == "CRISIS_MOBILE_DOLL_AI") {
        if (!spend_funds(60000)) return { ok: false, msg: "NEED 60,000 Cr TO PURCHASE MOBILE DOLL OVERRIDE BACKDOOR!" };
        fabricate_foundry_variant(0, 2);
        variable_struct_set(resolved_faction_crises, _c.id, "EXPLOITED");
        array_push(last_turn_events, "* AI OVERRIDE: Claimed 2x Autonomous Mobile Suits straight into your Hangar!");
        active_faction_crisis = undefined;
        pending_crisis_modal = false;
        return { ok: true, msg: "AI BACKDOOR ACTIVATED: +2x Autonomous Mobile Suits added to Hangar!" };
    } else if (_c.id == "CRISIS_KESSLER_SHROUD") {
        if (!spend_funds(45000)) return { ok: false, msg: "NEED 45,000 Cr TO PAY SYNDICATE CORRIDOR TOLL!" };
        if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing("faction_c", 15);
        variable_struct_set(resolved_faction_crises, _c.id, "EXPLOITED");
        array_push(last_turn_events, "* KESSLER CORRIDOR BOUGHT: Paid 45k Cr toll; Orbital Jumps restored (+15 Syndicate Rep)!");
        active_faction_crisis = undefined;
        pending_crisis_modal = false;
        return { ok: true, msg: "SAFE ORBITAL CORRIDOR PURCHASED: Orbital Jumps Restored!" };
    } else if (_c.id == "CRISIS_ARMS_COALITION") {
        if (!spend_funds(75000)) return { ok: false, msg: "NEED 75,000 Cr TO BROKER GENEVA ARMS ACCORD!" };
        if (instance_exists(obj_FactionManager)) {
            var _gk = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e"];
            for (var _gi2 = 0; _gi2 < array_length(_gk); _gi2++) {
                obj_FactionManager.lift_faction_embargo(_gk[_gi2], 0);
            }
        }
        variable_struct_set(resolved_faction_crises, _c.id, "EXPLOITED");
        array_push(last_turn_events, "* GENEVA ACCORD SIGNED: Paid 75k Cr; all Faction Embargoes lifted & Coalition stood down!");
        active_faction_crisis = undefined;
        pending_crisis_modal = false;
        return { ok: true, msg: "GENEVA ACCORD SIGNED: All Embargoes Lifted!" };
    }
    return { ok: false, msg: "UNKNOWN CRISIS" };
};

/// @function is_faction_trial_in_range(_faction_id)
/// @description Returns true if USN-X Hephaestus is within 2 hops of any sector controlled by _faction_id.
is_faction_trial_in_range = function(_faction_id) {
    ensure_flagship_nav_fields();
    var _cur_t = scr_territory_get(flagship.current_sector_id);
    if (is_undefined(_cur_t)) return true;
    var _list = scr_territory_get_by_region(_cur_t.region);
    for (var _fi = 0; _fi < array_length(_list); _fi++) {
        if (_list[_fi].controlling_faction == _faction_id) {
            if (get_hephaestus_hop_dist(_list[_fi].id) <= 2) return true;
        }
    }
    return false;
};

// 4c. Rival Corporate Mobile Suit Manufacturers & Stock Exchange (docs/23, docs/28, docs/75)
rival_corporations = {
    corp_vhi: {
        id: "corp_vhi",
        name: "Valkyrie Heavy Industries",
        ticker: "VHI",
        alignment: "The Terran Coalition",
        aligned_faction_id: "faction_a",
        market_share_pct: 32,
        prev_market_share_pct: 32,
        hostility_pct: 15,
        specialty: "Super-Heavy Armor & Ballistic Artillery",
        flagship_chassis: "GHA-07 Ironclad",
        ceo: "Baroness Victoria Sterling",
        hq_location: "Geneva Orbital Ring (Earth)",
        base_share_price: 120,
        share_price_cr: 120,
        total_shares: 100000,
        player_shares: 0,
        player_equity_pct: 0.0,
        dividend_per_turn: 0,
        is_acquired: false,
        is_destroyed: false,
        is_eliminated: false,
        elimination_path: "",
        controlling_interest: false,
        cash_cr: 420000,
        mineral_stock: { tungsten: 10, tritium: 6, silica: 12, flux: 4 },
        controlled_node_ids: [],
        starting_node_count: 1,
        destroyed_nodes_count: 0,
        hq_hp: 1400,
        hq_max_hp: 1400,
        hq_defense_rating: 82,
        corp_security_tier: 2,
        last_stance: "",
        stance_history: [],
        last_rollout_era: 0,
        rollout_momentum_turns: 0,
        undercut_active_turns: 0,
        undercut_target_id: "",
        scandal_turns: 0,
        royalty_setback_turns: 0,
        rd_freeze_turns: 0,
        stolen_blueprints: [],
        leaked_alloys: [],
        owned_blueprints: ["bp_vhi_ironclad_mk1", "bp_vhi_paladin_mk2"],
        owned_alloys: ["alloy_vhi_tungsten_glacis", "alloy_vhi_chobham_slab"],
        market_edge_vs: {},
        hostility_matrix: { player: 15, corp_vhi: 0, corp_aod: 25, corp_rust: 30, corp_hats: 20 }
    },
    corp_aod: {
        id: "corp_aod",
        name: "Astraea Orbital Dynamics",
        ticker: "AOD",
        alignment: "The Outer Colonies",
        aligned_faction_id: "faction_b",
        market_share_pct: 27,
        prev_market_share_pct: 27,
        hostility_pct: 20,
        specialty: "Micro-Gravity Verniers & Beam Weaponry",
        flagship_chassis: "AET-01 Aether",
        ceo: "Dr. Sorel Vance",
        hq_location: "Galileo Aerospace Hub (Ganymede)",
        base_share_price: 135,
        share_price_cr: 135,
        total_shares: 100000,
        player_shares: 0,
        player_equity_pct: 0.0,
        dividend_per_turn: 0,
        is_acquired: false,
        is_destroyed: false,
        is_eliminated: false,
        elimination_path: "",
        controlling_interest: false,
        cash_cr: 380000,
        mineral_stock: { tungsten: 10, tritium: 6, silica: 12, flux: 4 },
        controlled_node_ids: [],
        starting_node_count: 1,
        destroyed_nodes_count: 0,
        hq_hp: 1200,
        hq_max_hp: 1200,
        hq_defense_rating: 76,
        corp_security_tier: 3,
        last_stance: "",
        stance_history: [],
        last_rollout_era: 0,
        rollout_momentum_turns: 0,
        undercut_active_turns: 0,
        undercut_target_id: "",
        scandal_turns: 0,
        royalty_setback_turns: 0,
        rd_freeze_turns: 0,
        stolen_blueprints: [],
        leaked_alloys: [],
        owned_blueprints: ["bp_aod_aether_mk1", "bp_aod_valkyr_beam"],
        owned_alloys: ["alloy_aod_aerosteel_vernier", "alloy_aod_lunar_aerogel"],
        market_edge_vs: {},
        hostility_matrix: { player: 20, corp_vhi: 25, corp_aod: 0, corp_rust: 30, corp_hats: 20 }
    },
    corp_rust: {
        id: "corp_rust",
        name: "Rustworks Salvage Cartel",
        ticker: "RUST",
        alignment: "Rogue Mercenary Syndicates",
        aligned_faction_id: "faction_c",
        market_share_pct: 17,
        prev_market_share_pct: 17,
        hostility_pct: 35,
        specialty: "Scavenged Junk Frames & Rotary Vulcans",
        flagship_chassis: "SCR-12 Hyena",
        ceo: "'Grease' Garvin",
        hq_location: "Asteroid 433 Eros / Rust-Pike",
        base_share_price: 45,
        share_price_cr: 45,
        total_shares: 100000,
        player_shares: 0,
        player_equity_pct: 0.0,
        dividend_per_turn: 0,
        is_acquired: false,
        is_destroyed: false,
        is_eliminated: false,
        elimination_path: "",
        controlling_interest: false,
        cash_cr: 220000,
        mineral_stock: { tungsten: 10, tritium: 6, silica: 12, flux: 4 },
        controlled_node_ids: [],
        starting_node_count: 1,
        destroyed_nodes_count: 0,
        hq_hp: 1000,
        hq_max_hp: 1000,
        hq_defense_rating: 64,
        corp_security_tier: 1,
        last_stance: "",
        stance_history: [],
        last_rollout_era: 0,
        rollout_momentum_turns: 0,
        undercut_active_turns: 0,
        undercut_target_id: "",
        scandal_turns: 0,
        royalty_setback_turns: 0,
        rd_freeze_turns: 0,
        stolen_blueprints: [],
        leaked_alloys: [],
        owned_blueprints: ["bp_rust_hyena_mk1", "bp_rust_shredder_mk2"],
        owned_alloys: ["alloy_rust_slag_composite", "alloy_rust_carbide_plate"],
        market_edge_vs: {},
        hostility_matrix: { player: 35, corp_vhi: 30, corp_aod: 30, corp_rust: 0, corp_hats: 25 }
    },
    corp_hats: {
        id: "corp_hats",
        name: "Hyperion Advanced Tactical Systems",
        ticker: "HATS",
        alignment: "Apex Bio-Cybernetics Zaibatsu",
        aligned_faction_id: "faction_d",
        market_share_pct: 19,
        prev_market_share_pct: 19,
        hostility_pct: 25,
        specialty: "Neural Synapse Links & Predictive Combat AI",
        flagship_chassis: "ZAI-03 Muramasa",
        ceo: "Director Renzo Takahashi",
        hq_location: "Neo-Tokyo Orbital Silo (Mars)",
        base_share_price: 95,
        share_price_cr: 95,
        total_shares: 100000,
        player_shares: 0,
        player_equity_pct: 0.0,
        dividend_per_turn: 0,
        is_acquired: false,
        is_destroyed: false,
        is_eliminated: false,
        elimination_path: "",
        controlling_interest: false,
        cash_cr: 350000,
        mineral_stock: { tungsten: 10, tritium: 6, silica: 12, flux: 4 },
        controlled_node_ids: [],
        starting_node_count: 1,
        destroyed_nodes_count: 0,
        hq_hp: 1250,
        hq_max_hp: 1250,
        hq_defense_rating: 78,
        corp_security_tier: 4,
        last_stance: "",
        stance_history: [],
        last_rollout_era: 0,
        rollout_momentum_turns: 0,
        undercut_active_turns: 0,
        undercut_target_id: "",
        scandal_turns: 0,
        royalty_setback_turns: 0,
        rd_freeze_turns: 0,
        stolen_blueprints: [],
        leaked_alloys: [],
        owned_blueprints: ["bp_hats_muramasa_mk1", "bp_hats_synapse_mk2"],
        owned_alloys: ["alloy_hats_hyperion_matrix", "alloy_hats_tachyon_superalloy"],
        market_edge_vs: {},
        hostility_matrix: { player: 25, corp_vhi: 20, corp_aod: 20, corp_rust: 25, corp_hats: 0 }
    }
};
pmc_market_share_pct = 5;
pmc_prev_market_share_pct = 5;
last_share_snapshot_turn = -1;
sol_monopoly_achieved = false;
player_stolen_blueprints = [];
player_leaked_alloys = [];
player_royalty_setback_turns = 0;
player_rd_freeze_turns = 0;
player_market_edge_vs = {};
player_contract_undercut_turns = 0;
resource_scarcity_surcharges = { Tungsten: 0.0, Tritium: 0.0, Silica: 0.0, Flux: 0.0 };
pending_corp_intel_feed = [];
competitor_ai_lore = {};

get_corp_alpha_player = function(_turn) {
    var _t = max(1, _turn);
    if (campaign_difficulty == "STORY") {
        return clamp(0.20 + 0.018 * (_t - 1) + ((pmc_market_share_pct >= 25) ? 0.15 : 0.0), 0.20, 0.75);
    } else if (campaign_difficulty == "IRONMAN") {
        return clamp(0.65 + 0.025 * (_t - 1) + ((pmc_market_share_pct >= 15) ? 0.25 : 0.0), 0.65, 1.35);
    }
    return clamp(0.40 + 0.022 * (_t - 1) + ((pmc_market_share_pct >= 20) ? 0.20 : 0.0), 0.40, 1.05);
};

reconcile_market_share_pool = function() {
    var _cids = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
    var _active = [];
    for (var _i = 0; _i < 4; _i++) {
        var _cid = _cids[_i];
        if (!variable_struct_exists(rival_corporations, _cid)) continue;
        var _rc = variable_struct_get(rival_corporations, _cid);
        var _elim = (variable_struct_get(_rc, "is_acquired") ?? false) || (variable_struct_get(_rc, "is_destroyed") ?? false);
        _rc.is_eliminated = _elim;
        if (_elim) {
            _rc.market_share_pct = 0;
        } else {
            _rc.market_share_pct = max(1, round(_rc.market_share_pct));
            array_push(_active, _rc);
        }
    }
    var _na = array_length(_active);
    if (_na == 0) {
        pmc_market_share_pct = 100;
        return 100;
    }
    pmc_market_share_pct = clamp(round(pmc_market_share_pct), 5, 100 - _na);
    var _target_rival = 100 - pmc_market_share_pct;
    var _cur_sum = 0;
    for (var _j = 0; _j < _na; _j++) _cur_sum += _active[_j].market_share_pct;
    if (_cur_sum != _target_rival) {
        var _new_sum = 0;
        var _best_idx = 0;
        var _best_val = -1;
        for (var _k = 0; _k < _na; _k++) {
            var _scaled = (_cur_sum > 0) ? max(1, floor((_active[_k].market_share_pct / _cur_sum) * _target_rival)) : max(1, floor(_target_rival / _na));
            _active[_k].market_share_pct = _scaled;
            _new_sum += _scaled;
            if (_scaled > _best_val) { _best_val = _scaled; _best_idx = _k; }
        }
        var _diff = _target_rival - _new_sum;
        _active[_best_idx].market_share_pct = max(1, _active[_best_idx].market_share_pct + _diff);
    }
    return pmc_market_share_pct;
};

transfer_market_share = function(_from_id, _to_id, _amount) {
    if (_amount <= 0 || _from_id == _to_id) return 0;
    var _avail = 0;
    var _from_rc = undefined;
    var _to_rc = undefined;

    if (_from_id == "player") {
        _avail = max(0, pmc_market_share_pct - 5);
    } else if (variable_struct_exists(rival_corporations, _from_id)) {
        _from_rc = variable_struct_get(rival_corporations, _from_id);
        if ((variable_struct_get(_from_rc, "is_acquired") ?? false) || (variable_struct_get(_from_rc, "is_destroyed") ?? false)) return 0;
        _avail = max(0, _from_rc.market_share_pct - 1);
    } else {
        return 0;
    }

    if (_to_id != "player") {
        if (!variable_struct_exists(rival_corporations, _to_id)) return 0;
        _to_rc = variable_struct_get(rival_corporations, _to_id);
        if ((variable_struct_get(_to_rc, "is_acquired") ?? false) || (variable_struct_get(_to_rc, "is_destroyed") ?? false)) return 0;
    }

    var _delta = min(floor(_amount), _avail);
    if (_delta <= 0) return 0;

    if (_from_id == "player") pmc_market_share_pct -= _delta;
    else _from_rc.market_share_pct -= _delta;

    if (_to_id == "player") pmc_market_share_pct = min(100, pmc_market_share_pct + _delta);
    else _to_rc.market_share_pct += _delta;

    return _delta;
};

reset_rival_corporations_baseline = function() {
    var _rc_defs = [
        { k: "corp_vhi",  name: "Valkyrie Heavy Industries", ticker: "VHI",  align: "The Terran Coalition",         fac: "faction_a", ms: 32, h: 15, spec: "Super-Heavy Armor & Ballistic Artillery",      ch: "GHA-07 Ironclad", ceo: "Baroness Victoria Sterling", hq: "Geneva Orbital Ring (Earth)",       bp: 120, cash: 420000, hp: 1400, def: 82, sec: 2, obp: ["bp_vhi_ironclad_mk1", "bp_vhi_paladin_mk2"],     oal: ["alloy_vhi_tungsten_glacis", "alloy_vhi_chobham_slab"] },
        { k: "corp_aod",  name: "Astraea Orbital Dynamics",  ticker: "AOD",  align: "The Outer Colonies",           fac: "faction_b", ms: 27, h: 20, spec: "Micro-Gravity Verniers & Beam Weaponry",       ch: "AET-01 Aether",   ceo: "Dr. Sorel Vance",            hq: "Galileo Aerospace Hub (Ganymede)",  bp: 135, cash: 380000, hp: 1200, def: 76, sec: 3, obp: ["bp_aod_aether_mk1", "bp_aod_valkyr_beam"],        oal: ["alloy_aod_aerosteel_vernier", "alloy_aod_lunar_aerogel"] },
        { k: "corp_rust", name: "Rustworks Salvage Cartel",  ticker: "RUST", align: "Rogue Mercenary Syndicates",   fac: "faction_c", ms: 17, h: 35, spec: "Scavenged Junk Frames & Rotary Vulcans",       ch: "SCR-12 Hyena",    ceo: "'Grease' Garvin",            hq: "Asteroid 433 Eros / Rust-Pike",     bp: 45,  cash: 220000, hp: 1000, def: 64, sec: 1, obp: ["bp_rust_hyena_mk1", "bp_rust_shredder_mk2"],      oal: ["alloy_rust_slag_composite", "alloy_rust_carbide_plate"] },
        { k: "corp_hats", name: "Hyperion Advanced Tactical Systems", ticker: "HATS", align: "Apex Bio-Cybernetics Zaibatsu", fac: "faction_d", ms: 19, h: 25, spec: "Neural Synapse Links & Predictive Combat AI", ch: "ZAI-03 Muramasa", ceo: "Director Renzo Takahashi", hq: "Neo-Tokyo Orbital Silo (Mars)",     bp: 95,  cash: 350000, hp: 1250, def: 78, sec: 4, obp: ["bp_hats_muramasa_mk1", "bp_hats_synapse_mk2"],    oal: ["alloy_hats_hyperion_matrix", "alloy_hats_tachyon_superalloy"] }
    ];
    rival_corporations = {};
    for (var _rbi = 0; _rbi < array_length(_rc_defs); _rbi++) {
        var _rd = _rc_defs[_rbi];
        variable_struct_set(rival_corporations, _rd.k, {
            id: _rd.k,
            name: _rd.name,
            ticker: _rd.ticker,
            alignment: _rd.align,
            aligned_faction_id: _rd.fac,
            market_share_pct: _rd.ms,
            prev_market_share_pct: _rd.ms,
            hostility_pct: _rd.h,
            specialty: _rd.spec,
            flagship_chassis: _rd.ch,
            ceo: _rd.ceo,
            hq_location: _rd.hq,
            base_share_price: _rd.bp,
            share_price_cr: _rd.bp,
            total_shares: 100000,
            player_shares: 0,
            player_equity_pct: 0.0,
            dividend_per_turn: 0,
            is_acquired: false,
            is_destroyed: false,
            is_eliminated: false,
            elimination_path: "",
            controlling_interest: false,
            cash_cr: _rd.cash,
            mineral_stock: { tungsten: 10, tritium: 6, silica: 12, flux: 4 },
            controlled_node_ids: [],
            starting_node_count: 1,
            destroyed_nodes_count: 0,
            hq_hp: _rd.hp,
            hq_max_hp: _rd.hp,
            hq_defense_rating: _rd.def,
            corp_security_tier: _rd.sec,
            last_stance: "",
            stance_history: [],
            last_rollout_era: 0,
            rollout_momentum_turns: 0,
            undercut_active_turns: 0,
            undercut_target_id: "",
            scandal_turns: 0,
            royalty_setback_turns: 0,
            rd_freeze_turns: 0,
            stolen_blueprints: [],
            leaked_alloys: [],
            owned_blueprints: _rd.obp,
            owned_alloys: _rd.oal,
            market_edge_vs: {},
            hostility_matrix: { player: _rd.h, corp_vhi: 20, corp_aod: 20, corp_rust: 25, corp_hats: 20 }
        });
    }
    pmc_prev_market_share_pct = pmc_market_share_pct;
    last_share_snapshot_turn = -1;
};

// Corporate Stock Exchange Trading Methods (docs/28, docs/75)
calculate_rival_share_price = function(_corp_id) {
    if (!variable_struct_exists(rival_corporations, _corp_id)) return 0;
    var _rc = variable_struct_get(rival_corporations, _corp_id);
    if (_rc.is_acquired || (variable_struct_get(_rc, "is_destroyed") ?? false)) {
        _rc.share_price_cr = 0;
        _rc.dividend_per_turn = 0;
        return 0;
    }
    var _era_mult = 1.0 + max(0, timeline_era - 1) * 0.35;
    var _share_mult = _rc.market_share_pct / 25.0;
    var _scandal_mult = ((_rc.hostility_pct > 60) ? 0.75 : 1.0)
                      * (((variable_struct_get(_rc, "undercut_active_turns") ?? 0) > 0) ? 0.92 : 1.0)
                      * (((variable_struct_get(_rc, "scandal_turns") ?? 0) > 0) ? 0.85 : 1.0);
    var _start_nodes = max(1, variable_struct_get(_rc, "starting_node_count") ?? 1);
    var _ctrl_arr = variable_struct_get(_rc, "controlled_node_ids");
    var _cur_nodes = is_array(_ctrl_arr) ? array_length(_ctrl_arr) : 0;
    var _loss_ratio = clamp((_start_nodes - _cur_nodes) / _start_nodes, 0.0, 1.0);
    var _node_distress_mult = clamp(1.0 - 0.45 * _loss_ratio, 0.55, 1.00);
    var _rollout_mult = ((variable_struct_get(_rc, "rollout_momentum_turns") ?? 0) > 0) ? 1.15 : 1.0;

    _rc.share_price_cr = clamp(
        round(_rc.base_share_price * _share_mult * _era_mult * _scandal_mult * _node_distress_mult * _rollout_mult),
        15, 650
    );
    _rc.dividend_per_turn = floor(_rc.player_shares * (_rc.share_price_cr * 0.002));
    return _rc.share_price_cr;
};

buy_rival_shares = function(_corp_id, _shares_count) {
    if (!variable_struct_exists(rival_corporations, _corp_id)) return false;
    var _rc = variable_struct_get(rival_corporations, _corp_id);
    if (_rc.is_acquired) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("COMPANY ACQUIRED: Fully owned subsidiary!", c_yellow);
        scr_audio_play_ui("cancel");
        return false;
    }
    if (variable_struct_get(_rc, "is_destroyed") ?? false) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("LIQUIDATED: HQ destroyed, shares delisted!", c_red);
        scr_audio_play_ui("cancel");
        return false;
    }
    calculate_rival_share_price(_corp_id);
    var _rem_avail = max(0, 100000 - _rc.player_shares);
    if (_rem_avail <= 0) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("MAX EQUITY REACHED: Finalizing full buyout...", c_yellow);
        execute_hostile_takeover(_corp_id);
        return true;
    }
    _shares_count = min(_shares_count, _rem_avail);
    if (_shares_count <= 0) {
        scr_audio_play_ui("cancel");
        return false;
    }
    var _cost = floor(_shares_count * _rc.share_price_cr);
    if (funds < _cost) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS! (Requires " + string(_cost) + " Cr)", c_red);
        scr_audio_play_ui("cancel");
        return false;
    }

    funds -= _cost;
    _rc.player_shares += _shares_count;
    _rc.player_equity_pct = round(_rc.player_shares / 100.0) / 10.0;
    if (_rc.player_equity_pct >= 51.0) _rc.controlling_interest = true;
    if (_rc.player_equity_pct >= 55.0) {
        _rc.hostility_pct = min(_rc.hostility_pct, 25);
        if (instance_exists(obj_NemesisManager) && is_array(obj_NemesisManager.active_nemeses)) {
            for (var _ani = array_length(obj_NemesisManager.active_nemeses) - 1; _ani >= 0; _ani--) {
                var _ane = obj_NemesisManager.active_nemeses[_ani];
                if (is_struct(_ane) && (variable_struct_get(_ane, "sponsor_corp") ?? "") == _corp_id && (variable_struct_get(_ane, "cause") ?? "") == "CORPORATE_BOUNTY") {
                    array_delete(obj_NemesisManager.active_nemeses, _ani, 1);
                }
            }
        }
    }
    _rc.dividend_per_turn = floor(_rc.player_shares * (_rc.share_price_cr * 0.002));
    scr_audio_play_ui("confirm");

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("ACQUIRED " + string(_shares_count) + " SHARES OF " + _rc.ticker + " (" + string(_rc.player_equity_pct) + "% STAKE)!", c_lime);
    }
    if (_rc.player_shares >= 100000) {
        execute_hostile_takeover(_corp_id);
    }
    return true;
};

sell_rival_shares = function(_corp_id, _shares_count) {
    if (!variable_struct_exists(rival_corporations, _corp_id)) return false;
    var _rc = variable_struct_get(rival_corporations, _corp_id);
    if (_rc.is_acquired || (variable_struct_get(_rc, "is_destroyed") ?? false) || _rc.player_shares <= 0) {
        scr_audio_play_ui("cancel");
        return false;
    }
    var _to_sell = min(_shares_count, _rc.player_shares);
    calculate_rival_share_price(_corp_id);
    var _payout = floor(_to_sell * _rc.share_price_cr * 0.95); // 5% broker fee
    funds += _payout;
    _rc.player_shares -= _to_sell;
    _rc.player_equity_pct = round(_rc.player_shares / 100.0) / 10.0;
    if (_rc.player_equity_pct < 51.0) _rc.controlling_interest = false;
    _rc.dividend_per_turn = floor(_rc.player_shares * (_rc.share_price_cr * 0.002));
    scr_audio_play_ui("confirm");

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("SOLD " + string(_to_sell) + " SHARES OF " + _rc.ticker + " (+" + string(_payout) + " Cr)!", c_yellow);
    }
    return true;
};

execute_hostile_takeover = function(_corp_id) {
    if (!variable_struct_exists(rival_corporations, _corp_id)) return false;
    var _rc = variable_struct_get(rival_corporations, _corp_id);
    if (_rc.is_acquired || (variable_struct_get(_rc, "is_destroyed") ?? false)) return false;

    // Check if player has >= 51% stake or pays buyout tender offer
    calculate_rival_share_price(_corp_id);
    if (_rc.player_shares < 100000) {
        var _rem_shares = 100000 - _rc.player_shares;
        var _tender_cost = floor(_rem_shares * _rc.share_price_cr * 1.15); // 15% buyout premium
        if (funds < _tender_cost) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("BUYOUT DENIED: Remaining equity tender requires " + string(_tender_cost) + " Cr!", c_red);
            scr_audio_play_ui("cancel");
            return false;
        }
        funds -= _tender_cost;
        _rc.player_shares = 100000;
    }

    _rc.player_shares = 100000;
    _rc.player_equity_pct = 100.0;
    _rc.is_acquired = true;
    _rc.is_eliminated = true;
    _rc.elimination_path = "ECONOMIC_TAKEOVER";
    _rc.controlling_interest = true;
    _rc.share_price_cr = 0;
    _rc.dividend_per_turn = 0;

    // 1. Absorb Sol Market Share (100% zero-sum conserved)
    pmc_market_share_pct = min(100, pmc_market_share_pct + _rc.market_share_pct);
    _rc.market_share_pct = 0;
    reconcile_market_share_pool();

    // 1b. Transfer corp mining nodes to PMC ownership
    if (is_array(nodes)) {
        for (var _ni = 0; _ni < array_length(nodes); _ni++) {
            var _nd = nodes[_ni];
            if (is_struct(_nd) && (variable_struct_get(_nd, "owner_id") ?? "") == _corp_id) {
                _nd.owner_id = "player";
                if (_nd.status == "CORP_CONTROLLED") {
                    _nd.status = (_nd.assigned_mech_id != "Unassigned" && _nd.assigned_mech_id != "") ? "ACTIVE_MINING" : "UNCLAIMED";
                }
            }
        }
    }
    _rc.controlled_node_ids = [];
    if (variable_instance_exists(id, "recompute_resource_scarcity")) recompute_resource_scarcity();

    // 2. Absorb Manufacturing Assembly Line (+1 Bay)
    facilities.assembly_lines = min(4, facilities.assembly_lines + 1);

    // 3. Absorb Proprietary R&D Lineage & Prototype Blueprints
    if (variable_struct_exists(competitor_catalog, _corp_id)) {
        var _cat = variable_struct_get(competitor_catalog, _corp_id);
        _cat.is_eliminated = true;

        if (!is_undefined(_cat.active_line_chassis)) {
            var _suit = _cat.active_line_chassis;
            array_push(inventory.deployable_mechs, {
                id: "acquired_line_" + _suit.id + "_" + string(irandom(9999)),
                blueprint_id: _suit.id,
                callsign: _suit.name + " [ACQUIRED LINE]",
                name: _suit.name,
                class: _suit.class,
                assigned_pilot: "Unassigned",
                status: "READY",
                current_condition_pct: 1.0,
                armor_rating: _suit.armor,
                power_output: _suit.power,
                speed: _suit.speed,
                combat_rating: _suit.combat,
                spec_type: "CORPORATE_ACQUISITION",
                combat_pedigree: { sorties_deployed: 0, sorties_survived: 0, confirmed_kills: 0, ace_kills: 0, damage_mitigated: 0, pedigree_rating: "FACTORY_SPEC", telemetry_bonus: 5.0 }
            });
        }
        if (_cat.has_rare_x_spec && !is_undefined(_cat.rare_x_chassis)) {
            var _x_suit = _cat.rare_x_chassis;
            array_push(inventory.deployable_mechs, {
                id: "acquired_x_" + _x_suit.id + "_" + string(irandom(9999)),
                blueprint_id: _x_suit.id,
                callsign: _x_suit.name + " [PROTOTYPE ACQUIRED]",
                name: _x_suit.name,
                class: _x_suit.class,
                assigned_pilot: "Unassigned",
                status: "READY",
                current_condition_pct: 1.0,
                armor_rating: _x_suit.armor,
                power_output: _x_suit.power,
                speed: _x_suit.speed,
                combat_rating: _x_suit.combat,
                spec_type: "BLACK_OPS_PROTOTYPE",
                combat_pedigree: { sorties_deployed: 0, sorties_survived: 0, confirmed_kills: 0, ace_kills: 0, damage_mitigated: 0, pedigree_rating: "PROTOTYPE_MASTER", telemetry_bonus: 10.0 }
            });
        }
    }

    if (variable_instance_exists(id, "get_corp_elimination_chronicle") && variable_instance_exists(id, "push_corp_intel_alert")) {
        var _chron = get_corp_elimination_chronicle(_corp_id, "ECONOMIC_TAKEOVER");
        if (_chron != "") push_corp_intel_alert(_chron);
    }

    // Check Sol Industrial Monopoly Condition (all 4 eliminated via A or B)
    var _all_eliminated = true;
    var _maj_or_elim = 0;
    var _keys = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
    for (var k = 0; k < 4; k++) {
        var _krc = variable_struct_get(rival_corporations, _keys[k]);
        var _k_elim = _krc.is_acquired || (variable_struct_get(_krc, "is_destroyed") ?? false);
        if (!_k_elim) _all_eliminated = false;
        if (_k_elim || _krc.player_equity_pct >= 51.0) _maj_or_elim++;
    }
    if (_all_eliminated) {
        sol_monopoly_achieved = true;
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TRIUMPH: SOL INDUSTRIAL MONOPOLY ACHIEVED!", c_yellow);
    }
    if (sol_monopoly_achieved || _maj_or_elim >= 3) {
        evaluate_campaign_victory();
    }

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("HOSTILE TAKEOVER COMPLETE: " + _rc.name + " ACQUIRED!", c_lime);
    }
    scr_audio_play_ui("confirm");
    return true;
};

// 5. Active Inventory Struct (docs/02, 06, 07, A-060)
get_starter_parts_struct = function() {
    return {
        heads: [
            { id: "hd_vanguard_01", name: "HD-01 Vanguard Target-Lock", slot: "heads", armor: 120, mass: 4, power_draw: 2, bonus: "+15% Accuracy", cost_cr: 6000, quality_grade: "B" }
        ],
        torsos: [
            { id: "tr_aegis_03", name: "TR-03 Aegis Balanced Core", slot: "torsos", armor: 420, mass: 22, power_output: 34, bonus: "Multi-Role Core", cost_cr: 16000, quality_grade: "B" }
        ],
        arms: [
            { id: "am_colossus_01", name: "AM-01 Colossus Dual Arms", slot: "arms", armor: 260, mass: 16, power_draw: 4, bonus: "+25% Recoil Control", cost_cr: 8000, quality_grade: "B" }
        ],
        legs: [
            { id: "lg_vanguard_01", name: "LG-01 Vanguard Walkers", slot: "legs", armor: 340, mass: 24, power_draw: 5, base_speed: 48, bonus: "+30% Stability", cost_cr: 10000, quality_grade: "B" }
        ],
        backpacks: [
            { id: "bp_heavy_01", name: "BP-01 Heavy Booster", slot: "backpacks", armor: 140, mass: 12, power_draw: 3, boost_bonus: 35, bonus: "High Thrust", cost_cr: 7000, quality_grade: "B" }
        ],
        weapons: [
            { id: "wp_starter_mg_90", name: "90mm Machine Gun", slot: "weapons", armor: 60, mass: 8, power_draw: 2, damage: 110, bonus: "Reliable Kinetic", cost_cr: 4000, quality_grade: "B" }
        ]
    };
};

inventory = {
    raw_materials: {
        mat_tungsten: 8,        // Raw Tungsten (400 Cr/u) - 2 Forge attempts
        mat_silica_carb: 6,     // Silica-Carbon (150 Cr/u)
        mat_syn_flux: 3,        // Synthetic Flux (800 Cr/u)
        mat_tritium: 3,         // Plasma-Charged Tritium (1,200 Cr/u)
        item_slag: 0            // Synthesis byproduct / scrap
    },
    alloys: {
        alloy_vanguard_comp: 0,       // Smelt in Crucible first
        alloy_hyperion_matrix: 0,
        alloy_aerosteel_flux: 0,
        alloy_adamantine_carbide: 0,
        alloy_reactive_damascus: 0,
        alloy_tachyon_superalloy: 0,
        alloy_lunar_aerogel: 0,
        alloy_sol_ferrite: 0,
        alloy_chobham_reactive: 0,
        alloy_hephaestus_apex: 0,
        structural_alloys: 850,
        avionics_components: 240,
        rare_composites: 95
    },
    parts: get_starter_parts_struct(),
    components: [],        // Spare weapons & masterworks
    deployable_mechs: []
};

// 5b. Battlefield Salvage & Foreign Chassis Reverse-Engineering
chassis_salvage_progress = {};
unlocked_foreign_chassis = {};
salvaged_ace_parts = []; // Pass C: Salvaged Enemy Ace Weapons/Parts for Mech Builder

record_ace_part_salvage = function(_ace_name, _fac_id, _chassis_name) {
    var _pool = [
        { name: "Behemoth 140mm Rail Barrel", bonus_lbl: "+15% WPN DMG", dmg_pct: 0.15, acc: 4, armor: 0 },
        { name: "Silver Falcon Vernier Thruster", bonus_lbl: "+10 ACC / +60 ARM", dmg_pct: 0.0, acc: 10, armor: 60 },
        { name: "Neural-Zero Optic Array", bonus_lbl: "+14 ACC / +5% DMG", dmg_pct: 0.05, acc: 14, armor: 0 },
        { name: "Jackal Scrap-Saw Actuator", bonus_lbl: "+18% WPN DMG", dmg_pct: 0.18, acc: 0, armor: 40 },
        { name: "Red Lance Reactive Core", bonus_lbl: "+140 ARMOR / +8% DMG", dmg_pct: 0.08, acc: 0, armor: 140 }
    ];
    var _pick = _pool[irandom(array_length(_pool) - 1)];
    var _part = {
        id: "ace_part_" + string(current_turn) + "_" + string(array_length(salvaged_ace_parts) + 1),
        name: _pick.name,
        bonus_lbl: _pick.bonus_lbl,
        source_ace: _ace_name,
        faction_id: _fac_id,
        chassis_origin: _chassis_name,
        dmg_pct: _pick.dmg_pct,
        acc_bonus: _pick.acc,
        armor_bonus: _pick.armor,
        equipped_mech_id: ""
    };
    array_push(salvaged_ace_parts, _part);
    return _part;
};

equip_salvaged_ace_part = function(_part_idx, _mech_idx) {
    if (_part_idx < 0 || _part_idx >= array_length(salvaged_ace_parts)) return false;
    if (!variable_struct_exists(inventory, "deployable_mechs") || _mech_idx < 0 || _mech_idx >= array_length(inventory.deployable_mechs)) return false;
    var _pt = salvaged_ace_parts[_part_idx];
    var _mc = inventory.deployable_mechs[_mech_idx];
    if (_pt.equipped_mech_id != "") return false;
    _pt.equipped_mech_id = _mc.id;
    _mc.salvaged_ace_mod = _pt.name + " (" + _pt.bonus_lbl + ")";
    _mc.wpn_dmg_bonus = (variable_struct_get(_mc, "wpn_dmg_bonus") ?? 0) + _pt.dmg_pct;
    _mc.sensor_acc_bonus = (variable_struct_get(_mc, "sensor_acc_bonus") ?? 0) + _pt.acc_bonus;
    _mc.armor_rating = (variable_struct_get(_mc, "armor_rating") ?? 700) + _pt.armor_bonus;
    return true;
};

record_chassis_salvage = function(_chassis_key, _display_name) {
    if (!is_string(_chassis_key) || _chassis_key == "") return { count: 0, unlocked: false, newly_unlocked: false };
    var _cur = variable_struct_exists(chassis_salvage_progress, _chassis_key) ? variable_struct_get(chassis_salvage_progress, _chassis_key) : 0;
    var _was_unlocked = variable_struct_exists(unlocked_foreign_chassis, _chassis_key) && variable_struct_get(unlocked_foreign_chassis, _chassis_key);
    _cur = min(3, _cur + 1);
    variable_struct_set(chassis_salvage_progress, _chassis_key, _cur);
    var _newly = false;
    if (_cur >= 3 && !_was_unlocked) {
        variable_struct_set(unlocked_foreign_chassis, _chassis_key, true);
        _newly = true;
    }
    return { count: _cur, unlocked: (_cur >= 3), newly_unlocked: _newly, name: _display_name };
};

stamp_foreign_chassis = function(_suit_struct, _alloy_id = "alloy_vanguard_comp") {
    if (!is_struct(_suit_struct)) return false;
    var _cost_cr = 18000;
    var _cost_tung = 15;
    var _cur_tung = variable_struct_exists(inventory.raw_materials, "mat_tungsten") ? inventory.raw_materials.mat_tungsten : 0;
    if (funds < _cost_cr || _cur_tung < _cost_tung) return false;
    funds -= _cost_cr;
    inventory.raw_materials.mat_tungsten = _cur_tung - _cost_tung;

    var _sname = variable_struct_exists(_suit_struct, "name") ? _suit_struct.name : "Captured Chassis";
    var _sid = variable_struct_exists(_suit_struct, "id") ? _suit_struct.id : "ironclad";
    var _mtype = variable_struct_exists(_suit_struct, "mech_type") ? _suit_struct.mech_type : _sid;
    var _new_id = "salv_" + _sid + "_" + string(array_length(inventory.deployable_mechs) + 1);
    var _new_mech = {
        id: _new_id,
        name: _sname + " [RE]",
        callsign: string_upper(string_copy(_sname, 1, 8)),
        chassis_id: _sid,
        mech_type: _mtype,
        alloy_id: _alloy_id,
        munition_id: "STD",
        subsystem_id: "NONE",
        current_condition_pct: 1.0,
        status: "READY",
        armor_rating: variable_struct_exists(_suit_struct, "armor_rating") ? _suit_struct.armor_rating : 700,
        structure_hp: variable_struct_exists(_suit_struct, "structure_hp") ? _suit_struct.structure_hp : 1800
    };
    array_push(inventory.deployable_mechs, _new_mech);
    return true;
};

get_scarcity_surcharge_mult = function(_res_group) {
    if (!variable_instance_exists(id, "resource_scarcity_surcharges") || !is_struct(resource_scarcity_surcharges)) return 1.0;
    if (variable_struct_exists(flagship, "upgrades") && (variable_struct_get(flagship.upgrades, "mining_tier") ?? 1) >= 3) return 1.0;
    var _s = variable_struct_get(resource_scarcity_surcharges, _res_group) ?? 0.0;
    return 1.0 + clamp(_s, 0.0, 0.35);
};

repair_deployable_mech = function(_mech_idx) {
    if (!variable_struct_exists(inventory, "deployable_mechs")) return false;
    var _mechs = inventory.deployable_mechs;
    if (_mech_idx < 0 || _mech_idx >= array_length(_mechs)) return false;
    var _m = _mechs[_mech_idx];
    if (!is_struct(_m)) return false;
    var _cond = variable_struct_exists(_m, "current_condition_pct") ? _m.current_condition_pct : 1.0;
    if (_cond >= 0.99) return false;

    var _dmg_pct = clamp(1.0 - _cond, 0.01, 1.0);
    var _rep_disc = clamp(1.0 - scr_research_get_bonus("ship_repair_disc"), 0.5, 1.0);
    var _rep_diff_mult = get_difficulty_profile().repair_cost_mult;
    var _is_reserve = ((variable_struct_get(_m, "spec_type") ?? "") == "RESERVE");
    var _scarcity_m = _is_reserve ? 1.0 : get_scarcity_surcharge_mult("Tungsten");
    var _cred_cost = max(2000, floor(_dmg_pct * 45000 * _rep_disc * _rep_diff_mult * _scarcity_m));
    var _tung_cost = max(2, ceil(_dmg_pct * 18 * _rep_diff_mult * _scarcity_m));
    var _cur_tung = variable_struct_exists(inventory.raw_materials, "mat_tungsten") ? inventory.raw_materials.mat_tungsten : 0;
    if (funds < _cred_cost || _cur_tung < _tung_cost) return false;

    funds -= _cred_cost;
    inventory.raw_materials.mat_tungsten = max(0, _cur_tung - _tung_cost);
    _m.current_condition_pct = 1.0;
    _m.status = "READY";
    return true;
};

selected_sortie_indices = [];
active_sortie_ids = [];

sync_sortie_ids = function() {
    active_sortie_ids = [];
    if (!variable_struct_exists(inventory, "deployable_mechs")) return;
    var _dml = inventory.deployable_mechs;
    for (var i = array_length(selected_sortie_indices) - 1; i >= 0; i--) {
        var _idx = selected_sortie_indices[i];
        if (_idx < 0 || _idx >= array_length(_dml)) {
            array_delete(selected_sortie_indices, i, 1);
        }
    }
    if (array_length(selected_sortie_indices) == 0 && array_length(_dml) > 0) {
        for (var k = 0; k < min(4, array_length(_dml)); k++) array_push(selected_sortie_indices, k);
    }
    for (var j = 0; j < array_length(selected_sortie_indices); j++) {
        var _dm = _dml[selected_sortie_indices[j]];
        if (is_struct(_dm) && variable_struct_exists(_dm, "id")) array_push(active_sortie_ids, _dm.id);
    }
};
sync_sortie_ids();

get_sortie_slot = function(_mech_idx) {
    for (var i = 0; i < array_length(selected_sortie_indices); i++) {
        if (selected_sortie_indices[i] == _mech_idx) return i;
    }
    return -1;
};

toggle_sortie_mech = function(_mech_idx) {
    var _slot = get_sortie_slot(_mech_idx);
    if (_slot != -1) {
        if (array_length(selected_sortie_indices) > 1) {
            array_delete(selected_sortie_indices, _slot, 1);
            sync_sortie_ids();
            return false;
        }
        return true;
    }
    if (array_length(selected_sortie_indices) >= 4) {
        array_delete(selected_sortie_indices, 0, 1);
    }
    array_push(selected_sortie_indices, _mech_idx);
    sync_sortie_ids();
    return true;
};

// 6. Base Facility Upgrades & Roster (docs/07_base_management.md)
facilities = {
    crucible_tier: 1,             // Tier 1: Max 3000C, 2000 PSI; Tier 2: Max 6000C, 10,000 PSI
    forge_upgrade_tier: 0,        // Unified 5-Tier Forge Track (0=Derelict .. 5=Zero-G Industrial Crucible)
    containment_shielding: false, // Prevents catastrophic lab damage on breach
    assembly_lines: 1,            // Number of concurrent manufacturing bays (up to 4)
    hangar_bays: 1,               // Hangar capacity bays for mobile suits
    lab_tier: 1,                  // R&D metallurgy and sensor laboratory tier
    foundry_crucibles: 1,         // Sintering crucible foundry count
    active_fabrications: [
        {
            mech_blueprint: "bp_ms_ironclad_07",
            name: "GHA-07 Ironclad Batch-3",
            days_remaining: 6,
            total_days: 12
        }
    ],
    roster_pilots: [
        build_player_commander_roster_entry()
    ],
    pmc_memorial_wall: [],
    roster_engineers: [
        { name: "Dr. Elena Rostova", role: "Lead Metallurgist", metallurgy: 82, precision: 78, salary_daily: 180 },
        { name: "Master Chief Travis", role: "Hydraulics Specialist", metallurgy: 70, precision: 86, salary_daily: 160 }
    ],
    available_hire_pilots: [
        { id: "pilot_terran_vance_starter", character_id: "pilot_terran_vance_starter", name: "Lt. Marcus Vance", callsign: "VANGUARD-1", faction: "faction_terran", portrait: spr_portrait_commander_male, rank: "Lieutenant", rank_idx: 2, is_alive: true, status: "ACTIVE", accuracy: 88, reflexes: 75, gunnery: 88, reflex: 75, resolve: 95, morale: 95, combat_stat: 9, tactics_stat: 8, salary_daily: 220, signing_bonus: 35000, bonus_hire: 35000, kills: 3, sorties: 5, xp: 120, rank_perks: ["Quick Draw"], mutated_traits: [], background: "Veteran Terran armor lieutenant seeking an independent command after leaving Coalition service." },
        { id: "plt_terran_cole", character_id: "pilot_terran_cole", name: "Lt. Marcus 'Breaker' Cole", callsign: "BREAKER", faction: "faction_terran", portrait: spr_portrait_cole, accuracy: 78, reflexes: 42, combat_stat: 8, tactics_stat: 4, morale: 70, salary_daily: 250, bonus_hire: 45000, signing_bonus: 45000, background: "Trench warfare veteran who refused to shell civilian domes.", traits: "Heavy Ordnance (+20% Kinetic DMG)", bio: "Trench warfare veteran who refused to shell civilian domes." },
        { id: "plt_terran_02", character_id: "pilot_terran_rostova", name: "Ensign Elena Rostova", callsign: "DEAD-EYE", faction: "faction_terran", portrait: spr_portrait_commander_female, accuracy: 92, reflexes: 55, combat_stat: 9, tactics_stat: 6, morale: 80, salary_daily: 220, bonus_hire: 38000, signing_bonus: 38000, background: "Elite sniper with cybernetic targeting implants.", traits: "Retinal Implants (+15% Critical Chance)", bio: "Elite sniper with cybernetic targeting implants." },
        { id: "plt_colony_01", character_id: "pilot_colony_sorren", name: "Sorren 'Ghost' Lin", callsign: "GHOST", faction: "faction_colony", portrait: spr_portrait_sorren, accuracy: 85, reflexes: 92, combat_stat: 9, tactics_stat: 9, morale: 85, salary_daily: 280, bonus_hire: 52000, signing_bonus: 52000, background: "Quiet Jovian interceptor ace obsessed with zero-G speed.", traits: "Vernier Ace (+25% Evasion)", bio: "Quiet Jovian interceptor ace obsessed with zero-G speed." },
        { id: "plt_colony_02", character_id: "pilot_colony_kira", name: "Kira Dahl", callsign: "SPECTER", faction: "faction_colony", portrait: spr_portrait_sorren, accuracy: 70, reflexes: 80, combat_stat: 7, tactics_stat: 8, morale: 90, salary_daily: 190, bonus_hire: 34000, signing_bonus: 34000, background: "Electronic warfare specialist and sensor jammer prodigy.", traits: "ECM Pulse (-20% Enemy Hit)", bio: "Electronic warfare specialist and sensor jammer prodigy." },
        { id: "plt_syndicate_01", character_id: "pilot_syndicate_nadia", name: "Nadia 'Spark' Ortiz", callsign: "SPARK", faction: "faction_syndicate", portrait: spr_portrait_nadia, accuracy: 72, reflexes: 65, combat_stat: 7, tactics_stat: 7, morale: 95, salary_daily: 170, bonus_hire: 31000, signing_bonus: 31000, background: "Asteroid belt mechanic who can patch hulls under direct mortar fire.", traits: "Field Rig (+25% Scrap Salvage)", bio: "Asteroid belt mechanic who can patch hulls under direct mortar fire." },
        { id: "plt_syndicate_02", character_id: "pilot_syndicate_jackal", name: "'Jackal' Jax Vance", callsign: "JACKAL", faction: "faction_syndicate", portrait: spr_portrait_jackal, accuracy: 80, reflexes: 78, combat_stat: 8, tactics_stat: 8, morale: 65, salary_daily: 230, bonus_hire: 41000, signing_bonus: 41000, background: "Mercenary skirmisher fighting purely for cold credits.", traits: "Harpoon Tether (Pins Mechs)", bio: "Mercenary skirmisher fighting purely for cold credits." },
        { id: "plt_zaibatsu_01", character_id: "pilot_zaibatsu_null07", name: "Null-07 (Ren)", callsign: "NULL", faction: "faction_zaibatsu", portrait: spr_portrait_null07, accuracy: 96, reflexes: 88, combat_stat: 10, tactics_stat: 9, morale: 50, salary_daily: 320, bonus_hire: 65000, signing_bonus: 65000, background: "Escaped Zaibatsu test subject with spinal neural-jack implants.", traits: "Neural Link (+2 Action in 1st Turn)", bio: "Escaped Zaibatsu test subject with spinal neural-jack implants." },
        { id: "plt_zaibatsu_02", character_id: "pilot_zaibatsu_maya", name: "Maya 'Kestrel' Zhao", callsign: "KESTREL", faction: "faction_zaibatsu", portrait: spr_portrait_renzo, accuracy: 84, reflexes: 75, combat_stat: 8, tactics_stat: 8, morale: 85, salary_daily: 240, bonus_hire: 46000, signing_bonus: 46000, background: "Former corporate security ace who bought out her debt contract.", traits: "Sub-Drone Swarm Support", bio: "Former corporate security ace who bought out her debt contract." }
    ]
};

for (var _init_pi = 0; _init_pi < array_length(facilities.roster_pilots); _init_pi++) {
    scr_pilot_ensure_stats(facilities.roster_pilots[_init_pi]);
    if (variable_struct_get(facilities.roster_pilots[_init_pi], "is_player_commander") ?? false) {
        facilities.roster_pilots[_init_pi].rank = "Operator";
        facilities.roster_pilots[_init_pi].rank_idx = 2;
    }
}

// Milestone 55: Squadron Perks & PMC Karma Alignment Engine
squadron_perks = [];
pmc_karma_noble = 50;
pmc_karma_pragmatist = 50;
pmc_karma_profiteer = 20;

get_pmc_karma_alignment = function() {
    if (pmc_karma_noble >= pmc_karma_pragmatist && pmc_karma_noble >= pmc_karma_profiteer) {
        return "NOBLE PEACEKEEPER";
    } else if (pmc_karma_pragmatist >= pmc_karma_noble && pmc_karma_pragmatist >= pmc_karma_profiteer) {
        return "CORPORATE PRAGMATIST";
    } else {
        return "BLOODHOUND WAR PROFITEER";
    }
};

// 7. Strategic Resource Nodes (docs/06_resource_operations.md)
nodes = [
    {
        id: "node_asteroid_c14",
        name: "Asteroid Belt C-14",
        sphere: "Asteroid Belt",
        resource_group: "Tungsten",
        owner_id: "player",
        primary_yield: "mat_tungsten",
        secondary_yield: "mat_silica_carb",
        yield_rate_primary: 4,
        yield_rate_secondary: 3,
        threat_level_pct: 20,
        node_hp: 140,
        node_max_hp: 140,
        fortification_tier: 1,
        garrison_cr: 95,
        disrupted_turns: 0,
        contested_turns: 0,
        current_storage: { mat_tungsten: 18, mat_silica_carb: 12 },
        assigned_mech_id: "Unassigned",
        assigned_mech_name: "",
        assigned_pilot_name: "Unassigned",
        extracted_today: false,
        escort_bonus_used: false,
        status: "ACTIVE_MINING"
    },
    {
        id: "node_moon_io4",
        name: "Volcanic Moon Io-IV",
        sphere: "Jovian Outer Sphere",
        resource_group: "Silica",
        owner_id: "unclaimed",
        primary_yield: "mat_silica_carb",
        secondary_yield: "mat_tungsten",
        yield_rate_primary: 6,
        yield_rate_secondary: 2,
        threat_level_pct: 35,
        node_hp: 100,
        node_max_hp: 100,
        fortification_tier: 0,
        garrison_cr: 80,
        disrupted_turns: 0,
        contested_turns: 0,
        current_storage: { mat_silica_carb: 0, mat_tungsten: 0 },
        assigned_mech_id: "Unassigned",
        assigned_pilot_name: "Unassigned",
        status: "UNCLAIMED"
    },
    {
        id: "node_gas_giant",
        name: "Gas Giant Orbital Ring",
        sphere: "Saturnian Outer Sphere",
        resource_group: "Tritium",
        owner_id: "unclaimed",
        primary_yield: "mat_tritium",
        secondary_yield: "none",
        yield_rate_primary: 3,
        yield_rate_secondary: 0,
        threat_level_pct: 50,
        node_hp: 100,
        node_max_hp: 100,
        fortification_tier: 0,
        garrison_cr: 80,
        disrupted_turns: 0,
        contested_turns: 0,
        current_storage: { mat_tritium: 0 },
        assigned_mech_id: "Unassigned",
        assigned_pilot_name: "Unassigned",
        status: "UNCLAIMED"
    },
    {
        id: "node_shipyard_omega",
        name: "Derelict Shipyard Omega",
        sphere: "Asteroid Belt",
        resource_group: "Flux",
        owner_id: "unclaimed",
        primary_yield: "mat_syn_flux",
        secondary_yield: "item_slag",
        yield_rate_primary: 3,
        yield_rate_secondary: 2,
        threat_level_pct: 65,
        node_hp: 100,
        node_max_hp: 100,
        fortification_tier: 0,
        garrison_cr: 80,
        disrupted_turns: 0,
        contested_turns: 0,
        current_storage: { mat_syn_flux: 0, item_slag: 0 },
        assigned_mech_id: "Unassigned",
        assigned_pilot_name: "Unassigned",
        status: "UNCLAIMED"
    }
];

// Active Raid Alert State
pending_raid = undefined;

// 8. Dynamic Narrative Events Engine (docs/08_narrative_events.md)
narrative_events_list = [];
galactic_intel_wire = [];
active_event_popup = undefined;

sanitize_ascii_text = function(_val) {
    var _raw = is_string(_val) ? _val : string(_val);
    var _out = "";
    var _len = string_length(_raw);
    for (var _si = 1; _si <= _len; _si++) {
        var _ch = string_char_at(_raw, _si);
        var _o = ord(_ch);
        if (_o <= 127) {
            _out += _ch;
        } else {
            _out += "-";
        }
    }
    _out = string_replace_all(_out, chr(47) + chr(47), "/ /");
    return _out;
};

load_narrative_events = function() {
    var _paths = ["narrative_events.json", "datafiles/narrative_events.json"];
    for (var _pi = 0; _pi < array_length(_paths); _pi++) {
        var _fp = _paths[_pi];
        if (!file_exists(_fp)) continue;
        var _buf_ne = -1;
        try {
            _buf_ne = buffer_load(_fp);
            if (_buf_ne != -1) {
                var _str = buffer_read(_buf_ne, buffer_string);
                buffer_delete(_buf_ne);
                _buf_ne = -1;
                var _data = json_parse(_str);
                if (is_struct(_data)) {
                    var _ev_arr = variable_struct_get(_data, "events");
                    if (is_array(_ev_arr)) {
                        for (var _ei = 0; _ei < array_length(_ev_arr); _ei++) {
                            var _ev = _ev_arr[_ei];
                            if (!is_struct(_ev)) continue;
                            if (variable_struct_exists(_ev, "title")) _ev.title = sanitize_ascii_text(_ev.title);
                            if (variable_struct_exists(_ev, "sender")) _ev.sender = sanitize_ascii_text(_ev.sender);
                            if (variable_struct_exists(_ev, "category")) _ev.category = sanitize_ascii_text(_ev.category);
                            if (variable_struct_exists(_ev, "body")) _ev.body = sanitize_ascii_text(_ev.body);
                            if (variable_struct_exists(_ev, "choices") && is_array(_ev.choices)) {
                                for (var _ci = 0; _ci < array_length(_ev.choices); _ci++) {
                                    var _ch = _ev.choices[_ci];
                                    if (!is_struct(_ch)) continue;
                                    if (variable_struct_exists(_ch, "label")) _ch.label = sanitize_ascii_text(_ch.label);
                                    if (variable_struct_exists(_ch, "desc")) _ch.desc = sanitize_ascii_text(_ch.desc);
                                    if (variable_struct_exists(_ch, "consequence_desc")) _ch.consequence_desc = sanitize_ascii_text(_ch.consequence_desc);
                                }
                            }
                        }
                        narrative_events_list = _ev_arr;
                    }
                    var _wire_arr = variable_struct_get(_data, "galactic_intel_wire");
                    if (is_array(_wire_arr)) {
                        for (var _wi = 0; _wi < array_length(_wire_arr); _wi++) {
                            var _witem = _wire_arr[_wi];
                            if (!is_struct(_witem)) continue;
                            if (variable_struct_exists(_witem, "id")) variable_struct_set(_witem, "id", sanitize_ascii_text(variable_struct_get(_witem, "id")));
                            if (variable_struct_exists(_witem, "topic")) _witem.topic = sanitize_ascii_text(_witem.topic);
                            if (variable_struct_exists(_witem, "faction_scope")) _witem.faction_scope = sanitize_ascii_text(_witem.faction_scope);
                            if (variable_struct_exists(_witem, "headline")) _witem.headline = sanitize_ascii_text(_witem.headline);
                        }
                        galactic_intel_wire = _wire_arr;
                    }
                    show_debug_message("[obj_GameManager] Loaded " + string(array_length(narrative_events_list)) + " narrative events and " + string(array_length(galactic_intel_wire)) + " intel wire entries.");
                    return;
                }
            }
        } catch (_ex) {
            if (_buf_ne != -1 && buffer_exists(_buf_ne)) buffer_delete(_buf_ne);
            show_debug_message("[obj_GameManager] Exception loading narrative events: " + string(_ex));
        }
    }
};
load_narrative_events();

sanitize_lore_value = function(_val) {
    if (is_string(_val)) return sanitize_ascii_text(_val);
    if (is_array(_val)) {
        for (var _ai = 0; _ai < array_length(_val); _ai++) {
            _val[_ai] = sanitize_lore_value(_val[_ai]);
        }
        return _val;
    }
    if (is_struct(_val)) {
        var _keys = variable_struct_get_names(_val);
        for (var _ki = 0; _ki < array_length(_keys); _ki++) {
            var _k = _keys[_ki];
            variable_struct_set(_val, _k, sanitize_lore_value(variable_struct_get(_val, _k)));
        }
        return _val;
    }
    return _val;
};

load_competitor_ai_lore = function() {
    var _paths = [
        "competitor_ai_lore.json",
        "datafiles/competitor_ai_lore.json",
        working_directory + "competitor_ai_lore.json",
        working_directory + "datafiles/competitor_ai_lore.json"
    ];
    for (var _pi = 0; _pi < array_length(_paths); _pi++) {
        var _fp = _paths[_pi];
        if (!file_exists(_fp)) continue;
        var _buf_l = -1;
        try {
            _buf_l = buffer_load(_fp);
            if (_buf_l != -1) {
                var _raw_l = buffer_read(_buf_l, buffer_string);
                buffer_delete(_buf_l);
                _buf_l = -1;
                var _parsed_l = json_parse(_raw_l);
                if (is_struct(_parsed_l)) {
                    competitor_ai_lore = sanitize_lore_value(_parsed_l);
                    show_debug_message("[obj_GameManager] Loaded competitor_ai_lore.json from " + _fp);
                    return true;
                }
            }
        } catch (_ex_l) {
            if (_buf_l != -1 && buffer_exists(_buf_l)) buffer_delete(_buf_l);
            show_debug_message("[obj_GameManager] Warning loading competitor_ai_lore.json: " + string(_ex_l));
        }
    }
    return false;
};
load_competitor_ai_lore();

parts_fabrication_data = undefined;

load_parts_fabrication_data = function() {
    var _paths = [
        "parts_fabrication.json",
        "datafiles/parts_fabrication.json",
        working_directory + "parts_fabrication.json",
        working_directory + "datafiles/parts_fabrication.json"
    ];
    for (var _pi = 0; _pi < array_length(_paths); _pi++) {
        var _fp = _paths[_pi];
        if (!file_exists(_fp)) continue;
        var _buf_p = -1;
        try {
            _buf_p = buffer_load(_fp);
            if (_buf_p != -1) {
                var _raw_p = buffer_read(_buf_p, buffer_string);
                buffer_delete(_buf_p);
                _buf_p = -1;
                var _parsed_p = json_parse(_raw_p);
                if (is_struct(_parsed_p) && variable_struct_exists(_parsed_p, "starter_parts") && variable_struct_exists(_parsed_p, "fabrication_catalog")) {
                    parts_fabrication_data = sanitize_lore_value(_parsed_p);
                    show_debug_message("[obj_GameManager] Loaded parts_fabrication.json from " + _fp);
                    return true;
                }
            }
        } catch (_ex_p) {
            if (_buf_p != -1 && buffer_exists(_buf_p)) buffer_delete(_buf_p);
            show_debug_message("[obj_GameManager] Warning loading parts_fabrication.json: " + string(_ex_p));
        }
    }
    parts_fabrication_data = {
        starter_parts: get_starter_parts_struct(),
        fabrication_catalog: { heads: [], torsos: [], arms: [], legs: [], backpacks: [], weapons: [] }
    };
    return false;
};
load_parts_fabrication_data();

is_part_recipe_unlocked = function(_entry) {
    if (!is_struct(_entry) || !variable_struct_exists(_entry, "recipe")) return false;
    var _rec = _entry.recipe;
    var _ctier = variable_struct_exists(facilities, "crucible_tier") ? facilities.crucible_tier : 1;
    var _req_ct = variable_struct_get(_rec, "req_crucible_tier") ?? 1;
    if (_ctier < _req_ct) return false;

    var _tids = variable_struct_get(_rec, "req_tech_ids");
    if (!is_array(_tids) || array_length(_tids) == 0) return true;
    for (var _ti = 0; _ti < array_length(_tids); _ti++) {
        if (scr_research_is_unlocked(_tids[_ti])) return true;
    }
    return false;
};

push_corp_intel_alert = function(_msg) {
    var _clean = sanitize_ascii_text(_msg);
    if (!is_array(pending_corp_intel_feed)) pending_corp_intel_feed = [];
    array_insert(pending_corp_intel_feed, 0, _clean);
    if (array_length(pending_corp_intel_feed) > 16) array_pop(pending_corp_intel_feed);
    if (is_array(last_turn_events)) array_push(last_turn_events, _clean);
    if (instance_exists(obj_HQTerminal) && variable_instance_exists(obj_HQTerminal, "alerts_feed") && is_array(obj_HQTerminal.alerts_feed)) {
        array_insert(obj_HQTerminal.alerts_feed, 0, _clean);
        while (array_length(obj_HQTerminal.alerts_feed) > 12) array_pop(obj_HQTerminal.alerts_feed);
        obj_HQTerminal.alert_index = 0;
    }
};

get_corp_stance_bark = function(_corp_id, _stance) {
    if (is_struct(competitor_ai_lore) && variable_struct_exists(competitor_ai_lore, "stance_comms_barks")) {
        var _sb = variable_struct_get(competitor_ai_lore, "stance_comms_barks");
        if (is_struct(_sb) && variable_struct_exists(_sb, _corp_id)) {
            var _cb = variable_struct_get(_sb, _corp_id);
            if (is_struct(_cb) && variable_struct_exists(_cb, _stance)) {
                var _arr = variable_struct_get(_cb, _stance);
                if (is_array(_arr) && array_length(_arr) > 0) {
                    return string(_arr[irandom(array_length(_arr) - 1)]);
                }
            }
        }
    }
    return string_upper(_corp_id) + " EXECUTED [" + string(_stance) + "]";
};

get_corp_elimination_chronicle = function(_corp_id, _path) {
    if (is_struct(competitor_ai_lore) && variable_struct_exists(competitor_ai_lore, "elimination_chronicles")) {
        var _ec = variable_struct_get(competitor_ai_lore, "elimination_chronicles");
        if (is_struct(_ec) && variable_struct_exists(_ec, _corp_id)) {
            var _cc = variable_struct_get(_ec, _corp_id);
            if (is_struct(_cc) && variable_struct_exists(_cc, _path)) {
                return string(variable_struct_get(_cc, _path));
            }
        }
    }
    return "";
};

get_corp_espionage_text = function(_dir_key, _kind_key, _corp_id, _thief_name, _victim_name, _asset_name) {
    var _out = string(_thief_name) + " copied " + string(_asset_name) + " from " + string(_victim_name) + ".";
    if (is_struct(competitor_ai_lore) && variable_struct_exists(competitor_ai_lore, "espionage_leak_templates")) {
        var _elt = variable_struct_get(competitor_ai_lore, "espionage_leak_templates");
        if (is_struct(_elt) && variable_struct_exists(_elt, _dir_key)) {
            var _dk = variable_struct_get(_elt, _dir_key);
            if (is_struct(_dk) && variable_struct_exists(_dk, _kind_key)) {
                var _kk = variable_struct_get(_dk, _kind_key);
                if (is_struct(_kk)) {
                    var _hdl = variable_struct_get(_kk, "headline") ?? "ESPIONAGE EVENT";
                    var _dsp = variable_struct_get(_kk, "dispatch") ?? _out;
                    if (variable_struct_exists(_kk, "by_corp") && is_struct(_kk.by_corp) && variable_struct_exists(_kk.by_corp, _corp_id)) {
                        _dsp = string(variable_struct_get(_kk.by_corp, _corp_id));
                    }
                    _dsp = string_replace_all(_dsp, "{thief_name}", string(_thief_name));
                    _dsp = string_replace_all(_dsp, "{victim_name}", string(_victim_name));
                    _dsp = string_replace_all(_dsp, "{asset_name}", string(_asset_name));
                    _out = string(_hdl) + ": " + _dsp;
                }
            }
        }
    }
    return sanitize_ascii_text(_out);
};

init_competitor_catalog();

// =============================================================================
// EXPANDED MOBILE SUIT UNIVERSE & CATALOG ENGINE (docs/29)
// =============================================================================
mobile_suit_catalog = {};

init_master_mobile_suit_catalog = function() {
    var _loaded = false;
    var _paths = ["mobile_suits/mobile_suit_catalog.json", "mobile_suit_catalog.json"];
    for (var p = 0; p < array_length(_paths); p++) {
        var _fp = _paths[p];
        if (file_exists(_fp)) {
            try {
                var _buf = buffer_load(_fp);
                var _str = buffer_read(_buf, buffer_string);
                buffer_delete(_buf);
                var _parsed = json_parse(_str);
                if (is_struct(_parsed)) {
                    mobile_suit_catalog = _parsed;
                    _loaded = true;
                    show_debug_message("[obj_GameManager] Successfully loaded " + string(variable_struct_names_count(mobile_suit_catalog)) + " mobile suits from " + _fp);
                    break;
                }
            } catch (_ex) {
                show_debug_message("[obj_GameManager] Error loading " + _fp + ": " + string(_ex));
            }
        }
    }

    if (!_loaded || variable_struct_names_count(mobile_suit_catalog) == 0) {
        show_debug_message("[obj_GameManager] Initializing catalog fallback memory.");
    }
};

get_mobile_suit = function(_id) {
    if (is_struct(mobile_suit_catalog) && variable_struct_exists(mobile_suit_catalog, _id)) {
        return variable_struct_get(mobile_suit_catalog, _id);
    }
    return undefined;
};

get_suits_by_faction = function(_faction_id) {
    var _res = [];
    if (!is_struct(mobile_suit_catalog)) return _res;
    var _names = variable_struct_get_names(mobile_suit_catalog);
    for (var i = 0; i < array_length(_names); i++) {
        var _suit = variable_struct_get(mobile_suit_catalog, _names[i]);
        if (is_struct(_suit) && variable_struct_get(_suit, "faction_id") == _faction_id) {
            array_push(_res, _suit);
        }
    }
    return _res;
};

get_mass_production_candidates = function(_faction_id) {
    var _res = [];
    if (!is_struct(mobile_suit_catalog)) return _res;
    var _names = variable_struct_get_names(mobile_suit_catalog);
    for (var i = 0; i < array_length(_names); i++) {
        var _suit = variable_struct_get(mobile_suit_catalog, _names[i]);
        if (is_struct(_suit) && variable_struct_get(_suit, "faction_id") == _faction_id && (variable_struct_get(_suit, "mass_production_line") ?? false)) {
            array_push(_res, _suit);
        }
    }
    return _res;
};

get_suits_by_era = function(_era) {
    var _res = [];
    if (!is_struct(mobile_suit_catalog)) return _res;
    var _names = variable_struct_get_names(mobile_suit_catalog);
    for (var i = 0; i < array_length(_names); i++) {
        var _suit = variable_struct_get(mobile_suit_catalog, _names[i]);
        if (is_struct(_suit) && variable_struct_get(_suit, "era") == _era) {
            array_push(_res, _suit);
        }
    }
    return _res;
};

init_master_mobile_suit_catalog();

trigger_event_by_id = function(_event_id) {
    for (var e = 0; e < array_length(narrative_events_list); e++) {
        if (variable_struct_get(narrative_events_list[e], "id") == _event_id) {
            active_event_popup = narrative_events_list[e];
            time_speed = 0; // Pause simulation for commander decision
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("INCOMING HIGH-PRIORITY TRANSMISSION!", c_yellow);
            }
            return true;
        }
    }
    return false;
};

// Narrative Story Episodes Seen State (Doc 51)
story_episodes_seen = {};

// 9. Daily Simulation Advancement Method (docs/01, 04, 06, 07)
end_turn = function() {
    // Check Campaign Story Milestone Episodes & Multi-Leader Summits (Doc 51 & Doc 52)
    if (current_turn == 5 && !variable_struct_exists(story_episodes_seen, "ep_02_shadows_over_mars")) {
        variable_struct_set(story_episodes_seen, "ep_02_shadows_over_mars", true);
        scr_vn_start_episode("ep_02_shadows_over_mars");
    } else if (current_turn == 7 && !variable_struct_exists(story_episodes_seen, "ep_summit_phobos_crisis")) {
        variable_struct_set(story_episodes_seen, "ep_summit_phobos_crisis", true);
        scr_vn_start_episode("ep_summit_phobos_crisis");
    } else if (current_turn == 12 && !variable_struct_exists(story_episodes_seen, "ep_summit_transhumanist_schism")) {
        variable_struct_set(story_episodes_seen, "ep_summit_transhumanist_schism", true);
        scr_vn_start_episode("ep_summit_transhumanist_schism");
    } else if (current_turn == 18 && !variable_struct_exists(story_episodes_seen, "ep_summit_sol_monopoly")) {
        variable_struct_set(story_episodes_seen, "ep_summit_sol_monopoly", true);
        scr_vn_start_episode("ep_summit_sol_monopoly");
    } else if (current_turn == 9 && !variable_struct_exists(story_episodes_seen, "ep_war_terran_vs_colony")) {
        variable_struct_set(story_episodes_seen, "ep_war_terran_vs_colony", true);
        scr_vn_start_episode("ep_war_terran_vs_colony");
    } else if (current_turn == 11 && !variable_struct_exists(story_episodes_seen, "ep_trade_rival_valkyrie_deal")) {
        variable_struct_set(story_episodes_seen, "ep_trade_rival_valkyrie_deal", true);
        scr_vn_start_episode("ep_trade_rival_valkyrie_deal");
    } else if (current_turn == 14 && !variable_struct_exists(story_episodes_seen, "ep_war_zaibatsu_vs_tharsis")) {
        variable_struct_set(story_episodes_seen, "ep_war_zaibatsu_vs_tharsis", true);
        scr_vn_start_episode("ep_war_zaibatsu_vs_tharsis");
    } else if (current_turn == 16 && !variable_struct_exists(story_episodes_seen, "ep_trade_rival_hyperion_arms")) {
        variable_struct_set(story_episodes_seen, "ep_trade_rival_hyperion_arms", true);
        scr_vn_start_episode("ep_trade_rival_hyperion_arms");
    } else if (current_turn == 19 && !variable_struct_exists(story_episodes_seen, "ep_war_syndicate_vs_sidereal")) {
        variable_struct_set(story_episodes_seen, "ep_war_syndicate_vs_sidereal", true);
        scr_vn_start_episode("ep_war_syndicate_vs_sidereal");
    } else if (current_turn == 22 && !variable_struct_exists(story_episodes_seen, "ep_ceasefire_terran_colony")) {
        variable_struct_set(story_episodes_seen, "ep_ceasefire_terran_colony", true);
        scr_vn_start_episode("ep_ceasefire_terran_colony");
    }
    var _diff_prof = get_difficulty_profile();
    // Combined player royalty setback / tender undercut multiplier (capped at -25%, floor 0.75)
    var _player_roy_mult = 1.0;
    if ((variable_instance_exists(id, "player_royalty_setback_turns") && player_royalty_setback_turns > 0) ||
        (variable_instance_exists(id, "player_contract_undercut_turns") && player_contract_undercut_turns > 0)) {
        var _pen_r = ((player_royalty_setback_turns > 0) ? 0.20 : 0.0) + ((player_contract_undercut_turns > 0) ? 0.15 : 0.0);
        _player_roy_mult = max(0.75, 1.0 - _pen_r);
    }

    // Pay passive Patented Alloy Licensing Royalties each turn
    if (alloy_patent_royalties > 0) {
        var _patent_pay = round(alloy_patent_royalties * _diff_prof.payout_mult * _player_roy_mult);
        funds += _patent_pay;
        array_push(last_turn_events, "* PATENT ROYALTIES: +" + string(_patent_pay) + " Cr from licensed custom alloys!");
    }

    current_turn++;
    daily_extractions_used = 0;
    daily_drills_used = 0;
    daily_extractions_max = 3;
    last_extraction_report = undefined;
    current_cycle_day++;
    if (current_cycle_day > 365) {
        current_cycle_day = 1;
        current_cycle_year++;
    }

    last_turn_events = [];
    array_push(last_turn_events, "=== STRATEGIC TURN " + string(current_turn) + " REPORT // CYCLE Y" + string(current_cycle_year) + " D" + string(current_cycle_day) + " ===");

    // 0b. Mobile Foundry Ship (USN-X Hephaestus) Turn Reset, Sol War Demographics & Crises
    ensure_wave2_state();
    unseal_ancestral_heirlooms();
    ensure_flagship_nav_fields();
    if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "advance_war_demographics_turn")) {
        obj_FactionManager.advance_war_demographics_turn();
    }
    check_and_advance_faction_crises();
    flagship.moved_this_turn = false;
    var _dock_t = scr_territory_get(flagship.current_sector_id);
    if (!is_undefined(_dock_t)) {
        var _is_hostile_dock = (_dock_t.controlling_faction == "faction_c");
        if (!_is_hostile_dock && _dock_t.controlling_faction != "pmc" && instance_exists(obj_FactionManager)) {
            var _rep_d = obj_FactionManager.get_standing(_dock_t.controlling_faction);
            if (_rep_d < 0) _is_hostile_dock = true;
        }
        if (_is_hostile_dock) {
            flagship.interception_threat = min(100, flagship.interception_threat + 25);
            if (flagship.interception_threat >= 100) {
                flagship.boarding_alert = true;
                array_push(last_turn_events, "! RED ALERT: SYNDICATE BOARDERS INTERCEPTED USN-X HEPHAESTUS AT " + string_upper(_dock_t.name) + "!");
            } else {
                array_push(last_turn_events, "! HOSTILE ORBIT: Interception Threat rose to " + string(flagship.interception_threat) + "% at " + _dock_t.name + ".");
            }
        } else {
            flagship.interception_threat = max(0, flagship.interception_threat - 20);
            if (flagship.interception_threat < 100) flagship.boarding_alert = false;
        }
    }

    // 1. Economic Flow: Retainers (scales with PMC sovereignty) minus upkeep & payroll
    var _pmc_dom_pct = (instance_exists(obj_FactionManager) && variable_struct_exists(obj_FactionManager.territory_control, "pmc_pct")) ? obj_FactionManager.territory_control.pmc_pct : 0;
    var _daily_retainer = 1200 + (_pmc_dom_pct * 450);
    var _daily_salaries = 0;
    for (var p = 0; p < array_length(facilities.roster_pilots); p++) {
        _daily_salaries += facilities.roster_pilots[p].salary_daily;
    }
    for (var eg = 0; eg < array_length(facilities.roster_engineers); eg++) {
        _daily_salaries += facilities.roster_engineers[eg].salary_daily;
    }
    // Fleet Chassis Maintenance (Game Master Decision: Tritium fuel only burns on Battle/Sortie launch, not idle days)
    var _num_mechs = (variable_struct_exists(inventory, "deployable_mechs") && is_array(inventory.deployable_mechs)) ? array_length(inventory.deployable_mechs) : 0;
    total_fleet_upkeep_cr = floor(_num_mechs * mech_upkeep_cr_per_unit * _diff_prof.upkeep_mult);
    total_fleet_tritium_burn = (_num_mechs > 0) ? max(1, ceil(min(4, _num_mechs) / mech_upkeep_tritium_ratio)) : 0;
    if (get_raw_material("mat_tritium") > 0) supply_starvation = false;

    var _daily_maintenance = floor((150 + (facilities.assembly_lines - 1) * 75) * _diff_prof.upkeep_mult) + total_fleet_upkeep_cr;
    var _net_flow = _daily_retainer - _daily_salaries - _daily_maintenance;
    funds += _net_flow;
    array_push(last_turn_events, "* Fiscal Ledger: Net Cashflow " + (_net_flow >= 0 ? "+" : "") + string(_net_flow) + " Cr (Treasury: " + string(funds) + " Cr)");

    // 1b. Corporate Stock Exchange Dividends & Royalties (docs/28)
    var _total_dividends = 0;
    var _total_royalties = 0;
    var _corp_list = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
    for (var ci = 0; ci < 4; ci++) {
        var _c_id = _corp_list[ci];
        if (variable_struct_exists(rival_corporations, _c_id)) {
            var _rcp = variable_struct_get(rival_corporations, _c_id);
            if (!_rcp.is_acquired && !(variable_struct_get(_rcp, "is_destroyed") ?? false)) {
                calculate_rival_share_price(_c_id);
                if (_rcp.player_shares > 0) {
                    var _div = floor(_rcp.player_shares * (_rcp.share_price_cr * 0.002));
                    _total_dividends += _div;
                    array_push(last_turn_events, "* Equity Dividend: " + _rcp.ticker + " (" + string(_rcp.player_equity_pct) + "%) paid +" + string(_div) + " Cr");
                }
                if (_rcp.player_equity_pct >= 51.0) {
                    var _royalty = floor(_rcp.market_share_pct * 850);
                    _total_royalties += _royalty;
                    array_push(last_turn_events, "* Majority Stake Royalty: Extracted +" + string(_royalty) + " Cr from " + _rcp.ticker + " operations");
                }
            }
        }
    }
    if (_total_dividends > 0 || _total_royalties > 0) {
        funds += (_total_dividends + _total_royalties);
    }

    // Check Supply Starvation & Fuel Reserves (Goal A)
    var _tritium_cur = variable_struct_exists(inventory.raw_materials, "mat_tritium") ? inventory.raw_materials.mat_tritium : 0;
    if (funds < 0 || _tritium_cur < 0) {
        supply_starvation = true;
        array_push(last_turn_events, "! LOGISTICS DEFICIT: Fleet is suffering from lack of maintenance/fuel! Combat readiness severely degraded (-2 AP, -25% Evasion).");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("LOGISTICS CRISIS: SUPPLY STARVATION ACTIVE!", c_red);
        }
    } else {
        supply_starvation = false;
    }

    // (Pilot recovery & fatigue recovery consolidated in Step 5 below to prevent double-ticking)

    // 2. Resource Mining Node Extractions (docs/06, docs/75, A-183)
    for (var n = 0; n < array_length(nodes); n++) {
        var _node = nodes[n];
        _node.extracted_today = false;
        _node.escort_bonus_used = false;
        if (_node.status == "ACTIVE_MINING") {
            if ((variable_struct_get(_node, "disrupted_turns") ?? 0) > 0) {
                _node.disrupted_turns -= 1;
                array_push(last_turn_events, "! MINING DISRUPTED: " + _node.name + " extraction offline this turn from sabotage!");
                continue;
            }
            // Flagship In-Sphere Refining Multiplier (Docs 23 & 24)
            var _sphere_mult = 1.0;
            if (is_node_in_hephaestus_sphere(_node)) {
                var _m_tier = flagship.upgrades.mining_tier;
                var _tier_mults = [1.25, 1.50, 2.00, 2.50, 3.50];
                _sphere_mult = _tier_mults[clamp(_m_tier - 1, 0, 4)];
                if (flagship.specialization_protocol == "forge_titan") {
                    _sphere_mult *= 1.5;
                }
            }
            var _has_escort_n = (variable_struct_exists(_node, "assigned_mech_id") && _node.assigned_mech_id != "Unassigned" && _node.assigned_mech_id != "");
            var _escort_mult = _has_escort_n ? 1.35 : 1.0;
            var _yield_p = max(1, floor(_node.yield_rate_primary * _sphere_mult * _escort_mult));
            if (_has_escort_n) _yield_p += 1;
            var _yield_s = (_node.yield_rate_secondary > 0) ? max(1, floor(_node.yield_rate_secondary * _sphere_mult * _escort_mult)) : 0;
            if (has_mutator("SCARCITY_PROTOCOL")) {
                _yield_p = max(1, floor(_yield_p * 0.70));
                _yield_s = (_yield_s > 0) ? max(1, floor(_yield_s * 0.70)) : 0;
            }

            if (_node.primary_yield != "none") {
                var _cy_p = (variable_struct_exists(_node.current_storage, _node.primary_yield) ? variable_struct_get(_node.current_storage, _node.primary_yield) : 0); variable_struct_set(_node.current_storage, _node.primary_yield, _cy_p + _yield_p);
            }
            if (_node.secondary_yield != "none") {
                var _cy_s = (variable_struct_exists(_node.current_storage, _node.secondary_yield) ? variable_struct_get(_node.current_storage, _node.secondary_yield) : 0); variable_struct_set(_node.current_storage, _node.secondary_yield, _cy_s + _yield_s);
            }
            var _b_tag = (_sphere_mult > 1.0) ? " [FLAGSHIP REFINED]" : "";
            if (_has_escort_n) _b_tag += " [ESCORT +35%]";
            array_push(last_turn_events, "* Mining Operation: " + _node.name + " mined +" + string(_yield_p) + " " + _node.primary_yield + _b_tag);

            // Ambient Threat Raid Roll
            var _raid_roll = random(100);
            if (_raid_roll < _node.threat_level_pct * 0.15) {
                pending_raid = {
                    node_index: n,
                    node_name: _node.name,
                    assigned_mech: get_node_escort_mech_name(_node),
                    assigned_pilot: _node.assigned_pilot_name
                };
                array_push(last_turn_events, "! PIRATE SORTIE ALERT: " + _node.name + " is being raided!");
                if (instance_exists(obj_HQTerminal)) {
                    obj_HQTerminal.show_toast("ALERT: " + _node.name + " UNDER PIRATE ATTACK!", c_red);
                }
            }
        } else if (_node.status == "CORP_CONTROLLED") {
            if ((variable_struct_get(_node, "disrupted_turns") ?? 0) > 0) {
                _node.disrupted_turns -= 1;
            } else {
                var _own_id = variable_struct_get(_node, "owner_id") ?? "";
                if (_own_id != "" && variable_struct_exists(rival_corporations, _own_id)) {
                    var _own_rc = variable_struct_get(rival_corporations, _own_id);
                    if (is_struct(_own_rc) && !(_own_rc.is_acquired || (variable_struct_get(_own_rc, "is_destroyed") ?? false)) && variable_struct_exists(_own_rc, "mineral_stock") && is_struct(_own_rc.mineral_stock)) {
                        var _rg = string_lower(variable_struct_get(_node, "resource_group") ?? "Tungsten");
                        if (!variable_struct_exists(_own_rc.mineral_stock, _rg)) _rg = "tungsten";
                        var _cur_ms = variable_struct_get(_own_rc.mineral_stock, _rg) ?? 0;
                        variable_struct_set(_own_rc.mineral_stock, _rg, _cur_ms + max(1, variable_struct_get(_node, "yield_rate_primary") ?? 2));
                    }
                }
            }
        }
    }

    // 3. Advance Assembly Lines (docs/07)
    for (var i = array_length(facilities.active_fabrications) - 1; i >= 0; i--) {
        var _fab = facilities.active_fabrications[i];
        _fab.days_remaining--;
        if (_fab.days_remaining <= 0) {
            var _bp_data = undefined;
            if (instance_exists(obj_BlueprintManager)) {
                _bp_data = obj_BlueprintManager.get_blueprint(_fab.mech_blueprint);
            }
            var _mech_armor = variable_struct_exists(_fab, "armor_rating") ? _fab.armor_rating : ((!is_undefined(_bp_data) && variable_struct_exists(_bp_data, "armor_rating")) ? _bp_data.armor_rating : 850);
            var _mech_power = variable_struct_exists(_fab, "power_output") ? _fab.power_output : ((!is_undefined(_bp_data) && variable_struct_exists(_bp_data, "power_output")) ? _bp_data.power_output : 12);
            var _mech_speed = variable_struct_exists(_fab, "speed") ? _fab.speed : ((!is_undefined(_bp_data) && variable_struct_exists(_bp_data, "speed")) ? _bp_data.speed : 45);
            var _mech_class = variable_struct_exists(_fab, "mech_class") ? _fab.mech_class : ((!is_undefined(_bp_data) && variable_struct_exists(_bp_data, "class")) ? _bp_data.class : "Heavy Assault");
            var _fab_alloy = variable_struct_exists(_fab, "alloy_id") ? _fab.alloy_id : "alloy_vanguard_comp";
            var _fab_spr = variable_struct_exists(_fab, "sprite_asset") ? _fab.sprite_asset : spr_ms_ironclad_idle;
            var _fab_grade = variable_struct_exists(_fab, "quality_grade") ? _fab.quality_grade : "C";
            var _fab_lin = variable_struct_exists(_fab, "lineage_idx") ? _fab.lineage_idx : foundry_lineage;
            var _fab_spec = variable_struct_exists(_fab, "spec_type") ? _fab.spec_type : "STANDARD";
            var _fab_wpns = variable_struct_exists(_fab, "weapons") ? _fab.weapons : ["wp_starter_mg_90", "wp_heat_hawk", "sld_ballistic_buckler"];
            var _fab_prop = variable_struct_exists(_fab, "propulsion_id") ? _fab.propulsion_id : "prop_std_biped";

            var _new_unit_id = "unit_pmc_" + string(current_turn) + "_" + string(array_length(inventory.deployable_mechs) + 1);
            array_push(inventory.deployable_mechs, {
                id: _new_unit_id,
                blueprint_id: _fab.mech_blueprint,
                callsign: _fab.name,
                name: _fab.name,
                class: _mech_class,
                lineage_idx: _fab_lin,
                alloy_id: _fab_alloy,
                sprite_asset: _fab_spr,
                quality_grade: _fab_grade,
                spec_type: _fab_spec,
                weapons: _fab_wpns,
                propulsion_id: _fab_prop,
                assigned_pilot: "Unassigned",
                status: "READY",
                current_condition_pct: 1.0,
                armor_rating: _mech_armor,
                power_output: _mech_power,
                speed: _mech_speed,
                combat_rating: floor(_mech_armor / 5 + _mech_speed / 2 + _mech_power * 3)
            });
            // Auto-slot newly completed mech into sortie squad if a slot (< 4) is open
            var _new_idx = array_length(inventory.deployable_mechs) - 1;
            if (array_length(selected_sortie_indices) < 4) array_push(selected_sortie_indices, _new_idx);
            if (variable_instance_exists(id, "active_sortie_ids") && array_length(active_sortie_ids) < 4) array_push(active_sortie_ids, _new_unit_id);
            array_push(last_turn_events, "* FACTORY ROLLOUT: " + _fab.name + " finished assembly -> transferred to Hangar!");
            array_delete(facilities.active_fabrications, i, 1);
        } else {
            array_push(last_turn_events, "* Assembly Bay: " + _fab.name + " (" + string(_fab.days_remaining) + " turns left)");
        }
    }
    if (variable_instance_exists(id, "drain_foundry_batch_queue")) {
        drain_foundry_batch_queue();
    }
    if (variable_instance_exists(id, "process_fab_contract_queue_turn")) {
        process_fab_contract_queue_turn();
    }
    if (variable_instance_exists(id, "tick_exclusivity_lockouts")) {
        tick_exclusivity_lockouts();
    }

    // Emergency Reserve Frame fallback so permadeath never soft-locks the campaign
    if (array_length(inventory.deployable_mechs) == 0) {
        var _em_id = "unit_pmc_reserve_" + string(current_turn);
        array_push(inventory.deployable_mechs, {
            id: _em_id, blueprint_id: "bp_ms_ironclad_07", callsign: "IRON-RESERVE", name: "GHA-07 Salvaged Reserve",
            class: "Medium Assault", lineage_idx: 0, alloy_id: "alloy_vanguard_comp", sprite_asset: spr_ms_pmc_aegis_visor,
            quality_grade: "C", spec_type: "RESERVE", weapons: ["wp_starter_mg_90", "wp_heat_hawk"], propulsion_id: "prop_std_biped",
            assigned_pilot: "Unassigned", status: "DAMAGED", current_condition_pct: 0.55,
            armor_rating: 480, power_output: 120, speed: 50, combat_rating: 210
        });
        sync_sortie_ids();
        array_push(last_turn_events, "* EMERGENCY RESERVE: Hangar crews assembled a salvaged GHA-07 Reserve frame (55% hull)!");
    }

    // 3b. Advance Strategic R&D Tech Tree Research Slots (Game Master Wiring Pass)
    scr_research_advance_turn();

    // 4. Advance Contract Deadlines (docs/04)
    if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "evaluate_faction_contacts")) {
        obj_FactionManager.evaluate_faction_contacts();
    }
    if (instance_exists(obj_FactionManager)) {
        for (var c = array_length(obj_FactionManager.active_contracts) - 1; c >= 0; c--) {
            var _cnt = obj_FactionManager.active_contracts[c];
            if (variable_struct_exists(_cnt, "days_remaining")) {
                _cnt.days_remaining--;
                if (_cnt.days_remaining <= 0) {
                    funds -= (variable_struct_get(_cnt, "penalty_credits") ?? 50000);
                    obj_FactionManager.modify_standing(_cnt.faction, variable_struct_get(_cnt, "reputation_penalty") ?? -20);
                    array_push(last_turn_events, "! CONTRACT BREACH: " + _cnt.title + " expired!");
                    array_delete(obj_FactionManager.active_contracts, c, 1);
                    if (instance_exists(obj_HQTerminal)) {
                        obj_HQTerminal.show_toast("CONTRACT BREACH: " + _cnt.title + " EXPIRED!", c_red);
                    }
                }
            }
        }
    }

    // 5. Hospitalized Pilot Recovery & Unified Fatigue Rest Cycle (0..100 scale, single tick)
    var _heal_rate = ((variable_struct_exists(flagship, "upgrades") && flagship.upgrades.pilot_suite_tier >= 2) ? 2 : 1) + _diff_prof.icu_heal_bonus;
    for (var p = 0; p < array_length(facilities.roster_pilots); p++) {
        var _plt = facilities.roster_pilots[p];
        var _p_name = variable_struct_get(_plt, "name") ?? "Pilot";
        var _tr_turns = variable_struct_get(_plt, "trauma_rehab_turns") ?? 0;
        if (_tr_turns > 0) {
            _plt.trauma_rehab_turns = max(0, _tr_turns - 1);
            if (_plt.trauma_rehab_turns <= 0) {
                _plt.combat_trauma_mode = "";
                _plt.morale = min(100, (variable_struct_get(_plt, "morale") ?? 75) + 10);
                _plt.resolve = min(99, (variable_struct_get(_plt, "resolve") ?? 75) + 5);
                if (instance_exists(obj_NemesisManager) && variable_instance_exists(obj_NemesisManager, "sync_pilot_trauma_to_character")) {
                    var _pid_sync = variable_struct_get(_plt, "character_id") ?? (variable_struct_get(_plt, "id") ?? "");
                    obj_NemesisManager.sync_pilot_trauma_to_character(_pid_sync, "", 0, variable_struct_get(_plt, "has_cyber_splice") ?? false);
                }
                array_push(last_turn_events, "* NEURO-COUNSELING COMPLETE: " + _p_name + " trauma cleared (+10 Morale)!");
            }
        }
        if ((variable_struct_get(_plt, "status") ?? "ACTIVE") == "HOSPITALIZED") {
            var _rec = variable_struct_get(_plt, "recovery_days") ?? (variable_struct_get(_plt, "recovery_days_left") ?? 3);
            _rec = max(0, _rec - _heal_rate);
            _plt.recovery_days = _rec;
            _plt.recovery_days_left = _rec;
            if (_rec <= 0) {
                _plt.status = "ACTIVE";
                _plt.is_deployed = false;
                _plt.fatigue = 0;
                array_push(last_turn_events, "* MEDICAL CLEARANCE: " + _p_name + " discharged from infirmary -> Ready for Sortie!");
            } else {
                array_push(last_turn_events, "* Infirmary: " + _p_name + " in critical recovery (" + string(_rec) + " turns left)");
            }
        } else if ((variable_struct_get(_plt, "status") ?? "ACTIVE") == "ACTIVE" && !(variable_struct_get(_plt, "is_deployed") ?? false)) {
            // F2: Off-duty Pilot Morale & Fatigue Rest Recovery (+ Carrier Medbay bonus)
            var _cur_f = variable_struct_get(_plt, "fatigue") ?? 0;
            var _cur_m = variable_struct_get(_plt, "morale") ?? 80;
            var _med_rec = 20 + floor(scr_research_get_bonus("ship_medbay"));
            _plt.fatigue = max(0, _cur_f - _med_rec);
            _plt.morale = min(100, _cur_m + 5);
            if (_plt.fatigue == 0) {
                _plt.rested_bonus = true;
            }
        }
    }

    // 5b. Daily Sovereign Territory Tribute & Raw Material Logistics (docs/12, docs/39)
    if (instance_exists(obj_FactionManager)) {
        var _fm = obj_FactionManager;
        if (variable_instance_exists(_fm, "tick_supply_corridors")) {
            _fm.tick_supply_corridors();
        }
        scr_territory_process_daily_logistics();
        var _pmc_pct = _fm.territory_control.pmc_pct;
        if (_pmc_pct > 0 && !variable_struct_exists(_fm, "territory_database")) {
            var _tribute = _pmc_pct * 3500;
            funds += _tribute;
            array_push(last_turn_events, "* Sovereign Dominion Tribute: +" + string(_tribute) + " Cr from " + string(_pmc_pct) + "% governed territory.");
        }

        var _f_keys = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
        var _t_pct_keys = ["terran_pct", "colony_pct", "syndicate_pct", "zaibatsu_pct", "astran_pct", "martian_pct"];
        var _licensed_factions = [];
        for (var fk = 0; fk < array_length(_f_keys); fk++) {
            var _fid = _f_keys[fk];
            if (variable_struct_exists(_fm.mass_production_contracts, _fid)) {
                var _mp = variable_struct_get(_fm.mass_production_contracts, _fid);
                if (_mp.replaced) {
                    array_push(_licensed_factions, _fid);
                    var _stage = variable_struct_get(_mp, "adoption_stage") ?? "MATURE";
                    if (_stage == "TOOLING") {
                        _mp.units_produced_last_turn = 0;
                        _mp.tooling_turns_remaining = max(0, (variable_struct_get(_mp, "tooling_turns_remaining") ?? 2) - 1);
                        if (_mp.tooling_turns_remaining == 0) {
                            _mp.adoption_stage = "ROLLOUT";
                            _mp.active_frontline_units = 50;
                            _mp.units_produced_last_turn = 50;
                            array_push(last_turn_events, "! DOCTRINE ROLLOUT: " + _mp.faction_name + " finished shipyard tooling! +50x " + _mp.replacement_name + " deployed to front lines (War Power +" + string((_mp.combat_bonus ?? 18) + 6) + ")!");
                            // Full Frontline Rollout: Update War Map territory_database garrisons for this superpower!
                            if (variable_instance_exists(_fm, "territory_database") && is_struct(_fm.territory_database)) {
                                var _t_keys = variable_struct_get_names(_fm.territory_database);
                                for (var _gti = 0; _gti < array_length(_t_keys); _gti++) {
                                    var _gt = variable_struct_get(_fm.territory_database, _t_keys[_gti]);
                                    if (is_struct(_gt) && (variable_struct_get(_gt, "controlling_faction") ?? "") == _fid) {
                                        _gt.garrison_unit = string(_mp.replacement_name);
                                    }
                                }
                            }
                            if (instance_exists(obj_HQTerminal) && variable_instance_exists(obj_HQTerminal, "alerts_feed") && is_array(obj_HQTerminal.alerts_feed)) {
                                array_insert(obj_HQTerminal.alerts_feed, 0, "FRONTLINE ROLLOUT: " + string_upper(_mp.faction_name) + " GARRISONS NOW FIELDING " + string(_mp.replacement_name) + " MOBILE SUITS!");
                                if (array_length(obj_HQTerminal.alerts_feed) > 10) array_pop(obj_HQTerminal.alerts_feed);
                                obj_HQTerminal.alert_index = 0;
                            }
                        } else {
                            array_push(last_turn_events, "* Factory Tooling (" + _mp.faction_name + "): " + string(_mp.tooling_turns_remaining) + " turn(s) remaining for " + _mp.replacement_name + " lines (0 fielded yet).");
                        }
                    } else {
                        var _prev_u = variable_struct_get(_mp, "active_frontline_units") ?? 50;
                        var _new_u = min(250, _prev_u + irandom_range(12, 22));
                        var _built_now = max(0, _new_u - _prev_u);
                        _mp.active_frontline_units = _new_u;
                        _mp.units_produced_last_turn = _built_now;
                        var _war_pwr_boost = (_mp.combat_bonus ?? 18) + min(30, floor(_new_u / 8));
                        array_push(last_turn_events, "* MS PRODUCTION (" + _mp.faction_name + "): " + (_built_now > 0 ? ("+" + string(_built_now) + "x ") : "MAX FLEET ") + _mp.replacement_name + " (" + string(_new_u) + "/250 fielded | War Power +" + string(_war_pwr_boost) + ")");
                        var _unit_multiplier = min(2.75, 1.0 + max(0, _mp.active_frontline_units - 50) / 115.0);
                        // Module 1: Scale royalties by Faction Territory Control % & Certified Blueprint Grade (C/B/A/S)
                        var _terr_pct = variable_struct_exists(_fm.territory_control, _t_pct_keys[fk]) ? variable_struct_get(_fm.territory_control, _t_pct_keys[fk]) : 25;
                        var _terr_mult = clamp(_terr_pct / 25.0, 0.55, 1.85);
                        var _eg = string_upper(string(variable_struct_get(_mp, "exported_grade") ?? "C"));
                        var _grade_mult = (_eg == "S" || _eg == "S_GRADE_MASTERWORK") ? 1.65 : ((_eg == "A") ? 1.35 : ((_eg == "B") ? 1.15 : 1.0));
                        var _corr_int = variable_struct_get(_mp, "corridor_integrity") ?? 100;
                        var _corr_mult = clamp(_corr_int / 100.0, 0.35, 1.00);
                        var _audit_t = variable_struct_get(_mp, "audit_cert_turns_left") ?? 0;
                        var _audit_mult = (_audit_t > 0) ? 1.10 : 1.0;
                        if (_audit_t > 0) {
                            _mp.audit_cert_turns_left = _audit_t - 1;
                        }
                        var _is_emb = variable_instance_exists(_fm, "is_faction_embargoed") ? _fm.is_faction_embargoed(_fid) : false;
                        var _smug_on = variable_struct_get(_mp, "smuggler_charter_active") ?? false;
                        var _smug_mult = 1.0;
                        if (_is_emb) {
                            if (_smug_on) {
                                if (spend_funds(15000)) {
                                    _smug_mult = 0.70;
                                    var _sig_t = variable_struct_exists(flagship, "upgrades") ? (flagship.upgrades.sigint_tier ?? 1) : 1;
                                    var _c_std = _fm.get_standing("faction_c");
                                    var _caught_pct = clamp(28 - (4 * _sig_t) - floor(_c_std / 10), 8, 40);
                                    if (irandom(99) < _caught_pct) {
                                        if (is_undefined(pending_sector_defense)) {
                                            pending_sector_defense = {
                                                sector_id: flagship.current_sector_id,
                                                sector_name: "Blockade Customs Intercept (" + _mp.faction_name + ")",
                                                region: "SPACE",
                                                subregion: "Smuggler Cordon",
                                                attacker_faction: _fid,
                                                defense_rating: 55,
                                                garrison_unit: _mp.faction_name + " Customs Patrol",
                                                mission_objective_type: "ESCORT",
                                                is_smuggler_intercept: true
                                            };
                                        }
                                        array_push(last_turn_events, "! SMUGGLER INTERCEPT: Blockade customs caught your Syndicate charter near " + _mp.faction_name + " -> ESCORT combat queued!");
                                    }
                                } else {
                                    _smug_mult = 0.0;
                                    _mp.smuggler_charter_active = false;
                                    array_push(last_turn_events, "! SMUGGLER CHARTER SUSPENDED (" + _mp.faction_name + "): Insufficient funds for 15,000 Cr/turn runner fee.");
                                }
                            } else {
                                _smug_mult = 0.0;
                                array_push(last_turn_events, "! EMBARGO BLOCKADE (" + _mp.faction_name + "): Trade royalties frozen! (Activate Syndicate Smuggler Charter to bypass at 70%)");
                            }
                        }
                        var _war_roy_mult = variable_instance_exists(_fm, "get_faction_royalty_mult") ? _fm.get_faction_royalty_mult(_fid) : 1.0;
                        var _royalty = round(_mp.royalty_per_turn * _unit_multiplier * _terr_mult * _grade_mult * _corr_mult * _audit_mult * _smug_mult * _war_roy_mult * _diff_prof.payout_mult * _player_roy_mult);
                        if (_royalty > 0) {
                            funds += _royalty;
                            _mp.cumulative_royalties_paid = (variable_struct_get(_mp, "cumulative_royalties_paid") ?? 0) + _royalty;
                            array_push(last_turn_events, "* Mass-Production Royalty (" + _mp.faction_name + "): +" + string(_royalty) + " Cr [Corr " + string(_corr_int) + "% | Terr " + string(_terr_pct) + "% | Grade " + string_copy(_eg, 1, 1) + "]");
                        }
                    }
                }
            }
        }

        // Module 1: Playing Both Sides - Arms-Dealer Diplomatic Scandal Risk (18%/turn if arming 2 warring powers)
        if (array_length(_licensed_factions) >= 2 && variable_instance_exists(_fm, "diplomatic_relations") && is_struct(_fm.diplomatic_relations)) {
            var _rel_names = variable_struct_get_names(_fm.diplomatic_relations);
            for (var rni = 0; rni < array_length(_rel_names); rni++) {
                var _rel = variable_struct_get(_fm.diplomatic_relations, _rel_names[rni]);
                if (!is_struct(_rel) || _rel.state != "WAR") continue;
                var _rf1 = variable_struct_get(_rel, "faction_1") ?? (variable_struct_get(_rel, "f1") ?? "");
                var _rf2 = variable_struct_get(_rel, "faction_2") ?? (variable_struct_get(_rel, "f2") ?? "");
                var _has_f1 = (_rf1 != "" && array_get_index(_licensed_factions, _rf1) != -1);
                var _has_f2 = (_rf2 != "" && array_get_index(_licensed_factions, _rf2) != -1);
                if (_has_f1 && _has_f2 && irandom(99) < 18) {
                    _fm.modify_standing(_rf1, -10);
                    _fm.modify_standing(_rf2, -10);
                    array_push(last_turn_events, "! ARMS-DEALER SCANDAL: Leaked manifests caught you arming BOTH " + _rel.name_1 + " & " + _rel.name_2 + " during open war! (-10 Rep with both)");
                    break;
                }
            }
        }
    }

    // 5c. Wave 2 Economy, Bonds, Subcontracts, Shadow Auctions & Compliance Audits (Passes H & J)
    tick_war_bonds();
    tick_subcontracts();
    tick_black_market_auction();
    evaluate_foundry_audit();

    // 6. Dynamic War Map & Faction AI Turn Evaluation (docs/04, docs/21, docs/64)
    if (instance_exists(obj_FactionManager)) {
        obj_FactionManager.evaluate_faction_ai_turn();
        if (!(variable_struct_get(flagship, "under_siege") ?? false)) {
            var _siege = obj_FactionManager.evaluate_flagship_siege_assault();
            if (is_struct(_siege) && variable_struct_exists(_siege, "active") && _siege.active) {
                flagship.under_siege = true;
                flagship.siege_attacker = _siege.faction_id;
                flagship.siege_attacker_name = _siege.faction_name;
                array_push(last_turn_events, "! RED ALERT: " + _siege.faction_name + " launched [OPERATION FORGE BREACH]! Flagship under direct fleet assault!");
            }
        }
        if (current_turn % 4 == 0) {
            obj_FactionManager.simulate_war_turn();
            var _shift_rep = string(obj_FactionManager.territory_control.last_shift_report);
            if (string_copy(_shift_rep, 1, 2) == "! ") {
                array_push(last_turn_events, _shift_rep);
            } else {
                array_push(last_turn_events, "* WAR SHIFT: " + _shift_rep);
            }
        } else {
            if (has_completed_prologue) {
                var _daily_war_reps = scr_territory_resolve_ai_skirmishes();
                if (is_array(_daily_war_reps)) {
                    for (var _dwi = 0; _dwi < array_length(_daily_war_reps); _dwi++) {
                        array_push(last_turn_events, _daily_war_reps[_dwi]);
                    }
                }
            }
            if (current_turn >= 2 && current_turn % 2 == 0) {
                // Living Galaxy: Background faction border skirmishes between major war shifts
                var _sk_pairs = [["faction_a", "faction_b", "Orbital Corridor"], ["faction_a", "faction_c", "Asteroid Belt"], ["faction_b", "faction_d", "Jovian Rim"]];
                var _sk = _sk_pairs[irandom(array_length(_sk_pairs) - 1)];
                scr_pilot_simulate_ai_clash(_sk[0], _sk[1], (irandom(1) == 0), _sk[2]);
            }
        }

        // Dragon Force Flagship Brig Turn Tick (Loyalty decay + Prison Break escape risk)
        scr_brig_process_turn();

        // Rotate Mercenary Hiring Board every 3 turns so varied Rookies/Regulars/Veterans cycle in
        if (current_turn % 3 == 0) {
            populate_market_from_nemesis();
        }

        // D1: Enemy Frontline Counter-Offensive Staging (Fixed region keys: EARTH / SPACE / MARS)
        if (is_undefined(pending_sector_defense) && has_completed_prologue && current_turn >= 4 && array_length(inventory.deployable_mechs) >= 2 && random(100) < 25) {
            var _regs = ["EARTH", "SPACE", "MARS"];
            var _candidates = [];
            for (var ri = 0; ri < 3; ri++) {
                var _rlist = scr_territory_get_by_region(_regs[ri]);
                for (var ti = 0; ti < array_length(_rlist); ti++) {
                    var _sec = _rlist[ti];
                    if (_sec.controlling_faction == "pmc" && scr_territory_is_frontline(_sec.id)) {
                        for (var ci = 0; ci < array_length(_sec.connected_ids); ci++) {
                            var _adj = scr_territory_get(_sec.connected_ids[ci]);
                            if (!is_undefined(_adj) && _adj.controlling_faction != "pmc") {
                                var _adj_ok = true;
                                if (variable_instance_exists(obj_FactionManager, "factions") && is_struct(obj_FactionManager.factions) && variable_struct_exists(obj_FactionManager.factions, _adj.controlling_faction)) {
                                    var _adj_f = variable_struct_get(obj_FactionManager.factions, _adj.controlling_faction);
                                    if (is_struct(_adj_f) && (variable_struct_get(_adj_f, "offensive_broken_turns") ?? 0) > 0) {
                                        _adj_ok = false;
                                    }
                                }
                                if (_adj_ok) {
                                    array_push(_candidates, { sector: _sec, attacker: _adj.controlling_faction });
                                    break;
                                }
                            }
                        }
                    }
                }
            }
            if (array_length(_candidates) > 0) {
                var _pick = _candidates[irandom(array_length(_candidates) - 1)];
                pending_sector_defense = {
                    sector_id: _pick.sector.id,
                    sector_name: _pick.sector.name,
                    region: _pick.sector.region,
                    subregion: _pick.sector.subregion,
                    attacker_faction: _pick.attacker,
                    defense_rating: _pick.sector.defense_rating,
                    garrison_unit: _pick.sector.garrison_unit
                };
                array_push(last_turn_events, "! COUNTER-OFFENSIVE: Hostile vanguard advancing on " + _pick.sector.name + "!");
            }
        }

        // E3: Rotate Daily Custom-Alloy Faction Bounty & Tick Live Command Feed
        active_alloy_bounty = rotate_alloy_bounty(current_turn);
        if (campaign_victory_claimed && ((variable_instance_exists(id, "campaign_endless_mode") && campaign_endless_mode) || (instance_exists(obj_HQTerminal) && variable_instance_exists(obj_HQTerminal, "id") && variable_instance_exists(obj_HQTerminal, "campaign_endless_mode") && obj_HQTerminal.campaign_endless_mode))) {
            if (post_victory_contract_mode == "") {
                if (campaign_victory_path == "WARLORD") post_victory_contract_mode = "RECONSTRUCTION";
                else if (campaign_victory_path == "MONOPOLIST") post_victory_contract_mode = "ANTITRUST_DEFENSE";
                else post_victory_contract_mode = "VOID_ANOMALY";
            }
            if (post_victory_contract_mode == "ANTITRUST_DEFENSE" && current_turn % 6 == 0) {
                if (variable_instance_exists(id, "antitrust_threat_pending") && antitrust_threat_pending) {
                    if (variable_instance_exists(obj_FactionManager, "mass_production_contracts") && is_struct(obj_FactionManager.mass_production_contracts)) {
                        var _at_keys = variable_struct_get_names(obj_FactionManager.mass_production_contracts);
                        for (var _ati = 0; _ati < array_length(_at_keys); _ati++) {
                            var _mp = variable_struct_get(obj_FactionManager.mass_production_contracts, _at_keys[_ati]);
                            if (is_struct(_mp) && (variable_struct_get(_mp, "replaced") ?? false)) {
                                _mp.royalty_per_turn = max(10000, floor(_mp.royalty_per_turn * 0.85));
                            }
                        }
                    }
                    array_push(last_turn_events, "! ANTITRUST PENALTY ENFORCED: Unanswered nationalization decree cut royalties by 15%!");
                    antitrust_threat_pending = false;
                }
                antitrust_threat_pending = true;
                array_push(last_turn_events, "! ANTITRUST NATIONALIZATION THREAT: Superpower marshals moved to cap royalties! Settle via 120k Cr Lobby or Proxy Trial in Command Feed!");
            }
        }
        tick_command_feed();
        array_push(last_turn_events, "* BOUNTY BOARD: " + active_alloy_bounty.faction_name + " requests 2x [" + active_alloy_bounty.req_trait + "] Ingots (+48,000 Cr).");

        // Module 2: Faction Leader Diplomatic Ultimatum Trigger (Standing <= -35, or <= -25 if arming their enemy)
        if (ultimatum_cooldown > 0) ultimatum_cooldown--;
        if (ultimatum_cooldown <= 0 && is_undefined(pending_ultimatum) && has_completed_prologue && current_turn >= 5) {
            var _ul_defs = [
                { fid: "faction_a", rival: "faction_b", name: "Terran Coalition", leader: "General Deborah Vance", title: "Supreme Director", spr: spr_portrait_vance, msg: "Your mercenary foundry has crossed the Federation's red line. Pay war reparations immediately, or our orbital cruisers will blockade the Hephaestus!" },
                { fid: "faction_b", rival: "faction_a", name: "Outer Colony League", leader: "Fleet Cmdr. Cassian Vane", title: "Colony Marshal", spr: spr_portrait_cassian, msg: "You profiteer off Spacenoid blood while arming Earth's warlords. Remit an indemnity to the League now - or face our interceptor wings." },
                { fid: "faction_c", rival: "faction_a", name: "Rim-Syndicate Cartel", leader: "Madame Rosalind Cruz", title: "Queen of Slag", spr: spr_portrait_cruz, msg: "Nobody shorts the Syndicate and keeps their docking bay intact, darling. Cough up the tribute or we'll strip your foundry for scrap." },
                { fid: "faction_d", rival: "faction_b", name: "Apex Zaibatsu", leader: "Director Renzo Takahashi", title: "Executive Zero", spr: spr_portrait_renzo, msg: "Your unauthorized chassis proliferation violates Zaibatsu patent sovereignty. Settle the licensing penalty now or face hostile corporate liquidation." }
            ];
            for (var ui = 0; ui < array_length(_ul_defs); ui++) {
                var _ud = _ul_defs[ui];
                var _ustd = obj_FactionManager.get_standing(_ud.fid);
                var _arming_rival = (variable_struct_exists(obj_FactionManager.mass_production_contracts, _ud.rival) && variable_struct_get(obj_FactionManager.mass_production_contracts, _ud.rival).replaced);
                if (_ustd <= -35 || (_arming_rival && _ustd <= -25)) {
                    pending_ultimatum = {
                        faction_id: _ud.fid,
                        rival_id: _ud.rival,
                        faction_name: _ud.name,
                        leader_name: _ud.leader,
                        leader_title: _ud.title,
                        portrait_spr: _ud.spr,
                        message: _ud.msg,
                        standing: _ustd
                    };
                    array_push(last_turn_events, "! DIPLOMATIC ULTIMATUM: " + _ud.leader + " (" + _ud.name + ") is hailing the bridge!");
                    break;
                }
            }
        }
    }

    // 6b. Dreadnought Flagship & Rival Corporate Evaluation (Doc 23)
    evaluate_flagship_turn();

    // Evaluate Timeline Progression & Procedural Competitor Updates (docs/27)
    evaluate_timeline_progression();

    // 6c. Railroad Tycoon Competitor AI Antagonist Loop & Resource Scarcity (docs/75)
    if (variable_instance_exists(id, "evaluate_rival_corporations_turn")) {
        evaluate_rival_corporations_turn();
    }
    if (variable_instance_exists(id, "recompute_resource_scarcity")) {
        recompute_resource_scarcity();
    }

    // 7. Random Corporate & Narrative Events Engine (docs/27)
    evaluate_corporate_random_events();

    // Goal D: 4 Campaign Victory Paths Evaluation
    evaluate_campaign_victory();

    // Goal E: Corporate Espionage, Shadow Raids & Nemesis Ace Retaliation
    if (instance_exists(obj_NemesisManager)) {
        obj_NemesisManager.evaluate_corporate_espionage_turn();
    }

    // Consolidated 3-Column Daily Executive Brief (A-140 / docs/81)
    var _brief_foundry = [];
    var _brief_war = [];
    var _brief_rivals = [];
    var _brief_alerts = [];
    for (var _bi = 0; _bi < array_length(last_turn_events); _bi++) {
        var _bev = string(last_turn_events[_bi]);
        if (string_pos("=== STRATEGIC TURN ", _bev) == 1) continue;
        var _bu = string_upper(_bev);
        if (string_copy(_bev, 1, 2) == "! ") {
            array_push(_brief_alerts, _bev);
        }
        if (string_pos("RIVAL", _bu) > 0 || string_pos("CORP", _bu) > 0 || string_pos("ESPIONAGE", _bu) > 0 || string_pos("SCANDAL", _bu) > 0 || string_pos("EMBARGO", _bu) > 0 || string_pos("BLACK MARKET", _bu) > 0 || string_pos("TAKEOVER", _bu) > 0 || string_pos("UNDERCUT", _bu) > 0 || string_pos("SCARCITY", _bu) > 0 || string_pos("ARMS REPLICATION", _bu) > 0 || string_pos("TIMELINE", _bu) > 0 || string_pos("NEW CONTACT", _bu) > 0 || string_pos("RED CRYPT", _bu) > 0 || string_pos("SABOTAGE", _bu) > 0) {
            array_push(_brief_rivals, _bev);
        } else if (string_pos("MINING", _bu) > 0 || string_pos("WAR SHIFT", _bu) > 0 || string_pos("WAR SKIRMISH", _bu) > 0 || string_pos("SECTOR CAPTURED", _bu) > 0 || string_pos("MS PRODUCTION", _bu) > 0 || string_pos("FACTORY TOOLING", _bu) > 0 || string_pos("GARRISON", _bu) > 0 || string_pos("CONSCRIPTION", _bu) > 0 || string_pos("CAPITULATION", _bu) > 0 || string_pos("DOMINION", _bu) > 0 || string_pos("TERRITORY", _bu) > 0 || string_pos("SECTOR", _bu) > 0 || string_pos("COUNTER-OFFENSIVE", _bu) > 0 || string_pos("SMUGGLER", _bu) > 0 || string_pos("PIRATE", _bu) > 0 || string_pos("HOSTILE ORBIT", _bu) > 0 || string_pos("BLOCKADE", _bu) > 0 || string_pos("COUNTER-HEGEMONY", _bu) > 0 || string_pos("DUAL-THEATER", _bu) > 0 || string_pos("RED ALERT", _bu) > 0 || string_pos("WAR CASUALTY", _bu) > 0 || string_pos("DOCTRINE ROLLOUT", _bu) > 0 || string_pos("FRONTLINE ROLLOUT", _bu) > 0) {
            array_push(_brief_war, _bev);
        } else {
            array_push(_brief_foundry, _bev);
        }
    }
    daily_executive_brief = {
        turn: current_turn,
        cycle_year: current_cycle_year,
        cycle_day: current_cycle_day,
        funds: funds,
        net_flow: _net_flow,
        foundry_contracts: _brief_foundry,
        sol_war_front: _brief_war,
        rival_corp_moves: _brief_rivals,
        alerts: _brief_alerts
    };
    // Module 5: Automatic background turn autosave (after espionage & Daily Executive Brief finalization)
    scr_save_game("pmc_autosave.json", true);

    // Compact End-of-Turn Digest: collapse routine '* ' lines if > 2 while keeping urgent '! '/'* ' alerts standalone
    var _urgent_ev = [];
    var _routine_cnt = 0;
    for (var ei = 0; ei < array_length(last_turn_events); ei++) {
        var _ev_s = string(last_turn_events[ei]);
        if (string_copy(_ev_s, 1, 2) == "* ") {
            _routine_cnt++;
            if (_routine_cnt <= 2) array_push(_urgent_ev, _ev_s);
        } else {
            array_push(_urgent_ev, _ev_s);
        }
    }
    if (_routine_cnt > 2) {
        array_push(_urgent_ev, "* Routine Logistics: +" + string(_routine_cnt - 2) + " mining, upkeep & crew recovery ticks processed.");
    }
    last_turn_events = _urgent_ev;

    var _has_emergency_modal = ((variable_struct_get(flagship, "under_siege") ?? false)
        || !is_undefined(pending_ultimatum)
        || (pending_crisis_modal && is_struct(active_faction_crisis))
        || is_struct(pending_foundry_audit)
        || !is_undefined(pending_sector_defense)
        || !is_undefined(pending_raid)
        || !is_undefined(active_event_popup)
        || !is_undefined(pending_poaching_offer)
        || pending_victory_modal
        || (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "pending_sol_peace_conference") && obj_FactionManager.pending_sol_peace_conference));

    if (instance_exists(obj_HQTerminal)) {
        if (!_has_emergency_modal && !obj_HQTerminal.title_screen_active && !obj_HQTerminal.intro_active && has_completed_prologue) {
            obj_HQTerminal.show_turn_briefing_modal = true;
        }
        obj_HQTerminal.show_toast("ADVANCED TO TURN " + string(current_turn) + " (Y" + string(current_cycle_year) + " D" + string(current_cycle_day) + ")", c_aqua);
    }
};

/// @function prep_sortie_squad()
/// @description 1-Click Squad Prep: preserves 2+ sortie bonds, fills open slots with best pilots, and repairs damaged sortie mechs if affordable.
prep_sortie_squad = function() {
    var _assigned = scr_pilot_auto_assign_squad();
    var _repaired = 0;
    var _rep_cost = 0;
    var _prep_rep_mult = get_difficulty_profile().repair_cost_mult;
    if (variable_struct_exists(inventory, "deployable_mechs")) {
        var _sidx = (variable_instance_exists(id, "selected_sortie_indices") && is_array(selected_sortie_indices)) ? selected_sortie_indices : [0, 1, 2, 3];
        for (var s = 0; s < min(4, array_length(_sidx)); s++) {
            var _mi = _sidx[s];
            if (_mi < 0 || _mi >= array_length(inventory.deployable_mechs)) continue;
            var _m = inventory.deployable_mechs[_mi];
            var _cond = variable_struct_get(_m, "current_condition_pct") ?? 1.0;
            if (_cond < 0.99) {
                var _c = max(500, floor((1.0 - _cond) * 8000 * _prep_rep_mult));
                if (funds >= _c) {
                    funds -= _c;
                    _m.current_condition_pct = 1.0;
                    _m.status = "READY";
                    _repaired++;
                    _rep_cost += _c;
                }
            }
        }
    }
    return { assigned: _assigned, repaired: _repaired, cost: _rep_cost };
};

step_day = end_turn; // backwards compatible alias

// =========================================================================
// RPG PILOT CANTINA, MEDICAL & PERK SYSTEM (DOC 51)
// =========================================================================
cantina_recruits = [];

refresh_cantina_recruits = function() {
    cantina_recruits = [
        {
            id: "pilot_recruit_greenhorn",
            name: "Rookie Jax Vance",
            callsign: "SPARK",
            rank: "Ensign",
            combat_stat: 6,
            tactics_stat: 5,
            accuracy: 74,
            reflexes: 70,
            morale: 90,
            salary_daily: 120,
            signing_bonus: 15000,
            xp: 20,
            rank_perks: [],
            affinity: "ironclad",
            bio: "Fresh graduate from the Lunar Tactical Academy eager to prove his worth in live combat."
        },
        {
            id: "pilot_recruit_veteran",
            name: "Sgt. Brandon Ruiz",
            callsign: "BARRICADE",
            rank: "Master Sergeant",
            combat_stat: 8,
            tactics_stat: 7,
            accuracy: 82,
            reflexes: 76,
            morale: 85,
            salary_daily: 220,
            signing_bonus: 35000,
            xp: 75,
            rank_perks: ["Deadly Aim"],
            affinity: "ironclad",
            bio: "Ten-year veteran of the Terran border conflicts. Reliable gunner with heavy cannon specialization."
        },
        {
            id: "pilot_recruit_sniper",
            name: "Operative Yuna Chen",
            callsign: "SILVER-EYE",
            rank: "Lieutenant",
            combat_stat: 9,
            tactics_stat: 8,
            accuracy: 91,
            reflexes: 84,
            morale: 95,
            salary_daily: 340,
            signing_bonus: 60000,
            xp: 120,
            rank_perks: ["Deadly Aim", "Spotter Array"],
            affinity: "muramasa",
            bio: "Renegade colony sniper with uncanny optic reflexes and pinpoint precision at extreme range."
        },
        {
            id: "pilot_recruit_ace",
            name: "Ace Malakor Graves",
            callsign: "HELLHOUND",
            rank: "Captain",
            combat_stat: 9,
            tactics_stat: 9,
            accuracy: 88,
            reflexes: 92,
            morale: 100,
            salary_daily: 420,
            signing_bonus: 85000,
            xp: 180,
            rank_perks: ["Vernier Drift", "Heavy Breech", "Counter-Strike"],
            affinity: "aether",
            bio: "Notorious former Syndicate ace turned gun-for-hire. Has single-handedly turned the tide of six separate orbital engagements."
        }
    ];
};
refresh_cantina_recruits();

hire_cantina_pilot = function(_idx) {
    if (_idx < 0 || _idx >= array_length(cantina_recruits)) return false;
    var _p = cantina_recruits[_idx];
    if (funds < _p.signing_bonus) return false;
    funds -= _p.signing_bonus;
    
    var _new_pilot = {
        id: _p.id + "_" + string(irandom(9999)),
        character_id: _p.id,
        name: _p.name,
        callsign: _p.callsign,
        rank: _p.rank,
        combat_stat: _p.combat_stat,
        tactics_stat: _p.tactics_stat,
        accuracy: _p.accuracy,
        reflexes: _p.reflexes,
        morale: _p.morale,
        salary_daily: _p.salary_daily,
        is_deployed: false,
        status: "ACTIVE",
        recovery_days: 0,
        recovery_days_left: 0,
        kills: 0,
        sorties: 0,
        fatigue: 0,
        level: 1,
        unspent_stat_points: 0,
        mutated_traits: [],
        xp: _p.xp,
        rank_perks: _p.rank_perks,
        affinity: _p.affinity,
        bio: _p.bio
    };
    scr_pilot_ensure_stats(_new_pilot);
    array_push(facilities.roster_pilots, _new_pilot);
    array_delete(cantina_recruits, _idx, 1);
    return true;
};

expedite_pilot_medical = function(_pilot_idx) {
    if (_pilot_idx < 0 || _pilot_idx >= array_length(facilities.roster_pilots)) return false;
    var _p = facilities.roster_pilots[_pilot_idx];
    if (_p.status != "HOSPITALIZED") return false;
    if (funds < 20000) return false;
    funds -= 20000;
    _p.recovery_days_left = max(0, (variable_struct_exists(_p, "recovery_days_left") ? _p.recovery_days_left : 2) - 2);
    if (_p.recovery_days_left <= 0) {
        _p.status = "ACTIVE";
        _p.recovery_days = 0;
        _p.recovery_days_left = 0;
    }
    return true;
};

unlock_pilot_perk = function(_pilot_idx, _perk_name, _xp_cost) {
    if (_pilot_idx < 0 || _pilot_idx >= array_length(facilities.roster_pilots)) return false;
    var _p = facilities.roster_pilots[_pilot_idx];
    if (!variable_struct_exists(_p, "xp") || _p.xp < _xp_cost) return false;
    if (!variable_struct_exists(_p, "rank_perks") || !is_array(_p.rank_perks)) _p.rank_perks = [];
    
    for (var i = 0; i < array_length(_p.rank_perks); i++) {
        if (_p.rank_perks[i] == _perk_name) return false;
    }
    
    _p.xp -= _xp_cost;
    array_push(_p.rank_perks, _perk_name);
    return true;
};

unlock_pilot_doctrine_perk = function(_pilot_idx, _perk_id) {
    return scr_pilot_unlock_doctrine_perk(id, _pilot_idx, _perk_id);
};

set_pilot_doctrine = function(_pilot_idx, _doctrine_id) {
    if (!variable_struct_exists(facilities, "roster_pilots")) return false;
    if (_pilot_idx < 0 || _pilot_idx >= array_length(facilities.roster_pilots)) return false;
    var _p = facilities.roster_pilots[_pilot_idx];
    if (!is_struct(_p)) return false;
    scr_pilot_ensure_stats(_p);
    var _valid = ["", "BREACHER", "SNIPER", "INTERCEPTOR", "EW_SPECIALIST", "COMMANDER"];
    if (array_get_index(_valid, _doctrine_id) == -1) return false;
    _p.doctrine = _doctrine_id;
    var _uid = scr_pilot_get_uid(_p);
    if (_uid != "" && instance_exists(obj_NemesisManager)) {
        var _nc = obj_NemesisManager.get_character(_uid);
        if (is_struct(_nc) && _nc != _p) {
            scr_pilot_ensure_stats(_nc);
            _nc.doctrine = _doctrine_id;
        }
    }
    return true;
};

get_squadron_doctrine_payout_bonus = function() {
    if (!variable_struct_exists(facilities, "roster_pilots") || !is_array(facilities.roster_pilots)) return 0.0;
    var _cnt = 0;
    for (var _pi = 0; _pi < array_length(facilities.roster_pilots); _pi++) {
        var _rp = facilities.roster_pilots[_pi];
        if (!is_struct(_rp)) continue;
        if ((variable_struct_get(_rp, "is_alive") ?? true) && (variable_struct_get(_rp, "status") ?? "ACTIVE") != "KIA") {
            if (scr_pilot_has_doctrine_perk(_rp, "doc_commander_t2")) _cnt++;
        }
    }
    return min(0.20, _cnt * 0.10);
};

allocate_pilot_stat = function(_pilot_idx, _stat_name) {
    if (!variable_struct_exists(facilities, "roster_pilots")) return false;
    if (_pilot_idx < 0 || _pilot_idx >= array_length(facilities.roster_pilots)) return false;
    var _plt = facilities.roster_pilots[_pilot_idx];
    if (!variable_struct_exists(_plt, "unspent_stat_points") || _plt.unspent_stat_points <= 0) return false;

    if (_stat_name == "accuracy") {
        if (_plt.accuracy >= 99) return false;
        _plt.accuracy = min(99, _plt.accuracy + 2);
        _plt.unspent_stat_points -= 1;
        array_push(last_turn_events, "* STAT ALLOCATION: " + _plt.name + " (" + _plt.callsign + ") Accuracy increased to " + string(_plt.accuracy) + "%!");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_plt.callsign + " Accuracy -> " + string(_plt.accuracy) + "%", c_aqua);
        return true;
    } else if (_stat_name == "reflexes") {
        if (_plt.reflexes >= 99) return false;
        _plt.reflexes = min(99, _plt.reflexes + 2);
        _plt.unspent_stat_points -= 1;
        array_push(last_turn_events, "* STAT ALLOCATION: " + _plt.name + " (" + _plt.callsign + ") Reflexes increased to " + string(_plt.reflexes) + "%!");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_plt.callsign + " Reflexes -> " + string(_plt.reflexes) + "%", c_aqua);
        return true;
    } else if (_stat_name == "combat_stat") {
        if (_plt.combat_stat >= 10) return false;
        _plt.combat_stat = min(10, _plt.combat_stat + 1);
        _plt.unspent_stat_points -= 1;
        array_push(last_turn_events, "* STAT ALLOCATION: " + _plt.name + " (" + _plt.callsign + ") Combat Stat increased to " + string(_plt.combat_stat) + "/10!");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_plt.callsign + " Combat Stat -> " + string(_plt.combat_stat) + "/10", c_aqua);
        return true;
    } else if (_stat_name == "tactics_stat") {
        if (_plt.tactics_stat >= 10) return false;
        _plt.tactics_stat = min(10, _plt.tactics_stat + 1);
        _plt.unspent_stat_points -= 1;
        array_push(last_turn_events, "* STAT ALLOCATION: " + _plt.name + " (" + _plt.callsign + ") Tactics Stat increased to " + string(_plt.tactics_stat) + "/10!");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_plt.callsign + " Tactics Stat -> " + string(_plt.tactics_stat) + "/10", c_aqua);
        return true;
    }
    return false;
};

send_pilot_on_rr = function(_pilot_idx) {
    if (!variable_struct_exists(facilities, "roster_pilots")) return false;
    if (_pilot_idx < 0 || _pilot_idx >= array_length(facilities.roster_pilots)) return false;
    var _plt = facilities.roster_pilots[_pilot_idx];
    if (funds < 5000) return false;
    funds -= 5000;
    _plt.fatigue = 0;
    _plt.morale = min(100, (variable_struct_exists(_plt, "morale") ? _plt.morale : 80) + 10);
    array_push(last_turn_events, "* R&R LEAVE: " + _plt.name + " (" + _plt.callsign + ") granted shore leave (-5,000 Cr). Fatigue cleared, Morale +10!");
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("R&R LEAVE: " + _plt.callsign + " refreshed! Fatigue cleared, Morale +10.", c_aqua);
    }
    return true;
};

mutate_pilot_trait = function(_pilot_idx, _trait_name) {
    if (!variable_struct_exists(facilities, "roster_pilots")) return false;
    if (_pilot_idx < 0 || _pilot_idx >= array_length(facilities.roster_pilots)) return false;
    var _plt = facilities.roster_pilots[_pilot_idx];
    if (!variable_struct_exists(_plt, "mutated_traits") || !is_array(_plt.mutated_traits)) {
        _plt.mutated_traits = [];
    }
    if (array_contains(_plt.mutated_traits, _trait_name)) return false;
    array_push(_plt.mutated_traits, _trait_name);

    if (_trait_name == "Iron Survivor") {
        _plt.morale = min(100, (variable_struct_exists(_plt, "morale") ? _plt.morale : 80) + 5);
    } else if (_trait_name == "Cybernetic Reflex Augment") {
        _plt.accuracy = min(99, _plt.accuracy + 6);
    }

    array_push(last_turn_events, "! BATTLE SCAR TRAIT MUTATION: " + _plt.name + " (" + _plt.callsign + ") developed '" + _trait_name + "'!");
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("TRAIT MUTATION: " + _plt.callsign + " gained " + _trait_name + "!", c_fuchsia);
    }
    return true;
};

// Goal E: Resolve Corporate Pilot Poaching Counter-Offer (docs/28)
resolve_poaching_offer = function(_action) {
    if (is_undefined(pending_poaching_offer)) return false;
    var _po = pending_poaching_offer;
    var _plt = undefined;
    if (_po.pilot_index >= 0 && _po.pilot_index < array_length(facilities.roster_pilots)) {
        _plt = facilities.roster_pilots[_po.pilot_index];
    }

    if (_action == "counter") {
        var _cost = _po.counter_cost;
        funds -= _cost;
        if (!is_undefined(_plt)) {
            _plt.fatigue = 0;
            pilot_add_xp(_plt.id, 150);
        }
        array_push(last_turn_events, "* ESPIONAGE RESOLVED: Paid " + string(_cost) + " Cr loyalty bonus to retain " + _po.pilot_name + " (" + _po.callsign + ")!");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("LOYALTY SECURED: " + _po.callsign + " remains in PMC service!", c_lime);
        }
        pending_poaching_offer = undefined;
        return true;
    } else if (_action == "sigint_sweep") {
        var _sig_tier = variable_struct_exists(flagship.upgrades, "sigint_tier") ? flagship.upgrades.sigint_tier : 1;
        var _success_chance = 60 + (_sig_tier * 10);
        if (flagship.specialization_protocol == "shadow_panopticon") _success_chance = 100;
        var _roll = random(100);

        if (_roll < _success_chance) {
            // Arrest spy into brig
            if (instance_exists(obj_NemesisManager)) {
                obj_NemesisManager.add_prisoner("spy_" + _po.corp_id + "_" + string(current_turn), "Corporate Infiltrator", _po.corp_id);
            }
            // Grant corporate equity or cash
            if (variable_struct_exists(rival_corporations, _po.corp_id)) {
                var _rc = variable_struct_get(rival_corporations, _po.corp_id);
                if (!_rc.is_acquired && !(variable_struct_get(_rc, "is_destroyed") ?? false)) {
                    _rc.player_shares = min(100000, _rc.player_shares + 1500);
                    _rc.player_equity_pct = round(_rc.player_shares / 100.0) / 10.0;
                    if (_rc.player_equity_pct >= 51.0) _rc.controlling_interest = true;
                }
            }
            funds += 45000;
            if (!is_undefined(_plt)) _plt.fatigue = max(0, _plt.fatigue - 1);
            array_push(last_turn_events, "* SIGINT COUNTER-ESPIONAGE: Flagship intercepted " + _po.corp_name + " handler! Extracted +1,500 shares & +45,000 Cr!");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("SIGINT SWEEP SUCCESS: " + _po.corp_name + " handler arrested! (+1,500 shares)", c_lime);
            }
        } else {
            array_push(last_turn_events, "* SIGINT SWEEP: Corporate headhunter slipped away, but recruitment conduit was terminated.");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("SIGINT NOTICE: Handler escaped, but leak plugged.", c_yellow);
            }
        }
        pending_poaching_offer = undefined;
        return true;
    } else if (_action == "refuse") {
        var _is_cmdr_poach = (is_struct(_plt) && ((variable_struct_get(_plt, "is_player_commander") ?? false) || (variable_struct_get(_plt, "id") ?? "") == "player_commander"));
        var _defect_roll = random(100);
        if (_defect_roll < 50 && !is_undefined(_plt) && !_is_cmdr_poach) {
            array_push(last_turn_events, "! PILOT DEFECTION: " + _po.pilot_name + " (" + _po.callsign + ") accepted " + _po.corp_name + " contract and deserted the PMC!");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("DEFECTION! " + _po.callsign + " deserted to " + _po.corp_name + "!", c_red);
            }
            var _def_uid = scr_pilot_get_uid(_plt);
            if (_def_uid != "") scr_pilot_unpair_wingman_duo(id, _def_uid);
            array_delete(facilities.roster_pilots, _po.pilot_index, 1);
        } else {
            array_push(last_turn_events, "* PILOT REMAINED: " + _po.pilot_name + " (" + _po.callsign + ") refused rival offer out of mercenary honor.");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("PILOT STAYED: " + _po.callsign + " rejected " + _po.corp_name + " offer!", c_yellow);
            }
        }
        pending_poaching_offer = undefined;
        return true;
    }
    return false;
};

// Goal D: 4 Grand Campaign Victory Paths Evaluator (docs/12, docs/24, docs/39)
evaluate_campaign_victory = function() {
    if (campaign_victory_claimed) return campaign_victory_data;

    var _won_path = "";
    var _v_title = "";
    var _v_subtitle = "";
    var _v_badge = "";
    var _v_quote = "";
    var _v_chronicle = "";
    var _v_highlights = [];

    var _fm = instance_exists(obj_FactionManager) ? obj_FactionManager : undefined;
    var _bm = instance_exists(obj_BlueprintManager) ? obj_BlueprintManager : undefined;

    // -------------------------------------------------------------------------
    // PATH 1: CORPORATE MONOPOLIST (Market Hegemony)
    // -------------------------------------------------------------------------
    var _factions_replaced = 0;
    var _total_royalties = 0;
    if (!is_undefined(_fm)) {
        var _f_keys = ["faction_a", "faction_b", "faction_c", "faction_d"];
        for (var fk = 0; fk < 4; fk++) {
            var _fid = _f_keys[fk];
            if (variable_struct_exists(_fm.mass_production_contracts, _fid)) {
                var _mp = variable_struct_get(_fm.mass_production_contracts, _fid);
                if (_mp.replaced) {
                    _factions_replaced++;
                    _total_royalties += variable_struct_get(_mp, "cumulative_royalties_paid") ?? 0;
                }
            }
        }
    }
    var _majority_corps = 0;
    var _corp_keys = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
    for (var ck = 0; ck < 4; ck++) {
        var _cid = _corp_keys[ck];
        if (variable_struct_exists(rival_corporations, _cid)) {
            var _rc = variable_struct_get(rival_corporations, _cid);
            if ((variable_struct_get(_rc, "player_equity_pct") ?? 0) >= 51.0 ||
                (variable_struct_get(_rc, "is_acquired") ?? false) ||
                (variable_struct_get(_rc, "is_destroyed") ?? false)) {
                _majority_corps++;
            }
        }
    }

    if (_factions_replaced >= 3 || _majority_corps >= 3 || sol_monopoly_achieved) {
        _won_path = "MONOPOLIST";
        _v_title = "THE CORPORATE MONOPOLIST";
        _v_subtitle = "SUPREME MARKET HEGEMON & SHADOW SOVEREIGN";
        _v_badge = "* SOL MONOPOLY CHARTER RATIFIED *";
        _v_quote = "Governments declare wars; accountants and armament syndicates determine who survives them.";
        _v_chronicle = "By ratifying mass-production replacement contracts across the solar system's rival superpowers, your private enterprise has monopolized the entire interplanetary arms trade. Terran legions, Jovian aerospace squadrons, and Martian trench garrisons now rely exclusively on warframes forged in your assembly bays. As their national treasuries pour into your coffers, you pull the strings of civilization without ever having to wear a crown.";
        _v_highlights = [
            "Superpower Contracts Ratified: " + string(_factions_replaced) + " / 4 Superpowers",
            "Cumulative Royalties Collected: " + string(_total_royalties) + " Credits",
            "Majority Megacorp Stakes: " + string(_majority_corps) + " Corporations Controlled",
            "Total PMC Treasury Reserves: " + string(funds) + " Credits"
        ];
    }

    // -------------------------------------------------------------------------
    // PATH 2: WARLORD HEGEMON (Military Dominion)
    // -------------------------------------------------------------------------
    if (_won_path == "" && !is_undefined(_fm)) {
        var _pmc_pct = _fm.territory_control.pmc_pct;
        var _holds_earth_cap = false;
        var _holds_space_cap = false;
        var _holds_mars_cap = false;

        if (variable_struct_exists(_fm, "territory_database") && is_struct(_fm.territory_database)) {
            var _td = _fm.territory_database;
            if ((variable_struct_exists(_td, "earth_granite_redoubt") && _td.earth_granite_redoubt.controlling_faction == "pmc") ||
                (variable_struct_exists(_td, "earth_cascadia_driver") && _td.earth_cascadia_driver.controlling_faction == "pmc") ||
                (variable_struct_exists(_td, "earth_gibraltar_redoubt") && _td.earth_gibraltar_redoubt.controlling_faction == "pmc")) {
                _holds_earth_cap = true;
            }
            if ((variable_struct_exists(_td, "space_selene_zenith") && _td.space_selene_zenith.controlling_faction == "pmc") ||
                (variable_struct_exists(_td, "space_kepler_haven") && _td.space_kepler_haven.controlling_faction == "pmc") ||
                (variable_struct_exists(_td, "space_tartarus_citadel") && _td.space_tartarus_citadel.controlling_faction == "pmc")) {
                _holds_space_cap = true;
            }
            if ((variable_struct_exists(_td, "mars_olympus_caldera") && _td.mars_olympus_caldera.controlling_faction == "pmc") ||
                (variable_struct_exists(_td, "mars_tharsis_foundry") && _td.mars_tharsis_foundry.controlling_faction == "pmc") ||
                (variable_struct_exists(_td, "mars_marineris_rift") && _td.mars_marineris_rift.controlling_faction == "pmc")) {
                _holds_mars_cap = true;
            }
        }

        var _holds_all_capitals = (_holds_earth_cap && _holds_space_cap && _holds_mars_cap);

        if (_pmc_pct >= 60 || _holds_all_capitals) {
            _won_path = "WARLORD";
            _v_title = "THE SUPREME WARLORD HEGEMON";
            _v_subtitle = "ABSOLUTE MILITARY DOMINION ACROSS SOL";
            _v_badge = "* PAX HEGEMONIA: SOVEREIGN EMPIRE *";
            _v_quote = "Peace is not the absence of conflict; it is the absolute certainty of defeat for anyone who defies us.";
            _v_chronicle = "The great planetary armadas and colonial fleets have shattered against your veteran vanguard squadrons. From the orbital sky-hooks of Earth to the deep terraformed trenches of Olympus Mons, the sovereign banner of your Private Military Corporation flies unopposed. You have dismantled the old geopolitical order through steel, blood, and sheer tactical supremacy, establishing an ironclad era of Mercenary Pax Hegemonia.";
            _v_highlights = [
                "Sovereign Territory Governed: " + string(_pmc_pct) + "% of Sol System",
                "Theater Capitals Garrisoned: " + (_holds_all_capitals ? "3 / 3 (Earth, Lunar, Mars)" : "Regional Hegemon"),
                "Sorties Won in Conquest: " + string(total_sorties_won) + " Combat Victories",
                "Superpower Regimes Annexed: " + string(array_length(_fm.factions_overthrown)) + " Factions"
            ];
        }
    }

    // -------------------------------------------------------------------------
    // PATH 3: ARCHEOTECH TRANSCENDENT (Technological Singularity)
    // -------------------------------------------------------------------------
    if (_won_path == "") {
        var _t5_count = 0;
        var _tracks = ["fabrication_tier", "mining_tier", "defense_tier", "weapons_tier", "propulsion_tier", "pilot_suite_tier", "sigint_tier", "command_tier"];
        for (var t = 0; t < array_length(_tracks); t++) {
            if ((variable_struct_get(flagship.upgrades, _tracks[t]) ?? 1) >= 5) _t5_count++;
        }
        var _techs_unlocked = (variable_struct_exists(self, "research_unlocked_techs") && is_array(research_unlocked_techs)) ? array_length(research_unlocked_techs) : 0;

        if (_t5_count >= 8 || _techs_unlocked >= 30) {
            _won_path = "ARCHEOTECH";
            _v_title = "THE ARCHEOTECH TRANSCENDENT";
            _v_subtitle = "SINGULARITY AWAKENED // ZERO-POINT DOMINION";
            _v_badge = "* TACHYON TRANSCENDENCE UNLOCKED *";
            _v_quote = "We no longer merely adapt to physics; we rewrite the baseline equations of combat.";
            _v_chronicle = "Through relentless metallurgical synthesis, crucible breakthroughs, and ancient Pre-War archeotech unsealing, your engineers have breached the threshold of conventional science. The USN-X Hephaestus has awakened its true form as a self-sustaining stellar forge, harnessing zero-point vacuum energy and instantaneous tachyon fold transit. Humanity's warlords gaze upward in terror and awe at a power that has rendered conventional weaponry obsolete.";
            _v_highlights = [
                "Flagship Divisions at Tier 5: " + string(_t5_count) + " / 8 Maxed",
                "R&D Technologies Unlocked: " + string(_techs_unlocked) + " / 30 Technologies",
                "Masterwork Prototypes Forged: " + string(!is_undefined(_bm) ? array_length(_bm.masterwork_inventory) : 0) + " Units",
                "Flagship Specialization: " + string_upper(flagship.specialization_protocol)
            ];
        }
    }

    // -------------------------------------------------------------------------
    // PATH 4: CRISIS SAVIOR (Sol Guardian / Apex Repulsion)
    // -------------------------------------------------------------------------
    if (_won_path == "") {
        var _in_crisis_era = (timeline_era >= 4 || current_turn >= 150 || current_cycle_year >= 218);
        var _repelled = (crisis_defeated || total_sorties_won >= 15);
        if (_in_crisis_era && _repelled) {
            _won_path = "CRISIS_SAVIOR";
            _v_title = "THE APEX CRISIS SAVIOR";
            _v_subtitle = "GUARDIAN OF SOL // EXISTENTIAL SHIELD";
            _v_badge = "* SOL CRISIS VANQUISHED *";
            _v_quote = "When the machines turned and the sky caught fire, only the mercenaries stood between humanity and the abyss.";
            _v_chronicle = "When the automated planetary defense networks malfunctioned and unsealed rogue biomechanical superweapons in Era IV, planetary high commands abandoned their populations to chaos. Your PMC ace squadrons stood alone against the encroaching existential terror, launching daring sorties into the heart of the anomaly. Through unbreakable tactical discipline and masterwork firepower, you severed the crisis core, rescuing the Sol System from total extinction.";
            _v_highlights = [
                "Crisis Status: ANOMALY CORE DESTROYED",
                "Campaign Sorties Survived: " + string(total_sorties_won) + " Operations",
                "Timeline Era: " + timeline_era_name,
                "Veteran Aces in Active Service: " + string(array_length(facilities.roster_pilots)) + " Pilots"
            ];
        }
    }

    // If victory achieved:
    if (_won_path != "") {
        campaign_won = true;
        campaign_victory_claimed = true;
        campaign_victory_path = _won_path;
        campaign_victory_data = {
            path: _won_path,
            victory_path: _won_path,
            title: _v_title,
            subtitle: _v_subtitle,
            badge: _v_badge,
            quote: _v_quote,
            chronicle: _v_chronicle,
            stat_highlights: _v_highlights,
            turn: current_turn,
            year: current_cycle_year,
            day: current_cycle_day
        };

        array_push(last_turn_events, "** GRAND CAMPAIGN VICTORY ACHIEVED: " + _v_title + " **");
        pending_victory_modal = true;
        save_legacy_vault();
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.showing_victory_modal = true;
            obj_HQTerminal.show_toast("GRAND CAMPAIGN VICTORY: " + _v_title + "!", c_yellow);
        }
        scr_audio_play_ui("confirm");
        return campaign_victory_data;
    }

    return undefined;
};

/// @function get_campaign_phase_status()
/// @description Returns current Campaign Phase (1-3) and 4-Path Grand Victory progress telemetry (docs/64).
get_campaign_phase_status = function() {
    var _cur_era = variable_instance_exists(id, "timeline_era") ? timeline_era : 0;
    var _p_num = 1;
    var _p_name = "PHASE 1: SURVIVAL & FOUNDATION";
    var _p_goal = "Clear debt, sinter Vanguard Composite, build Unit-01, survive early sorties.";
    if (current_turn >= 81 || _cur_era >= 4) {
        _p_num = 3;
        _p_name = "PHASE 3: THE ENDGAME HEGEMONY";
        _p_goal = "Achieve 1 of 4 Grand Victory Paths, repel Fleet Sieges & crush Apex Crisis.";
    } else if (current_turn >= 21 || _cur_era >= 2) {
        _p_num = 2;
        _p_name = "PHASE 2: THE INDUSTRIAL ARMS RACE";
        _p_goal = "Win Faction Fly-Offs, license Mobile Suits & upgrade Hephaestus divisions.";
    }

    var _fm = instance_exists(obj_FactionManager) ? obj_FactionManager : undefined;

    // Path 1: MONOPOLIST
    var _factions_replaced = 0;
    if (!is_undefined(_fm) && variable_instance_exists(_fm, "mass_production_contracts") && is_struct(_fm.mass_production_contracts)) {
        var _f_keys = ["faction_a", "faction_b", "faction_c", "faction_d"];
        for (var _fk_i = 0; _fk_i < 4; _fk_i++) {
            var _fid = _f_keys[_fk_i];
            if (variable_struct_exists(_fm.mass_production_contracts, _fid)) {
                var _mp = variable_struct_get(_fm.mass_production_contracts, _fid);
                if (is_struct(_mp) && (variable_struct_get(_mp, "replaced") ?? false)) _factions_replaced++;
            }
        }
    }
    var _majority_corps = 0;
    var _corp_keys = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
    for (var _ck_i = 0; _ck_i < 4; _ck_i++) {
        var _cid = _corp_keys[_ck_i];
        if (variable_struct_exists(rival_corporations, _cid)) {
            var _rc = variable_struct_get(rival_corporations, _cid);
            if (is_struct(_rc) && ((variable_struct_get(_rc, "player_equity_pct") ?? 0) >= 51.0 || (variable_struct_get(_rc, "is_acquired") ?? false) || (variable_struct_get(_rc, "is_destroyed") ?? false))) {
                _majority_corps++;
            }
        }
    }
    var _mon_cur = max(_factions_replaced, _majority_corps);
    var _mon_met = (_factions_replaced >= 3 || _majority_corps >= 3 || sol_monopoly_achieved) || (campaign_victory_claimed && campaign_victory_path == "MONOPOLIST");
    var _mon_pct = _mon_met ? 100 : clamp(floor((_mon_cur / 3.0) * 100), 0, 99);

    // Path 2: WARLORD
    var _pmc_pct = (!is_undefined(_fm) && variable_instance_exists(_fm, "territory_control") && is_struct(_fm.territory_control)) ? (variable_struct_get(_fm.territory_control, "pmc_pct") ?? 0) : 0;
    var _holds_earth_cap = false;
    var _holds_space_cap = false;
    var _holds_mars_cap = false;
    if (!is_undefined(_fm) && variable_instance_exists(_fm, "territory_database") && is_struct(_fm.territory_database)) {
        var _td = _fm.territory_database;
        if ((variable_struct_exists(_td, "earth_granite_redoubt") && _td.earth_granite_redoubt.controlling_faction == "pmc") ||
            (variable_struct_exists(_td, "earth_cascadia_driver") && _td.earth_cascadia_driver.controlling_faction == "pmc") ||
            (variable_struct_exists(_td, "earth_gibraltar_redoubt") && _td.earth_gibraltar_redoubt.controlling_faction == "pmc")) {
            _holds_earth_cap = true;
        }
        if ((variable_struct_exists(_td, "space_selene_zenith") && _td.space_selene_zenith.controlling_faction == "pmc") ||
            (variable_struct_exists(_td, "space_kepler_haven") && _td.space_kepler_haven.controlling_faction == "pmc") ||
            (variable_struct_exists(_td, "space_tartarus_citadel") && _td.space_tartarus_citadel.controlling_faction == "pmc")) {
            _holds_space_cap = true;
        }
        if ((variable_struct_exists(_td, "mars_olympus_caldera") && _td.mars_olympus_caldera.controlling_faction == "pmc") ||
            (variable_struct_exists(_td, "mars_tharsis_foundry") && _td.mars_tharsis_foundry.controlling_faction == "pmc") ||
            (variable_struct_exists(_td, "mars_marineris_rift") && _td.mars_marineris_rift.controlling_faction == "pmc")) {
            _holds_mars_cap = true;
        }
    }
    var _holds_all_capitals = (_holds_earth_cap && _holds_space_cap && _holds_mars_cap);
    var _war_met = (_pmc_pct >= 60 || _holds_all_capitals) || (campaign_victory_claimed && campaign_victory_path == "WARLORD");
    var _war_cur = _war_met ? max(60, _pmc_pct) : _pmc_pct;
    var _war_pct = _war_met ? 100 : clamp(floor((_pmc_pct / 60.0) * 100), 0, 99);

    // Path 3: ARCHEOTECH
    var _t5_count = 0;
    var _tracks = ["fabrication_tier", "mining_tier", "defense_tier", "weapons_tier", "propulsion_tier", "pilot_suite_tier", "sigint_tier", "command_tier"];
    for (var _tr_i = 0; _tr_i < array_length(_tracks); _tr_i++) {
        if ((variable_struct_get(flagship.upgrades, _tracks[_tr_i]) ?? 1) >= 5) _t5_count++;
    }
    var _techs_unlocked = (variable_struct_exists(self, "research_unlocked_techs") && is_array(research_unlocked_techs)) ? array_length(research_unlocked_techs) : 0;
    var _arch_met = (_t5_count >= 8 || _techs_unlocked >= 30) || (campaign_victory_claimed && campaign_victory_path == "ARCHEOTECH");
    var _arch_pct = _arch_met ? 100 : clamp(floor((_t5_count / 8.0) * 100), 0, 99);

    // Path 4: CRISIS_SAVIOR
    var _in_crisis_era = (_cur_era >= 4 || current_turn >= 150 || current_cycle_year >= 218);
    var _repelled = (crisis_defeated || total_sorties_won >= 15);
    var _crisis_met = (_in_crisis_era && _repelled) || (campaign_victory_claimed && campaign_victory_path == "CRISIS_SAVIOR");
    var _crisis_cur = _crisis_met ? 15 : (crisis_defeated ? 15 : min(15, total_sorties_won));
    var _crisis_pct = _crisis_met ? 100 : (_in_crisis_era ? clamp(floor((_crisis_cur / 15.0) * 100), 0, 99) : clamp(floor((max(0, _cur_era) / 4.0) * 50 + (_crisis_cur / 15.0) * 40), 0, 90));

    return {
        phase_num: _p_num,
        phase_name: _p_name,
        goal_summary: _p_goal,
        paths: [
            { id: "MONOPOLIST", label: "Corporate Monopolist", cur: _mon_cur, target: 3, pct: _mon_pct, met: _mon_met },
            { id: "WARLORD", label: "Warlord Hegemon", cur: _war_cur, target: 60, pct: _war_pct, met: _war_met },
            { id: "ARCHEOTECH", label: "Archeotech Transcendent", cur: _t5_count, target: 8, pct: _arch_pct, met: _arch_met },
            { id: "CRISIS_SAVIOR", label: "Sovereign Crisis Savior", cur: _crisis_cur, target: 15, pct: _crisis_pct, met: _crisis_met }
        ]
    };
};

// 9c. Sid Meier's Pirates-Style Career Retirement & Legacy Assessment (docs/12)
retire_career = function() {
    var _mat_val = (inventory.raw_materials.mat_tungsten * 400) + 
                   (inventory.raw_materials.mat_silica_carb * 150) + 
                   (inventory.raw_materials.mat_tritium * 1200) + 
                   (inventory.raw_materials.mat_syn_flux * 800);
    var _hb = variable_struct_exists(facilities, "hangar_bays") ? facilities.hangar_bays : (variable_struct_exists(facilities, "assembly_lines") ? facilities.assembly_lines : 1);
    var _lt = variable_struct_exists(facilities, "lab_tier") ? facilities.lab_tier : ((variable_struct_exists(facilities, "containment_shielding") && facilities.containment_shielding) ? 2 : 1);
    var _fc = variable_struct_exists(facilities, "foundry_crucibles") ? facilities.foundry_crucibles : (variable_struct_exists(facilities, "crucible_tier") ? facilities.crucible_tier : 1);
    var _facility_val = (_hb * 250000) + (_lt * 400000) + (_fc * 300000);
    var _net_worth = funds + _facility_val + _mat_val;

    // 1. Wealth Score (Max 2,500)
    var _score_wealth = min(2500, floor(_net_worth / 4000));

    // 2. Sovereign Territory Score (Max 2,500)
    var _pmc_pct = (instance_exists(obj_FactionManager)) ? obj_FactionManager.territory_control.pmc_pct : 0;
    var _score_territory = min(2500, floor(_pmc_pct * 25));

    // 3. Mass-Production Monopoly Score (Max 2,000)
    var _factions_replaced = 0;
    var _total_royalties = 0;
    if (instance_exists(obj_FactionManager)) {
        var _f_keys = ["faction_a", "faction_b", "faction_c", "faction_d"];
        for (var fk = 0; fk < 4; fk++) {
            var _fid = _f_keys[fk];
            if (variable_struct_exists(obj_FactionManager.mass_production_contracts, _fid)) {
                var _mp = variable_struct_get(obj_FactionManager.mass_production_contracts, _fid);
                if (_mp.replaced) {
                    _factions_replaced++;
                    _total_royalties += _mp.cumulative_royalties_paid;
                }
            }
        }
    }
    var _score_monopoly = min(2000, (_factions_replaced * 400) + min(1000, floor(_total_royalties / 10000)));

    // 4. Ace Mercenary Guild Score (Max 1,000)
    var _pilot_count = array_length(facilities.roster_pilots);
    var _score_guild = min(1000, (_pilot_count * 150) + (total_sorties_won * 50));

    // 5. Technological Supremacy Score (Max 1,000)
    var _mw_count = (instance_exists(obj_BlueprintManager)) ? array_length(obj_BlueprintManager.masterwork_inventory) : 0;
    var _bp_count = (instance_exists(obj_BlueprintManager)) ? variable_struct_names_count(obj_BlueprintManager.unlocked_blueprints) : 1;
    var _score_tech = min(1000, (_mw_count * 200) + (_bp_count * 100));

    // 6. Faction Overthrow Conquest Score (Max 1,000)
    var _overthrown_count = (instance_exists(obj_FactionManager)) ? array_length(obj_FactionManager.factions_overthrown) : 0;
    var _score_conquest = min(1000, _overthrown_count * 250);

    var _score_victory = (campaign_won && !is_undefined(campaign_victory_data)) ? 2000 : 0;
    var _base_score = _score_wealth + _score_territory + _score_monopoly + _score_guild + _score_tech + _score_conquest + _score_victory;
    var _total_score = compute_final_campaign_score(_base_score);

    // Determine Dynamic Title & Historical Epilogue Chronicle (docs/12)
    var _title = (campaign_won && !is_undefined(campaign_victory_data)) ? campaign_victory_data.title : "Hardened Mercenary Commander";
    var _epilogue = (campaign_won && !is_undefined(campaign_victory_data)) ? campaign_victory_data.chronicle : "You served through the crucible of the mecha wars with distinction, forging an enduring mercenary name across the stars.";

    if (_pmc_pct >= 70) {
        _title = "Supreme Solar Hegemon & Galactic Warlord";
        _epilogue = "The warring superpowers crumbled before your personal legions. The solar system is unified under the absolute sovereign dominion of your Private Military Corporation, establishing an ironclad era of mercenary Pax Hegemonia.";
    } else if (_factions_replaced >= 4 && _net_worth >= 5000000) {
        _title = "The Shadow Sovereign & Puppetmaster";
        _epilogue = "You never openly crowned yourself emperor; instead, you licensed the warframes used by every army in existence. As Terran and Colony soldiers fired your guns, your vaults overflowed, secretly pulling the strings of interstellar civilization.";
    } else if (_net_worth >= 8000000 && _factions_replaced >= 2) {
        _title = "Titan of the Military-Industrial Complex";
        _epilogue = "Your manufacturing foundries and proprietary blueprints outproduced entire planetary governments. Prime Ministers and Colonial Councils knelt before your Board of Directors, begging for delivery allocations.";
    } else if (instance_exists(obj_FactionManager) && obj_FactionManager.get_standing("faction_a") >= 70 && obj_FactionManager.territory_control.terran_pct >= 50) {
        _title = "Grand Marshal of the Terran Coalition";
        _epilogue = "Through blood and unbreakable armor plating, your mercenary vanguard preserved the cradle of humanity, crushing colonial uprisings and securing Earth's undisputed supremacy.";
    } else if (instance_exists(obj_FactionManager) && obj_FactionManager.get_standing("faction_b") >= 70 && obj_FactionManager.territory_control.colony_pct >= 50) {
        _title = "Liberator of the Outer Colonies";
        _epilogue = "Spearheading orbital combat wings, your machines shattered Earth's colonial embargoes. Lagrange colonies celebrate your PMC as the architects of interstellar independence.";
    } else if (instance_exists(obj_FactionManager) && obj_FactionManager.get_standing("faction_c") >= 70 && obj_FactionManager.territory_control.syndicate_pct >= 30) {
        _title = "Dread Void Corsair Kingpin";
        _epilogue = "You transformed scattered black-market pirate syndicates into an untouchable corsair empire. The asteroid trade lanes answer solely to your flag, collecting endless transit tolls.";
    } else if (instance_exists(obj_FactionManager) && obj_FactionManager.get_standing("faction_d") >= 70 && _score_tech >= 700) {
        _title = "Apex Cyber-Oligarch";
        _epilogue = "Merging neural bio-matrices with hyper-advanced mobile frames, you ascended into the supreme directorate of the Zaibatsu, controlling the flow of high technology and transhuman cybernetics.";
    } else if (_mw_count >= 3 && _score_tech >= 750) {
        _title = "Master Artisan of the Void Frontier";
        _epilogue = "Rather than mass-producing cheap grunt suits, you forged the most feared one-of-a-kind Masterwork war machines in history. Mercenary aces speak of your prototypes in hushed, reverent whispers.";
    } else if (_total_score < 2500) {
        _title = "Frontier Scavenger in Default";
        _epilogue = "You retired before cementing your mark on history, surviving with a patched-up hull and fond memories of high-stakes corporate warfare.";
    }

    var _rank_str = "RANK C: FRONTIER VETERAN";
    if (_total_score >= 8000) _rank_str = "RANK S: LEGENDARY OVERLORD";
    else if (_total_score >= 6000) _rank_str = "RANK A: MASTER OF WAR";
    else if (_total_score >= 4000) _rank_str = "RANK B: DISTINGUISHED COMMANDER";

    career_summary = {
        title: _title,
        rank_grade: _rank_str,
        base_score: _base_score,
        total_score: _total_score,
        difficulty: campaign_difficulty,
        mutators: active_mutators,
        score_wealth: _score_wealth,
        score_territory: _score_territory,
        score_monopoly: _score_monopoly,
        score_guild: _score_guild,
        score_tech: _score_tech,
        score_conquest: _score_conquest,
        net_worth: _net_worth,
        pmc_territory_pct: _pmc_pct,
        factions_replaced_count: _factions_replaced,
        total_royalties_collected: _total_royalties,
        factions_overthrown_count: _overthrown_count,
        masterworks_tuned: _mw_count,
        pilots_commanded: _pilot_count,
        campaign_days: current_turn,
        epilogue_chronicle: _epilogue
    };

    if (_total_score >= 4000) {
        save_legacy_vault();
    }

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.showing_retire_modal = true;
    }
    return career_summary;
};

resume_sandbox = function() {
    career_summary = undefined;
    if (campaign_victory_claimed) {
        campaign_victory_shown = true;
        campaign_endless_mode = true;
        pending_victory_modal = false;
        if (!variable_instance_exists(id, "post_victory_contract_mode") || post_victory_contract_mode == "") {
            if (campaign_victory_path == "WARLORD") post_victory_contract_mode = "RECONSTRUCTION";
            else if (campaign_victory_path == "MONOPOLIST") post_victory_contract_mode = "ANTITRUST_DEFENSE";
            else post_victory_contract_mode = "VOID_ANOMALY";
        }
    }
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.showing_retire_modal = false;
        if (campaign_victory_claimed) {
            obj_HQTerminal.showing_victory_modal = false;
            obj_HQTerminal.campaign_victory_shown = true;
            obj_HQTerminal.campaign_endless_mode = true;
        }
        obj_HQTerminal.show_toast("SANDBOX RESUMED: Returned to active strategic operations!", c_lime);
    }
};

// 9b. Advanced Assembly Fabrication Method (docs/07)
fabricate_mech_advanced = function(_blueprint_id, _name, _days, _cost_cr, _alloys_req, _tungsten_req) {
    if (array_length(facilities.active_fabrications) >= facilities.assembly_lines) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ASSEMBLY CAPACITY FULL! Upgrade bays in Factory.", c_red);
        return false;
    }
    var _sc_w = get_scarcity_surcharge_mult("Tungsten");
    var _eff_cr = round(_cost_cr * _sc_w);
    var _eff_tung = ceil(_tungsten_req * _sc_w);
    if (funds < _eff_cr) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS! Requires " + string(_eff_cr) + " Cr", c_red);
        return false;
    }
    var _cur_alloy = variable_struct_get(inventory.alloys, "alloy_vanguard_comp") ?? 0;
    var _cur_tungsten = variable_struct_get(inventory.raw_materials, "mat_tungsten") ?? 0;
    if (_cur_alloy < _alloys_req || _cur_tungsten < _eff_tung) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT MATERIALS! Requires " + string(_alloys_req) + " Vanguard Alloys & " + string(_eff_tung) + " Tungsten", c_red);
        return false;
    }
    // Deduct
    spend_funds(_eff_cr);
    variable_struct_set(inventory.alloys, "alloy_vanguard_comp", _cur_alloy - _alloys_req);
    variable_struct_set(inventory.raw_materials, "mat_tungsten", _cur_tungsten - _eff_tung);
    array_push(facilities.active_fabrications, {
        mech_blueprint: _blueprint_id,
        name: _name,
        days_remaining: _days,
        total_days: _days
    });
    if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("COMMENCED FABRICATION: " + _name + " (" + string(_days) + " Days)!", c_lime);
    return true;
};

// 9c. Lineage-Locked PMC Foundry Variant Builder & Fabrication Pipeline (Slice A & B)
alloy_catalog = {
    alloy_vanguard_comp:      { name: "Vanguard Composite",  color: make_color_rgb(110, 145, 115), is_custom: false },
    alloy_hyperion_matrix:    { name: "Hyperion Matrix",     color: make_color_rgb(80, 175, 235),  is_custom: false },
    alloy_aerosteel_flux:     { name: "AeroSteel Flux",      color: make_color_rgb(165, 210, 235), is_custom: false },
    alloy_adamantine_carbide: { name: "Adamantine Carbide",  color: make_color_rgb(95, 105, 120),  is_custom: false },
    alloy_chobham_reactive:   { name: "Chobham Reactive",    color: make_color_rgb(155, 140, 95),  is_custom: false },
    alloy_scrapper_slag:      { name: "Scrapper Slag",       color: make_color_rgb(140, 95, 70),   is_custom: false },
    alloy_carbon_nanoweave:   { name: "Carbon Nanoweave",    color: make_color_rgb(55, 60, 72),    is_custom: false },
    alloy_solar_crimson:      { name: "Solar Crimson",       color: make_color_rgb(210, 70, 65),   is_custom: false },
    alloy_depleted_actinide:  { name: "Depleted Actinide",   color: make_color_rgb(120, 175, 75),  is_custom: false },
    alloy_tachyon_superalloy: { name: "Tachyon Superalloy",  color: make_color_rgb(165, 115, 245), is_custom: false },
    alloy_reactive_damascus:  { name: "Reactive Damascus",   color: make_color_rgb(185, 75, 85),   is_custom: false },
    alloy_lunar_aerogel:      { name: "Lunar Aerogel",       color: make_color_rgb(220, 235, 250), is_custom: false },
    alloy_sol_ferrite:        { name: "Sol Ferrite",         color: make_color_rgb(235, 185, 65),  is_custom: false },
    alloy_hephaestus_apex:    { name: "Hephaestus Genesis-X", color: make_color_rgb(255, 222, 115), is_custom: false, is_apex_x: true, armor_hp: 1650, thermal_rate: 68, density_g_cm3: 5.4, superconductivity: 1.65, radar_absorb_pct: 0.35, primary_trait: "APEX_GENESIS", trait_name: "Apex Genesis (1.50x)" }
};

is_alloy_unlocked = function(_alloy_id) {
    // Secret X-TIER Apex Alloy: usable only when smelted stock is owned
    if (_alloy_id == "alloy_hephaestus_apex") return ((variable_struct_get(inventory.alloys, _alloy_id) ?? 0) > 0);
    // Tier 1: Unlocked Day 1
    if (_alloy_id == "alloy_vanguard_comp" || _alloy_id == "alloy_scrapper_slag" || _alloy_id == "alloy_aerosteel_flux") return true;
    // Owning smelted stock or having a custom discovered alloy in catalog also allows fabricating with it
    if ((variable_struct_get(inventory.alloys, _alloy_id) ?? 0) > 0) return true;
    if (variable_struct_exists(alloy_catalog, _alloy_id)) {
        var _cat_e = variable_struct_get(alloy_catalog, _alloy_id);
        if (is_struct(_cat_e) && (variable_struct_get(_cat_e, "is_custom") ?? false)) return true;
    }
    var _ctier = variable_struct_exists(facilities, "crucible_tier") ? facilities.crucible_tier : 1;
    var _mtech = variable_struct_exists(facilities, "mining_tech") ? facilities.mining_tech : 1;
    // Tier 2: Crucible Tier 2+
    if (_alloy_id == "alloy_hyperion_matrix" || _alloy_id == "alloy_adamantine_carbide" || _alloy_id == "alloy_chobham_reactive" || _alloy_id == "alloy_carbon_nanoweave") {
        return (_ctier >= 2);
    }
    // Tier 3: Crucible Tier 3+ OR Mining Tech 2+ with exotic gas/flux reserves
    var _has_rare = ((variable_struct_get(inventory.raw_materials, "mat_tritium") ?? 0) >= 3) || ((variable_struct_get(inventory.raw_materials, "mat_syn_flux") ?? 0) >= 3);
    return (_ctier >= 3) || (_mtech >= 2 && _has_rare);
};

resolve_alloy_visual_spec = function(_alloy_id, _grade = "B", _primary_wpn_id = "", _melee_wpn_id = "", _part_comp = undefined) {
    var _aid = string(_alloy_id);
    if (_aid == "") _aid = "alloy_vanguard_comp";
    var _acol = scr_get_alloy_procedural_color(_aid);
    if (variable_struct_exists(alloy_catalog, _aid)) {
        var _ce = variable_struct_get(alloy_catalog, _aid);
        if (is_struct(_ce) && variable_struct_exists(_ce, "color") && is_numeric(_ce.color)) {
            _acol = _ce.color;
        }
    }
    var _acc_idx = scr_resolve_alloy_accent_index(_aid);
    var _crest_idx = scr_resolve_quality_crest_index(_grade);
    var _ov = scr_resolve_equipped_weapon_overlays({
        alloy_id: _aid,
        quality_grade: _grade,
        weapons: [_primary_wpn_id, _melee_wpn_id],
        part_composition: _part_comp,
        is_player_custom: true
    }, "idle");
    return {
        alloy_id: _aid,
        alloy_color: _acol,
        alloy_accent_idx: _acc_idx,
        tier_crest_idx: _crest_idx,
        weapon_overlay_primary: (_ov.primary_spr != -1 && sprite_exists(_ov.primary_spr)) ? sprite_get_name(_ov.primary_spr) : "",
        weapon_overlay_secondary: (_ov.secondary_spr != -1 && sprite_exists(_ov.secondary_spr)) ? sprite_get_name(_ov.secondary_spr) : ""
    };
};

compute_foundry_variant_stats = function(_alloy_id, _tier_reactor, _tier_hyd, _tier_thruster, _prop_id) {
    // Lineages are 100% COSMETIC ONLY (0=Aegis Visor, 1=Colossus Forge, 2=Stratos Vector);
    // identical baseline stats so alloys, parts & propulsion determine combat role.
    var _lin = clamp(foundry_lineage, 0, 2);
    var _lin_names = ["Aegis Visor", "Colossus Forge", "Stratos Vector"];
    var _lin_classes = ["Cosmetic Frame", "Cosmetic Frame", "Cosmetic Frame"];
    var _lin_sprs = [spr_ms_pmc_aegis_visor, spr_ms_pmc_colossus_forge, spr_ms_pmc_stratos_vector];
    var _base_armor = 860;
    var _base_power = 15;
    var _base_speed = 50;

    // Component tier scaling (Tier 1..3)
    var _armor = _base_armor + (_tier_hyd - 1) * 140;
    var _power = _base_power + (_tier_reactor - 1) * 4;
    var _speed = _base_speed + (_tier_thruster - 1) * 9;

    // Alloy modifier (supports canonical + procedural AL-* Codex alloys)
    if (_alloy_id == "alloy_adamantine_carbide" || _alloy_id == "alloy_chobham_reactive") _armor += 180;
    else if (_alloy_id == "alloy_aerosteel_flux" || _alloy_id == "alloy_carbon_nanoweave" || _alloy_id == "alloy_lunar_aerogel") _speed += 10;
    else if (_alloy_id == "alloy_tachyon_superalloy" || _alloy_id == "alloy_solar_crimson" || _alloy_id == "alloy_sol_ferrite") { _power += 5; _speed += 8; _armor += 90; }
    else if (_alloy_id == "alloy_depleted_actinide") { _armor += 220; _power += 3; }
    else if (_alloy_id == "alloy_reactive_damascus") { _armor += 140; _power += 2; }
    else if (_alloy_id == "alloy_hephaestus_apex") { _armor = floor(_armor * 1.50); _power += 8; _speed += 12; }
    else if (_alloy_id == "alloy_scrapper_slag") { _armor -= 60; }
    else {
        var _custom_al = variable_struct_exists(alloy_catalog, _alloy_id) ? variable_struct_get(alloy_catalog, _alloy_id) : undefined;
        if (!is_struct(_custom_al)) {
            var _cdx_list = scr_alloy_codex_get_all();
            for (var _ci = 0; _ci < array_length(_cdx_list); _ci++) {
                if (is_struct(_cdx_list[_ci]) && (variable_struct_get(_cdx_list[_ci], "code") ?? "") == _alloy_id) {
                    _custom_al = _cdx_list[_ci];
                    break;
                }
            }
        }
        if (is_struct(_custom_al) && ((variable_struct_get(_custom_al, "is_custom") ?? false) || variable_struct_exists(_custom_al, "code"))) {
            _armor += floor(max(0, (variable_struct_get(_custom_al, "armor_hp") ?? 400) - 350) * 0.45);
            _power += floor((variable_struct_get(_custom_al, "superconductivity") ?? 0.0) * 2);
            if ((variable_struct_get(_custom_al, "density_g_cm3") ?? 8.0) < 6.0) _speed += 10;
        }
    }

    // Propulsion modifier
    if (_prop_id == "prop_vernier_space") _speed += 12;
    else if (_prop_id == "prop_hydro_jet") _speed += 6;
    else if (_prop_id == "prop_heavy_servo") _armor += 90;

    // Combined Prototype Tuning Score from obj_BlueprintManager
    var _tune_score = 72.0;
    var _grade = "C";
    var _grade_mult = 1.00;
    if (instance_exists(obj_BlueprintManager) && variable_instance_exists(obj_BlueprintManager, "active_prototype_tuning")) {
        var _pt = obj_BlueprintManager.active_prototype_tuning;
        var _s_r = (_pt.reactor.grade != "UNTESTED") ? _pt.reactor.score : 70.0;
        var _s_h = (_pt.hydraulics.grade != "UNTESTED") ? _pt.hydraulics.score : 70.0;
        var _s_t = (_pt.thrusters.grade != "UNTESTED") ? _pt.thrusters.score : 70.0;
        _tune_score = (_s_r + _s_h + _s_t) / 3.0;
        _armor = floor(_armor * _pt.hydraulics.leg_armor_mult);
        _power = floor(_power * _pt.reactor.output_mult);
        _speed = floor(_speed * _pt.thrusters.thrust_mult);
    }
    if (_tune_score >= 92.0) { _grade = "S"; _grade_mult = 1.25; }
    else if (_tune_score >= 82.0) { _grade = "A"; _grade_mult = 1.12; }
    else if (_tune_score >= 74.0) { _grade = "B"; _grade_mult = 1.05; }

    var _cost_cr = 120000 + (_tier_reactor + _tier_hyd + _tier_thruster - 3) * 45000;
    if (_alloy_id == "alloy_scrapper_slag") _cost_cr = floor(_cost_cr * 0.70);
    else if (_alloy_id == "alloy_tachyon_superalloy" || _alloy_id == "alloy_depleted_actinide") _cost_cr += 160000;
    else if (_alloy_id != "alloy_vanguard_comp") _cost_cr += 60000;

    var _alloys_req = 2 + floor((_tier_hyd + _tier_reactor) / 2);
    var _tungsten_req = 4 + (_tier_hyd + _tier_thruster) * 2;
    var _days = 6 + (_tier_reactor + _tier_hyd + _tier_thruster - 3) * 2;
    var _cr = floor((_armor / 5 + _speed / 2 + _power * 3) * _grade_mult);
    var _vis_spec = resolve_alloy_visual_spec(_alloy_id, _grade);

    return {
        lineage_idx: _lin,
        lineage_name: _lin_names[_lin],
        mech_class: _lin_classes[_lin],
        sprite_asset: _lin_sprs[_lin],
        alloy_id: _alloy_id,
        alloy_color: _vis_spec.alloy_color,
        alloy_accent_idx: _vis_spec.alloy_accent_idx,
        tier_crest_idx: _vis_spec.tier_crest_idx,
        weapon_overlay_primary: _vis_spec.weapon_overlay_primary,
        weapon_overlay_secondary: _vis_spec.weapon_overlay_secondary,
        armor_rating: _armor,
        power_output: _power,
        speed: _speed,
        quality_grade: _grade,
        tuning_score: _tune_score,
        combat_rating: _cr,
        cost_cr: _cost_cr,
        alloys_req: _alloys_req,
        tungsten_req: _tungsten_req,
        days: _days
    };
};

save_foundry_variant = function(_name, _alloy_id, _tier_reactor, _tier_hyd, _tier_thruster, _wpns_arr, _prop_id, _role_intent = "") {
    if (!is_alloy_unlocked(_alloy_id)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ALLOY LOCKED! Upgrade Crucible Tier or mine rare ores first.", c_red);
        return undefined;
    }
    var _st = compute_foundry_variant_stats(_alloy_id, _tier_reactor, _tier_hyd, _tier_thruster, _prop_id);
    var _derived_role = scr_classify_mech_role(_st);
    var _vid = "var_pmc_" + string(foundry_lineage) + "_" + string(array_length(foundry_variants) + 1);
    var _vname = (_name != "") ? _name : (_st.lineage_name + " Mk-" + string(array_length(foundry_variants) + 1) + " [" + _st.quality_grade + "]");
    var _variant = {
        id: _vid,
        name: _vname,
        lineage_idx: _st.lineage_idx,
        lineage_name: _st.lineage_name,
        mech_class: _st.mech_class,
        sprite_asset: _st.sprite_asset,
        alloy_id: _alloy_id,
        tier_reactor: _tier_reactor,
        tier_hyd: _tier_hyd,
        tier_thruster: _tier_thruster,
        weapons: _wpns_arr,
        propulsion_id: _prop_id,
        role_intent: (_role_intent != "") ? _role_intent : _derived_role.id,
        prototype_built: false,
        mass_prod_certified: false,
        armor_rating: _st.armor_rating,
        power_output: _st.power_output,
        speed: _st.speed,
        quality_grade: _st.quality_grade,
        tuning_score: _st.tuning_score,
        combat_rating: _st.combat_rating,
        cost_cr: _st.cost_cr,
        alloys_req: _st.alloys_req,
        tungsten_req: _st.tungsten_req,
        days: _st.days
    };
    array_push(foundry_variants, _variant);
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("VARIANT SAVED: " + _vname + " (Grade " + _st.quality_grade + ", CR " + string(_st.combat_rating) + ")!", c_lime);
    }
    return _variant;
};

fabricate_foundry_variant = function(_variant_idx, _batch_count = 1) {
    if (_variant_idx < 0 || _variant_idx >= array_length(foundry_variants)) return false;
    var _v = foundry_variants[_variant_idx];
    if (_batch_count > 1 && !_v.prototype_built) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("PROTOTYPE REQUIRED FIRST! Build 1x prototype to certify Mass Production.", c_yellow);
        return false;
    }
    if (array_length(facilities.active_fabrications) + _batch_count > facilities.assembly_lines) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ASSEMBLY CAPACITY FULL! Need " + string(_batch_count) + " free bay(s).", c_red);
        return false;
    }
    var _unit_cost = (_batch_count > 1) ? floor(_v.cost_cr * 0.85) : _v.cost_cr;
    var _sc_w_fab = get_scarcity_surcharge_mult("Tungsten");
    var _sc_f_fab = get_scarcity_surcharge_mult("Flux");
    var _sc_cr_fab = max(_sc_w_fab, _sc_f_fab);
    var _tot_cr = round(_unit_cost * _batch_count * _sc_cr_fab);
    var _tot_all = _v.alloys_req * _batch_count;
    var _tot_tung = ceil(_v.tungsten_req * _batch_count * _sc_w_fab);
    var _cur_alloy = variable_struct_get(inventory.alloys, _v.alloy_id) ?? (variable_struct_get(inventory.alloys, "alloy_vanguard_comp") ?? 0);
    var _alloy_key = variable_struct_exists(inventory.alloys, _v.alloy_id) ? _v.alloy_id : "alloy_vanguard_comp";
    var _cur_tung = variable_struct_get(inventory.raw_materials, "mat_tungsten") ?? 0;

    if (funds < _tot_cr || _cur_alloy < _tot_all || _cur_tung < _tot_tung) {
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("NEED " + string(_tot_cr) + " Cr, " + string(_tot_all) + " Alloys, " + string(_tot_tung) + " Tungsten!", c_red);
        }
        return false;
    }

    spend_funds(_tot_cr);
    variable_struct_set(inventory.alloys, _alloy_key, _cur_alloy - _tot_all);
    variable_struct_set(inventory.raw_materials, "mat_tungsten", _cur_tung - _tot_tung);

    for (var b = 0; b < _batch_count; b++) {
        array_push(facilities.active_fabrications, {
            mech_blueprint: _v.id,
            name: _v.name + ((_batch_count > 1) ? (" #" + string(b + 1)) : " [PROTO]"),
            days_remaining: (_batch_count > 1) ? max(3, _v.days - 2) : _v.days,
            total_days: (_batch_count > 1) ? max(3, _v.days - 2) : _v.days,
            lineage_idx: _v.lineage_idx,
            mech_class: _v.mech_class,
            sprite_asset: _v.sprite_asset,
            alloy_id: _v.alloy_id,
            quality_grade: _v.quality_grade,
            spec_type: (_batch_count > 1) ? "MASS_PRODUCTION" : "PROTOTYPE",
            weapons: _v.weapons,
            propulsion_id: _v.propulsion_id,
            armor_rating: _v.armor_rating,
            power_output: _v.power_output,
            speed: _v.speed
        });
    }
    if (!_v.prototype_built) {
        _v.prototype_built = true;
        _v.mass_prod_certified = true;
    }
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("QUEUED " + string(_batch_count) + "x " + _v.name + " IN ASSEMBLY BAY!", c_lime);
    }
    return true;
};

// F3: Foundry Batch Production Queue & Hephaestus Fabrication Bays (Fixes 12, 13, 14)
get_fab_bays_max = function() {
    var _tier = (variable_instance_exists(id, "flagship") && is_struct(flagship) && variable_struct_exists(flagship, "upgrades"))
        ? max(1, variable_struct_get(flagship.upgrades, "fabrication_tier") ?? 1)
        : 1;
    var _res_bon = floor(scr_research_get_bonus("fab_bays_bonus"));
    return max(1, _tier + _res_bon);
};

recompute_fab_bays_used = function() {
    var _used = 0;
    if (variable_instance_exists(id, "foundry_batch_queue") && is_array(foundry_batch_queue)) {
        for (var _qi = 0; _qi < array_length(foundry_batch_queue); _qi++) {
            var _q = foundry_batch_queue[_qi];
            if (!is_struct(_q)) continue;
            var _otype = variable_struct_get(_q, "order_type") ?? "FOUNDRY_BATCH";
            var _bays = variable_struct_get(_q, "bay_slots_used") ?? 0;
            if (_otype == "CONTRACT_ORDER" && _bays <= 0) _bays = 1;
            _used += max(0, _bays);
        }
    }
    fab_bays_used = _used;
    return _used;
};

get_fab_bays_status = function() {
    var _used = recompute_fab_bays_used();
    var _max = get_fab_bays_max();
    var _orders = [];
    if (variable_instance_exists(id, "foundry_batch_queue") && is_array(foundry_batch_queue)) {
        for (var _qi = 0; _qi < array_length(foundry_batch_queue); _qi++) {
            var _q = foundry_batch_queue[_qi];
            if (is_struct(_q) && (variable_struct_get(_q, "order_type") ?? "") == "CONTRACT_ORDER") {
                if (!variable_struct_exists(_q, "unit_name") || is_undefined(_q.unit_name) || string(_q.unit_name) == "") {
                    _q.unit_name = string(_q[$ "suit_name"] ?? (_q[$ "name"] ?? (_q[$ "mech_name"] ?? (_q[$ "blueprint_name"] ?? "ORDER"))));
                }
                if (!variable_struct_exists(_q, "units_remaining") || !is_numeric(_q.units_remaining)) {
                    _q.units_remaining = _q[$ "qty_remaining"] ?? (_q[$ "turns_left"] ?? 1);
                }
                array_push(_orders, _q);
            }
        }
    }
    return {
        used: _used,
        max: _max,
        free: max(0, _max - _used),
        queue_count: array_length(_orders),
        batch_rate_bonus: floor(scr_research_get_bonus("fab_batch_rate_bonus")),
        quality_bonus: floor(scr_research_get_bonus("fab_quality_bonus")),
        orders: _orders
    };
};

can_allocate_fab_bays = function(_bays_needed = 1) {
    var _need = max(1, _bays_needed);
    var _used = recompute_fab_bays_used();
    var _max = get_fab_bays_max();
    return ((_used + _need) <= _max);
};

get_fab_quality_floor_grade = function() {
    var _qbon = floor(scr_research_get_bonus("fab_quality_bonus"));
    if (_qbon >= 2) return "A";
    if (_qbon >= 1) return "B";
    return "C";
};

apply_fab_quality_floor = function(_grade_str) {
    var _g = string_upper(string(_grade_str));
    if (_g == "X" || _g == "X-TIER" || _g == "X_TIER") return "X";
    var _floor = get_fab_quality_floor_grade();
    var _rank_g = (_g == "S" || _g == "S_GRADE_MASTERWORK") ? 3 : ((_g == "A") ? 2 : ((_g == "B") ? 1 : 0));
    var _rank_f = (_floor == "A") ? 2 : ((_floor == "B") ? 1 : 0);
    if (_rank_f > _rank_g) return _floor;
    return _g;
};

allocate_fab_contract_order = function(_order_spec) {
    if (!is_struct(_order_spec)) return false;
    var _bays_req = max(1, variable_struct_get(_order_spec, "bay_slots_used") ?? 1);
    if (!can_allocate_fab_bays(_bays_req)) {
        var _st = get_fab_bays_status();
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("All Hephaestus Fabrication Bays occupied (" + string(_st.used) + "/" + string(_st.max) + "). Free a bay, research Bay Expansion, or Sell Blueprint License.", c_red);
        }
        return false;
    }
    var _rate_bon = floor(scr_research_get_bonus("fab_batch_rate_bonus"));
    var _qual_bon = floor(scr_research_get_bonus("fab_quality_bonus"));
    var _qty = max(1, variable_struct_get(_order_spec, "units_total") ?? 1);
    var _has_upt = (variable_struct_exists(_order_spec, "units_per_turn") && is_numeric(_order_spec.units_per_turn));
    var _upt = _has_upt ? max(1, _order_spec.units_per_turn) : max(1, 1 + _rate_bon);
    var _entry = {
        order_id: variable_struct_get(_order_spec, "order_id") ?? ("fab_ord_" + string(current_turn) + "_" + string(irandom(9999))),
        order_type: "CONTRACT_ORDER",
        mode: variable_struct_get(_order_spec, "mode") ?? "MASS_PROD",
        faction_id: variable_struct_get(_order_spec, "faction_id") ?? "faction_a",
        faction_name: variable_struct_get(_order_spec, "faction_name") ?? "Contract Buyer",
        suit_id: variable_struct_get(_order_spec, "suit_id") ?? "",
        suit_name: variable_struct_get(_order_spec, "suit_name") ?? "PMC Mobile Suit",
        unit_name: variable_struct_get(_order_spec, "unit_name") ?? (variable_struct_get(_order_spec, "suit_name") ?? "PMC Mobile Suit"),
        blueprint_id: variable_struct_get(_order_spec, "blueprint_id") ?? "",
        units_total: _qty,
        units_remaining: _qty,
        units_delivered: 0,
        units_per_turn: _upt,
        bay_slots_used: _bays_req,
        per_unit_cr: max(0, variable_struct_get(_order_spec, "per_unit_cr") ?? 40000),
        alloy_id: variable_struct_get(_order_spec, "alloy_id") ?? "alloy_vanguard_comp",
        quality_grade: apply_fab_quality_floor(variable_struct_get(_order_spec, "quality_grade") ?? "C"),
        quality_bonus_tiers: _qual_bon,
        turns_elapsed: 0
    };
    array_push(foundry_batch_queue, _entry);
    recompute_fab_bays_used();
    return true;
};

process_fab_contract_queue_turn = function() {
    if (!variable_instance_exists(id, "foundry_batch_queue") || !is_array(foundry_batch_queue)) {
        fab_bays_used = 0;
        return;
    }
    var _diff_mult = get_difficulty_profile().payout_mult;
    var _qual_bon = floor(scr_research_get_bonus("fab_quality_bonus"));
    var _q_mult = 1.0 + (_qual_bon * 0.08);
    var _fm = instance_exists(obj_FactionManager) ? obj_FactionManager : undefined;

    for (var _qi = array_length(foundry_batch_queue) - 1; _qi >= 0; _qi--) {
        var _ord = foundry_batch_queue[_qi];
        if (!is_struct(_ord)) { array_delete(foundry_batch_queue, _qi, 1); continue; }
        if ((variable_struct_get(_ord, "order_type") ?? "") != "CONTRACT_ORDER") continue;

        var _rem = variable_struct_get(_ord, "units_remaining") ?? 0;
        if (_rem <= 0) {
            array_delete(foundry_batch_queue, _qi, 1);
            continue;
        }
        var _upt = max(1, variable_struct_get(_ord, "units_per_turn") ?? 1);
        var _batch = min(_rem, _upt);
        var _pay_unit = variable_struct_get(_ord, "per_unit_cr") ?? 40000;
        var _deliv_cr = round(_batch * _pay_unit * _q_mult * _diff_mult);

        _ord.units_delivered = (variable_struct_get(_ord, "units_delivered") ?? 0) + _batch;
        _ord.units_remaining = _rem - _batch;
        _ord.turns_elapsed = (variable_struct_get(_ord, "turns_elapsed") ?? 0) + 1;

        if (_deliv_cr > 0) {
            funds += _deliv_cr;
        }
        if (!is_undefined(_fm) && variable_instance_exists(_fm, "mass_production_contracts") && variable_struct_exists(_fm.mass_production_contracts, _ord.faction_id)) {
            var _mp = variable_struct_get(_fm.mass_production_contracts, _ord.faction_id);
            if (is_struct(_mp)) {
                _mp.active_frontline_units = (variable_struct_get(_mp, "active_frontline_units") ?? 0) + _batch;
                if (variable_struct_exists(_mp, "treasury_cr") && is_numeric(_mp.treasury_cr)) {
                    _mp.treasury_cr = max(0, _mp.treasury_cr - _deliv_cr);
                }
            }
        }
        array_push(last_turn_events, "* FAB BAY DELIVERY (" + string(_ord.faction_name) + "): Shipped " + string(_batch) + "x " + string(_ord.suit_name) + " (+" + string(_deliv_cr) + " Cr | " + string(_ord.units_remaining) + " remaining)");

        if (_ord.units_remaining <= 0) {
            array_push(last_turn_events, "* FAB CONTRACT COMPLETE: " + string(_ord.suit_name) + " delivery for " + string(_ord.faction_name) + " finished! Freed " + string(_ord.bay_slots_used) + " Fab Bay(s).");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("FAB ORDER COMPLETE: " + string(_ord.faction_name) + " delivery finished!", c_lime);
            }
            array_delete(foundry_batch_queue, _qi, 1);
        }
    }
    recompute_fab_bays_used();
};

grant_faction_eager_materials = function(_fid, _alloy_id = "", _standing = 0) {
    var _mult = 1.0 + clamp(max(0, _standing) / 50.0, 0.0, 1.5);
    var _base_mat = "mat_tungsten";
    var _rare_mat = "mat_076_os";
    if (_fid == "faction_b" || _fid == "faction_e") {
        _base_mat = "mat_tritium";
        _rare_mat = "mat_002_he";
    } else if (_fid == "faction_c") {
        _base_mat = "mat_silica_carb";
        _rare_mat = "mat_022_ti";
    } else if (_fid == "faction_d" || _fid == "faction_f") {
        _base_mat = "mat_syn_flux";
        _rare_mat = "mat_060_nd";
    }

    var _base_qty = max(3, round(4 * _mult));
    var _rare_qty = max(1, floor(1.5 * _mult));
    var _granted = [];

    add_raw_material(_base_mat, _base_qty);
    array_push(_granted, { id: _base_mat, qty: _base_qty });
    add_raw_material(_rare_mat, _rare_qty);
    array_push(_granted, { id: _rare_mat, qty: _rare_qty });

    // Match alloy-specific inputs/dopant if known
    if (_alloy_id != "" && instance_exists(obj_BlueprintManager) && variable_instance_exists(obj_BlueprintManager, "discovered_alloy_codex") && is_array(obj_BlueprintManager.discovered_alloy_codex)) {
        var _codex = obj_BlueprintManager.discovered_alloy_codex;
        for (var _ci = 0; _ci < array_length(_codex); _ci++) {
            var _ce = _codex[_ci];
            if (!is_struct(_ce)) continue;
            if ((variable_struct_get(_ce, "code") ?? "") == _alloy_id || (variable_struct_get(_ce, "name") ?? "") == _alloy_id) {
                var _ri = variable_struct_get(_ce, "raw_inputs");
                if (is_struct(_ri)) {
                    var _rkeys = variable_struct_get_names(_ri);
                    for (var _rki = 0; _rki < array_length(_rkeys); _rki++) {
                        var _rk = _rkeys[_rki];
                        var _rq = variable_struct_get(_ri, _rk);
                        if (is_numeric(_rq) && _rq > 0) {
                            var _bonus_q = max(1, round(_rq * _mult));
                            add_raw_material(_rk, _bonus_q);
                            array_push(_granted, { id: normalize_raw_material_key(_rk), qty: _bonus_q });
                        }
                    }
                }
                var _dk = variable_struct_get(_ce, "dopant_key") ?? (variable_struct_get(_ce, "dopant_id") ?? "");
                if (_dk != "") {
                    add_raw_material(_dk, 1);
                    array_push(_granted, { id: normalize_raw_material_key(_dk), qty: 1 });
                }
                break;
            }
        }
    }

    var _summary = "";
    for (var _gi = 0; _gi < array_length(_granted); _gi++) {
        if (_gi > 0) _summary += ", ";
        _summary += "+" + string(_granted[_gi].qty) + " " + string(_granted[_gi].id);
    }
    array_push(last_turn_events, "* EAGER MATERIAL GRANT (" + string_upper(_fid) + "): " + _summary);
    return { summary: _summary, items: _granted };
};

ensure_suit_exclusivity_fields = function(_item, _is_bp = false) {
    if (!is_struct(_item)) return;
    if (!variable_struct_exists(_item, "exclusive_faction_id") || !is_string(_item.exclusive_faction_id)) {
        _item.exclusive_faction_id = "";
    }
    if (!variable_struct_exists(_item, "exclusivity_turns_left") || !is_numeric(_item.exclusivity_turns_left)) {
        _item.exclusivity_turns_left = 0;
    }
    if (!_is_bp && !variable_struct_exists(_item, "is_starter_frame")) {
        _item.is_starter_frame = ((variable_struct_get(_item, "id") ?? "") == "ms_salvager_starter_01");
    }
};

ensure_suit_visual_fields = function(_item, _is_bp = false) {
    if (!is_struct(_item)) return;
    var _aid = string(variable_struct_get(_item, "alloy_id") ?? "");
    if (_aid == "") {
        _aid = "alloy_vanguard_comp";
        _item.alloy_id = _aid;
    }
    var _gr = string_upper(string(variable_struct_get(_item, "quality_grade") ?? (variable_struct_get(_item, "locked_grade") ?? (variable_struct_get(_item, "grade") ?? "B"))));
    var _crest_grade = (_gr == "ANCESTRAL") ? ((variable_struct_get(_item, "is_masterwork") ?? false) ? "S" : "A") : _gr;
    if (!variable_struct_exists(_item, "alloy_accent_idx") || !is_numeric(_item.alloy_accent_idx)) {
        _item.alloy_accent_idx = scr_resolve_alloy_accent_index(_aid);
    }
    if (!variable_struct_exists(_item, "tier_crest_idx") || !is_numeric(_item.tier_crest_idx)) {
        _item.tier_crest_idx = scr_resolve_quality_crest_index(_crest_grade);
    }
    if (!variable_struct_exists(_item, "weapon_overlay_primary") || !is_string(_item.weapon_overlay_primary)) {
        _item.weapon_overlay_primary = "";
    }
    if (!variable_struct_exists(_item, "weapon_overlay_secondary") || !is_string(_item.weapon_overlay_secondary)) {
        _item.weapon_overlay_secondary = "";
    }
    if (_is_bp || (variable_struct_get(_item, "is_player_custom") ?? false) || variable_struct_exists(_item, "part_composition")) {
        if (_item.weapon_overlay_primary == "" || _item.weapon_overlay_secondary == "") {
            var _ov = scr_resolve_equipped_weapon_overlays(_item, "idle");
            if (_item.weapon_overlay_primary == "" && _ov.primary_spr != -1 && sprite_exists(_ov.primary_spr)) {
                _item.weapon_overlay_primary = sprite_get_name(_ov.primary_spr);
            }
            if (_item.weapon_overlay_secondary == "" && _ov.secondary_spr != -1 && sprite_exists(_ov.secondary_spr)) {
                _item.weapon_overlay_secondary = sprite_get_name(_ov.secondary_spr);
            }
        }
    }
};

apply_suit_exclusivity_lock = function(_mech_id, _bp_id, _fid, _turns = 8, _deliver_physical = true) {
    var _lock_turns = max(1, _turns);
    var _bp_match_ok = (_bp_id != "" && _bp_id != "bp_player_custom");
    if (variable_struct_exists(inventory, "deployable_mechs") && is_array(inventory.deployable_mechs)) {
        var _removed_adopted = false;
        for (var _mi = array_length(inventory.deployable_mechs) - 1; _mi >= 0; _mi--) {
            var _m = inventory.deployable_mechs[_mi];
            if (!is_struct(_m)) continue;
            ensure_suit_exclusivity_fields(_m, false);
            var _mid = variable_struct_get(_m, "id") ?? "";
            var _mbp = variable_struct_get(_m, "blueprint_id") ?? "";
            if ((_mech_id != "" && _mid == _mech_id) || (_bp_match_ok && _mbp == _bp_id)) {
                if (_deliver_physical) {
                    // Physical prototype is delivered to the adopting faction and removed from player Hangar (tradeoff!)
                    array_delete(inventory.deployable_mechs, _mi, 1);
                    _removed_adopted = true;
                } else {
                    // Digital 0-Bay Blueprint License retains the physical unit in Hangar with 8T exclusivity lock
                    _m.exclusive_faction_id = _fid;
                    _m.exclusivity_turns_left = _lock_turns;
                }
            }
        }
        if (_removed_adopted) sync_sortie_ids();
    }
    if (variable_instance_exists(id, "certified_blueprints") && is_array(certified_blueprints)) {
        for (var _bi = 0; _bi < array_length(certified_blueprints); _bi++) {
            var _bp = certified_blueprints[_bi];
            if (!is_struct(_bp)) continue;
            ensure_suit_exclusivity_fields(_bp, true);
            var _bid = variable_struct_get(_bp, "id") ?? "";
            var _smid = variable_struct_get(_bp, "source_mech_id") ?? "";
            if ((_bp_match_ok && _bid == _bp_id) || (_mech_id != "" && _smid == _mech_id)) {
                _bp.exclusive_faction_id = _fid;
                _bp.exclusivity_turns_left = _lock_turns;
            }
        }
    }
};

is_suit_locked_for_faction = function(_item, _fid) {
    if (!is_struct(_item)) return false;
    var _turns = variable_struct_get(_item, "exclusivity_turns_left") ?? 0;
    var _ex_fid = string(variable_struct_get(_item, "exclusive_faction_id") ?? "");
    return (_turns > 0 && _ex_fid != "" && _ex_fid != _fid);
};

tick_exclusivity_lockouts = function() {
    if (variable_struct_exists(inventory, "deployable_mechs") && is_array(inventory.deployable_mechs)) {
        for (var _mi = 0; _mi < array_length(inventory.deployable_mechs); _mi++) {
            var _m = inventory.deployable_mechs[_mi];
            if (!is_struct(_m)) continue;
            ensure_suit_exclusivity_fields(_m, false);
            if (_m.exclusivity_turns_left > 0) {
                _m.exclusivity_turns_left -= 1;
                if (_m.exclusivity_turns_left <= 0) {
                    _m.exclusivity_turns_left = 0;
                    _m.exclusive_faction_id = "";
                }
            }
        }
    }
    if (variable_instance_exists(id, "certified_blueprints") && is_array(certified_blueprints)) {
        for (var _bi = 0; _bi < array_length(certified_blueprints); _bi++) {
            var _bp = certified_blueprints[_bi];
            if (!is_struct(_bp)) continue;
            ensure_suit_exclusivity_fields(_bp, true);
            if (_bp.exclusivity_turns_left > 0) {
                _bp.exclusivity_turns_left -= 1;
                if (_bp.exclusivity_turns_left <= 0) {
                    _bp.exclusivity_turns_left = 0;
                    _bp.exclusive_faction_id = "";
                }
            }
        }
    }
};

sell_blueprint_license = function(_fid, _mech_or_bp, _trial_result = undefined) {
    if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "award_procurement_contract")) {
        return obj_FactionManager.award_procurement_contract(_fid, _mech_or_bp, _trial_result, "LICENSE");
    }
    return false;
};

drain_foundry_batch_queue = function() {
    if (!variable_instance_exists(id, "foundry_batch_queue") || !is_array(foundry_batch_queue)) return;
    for (var _qi = 0; _qi < array_length(foundry_batch_queue); ) {
        if (array_length(facilities.active_fabrications) >= facilities.assembly_lines) break;
        var _job = foundry_batch_queue[_qi];
        if (is_struct(_job) && (variable_struct_get(_job, "order_type") ?? "") == "CONTRACT_ORDER") {
            _qi++;
            continue;
        }
        array_delete(foundry_batch_queue, _qi, 1);
        array_push(facilities.active_fabrications, _job);
        array_push(last_turn_events, "* BATCH QUEUE: Started assembly of " + _job.name + ".");
    }
    recompute_fab_bays_used();
};

queue_foundry_batch = function(_variant_idx, _count = 3) {
    if (_variant_idx < 0 || _variant_idx >= array_length(foundry_variants)) return false;
    var _v = foundry_variants[_variant_idx];
    if (!_v.prototype_built) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("PROTOTYPE REQUIRED FIRST! Build 1x prototype to queue batch.", c_yellow);
        return false;
    }
    var _player_q_cnt = 0;
    for (var _pqi = 0; _pqi < array_length(foundry_batch_queue); _pqi++) {
        var _pq = foundry_batch_queue[_pqi];
        if (is_struct(_pq) && (variable_struct_get(_pq, "order_type") ?? "FOUNDRY_BATCH") != "CONTRACT_ORDER") {
            _player_q_cnt++;
        }
    }
    var _slots_left = 3 - _player_q_cnt;
    if (_slots_left <= 0) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("FOUNDRY BATCH QUEUE FULL (3/3)!", c_yellow);
        return false;
    }
    var _qty = min(_count, _slots_left);
    var _unit_cost = floor(_v.cost_cr * 0.85);
    var _sc_w_q = get_scarcity_surcharge_mult("Tungsten");
    var _sc_f_q = get_scarcity_surcharge_mult("Flux");
    var _tot_cr = round(_unit_cost * _qty * max(_sc_w_q, _sc_f_q));
    var _tot_all = _v.alloys_req * _qty;
    var _tot_tung = ceil(_v.tungsten_req * _qty * _sc_w_q);
    var _alloy_key = variable_struct_exists(inventory.alloys, _v.alloy_id) ? _v.alloy_id : "alloy_vanguard_comp";
    var _cur_alloy = variable_struct_get(inventory.alloys, _alloy_key) ?? 0;
    var _cur_tung = variable_struct_get(inventory.raw_materials, "mat_tungsten") ?? 0;

    if (funds < _tot_cr || _cur_alloy < _tot_all || _cur_tung < _tot_tung) {
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("BATCH " + string(_qty) + "x NEEDS " + string(_tot_cr) + " Cr, " + string(_tot_all) + " Alloys, " + string(_tot_tung) + " Tungsten!", c_red);
        }
        return false;
    }

    spend_funds(_tot_cr);
    variable_struct_set(inventory.alloys, _alloy_key, _cur_alloy - _tot_all);
    variable_struct_set(inventory.raw_materials, "mat_tungsten", _cur_tung - _tot_tung);

    for (var b = 0; b < _qty; b++) {
        array_push(foundry_batch_queue, {
            mech_blueprint: _v.id,
            name: _v.name + " [Q#" + string(_player_q_cnt + b + 1) + "]",
            days_remaining: max(3, _v.days - 2),
            total_days: max(3, _v.days - 2),
            lineage_idx: _v.lineage_idx,
            mech_class: _v.mech_class,
            sprite_asset: _v.sprite_asset,
            alloy_id: _v.alloy_id,
            quality_grade: _v.quality_grade,
            spec_type: "MASS_PRODUCTION",
            weapons: _v.weapons,
            propulsion_id: _v.propulsion_id,
            armor_rating: _v.armor_rating,
            power_output: _v.power_output,
            speed: _v.speed
        });
    }
    drain_foundry_batch_queue();
    var _rem_q_cnt = 0;
    for (var _rqi = 0; _rqi < array_length(foundry_batch_queue); _rqi++) {
        var _rq = foundry_batch_queue[_rqi];
        if (is_struct(_rq) && (variable_struct_get(_rq, "order_type") ?? "FOUNDRY_BATCH") != "CONTRACT_ORDER") {
            _rem_q_cnt++;
        }
    }
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("BATCH QUEUED: " + string(_qty) + "x " + _v.name + " (" + string(_rem_q_cnt) + "/3 in queue)!", c_lime);
    }
    return true;
};

// 10. Facility Management & Deployment Methods (docs/06, 07 + Slice B Hazard/Tech Gate + docs/75)
evaluate_mining_node_access = function(_node_idx, _mech_id) {
    if (_node_idx < 0 || _node_idx >= array_length(nodes)) return { ok: false, reason: "Invalid node" };
    var _node = nodes[_node_idx];
    if (_node.status == "CORP_CONTROLLED") return { ok: false, reason: "CONTESTED: Capture or clear rival garrison first!" };
    if (_node.status == "DESTROYED") return { ok: false, reason: "NODE DESTROYED: Extraction offline!" };
    var _threat = variable_struct_exists(_node, "threat_level_pct") ? _node.threat_level_pct : 0;
    if (_threat < 35) return { ok: true, reason: "SAFE_ZONE" };

    var _req_tech = (_threat >= 50) ? 3 : 2;
    var _mtech = variable_struct_exists(facilities, "mining_tech") ? facilities.mining_tech : 1;
    if (_mtech >= _req_tech) return { ok: true, reason: "TECH_BYPASS" };

    var _req_cr = _threat * 4;
    var _mech_cr = 0;
    var _ready_cnt = 0;
    for (var m = 0; m < array_length(inventory.deployable_mechs); m++) {
        var _dm = inventory.deployable_mechs[m];
        if (_dm.id == _mech_id) _mech_cr = variable_struct_exists(_dm, "combat_rating") ? _dm.combat_rating : 0;
        if (_dm.status == "READY") _ready_cnt++;
    }
    if (_mech_cr >= _req_cr || _ready_cnt >= 2) return { ok: true, reason: "ESCORT_CLEARED" };

    return {
        ok: false,
        reason: "HAZARD (" + string(_threat) + "%): Need Mining Tech T" + string(_req_tech) + " or Escort CR >= " + string(_req_cr) + "!"
    };
};

is_node_in_hephaestus_sphere = function(_node) {
    if (!is_struct(_node) || !variable_struct_exists(_node, "sphere")) return false;
    if (variable_struct_exists(flagship, "transit_turns_left") && flagship.transit_turns_left > 0) return false;
    var _fs_sph = string_lower(string(variable_struct_get(flagship, "current_sphere") ?? ""));
    var _nd_sph = string_lower(string(_node.sphere));
    if (_fs_sph == "" || _nd_sph == "") return false;
    if (_fs_sph == _nd_sph) return true;
    if ((_fs_sph == "space" || _fs_sph == "space & colonies") && (_nd_sph == "asteroid belt" || _nd_sph == "earth sphere")) return true;
    if (_fs_sph == "mars & asteroids" && (_nd_sph == "martian sphere" || _nd_sph == "asteroid belt")) return true;
    return false;
};

seed_node_surface_deposit = function(_node) {
    if (!is_struct(_node)) return;
    if ((variable_struct_get(_node, "status") ?? "UNCLAIMED") != "UNCLAIMED") return;
    if (!variable_struct_exists(_node, "current_storage") || !is_struct(_node.current_storage)) {
        _node.current_storage = {};
    }
    var _tot_cur = 0;
    var _cur_keys = variable_struct_get_names(_node.current_storage);
    for (var _ki = 0; _ki < array_length(_cur_keys); _ki++) {
        _tot_cur += max(0, variable_struct_get(_node.current_storage, _cur_keys[_ki]) ?? 0);
    }
    if (_tot_cur > 0) return;
    var _py = string(variable_struct_get(_node, "primary_yield") ?? "none");
    var _yp = max(1, variable_struct_get(_node, "yield_rate_primary") ?? 2);
    if (_py != "none" && _py != "") {
        variable_struct_set(_node.current_storage, _py, _yp);
    }
    var _sy = string(variable_struct_get(_node, "secondary_yield") ?? "none");
    var _ys = max(0, variable_struct_get(_node, "yield_rate_secondary") ?? 0);
    if (_sy != "none" && _sy != "" && _ys > 0) {
        variable_struct_set(_node.current_storage, _sy, _ys);
    }
};

get_node_escort_mech_name = function(_node) {
    if (!is_struct(_node)) return "None";
    var _mid = string(variable_struct_get(_node, "assigned_mech_id") ?? "Unassigned");
    if (_mid == "" || _mid == "Unassigned") return "None";
    if (variable_struct_exists(inventory, "deployable_mechs") && is_array(inventory.deployable_mechs)) {
        for (var _mi = 0; _mi < array_length(inventory.deployable_mechs); _mi++) {
            var _dm = inventory.deployable_mechs[_mi];
            if (is_struct(_dm) && (variable_struct_get(_dm, "id") ?? "") == _mid) {
                var _mname = string(variable_struct_get(_dm, "name") ?? "");
                if (_mname != "") return _mname;
            }
        }
    }
    var _cached = string(variable_struct_get(_node, "assigned_mech_name") ?? "");
    if (_cached != "") return _cached;
    return _mid;
};

deploy_to_node = function(_node_idx, _mech_id, _pilot_name) {
    if (_node_idx >= 0 && _node_idx < array_length(nodes)) {
        var _node = nodes[_node_idx];
        if (_node.status == "CORP_CONTROLLED") {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("CONTESTED: Capture or clear rival garrison first!", c_red);
            return false;
        }
        if (_node.status == "DESTROYED") {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NODE DESTROYED: Extraction offline!", c_red);
            return false;
        }
        var _acc = evaluate_mining_node_access(_node_idx, _mech_id);
        if (!_acc.ok) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_acc.reason, c_red);
            return false;
        }
        _node.owner_id = "player";
        _node.assigned_mech_id = _mech_id;
        _node.assigned_pilot_name = _pilot_name;
        _node.status = "ACTIVE_MINING";

        // Mark mech as deployed & cache human-readable mech name
        var _m_disp = "";
        for (var m = 0; m < array_length(inventory.deployable_mechs); m++) {
            if (inventory.deployable_mechs[m].id == _mech_id) {
                inventory.deployable_mechs[m].status = "DEPLOYED_MINING";
                _m_disp = string(variable_struct_get(inventory.deployable_mechs[m], "name") ?? "");
            }
        }
        _node.assigned_mech_name = _m_disp;
        if (variable_instance_exists(id, "recompute_resource_scarcity")) recompute_resource_scarcity();
        return true;
    }
    return false;
};

recall_from_node = function(_node_idx) {
    if (_node_idx >= 0 && _node_idx < array_length(nodes)) {
        var _node = nodes[_node_idx];
        var _mid = _node.assigned_mech_id;
        _node.owner_id = "unclaimed";
        _node.status = "UNCLAIMED";
        _node.assigned_mech_id = "Unassigned";
        _node.assigned_mech_name = "";
        _node.assigned_pilot_name = "Unassigned";

        // Restore mech in hangar
        for (var m = 0; m < array_length(inventory.deployable_mechs); m++) {
            if (inventory.deployable_mechs[m].id == _mid) {
                inventory.deployable_mechs[m].status = "READY";
            }
        }
        if (variable_instance_exists(id, "recompute_resource_scarcity")) recompute_resource_scarcity();
        return true;
    }
    return false;
};

can_extract_node = function(_node_idx) {
    var _has_multi = scr_research_is_unlocked("tech_ind_multi_node_array");
    var _has_drones = scr_research_is_unlocked("tech_ind_autonomous_drones");
    if (_node_idx < 0 || _node_idx >= array_length(nodes)) {
        return { ok: false, reason: "INVALID NODE", badge: "OFFLINE", in_sphere: false, has_multi: _has_multi, has_drones: _has_drones, is_escort_bonus: false };
    }
    var _node = nodes[_node_idx];
    if (!is_struct(_node)) {
        return { ok: false, reason: "INVALID NODE", badge: "OFFLINE", in_sphere: false, has_multi: _has_multi, has_drones: _has_drones, is_escort_bonus: false };
    }
    var _nst = string(variable_struct_get(_node, "status") ?? "UNCLAIMED");
    var _nown = string(variable_struct_get(_node, "owner_id") ?? "unclaimed");
    if (_nst == "CORP_CONTROLLED") {
        return { ok: false, reason: "CONTESTED: Capture rival garrison before extracting!", badge: "RIVAL HELD", in_sphere: false, has_multi: _has_multi, has_drones: _has_drones, is_escort_bonus: false };
    }
    if (_nst == "DESTROYED") {
        return { ok: false, reason: "NODE DESTROYED: Extraction offline!", badge: "DESTROYED", in_sphere: false, has_multi: _has_multi, has_drones: _has_drones, is_escort_bonus: false };
    }

    var _in_sph = is_node_in_hephaestus_sphere(_node);
    var _player_held = (_nown == "player" || _nst == "ACTIVE_MINING");
    if (!_in_sph) {
        if (!(_has_drones && _player_held)) {
            var _sph_tag = _has_drones ? "DEPLOY/CLAIM FOR DRONES" : "SHIP NOT IN SPHERE";
            var _sph_rsn = _has_drones
                ? ("OUT OF SPHERE: Claim/Deploy to enable Autonomous Drone Miners on " + string(_node.name) + "!")
                : ("[SHIP NOT IN SPHERE] Move Hephaestus to " + string(_node.sphere) + " or research Autonomous Drone Miners!");
            return { ok: false, reason: _sph_rsn, badge: _sph_tag, in_sphere: false, has_multi: _has_multi, has_drones: _has_drones, is_escort_bonus: false };
        }
    }

    var _tot_stored = 0;
    if (variable_struct_exists(_node, "current_storage") && is_struct(_node.current_storage)) {
        var _keys = variable_struct_get_names(_node.current_storage);
        for (var k = 0; k < array_length(_keys); k++) {
            _tot_stored += max(0, variable_struct_get(_node.current_storage, _keys[k]) ?? 0);
        }
    }

    var _has_escort = (_nst == "ACTIVE_MINING" && variable_struct_exists(_node, "assigned_mech_id") && _node.assigned_mech_id != "Unassigned" && _node.assigned_mech_id != "");
    var _ext_today = (variable_struct_get(_node, "extracted_today") ?? false);
    var _esc_bon_avail = (_has_escort && !_ext_today && !(variable_struct_get(_node, "escort_bonus_used") ?? false));

    if (_ext_today) {
        return { ok: false, reason: "NODE ALREADY EXTRACTED TODAY! Ore regenerates on Next Day.", badge: (_tot_stored <= 0 ? "DEPLETED - 1T" : "EXTRACTED - 1T"), in_sphere: _in_sph, has_multi: _has_multi, has_drones: _has_drones, is_escort_bonus: false };
    }

    if (_tot_stored <= 0 && !_esc_bon_avail) {
        return { ok: false, reason: "NO ORE IN STORAGE YET! End Day or Deploy an Escort.", badge: "DEPLETED - 1T", in_sphere: _in_sph, has_multi: _has_multi, has_drones: _has_drones, is_escort_bonus: false };
    }

    if (!_has_multi && daily_extractions_used >= daily_extractions_max) {
        if (_esc_bon_avail) {
            return { ok: true, reason: "ESCORT BONUS", badge: "+1 ESCORT", in_sphere: _in_sph, has_multi: _has_multi, has_drones: _has_drones, is_escort_bonus: true };
        }
        return { ok: false, reason: "DAILY EXTRACTION CAP REACHED (" + string(daily_extractions_used) + "/" + string(daily_extractions_max) + ")! End Day or research Multi-Node Array.", badge: "CAP " + string(daily_extractions_used) + "/" + string(daily_extractions_max), in_sphere: _in_sph, has_multi: _has_multi, has_drones: _has_drones, is_escort_bonus: false };
    }

    return {
        ok: true,
        reason: (_tot_stored > 0) ? (_in_sph ? "READY" : "DRONE READY") : "ESCORT BONUS",
        badge: (_tot_stored > 0) ? (_in_sph ? "[EXTRACT]" : "[DRONE EXT]") : "[+1 ESCORT]",
        in_sphere: _in_sph,
        has_multi: _has_multi,
        has_drones: _has_drones,
        is_escort_bonus: (_tot_stored <= 0 && _esc_bon_avail)
    };
};

extract_node_storage = function(_node_idx) {
    var _chk = can_extract_node(_node_idx);
    if (!_chk.ok) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_chk.reason, c_yellow);
        return false;
    }
    var _node = nodes[_node_idx];
    var _has_escort = (_node.status == "ACTIVE_MINING" && variable_struct_exists(_node, "assigned_mech_id") && _node.assigned_mech_id != "Unassigned" && _node.assigned_mech_id != "");
    var _extracted_any = false;
    var _ext_items = [];
    var _ext_total = 0;

    var _record_ext_item = function(_arr, _raw_key, _q, _is_bon) {
        var _nk = normalize_raw_material_key(_raw_key);
        var _lbl = _nk;
        if (_nk == "mat_tungsten") _lbl = "Tungsten Ore (W)";
        else if (_nk == "mat_silica_carb") _lbl = "Silica Carbide (C)";
        else if (_nk == "mat_tritium") _lbl = "Tritium Core (Tr)";
        else if (_nk == "mat_syn_flux") _lbl = "Synthetic Flux (Fx)";
        else if (_nk == "item_slag") _lbl = "Refinery Slag";
        else if (variable_instance_exists(id, "periodic_table_dict") && is_struct(periodic_table_dict) && variable_struct_exists(periodic_table_dict, _nk)) {
            var _pm = variable_struct_get(periodic_table_dict, _nk);
            if (is_struct(_pm) && variable_struct_exists(_pm, "name")) {
                var _sym = variable_struct_exists(_pm, "symbol") ? (" (" + string(_pm.symbol) + ")") : "";
                _lbl = string(_pm.name) + _sym;
            }
        }
        for (var _ei = 0; _ei < array_length(_arr); _ei++) {
            if (_arr[_ei].key == _nk && _arr[_ei].is_escort_bonus == _is_bon) {
                _arr[_ei].qty += _q;
                return;
            }
        }
        array_push(_arr, { key: _nk, label: _lbl, qty: _q, is_escort_bonus: _is_bon });
    };

    if (variable_struct_exists(_node, "current_storage") && is_struct(_node.current_storage)) {
        var _keys = variable_struct_get_names(_node.current_storage);
        for (var k = 0; k < array_length(_keys); k++) {
            var _key = _keys[k];
            var _amt = (variable_struct_exists(_node.current_storage, _key) ? variable_struct_get(_node.current_storage, _key) : 0);
            if (_amt > 0) {
                add_raw_material(_key, _amt);
                variable_struct_set(_node.current_storage, _key, 0);
                _record_ext_item(_ext_items, _key, _amt, false);
                _ext_total += _amt;
                _extracted_any = true;
            }
        }
    }

    if (_extracted_any) {
        if (_has_escort && (variable_struct_get(_node, "primary_yield") ?? "none") != "none") {
            var _ebon = max(1, floor((variable_struct_get(_node, "yield_rate_primary") ?? 2) * 0.35));
            add_raw_material(_node.primary_yield, _ebon);
            _record_ext_item(_ext_items, _node.primary_yield, _ebon, true);
            _ext_total += _ebon;
            _node.escort_bonus_used = true;
        }
        if (_chk.is_escort_bonus) {
            _node.escort_bonus_used = true;
        } else if (!_chk.has_multi) {
            daily_extractions_used = min(daily_extractions_max, daily_extractions_used + 1);
        }
    } else if (_chk.is_escort_bonus) {
        var _py = string(variable_struct_get(_node, "primary_yield") ?? "mat_tungsten");
        if (_py == "none" || _py == "") _py = "mat_tungsten";
        var _bon_haul = max(1, floor((variable_struct_get(_node, "yield_rate_primary") ?? 2) * 0.50));
        add_raw_material(_py, _bon_haul);
        _record_ext_item(_ext_items, _py, _bon_haul, true);
        _ext_total += _bon_haul;
        _node.escort_bonus_used = true;
    } else {
        return false;
    }

    last_extraction_report = {
        node_name: _node.name,
        items: _ext_items,
        total_qty: _ext_total
    };
    _node.extracted_today = true;
    return true;
};

resolve_node_raid_outcome = function(_node_idx, _is_win, _sponsor_corp = "") {
    if (_node_idx < 0 || _node_idx >= array_length(nodes)) return false;
    var _node = nodes[_node_idx];
    if (!is_struct(_node)) return false;
    if (_is_win) {
        _node.owner_id = "player";
        _node.status = "ACTIVE_MINING";
        _node.node_hp = min(variable_struct_get(_node, "node_max_hp") ?? 140, (variable_struct_get(_node, "node_hp") ?? 100) + 20);
        var _bounty = (_sponsor_corp != "") ? 50000 : 35000;
        add_funds(_bounty);
        array_push(last_turn_events, "* NODE DEFENSE VICTORY: Held " + _node.name + " (+" + string(_bounty) + " Cr bounty)!");
    } else {
        _node.current_storage = {};
        var _mid = string(variable_struct_get(_node, "assigned_mech_id") ?? "Unassigned");
        if (_mid != "" && _mid != "Unassigned" && variable_struct_exists(inventory, "deployable_mechs")) {
            for (var _pm = 0; _pm < array_length(inventory.deployable_mechs); _pm++) {
                if (inventory.deployable_mechs[_pm].id == _mid) {
                    inventory.deployable_mechs[_pm].status = "DAMAGED";
                    inventory.deployable_mechs[_pm].current_condition_pct = 0.65;
                }
            }
        }
        _node.assigned_mech_id = "Unassigned";
        _node.assigned_mech_name = "";
        _node.assigned_pilot_name = "Unassigned";
        if (_sponsor_corp != "" && variable_struct_exists(rival_corporations, _sponsor_corp)) {
            var _src = variable_struct_get(rival_corporations, _sponsor_corp);
            if (is_struct(_src) && !(_src.is_acquired || (_src[$ "is_destroyed"] ?? false))) {
                _node.owner_id = _sponsor_corp;
                _node.status = "CORP_CONTROLLED";
                _node.garrison_cr = 120;
                _node.node_hp = 100;
                array_push(last_turn_events, "! NODE LOST: " + _src.ticker + " overran " + _node.name + "! Escort evacuated to Hangar (65% HP).");
                recompute_resource_scarcity();
                return true;
            }
        }
        _node.owner_id = "unclaimed";
        _node.status = "UNCLAIMED";
        array_push(last_turn_events, "! NODE OVERRUN: Raiders looted " + _node.name + " and forced escort retreat!");
        recompute_resource_scarcity();
    }
    return true;
};

// Material & Treasury Management Methods
add_funds = function(_amount) { if (_amount > 0) { funds += _amount; return true; } return false; };
spend_funds = function(_amount) { if (_amount > 0 && funds >= _amount) { funds -= _amount; return true; } return false; };

normalize_raw_material_key = function(_mat_id) {
    var _raw = string_trim(string(_mat_id));
    if (_raw == "") return "mat_tungsten";
    var _k = string_lower(_raw);

    // Map legacy & territory sector keys to canonical inventory.raw_materials keys
    if (_k == "mat_titanium" || _k == "titanium" || _k == "tungsten" || _k == "mat_tungsten") return "mat_tungsten";
    if (_k == "composite" || _k == "scrap_alloy" || _k == "silica" || _k == "silica_carb" || _k == "mat_silica" || _k == "mat_silica_carb") return "mat_silica_carb";
    if (_k == "tritium" || _k == "fuel" || _k == "biomass" || _k == "mat_tritium") return "mat_tritium";
    if (_k == "syn_flux" || _k == "flux" || _k == "mat_flux" || _k == "mat_syn_flux") return "mat_syn_flux";
    if (_k == "slag" || _k == "item_slag") return "item_slag";

    // Read-only lookup against 118-element periodic_table_dict (preserving mat_XXX_sym format)
    if (variable_instance_exists(id, "periodic_table_dict") && is_struct(periodic_table_dict)) {
        if (variable_struct_exists(periodic_table_dict, _k)) {
            var _pm = variable_struct_get(periodic_table_dict, _k);
            if (is_struct(_pm) && variable_struct_exists(_pm, "id")) return string_lower(string(_pm.id));
        }
        if (variable_struct_exists(periodic_table_dict, _raw)) {
            var _pm2 = variable_struct_get(periodic_table_dict, _raw);
            if (is_struct(_pm2) && variable_struct_exists(_pm2, "id")) return string_lower(string(_pm2.id));
        }
        var _sym_cap = string_upper(string_copy(_k, 1, 1)) + string_delete(_k, 1, 1);
        if (variable_struct_exists(periodic_table_dict, _sym_cap)) {
            var _pm3 = variable_struct_get(periodic_table_dict, _sym_cap);
            if (is_struct(_pm3) && variable_struct_exists(_pm3, "id")) return string_lower(string(_pm3.id));
        }
    }
    return _k;
};

get_raw_material = function(_mat_id) {
    var _nk = normalize_raw_material_key(_mat_id);
    if (!is_struct(inventory.raw_materials)) return 0;
    return (variable_struct_exists(inventory.raw_materials, _nk) ? variable_struct_get(inventory.raw_materials, _nk) : 0);
};
add_raw_material = function(_mat_id, _quantity) {
    var _nk = normalize_raw_material_key(_mat_id);
    if (!variable_struct_exists(inventory.raw_materials, _nk)) variable_struct_set(inventory.raw_materials, _nk, 0);
    var _next_val = max(0, variable_struct_get(inventory.raw_materials, _nk) + _quantity);
    variable_struct_set(inventory.raw_materials, _nk, _next_val);
    return _next_val;
};
spend_raw_material = function(_mat_id, _quantity) {
    var _nk = normalize_raw_material_key(_mat_id);
    var _cur = get_raw_material(_nk);
    if (_cur >= _quantity) {
        variable_struct_set(inventory.raw_materials, _nk, max(0, _cur - _quantity));
        return true;
    }
    return false;
};

add_alloy = function(_alloy_key, _quantity) {
    if (!variable_struct_exists(inventory.alloys, _alloy_key)) variable_struct_set(inventory.alloys, _alloy_key, 0);
    variable_struct_set(inventory.alloys, _alloy_key, variable_struct_get(inventory.alloys, _alloy_key) + _quantity);
    return variable_struct_get(inventory.alloys, _alloy_key);
};
get_alloy = function(_alloy_key) { return (variable_struct_exists(inventory.alloys, _alloy_key) ? variable_struct_get(inventory.alloys, _alloy_key) : 0); };
spend_alloy = function(_alloy_key, _quantity) {
    var _cur = get_alloy(_alloy_key);
    if (_cur >= _quantity) {
        variable_struct_set(inventory.alloys, _alloy_key, variable_struct_get(inventory.alloys, _alloy_key) - _quantity);
        return true;
    }
    return false;
};

// Modular Part Fabrication Method (docs/13)
craft_modular_part = function(_part_data, _alloy_key, _alloy_cost, _cr_cost) {
    var _sc_part = max(get_scarcity_surcharge_mult("Silica"), get_scarcity_surcharge_mult("Flux"));
    var _eff_part_cr = round(_cr_cost * _sc_part);
    if (funds < _eff_part_cr) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS! (Requires " + string(_eff_part_cr) + " Cr)", c_red);
        return false;
    }
    if (get_alloy(_alloy_key) < _alloy_cost) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT ALLOYS! (Requires " + string(_alloy_cost) + "x " + _alloy_key + ")", c_red);
        return false;
    }
    spend_funds(_eff_part_cr);
    spend_alloy(_alloy_key, _alloy_cost);

    var _slot_key = _part_data.slot;
    if (!variable_struct_exists(inventory.parts, _slot_key)) {
        variable_struct_set(inventory.parts, _slot_key, []);
    }
    array_push(variable_struct_get(inventory.parts, _slot_key), _part_data);

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("PART FORGED: " + _part_data.name + " added to inventory!", c_lime);
    }
    return true;
};

can_start_part_machining = function(_entry) {
    if (!is_struct(_entry) || !variable_struct_exists(_entry, "recipe")) {
        return { ok: false, reason: "Invalid part recipe", eff_cr: 0, sc_mult: 1.0 };
    }
    if (!is_part_recipe_unlocked(_entry)) {
        return { ok: false, reason: "LOCKED: Requires R&D Tech & Crucible T" + string(_entry.recipe.req_crucible_tier), eff_cr: 0, sc_mult: 1.0 };
    }
    var _rec = _entry.recipe;
    var _sc_mult = max(get_scarcity_surcharge_mult("Silica"), get_scarcity_surcharge_mult("Flux"));
    var _eff_cr = round(_rec.cost_cr * _sc_mult);
    if (funds < _eff_cr) {
        return { ok: false, reason: "NEED " + string(_eff_cr) + " Cr", eff_cr: _eff_cr, sc_mult: _sc_mult };
    }
    if (get_alloy(_rec.req_alloy) < _rec.req_alloy_qty) {
        return { ok: false, reason: "NEED " + string(_rec.req_alloy_qty) + "x " + _rec.req_alloy, eff_cr: _eff_cr, sc_mult: _sc_mult };
    }
    var _sal = variable_struct_get(_rec, "salvage_inputs") ?? [];
    for (var _si = 0; _si < array_length(_sal); _si++) {
        var _s = _sal[_si];
        var _have_s = (_s.pool == "inventory.alloys") ? get_alloy(_s.id) : get_raw_material(_s.id);
        if (_have_s < _s.qty) {
            return { ok: false, reason: "NEED " + string(_s.qty) + "x " + _s.id, eff_cr: _eff_cr, sc_mult: _sc_mult };
        }
    }
    return { ok: true, reason: "READY", eff_cr: _eff_cr, sc_mult: _sc_mult };
};

fabricate_part_with_machining = function(_entry, _cursor_val) {
    var _gate = can_start_part_machining(_entry);
    if (!_gate.ok) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast(_gate.reason, c_red);
        return { passed: false, grade: "F", part: undefined, setup_fee: 0, eff_cr: _gate.eff_cr, error: _gate.reason };
    }
    var _rec = _entry.recipe;
    var _eff_cr = _gate.eff_cr;
    var _c = clamp(_cursor_val, 0.0, 1.0);

    // 1. Fail zone (<0.20 or >0.80): 25% setup fee + 100% alloy & salvage refunded + +1 item_slag
    if (_c < 0.20 || _c > 0.80) {
        var _setup_fee = floor(_eff_cr * 0.25);
        spend_funds(_setup_fee);
        add_raw_material("item_slag", 1);
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("MACHINING SCRAP! -" + string(_setup_fee) + " Cr setup fee, +1 Slag (Alloy & Salvage refunded).", c_orange);
        }
        return { passed: false, grade: "F", part: undefined, setup_fee: _setup_fee, eff_cr: _eff_cr, error: "OFF_TOLERANCE" };
    }

    // 2. Pass zones: B [0.20..0.34, 0.66..0.80], A [0.34..0.44, 0.56..0.66], S [0.44..0.56]
    var _grade = "B";
    var _prim_mult = 1.00;
    var _mass_mult = 1.00;
    var _pwr_draw_delta = 0;
    var _pwr_out_delta = 0;
    if (_c >= 0.44 && _c <= 0.56) {
        _grade = "S"; _prim_mult = 1.15; _mass_mult = 0.90; _pwr_draw_delta = -1; _pwr_out_delta = 2;
    } else if ((_c >= 0.34 && _c < 0.44) || (_c > 0.56 && _c <= 0.66)) {
        _grade = "A"; _prim_mult = 1.08; _mass_mult = 0.95; _pwr_draw_delta = 0; _pwr_out_delta = 1;
    }

    // Deduct Credits, Alloy & Salvage
    spend_funds(_eff_cr);
    spend_alloy(_rec.req_alloy, _rec.req_alloy_qty);
    var _sal = variable_struct_get(_rec, "salvage_inputs") ?? [];
    for (var _si = 0; _si < array_length(_sal); _si++) {
        var _s = _sal[_si];
        if (_s.pool == "inventory.alloys") spend_alloy(_s.id, _s.qty);
        else spend_raw_material(_s.id, _s.qty);
    }

    // Build scaled part with assembly_cost_cr (prevents double-charging full recipe.cost_cr)
    var _slot = _entry.slot;
    var _asm_cr = variable_struct_get(_entry, "assembly_cost_cr") ?? clamp(floor(_rec.cost_cr * 0.25), 2000, 15000);
    var _part = {
        id: _entry.id,
        name: _entry.name + ((_grade == "A" || _grade == "S") ? (" [" + _grade + "]") : ""),
        slot: _slot,
        armor: round(_entry.armor * _prim_mult),
        mass: max(1, floor(_entry.mass * _mass_mult)),
        bonus: _entry.bonus,
        cost_cr: _asm_cr,
        quality_grade: _grade
    };
    if (_slot == "torsos") {
        _part.power_output = round(_entry.power_output * _prim_mult) + _pwr_out_delta;
    } else {
        _part.power_draw = max(1, _entry.power_draw + _pwr_draw_delta);
    }
    if (_slot == "legs") _part.base_speed = round(_entry.base_speed * _prim_mult);
    else if (_slot == "backpacks") _part.boost_bonus = round(_entry.boost_bonus * _prim_mult);
    else if (_slot == "weapons") _part.damage = round(_entry.damage * _prim_mult);

    add_part_to_inventory(_part);

    // Auto-equip newly fabricated part in obj_HQTerminal Mech Builder
    if (instance_exists(obj_HQTerminal)) {
        var _new_idx = max(0, array_length(variable_struct_get(inventory.parts, _slot)) - 1);
        if (_slot == "heads") obj_HQTerminal.assembly_head_idx = _new_idx;
        else if (_slot == "torsos") obj_HQTerminal.assembly_torso_idx = _new_idx;
        else if (_slot == "arms") obj_HQTerminal.assembly_arms_idx = _new_idx;
        else if (_slot == "legs") obj_HQTerminal.assembly_legs_idx = _new_idx;
        else if (_slot == "backpacks") obj_HQTerminal.assembly_bp_idx = _new_idx;
        else if (_slot == "weapons") obj_HQTerminal.assembly_wp_idx = _new_idx;
        obj_HQTerminal.show_toast("MACHINED [" + _grade + "]: " + _part.name + " added & equipped!", (_grade == "S") ? c_yellow : c_lime);
    }
    return { passed: true, grade: _grade, part: _part, setup_fee: 0, eff_cr: _eff_cr, error: "" };
};

add_part_to_inventory = function(_part_data) {
    if (!is_struct(_part_data)) return false;
    var _slot_key = variable_struct_get(_part_data, "slot") ?? "heads";
    if (!variable_struct_exists(inventory.parts, _slot_key)) {
        variable_struct_set(inventory.parts, _slot_key, []);
    }
    array_push(variable_struct_get(inventory.parts, _slot_key), _part_data);
    return true;
};

remove_part_from_inventory = function(_slot_key, _index) {
    if (variable_struct_exists(inventory.parts, _slot_key)) {
        var _arr = variable_struct_get(inventory.parts, _slot_key);
        if (_index >= 0 && _index < array_length(_arr)) {
            array_delete(_arr, _index, 1);
            return true;
        }
    }
    return false;
};

// Modular Mobile Suit Assembly & Combinations Bay Method (docs/13)
assemble_custom_mech = function(_name, _head_idx, _torso_idx, _arms_idx, _legs_idx, _bp_idx, _wp_idx, _custom_spr = -1, _paint_id = "paint_alloy", _paint_col = -1) {
    var _pts = inventory.parts;
    if (_head_idx < 0 || _head_idx >= array_length(_pts.heads)) return false;
    if (_torso_idx < 0 || _torso_idx >= array_length(_pts.torsos)) return false;
    if (_arms_idx < 0 || _arms_idx >= array_length(_pts.arms)) return false;
    if (_legs_idx < 0 || _legs_idx >= array_length(_pts.legs)) return false;
    if (_bp_idx < 0 || _bp_idx >= array_length(_pts.backpacks)) return false;
    if (_wp_idx < 0 || _wp_idx >= array_length(_pts.weapons)) return false;

    var _hd = _pts.heads[_head_idx];
    var _tr = _pts.torsos[_torso_idx];
    var _am = _pts.arms[_arms_idx];
    var _lg = _pts.legs[_legs_idx];
    var _bp = _pts.backpacks[_bp_idx];
    var _wp = _pts.weapons[_wp_idx];

    // Compute Net Power Surplus
    var _power_draw = _hd.power_draw + _am.power_draw + _lg.power_draw + _bp.power_draw + _wp.power_draw;
    var _net_power = _tr.power_output - _power_draw;

    if (_net_power < 0) {
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("REACTOR OVERLOAD! Power draw (" + string(_power_draw) + " MW) exceeds Core (" + string(_tr.power_output) + " MW)!", c_red);
        }
        return false;
    }

    var _total_armor = _hd.armor + _tr.armor + _am.armor + _lg.armor + _bp.armor + _wp.armor;
    var _total_mass = _hd.mass + _tr.mass + _am.mass + _lg.mass + _bp.mass + _wp.mass;
    var _walk_speed = max(20, floor(_lg.base_speed * (1.0 - (_total_mass / 220.0))));
    var _boost_speed = _walk_speed + _bp.boost_bonus;
    var _combat_rating = floor((_total_armor / 5) + _wp.damage + (_boost_speed / 2) + (_net_power * 3));

    var _suit_name = (_name != "") ? _name : "Custom Vanguard Unit-" + string(array_length(inventory.deployable_mechs) + 1);

    var _weight_class = "MEDIUM MAINSTAY";
    if (_total_mass < 55) _weight_class = "LIGHT SKIRMISHER";
    else if (_total_mass >= 55 && _total_mass < 85) _weight_class = "MEDIUM MAINSTAY";
    else if (_total_mass >= 85 && _total_mass < 110) _weight_class = "HEAVY ASSAULT";
    else _weight_class = "SUPERHEAVY SIEGEBREAKER";

    var _ace_spr = (_custom_spr != -1 && sprite_exists(_custom_spr)) ? _custom_spr : ((_weight_class == "HEAVY ASSAULT" || _weight_class == "SUPERHEAVY SIEGEBREAKER") ? spr_ms_pmc_colossus_forge : ((_weight_class == "LIGHT SKIRMISHER") ? spr_ms_pmc_stratos_vector : spr_ms_pmc_aegis_visor));
    var _ace_alloy = variable_struct_exists(_tr, "req_alloy") ? _tr.req_alloy : "alloy_vanguard_comp";
    var _cust_wp_id = string(variable_struct_get(_wp, "id") ?? "wp_starter_mg_90");
    var _cust_mel_id = "wp_heat_hawk";
    var _cust_parts = {
        head: _hd,
        torso: _tr,
        arms: _am,
        legs: _lg,
        backpack: _bp,
        weapon: _wp
    };
    var _vis_cust = resolve_alloy_visual_spec(_ace_alloy, "S", _cust_wp_id, _cust_mel_id, _cust_parts);

    var _uid_cust = "custom_mech_" + string(current_turn) + "_" + string(irandom(9999));
    var _new_mech = {
        id: _uid_cust,
        blueprint_id: "bp_custom_" + _uid_cust,
        callsign: _suit_name,
        name: _suit_name,
        class: _weight_class,
        weight_class: _weight_class,
        sprite_asset: _ace_spr,
        alloy_id: _ace_alloy,
        alloy_color: _vis_cust.alloy_color,
        alloy_accent_idx: _vis_cust.alloy_accent_idx,
        tier_crest_idx: _vis_cust.tier_crest_idx,
        weapon_overlay_primary: _vis_cust.weapon_overlay_primary,
        weapon_overlay_secondary: _vis_cust.weapon_overlay_secondary,
        is_player_custom: true,
        paint_id: _paint_id,
        custom_paint_color: _paint_col,
        quality_grade: "S",
        is_starter_frame: false,
        exclusive_faction_id: "",
        exclusivity_turns_left: 0,
        is_custom_ace: true,
        assigned_pilot: "Unassigned",
        status: "READY",
        current_condition_pct: 1.0,
        armor_rating: _total_armor,
        power_output: _net_power,
        speed: _boost_speed,
        weight_tonnes: _total_mass,
        combat_rating: _combat_rating,
        weapons: [_cust_wp_id, _cust_mel_id],
        components_summary: _hd.name + " // " + _tr.name + " // " + _am.name + " // " + _lg.name + " // " + _bp.name + " // " + _wp.name,
        part_composition: _cust_parts,
        spec_type: "COMMANDER_CUSTOM",
        combat_pedigree: {
            sorties_deployed: 0,
            sorties_survived: 0,
            confirmed_kills: 0,
            ace_kills: 0,
            damage_mitigated: 0,
            pedigree_rating: "UNTESTED",
            telemetry_bonus: 0.0
        }
    };

    if (instance_exists(obj_BlueprintManager)) {
        _new_mech = obj_BlueprintManager.apply_tuning_to_custom_mech(_new_mech);
    }
    array_push(inventory.deployable_mechs, _new_mech);
    if (array_length(selected_sortie_indices) < 4) array_push(selected_sortie_indices, array_length(inventory.deployable_mechs) - 1);
    sync_sortie_ids();

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("COMMISSIONED INTO HANGAR: " + _suit_name + " (Rating: " + string(_combat_rating) + ")!", c_lime);
    }
    return true;
};

// Unified Mech Builder: Certified Blueprints & First-Time Prototype / Instant Mass Production
certified_blueprints = [];

get_builder_primary_weapons = function() {
    var _list = [];
    var _seen = {};
    if (is_struct(inventory) && variable_struct_exists(inventory, "parts") && is_struct(inventory.parts) && variable_struct_exists(inventory.parts, "weapons") && is_array(inventory.parts.weapons)) {
        for (var _i = 0; _i < array_length(inventory.parts.weapons); _i++) {
            var _w = inventory.parts.weapons[_i];
            if (is_struct(_w) && variable_struct_exists(_w, "id")) {
                array_push(_list, _w);
                variable_struct_set(_seen, string(_w.id), true);
            }
        }
    }
    var _sd_wpns = [
        { tech: "tech_arm_trench_shotgun", entry: { id: "wp_flak_shotgun", name: "M88 Trench Flak", slot: "weapons", armor: 95, mass: 13, power_draw: 4, damage: 175, bonus: "Close Flak Blast", cost_cr: 12000 } },
        { tech: "tech_ord_howitzer_150", entry: { id: "wp_siege_cannon", name: "150mm Siege Howitzer", slot: "weapons", armor: 120, mass: 18, power_draw: 5, damage: 235, bonus: "Armor-Breaker Shell", cost_cr: 19000 } },
        { tech: "tech_ord_saturation_barrage", entry: { id: "wp_swarm_missiles", name: "Multi-Tube Missile Pod", slot: "weapons", armor: 105, mass: 15, power_draw: 5, damage: 215, bonus: "Saturation Salvo", cost_cr: 21000 } },
        { tech: "tech_arm_railgun_200", entry: { id: "wp_railgun_03", name: "200mm Hyper Railgun", slot: "weapons", armor: 110, mass: 16, power_draw: 11, damage: 280, bonus: "Hypersonic AP", cost_cr: 26000 } },
        { tech: "tech_arm_beam_lance", entry: { id: "wp_beam_lance", name: "Plasma Beam Lance", slot: "weapons", armor: 95, mass: 11, power_draw: 9, damage: 260, bonus: "Focused Beam", cost_cr: 24000 } },
        { tech: "tech_era5_nova_obliterator", entry: { id: "wp_nova_obliterator", name: "Nova Obliterator Cannon", slot: "weapons", armor: 150, mass: 20, power_draw: 16, damage: 390, bonus: "Era-5 Singularity", cost_cr: 48000 } },
        { tech: "tech_era5_singularity_funnels", entry: { id: "wp_singularity_funnels", name: "Singularity Funnel Bit", slot: "weapons", armor: 130, mass: 12, power_draw: 14, damage: 350, bonus: "All-Range Bits", cost_cr: 44000 } },
        { tech: "tech_era5_tachyon_wings", entry: { id: "wp_tachyon_lance", name: "Tachyon Hyper Lance", slot: "weapons", armor: 125, mass: 11, power_draw: 13, damage: 340, bonus: "FTL Intercept", cost_cr: 42000 } }
    ];
    for (var _si = 0; _si < array_length(_sd_wpns); _si++) {
        var _sd = _sd_wpns[_si];
        if (!variable_struct_exists(_seen, _sd.entry.id) && scr_research_is_unlocked(_sd.tech)) {
            array_push(_list, _sd.entry);
            variable_struct_set(_seen, _sd.entry.id, true);
        }
    }
    return scr_sort_weapon_structs_by_cost(_list);
};

get_builder_melee_weapons = function() {
    var _list = [
        { id: "wp_heat_hawk",       name: "Heat Axe",        damage: 135, mass: 7,  power_draw: 2, cost_cr: 4000 },
        { id: "wp_cyber_mace",      name: "Cyber Mace",      damage: 155, mass: 9,  power_draw: 3, cost_cr: 8000 },
        { id: "wp_thermal_gladius", name: "Thermal Gladius", damage: 175, mass: 6,  power_draw: 4, cost_cr: 12000 },
        { id: "wp_beam_saber",      name: "Beam Saber",      damage: 210, mass: 5,  power_draw: 6, cost_cr: 16000 }
    ];
    if (scr_research_is_unlocked("tech_arm_ripper_claw") || scr_research_is_unlocked("tech_arm_hyper_claw")) {
        array_push(_list, { id: "wp_ripper_claw", name: "Ripper Heat Claw", damage: 225, mass: 6, power_draw: 4, cost_cr: 18000 });
    }
    if (scr_research_is_unlocked("tech_arm_heavy_axe") || scr_research_is_unlocked("tech_arm_sovereign_glaive")) {
        array_push(_list, { id: "wp_heavy_axe", name: "Colossus Heavy Axe", damage: 245, mass: 12, power_draw: 5, cost_cr: 21000 });
    }
    if (scr_research_is_unlocked("tech_arm_beam_lance")) {
        array_push(_list, { id: "wp_beam_lance", name: "Plasma Beam Lance", damage: 265, mass: 8, power_draw: 7, cost_cr: 24000 });
    }
    return scr_sort_weapon_structs_by_cost(_list);
};

is_unique_flagship_blueprint = function(_bp) {
    if (!is_struct(_bp)) return false;
    if ((variable_struct_get(_bp, "is_commander_flagship") == true) || (variable_struct_get(_bp, "is_starter_frame") == true)) {
        return true;
    }
    var _sm_id = string(variable_struct_get(_bp, "source_mech_id") ?? "");
    var _bp_id = string(variable_struct_get(_bp, "id") ?? "");
    if (variable_struct_exists(inventory, "deployable_mechs") && is_array(inventory.deployable_mechs)) {
        for (var _ui = 0; _ui < array_length(inventory.deployable_mechs); _ui++) {
            var _dm = inventory.deployable_mechs[_ui];
            if (!is_struct(_dm)) continue;
            var _did = string(variable_struct_get(_dm, "id") ?? "");
            var _dbp = string(variable_struct_get(_dm, "blueprint_id") ?? "");
            if ((_sm_id != "" && _did == _sm_id) || (_bp_id != "" && _dbp == _bp_id)) {
                if ((variable_struct_get(_dm, "is_commander_flagship") == true) || (variable_struct_get(_dm, "is_starter_frame") == true) || _did == "ms_salvager_starter_01") {
                    return true;
                }
            }
        }
    }
    return false;
};

commission_unified_prototype = function(_spec, _grade, _is_masterwork, _bonuses) {
    if (!is_struct(_spec)) return false;
    var _sc_uni = max(get_scarcity_surcharge_mult("Tungsten"), get_scarcity_surcharge_mult("Flux"));
    var _cost_cr = round(max(1, variable_struct_get(_spec, "cost_cr") ?? 65000) * _sc_uni);
    var _alloy_id = variable_struct_get(_spec, "alloy_id") ?? "alloy_vanguard_comp";
    var _alloy_req = max(1, variable_struct_get(_spec, "alloy_req") ?? 3);

    if (funds < _cost_cr) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NEED " + string(_cost_cr) + " Cr TO BUILD PROTOTYPE!", c_red);
        return false;
    }
    var _al_disp = variable_struct_exists(alloy_catalog, _alloy_id) ? variable_struct_get(alloy_catalog, _alloy_id).name : _alloy_id;
    var _have_al = get_alloy(_alloy_id);
    if (_have_al < _alloy_req) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NEED " + string(_alloy_req) + "x " + _al_disp + " (Have " + string(_have_al) + ")!", c_red);
        return false;
    }

    funds -= _cost_cr;
    add_alloy(_alloy_id, -_alloy_req);

    _grade = apply_fab_quality_floor(_grade);
    var _is_x_alloy = (_alloy_id == "alloy_hephaestus_apex");
    if (_is_x_alloy) _grade = "X";
    _is_masterwork = (_is_masterwork || _grade == "S" || _grade == "X");

    var _hp_mult = (1.0 + ((variable_struct_get(_bonuses, "hp_pct") ?? 0) / 100.0)) * (_is_x_alloy ? 1.50 : 1.0);
    var _final_armor = floor((_spec.armor_rating ?? 900) * _hp_mult);
    var _final_cr = floor((_spec.combat_rating ?? 300) * (_is_x_alloy ? 1.50 : 1.0));
    var _final_pwr = _spec.net_power + (_is_x_alloy ? 6 : 0);
    var _final_spd = _spec.boost_speed + (_is_x_alloy ? 10 : 0);
    var _ap_bon_f = (variable_struct_get(_bonuses, "ap_bonus") ?? 0) + (_is_x_alloy ? 1 : 0);
    var _mv_bon_f = (variable_struct_get(_bonuses, "move_bonus") ?? 0) + (_is_x_alloy ? 1 : 0);
    var _dmg_bon_f = ((variable_struct_get(_bonuses, "dmg_pct") ?? 0) / 100.0) + (_is_x_alloy ? 0.25 : 0.0);
    var _sname = (_spec.name != "") ? _spec.name : ("PMC Prototype-" + string(array_length(inventory.deployable_mechs) + 1));
    var _lineage_idx = variable_struct_exists(_spec, "lineage_idx") ? _spec.lineage_idx : foundry_lineage;
    var _chassis_id = variable_struct_exists(_spec, "chassis_id") ? _spec.chassis_id : "";
    var _proto_spr = (variable_struct_exists(_spec, "sprite_asset") && !is_undefined(_spec.sprite_asset) && _spec.sprite_asset != -1 && sprite_exists(_spec.sprite_asset)) ? _spec.sprite_asset : spr_ms_pmc_aegis_visor;
    var _is_first_flagship = (!has_completed_prologue && array_length(inventory.deployable_mechs) == 0);
    _proto_spr = scr_resolve_sd_variant_sprite({
        lineage_idx: _lineage_idx,
        chassis_id: _chassis_id,
        alloy_id: _alloy_id,
        armor_rating: _final_armor,
        boost_speed: _final_spd,
        primary_wpn_id: _spec.primary_wpn_id,
        melee_wpn_id: _spec.melee_wpn_id,
        part_composition: _spec.part_composition,
        is_commander_flagship: _is_first_flagship
    }, _proto_spr);
    var _vis_proto = resolve_alloy_visual_spec(_alloy_id, _grade, _spec.primary_wpn_id, _spec.melee_wpn_id, _spec.part_composition);
    var _cmdr_nm = (variable_instance_exists(id, "player_commander") && is_struct(player_commander)) ? (variable_struct_get(player_commander, "name") ?? "Player") : "Player";
    var _cmdr_id = (variable_instance_exists(id, "player_commander") && is_struct(player_commander)) ? (variable_struct_get(player_commander, "id") ?? "pilot_commander_01") : "pilot_commander_01";
    var _spec_pid = string(variable_struct_get(_spec, "paint_id") ?? "paint_alloy");
    var _spec_fp = (_spec_pid == "paint_factory") || (variable_struct_get(_spec, "use_factory_paint") == true);
    var _proto_gen = scr_get_sd_chassis_generation({ armor_rating: _final_armor, boost_speed: _final_spd, alloy_id: _alloy_id, part_composition: _spec.part_composition });

    var _new_mech = {
        id: "mech_uni_" + string(current_turn) + "_" + string(irandom(99999)),
        blueprint_id: "bp_cert_" + string(array_length(certified_blueprints) + 1),
        built_turn: current_turn,
        callsign: _sname,
        name: _sname,
        class: _spec.weight_class,
        weight_class: _spec.weight_class,
        lineage_idx: _lineage_idx,
        chassis_id: _chassis_id,
        chassis_gen: _proto_gen,
        sprite_asset: _proto_spr,
        alloy_id: _alloy_id,
        alloy_color: _vis_proto.alloy_color,
        alloy_accent_idx: _vis_proto.alloy_accent_idx,
        tier_crest_idx: _vis_proto.tier_crest_idx,
        weapon_overlay_primary: _vis_proto.weapon_overlay_primary,
        weapon_overlay_secondary: _vis_proto.weapon_overlay_secondary,
        is_player_custom: true,
        is_apex_x: _is_x_alloy,
        paint_id: _spec_pid,
        use_factory_paint: _spec_fp,
        custom_paint_color: _spec_fp ? c_white : _spec.custom_paint_color,
        quality_grade: _grade,
        is_masterwork: _is_masterwork,
        is_starter_frame: _is_first_flagship,
        is_commander_flagship: _is_first_flagship,
        exclusive_faction_id: "",
        exclusivity_turns_left: 0,
        is_custom_ace: false, // Pilot-Earned Bond: becomes [ACE CUSTOM] when an ACE-rank pilot is assigned!
        assigned_pilot: _is_first_flagship ? _cmdr_nm : "Unassigned",
        assigned_pilot_id: _is_first_flagship ? _cmdr_id : "",
        pilot_name: _is_first_flagship ? _cmdr_nm : "",
        status: "READY",
        current_condition_pct: 1.0,
        armor_rating: _final_armor,
        power_output: _final_pwr,
        speed: _final_spd,
        weight_tonnes: _spec.total_mass,
        combat_rating: _final_cr,
        weapons: [_spec.primary_wpn_id, _spec.melee_wpn_id],
        move_bonus: _mv_bon_f,
        sensor_acc_bonus: variable_struct_get(_bonuses, "acc_bonus") ?? 0,
        reactor_ap_bonus: _ap_bon_f,
        wpn_dmg_bonus: _dmg_bon_f,
        part_composition: _spec.part_composition,
        combat_pedigree: { sorties_deployed: 0, sorties_survived: 0, confirmed_kills: 0, ace_kills: 0, damage_mitigated: 0, pedigree_rating: _is_x_alloy ? "APEX-X" : "PROTOTYPE", telemetry_bonus: 0.0 }
    };

    array_push(inventory.deployable_mechs, _new_mech);
    if (_is_first_flagship) {
        selected_sortie_indices = [0];
        boarding_defense_pending = true;
    } else if (array_length(selected_sortie_indices) < 4) {
        array_push(selected_sortie_indices, array_length(inventory.deployable_mechs) - 1);
    }
    sync_sortie_ids();

    // Save Certified Blueprint with locked C/B/A/S/X Grade for future Instant Mass Production!
    var _bp_entry = {
        id: _new_mech.blueprint_id,
        source_mech_id: _new_mech.id,
        built_turn: current_turn,
        name: _sname,
        grade: _grade,
        is_masterwork: _is_masterwork,
        is_apex_x: _is_x_alloy,
        is_starter_frame: _is_first_flagship,
        is_commander_flagship: _is_first_flagship,
        exclusive_faction_id: "",
        exclusivity_turns_left: 0,
        cost_cr: _cost_cr,
        alloy_id: _alloy_id,
        alloy_color: _vis_proto.alloy_color,
        alloy_accent_idx: _vis_proto.alloy_accent_idx,
        tier_crest_idx: _vis_proto.tier_crest_idx,
        weapon_overlay_primary: _vis_proto.weapon_overlay_primary,
        weapon_overlay_secondary: _vis_proto.weapon_overlay_secondary,
        is_player_custom: true,
        alloy_req: _alloy_req,
        weight_class: _spec.weight_class,
        lineage_idx: _lineage_idx,
        chassis_id: _chassis_id,
        chassis_gen: _proto_gen,
        sprite_asset: _proto_spr,
        paint_id: _spec_pid,
        use_factory_paint: _spec_fp,
        custom_paint_color: _spec_fp ? c_white : _spec.custom_paint_color,
        armor_rating: _final_armor,
        net_power: _final_pwr,
        boost_speed: _final_spd,
        total_mass: _spec.total_mass,
        combat_rating: _final_cr,
        primary_wpn_id: _spec.primary_wpn_id,
        melee_wpn_id: _spec.melee_wpn_id,
        bonuses: _bonuses,
        part_composition: _spec.part_composition
    };
    array_push(certified_blueprints, _bp_entry);

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("PROTOTYPE CERTIFIED [" + _grade + "]: " + _sname + " added to Fleet & Blueprints!", c_lime);
    }
    return true;
};

mass_produce_certified_blueprint = function(_bp_idx) {
    if (_bp_idx < 0 || _bp_idx >= array_length(certified_blueprints)) return false;
    var _bp = certified_blueprints[_bp_idx];
    if (is_unique_flagship_blueprint(_bp)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("UNIQUE 1-OF-1 FLAGSHIP: Cannot be cloned or mass-produced!", c_red);
        return false;
    }
    var _sc_mp = max(get_scarcity_surcharge_mult("Tungsten"), get_scarcity_surcharge_mult("Flux"));
    var _eff_mp_cr = round(max(1, variable_struct_get(_bp, "cost_cr") ?? 65000) * _sc_mp);
    if (funds < _eff_mp_cr) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NEED " + string(_eff_mp_cr) + " Cr TO MASS-PRODUCE " + _bp.name + "!", c_red);
        return false;
    }
    var _mp_al_req = max(1, variable_struct_get(_bp, "alloy_req") ?? 3);
    var _bp_al_disp = variable_struct_exists(alloy_catalog, _bp.alloy_id) ? variable_struct_get(alloy_catalog, _bp.alloy_id).name : _bp.alloy_id;
    var _have_al = get_alloy(_bp.alloy_id);
    if (_have_al < _mp_al_req) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NEED " + string(_mp_al_req) + "x " + _bp_al_disp + "!", c_red);
        return false;
    }
    funds -= _eff_mp_cr;
    add_alloy(_bp.alloy_id, -_mp_al_req);

    var _copy_num = array_length(inventory.deployable_mechs) + 1;
    var _copy_name = _bp.name + " #" + string(_copy_num);
    var _b = _bp.bonuses;
    var _copy_lin = variable_struct_exists(_bp, "lineage_idx") ? _bp.lineage_idx : 0;
    var _copy_chid = variable_struct_exists(_bp, "chassis_id") ? _bp.chassis_id : "";
    var _copy_spr = (variable_struct_exists(_bp, "sprite_asset") && !is_undefined(_bp.sprite_asset) && _bp.sprite_asset != -1 && sprite_exists(_bp.sprite_asset)) ? _bp.sprite_asset : spr_ms_pmc_aegis_visor;
    _copy_spr = scr_resolve_sd_variant_sprite(_bp, _copy_spr);
    var _copy_pid = string(variable_struct_get(_bp, "paint_id") ?? "paint_alloy");
    var _copy_fp = (_copy_pid == "paint_factory") || (variable_struct_get(_bp, "use_factory_paint") == true);
    var _copy_gen = scr_get_sd_chassis_generation(_bp);
    var _copy_grade = apply_fab_quality_floor(_bp.grade);
    var _copy_is_x = (variable_struct_get(_bp, "is_apex_x") == true) || (_bp.alloy_id == "alloy_hephaestus_apex");
    if (_copy_is_x) _copy_grade = "X";
    var _copy_parts = variable_struct_get(_bp, "part_composition") ?? {};
    var _copy_vis = resolve_alloy_visual_spec(_bp.alloy_id, _copy_grade, _bp.primary_wpn_id, _bp.melee_wpn_id, _copy_parts);
    var _copy_acc_raw = variable_struct_get(_bp, "alloy_accent_idx");
    var _copy_ov_prim = ((variable_struct_get(_bp, "weapon_overlay_primary") ?? "") != "") ? _bp.weapon_overlay_primary : _copy_vis.weapon_overlay_primary;
    var _copy_ov_sec  = ((variable_struct_get(_bp, "weapon_overlay_secondary") ?? "") != "") ? _bp.weapon_overlay_secondary : _copy_vis.weapon_overlay_secondary;
    var _copy_mech = {
        id: "mech_mp_" + string(current_turn) + "_" + string(irandom(99999)),
        blueprint_id: _bp.id,
        built_turn: current_turn,
        callsign: _copy_name,
        name: _copy_name,
        class: _bp.weight_class,
        weight_class: _bp.weight_class,
        lineage_idx: _copy_lin,
        chassis_id: _copy_chid,
        chassis_gen: _copy_gen,
        sprite_asset: _copy_spr,
        alloy_id: _bp.alloy_id,
        alloy_color: variable_struct_get(_bp, "alloy_color") ?? _copy_vis.alloy_color,
        alloy_accent_idx: is_numeric(_copy_acc_raw) ? _copy_acc_raw : _copy_vis.alloy_accent_idx,
        tier_crest_idx: scr_resolve_quality_crest_index(_copy_grade),
        weapon_overlay_primary: _copy_ov_prim,
        weapon_overlay_secondary: _copy_ov_sec,
        is_player_custom: true,
        is_apex_x: _copy_is_x,
        paint_id: _copy_pid,
        use_factory_paint: _copy_fp,
        custom_paint_color: _copy_fp ? c_white : _bp.custom_paint_color,
        quality_grade: _copy_grade,
        is_masterwork: (_bp.is_masterwork || _copy_is_x),
        is_starter_frame: false,
        exclusive_faction_id: variable_struct_get(_bp, "exclusive_faction_id") ?? "",
        exclusivity_turns_left: variable_struct_get(_bp, "exclusivity_turns_left") ?? 0,
        is_custom_ace: false,
        assigned_pilot: "Unassigned",
        assigned_pilot_id: "",
        status: "READY",
        current_condition_pct: 1.0,
        armor_rating: _bp.armor_rating,
        power_output: _bp.net_power,
        speed: _bp.boost_speed,
        weight_tonnes: _bp.total_mass,
        combat_rating: _bp.combat_rating,
        weapons: [_bp.primary_wpn_id, _bp.melee_wpn_id],
        move_bonus: (variable_struct_get(_b, "move_bonus") ?? 0) + (_copy_is_x ? 1 : 0),
        sensor_acc_bonus: variable_struct_get(_b, "acc_bonus") ?? 0,
        reactor_ap_bonus: (variable_struct_get(_b, "ap_bonus") ?? 0) + (_copy_is_x ? 1 : 0),
        wpn_dmg_bonus: ((variable_struct_get(_b, "dmg_pct") ?? 0) / 100.0) + (_copy_is_x ? 0.25 : 0.0),
        part_composition: _copy_parts,
        combat_pedigree: { sorties_deployed: 0, sorties_survived: 0, confirmed_kills: 0, ace_kills: 0, damage_mitigated: 0, pedigree_rating: _copy_is_x ? "APEX-X" : "MASS-PROD", telemetry_bonus: 0.0 }
    };
    ensure_suit_visual_fields(_copy_mech, false);
    array_push(inventory.deployable_mechs, _copy_mech);
    if (array_length(selected_sortie_indices) < 4) array_push(selected_sortie_indices, array_length(inventory.deployable_mechs) - 1);
    sync_sortie_ids();

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("INSTANT BUILD [" + _bp.grade + "]: " + _copy_name + " commissioned into Hangar!", c_lime);
    }
    return true;
};

get_blueprint = function(_blueprint_id) {
    if (instance_exists(obj_BlueprintManager)) return obj_BlueprintManager.get_blueprint(_blueprint_id);
    return undefined;
};

// 10b. Combat-Proven Pedigree & Arms Dealer Paradox (docs/25)
accumulate_combat_pedigree = function(_mech_id, _kills, _aces, _dmg_taken, _survived) {
    for (var m = 0; m < array_length(inventory.deployable_mechs); m++) {
        var _mech = inventory.deployable_mechs[m];
        if (_mech.id == _mech_id) {
            if (!variable_struct_exists(_mech, "combat_pedigree") || !is_struct(_mech.combat_pedigree)) {
                _mech.combat_pedigree = {
                    sorties_deployed: 0,
                    sorties_survived: 0,
                    confirmed_kills: 0,
                    ace_kills: 0,
                    damage_mitigated: 0,
                    pedigree_rating: "UNTESTED",
                    telemetry_bonus: 0.0
                };
            }
            var _cp = _mech.combat_pedigree;
            _cp.sorties_deployed += 1;
            if (_survived) _cp.sorties_survived += 1;
            _cp.confirmed_kills += _kills;
            _cp.ace_kills += _aces;
            _cp.damage_mitigated += _dmg_taken;

            var _pts = (_cp.sorties_survived * 1.5) + (_cp.confirmed_kills * 0.5) + (_cp.ace_kills * 3.0) + floor(_cp.damage_mitigated / 1000.0);
            _cp.telemetry_bonus = min(25.0, _pts);

            if (_pts >= 23) _cp.pedigree_rating = "LEGENDARY_VETERAN";
            else if (_pts >= 16) _cp.pedigree_rating = "BATTLE_HARDENED";
            else if (_pts >= 8) _cp.pedigree_rating = "COMBAT_PROVEN";
            else if (_pts >= 1) _cp.pedigree_rating = "FIELD_EVALUATED";
            else _cp.pedigree_rating = "UNTESTED";

            show_debug_message("[CombatPedigree] Updated " + _mech.name + " (" + _mech_id + ") -> " + _cp.pedigree_rating + " (+" + string(_cp.telemetry_bonus) + " pts)");
            return _cp;
        }
    }
    return undefined;
};

blueprint_weakness_bonuses = {};
register_exported_blueprint_weakness = function(_bp_id, _mech_name) {
    variable_struct_set(blueprint_weakness_bonuses, _bp_id, {
        blueprint_id: _bp_id,
        name: _mech_name,
        crit_bonus_pct: 15,
        armor_pierce_pct: 20,
        registered_turn: current_turn
    });
    show_debug_message("[BlueprintWeakness] Arms Dealer Paradox: PMC pilots gain +15% Crit / +20% AP vs " + _mech_name + " (" + _bp_id + ")!");
};

show_debug_message("[obj_GameManager] Initialized with calendar day " + string(current_cycle_day) + ", funds: " + string(funds) + " Cr.");

// 11. Periodic Table of Materials & Solar Mining Network Integration (docs/06, 14)
periodic_table_materials = [];
periodic_table_dict = {};
crucible_smelting_matrix = {};

var _cand_pt = [
    "materials_periodic_table.json",
    "datafiles/materials_periodic_table.json",
    working_directory + "materials_periodic_table.json",
    working_directory + "datafiles/materials_periodic_table.json"
];
var _res_pt = "";
for (var p1 = 0; p1 < array_length(_cand_pt); p1++) {
    if (file_exists(_cand_pt[p1])) { _res_pt = _cand_pt[p1]; break; }
}
if (_res_pt != "") {
    try {
        var _buf_pt = buffer_load(_res_pt);
        var _json_pt = buffer_read(_buf_pt, buffer_string);
        buffer_delete(_buf_pt);
        var _pt_parsed = json_parse(_json_pt);
        if (variable_struct_exists(_pt_parsed, "materials")) {
            periodic_table_materials = _pt_parsed.materials;
            for (var m = 0; m < array_length(periodic_table_materials); m++) {
                var _mat = periodic_table_materials[m];
                variable_struct_set(periodic_table_dict, _mat.id, _mat);
                variable_struct_set(periodic_table_dict, _mat.symbol, _mat);
            }
            show_debug_message("[obj_GameManager] Loaded " + string(array_length(periodic_table_materials)) + " elements into Periodic Table Database.");
        }
        if (variable_struct_exists(_pt_parsed, "crucible_smelting_matrix") && is_struct(_pt_parsed.crucible_smelting_matrix)) {
            crucible_smelting_matrix = _pt_parsed.crucible_smelting_matrix;
        }
    } catch (_ex_pt) {
        show_debug_message("[obj_GameManager] Warning loading periodic table: " + string(_ex_pt));
    }
}

var _cand_sn = [
    "solar_mining_nodes.json",
    "datafiles/solar_mining_nodes.json",
    working_directory + "solar_mining_nodes.json",
    working_directory + "datafiles/solar_mining_nodes.json"
];
var _res_sn = "";
for (var p2 = 0; p2 < array_length(_cand_sn); p2++) {
    if (file_exists(_cand_sn[p2])) { _res_sn = _cand_sn[p2]; break; }
}
if (_res_sn != "") {
    try {
        var _buf_sn = buffer_load(_res_sn);
        var _json_sn = buffer_read(_buf_sn, buffer_string);
        buffer_delete(_buf_sn);
        var _sn_parsed = json_parse(_json_sn);
        if (variable_struct_exists(_sn_parsed, "mining_nodes")) {
            var _sn_arr = _sn_parsed.mining_nodes;
            for (var sn = 0; sn < array_length(_sn_arr); sn++) {
                var _snode = _sn_arr[sn];
                _snode.current_storage = {};
                _snode.assigned_mech_id = "Unassigned";
                _snode.assigned_mech_name = "";
                _snode.assigned_pilot_name = "Unassigned";
                _snode.extracted_today = false;
                _snode.escort_bonus_used = false;
                _snode.status = "UNCLAIMED";
                _snode.threat_level_pct = 25;
                _snode.node_hp = 100;
                _snode.node_max_hp = 100;
                _snode.fortification_tier = 0;
                _snode.garrison_cr = 80;
                _snode.disrupted_turns = 0;
                _snode.contested_turns = 0;

                var _res_keys = variable_struct_get_names(_snode.primary_resources);
                _snode.primary_yield = (array_length(_res_keys) > 0) ? _res_keys[0] : "mat_tungsten";
                _snode.secondary_yield = (array_length(_res_keys) > 1) ? _res_keys[1] : "none";
                _snode.yield_rate_primary = max(2, floor(_snode.base_daily_yield_kg / 1000.0));
                _snode.yield_rate_secondary = max(1, floor(_snode.base_daily_yield_kg / 2000.0));

                array_push(nodes, _snode);
            }
            show_debug_message("[obj_GameManager] Integrated " + string(array_length(_sn_arr)) + " Solar System mining nodes across 5 planetary spheres.");
        }
    } catch (_ex_sn) {
        show_debug_message("[obj_GameManager] Warning loading solar mining nodes: " + string(_ex_sn));
    }
}

get_material_data = function(_mat_id) {
    if (variable_struct_exists(periodic_table_dict, _mat_id)) {
        return (variable_struct_exists(periodic_table_dict, _mat_id) ? variable_struct_get(periodic_table_dict, _mat_id) : undefined);
    }
    return undefined;
};

get_all_materials = function() {
    return periodic_table_materials;
};

get_crucible_smelting_matrix = function() {
    return crucible_smelting_matrix;
};

// 12. Pre-War Flagship Navigation, 8-Division Upgrades & Master Protocols (Docs 23 & 24)
flagship_travel_to = function(_destination_sphere) {
    ensure_flagship_nav_fields();
    if (_destination_sphere == flagship.current_sphere) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ALREADY STATIONED IN " + string_upper(_destination_sphere) + "!", c_yellow);
        return false;
    }
    if (flagship.transit_turns_left > 0) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TRANSIT IN PROGRESS: " + string(flagship.transit_turns_left) + " turns left!", c_yellow);
        return false;
    }

    var _spheres = ["Earth Sphere", "Martian Sphere", "Asteroid Belt", "Jovian Outer Sphere", "Saturnian Outer Sphere", "Deep Solar Frontier"];
    var _i1 = 0;
    var _i2 = 2;
    for (var s = 0; s < array_length(_spheres); s++) {
        if (_spheres[s] == flagship.current_sphere) _i1 = s;
        if (_spheres[s] == _destination_sphere) _i2 = s;
    }
    var _dist = abs(_i1 - _i2);

    // Speed progression: T1=max 3 turns, T2=max 2 turns, T3=1 turn, T4=1 turn, T5 or Protocol C=0 turns (Instant Tachyon Fold Warp)
    var _prop_tier = flagship.upgrades.propulsion_tier;
    var _transit_turns = 1;
    if (_prop_tier == 1) {
        _transit_turns = max(1, min(3, _dist));
    } else if (_prop_tier == 2) {
        _transit_turns = max(1, min(2, _dist));
    } else if (_prop_tier == 3 || _prop_tier == 4) {
        _transit_turns = 1;
    } else if (_prop_tier >= 5 || flagship.specialization_protocol == "shadow_panopticon") {
        _transit_turns = 0;
    }

    if (_transit_turns == 0) {
        flagship.current_sphere = _destination_sphere;
        flagship.destination_sphere = "";
        flagship.transit_turns_left = 0;
        array_push(last_turn_events, "* TACHYON FOLD WARP: USN-X Hephaestus executed zero-turn transit to " + _destination_sphere + "!");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("TACHYON FOLD INSTANT ARRIVAL: " + string_upper(_destination_sphere) + "!", c_fuchsia);
        }
        return true;
    }

    flagship.destination_sphere = _destination_sphere;
    flagship.transit_turns_left = _transit_turns;
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("TRANSIT DRIVE ENGAGED: En route to " + _destination_sphere + " (" + string(flagship.transit_turns_left) + " turns)!", c_aqua);
    }
    return true;
};

flagship_set_specialization = function(_protocol) {
    var _t3_count = 0;
    var _tracks = ["fabrication_tier", "mining_tier", "defense_tier", "weapons_tier", "propulsion_tier", "pilot_suite_tier", "sigint_tier", "command_tier"];
    for (var t = 0; t < array_length(_tracks); t++) {
        if ((variable_struct_get(flagship.upgrades, _tracks[t]) ?? 1) >= 3) _t3_count++;
    }
    if (_t3_count < 4) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("LOCKED: Requires at least 4 Flagship Divisions at Tier 3+ (Current: " + string(_t3_count) + "/4)!", c_yellow);
        return false;
    }

    flagship.specialization_protocol = _protocol;
    var _proto_name = (_protocol == "forge_titan") ? "INDUSTRIAL FORGE TITAN" :
                      ((_protocol == "siege_fortress") ? "ORBITAL SIEGE FORTRESS" : "SHADOW PANOPTICON");

    if (_protocol == "siege_fortress") {
        flagship.hull_max_hp = 65000;
        flagship.hull_hp = min(flagship.hull_max_hp, flagship.hull_hp + 25000);
    }

    array_push(last_turn_events, "* FLAGSHIP DOCTRINE RATIFIED: USN-X Hephaestus initialized " + _proto_name + " protocol!");
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("FLAGSHIP PROTOCOL RATIFIED: " + _proto_name + "!", c_lime);
    }
    return true;
};

flagship_upgrade = function(_track) {
    var _cur_tier = variable_struct_get(flagship.upgrades, _track) ?? 1;
    if (_cur_tier >= 5) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("DIVISION AT MAXIMUM APEX ARCHEOTECH TIER (TIER 5)!", c_yellow);
        return false;
    }

    var _next_tier = _cur_tier + 1;
    var _cost_cr = 0;
    var _req_alloy = "";
    var _req_qty = 5;

    if (_track == "fabrication_tier") {
        if (_next_tier == 2) { _cost_cr = 250000; _req_alloy = "alloy_vanguard_comp"; }
        else if (_next_tier == 3) { _cost_cr = 600000; _req_alloy = "alloy_aerosteel_flux"; }
        else if (_next_tier == 4) { _cost_cr = 1500000; _req_alloy = "alloy_adamantine_carbide"; }
        else if (_next_tier == 5) { _cost_cr = 3500000; _req_alloy = "alloy_reactive_damascus"; }
    } else if (_track == "mining_tier") {
        if (_next_tier == 2) { _cost_cr = 200000; _req_alloy = "alloy_vanguard_comp"; }
        else if (_next_tier == 3) { _cost_cr = 500000; _req_alloy = "alloy_hyperion_matrix"; }
        else if (_next_tier == 4) { _cost_cr = 1200000; _req_alloy = "alloy_adamantine_carbide"; }
        else if (_next_tier == 5) { _cost_cr = 3000000; _req_alloy = "alloy_chobham_reactive"; }
    } else if (_track == "defense_tier") {
        if (_next_tier == 2) { _cost_cr = 180000; _req_alloy = "alloy_vanguard_comp"; }
        else if (_next_tier == 3) { _cost_cr = 450000; _req_alloy = "alloy_hyperion_matrix"; }
        else if (_next_tier == 4) { _cost_cr = 1100000; _req_alloy = "alloy_adamantine_carbide"; }
        else if (_next_tier == 5) { _cost_cr = 2800000; _req_alloy = "alloy_chobham_reactive"; }
    } else if (_track == "weapons_tier") {
        if (_next_tier == 2) { _cost_cr = 350000; _req_alloy = "alloy_vanguard_comp"; }
        else if (_next_tier == 3) { _cost_cr = 800000; _req_alloy = "alloy_aerosteel_flux"; }
        else if (_next_tier == 4) { _cost_cr = 2000000; _req_alloy = "alloy_adamantine_carbide"; }
        else if (_next_tier == 5) { _cost_cr = 4500000; _req_alloy = "alloy_reactive_damascus"; }
    } else if (_track == "propulsion_tier") {
        if (_next_tier == 2) { _cost_cr = 220000; _req_alloy = "alloy_vanguard_comp"; }
        else if (_next_tier == 3) { _cost_cr = 550000; _req_alloy = "alloy_aerosteel_flux"; }
        else if (_next_tier == 4) { _cost_cr = 1300000; _req_alloy = "alloy_adamantine_carbide"; }
        else if (_next_tier == 5) { _cost_cr = 3200000; _req_alloy = "alloy_reactive_damascus"; }
    } else if (_track == "pilot_suite_tier") {
        if (_next_tier == 2) { _cost_cr = 190000; _req_alloy = "alloy_vanguard_comp"; }
        else if (_next_tier == 3) { _cost_cr = 480000; _req_alloy = "alloy_hyperion_matrix"; }
        else if (_next_tier == 4) { _cost_cr = 1250000; _req_alloy = "alloy_adamantine_carbide"; }
        else if (_next_tier == 5) { _cost_cr = 2900000; _req_alloy = "alloy_chobham_reactive"; }
    } else if (_track == "sigint_tier") {
        if (_next_tier == 2) { _cost_cr = 210000; _req_alloy = "alloy_vanguard_comp"; }
        else if (_next_tier == 3) { _cost_cr = 520000; _req_alloy = "alloy_hyperion_matrix"; }
        else if (_next_tier == 4) { _cost_cr = 1400000; _req_alloy = "alloy_adamantine_carbide"; }
        else if (_next_tier == 5) { _cost_cr = 3400000; _req_alloy = "alloy_reactive_damascus"; }
    } else if (_track == "command_tier") {
        if (_next_tier == 2) { _cost_cr = 260000; _req_alloy = "alloy_vanguard_comp"; }
        else if (_next_tier == 3) { _cost_cr = 650000; _req_alloy = "alloy_aerosteel_flux"; }
        else if (_next_tier == 4) { _cost_cr = 1600000; _req_alloy = "alloy_adamantine_carbide"; }
        else if (_next_tier == 5) { _cost_cr = 4000000; _req_alloy = "alloy_reactive_damascus"; }
    }

    if (funds < _cost_cr) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: Requires " + string(_cost_cr) + " Cr!", c_red);
        return false;
    }
    if (_req_alloy != "" && get_alloy(_req_alloy) < _req_qty) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT ALLOY: Requires " + string(_req_qty) + "x " + _req_alloy + "!", c_red);
        return false;
    }

    funds -= _cost_cr;
    if (_req_alloy != "") spend_alloy(_req_alloy, _req_qty);

    variable_struct_set(flagship.upgrades, _track, _next_tier);

    if (_track == "defense_tier") {
        var _hulls = [8500, 12000, 18000, 26000, 40000];
        flagship.hull_max_hp = _hulls[_next_tier - 1];
        flagship.hull_hp = flagship.hull_max_hp;
    }
    if (_track == "weapons_tier" && _next_tier >= 2) {
        flagship.orbital_strike_available = true;
    }

    var _track_name = (_track == "fabrication_tier") ? "Fabrication Core" :
                      ((_track == "mining_tier") ? "Mining Sills & Refinery" :
                      ((_track == "defense_tier") ? "Hull Defenses & CIWS" :
                      ((_track == "weapons_tier") ? "Spinal Artillery & Strikes" :
                      ((_track == "propulsion_tier") ? "Tachyon FTL Propulsion" :
                      ((_track == "pilot_suite_tier") ? "Neural Holodecks & Med-Bay" :
                      ((_track == "sigint_tier") ? "SIGINT & EW Panopticon" : "Strategic Bridge & CIC"))))));

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("DREADNOUGHT UPGRADE RATIFIED! " + _track_name + " upgraded to Tier " + string(_next_tier) + "!", c_lime);
    }
    return true;
};

launch_corporate_sabotage = function(_corp_id) {
    if (!variable_struct_exists(rival_corporations, _corp_id)) return false;
    var _corp = variable_struct_get(rival_corporations, _corp_id);
    if (_corp.is_acquired || (variable_struct_get(_corp, "is_destroyed") ?? false)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("SABOTAGE ABORTED: Corporation already eliminated!", c_yellow);
        scr_audio_play_ui("cancel");
        return false;
    }
    var _cost = 50000;

    if (funds < _cost) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: Black-ops sabotage costs " + string(_cost) + " Cr!", c_red);
        scr_audio_play_ui("cancel");
        return false;
    }

    funds -= _cost;
    _corp.hostility_pct = min(100, _corp.hostility_pct + 15);
    var _shift = transfer_market_share(_corp_id, "player", min(_corp.market_share_pct, 4));
    reconcile_market_share_pool();
    if (variable_struct_exists(_corp, "market_edge_vs") && is_struct(_corp.market_edge_vs) && variable_struct_exists(_corp.market_edge_vs, "player")) {
        variable_struct_remove(_corp.market_edge_vs, "player");
    }
    _corp.hq_defense_rating = max(15, (variable_struct_get(_corp, "hq_defense_rating") ?? 70) - 8);
    _corp.scandal_turns = max(variable_struct_get(_corp, "scandal_turns") ?? 0, 2);
    calculate_rival_share_price(_corp_id);
    scr_audio_play_ui("confirm");

    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("CORPORATE SABOTAGE SUCCESS: Siphoned " + string(_shift) + "% market share from " + _corp.ticker + " (-50,000 Cr)!", c_orange);
    }
    return true;
};

snapshot_market_share_prev = function() {
    if (variable_instance_exists(id, "last_share_snapshot_turn") && last_share_snapshot_turn == current_turn) return;
    last_share_snapshot_turn = current_turn;
    pmc_prev_market_share_pct = pmc_market_share_pct;
    var _scids = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
    for (var _sci = 0; _sci < 4; _sci++) {
        var _scid = _scids[_sci];
        if (variable_struct_exists(rival_corporations, _scid)) {
            var _src = variable_struct_get(rival_corporations, _scid);
            if (is_struct(_src)) _src.prev_market_share_pct = _src.market_share_pct;
        }
    }
};

evaluate_flagship_turn = function() {
    snapshot_market_share_prev();
    // 1. Orbital Transit countdown
    if (flagship.transit_turns_left > 0) {
        flagship.transit_turns_left -= 1;
        if (flagship.transit_turns_left <= 0) {
            flagship.current_sphere = flagship.destination_sphere;
            flagship.destination_sphere = "";
            array_push(last_turn_events, "* DREADNOUGHT ARRIVAL: USN-X Hephaestus established high orbit over " + flagship.current_sphere + " (Mining yield & fire support online).");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("FLAGSHIP ARRIVED IN " + string_upper(flagship.current_sphere) + "!", c_aqua);
            }
        }
    }

    // 2. Orbital Strike Weapon Cooldown
    if (flagship.upgrades.weapons_tier >= 2) {
        if (flagship.orbital_strike_cooldown > 0) {
            flagship.orbital_strike_cooldown -= 1;
            if (flagship.orbital_strike_cooldown <= 0) {
                flagship.orbital_strike_available = true;
            }
        }
    }

    // 3. Mining Tier 5: Autonomous Planetary Siphon Harvester Array (+15kg raw materials/turn)
    if (flagship.upgrades.mining_tier >= 5) {
        add_raw_material("mat_tungsten", 6);
        add_raw_material("mat_silica_carb", 5);
        add_raw_material("mat_tritium", 2);
        add_raw_material("mat_syn_flux", 2);
        array_push(last_turn_events, "* HARVEST ARRAY: USN-X Hephaestus siphon drones gathered +15kg raw minerals into fleet cargo.");
    }

    // 4. Pilot Suite Tier 3-5: Neural Holodeck Passive Training & Trauma Healing
    if (flagship.upgrades.pilot_suite_tier >= 3 && variable_struct_exists(facilities, "roster_pilots")) {
        for (var p = 0; p < array_length(facilities.roster_pilots); p++) {
            var _plt = facilities.roster_pilots[p];
            if (is_struct(_plt)) {
                if (variable_struct_exists(_plt, "stat_combat")) _plt.stat_combat = min(99, _plt.stat_combat + 1);
                if (flagship.upgrades.pilot_suite_tier >= 5) {
                    if (variable_struct_exists(_plt, "trauma_state")) _plt.trauma_state = "focused_master";
                    if (variable_struct_exists(_plt, "morale")) _plt.morale = 100;
                }
            }
        }
    }

    // 5. SIGINT Tier 5 / Shadow Panopticon: Intercept & Siphon Market Share (skip eliminated corps)
    var _siphon_freq = (flagship.specialization_protocol == "shadow_panopticon") ? 4 : 5;
    if ((flagship.upgrades.sigint_tier >= 5 || flagship.specialization_protocol == "shadow_panopticon") && (current_turn % _siphon_freq == 0)) {
        var _cids_s = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
        var _highest_corp = undefined;
        for (var _si = 0; _si < 4; _si++) {
            var _sc_id = _cids_s[_si];
            if (!variable_struct_exists(rival_corporations, _sc_id)) continue;
            var _sc_rc = variable_struct_get(rival_corporations, _sc_id);
            if (_sc_rc.is_acquired || (variable_struct_get(_sc_rc, "is_destroyed") ?? false)) continue;
            if (is_undefined(_highest_corp) || _sc_rc.market_share_pct > _highest_corp.market_share_pct) {
                _highest_corp = _sc_rc;
            }
        }
        if (!is_undefined(_highest_corp)) {
            var _sip_pct = (flagship.specialization_protocol == "shadow_panopticon") ? 2 : 1;
            var _moved = transfer_market_share(_highest_corp.id, "player", _sip_pct);
            if (_moved > 0) {
                array_push(last_turn_events, "* SIGINT EXPLOIT: Panopticon array siphoned +" + string(_moved) + "% market share from " + _highest_corp.ticker + ".");
            }
        }
    }

    // 6. Dynamic Rival Corporate Market Evolution (zero-sum, skip eliminated corps)
    if (instance_exists(obj_FactionManager)) {
        var _fm = obj_FactionManager;
        var _fac_corps = [
            { fid: "faction_a", cid: "corp_vhi", floor_sh: 15 },
            { fid: "faction_b", cid: "corp_aod", floor_sh: 15 },
            { fid: "faction_c", cid: "corp_rust", floor_sh: 10 },
            { fid: "faction_d", cid: "corp_hats", floor_sh: 10 }
        ];
        for (var _fci = 0; _fci < 4; _fci++) {
            var _fc = _fac_corps[_fci];
            if (variable_struct_exists(_fm.mass_production_contracts, _fc.fid) && variable_struct_exists(rival_corporations, _fc.cid)) {
                var _mp_c = variable_struct_get(_fm.mass_production_contracts, _fc.fid);
                var _rc_c = variable_struct_get(rival_corporations, _fc.cid);
                if (is_struct(_mp_c) && _mp_c.replaced && !(_rc_c.is_acquired || (variable_struct_get(_rc_c, "is_destroyed") ?? false)) && _rc_c.market_share_pct > _fc.floor_sh) {
                    transfer_market_share(_fc.cid, "player", 1);
                    _rc_c.hostility_pct = min(100, _rc_c.hostility_pct + 1);
                }
            }
        }
    }
};

// =============================================================================
// 12b. Competitor AI Antagonist System (A-029..A-033, docs/75)
// =============================================================================
classify_node_resource_group = function(_node) {
    if (!is_struct(_node)) return "Tungsten";
    var _nid = variable_struct_get(_node, "id") ?? "";
    if (_nid == "node_asteroid_c14" || _nid == "node_earth_baikal" || _nid == "node_earth_marianas" ||
        _nid == "node_ast_vesta" || _nid == "node_ast_psyche" || _nid == "node_jov_callisto_foundry" ||
        _nid == "node_mars_olympus") {
        return "Tungsten";
    }
    if (_nid == "node_gas_giant" || _nid == "node_luna_shackleton" || _nid == "node_jov_europa_vent" ||
        _nid == "node_sat_rings_ice") {
        return "Tritium";
    }
    if (_nid == "node_moon_io4" || _nid == "node_mars_marineris" || _nid == "node_phobos_depot" ||
        _nid == "node_sat_titan_kraken") {
        return "Silica";
    }
    if (_nid == "node_shipyard_omega" || _nid == "node_luna_oceanus" || _nid == "node_ast_ceres" ||
        _nid == "node_jov_io_caldera" || _nid == "node_kuiper_sedna") {
        return "Flux";
    }
    var _py = variable_struct_get(_node, "primary_yield") ?? "mat_tungsten";
    if (_py == "mat_tritium" || _py == "mat_002_he" || _py == "mat_001_h") return "Tritium";
    if (_py == "mat_silica_carb" || _py == "mat_014_si" || _py == "mat_006_c" || _py == "mat_029_cu") return "Silica";
    if (_py == "mat_syn_flux" || _py == "mat_039_y" || _py == "mat_060_nd" || _py == "mat_072_hf" || _py == "mat_011_na" || _py == "mat_114_fl") return "Flux";
    return "Tungsten";
};

recompute_resource_scarcity = function() {
    var _groups = ["Tungsten", "Tritium", "Silica", "Flux"];
    var _m_tier = (variable_struct_exists(flagship, "upgrades") && is_struct(flagship.upgrades)) ? (variable_struct_get(flagship.upgrades, "mining_tier") ?? 1) : 1;
    var _res = { Tungsten: 0.0, Tritium: 0.0, Silica: 0.0, Flux: 0.0 };

    for (var _gi = 0; _gi < 4; _gi++) {
        var _g = _groups[_gi];
        var _active_cnt = 0;
        var _rival_cnt = 0;
        var _player_cnt = 0;
        if (is_array(nodes)) {
            for (var _ni = 0; _ni < array_length(nodes); _ni++) {
                var _nd = nodes[_ni];
                if (!is_struct(_nd)) continue;
                var _rg = variable_struct_get(_nd, "resource_group") ?? classify_node_resource_group(_nd);
                if (_rg != _g) continue;
                var _st = variable_struct_get(_nd, "status") ?? "UNCLAIMED";
                var _oid = variable_struct_get(_nd, "owner_id") ?? "unclaimed";
                if (_st != "DESTROYED") _active_cnt++;
                if (_st == "CORP_CONTROLLED") _rival_cnt++;
                if (_oid == "player" && _st == "ACTIVE_MINING") _player_cnt++;
            }
        }
        var _ratio = _rival_cnt / max(1, _active_cnt);
        var _sur = 0.0;
        if (_player_cnt == 0 && _ratio >= 0.60 && _m_tier < 3) {
            _sur = clamp(0.20 + 0.35 * (_ratio - 0.60), 0.20, 0.35);
        }
        variable_struct_set(_res, _g, _sur);
    }
    resource_scarcity_surcharges = _res;
    return _res;
};

ensure_rival_tycoon_state = function() {
    if (!variable_instance_exists(id, "player_stolen_blueprints") || !is_array(player_stolen_blueprints)) player_stolen_blueprints = [];
    if (!variable_instance_exists(id, "player_leaked_alloys") || !is_array(player_leaked_alloys)) player_leaked_alloys = [];
    if (!variable_instance_exists(id, "player_royalty_setback_turns") || !is_numeric(player_royalty_setback_turns)) player_royalty_setback_turns = 0;
    if (!variable_instance_exists(id, "player_rd_freeze_turns") || !is_numeric(player_rd_freeze_turns)) player_rd_freeze_turns = 0;
    if (!variable_instance_exists(id, "player_market_edge_vs") || !is_struct(player_market_edge_vs)) player_market_edge_vs = {};
    if (!variable_instance_exists(id, "player_contract_undercut_turns") || !is_numeric(player_contract_undercut_turns)) player_contract_undercut_turns = 0;
    if (!variable_instance_exists(id, "resource_scarcity_surcharges") || !is_struct(resource_scarcity_surcharges)) resource_scarcity_surcharges = { Tungsten: 0.0, Tritium: 0.0, Silica: 0.0, Flux: 0.0 };
    if (!variable_instance_exists(id, "pending_corp_intel_feed") || !is_array(pending_corp_intel_feed)) pending_corp_intel_feed = [];
    if (!variable_instance_exists(id, "sol_monopoly_achieved")) sol_monopoly_achieved = false;
    if (!variable_instance_exists(id, "pmc_prev_market_share_pct") || !is_numeric(pmc_prev_market_share_pct)) pmc_prev_market_share_pct = pmc_market_share_pct;
    if (!variable_instance_exists(id, "last_share_snapshot_turn") || !is_numeric(last_share_snapshot_turn)) last_share_snapshot_turn = -1;

    var _defs = [
        { cid: "corp_vhi", fac: "faction_a", cash: 420000, hp: 1400, def: 82, sec: 2, bp: ["bp_vhi_ironclad_mk1", "bp_vhi_paladin_mk2"], al: ["alloy_vhi_tungsten_glacis", "alloy_vhi_chobham_slab"], seed_node: "node_earth_baikal" },
        { cid: "corp_aod", fac: "faction_b", cash: 380000, hp: 1200, def: 76, sec: 3, bp: ["bp_aod_aether_mk1", "bp_aod_valkyr_beam"], al: ["alloy_aod_aerosteel_vernier", "alloy_aod_lunar_aerogel"], seed_node: "node_luna_shackleton" },
        { cid: "corp_rust", fac: "faction_c", cash: 220000, hp: 1000, def: 64, sec: 1, bp: ["bp_rust_hyena_mk1", "bp_rust_shredder_mk2"], al: ["alloy_rust_slag_composite", "alloy_rust_carbide_plate"], seed_node: "node_mars_marineris" },
        { cid: "corp_hats", fac: "faction_d", cash: 350000, hp: 1250, def: 78, sec: 4, bp: ["bp_hats_muramasa_mk1", "bp_hats_synapse_mk2"], al: ["alloy_hats_hyperion_matrix", "alloy_hats_tachyon_superalloy"], seed_node: "node_jov_callisto_foundry" }
    ];

    for (var _di = 0; _di < 4; _di++) {
        var _df = _defs[_di];
        if (!variable_struct_exists(rival_corporations, _df.cid)) continue;
        var _rc = variable_struct_get(rival_corporations, _df.cid);
        if (!variable_struct_exists(_rc, "aligned_faction_id")) _rc.aligned_faction_id = _df.fac;
        if (!variable_struct_exists(_rc, "prev_market_share_pct")) _rc.prev_market_share_pct = _rc.market_share_pct;
        if (!variable_struct_exists(_rc, "cash_cr")) _rc.cash_cr = _df.cash;
        if (!variable_struct_exists(_rc, "mineral_stock") || !is_struct(_rc.mineral_stock)) _rc.mineral_stock = { tungsten: 10, tritium: 6, silica: 12, flux: 4 };
        if (!variable_struct_exists(_rc, "controlled_node_ids") || !is_array(_rc.controlled_node_ids)) _rc.controlled_node_ids = [];
        if (!variable_struct_exists(_rc, "starting_node_count")) _rc.starting_node_count = 1;
        if (!variable_struct_exists(_rc, "destroyed_nodes_count")) _rc.destroyed_nodes_count = 0;
        if (!variable_struct_exists(_rc, "hq_max_hp")) _rc.hq_max_hp = _df.hp;
        if (!variable_struct_exists(_rc, "hq_hp")) _rc.hq_hp = _df.hp;
        if (!variable_struct_exists(_rc, "hq_defense_rating")) _rc.hq_defense_rating = _df.def;
        if (!variable_struct_exists(_rc, "corp_security_tier")) _rc.corp_security_tier = _df.sec;
        if (!variable_struct_exists(_rc, "is_destroyed")) _rc.is_destroyed = false;
        if (!variable_struct_exists(_rc, "is_eliminated")) _rc.is_eliminated = (_rc.is_acquired || _rc.is_destroyed);
        _rc.is_eliminated = (_rc.is_acquired || _rc.is_destroyed);
        if (!variable_struct_exists(_rc, "elimination_path")) _rc.elimination_path = _rc.is_acquired ? "ECONOMIC_TAKEOVER" : (_rc.is_destroyed ? "MILITARY_DESTRUCTION" : "");
        if (!variable_struct_exists(_rc, "last_stance")) _rc.last_stance = "";
        if (!variable_struct_exists(_rc, "stance_history") || !is_array(_rc.stance_history)) _rc.stance_history = [];
        if (!variable_struct_exists(_rc, "last_rollout_era")) _rc.last_rollout_era = 0;
        if (!variable_struct_exists(_rc, "rollout_momentum_turns")) _rc.rollout_momentum_turns = 0;
        if (!variable_struct_exists(_rc, "undercut_active_turns")) _rc.undercut_active_turns = 0;
        if (!variable_struct_exists(_rc, "undercut_target_id")) _rc.undercut_target_id = "";
        if (!variable_struct_exists(_rc, "scandal_turns")) _rc.scandal_turns = 0;
        if (!variable_struct_exists(_rc, "royalty_setback_turns")) _rc.royalty_setback_turns = 0;
        if (!variable_struct_exists(_rc, "rd_freeze_turns")) _rc.rd_freeze_turns = 0;
        if (!variable_struct_exists(_rc, "stolen_blueprints") || !is_array(_rc.stolen_blueprints)) _rc.stolen_blueprints = [];
        if (!variable_struct_exists(_rc, "leaked_alloys") || !is_array(_rc.leaked_alloys)) _rc.leaked_alloys = [];
        if (!variable_struct_exists(_rc, "owned_blueprints") || !is_array(_rc.owned_blueprints)) _rc.owned_blueprints = _df.bp;
        if (!variable_struct_exists(_rc, "owned_alloys") || !is_array(_rc.owned_alloys)) _rc.owned_alloys = _df.al;
        if (!variable_struct_exists(_rc, "market_edge_vs") || !is_struct(_rc.market_edge_vs)) _rc.market_edge_vs = {};
        if (!variable_struct_exists(_rc, "hostility_matrix") || !is_struct(_rc.hostility_matrix)) {
            _rc.hostility_matrix = { player: _rc.hostility_pct, corp_vhi: 20, corp_aod: 20, corp_rust: 25, corp_hats: 20 };
        }
        if (variable_struct_exists(competitor_catalog, _df.cid)) {
            var _cat_s = variable_struct_get(competitor_catalog, _df.cid);
            if (is_struct(_cat_s)) _cat_s.is_eliminated = _rc.is_eliminated;
        }
    }

    // Ensure 20-node extended fields & Turn-1 corp node seeding ONLY if owner_id is not yet set
    if (is_array(nodes)) {
        for (var _ni = 0; _ni < array_length(nodes); _ni++) {
            var _n = nodes[_ni];
            if (!is_struct(_n)) continue;
            if (!variable_struct_exists(_n, "resource_group")) _n.resource_group = classify_node_resource_group(_n);
            if (!variable_struct_exists(_n, "node_max_hp")) _n.node_max_hp = ((_n.id == "node_asteroid_c14") ? 140 : 100);
            if (!variable_struct_exists(_n, "node_hp")) _n.node_hp = _n.node_max_hp;
            if (!variable_struct_exists(_n, "fortification_tier")) _n.fortification_tier = ((_n.id == "node_asteroid_c14") ? 1 : 0);
            if (!variable_struct_exists(_n, "garrison_cr")) _n.garrison_cr = ((_n.id == "node_asteroid_c14") ? 95 : 80);
            if (!variable_struct_exists(_n, "disrupted_turns")) _n.disrupted_turns = 0;
            if (!variable_struct_exists(_n, "contested_turns")) _n.contested_turns = 0;
            if (!variable_struct_exists(_n, "assigned_mech_name")) _n.assigned_mech_name = "";
            if (!variable_struct_exists(_n, "extracted_today")) _n.extracted_today = false;
            if (!variable_struct_exists(_n, "escort_bonus_used")) _n.escort_bonus_used = false;

            if (!variable_struct_exists(_n, "owner_id")) {
                if (_n.id == "node_asteroid_c14" || _n.status == "ACTIVE_MINING") {
                    _n.owner_id = "player";
                } else {
                    var _seeded_cid = "";
                    for (var _si = 0; _si < 4; _si++) {
                        if (_n.id == _defs[_si].seed_node) {
                            var _sc_obj = variable_struct_get(rival_corporations, _defs[_si].cid);
                            if (is_struct(_sc_obj) && !_sc_obj.is_eliminated) _seeded_cid = _defs[_si].cid;
                            break;
                        }
                    }
                    if (_seeded_cid != "") {
                        _n.owner_id = _seeded_cid;
                        _n.status = "CORP_CONTROLLED";
                        _n.node_max_hp = 140;
                        _n.node_hp = 140;
                        _n.garrison_cr = 100;
                        _n.fortification_tier = 1;
                    } else {
                        _n.owner_id = "unclaimed";
                    }
                }
            }
            if ((variable_struct_get(_n, "status") ?? "UNCLAIMED") == "UNCLAIMED") {
                seed_node_surface_deposit(_n);
            }
        }
    }

    // Sync controlled_node_ids from nodes[]
    for (var _ci = 0; _ci < 4; _ci++) {
        var _cid_s = _defs[_ci].cid;
        if (!variable_struct_exists(rival_corporations, _cid_s)) continue;
        var _rc_s = variable_struct_get(rival_corporations, _cid_s);
        _rc_s.controlled_node_ids = [];
        if (is_array(nodes)) {
            for (var _nj = 0; _nj < array_length(nodes); _nj++) {
                var _nj_d = nodes[_nj];
                if (is_struct(_nj_d) && (variable_struct_get(_nj_d, "owner_id") ?? "") == _cid_s && (variable_struct_get(_nj_d, "status") ?? "") == "CORP_CONTROLLED") {
                    array_push(_rc_s.controlled_node_ids, _nj_d.id);
                }
            }
        }
        _rc_s.starting_node_count = max(1, max(variable_struct_get(_rc_s, "starting_node_count") ?? 1, array_length(_rc_s.controlled_node_ids)));
    }

    reconcile_market_share_pool();
    recompute_resource_scarcity();
};

assault_mining_node = function(_node_idx, _destroy_mode = false) {
    if (_node_idx < 0 || _node_idx >= array_length(nodes)) return false;
    var _node = nodes[_node_idx];
    if (!is_struct(_node)) return false;
    if (_node.status != "CORP_CONTROLLED") {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NODE NOT HELD BY RIVAL CORP!", c_yellow);
        return false;
    }
    var _cid = variable_struct_get(_node, "owner_id") ?? "";
    var _rc = (_cid != "" && variable_struct_exists(rival_corporations, _cid)) ? variable_struct_get(rival_corporations, _cid) : undefined;

    var _ready_cr = 0;
    var _counted = 0;
    if (variable_struct_exists(inventory, "deployable_mechs") && is_array(inventory.deployable_mechs)) {
        for (var _mi = 0; _mi < array_length(inventory.deployable_mechs) && _counted < 4; _mi++) {
            var _dm = inventory.deployable_mechs[_mi];
            if (is_struct(_dm) && ((variable_struct_get(_dm, "status") ?? "READY") == "READY")) {
                _ready_cr += (variable_struct_get(_dm, "combat_rating") ?? 250);
                _counted++;
            }
        }
    }
    if (_counted == 0) _ready_cr = 180;
    var _cmd_t = (variable_struct_exists(flagship, "upgrades") && is_struct(flagship.upgrades)) ? (variable_struct_get(flagship.upgrades, "command_tier") ?? 1) : 1;
    var _atk_pwr = max(120, floor(_ready_cr * 0.45)) + (_cmd_t * 35);
    var _def_pwr = (variable_struct_get(_node, "garrison_cr") ?? 80) + ((variable_struct_get(_node, "fortification_tier") ?? 0) * 35);

    if (_destroy_mode) {
        var _dmg = max(55, floor(55 + _ready_cr * 0.12));
        _node.node_hp = max(0, (variable_struct_get(_node, "node_hp") ?? 100) - _dmg);
        if (is_struct(_rc)) _rc.hostility_pct = min(100, _rc.hostility_pct + 15);

        if (_node.node_hp <= 0) {
            _node.status = "DESTROYED";
            _node.owner_id = "unclaimed";
            _node.node_hp = 0;
            if (is_struct(_rc)) {
                var _c_arr = variable_struct_get(_rc, "controlled_node_ids");
                if (is_array(_c_arr)) {
                    for (var _ci = array_length(_c_arr) - 1; _ci >= 0; _ci--) {
                        if (_c_arr[_ci] == _node.id) array_delete(_c_arr, _ci, 1);
                    }
                }
                _rc.destroyed_nodes_count = (variable_struct_get(_rc, "destroyed_nodes_count") ?? 0) + 1;
                var _sh_gain = transfer_market_share(_cid, "player", min(_rc.market_share_pct, 2));
                _rc.hq_defense_rating = max(15, (variable_struct_get(_rc, "hq_defense_rating") ?? 70) - 15);
                calculate_rival_share_price(_cid);
                push_corp_intel_alert("! NODE DESTROYED: PMC strike shattered " + _rc.ticker + "'s " + _node.name + " (+" + string(_sh_gain) + "% share, HQ Def -15)!");
            }
            reconcile_market_share_pool();
            recompute_resource_scarcity();
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NODE DESTROYED: " + _node.name + " extraction offline!", c_orange);
            return true;
        } else {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("STRIKE HIT: " + _node.name + " HP -> " + string(_node.node_hp) + "/" + string(_node.node_max_hp), c_yellow);
            return true;
        }
    } else {
        if (_atk_pwr >= _def_pwr * 1.15 || (variable_struct_get(_node, "node_hp") ?? 100) <= 40) {
            _node.owner_id = "player";
            _node.status = "ACTIVE_MINING";
            _node.assigned_mech_id = "Unassigned";
            _node.assigned_mech_name = "";
            _node.assigned_pilot_name = "Unassigned";
            _node.extracted_today = false;
            _node.escort_bonus_used = false;
            _node.node_hp = max(60, _node.node_hp);
            _node.garrison_cr = 85;
            if (is_struct(_rc)) {
                var _c_arr2 = variable_struct_get(_rc, "controlled_node_ids");
                if (is_array(_c_arr2)) {
                    for (var _cj = array_length(_c_arr2) - 1; _cj >= 0; _cj--) {
                        if (_c_arr2[_cj] == _node.id) array_delete(_c_arr2, _cj, 1);
                    }
                }
                _rc.hostility_pct = min(100, _rc.hostility_pct + 18);
                _rc.hq_defense_rating = max(15, (variable_struct_get(_rc, "hq_defense_rating") ?? 70) - 10);
                calculate_rival_share_price(_cid);
                push_corp_intel_alert("* NODE CAPTURED: Iron Ridge seized " + _node.name + " from " + _rc.ticker + "!");
            }
            recompute_resource_scarcity();
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NODE CAPTURED: " + _node.name + " ready for deployment!", c_lime);
            return true;
        } else if (_atk_pwr >= _def_pwr * 0.85) {
            _node.node_hp = max(0, (variable_struct_get(_node, "node_hp") ?? 100) - 35);
            if (_node.node_hp <= 0) {
                return assault_mining_node(_node_idx, true);
            }
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("GARRISON CLASH: " + _node.name + " weakened to " + string(_node.node_hp) + " HP!", c_yellow);
            return true;
        } else {
            if (funds >= 5000) funds -= 5000;
            if (is_struct(_rc)) _rc.hostility_pct = min(100, _rc.hostility_pct + 10);
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ASSAULT REPELLED: Need higher Fleet CR (Atk " + string(_atk_pwr) + " vs Def " + string(_def_pwr) + ")!", c_red);
            return false;
        }
    }
};

resolve_corporate_espionage = function(_atk_id, _vic_id, _target_kind = "AUTO") {
    if (_atk_id == _vic_id) return false;
    var _atk_is_player = (_atk_id == "player");
    var _vic_is_player = (_vic_id == "player");
    var _atk_rc = (!_atk_is_player && variable_struct_exists(rival_corporations, _atk_id)) ? variable_struct_get(rival_corporations, _atk_id) : undefined;
    var _vic_rc = (!_vic_is_player && variable_struct_exists(rival_corporations, _vic_id)) ? variable_struct_get(rival_corporations, _vic_id) : undefined;
    if (!_atk_is_player && (is_undefined(_atk_rc) || _atk_rc.is_acquired || (variable_struct_get(_atk_rc, "is_destroyed") ?? false))) return false;
    if (!_vic_is_player && (is_undefined(_vic_rc) || _vic_rc.is_acquired || (variable_struct_get(_vic_rc, "is_destroyed") ?? false))) return false;

    var _sig_t = (variable_struct_exists(flagship, "upgrades") && is_struct(flagship.upgrades)) ? (variable_struct_get(flagship.upgrades, "sigint_tier") ?? 1) : 1;
    var _is_pano = (variable_struct_get(flagship, "specialization_protocol") ?? "") == "shadow_panopticon";

    var _atk_mod = _atk_is_player
        ? ((_sig_t * 8) + (_is_pano ? 12 : 0))
        : (((variable_struct_get(_atk_rc, "corp_security_tier") ?? 2) * 4) + ((_atk_id == "corp_hats") ? 8 : 0));
    var _def_mod = _vic_is_player
        ? ((_sig_t * 10) + (_is_pano ? 15 : 0))
        : ((variable_struct_get(_vic_rc, "corp_security_tier") ?? 2) * 8);

    var _prob = clamp(0.52 + (_atk_mod - _def_mod) / 100.0, 0.15, 0.88);
    var _roll = random(1.0);

    var _kind = string_upper(string(_target_kind));
    if (_kind != "BLUEPRINT" && _kind != "ALLOY") {
        _kind = (irandom(1) == 0) ? "BLUEPRINT" : "ALLOY";
    }

    var _atk_name = _atk_is_player ? "Iron Ridge PMC" : _atk_rc.name;
    var _vic_name = _vic_is_player ? "Iron Ridge PMC" : _vic_rc.name;
    var _dir_key = _atk_is_player ? "player_to_rival" : (_vic_is_player ? "rival_to_player" : "rival_to_rival");
    var _corp_for_lore = _atk_is_player ? _vic_id : _atk_id;

    if (_roll < _prob) {
        var _asset_name = "";
        var _asset_id = "";
        if (_kind == "BLUEPRINT") {
            if (_vic_is_player) {
                if (is_array(certified_blueprints) && array_length(certified_blueprints) > 0) {
                    _asset_id = string(variable_struct_get(certified_blueprints[0], "id") ?? "bp_pmc_proto") + "_LEAK";
                    _asset_name = string(variable_struct_get(certified_blueprints[0], "name") ?? "Hephaestus Prototype");
                } else {
                    _asset_id = "bp_ms_aegis_visor_LEAK";
                    _asset_name = "Aegis Visor Frame";
                }
            } else {
                var _vic_cat = variable_struct_exists(competitor_catalog, _vic_id) ? variable_struct_get(competitor_catalog, _vic_id) : undefined;
                if (is_struct(_vic_cat) && !is_undefined(_vic_cat.active_line_chassis)) {
                    _asset_id = string(_vic_cat.active_line_chassis.id) + "_LEAK";
                    _asset_name = string(_vic_cat.active_line_chassis.name);
                } else {
                    _asset_id = string(_vic_id) + "_chassis_LEAK";
                    _asset_name = string(_vic_rc.flagship_chassis);
                }
            }

            var _bp_leak = { blueprint_id: _asset_id, name: _asset_name, source_corp_id: _vic_id, turn_acquired: current_turn };
            if (_atk_is_player) {
                array_push(player_stolen_blueprints, _bp_leak);
                rd_points += 120;
            } else {
                array_push(_atk_rc.stolen_blueprints, _bp_leak);
                if (variable_struct_exists(reverse_engineering_progress, _atk_id)) {
                    variable_struct_set(reverse_engineering_progress, _atk_id, min(100.0, variable_struct_get(reverse_engineering_progress, _atk_id) + 14.0));
                }
            }
        } else {
            var _al_trait = "KINETIC_RICOCHET";
            if (_vic_is_player) {
                _asset_id = "alloy_vanguard_comp_LEAK";
                _asset_name = "Vanguard Composite";
                if (instance_exists(obj_BlueprintManager) && variable_instance_exists(obj_BlueprintManager, "discovered_alloy_codex") && is_array(obj_BlueprintManager.discovered_alloy_codex) && array_length(obj_BlueprintManager.discovered_alloy_codex) > 0) {
                    var _ce = obj_BlueprintManager.discovered_alloy_codex[0];
                    if (is_struct(_ce)) {
                        _asset_id = string(variable_struct_get(_ce, "code") ?? "alloy_custom") + "_LEAK";
                        _asset_name = string(variable_struct_get(_ce, "name") ?? "Custom Sintered Alloy");
                        _al_trait = string(variable_struct_get(_ce, "primary_trait") ?? "KINETIC_RICOCHET");
                    }
                }
            } else {
                var _owned_al = variable_struct_get(_vic_rc, "owned_alloys");
                var _base_al = (is_array(_owned_al) && array_length(_owned_al) > 0) ? string(_owned_al[0]) : ("alloy_" + _vic_id);
                _asset_id = _base_al + "_LEAK";
                _asset_name = _vic_rc.ticker + " Proprietary Alloy";
            }

            var _al_leak = { alloy_id: _asset_id, name: _asset_name, trait: _al_trait, source_corp_id: _vic_id, turn_acquired: current_turn };
            if (_atk_is_player) {
                array_push(player_leaked_alloys, _al_leak);
                add_alloy("alloy_vanguard_comp", 2);
                rd_points += 80;
            } else {
                array_push(_atk_rc.leaked_alloys, _al_leak);
                if (variable_struct_exists(reverse_engineering_progress, _atk_id)) {
                    variable_struct_set(reverse_engineering_progress, _atk_id, min(100.0, variable_struct_get(reverse_engineering_progress, _atk_id) + 14.0));
                }
            }
        }

        // Apply market_edge_vs (+8 pts for 4 turns) on attacker
        if (_atk_is_player) {
            variable_struct_set(player_market_edge_vs, _vic_id, { bonus_pts: 8, turns_left: 4 });
        } else {
            variable_struct_set(_atk_rc.market_edge_vs, _vic_id, { bonus_pts: 8, turns_left: 4 });
        }

        // Temporary setback on victim (NEVER deletes blueprints or alloys!)
        if (_vic_is_player) {
            player_royalty_setback_turns = max(player_royalty_setback_turns, 3);
            player_rd_freeze_turns = max(player_rd_freeze_turns, 2);
        } else {
            _vic_rc.royalty_setback_turns = max(variable_struct_get(_vic_rc, "royalty_setback_turns") ?? 0, 3);
            _vic_rc.rd_freeze_turns = max(variable_struct_get(_vic_rc, "rd_freeze_turns") ?? 0, 2);
            if (variable_struct_exists(reverse_engineering_progress, _vic_id)) {
                variable_struct_set(reverse_engineering_progress, _vic_id, max(0.0, variable_struct_get(reverse_engineering_progress, _vic_id) - 12.0));
            }
            _vic_rc.hostility_pct = min(100, _vic_rc.hostility_pct + (_atk_is_player ? 12 : 8));
        }

        var _lore_msg = get_corp_espionage_text(_dir_key, (_kind == "BLUEPRINT") ? "blueprint_leak" : "alloy_leak", _corp_for_lore, _atk_name, _vic_name, _asset_name);
        push_corp_intel_alert("! " + _lore_msg);
        return true;
    } else {
        // Caught / Foiled
        if (_atk_is_player) {
            funds = max(0, funds - 15000);
            if (is_struct(_vic_rc)) _vic_rc.hostility_pct = min(100, _vic_rc.hostility_pct + 15);
            push_corp_intel_alert("! ESPIONAGE FOILED: " + _vic_name + " security intercepted PMC infiltration (-15,000 Cr, +15 Hostility).");
        } else {
            _atk_rc.cash_cr = max(0, _atk_rc.cash_cr - 15000);
            if (_vic_is_player) {
                _atk_rc.hostility_pct = min(100, _atk_rc.hostility_pct + 15);
                if (instance_exists(obj_NemesisManager)) {
                    obj_NemesisManager.add_prisoner("spy_" + _atk_id + "_" + string(current_turn), _atk_rc.ticker + " Infiltrator", _atk_id);
                }
                push_corp_intel_alert("* COUNTER-INTEL INTERCEPT: Hephaestus SIGINT arrested " + _atk_rc.ticker + " espionage agent into Brig!");
            }
        }
        return false;
    }
};

launch_player_espionage = function(_corp_id, _target_kind = "AUTO") {
    if (!variable_struct_exists(rival_corporations, _corp_id)) return false;
    var _rc = variable_struct_get(rival_corporations, _corp_id);
    if (_rc.is_acquired || (variable_struct_get(_rc, "is_destroyed") ?? false)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TARGET ELIMINATED: No active corporate vaults.", c_yellow);
        return false;
    }
    var _cost = 35000;
    if (funds < _cost) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: Intel Heist requires 35,000 Cr!", c_red);
        return false;
    }
    funds -= _cost;
    var _ok = resolve_corporate_espionage("player", _corp_id, _target_kind);
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast(_ok ? ("INTEL HEIST SUCCESS: Extracted " + _rc.ticker + " telemetry!") : ("INTEL HEIST BLOWN: Agent compromised near " + _rc.ticker + "!"), _ok ? c_lime : c_red);
    }
    return _ok;
};

execute_counter_espionage_raid = function(_corp_id) {
    if (!variable_struct_exists(rival_corporations, _corp_id)) return false;
    var _rc = variable_struct_get(rival_corporations, _corp_id);
    if (_rc.is_acquired || (variable_struct_get(_rc, "is_destroyed") ?? false)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TARGET ELIMINATED: Cannot raid liquidated corporation.", c_yellow);
        return false;
    }
    var _cost = 35000;
    if (funds < _cost) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS: Counter-Espionage Raid costs 35,000 Cr!", c_red);
        return false;
    }
    funds -= _cost;

    if (variable_struct_exists(_rc, "market_edge_vs") && is_struct(_rc.market_edge_vs) && variable_struct_exists(_rc.market_edge_vs, "player")) {
        variable_struct_remove(_rc.market_edge_vs, "player");
    }
    _rc.hostility_pct = min(100, _rc.hostility_pct + 20);
    _rc.scandal_turns = max(variable_struct_get(_rc, "scandal_turns") ?? 0, 3);
    if (_rc.player_shares < 100000) {
        _rc.player_shares = min(100000, _rc.player_shares + 1500);
        _rc.player_equity_pct = round(_rc.player_shares / 100.0) / 10.0;
        if (_rc.player_equity_pct >= 51.0) _rc.controlling_interest = true;
    } else {
        funds += 45000;
    }
    player_rd_freeze_turns = max(0, player_rd_freeze_turns - 1);
    player_royalty_setback_turns = max(0, player_royalty_setback_turns - 1);
    calculate_rival_share_price(_corp_id);

    var _raid_lore = get_corp_espionage_text("rival_to_player", "counter_raid_resolution", _corp_id, _rc.name, "Iron Ridge PMC", "PMC Schematics");
    push_corp_intel_alert("* " + _raid_lore);
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("COUNTER-RAID SUCCESS: Purged " + _rc.ticker + " edge & triggered market scandal (+1,500 shares)!", c_lime);
    }
    return true;
};

can_launch_hq_strike = function(_corp_id) {
    if (!variable_struct_exists(rival_corporations, _corp_id)) return false;
    var _rc = variable_struct_get(rival_corporations, _corp_id);
    if (_rc.is_acquired || (variable_struct_get(_rc, "is_destroyed") ?? false)) return false;
    var _ctrl = variable_struct_get(_rc, "controlled_node_ids");
    var _ncnt = is_array(_ctrl) ? array_length(_ctrl) : 0;
    var _def_r = variable_struct_get(_rc, "hq_defense_rating") ?? 75;
    return (_ncnt == 0 || _def_r <= 40);
};

launch_hq_strike_battle = function(_corp_id) {
    if (!can_launch_hq_strike(_corp_id)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("HQ STRIKE LOCKED: Destroy rival nodes or drop HQ Defense <= 40 first!", c_red);
        return false;
    }
    var _rc = variable_struct_get(rival_corporations, _corp_id);
    active_combat_context = {
        is_hq_strike: true,
        target_corp_id: _corp_id,
        sector_id: "",
        sector_name: _rc.hq_location,
        region: "SPACE",
        subregion: "Corporate HQ Citadel",
        controlling_faction: variable_struct_get(_rc, "aligned_faction_id") ?? "faction_a",
        defense_rating: variable_struct_get(_rc, "hq_defense_rating") ?? 40,
        garrison_unit: string(_rc.flagship_chassis) + " HQ Guard",
        is_invasion: true
    };
    if (room_exists(rm_combat)) {
        room_goto(rm_combat);
        return true;
    }
    return execute_corporate_hq_strike(_corp_id, true);
};

execute_corporate_hq_strike = function(_corp_id, _combat_won = true) {
    if (!variable_struct_exists(rival_corporations, _corp_id)) return false;
    var _rc = variable_struct_get(rival_corporations, _corp_id);
    if (_rc.is_acquired || (variable_struct_get(_rc, "is_destroyed") ?? false)) return false;

    if (!_combat_won) {
        _rc.hq_hp = max(100, (variable_struct_get(_rc, "hq_hp") ?? 1000) - 300);
        push_corp_intel_alert("! HQ STRIKE REPULSED: " + _rc.name + " citadel held (" + string(_rc.hq_hp) + " HP left).");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("HQ STRIKE REPULSED: " + _rc.ticker + " damaged (" + string(_rc.hq_hp) + " HP)!", c_orange);
        return false;
    }

    _rc.hq_hp = 0;
    _rc.is_destroyed = true;
    _rc.is_eliminated = true;
    _rc.elimination_path = "MILITARY_DESTRUCTION";
    _rc.share_price_cr = 0;
    _rc.player_shares = 0;
    _rc.player_equity_pct = 0.0;
    _rc.dividend_per_turn = 0;
    _rc.controlling_interest = false;

    if (variable_struct_exists(competitor_catalog, _corp_id)) {
        var _cat = variable_struct_get(competitor_catalog, _corp_id);
        _cat.is_eliminated = true;
        if (!is_undefined(_cat.active_line_chassis)) {
            array_push(player_stolen_blueprints, {
                blueprint_id: string(_cat.active_line_chassis.id) + "_SALVAGE",
                name: string(_cat.active_line_chassis.name),
                source_corp_id: _corp_id,
                turn_acquired: current_turn
            });
        }
    }

    // Free all remaining nodes held by destroyed corp
    if (is_array(nodes)) {
        for (var _ni = 0; _ni < array_length(nodes); _ni++) {
            var _nd = nodes[_ni];
            if (is_struct(_nd) && (variable_struct_get(_nd, "owner_id") ?? "") == _corp_id) {
                _nd.owner_id = "unclaimed";
                _nd.status = "UNCLAIMED";
            }
        }
    }
    _rc.controlled_node_ids = [];

    // War salvage
    funds += 180000;
    add_raw_material("mat_tungsten", 15);
    add_raw_material("mat_syn_flux", 10);

    // 60% / 40% Zero-Sum Market Share Redistribution
    var _lost_share = _rc.market_share_pct;
    _rc.market_share_pct = 0;
    var _cids = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
    var _surv = [];
    var _surv_tot = 0;
    for (var _si = 0; _si < 4; _si++) {
        var _scid = _cids[_si];
        if (!variable_struct_exists(rival_corporations, _scid)) continue;
        var _src = variable_struct_get(rival_corporations, _scid);
        if (!(_src.is_acquired || (variable_struct_get(_src, "is_destroyed") ?? false))) {
            array_push(_surv, _src);
            _surv_tot += _src.market_share_pct;
        }
    }
    if (array_length(_surv) == 0) {
        pmc_market_share_pct += _lost_share;
    } else {
        var _pmc_gain = floor(_lost_share * 0.60);
        var _rival_pool = _lost_share - _pmc_gain;
        var _distributed = 0;
        for (var _sj = 0; _sj < array_length(_surv); _sj++) {
            var _s = _surv[_sj];
            var _add_s = (_surv_tot > 0) ? floor(_rival_pool * (_s.market_share_pct / _surv_tot)) : floor(_rival_pool / array_length(_surv));
            _s.market_share_pct += _add_s;
            _distributed += _add_s;
        }
        pmc_market_share_pct += _pmc_gain + (_rival_pool - _distributed);
    }
    reconcile_market_share_pool();
    recompute_resource_scarcity();

    var _chron = get_corp_elimination_chronicle(_corp_id, "MILITARY_DESTRUCTION");
    if (_chron != "") push_corp_intel_alert("! " + _chron);
    else push_corp_intel_alert("! HQ DESTROYED: " + _rc.name + " liquidated! (+180,000 Cr salvage)");

    // Check Sol Monopoly / MONOPOLIST Victory
    var _all_elim = true;
    var _maj_or_elim = 0;
    for (var _ki = 0; _ki < 4; _ki++) {
        var _krc = variable_struct_get(rival_corporations, _cids[_ki]);
        var _kel = (_krc.is_acquired || (variable_struct_get(_krc, "is_destroyed") ?? false));
        if (!_kel) _all_elim = false;
        if (_kel || _krc.player_equity_pct >= 51.0) _maj_or_elim++;
    }
    if (_all_elim) {
        sol_monopoly_achieved = true;
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TRIUMPH: SOL INDUSTRIAL MONOPOLY ACHIEVED!", c_yellow);
    }
    if (sol_monopoly_achieved || _maj_or_elim >= 3) {
        evaluate_campaign_victory();
    }
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("HQ CITADEL DESTROYED: " + _rc.name + " LIQUIDATED!", c_lime);
    }
    return true;
};

evaluate_rival_corporations_turn = function() {
    ensure_rival_tycoon_state();
    snapshot_market_share_prev();

    // 1. Tick player espionage timers
    if (player_royalty_setback_turns > 0) player_royalty_setback_turns--;
    if (player_rd_freeze_turns > 0) player_rd_freeze_turns--;
    if (player_contract_undercut_turns > 0) player_contract_undercut_turns--;
    if (is_struct(player_market_edge_vs)) {
        var _pe_keys = variable_struct_get_names(player_market_edge_vs);
        for (var _pei = 0; _pei < array_length(_pe_keys); _pei++) {
            var _pk = _pe_keys[_pei];
            var _pe = variable_struct_get(player_market_edge_vs, _pk);
            if (is_struct(_pe)) {
                _pe.turns_left = (variable_struct_get(_pe, "turns_left") ?? 0) - 1;
                if (_pe.turns_left <= 0) variable_struct_remove(player_market_edge_vs, _pk);
            }
        }
    }

    var _cids = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
    var _stances = ["CLAIM_NODE", "UNDERCUT_TENDER", "STEAL_TECH", "ROLLOUT_MS", "SABOTAGE_RIVAL"];
    var _biases = {
        corp_vhi:  { CLAIM_NODE: 18, ROLLOUT_MS: 16, UNDERCUT_TENDER: 8,  STEAL_TECH: 0,  SABOTAGE_RIVAL: 2 },
        corp_aod:  { CLAIM_NODE: 8,  ROLLOUT_MS: 18, UNDERCUT_TENDER: 6,  STEAL_TECH: 16, SABOTAGE_RIVAL: 4 },
        corp_rust: { CLAIM_NODE: 14, ROLLOUT_MS: 4,  UNDERCUT_TENDER: 10, STEAL_TECH: 8,  SABOTAGE_RIVAL: 20 },
        corp_hats: { CLAIM_NODE: 2,  ROLLOUT_MS: 8,  UNDERCUT_TENDER: 18, STEAL_TECH: 18, SABOTAGE_RIVAL: 8 }
    };
    var _alpha_p = get_corp_alpha_player(current_turn);
    var _early_boost = (current_turn <= 8) ? ((campaign_difficulty == "STORY") ? 20 : ((campaign_difficulty == "STANDARD") ? 10 : 0)) : 0;

    // Identify market share leader for SABOTAGE_RIVAL precondition
    var _leader_id = "player";
    var _leader_sh = pmc_market_share_pct;
    for (var _li = 0; _li < 4; _li++) {
        var _lrc = variable_struct_get(rival_corporations, _cids[_li]);
        if (!(_lrc.is_acquired || _lrc.is_destroyed) && _lrc.market_share_pct > _leader_sh) {
            _leader_sh = _lrc.market_share_pct;
            _leader_id = _cids[_li];
        }
    }

    for (var _ci = 0; _ci < 4; _ci++) {
        var _cid = _cids[_ci];
        var _rc = variable_struct_get(rival_corporations, _cid);
        if (_rc.is_acquired || _rc.is_destroyed) continue;

        // Tick corp timers
        if (_rc.rollout_momentum_turns > 0) _rc.rollout_momentum_turns--;
        if (_rc.undercut_active_turns > 0) _rc.undercut_active_turns--;
        if (_rc.scandal_turns > 0) _rc.scandal_turns--;
        if (_rc.royalty_setback_turns > 0) _rc.royalty_setback_turns--;
        if (_rc.rd_freeze_turns > 0) _rc.rd_freeze_turns--;
        if (is_struct(_rc.market_edge_vs)) {
            var _re_keys = variable_struct_get_names(_rc.market_edge_vs);
            for (var _rei = 0; _rei < array_length(_re_keys); _rei++) {
                var _rk = _re_keys[_rei];
                var _re = variable_struct_get(_rc.market_edge_vs, _rk);
                if (is_struct(_re)) {
                    _re.turns_left = (variable_struct_get(_re, "turns_left") ?? 0) - 1;
                    if (_re.turns_left <= 0) variable_struct_remove(_rc.market_edge_vs, _rk);
                }
            }
        }

        // Passive corporate income
        var _inc = floor((18000 + _rc.market_share_pct * 1100 + array_length(_rc.controlled_node_ids) * 9000) * (_rc.royalty_setback_turns > 0 ? 0.80 : 1.0));
        _rc.cash_cr += _inc;

        // Find scarcest mineral
        var _scarce_min = "Tungsten";
        var _min_qty = 999999;
        var _m_keys = [["tungsten", "Tungsten"], ["tritium", "Tritium"], ["silica", "Silica"], ["flux", "Flux"]];
        for (var _mki = 0; _mki < 4; _mki++) {
            var _mq = variable_struct_get(_rc.mineral_stock, _m_keys[_mki][0]) ?? 0;
            if (_mq < _min_qty) { _min_qty = _mq; _scarce_min = _m_keys[_mki][1]; }
        }

        var _corp_bias = variable_struct_get(_biases, _cid);
        var _best_score = -99999;
        var _best_stance = "";
        var _best_target = "";
        var _best_node_idx = -1;

        var _targets = ["player", "corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
        var _re_self = variable_struct_exists(reverse_engineering_progress, _cid) ? variable_struct_get(reverse_engineering_progress, _cid) : 0.0;

        for (var _si = 0; _si < 5; _si++) {
            var _st = _stances[_si];
            var _rep_pen = (_st == _rc.last_stance) ? -18.0 : 0.0;
            var _b_bias = variable_struct_get(_corp_bias, _st) ?? 0;

            if (_st == "CLAIM_NODE") {
                if (is_array(nodes)) {
                    for (var _ni = 0; _ni < array_length(nodes); _ni++) {
                        var _nd = nodes[_ni];
                        if (!is_struct(_nd)) continue;
                        if (_nd.status == "DESTROYED") continue;
                        var _noid = variable_struct_get(_nd, "owner_id") ?? "unclaimed";
                        if (_noid == _cid) continue;
                        if (_noid == "player" && _rc.player_equity_pct >= 55.0) continue;
                        if (_noid != "unclaimed" && _noid != "player") {
                            var _nrc = variable_struct_exists(rival_corporations, _noid) ? variable_struct_get(rival_corporations, _noid) : undefined;
                            if (is_undefined(_nrc) || _nrc.is_acquired || _nrc.is_destroyed) continue;
                        }
                        var _cost_n = (_noid == "unclaimed") ? 35000 : 55000;
                        if (_rc.cash_cr < _cost_n) continue;
                        var _rg = variable_struct_get(_nd, "resource_group") ?? "Tungsten";
                        var _sc_b = (_rg == _scarce_min && _min_qty < 8) ? 24.0 : 10.0;
                        var _c_pen = (_noid == "unclaimed") ? 0.0 : (12.0 + 0.10 * (variable_struct_get(_nd, "garrison_cr") ?? 80));
                        var _sc = 32.0 + _sc_b + 4.0 * (variable_struct_get(_nd, "yield_rate_primary") ?? 2) - _c_pen + _b_bias + _rep_pen;
                        if (_noid == "player") _sc *= _alpha_p;
                        else if (_noid != "unclaimed") _sc += _early_boost;
                        if (_sc > _best_score) { _best_score = _sc; _best_stance = _st; _best_target = _noid; _best_node_idx = _ni; }
                    }
                }
            } else if (_st == "ROLLOUT_MS") {
                var _can_ro = (_re_self >= 100.0) || (timeline_era > _rc.last_rollout_era && array_length(_rc.controlled_node_ids) >= 1);
                var _has_tung = (variable_struct_get(_rc.mineral_stock, "tungsten") ?? 0) >= 8;
                var _has_sil = (variable_struct_get(_rc.mineral_stock, "silica") ?? 0) >= 6;
                if (_can_ro && _rc.cash_cr >= 60000 && _has_tung && _has_sil) {
                    var _ready_pts = (_re_self >= 100.0) ? 40.0 : 26.0;
                    var _sc_ro = _ready_pts + 12.0 * max(0, timeline_era - _rc.last_rollout_era) + _b_bias + _rep_pen;
                    if (_sc_ro > _best_score) { _best_score = _sc_ro; _best_stance = _st; _best_target = _cid; _best_node_idx = -1; }
                }
            } else {
                for (var _ti = 0; _ti < array_length(_targets); _ti++) {
                    var _tgt = _targets[_ti];
                    if (_tgt == _cid) continue;
                    var _tgt_rc = (_tgt != "player" && variable_struct_exists(rival_corporations, _tgt)) ? variable_struct_get(rival_corporations, _tgt) : undefined;
                    if (_tgt != "player" && (is_undefined(_tgt_rc) || _tgt_rc.is_acquired || _tgt_rc.is_destroyed)) continue;

                    // 51% Board Veto
                    if (_tgt == "player" && _rc.controlling_interest && (_st == "STEAL_TECH" || _st == "SABOTAGE_RIVAL")) {
                        continue;
                    }
                    // 55%+ Majority Shareholder Pact: prevent all hostile market/sabotage actions vs PMC
                    if (_tgt == "player" && _rc.player_equity_pct >= 55.0) {
                        continue;
                    }

                    var _tgt_sh = (_tgt == "player") ? pmc_market_share_pct : _tgt_rc.market_share_pct;
                    var _tgt_host = (_tgt == "player") ? _rc.hostility_pct : (variable_struct_get(_rc.hostility_matrix, _tgt) ?? 20);

                    if (_st == "UNDERCUT_TENDER") {
                        if (_rc.cash_cr < 18000) continue;
                        var _gap = max(0, _tgt_sh - _rc.market_share_pct);
                        var _c_press = 0.0;
                        if (_tgt == "player" && instance_exists(obj_FactionManager) && variable_struct_exists(obj_FactionManager.mass_production_contracts, _rc.aligned_faction_id)) {
                            var _mp_a = variable_struct_get(obj_FactionManager.mass_production_contracts, _rc.aligned_faction_id);
                            if (is_struct(_mp_a) && _mp_a.replaced) _c_press = 18.0;
                        }
                        var _sc_ut = 26.0 + 0.9 * _tgt_sh + 0.6 * _gap + _c_press + _b_bias + _rep_pen;
                        if (_tgt == "player") _sc_ut *= _alpha_p;
                        else _sc_ut += _early_boost;
                        if (_sc_ut > _best_score) { _best_score = _sc_ut; _best_stance = _st; _best_target = _tgt; _best_node_idx = -1; }
                    } else if (_st == "STEAL_TECH") {
                        if (_rc.cash_cr < 30000) continue;
                        var _tgt_re = (_tgt == "player") ? (60.0 + array_length(certified_blueprints) * 15.0) : (variable_struct_exists(reverse_engineering_progress, _tgt) ? variable_struct_get(reverse_engineering_progress, _tgt) : 0.0);
                        var _tdelta = max(0, _tgt_re - _re_self);
                        var _sc_st = 24.0 + 0.5 * _tdelta + 14.0 + _b_bias + _rep_pen;
                        if (_tgt == "player") _sc_st *= _alpha_p;
                        else _sc_st += _early_boost;
                        if (_sc_st > _best_score) { _best_score = _sc_st; _best_stance = _st; _best_target = _tgt; _best_node_idx = -1; }
                    } else if (_st == "SABOTAGE_RIVAL") {
                        if (_rc.cash_cr < 45000) continue;
                        var _tgt_nodes = 0;
                        if (_tgt == "player") {
                            for (var _pni = 0; _pni < array_length(nodes); _pni++) {
                                if ((variable_struct_get(nodes[_pni], "owner_id") ?? "") == "player" && nodes[_pni].status == "ACTIVE_MINING") _tgt_nodes++;
                            }
                        } else {
                            _tgt_nodes = array_length(_tgt_rc.controlled_node_ids);
                        }
                        if (_tgt_host < 30 && _tgt_nodes == 0 && _tgt != _leader_id) continue;
                        var _sc_sb = 22.0 + 0.5 * _tgt_host + ((_tgt_nodes > 0) ? 12.0 : 0.0) + _b_bias + _rep_pen;
                        if (_tgt == "player") _sc_sb *= _alpha_p;
                        else _sc_sb += _early_boost;
                        if (_sc_sb > _best_score) { _best_score = _sc_sb; _best_stance = _st; _best_target = _tgt; _best_node_idx = -1; }
                    }
                }
            }
        }

        // Execute best stance
        if (_best_stance != "") {
            if (_best_stance == "CLAIM_NODE" && _best_node_idx >= 0 && _best_node_idx < array_length(nodes)) {
                var _cnode = nodes[_best_node_idx];
                var _prev_own = variable_struct_get(_cnode, "owner_id") ?? "unclaimed";
                var _n_cost = (_prev_own == "unclaimed") ? 35000 : 55000;
                _rc.cash_cr = max(0, _rc.cash_cr - _n_cost);
                if (_prev_own == "unclaimed") {
                    _cnode.owner_id = _cid;
                    _cnode.status = "CORP_CONTROLLED";
                    _cnode.garrison_cr = 120;
                    _cnode.node_hp = 100;
                    _cnode.node_max_hp = 100;
                } else {
                    var _has_p_escort = (_prev_own == "player" && variable_struct_exists(_cnode, "assigned_mech_id") && _cnode.assigned_mech_id != "Unassigned" && _cnode.assigned_mech_id != "");
                    var _has_p_claim = (_prev_own == "player" && (variable_struct_get(_cnode, "status") ?? "") == "ACTIVE_MINING");
                    if (_has_p_escort || _has_p_claim) {
                        // Escorted or player-claimed ACTIVE_MINING nodes lock out silent corp seizure: must trigger physical Node Defense / Raid battle!
                        if (is_undefined(pending_raid)) {
                            var _raid_fac = variable_struct_get(_rc, "aligned_faction_id") ?? "faction_a";
                            pending_raid = {
                                node_index: _best_node_idx,
                                node_name: _cnode.name,
                                assigned_mech: get_node_escort_mech_name(_cnode),
                                assigned_pilot: _cnode.assigned_pilot_name,
                                raid_type: "CORPORATE_SHADOW_RAID",
                                sponsor_corp: _cid,
                                sponsor_name: _rc.name,
                                sponsor_faction: _raid_fac
                            };
                            push_corp_intel_alert("! NODE ASSAULT: " + _rc.ticker + " launched a physical strike against PMC node " + _cnode.name + "!");
                            if (instance_exists(obj_HQTerminal)) {
                                obj_HQTerminal.show_toast("NODE DEFENSE ALERT: " + _rc.ticker + " attacking " + _cnode.name + "!", c_red);
                            }
                        }
                    }
                    var _atk_pw = 110 + (timeline_era * 35) + (_re_self * 0.45);
                    var _def_pw = (variable_struct_get(_cnode, "garrison_cr") ?? 80) + ((variable_struct_get(_cnode, "fortification_tier") ?? 0) * 35) + ((_prev_own == "player") ? 45 : 0);
                    if (_has_p_escort || _has_p_claim) {
                        // Locked out from silent capture/destruction while player holds perimeter
                    } else if (_atk_pw >= _def_pw * 1.15) {
                        _cnode.owner_id = _cid;
                        _cnode.status = "CORP_CONTROLLED";
                        _cnode.garrison_cr = 120;
                        _cnode.node_hp = 100;
                    } else if (_atk_pw >= _def_pw * 0.85) {
                        _cnode.node_hp = max(0, (variable_struct_get(_cnode, "node_hp") ?? 100) - 35);
                        if (_cnode.node_hp <= 0) {
                            if (_prev_own == "player" && variable_struct_exists(_cnode, "assigned_mech_id") && _cnode.assigned_mech_id != "Unassigned") {
                                for (var _pm_d = 0; _pm_d < array_length(inventory.deployable_mechs); _pm_d++) {
                                    if (inventory.deployable_mechs[_pm_d].id == _cnode.assigned_mech_id) {
                                        inventory.deployable_mechs[_pm_d].status = "DAMAGED";
                                        inventory.deployable_mechs[_pm_d].current_condition_pct = 0.65;
                                    }
                                }
                                _cnode.assigned_mech_id = "Unassigned";
                                _cnode.assigned_pilot_name = "Unassigned";
                                push_corp_intel_alert("! MINING DESTROYED: " + _rc.ticker + " shattered " + _cnode.name + "! Assigned mech evacuated to Hangar (65% HP).");
                            }
                            _cnode.status = "DESTROYED";
                            _cnode.owner_id = "unclaimed";
                        }
                    } else {
                        _rc.cash_cr = max(0, _rc.cash_cr - 25000);
                        if (_prev_own == "player") _rc.hostility_pct = min(100, _rc.hostility_pct + 10);
                    }
                }
            } else if (_best_stance == "UNDERCUT_TENDER") {
                _rc.cash_cr = max(0, _rc.cash_cr - 18000);
                var _u_sh = (_best_target == "player") ? pmc_market_share_pct : variable_struct_get(rival_corporations, _best_target).market_share_pct;
                var _d_sh = clamp(round(1 + 0.04 * _u_sh), 1, 3);
                transfer_market_share(_best_target, _cid, _d_sh);
                _rc.undercut_active_turns = 2;
                _rc.undercut_target_id = _best_target;
                if (_best_target == "player") player_contract_undercut_turns = max(player_contract_undercut_turns, 2);
            } else if (_best_stance == "STEAL_TECH") {
                _rc.cash_cr = max(0, _rc.cash_cr - 30000);
                resolve_corporate_espionage(_cid, _best_target, "AUTO");
            } else if (_best_stance == "ROLLOUT_MS") {
                _rc.cash_cr = max(0, _rc.cash_cr - 60000);
                _rc.mineral_stock.tungsten = max(0, _rc.mineral_stock.tungsten - 8);
                _rc.mineral_stock.silica = max(0, _rc.mineral_stock.silica - 6);
                _rc.last_rollout_era = timeline_era;
                _rc.rollout_momentum_turns = 2;
                for (var _rni = 0; _rni < array_length(nodes); _rni++) {
                    if ((variable_struct_get(nodes[_rni], "owner_id") ?? "") == _cid) {
                        nodes[_rni].garrison_cr = min(240, (variable_struct_get(nodes[_rni], "garrison_cr") ?? 80) + 40);
                    }
                }
                var _ro_gain = (timeline_era >= 3) ? 5 : 3;
                var _ro_need = _ro_gain;
                for (var _rti = 0; _rti < array_length(_cids) && _ro_need > 0; _rti++) {
                    var _rtid = _cids[_rti];
                    if (_rtid == _cid) continue;
                    var _moved_ro = transfer_market_share(_rtid, _cid, min(2, _ro_need));
                    _ro_need -= _moved_ro;
                }
                if (_ro_need > 0) transfer_market_share("player", _cid, _ro_need);
            } else if (_best_stance == "SABOTAGE_RIVAL") {
                _rc.cash_cr = max(0, _rc.cash_cr - 45000);
                if (_best_target == "player") {
                    var _sab_idx = -1;
                    var _esc_sab_idx = -1;
                    for (var _sni = 0; _sni < array_length(nodes); _sni++) {
                        if ((variable_struct_get(nodes[_sni], "owner_id") ?? "") == "player" && nodes[_sni].status == "ACTIVE_MINING") {
                            var _sn_esc = (variable_struct_exists(nodes[_sni], "assigned_mech_id") && nodes[_sni].assigned_mech_id != "Unassigned" && nodes[_sni].assigned_mech_id != "");
                            if (!_sn_esc) { _sab_idx = _sni; break; }
                            else if (_esc_sab_idx == -1) _esc_sab_idx = _sni;
                        }
                    }
                    if (_sab_idx >= 0) {
                        nodes[_sab_idx].node_hp = max(25, (variable_struct_get(nodes[_sab_idx], "node_hp") ?? 140) - 30);
                        nodes[_sab_idx].disrupted_turns = 1;
                    } else if (_esc_sab_idx >= 0 && is_undefined(pending_raid)) {
                        var _es_nd = nodes[_esc_sab_idx];
                        pending_raid = {
                            node_index: _esc_sab_idx,
                            node_name: _es_nd.name,
                            assigned_mech: get_node_escort_mech_name(_es_nd),
                            assigned_pilot: _es_nd.assigned_pilot_name,
                            raid_type: "CORPORATE_SHADOW_RAID",
                            sponsor_corp: _cid,
                            sponsor_name: _rc.name,
                            sponsor_faction: (variable_struct_get(_rc, "aligned_faction_id") ?? "faction_a")
                        };
                    }
                    player_rd_freeze_turns = max(player_rd_freeze_turns, 1);
                } else {
                    var _sb_rc = variable_struct_get(rival_corporations, _best_target);
                    if (is_struct(_sb_rc)) {
                        for (var _snj = 0; _snj < array_length(nodes); _snj++) {
                            if ((variable_struct_get(nodes[_snj], "owner_id") ?? "") == _best_target) {
                                nodes[_snj].node_hp = max(20, (variable_struct_get(nodes[_snj], "node_hp") ?? 100) - 30);
                                nodes[_snj].disrupted_turns = 1;
                                break;
                            }
                        }
                        if (variable_struct_exists(reverse_engineering_progress, _best_target)) {
                            variable_struct_set(reverse_engineering_progress, _best_target, max(0.0, variable_struct_get(reverse_engineering_progress, _best_target) - 10.0));
                        }
                        _sb_rc.rd_freeze_turns = max(_sb_rc.rd_freeze_turns, 1);
                    }
                }
                if (random(1.0) < 0.35) {
                    _rc.hostility_pct = min(100, _rc.hostility_pct + 12);
                    _rc.scandal_turns = max(_rc.scandal_turns, 1);
                }
            }

            _rc.last_stance = _best_stance;
            array_push(_rc.stance_history, _best_stance);
            if (array_length(_rc.stance_history) > 10) array_delete(_rc.stance_history, 0, 1);
            var _bark = get_corp_stance_bark(_cid, _best_stance);
            push_corp_intel_alert("* " + _bark);
        }

        // Resync corp controlled_node_ids & share price
        if (_rc.player_equity_pct >= 55.0) _rc.hostility_pct = min(_rc.hostility_pct, 25);
        _rc.controlled_node_ids = [];
        if (is_array(nodes)) {
            for (var _nk = 0; _nk < array_length(nodes); _nk++) {
                if ((variable_struct_get(nodes[_nk], "owner_id") ?? "") == _cid && nodes[_nk].status == "CORP_CONTROLLED") {
                    array_push(_rc.controlled_node_ids, nodes[_nk].id);
                }
            }
        }
        _rc.starting_node_count = max(_rc.starting_node_count, array_length(_rc.controlled_node_ids));
        calculate_rival_share_price(_cid);
    }

    reconcile_market_share_pool();
    recompute_resource_scarcity();
};

ensure_rival_tycoon_state();

get_mining_nodes_by_sphere = function(_sphere) {
    if (_sphere == "all" || _sphere == "") return nodes;
    var _filtered = [];
    for (var i = 0; i < array_length(nodes); i++) {
        var _nd = nodes[i];
        if (variable_struct_exists(_nd, "sphere") && _nd.sphere == _sphere) {
            array_push(_filtered, _nd);
        }
    }
    return _filtered;
};

// =============================================================================
// 12. Nemesis System & Pilot Relational Roster Integration (Document 19)
// =============================================================================
player_pilots = facilities.roster_pilots;
for (var sp_i = 0; sp_i < array_length(facilities.roster_pilots); sp_i++) {
    scr_pilot_ensure_stats(facilities.roster_pilots[sp_i]);
    if (variable_struct_get(facilities.roster_pilots[sp_i], "is_player_commander") ?? false) {
        facilities.roster_pilots[sp_i].rank = "Operator";
        facilities.roster_pilots[sp_i].rank_idx = 2;
    }
}

populate_market_from_nemesis = function() {
    if (!instance_exists(obj_NemesisManager)) return;
    var _nem = instance_find(obj_NemesisManager, 0);
    if (_nem == noone) return;
    if (!variable_instance_exists(_nem, "get_faction_pilots") || !variable_instance_exists(_nem, "characters_map")) return;
    var _hire_candidates = [];

    // Exclude already-hired pilots
    var _hired_ids = [];
    for (var hp = 0; hp < array_length(facilities.roster_pilots); hp++) {
        var _hid = variable_struct_get(facilities.roster_pilots[hp], "character_id") ?? (variable_struct_get(facilities.roster_pilots[hp], "id") ?? "");
        if (_hid != "") array_push(_hired_ids, _hid);
    }

    var _factions = ["faction_terran", "faction_colony", "faction_syndicate", "faction_zaibatsu", "independent"];
    for (var f = 0; f < array_length(_factions); f++) {
        var _pilots = _nem.get_faction_pilots(_factions[f], true);
        var _avail_f = [];
        for (var k = 0; k < array_length(_pilots); k++) {
            var _cp = _pilots[k];
            if (array_get_index(_hired_ids, _cp.id) == -1 && _cp.is_alive && !_cp.is_imprisoned) {
                array_push(_avail_f, _cp);
            }
        }
        var _take = min(2, array_length(_avail_f));
        for (var p = 0; p < _take; p++) {
            var _pick_idx = (_take < array_length(_avail_f)) ? ((p + current_turn * 3 + f * 5) mod array_length(_avail_f)) : p;
            var _c = _avail_f[_pick_idx];
            scr_pilot_ensure_stats(_c);
            var _disc = scr_get_friendship_referral_discount(_c.id);
            var _base_hire = max(12000, 14000 + _c.rank_idx * 16000 + floor((_c.gunnery + _c.reflex - 100) * 350));
            var _cost = max(8000, floor(_base_hire * (1.0 - _disc)));
            var _cand = {
                id: _c.id,
                name: _c.name,
                callsign: _c.callsign,
                character_id: _c.id,
                faction: _c.faction_id,
                faction_id: _c.faction_id,
                current_faction_id: variable_struct_get(_c, "current_faction_id") ?? _c.faction_id,
                portrait_asset: variable_struct_get(_c, "portrait_asset"),
                portrait: scr_nemesis_resolve_portrait_sprite(_c, false),
                snes_portrait_spec: variable_struct_get(_c, "snes_portrait_spec"),
                background: _c.role + (_c.active_defection_hook != "" ? " [" + _c.active_defection_hook + "]" : ""),
                gunnery: _c.gunnery,
                reflex: _c.reflex,
                resolve: _c.resolve,
                accuracy: _c.gunnery,
                reflexes: _c.reflex,
                morale: _c.resolve,
                combat_stat: _c.combat_stat,
                tactics_stat: _c.tactics_stat,
                xp: _c.xp,
                kills: _c.kills,
                sorties: _c.sorties,
                rank: _c.rank,
                rank_idx: _c.rank_idx,
                is_ace: _c.is_ace,
                ace_perk: _c.ace_perk,
                is_alive: true,
                status: "ACTIVE",
                salary_daily: _c.salary_daily,
                signing_bonus: _cost,
                referral_discount: _disc,
                love_interest_info: variable_struct_get(_c, "love_interest"),
                friendship_info: variable_struct_get(_c, "friendships"),
                tier: _c.tier,
                preferred_chassis: variable_struct_get(_c, "preferred_chassis") ?? "GHA-07"
            };
            array_push(_hire_candidates, _cand);
        }
    }

    if (array_length(_hire_candidates) > 0) {
        facilities.available_hire_pilots = _hire_candidates;
        var _vance_in_roster = (array_get_index(_hired_ids, "pilot_terran_vance_starter") != -1);
        if (!_vance_in_roster) {
            for (var _vr = 0; _vr < array_length(facilities.roster_pilots); _vr++) {
                var _vrp = facilities.roster_pilots[_vr];
                if (is_struct(_vrp) && ((variable_struct_get(_vrp, "name") ?? "") == "Lt. Marcus Vance" || (variable_struct_get(_vrp, "id") ?? "") == "pilot_terran_vance_starter" || (variable_struct_get(_vrp, "character_id") ?? "") == "pilot_terran_vance_starter")) {
                    _vance_in_roster = true;
                    break;
                }
            }
        }
        var _vance_dead_or_ret = false;
        if (variable_struct_exists(facilities, "pmc_memorial_wall") && is_array(facilities.pmc_memorial_wall)) {
            for (var _vm = 0; _vm < array_length(facilities.pmc_memorial_wall); _vm++) {
                var _vme = facilities.pmc_memorial_wall[_vm];
                if (is_struct(_vme) && ((variable_struct_get(_vme, "id") ?? "") == "pilot_terran_vance_starter" || (variable_struct_get(_vme, "character_id") ?? "") == "pilot_terran_vance_starter" || (variable_struct_get(_vme, "name") ?? "") == "Lt. Marcus Vance")) {
                    _vance_dead_or_ret = true;
                    break;
                }
            }
        }
        if (!_vance_dead_or_ret && variable_instance_exists(_nem, "executed_list") && is_array(_nem.executed_list)) {
            if (array_get_index(_nem.executed_list, "pilot_terran_vance_starter") != -1) _vance_dead_or_ret = true;
        }
        if (!_vance_dead_or_ret && is_struct(_nem.characters_map) && variable_struct_exists(_nem.characters_map, "pilot_terran_vance_starter")) {
            var _vch = variable_struct_get(_nem.characters_map, "pilot_terran_vance_starter");
            if (is_struct(_vch) && (!(variable_struct_get(_vch, "is_alive") ?? true) || (variable_struct_get(_vch, "is_imprisoned") ?? false) || (variable_struct_get(_vch, "status") ?? "ACTIVE") == "KIA" || (variable_struct_get(_vch, "status") ?? "ACTIVE") == "RETIRED")) {
                _vance_dead_or_ret = true;
            }
        }
        var _vance_already_listed = false;
        for (var _va = 0; _va < array_length(facilities.available_hire_pilots); _va++) {
            var _vac = facilities.available_hire_pilots[_va];
            if (is_struct(_vac) && ((variable_struct_get(_vac, "id") ?? "") == "pilot_terran_vance_starter" || (variable_struct_get(_vac, "character_id") ?? "") == "pilot_terran_vance_starter")) {
                _vance_already_listed = true;
                break;
            }
        }
        if (!_vance_in_roster && !_vance_dead_or_ret && !_vance_already_listed) {
            array_insert(facilities.available_hire_pilots, 0, {
                id: "pilot_terran_vance_starter",
                character_id: "pilot_terran_vance_starter",
                name: "Lt. Marcus Vance",
                callsign: "VANGUARD-1",
                faction: "faction_terran",
                portrait: spr_portrait_commander_male,
                rank: "Lieutenant",
                rank_idx: 2,
                is_alive: true,
                status: "ACTIVE",
                accuracy: 88,
                reflexes: 75,
                gunnery: 88,
                reflex: 75,
                resolve: 95,
                morale: 95,
                combat_stat: 9,
                tactics_stat: 8,
                salary_daily: 220,
                signing_bonus: 35000,
                bonus_hire: 35000,
                kills: 3,
                sorties: 5,
                xp: 120,
                rank_perks: ["Quick Draw"],
                mutated_traits: [],
                background: "Veteran Terran armor lieutenant seeking an independent command after leaving Coalition service."
            });
        }
        show_debug_message("[obj_GameManager] Populated hiring market with " + string(array_length(facilities.available_hire_pilots)) + " varied-ability pilots from obj_NemesisManager.");
    }
};

// Attempt initial population if NemesisManager is already instantiated and initialized
if (instance_exists(obj_NemesisManager)) {
    var _nem_chk = instance_find(obj_NemesisManager, 0);
    if (_nem_chk != noone && variable_instance_exists(_nem_chk, "get_faction_pilots")) {
        populate_market_from_nemesis();
    }
}


// =============================================================================
// 13. Wave 2 Systems: Economy, Bonds, Subcontracts, Audits, Trauma, Endless & NG+
// =============================================================================
war_bond_portfolio = [];
subcontract_orders = [];
leaked_knockoff_blueprints = [];
black_market_auction = undefined;
archeotech_cores_inventory = [];
pending_foundry_audit = undefined;
active_squad_formation = "NONE";
post_victory_contract_mode = "";
antitrust_threat_pending = false;
endless_contracts_completed = 0;
active_mutators = [];
ng_plus_legacy_enabled = false;
ng_plus_generation = 0;
battle_attacked_factions = [];

ensure_wave2_state = function() {
    if (!variable_instance_exists(id, "war_bond_portfolio") || !is_array(war_bond_portfolio)) war_bond_portfolio = [];
    if (!variable_instance_exists(id, "subcontract_orders") || !is_array(subcontract_orders)) subcontract_orders = [];
    if (!variable_instance_exists(id, "leaked_knockoff_blueprints") || !is_array(leaked_knockoff_blueprints)) leaked_knockoff_blueprints = [];
    if (!variable_instance_exists(id, "black_market_auction")) black_market_auction = undefined;
    if (!variable_instance_exists(id, "archeotech_cores_inventory") || !is_array(archeotech_cores_inventory)) archeotech_cores_inventory = [];
    if (!variable_instance_exists(id, "pending_foundry_audit")) pending_foundry_audit = undefined;
    if (!variable_instance_exists(id, "active_squad_formation") || !is_string(active_squad_formation)) active_squad_formation = "NONE";
    if (!variable_instance_exists(id, "post_victory_contract_mode") || !is_string(post_victory_contract_mode)) post_victory_contract_mode = "";
    if (!variable_instance_exists(id, "antitrust_threat_pending")) antitrust_threat_pending = false;
    if (!variable_instance_exists(id, "endless_contracts_completed") || !is_numeric(endless_contracts_completed)) endless_contracts_completed = 0;
    if (!variable_instance_exists(id, "active_mutators") || !is_array(active_mutators)) active_mutators = [];
    if (!variable_instance_exists(id, "ng_plus_legacy_enabled")) ng_plus_legacy_enabled = false;
    if (!variable_instance_exists(id, "ng_plus_generation") || !is_numeric(ng_plus_generation)) ng_plus_generation = 0;
    if (!variable_instance_exists(id, "battle_attacked_factions") || !is_array(battle_attacked_factions)) battle_attacked_factions = [];

    if (variable_struct_exists(facilities, "roster_pilots") && is_array(facilities.roster_pilots)) {
        for (var _pi = 0; _pi < array_length(facilities.roster_pilots); _pi++) {
            var _rp = facilities.roster_pilots[_pi];
            if (is_struct(_rp)) {
                if (!variable_struct_exists(_rp, "combat_trauma_mode")) _rp.combat_trauma_mode = "";
                if (!variable_struct_exists(_rp, "trauma_rehab_turns")) _rp.trauma_rehab_turns = 0;
                if (!variable_struct_exists(_rp, "has_cyber_splice")) _rp.has_cyber_splice = false;
            }
        }
    }

    if (instance_exists(obj_FactionManager)) {
        var _fm = obj_FactionManager;
        if (!variable_instance_exists(_fm, "subcontract_arms_race_heat") || !is_struct(_fm.subcontract_arms_race_heat)) {
            _fm.subcontract_arms_race_heat = { faction_a: 0, faction_b: 0, faction_c: 0, faction_d: 0, faction_e: 0, faction_f: 0 };
        }
        if (variable_instance_exists(_fm, "mass_production_contracts") && is_struct(_fm.mass_production_contracts)) {
            var _fks = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
            for (var _fi = 0; _fi < array_length(_fks); _fi++) {
                var _fk = _fks[_fi];
                if (variable_struct_exists(_fm.mass_production_contracts, _fk)) {
                    var _mp = variable_struct_get(_fm.mass_production_contracts, _fk);
                    if (is_struct(_mp)) {
                        if (!variable_struct_exists(_mp, "corridor_integrity")) _mp.corridor_integrity = 100;
                        if (!variable_struct_exists(_mp, "smuggler_charter_active")) _mp.smuggler_charter_active = false;
                        if (!variable_struct_exists(_mp, "audit_cert_turns_left")) _mp.audit_cert_turns_left = 0;
                        if (!variable_struct_exists(_mp, "last_audit_turn")) _mp.last_audit_turn = 0;
                    }
                }
            }
        }
    }
};

// --- Pass J Helper: Derived Blueprint Heat Dispersion ---
scr_blueprint_calc_heat_dispersion = function(_bp) {
    if (!is_struct(_bp)) return 25.0;
    if (variable_struct_exists(_bp, "heat_dispersion") && is_numeric(_bp.heat_dispersion)) {
        return _bp.heat_dispersion;
    }
    var _al_id = variable_struct_get(_bp, "alloy_id") ?? "";
    if (_al_id != "" && variable_struct_exists(alloy_catalog, _al_id)) {
        var _al_entry = variable_struct_get(alloy_catalog, _al_id);
        if (is_struct(_al_entry) && variable_struct_exists(_al_entry, "thermal_rate") && is_numeric(_al_entry.thermal_rate)) {
            return _al_entry.thermal_rate;
        }
    }
    if (instance_exists(obj_BlueprintManager)) {
        var _bp_id = variable_struct_get(_bp, "id") ?? (variable_struct_get(_bp, "blueprint_id") ?? "");
        if (is_string(_bp_id) && _bp_id != "") {
            var _bm_bp = obj_BlueprintManager.get_blueprint(_bp_id);
            if (is_struct(_bm_bp) && variable_struct_exists(_bm_bp, "heat_dispersion_rate") && is_numeric(_bm_bp.heat_dispersion_rate)) {
                return _bm_bp.heat_dispersion_rate;
            }
        }
    }
    return 25.0;
};

// --- Pass H: War Bonds & Collapse Shorts ---
buy_war_bond = function(_fid, _kind = "WAR_BOND", _principal_cr = 50000) {
    ensure_wave2_state();
    if (_kind != "WAR_BOND" && _kind != "COLLAPSE_SHORT") return false;
    var _amt = (_kind == "COLLAPSE_SHORT") ? 30000 : _principal_cr;
    if (_kind == "WAR_BOND" && _amt != 25000 && _amt != 50000 && _amt != 100000) return false;
    if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "war_demographics")) {
        if (!variable_struct_exists(obj_FactionManager.war_demographics, _fid)) return false;
        var _wd = variable_struct_get(obj_FactionManager.war_demographics, _fid);
        if (is_struct(_wd) && (variable_struct_get(_wd, "capitulated") ?? false)) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("MARKET CLOSED: Faction already capitulated!", c_red);
            return false;
        }
    }
    if (!spend_funds(_amt)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("INSUFFICIENT FUNDS (" + string(_amt) + " Cr required)!", c_red);
        return false;
    }
    var _turns = (_kind == "WAR_BOND") ? 5 : 6;
    var _bond = {
        bond_id: "bond_" + _fid + "_t" + string(current_turn) + "_" + string(irandom(9999)),
        faction_id: _fid,
        kind: _kind,
        principal_cr: _amt,
        coupon_rate_base: 0.04,
        issued_turn: current_turn,
        maturity_turn: current_turn + _turns,
        turns_remaining: _turns,
        coupon_void_this_turn: false,
        status: "ACTIVE"
    };
    array_push(war_bond_portfolio, _bond);
    var _lbl = (_kind == "WAR_BOND") ? "5T Sovereign War Bond" : "6T Collapse Short";
    array_push(last_turn_events, "* BOND MARKET: Purchased " + _lbl + " on " + string_upper(_fid) + " (" + string(_amt) + " Cr).");
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("PURCHASED: " + _lbl + " (" + string(_amt) + " Cr)", c_lime);
    }
    return true;
};

flag_bond_conflict_of_interest = function(_fid) {
    ensure_wave2_state();
    if (!is_string(_fid) || _fid == "") return false;
    var _already_attacked = (array_get_index(battle_attacked_factions, _fid) != -1);
    if (!_already_attacked) array_push(battle_attacked_factions, _fid);

    var _triggered = false;
    for (var _bi = 0; _bi < array_length(war_bond_portfolio); _bi++) {
        var _b = war_bond_portfolio[_bi];
        if (is_struct(_b) && _b.status == "ACTIVE" && _b.kind == "WAR_BOND" && _b.faction_id == _fid) {
            if (!(_b.coupon_void_this_turn ?? false)) {
                _b.coupon_void_this_turn = true;
                _triggered = true;
            }
        }
    }
    if (_triggered && !_already_attacked) {
        if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing(_fid, -12);
        array_push(last_turn_events, "! BOND DEFAULT: CONFLICT OF INTEREST - Attacked " + string_upper(_fid) + " while holding active War Bonds (-12 Standing, coupon voided)!");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("BOND CONFLICT OF INTEREST: -12 Standing & Coupon Voided!", c_red);
        }
    }
    return _triggered;
};

tick_war_bonds = function() {
    ensure_wave2_state();
    if (!instance_exists(obj_FactionManager)) {
        battle_attacked_factions = [];
        return;
    }
    var _fm = obj_FactionManager;
    for (var _bi = 0; _bi < array_length(war_bond_portfolio); _bi++) {
        var _b = war_bond_portfolio[_bi];
        if (!is_struct(_b) || _b.status != "ACTIVE") continue;
        var _fid = _b.faction_id;
        var _wd = variable_struct_exists(_fm.war_demographics, _fid) ? variable_struct_get(_fm.war_demographics, _fid) : undefined;
        var _is_cap = is_struct(_wd) ? (variable_struct_get(_wd, "capitulated") ?? false) : false;

        if (_b.kind == "WAR_BOND") {
            if (_is_cap) {
                _b.status = "DEFAULTED";
                array_push(last_turn_events, "! BOND DEFAULT: " + string_upper(_fid) + " capitulated - Sovereign War Bond wiped out!");
                continue;
            }
            var _attacked_now = (array_get_index(battle_attacked_factions, _fid) != -1);
            var _voided = (_b.coupon_void_this_turn ?? false) || _attacked_now;
            if (_attacked_now && !(_b.coupon_void_this_turn ?? false)) {
                _fm.modify_standing(_fid, -12);
                array_push(last_turn_events, "! BOND DEFAULT: CONFLICT OF INTEREST - Attacked " + string_upper(_fid) + " (-12 Standing, coupon voided)!");
            }
            _b.coupon_void_this_turn = false;
            if (_voided) {
                array_push(last_turn_events, "! WAR BOND COUPON VOIDED (" + string_upper(_fid) + "): Conflict of interest penalty.");
            } else {
                var _ws = is_struct(_wd) ? (variable_struct_get(_wd, "war_score") ?? 20) : 20;
                var _we = is_struct(_wd) ? (variable_struct_get(_wd, "war_exhaustion") ?? 0) : 0;
                var _coupon = max(0, floor(_b.principal_cr * (0.04 + 0.002 * _ws) * (1.0 - 0.35 * (_we / 100.0))));
                add_funds(_coupon);
                array_push(last_turn_events, "* WAR BOND COUPON (" + string_upper(_fid) + "): +" + string(_coupon) + " Cr");
            }
            _b.turns_remaining -= 1;
            if (_b.turns_remaining <= 0) {
                add_funds(_b.principal_cr);
                _b.status = "MATURED";
                array_push(last_turn_events, "* WAR BOND MATURED (" + string_upper(_fid) + "): +" + string(_b.principal_cr) + " Cr principal refunded!");
            }
        } else if (_b.kind == "COLLAPSE_SHORT") {
            if (_is_cap) {
                var _payout = floor(_b.principal_cr * 2.40);
                add_funds(_payout);
                _b.status = "MATURED";
                array_push(last_turn_events, "* COLLAPSE SHORT PAID (" + string_upper(_fid) + "): +" + string(_payout) + " Cr (2.4x capitulation payout)!");
            } else {
                _b.turns_remaining -= 1;
                if (_b.turns_remaining <= 0) {
                    _b.status = "DEFAULTED";
                    array_push(last_turn_events, "* COLLAPSE SHORT EXPIRED (" + string_upper(_fid) + "): Faction survived -> 0 Cr return.");
                }
            }
        }
    }
    battle_attacked_factions = [];
};

// --- Pass H: Allied Sub-Contracting Cartels ---
can_subcontract_order = function(_bp_idx, _fid) {
    ensure_wave2_state();
    if (!is_array(certified_blueprints) || _bp_idx < 0 || _bp_idx >= array_length(certified_blueprints)) return false;
    if (!instance_exists(obj_FactionManager)) return false;
    var _std = obj_FactionManager.get_standing(_fid);
    var _emb = obj_FactionManager.is_faction_embargoed(_fid);
    if (_emb) return false;
    if (_fid != "faction_c" && _std < 15) return false;

    var _bp = certified_blueprints[_bp_idx];
    if (is_unique_flagship_blueprint(_bp)) return false;
    var _cost_cr = floor((variable_struct_get(_bp, "cost_cr") ?? 65000) * 1.22);
    var _al_id = variable_struct_get(_bp, "alloy_id") ?? "alloy_vanguard_comp";
    var _al_req = max(1, variable_struct_get(_bp, "alloy_req") ?? 3);
    return (funds >= _cost_cr && get_alloy(_al_id) >= _al_req);
};

create_subcontract_order = function(_bp_idx, _fid, _base_days = 4) {
    ensure_wave2_state();
    if (is_array(certified_blueprints) && _bp_idx >= 0 && _bp_idx < array_length(certified_blueprints) && is_unique_flagship_blueprint(certified_blueprints[_bp_idx])) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("UNIQUE 1-OF-1 FLAGSHIP: Cannot be outsourced!", c_red);
        return false;
    }
    if (!can_subcontract_order(_bp_idx, _fid)) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("SUBCONTRACT DENIED: Check Faction Standing (>=15), Embargo, Credits (+22%) & Alloys!", c_red);
        return false;
    }
    var _bp = certified_blueprints[_bp_idx];
    var _cost_cr = floor((variable_struct_get(_bp, "cost_cr") ?? 65000) * 1.22);
    var _al_id = variable_struct_get(_bp, "alloy_id") ?? "alloy_vanguard_comp";
    var _al_req = variable_struct_get(_bp, "alloy_req") ?? 3;
    spend_funds(_cost_cr);
    spend_alloy(_al_id, _al_req);

    var _days = max(2, ceil(_base_days * 0.50));
    var _std = instance_exists(obj_FactionManager) ? obj_FactionManager.get_standing(_fid) : 0;
    var _pen = (_std >= 40) ? 0.0 : 0.05;
    var _heat = scr_blueprint_calc_heat_dispersion(_bp);
    var _order = {
        order_id: "sub_t" + string(current_turn) + "_" + string(array_length(subcontract_orders) + 1) + "_" + string(irandom(999)),
        faction_id: _fid,
        blueprint_id: variable_struct_get(_bp, "id") ?? ("bp_cert_" + string(_bp_idx + 1)),
        unit_name: (variable_struct_get(_bp, "name") ?? "PMC Frame") + " [CARTEL]",
        days_remaining: _days,
        total_days: _days,
        cost_paid_cr: _cost_cr,
        alloy_id: _al_id,
        alloy_req: _al_req,
        integrity_penalty_pct: _pen,
        armor_rating: variable_struct_get(_bp, "armor_rating") ?? 800,
        net_power: variable_struct_get(_bp, "net_power") ?? 12,
        boost_speed: variable_struct_get(_bp, "boost_speed") ?? 50,
        total_mass: variable_struct_get(_bp, "total_mass") ?? 75,
        combat_rating: variable_struct_get(_bp, "combat_rating") ?? 400,
        weight_class: variable_struct_get(_bp, "weight_class") ?? "MEDIUM MAINSTAY",
        grade: variable_struct_get(_bp, "grade") ?? "C",
        is_masterwork: variable_struct_get(_bp, "is_masterwork") ?? false,
        sprite_asset: variable_struct_get(_bp, "sprite_asset") ?? spr_ms_pmc_aegis_visor,
        paint_id: variable_struct_get(_bp, "paint_id") ?? "paint_alloy",
        custom_paint_color: variable_struct_get(_bp, "custom_paint_color") ?? -1,
        primary_wpn_id: variable_struct_get(_bp, "primary_wpn_id") ?? "wp_starter_mg_90",
        melee_wpn_id: variable_struct_get(_bp, "melee_wpn_id") ?? "wp_heat_hawk",
        weapon_overlay_primary: string(variable_struct_get(_bp, "weapon_overlay_primary") ?? ""),
        weapon_overlay_secondary: string(variable_struct_get(_bp, "weapon_overlay_secondary") ?? ""),
        alloy_accent_idx: is_numeric(variable_struct_get(_bp, "alloy_accent_idx")) ? _bp.alloy_accent_idx : scr_resolve_alloy_accent_index(_al_id),
        tier_crest_idx: is_numeric(variable_struct_get(_bp, "tier_crest_idx")) ? _bp.tier_crest_idx : scr_resolve_quality_crest_index(string(variable_struct_get(_bp, "grade") ?? "C")),
        bonuses: variable_struct_get(_bp, "bonuses") ?? {},
        part_composition: variable_struct_get(_bp, "part_composition") ?? {},
        heat_dispersion: _heat,
        leak_risk_pct: 12,
        leaked: false
    };
    array_push(subcontract_orders, _order);
    array_push(last_turn_events, "* SUBCONTRACT ORDERED: " + _order.unit_name + " via " + string_upper(_fid) + " (" + string(_days) + " turns, -" + string(_cost_cr) + " Cr).");
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("SUBCONTRACT LAUNCHED: " + _order.unit_name + " (" + string(_days) + "T)!", c_lime);
    }
    return true;
};

tick_subcontracts = function() {
    ensure_wave2_state();
    for (var _si = array_length(subcontract_orders) - 1; _si >= 0; _si--) {
        var _ord = subcontract_orders[_si];
        if (!is_struct(_ord)) { array_delete(subcontract_orders, _si, 1); continue; }

        // +8 Arms Race Heat per turn
        if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "subcontract_arms_race_heat")) {
            var _hr = obj_FactionManager.subcontract_arms_race_heat;
            if (is_struct(_hr) && variable_struct_exists(_hr, _ord.faction_id)) {
                var _cur_h = variable_struct_get(_hr, _ord.faction_id) ?? 0;
                variable_struct_set(_hr, _ord.faction_id, min(40, _cur_h + 8));
            }
        }

        // 12%/turn Espionage Leak -> 2-arg weakness intel + knockoff rival pool
        if (!(_ord.leaked ?? false) && random(1.0) < 0.12) {
            _ord.leaked = true;
            register_exported_blueprint_weakness(_ord.blueprint_id, _ord.unit_name);
            var _dup_ko = false;
            for (var _ki = 0; _ki < array_length(leaked_knockoff_blueprints); _ki++) {
                var _ke = leaked_knockoff_blueprints[_ki];
                if (_ke.blueprint_id == _ord.blueprint_id && _ke.leaker_faction_id == _ord.faction_id) {
                    _dup_ko = true;
                    break;
                }
            }
            if (!_dup_ko) {
                array_push(leaked_knockoff_blueprints, {
                    blueprint_id: _ord.blueprint_id,
                    blueprint_name: _ord.unit_name,
                    leaker_faction_id: _ord.faction_id,
                    alloy_id: _ord.alloy_id,
                    quality_grade: _ord.grade,
                    part_composition: _ord.part_composition,
                    armor_rating: _ord.armor_rating,
                    net_power: _ord.net_power,
                    combat_rating: _ord.combat_rating,
                    primary_wpn_id: _ord.primary_wpn_id,
                    melee_wpn_id: _ord.melee_wpn_id,
                    weapon_overlay_primary: string(variable_struct_get(_ord, "weapon_overlay_primary") ?? ""),
                    weapon_overlay_secondary: string(variable_struct_get(_ord, "weapon_overlay_secondary") ?? ""),
                    alloy_accent_idx: is_numeric(variable_struct_get(_ord, "alloy_accent_idx")) ? _ord.alloy_accent_idx : scr_resolve_alloy_accent_index(_ord.alloy_id),
                    tier_crest_idx: is_numeric(variable_struct_get(_ord, "tier_crest_idx")) ? _ord.tier_crest_idx : scr_resolve_quality_crest_index(_ord.grade),
                    sprite_asset: _ord.sprite_asset,
                    leaked_turn: current_turn
                });
            }
            array_push(last_turn_events, "! [ESPIONAGE LEAK]: " + string_upper(_ord.faction_id) + " leaked " + _ord.unit_name + " schematics! Rivals gained +15% Crit/+20% AP intel & knockoff frames!");
            if (instance_exists(obj_HQTerminal) && variable_instance_exists(obj_HQTerminal, "alerts_feed") && is_array(obj_HQTerminal.alerts_feed)) {
                array_insert(obj_HQTerminal.alerts_feed, 0, "[ESPIONAGE LEAK]: " + string_upper(_ord.faction_id) + " CLONED " + string_upper(_ord.unit_name) + " INTO RIVAL KNOCKOFF POOL!");
                if (array_length(obj_HQTerminal.alerts_feed) > 10) array_pop(obj_HQTerminal.alerts_feed);
                obj_HQTerminal.alert_index = 0;
            }
        }

        _ord.days_remaining -= 1;
        if (_ord.days_remaining <= 0) {
            var _final_armor = floor(_ord.armor_rating * (1.0 - (_ord.integrity_penalty_pct ?? 0.0)));
            var _b = _ord.bonuses ?? {};
            var _new_mech = {
                id: "mech_sub_" + string(current_turn) + "_" + string(irandom(99999)),
                blueprint_id: _ord.blueprint_id,
                callsign: _ord.unit_name,
                name: _ord.unit_name,
                class: _ord.weight_class,
                weight_class: _ord.weight_class,
                sprite_asset: _ord.sprite_asset,
                alloy_id: _ord.alloy_id,
                paint_id: _ord.paint_id,
                custom_paint_color: _ord.custom_paint_color,
                quality_grade: _ord.grade,
                is_masterwork: _ord.is_masterwork,
                is_custom_ace: false,
                assigned_pilot: "Unassigned",
                assigned_pilot_id: "",
                status: "READY",
                current_condition_pct: 1.0,
                armor_rating: _final_armor,
                power_output: _ord.net_power,
                heat_dispersion: _ord.heat_dispersion,
                speed: _ord.boost_speed,
                weight_tonnes: _ord.total_mass,
                combat_rating: _ord.combat_rating,
                weapons: [_ord.primary_wpn_id, _ord.melee_wpn_id],
                move_bonus: variable_struct_get(_b, "move_bonus") ?? 0,
                sensor_acc_bonus: variable_struct_get(_b, "acc_bonus") ?? 0,
                reactor_ap_bonus: variable_struct_get(_b, "ap_bonus") ?? 0,
                wpn_dmg_bonus: (variable_struct_get(_b, "dmg_pct") ?? 0) / 100.0,
                part_composition: _ord.part_composition,
                combat_pedigree: { sorties_deployed: 0, sorties_survived: 0, confirmed_kills: 0, ace_kills: 0, damage_mitigated: 0, pedigree_rating: "CARTEL-BUILT", telemetry_bonus: 0.0 }
            };
            array_push(inventory.deployable_mechs, _new_mech);
            if (array_length(selected_sortie_indices) < 4) array_push(selected_sortie_indices, array_length(inventory.deployable_mechs) - 1);
            sync_sortie_ids();
            array_push(last_turn_events, "* SUBCONTRACT DELIVERED: " + _ord.unit_name + " transferred to Hangar!");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("SUBCONTRACT READY: " + _ord.unit_name + " delivered!", c_lime);
            }
            array_delete(subcontract_orders, _si, 1);
        }
    }
};

// --- Pass H: Black-Market Salvage Auctions ---
roll_black_market_auction = function() {
    ensure_wave2_state();
    if (is_struct(black_market_auction)) return black_market_auction;
    var _lot_pick = irandom(2);
    var _lot_type = "ACE_PART";
    var _lot_name = "Osmium-Lined Rail Barrel";
    var _reserve = 35000;
    var _dop_id = "mat_076_os";
    var _dop_qty = 2;
    var _stats_hook = { armor_bonus: 120, power_output: 0, heat_dispersion: 6.0, alloy_cost: 3, dmg_pct: 0.16, acc_bonus: 8, bonus_lbl: "+16% WPN DMG / +8 ACC / +120 ARM" };

    if (_lot_pick == 0) {
        var _ace_roll = irandom(2);
        if (_ace_roll == 1) {
            _lot_name = "Tachyon Capacitor Bank";
            _reserve = 38000;
            _stats_hook = { armor_bonus: 60, power_output: 8, heat_dispersion: 8.0, alloy_cost: 3, dmg_pct: 0.22, acc_bonus: 6, bonus_lbl: "+22% WPN DMG / +6 ACC / +60 ARM" };
        } else if (_ace_roll == 2) {
            _lot_name = "Zero-G Gyro Stabilizer";
            _reserve = 34000;
            _stats_hook = { armor_bonus: 140, power_output: 0, heat_dispersion: 5.0, alloy_cost: 3, dmg_pct: 0.08, acc_bonus: 16, bonus_lbl: "+16 ACC / +140 ARM / +8% DMG" };
        }
    } else if (_lot_pick == 1) {
        _lot_type = "RARE_DOPANT";
        _dop_id = choose("mat_076_os", "mat_002_he", "mat_060_nd");
        var _d_lbl = (_dop_id == "mat_076_os") ? "2x Osmium-76 (Os)" : ((_dop_id == "mat_002_he") ? "2x Helium-3 (He)" : "2x Neodymium-60 (Nd)");
        _lot_name = "Rare Dopant Cache (" + _d_lbl + ")";
        _reserve = 28000;
        _stats_hook = { armor_bonus: 0, power_output: 0, heat_dispersion: 0.0, alloy_cost: 0 };
    } else if (_lot_pick == 2) {
        _lot_type = "ARCHEOTECH_CORE";
        _lot_name = "Pre-War Archeotech Fusion Core";
        _reserve = 55000;
        _stats_hook = { armor_bonus: 150, power_output: 15, heat_dispersion: 12.0, alloy_cost: 4 };
    }

    black_market_auction = {
        auction_id: "auc_t" + string(current_turn) + "_" + string(irandom(999)),
        lot_type: _lot_type,
        lot_name: _lot_name,
        dopant_id: _dop_id,
        dopant_qty: _dop_qty,
        stats_hook: _stats_hook,
        base_reserve_cr: _reserve,
        current_bid_cr: _reserve,
        high_bidder: "",
        turns_left: 2
    };

    ensure_command_feed();
    var _auc_card = {
        type: "AUCTION",
        auction_id: black_market_auction.auction_id,
        title: "SHADOW AUCTION: " + _lot_name,
        subtitle: "Current Bid: " + string(_reserve) + " Cr | +10k Increment",
        turns_left: 2,
        completed: false
    };
    if (array_length(command_feed) >= 4) command_feed[3] = _auc_card;
    else array_push(command_feed, _auc_card);

    array_push(last_turn_events, "* BLACK-MARKET AUCTION LIVE: " + _lot_name + " (Reserve " + string(_reserve) + " Cr, 2T)!");
    return black_market_auction;
};

place_auction_bid = function() {
    ensure_wave2_state();
    if (!is_struct(black_market_auction) || black_market_auction.turns_left <= 0) return false;
    var _next_bid = black_market_auction.current_bid_cr + 10000;
    if (funds < _next_bid) {
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NEED " + string(_next_bid) + " Cr TO PLACE BID!", c_red);
        return false;
    }
    var _prev_bidder = black_market_auction.high_bidder;
    black_market_auction.current_bid_cr = _next_bid;
    black_market_auction.high_bidder = "pmc";

    if (_prev_bidder != "" && _prev_bidder != "pmc" && _next_bid >= floor(black_market_auction.base_reserve_cr * 1.40)) {
        if (instance_exists(obj_FactionManager)) obj_FactionManager.modify_standing(_prev_bidder, -5);
        array_push(last_turn_events, "! OUTBID AT SHADOW AUCTION: " + string_upper(_prev_bidder) + " resented your aggressive bid (-5 Standing).");
    }
    if (array_length(command_feed) >= 4 && is_struct(command_feed[3])) {
        command_feed[3].subtitle = "High Bid: " + string(_next_bid) + " Cr (PMC)";
    }
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("BID PLACED: " + string(_next_bid) + " Cr on " + black_market_auction.lot_name, c_yellow);
    }
    return true;
};

tick_black_market_auction = function() {
    ensure_wave2_state();
    if (is_undefined(black_market_auction)) {
        if (current_turn % 4 == 0) {
            roll_black_market_auction();
        }
        return;
    }

    // AI Superpower Counter-Bidding (Doc 70 AI_MaxBid formula; skipped on final turn so player cannot be sniped without response)
    if (black_market_auction.turns_left > 1 && instance_exists(obj_FactionManager)) {
        var _fm = obj_FactionManager;
        var _f_cands = ["faction_a", "faction_b", "faction_c", "faction_d"];
        for (var _fi = 0; _fi < array_length(_f_cands); _fi++) {
            var _fid = _f_cands[_fi];
            if (_fm.is_faction_embargoed(_fid)) continue;
            var _wd = variable_struct_exists(_fm.war_demographics, _fid) ? variable_struct_get(_fm.war_demographics, _fid) : undefined;
            if (is_struct(_wd) && (variable_struct_get(_wd, "capitulated") ?? false)) continue;
            var _ar_idx = (variable_instance_exists(_fm, "arms_race_state") && variable_struct_exists(_fm.arms_race_state, _fid)) ? (variable_struct_get(_fm.arms_race_state, _fid).index ?? 50) : 50;
            var _we = is_struct(_wd) ? (variable_struct_get(_wd, "war_exhaustion") ?? 0) : 0;
            var _ai_max = floor(black_market_auction.base_reserve_cr * (1.05 + (_ar_idx / 140.0) - 0.30 * (_we / 100.0)));
            if (black_market_auction.high_bidder != _fid && _ai_max >= black_market_auction.current_bid_cr + 10000 && random(1.0) < 0.65) {
                black_market_auction.current_bid_cr += 10000;
                black_market_auction.high_bidder = _fid;
                array_push(last_turn_events, "* SHADOW AUCTION COUNTER-BID: " + string_upper(_fid) + " bid " + string(black_market_auction.current_bid_cr) + " Cr!");
            }
        }
    }

    black_market_auction.turns_left -= 1;
    if (array_length(command_feed) >= 4 && is_struct(command_feed[3])) {
        command_feed[3].turns_left = black_market_auction.turns_left;
        command_feed[3].subtitle = "High Bid: " + string(black_market_auction.current_bid_cr) + " Cr (" + string_upper(black_market_auction.high_bidder != "" ? black_market_auction.high_bidder : "OPEN") + ")";
    }

    if (black_market_auction.turns_left <= 0) {
        if (black_market_auction.high_bidder == "pmc") {
            if (spend_funds(black_market_auction.current_bid_cr)) {
                var _lt = black_market_auction.lot_type;
                if (_lt == "ACE_PART") {
                    var _sh = black_market_auction.stats_hook;
                    array_push(salvaged_ace_parts, {
                        id: "ace_auc_" + string(current_turn) + "_" + string(array_length(salvaged_ace_parts) + 1),
                        name: black_market_auction.lot_name,
                        bonus_lbl: variable_struct_get(_sh, "bonus_lbl") ?? "+16% WPN DMG / +120 ARM",
                        source_ace: "Shadow Auction",
                        faction_id: "faction_c",
                        chassis_origin: "Black-Market Lot",
                        dmg_pct: variable_struct_get(_sh, "dmg_pct") ?? 0.16,
                        acc_bonus: variable_struct_get(_sh, "acc_bonus") ?? 8,
                        armor_bonus: variable_struct_get(_sh, "armor_bonus") ?? 120,
                        equipped_mech_id: ""
                    });
                } else if (_lt == "RARE_DOPANT") {
                    add_raw_material(black_market_auction.dopant_id, black_market_auction.dopant_qty);
                } else if (_lt == "ARCHEOTECH_CORE") {
                    array_push(archeotech_cores_inventory, {
                        id: "core_auc_" + string(current_turn) + "_" + string(array_length(archeotech_cores_inventory) + 1),
                        name: black_market_auction.lot_name,
                        net_power: 15,
                        heat_dispersion: 12.0,
                        alloy_cost: 4,
                        armor_bonus: 150,
                        installed_mech_id: ""
                    });
                }
                array_push(last_turn_events, "* SHADOW AUCTION WON: Acquired " + black_market_auction.lot_name + " for " + string(black_market_auction.current_bid_cr) + " Cr!");
                if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("AUCTION WON: " + black_market_auction.lot_name + "!", c_lime);
            } else {
                array_push(last_turn_events, "! SHADOW AUCTION FORFEIT: Insufficient funds to settle " + black_market_auction.lot_name + ".");
            }
        } else {
            array_push(last_turn_events, "* SHADOW AUCTION CLOSED: " + black_market_auction.lot_name + " sold to " + string_upper(black_market_auction.high_bidder != "" ? black_market_auction.high_bidder : "RIVAL BROKER") + ".");
        }
        black_market_auction = undefined;
        if (array_length(command_feed) >= 4 && is_struct(command_feed[3]) && command_feed[3].type == "AUCTION") {
            array_delete(command_feed, 3, 1);
        }
    }
};

install_archeotech_core = function(_core_idx, _mech_idx) {
    ensure_wave2_state();
    if (_core_idx < 0 || _core_idx >= array_length(archeotech_cores_inventory)) return false;
    if (!variable_struct_exists(inventory, "deployable_mechs") || _mech_idx < 0 || _mech_idx >= array_length(inventory.deployable_mechs)) return false;
    var _core = archeotech_cores_inventory[_core_idx];
    var _mc = inventory.deployable_mechs[_mech_idx];
    if (_core.installed_mech_id != "") return false;
    var _al_id = variable_struct_get(_mc, "alloy_id") ?? "alloy_vanguard_comp";
    var _cost_al = _core.alloy_cost ?? 4;
    if (!spend_alloy(_al_id, _cost_al)) {
        if (!spend_alloy("alloy_vanguard_comp", _cost_al)) return false;
    }
    _core.installed_mech_id = _mc.id;
    _mc.power_output = (variable_struct_get(_mc, "power_output") ?? 12) + (_core.net_power ?? 15);
    _mc.heat_dispersion = (variable_struct_get(_mc, "heat_dispersion") ?? 25.0) + (_core.heat_dispersion ?? 12.0);
    _mc.armor_rating = (variable_struct_get(_mc, "armor_rating") ?? 700) + (_core.armor_bonus ?? 150);
    _mc.archeotech_core_installed = _core.name;
    return true;
};

// --- Pass J: 8-Turn Foundry Compliance Audits ---
evaluate_foundry_audit = function() {
    ensure_wave2_state();
    if (!is_undefined(pending_foundry_audit) || !instance_exists(obj_FactionManager)) return false;
    var _fm = obj_FactionManager;
    var _fks = ["faction_a", "faction_b", "faction_c", "faction_d", "faction_e", "faction_f"];
    for (var _fi = 0; _fi < array_length(_fks); _fi++) {
        var _fid = _fks[_fi];
        if (!variable_struct_exists(_fm.mass_production_contracts, _fid)) continue;
        var _mp = variable_struct_get(_fm.mass_production_contracts, _fid);
        if (!is_struct(_mp) || !_mp.replaced) continue;
        var _stg = variable_struct_get(_mp, "adoption_stage") ?? "MATURE";
        if (_stg != "ROLLOUT" && _stg != "MATURE") continue;
        var _last_t = variable_struct_get(_mp, "last_audit_turn") ?? 0;
        if (current_turn - _last_t < 8) continue;

        _mp.last_audit_turn = current_turn;
        var _bp = undefined;
        if (is_array(certified_blueprints) && array_length(certified_blueprints) > 0) {
            for (var _bi = 0; _bi < array_length(certified_blueprints); _bi++) {
                if (certified_blueprints[_bi].id == _mp.replacement_blueprint_id) {
                    _bp = certified_blueprints[_bi];
                    break;
                }
            }
            if (is_undefined(_bp)) _bp = certified_blueprints[0];
        }
        if (is_undefined(_bp)) {
            _bp = {
                id: _mp.replacement_blueprint_id,
                name: _mp.replacement_name,
                armor_rating: round((_mp.req_armor ?? 150) * 4.5),
                net_power: _mp.req_power ?? 10,
                alloy_id: "alloy_vanguard_comp",
                alloy_req: 3
            };
        }

        var _bp_arm = variable_struct_get(_bp, "armor_rating") ?? 0;
        var _bp_pwr = variable_struct_get(_bp, "net_power") ?? (variable_struct_get(_bp, "power_output") ?? 0);
        var _bp_heat = scr_blueprint_calc_heat_dispersion(_bp);
        var _bp_al = variable_struct_get(_bp, "alloy_id") ?? "alloy_vanguard_comp";
        var _bp_al_req = variable_struct_get(_bp, "alloy_req") ?? 3;
        var _req_arm = round((_mp.req_armor ?? 150) * 4.5);
        var _req_pwr = _mp.req_power ?? 10;
        var _req_heat = 25.0;
        var _ctier = variable_struct_exists(facilities, "crucible_tier") ? facilities.crucible_tier : 1;
        var _al_ok = is_alloy_unlocked(_bp_al) && (_ctier >= 1) && (_bp_al_req >= 1);
        var _passed = (_bp_arm >= _req_arm) && (_bp_pwr >= _req_pwr) && (_bp_heat >= _req_heat) && _al_ok;

        pending_foundry_audit = {
            faction_id: _fid,
            faction_name: _mp.faction_name,
            blueprint_name: variable_struct_get(_bp, "name") ?? _mp.replacement_name,
            armor_actual: _bp_arm,
            req_armor_integrity: _req_arm,
            power_actual: _bp_pwr,
            req_net_power: _req_pwr,
            heat_actual: _bp_heat,
            req_heat_dispersion: _req_heat,
            alloy_id: _bp_al,
            req_alloy_req: _bp_al_req,
            alloy_ok: _al_ok,
            passed_spec: _passed,
            fine_cr: 65000
        };
        array_push(last_turn_events, "! FOUNDRY COMPLIANCE AUDIT: " + _mp.faction_name + " inspectors reviewing " + pending_foundry_audit.blueprint_name + "!");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("COMPLIANCE AUDIT: " + _mp.faction_name + " tribunal convened!", c_orange);
        }
        return true;
    }
    return false;
};

resolve_foundry_audit = function(_action) {
    ensure_wave2_state();
    if (is_undefined(pending_foundry_audit) || !is_struct(pending_foundry_audit)) return false;
    var _au = pending_foundry_audit;
    var _fm = instance_exists(obj_FactionManager) ? obj_FactionManager : undefined;
    var _mp = (!is_undefined(_fm) && variable_struct_exists(_fm.mass_production_contracts, _au.faction_id)) ? variable_struct_get(_fm.mass_production_contracts, _au.faction_id) : undefined;

    if (_action == "CERTIFY_PASS" || _action == "PASS") {
        if (!_au.passed_spec) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("SPECS FAILED AUDIT! Pay fine or Falsify Telemetry (SIGINT 3+).", c_red);
            return false;
        }
        if (!is_undefined(_mp)) _mp.audit_cert_turns_left = 5;
        if (!is_undefined(_fm)) _fm.modify_standing(_au.faction_id, 6);
        array_push(last_turn_events, "* ISO-MIL SPEC CERTIFIED (" + _au.faction_name + "): +10% Royalty buff (5 turns), +6 Standing!");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("AUDIT PASSED: +10% Royalties (5T) & +6 Standing!", c_lime);
        pending_foundry_audit = undefined;
        return true;
    } else if (_action == "ACCEPT_FINE" || _action == "FINE") {
        funds = max(0, funds - _au.fine_cr);
        if (!is_undefined(_fm)) _fm.modify_standing(_au.faction_id, -18);
        array_push(last_turn_events, "! AUDIT RECALL FINE (" + _au.faction_name + "): -" + string(_au.fine_cr) + " Cr, -18 Standing!");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("RECALL FINE PAID: -" + string(_au.fine_cr) + " Cr & -18 Standing.", c_orange);
        pending_foundry_audit = undefined;
        return true;
    } else if (_action == "FALSIFY_TELEMETRY") {
        var _sig = variable_struct_exists(flagship, "upgrades") ? (flagship.upgrades.sigint_tier ?? 1) : 1;
        if (_sig < 3) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("REQUIRES SIGINT TIER 3+ TO FALSIFY TELEMETRY!", c_red);
            return false;
        }
        var _chance = clamp(65 + (_sig * 5), 0, 95);
        if (irandom(99) < _chance) {
            if (!is_undefined(_mp)) _mp.audit_cert_turns_left = 5;
            if (!is_undefined(_fm)) _fm.modify_standing(_au.faction_id, 6);
            array_push(last_turn_events, "* TELEMETRY FALSIFIED (" + _au.faction_name + "): Passed audit (+10% Royalties 5T, +6 Standing)!");
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("TELEMETRY FALSIFIED: Audit cleared (+10% Royalties)!", c_lime);
        } else {
            funds = max(0, funds - 130000);
            if (!is_undefined(_fm)) {
                _fm.modify_standing(_au.faction_id, -25);
                if (variable_instance_exists(_fm, "arms_race_state") && variable_struct_exists(_fm.arms_race_state, _au.faction_id)) {
                    var _ar = variable_struct_get(_fm.arms_race_state, _au.faction_id);
                    _ar.embargo = true;
                    _ar.ultimatum_turns = 3;
                    _ar.ultimatum_reason = "Falsified Audit Telemetry";
                }
            }
            array_push(last_turn_events, "! AUDIT FALSIFICATION EXPOSED (" + _au.faction_name + "): -130,000 Cr fine & 3-turn Trade Embargo Ultimatum!");
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("FALSIFICATION EXPOSED! -130k Cr & EMBARGO!", c_red);
        }
        pending_foundry_audit = undefined;
        return true;
    }
    return false;
};

// --- Pass L: Medbay Trauma Counseling & Zaibatsu Cyber-Splice ---
treat_pilot_trauma = function(_pilot_idx, _mode = "COUNSEL") {
    ensure_wave2_state();
    if (!variable_struct_exists(facilities, "roster_pilots") || _pilot_idx < 0 || _pilot_idx >= array_length(facilities.roster_pilots)) return false;
    var _plt = facilities.roster_pilots[_pilot_idx];
    scr_pilot_ensure_stats(_plt);
    var _trauma = variable_struct_get(_plt, "combat_trauma_mode") ?? "";
    if (_trauma == "") return false;

    var _pid = variable_struct_get(_plt, "character_id") ?? (variable_struct_get(_plt, "id") ?? "");
    if (_mode == "COUNSEL") {
        if (!spend_funds(8000)) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NEED 8,000 Cr FOR NEURO-COUNSELING!", c_red);
            return false;
        }
        _plt.status = "HOSPITALIZED";
        _plt.trauma_rehab_turns = 2;
        _plt.recovery_days = max(variable_struct_get(_plt, "recovery_days") ?? 0, 2);
        _plt.recovery_days_left = _plt.recovery_days;
        if (instance_exists(obj_NemesisManager) && variable_instance_exists(obj_NemesisManager, "sync_pilot_trauma_to_character")) {
            obj_NemesisManager.sync_pilot_trauma_to_character(_pid, _trauma, 2, variable_struct_get(_plt, "has_cyber_splice") ?? false);
        }
        array_push(last_turn_events, "* MEDBAY COUNSELING: " + _plt.name + " scheduled for 2 turns of Neuro-Counseling (-8,000 Cr).");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("COUNSELING STARTED: " + _plt.callsign + " (2 turns)", c_aqua);
        return true;
    } else if (_mode == "CYBER_SPLICE") {
        var _psuite = variable_struct_exists(flagship, "upgrades") ? (flagship.upgrades.pilot_suite_tier ?? 1) : 1;
        var _z_std = instance_exists(obj_FactionManager) ? obj_FactionManager.get_standing("faction_d") : 0;
        if (_psuite < 3 && _z_std < 20) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("REQUIRES PILOT SUITE TIER 3+ OR ZAIBATSU STANDING >= 20!", c_red);
            return false;
        }
        if (!spend_funds(28000)) {
            if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("NEED 28,000 Cr FOR CYBER-SPLICE!", c_red);
            return false;
        }
        _plt.combat_trauma_mode = "";
        _plt.trauma_rehab_turns = 0;
        _plt.has_cyber_splice = true;
        _plt.gunnery = min(99, (_plt.gunnery ?? 70) + 8);
        _plt.accuracy = _plt.gunnery;
        if (!variable_struct_exists(_plt, "rank_perks") || !is_array(_plt.rank_perks)) _plt.rank_perks = [];
        if (!array_contains(_plt.rank_perks, "CYBER_REFLEX_SPLICE")) array_push(_plt.rank_perks, "CYBER_REFLEX_SPLICE");
        if (!variable_struct_exists(_plt, "mutated_traits") || !is_array(_plt.mutated_traits)) _plt.mutated_traits = [];
        if (!array_contains(_plt.mutated_traits, "CYBER_REFLEX_SPLICE")) array_push(_plt.mutated_traits, "CYBER_REFLEX_SPLICE");
        if (instance_exists(obj_NemesisManager) && variable_instance_exists(obj_NemesisManager, "sync_pilot_trauma_to_character")) {
            obj_NemesisManager.sync_pilot_trauma_to_character(_pid, "", 0, true);
        }
        array_push(last_turn_events, "* ZAIBATSU CYBER-SPLICE: " + _plt.name + " trauma purged (+8 Gunnery, CYBER_REFLEX_SPLICE installed, -28,000 Cr)!");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("CYBER-SPLICE COMPLETE: " + _plt.callsign + " +8 Gunnery!", c_fuchsia);
        return true;
    }
    return false;
};

// --- Pass N: Dynamic Mutators, Normalized Scoring, Legacy Vault & Power-Fantasy NG+ ---
has_mutator = function(_mut_id) {
    if (!variable_instance_exists(id, "active_mutators") || !is_array(active_mutators)) return false;
    return (array_get_index(active_mutators, _mut_id) != -1);
};

apply_campaign_mutators = function(_mut_list = undefined) {
    ensure_wave2_state();
    if (is_array(_mut_list)) {
        active_mutators = [];
        for (var _mi = 0; _mi < array_length(_mut_list); _mi++) {
            var _mv = string(_mut_list[_mi]);
            if (_mv != "" && array_get_index(active_mutators, _mv) == -1) {
                array_push(active_mutators, _mv);
            }
        }
    }
    if (has_mutator("SOL_SHUFFLE")) {
        scr_territory_shuffle_sol();
        if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "roll_playthrough_mass_production_selection")) {
            obj_FactionManager.roll_playthrough_mass_production_selection();
        }
        array_push(last_turn_events, "* MUTATOR ACTIVE [SOL_SHUFFLE]: Sol system sectors & mass-production baselines scrambled!");
    }
};

compute_base_campaign_score = function() {
    var _mat_val = (inventory.raw_materials.mat_tungsten * 400) +
                   (inventory.raw_materials.mat_silica_carb * 150) +
                   (inventory.raw_materials.mat_tritium * 1200) +
                   (inventory.raw_materials.mat_syn_flux * 800);
    var _hb = variable_struct_exists(facilities, "hangar_bays") ? facilities.hangar_bays : (variable_struct_exists(facilities, "assembly_lines") ? facilities.assembly_lines : 1);
    var _lt = variable_struct_exists(facilities, "lab_tier") ? facilities.lab_tier : ((variable_struct_exists(facilities, "containment_shielding") && facilities.containment_shielding) ? 2 : 1);
    var _fc = variable_struct_exists(facilities, "foundry_crucibles") ? facilities.foundry_crucibles : (variable_struct_exists(facilities, "crucible_tier") ? facilities.crucible_tier : 1);
    var _facility_val = (_hb * 250000) + (_lt * 400000) + (_fc * 300000);
    var _net_worth = funds + _facility_val + _mat_val;

    var _score_wealth = min(2500, floor(_net_worth / 4000));
    var _pmc_pct = (instance_exists(obj_FactionManager)) ? obj_FactionManager.territory_control.pmc_pct : 0;
    var _score_territory = min(2500, floor(_pmc_pct * 25));

    var _factions_replaced = 0;
    var _total_royalties = 0;
    if (instance_exists(obj_FactionManager)) {
        var _f_keys = ["faction_a", "faction_b", "faction_c", "faction_d"];
        for (var _fk = 0; _fk < 4; _fk++) {
            var _fid = _f_keys[_fk];
            if (variable_struct_exists(obj_FactionManager.mass_production_contracts, _fid)) {
                var _mp = variable_struct_get(obj_FactionManager.mass_production_contracts, _fid);
                if (_mp.replaced) {
                    _factions_replaced++;
                    _total_royalties += (_mp.cumulative_royalties_paid ?? 0);
                }
            }
        }
    }
    var _score_monopoly = min(2000, (_factions_replaced * 400) + min(1000, floor(_total_royalties / 10000)));
    var _pilot_count = array_length(facilities.roster_pilots);
    var _score_guild = min(1000, (_pilot_count * 150) + (total_sorties_won * 50));
    var _mw_count = (instance_exists(obj_BlueprintManager)) ? array_length(obj_BlueprintManager.masterwork_inventory) : 0;
    var _bp_count = (instance_exists(obj_BlueprintManager)) ? variable_struct_names_count(obj_BlueprintManager.unlocked_blueprints) : 1;
    var _score_tech = min(1000, (_mw_count * 200) + (_bp_count * 100));
    var _overthrown_count = (instance_exists(obj_FactionManager)) ? array_length(obj_FactionManager.factions_overthrown) : 0;
    var _score_conquest = min(1000, _overthrown_count * 250);
    var _score_victory = (campaign_won && !is_undefined(campaign_victory_data)) ? 2000 : 0;
    return _score_wealth + _score_territory + _score_monopoly + _score_guild + _score_tech + _score_conquest + _score_victory;
};

compute_final_campaign_score = function(_base_score) {
    var _diff_mult = get_difficulty_profile().hof_score_mult;

    var _mut_mult = 1.0;
    if (variable_instance_exists(id, "active_mutators") && is_array(active_mutators)) {
        for (var _mi = 0; _mi < array_length(active_mutators); _mi++) {
            var _m = active_mutators[_mi];
            if (_m == "SCARCITY_PROTOCOL") _mut_mult *= 1.35;
            else if (_m == "RAPID_ARMS_RACE") _mut_mult *= 1.25;
            else if (_m == "LETHAL_COCKPITS") _mut_mult *= 1.40;
            else if (_m == "SOL_SHUFFLE") _mut_mult *= 1.15;
        }
    }
    var _turn_mult = clamp(1.30 - (current_turn / 120.0), 0.85, 1.30);
    return floor(_base_score * _diff_mult * _mut_mult * _turn_mult);
};

load_legacy_vault = function() {
    try {
        if (!file_exists("legacy_vault.json")) return undefined;
        var _fr = file_text_open_read("legacy_vault.json");
        if (_fr != -1) {
            var _raw = file_text_read_string(_fr);
            file_text_close(_fr);
            var _parsed = json_parse(_raw);
            if (is_struct(_parsed)) return _parsed;
        }
    } catch (_ex) {
        show_debug_message("[LegacyVault] Load warning: " + string(_ex));
    }
    return undefined;
};

save_legacy_vault = function() {
    try {
        var _vault = load_legacy_vault();
        if (!is_struct(_vault)) {
            _vault = {
                version: "2.0.0",
                victories_count: 0,
                unlocked_paths: [],
                best_ironman_score: 0,
                heirloom_blueprint: undefined,
                heirloom_blueprints: [],
                veteran_mentor_pilot: undefined,
                heirloom_alloys: []
            };
        }

        if (campaign_victory_claimed) {
            _vault.victories_count = (variable_struct_get(_vault, "victories_count") ?? 0) + 1;
            if (!variable_struct_exists(_vault, "unlocked_paths") || !is_array(_vault.unlocked_paths)) _vault.unlocked_paths = [];
            if (campaign_victory_path != "" && array_get_index(_vault.unlocked_paths, campaign_victory_path) == -1) {
                array_push(_vault.unlocked_paths, campaign_victory_path);
            }
        }

        var _base_sc = (is_struct(career_summary) && variable_struct_exists(career_summary, "base_score")) ? career_summary.base_score : compute_base_campaign_score();
        var _final_sc = compute_final_campaign_score(_base_sc);
        if (campaign_difficulty == "IRONMAN") {
            _vault.best_ironman_score = max(variable_struct_get(_vault, "best_ironman_score") ?? 0, _final_sc);
        }

        // 1. Best Certified Blueprint (or best deployable mech fallback)
        var _best_bp = undefined;
        if (is_array(certified_blueprints) && array_length(certified_blueprints) > 0) {
            var _best_cr = -1;
            for (var _bi = 0; _bi < array_length(certified_blueprints); _bi++) {
                var _cand_bp = certified_blueprints[_bi];
                var _cr_v = variable_struct_get(_cand_bp, "combat_rating") ?? 0;
                if (_cr_v > _best_cr) {
                    _best_cr = _cr_v;
                    _best_bp = _cand_bp;
                }
            }
        } else if (variable_struct_exists(inventory, "deployable_mechs") && array_length(inventory.deployable_mechs) > 0) {
            var _dm0 = inventory.deployable_mechs[0];
            _best_bp = {
                id: variable_struct_get(_dm0, "blueprint_id") ?? "bp_legacy_01",
                name: variable_struct_get(_dm0, "name") ?? "Vanguard Ancestral",
                grade: variable_struct_get(_dm0, "quality_grade") ?? "A",
                is_masterwork: variable_struct_get(_dm0, "is_masterwork") ?? false,
                cost_cr: 65000,
                alloy_id: variable_struct_get(_dm0, "alloy_id") ?? "alloy_vanguard_comp",
                alloy_req: 3,
                weight_class: variable_struct_get(_dm0, "weight_class") ?? "MEDIUM MAINSTAY",
                lineage_idx: variable_struct_get(_dm0, "lineage_idx") ?? 0,
                chassis_id: variable_struct_get(_dm0, "chassis_id") ?? "",
                sprite_asset: variable_struct_get(_dm0, "sprite_asset") ?? spr_ms_pmc_aegis_visor,
                paint_id: variable_struct_get(_dm0, "paint_id") ?? "paint_alloy",
                custom_paint_color: variable_struct_get(_dm0, "custom_paint_color") ?? -1,
                armor_rating: variable_struct_get(_dm0, "armor_rating") ?? 850,
                net_power: variable_struct_get(_dm0, "power_output") ?? 14,
                boost_speed: variable_struct_get(_dm0, "speed") ?? 55,
                total_mass: variable_struct_get(_dm0, "weight_tonnes") ?? 75,
                combat_rating: variable_struct_get(_dm0, "combat_rating") ?? 450,
                primary_wpn_id: "wp_kinetic_rifle",
                melee_wpn_id: "wp_heat_hawk",
                bonuses: {},
                part_composition: {}
            };
        }
        if (is_struct(_best_bp)) {
            var _hbp = {
                id: variable_struct_get(_best_bp, "id") ?? "bp_ancestral_01",
                name: variable_struct_get(_best_bp, "name") ?? "Ancestral Frame",
                grade: variable_struct_get(_best_bp, "grade") ?? "A",
                is_masterwork: variable_struct_get(_best_bp, "is_masterwork") ?? false,
                cost_cr: variable_struct_get(_best_bp, "cost_cr") ?? 65000,
                alloy_id: variable_struct_get(_best_bp, "alloy_id") ?? "alloy_vanguard_comp",
                alloy_color: variable_struct_get(_best_bp, "alloy_color"),
                alloy_accent_idx: variable_struct_get(_best_bp, "alloy_accent_idx"),
                tier_crest_idx: variable_struct_get(_best_bp, "tier_crest_idx"),
                weapon_overlay_primary: variable_struct_get(_best_bp, "weapon_overlay_primary") ?? "",
                weapon_overlay_secondary: variable_struct_get(_best_bp, "weapon_overlay_secondary") ?? "",
                alloy_req: variable_struct_get(_best_bp, "alloy_req") ?? 3,
                weight_class: variable_struct_get(_best_bp, "weight_class") ?? "MEDIUM MAINSTAY",
                lineage_idx: variable_struct_get(_best_bp, "lineage_idx") ?? 0,
                chassis_id: variable_struct_get(_best_bp, "chassis_id") ?? "",
                sprite_asset: variable_struct_get(_best_bp, "sprite_asset") ?? spr_ms_pmc_aegis_visor,
                paint_id: variable_struct_get(_best_bp, "paint_id") ?? "paint_alloy",
                custom_paint_color: variable_struct_get(_best_bp, "custom_paint_color") ?? -1,
                armor_rating: variable_struct_get(_best_bp, "armor_rating") ?? 850,
                net_power: variable_struct_get(_best_bp, "net_power") ?? 14,
                boost_speed: variable_struct_get(_best_bp, "boost_speed") ?? 55,
                total_mass: variable_struct_get(_best_bp, "total_mass") ?? 75,
                combat_rating: variable_struct_get(_best_bp, "combat_rating") ?? 450,
                primary_wpn_id: variable_struct_get(_best_bp, "primary_wpn_id") ?? "wp_kinetic_rifle",
                melee_wpn_id: variable_struct_get(_best_bp, "melee_wpn_id") ?? "wp_heat_hawk",
                bonuses: variable_struct_get(_best_bp, "bonuses") ?? {},
                part_composition: variable_struct_get(_best_bp, "part_composition") ?? {},
                heat_dispersion: scr_blueprint_calc_heat_dispersion(_best_bp)
            };
            _vault.heirloom_blueprint = _hbp;
            _vault.heirloom_blueprints = [_hbp];
        }

        // 2. Veteran Mentor Pilot
        if (variable_struct_exists(facilities, "roster_pilots") && array_length(facilities.roster_pilots) > 0) {
            var _best_p = undefined;
            var _best_pxp = -1;
            for (var _pi = 0; _pi < array_length(facilities.roster_pilots); _pi++) {
                var _rp = facilities.roster_pilots[_pi];
                if (!is_struct(_rp)) continue;
                var _pxp = (variable_struct_get(_rp, "xp") ?? 0) + ((variable_struct_get(_rp, "kills") ?? 0) * 50);
                if (_pxp > _best_pxp) {
                    _best_pxp = _pxp;
                    _best_p = _rp;
                }
            }
            if (is_struct(_best_p)) {
                scr_pilot_ensure_stats(_best_p);
                _vault.veteran_mentor_pilot = {
                    id: variable_struct_get(_best_p, "id") ?? "mentor_cmdr",
                    name: variable_struct_get(_best_p, "name") ?? "Commander",
                    callsign: variable_struct_get(_best_p, "callsign") ?? "COMMANDER",
                    gunnery: _best_p.gunnery ?? 78,
                    reflex: _best_p.reflex ?? 76,
                    resolve: _best_p.resolve ?? 82,
                    xp: _best_p.xp ?? 200,
                    kills: _best_p.kills ?? 5,
                    ace_perk: (variable_struct_get(_best_p, "ace_perk") != "" ? _best_p.ace_perk : "Quick Draw")
                };
            }
        }

        // 3. Top 2 Sintered Codex Alloys (ARRAY iteration with for loop)
        if (instance_exists(obj_BlueprintManager) && variable_instance_exists(obj_BlueprintManager, "get_top_codex_alloys")) {
            _vault.heirloom_alloys = obj_BlueprintManager.get_top_codex_alloys(2);
        } else if (instance_exists(obj_BlueprintManager) && variable_instance_exists(obj_BlueprintManager, "discovered_alloy_codex") && is_array(obj_BlueprintManager.discovered_alloy_codex)) {
            var _codex_arr = obj_BlueprintManager.discovered_alloy_codex;
            var _top_al = [];
            for (var _ci = 0; _ci < array_length(_codex_arr) && array_length(_top_al) < 2; _ci++) {
                var _ce = _codex_arr[_ci];
                if (is_struct(_ce) && !(variable_struct_get(_ce, "is_failure") ?? false)) {
                    array_push(_top_al, _ce);
                }
            }
            _vault.heirloom_alloys = _top_al;
        }

        try {
            var _fw = file_text_open_write("legacy_vault.json");
            if (_fw != -1) {
                file_text_write_string(_fw, json_stringify(_vault));
                file_text_close(_fw);
                return true;
            }
        } catch (_wex) {
            show_debug_message("[LegacyVault] Write warning: " + string(_wex));
        }
    } catch (_ex) {
        show_debug_message("[LegacyVault] Save warning: " + string(_ex));
    }
    return false;
};

unseal_ancestral_heirlooms = function() {
    ensure_wave2_state();
    var _ctier = variable_struct_exists(facilities, "crucible_tier") ? facilities.crucible_tier : 1;
    if (_ctier < 2) return false;
    var _did_unseal = false;

    if (is_array(certified_blueprints)) {
        for (var _bi = 0; _bi < array_length(certified_blueprints); _bi++) {
            var _bp = certified_blueprints[_bi];
            if (is_struct(_bp) && (variable_struct_get(_bp, "is_ancestral") ?? false) && !(variable_struct_get(_bp, "ancestral_full_unlocked") ?? false)) {
                _bp.armor_rating = variable_struct_get(_bp, "ancestral_base_armor") ?? _bp.armor_rating;
                _bp.net_power = variable_struct_get(_bp, "ancestral_base_power") ?? _bp.net_power;
                _bp.combat_rating = variable_struct_get(_bp, "ancestral_base_combat") ?? _bp.combat_rating;
                _bp.ancestral_full_unlocked = true;
                _did_unseal = true;
            }
        }
    }
    if (variable_struct_exists(inventory, "deployable_mechs") && is_array(inventory.deployable_mechs)) {
        for (var _mi = 0; _mi < array_length(inventory.deployable_mechs); _mi++) {
            var _m = inventory.deployable_mechs[_mi];
            if (is_struct(_m) && (variable_struct_get(_m, "is_ancestral") ?? false) && !(variable_struct_get(_m, "ancestral_full_unlocked") ?? false)) {
                _m.armor_rating = variable_struct_get(_m, "ancestral_base_armor") ?? _m.armor_rating;
                _m.power_output = variable_struct_get(_m, "ancestral_base_power") ?? _m.power_output;
                _m.combat_rating = variable_struct_get(_m, "ancestral_base_combat") ?? _m.combat_rating;
                _m.ancestral_full_unlocked = true;
                _did_unseal = true;
            }
        }
    }
    if (_did_unseal) {
        array_push(last_turn_events, "* ANCESTRAL HEIRLOOM UNSEALED: Crucible Tier 2+ restored 100% Legacy Prototype specs!");
        if (instance_exists(obj_HQTerminal)) obj_HQTerminal.show_toast("ANCESTRAL BLUEPRINT UNSEALED TO 100%!", c_yellow);
    }
    return _did_unseal;
};

apply_ng_plus_legacy = function() {
    ensure_wave2_state();
    var _vault = load_legacy_vault();
    if (!is_struct(_vault)) return false;

    ng_plus_legacy_enabled = true;
    ng_plus_generation += 1;

    // 1. Heirloom #1: Ancestral Blueprint (75% scaled -> unseals to 100% at crucible_tier >= 2)
    var _hbp = variable_struct_get(_vault, "heirloom_blueprint");
    if (!is_struct(_hbp) && variable_struct_exists(_vault, "heirloom_blueprints") && is_array(_vault.heirloom_blueprints) && array_length(_vault.heirloom_blueprints) > 0) {
        _hbp = _vault.heirloom_blueprints[0];
    }
    if (is_struct(_hbp)) {
        var _full_arm = variable_struct_get(_hbp, "armor_rating") ?? 850;
        var _full_pwr = variable_struct_get(_hbp, "net_power") ?? 14;
        var _full_cr = variable_struct_get(_hbp, "combat_rating") ?? 450;
        var _is_unsealed = ((variable_struct_exists(facilities, "crucible_tier") ? facilities.crucible_tier : 1) >= 2);
        var _scale = _is_unsealed ? 1.0 : 0.75;
        var _anc_name = (variable_struct_get(_hbp, "name") ?? "Ancestral Frame") + " [ANCESTRAL]";
        var _anc_bp_id = "bp_ancestral_gen" + string(ng_plus_generation);

        var _anc_is_mw = variable_struct_get(_hbp, "is_masterwork") ?? false;
        var _anc_alloy_id = variable_struct_get(_hbp, "alloy_id") ?? "alloy_vanguard_comp";
        var _anc_prim_wpn = variable_struct_get(_hbp, "primary_wpn_id") ?? "wp_kinetic_rifle";
        var _anc_mel_wpn = variable_struct_get(_hbp, "melee_wpn_id") ?? "wp_heat_hawk";
        var _anc_parts = variable_struct_get(_hbp, "part_composition") ?? {};
        var _anc_bon = variable_struct_get(_hbp, "bonuses") ?? {};
        var _anc_lineage = variable_struct_get(_hbp, "lineage_idx") ?? 0;
        var _anc_chassis = variable_struct_get(_hbp, "chassis_id") ?? "";
        var _anc_vis_grade = variable_struct_get(_hbp, "grade") ?? (_anc_is_mw ? "S" : "A");
        var _anc_vis = resolve_alloy_visual_spec(_anc_alloy_id, _anc_vis_grade, _anc_prim_wpn, _anc_mel_wpn, _anc_parts);
        var _anc_alloy_col = variable_struct_get(_hbp, "alloy_color") ?? _anc_vis.alloy_color;
        var _anc_acc_raw = variable_struct_get(_hbp, "alloy_accent_idx");
        var _anc_crest_raw = variable_struct_get(_hbp, "tier_crest_idx");
        var _anc_acc_idx = is_numeric(_anc_acc_raw) ? _anc_acc_raw : _anc_vis.alloy_accent_idx;
        var _anc_crest_idx = is_numeric(_anc_crest_raw) ? _anc_crest_raw : scr_resolve_quality_crest_index("ANCESTRAL");
        var _anc_ov_prim = (variable_struct_get(_hbp, "weapon_overlay_primary") ?? "") != "" ? _hbp.weapon_overlay_primary : _anc_vis.weapon_overlay_primary;
        var _anc_ov_sec = (variable_struct_get(_hbp, "weapon_overlay_secondary") ?? "") != "" ? _hbp.weapon_overlay_secondary : _anc_vis.weapon_overlay_secondary;

        var _anc_bp = {
            id: _anc_bp_id,
            built_turn: current_turn,
            name: _anc_name,
            grade: "ANCESTRAL",
            is_masterwork: _anc_is_mw,
            is_ancestral: true,
            ancestral_full_unlocked: _is_unsealed,
            ancestral_base_armor: _full_arm,
            ancestral_base_power: _full_pwr,
            ancestral_base_combat: _full_cr,
            cost_cr: variable_struct_get(_hbp, "cost_cr") ?? 65000,
            alloy_id: _anc_alloy_id,
            alloy_color: _anc_alloy_col,
            alloy_accent_idx: _anc_acc_idx,
            tier_crest_idx: _anc_crest_idx,
            weapon_overlay_primary: _anc_ov_prim,
            weapon_overlay_secondary: _anc_ov_sec,
            is_player_custom: true,
            exclusive_faction_id: "",
            exclusivity_turns_left: 0,
            alloy_req: variable_struct_get(_hbp, "alloy_req") ?? 3,
            weight_class: variable_struct_get(_hbp, "weight_class") ?? "MEDIUM MAINSTAY",
            lineage_idx: _anc_lineage,
            chassis_id: _anc_chassis,
            sprite_asset: variable_struct_get(_hbp, "sprite_asset") ?? spr_ms_pmc_aegis_visor,
            paint_id: variable_struct_get(_hbp, "paint_id") ?? "paint_alloy",
            custom_paint_color: variable_struct_get(_hbp, "custom_paint_color") ?? -1,
            armor_rating: floor(_full_arm * _scale),
            net_power: max(1, floor(_full_pwr * _scale)),
            boost_speed: variable_struct_get(_hbp, "boost_speed") ?? 55,
            total_mass: variable_struct_get(_hbp, "total_mass") ?? 75,
            combat_rating: floor(_full_cr * _scale),
            primary_wpn_id: _anc_prim_wpn,
            melee_wpn_id: _anc_mel_wpn,
            bonuses: _anc_bon,
            part_composition: _anc_parts,
            heat_dispersion: variable_struct_get(_hbp, "heat_dispersion") ?? 30.0
        };
        ensure_suit_visual_fields(_anc_bp, true);
        array_push(certified_blueprints, _anc_bp);

        var _anc_mech = {
            id: "mech_ancestral_" + string(ng_plus_generation) + "_" + string(irandom(9999)),
            blueprint_id: _anc_bp_id,
            built_turn: current_turn,
            callsign: _anc_name,
            name: _anc_name,
            class: _anc_bp.weight_class,
            weight_class: _anc_bp.weight_class,
            lineage_idx: _anc_lineage,
            chassis_id: _anc_chassis,
            sprite_asset: _anc_bp.sprite_asset,
            alloy_id: _anc_bp.alloy_id,
            alloy_color: _anc_alloy_col,
            alloy_accent_idx: _anc_acc_idx,
            tier_crest_idx: _anc_crest_idx,
            weapon_overlay_primary: _anc_ov_prim,
            weapon_overlay_secondary: _anc_ov_sec,
            is_player_custom: true,
            is_starter_frame: false,
            exclusive_faction_id: "",
            exclusivity_turns_left: 0,
            paint_id: _anc_bp.paint_id,
            custom_paint_color: _anc_bp.custom_paint_color,
            quality_grade: "ANCESTRAL",
            is_masterwork: _anc_bp.is_masterwork,
            is_ancestral: true,
            ancestral_full_unlocked: _is_unsealed,
            ancestral_base_armor: _full_arm,
            ancestral_base_power: _full_pwr,
            ancestral_base_combat: _full_cr,
            is_custom_ace: true,
            assigned_pilot: "Unassigned",
            assigned_pilot_id: "",
            status: "READY",
            current_condition_pct: 1.0,
            armor_rating: _anc_bp.armor_rating,
            power_output: _anc_bp.net_power,
            heat_dispersion: _anc_bp.heat_dispersion,
            speed: _anc_bp.boost_speed,
            weight_tonnes: _anc_bp.total_mass,
            combat_rating: _anc_bp.combat_rating,
            weapons: [_anc_bp.primary_wpn_id, _anc_bp.melee_wpn_id],
            move_bonus: variable_struct_get(_anc_bon, "move_bonus") ?? 0,
            sensor_acc_bonus: variable_struct_get(_anc_bon, "acc_bonus") ?? 0,
            reactor_ap_bonus: variable_struct_get(_anc_bon, "ap_bonus") ?? 0,
            wpn_dmg_bonus: (variable_struct_get(_anc_bon, "dmg_pct") ?? 0) / 100.0,
            part_composition: _anc_parts,
            combat_pedigree: { sorties_deployed: 0, sorties_survived: 0, confirmed_kills: 0, ace_kills: 0, damage_mitigated: 0, pedigree_rating: "ANCESTRAL", telemetry_bonus: 5.0 }
        };
        ensure_suit_visual_fields(_anc_mech, false);
        array_push(inventory.deployable_mechs, _anc_mech);
        sync_sortie_ids();
    }

    // 2. Heirloom #2: Veteran Mentor Pilot (+5 Gunnery, +5 Reflex, Ace Perk Quick Draw)
    var _vp = variable_struct_get(_vault, "veteran_mentor_pilot");
    if (!variable_struct_exists(facilities, "roster_pilots") || !is_array(facilities.roster_pilots)) facilities.roster_pilots = [];
    var _m_gun = min(99, (is_struct(_vp) ? (variable_struct_get(_vp, "gunnery") ?? 78) : 78) + 5);
    var _m_ref = min(99, (is_struct(_vp) ? (variable_struct_get(_vp, "reflex") ?? 76) : 76) + 5);
    var _m_res = is_struct(_vp) ? (variable_struct_get(_vp, "resolve") ?? 85) : 85;
    var _m_perk = (is_struct(_vp) && (variable_struct_get(_vp, "ace_perk") ?? "") != "") ? _vp.ace_perk : "Quick Draw";
    var _mentor = {
        id: "pilot_ng_mentor_" + string(ng_plus_generation),
        character_id: is_struct(_vp) ? (variable_struct_get(_vp, "id") ?? "pilot_ng_mentor") : "pilot_ng_mentor",
        name: is_struct(_vp) ? ((variable_struct_get(_vp, "name") ?? "Commander") + " [MENTOR]") : "Commander [MENTOR]",
        callsign: is_struct(_vp) ? (variable_struct_get(_vp, "callsign") ?? "COMMANDER") : "COMMANDER",
        level: 2,
        unspent_stat_points: 0,
        gunnery: _m_gun,
        reflex: _m_ref,
        resolve: _m_res,
        accuracy: _m_gun,
        reflexes: _m_ref,
        morale: 100,
        combat_stat: max(5, round(_m_gun / 10)),
        tactics_stat: max(5, round(_m_ref / 10)),
        salary_daily: 220,
        is_deployed: false,
        is_alive: true,
        status: "ACTIVE",
        recovery_days: 0,
        recovery_days_left: 0,
        combat_trauma_mode: "",
        trauma_rehab_turns: 0,
        has_cyber_splice: false,
        kills: 0,
        sorties: 0,
        fatigue: 0,
        xp: 120,
        is_ace: true,
        ace_perk: _m_perk,
        rank_perks: ["Quick Draw"],
        mutated_traits: []
    };
    if (!array_contains(_mentor.rank_perks, _m_perk)) array_push(_mentor.rank_perks, _m_perk);
    scr_pilot_ensure_stats(_mentor);
    if (array_length(facilities.roster_pilots) > 0) {
        facilities.roster_pilots[0] = _mentor;
    } else {
        array_push(facilities.roster_pilots, _mentor);
    }

    // 3. Heirloom #3: Top 2 Sintered Codex Alloys -> discovered_alloy_codex (ARRAY) + alloy_catalog (STRUCT)
    var _h_alloys = variable_struct_get(_vault, "heirloom_alloys");
    if (is_array(_h_alloys)) {
        for (var _ai = 0; _ai < min(2, array_length(_h_alloys)); _ai++) {
            var _ha = _h_alloys[_ai];
            if (!is_struct(_ha)) continue;
            var _hcode = string(variable_struct_get(_ha, "code") ?? ("AL-NG-" + string(_ai + 1)));
            if (instance_exists(obj_BlueprintManager) && variable_instance_exists(obj_BlueprintManager, "register_codex_alloy")) {
                obj_BlueprintManager.register_codex_alloy(_ha);
            } else if (instance_exists(obj_BlueprintManager) && variable_instance_exists(obj_BlueprintManager, "discovered_alloy_codex") && is_array(obj_BlueprintManager.discovered_alloy_codex)) {
                var _found_c = false;
                for (var _ci = 0; _ci < array_length(obj_BlueprintManager.discovered_alloy_codex); _ci++) {
                    var _ce = obj_BlueprintManager.discovered_alloy_codex[_ci];
                    if (is_struct(_ce) && (variable_struct_get(_ce, "code") ?? "") == _hcode) {
                        _found_c = true;
                        break;
                    }
                }
                if (!_found_c) array_push(obj_BlueprintManager.discovered_alloy_codex, _ha);
            }
            variable_struct_set(alloy_catalog, _hcode, {
                id: _hcode,
                name: variable_struct_get(_ha, "name") ?? _hcode,
                color: variable_struct_get(_ha, "color") ?? make_color_rgb(195, 165, 95),
                hex: variable_struct_get(_ha, "hex") ?? "#C3A55F",
                tier: variable_struct_get(_ha, "tier") ?? 2,
                armor_hp: variable_struct_get(_ha, "armor_hp") ?? 750,
                thermal_rate: variable_struct_get(_ha, "thermal_rate") ?? 45.0,
                density_g_cm3: variable_struct_get(_ha, "density_g_cm3") ?? 7.5,
                superconductivity: variable_struct_get(_ha, "superconductivity") ?? 0.5,
                radar_absorb_pct: variable_struct_get(_ha, "radar_absorb_pct") ?? 0.10,
                primary_trait: variable_struct_get(_ha, "primary_trait") ?? "KINETIC_HARDENED",
                trait_name: variable_struct_get(_ha, "trait_name") ?? "Custom",
                is_custom: true
            });
        }
    }

    unseal_ancestral_heirlooms();
    array_push(last_turn_events, "* NG+ LEGACY GEN-" + string(ng_plus_generation) + " IMPORTED: Ancestral Blueprint, Veteran Mentor & 2 Codex Alloys unlocked!");
    if (instance_exists(obj_HQTerminal)) {
        obj_HQTerminal.show_toast("NG+ LEGACY INHERITED (ALL 3 HEIRLOOMS ACTIVE)!", c_yellow);
    }
    return true;
};

reset_campaign_state = function() {
    var _return_to_title = (argument_count > 0) ? argument[0] : false;
    funds = 100000;
    escrow_funds = 0;
    rd_points = 0;
    current_turn = 1;
    current_cycle_year = 214;
    current_cycle_day = 1;
    timeline_era = 0;
    timeline_era_name = "ERA 0: CONVENTIONAL STEEL & JET FUEL";
    first_mobile_suit_deployed = false;
    reverse_engineering_unlocked = false;
    reverse_engineering_progress = { corp_vhi: 0.0, corp_aod: 0.0, corp_rust: 0.0, corp_hats: 0.0 };
    difficulty_starter_bonus_applied = false;
    total_sorties_won = 0;
    supply_starvation = false;
    total_fleet_upkeep_cr = 0;
    total_fleet_tritium_burn = 0;
    last_turn_events = [];
    daily_executive_brief = undefined;
    show_turn_report = false;
    career_summary = undefined;

    campaign_won = false;
    campaign_victory_claimed = false;
    campaign_victory_path = "";
    campaign_victory_data = undefined;
    pending_victory_modal = false;
    campaign_victory_shown = false;
    campaign_endless_mode = false;
    if (variable_instance_exists(id, "reset_hq_state_cache")) reset_hq_state_cache();
    show_campaign_victory_modal = false;
    flagship_captured_game_over = false;
    crisis_defeated = false;
    active_crisis_boss_sortie = false;
    launch_crisis_boss_sortie = false;
    active_combat_context = undefined;
    last_battle_report = undefined;
    active_faction_crisis = undefined;
    resolved_faction_crises = {};
    cyber_vanguard_active = false;
    cyber_pilots_unlocked = false;
    pending_crisis_modal = false;
    pending_poaching_offer = undefined;
    pending_ultimatum = undefined;
    pending_memorial_wake = undefined;
    pending_raid = undefined;
    pending_sector_defense = undefined;
    active_event_popup = undefined;
    ultimatum_cooldown = 0;

    alloy_patent_royalties = 0;
    licensed_faction_alloy_traits = { faction_a: [], faction_b: [], faction_c: [], faction_d: [] };
    if (is_array(alloy_spec_tenders)) {
        for (var _ti = 0; _ti < array_length(alloy_spec_tenders); _ti++) {
            if (is_struct(alloy_spec_tenders[_ti])) alloy_spec_tenders[_ti].done = false;
        }
    }
    command_feed = [];
    foundry_lineage = 0;
    has_calibrated_foundry = false;
    foundry_variants = [];
    certified_blueprints = [];
    foundry_batch_queue = [];
    fab_bays_used = 0;
    has_dismissed_title_screen = false;
    chassis_salvage_progress = {};
    unlocked_foreign_chassis = {};
    salvaged_ace_parts = [];
    war_bond_portfolio = [];
    subcontract_orders = [];
    leaked_knockoff_blueprints = [];
    black_market_auction = undefined;
    archeotech_cores_inventory = [];
    pending_foundry_audit = undefined;
    active_squad_formation = "NONE";
    post_victory_contract_mode = "";
    antitrust_threat_pending = false;
    endless_contracts_completed = 0;
    active_mutators = [];
    ng_plus_legacy_enabled = false;
    ng_plus_generation = 0;
    battle_attacked_factions = [];
    blueprint_weakness_bonuses = {};
    story_episodes_seen = {};
    has_seen_ep01 = false;
    has_seen_cabin_intro = false;
    has_seen_syndicate_standdown = false;
    has_completed_intro = false;
boarding_defense_pending = false;
    has_completed_dossier = false;
    has_completed_prologue = false;
    prologue_active = false;
    boarding_defense_pending = false;
    has_completed_tutorial = false;
    tutorial_step = 2;
    tutorial_active = true;
    pmc_market_share_pct = 5;
    pmc_prev_market_share_pct = 5;
    last_share_snapshot_turn = -1;
    sol_monopoly_achieved = false;
    player_stolen_blueprints = [];
    player_leaked_alloys = [];
    player_royalty_setback_turns = 0;
    player_rd_freeze_turns = 0;
    player_market_edge_vs = {};
    player_contract_undercut_turns = 0;
    resource_scarcity_surcharges = { Tungsten: 0.0, Tritium: 0.0, Silica: 0.0, Flux: 0.0 };
    pending_corp_intel_feed = [];
    has_seen_era2_vn = false;
    has_seen_era3_vn = false;
    has_seen_era4_vn = false;
    pmc_karma_noble = 50;
    pmc_karma_pragmatist = 50;
    pmc_karma_profiteer = 20;
    ensure_pmc_profile();
    pmc_profile.callsign = "IRON_RIDGE";
    pmc_profile.banner_color_id = "COBALT_CYAN";
    pmc_profile.banner_color_hex = "#00DCFF";
    pmc_profile.banner_color = make_color_rgb(0, 220, 255);
    pmc_profile.emblem_id = "SHIELD";

    if (is_struct(alloy_catalog)) {
        var _ac_keys = variable_struct_get_names(alloy_catalog);
        for (var _aci = 0; _aci < array_length(_ac_keys); _aci++) {
            var _ack = _ac_keys[_aci];
            var _acv = variable_struct_get(alloy_catalog, _ack);
            if (is_struct(_acv) && (variable_struct_get(_acv, "is_custom") ?? false)) {
                variable_struct_remove(alloy_catalog, _ack);
            }
        }
    }

    if (is_struct(rival_corporations)) {
        var _rc_defs = [
            { k: "corp_vhi",  ms: 32, h: 15, bp: 120, fac: "faction_a", cash: 420000, hp: 1400, def: 82, sec: 2, obp: ["bp_vhi_ironclad_mk1", "bp_vhi_paladin_mk2"], oal: ["alloy_vhi_tungsten_glacis", "alloy_vhi_chobham_slab"] },
            { k: "corp_aod",  ms: 27, h: 20, bp: 135, fac: "faction_b", cash: 380000, hp: 1200, def: 76, sec: 3, obp: ["bp_aod_aether_mk1", "bp_aod_valkyr_beam"], oal: ["alloy_aod_aerosteel_vernier", "alloy_aod_lunar_aerogel"] },
            { k: "corp_rust", ms: 17, h: 35, bp: 45,  fac: "faction_c", cash: 220000, hp: 1000, def: 64, sec: 1, obp: ["bp_rust_hyena_mk1", "bp_rust_shredder_mk2"], oal: ["alloy_rust_slag_composite", "alloy_rust_carbide_plate"] },
            { k: "corp_hats", ms: 19, h: 25, bp: 95,  fac: "faction_d", cash: 350000, hp: 1250, def: 78, sec: 4, obp: ["bp_hats_muramasa_mk1", "bp_hats_synapse_mk2"], oal: ["alloy_hats_hyperion_matrix", "alloy_hats_tachyon_superalloy"] }
        ];
        for (var _rci = 0; _rci < array_length(_rc_defs); _rci++) {
            var _rd = _rc_defs[_rci];
            if (variable_struct_exists(rival_corporations, _rd.k)) {
                var _rco = variable_struct_get(rival_corporations, _rd.k);
                _rco.aligned_faction_id = _rd.fac;
                _rco.market_share_pct = _rd.ms;
                _rco.prev_market_share_pct = _rd.ms;
                _rco.hostility_pct = _rd.h;
                _rco.share_price_cr = _rd.bp;
                _rco.player_shares = 0;
                _rco.player_equity_pct = 0.0;
                _rco.dividend_per_turn = 0;
                _rco.is_acquired = false;
                _rco.is_destroyed = false;
                _rco.is_eliminated = false;
                _rco.elimination_path = "";
                _rco.controlling_interest = false;
                _rco.cash_cr = _rd.cash;
                _rco.mineral_stock = { tungsten: 10, tritium: 6, silica: 12, flux: 4 };
                _rco.controlled_node_ids = [];
                _rco.starting_node_count = 1;
                _rco.destroyed_nodes_count = 0;
                _rco.hq_hp = _rd.hp;
                _rco.hq_max_hp = _rd.hp;
                _rco.hq_defense_rating = _rd.def;
                _rco.corp_security_tier = _rd.sec;
                _rco.last_stance = "";
                _rco.stance_history = [];
                _rco.last_rollout_era = 0;
                _rco.rollout_momentum_turns = 0;
                _rco.undercut_active_turns = 0;
                _rco.undercut_target_id = "";
                _rco.scandal_turns = 0;
                _rco.royalty_setback_turns = 0;
                _rco.rd_freeze_turns = 0;
                _rco.stolen_blueprints = [];
                _rco.leaked_alloys = [];
                _rco.owned_blueprints = _rd.obp;
                _rco.owned_alloys = _rd.oal;
                _rco.market_edge_vs = {};
                _rco.hostility_matrix = { player: _rd.h, corp_vhi: 20, corp_aod: 20, corp_rust: 25, corp_hats: 20 };
            }
        }
    }

    inventory.raw_materials = {
        mat_tungsten: 8,
        mat_silica_carb: 6,
        mat_syn_flux: 3,
        mat_tritium: 3,
        item_slag: 0
    };
    inventory.alloys = {
        alloy_vanguard_comp: 0,
        alloy_hyperion_matrix: 0,
        alloy_aerosteel_flux: 0,
        alloy_adamantine_carbide: 0,
        alloy_reactive_damascus: 0,
        alloy_tachyon_superalloy: 0,
        alloy_lunar_aerogel: 0,
        alloy_sol_ferrite: 0,
        alloy_chobham_reactive: 0,
        alloy_hephaestus_apex: 0,
        structural_alloys: 850,
        avionics_components: 240,
        rare_composites: 95
    };
    inventory.parts = get_starter_parts_struct();
    inventory.deployable_mechs = [];
    selected_sortie_indices = [];
    active_sortie_ids = [];

    daily_extractions_used = 0;
    trial_telemetry_claimed = {};
    daily_drills_used = 0;
    daily_extractions_max = 3;
    last_extraction_report = undefined;
    if (is_array(nodes)) {
        var _seed_map = {
            node_earth_baikal: "corp_vhi",
            node_luna_shackleton: "corp_aod",
            node_mars_marineris: "corp_rust",
            node_jov_callisto_foundry: "corp_hats"
        };
        for (var _ni = 0; _ni < array_length(nodes); _ni++) {
            var _nd = nodes[_ni];
            if (is_struct(_nd)) {
                _nd.assigned_mech_id = "Unassigned";
                _nd.assigned_mech_name = "";
                _nd.assigned_pilot_name = "Unassigned";
                _nd.extracted_today = false;
                _nd.escort_bonus_used = false;
                _nd.status = "UNCLAIMED";
                _nd.owner_id = "unclaimed";
                _nd.node_hp = 100;
                _nd.node_max_hp = 100;
                _nd.fortification_tier = 0;
                _nd.garrison_cr = 80;
                _nd.disrupted_turns = 0;
                _nd.contested_turns = 0;
                _nd.current_storage = {};
                if (variable_struct_exists(_seed_map, _nd.id)) {
                    _nd.owner_id = variable_struct_get(_seed_map, _nd.id);
                    _nd.status = "CORP_CONTROLLED";
                    _nd.node_hp = 140;
                    _nd.node_max_hp = 140;
                    _nd.fortification_tier = 1;
                    _nd.garrison_cr = 100;
                } else {
                    seed_node_surface_deposit(_nd);
                }
            }
        }
    }

    facilities.crucible_tier = 1;
    facilities.forge_upgrade_tier = 0;
    facilities.containment_shielding = false;
    facilities.assembly_lines = 1;
    facilities.hangar_bays = 1;
    facilities.lab_tier = 1;
    facilities.foundry_crucibles = 1;
    facilities.active_fabrications = [];
    facilities.pmc_memorial_wall = [];
    facilities.roster_pilots = [
        build_player_commander_roster_entry()
    ];
    for (var _rpi = 0; _rpi < array_length(facilities.roster_pilots); _rpi++) {
        scr_pilot_ensure_stats(facilities.roster_pilots[_rpi]);
        if (variable_struct_get(facilities.roster_pilots[_rpi], "is_player_commander") ?? false) {
            facilities.roster_pilots[_rpi].rank = "Operator";
            facilities.roster_pilots[_rpi].rank_idx = 2;
        }
    }
    player_pilots = facilities.roster_pilots;
    facilities.roster_engineers = [
        { name: "Dr. Elena Rostova", role: "Lead Metallurgist", metallurgy: 82, precision: 78, salary_daily: 180 },
        { name: "Master Chief Travis", role: "Hydraulics Specialist", metallurgy: 70, precision: 86, salary_daily: 160 }
    ];
    refresh_cantina_recruits();

    flagship.current_sphere = "Earth Sphere";
    flagship.current_sector_id = "space_kepler_haven";
    flagship.destination_sphere = "";
    flagship.transit_turns_left = 0;
    flagship.moved_this_turn = false;
    flagship.boarding_alert = false;
    flagship.interception_threat = 0;
    flagship.anim_from_sector = "";
    flagship.anim_t = 1.0;
    flagship.hull_hp = 8500;
    flagship.hull_max_hp = 8500;
    flagship.specialization_protocol = "";
    flagship.orbital_strike_available = false;
    flagship.orbital_strike_cooldown = 0;
    flagship.under_siege = false;
    flagship.siege_attacker = "";
    flagship.siege_attacker_name = "";
    flagship.upgrades = {
        fabrication_tier: 1,
        mining_tier: 1,
        defense_tier: 1,
        weapons_tier: 1,
        propulsion_tier: 1,
        pilot_suite_tier: 1,
        sigint_tier: 1,
        command_tier: 1
    };

    init_competitor_catalog();
    research_system = undefined;
    scr_research_init();
    ensure_wave2_state();
    ensure_rival_tycoon_state();
    active_alloy_bounty = rotate_alloy_bounty(1);

    if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "reset_campaign_state")) {
        obj_FactionManager.reset_campaign_state();
    }
    if (instance_exists(obj_NemesisManager)) {
        if (variable_instance_exists(obj_NemesisManager, "reset_campaign_state")) {
            obj_NemesisManager.reset_campaign_state();
        } else {
            obj_NemesisManager.active_nemeses = [];
            obj_NemesisManager.named_rivals = [];
            obj_NemesisManager.prisoner_list = [];
            obj_NemesisManager.executed_list = [];
            scr_nemesis_init_named_rivals();
        }
        populate_market_from_nemesis();
    }
    if (instance_exists(obj_HQTerminal)) {
        if (_return_to_title) {
            obj_HQTerminal.title_screen_active = true;
            obj_HQTerminal.salvager_intro_active = false;
        }
        if (variable_instance_exists(obj_HQTerminal, "reset_hq_ui_state")) {
            obj_HQTerminal.reset_hq_ui_state();
        } else {
            obj_HQTerminal.show_settings_modal = false;
            obj_HQTerminal.save_modal_mode = "";
            obj_HQTerminal.patron_summons_modal = false;
            obj_HQTerminal.weld_active = false;
            obj_HQTerminal.quench_active = false;
            obj_HQTerminal.showing_victory_modal = false;
            obj_HQTerminal.showing_retire_modal = false;
            obj_HQTerminal.debrief_modal_open = false;
            obj_HQTerminal.war_ledger_open = false;
            obj_HQTerminal.audience_faction_id = "";
            obj_HQTerminal.field_guide_open = false;
            obj_HQTerminal.active_tutorial_modal = "";
            obj_HQTerminal.show_turn_briefing_modal = false;
            obj_HQTerminal.alloy_spec_modal = undefined;
            if (variable_instance_exists(obj_HQTerminal, "trial_showcase") && is_struct(obj_HQTerminal.trial_showcase)) {
                obj_HQTerminal.trial_showcase.active = false;
            }
        }
    }
    if (instance_exists(obj_BlueprintManager)) {
        obj_BlueprintManager.masterwork_inventory = [];
        obj_BlueprintManager.discovered_alloy_codex = [];
        if (variable_instance_exists(obj_BlueprintManager, "unlocked_blueprints") && is_struct(obj_BlueprintManager.unlocked_blueprints)) {
            var _ub_keys = variable_struct_get_names(obj_BlueprintManager.unlocked_blueprints);
            for (var _ubi = 0; _ubi < array_length(_ub_keys); _ubi++) {
                var _ubk = _ub_keys[_ubi];
                var _ubv = variable_struct_get(obj_BlueprintManager.unlocked_blueprints, _ubk);
                var _is_cust = (string_pos("custom", _ubk) > 0 || string_pos("bp_cert_", _ubk) > 0 || string_pos("bp_ancestral", _ubk) > 0 || string_pos("var_pmc_", _ubk) > 0);
                if (!_is_cust && is_struct(_ubv)) {
                    var _bfac = variable_struct_get(_ubv, "faction_id") ?? "";
                    if (_bfac == "player" || (variable_struct_get(_ubv, "is_custom") ?? false)) _is_cust = true;
                }
                if (_is_cust) {
                    variable_struct_remove(obj_BlueprintManager.unlocked_blueprints, _ubk);
                }
            }
        }
        if (variable_instance_exists(obj_BlueprintManager, "all_blueprint_list") && is_array(obj_BlueprintManager.all_blueprint_list)) {
            for (var _abi = array_length(obj_BlueprintManager.all_blueprint_list) - 1; _abi >= 0; _abi--) {
                var _abv = obj_BlueprintManager.all_blueprint_list[_abi];
                if (is_struct(_abv)) {
                    var _abid = string(variable_struct_get(_abv, "id") ?? "");
                    var _abfac = variable_struct_get(_abv, "faction_id") ?? "";
                    if (string_pos("custom", _abid) > 0 || string_pos("bp_cert_", _abid) > 0 || string_pos("bp_ancestral", _abid) > 0 || _abfac == "player" || (variable_struct_get(_abv, "is_custom") ?? false)) {
                        array_delete(obj_BlueprintManager.all_blueprint_list, _abi, 1);
                    }
                }
            }
        }
    }
};

report_art_bug = function(_room_name, _theater_name, _unit_callsign, _sprite_idle, _sprite_action, _portrait, _note) {
    var _path = "art_bug_reports.json";
    var _arr = [];
    if (file_exists(_path)) {
        try {
            var _fr = file_text_open_read(_path);
            if (_fr != -1) {
                var _raw = "";
                while (!file_text_eof(_fr)) {
                    _raw += file_text_readln(_fr);
                }
                file_text_close(_fr);
                if (string_trim(_raw) != "") {
                    var _parsed = json_parse(_raw);
                    if (is_array(_parsed)) {
                        _arr = _parsed;
                    }
                }
            }
        } catch (_e_read) {
            _arr = [];
        }
    }
    var _entry = {
        timestamp: date_datetime_string(date_current_datetime()),
        room: string(_room_name),
        theater: string(_theater_name),
        unit_callsign: string(_unit_callsign),
        sprite_idle: string(_sprite_idle),
        sprite_action: string(_sprite_action),
        portrait: string(_portrait),
        note: string(_note)
    };
    array_push(_arr, _entry);
    try {
        var _fw = file_text_open_write(_path);
        if (_fw != -1) {
            file_text_write_string(_fw, json_stringify(_arr, true));
            file_text_close(_fw);
            return true;
        }
    } catch (_e_write) {
        show_debug_message("[ART BUG REPORT] Write error: " + string(_e_write));
    }
    return false;
};

ensure_wave2_state();

// Load and apply persistent user settings (volume, mute, fullscreen, combat speed, duels)
scr_load_settings();
scr_apply_settings();

// Initialize Hearts of Iron IV style Technology Research Tree
scr_research_init();

// Transition from initialization room to the main HQ Command Deck
if (room == rm_init) {
    show_debug_message("[obj_GameManager] Core initialization complete in rm_init. Transitioning to rm_hq_terminal...");
    room_goto(rm_hq_terminal);
}
