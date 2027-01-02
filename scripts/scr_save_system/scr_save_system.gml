/// @description scr_save_system
// Comprehensive JSON Save & Load Serialization for PMC Core Managers
// Adheres strictly to docs/01_core_architecture.md

/// @function scr_save_game(_slot_name, _silent)
/// @param {String} [_slot_name] Filename of save slot (default: "pmc_save_slot_1.json")
/// @param {Bool} [_silent] If true, suppresses toast notification (for automatic turn autosaves)
/// @returns {Bool} True if save succeeded, false otherwise
function scr_save_game(_slot_name = "pmc_save_slot_1.json", _silent = false) {
    try {
        var _save_data = {
            version: "1.0.0",
            timestamp: string(current_year) + "-" + string(current_month) + "-" + string(current_day),
            game_state: undefined,
            faction_state: undefined,
            blueprint_state: undefined
        };

        // 1. Pack obj_GameManager state
        if (instance_exists(obj_GameManager)) {
            if (variable_instance_exists(obj_GameManager, "ensure_pmc_profile")) obj_GameManager.ensure_pmc_profile();
            _save_data.game_state = {
                funds: obj_GameManager.funds,
                escrow_funds: obj_GameManager.escrow_funds,
                rd_points: (variable_instance_exists(obj_GameManager, "rd_points") ? obj_GameManager.rd_points : 0),
                current_turn: obj_GameManager.current_turn,
                current_cycle_year: obj_GameManager.current_cycle_year,
                current_cycle_day: obj_GameManager.current_cycle_day,
                timeline_era: (variable_instance_exists(obj_GameManager, "timeline_era") ? obj_GameManager.timeline_era : 1),
                campaign_difficulty: (variable_instance_exists(obj_GameManager, "campaign_difficulty") ? obj_GameManager.campaign_difficulty : "STANDARD"),
                difficulty_starter_bonus_applied: (variable_instance_exists(obj_GameManager, "difficulty_starter_bonus_applied") ? obj_GameManager.difficulty_starter_bonus_applied : true),
                total_sorties_won: (variable_instance_exists(obj_GameManager, "total_sorties_won") ? obj_GameManager.total_sorties_won : 0),
                supply_starvation: (variable_instance_exists(obj_GameManager, "supply_starvation") ? obj_GameManager.supply_starvation : false),
                time_speed: obj_GameManager.time_speed,
                pmc_profile: obj_GameManager.pmc_profile,
                inventory: obj_GameManager.inventory,
                facilities: obj_GameManager.facilities,
                nodes: (variable_instance_exists(obj_GameManager, "nodes") ? obj_GameManager.nodes : []),
                flagship: (variable_instance_exists(obj_GameManager, "flagship") ? obj_GameManager.flagship : undefined),
                research_system: obj_GameManager.research_system,
                has_completed_intro: obj_GameManager.has_completed_intro,
                has_completed_prologue: (variable_instance_exists(obj_GameManager, "has_completed_prologue") ? obj_GameManager.has_completed_prologue : false),
                boarding_defense_pending: (variable_instance_exists(obj_GameManager, "boarding_defense_pending") ? obj_GameManager.boarding_defense_pending : false),
                selected_sortie_indices: (variable_instance_exists(obj_GameManager, "selected_sortie_indices") ? obj_GameManager.selected_sortie_indices : [0, 1, 2, 3]),
                active_sortie_ids: (variable_instance_exists(obj_GameManager, "active_sortie_ids") ? obj_GameManager.active_sortie_ids : []),
                has_completed_tutorial: (variable_instance_exists(obj_GameManager, "has_completed_tutorial") ? obj_GameManager.has_completed_tutorial : false),
                tutorial_step: (variable_instance_exists(obj_GameManager, "tutorial_step") ? obj_GameManager.tutorial_step : 0),
                tutorial_active: (variable_instance_exists(obj_GameManager, "tutorial_active") ? obj_GameManager.tutorial_active : true),
                foundry_lineage: (variable_instance_exists(obj_GameManager, "foundry_lineage") ? obj_GameManager.foundry_lineage : 0),
                has_calibrated_foundry: (variable_instance_exists(obj_GameManager, "has_calibrated_foundry") ? obj_GameManager.has_calibrated_foundry : false),
                chassis_salvage_progress: (variable_instance_exists(obj_GameManager, "chassis_salvage_progress") ? obj_GameManager.chassis_salvage_progress : {}),
                unlocked_foreign_chassis: (variable_instance_exists(obj_GameManager, "unlocked_foreign_chassis") ? obj_GameManager.unlocked_foreign_chassis : {}),
                foundry_variants: (variable_instance_exists(obj_GameManager, "foundry_variants") ? obj_GameManager.foundry_variants : []),
                certified_blueprints: (variable_instance_exists(obj_GameManager, "certified_blueprints") ? obj_GameManager.certified_blueprints : []),
                foundry_batch_queue: (variable_instance_exists(obj_GameManager, "foundry_batch_queue") ? obj_GameManager.foundry_batch_queue : []),
                fab_bays_used: (variable_instance_exists(obj_GameManager, "fab_bays_used") ? obj_GameManager.fab_bays_used : 0),
                has_seen_syndicate_standdown: (variable_instance_exists(obj_GameManager, "has_seen_syndicate_standdown") ? obj_GameManager.has_seen_syndicate_standdown : false),
                has_seen_ep01: (variable_instance_exists(obj_GameManager, "has_seen_ep01") ? obj_GameManager.has_seen_ep01 : false),
                has_seen_cabin_intro: (variable_instance_exists(obj_GameManager, "has_seen_cabin_intro") ? obj_GameManager.has_seen_cabin_intro : false),
                has_completed_dossier: (variable_instance_exists(obj_GameManager, "has_completed_dossier") ? obj_GameManager.has_completed_dossier : false),
                has_dismissed_title_screen: (variable_instance_exists(obj_GameManager, "has_dismissed_title_screen") ? obj_GameManager.has_dismissed_title_screen : true),
                campaign_won: (variable_instance_exists(obj_GameManager, "campaign_won") ? obj_GameManager.campaign_won : false),
                campaign_victory_claimed: (variable_instance_exists(obj_GameManager, "campaign_victory_claimed") ? obj_GameManager.campaign_victory_claimed : false),
                campaign_victory_path: (variable_instance_exists(obj_GameManager, "campaign_victory_path") ? obj_GameManager.campaign_victory_path : ""),
                campaign_victory_data: (variable_instance_exists(obj_GameManager, "campaign_victory_data") ? obj_GameManager.campaign_victory_data : undefined),
                pending_victory_modal: (variable_instance_exists(obj_GameManager, "pending_victory_modal") ? obj_GameManager.pending_victory_modal : false),
                campaign_victory_shown: (variable_instance_exists(obj_GameManager, "campaign_victory_shown") ? obj_GameManager.campaign_victory_shown : false),
                campaign_endless_mode: (variable_instance_exists(obj_GameManager, "campaign_endless_mode") ? obj_GameManager.campaign_endless_mode : false),
                flagship_captured_game_over: (variable_instance_exists(obj_GameManager, "flagship_captured_game_over") ? obj_GameManager.flagship_captured_game_over : false),
                ultimatum_cooldown: (variable_instance_exists(obj_GameManager, "ultimatum_cooldown") ? obj_GameManager.ultimatum_cooldown : 0),
                active_alloy_bounty: (variable_instance_exists(obj_GameManager, "active_alloy_bounty") ? obj_GameManager.active_alloy_bounty : undefined),
                alloy_patent_royalties: (variable_instance_exists(obj_GameManager, "alloy_patent_royalties") ? obj_GameManager.alloy_patent_royalties : 0),
                licensed_faction_alloy_traits: (variable_instance_exists(obj_GameManager, "licensed_faction_alloy_traits") ? obj_GameManager.licensed_faction_alloy_traits : { faction_a: [], faction_b: [], faction_c: [], faction_d: [] }),
                alloy_spec_tenders: (variable_instance_exists(obj_GameManager, "alloy_spec_tenders") ? obj_GameManager.alloy_spec_tenders : []),
                command_feed: (variable_instance_exists(obj_GameManager, "command_feed") ? obj_GameManager.command_feed : []),
                active_faction_crisis: (variable_instance_exists(obj_GameManager, "active_faction_crisis") ? obj_GameManager.active_faction_crisis : undefined),
                resolved_faction_crises: (variable_instance_exists(obj_GameManager, "resolved_faction_crises") ? obj_GameManager.resolved_faction_crises : {}),
                cyber_vanguard_active: (variable_instance_exists(obj_GameManager, "cyber_vanguard_active") ? obj_GameManager.cyber_vanguard_active : false),
                cyber_pilots_unlocked: (variable_instance_exists(obj_GameManager, "cyber_pilots_unlocked") ? obj_GameManager.cyber_pilots_unlocked : false),
                salvaged_ace_parts: (variable_instance_exists(obj_GameManager, "salvaged_ace_parts") ? obj_GameManager.salvaged_ace_parts : []),
                war_bond_portfolio: (variable_instance_exists(obj_GameManager, "war_bond_portfolio") ? obj_GameManager.war_bond_portfolio : []),
                subcontract_orders: (variable_instance_exists(obj_GameManager, "subcontract_orders") ? obj_GameManager.subcontract_orders : []),
                leaked_knockoff_blueprints: (variable_instance_exists(obj_GameManager, "leaked_knockoff_blueprints") ? obj_GameManager.leaked_knockoff_blueprints : []),
                black_market_auction: (variable_instance_exists(obj_GameManager, "black_market_auction") ? obj_GameManager.black_market_auction : undefined),
                archeotech_cores_inventory: (variable_instance_exists(obj_GameManager, "archeotech_cores_inventory") ? obj_GameManager.archeotech_cores_inventory : []),
                pending_foundry_audit: (variable_instance_exists(obj_GameManager, "pending_foundry_audit") ? obj_GameManager.pending_foundry_audit : undefined),
                active_squad_formation: (variable_instance_exists(obj_GameManager, "active_squad_formation") ? obj_GameManager.active_squad_formation : "NONE"),
                post_victory_contract_mode: (variable_instance_exists(obj_GameManager, "post_victory_contract_mode") ? obj_GameManager.post_victory_contract_mode : ""),
                antitrust_threat_pending: (variable_instance_exists(obj_GameManager, "antitrust_threat_pending") ? obj_GameManager.antitrust_threat_pending : false),
                endless_contracts_completed: (variable_instance_exists(obj_GameManager, "endless_contracts_completed") ? obj_GameManager.endless_contracts_completed : 0),
                active_mutators: (variable_instance_exists(obj_GameManager, "active_mutators") ? obj_GameManager.active_mutators : []),
                ng_plus_legacy_enabled: (variable_instance_exists(obj_GameManager, "ng_plus_legacy_enabled") ? obj_GameManager.ng_plus_legacy_enabled : false),
                ng_plus_generation: (variable_instance_exists(obj_GameManager, "ng_plus_generation") ? obj_GameManager.ng_plus_generation : 0),
                battle_attacked_factions: (variable_instance_exists(obj_GameManager, "battle_attacked_factions") ? obj_GameManager.battle_attacked_factions : []),
                blueprint_weakness_bonuses: (variable_instance_exists(obj_GameManager, "blueprint_weakness_bonuses") ? obj_GameManager.blueprint_weakness_bonuses : {}),
                first_mobile_suit_deployed: (variable_instance_exists(obj_GameManager, "first_mobile_suit_deployed") ? obj_GameManager.first_mobile_suit_deployed : false),
                reverse_engineering_unlocked: (variable_instance_exists(obj_GameManager, "reverse_engineering_unlocked") ? obj_GameManager.reverse_engineering_unlocked : false),
                reverse_engineering_progress: (variable_instance_exists(obj_GameManager, "reverse_engineering_progress") ? obj_GameManager.reverse_engineering_progress : { corp_vhi: 0.0, corp_aod: 0.0, corp_rust: 0.0, corp_hats: 0.0 }),
                story_episodes_seen: (variable_instance_exists(obj_GameManager, "story_episodes_seen") && is_struct(obj_GameManager.story_episodes_seen) ? obj_GameManager.story_episodes_seen : {}),
                pending_ultimatum: (variable_instance_exists(obj_GameManager, "pending_ultimatum") ? obj_GameManager.pending_ultimatum : undefined),
                pending_poaching_offer: (variable_instance_exists(obj_GameManager, "pending_poaching_offer") ? obj_GameManager.pending_poaching_offer : undefined),
                pending_sector_defense: (variable_instance_exists(obj_GameManager, "pending_sector_defense") ? obj_GameManager.pending_sector_defense : undefined),
                pending_raid: (variable_instance_exists(obj_GameManager, "pending_raid") ? obj_GameManager.pending_raid : undefined),
                active_event_popup: (variable_instance_exists(obj_GameManager, "active_event_popup") ? obj_GameManager.active_event_popup : undefined),
                pending_crisis_modal: (variable_instance_exists(obj_GameManager, "pending_crisis_modal") ? obj_GameManager.pending_crisis_modal : false),
                pending_memorial_wake: (variable_instance_exists(obj_GameManager, "pending_memorial_wake") ? obj_GameManager.pending_memorial_wake : undefined),
                show_campaign_victory_modal: (variable_instance_exists(obj_GameManager, "show_campaign_victory_modal") ? obj_GameManager.show_campaign_victory_modal : false),
                rival_corporations: (variable_instance_exists(obj_GameManager, "rival_corporations") ? obj_GameManager.rival_corporations : undefined),
                pmc_market_share_pct: (variable_instance_exists(obj_GameManager, "pmc_market_share_pct") ? obj_GameManager.pmc_market_share_pct : 5),
                pmc_prev_market_share_pct: (variable_instance_exists(obj_GameManager, "pmc_prev_market_share_pct") ? obj_GameManager.pmc_prev_market_share_pct : (variable_instance_exists(obj_GameManager, "pmc_market_share_pct") ? obj_GameManager.pmc_market_share_pct : 5)),
                sol_monopoly_achieved: (variable_instance_exists(obj_GameManager, "sol_monopoly_achieved") ? obj_GameManager.sol_monopoly_achieved : false),
                player_stolen_blueprints: (variable_instance_exists(obj_GameManager, "player_stolen_blueprints") ? obj_GameManager.player_stolen_blueprints : []),
                player_leaked_alloys: (variable_instance_exists(obj_GameManager, "player_leaked_alloys") ? obj_GameManager.player_leaked_alloys : []),
                player_royalty_setback_turns: (variable_instance_exists(obj_GameManager, "player_royalty_setback_turns") ? obj_GameManager.player_royalty_setback_turns : 0),
                player_rd_freeze_turns: (variable_instance_exists(obj_GameManager, "player_rd_freeze_turns") ? obj_GameManager.player_rd_freeze_turns : 0),
                player_market_edge_vs: (variable_instance_exists(obj_GameManager, "player_market_edge_vs") ? obj_GameManager.player_market_edge_vs : {}),
                player_contract_undercut_turns: (variable_instance_exists(obj_GameManager, "player_contract_undercut_turns") ? obj_GameManager.player_contract_undercut_turns : 0),
                resource_scarcity_surcharges: (variable_instance_exists(obj_GameManager, "resource_scarcity_surcharges") ? obj_GameManager.resource_scarcity_surcharges : { Tungsten: 0.0, Tritium: 0.0, Silica: 0.0, Flux: 0.0 }),
                daily_executive_brief: (variable_instance_exists(obj_GameManager, "daily_executive_brief") ? obj_GameManager.daily_executive_brief : undefined),
                daily_extractions_used: (variable_instance_exists(obj_GameManager, "daily_extractions_used") ? obj_GameManager.daily_extractions_used : 0),
                daily_drills_used: (variable_instance_exists(obj_GameManager, "daily_drills_used") ? obj_GameManager.daily_drills_used : 0),
                trial_telemetry_claimed: (variable_instance_exists(obj_GameManager, "trial_telemetry_claimed") && is_struct(obj_GameManager.trial_telemetry_claimed) ? obj_GameManager.trial_telemetry_claimed : {}),
                daily_extractions_max: (variable_instance_exists(obj_GameManager, "daily_extractions_max") ? obj_GameManager.daily_extractions_max : 3)
            };
        }

        // 2. Pack obj_FactionManager state
        if (instance_exists(obj_FactionManager)) {
            _save_data.faction_state = {
                faction_standing: obj_FactionManager.faction_standing,
                factions: obj_FactionManager.factions,
                active_contracts: obj_FactionManager.active_contracts,
                available_contracts: obj_FactionManager.available_contracts,
                mass_production_contracts: (variable_instance_exists(obj_FactionManager, "mass_production_contracts") ? obj_FactionManager.mass_production_contracts : undefined),
                diplomatic_relations: (variable_instance_exists(obj_FactionManager, "diplomatic_relations") ? obj_FactionManager.diplomatic_relations : undefined),
                territory_database: (variable_instance_exists(obj_FactionManager, "territory_database") ? obj_FactionManager.territory_database : undefined),
                war_demographics: (variable_instance_exists(obj_FactionManager, "war_demographics") ? obj_FactionManager.war_demographics : undefined),
                arms_race_state: (variable_instance_exists(obj_FactionManager, "arms_race_state") ? obj_FactionManager.arms_race_state : undefined),
                pmc_war_contribution: (variable_instance_exists(obj_FactionManager, "pmc_war_contribution") ? obj_FactionManager.pmc_war_contribution : 5),
                global_casualties_m: (variable_instance_exists(obj_FactionManager, "global_casualties_m") ? obj_FactionManager.global_casualties_m : 0.0),
                pending_peace_settlement: (variable_instance_exists(obj_FactionManager, "pending_peace_settlement") ? obj_FactionManager.pending_peace_settlement : undefined),
                subcontract_arms_race_heat: (variable_instance_exists(obj_FactionManager, "subcontract_arms_race_heat") ? obj_FactionManager.subcontract_arms_race_heat : { faction_a: 0, faction_b: 0, faction_c: 0, faction_d: 0, faction_e: 0, faction_f: 0 }),
                counter_hegemony_bloc: (variable_instance_exists(obj_FactionManager, "counter_hegemony_bloc") ? obj_FactionManager.counter_hegemony_bloc : { active: false, cohesion: 0, member_factions: [], peace_truce_turns_left: 0, summit_resolved: false }),
                pending_sol_peace_conference: (variable_instance_exists(obj_FactionManager, "pending_sol_peace_conference") ? obj_FactionManager.pending_sol_peace_conference : false),
                peace_annex_only: (variable_instance_exists(obj_FactionManager, "peace_annex_only") ? obj_FactionManager.peace_annex_only : false),
                salvage_double_active: (variable_instance_exists(obj_FactionManager, "salvage_double_active") ? obj_FactionManager.salvage_double_active : false),
                mars_unlocked: (variable_instance_exists(obj_FactionManager, "mars_unlocked") ? obj_FactionManager.mars_unlocked : false)
            };
        }

        // 2b. Pack Living Galaxy Pilots, Nemeses & Dragon Force Brig (obj_NemesisManager)
        if (instance_exists(obj_NemesisManager)) {
            var _nm = obj_NemesisManager;
            if (variable_instance_exists(_nm, "prisoner_list")) _save_data.prisoner_list = _nm.prisoner_list;
            if (variable_instance_exists(_nm, "active_nemeses")) _save_data.active_nemeses = _nm.active_nemeses;
            if (variable_instance_exists(_nm, "named_rivals")) _save_data.named_rivals = _nm.named_rivals;
            if (variable_instance_exists(_nm, "executed_list")) _save_data.executed_list = _nm.executed_list;
            if (variable_instance_exists(_nm, "characters_map") && is_struct(_nm.characters_map)) {
                var _pilot_deltas = {};
                var _cids = _nm.character_id_list;
                for (var ci = 0; ci < array_length(_cids); ci++) {
                    var _cid = _cids[ci];
                    var _ch = variable_struct_get(_nm.characters_map, _cid);
                    if (!is_struct(_ch)) continue;
                    variable_struct_set(_pilot_deltas, _cid, {
                        gunnery: variable_struct_get(_ch, "gunnery") ?? 65,
                        reflex: variable_struct_get(_ch, "reflex") ?? 65,
                        resolve: variable_struct_get(_ch, "resolve") ?? 65,
                        xp: variable_struct_get(_ch, "xp") ?? 0,
                        kills: variable_struct_get(_ch, "kills") ?? 0,
                        sorties: variable_struct_get(_ch, "sorties") ?? 0,
                        rank: variable_struct_get(_ch, "rank") ?? "Rookie",
                        rank_idx: variable_struct_get(_ch, "rank_idx") ?? 0,
                        is_ace: variable_struct_get(_ch, "is_ace") ?? false,
                        ace_perk: variable_struct_get(_ch, "ace_perk") ?? "",
                        is_alive: variable_struct_get(_ch, "is_alive") ?? true,
                        is_imprisoned: variable_struct_get(_ch, "is_imprisoned") ?? false,
                        status: variable_struct_get(_ch, "status") ?? "ACTIVE",
                        fatigue: variable_struct_get(_ch, "fatigue") ?? 0,
                        grudge: variable_struct_get(_ch, "grudge") ?? 0,
                        morale: variable_struct_get(_ch, "morale") ?? 75,
                        current_faction_id: variable_struct_get(_ch, "current_faction_id") ?? (variable_struct_get(_ch, "faction_id") ?? "independent"),
                        brig_loyalty: variable_struct_get(_ch, "brig_loyalty") ?? 60,
                        brig_turns_held: variable_struct_get(_ch, "brig_turns_held") ?? 0,
                        times_released: variable_struct_get(_ch, "times_released") ?? 0,
                        home_faction: variable_struct_get(_ch, "home_faction") ?? "independent",
                        is_former_rival: variable_struct_get(_ch, "is_former_rival") ?? false,
                        former_rival_faction: variable_struct_get(_ch, "former_rival_faction") ?? "",
                        mech_bonds: variable_struct_get(_ch, "mech_bonds") ?? {},
                        shared_sorties: variable_struct_get(_ch, "shared_sorties") ?? {},
                        combat_trauma_mode: variable_struct_get(_ch, "combat_trauma_mode") ?? "",
                        trauma_rehab_turns: variable_struct_get(_ch, "trauma_rehab_turns") ?? 0,
                        has_cyber_splice: variable_struct_get(_ch, "has_cyber_splice") ?? false,
                        rank_perks: variable_struct_get(_ch, "rank_perks") ?? [],
                        mutated_traits: variable_struct_get(_ch, "mutated_traits") ?? [],
                        doctrine: variable_struct_get(_ch, "doctrine") ?? "",
                        doctrine_perks: variable_struct_get(_ch, "doctrine_perks") ?? [],
                        wingman_id: variable_struct_get(_ch, "wingman_id") ?? "",
                        twin_bonds: variable_struct_get(_ch, "twin_bonds") ?? {},
                        support_def_bonds: variable_struct_get(_ch, "support_def_bonds") ?? {},
                        commander_salary_reduced: variable_struct_get(_ch, "commander_salary_reduced") ?? false
                    });
                }
                _save_data.nemesis_pilot_states = _pilot_deltas;
            }
        }

        // 3. Pack obj_BlueprintManager state
        if (instance_exists(obj_BlueprintManager)) {
            _save_data.blueprint_state = {
                unlocked_blueprints: obj_BlueprintManager.unlocked_blueprints,
                unlocked_components: obj_BlueprintManager.unlocked_components,
                unlocked_recipes: obj_BlueprintManager.unlocked_recipes,
                masterwork_inventory: obj_BlueprintManager.masterwork_inventory,
                discovered_alloy_codex: (variable_instance_exists(obj_BlueprintManager, "discovered_alloy_codex") ? obj_BlueprintManager.discovered_alloy_codex : [])
            };
        }

        // 3b. Pack HQ Crucible / Refinery state (falling back to obj_GameManager.hq_state_cache when in rm_combat)
        if (instance_exists(obj_HQTerminal)) {
            var _hq_pack = {
                refinery_method_idx: obj_HQTerminal.refinery_method_idx,
                refinery_purity_mult: obj_HQTerminal.refinery_purity_mult,
                crucible_vent_count: (variable_instance_exists(obj_HQTerminal, "crucible_vent_count") ? max(0, obj_HQTerminal.crucible_vent_count) : 0),
                crucible_process_method: obj_HQTerminal.crucible_process_method,
                discovered_master_alloys: (variable_instance_exists(obj_HQTerminal, "discovered_master_alloys") ? obj_HQTerminal.discovered_master_alloys : {}),
                squad_slot_roles: obj_HQTerminal.squad_slot_roles,
                campaign_victory_shown: obj_HQTerminal.campaign_victory_shown,
                campaign_endless_mode: obj_HQTerminal.campaign_endless_mode,
                patron_summons_modal: (variable_instance_exists(obj_HQTerminal, "patron_summons_modal") ? bool(obj_HQTerminal.patron_summons_modal) : false),
                salvager_intro_active: (variable_instance_exists(obj_HQTerminal, "salvager_intro_active") ? bool(obj_HQTerminal.salvager_intro_active) : false)
            };
            _save_data.hq_state = _hq_pack;
            if (instance_exists(obj_GameManager)) {
                obj_GameManager.hq_state_cache = _hq_pack;
            }
        } else if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "hq_state_cache") && is_struct(obj_GameManager.hq_state_cache)) {
            var _hqc = obj_GameManager.hq_state_cache;
            _save_data.hq_state = {
                refinery_method_idx: variable_struct_get(_hqc, "refinery_method_idx") ?? 0,
                refinery_purity_mult: variable_struct_get(_hqc, "refinery_purity_mult") ?? 1.0,
                crucible_vent_count: max(0, real(variable_struct_get(_hqc, "crucible_vent_count") ?? 0)),
                crucible_process_method: variable_struct_get(_hqc, "crucible_process_method") ?? "OIL_QUENCH",
                discovered_master_alloys: (variable_struct_exists(_hqc, "discovered_master_alloys") && is_struct(_hqc.discovered_master_alloys)) ? _hqc.discovered_master_alloys : {},
                squad_slot_roles: (variable_struct_exists(_hqc, "squad_slot_roles") && is_array(_hqc.squad_slot_roles) && array_length(_hqc.squad_slot_roles) == 4) ? _hqc.squad_slot_roles : ["VANGUARD", "ASSAULT", "ASSAULT", "SUPPORT"],
                campaign_victory_shown: bool(variable_struct_get(_hqc, "campaign_victory_shown") ?? obj_GameManager.campaign_victory_shown),
                campaign_endless_mode: bool(variable_struct_get(_hqc, "campaign_endless_mode") ?? obj_GameManager.campaign_endless_mode),
                patron_summons_modal: bool(variable_struct_get(_hqc, "patron_summons_modal") ?? false),
                salvager_intro_active: bool(variable_struct_get(_hqc, "salvager_intro_active") ?? false)
            };
        }

        // 4. Serialize to JSON string
        var _json_string = json_stringify(_save_data);
        var _file = file_text_open_write(_slot_name);
        if (_file != -1) {
            file_text_write_string(_file, _json_string);
            file_text_close(_file);
            show_debug_message("[scr_save_system] Game successfully serialized to '" + string(_slot_name) + "'");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.title_has_save = true;
                if (!_silent) obj_HQTerminal.show_toast("PROGRESS SAVED: '" + string(_slot_name) + "'", c_lime);
            }
            return true;
        } else {
            show_debug_message("[scr_save_system] ERROR: Could not open file '" + string(_slot_name) + "' for writing.");
            return false;
        }
    } catch (_ex) {
        show_debug_message("[scr_save_system] EXCEPTION during save: " + string(_ex));
        return false;
    }
}

/// @function scr_load_game(_slot_name)
/// @param {String} [_slot_name] Filename of save slot (default: "pmc_save_slot_1.json")
/// @returns {Bool} True if load succeeded, false otherwise
function scr_load_game(_slot_name = "pmc_save_slot_1.json") {
    try {
        if (!file_exists(_slot_name)) {
            show_debug_message("[scr_save_system] Load aborted: File '" + string(_slot_name) + "' does not exist.");
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("NO SAVE FOUND: '" + string(_slot_name) + "'", c_orange);
            }
            return false;
        }

        var _buf = buffer_load(_slot_name);
        if (_buf == -1) return false;
        var _json_string = buffer_read(_buf, buffer_string);
        buffer_delete(_buf);

        var _save_data = json_parse(_json_string);
        if (!is_struct(_save_data)) {
            show_debug_message("[scr_save_system] ERROR: Invalid JSON structure in '" + string(_slot_name) + "'");
            return false;
        }

        // 1. Unpack into obj_GameManager
        if (instance_exists(obj_GameManager) && is_struct(variable_struct_get(_save_data, "game_state"))) {
            var _gs = _save_data.game_state;
            if (variable_struct_exists(_gs, "funds")) obj_GameManager.funds = _gs.funds;
            if (variable_struct_exists(_gs, "escrow_funds")) obj_GameManager.escrow_funds = _gs.escrow_funds;
            if (variable_struct_exists(_gs, "rd_points") && is_numeric(_gs.rd_points)) obj_GameManager.rd_points = _gs.rd_points;
            else obj_GameManager.rd_points = 0;
            if (variable_struct_exists(_gs, "current_turn")) obj_GameManager.current_turn = _gs.current_turn;
            if (variable_struct_exists(_gs, "current_cycle_year")) obj_GameManager.current_cycle_year = _gs.current_cycle_year;
            if (variable_struct_exists(_gs, "current_cycle_day")) obj_GameManager.current_cycle_day = _gs.current_cycle_day;
            if (variable_struct_exists(_gs, "timeline_era")) obj_GameManager.timeline_era = _gs.timeline_era;
            if (variable_struct_exists(_gs, "total_sorties_won")) obj_GameManager.total_sorties_won = _gs.total_sorties_won;
            if (variable_struct_exists(_gs, "supply_starvation")) obj_GameManager.supply_starvation = _gs.supply_starvation;
            if (variable_struct_exists(_gs, "time_speed")) obj_GameManager.time_speed = _gs.time_speed;
            if (variable_struct_exists(_gs, "pmc_profile") && is_struct(_gs.pmc_profile)) {
                obj_GameManager.pmc_profile = _gs.pmc_profile;
                if (variable_instance_exists(obj_GameManager, "ensure_pmc_profile")) obj_GameManager.ensure_pmc_profile();
            } else {
                if (is_struct(obj_GameManager.pmc_profile)) {
                    obj_GameManager.pmc_profile.callsign = "IRON_RIDGE";
                    obj_GameManager.pmc_profile.banner_color_id = "COBALT_CYAN";
                    obj_GameManager.pmc_profile.banner_color_hex = "#00DCFF";
                    obj_GameManager.pmc_profile.banner_color = make_color_rgb(0, 220, 255);
                    obj_GameManager.pmc_profile.emblem_id = "SHIELD";
                }
                if (variable_instance_exists(obj_GameManager, "ensure_pmc_profile")) obj_GameManager.ensure_pmc_profile();
            }
            if (variable_struct_exists(_gs, "inventory")) obj_GameManager.inventory = _gs.inventory;
            if (instance_exists(obj_GameManager) && is_struct(obj_GameManager.inventory)) {
                var _def_parts = obj_GameManager.get_starter_parts_struct();
                if (!variable_struct_exists(obj_GameManager.inventory, "parts") || !is_struct(obj_GameManager.inventory.parts)) {
                    obj_GameManager.inventory.parts = _def_parts;
                } else {
                    var _slot_keys = ["heads", "torsos", "arms", "legs", "backpacks", "weapons"];
                    for (var _ski = 0; _ski < array_length(_slot_keys); _ski++) {
                        var _sk = _slot_keys[_ski];
                        var _arr_p = variable_struct_get(obj_GameManager.inventory.parts, _sk);
                        if (!is_array(_arr_p) || array_length(_arr_p) == 0) {
                            variable_struct_set(obj_GameManager.inventory.parts, _sk, variable_struct_get(_def_parts, _sk));
                        } else {
                            for (var _pi = 0; _pi < array_length(_arr_p); _pi++) {
                                if (is_struct(_arr_p[_pi])) {
                                    if (!variable_struct_exists(_arr_p[_pi], "slot")) _arr_p[_pi].slot = _sk;
                                    if (!variable_struct_exists(_arr_p[_pi], "quality_grade")) _arr_p[_pi].quality_grade = "B";
                                }
                            }
                        }
                    }
                }
            }
            if (variable_struct_exists(_gs, "facilities")) obj_GameManager.facilities = _gs.facilities;
            if (variable_struct_exists(_gs, "nodes") && is_array(_gs.nodes)) obj_GameManager.nodes = _gs.nodes;
            if (variable_struct_exists(_gs, "flagship") && is_struct(_gs.flagship)) obj_GameManager.flagship = _gs.flagship;
            if (variable_instance_exists(obj_GameManager, "ensure_flagship_nav_fields")) {
                obj_GameManager.ensure_flagship_nav_fields();
            }
            if (is_struct(obj_GameManager.flagship)) {
                if (!variable_struct_exists(obj_GameManager.flagship, "under_siege")) obj_GameManager.flagship.under_siege = false;
                if (!variable_struct_exists(obj_GameManager.flagship, "siege_attacker")) obj_GameManager.flagship.siege_attacker = "";
                if (!variable_struct_exists(obj_GameManager.flagship, "siege_attacker_name")) obj_GameManager.flagship.siege_attacker_name = "";
            }
            if (variable_struct_exists(_gs, "research_system") && is_struct(_gs.research_system)) {
                obj_GameManager.research_system = _gs.research_system;
            }
            if (variable_struct_exists(_gs, "has_completed_intro")) obj_GameManager.has_completed_intro = _gs.has_completed_intro;
            if (variable_struct_exists(_gs, "has_completed_prologue")) obj_GameManager.has_completed_prologue = _gs.has_completed_prologue;
            obj_GameManager.boarding_defense_pending = (variable_struct_exists(_gs, "boarding_defense_pending") ? _gs.boarding_defense_pending : false);
            if (variable_struct_exists(_gs, "selected_sortie_indices") && is_array(_gs.selected_sortie_indices)) obj_GameManager.selected_sortie_indices = _gs.selected_sortie_indices;
            if (variable_struct_exists(_gs, "active_sortie_ids") && is_array(_gs.active_sortie_ids)) obj_GameManager.active_sortie_ids = _gs.active_sortie_ids;
            if (variable_instance_exists(obj_GameManager, "sync_sortie_ids")) obj_GameManager.sync_sortie_ids();
            if (variable_struct_exists(_gs, "has_completed_tutorial")) obj_GameManager.has_completed_tutorial = _gs.has_completed_tutorial;
            if (variable_struct_exists(_gs, "tutorial_step")) obj_GameManager.tutorial_step = _gs.tutorial_step;
            if (variable_struct_exists(_gs, "tutorial_active")) obj_GameManager.tutorial_active = _gs.tutorial_active;
            if (variable_struct_exists(_gs, "foundry_lineage")) obj_GameManager.foundry_lineage = _gs.foundry_lineage;
            if (variable_struct_exists(_gs, "has_calibrated_foundry")) obj_GameManager.has_calibrated_foundry = _gs.has_calibrated_foundry;
            if (variable_struct_exists(_gs, "chassis_salvage_progress") && is_struct(_gs.chassis_salvage_progress)) obj_GameManager.chassis_salvage_progress = _gs.chassis_salvage_progress;
            if (variable_struct_exists(_gs, "unlocked_foreign_chassis") && is_struct(_gs.unlocked_foreign_chassis)) obj_GameManager.unlocked_foreign_chassis = _gs.unlocked_foreign_chassis;
            if (variable_struct_exists(_gs, "foundry_variants") && is_array(_gs.foundry_variants)) obj_GameManager.foundry_variants = _gs.foundry_variants;
            if (variable_struct_exists(_gs, "certified_blueprints") && is_array(_gs.certified_blueprints)) obj_GameManager.certified_blueprints = _gs.certified_blueprints;
            else obj_GameManager.certified_blueprints = [];
            if (variable_struct_exists(_gs, "foundry_batch_queue") && is_array(_gs.foundry_batch_queue)) obj_GameManager.foundry_batch_queue = _gs.foundry_batch_queue;
            else obj_GameManager.foundry_batch_queue = [];
            if (variable_struct_exists(_gs, "fab_bays_used") && is_numeric(_gs.fab_bays_used)) obj_GameManager.fab_bays_used = _gs.fab_bays_used;
            else obj_GameManager.fab_bays_used = 0;

            // Backwards-compatible normalization for Fix 3, 6, 12, 14 fields
            if (is_struct(obj_GameManager.inventory) && variable_struct_exists(obj_GameManager.inventory, "raw_materials") && is_struct(obj_GameManager.inventory.raw_materials)) {
                var _rm_load = obj_GameManager.inventory.raw_materials;
                var _rm_keys = variable_struct_get_names(_rm_load);
                if (variable_instance_exists(obj_GameManager, "normalize_raw_material_key")) {
                    for (var _rmi = 0; _rmi < array_length(_rm_keys); _rmi++) {
                        var _ok = _rm_keys[_rmi];
                        var _nk = obj_GameManager.normalize_raw_material_key(_ok);
                        var _ov = variable_struct_get(_rm_load, _ok);
                        if (_nk != _ok && is_numeric(_ov)) {
                            var _prev_nv = variable_struct_exists(_rm_load, _nk) ? (variable_struct_get(_rm_load, _nk) ?? 0) : 0;
                            variable_struct_set(_rm_load, _nk, max(0, _prev_nv + _ov));
                            variable_struct_remove(_rm_load, _ok);
                        }
                    }
                }
            }
            if (is_struct(obj_GameManager.inventory) && variable_struct_exists(obj_GameManager.inventory, "deployable_mechs") && is_array(obj_GameManager.inventory.deployable_mechs)) {
                for (var _dmi = 0; _dmi < array_length(obj_GameManager.inventory.deployable_mechs); _dmi++) {
                    var _dm_l = obj_GameManager.inventory.deployable_mechs[_dmi];
                    if (is_struct(_dm_l)) {
                        if (variable_instance_exists(obj_GameManager, "ensure_suit_exclusivity_fields")) {
                            obj_GameManager.ensure_suit_exclusivity_fields(_dm_l, false);
                        } else {
                            if (!variable_struct_exists(_dm_l, "is_starter_frame")) _dm_l.is_starter_frame = ((variable_struct_get(_dm_l, "id") ?? "") == "ms_salvager_starter_01");
                            if (!variable_struct_exists(_dm_l, "exclusive_faction_id")) _dm_l.exclusive_faction_id = "";
                            if (!variable_struct_exists(_dm_l, "exclusivity_turns_left")) _dm_l.exclusivity_turns_left = 0;
                        }
                        if (variable_instance_exists(obj_GameManager, "ensure_suit_visual_fields")) {
                            obj_GameManager.ensure_suit_visual_fields(_dm_l, false);
                        } else {
                            var _dm_al = string(variable_struct_get(_dm_l, "alloy_id") ?? "alloy_vanguard_comp");
                            if (_dm_al == "") _dm_al = "alloy_vanguard_comp";
                            var _dm_gr = string(variable_struct_get(_dm_l, "quality_grade") ?? "B");
                            if (!variable_struct_exists(_dm_l, "alloy_accent_idx") || !is_numeric(_dm_l.alloy_accent_idx)) _dm_l.alloy_accent_idx = scr_resolve_alloy_accent_index(_dm_al);
                            if (!variable_struct_exists(_dm_l, "tier_crest_idx") || !is_numeric(_dm_l.tier_crest_idx)) _dm_l.tier_crest_idx = scr_resolve_quality_crest_index(_dm_gr);
                        }
                        if (!variable_struct_exists(_dm_l, "paint_id")) _dm_l.paint_id = "paint_alloy";
                        if (!variable_struct_exists(_dm_l, "use_factory_paint")) _dm_l.use_factory_paint = (_dm_l.paint_id == "paint_factory");
                        if (variable_struct_get(_dm_l, "is_player_custom") ?? false) {
                            scr_sync_mech_sd_sprite(_dm_l);
                        }
                    }
                }
            }
            if (is_array(obj_GameManager.certified_blueprints)) {
                for (var _cbi = 0; _cbi < array_length(obj_GameManager.certified_blueprints); _cbi++) {
                    var _cb_l = obj_GameManager.certified_blueprints[_cbi];
                    if (is_struct(_cb_l)) {
                        if (variable_instance_exists(obj_GameManager, "ensure_suit_exclusivity_fields")) {
                            obj_GameManager.ensure_suit_exclusivity_fields(_cb_l, true);
                        } else {
                            if (!variable_struct_exists(_cb_l, "exclusive_faction_id")) _cb_l.exclusive_faction_id = "";
                            if (!variable_struct_exists(_cb_l, "exclusivity_turns_left")) _cb_l.exclusivity_turns_left = 0;
                        }
                        if (variable_instance_exists(obj_GameManager, "ensure_suit_visual_fields")) {
                            obj_GameManager.ensure_suit_visual_fields(_cb_l, true);
                        } else {
                            var _cb_al = string(variable_struct_get(_cb_l, "alloy_id") ?? "alloy_vanguard_comp");
                            if (_cb_al == "") _cb_al = "alloy_vanguard_comp";
                            var _cb_gr = string(variable_struct_get(_cb_l, "locked_grade") ?? (variable_struct_get(_cb_l, "grade") ?? "B"));
                            if (!variable_struct_exists(_cb_l, "alloy_accent_idx") || !is_numeric(_cb_l.alloy_accent_idx)) _cb_l.alloy_accent_idx = scr_resolve_alloy_accent_index(_cb_al);
                            if (!variable_struct_exists(_cb_l, "tier_crest_idx") || !is_numeric(_cb_l.tier_crest_idx)) _cb_l.tier_crest_idx = scr_resolve_quality_crest_index(_cb_gr);
                        }
                    }
                }
            }
            if (is_array(obj_GameManager.foundry_batch_queue)) {
                for (var _fqi = 0; _fqi < array_length(obj_GameManager.foundry_batch_queue); _fqi++) {
                    var _fq_l = obj_GameManager.foundry_batch_queue[_fqi];
                    if (is_struct(_fq_l)) {
                        if (!variable_struct_exists(_fq_l, "order_type")) _fq_l.order_type = variable_struct_exists(_fq_l, "faction_id") ? "CONTRACT_ORDER" : "FOUNDRY_BATCH";
                        if (!variable_struct_exists(_fq_l, "mode")) _fq_l.mode = "MASS_PROD";
                        if (!variable_struct_exists(_fq_l, "bay_slots_used")) _fq_l.bay_slots_used = (_fq_l.order_type == "CONTRACT_ORDER") ? 1 : 0;
                        if (!variable_struct_exists(_fq_l, "units_remaining")) _fq_l.units_remaining = 0;
                        if (!variable_struct_exists(_fq_l, "units_per_turn")) _fq_l.units_per_turn = 1;
                    }
                }
            }
            if (variable_instance_exists(obj_GameManager, "recompute_fab_bays_used")) {
                obj_GameManager.recompute_fab_bays_used();
            }
            if (is_struct(obj_GameManager.research_system)) {
                var _rs = obj_GameManager.research_system;
                var _rdb = scr_research_get_tech_db();
                _rs.max_slots = 1;
                if (!variable_struct_exists(_rs, "slots") || !is_array(_rs.slots) || array_length(_rs.slots) == 0) {
                    _rs.slots = [{ id: 0, status: "EMPTY", tech_id: "", progress_turns: 0, total_turns: 0, alloy_id: "", alloy_cost: 0 }];
                } else {
                    var _kept_s = _rs.slots[0];
                    for (var _rsi = 0; _rsi < array_length(_rs.slots); _rsi++) {
                        var _rs_it = _rs.slots[_rsi];
                        if (is_struct(_rs_it) && (variable_struct_get(_rs_it, "status") ?? "") == "RESEARCHING") {
                            var _rs_tid = string(variable_struct_get(_rs_it, "tech_id") ?? "");
                            if (_rs_tid != "" && variable_struct_exists(_rdb, _rs_tid)) {
                                _kept_s = _rs_it;
                                break;
                            }
                        }
                    }
                    if (!is_struct(_kept_s)) {
                        _kept_s = { id: 0, status: "EMPTY", tech_id: "", progress_turns: 0, total_turns: 0, alloy_id: "", alloy_cost: 0 };
                    } else {
                        var _ktid = string(variable_struct_get(_kept_s, "tech_id") ?? "");
                        var _kst = string(variable_struct_get(_kept_s, "status") ?? "EMPTY");
                        if (_kst == "RESEARCHING" && (_ktid == "" || !variable_struct_exists(_rdb, _ktid))) {
                            _kst = "EMPTY";
                            _ktid = "";
                        }
                        _kept_s = {
                            id: 0,
                            status: _kst,
                            tech_id: _ktid,
                            progress_turns: (_kst == "RESEARCHING") ? (variable_struct_get(_kept_s, "progress_turns") ?? 0) : 0,
                            total_turns: (_kst == "RESEARCHING") ? max(1, (variable_struct_get(_kept_s, "total_turns") ?? 2)) : 0,
                            alloy_id: string(variable_struct_get(_kept_s, "alloy_id") ?? ""),
                            alloy_cost: variable_struct_get(_kept_s, "alloy_cost") ?? 0
                        };
                    }
                    _rs.slots = [_kept_s];
                }
                var _raw_cat = variable_struct_exists(_rs, "active_category")
                    ? _rs.active_category
                    : (variable_struct_exists(_rs, "selected_category") ? _rs.selected_category : "ARMAMENTS");
                _rs.active_category = scr_research_normalize_ui_tab(_raw_cat);
                var _sel_tid = string(variable_struct_get(_rs, "selected_tech_id") ?? "");
                if (_sel_tid == "" || !variable_struct_exists(_rdb, _sel_tid)) {
                    _rs.selected_tech_id = "tech_arm_ripper_claw";
                }
                if (!variable_struct_exists(_rs, "dossier_tech_id") || !is_string(_rs.dossier_tech_id)) _rs.dossier_tech_id = "";
                if (!variable_struct_exists(_rs, "unlocked_techs") || !is_struct(_rs.unlocked_techs)) _rs.unlocked_techs = {};
                if (!variable_struct_exists(_rs, "abandoned_techs") || !is_struct(_rs.abandoned_techs)) _rs.abandoned_techs = {};
                if (!variable_struct_exists(_rs, "eureka_boosts") || !is_struct(_rs.eureka_boosts)) _rs.eureka_boosts = {};
                if (!variable_struct_exists(_rs, "total_techs_researched") || !is_numeric(_rs.total_techs_researched)) {
                    _rs.total_techs_researched = array_length(variable_struct_get_names(_rs.unlocked_techs));
                }
                if (!variable_struct_exists(_rs, "scroll_x") || !is_numeric(_rs.scroll_x)) _rs.scroll_x = 0;
                if (!variable_struct_exists(_rs, "scroll_y") || !is_numeric(_rs.scroll_y)) _rs.scroll_y = 0;
            }
            if (variable_struct_exists(_gs, "has_seen_syndicate_standdown")) obj_GameManager.has_seen_syndicate_standdown = _gs.has_seen_syndicate_standdown;
            if (variable_struct_exists(_gs, "has_completed_dossier")) obj_GameManager.has_completed_dossier = _gs.has_completed_dossier;
            if (variable_struct_exists(_gs, "has_seen_ep01")) obj_GameManager.has_seen_ep01 = bool(_gs.has_seen_ep01);
            else obj_GameManager.has_seen_ep01 = (obj_GameManager.has_completed_prologue || obj_GameManager.current_turn > 1);
            if (variable_struct_exists(_gs, "has_seen_cabin_intro")) obj_GameManager.has_seen_cabin_intro = bool(_gs.has_seen_cabin_intro);
            else obj_GameManager.has_seen_cabin_intro = (obj_GameManager.has_completed_dossier || obj_GameManager.current_turn > 1);
            if (variable_struct_exists(_gs, "has_dismissed_title_screen")) obj_GameManager.has_dismissed_title_screen = _gs.has_dismissed_title_screen;
            else obj_GameManager.has_dismissed_title_screen = true;
            if (variable_struct_exists(_gs, "campaign_won")) obj_GameManager.campaign_won = bool(_gs.campaign_won);
            else obj_GameManager.campaign_won = false;
            if (variable_struct_exists(_gs, "campaign_victory_claimed")) obj_GameManager.campaign_victory_claimed = bool(_gs.campaign_victory_claimed);
            else obj_GameManager.campaign_victory_claimed = false;
            if (variable_struct_exists(_gs, "campaign_victory_path") && is_string(_gs.campaign_victory_path)) obj_GameManager.campaign_victory_path = _gs.campaign_victory_path;
            else obj_GameManager.campaign_victory_path = "";
            if (variable_struct_exists(_gs, "pending_victory_modal")) obj_GameManager.pending_victory_modal = bool(_gs.pending_victory_modal);
            else obj_GameManager.pending_victory_modal = false;
            if (variable_struct_exists(_gs, "campaign_victory_shown")) obj_GameManager.campaign_victory_shown = bool(_gs.campaign_victory_shown);
            else obj_GameManager.campaign_victory_shown = false;
            if (variable_struct_exists(_gs, "campaign_endless_mode")) obj_GameManager.campaign_endless_mode = bool(_gs.campaign_endless_mode);
            else obj_GameManager.campaign_endless_mode = false;
            if (variable_struct_exists(_gs, "campaign_victory_data") && is_struct(_gs.campaign_victory_data)) {
                obj_GameManager.campaign_victory_data = _gs.campaign_victory_data;
            } else {
                obj_GameManager.campaign_victory_data = undefined;
            }
            if (obj_GameManager.pending_victory_modal && !obj_GameManager.campaign_won) {
                obj_GameManager.campaign_won = true;
                obj_GameManager.campaign_victory_claimed = true;
            }
            if (obj_GameManager.pending_victory_modal || obj_GameManager.campaign_won) {
                var _v_path_fb = obj_GameManager.campaign_victory_path;
                if (is_struct(obj_GameManager.campaign_victory_data)) {
                    if (variable_struct_exists(obj_GameManager.campaign_victory_data, "victory_path") && is_string(obj_GameManager.campaign_victory_data.victory_path) && obj_GameManager.campaign_victory_data.victory_path != "") {
                        _v_path_fb = obj_GameManager.campaign_victory_data.victory_path;
                    } else if (variable_struct_exists(obj_GameManager.campaign_victory_data, "path") && is_string(obj_GameManager.campaign_victory_data.path) && obj_GameManager.campaign_victory_data.path != "") {
                        _v_path_fb = obj_GameManager.campaign_victory_data.path;
                    }
                }
                if (_v_path_fb == "") _v_path_fb = "WARLORD";
                if (obj_GameManager.campaign_victory_path == "") obj_GameManager.campaign_victory_path = _v_path_fb;

                var _fb_title = "THE SUPREME WARLORD HEGEMON";
                var _fb_sub = "ABSOLUTE MILITARY DOMINION ACROSS SOL";
                var _fb_badge = "* PAX HEGEMONIA: SOVEREIGN EMPIRE *";
                var _fb_quote = "Peace is not the absence of conflict; it is the absolute certainty of defeat for anyone who defies us.";
                var _fb_chron = "The sovereign banner of your Private Military Corporation flies unopposed across the solar theater, establishing an ironclad era of Mercenary Pax Hegemonia.";
                if (_v_path_fb == "MONOPOLIST") {
                    _fb_title = "THE CORPORATE MONOPOLIST";
                    _fb_sub = "SUPREME MARKET HEGEMON & SHADOW SOVEREIGN";
                    _fb_badge = "* SOL MONOPOLY CHARTER RATIFIED *";
                    _fb_quote = "Governments declare wars; accountants and armament syndicates determine who survives them.";
                    _fb_chron = "By ratifying mass-production replacement contracts across rival superpowers, your enterprise has monopolized the interplanetary arms trade.";
                } else if (_v_path_fb == "ARCHEOTECH") {
                    _fb_title = "THE ARCHEOTECH TRANSCENDENT";
                    _fb_sub = "SINGULARITY AWAKENED // ZERO-POINT DOMINION";
                    _fb_badge = "* TACHYON TRANSCENDENCE UNLOCKED *";
                    _fb_quote = "We no longer merely adapt to physics; we rewrite the baseline equations of combat.";
                    _fb_chron = "The USN-X Hephaestus has awakened its true form as a self-sustaining stellar forge, rendering conventional weaponry obsolete.";
                } else if (_v_path_fb == "CRISIS_SAVIOR") {
                    _fb_title = "THE APEX CRISIS SAVIOR";
                    _fb_sub = "GUARDIAN OF SOL // EXISTENTIAL SHIELD";
                    _fb_badge = "* SOL CRISIS VANQUISHED *";
                    _fb_quote = "When the machines turned and the sky caught fire, only the mercenaries stood between humanity and the abyss.";
                    _fb_chron = "Your PMC ace squadrons severed the crisis core, rescuing the Sol System from total extinction.";
                }
                var _fb_hi = [
                    "Victory Path Ratified: " + _v_path_fb,
                    "Campaign Turn Achieved: Turn " + string(obj_GameManager.current_turn),
                    "Sorties Won in Campaign: " + string(obj_GameManager.total_sorties_won) + " Operations",
                    "Total PMC Treasury Reserves: " + string(obj_GameManager.funds) + " Credits"
                ];
                if (!is_struct(obj_GameManager.campaign_victory_data)) {
                    obj_GameManager.campaign_victory_data = {
                        path: _v_path_fb,
                        victory_path: _v_path_fb,
                        title: _fb_title,
                        subtitle: _fb_sub,
                        badge: _fb_badge,
                        quote: _fb_quote,
                        chronicle: _fb_chron,
                        stat_highlights: _fb_hi,
                        turn: obj_GameManager.current_turn,
                        year: obj_GameManager.current_cycle_year,
                        day: obj_GameManager.current_cycle_day
                    };
                } else {
                    var _cvd = obj_GameManager.campaign_victory_data;
                    if (!variable_struct_exists(_cvd, "path") || !is_string(_cvd.path)) _cvd.path = _v_path_fb;
                    if (!variable_struct_exists(_cvd, "victory_path") || !is_string(_cvd.victory_path)) _cvd.victory_path = _cvd.path;
                    if (!variable_struct_exists(_cvd, "title") || !is_string(_cvd.title)) _cvd.title = _fb_title;
                    if (!variable_struct_exists(_cvd, "subtitle") || !is_string(_cvd.subtitle)) _cvd.subtitle = _fb_sub;
                    if (!variable_struct_exists(_cvd, "badge") || !is_string(_cvd.badge)) _cvd.badge = _fb_badge;
                    if (!variable_struct_exists(_cvd, "quote") || !is_string(_cvd.quote)) _cvd.quote = _fb_quote;
                    if (!variable_struct_exists(_cvd, "chronicle") || !is_string(_cvd.chronicle)) _cvd.chronicle = _fb_chron;
                    if (!variable_struct_exists(_cvd, "stat_highlights") || !is_array(_cvd.stat_highlights)) _cvd.stat_highlights = _fb_hi;
                    if (!variable_struct_exists(_cvd, "turn") || !is_numeric(_cvd.turn)) _cvd.turn = obj_GameManager.current_turn;
                    if (!variable_struct_exists(_cvd, "year") || !is_numeric(_cvd.year)) _cvd.year = obj_GameManager.current_cycle_year;
                    if (!variable_struct_exists(_cvd, "day") || !is_numeric(_cvd.day)) _cvd.day = obj_GameManager.current_cycle_day;
                }
            }
            if (variable_struct_exists(_gs, "flagship_captured_game_over")) obj_GameManager.flagship_captured_game_over = bool(_gs.flagship_captured_game_over);
            else obj_GameManager.flagship_captured_game_over = false;
            if (variable_struct_exists(_gs, "ultimatum_cooldown")) obj_GameManager.ultimatum_cooldown = _gs.ultimatum_cooldown;
            else obj_GameManager.ultimatum_cooldown = 0;
            if (variable_struct_exists(_gs, "active_alloy_bounty") && is_struct(_gs.active_alloy_bounty)) obj_GameManager.active_alloy_bounty = _gs.active_alloy_bounty;
            if (variable_struct_exists(_gs, "alloy_patent_royalties")) obj_GameManager.alloy_patent_royalties = _gs.alloy_patent_royalties;
            if (variable_struct_exists(_gs, "licensed_faction_alloy_traits") && is_struct(_gs.licensed_faction_alloy_traits)) obj_GameManager.licensed_faction_alloy_traits = _gs.licensed_faction_alloy_traits;
            if (variable_struct_exists(_gs, "alloy_spec_tenders") && is_array(_gs.alloy_spec_tenders)) obj_GameManager.alloy_spec_tenders = _gs.alloy_spec_tenders;
            if (variable_struct_exists(_gs, "command_feed") && is_array(_gs.command_feed)) obj_GameManager.command_feed = _gs.command_feed;
            if (variable_struct_exists(_gs, "active_faction_crisis") && is_struct(_gs.active_faction_crisis)) obj_GameManager.active_faction_crisis = _gs.active_faction_crisis;
            else obj_GameManager.active_faction_crisis = undefined;
            if (variable_struct_exists(_gs, "resolved_faction_crises") && is_struct(_gs.resolved_faction_crises)) obj_GameManager.resolved_faction_crises = _gs.resolved_faction_crises;
            else obj_GameManager.resolved_faction_crises = {};
            if (variable_struct_exists(_gs, "cyber_vanguard_active")) obj_GameManager.cyber_vanguard_active = _gs.cyber_vanguard_active;
            if (variable_struct_exists(_gs, "cyber_pilots_unlocked")) obj_GameManager.cyber_pilots_unlocked = _gs.cyber_pilots_unlocked;
            if (variable_struct_exists(_gs, "salvaged_ace_parts") && is_array(_gs.salvaged_ace_parts)) obj_GameManager.salvaged_ace_parts = _gs.salvaged_ace_parts;
            if (variable_struct_exists(_gs, "war_bond_portfolio") && is_array(_gs.war_bond_portfolio)) obj_GameManager.war_bond_portfolio = _gs.war_bond_portfolio;
            else obj_GameManager.war_bond_portfolio = [];
            if (variable_struct_exists(_gs, "subcontract_orders") && is_array(_gs.subcontract_orders)) obj_GameManager.subcontract_orders = _gs.subcontract_orders;
            else obj_GameManager.subcontract_orders = [];
            if (variable_struct_exists(_gs, "leaked_knockoff_blueprints") && is_array(_gs.leaked_knockoff_blueprints)) obj_GameManager.leaked_knockoff_blueprints = _gs.leaked_knockoff_blueprints;
            else obj_GameManager.leaked_knockoff_blueprints = [];
            if (variable_struct_exists(_gs, "black_market_auction") && is_struct(_gs.black_market_auction)) obj_GameManager.black_market_auction = _gs.black_market_auction;
            else obj_GameManager.black_market_auction = undefined;
            if (variable_struct_exists(_gs, "archeotech_cores_inventory") && is_array(_gs.archeotech_cores_inventory)) obj_GameManager.archeotech_cores_inventory = _gs.archeotech_cores_inventory;
            else obj_GameManager.archeotech_cores_inventory = [];
            if (variable_struct_exists(_gs, "pending_foundry_audit") && is_struct(_gs.pending_foundry_audit)) obj_GameManager.pending_foundry_audit = _gs.pending_foundry_audit;
            else obj_GameManager.pending_foundry_audit = undefined;
            if (variable_struct_exists(_gs, "active_squad_formation") && is_string(_gs.active_squad_formation)) obj_GameManager.active_squad_formation = _gs.active_squad_formation;
            else obj_GameManager.active_squad_formation = "NONE";
            if (variable_struct_exists(_gs, "post_victory_contract_mode") && is_string(_gs.post_victory_contract_mode)) obj_GameManager.post_victory_contract_mode = _gs.post_victory_contract_mode;
            else obj_GameManager.post_victory_contract_mode = "";
            if (variable_struct_exists(_gs, "antitrust_threat_pending")) obj_GameManager.antitrust_threat_pending = _gs.antitrust_threat_pending;
            else obj_GameManager.antitrust_threat_pending = false;
            if (variable_struct_exists(_gs, "endless_contracts_completed") && is_numeric(_gs.endless_contracts_completed)) obj_GameManager.endless_contracts_completed = _gs.endless_contracts_completed;
            else obj_GameManager.endless_contracts_completed = 0;
            if (variable_struct_exists(_gs, "active_mutators") && is_array(_gs.active_mutators)) obj_GameManager.active_mutators = _gs.active_mutators;
            else obj_GameManager.active_mutators = [];
            if (variable_struct_exists(_gs, "ng_plus_legacy_enabled")) obj_GameManager.ng_plus_legacy_enabled = _gs.ng_plus_legacy_enabled;
            else obj_GameManager.ng_plus_legacy_enabled = false;
            if (variable_struct_exists(_gs, "ng_plus_generation") && is_numeric(_gs.ng_plus_generation)) obj_GameManager.ng_plus_generation = _gs.ng_plus_generation;
            else obj_GameManager.ng_plus_generation = 0;
            if (variable_struct_exists(_gs, "battle_attacked_factions") && is_array(_gs.battle_attacked_factions)) obj_GameManager.battle_attacked_factions = _gs.battle_attacked_factions;
            else obj_GameManager.battle_attacked_factions = [];
            if (variable_struct_exists(_gs, "blueprint_weakness_bonuses") && is_struct(_gs.blueprint_weakness_bonuses)) obj_GameManager.blueprint_weakness_bonuses = _gs.blueprint_weakness_bonuses;
            else obj_GameManager.blueprint_weakness_bonuses = {};
            if (variable_struct_exists(_gs, "first_mobile_suit_deployed")) {
                obj_GameManager.first_mobile_suit_deployed = bool(_gs.first_mobile_suit_deployed);
            } else {
                obj_GameManager.first_mobile_suit_deployed = (obj_GameManager.timeline_era >= 1);
            }
            if (variable_struct_exists(_gs, "reverse_engineering_unlocked")) {
                obj_GameManager.reverse_engineering_unlocked = bool(_gs.reverse_engineering_unlocked);
            } else {
                obj_GameManager.reverse_engineering_unlocked = obj_GameManager.first_mobile_suit_deployed;
            }
            if (variable_struct_exists(_gs, "reverse_engineering_progress") && is_struct(_gs.reverse_engineering_progress)) {
                obj_GameManager.reverse_engineering_progress = _gs.reverse_engineering_progress;
            } else {
                obj_GameManager.reverse_engineering_progress = { corp_vhi: 0.0, corp_aod: 0.0, corp_rust: 0.0, corp_hats: 0.0 };
            }
            if (variable_struct_exists(_gs, "story_episodes_seen") && is_struct(_gs.story_episodes_seen)) {
                obj_GameManager.story_episodes_seen = _gs.story_episodes_seen;
            } else {
                obj_GameManager.story_episodes_seen = {};
            }
            if (variable_struct_exists(_gs, "pending_ultimatum") && is_struct(_gs.pending_ultimatum)) {
                obj_GameManager.pending_ultimatum = _gs.pending_ultimatum;
            } else {
                obj_GameManager.pending_ultimatum = undefined;
            }
            if (variable_struct_exists(_gs, "pending_poaching_offer") && is_struct(_gs.pending_poaching_offer)) {
                obj_GameManager.pending_poaching_offer = _gs.pending_poaching_offer;
            } else {
                obj_GameManager.pending_poaching_offer = undefined;
            }
            if (variable_struct_exists(_gs, "pending_sector_defense") && is_struct(_gs.pending_sector_defense)) {
                obj_GameManager.pending_sector_defense = _gs.pending_sector_defense;
            } else {
                obj_GameManager.pending_sector_defense = undefined;
            }
            if (variable_struct_exists(_gs, "pending_raid") && is_struct(_gs.pending_raid)) {
                obj_GameManager.pending_raid = _gs.pending_raid;
            } else {
                obj_GameManager.pending_raid = undefined;
            }
            if (variable_struct_exists(_gs, "active_event_popup") && is_struct(_gs.active_event_popup)) {
                obj_GameManager.active_event_popup = _gs.active_event_popup;
            } else {
                obj_GameManager.active_event_popup = undefined;
            }
            if (variable_struct_exists(_gs, "pending_crisis_modal")) {
                obj_GameManager.pending_crisis_modal = bool(_gs.pending_crisis_modal);
            } else {
                obj_GameManager.pending_crisis_modal = false;
            }
            if (variable_struct_exists(_gs, "pending_memorial_wake") && is_struct(_gs.pending_memorial_wake)) {
                obj_GameManager.pending_memorial_wake = _gs.pending_memorial_wake;
            } else {
                obj_GameManager.pending_memorial_wake = undefined;
            }
            if (variable_struct_exists(_gs, "show_campaign_victory_modal")) {
                obj_GameManager.show_campaign_victory_modal = bool(_gs.show_campaign_victory_modal);
            } else {
                obj_GameManager.show_campaign_victory_modal = false;
            }
            if (variable_struct_exists(_gs, "daily_executive_brief") && is_struct(_gs.daily_executive_brief)) {
                obj_GameManager.daily_executive_brief = _gs.daily_executive_brief;
            } else {
                obj_GameManager.daily_executive_brief = undefined;
            }
            if (variable_struct_exists(_gs, "rival_corporations") && is_struct(_gs.rival_corporations)) {
                obj_GameManager.rival_corporations = _gs.rival_corporations;
            } else if (variable_instance_exists(obj_GameManager, "reset_rival_corporations_baseline")) {
                obj_GameManager.reset_rival_corporations_baseline();
            }
            obj_GameManager.pending_corp_intel_feed = [];
            if (variable_struct_exists(_gs, "pmc_market_share_pct") && is_numeric(_gs.pmc_market_share_pct)) {
                obj_GameManager.pmc_market_share_pct = _gs.pmc_market_share_pct;
            } else {
                obj_GameManager.pmc_market_share_pct = 5;
            }
            if (variable_struct_exists(_gs, "pmc_prev_market_share_pct") && is_numeric(_gs.pmc_prev_market_share_pct)) {
                obj_GameManager.pmc_prev_market_share_pct = _gs.pmc_prev_market_share_pct;
            } else {
                obj_GameManager.pmc_prev_market_share_pct = obj_GameManager.pmc_market_share_pct;
            }
            obj_GameManager.last_share_snapshot_turn = -1;
            if (is_struct(obj_GameManager.rival_corporations)) {
                var _l_cids = ["corp_vhi", "corp_aod", "corp_rust", "corp_hats"];
                for (var _lci = 0; _lci < 4; _lci++) {
                    var _lcid = _l_cids[_lci];
                    if (variable_struct_exists(obj_GameManager.rival_corporations, _lcid)) {
                        var _lrc = variable_struct_get(obj_GameManager.rival_corporations, _lcid);
                        if (is_struct(_lrc) && !variable_struct_exists(_lrc, "prev_market_share_pct")) {
                            _lrc.prev_market_share_pct = _lrc.market_share_pct;
                        }
                    }
                }
            }
            if (variable_struct_exists(_gs, "sol_monopoly_achieved")) {
                obj_GameManager.sol_monopoly_achieved = bool(_gs.sol_monopoly_achieved);
            } else {
                obj_GameManager.sol_monopoly_achieved = false;
            }
            if (variable_struct_exists(_gs, "player_stolen_blueprints") && is_array(_gs.player_stolen_blueprints)) {
                obj_GameManager.player_stolen_blueprints = _gs.player_stolen_blueprints;
            } else {
                obj_GameManager.player_stolen_blueprints = [];
            }
            if (variable_struct_exists(_gs, "player_leaked_alloys") && is_array(_gs.player_leaked_alloys)) {
                obj_GameManager.player_leaked_alloys = _gs.player_leaked_alloys;
            } else {
                obj_GameManager.player_leaked_alloys = [];
            }
            if (variable_struct_exists(_gs, "player_royalty_setback_turns") && is_numeric(_gs.player_royalty_setback_turns)) {
                obj_GameManager.player_royalty_setback_turns = _gs.player_royalty_setback_turns;
            } else {
                obj_GameManager.player_royalty_setback_turns = 0;
            }
            if (variable_struct_exists(_gs, "player_rd_freeze_turns") && is_numeric(_gs.player_rd_freeze_turns)) {
                obj_GameManager.player_rd_freeze_turns = _gs.player_rd_freeze_turns;
            } else {
                obj_GameManager.player_rd_freeze_turns = 0;
            }
            if (variable_struct_exists(_gs, "player_market_edge_vs") && is_struct(_gs.player_market_edge_vs)) {
                obj_GameManager.player_market_edge_vs = _gs.player_market_edge_vs;
            } else {
                obj_GameManager.player_market_edge_vs = {};
            }
            if (variable_struct_exists(_gs, "player_contract_undercut_turns") && is_numeric(_gs.player_contract_undercut_turns)) {
                obj_GameManager.player_contract_undercut_turns = _gs.player_contract_undercut_turns;
            } else {
                obj_GameManager.player_contract_undercut_turns = 0;
            }
            if (variable_struct_exists(_gs, "resource_scarcity_surcharges") && is_struct(_gs.resource_scarcity_surcharges)) {
                obj_GameManager.resource_scarcity_surcharges = _gs.resource_scarcity_surcharges;
            } else {
                obj_GameManager.resource_scarcity_surcharges = { Tungsten: 0.0, Tritium: 0.0, Silica: 0.0, Flux: 0.0 };
            }
            obj_GameManager.daily_extractions_used = (variable_struct_exists(_gs, "daily_extractions_used") && is_numeric(_gs.daily_extractions_used)) ? max(0, _gs.daily_extractions_used) : 0;
            obj_GameManager.daily_drills_used = (variable_struct_exists(_gs, "daily_drills_used") && is_numeric(_gs.daily_drills_used)) ? max(0, _gs.daily_drills_used) : 0;
            obj_GameManager.trial_telemetry_claimed = (variable_struct_exists(_gs, "trial_telemetry_claimed") && is_struct(_gs.trial_telemetry_claimed)) ? _gs.trial_telemetry_claimed : {};
            obj_GameManager.daily_extractions_max = (variable_struct_exists(_gs, "daily_extractions_max") && is_numeric(_gs.daily_extractions_max)) ? max(1, _gs.daily_extractions_max) : 3;
            if (is_array(obj_GameManager.nodes)) {
                for (var _lni = 0; _lni < array_length(obj_GameManager.nodes); _lni++) {
                    var _ln = obj_GameManager.nodes[_lni];
                    if (is_struct(_ln)) {
                        if (obj_GameManager.current_turn > 1 && !variable_struct_exists(_ln, "owner_id")) {
                            _ln.owner_id = ((variable_struct_get(_ln, "status") ?? "") == "ACTIVE_MINING") ? "player" : "unclaimed";
                        }
                        if (!variable_struct_exists(_ln, "assigned_mech_name")) _ln.assigned_mech_name = "";
                        if (!variable_struct_exists(_ln, "extracted_today")) _ln.extracted_today = false;
                        if (!variable_struct_exists(_ln, "escort_bonus_used")) _ln.escort_bonus_used = false;
                    }
                }
            }
            if (obj_GameManager.timeline_era >= 4) obj_GameManager.timeline_era_name = "ERA IV: APEX CRISIS & ARCHEOTECH";
            else if (obj_GameManager.timeline_era == 3) obj_GameManager.timeline_era_name = "ERA III: TOTAL STRATEGIC WAR";
            else if (obj_GameManager.timeline_era == 2) obj_GameManager.timeline_era_name = "ERA II: INDUSTRIAL ESCALATION";
            else if (obj_GameManager.timeline_era == 1) obj_GameManager.timeline_era_name = "ERA I: THE FIRST MOVER CATALYST";
            else obj_GameManager.timeline_era_name = "ERA 0: CONVENTIONAL STEEL & JET FUEL";
            if (instance_exists(obj_DebugManager) && variable_instance_exists(obj_GameManager, "foundry_lineage")) {
                obj_DebugManager.builder_lineage_idx = obj_GameManager.foundry_lineage;
            }
            obj_GameManager.active_combat_context = undefined;
        }

        // 2. Unpack into obj_FactionManager
        if (instance_exists(obj_FactionManager) && is_struct(variable_struct_get(_save_data, "faction_state"))) {
            var _fs = _save_data.faction_state;
            if (variable_struct_exists(_fs, "faction_standing")) obj_FactionManager.faction_standing = _fs.faction_standing;
            if (variable_struct_exists(_fs, "factions")) obj_FactionManager.factions = _fs.factions;
            if (variable_struct_exists(_fs, "active_contracts")) obj_FactionManager.active_contracts = _fs.active_contracts;
            if (variable_struct_exists(_fs, "available_contracts")) obj_FactionManager.available_contracts = _fs.available_contracts;
            if (variable_struct_exists(_fs, "mass_production_contracts") && is_struct(_fs.mass_production_contracts)) obj_FactionManager.mass_production_contracts = _fs.mass_production_contracts;
            if (variable_struct_exists(_fs, "diplomatic_relations") && is_struct(_fs.diplomatic_relations)) obj_FactionManager.diplomatic_relations = _fs.diplomatic_relations;
            if (variable_struct_exists(_fs, "territory_database") && is_struct(_fs.territory_database)) {
                obj_FactionManager.territory_database = _fs.territory_database;
                scr_territory_recalculate_control_percentages();
            }
            if (variable_struct_exists(_fs, "war_demographics") && is_struct(_fs.war_demographics)) obj_FactionManager.war_demographics = _fs.war_demographics;
            if (variable_struct_exists(_fs, "arms_race_state") && is_struct(_fs.arms_race_state)) obj_FactionManager.arms_race_state = _fs.arms_race_state;
            if (variable_struct_exists(_fs, "pmc_war_contribution")) obj_FactionManager.pmc_war_contribution = _fs.pmc_war_contribution;
            if (variable_struct_exists(_fs, "global_casualties_m")) obj_FactionManager.global_casualties_m = _fs.global_casualties_m;
            if (variable_struct_exists(_fs, "pending_peace_settlement") && is_struct(_fs.pending_peace_settlement)) obj_FactionManager.pending_peace_settlement = _fs.pending_peace_settlement;
            else obj_FactionManager.pending_peace_settlement = undefined;
            if (variable_struct_exists(_fs, "subcontract_arms_race_heat") && is_struct(_fs.subcontract_arms_race_heat)) obj_FactionManager.subcontract_arms_race_heat = _fs.subcontract_arms_race_heat;
            else obj_FactionManager.subcontract_arms_race_heat = { faction_a: 0, faction_b: 0, faction_c: 0, faction_d: 0, faction_e: 0, faction_f: 0 };
            if (variable_struct_exists(_fs, "counter_hegemony_bloc") && is_struct(_fs.counter_hegemony_bloc)) obj_FactionManager.counter_hegemony_bloc = _fs.counter_hegemony_bloc;
            else obj_FactionManager.counter_hegemony_bloc = { active: false, cohesion: 0, member_factions: [], peace_truce_turns_left: 0, summit_resolved: false };
            if (variable_struct_exists(_fs, "pending_sol_peace_conference")) obj_FactionManager.pending_sol_peace_conference = _fs.pending_sol_peace_conference;
            else obj_FactionManager.pending_sol_peace_conference = false;
            if (variable_struct_exists(_fs, "peace_annex_only")) obj_FactionManager.peace_annex_only = _fs.peace_annex_only;
            else obj_FactionManager.peace_annex_only = false;
            if (variable_struct_exists(_fs, "salvage_double_active")) obj_FactionManager.salvage_double_active = _fs.salvage_double_active;
            else obj_FactionManager.salvage_double_active = false;
            if (variable_struct_exists(_fs, "mars_unlocked")) obj_FactionManager.mars_unlocked = _fs.mars_unlocked;
            else obj_FactionManager.mars_unlocked = false;
        }

        // 2b. Unpack Living Galaxy Pilots, Nemeses & Dragon Force Brig (with backward compatibility)
        if (instance_exists(obj_GameManager)) {
            if (!is_struct(obj_GameManager.facilities)) obj_GameManager.facilities = {};
            if (!variable_struct_exists(obj_GameManager.facilities, "pmc_memorial_wall") || !is_array(obj_GameManager.facilities.pmc_memorial_wall)) {
                obj_GameManager.facilities.pmc_memorial_wall = [];
            }
            if (variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
                for (var rpi = 0; rpi < array_length(obj_GameManager.facilities.roster_pilots); rpi++) {
                    var _lrp = obj_GameManager.facilities.roster_pilots[rpi];
                    scr_pilot_ensure_stats(_lrp);
                    if (is_struct(_lrp) && (variable_struct_get(_lrp, "is_player_commander") ?? false)) {
                        _lrp.rank = "Commander";
                        _lrp.rank_idx = 2;
                    }
                }
                scr_pilot_reconcile_wingmen(obj_GameManager.facilities.roster_pilots);
                obj_GameManager.player_pilots = obj_GameManager.facilities.roster_pilots;
            }
        }
        if (instance_exists(obj_NemesisManager)) {
            var _nm = obj_NemesisManager;
            if (variable_struct_exists(_save_data, "active_nemeses") && is_array(_save_data.active_nemeses)) {
                _nm.active_nemeses = _save_data.active_nemeses;
            }
            if (variable_struct_exists(_save_data, "named_rivals") && is_array(_save_data.named_rivals) && array_length(_save_data.named_rivals) >= 5) {
                _nm.named_rivals = _save_data.named_rivals;
            } else {
                scr_nemesis_init_named_rivals();
            }
            if (variable_struct_exists(_save_data, "executed_list") && is_array(_save_data.executed_list)) {
                _nm.executed_list = _save_data.executed_list;
            }
            if (variable_struct_exists(_save_data, "nemesis_pilot_states") && is_struct(_save_data.nemesis_pilot_states)) {
                var _pd = _save_data.nemesis_pilot_states;
                var _pkeys = variable_struct_get_names(_pd);
                for (var pk = 0; pk < array_length(_pkeys); pk++) {
                    var _pid = _pkeys[pk];
                    var _st = variable_struct_get(_pd, _pid);
                    var _ch = _nm.get_character(_pid);
                    if (is_struct(_ch) && is_struct(_st)) {
                        _ch.gunnery = _st.gunnery; _ch.accuracy = _st.gunnery;
                        _ch.reflex = _st.reflex;   _ch.reflexes = _st.reflex;
                        _ch.resolve = _st.resolve; _ch.morale = _st.morale;
                        _ch.xp = _st.xp; _ch.kills = _st.kills; _ch.sorties = _st.sorties;
                        _ch.rank = _st.rank; _ch.rank_idx = _st.rank_idx;
                        _ch.is_ace = _st.is_ace; _ch.ace_perk = _st.ace_perk;
                        _ch.is_alive = _st.is_alive; _ch.is_imprisoned = _st.is_imprisoned;
                        _ch.status = _st.status; _ch.fatigue = _st.fatigue; _ch.grudge = _st.grudge;
                        _ch.current_faction_id = _st.current_faction_id;
                        _ch.brig_loyalty = _st.brig_loyalty;
                        _ch.brig_turns_held = _st.brig_turns_held;
                        _ch.times_released = _st.times_released;
                        if (variable_struct_exists(_st, "home_faction")) _ch.home_faction = _st.home_faction;
                        if (variable_struct_exists(_st, "is_former_rival")) _ch.is_former_rival = _st.is_former_rival;
                        if (variable_struct_exists(_st, "former_rival_faction")) _ch.former_rival_faction = _st.former_rival_faction;
                        if (variable_struct_exists(_st, "mech_bonds")) _ch.mech_bonds = _st.mech_bonds;
                        if (variable_struct_exists(_st, "shared_sorties") && is_struct(_st.shared_sorties)) _ch.shared_sorties = _st.shared_sorties;
                        else _ch.shared_sorties = {};
                        if (variable_struct_exists(_st, "combat_trauma_mode")) _ch.combat_trauma_mode = _st.combat_trauma_mode;
                        else _ch.combat_trauma_mode = "";
                        if (variable_struct_exists(_st, "trauma_rehab_turns")) _ch.trauma_rehab_turns = _st.trauma_rehab_turns;
                        else _ch.trauma_rehab_turns = 0;
                        if (variable_struct_exists(_st, "has_cyber_splice")) _ch.has_cyber_splice = _st.has_cyber_splice;
                        else _ch.has_cyber_splice = false;
                        if (variable_struct_exists(_st, "rank_perks") && is_array(_st.rank_perks)) _ch.rank_perks = _st.rank_perks;
                        if (variable_struct_exists(_st, "mutated_traits") && is_array(_st.mutated_traits)) _ch.mutated_traits = _st.mutated_traits;
                        if (variable_struct_exists(_st, "doctrine") && is_string(_st.doctrine)) _ch.doctrine = _st.doctrine;
                        else _ch.doctrine = "";
                        if (variable_struct_exists(_st, "doctrine_perks") && is_array(_st.doctrine_perks)) _ch.doctrine_perks = _st.doctrine_perks;
                        else _ch.doctrine_perks = [];
                        if (variable_struct_exists(_st, "wingman_id") && is_string(_st.wingman_id)) _ch.wingman_id = _st.wingman_id;
                        else _ch.wingman_id = "";
                        if (variable_struct_exists(_st, "twin_bonds") && is_struct(_st.twin_bonds)) _ch.twin_bonds = _st.twin_bonds;
                        else _ch.twin_bonds = {};
                        if (variable_struct_exists(_st, "support_def_bonds") && is_struct(_st.support_def_bonds)) _ch.support_def_bonds = _st.support_def_bonds;
                        else _ch.support_def_bonds = {};
                        if (variable_struct_exists(_st, "commander_salary_reduced")) _ch.commander_salary_reduced = bool(_st.commander_salary_reduced);
                        else _ch.commander_salary_reduced = false;
                    }
                }
            }
            if (variable_struct_exists(_save_data, "prisoner_list") && is_array(_save_data.prisoner_list)) {
                _nm.prisoner_list = _save_data.prisoner_list;
                for (var pr_i = 0; pr_i < array_length(_nm.prisoner_list); pr_i++) {
                    scr_pilot_ensure_stats(_nm.prisoner_list[pr_i]);
                }
            }
        }

        // 3. Unpack into obj_BlueprintManager & re-bridge custom discovered alloys
        if (instance_exists(obj_BlueprintManager) && is_struct(variable_struct_get(_save_data, "blueprint_state"))) {
            var _bs = _save_data.blueprint_state;
            if (variable_struct_exists(_bs, "unlocked_blueprints")) obj_BlueprintManager.unlocked_blueprints = _bs.unlocked_blueprints;
            if (variable_struct_exists(_bs, "unlocked_components")) obj_BlueprintManager.unlocked_components = _bs.unlocked_components;
            if (variable_struct_exists(_bs, "unlocked_recipes")) obj_BlueprintManager.unlocked_recipes = _bs.unlocked_recipes;
            if (variable_struct_exists(_bs, "masterwork_inventory")) obj_BlueprintManager.masterwork_inventory = _bs.masterwork_inventory;
            if (variable_struct_exists(_bs, "discovered_alloy_codex") && is_array(_bs.discovered_alloy_codex)) {
                obj_BlueprintManager.discovered_alloy_codex = _bs.discovered_alloy_codex;
                for (var ca = 0; ca < array_length(_bs.discovered_alloy_codex); ca++) {
                    var _ce = _bs.discovered_alloy_codex[ca];
                    if (is_struct(_ce)) {
                        var _ce_ri = (variable_struct_exists(_ce, "raw_inputs") && is_struct(_ce.raw_inputs)) ? _ce.raw_inputs : {};
                        _ce.raw_inputs = _ce_ri;
                        var _ce_win = scr_alloy_get_target_window(_ce_ri);
                        if (!variable_struct_exists(_ce, "target_temp") || !is_numeric(_ce.target_temp)) _ce.target_temp = _ce_win.t_opt;
                        if (!variable_struct_exists(_ce, "target_pressure") || !is_numeric(_ce.target_pressure)) _ce.target_pressure = _ce_win.p_opt;
                        if (!variable_struct_exists(_ce, "process_method") || !is_string(_ce.process_method) || _ce.process_method == "") _ce.process_method = "OIL_QUENCH";
                        if (!variable_struct_exists(_ce, "dopant_id")) _ce.dopant_id = "";
                        if (!variable_struct_exists(_ce, "dopant_key")) _ce.dopant_key = (_ce.dopant_id != "") ? string_lower(string(_ce.dopant_id)) : "";
                        if (!variable_struct_exists(_ce, "dopant_label")) _ce.dopant_label = (_ce.dopant_id != "") ? string_upper(string(_ce.dopant_id)) : "";
                    }
                    if (is_struct(_ce) && variable_struct_exists(_ce, "code") && instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "alloy_catalog")) {
                        variable_struct_set(obj_GameManager.alloy_catalog, _ce.code, {
                            id: _ce.code, name: _ce.name, color: _ce.color, hex: _ce.hex, tier: _ce.tier,
                            armor_hp: _ce.armor_hp, thermal_rate: _ce.thermal_rate, density_g_cm3: _ce.density_g_cm3,
                            superconductivity: _ce.superconductivity,
                            radar_absorb_pct: variable_struct_get(_ce, "radar_absorb_pct") ?? 0.05,
                            process_method: _ce.process_method,
                            target_temp: _ce.target_temp,
                            target_pressure: _ce.target_pressure,
                            dopant_id: _ce.dopant_id,
                            dopant_key: _ce.dopant_key,
                            dopant_label: _ce.dopant_label,
                            trait_name: variable_struct_exists(_ce, "trait_name") ? _ce.trait_name : "Custom",
                            traits: (variable_struct_exists(_ce, "traits") && is_array(_ce.traits)) ? _ce.traits : [],
                            primary_trait: variable_struct_get(_ce, "primary_trait") ?? "KINETIC_HARDENED",
                            field_verdict: variable_struct_get(_ce, "field_verdict") ?? "Custom sintered alloy.",
                            patented: variable_struct_get(_ce, "patented") ?? false,
                            is_custom: true
                        });
                    }
                }
            }
        }

        // 3b. Restore HQ Crucible / Refinery state & mirror into obj_GameManager.hq_state_cache (A-077)
        var _loaded_hs = variable_struct_get(_save_data, "hq_state");
        if (instance_exists(obj_GameManager)) {
            if (variable_instance_exists(obj_GameManager, "reset_hq_state_cache")) {
                obj_GameManager.reset_hq_state_cache();
            }
            if (is_struct(_loaded_hs) && variable_instance_exists(obj_GameManager, "hq_state_cache") && is_struct(obj_GameManager.hq_state_cache)) {
                var _gm_hc = obj_GameManager.hq_state_cache;
                if (variable_struct_exists(_loaded_hs, "refinery_method_idx")) _gm_hc.refinery_method_idx = _loaded_hs.refinery_method_idx;
                if (variable_struct_exists(_loaded_hs, "refinery_purity_mult")) _gm_hc.refinery_purity_mult = _loaded_hs.refinery_purity_mult;
                if (variable_struct_exists(_loaded_hs, "crucible_vent_count") && is_numeric(_loaded_hs.crucible_vent_count)) _gm_hc.crucible_vent_count = max(0, _loaded_hs.crucible_vent_count);
                if (variable_struct_exists(_loaded_hs, "crucible_process_method")) _gm_hc.crucible_process_method = _loaded_hs.crucible_process_method;
                if (variable_struct_exists(_loaded_hs, "discovered_master_alloys") && is_struct(_loaded_hs.discovered_master_alloys)) _gm_hc.discovered_master_alloys = _loaded_hs.discovered_master_alloys;
                if (variable_struct_exists(_loaded_hs, "squad_slot_roles") && is_array(_loaded_hs.squad_slot_roles) && array_length(_loaded_hs.squad_slot_roles) == 4) _gm_hc.squad_slot_roles = _loaded_hs.squad_slot_roles;
                if (variable_struct_exists(_loaded_hs, "campaign_victory_shown")) _gm_hc.campaign_victory_shown = bool(_loaded_hs.campaign_victory_shown);
                if (variable_struct_exists(_loaded_hs, "campaign_endless_mode")) _gm_hc.campaign_endless_mode = bool(_loaded_hs.campaign_endless_mode);
                if (variable_struct_exists(_loaded_hs, "patron_summons_modal")) _gm_hc.patron_summons_modal = bool(_loaded_hs.patron_summons_modal);
                if (variable_struct_exists(_loaded_hs, "salvager_intro_active")) _gm_hc.salvager_intro_active = bool(_loaded_hs.salvager_intro_active);
                if (_gm_hc.campaign_victory_shown) obj_GameManager.campaign_victory_shown = true;
                if (_gm_hc.campaign_endless_mode) obj_GameManager.campaign_endless_mode = true;
            }
        }
        if (instance_exists(obj_HQTerminal)) {
            if (is_struct(_loaded_hs)) {
                var _hs = _loaded_hs;
                if (variable_struct_exists(_hs, "refinery_method_idx")) obj_HQTerminal.refinery_method_idx = _hs.refinery_method_idx;
                if (variable_struct_exists(_hs, "refinery_purity_mult")) obj_HQTerminal.refinery_purity_mult = _hs.refinery_purity_mult;
                if (variable_struct_exists(_hs, "crucible_vent_count") && is_numeric(_hs.crucible_vent_count)) obj_HQTerminal.crucible_vent_count = max(0, _hs.crucible_vent_count);
                else obj_HQTerminal.crucible_vent_count = 0;
                if (variable_struct_exists(_hs, "crucible_process_method")) obj_HQTerminal.crucible_process_method = _hs.crucible_process_method;
                if (variable_struct_exists(_hs, "discovered_master_alloys") && is_struct(_hs.discovered_master_alloys)) obj_HQTerminal.discovered_master_alloys = _hs.discovered_master_alloys;
                if (variable_struct_exists(_hs, "squad_slot_roles") && is_array(_hs.squad_slot_roles) && array_length(_hs.squad_slot_roles) == 4) obj_HQTerminal.squad_slot_roles = _hs.squad_slot_roles;
                if (variable_struct_exists(_hs, "campaign_victory_shown")) obj_HQTerminal.campaign_victory_shown = _hs.campaign_victory_shown;
                else obj_HQTerminal.campaign_victory_shown = false;
                if (variable_struct_exists(_hs, "campaign_endless_mode")) obj_HQTerminal.campaign_endless_mode = _hs.campaign_endless_mode;
                else obj_HQTerminal.campaign_endless_mode = false;
                if (variable_struct_exists(_hs, "patron_summons_modal")) obj_HQTerminal.patron_summons_modal = bool(_hs.patron_summons_modal);
                else obj_HQTerminal.patron_summons_modal = false;
                if (variable_struct_exists(_hs, "salvager_intro_active")) obj_HQTerminal.salvager_intro_active = bool(_hs.salvager_intro_active);
                else obj_HQTerminal.salvager_intro_active = false;
            } else {
                obj_HQTerminal.crucible_vent_count = 0;
                obj_HQTerminal.campaign_victory_shown = false;
                obj_HQTerminal.campaign_endless_mode = false;
                obj_HQTerminal.patron_summons_modal = false;
                obj_HQTerminal.salvager_intro_active = false;
            }
            if (instance_exists(obj_GameManager)) {
                if (obj_HQTerminal.campaign_victory_shown) obj_GameManager.campaign_victory_shown = true;
                if (obj_HQTerminal.campaign_endless_mode) obj_GameManager.campaign_endless_mode = true;
                obj_HQTerminal.campaign_victory_shown = obj_GameManager.campaign_victory_shown;
                obj_HQTerminal.campaign_endless_mode = obj_GameManager.campaign_endless_mode;
                obj_HQTerminal.showing_victory_modal = (obj_GameManager.pending_victory_modal && obj_GameManager.campaign_won && is_struct(obj_GameManager.campaign_victory_data));
            }
            if (variable_instance_exists(obj_HQTerminal, "sync_hq_state_cache")) obj_HQTerminal.sync_hq_state_cache();
            obj_HQTerminal.hq_strike_modal_corp_id = "";
            obj_HQTerminal.weld_active = false;
            obj_HQTerminal.quench_active = false;
            obj_HQTerminal.pending_unified_prototype = undefined;
            obj_HQTerminal.build_mg_react_charging = false;
            obj_HQTerminal.starter_precharged_forge = false;
            obj_HQTerminal.starter_precharged_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
            // A-234: Hopper contents never persist across save loads (blocks free-ore purge & early Genesis-X re-cook exploit)
            if (variable_instance_exists(obj_HQTerminal, "crucible_clear_batch")) {
                obj_HQTerminal.crucible_clear_batch();
            } else {
                obj_HQTerminal.crucible_batch = { mat_tungsten: 0, mat_silica_carb: 0, mat_tritium: 0, mat_syn_flux: 0 };
            }
            obj_HQTerminal.crucible_dopant_id = "";
            obj_HQTerminal.crucible_dopant_label = "";
            obj_HQTerminal.crucible_temp_c = 25.0;
            obj_HQTerminal.crucible_pressure_psi = 14.7;
            if (variable_instance_exists(obj_HQTerminal, "volatility_meter")) obj_HQTerminal.volatility_meter = 0;
            if (variable_instance_exists(obj_HQTerminal, "chamber_glow_alpha")) obj_HQTerminal.chamber_glow_alpha = 0;
            // A-214 (3): Close stale HQ overlays so they never float over the loaded save
            var _ld_overlay_flags = ["war_ledger_open", "field_guide_open", "auction_drawer_open", "debrief_modal_open", "stronghold_defeat_modal_open", "forge_lineage_intro_modal"];
            for (var _lof = 0; _lof < array_length(_ld_overlay_flags); _lof++) {
                if (variable_instance_exists(obj_HQTerminal, _ld_overlay_flags[_lof])) variable_instance_set(obj_HQTerminal, _ld_overlay_flags[_lof], false);
            }
            if (variable_instance_exists(obj_HQTerminal, "audience_faction_id")) obj_HQTerminal.audience_faction_id = "";
            if (variable_instance_exists(obj_HQTerminal, "subcontract_modal_bp_id")) obj_HQTerminal.subcontract_modal_bp_id = -1;
            obj_HQTerminal.alloy_spec_modal = undefined;
            obj_HQTerminal.pending_alloy_spec_modal = undefined;
            obj_HQTerminal.alloy_rename_active = false;
            obj_HQTerminal.crucible_repeat_queue = 0;
            obj_HQTerminal.trial_picker_mech_idx = -1;
            obj_HQTerminal.show_turn_briefing_modal = false;
            obj_HQTerminal.extraction_result_modal = undefined;
            if (variable_instance_exists(obj_HQTerminal, "trial_showcase") && is_struct(obj_HQTerminal.trial_showcase)) {
                obj_HQTerminal.trial_showcase.active = false;
            }
        }

        if (instance_exists(obj_GameManager) && is_struct(variable_struct_get(_save_data, "game_state"))) {
            var _gs_diff = variable_struct_get(_save_data.game_state, "campaign_difficulty");
            if (is_string(_gs_diff)) obj_GameManager.campaign_difficulty = _gs_diff;
            if (variable_struct_exists(_save_data.game_state, "difficulty_starter_bonus_applied")) {
                obj_GameManager.difficulty_starter_bonus_applied = bool(_save_data.game_state.difficulty_starter_bonus_applied);
            } else {
                obj_GameManager.difficulty_starter_bonus_applied = true;
            }
        }
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "ensure_wave2_state")) {
            obj_GameManager.ensure_wave2_state();
        }
        if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "ensure_rival_tycoon_state")) {
            obj_GameManager.ensure_rival_tycoon_state();
        }
        if (instance_exists(obj_FactionManager) && variable_instance_exists(obj_FactionManager, "ensure_wave2_faction_state")) {
            obj_FactionManager.ensure_wave2_faction_state();
        }
        show_debug_message("[scr_save_system] Game successfully restored from '" + string(_slot_name) + "'");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("GAME LOADED: '" + string(_slot_name) + "'", c_aqua);
        }
        return true;
    } catch (_ex) {
        show_debug_message("[scr_save_system] EXCEPTION during load: " + string(_ex));
        return false;
    }
}

/// @function scr_save_get_slot_meta(_slot_name)
/// @description Reads lightweight save slot header metadata safely (call once on modal open, never per-frame!).
function scr_save_get_slot_meta(_slot_name) {
    try {
        if (!file_exists(_slot_name)) return { exists: false, slot: _slot_name };
        var _buf = buffer_load(_slot_name);
        if (_buf == -1) return { exists: false, slot: _slot_name };
        var _raw = buffer_read(_buf, buffer_string);
        buffer_delete(_buf);
        var _d = json_parse(_raw);
        if (!is_struct(_d)) return { exists: false, slot: _slot_name };
        var _gs = variable_struct_get(_d, "game_state");
        var _cmd = "Commander";
        if (is_struct(_gs) && variable_struct_exists(_gs, "pmc_profile") && is_struct(_gs.pmc_profile)) {
            _cmd = variable_struct_get(_gs.pmc_profile, "commander_name") ?? "Commander";
        }
        return {
            exists: true,
            slot: _slot_name,
            commander: _cmd,
            turn: is_struct(_gs) ? (variable_struct_get(_gs, "current_turn") ?? 1) : 1,
            era: is_struct(_gs) ? (variable_struct_get(_gs, "timeline_era") ?? 1) : 1,
            funds: is_struct(_gs) ? (variable_struct_get(_gs, "funds") ?? 0) : 0,
            difficulty: is_struct(_gs) ? (variable_struct_get(_gs, "campaign_difficulty") ?? "STANDARD") : "STANDARD",
            timestamp: variable_struct_get(_d, "timestamp") ?? ""
        };
    } catch (_ex) {
        return { exists: false, slot: _slot_name };
    }
}

// =============================================================================
// PERSISTENT USER SETTINGS SYSTEM (settings.json)
// =============================================================================

/// @function scr_get_default_settings()
/// @description Returns the canonical default settings struct with all 9 persistent keys.
function scr_get_default_settings() {
    return {
        master_volume: 1.0,
        bgm_volume: 0.48,
        sfx_volume: 0.85,
        master_muted: true,
        bgm_muted: false,
        sfx_muted: false,
        fullscreen: false,
        combat_speed: 1.0,
        duels_enabled: true,
        duel_mode: "ACE_BOSS"
    };
}

/// @function scr_normalize_duel_mode(_val, _legacy_bool = true)
/// @description Normalizes duel_mode setting to "ALL", "ACE_BOSS", or "OFF" with legacy duels_enabled fallback.
function scr_normalize_duel_mode(_val, _legacy_bool = true) {
    if (is_string(_val)) {
        var _up = string_upper(string_trim(_val));
        if (_up == "ALL" || _up == "ACE_BOSS" || _up == "OFF") return _up;
    }
    return _legacy_bool ? "ACE_BOSS" : "OFF";
}

/// @function scr_load_settings()
/// @description Loads settings.json (with legacy audio_prefs.json read-only migration fallback), clamps ranges, and caches global.game_settings.
function scr_load_settings() {
    var _cfg = scr_get_default_settings();
    var _migrated_from_legacy = false;
    try {
        var _loaded_struct = undefined;
        if (file_exists("settings.json")) {
            var _f_set = file_text_open_read("settings.json");
            if (_f_set != -1) {
                var _raw_set = file_text_read_string(_f_set);
                file_text_close(_f_set);
                var _parsed_set = json_parse(_raw_set);
                if (is_struct(_parsed_set)) _loaded_struct = _parsed_set;
            }
        } else if (file_exists("audio_prefs.json")) {
            var _f_leg = file_text_open_read("audio_prefs.json");
            if (_f_leg != -1) {
                var _raw_leg = file_text_read_string(_f_leg);
                file_text_close(_f_leg);
                var _parsed_leg = json_parse(_raw_leg);
                if (is_struct(_parsed_leg)) {
                    _loaded_struct = _parsed_leg;
                    _migrated_from_legacy = true;
                }
            }
        }

        if (is_struct(_loaded_struct)) {
            if (variable_struct_exists(_loaded_struct, "master_volume") && is_numeric(_loaded_struct.master_volume)) {
                _cfg.master_volume = clamp(_loaded_struct.master_volume, 0.0, 1.0);
            }
            if (variable_struct_exists(_loaded_struct, "bgm_volume") && is_numeric(_loaded_struct.bgm_volume)) {
                _cfg.bgm_volume = clamp(_loaded_struct.bgm_volume, 0.0, 1.0);
            }
            if (variable_struct_exists(_loaded_struct, "sfx_volume") && is_numeric(_loaded_struct.sfx_volume)) {
                _cfg.sfx_volume = clamp(_loaded_struct.sfx_volume, 0.0, 1.0);
            }
            if (variable_struct_exists(_loaded_struct, "master_muted") && is_bool(_loaded_struct.master_muted)) {
                _cfg.master_muted = _loaded_struct.master_muted;
            }
            if (variable_struct_exists(_loaded_struct, "bgm_muted") && is_bool(_loaded_struct.bgm_muted)) {
                _cfg.bgm_muted = _loaded_struct.bgm_muted;
            }
            if (variable_struct_exists(_loaded_struct, "sfx_muted") && is_bool(_loaded_struct.sfx_muted)) {
                _cfg.sfx_muted = _loaded_struct.sfx_muted;
            }
            if (variable_struct_exists(_loaded_struct, "fullscreen") && is_bool(_loaded_struct.fullscreen)) {
                _cfg.fullscreen = _loaded_struct.fullscreen;
            }
            if (variable_struct_exists(_loaded_struct, "combat_speed") && is_numeric(_loaded_struct.combat_speed)) {
                var _cs_val = _loaded_struct.combat_speed;
                _cfg.combat_speed = (_cs_val >= 1.75) ? 2.0 : ((_cs_val >= 1.25) ? 1.5 : 1.0);
            }
            if (variable_struct_exists(_loaded_struct, "duels_enabled") && is_bool(_loaded_struct.duels_enabled)) {
                _cfg.duels_enabled = _loaded_struct.duels_enabled;
                _cfg.duel_mode = _cfg.duels_enabled ? "ACE_BOSS" : "OFF";
            }
            if (variable_struct_exists(_loaded_struct, "duel_mode") && is_string(_loaded_struct.duel_mode)) {
                _cfg.duel_mode = scr_normalize_duel_mode(_loaded_struct.duel_mode, _cfg.duels_enabled);
                _cfg.duels_enabled = (_cfg.duel_mode != "OFF");
            }
        }
    } catch (_ex_load) {
        show_debug_message("[scr_load_settings] Load warning: " + string(_ex_load));
    }

    global.game_settings = _cfg;

    if (_migrated_from_legacy) {
        try {
            var _f_mig = file_text_open_write("settings.json");
            if (_f_mig != -1) {
                file_text_write_string(_f_mig, json_stringify(_cfg));
                file_text_close(_f_mig);
            }
        } catch (_ex_mig) {
            show_debug_message("[scr_load_settings] Legacy migration write warning: " + string(_ex_mig));
        }
    }
    return _cfg;
}

/// @function scr_save_settings(_partial_struct)
/// @description Merges live existing manager states + optional partial overrides and writes settings.json safely.
function scr_save_settings(_partial_struct = undefined) {
    if (!variable_global_exists("game_settings") || !is_struct(global.game_settings)) {
        scr_load_settings();
    }
    var _cfg = global.game_settings;
    var _defs = scr_get_default_settings();
    var _dkeys = variable_struct_get_names(_defs);
    for (var _di = 0; _di < array_length(_dkeys); _di++) {
        var _dk = _dkeys[_di];
        if (!variable_struct_exists(_cfg, _dk)) {
            variable_struct_set(_cfg, _dk, variable_struct_get(_defs, _dk));
        }
    }

    // Cross-room non-clobbering merge: only sync from managers that currently exist
    if (instance_exists(obj_AudioManager)) {
        var _am = instance_find(obj_AudioManager, 0);
        if (_am != noone) {
            _cfg.master_volume = clamp(_am.master_volume, 0.0, 1.0);
            _cfg.bgm_volume = clamp(_am.bgm_volume, 0.0, 1.0);
            _cfg.sfx_volume = clamp(_am.sfx_volume, 0.0, 1.0);
            _cfg.master_muted = bool(_am.master_muted);
            _cfg.bgm_muted = bool(_am.bgm_muted);
            _cfg.sfx_muted = bool(_am.sfx_muted);
        }
    }
    if (instance_exists(obj_BattleManager)) {
        var _bm = instance_find(obj_BattleManager, 0);
        if (_bm != noone) {
            if (variable_instance_exists(_bm, "duel_mode")) {
                _cfg.duel_mode = scr_normalize_duel_mode(_bm.duel_mode, variable_instance_exists(_bm, "cinematic_combat_enabled") ? bool(_bm.cinematic_combat_enabled) : true);
                _cfg.duels_enabled = (_cfg.duel_mode != "OFF");
            } else if (variable_instance_exists(_bm, "cinematic_combat_enabled")) {
                _cfg.duels_enabled = bool(_bm.cinematic_combat_enabled);
                _cfg.duel_mode = _cfg.duels_enabled ? "ACE_BOSS" : "OFF";
            }
            if (variable_instance_exists(_bm, "combat_speed") && is_numeric(_bm.combat_speed)) {
                var _bcs = _bm.combat_speed;
                _cfg.combat_speed = (_bcs >= 1.75) ? 2.0 : ((_bcs >= 1.25) ? 1.5 : 1.0);
            }
        }
    }

    // Merge explicit partial overrides on top
    if (is_struct(_partial_struct)) {
        if (variable_struct_exists(_partial_struct, "master_volume") && is_numeric(_partial_struct.master_volume)) {
            _cfg.master_volume = clamp(_partial_struct.master_volume, 0.0, 1.0);
        }
        if (variable_struct_exists(_partial_struct, "bgm_volume") && is_numeric(_partial_struct.bgm_volume)) {
            _cfg.bgm_volume = clamp(_partial_struct.bgm_volume, 0.0, 1.0);
        }
        if (variable_struct_exists(_partial_struct, "sfx_volume") && is_numeric(_partial_struct.sfx_volume)) {
            _cfg.sfx_volume = clamp(_partial_struct.sfx_volume, 0.0, 1.0);
        }
        if (variable_struct_exists(_partial_struct, "master_muted") && is_bool(_partial_struct.master_muted)) {
            _cfg.master_muted = _partial_struct.master_muted;
        }
        if (variable_struct_exists(_partial_struct, "bgm_muted") && is_bool(_partial_struct.bgm_muted)) {
            _cfg.bgm_muted = _partial_struct.bgm_muted;
        }
        if (variable_struct_exists(_partial_struct, "sfx_muted") && is_bool(_partial_struct.sfx_muted)) {
            _cfg.sfx_muted = _partial_struct.sfx_muted;
        }
        if (variable_struct_exists(_partial_struct, "fullscreen") && is_bool(_partial_struct.fullscreen)) {
            _cfg.fullscreen = _partial_struct.fullscreen;
        }
        if (variable_struct_exists(_partial_struct, "combat_speed") && is_numeric(_partial_struct.combat_speed)) {
            var _pcs = _partial_struct.combat_speed;
            _cfg.combat_speed = (_pcs >= 1.75) ? 2.0 : ((_pcs >= 1.25) ? 1.5 : 1.0);
        }
        if (variable_struct_exists(_partial_struct, "duel_mode") && is_string(_partial_struct.duel_mode)) {
            _cfg.duel_mode = scr_normalize_duel_mode(_partial_struct.duel_mode, _cfg.duels_enabled);
            _cfg.duels_enabled = (_cfg.duel_mode != "OFF");
        } else if (variable_struct_exists(_partial_struct, "duels_enabled") && is_bool(_partial_struct.duels_enabled)) {
            _cfg.duels_enabled = _partial_struct.duels_enabled;
            _cfg.duel_mode = _cfg.duels_enabled ? "ACE_BOSS" : "OFF";
        }
    }

    global.game_settings = _cfg;

    try {
        var _fw = file_text_open_write("settings.json");
        if (_fw != -1) {
            file_text_write_string(_fw, json_stringify(_cfg));
            file_text_close(_fw);
            return true;
        }
    } catch (_ex_save) {
        show_debug_message("[scr_save_settings] Save warning: " + string(_ex_save));
    }
    return false;
}

/// @function scr_apply_settings()
/// @description Applies global.game_settings to AudioManager, display fullscreen, and BattleManager.
function scr_apply_settings() {
    if (!variable_global_exists("game_settings") || !is_struct(global.game_settings)) {
        scr_load_settings();
    }
    var _cfg = global.game_settings;

    if (instance_exists(obj_AudioManager)) {
        var _am = instance_find(obj_AudioManager, 0);
        if (_am != noone) {
            _am.master_volume = clamp(_cfg.master_volume, 0.0, 1.0);
            _am.bgm_volume = clamp(_cfg.bgm_volume, 0.0, 1.0);
            _am.sfx_volume = clamp(_cfg.sfx_volume, 0.0, 1.0);
            _am.master_muted = bool(_cfg.master_muted);
            _am.bgm_muted = bool(_cfg.bgm_muted);
            _am.sfx_muted = bool(_cfg.sfx_muted);
            audio_master_gain(_am.master_muted ? 0.0 : _am.master_volume);
            if (variable_instance_exists(_am, "current_bgm_inst") && _am.current_bgm_inst != noone && audio_is_playing(_am.current_bgm_inst)) {
                var _df = variable_instance_exists(_am, "duck_factor") ? _am.duck_factor : 1.0;
                audio_sound_gain(_am.current_bgm_inst, (_am.master_muted || _am.bgm_muted) ? 0.0 : (_am.bgm_volume * _df), 60);
            }
        }
    }

    if (window_get_fullscreen() != _cfg.fullscreen) {
        window_set_fullscreen(_cfg.fullscreen);
    }

    if (instance_exists(obj_BattleManager)) {
        var _bm = instance_find(obj_BattleManager, 0);
        if (_bm != noone) {
            var _ap_dm = scr_normalize_duel_mode(variable_struct_get(_cfg, "duel_mode"), bool(_cfg.duels_enabled));
            _bm.duel_mode = _ap_dm;
            _bm.cinematic_combat_enabled = (_ap_dm != "OFF");
            _bm.combat_speed = _cfg.combat_speed;
        }
    }
    return true;
}
