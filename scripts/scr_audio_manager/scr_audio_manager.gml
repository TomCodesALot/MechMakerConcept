/// @description Global Audio Architecture & Soundscape Dispatcher (Lead Audio Engineer & Lead Composer)
/// Functions for seamless BGM crossfading, tactical mecha foley, weapon fire, and UI feedback

/// @function scr_audio_ensure_manager()
function scr_audio_ensure_manager() {
    if (!instance_exists(obj_AudioManager)) {
        instance_create_depth(0, 0, 0, obj_AudioManager);
    }
    return instance_find(obj_AudioManager, 0);
}

/// @function scr_audio_is_muted()
function scr_audio_is_muted() {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) return _mgr.master_muted;
    return true;
}

/// @function scr_audio_set_muted(_mute)
function scr_audio_set_muted(_mute) {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) {
        return _mgr.set_muted(_mute);
    }
    return _mute;
}

/// @function scr_audio_toggle_mute()
function scr_audio_toggle_mute() {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) {
        return _mgr.toggle_mute();
    }
    return true;
}

/// @function scr_audio_set_master_volume(_vol)
function scr_audio_set_master_volume(_vol) {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) _mgr.set_master_volume(_vol);
}

/// @function scr_audio_set_bgm_volume(_vol)
function scr_audio_set_bgm_volume(_vol) {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) _mgr.set_bgm_volume(_vol);
}

/// @function scr_audio_set_sfx_volume(_vol)
function scr_audio_set_sfx_volume(_vol) {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) _mgr.set_sfx_volume(_vol);
}

/// @function scr_audio_get_master_volume()
function scr_audio_get_master_volume() {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) return _mgr.master_volume;
    return 1.0;
}

/// @function scr_audio_get_bgm_volume()
function scr_audio_get_bgm_volume() {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) return _mgr.bgm_volume;
    return 0.55;
}

/// @function scr_audio_get_sfx_volume()
function scr_audio_get_sfx_volume() {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) return _mgr.sfx_volume;
    return 0.85;
}

/// @function scr_audio_is_bgm_muted()
function scr_audio_is_bgm_muted() {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) return _mgr.bgm_muted;
    return false;
}

/// @function scr_audio_is_sfx_muted()
function scr_audio_is_sfx_muted() {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) return _mgr.sfx_muted;
    return false;
}

/// @function scr_audio_set_bgm_muted(_mute)
function scr_audio_set_bgm_muted(_mute) {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) _mgr.set_bgm_muted(_mute);
}

/// @function scr_audio_set_sfx_muted(_mute)
function scr_audio_set_sfx_muted(_mute) {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) _mgr.set_sfx_muted(_mute);
}

/// @function scr_audio_play_sfx(_sound_asset, _vol_scale, _pitch_var, _pitch_base)
/// @description Plays a sound effect with pitch randomization to prevent audio ear fatigue.
function scr_audio_play_sfx(_sound_asset, _vol_scale = 1.0, _pitch_var = 0.08, _pitch_base = 1.0) {
    if (!audio_exists(_sound_asset)) return noone;
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) {
        return _mgr.play_sfx(_sound_asset, _vol_scale, _pitch_var, _pitch_base);
    }
    return audio_play_sound(_sound_asset, 5, false);
}

/// @function scr_audio_play_grid_sfx(_sound_asset, _world_x, _world_y, _cam_x, _cam_y, _vol_scale, _pitch_var, _pitch_base)
/// @description Plays a spatialized hex-grid combat SFX attenuated cleanly by distance from camera center.
function scr_audio_play_grid_sfx(_sound_asset, _world_x, _world_y, _cam_x, _cam_y, _vol_scale = 1.0, _pitch_var = 0.08, _pitch_base = 1.0) {
    var _dist = point_distance(_world_x, _world_y, _cam_x, _cam_y);
    var _atten = clamp(1.0 - (_dist / 1100.0) * 0.68, 0.32, 1.0);
    return scr_audio_play_sfx(_sound_asset, _vol_scale * _atten, _pitch_var, _pitch_base);
}

/// @function scr_audio_play_bgm(_bgm_asset, _fade_ms, _loop)
/// @description Smoothly crossfades or starts a background music track.
function scr_audio_play_bgm(_bgm_asset, _fade_ms = 800, _loop = true) {
    if (!audio_exists(_bgm_asset)) return;
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) {
        _mgr.play_bgm(_bgm_asset, _fade_ms, _loop);
    } else {
        if (!scr_audio_is_muted()) {
            audio_play_sound(_bgm_asset, 10, _loop);
        }
    }
}

/// @function scr_audio_stop_bgm(_fade_ms)
/// @description Fades out currently playing music.
function scr_audio_stop_bgm(_fade_ms = 600) {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone) {
        _mgr.stop_bgm(_fade_ms);
    }
}

/// @function scr_audio_play_ui(_action)
/// @description Dispatcher for UI sounds.
function scr_audio_play_ui(_action) {
    switch (_action) {
        case "click":
        case "select":
            scr_audio_play_sfx(snd_ui_click, 0.85, 0.06);
            break;
        case "hover":
            scr_audio_play_sfx(snd_ui_hover, 0.55, 0.04);
            break;
        case "tab":
            scr_audio_play_sfx(snd_ui_tab, 0.80, 0.04);
            break;
        case "confirm":
            scr_audio_play_sfx(snd_ui_confirm, 0.90, 0.02);
            break;
        case "cancel":
            scr_audio_play_sfx(snd_ui_cancel, 0.85, 0.04);
            break;
        case "stamp":
            scr_audio_play_sfx(snd_ui_stamp, 0.90, 0.05);
            break;
        case "boot":
            scr_audio_play_sfx(snd_ui_terminal_boot, 0.85, 0.0);
            break;
        default:
            scr_audio_play_sfx(snd_ui_click, 0.75, 0.06);
            break;
    }
}

/// @function scr_audio_play_weapon(_weapon_type)
/// @description Dispatches authentic mobile suit ballistic, beam, or ordnance firing Foley via substring matching.
function scr_audio_play_weapon(_weapon_type) {
    var _w = string_lower(string(_weapon_type));
    if (string_pos("blade", _w) > 0 || string_pos("saber", _w) > 0 || string_pos("claw", _w) > 0 || string_pos("melee", _w) > 0 || string_pos("gladius", _w) > 0 || string_pos("axe", _w) > 0 || string_pos("katana", _w) > 0 || string_pos("spear", _w) > 0 || string_pos("mace", _w) > 0 || string_pos("pile", _w) > 0) {
        scr_audio_play_sfx(snd_weapon_plasma_blade, 0.90, 0.08);
    } else if (string_pos("rail", _w) > 0 || string_pos("sniper", _w) > 0 || string_pos("hypersonic", _w) > 0 || string_pos("gauss", _w) > 0) {
        scr_audio_play_sfx(snd_weapon_railgun, 0.95, 0.05);
    } else if (string_pos("beam", _w) > 0 || string_pos("laser", _w) > 0 || string_pos("particle", _w) > 0 || string_pos("plasma", _w) > 0) {
        scr_audio_play_sfx(snd_weapon_beam_rifle, 0.90, 0.06);
    } else if (string_pos("missile", _w) > 0 || string_pos("rocket", _w) > 0 || string_pos("salvo", _w) > 0 || string_pos("pod", _w) > 0 || string_pos("swarm", _w) > 0) {
        scr_audio_play_sfx(snd_weapon_missile_launch, 0.90, 0.08);
    } else if (string_pos("cannon", _w) > 0 || string_pos("120mm", _w) > 0 || string_pos("artillery", _w) > 0 || string_pos("bazooka", _w) > 0 || string_pos("shotgun", _w) > 0 || string_pos("howitzer", _w) > 0 || string_pos("mortar", _w) > 0) {
        scr_audio_play_sfx(snd_weapon_cannon_120mm, 0.92, 0.07);
    } else if (string_pos("vulcan", _w) > 0 || string_pos("chain", _w) > 0 || string_pos("mg", _w) > 0 || string_pos("machine", _w) > 0 || string_pos("rifle", _w) > 0 || string_pos("smg", _w) > 0 || string_pos("carbine", _w) > 0) {
        scr_audio_play_sfx(snd_weapon_vulcan, 0.85, 0.12);
    } else {
        scr_audio_play_sfx(snd_weapon_vulcan, 0.80, 0.10);
    }
}

/// @function scr_audio_play_impact(_type, _is_crit)
/// @description Dispatches kinetic or energy impact Foley and hull damage alarms.
function scr_audio_play_impact(_type, _is_crit = false) {
    if (_is_crit) {
        scr_audio_duck_bgm(0.55, 22);
        scr_audio_play_sfx(snd_impact_penetrate, 1.0, 0.05);
        scr_audio_play_sfx(snd_explosion_small, 0.85, 0.10);
        scr_audio_play_sfx(snd_alarm_critical, 0.75, 0.02);
    } else {
        if (_type == "armor" || _type == "ricochet") {
            scr_audio_play_sfx(snd_impact_armor, 0.9, 0.08);
        } else {
            scr_audio_play_sfx(snd_impact_penetrate, 0.85, 0.08);
            scr_audio_play_sfx(snd_explosion_small, 0.65, 0.10);
        }
    }
}

/// @function scr_audio_play_location_bgm(_context)
/// @description Automatically selects appropriate theme based on room and active tab.
function scr_audio_play_location_bgm(_context) {
    switch (_context) {
        case "title":
        case "salvager_intro":
        case "hq":
        case "strategic_map":
        case "war_room":
        case "diplomacy":
            scr_audio_play_bgm(bgm_hq_ambience, 1000, true);
            break;
        case "prototyping":
        case "assembly":
        case "sintering":
        case "foundry":
        case "crucible":
            scr_audio_play_bgm(bgm_prototyping_bay, 800, true);
            break;
        case "combat":
        case "battle":
            scr_audio_play_bgm(bgm_combat_engage, 1000, true);
            break;
        case "trial":
        case "proving_grounds":
            var _tr_bgm = asset_get_index("bgm_trial_showcase");
            scr_audio_play_bgm((_tr_bgm != -1 && audio_exists(_tr_bgm)) ? _tr_bgm : bgm_combat_engage, 800, true);
            break;
        case "incursion":
        case "nemesis":
        case "boss":
        case "boarding":
        case "flagship_siege":
            scr_audio_play_bgm(bgm_nemesis_incursion, 600, true);
            break;
        case "victory":
            scr_audio_play_bgm(bgm_victory_fanfare, 300, false);
            break;
        case "defeat":
            var _def_bgm = asset_get_index("bgm_defeat_somber");
            var _def_ok = (_def_bgm != -1 && audio_exists(_def_bgm));
            scr_audio_play_bgm(_def_ok ? _def_bgm : bgm_hq_ambience, 400, !_def_ok);
            break;
        case "audience_faction_a":
        case "audience_faction_terran":
            var _t_bgm = asset_get_index("bgm_faction_terran");
            scr_audio_play_bgm((_t_bgm != -1 && audio_exists(_t_bgm)) ? _t_bgm : bgm_hq_ambience, 900, true);
            break;
        case "audience_faction_b":
        case "audience_faction_colony":
            var _c_bgm = asset_get_index("bgm_faction_colony");
            scr_audio_play_bgm((_c_bgm != -1 && audio_exists(_c_bgm)) ? _c_bgm : bgm_hq_ambience, 900, true);
            break;
        case "audience_faction_c":
        case "audience_faction_syndicate":
            var _s_bgm = asset_get_index("bgm_faction_syndicate");
            scr_audio_play_bgm((_s_bgm != -1 && audio_exists(_s_bgm)) ? _s_bgm : bgm_nemesis_incursion, 900, true);
            break;
        case "audience_faction_d":
        case "audience_faction_zaibatsu":
            var _z_bgm = asset_get_index("bgm_faction_zaibatsu");
            scr_audio_play_bgm((_z_bgm != -1 && audio_exists(_z_bgm)) ? _z_bgm : bgm_prototyping_bay, 900, true);
            break;
        case "audience_faction_e":
        case "audience_faction_sidereal":
            var _sid_bgm = asset_get_index("bgm_faction_sidereal");
            scr_audio_play_bgm((_sid_bgm != -1 && audio_exists(_sid_bgm)) ? _sid_bgm : bgm_prototyping_bay, 900, true);
            break;
        case "audience_faction_f":
        case "audience_faction_mars":
            var _m_bgm = asset_get_index("bgm_faction_mars");
            scr_audio_play_bgm((_m_bgm != -1 && audio_exists(_m_bgm)) ? _m_bgm : bgm_nemesis_incursion, 900, true);
            break;
    }
}


/// @function scr_audio_play_mech_stride(_unit_type)
/// @description Dispatches authentic mechanical walking/propulsion Foley with hydraulic whine and pitch variation.
function scr_audio_play_mech_stride(_unit_type) {
    var _raw_type = is_struct(_unit_type)
        ? (variable_struct_get(_unit_type, "unit_type") ?? (variable_struct_get(_unit_type, "unit_label") ?? "MECH"))
        : (_unit_type ?? "MECH");
    var _type = string_upper(string(_raw_type));
    if (string_pos("IRONCLAD", _type) > 0 || string_pos("COMMANDER", _type) > 0 || string_pos("GRUNT", _type) > 0 || string_pos("COLOSSUS", _type) > 0 || string_pos("TITAN", _type) > 0 || string_pos("CENTURION", _type) > 0 || string_pos("SIEGEBREAKER", _type) > 0 || string_pos("AEGIS", _type) > 0) {
        // Heavy bipedal frame: deep footfall impact + hydraulic joint whine
        scr_audio_play_sfx(snd_mech_step, 0.85, 0.10);
        scr_audio_play_sfx(snd_mech_servo, 0.50, 0.08);
    } else if (string_pos("AEROSTRIKER", _type) > 0 || string_pos("AERO", _type) > 0 || string_pos("STRATOS", _type) > 0 || string_pos("AETHER", _type) > 0 || string_pos("KAGE", _type) > 0 || string_pos("KAMAITACHI", _type) > 0) {
        // High-mobility / Aero-Striker: vernier thruster burn
        scr_audio_play_sfx(snd_mech_boost, 0.78, 0.08);
    } else if (string_pos("TANK", _type) > 0 || string_pos("TECHNICAL", _type) > 0) {
        // Heavy armor tracked tread rumble / engine roar
        scr_audio_play_sfx(snd_hydraulic_press, 0.75, 0.12);
        scr_audio_play_sfx(snd_mech_servo, 0.40, 0.05);
    } else if (string_pos("EXO", _type) > 0 || string_pos("INF", _type) > 0) {
        // Light exoskeleton power-assisted strides
        scr_audio_play_sfx(snd_mech_step, 0.60, 0.14);
    } else {
        scr_audio_play_sfx(snd_mech_step, 0.78, 0.09);
        scr_audio_play_sfx(snd_mech_servo, 0.35, 0.10);
    }
}

/// @function scr_audio_play_skirmish_combat(_attacker_unit, _defender_unit, _target_destroyed)
/// @description Dispatches mobile suit ballistic or energy weapons and impact detonations during hex skirmishes.
function scr_audio_play_skirmish_combat(_attacker_unit, _defender_unit, _target_destroyed = false) {
    var _raw_atk_type = is_struct(_attacker_unit)
        ? (variable_struct_get(_attacker_unit, "unit_type") ?? (variable_struct_get(_attacker_unit, "unit_label") ?? "MECH"))
        : "MECH";
    var _atk_type = string_upper(string(_raw_atk_type));
    
    // Weapon fire Foley
    if (string_pos("AEROSTRIKER", _atk_type) > 0 || string_pos("AERO", _atk_type) > 0) {
        scr_audio_play_sfx(snd_weapon_missile_launch, 0.95, 0.08);
    } else if (string_pos("SNIPER", _atk_type) > 0 || string_pos("HOVER", _atk_type) > 0) {
        scr_audio_play_sfx(snd_weapon_railgun, 1.0, 0.05);
    } else if (string_pos("TANK", _atk_type) > 0 || string_pos("ARTILLERY", _atk_type) > 0) {
        scr_audio_play_sfx(snd_weapon_cannon_120mm, 1.0, 0.06);
    } else if (string_pos("IRONCLAD", _atk_type) > 0) {
        scr_audio_play_sfx(snd_weapon_vulcan, 0.95, 0.12);
        scr_audio_play_sfx(snd_weapon_cannon_120mm, 0.75, 0.05);
    } else {
        scr_audio_play_sfx(snd_weapon_vulcan, 0.90, 0.10);
    }
    
    // Impact and destruction Foley
    if (_target_destroyed) {
        scr_audio_play_sfx(snd_impact_penetrate, 1.0, 0.04);
        scr_audio_play_sfx(snd_explosion_large, 1.0, 0.08);
        scr_audio_play_sfx(snd_alarm_critical, 0.70, 0.02);
    } else {
        scr_audio_play_sfx(snd_impact_armor, 0.85, 0.08);
        scr_audio_play_sfx(snd_explosion_small, 0.70, 0.10);
    }
}

/// @function scr_audio_play_radar_ping()
/// @description Dispatches high-frequency electronic sonar sweep chirp when discovering hostiles.
function scr_audio_play_radar_ping() {
    scr_audio_play_sfx(snd_ui_tab, 1.0, 0.15);
}

/// @function scr_audio_play_facility_capture()
/// @description Dispatches triumphant military fanfare and mechanical stamp upon securing an enemy facility.
function scr_audio_play_facility_capture() {
    scr_audio_play_sfx(snd_discovery_fanfare, 0.95, 0.02);
    scr_audio_play_sfx(snd_ui_stamp, 1.0, 0.04);
}

/// @function scr_audio_play_phase_horn()
/// @description Dispatches tactical phase shift industrial cue when ending player turn or advancing cycles.
function scr_audio_play_phase_horn() {
    scr_audio_play_sfx(snd_ui_terminal_boot, 0.85, 0.04);
    scr_audio_play_sfx(snd_hydraulic_press, 0.60, 0.05);
}

/// @function scr_audio_duck_bgm(_factor, _hold_steps)
/// @description Temporarily ducks BGM gain behind SRW Cut-Ins or critical impacts, then smoothly restores.
function scr_audio_duck_bgm(_factor = 0.40, _hold_steps = 45) {
    var _mgr = scr_audio_ensure_manager();
    if (_mgr != noone && variable_instance_exists(_mgr, "duck_bgm")) {
        _mgr.duck_bgm(_factor, _hold_steps);
    }
}

/// @function scr_audio_play_cutin(_is_allied)
/// @description Dispatches high-impact SRW Ace Cut-In flash stinger with BGM sidechain ducking.
function scr_audio_play_cutin(_is_allied = true) {
    scr_audio_duck_bgm(0.38, 52);
    if (_is_allied) {
        scr_audio_play_sfx(snd_discovery_fanfare, 0.92, 0.03);
        scr_audio_play_sfx(snd_mech_boost, 0.55, 0.05);
    } else {
        scr_audio_play_sfx(snd_alarm_critical, 0.85, 0.03);
        scr_audio_play_sfx(snd_mech_boost, 0.70, 0.06);
    }
}

/// @function scr_audio_play_crucible_quench(_method_id, _grade, _is_new_discovery)
/// @description Dispatches SNES industrial foundry quench Foley tailored to quench bath & alloy breakthrough grade.
function scr_audio_play_crucible_quench(_method_id = "OIL_QUENCH", _grade = "A", _is_new_discovery = false) {
    var _m = string_upper(string(_method_id));
    if (_m == "CRYO_LN2") {
        scr_audio_play_sfx(snd_crucible_pour, 0.88, 0.04, 1.28);
        scr_audio_play_sfx(snd_ui_tab, 0.65, 0.03, 1.40);
    } else if (_m == "PLASMA_ANNEAL") {
        scr_audio_play_sfx(snd_crucible_pour, 0.85, 0.04, 1.06);
        scr_audio_play_sfx(snd_plasma_weld, 0.82, 0.06, 1.0);
    } else if (_m == "MAGNETIC_PULSE") {
        scr_audio_play_sfx(snd_crucible_pour, 0.85, 0.04, 1.15);
        scr_audio_play_sfx(snd_impact_armor, 0.72, 0.05, 1.22);
    } else {
        // OIL_QUENCH / ARC_SMELT: heavy molten steel plunge + hydraulic lock
        scr_audio_play_sfx(snd_crucible_pour, 0.92, 0.04, 0.88);
        scr_audio_play_sfx(snd_hydraulic_press, 0.55, 0.05, 0.95);
    }

    if (_is_new_discovery || _grade == "S") {
        scr_audio_duck_bgm(0.50, 38);
        scr_audio_play_sfx(snd_discovery_fanfare, 0.95, 0.02, 1.0);
        scr_audio_play_sfx(snd_ui_stamp, 0.85, 0.04, 1.0);
    } else {
        scr_audio_play_sfx(snd_ui_confirm, 0.82, 0.02, 1.0);
    }
}
