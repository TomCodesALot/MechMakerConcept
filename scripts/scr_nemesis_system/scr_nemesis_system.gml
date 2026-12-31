/// @description scr_nemesis_system
// Pilot Nemesis Engine, Relational Event Dispatcher, Romance Trauma & Procedural Allegiance Engine
// Strictly implements Document 19: Pilot Nemesis System & Dynamic Character Relationship Web

/// @function scr_campaign_seed_allegiance_roll(_seed)
/// @description Executes deterministic procedural campaign faction assignments and updates defection narratives.
/// @param {Real} _seed Random seed integer for this campaign run
function scr_campaign_seed_allegiance_roll(_seed) {
    if (!instance_exists(obj_NemesisManager)) {
        show_debug_message("[scr_campaign_seed_allegiance_roll] ERROR: obj_NemesisManager does not exist!");
        return false;
    }

    random_set_seed(_seed);
    obj_NemesisManager.campaign_seed = _seed;

    var _mgr = obj_NemesisManager;
    var _keys = _mgr.character_id_list;
    var _total = array_length(_keys);

    // Track faction counts to enforce QA quota balance (minimum 20 recruitable pilots per major faction)
    var _counts = {
        faction_terran: 0,
        faction_colony: 0,
        faction_syndicate: 0,
        faction_zaibatsu: 0,
        independent: 0
    };

    // First pass: Roll candidate factions based on allegiance weights
    for (var i = 0; i < _total; i++) {
        var _cid = _keys[i];
        var _c = variable_struct_get(_mgr.characters_map, _cid);
        if (!is_struct(_c)) continue;

        var _var_data = variable_struct_get(_c, "allegiance_variance");
        if (!is_struct(_var_data)) {
            _c.current_faction_id = _c.faction_id;
            continue;
        }

        // Diehard purists never defect
        if (_var_data.ideological_loyalty == "diehard_purist") {
            _c.current_faction_id = _var_data.canonical_faction;
            if (_c.is_recruitable && variable_struct_exists(_counts, _c.current_faction_id)) {
                variable_struct_set(_counts, _c.current_faction_id, variable_struct_get(_counts, _c.current_faction_id) + 1);
            }
            continue;
        }

        // Roll against probability weights
        var _roll = random(1.0);
        var _weights = _var_data.playthrough_weights;
        var _cumulative = 0.0;
        var _assigned = _var_data.canonical_faction;

        var _fac_names = ["faction_terran", "faction_colony", "faction_syndicate", "faction_zaibatsu", "independent"];
        for (var f = 0; f < array_length(_fac_names); f++) {
            var _fn = _fac_names[f];
            if (variable_struct_exists(_weights, _fn)) {
                _cumulative += variable_struct_get(_weights, _fn);
                if (_roll <= _cumulative) {
                    _assigned = _fn;
                    break;
                }
            }
        }

        _c.current_faction_id = _assigned;
        if (_c.is_recruitable && variable_struct_exists(_counts, _assigned)) {
            variable_struct_set(_counts, _assigned, variable_struct_get(_counts, _assigned) + 1);
        }
    }

    // QA Quota Balance Clamp: Ensure major factions have >= 20 recruitable pilots
    var _major_factions = ["faction_terran", "faction_colony", "faction_syndicate", "faction_zaibatsu"];
    for (var m = 0; m < array_length(_major_factions); m++) {
        var _mf = _major_factions[m];
        while (variable_struct_get(_counts, _mf) < 20) {
            // Find a flexible pilot whose canonical faction is this one, and revert them
            var _reverted = false;
            for (var r = 0; r < _total; r++) {
                var _rc = variable_struct_get(_mgr.characters_map, _keys[r]);
                var _rc_has_var = (variable_struct_exists(_rc, "allegiance_variance") && is_struct(_rc.allegiance_variance) && variable_struct_exists(_rc.allegiance_variance, "canonical_faction"));
                var _rc_canon = _rc_has_var ? _rc.allegiance_variance.canonical_faction : _rc.faction_id;
                if (_rc.is_recruitable && _rc_canon == _mf && _rc.current_faction_id != _mf) {
                    variable_struct_set(_counts, _rc.current_faction_id, variable_struct_get(_counts, _rc.current_faction_id) - 1);
                    _rc.current_faction_id = _mf;
                    variable_struct_set(_counts, _mf, variable_struct_get(_counts, _mf) + 1);
                    _reverted = true;
                    break;
                }
            }
            if (!_reverted) break; // Maximum possible quota restored
        }
    }

    // Finalize defection narrative hooks and rebuild faction rosters
    _mgr.faction_rosters = {
        faction_terran: [],
        faction_colony: [],
        faction_syndicate: [],
        faction_zaibatsu: [],
        independent: []
    };

    for (var k = 0; k < _total; k++) {
        var _fin_c = variable_struct_get(_mgr.characters_map, _keys[k]);
        var _curr_fac = _fin_c.current_faction_id;
        var _fin_has_var = (variable_struct_exists(_fin_c, "allegiance_variance") && is_struct(_fin_c.allegiance_variance) && variable_struct_exists(_fin_c.allegiance_variance, "canonical_faction"));
        var _canon_fac = _fin_has_var ? _fin_c.allegiance_variance.canonical_faction : _fin_c.faction_id;

        // Set active defection hook
        if (_curr_fac != _canon_fac) {
            var _hooks = (_fin_has_var && variable_struct_exists(_fin_c.allegiance_variance, "defection_hooks") && is_struct(_fin_c.allegiance_variance.defection_hooks)) ? _fin_c.allegiance_variance.defection_hooks : {};
            _fin_c.active_defection_hook = (variable_struct_exists(_hooks, _curr_fac)) ? variable_struct_get(_hooks, _curr_fac) : "Serving under alternate faction contract.";
        } else {
            _fin_c.active_defection_hook = "";
        }

        // Add to active faction roster
        if (variable_struct_exists(_mgr.faction_rosters, _curr_fac)) {
            array_push(variable_struct_get(_mgr.faction_rosters, _curr_fac), _fin_c.id);
        }
    }

    show_debug_message("[scr_campaign_seed_allegiance_roll] SUCCESS: Seed " + string(_seed) + " applied. Roster counts: Terran=" + string(_counts.faction_terran) + ", Colony=" + string(_counts.faction_colony) + ", Syndicate=" + string(_counts.faction_syndicate) + ", Zaibatsu=" + string(_counts.faction_zaibatsu) + ", Indep=" + string(_counts.independent));
    return true;
}

/// @function scr_nemesis_event_dispatch(_victim_id, _killer_id, _event_type)
/// @description Dispatches relationship reactions across the graph when a figure is killed, executed, or captured.
/// @param {String} _victim_id ID of victim character
/// @param {String} _killer_id ID of acting entity (e.g., "player" or pilot ID)
/// @param {String} _event_type Event: "combat_kill", "executed", "core_meltdown", "captured", "ransomed"
function scr_nemesis_event_dispatch(_victim_id, _killer_id, _event_type) {
    if (!instance_exists(obj_NemesisManager)) return undefined;

    var _mgr = obj_NemesisManager;
    if (!variable_struct_exists(_mgr.characters_map, _victim_id)) {
        show_debug_message("[scr_nemesis_event_dispatch] Unknown victim: " + string(_victim_id));
        return undefined;
    }

    var _victim = variable_struct_get(_mgr.characters_map, _victim_id);
    var _summary = {
        victim_name: _victim.name,
        event_type: _event_type,
        nemeses_triggered: [],
        heartbreak_triggered: false,
        trauma_mode: ""
    };

    // 1. Update physical survival status
    if (_event_type == "combat_kill" || _event_type == "executed" || _event_type == "core_meltdown") {
        _victim.is_alive = false;
        _victim.is_imprisoned = false;
    } else if (_event_type == "captured") {
        _victim.is_imprisoned = true;
    }

    var _base_sev = 30;
    if (_event_type == "core_meltdown") _base_sev = 45;
    else if (_event_type == "executed") _base_sev = 75;
    else if (_event_type == "captured") _base_sev = 15;

    // 2. Evaluate Romantic Bond (Highest Emotional Priority: K_romance = 3.0x)
    if (_event_type != "captured" && _event_type != "ransomed") {
        var _rom_result = scr_check_romance_trauma(_victim_id, _killer_id);
        if (_rom_result.triggered) {
            _summary.heartbreak_triggered = true;
            _summary.trauma_mode = _rom_result.trauma_mode;
            array_push(_summary.nemeses_triggered, _rom_result.lover_id);
        }
    }

    // 3. Evaluate Direct Kinship Edges (K_kinship = 2.5x for immediate, 1.3x for extended)
    var _kin = variable_struct_get(_victim, "kinship");
    if (is_array(_kin)) {
        for (var k = 0; k < array_length(_kin); k++) {
            var _edge = _kin[k];
            var _rel_id = _edge.target_id;

            if (variable_struct_exists(_mgr.characters_map, _rel_id)) {
                var _rel = variable_struct_get(_mgr.characters_map, _rel_id);
                if (!_rel.is_alive) continue;

                var _rel_type = _edge.relation;
                var _k_mult = 1.3;
                if (_rel_type == "brother" || _rel_type == "sister" || _rel_type == "daughter" || _rel_type == "son" || _rel_type == "mother" || _rel_type == "father") {
                    _k_mult = 2.5;
                }

                var _grudge_delta = min(100, floor(_base_sev * _k_mult));
                _rel.morale = max(0, _rel.morale - 30);
                _rel.grudge = min(100, (variable_struct_get(_rel, "grudge") ?? 0) + _grudge_delta);

                // Vendetta Threshold Check (Grudge >= 70)
                if (_rel.grudge >= 70 && !_mgr.is_nemesis_active(_rel_id)) {
                    array_push(_mgr.active_nemeses, {
                        pilot_id: _rel.id,
                        target_id: _killer_id,
                        cause: "avenge_kin_" + _victim_id,
                        declared_turn: (instance_exists(obj_GameManager) ? obj_GameManager.current_turn : 1)
                    });
                    array_push(_summary.nemeses_triggered, _rel.id);
                    show_debug_message("[VENDETTA DECLARED] " + _rel.name + " swore blood vendetta against " + string(_killer_id) + " for " + _victim.name);
                }
            }
        }
    }

    // 4. Evaluate Wingman & Mentor Connections (K = 1.8x)
    var _allies = [variable_struct_get(_victim, "wingman_id"), variable_struct_get(_victim, "mentor_id")];
    for (var a = 0; a < array_length(_allies); a++) {
        var _ally_id = _allies[a];
        if (!is_string(_ally_id) || !variable_struct_exists(_mgr.characters_map, _ally_id)) continue;

        var _ally = variable_struct_get(_mgr.characters_map, _ally_id);
        if (!_ally.is_alive) continue;

        var _ally_grudge = min(100, floor(_base_sev * 1.8));
        _ally.morale = max(0, _ally.morale - 20);
        _ally.grudge = min(100, (variable_struct_get(_ally, "grudge") ?? 0) + _ally_grudge);

        if (_ally.grudge >= 70 && !_mgr.is_nemesis_active(_ally_id)) {
            array_push(_mgr.active_nemeses, {
                pilot_id: _ally.id,
                target_id: _killer_id,
                cause: "avenge_wingman_" + _victim_id,
                declared_turn: (instance_exists(obj_GameManager) ? obj_GameManager.current_turn : 1)
            });
            array_push(_summary.nemeses_triggered, _ally.id);
        }
    }

    // 5. Evaluate Close Friendship Circle (-25 Morale, +30 Grudge)
    var _fr = variable_struct_get(_victim, "friendships");
    if (is_struct(_fr) && is_array(variable_struct_get(_fr, "friend_ids"))) {
        var _f_ids = _fr.friend_ids;
        for (var f = 0; f < array_length(_f_ids); f++) {
            var _fid = _f_ids[f];
            if (variable_struct_exists(_mgr.characters_map, _fid)) {
                var _friend = variable_struct_get(_mgr.characters_map, _fid);
                if (_friend.is_alive) {
                    _friend.morale = max(0, _friend.morale - 25);
                    _friend.grudge = min(100, (variable_struct_get(_friend, "grudge") ?? 0) + 30);
                }
            }
        }
    }

    return _summary;
}

/// @function scr_check_romance_trauma(_casualty_id, _killer_id)
/// @description Checks heartbreak trauma, applies extreme grudge multipliers, and activates trauma combat state.
/// @param {String} _casualty_id ID of killed/executed character
/// @param {String} _killer_id ID of killer entity
function scr_check_romance_trauma(_casualty_id, _killer_id) {
    var _res = { triggered: false, lover_id: "", trauma_mode: "" };
    if (!instance_exists(obj_NemesisManager)) return _res;

    var _mgr = obj_NemesisManager;
    var _casualty = variable_struct_get(_mgr.characters_map, _casualty_id);
    if (!is_struct(_casualty)) return _res;

    var _rom = variable_struct_get(_casualty, "love_interest");
    if (!is_struct(_rom) || !variable_struct_exists(_rom, "target_id")) return _res;

    var _lover_id = _rom.target_id;
    if (!variable_struct_exists(_mgr.characters_map, _lover_id)) return _res;

    var _lover = variable_struct_get(_mgr.characters_map, _lover_id);
    if (!_lover.is_alive) return _res;

    // Apply Heartbreak Trauma
    _res.triggered = true;
    _res.lover_id = _lover_id;
    _res.trauma_mode = variable_struct_get(_rom, "trauma_reaction") ?? "berserker_rage";

    var _g_mult = variable_struct_get(_rom, "grudge_multiplier") ?? 3.0;
    var _rom_grudge_delta = min(100, floor(75 * (_g_mult / 3.0)));

    _lover.morale = 0;
    _lover.grudge = 100; // Immediate maximum grudge
    _lover.combat_trauma_mode = _res.trauma_mode;

    // Enforce Nemesis Enrollment
    if (!_mgr.is_nemesis_active(_lover_id)) {
        array_push(_mgr.active_nemeses, {
            pilot_id: _lover_id,
            target_id: _killer_id,
            cause: "heartbreak_revenge_" + _casualty_id,
            declared_turn: (instance_exists(obj_GameManager) ? obj_GameManager.current_turn : 1)
        });
    }

    show_debug_message("[HEARTBREAK VENDETTA] " + _lover.name + " suffered fatal emotional trauma for " + _casualty.name + "! Mode: " + _res.trauma_mode);
    return _res;
}

/// @function scr_get_friendship_referral_discount(_pilot_id)
/// @description Returns 0.25 (25% discount) if any close friend of this pilot is already hired in player's PMC.
/// @param {String} _pilot_id ID of candidate pilot
function scr_get_friendship_referral_discount(_pilot_id) {
    if (!instance_exists(obj_NemesisManager) || !instance_exists(obj_GameManager)) return 0.0;

    var _mgr = instance_find(obj_NemesisManager, 0);
    var _gm = instance_find(obj_GameManager, 0);
    if (_mgr == noone || _gm == noone) return 0.0;
    if (!variable_instance_exists(_mgr, "characters_map") || !is_struct(_mgr.characters_map)) return 0.0;

    if (!variable_struct_exists(_mgr.characters_map, _pilot_id)) return 0.0;
    var _pilot = variable_struct_get(_mgr.characters_map, _pilot_id);
    var _fr = variable_struct_get(_pilot, "friendships");
    if (!is_struct(_fr) || !is_array(variable_struct_get(_fr, "friend_ids"))) return 0.0;

    var _f_ids = _fr.friend_ids;
    var _player_pilots = _gm.player_pilots; // Array of hired pilot structs or IDs

    for (var i = 0; i < array_length(_player_pilots); i++) {
        var _hired = _player_pilots[i];
        var _hired_id = is_struct(_hired) ? (variable_struct_get(_hired, "character_id") ?? (variable_struct_get(_hired, "id") ?? "")) : string(_hired);
        if (_hired_id == "") continue;
        for (var f = 0; f < array_length(_f_ids); f++) {
            if (_hired_id == _f_ids[f]) {
                show_debug_message("[FRIENDSHIP REFERRAL] Pilot " + _pilot.name + " qualifies for -25% referral discount via friend " + _hired_id);
                return 0.25;
            }
        }
    }

    return 0.0;
}

/// @function scr_prisoner_triage(_prisoner_id, _action)
/// @description Handles captured prisoner decisions: execute, ransom, recruit, or diplomatic hold.
/// @param {String} _prisoner_id ID of captive
/// @param {String} _action Action: "execute", "ransom", "recruit", "diplomatic_hold"
function scr_prisoner_triage(_prisoner_id, _action) {
    if (!instance_exists(obj_NemesisManager) || !instance_exists(obj_GameManager)) return false;

    var _mgr = obj_NemesisManager;
    var _gm = obj_GameManager;

    if (!variable_struct_exists(_mgr.characters_map, _prisoner_id)) return false;
    var _p = variable_struct_get(_mgr.characters_map, _prisoner_id);

    // Remove from brig prisoner list
    var _found_idx = -1;
    for (var i = 0; i < array_length(_mgr.prisoner_list); i++) {
        if (_mgr.prisoner_list[i].id == _prisoner_id) {
            _found_idx = i;
            break;
        }
    }

    if (_action == "execute") {
        if (_found_idx != -1) array_delete(_mgr.prisoner_list, _found_idx, 1);
        _p.is_alive = false;
        _p.is_imprisoned = false;
        _p.status = "KIA";
        array_push(_mgr.executed_list, _prisoner_id);

        // Dispatch execution reaction (kinship blood vendetta!)
        scr_nemesis_event_dispatch(_prisoner_id, "player", "executed");

        // Faction Standing & Karma Penalty
        var _pfac = variable_struct_get(_p, "current_faction_id") ?? (variable_struct_get(_p, "faction_id") ?? "independent");
        if (instance_exists(obj_FactionManager)) {
            obj_FactionManager.modify_standing(_pfac, -25);
        }
        _gm.pmc_karma_profiteer += 15;
        array_push(_gm.last_turn_events, "! BRIG EXECUTION: " + _p.name + " executed permanently (KIA). Kinship vendetta risk elevated!");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("EXECUTED: " + _p.name + " permanently eliminated (Faction -25, Vendetta Risk!)", c_red);
        }
        show_debug_message("[PRISONER EXECUTION] " + _p.name + " was executed in base brig. Severe diplomatic fallout.");
        return true;
    }
    else if (_action == "release") {
        // Dragon Force Honorable Release: Returns to faction, boosts standing & softens future recruitment
        if (_found_idx != -1) array_delete(_mgr.prisoner_list, _found_idx, 1);
        scr_pilot_ensure_stats(_p);
        _p.is_imprisoned = false;
        _p.times_released = (variable_struct_get(_p, "times_released") ?? 0) + 1;
        _p.brig_loyalty = max(10, (variable_struct_get(_p, "brig_loyalty") ?? 60) - 20);
        _p.grudge = max(0, (variable_struct_get(_p, "grudge") ?? 0) - 25);

        var _pfac = variable_struct_get(_p, "current_faction_id") ?? (variable_struct_get(_p, "faction_id") ?? "independent");
        if (instance_exists(obj_FactionManager)) {
            obj_FactionManager.modify_standing(_pfac, 12);
        }
        _gm.pmc_karma_noble += 8;
        array_push(_gm.last_turn_events, "* HONORABLE RELEASE: " + _p.name + " released from Brig (+12 Faction Standing, future persuasion softened).");
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("RELEASED: " + _p.name + " freed honorably (+12 Standing, respects your PMC!)", c_aqua);
        }
        return true;
    }
    else if (_action == "ransom") {
        if (_found_idx != -1) array_delete(_mgr.prisoner_list, _found_idx, 1);
        _p.is_imprisoned = false;

        var _ptier = variable_struct_get(_p, "tier") ?? 1;
        var _payout = 50000;
        if (_ptier == 2) _payout = 120000;
        else if (_ptier == 3) _payout = 250000;
        else if (_ptier >= 4) _payout = 500000;

        _gm.funds += _payout;
        var _pfac = variable_struct_get(_p, "current_faction_id") ?? (variable_struct_get(_p, "faction_id") ?? "independent");
        if (instance_exists(obj_FactionManager)) {
            obj_FactionManager.modify_standing(_pfac, 10);
        }
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("RANSOMED: " + _p.name + " returned for +" + string(_payout) + " Cr!", c_yellow);
        }
        show_debug_message("[PRISONER RANSOM] Ransomed " + _p.name + " to " + _pfac + " for +" + string(_payout) + " Cr.");
        return true;
    }
    else if (_action == "recruit") {
        // Dragon Force Persuasion Check: Loyal/diehard pilots may refuse until conditions are met!
        scr_pilot_ensure_stats(_p);
        var _chance_info = scr_brig_calc_recruit_chance(_p);
        var _roll = irandom_range(1, 100);
        var _attempted_turn = variable_struct_get(_p, "last_recruit_attempt_turn") ?? -1;
        if (_attempted_turn == _gm.current_turn) {
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast(_p.name + " already refused this turn - wait until next turn!", c_orange);
            }
            return false;
        }
        _p.last_recruit_attempt_turn = _gm.current_turn;

        if (_roll > _chance_info.chance) {
            // Refused! Wear down loyalty slightly and give clear Dragon Force feedback
            _p.brig_loyalty = max(5, _p.brig_loyalty - 8);
            _p.brig_refusal_reason = _chance_info.reason;
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast("REFUSED (" + string(_chance_info.chance) + "%): " + _p.name + " - " + _chance_info.reason, c_orange);
            }
            show_debug_message("[PRISONER RECRUIT REFUSED] " + _p.name + " refused (" + string(_roll) + " > " + string(_chance_info.chance) + "%). Reason: " + _chance_info.reason);
            return false;
        }

        // Persuasion Succeeded!
        if (_found_idx != -1) array_delete(_mgr.prisoner_list, _found_idx, 1);
        var _orig_fac = scr_normalize_faction_key(variable_struct_get(_p, "current_faction_id") ?? (variable_struct_get(_p, "faction_id") ?? "independent"));
        _p.is_imprisoned = false;
        _p.current_faction_id = "independent";
        _p.home_faction = _orig_fac;
        _p.former_rival_faction = _orig_fac;
        _p.is_former_rival = true;
        _p.morale = 75;
        _p.status = "ACTIVE";
        _p.is_deployed = false;
        _p.brig_refusal_reason = "";
        if (variable_instance_exists(_mgr, "named_rivals") && is_array(_mgr.named_rivals)) {
            for (var nri = 0; nri < array_length(_mgr.named_rivals); nri++) {
                if (_mgr.named_rivals[nri].pilot_id == _prisoner_id || _mgr.named_rivals[nri].rival_id == _prisoner_id) {
                    _mgr.named_rivals[nri].status = "RECRUITED";
                }
            }
        }
        if (!variable_struct_exists(_p, "character_id")) _p.character_id = _p.id;
        if (!variable_struct_exists(_p, "bio")) _p.bio = "Former hostile pilot persuaded in the Flagship Brig to join Iron Ridge PMC.";

        if (variable_struct_exists(_gm, "facilities") && variable_struct_exists(_gm.facilities, "roster_pilots")) {
            array_push(_gm.facilities.roster_pilots, _p);
        } else {
            array_push(_gm.player_pilots, _p);
        }
        array_push(_gm.last_turn_events, "* BRIG DEFECTOR: " + _p.name + " [" + _p.rank + "] swore allegiance to your PMC!");
        scr_audio_play_sfx(snd_discovery_fanfare, 0.92, 0.03);
        if (instance_exists(obj_HQTerminal)) {
            obj_HQTerminal.show_toast("RECRUITED! " + _p.name + " [" + _p.rank + "] joined your active pilot roster!", c_lime);
        }
        show_debug_message("[PRISONER RECRUIT] Turned " + _p.name + " into player PMC roster.");
        return true;
    }
    else if (_action == "diplomatic_hold") {
        _p.is_imprisoned = true;
        show_debug_message("[PRISONER HOLD] Retaining " + _p.name + " as diplomatic shield.");
        return true;
    }
    else if (_action == "interrogate_corp") {
        return _mgr.interrogate_corporate_secrets(_prisoner_id);
    }
    else if (_action == "ransom_corp") {
        return _mgr.ransom_to_corporation(_prisoner_id);
    }

    return false;
}

// =============================================================================
// PHASE 5: PROCEDURAL 5-LAYER DYNAMIC PORTRAIT COMPOSITOR (Document 19)
// =============================================================================
/// @function scr_draw_composite_portrait(_char_ref, _x, _y, _size, _show_frame, _expr_override)
/// @description Renders a 5-layer procedural composite character bust adhering to Front Mission SNES 1995 standards.
/// @param {String|Struct} _char_ref Character ID string or character struct
/// @param {Real} _x Top-left screen X
/// @function scr_nemesis_resolve_portrait_sprite(_char_ref, _is_player)
/// @description Resolves the canonical spr_portrait_* asset for a character/pilot struct, character_id, or name string.
/// @param {Struct|String} _char_ref Character/pilot struct, character_id, or name
/// @param {Bool} [_is_player] True when resolving player_commander
/// @returns {Asset.GMSprite} Resolved portrait sprite asset
function scr_nemesis_resolve_portrait_sprite(_char_ref, _is_player = false) {
    var _c = undefined;
    if (is_struct(_char_ref)) {
        _c = _char_ref;
    } else if (is_string(_char_ref) && instance_exists(obj_NemesisManager)) {
        var _mgr_inst = instance_find(obj_NemesisManager, 0);
        if (_mgr_inst != noone && variable_instance_exists(_mgr_inst, "get_character")) {
            _c = _mgr_inst.get_character(_char_ref);
        }
    }

    var _cid = is_struct(_c) ? (variable_struct_get(_c, "character_id") ?? (variable_struct_get(_c, "id") ?? "")) : "";
    if (_cid == "" && is_string(_char_ref)) _cid = _char_ref;
    if (is_struct(_c) && !variable_struct_exists(_c, "portrait") && !variable_struct_exists(_c, "portrait_asset") && _cid != "" && instance_exists(obj_NemesisManager)) {
        var _mgr_lk = instance_find(obj_NemesisManager, 0);
        if (_mgr_lk != noone && variable_instance_exists(_mgr_lk, "get_character")) {
            var _nm_rec = _mgr_lk.get_character(_cid);
            if (is_struct(_nm_rec)) _c = _nm_rec;
        }
    }

    var _fac = is_struct(_c) ? (variable_struct_get(_c, "current_faction_id") ?? (variable_struct_get(_c, "faction_id") ?? (variable_struct_get(_c, "faction") ?? "independent"))) : "independent";
    var _ref_str_low = is_string(_char_ref) ? string_lower(_char_ref) : "";
    var _gm_cmdr_name_low = (instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander)) ? string_lower(string(obj_GameManager.player_commander.name)) : "";
    var _gm_cmdr_port = (instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander) && is_numeric(obj_GameManager.player_commander.portrait_asset) && obj_GameManager.player_commander.portrait_asset != noone && sprite_exists(obj_GameManager.player_commander.portrait_asset)) ? obj_GameManager.player_commander.portrait_asset : spr_portrait_commander_silhouette;
    var _cname_low = is_struct(_c) ? string_lower(string(variable_struct_get(_c, "name") ?? "")) : "";
    var _cid_low   = string_lower(string(_cid));
    var _is_player_cmdr = _is_player
        || (is_struct(_c) && ((variable_struct_get(_c, "is_player_commander") ?? false) || (variable_struct_get(_c, "pilot_is_player") ?? false)))
        || (_cid_low == "player_commander")
        || (_ref_str_low == "player_commander" || _ref_str_low == "commander" || _ref_str_low == "acting pilot" || string_pos("scrapper", _ref_str_low) > 0 || (_gm_cmdr_name_low != "" && _ref_str_low == _gm_cmdr_name_low))
        || (_cname_low == "commander" || _cname_low == "acting pilot" || string_pos("scrapper", _cname_low) > 0 || (_gm_cmdr_name_low != "" && _cname_low == _gm_cmdr_name_low));

    if (_is_player_cmdr) {
        if (is_struct(_c) && variable_struct_exists(_c, "portrait") && is_numeric(_c.portrait) && _c.portrait != noone && sprite_exists(_c.portrait)) {
            return _c.portrait;
        }
        return _gm_cmdr_port;
    }

    if (is_struct(_c)) {
        if (variable_struct_exists(_c, "portrait") && is_numeric(_c.portrait) && _c.portrait != noone && sprite_exists(_c.portrait)) {
            return _c.portrait;
        }
        if (variable_struct_exists(_c, "portrait_asset")) {
            if (is_numeric(_c.portrait_asset) && _c.portrait_asset != noone && sprite_exists(_c.portrait_asset)) {
                return _c.portrait_asset;
            }
            if (is_string(_c.portrait_asset) && _c.portrait_asset != "") {
                var _cand_spr = asset_get_index(_c.portrait_asset);
                if (_cand_spr != -1 && sprite_exists(_cand_spr)) return _cand_spr;
            }
        }
    }

    if (_cid_low == "pilot_terran_vance_starter" || string_pos("marcus vance", _cname_low) > 0 || string_pos("marcus vance", _ref_str_low) > 0) return spr_portrait_commander_male;
    if (string_pos("rostova", _cid_low) > 0 || string_pos("rostova", _cname_low) > 0 || string_pos("rostova", _ref_str_low) > 0) return spr_portrait_commander_female;
    if (string_pos("torval", _cid_low) > 0 || string_pos("torval", _cname_low) > 0) return spr_portrait_torval;
    if (string_pos("kuroda", _cid_low) > 0 || string_pos("kuroda", _cname_low) > 0) return spr_portrait_kuroda;
    if (string_pos("elysium", _cid_low) > 0 || string_pos("elysium", _cname_low) > 0) return spr_portrait_elysium;
    if (string_pos("briggs", _cid_low) > 0 || string_pos("briggs", _cname_low) > 0) return spr_portrait_briggs;
    if (string_pos("zhao", _cid_low) > 0 || string_pos("zhao", _cname_low) > 0) return spr_portrait_zhao;
    if (string_pos("jackal", _cid_low) > 0 || string_pos("jackal", _cname_low) > 0 || string_pos("jax", _cname_low) > 0) return spr_portrait_jackal;
    if (string_pos("jinbo", _cname_low) > 0 || _cid_low == "char_zaibatsu_recovery_chief_jin") return spr_portrait_null07;
    if (string_pos("jin", _cid_low) > 0 || string_pos("takahashi-chen", _cname_low) > 0) return spr_portrait_jin;
    if (_fac == "faction_terran") {
        return (string_pos("deborah", _cname_low) > 0 || _cid_low == "char_terran_vance" || (string_pos("vance", _cid_low) > 0 && _cid_low != "pilot_terran_vance_starter")) ? spr_portrait_vance : spr_portrait_cole;
    }
    if (_fac == "faction_colony") {
        return (string_pos("cassian", _cid_low) > 0 || string_pos("vane", _cname_low) > 0) ? spr_portrait_cassian : spr_portrait_sorren;
    }
    if (_fac == "faction_syndicate") {
        return (string_pos("nadia", _cid_low) > 0 || string_pos("ortiz", _cid_low) > 0) ? spr_portrait_nadia : spr_portrait_cruz;
    }
    if (_fac == "faction_zaibatsu") {
        return (string_pos("renzo", _cid_low) > 0 || string_pos("takahashi", _cid_low) > 0) ? spr_portrait_renzo : spr_portrait_null07;
    }
    return spr_portrait_cole;
}

/// @function scr_draw_composite_portrait(_char_ref, _x, _y, _size, _show_frame, _expr_override, _subimg_override)
/// @description Draws an upgraded high-contrast 16-bit SNES portrait with procedural rank badge and trauma/grudge tints.
/// @param {Struct|String} _char_ref Character struct or character ID string
/// @param {Real} _x Top-left screen X
/// @param {Real} _y Top-left screen Y
/// @param {Real} _size Desired square dimension (e.g., 64, 96, 128, 160, 200)
/// @param {Bool} _show_frame Draw 2-pixel metallic beveled retro frame
/// @param {String} _expr_override Optional expression: "neutral", "enraged", "stoic", "defeated"
/// @param {Real} _subimg_override Optional frame override (-1 for auto animate)
function scr_draw_composite_portrait(_char_ref, _x, _y, _size, _show_frame, _expr_override, _subimg_override = -1) {
    var _prev_alpha = draw_get_alpha();
    var _c = undefined;
    if (is_struct(_char_ref)) {
        _c = _char_ref;
    } else if (is_string(_char_ref) && instance_exists(obj_NemesisManager)) {
        var _mgr_inst = instance_find(obj_NemesisManager, 0);
        if (_mgr_inst != noone && variable_instance_exists(_mgr_inst, "get_character")) {
            _c = _mgr_inst.get_character(_char_ref);
        }
    }

    if (is_undefined(_c)) {
        _c = {
            id: "pilot_unknown",
            name: "Veteran Mercenary",
            callsign: "DRIFTER",
            faction_id: "independent",
            current_faction_id: "independent",
            tier: 2,
            morale: 80,
            grudge: 0,
            combat_trauma_mode: "",
            snes_portrait_spec: { palette: "indep_mercenary_grey", scars: "veteran_slash", eyes: "amber", expression: "stoic" }
        };
    }

    var _cid = variable_struct_get(_c, "character_id") ?? (variable_struct_get(_c, "id") ?? "");
    var _fac = variable_struct_get(_c, "current_faction_id") ?? (variable_struct_get(_c, "faction_id") ?? "independent");
    var _canon_fac = variable_struct_get(_c, "faction_id") ?? "independent";
    var _spec = variable_struct_get(_c, "snes_portrait_spec") ?? {};
    var _is_nem = false;
    if (instance_exists(obj_NemesisManager) && _cid != "") {
        var _mgr_inst2 = instance_find(obj_NemesisManager, 0);
        if (_mgr_inst2 != noone && variable_instance_exists(_mgr_inst2, "is_nemesis_active")) {
            _is_nem = _mgr_inst2.is_nemesis_active(_cid);
        }
    }

    // -------------------------------------------------------------------------
    // LAYER 0: Background & Beveled Frame
    // -------------------------------------------------------------------------
    if (_show_frame) {
        // Dark recessed canvas
        draw_set_color(make_color_rgb(14, 18, 24));
        draw_rectangle(_x, _y, _x + _size, _y + _size, false);

        // 2-pixel beveled metallic frame
        // Outer highlight (Top / Left)
        draw_set_color(make_color_rgb(110, 120, 135));
        draw_line(_x, _y, _x + _size, _y);
        draw_line(_x, _y, _x, _y + _size);

        // Outer shadow (Bottom / Right)
        draw_set_color(make_color_rgb(32, 36, 44));
        draw_line(_x, _y + _size, _x + _size, _y + _size);
        draw_line(_x + _size, _y, _x + _size, _y + _size);

        // Inner border rim
        draw_set_color(make_color_rgb(50, 56, 68));
        draw_rectangle(_x + 1, _y + 1, _x + _size - 1, _y + _size - 1, true);
    }

    // -------------------------------------------------------------------------
    // LAYER 1: Base Character Canvas
    // -------------------------------------------------------------------------
    var _ref_str_low = is_string(_char_ref) ? string_lower(_char_ref) : "";
    var _gm_cmdr_name_low = (instance_exists(obj_GameManager) && is_struct(obj_GameManager.player_commander)) ? string_lower(string(obj_GameManager.player_commander.name)) : "";
    var _cname_low = string_lower(string(variable_struct_get(_c, "name") ?? ""));
    var _cid_low   = string_lower(string(_cid));
    var _is_player_cmdr = (variable_struct_get(_c, "is_player_commander") ?? false)
        || (variable_struct_get(_c, "pilot_is_player") ?? false)
        || (_cid_low == "player_commander")
        || (_ref_str_low == "player_commander" || _ref_str_low == "commander" || _ref_str_low == "acting pilot" || string_pos("scrapper", _ref_str_low) > 0 || (_gm_cmdr_name_low != "" && _ref_str_low == _gm_cmdr_name_low))
        || (_cname_low == "commander" || _cname_low == "acting pilot" || string_pos("scrapper", _cname_low) > 0 || (_gm_cmdr_name_low != "" && _cname_low == _gm_cmdr_name_low));
    if (_is_player_cmdr && _cid == "pilot_unknown") {
        _spec = {};
    }

    var _base_spr = scr_nemesis_resolve_portrait_sprite((_cid == "pilot_unknown" && is_string(_char_ref)) ? _char_ref : _c, _is_player_cmdr);

    // Faction palette tint (procedural defection reskinning)
    var _blend_col = c_white;
    if (_fac != _canon_fac) {
        if (_fac == "faction_terran") _blend_col = make_color_rgb(200, 220, 190);
        else if (_fac == "faction_colony") _blend_col = make_color_rgb(180, 210, 255);
        else if (_fac == "faction_syndicate") _blend_col = make_color_rgb(255, 190, 160);
        else if (_fac == "faction_zaibatsu") _blend_col = make_color_rgb(170, 240, 245);
        else if (_fac == "independent") _blend_col = make_color_rgb(220, 220, 225);
    }

    var _pad = _show_frame ? 2 : 0;
    var _draw_w = _size - (_pad * 2);
    var _draw_h = _size - (_pad * 2);

    if (sprite_exists(_base_spr)) {
        var _num_frames = sprite_get_number(_base_spr);
        var _sub_idx = 0;
        if (_num_frames > 1) {
            if (_subimg_override >= 0) {
                _sub_idx = _subimg_override % _num_frames;
            } else {
                // Organic 8 FPS dialogue & blinking animation cycle
                // Phase-shift based on character identifier and screen X to prevent synchronous blinking
                var _char_seed = abs(string_byte_at(_cid, 1) * 31 + string_byte_at(_cid, max(1, string_length(_cid))) * 17 + floor(_x) * 7);
                _sub_idx = floor((current_time + _char_seed) / 125) % _num_frames;
            }
        }
        var _in_a = draw_get_alpha();
        draw_sprite_stretched_ext(_base_spr, _sub_idx, _x + _pad, _y + _pad, _draw_w, _draw_h, _blend_col, _in_a);
    }

    // -------------------------------------------------------------------------
    // LAYER 2: Expression State (Grim / Enraged / Stoic / Defeated)
    // -------------------------------------------------------------------------
    var _expr = _expr_override;
    if (_expr == "") {
        if ((variable_struct_get(_c, "combat_trauma_mode") ?? "") == "berserker_rage" || (variable_struct_get(_c, "grudge") ?? 0) >= 70 || _is_nem) _expr = "enraged";
        else if ((variable_struct_get(_c, "morale") ?? 80) < 30) _expr = "defeated";
        else _expr = "stoic";
    }

    var _cx = _x + _size * 0.5;
    var _cy = _y + _size * 0.45;

    if (_expr == "enraged") {
        // Severe brow furrow
        draw_set_color(make_color_rgb(30, 25, 25));
        draw_line_width(_cx - _size * 0.18, _cy - _size * 0.12, _cx - _size * 0.04, _cy - _size * 0.08, max(1.0, _size / 64.0));
        draw_line_width(_cx + _size * 0.04, _cy - _size * 0.08, _cx + _size * 0.18, _cy - _size * 0.12, max(1.0, _size / 64.0));

        // Crimson combat adrenaline eye glint
        var _pa_e = draw_get_alpha();
        draw_set_color(make_color_rgb(255, 50, 40));
        draw_set_alpha(0.65 * _pa_e);
        draw_circle(_cx - _size * 0.10, _cy - _size * 0.05, max(1.5, _size / 40.0), false);
        draw_circle(_cx + _size * 0.10, _cy - _size * 0.05, max(1.5, _size / 40.0), false);
        draw_set_alpha(_pa_e);
    } else if (_expr == "defeated") {
        // Forehead field dressing / bandage
        draw_set_color(make_color_rgb(220, 215, 195));
        draw_rectangle(_cx - _size * 0.22, _cy - _size * 0.22, _cx + _size * 0.15, _cy - _size * 0.15, false);
        draw_set_color(make_color_rgb(160, 150, 130));
        draw_line(_cx - _size * 0.22, _cy - _size * 0.18, _cx + _size * 0.15, _cy - _size * 0.18);
    }

    // -------------------------------------------------------------------------
    // LAYER 3: Battle Trauma & Shrapnel Scars
    // -------------------------------------------------------------------------
    var _scars = string(variable_struct_get(_spec, "scars") ?? "");
    if (_scars != "none" && _scars != "") {
        if (string_pos("shrapnel", _scars) > 0 || string_pos("cut", _scars) > 0 || string_pos("slash", _scars) > 0 || string_pos("gash", _scars) > 0 || string_pos("scar", _scars) > 0) {
            // Jagged cheek laceration
            draw_set_color(make_color_rgb(140, 24, 24));
            var _sx1 = _cx + _size * 0.04;
            var _sy1 = _cy - _size * 0.02;
            var _sx2 = _cx + _size * 0.24;
            var _sy2 = _cy + _size * 0.18;
            draw_line_width(_sx1, _sy1, _sx2, _sy2, max(1.5, _size / 50.0));

            // Cross-stitch tick marks
            draw_set_color(make_color_rgb(215, 160, 160));
            draw_line(_sx1 + 4, _sy1 - 2, _sx1 + 2, _sy1 + 4);
            draw_line(_sx2 - 4, _sy2 - 2, _sx2 - 2, _sy2 + 4);
        }

        if (string_pos("burn", _scars) > 0 || string_pos("slag", _scars) > 0) {
            // Charred thermal plasma burn patch on collar/jaw
            var _pa_b = draw_get_alpha();
            draw_set_color(make_color_rgb(45, 20, 32));
            draw_set_alpha(0.70 * _pa_b);
            draw_ellipse(_cx + _size * 0.08, _cy + _size * 0.16, _cx + _size * 0.28, _cy + _size * 0.30, false);
            draw_set_color(make_color_rgb(110, 40, 60));
            draw_ellipse(_cx + _size * 0.12, _cy + _size * 0.19, _cx + _size * 0.24, _cy + _size * 0.26, true);
            draw_set_alpha(_pa_b);
        }
    }

    // -------------------------------------------------------------------------
    // LAYER 4: Cybernetic Prosthetics & Tachyon Optic Implants
    // -------------------------------------------------------------------------
    var _eyes = string(variable_struct_get(_spec, "eyes") ?? "");
    var _head = string(variable_struct_get(_spec, "headgear") ?? "");
    var _has_bionic = (string_pos("optic", _eyes) > 0 || string_pos("cyber", _eyes) > 0 || string_pos("synthetic", _eyes) > 0 || _fac == "faction_zaibatsu" || string_pos("null07", _cid) > 0);

    if (_has_bionic) {
        // Tachyon Glowing Cybernetic Optic Lens (Right Eye)
        var _ox = _cx + _size * 0.11;
        var _oy = _cy - _size * 0.05;
        var _orad = max(3.0, _size * 0.055);

        // Titanium socket housing
        draw_set_color(make_color_rgb(32, 38, 48));
        draw_circle(_ox, _oy, _orad + 1, false);
        draw_set_color(make_color_rgb(80, 95, 115));
        draw_circle(_ox, _oy, _orad + 1, true);

        // Glowing Tachyon Cyan Aperture
        var _pulse = 0.8 + 0.2 * sin(current_time * 0.008);
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_circle(_ox, _oy, _orad * _pulse, false);

        // Core white pupil diode
        draw_set_color(c_white);
        draw_circle(_ox, _oy, max(1.0, _orad * 0.35), false);

        // Neural interface lead wire back to temple
        draw_set_color(make_color_rgb(0, 180, 210));
        draw_line_width(_ox + _orad, _oy, _cx + _size * 0.28, _oy - 2, max(1.0, _size / 80.0));
    } else if (_base_spr != spr_portrait_jackal && (string_pos("eyepatch", _head) > 0 || (string_pos("jackal", _cid) > 0 && _fac == "faction_syndicate"))) {
        // Syndicate Reaver Angled Eye-patch (skip when bespoke spr_portrait_jackal already paints it)
        var _ex = _cx + _size * 0.11;
        var _ey = _cy - _size * 0.05;
        draw_set_color(make_color_rgb(18, 18, 22));
        draw_rectangle(_ex - _size * 0.05, _ey - _size * 0.04, _ex + _size * 0.05, _ey + _size * 0.04, false);
        draw_set_color(make_color_rgb(50, 42, 36));
        draw_line_width(_cx - _size * 0.05, _ey - _size * 0.09, _cx + _size * 0.28, _ey + _size * 0.02, max(1.0, _size / 70.0));
    }

    // Cranial neuro-bracket rim
    if (string_pos("bracket", _head) > 0 || string_pos("neural", _head) > 0 || _fac == "faction_zaibatsu") {
        draw_set_color(make_color_rgb(120, 135, 155));
        draw_line_width(_cx - _size * 0.20, _cy - _size * 0.26, _cx + _size * 0.20, _cy - _size * 0.26, max(1.5, _size / 60.0));
        draw_set_color(make_color_rgb(0, 240, 255));
        draw_circle(_cx - _size * 0.18, _cy - _size * 0.26, 1.5, false);
        draw_circle(_cx + _size * 0.18, _cy - _size * 0.26, 1.5, false);
    }

    // -------------------------------------------------------------------------
    // LAYER 5: Faction Insignia, Rank Pips & Nemesis Kill Badges
    // -------------------------------------------------------------------------
    // Top-Right: Faction Emblem Pip
    var _bx = _x + _size - 18;
    var _by = _y + 6;
    if (_is_nem) {
        // Glowing Crimson Vendetta Skull Badge
        var _f_pulse = (current_time mod 300 < 150);
        draw_set_color(_f_pulse ? make_color_rgb(220, 30, 30) : make_color_rgb(150, 15, 15));
        draw_rectangle(_bx - 2, _by - 2, _bx + 10, _by + 10, false);
        draw_set_color(c_white);
        draw_text_transformed(_bx - 1, _by - 2, "X", 0.65, 0.65, 0);
    } else {
        // Faction Emblem
        var _badge_col = make_color_rgb(180, 190, 205);
        if (_fac == "faction_terran") _badge_col = make_color_rgb(220, 180, 60); // Brass Eagle
        else if (_fac == "faction_colony") _badge_col = make_color_rgb(140, 190, 245); // Azure Star
        else if (_fac == "faction_syndicate") _badge_col = make_color_rgb(240, 140, 50); // Hazard Amber
        else if (_fac == "faction_zaibatsu") _badge_col = make_color_rgb(0, 240, 230); // Neon Cyan
        draw_set_color(_badge_col);
        draw_circle(_bx + 4, _by + 4, 5, false);
        draw_set_color(c_white);
        draw_circle(_bx + 4, _by + 4, 2, false);
    }

    // Bottom-Left: Pilot Tier Stars (1 to 4 Pips)
    var _t_rank = clamp(variable_struct_get(_c, "tier") ?? 1, 1, 4);
    for (var tp = 0; tp < _t_rank; tp++) {
        draw_set_color(make_color_rgb(245, 215, 90));
        draw_rectangle(_x + 6 + (tp * 6), _y + _size - 10, _x + 9 + (tp * 6), _y + _size - 7, false);
    }

    draw_set_alpha(_prev_alpha);
    return true;
}

// =============================================================================
// LIVING PILOTS, RANK-TO-ACE PROGRESSION & DRAGON FORCE BRIG ENGINE
// =============================================================================

/// @function scr_pilot_get_rank_info(_xp, _kills)
/// @description Computes 5-tier pilot rank from XP and confirmed kills.
function scr_pilot_get_rank_info(_xp, _kills) {
    if (_xp >= 800 && _kills >= 5) return { rank: "ACE",     rank_idx: 4, is_ace: true,  next_xp: 800, next_kills: 5 };
    if (_xp >= 500 && _kills >= 4) return { rank: "Elite",   rank_idx: 3, is_ace: false, next_xp: 800, next_kills: 5 };
    if (_xp >= 250 && _kills >= 2) return { rank: "Veteran", rank_idx: 2, is_ace: false, next_xp: 500, next_kills: 4 };
    if (_xp >= 100)                return { rank: "Regular", rank_idx: 1, is_ace: false, next_xp: 250, next_kills: 2 };
    return                                { rank: "Rookie",  rank_idx: 0, is_ace: false, next_xp: 100, next_kills: 0 };
}

/// @function scr_pilot_pick_ace_perk(_p)
/// @description Selects a signature Ace Perk based on the pilot's highest core stat.
function scr_pilot_pick_ace_perk(_p) {
    var _g = variable_struct_get(_p, "gunnery") ?? 70;
    var _r = variable_struct_get(_p, "reflex")  ?? 70;
    var _v = variable_struct_get(_p, "resolve") ?? 70;
    if (_g >= _r && _g >= _v) return "Deadeye (+12 Acc/+15% Crit)";
    if (_r >= _g && _r >= _v) return "Phantom (+15 Evasion)";
    if (_v >= 85)             return "Blitzkrieg (+1 Max AP)";
    return "Iron Will (+20% Survival/+10% Armor)";
}

/// @function scr_pilot_get_uid(_p)
/// @description Returns canonical string UID for a pilot struct (character_id preferred, falling back to id).
function scr_pilot_get_uid(_p) {
    if (!is_struct(_p)) return "";
    var _uid = variable_struct_get(_p, "character_id");
    if (is_string(_uid) && _uid != "") return string(_uid);
    _uid = variable_struct_get(_p, "id");
    if (is_string(_uid) && _uid != "") return string(_uid);
    return "";
}

/// @function scr_pilot_get_doctrine_catalog()
/// @description Returns the canonical 5-doctrine, 3-tier Pilot Academy perk catalog.
function scr_pilot_get_doctrine_catalog() {
    return [
        // 1. BREACHER
        {
            doctrine_id: "BREACHER",
            doctrine: "BREACHER",
            label: "BREACHER",
            tier: 1,
            perk_id: "doc_breacher_t1",
            id: "doc_breacher_t1",
            name: "Shock Entry",
            xp_cost: 60,
            credit_cost: 8000,
            prereq_id: "",
            effect_short: "+10% Melee/CQB DMG, +5 Armor",
            effect_desc: "+10% Melee & close-range (dist <= 2) DMG; +5 Torso Armor"
        },
        {
            doctrine_id: "BREACHER",
            doctrine: "BREACHER",
            label: "BREACHER",
            tier: 2,
            perk_id: "doc_breacher_t2",
            id: "doc_breacher_t2",
            name: "Siege Shatter",
            xp_cost: 120,
            credit_cost: 16000,
            prereq_id: "doc_breacher_t1",
            effect_short: "Ignore 20% Armor, +15% vs Heavy",
            effect_desc: "Ignore 20% target armor (0.80x); +15% DMG vs braced/depot/heavy targets"
        },
        {
            doctrine_id: "BREACHER",
            doctrine: "BREACHER",
            label: "BREACHER",
            tier: 3,
            perk_id: "doc_breacher_t3",
            id: "doc_breacher_t3",
            name: "Juggernaut Protocol",
            xp_cost: 200,
            credit_cost: 30000,
            prereq_id: "doc_breacher_t2",
            effect_short: "-15% Hull DMG, 1 HP Endure",
            effect_desc: "-15% incoming hull DMG; once per sortie survive lethal torso hit at 1 HP"
        },
        // 2. SNIPER
        {
            doctrine_id: "SNIPER",
            doctrine: "SNIPER",
            label: "SNIPER",
            tier: 1,
            perk_id: "doc_sniper_t1",
            id: "doc_sniper_t1",
            name: "Ballistic Computer",
            xp_cost: 60,
            credit_cost: 8000,
            prereq_id: "",
            effect_short: "+10% Acc (dist>=3), +10% Crit",
            effect_desc: "+10% Accuracy at range dist >= 3; +10% Crit Chance"
        },
        {
            doctrine_id: "SNIPER",
            doctrine: "SNIPER",
            label: "SNIPER",
            tier: 2,
            perk_id: "doc_sniper_t2",
            id: "doc_sniper_t2",
            name: "Long-Barrel Calibration",
            xp_cost: 120,
            credit_cost: 16000,
            prereq_id: "doc_sniper_t1",
            effect_short: "+1 Ranged Max, -50% Cover",
            effect_desc: "+1 Max Range on ranged weapons (range_max >= 2); ignores 50% Cover evasion"
        },
        {
            doctrine_id: "SNIPER",
            doctrine: "SNIPER",
            label: "SNIPER",
            tier: 3,
            perk_id: "doc_sniper_t3",
            id: "doc_sniper_t3",
            name: "Headhunter Killshot",
            xp_cost: 200,
            credit_cost: 30000,
            prereq_id: "doc_sniper_t2",
            effect_short: "+15% DMG dist>=4, 1.65x Crit",
            effect_desc: "+15% DMG at dist >= 4; 1.65x Crit Mult; +10% High Ground Hit/DMG"
        },
        // 3. INTERCEPTOR
        {
            doctrine_id: "INTERCEPTOR",
            doctrine: "INTERCEPTOR",
            label: "INTERCEPTOR",
            tier: 1,
            perk_id: "doc_interceptor_t1",
            id: "doc_interceptor_t1",
            name: "Vernier Thruster Tune",
            xp_cost: 60,
            credit_cost: 8000,
            prereq_id: "",
            effect_short: "+1 Move Range, +10% Evasion",
            effect_desc: "+1 Move Range; +10% Evasion"
        },
        {
            doctrine_id: "INTERCEPTOR",
            doctrine: "INTERCEPTOR",
            label: "INTERCEPTOR",
            tier: 2,
            perk_id: "doc_interceptor_t2",
            id: "doc_interceptor_t2",
            name: "Apex Counter-Reflex",
            xp_cost: 120,
            credit_cost: 16000,
            prereq_id: "doc_interceptor_t1",
            effect_short: "+15% Counter Hit/DMG, AP>=1",
            effect_desc: "+15% Counter Hit & +15% Counter DMG; Counter threshold relaxed to AP >= 1"
        },
        {
            doctrine_id: "INTERCEPTOR",
            doctrine: "INTERCEPTOR",
            label: "INTERCEPTOR",
            tier: 3,
            perk_id: "doc_interceptor_t3",
            id: "doc_interceptor_t3",
            name: "Phantom Skirmisher",
            xp_cost: 200,
            credit_cost: 30000,
            prereq_id: "doc_interceptor_t2",
            effect_short: "+1 Max AP, +12% Flank, -5 Fat",
            effect_desc: "+1 Max AP (Turn 1 AP); +12% Flanking/Rear DMG; -5 Sortie Fatigue"
        },
        // 4. EW_SPECIALIST
        {
            doctrine_id: "EW_SPECIALIST",
            doctrine: "EW_SPECIALIST",
            label: "EW SPECIALIST",
            tier: 1,
            perk_id: "doc_ew_t1",
            id: "doc_ew_t1",
            name: "Signal Intrusion Suite",
            xp_cost: 60,
            credit_cost: 8000,
            prereq_id: "",
            effect_short: "EW PING Any, +1 Rng, +10 Heat",
            effect_desc: "Unlocks [EW PING] on ANY chassis; +1 EW Ping range; +10 Max Heat"
        },
        {
            doctrine_id: "EW_SPECIALIST",
            doctrine: "EW_SPECIALIST",
            label: "EW SPECIALIST",
            tier: 2,
            perk_id: "doc_ew_t2",
            id: "doc_ew_t2",
            name: "ECM Ghost Lattice",
            xp_cost: 120,
            credit_cost: 16000,
            prereq_id: "doc_ew_t1",
            effect_short: "-12% Enemy Hit, 2x Lock/3T",
            effect_desc: "-12% Enemy Hit vs unit; [EW PING] applies 2 Lock stacks or 3T ECM Chaff"
        },
        {
            doctrine_id: "EW_SPECIALIST",
            doctrine: "EW_SPECIALIST",
            label: "EW SPECIALIST",
            tier: 3,
            perk_id: "doc_ew_t3",
            id: "doc_ew_t3",
            name: "Synaptic Jammer Overdrive",
            xp_cost: 200,
            credit_cost: 30000,
            prereq_id: "doc_ew_t2",
            effect_short: "+15 SP, -5 Spirit, +15% Lock",
            effect_desc: "+15 Max SP & -5 SP Spirit cost; +15% DMG vs EW-locked targets"
        },
        // 5. COMMANDER
        {
            doctrine_id: "COMMANDER",
            doctrine: "COMMANDER",
            label: "COMMANDER",
            tier: 1,
            perk_id: "doc_commander_t1",
            id: "doc_commander_t1",
            name: "Tactical Uplink",
            xp_cost: 60,
            credit_cost: 8000,
            prereq_id: "",
            effect_short: "2-Hex Aura: +8% Acc, +10 Will",
            effect_desc: "Allies within 2 hexes gain +8% Accuracy & +10 Starting Will"
        },
        {
            doctrine_id: "COMMANDER",
            doctrine: "COMMANDER",
            label: "COMMANDER",
            tier: 2,
            perk_id: "doc_commander_t2",
            id: "doc_commander_t2",
            name: "Logistics Cadre",
            xp_cost: 120,
            credit_cost: 16000,
            prereq_id: "doc_commander_t1",
            effect_short: "HQ: -15% Salary, +10% Payout",
            effect_desc: "HQ: -15% daily salary on this pilot & +10% Credit payout (cap +20%)"
        },
        {
            doctrine_id: "COMMANDER",
            doctrine: "COMMANDER",
            label: "COMMANDER",
            tier: 3,
            perk_id: "doc_commander_t3",
            id: "doc_commander_t3",
            name: "Supreme Field Marshal",
            xp_cost: 200,
            credit_cost: 30000,
            prereq_id: "doc_commander_t2",
            effect_short: "2-Hex +10% DMG/+8% Eva, -10 Twin",
            effect_desc: "Allies within 2 hexes gain +10% DMG & +8% Evasion; Twin Attack -10 SP"
        }
    ];
}

/// @function scr_pilot_find_doctrine_perk(_perk_id)
/// @description Looks up a doctrine perk definition from scr_pilot_get_doctrine_catalog().
function scr_pilot_find_doctrine_perk(_perk_id) {
    if (!is_string(_perk_id) || _perk_id == "") return undefined;
    var _cat = scr_pilot_get_doctrine_catalog();
    for (var _ci = 0; _ci < array_length(_cat); _ci++) {
        if (_cat[_ci].perk_id == _perk_id) return _cat[_ci];
    }
    return undefined;
}

/// @function scr_pilot_ensure_stats(_p)
/// @description Normalizes any pilot/character struct with 3 core stats (Gunnery, Reflex, Resolve), Rank, XP, Kills & Brig fields.
function scr_pilot_ensure_stats(_p) {
    if (!is_struct(_p)) return _p;
    var _tier = clamp(variable_struct_get(_p, "tier") ?? 1, 1, 4);

    // Deterministic per-pilot variance seed from name/id so abilities naturally vary from Rookies to Rare Veterans
    var _seed_str = string(variable_struct_get(_p, "id") ?? (variable_struct_get(_p, "name") ?? "pilot"));
    var _hash = 0;
    for (var hi = 1; hi <= min(16, string_length(_seed_str)); hi++) {
        _hash = (_hash * 31 + string_byte_at(_seed_str, hi)) mod 997;
    }
    var _var_g = (_hash mod 15) - 5;        // -5..+9
    var _var_r = ((_hash div 7) mod 15) - 5;
    var _var_v = ((_hash div 13) mod 15) - 5;

    if (!variable_struct_exists(_p, "gunnery")) {
        var _base_acc = variable_struct_get(_p, "accuracy");
        if (!is_undefined(_base_acc) && _base_acc > 0) {
            _p.gunnery = clamp(floor(_base_acc), 40, 98);
        } else {
            var _tg = (_tier == 1) ? 58 : ((_tier == 2) ? 70 : ((_tier == 3) ? 80 : 88));
            _p.gunnery = clamp(_tg + _var_g, 45, 96);
        }
    }
    if (!variable_struct_exists(_p, "reflex")) {
        var _base_ref = variable_struct_get(_p, "reflexes");
        if (!is_undefined(_base_ref) && _base_ref > 0) {
            _p.reflex = clamp(floor(_base_ref), 40, 98);
        } else {
            var _tr = (_tier == 1) ? 54 : ((_tier == 2) ? 67 : ((_tier == 3) ? 77 : 86));
            _p.reflex = clamp(_tr + _var_r, 42, 96);
        }
    }
    if (!variable_struct_exists(_p, "resolve")) {
        var _base_mor = variable_struct_get(_p, "morale");
        if (!is_undefined(_base_mor) && _base_mor > 0) {
            _p.resolve = clamp(floor(_base_mor), 40, 98);
        } else {
            var _tv = (_tier == 1) ? 58 : ((_tier == 2) ? 68 : ((_tier == 3) ? 78 : 86));
            _p.resolve = clamp(_tv + _var_v, 45, 96);
        }
    }

    // Keep legacy fields synchronized
    _p.accuracy = _p.gunnery;
    _p.reflexes = _p.reflex;
    if (!variable_struct_exists(_p, "morale")) _p.morale = _p.resolve;
    if (!variable_struct_exists(_p, "combat_stat"))  _p.combat_stat  = max(4, round(_p.gunnery / 10));
    if (!variable_struct_exists(_p, "tactics_stat")) _p.tactics_stat = max(4, round(_p.reflex / 10));

    // XP, Kills & Rank
    if (!variable_struct_exists(_p, "xp")) {
        _p.xp = (_tier == 1) ? (_hash mod 55) : ((_tier == 2) ? (110 + (_hash mod 80)) : ((_tier == 3) ? (270 + (_hash mod 120)) : (540 + (_hash mod 320))));
    }
    if (!variable_struct_exists(_p, "kills")) {
        _p.kills = (_tier <= 1) ? 0 : ((_tier == 2) ? (_hash mod 2) : ((_tier == 3) ? (2 + (_hash mod 2)) : (4 + (_hash mod 3))));
    }
    if (!variable_struct_exists(_p, "sorties")) _p.sorties = max(_p.kills, _tier);

    var _is_cmdr_rank = (variable_struct_get(_p, "is_player_commander") ?? false) || ((variable_struct_get(_p, "id") ?? "") == "player_commander") || ((variable_struct_get(_p, "character_id") ?? "") == "player_commander");
    var _rinfo = scr_pilot_get_rank_info(_p.xp, _p.kills);
    if (_is_cmdr_rank) {
        _p.rank = "Commander";
        _p.rank_idx = 2;
        _p.is_ace = _rinfo.is_ace;
    } else {
        _p.rank = _rinfo.rank;
        _p.rank_idx = _rinfo.rank_idx;
        _p.is_ace = _rinfo.is_ace;
    }
    if (_p.is_ace && ((variable_struct_get(_p, "ace_perk") ?? "") == "")) {
        _p.ace_perk = scr_pilot_pick_ace_perk(_p);
    } else if (!variable_struct_exists(_p, "ace_perk")) {
        _p.ace_perk = "";
    }

    // Lifecycle & Brig Fields
    if (!variable_struct_exists(_p, "is_alive"))           _p.is_alive = true;
    if (!variable_struct_exists(_p, "status"))             _p.status = _p.is_alive ? "ACTIVE" : "KIA";
    if (!variable_struct_exists(_p, "recovery_days"))      _p.recovery_days = 0;
    if (!variable_struct_exists(_p, "recovery_days_left")) _p.recovery_days_left = _p.recovery_days;
    if (!variable_struct_exists(_p, "fatigue"))            _p.fatigue = 0;
    if (!variable_struct_exists(_p, "is_deployed"))        _p.is_deployed = false;
    if (!variable_struct_exists(_p, "salary_daily"))       _p.salary_daily = max(140, 120 + _p.rank_idx * 45 + floor((_p.gunnery + _p.reflex) * 0.5));
    if (!variable_struct_exists(_p, "times_released"))     _p.times_released = 0;
    if (!variable_struct_exists(_p, "brig_turns_held"))    _p.brig_turns_held = 0;
    if (!variable_struct_exists(_p, "brig_refusal_reason")) _p.brig_refusal_reason = "";
    if (!variable_struct_exists(_p, "brig_loyalty")) {
        var _av = variable_struct_get(_p, "allegiance_variance");
        var _is_purist = (is_struct(_av) && (variable_struct_get(_av, "ideological_loyalty") ?? "") == "diehard_purist");
        _p.brig_loyalty = clamp(floor(_p.resolve * 0.75) + (_is_purist ? 22 : 0) - (_p.times_released * 18), 15, 95);
    }
    if (!variable_struct_exists(_p, "rank_perks") || !is_array(_p.rank_perks)) _p.rank_perks = [];
    // Pass B: Home-Faction Loyalty, Pilot-Mech Ace Bond & Former Rival Retention
    if (!variable_struct_exists(_p, "home_faction") || _p.home_faction == "") {
        var _hf_src = variable_struct_get(_p, "faction") ?? (variable_struct_get(_p, "faction_id") ?? "");
        if (_hf_src == "") {
            var _pid_chk = string_lower(string(variable_struct_get(_p, "character_id") ?? (variable_struct_get(_p, "id") ?? "")));
            if (string_pos("terran", _pid_chk) > 0) _hf_src = "faction_terran";
            else if (string_pos("colony", _pid_chk) > 0) _hf_src = "faction_colony";
            else if (string_pos("syndicate", _pid_chk) > 0) _hf_src = "faction_syndicate";
            else if (string_pos("zaibatsu", _pid_chk) > 0) _hf_src = "faction_zaibatsu";
            else if (string_pos("mars", _pid_chk) > 0) _hf_src = "faction_mars";
            else _hf_src = "independent";
        }
        _p.home_faction = scr_normalize_faction_key(_hf_src);
    }
    if (!variable_struct_exists(_p, "mech_bonds") || !is_struct(_p.mech_bonds)) _p.mech_bonds = {};
    if (!variable_struct_exists(_p, "shared_sorties") || !is_struct(_p.shared_sorties)) _p.shared_sorties = {};
    if (!variable_struct_exists(_p, "is_former_rival")) _p.is_former_rival = false;
    if (!variable_struct_exists(_p, "former_rival_faction")) _p.former_rival_faction = "";
    if (!variable_struct_exists(_p, "mutated_traits") || !is_array(_p.mutated_traits)) _p.mutated_traits = [];
    // Wave 2 Pass L: Psychological Trauma & Cyber-Splice Rehab fields
    if (!variable_struct_exists(_p, "combat_trauma_mode")) _p.combat_trauma_mode = "";
    if (!variable_struct_exists(_p, "trauma_rehab_turns")) _p.trauma_rehab_turns = 0;
    if (!variable_struct_exists(_p, "has_cyber_splice"))   _p.has_cyber_splice = false;

    // Pilot Academy Doctrine & Wingman Duo fields
    if (!variable_struct_exists(_p, "doctrine") || !is_string(_p.doctrine)) _p.doctrine = "";
    if (!variable_struct_exists(_p, "doctrine_perks") || !is_array(_p.doctrine_perks)) _p.doctrine_perks = [];
    if (_p.doctrine == "" && array_length(_p.doctrine_perks) > 0) {
        var _first_dp = scr_pilot_find_doctrine_perk(string(_p.doctrine_perks[0]));
        if (is_struct(_first_dp)) _p.doctrine = _first_dp.doctrine_id;
    }
    if (!variable_struct_exists(_p, "wingman_id") || !is_string(_p.wingman_id)) _p.wingman_id = "";
    if (!variable_struct_exists(_p, "twin_bonds") || !is_struct(_p.twin_bonds)) _p.twin_bonds = {};
    if (!variable_struct_exists(_p, "support_def_bonds") || !is_struct(_p.support_def_bonds)) _p.support_def_bonds = {};
    if (!variable_struct_exists(_p, "commander_salary_reduced")) _p.commander_salary_reduced = false;

    return _p;
}

/// @function scr_pilot_award_xp(_p, _xp_gain, _kills_gain, _owner_label)
/// @description Awards XP & kills to a player or AI pilot, promoting Ranks and unlocking Ace status + War News.
function scr_pilot_award_xp(_p, _xp_gain, _kills_gain, _owner_label) {
    if (!is_struct(_p)) return { promoted: false, became_ace: false, new_rank: "Rookie" };
    scr_pilot_ensure_stats(_p);
    if (!_p.is_alive) return { promoted: false, became_ace: false, new_rank: "KIA" };

    var _old_idx = _p.rank_idx;
    _p.xp += max(0, floor(_xp_gain));
    _p.kills += max(0, floor(_kills_gain));
    _p.sorties += 1;

    var _new_info = scr_pilot_get_rank_info(_p.xp, _p.kills);
    var _promoted = (_new_info.rank_idx > _old_idx);
    var _became_ace = (_new_info.is_ace && !_p.is_ace);

    if (_promoted) {
        var _steps = _new_info.rank_idx - _old_idx;
        _p.gunnery = min(99, _p.gunnery + _steps * 4 + (_became_ace ? 2 : 0));
        _p.reflex  = min(99, _p.reflex  + _steps * 4 + (_became_ace ? 2 : 0));
        _p.resolve = min(99, _p.resolve + _steps * 3 + (_became_ace ? 2 : 0));
        _p.accuracy = _p.gunnery;
        _p.reflexes = _p.reflex;
        _p.combat_stat  = max(4, round(_p.gunnery / 10));
        _p.tactics_stat = max(4, round(_p.reflex / 10));
        _p.rank = _new_info.rank;
        _p.rank_idx = _new_info.rank_idx;
        _p.is_ace = _new_info.is_ace;

        if (_became_ace) {
            _p.ace_perk = scr_pilot_pick_ace_perk(_p);
            if (array_get_index(_p.rank_perks, _p.ace_perk) == -1) array_push(_p.rank_perks, _p.ace_perk);
            var _ace_headline = "* ACE BORN: " + string(_owner_label) + " " + _p.name + " [" + (variable_struct_get(_p, "callsign") ?? "ACE") + "] promoted to ACE (" + _p.ace_perk + ")!";
            if (instance_exists(obj_GameManager)) {
                array_push(obj_GameManager.last_turn_events, _ace_headline);
            }
            if (_owner_label == "PMC") {
                scr_audio_play_sfx(snd_discovery_fanfare, 1.0, 0.02);
                if (instance_exists(obj_HQTerminal)) {
                    obj_HQTerminal.show_toast(_ace_headline, make_color_rgb(255, 215, 60));
                }
            }
        } else if (_owner_label == "PMC" && instance_exists(obj_GameManager)) {
            scr_audio_play_sfx(snd_ui_stamp, 0.85, 0.04);
            array_push(obj_GameManager.last_turn_events, "* PROMOTION: " + _p.name + " promoted to " + string_upper(_p.rank) + " (+4 Gun/Ref, +3 Res)!");
        }
    }

    // Sync stats back to obj_NemesisManager characters_map if linked
    var _cid = variable_struct_get(_p, "character_id") ?? (variable_struct_get(_p, "id") ?? "");
    if (_cid != "" && instance_exists(obj_NemesisManager)) {
        var _nc = obj_NemesisManager.get_character(_cid);
        if (is_struct(_nc) && _nc != _p) {
            _nc.gunnery = _p.gunnery; _nc.reflex = _p.reflex; _nc.resolve = _p.resolve;
            _nc.accuracy = _p.gunnery; _nc.reflexes = _p.reflex;
            _nc.xp = _p.xp; _nc.kills = _p.kills; _nc.sorties = _p.sorties;
            _nc.rank = _p.rank; _nc.rank_idx = _p.rank_idx; _nc.is_ace = _p.is_ace; _nc.ace_perk = _p.ace_perk;
        }
    }

    return { promoted: _promoted, became_ace: _became_ace, new_rank: _p.rank };
}

/// @function scr_pilot_roll_witness_trauma(_kia_pilot, _candidate_pilots)
/// @description Wave 2 Pass L: Rolls psychological trauma on surviving wingmen who witness a bonded ally KIA.
function scr_pilot_roll_witness_trauma(_kia_pilot, _candidate_pilots = undefined) {
    if (!is_struct(_kia_pilot)) return "";
    var _pool = _candidate_pilots;
    if (!is_array(_pool)) {
        if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
            _pool = obj_GameManager.facilities.roster_pilots;
        } else {
            return "";
        }
    }
    var _kia_id = variable_struct_get(_kia_pilot, "character_id") ?? (variable_struct_get(_kia_pilot, "id") ?? "");
    var _kia_wm = variable_struct_get(_kia_pilot, "wingman_id") ?? "";
    var _afflicted_msg = "";
    for (var _wi = 0; _wi < array_length(_pool); _wi++) {
        var _wp = _pool[_wi];
        if (!is_struct(_wp) || _wp == _kia_pilot) continue;
        scr_pilot_ensure_stats(_wp);
        if (!_wp.is_alive || _wp.has_cyber_splice || _wp.combat_trauma_mode != "") continue;
        var _wp_id = variable_struct_get(_wp, "character_id") ?? (variable_struct_get(_wp, "id") ?? "");
        var _wp_wm = variable_struct_get(_wp, "wingman_id") ?? "";
        var _linked = (_kia_wm != "" && _wp_id == _kia_wm) || (_wp_wm != "" && _kia_id != "" && _wp_wm == _kia_id);
        if (!_linked) continue;

        var _t_chance = clamp(65 - _wp.resolve * 0.5, 10, 50);
        if (irandom_range(1, 100) <= _t_chance) {
            var _t_pick = choose("SHELL_SHOCK", "HYPER_VIGILANCE", "PHANTOM_PAIN");
            _wp.combat_trauma_mode = _t_pick;
            _afflicted_msg = _wp.name + " witnessed wingman KIA -> " + _t_pick;
            if (instance_exists(obj_GameManager)) {
                array_push(obj_GameManager.last_turn_events, "! WITNESS TRAUMA: " + _wp.name + " developed " + _t_pick + " after losing wingman " + _kia_pilot.name + "!");
            }
        }
    }
    return _afflicted_msg;
}

/// @function scr_pilot_resolve_destruction(_p, _is_player, _overkill_ratio, _killer_id, _context_label)
/// @description Merciful-First Permadeath: Healthy normal destruction -> ICU (or Enemy POW/Escape); Injured/Exhausted OR overkill -> Resolve roll vs Permanent KIA!
function scr_pilot_resolve_destruction(_p, _is_player, _overkill_ratio, _killer_id, _context_label) {
    if (!is_struct(_p)) return { outcome: "ICU", summary: "Pilot ejected safely." };
    scr_pilot_ensure_stats(_p);

    var _mut_lethal = false;
    if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "active_mutators") && is_array(obj_GameManager.active_mutators)) {
        _mut_lethal = (array_get_index(obj_GameManager.active_mutators, "LETHAL_COCKPITS") != -1);
    }
    var _overkill_thresh = _mut_lethal ? 0.15 : 0.30;
    var _is_already_worn = (_p.status == "HOSPITALIZED" || _p.fatigue >= 60);
    var _is_massive_overkill = (_overkill_ratio >= _overkill_thresh);
    var _diff_cur = (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "campaign_difficulty")) ? obj_GameManager.campaign_difficulty : "STANDARD";
    var _story_safe = (_is_player && _diff_cur == "STORY" && !_mut_lethal);
    var _is_cmdr_immortal = (variable_struct_get(_p, "is_player_commander") ?? false) || (variable_struct_get(_p, "id") ?? "") == "player_commander" || (variable_struct_get(_p, "character_id") ?? "") == "player_commander";
    var _can_die = (_is_already_worn || _is_massive_overkill) && !_story_safe && !_is_cmdr_immortal;

    if (_can_die) {
        var _perk_bon = (string_pos("Iron Will", _p.ace_perk) > 0) ? 20 : 0;
        var _iron_pen = 0;
        if (_is_player) {
            if (instance_exists(obj_GameManager) && variable_instance_exists(obj_GameManager, "get_difficulty_profile")) {
                _iron_pen = obj_GameManager.get_difficulty_profile().kia_penalty;
            } else if (_diff_cur == "IRONMAN") {
                _iron_pen = 15;
            }
        }
        var _splice_pen = (_p.has_cyber_splice || array_get_index(_p.rank_perks, "CYBER_REFLEX_SPLICE") != -1 || array_get_index(_p.mutated_traits, "CYBER_REFLEX_SPLICE") != -1) ? 10 : 0;
        var _surv_chance = clamp(42 + floor((_p.resolve - 50) * 0.6) + _perk_bon - floor(_overkill_ratio * 45) - (_is_already_worn ? 15 : 0) - _iron_pen - _splice_pen, 10, 82);
        var _roll = irandom_range(1, 100);
        if (_roll > _surv_chance) {
            // PERMANENT KIA!
            _p.is_alive = false;
            _p.is_imprisoned = false;
            _p.status = "KIA";
            _p.is_deployed = false;

            var _cid = variable_struct_get(_p, "character_id") ?? (variable_struct_get(_p, "id") ?? "");
            if (_cid != "" && instance_exists(obj_NemesisManager)) {
                scr_nemesis_event_dispatch(_cid, _killer_id, "combat_kill");
            }

            if (instance_exists(obj_GameManager)) {
                var _gm = obj_GameManager;
                if (_is_player) {
                    scr_audio_play_sfx(snd_alarm_critical, 0.95, 0.03);
                    // Ghosts of the Hangar: Cockpit Last Words Transmission
                    var _lw_pool = [
                        "...Reactor's gone critical-keep the lance moving, Commander... *ksshhk*",
                        "...Canopy's breached... took 'em down with me. Don't scrap my frame... *static*",
                        "...Tell the rookies to hold the high ground... signing off, Hephaestus... *ksshhk*",
                        "...Thrusters dead-I'm buying you the flank! Make it count... *static*"
                    ];
                    if (_p.is_ace) {
                        _lw_pool = [
                            "...Heh-even an Ace runs out of sky eventually. Give my cockpit to someone worthy... *ksshhk*",
                            "...Core breach at 98%-burn my callsign into the steel, Commander... *static*"
                        ];
                    }
                    var _last_words = _lw_pool[irandom(array_length(_lw_pool) - 1)];
                    var _cs_fall = variable_struct_get(_p, "callsign") ?? "VANGUARD";

                    // Add to PMC Memorial Wall & remove from active roster
                    if (!variable_struct_exists(_gm.facilities, "pmc_memorial_wall")) _gm.facilities.pmc_memorial_wall = [];
                    array_push(_gm.facilities.pmc_memorial_wall, {
                        name: _p.name,
                        callsign: _cs_fall,
                        rank: _p.rank,
                        kills: _p.kills,
                        turn_lost: _gm.current_turn,
                        cause: _context_label,
                        last_words: _last_words
                    });
                    for (var rp = array_length(_gm.facilities.roster_pilots) - 1; rp >= 0; rp--) {
                        if (_gm.facilities.roster_pilots[rp] == _p || (variable_struct_get(_gm.facilities.roster_pilots[rp], "id") ?? "") == (variable_struct_get(_p, "id") ?? "__none__")) {
                            array_delete(_gm.facilities.roster_pilots, rp, 1);
                            break;
                        }
                    }
                    // Unassign from any deployable mech & permanently stamp as [LEGACY CHASSIS]
                    var _legacy_mech_name = "";
                    if (variable_struct_exists(_gm.inventory, "deployable_mechs")) {
                        for (var mi = 0; mi < array_length(_gm.inventory.deployable_mechs); mi++) {
                            if ((variable_struct_get(_gm.inventory.deployable_mechs[mi], "assigned_pilot") ?? "") == _p.name) {
                                _gm.inventory.deployable_mechs[mi].assigned_pilot = "Unassigned";
                                _gm.inventory.deployable_mechs[mi].assigned_pilot_id = "";
                                _gm.inventory.deployable_mechs[mi].legacy_pilot_name = _p.name;
                                _legacy_mech_name = variable_struct_get(_gm.inventory.deployable_mechs[mi], "name") ?? "Chassis";
                            }
                        }
                    }
                    // Queue quiet 2-node Hangar Wake VN on return to HQ for Veterans, Elites & Aces
                    if ((variable_struct_get(_p, "rank_idx") ?? 0) >= 2) {
                        _gm.pending_memorial_wake = {
                            name: _p.name,
                            callsign: _cs_fall,
                            rank: _p.rank,
                            kills: _p.kills,
                            cause: _context_label,
                            last_words: _last_words,
                            mech_name: _legacy_mech_name
                        };
                    }
                    array_push(_gm.last_turn_events, "[KIA] KIA (MEMORIAL WALL): PMC " + _p.rank + " " + _p.name + " killed at " + _context_label + " - \"" + _last_words + "\"");
                    scr_pilot_roll_witness_trauma(_p);
                    if (_cid != "") scr_pilot_unpair_wingman_duo(_gm, _cid);
                } else {
                    array_push(_gm.last_turn_events, "[KIA] KIA: " + _p.rank + " " + _p.name + " [" + (variable_struct_get(_p, "callsign") ?? "OPFOR") + "] killed in action (" + _context_label + ")!");
                }
            }
            return { outcome: "KIA", summary: "[KIA] KIA: " + _p.name + " lost in cockpit breach!" };
        }
    }

    // Survived!
    if (_is_player) {
        var _days = irandom_range(2, 4);
        _p.status = "HOSPITALIZED";
        _p.recovery_days = _days;
        _p.recovery_days_left = _days;
        _p.is_deployed = false;
        _p.fatigue = min(100, _p.fatigue + 35);
        var _trauma_note = "";
        if (_overkill_ratio >= 0.15 && _p.combat_trauma_mode == "" && !_p.has_cyber_splice) {
            var _t_chance = clamp(65 - _p.resolve * 0.5, 10, 50);
            if (irandom_range(1, 100) <= _t_chance) {
                var _t_pick = choose("SHELL_SHOCK", "HYPER_VIGILANCE", "PHANTOM_PAIN");
                _p.combat_trauma_mode = _t_pick;
                _trauma_note = " [TRAUMA: " + _t_pick + "]";
                if (instance_exists(obj_GameManager)) {
                    array_push(obj_GameManager.last_turn_events, "! PILOT TRAUMA: " + _p.name + " suffered " + _t_pick + " during violent cockpit ejection!");
                }
            }
        }
        return { outcome: "ICU", summary: "EJECTED -> ICU (" + string(_days) + " turns recovery)" + _trauma_note };
    } else {
        // Enemy survived ejection: 55% Captured into Flagship Brig (POW), 45% Escaped to faction ICU
        var _cap_roll = irandom_range(1, 100);
        if (_cap_roll <= 55 && instance_exists(obj_NemesisManager)) {
            var _ecid = variable_struct_get(_p, "character_id") ?? (variable_struct_get(_p, "id") ?? ("pow_" + string(irandom(99999))));
            _p.brig_turns_held = 0;
            _p.brig_refusal_reason = "";
            obj_NemesisManager.add_prisoner(_ecid, _p.name, variable_struct_get(_p, "current_faction_id") ?? "independent");
            scr_audio_play_sfx(snd_hydraulic_press, 0.88, 0.04);
            if (instance_exists(obj_GameManager)) {
                array_push(obj_GameManager.last_turn_events, "! POW CAPTURED: " + _p.rank + " " + _p.name + " [" + (variable_struct_get(_p, "callsign") ?? "CAPTIVE") + "] detained in Flagship Brig!");
            }
            return { outcome: "CAPTURED", summary: "CAPTURED POW -> Detained in Flagship Brig!" };
        } else {
            _p.status = "HOSPITALIZED";
            _p.recovery_days = 2;
            _p.recovery_days_left = 2;
            return { outcome: "ESCAPED", summary: "Enemy pilot ejected and escaped to friendly lines." };
        }
    }
}

/// @function scr_pilot_simulate_ai_clash(_fac_a_code, _fac_b_code, _winner_is_a, _sector_name)
/// @description Living Galaxy: Pulls real roster pilots from two AI factions into off-screen clashes for XP, Ace promotions & Permadeath.
function scr_pilot_simulate_ai_clash(_fac_a_code, _fac_b_code, _winner_is_a, _sector_name) {
    if (!instance_exists(obj_NemesisManager)) return;
    var _nm = obj_NemesisManager;

    // Map faction_a/b/c/d -> faction_terran/colony/syndicate/zaibatsu
    var _map_fn = function(_fc) {
        if (_fc == "faction_a" || _fc == "terran"    || _fc == "faction_terran")    return "faction_terran";
        if (_fc == "faction_b" || _fc == "colony"    || _fc == "faction_colony")    return "faction_colony";
        if (_fc == "faction_c" || _fc == "syndicate" || _fc == "faction_syndicate") return "faction_syndicate";
        if (_fc == "faction_d" || _fc == "zaibatsu"  || _fc == "faction_zaibatsu")  return "faction_zaibatsu";
        return "independent";
    };
    var _lbl_fn = function(_fid) {
        if (_fid == "faction_terran")    return "Terran";
        if (_fid == "faction_colony")    return "Colony";
        if (_fid == "faction_syndicate") return "Syndicate";
        if (_fid == "faction_zaibatsu")  return "Zaibatsu";
        return "Independent";
    };

    var _fa = _map_fn(_fac_a_code);
    var _fb = _map_fn(_fac_b_code);
    var _win_f = _winner_is_a ? _fa : _fb;
    var _los_f = _winner_is_a ? _fb : _fa;

    var _win_pool = _nm.get_faction_pilots(_win_f, false);
    var _los_pool = _nm.get_faction_pilots(_los_f, false);

    // 1-2 Winning Pilots earn XP + 1 Kill
    var _w_cnt = min(2, array_length(_win_pool));
    for (var wi = 0; wi < _w_cnt; wi++) {
        var _wp = _win_pool[irandom(array_length(_win_pool) - 1)];
        scr_pilot_ensure_stats(_wp);
        if (_wp.status == "ACTIVE") {
            scr_pilot_award_xp(_wp, irandom_range(60, 105), 1, _lbl_fn(_win_f));
        }
    }

    // 1-2 Losing Pilots earn smaller XP; 18% chance a losing pilot is shot down (Merciful ICU or unlucky KIA!)
    if (array_length(_los_pool) > 0) {
        var _lp = _los_pool[irandom(array_length(_los_pool) - 1)];
        scr_pilot_ensure_stats(_lp);
        if (_lp.status == "ACTIVE") {
            scr_pilot_award_xp(_lp, irandom_range(25, 45), 0, _lbl_fn(_los_f));
            if (irandom_range(1, 100) <= 18) {
                var _sim_overkill = (irandom_range(1, 100) <= 38) ? 0.42 : 0.12;
                var _killer_ref = (array_length(_win_pool) > 0) ? _win_pool[0].id : _win_f;
                // Off-screen AI destruction: never captures into player's brig, only ICU or KIA
                if (_sim_overkill >= 0.30 || _lp.fatigue >= 60) {
                    var _surv = clamp(45 + floor((_lp.resolve - 50) * 0.6), 20, 80);
                    if (irandom_range(1, 100) > _surv) {
                        _lp.is_alive = false;
                        _lp.status = "KIA";
                        scr_nemesis_event_dispatch(_lp.id, _killer_ref, "combat_kill");
                        if (instance_exists(obj_GameManager)) {
                            array_push(obj_GameManager.last_turn_events, "[KIA] WAR CASUALTY: " + _lbl_fn(_los_f) + " " + _lp.rank + " " + _lp.name + " KIA at " + _sector_name + "!");
                        }
                    } else {
                        _lp.fatigue = min(100, _lp.fatigue + 35);
                    }
                } else {
                    _lp.fatigue = min(100, _lp.fatigue + 30);
                }
            }
        }
    }
}

/// @function scr_brig_calc_recruit_chance(_p)
/// @description Dragon Force Persuasion Calculator: Computes recruitment chance & refusal reason.
function scr_brig_calc_recruit_chance(_p) {
    scr_pilot_ensure_stats(_p);
    var _loy = variable_struct_get(_p, "brig_loyalty") ?? 65;
    var _turns = variable_struct_get(_p, "brig_turns_held") ?? 0;
    var _rel_cnt = variable_struct_get(_p, "times_released") ?? 0;
    var _av = variable_struct_get(_p, "allegiance_variance");
    var _is_purist = (is_struct(_av) && (variable_struct_get(_av, "ideological_loyalty") ?? "") == "diehard_purist");

    var _chance = 100 - _loy;
    var _has_ally_on_roster = false;
    var _faction_weak = false;

    // Bonus 1: Player employs kin, wingman, or close friend (+28%)
    if (instance_exists(obj_GameManager) && variable_struct_exists(obj_GameManager.facilities, "roster_pilots")) {
        var _rp = obj_GameManager.facilities.roster_pilots;
        var _kin = variable_struct_get(_p, "kinship");
        var _wm  = variable_struct_get(_p, "wingman_id") ?? "";
        var _fr  = variable_struct_get(_p, "friendships");
        var _fids = (is_struct(_fr) && is_array(variable_struct_get(_fr, "friend_ids"))) ? _fr.friend_ids : [];
        for (var i = 0; i < array_length(_rp); i++) {
            var _rid = variable_struct_get(_rp[i], "character_id") ?? (variable_struct_get(_rp[i], "id") ?? "");
            if (_rid == "") continue;
            if (_rid == _wm || array_get_index(_fids, _rid) != -1) { _has_ally_on_roster = true; break; }
            if (is_array(_kin)) {
                for (var k = 0; k < array_length(_kin); k++) {
                    if (_kin[k].target_id == _rid) { _has_ally_on_roster = true; break; }
                }
            }
            if (_has_ally_on_roster) break;
        }
    }
    if (_has_ally_on_roster) _chance += 28;

    // Bonus 2: Prisoner's home faction is losing the war (<20% territory control -> +18%)
    if (instance_exists(obj_FactionManager)) {
        var _tc = obj_FactionManager.territory_control;
        var _pf = variable_struct_get(_p, "current_faction_id") ?? (variable_struct_get(_p, "faction_id") ?? "independent");
        var _fpct = 25;
        if (_pf == "faction_terran") _fpct = _tc.terran_pct;
        else if (_pf == "faction_colony") _fpct = _tc.colony_pct;
        else if (_pf == "faction_syndicate") _fpct = _tc.syndicate_pct;
        else if (_pf == "faction_zaibatsu") _fpct = _tc.zaibatsu_pct;
        if (_fpct < 20) { _faction_weak = true; _chance += 18; }
    }

    // Bonus 3: Honorably released previously (+15% per release)
    _chance += _rel_cnt * 15;

    // Penalty: Diehard Purists refuse early unless softened by captivity or kin
    if (_is_purist && _turns < 3 && !_has_ally_on_roster && _rel_cnt == 0) {
        _chance = min(_chance, 10);
    }
    _chance = clamp(floor(_chance), 5, 95);

    var _reason = "Loyalty " + string(_loy) + "% - hold in Brig to soften resolve";
    if (_is_purist && _turns < 3 && !_has_ally_on_roster) {
        _reason = "Diehard loyalist! Hold 3+ turns, weaken their faction, or recruit kin";
    } else if (_loy >= 60 && !_faction_weak) {
        _reason = "Still loyal to faction (" + string(_loy) + "%). Hold longer or weaken faction";
    }
    return { chance: _chance, reason: _reason, has_ally: _has_ally_on_roster, faction_weak: _faction_weak };
}

/// @function scr_brig_process_turn()
/// @description Dragon Force Turn Tick: Wears down prisoner loyalty & rolls for Prison Break escapes!
function scr_brig_process_turn() {
    if (!instance_exists(obj_NemesisManager) || !instance_exists(obj_GameManager)) return;
    var _nm = obj_NemesisManager;
    var _gm = obj_GameManager;
    for (var i = array_length(_nm.prisoner_list) - 1; i >= 0; i--) {
        var _pr = _nm.prisoner_list[i];
        if (!is_struct(_pr)) continue;
        scr_pilot_ensure_stats(_pr);
        _pr.brig_turns_held = (variable_struct_get(_pr, "brig_turns_held") ?? 0) + 1;
        _pr.brig_loyalty = max(5, (variable_struct_get(_pr, "brig_loyalty") ?? 60) - irandom_range(6, 12));

        // Escape Roll (higher for high-Reflex / Ace pilots or long captivity)
        var _esc_chance = clamp(4 + floor((_pr.reflex - 60) * 0.25) + (_pr.is_ace ? 6 : 0) + (_pr.brig_turns_held >= 5 ? 5 : 0), 3, 26);
        if (irandom_range(1, 100) <= _esc_chance) {
            array_delete(_nm.prisoner_list, i, 1);
            _pr.is_imprisoned = false;
            var _esc_msg = "! PRISON BREAK: " + _pr.name + " [" + (variable_struct_get(_pr, "callsign") ?? "CAPTIVE") + "] escaped the Flagship Brig and returned to active duty!";
            scr_audio_play_sfx(snd_alarm_critical, 1.0, 0.02);
            array_push(_gm.last_turn_events, _esc_msg);
            if (instance_exists(obj_HQTerminal)) {
                obj_HQTerminal.show_toast(_esc_msg, make_color_rgb(255, 110, 70));
            }
        }
    }
}

/// @function scr_pilot_auto_assign_squad()
/// @description Auto-seats the highest-rated healthy PMC pilots into the 4 Sortie Squad mechs.
function scr_pilot_auto_assign_squad() {
    if (!instance_exists(obj_GameManager)) return 0;
    var _gm = obj_GameManager;
    if (!variable_struct_exists(_gm.inventory, "deployable_mechs") || !variable_struct_exists(_gm.facilities, "roster_pilots")) return 0;

    var _mechs = _gm.inventory.deployable_mechs;
    var _pilots = _gm.facilities.roster_pilots;

    // Collect healthy pilots sorted by (rank_idx * 40 + gunnery + reflex) descending
    var _avail = [];
    for (var p = 0; p < array_length(_pilots); p++) {
        var _pl = _pilots[p];
        if (!is_struct(_pl)) continue;
        scr_pilot_ensure_stats(_pl);
        if (_pl.is_alive && _pl.status == "ACTIVE") {
            array_push(_avail, { pilot: _pl, score: _pl.rank_idx * 40 + _pl.gunnery + _pl.reflex });
        }
    }
    // Simple insertion sort descending
    for (var a = 1; a < array_length(_avail); a++) {
        var _key = _avail[a];
        var _b = a - 1;
        while (_b >= 0 && _avail[_b].score < _key.score) {
            _avail[_b + 1] = _avail[_b];
            _b--;
        }
        _avail[_b + 1] = _key;
    }

    // Clear previous assignments ONLY on sortie mechs that do NOT have a 2+ sortie bond or Ace Custom lock
    var _sidx = (variable_instance_exists(_gm, "selected_sortie_indices") && is_array(_gm.selected_sortie_indices)) ? _gm.selected_sortie_indices : [0, 1, 2, 3];
    var _locked_slots = [];
    var _locked_pilot_ids = [];
    for (var s = 0; s < min(4, array_length(_sidx)); s++) {
        var _mi = _sidx[s];
        if (_mi < 0 || _mi >= array_length(_mechs)) continue;
        var _cur_m = _mechs[_mi];
        var _cur_pid = variable_struct_get(_cur_m, "assigned_pilot_id") ?? "";
        var _cur_pnm = variable_struct_get(_cur_m, "assigned_pilot") ?? "";
        var _keep_bond = false;
        for (var ai = 0; ai < array_length(_avail); ai++) {
            var _ap = _avail[ai].pilot;
            var _ap_id = variable_struct_get(_ap, "character_id") ?? (variable_struct_get(_ap, "id") ?? "");
            if ((_cur_pid != "" && _ap_id == _cur_pid) || (_cur_pnm != "" && _ap.name == _cur_pnm)) {
                var _b_cnt = scr_pilot_get_mech_bond(_ap, _cur_m.id);
                if (_b_cnt >= 2 || (variable_struct_get(_cur_m, "is_custom_ace") ?? false)) {
                    _keep_bond = true;
                    array_push(_locked_slots, _mi);
                    array_push(_locked_pilot_ids, _ap_id);
                    break;
                }
            }
        }
    }

    var _assigned_cnt = array_length(_locked_slots);
    var _avail_idx = 0;
    for (var s = 0; s < min(4, array_length(_sidx)); s++) {
        var _mi = _sidx[s];
        if (_mi < 0 || _mi >= array_length(_mechs)) continue;
        if (array_get_index(_locked_slots, _mi) != -1) continue;

        while (_avail_idx < array_length(_avail)) {
            var _cand_p = _avail[_avail_idx].pilot;
            _avail_idx++;
            var _cand_id = variable_struct_get(_cand_p, "character_id") ?? (variable_struct_get(_cand_p, "id") ?? "");
            if (array_get_index(_locked_pilot_ids, _cand_id) != -1) continue;

            for (var om = 0; om < array_length(_mechs); om++) {
                if ((variable_struct_get(_mechs[om], "assigned_pilot") ?? "") == _cand_p.name) {
                    _mechs[om].assigned_pilot = "Unassigned";
                    _mechs[om].assigned_pilot_id = "";
                }
            }
            _mechs[_mi].assigned_pilot = _cand_p.name;
            _mechs[_mi].assigned_pilot_id = _cand_id;
            array_push(_locked_pilot_ids, _cand_id);
            _assigned_cnt++;
            break;
        }
    }
    return _assigned_cnt;
}

// =============================================================================
// PASS B: 5 NAMED FACTION RIVALS, GRUDGE ESCALATION & FACTION LOYALTY HELPERS
// =============================================================================

/// @function scr_normalize_faction_key(_fac_raw)
/// @description Normalizes faction IDs/aliases to canonical Pass B faction keys.
function scr_normalize_faction_key(_fac_raw) {
    var _f = string_lower(string(_fac_raw));
    if (_f == "faction_a" || string_pos("terran", _f) > 0) return "faction_terran";
    if (_f == "faction_b" || string_pos("colony", _f) > 0 || string_pos("outer", _f) > 0) return "faction_colony";
    if (_f == "faction_c" || string_pos("syndicate", _f) > 0) return "faction_syndicate";
    if (_f == "faction_d" || string_pos("zaibatsu", _f) > 0 || string_pos("kuroda", _f) > 0) return "faction_zaibatsu";
    if (_f == "faction_e" || string_pos("mars", _f) > 0 || string_pos("martian", _f) > 0 || string_pos("sidereal", _f) > 0) return "faction_mars";
    return _f;
}

/// @function scr_faction_display_label(_fac_key)
/// @description Returns a compact uppercase faction tag for UI badges and barks.
function scr_faction_display_label(_fac_key) {
    var _fk = scr_normalize_faction_key(_fac_key);
    if (_fk == "faction_terran")    return "TERRAN";
    if (_fk == "faction_colony")    return "COLONY";
    if (_fk == "faction_syndicate") return "SYNDICATE";
    if (_fk == "faction_zaibatsu")  return "ZAIBATSU";
    if (_fk == "faction_mars")      return "MARS";
    return "INDEP";
}

/// @function scr_nemesis_init_named_rivals()
/// @description Initializes the 5 Signature Named Faction Rivals (1 per major faction) and registers them in characters_map.
function scr_nemesis_init_named_rivals() {
    if (!instance_exists(obj_NemesisManager)) return false;
    var _mgr = obj_NemesisManager;
    if (!variable_instance_exists(_mgr, "named_rivals") || !is_array(_mgr.named_rivals)) {
        _mgr.named_rivals = [];
    }
    if (array_length(_mgr.named_rivals) >= 5) return true;

    _mgr.named_rivals = [
        {
            rival_id: "rival_terran_thorne",
            pilot_id: "char_terran_briggs",
            name: "Maj. Viktor Thorne",
            callsign: "BASTION",
            title: "Terran Ironclad Vanguard",
            faction_id: "faction_terran",
            faction_alias: "faction_a",
            portrait_sprite: "spr_portrait_briggs",
            signature_chassis_tiers: ["GHA-07 Ironclad", "TCX-09 Bastion", "TCX-11 Behemoth Mk.IV", "TCX-14 Sovereign Aegis", "TCX-X01 Terran Rex"],
            era_tier: 0,
            scarred_count: 0,
            grudge: 35,
            status: "ACTIVE",
            vendetta_pilot_id: "",
            vendetta_pilot_name: "",
            duel_barks: [
                "Unlicensed iron doesn't belong in Coalition airspace, {TARGET}!",
                "You scratched my armor last time, {TARGET}. My new frame won't yield an inch!",
                "Formation integrity absolute! Lock onto {TARGET} and crush their core!"
            ],
            retreat_bark: "Hull critical-falling back to orbital carrier! Next sortie I bring a heavier chassis, {TARGET}!",
            post_battle_quip: "Thorne's Terran vanguard retreated under heavy fire-his telemetry shows an upgraded frame queued."
        },
        {
            rival_id: "rival_colony_cassian",
            pilot_id: "char_colony_cassian",
            name: "Cmdr. Cassian Vane",
            callsign: "SILVER FALCON",
            title: "Colonial Aerospace Ace",
            faction_id: "faction_colony",
            faction_alias: "faction_b",
            portrait_sprite: "spr_portrait_cassian",
            signature_chassis_tiers: ["OCM-09 Skyranger", "OCX-02 Silver Falcon", "OCX-04 Chronos Sovereign", "OCX-07 Astral Lancier", "OCX-X09 Eclipse Valkyrie"],
            era_tier: 0,
            scarred_count: 0,
            grudge: 35,
            status: "ACTIVE",
            vendetta_pilot_id: "",
            vendetta_pilot_name: "",
            duel_barks: [
                "Show me if mercenary steel can match Colonial wings, {TARGET}!",
                "I remember your thruster signature, {TARGET}. Let's dance at Mach 2!",
                "No mercy for corporate dogs-{TARGET}, you're in my crosshairs!"
            ],
            retreat_bark: "Verniers overheating! Enjoy the crater, {TARGET}-the Silver Falcon will return!",
            post_battle_quip: "Cassian broke orbit at emergency burn-expect higher-spec Colonial thrusters next encounter."
        },
        {
            rival_id: "rival_syndicate_jackal",
            pilot_id: "pilot_syndicate_jackal",
            name: "Jax 'Jackal' Vance",
            callsign: "JACKAL",
            title: "Syndicate Reaver Warlord",
            faction_id: "faction_syndicate",
            faction_alias: "faction_c",
            portrait_sprite: "spr_portrait_jackal",
            signature_chassis_tiers: ["SCR-12 Scrapper", "RS-R09 Iron Reaver", "RS-X12 Jackal Custom", "RS-X18 Hellhound", "RS-X99 Apex Ravager"],
            era_tier: 0,
            scarred_count: 0,
            grudge: 40,
            status: "ACTIVE",
            vendetta_pilot_id: "",
            vendetta_pilot_name: "",
            duel_barks: [
                "Haha! Fresh salvage-and {TARGET} is riding right into my jaws!",
                "You owe me a cockpit, {TARGET}! Time to collect with interest!",
                "Tear 'em apart! Nobody out-hunts the Jackal, {TARGET}!"
            ],
            retreat_bark: "Tch-lucky shot, {TARGET}! I'm blowing smoke, not tapping out!",
            post_battle_quip: "Jackal limped into the asteroid belt-Syndicate chop-shops are already welding new plates onto his rig."
        },
        {
            rival_id: "rival_zaibatsu_null07",
            pilot_id: "pilot_zaibatsu_null07",
            name: "Ren 'Null-07' Kuroda",
            callsign: "NEURAL-ZERO",
            title: "Zaibatsu Cyber-Phantom",
            faction_id: "faction_zaibatsu",
            faction_alias: "faction_d",
            portrait_sprite: "spr_portrait_null07",
            signature_chassis_tiers: ["ZM-11 Ronin", "ZX-22 Neural-Zero", "HATS-03 Raiden Storm", "ZX-30 Ghost Shogun", "ZX-99 Shinigami"],
            era_tier: 0,
            scarred_count: 0,
            grudge: 35,
            status: "ACTIVE",
            vendetta_pilot_id: "",
            vendetta_pilot_name: "",
            duel_barks: [
                "Target {TARGET} acquired. Neural sync 99.4%. Terminating anomaly.",
                "Prior combat data integrated, {TARGET}. Your evasion vectors are solved.",
                "Kuroda black-ops directive: erase {TARGET} from the tactical grid."
            ],
            retreat_bark: "Synaptic feedback spiking... executing emergency extraction. Data logged on {TARGET}.",
            post_battle_quip: "Null-07 vanished behind ECM chaff-Kuroda R&D will compile every frame of our telemetry."
        },
        {
            rival_id: "rival_mars_soren",
            pilot_id: "pilot_mars_soren",
            name: "Prelate Soren Vance",
            callsign: "RED LANCE",
            title: "Martian Orbital Duelist",
            faction_id: "faction_mars",
            faction_alias: "faction_e",
            portrait_sprite: "spr_portrait_sorren",
            signature_chassis_tiers: ["MS-04 Martian Seeker", "MS-07 Red Lance", "MS-12 Ares Phalanx", "MS-19 Olympus Prime", "MS-X00 Crimson Seraph"],
            era_tier: 0,
            scarred_count: 0,
            grudge: 35,
            status: "ACTIVE",
            vendetta_pilot_id: "",
            vendetta_pilot_name: "",
            duel_barks: [
                "By Martian iron, {TARGET}-draw your blade and prove your worth!",
                "This scar on my visor belongs to {TARGET}. Tonight I settle the ledger!",
                "Red Lance descending! Stand fast, {TARGET}, and face orbital judgment!"
            ],
            retreat_bark: "A worthy strike, {TARGET}... Mars remembers every debt. We will cross lances again!",
            post_battle_quip: "Soren's Martian lance unit disengaged skyward-his blood-red chassis will return stronger."
        }
    ];

    // Ensure every Named Rival has a backing entry in characters_map for portrait/Brig/Nemesis lookups
    for (var i = 0; i < array_length(_mgr.named_rivals); i++) {
        var _rv = _mgr.named_rivals[i];
        if (!variable_struct_exists(_mgr.characters_map, _rv.pilot_id)) {
            var _new_char = {
                id: _rv.pilot_id,
                name: _rv.name,
                callsign: _rv.callsign,
                faction_id: _rv.faction_id,
                current_faction_id: _rv.faction_id,
                preferred_chassis: _rv.signature_chassis_tiers[0],
                role: _rv.title,
                is_recruitable: true,
                is_alive: true,
                is_imprisoned: false,
                morale: 90,
                grudge: _rv.grudge,
                tier: 3,
                rank_idx: 4,
                rank: "ACE",
                is_ace: true,
                gunnery: 86,
                reflex: 84,
                resolve: 85
            };
            scr_pilot_ensure_stats(_new_char);
            variable_struct_set(_mgr.characters_map, _rv.pilot_id, _new_char);
            array_push(_mgr.character_id_list, _rv.pilot_id);
        }
    }
    return true;
}

/// @function scr_nemesis_find_named_rival(_id_or_pilot_id)
function scr_nemesis_find_named_rival(_id_or_pilot_id) {
    if (!instance_exists(obj_NemesisManager)) return undefined;
    var _mgr = obj_NemesisManager;
    if (!variable_instance_exists(_mgr, "named_rivals") || !is_array(_mgr.named_rivals)) return undefined;
    for (var i = 0; i < array_length(_mgr.named_rivals); i++) {
        var _rv = _mgr.named_rivals[i];
        if (_rv.rival_id == _id_or_pilot_id || _rv.pilot_id == _id_or_pilot_id) return _rv;
    }
    return undefined;
}

/// @function scr_nemesis_get_named_rival_for_faction(_fac_raw)
function scr_nemesis_get_named_rival_for_faction(_fac_raw) {
    if (!instance_exists(obj_NemesisManager)) return undefined;
    var _mgr = obj_NemesisManager;
    if (!variable_instance_exists(_mgr, "named_rivals") || !is_array(_mgr.named_rivals)) {
        scr_nemesis_init_named_rivals();
    }
    var _fk = scr_normalize_faction_key(_fac_raw);
    for (var i = 0; i < array_length(_mgr.named_rivals); i++) {
        var _rv = _mgr.named_rivals[i];
        if (_rv.faction_id == _fk && (_rv.status == "ACTIVE" || _rv.status == "SCARRED_RETREAT")) {
            return _rv;
        }
    }
    return undefined;
}

/// @function scr_nemesis_format_rival_bark(_template, _target_name)
function scr_nemesis_format_rival_bark(_template, _target_name) {
    var _t = (_target_name != "") ? _target_name : "Vanguard";
    return string_replace_all(_template, "{TARGET}", _t);
}

/// @function scr_nemesis_record_rival_clash(_rival_id, _pmc_pilot_id, _pmc_pilot_name, _outcome)
/// @description Updates personal vendetta, scarred retreat count, and Era chassis escalation for a Named Rival.
function scr_nemesis_record_rival_clash(_rival_id, _pmc_pilot_id, _pmc_pilot_name, _outcome) {
    var _rv = scr_nemesis_find_named_rival(_rival_id);
    if (is_undefined(_rv)) return undefined;

    if (_pmc_pilot_id != "" && (_rv.vendetta_pilot_id == "" || _outcome == "DEFEATED")) {
        _rv.vendetta_pilot_id = _pmc_pilot_id;
        _rv.vendetta_pilot_name = (_pmc_pilot_name != "") ? _pmc_pilot_name : _pmc_pilot_id;
    }

    if (_outcome == "DEFEATED") {
        _rv.scarred_count += 1;
        _rv.era_tier = clamp(_rv.era_tier + 1, 0, 4);
        _rv.grudge = min(100, _rv.grudge + 25);
        // After 2 scarred retreats, the 3rd defeat forces ejection & capture into the Brig!
        if (_rv.scarred_count >= 3) {
            _rv.status = "IMPRISONED";
            if (instance_exists(obj_NemesisManager)) {
                obj_NemesisManager.add_prisoner(_rv.pilot_id, _rv.name, _rv.faction_id);
            }
        } else {
            _rv.status = "SCARRED_RETREAT";
        }
        // Sync preferred chassis & grudge onto characters_map entry
        if (instance_exists(obj_NemesisManager)) {
            var _ch = obj_NemesisManager.get_character(_rv.pilot_id);
            if (!is_undefined(_ch)) {
                _ch.grudge = _rv.grudge;
                _ch.preferred_chassis = _rv.signature_chassis_tiers[_rv.era_tier];
            }
        }
    } else if (_outcome == "CLASHED") {
        _rv.grudge = min(100, _rv.grudge + 10);
    }
    return _rv;
}

/// @function scr_pilot_get_mech_bond(_p, _mech_id)
/// @description Returns the sortie bond count between a pilot and a specific mech ID.
function scr_pilot_get_mech_bond(_p, _mech_id) {
    if (!is_struct(_p) || _mech_id == "") return 0;
    if (!variable_struct_exists(_p, "mech_bonds") || !is_struct(_p.mech_bonds)) return 0;
    if (variable_struct_exists(_p.mech_bonds, _mech_id)) {
        return variable_struct_get(_p.mech_bonds, _mech_id);
    }
    return 0;
}

/// @function scr_pilot_get_bond_rank(_bond_count)
/// @description Converts sortie bond count into Bond Rank (0..3). Rank 2+ (3+ sorties) unlocks Ace Custom & waives Home-Faction protest.
function scr_pilot_get_bond_rank(_bond_count) {
    if (_bond_count >= 6) return 3;
    if (_bond_count >= 3) return 2;
    if (_bond_count >= 1) return 1;
    return 0;
}

/// @function scr_pilot_record_mech_bond(_p, _mech_struct)
/// @description Increments sortie bond count for pilot+mech and mints an Ace Custom Suit at 3+ sorties.
function scr_pilot_record_mech_bond(_p, _mech_struct) {
    var _res = { newly_minted: false, bond_count: 0, custom_title: "" };
    if (!is_struct(_p) || !is_struct(_mech_struct)) return _res;
    scr_pilot_ensure_stats(_p);

    var _mid = variable_struct_get(_mech_struct, "id") ?? "";
    if (_mid == "") return _res;

    var _cur = scr_pilot_get_mech_bond(_p, _mid) + 1;
    variable_struct_set(_p.mech_bonds, _mid, _cur);
    _res.bond_count = _cur;

    if (_cur >= 3) {
        var _was_custom = variable_struct_get(_mech_struct, "is_custom_ace") ?? false;
        _mech_struct.is_custom_ace = true;
        _mech_struct.ace_custom_pilot_id = variable_struct_get(_p, "character_id") ?? (variable_struct_get(_p, "id") ?? _p.name);
        _mech_struct.ace_custom_pilot_name = _p.name;
        if (!_was_custom) {
            var _cs_up = string_upper(string(variable_struct_get(_p, "callsign") ?? "ACE"));
            var _auto_name = _cs_up + " CUSTOM";
            if (string_pos("CUSTOM", string_upper(string(_mech_struct.name))) == 0) {
                _mech_struct.custom_title = _auto_name;
                _mech_struct.name = _auto_name;
                _mech_struct.callsign = _auto_name;
            }
            _res.newly_minted = true;
            _res.custom_title = _mech_struct.name;
        }
    }
    return _res;
}

/// @function scr_pilot_get_shared_sorties(_p1, _p2)
/// @description Returns integer shared sortie count between two pilot structs (0 if missing or invalid).
function scr_pilot_get_shared_sorties(_p1, _p2) {
    if (!is_struct(_p1) || !is_struct(_p2)) return 0;
    var _id1 = scr_pilot_get_uid(_p1);
    var _id2 = scr_pilot_get_uid(_p2);
    if (_id1 == "" || _id2 == "" || _id1 == _id2) return 0;

    var _cnt1 = 0;
    if (variable_struct_exists(_p1, "shared_sorties") && is_struct(_p1.shared_sorties) && variable_struct_exists(_p1.shared_sorties, _id2)) {
        _cnt1 = variable_struct_get(_p1.shared_sorties, _id2) ?? 0;
    }
    var _cnt2 = 0;
    if (variable_struct_exists(_p2, "shared_sorties") && is_struct(_p2.shared_sorties) && variable_struct_exists(_p2.shared_sorties, _id1)) {
        _cnt2 = variable_struct_get(_p2.shared_sorties, _id1) ?? 0;
    }
    return max(_cnt1, _cnt2);
}

/// @function scr_pilot_are_wingman_duo(_p1, _p2)
/// @description Returns true iff _p1 and _p2 are mutually linked as an explicit Wingman Duo.
function scr_pilot_are_wingman_duo(_p1, _p2) {
    if (!is_struct(_p1) || !is_struct(_p2)) return false;
    var _uid1 = scr_pilot_get_uid(_p1);
    var _uid2 = scr_pilot_get_uid(_p2);
    if (_uid1 == "" || _uid2 == "" || _uid1 == _uid2) return false;
    var _w1 = string(variable_struct_get(_p1, "wingman_id") ?? "");
    var _w2 = string(variable_struct_get(_p2, "wingman_id") ?? "");
    return (_w1 == _uid2 && _w2 == _uid1);
}

/// @function scr_pilot_unpair_wingman_duo(_gm, _pilot_id)
/// @description Clears bidirectional wingman_id links for _pilot_id and any linked partner across roster and NemesisManager.
function scr_pilot_unpair_wingman_duo(_gm, _pilot_id) {
    var _pid = string(_pilot_id ?? "");
    if (_pid == "") return false;
    var _cleared_ids = [];
    var _partner_id = "";
    var _roster = undefined;
    if (is_struct(_gm) && variable_struct_exists(_gm, "facilities") && is_struct(_gm.facilities) && variable_struct_exists(_gm.facilities, "roster_pilots")) {
        _roster = _gm.facilities.roster_pilots;
    } else if (!is_struct(_gm) && instance_exists(_gm) && variable_instance_exists(_gm, "facilities") && is_struct(_gm.facilities) && variable_struct_exists(_gm.facilities, "roster_pilots")) {
        _roster = _gm.facilities.roster_pilots;
    }

    if (is_array(_roster)) {
        for (var _ri = 0; _ri < array_length(_roster); _ri++) {
            var _rp = _roster[_ri];
            if (!is_struct(_rp)) continue;
            var _ruid = scr_pilot_get_uid(_rp);
            var _rraw_id = string(variable_struct_get(_rp, "id") ?? "");
            var _rwm = string(variable_struct_get(_rp, "wingman_id") ?? "");
            if (_ruid == _pid || _rraw_id == _pid) {
                if (_rwm != "") _partner_id = _rwm;
                _rp.wingman_id = "";
                if (_ruid != "") array_push(_cleared_ids, _ruid);
            } else if (_rwm == _pid) {
                _rp.wingman_id = "";
                if (_ruid != "") array_push(_cleared_ids, _ruid);
            }
        }
        if (_partner_id != "") {
            for (var _rj = 0; _rj < array_length(_roster); _rj++) {
                var _rp2 = _roster[_rj];
                if (!is_struct(_rp2)) continue;
                var _ruid2 = scr_pilot_get_uid(_rp2);
                var _rraw2 = string(variable_struct_get(_rp2, "id") ?? "");
                if (_ruid2 == _partner_id || _rraw2 == _partner_id) {
                    _rp2.wingman_id = "";
                    if (_ruid2 != "") array_push(_cleared_ids, _ruid2);
                }
            }
        }
    }

    if (instance_exists(obj_NemesisManager)) {
        var _nc = obj_NemesisManager.get_character(_pid);
        if (is_struct(_nc)) {
            if (_partner_id == "" && (variable_struct_get(_nc, "wingman_id") ?? "") != "") _partner_id = string(_nc.wingman_id);
            _nc.wingman_id = "";
        }
        if (_partner_id != "") {
            var _npc = obj_NemesisManager.get_character(_partner_id);
            if (is_struct(_npc)) _npc.wingman_id = "";
        }
        for (var _ci = 0; _ci < array_length(_cleared_ids); _ci++) {
            var _ncc = obj_NemesisManager.get_character(_cleared_ids[_ci]);
            if (is_struct(_ncc)) _ncc.wingman_id = "";
        }
    }
    return (array_length(_cleared_ids) > 0 || _partner_id != "");
}

/// @function scr_pilot_pair_wingman_duo(_gm, _id_a, _id_b)
/// @description Pairs two living roster pilots into a mutual Wingman Duo (2x bond growth).
function scr_pilot_pair_wingman_duo(_gm, _id_a, _id_b) {
    var _ua = string(_id_a ?? "");
    var _ub = string(_id_b ?? "");
    if (_ua == "" || _ub == "" || _ua == _ub) {
        return { ok: false, msg: "Select two distinct pilots to pair." };
    }
    var _roster = undefined;
    if (is_struct(_gm) && variable_struct_exists(_gm, "facilities") && is_struct(_gm.facilities) && variable_struct_exists(_gm.facilities, "roster_pilots")) {
        _roster = _gm.facilities.roster_pilots;
    } else if (!is_struct(_gm) && instance_exists(_gm) && variable_instance_exists(_gm, "facilities") && is_struct(_gm.facilities) && variable_struct_exists(_gm.facilities, "roster_pilots")) {
        _roster = _gm.facilities.roster_pilots;
    }
    if (!is_array(_roster)) return { ok: false, msg: "Pilot roster unavailable." };

    var _pa = undefined;
    var _pb = undefined;
    for (var _ri = 0; _ri < array_length(_roster); _ri++) {
        var _rp = _roster[_ri];
        if (!is_struct(_rp)) continue;
        var _ruid = scr_pilot_get_uid(_rp);
        if (_ruid == _ua) _pa = _rp;
        else if (_ruid == _ub) _pb = _rp;
    }
    if (!is_struct(_pa) || !is_struct(_pb)) {
        return { ok: false, msg: "Both pilots must be on the active PMC roster." };
    }
    scr_pilot_ensure_stats(_pa);
    scr_pilot_ensure_stats(_pb);
    if (!_pa.is_alive || _pa.status == "KIA" || !_pb.is_alive || _pb.status == "KIA") {
        return { ok: false, msg: "Cannot pair KIA pilots." };
    }

    scr_pilot_unpair_wingman_duo(_gm, _ua);
    scr_pilot_unpair_wingman_duo(_gm, _ub);

    _pa.wingman_id = _ub;
    _pb.wingman_id = _ua;

    if (instance_exists(obj_NemesisManager)) {
        var _nca = obj_NemesisManager.get_character(_ua);
        if (is_struct(_nca)) { scr_pilot_ensure_stats(_nca); _nca.wingman_id = _ub; }
        var _ncb = obj_NemesisManager.get_character(_ub);
        if (is_struct(_ncb)) { scr_pilot_ensure_stats(_ncb); _ncb.wingman_id = _ua; }
    }

    var _csa = string(variable_struct_get(_pa, "callsign") ?? "PILOT");
    var _csb = string(variable_struct_get(_pb, "callsign") ?? "PILOT");
    var _msg = "WINGMAN DUO PAIRED: " + _csa + " & " + _csb + " (2x Bond Growth)!";
    if (is_struct(_gm) && variable_struct_exists(_gm, "last_turn_events") && is_array(_gm.last_turn_events)) {
        array_push(_gm.last_turn_events, "* " + _msg);
    } else if (!is_struct(_gm) && instance_exists(_gm) && variable_instance_exists(_gm, "last_turn_events") && is_array(_gm.last_turn_events)) {
        array_push(_gm.last_turn_events, "* " + _msg);
    }
    return { ok: true, msg: _msg };
}

/// @function scr_pilot_reconcile_wingmen(_roster)
/// @description Normalizes wingman_id links to canonical UIDs and clears broken, self, dead, or one-way links.
function scr_pilot_reconcile_wingmen(_roster) {
    if (!is_array(_roster)) return 0;
    var _cleaned = 0;
    var _by_uid = {};
    var _n = array_length(_roster);
    for (var _i = 0; _i < _n; _i++) {
        var _p = _roster[_i];
        if (!is_struct(_p)) continue;
        scr_pilot_ensure_stats(_p);
        var _uid = scr_pilot_get_uid(_p);
        if (_uid != "" && _p.is_alive && _p.status != "KIA") {
            variable_struct_set(_by_uid, _uid, _p);
        }
    }

    for (var _j = 0; _j < _n; _j++) {
        var _pj = _roster[_j];
        if (!is_struct(_pj)) continue;
        var _uidj = scr_pilot_get_uid(_pj);
        var _widj = string(variable_struct_get(_pj, "wingman_id") ?? "");
        if (_widj == "") continue;
        if (!_pj.is_alive || _pj.status == "KIA" || _uidj == "" || _widj == _uidj) {
            _pj.wingman_id = "";
            _cleaned++;
            continue;
        }
        var _partner = variable_struct_exists(_by_uid, _widj) ? variable_struct_get(_by_uid, _widj) : undefined;
        if (!is_struct(_partner)) {
            // Fallback lookup if wingman_id used legacy .id
            for (var _k = 0; _k < _n; _k++) {
                var _pk = _roster[_k];
                if (is_struct(_pk) && _pk.is_alive && _pk.status != "KIA" && string(variable_struct_get(_pk, "id") ?? "") == _widj) {
                    _partner = _pk;
                    var _puid = scr_pilot_get_uid(_partner);
                    if (_puid != "" && _puid != _uidj) {
                        _pj.wingman_id = _puid;
                        _widj = _puid;
                    }
                    break;
                }
            }
        }
        if (!is_struct(_partner) || !_partner.is_alive || _partner.status == "KIA") {
            _pj.wingman_id = "";
            _cleaned++;
            continue;
        }
        var _pw = string(variable_struct_get(_partner, "wingman_id") ?? "");
        var _pj_raw_id = string(variable_struct_get(_pj, "id") ?? "");
        if (_pw != _uidj && (_pj_raw_id == "" || _pw != _pj_raw_id)) {
            _pj.wingman_id = "";
            _cleaned++;
        } else if (_pw != _uidj && _pj_raw_id != "" && _pw == _pj_raw_id) {
            _partner.wingman_id = _uidj;
        }
    }
    return _cleaned;
}

/// @function scr_pilot_record_shared_sorties(_deployed_pilots_array)
/// @description Increments shared_sorties symmetrically between surviving deployed pilots (+2 for Wingman Duo, +1 unpaired).
function scr_pilot_record_shared_sorties(_deployed_pilots_array) {
    if (!is_array(_deployed_pilots_array)) return 0;
    var _surviving = [];
    for (var _si = 0; _si < array_length(_deployed_pilots_array); _si++) {
        var _sp = _deployed_pilots_array[_si];
        if (!is_struct(_sp)) continue;
        scr_pilot_ensure_stats(_sp);
        if ((variable_struct_get(_sp, "is_alive") ?? true) && (variable_struct_get(_sp, "status") ?? "ACTIVE") != "KIA") {
            array_push(_surviving, _sp);
        }
    }

    var _pairs = 0;
    var _n = array_length(_surviving);
    for (var _ia = 0; _ia < _n; _ia++) {
        var _pa = _surviving[_ia];
        var _ida = scr_pilot_get_uid(_pa);
        if (_ida == "") continue;
        for (var _ib = _ia + 1; _ib < _n; _ib++) {
            var _pb = _surviving[_ib];
            var _idb = scr_pilot_get_uid(_pb);
            if (_idb == "" || _ida == _idb) continue;

            var _inc = scr_pilot_are_wingman_duo(_pa, _pb) ? 2 : 1;
            var _next_cnt = scr_pilot_get_shared_sorties(_pa, _pb) + _inc;
            if (!variable_struct_exists(_pa, "shared_sorties") || !is_struct(_pa.shared_sorties)) _pa.shared_sorties = {};
            if (!variable_struct_exists(_pb, "shared_sorties") || !is_struct(_pb.shared_sorties)) _pb.shared_sorties = {};
            variable_struct_set(_pa.shared_sorties, _idb, _next_cnt);
            variable_struct_set(_pb.shared_sorties, _ida, _next_cnt);

            if (instance_exists(obj_NemesisManager)) {
                var _nca = obj_NemesisManager.get_character(_ida);
                if (is_struct(_nca) && _nca != _pa) {
                    if (!variable_struct_exists(_nca, "shared_sorties") || !is_struct(_nca.shared_sorties)) _nca.shared_sorties = {};
                    variable_struct_set(_nca.shared_sorties, _idb, _next_cnt);
                }
                var _ncb = obj_NemesisManager.get_character(_idb);
                if (is_struct(_ncb) && _ncb != _pb) {
                    if (!variable_struct_exists(_ncb, "shared_sorties") || !is_struct(_ncb.shared_sorties)) _ncb.shared_sorties = {};
                    variable_struct_set(_ncb.shared_sorties, _ida, _next_cnt);
                }
            }
            _pairs++;
        }
    }
    return _pairs;
}

/// @function scr_pilot_record_wingman_bond_action(_p1, _p2, _action_type)
/// @description Records in-combat Twin Attack or Support Defense bond progress (+2 Wingman Duo, +1 unpaired).
function scr_pilot_record_wingman_bond_action(_p1, _p2, _action_type) {
    if (!is_struct(_p1) || !is_struct(_p2)) return 0;
    scr_pilot_ensure_stats(_p1);
    scr_pilot_ensure_stats(_p2);
    var _id1 = scr_pilot_get_uid(_p1);
    var _id2 = scr_pilot_get_uid(_p2);
    if (_id1 == "" || _id2 == "" || _id1 == _id2) return 0;

    var _field = "";
    if (_action_type == "TWIN_ATTACK") _field = "twin_bonds";
    else if (_action_type == "SUPPORT_DEFENSE") _field = "support_def_bonds";
    else return 0;

    var _gain = scr_pilot_are_wingman_duo(_p1, _p2) ? 2 : 1;
    var _m1 = variable_struct_get(_p1, _field);
    var _m2 = variable_struct_get(_p2, _field);
    if (!is_struct(_m1)) { _m1 = {}; variable_struct_set(_p1, _field, _m1); }
    if (!is_struct(_m2)) { _m2 = {}; variable_struct_set(_p2, _field, _m2); }

    var _v1 = variable_struct_exists(_m1, _id2) ? (variable_struct_get(_m1, _id2) ?? 0) : 0;
    var _v2 = variable_struct_exists(_m2, _id1) ? (variable_struct_get(_m2, _id1) ?? 0) : 0;
    var _next_v = max(_v1, _v2) + _gain;
    variable_struct_set(_m1, _id2, _next_v);
    variable_struct_set(_m2, _id1, _next_v);

    if (instance_exists(obj_NemesisManager)) {
        var _nc1 = obj_NemesisManager.get_character(_id1);
        if (is_struct(_nc1) && _nc1 != _p1) {
            scr_pilot_ensure_stats(_nc1);
            var _nm1 = variable_struct_get(_nc1, _field);
            if (!is_struct(_nm1)) { _nm1 = {}; variable_struct_set(_nc1, _field, _nm1); }
            variable_struct_set(_nm1, _id2, _next_v);
        }
        var _nc2 = obj_NemesisManager.get_character(_id2);
        if (is_struct(_nc2) && _nc2 != _p2) {
            scr_pilot_ensure_stats(_nc2);
            var _nm2 = variable_struct_get(_nc2, _field);
            if (!is_struct(_nm2)) { _nm2 = {}; variable_struct_set(_nc2, _field, _nm2); }
            variable_struct_set(_nm2, _id1, _next_v);
        }
    }
    return _next_v;
}

/// @function scr_pilot_get_wingman_bond_tier(_p1, _p2)
/// @description Computes Wingman Bond Tier (0..3) and synergy multipliers from shared_sorties + twin_bonds + support_def_bonds.
function scr_pilot_get_wingman_bond_tier(_p1, _p2) {
    var _res = {
        tier: 0,
        score: 0,
        shared_sorties: 0,
        twin_bonds: 0,
        support_def_bonds: 0,
        twin_dmg_pct: 0.0,
        twin_hit_pct: 0,
        guard_dmg_red_pct: 0.0
    };
    if (!is_struct(_p1) || !is_struct(_p2)) return _res;
    var _id1 = scr_pilot_get_uid(_p1);
    var _id2 = scr_pilot_get_uid(_p2);
    if (_id1 == "" || _id2 == "" || _id1 == _id2) return _res;

    var _shared = scr_pilot_get_shared_sorties(_p1, _p2);
    var _tb1 = (variable_struct_exists(_p1, "twin_bonds") && is_struct(_p1.twin_bonds) && variable_struct_exists(_p1.twin_bonds, _id2)) ? (variable_struct_get(_p1.twin_bonds, _id2) ?? 0) : 0;
    var _tb2 = (variable_struct_exists(_p2, "twin_bonds") && is_struct(_p2.twin_bonds) && variable_struct_exists(_p2.twin_bonds, _id1)) ? (variable_struct_get(_p2.twin_bonds, _id1) ?? 0) : 0;
    var _sd1 = (variable_struct_exists(_p1, "support_def_bonds") && is_struct(_p1.support_def_bonds) && variable_struct_exists(_p1.support_def_bonds, _id2)) ? (variable_struct_get(_p1.support_def_bonds, _id2) ?? 0) : 0;
    var _sd2 = (variable_struct_exists(_p2, "support_def_bonds") && is_struct(_p2.support_def_bonds) && variable_struct_exists(_p2.support_def_bonds, _id1)) ? (variable_struct_get(_p2.support_def_bonds, _id1) ?? 0) : 0;

    var _tw = max(_tb1, _tb2);
    var _sd = max(_sd1, _sd2);
    var _score = _shared + _tw + _sd;
    _res.shared_sorties = _shared;
    _res.twin_bonds = _tw;
    _res.support_def_bonds = _sd;
    _res.score = _score;

    if (_score >= 7) {
        _res.tier = 3;
        _res.twin_dmg_pct = 0.15;
        _res.twin_hit_pct = 10;
        _res.guard_dmg_red_pct = 0.15;
    } else if (_score >= 4) {
        _res.tier = 2;
        _res.twin_dmg_pct = 0.10;
        _res.twin_hit_pct = 5;
        _res.guard_dmg_red_pct = 0.10;
    } else if (_score >= 2) {
        _res.tier = 1;
        _res.twin_dmg_pct = 0.05;
        _res.twin_hit_pct = 0;
        _res.guard_dmg_red_pct = 0.05;
    }
    return _res;
}

/// @function scr_pilot_has_doctrine_perk(_p, _perk_id)
/// @description Returns true if _p has unlocked _perk_id in doctrine_perks.
function scr_pilot_has_doctrine_perk(_p, _perk_id) {
    if (!is_struct(_p) || !is_string(_perk_id) || _perk_id == "") return false;
    var _dp = variable_struct_get(_p, "doctrine_perks");
    if (!is_array(_dp)) return false;
    return (array_get_index(_dp, _perk_id) != -1);
}

/// @function scr_pilot_get_doctrine_bonuses(_p)
/// @description Pure read-only aggregate struct computed from _p.doctrine_perks.
function scr_pilot_get_doctrine_bonuses(_p) {
    var _b = {
        cqb_dmg_pct: 0.0,
        torso_armor_flat: 0,
        armor_ignore_mult: 1.0,
        vs_braced_heavy_dmg_pct: 0.0,
        incoming_hull_dmg_mult: 1.0,
        breacher_endure: false,
        long_range_acc_pct: 0,
        crit_chance_pct: 0,
        ranged_max_range_bonus: 0,
        cover_ignore_pct: 0.0,
        sniper_t3_dmg_pct: 0.0,
        crit_mult_bonus: 0.0,
        high_ground_hit_pct: 0,
        high_ground_dmg_pct: 0.0,
        move_range_bonus: 0,
        evasion_pct: 0,
        counter_hit_pct: 0,
        counter_dmg_pct: 0.0,
        counter_ap_min: 2,
        max_ap_bonus: 0,
        flank_dmg_pct: 0.0,
        sortie_fatigue_reduction: 0,
        unlock_ew_ping: false,
        ew_ping_range_bonus: 0,
        max_heat_bonus: 0,
        enemy_hit_penalty_pct: 0,
        ew_ping_lock_stacks: 1,
        ew_chaff_turns: 2,
        max_sp_bonus: 0,
        spirit_sp_discount: 0,
        vs_ew_locked_dmg_pct: 0.0,
        aura_acc_pct: 0,
        aura_start_will: 0,
        salary_mult: 1.0,
        payout_bonus_pct: 0.0,
        aura_dmg_pct: 0.0,
        aura_eva_pct: 0,
        twin_sp_discount: 0
    };
    if (!is_struct(_p)) return _b;

    if (scr_pilot_has_doctrine_perk(_p, "doc_breacher_t1")) {
        _b.cqb_dmg_pct += 0.10;
        _b.torso_armor_flat += 5;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_breacher_t2")) {
        _b.armor_ignore_mult = 0.80;
        _b.vs_braced_heavy_dmg_pct += 0.15;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_breacher_t3")) {
        _b.incoming_hull_dmg_mult = 0.85;
        _b.breacher_endure = true;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_sniper_t1")) {
        _b.long_range_acc_pct += 10;
        _b.crit_chance_pct += 10;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_sniper_t2")) {
        _b.ranged_max_range_bonus += 1;
        _b.cover_ignore_pct = 0.50;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_sniper_t3")) {
        _b.sniper_t3_dmg_pct += 0.15;
        _b.crit_mult_bonus += 0.15;
        _b.high_ground_hit_pct += 10;
        _b.high_ground_dmg_pct += 0.10;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_interceptor_t1")) {
        _b.move_range_bonus += 1;
        _b.evasion_pct += 10;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_interceptor_t2")) {
        _b.counter_hit_pct += 15;
        _b.counter_dmg_pct += 0.15;
        _b.counter_ap_min = 1;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_interceptor_t3")) {
        _b.max_ap_bonus += 1;
        _b.flank_dmg_pct += 0.12;
        _b.sortie_fatigue_reduction += 5;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_ew_t1")) {
        _b.unlock_ew_ping = true;
        _b.ew_ping_range_bonus += 1;
        _b.max_heat_bonus += 10;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_ew_t2")) {
        _b.enemy_hit_penalty_pct += 12;
        _b.ew_ping_lock_stacks = 2;
        _b.ew_chaff_turns = 3;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_ew_t3")) {
        _b.max_sp_bonus += 15;
        _b.spirit_sp_discount += 5;
        _b.vs_ew_locked_dmg_pct += 0.15;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_commander_t1")) {
        _b.aura_acc_pct += 8;
        _b.aura_start_will += 10;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_commander_t2")) {
        _b.salary_mult = 0.85;
        _b.payout_bonus_pct += 0.10;
    }
    if (scr_pilot_has_doctrine_perk(_p, "doc_commander_t3")) {
        _b.aura_dmg_pct += 0.10;
        _b.aura_eva_pct += 8;
        _b.twin_sp_discount += 10;
    }
    return _b;
}

/// @function scr_pilot_unlock_doctrine_perk(_gm, _pilot_idx_or_id, _perk_id)
/// @description Unlocks a Pilot Academy doctrine perk, deducting XP & Credits, enforcing prereqs, and syncing NemesisManager.
function scr_pilot_unlock_doctrine_perk(_gm, _pilot_idx_or_id, _perk_id) {
    var _roster = undefined;
    var _is_gm_struct = is_struct(_gm);
    if (_is_gm_struct && variable_struct_exists(_gm, "facilities") && is_struct(_gm.facilities) && variable_struct_exists(_gm.facilities, "roster_pilots")) {
        _roster = _gm.facilities.roster_pilots;
    } else if (!_is_gm_struct && instance_exists(_gm) && variable_instance_exists(_gm, "facilities") && is_struct(_gm.facilities) && variable_struct_exists(_gm.facilities, "roster_pilots")) {
        _roster = _gm.facilities.roster_pilots;
    }
    if (!is_array(_roster)) return { ok: false, msg: "Roster unavailable." };

    var _p = undefined;
    if (is_numeric(_pilot_idx_or_id)) {
        var _pidx = floor(_pilot_idx_or_id);
        if (_pidx >= 0 && _pidx < array_length(_roster)) _p = _roster[_pidx];
    } else if (is_string(_pilot_idx_or_id) && _pilot_idx_or_id != "") {
        for (var _ri = 0; _ri < array_length(_roster); _ri++) {
            if (is_struct(_roster[_ri]) && scr_pilot_get_uid(_roster[_ri]) == _pilot_idx_or_id) {
                _p = _roster[_ri];
                break;
            }
        }
    }
    if (!is_struct(_p)) return { ok: false, msg: "Pilot not found." };
    scr_pilot_ensure_stats(_p);

    if (!_p.is_alive || _p.status == "KIA") return { ok: false, msg: "Pilot is KIA." };

    var _perk = scr_pilot_find_doctrine_perk(_perk_id);
    if (!is_struct(_perk)) return { ok: false, msg: "Unknown doctrine perk." };

    if (scr_pilot_has_doctrine_perk(_p, _perk_id)) {
        return { ok: false, msg: _perk.name + " already unlocked." };
    }
    if (_perk.prereq_id != "" && !scr_pilot_has_doctrine_perk(_p, _perk.prereq_id)) {
        var _pre = scr_pilot_find_doctrine_perk(_perk.prereq_id);
        var _pre_name = is_struct(_pre) ? _pre.name : _perk.prereq_id;
        return { ok: false, msg: "Requires " + _pre_name + " first." };
    }
    if (_p.xp < _perk.xp_cost) {
        return { ok: false, msg: "Need " + string(_perk.xp_cost) + " XP (have " + string(_p.xp) + ")." };
    }
    if (_gm.funds < _perk.credit_cost) {
        return { ok: false, msg: "Need " + string(_perk.credit_cost) + " Cr." };
    }

    _p.xp -= _perk.xp_cost;
    if (_is_gm_struct && variable_struct_exists(_gm, "spend_funds")) {
        _gm.spend_funds(_perk.credit_cost);
    } else if (!_is_gm_struct && variable_instance_exists(_gm, "spend_funds")) {
        _gm.spend_funds(_perk.credit_cost);
    } else {
        _gm.funds -= _perk.credit_cost;
    }

    array_push(_p.doctrine_perks, _perk_id);
    if (_p.doctrine == "") _p.doctrine = _perk.doctrine_id;

    if (_perk_id == "doc_commander_t2" && !_p.commander_salary_reduced) {
        _p.salary_daily = max(90, floor(_p.salary_daily * 0.85));
        _p.commander_salary_reduced = true;
    }

    var _uid = scr_pilot_get_uid(_p);
    if (_uid != "" && instance_exists(obj_NemesisManager)) {
        var _nc = obj_NemesisManager.get_character(_uid);
        if (is_struct(_nc) && _nc != _p) {
            scr_pilot_ensure_stats(_nc);
            _nc.xp = _p.xp;
            _nc.doctrine = _p.doctrine;
            _nc.salary_daily = _p.salary_daily;
            _nc.commander_salary_reduced = _p.commander_salary_reduced;
            if (!scr_pilot_has_doctrine_perk(_nc, _perk_id)) {
                array_push(_nc.doctrine_perks, _perk_id);
            }
        }
    }

    var _pname = string(variable_struct_get(_p, "name") ?? "Pilot");
    var _pcall = string(variable_struct_get(_p, "callsign") ?? "PILOT");
    var _ev = "* ACADEMY TRAINING: " + _pname + " [" + _pcall + "] unlocked " + _perk.name + " (" + _perk.label + " T" + string(_perk.tier) + ")!";
    if (_is_gm_struct && variable_struct_exists(_gm, "last_turn_events") && is_array(_gm.last_turn_events)) {
        array_push(_gm.last_turn_events, _ev);
    } else if (!_is_gm_struct && variable_instance_exists(_gm, "last_turn_events") && is_array(_gm.last_turn_events)) {
        array_push(_gm.last_turn_events, _ev);
    }
    return { ok: true, msg: "Unlocked " + _perk.name + "!" };
}

// =============================================================================
// SRW ACE FANTASY HELPER LAYER (Liveries, Active Skills, Passive Auras, Banter)
// =============================================================================

/// @function scr_ace_resolve_char_id(_char_id)
/// @description Normalizes legacy character ID aliases to canonical roster IDs.
function scr_ace_resolve_char_id(_char_id) {
    if (!is_string(_char_id) || _char_id == "") return "";
    if (_char_id == "pilot_colony_elysium") return "pilot_colony_elysium_zero";
    return _char_id;
}

/// @function scr_ace_load_roster_fallback()
/// @description Lazily loads and caches characters_roster.json once when obj_NemesisManager is unavailable.
function scr_ace_load_roster_fallback() {
    static _cache = { attempted: false, chars_map: {}, banter: [] };
    if (_cache.attempted) return _cache;
    _cache.attempted = true;

    var _paths = [
        "characters_roster.json",
        "datafiles/characters_roster.json",
        working_directory + "characters_roster.json",
        working_directory + "datafiles/characters_roster.json"
    ];

    var _resolved = "";
    for (var _pi = 0; _pi < array_length(_paths); _pi++) {
        if (file_exists(_paths[_pi])) {
            _resolved = _paths[_pi];
            break;
        }
    }

    if (_resolved == "") return _cache;

    var _buf = -1;
    try {
        _buf = buffer_load(_resolved);
        if (_buf != -1 && buffer_get_size(_buf) > 0) {
            buffer_seek(_buf, buffer_seek_start, 0);
            var _json_str = buffer_read(_buf, buffer_text);
            var _parsed = json_parse(_json_str);
            if (is_struct(_parsed)) {
                if (variable_struct_exists(_parsed, "characters") && is_array(_parsed.characters)) {
                    var _chars = _parsed.characters;
                    var _len = array_length(_chars);
                    for (var _ci = 0; _ci < _len; _ci++) {
                        var _entry = _chars[_ci];
                        if (is_struct(_entry) && variable_struct_exists(_entry, "id") && is_string(_entry.id)) {
                            variable_struct_set(_cache.chars_map, _entry.id, _entry);
                        }
                    }
                }
                if (variable_struct_exists(_parsed, "cross_character_banter") && is_array(_parsed.cross_character_banter)) {
                    _cache.banter = _parsed.cross_character_banter;
                }
            }
        }
    } catch (_ex) {
        show_debug_message("[scr_ace_load_roster_fallback] JSON parse error: " + string(_ex));
    } finally {
        if (_buf != -1 && buffer_exists(_buf)) {
            buffer_delete(_buf);
        }
    }

    return _cache;
}

/// @function scr_ace_parse_hex_color(_hex_str)
/// @description Safely parses an #RRGGBB hex string into a GML color integer, returning c_white on invalid input.
function scr_ace_parse_hex_color(_hex_str) {
    if (!is_string(_hex_str)) return c_white;
    var _clean = _hex_str;
    if (string_length(_clean) == 7 && string_char_at(_clean, 1) == "#") {
        _clean = string_copy(_clean, 2, 6);
    } else if (string_length(_clean) != 6) {
        return c_white;
    }

    _clean = string_upper(_clean);
    var _digits = "0123456789ABCDEF";
    var _vals = array_create(6, 0);
    for (var _hi = 0; _hi < 6; _hi++) {
        var _ch = string_char_at(_clean, _hi + 1);
        var _dv = string_pos(_ch, _digits) - 1;
        if (_dv < 0) return c_white;
        _vals[_hi] = _dv;
    }

    var _r = _vals[0] * 16 + _vals[1];
    var _g = _vals[2] * 16 + _vals[3];
    var _b = _vals[4] * 16 + _vals[5];
    return make_color_rgb(_r, _g, _b);
}

/// @function scr_ace_get_profile(_char_id)
/// @description Returns the full character struct for _char_id (with alias resolution) or undefined.
function scr_ace_get_profile(_char_id) {
    if (!is_string(_char_id) || _char_id == "") return undefined;
    var _cid = scr_ace_resolve_char_id(_char_id);
    if (_cid == "") return undefined;

    if (instance_exists(obj_NemesisManager)) {
        var _mgr = instance_find(obj_NemesisManager, 0);
        if (_mgr != noone && variable_instance_exists(_mgr, "characters_map") && is_struct(_mgr.characters_map)) {
            if (variable_struct_exists(_mgr.characters_map, _cid)) {
                return variable_struct_get(_mgr.characters_map, _cid);
            }
            if (variable_struct_names_count(_mgr.characters_map) > 0) {
                return undefined;
            }
        }
    }

    var _cache = scr_ace_load_roster_fallback();
    if (is_struct(_cache) && is_struct(_cache.chars_map) && variable_struct_exists(_cache.chars_map, _cid)) {
        return variable_struct_get(_cache.chars_map, _cid);
    }
    return undefined;
}

/// @function scr_ace_get_livery_color(_char_id)
/// @description Returns GML color integer from ace_livery.gml_tint_rgb or primary_hex, defaulting to c_white.
function scr_ace_get_livery_color(_char_id) {
    var _prof = scr_ace_get_profile(_char_id);
    if (!is_struct(_prof)) return c_white;
    if (!variable_struct_exists(_prof, "ace_livery")) return c_white;
    var _liv = variable_struct_get(_prof, "ace_livery");
    if (!is_struct(_liv)) return c_white;

    if (variable_struct_exists(_liv, "gml_tint_rgb")) {
        var _rgb = variable_struct_get(_liv, "gml_tint_rgb");
        if (is_array(_rgb) && array_length(_rgb) >= 3) {
            if (is_numeric(_rgb[0]) && is_numeric(_rgb[1]) && is_numeric(_rgb[2])) {
                var _r = clamp(floor(real(_rgb[0])), 0, 255);
                var _g = clamp(floor(real(_rgb[1])), 0, 255);
                var _b = clamp(floor(real(_rgb[2])), 0, 255);
                return make_color_rgb(_r, _g, _b);
            }
        }
    }

    if (variable_struct_exists(_liv, "primary_hex")) {
        var _phex = variable_struct_get(_liv, "primary_hex");
        if (is_string(_phex) && _phex != "") {
            return scr_ace_parse_hex_color(_phex);
        }
    }

    return c_white;
}

/// @function scr_ace_get_active_skill(_char_id)
/// @description Returns the ace_active_skill struct for _char_id, or undefined if missing.
function scr_ace_get_active_skill(_char_id) {
    var _prof = scr_ace_get_profile(_char_id);
    if (!is_struct(_prof)) return undefined;
    if (!variable_struct_exists(_prof, "ace_active_skill")) return undefined;
    var _sk = variable_struct_get(_prof, "ace_active_skill");
    if (!is_struct(_sk)) return undefined;
    return _sk;
}

/// @function scr_ace_get_passive_aura(_char_id)
/// @description Returns the ace_passive_aura struct for _char_id, or undefined if missing.
function scr_ace_get_passive_aura(_char_id) {
    var _prof = scr_ace_get_profile(_char_id);
    if (!is_struct(_prof)) return undefined;
    if (!variable_struct_exists(_prof, "ace_passive_aura")) return undefined;
    var _au = variable_struct_get(_prof, "ace_passive_aura");
    if (!is_struct(_au)) return undefined;
    return _au;
}

/// @function scr_ace_get_rivalry_line(_char_id, _stage)
/// @description Returns the rivalry_dialogue line string for _char_id and _stage, or "" if missing.
function scr_ace_get_rivalry_line(_char_id, _stage) {
    if (!is_string(_stage) || _stage == "") return "";
    var _prof = scr_ace_get_profile(_char_id);
    if (!is_struct(_prof)) return "";
    if (!variable_struct_exists(_prof, "rivalry_dialogue")) return "";
    var _rd = variable_struct_get(_prof, "rivalry_dialogue");
    if (!is_struct(_rd)) return "";
    if (!variable_struct_exists(_rd, _stage)) return "";
    var _val = variable_struct_get(_rd, _stage);
    if (is_undefined(_val)) return "";
    return string(_val);
}

/// @function scr_nemesis_get_cross_banter(_char_id_a, _char_id_b)
/// @description Returns the bidirectional cross_character_banter struct matching two character IDs, or undefined.
function scr_nemesis_get_cross_banter(_char_id_a, _char_id_b) {
    if (!is_string(_char_id_a) || _char_id_a == "") return undefined;
    if (!is_string(_char_id_b) || _char_id_b == "") return undefined;

    var _id_a = scr_ace_resolve_char_id(_char_id_a);
    var _id_b = scr_ace_resolve_char_id(_char_id_b);
    if (_id_a == "" || _id_b == "" || _id_a == _id_b) return undefined;

    var _banter_list = undefined;
    if (instance_exists(obj_NemesisManager)) {
        var _mgr = instance_find(obj_NemesisManager, 0);
        if (_mgr != noone && variable_instance_exists(_mgr, "cross_character_banter") && is_array(_mgr.cross_character_banter)) {
            _banter_list = _mgr.cross_character_banter;
        }
    }

    if (!is_array(_banter_list)) {
        var _cache = scr_ace_load_roster_fallback();
        if (is_struct(_cache) && variable_struct_exists(_cache, "banter") && is_array(_cache.banter)) {
            _banter_list = _cache.banter;
        }
    }

    if (!is_array(_banter_list)) return undefined;

    var _cnt = array_length(_banter_list);
    for (var _bi = 0; _bi < _cnt; _bi++) {
        var _entry = _banter_list[_bi];
        if (!is_struct(_entry)) continue;
        if (!variable_struct_exists(_entry, "char_id_a") || !variable_struct_exists(_entry, "char_id_b")) continue;
        var _ea = scr_ace_resolve_char_id(string(variable_struct_get(_entry, "char_id_a")));
        var _eb = scr_ace_resolve_char_id(string(variable_struct_get(_entry, "char_id_b")));
        if ((_ea == _id_a && _eb == _id_b) || (_ea == _id_b && _eb == _id_a)) {
            return _entry;
        }
    }

    return undefined;
}
